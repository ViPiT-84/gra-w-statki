shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Proceduralne „tekstury” okrętów (wersja 0.3.0), liczone w shaderze zamiast z plików:
// tryb 0: stal nadbudówek (blachy, zacieki, przybrudzenia),
// tryb 1: kadłub (poszycie z pasów blach, linia wodna, farba przeciwporostowa, rdza),
// tryb 2: drewniany pokład (deski, uszczelnienia, słoje),
// tryb 3: kadłub okrętu podwodnego (ciemna, matowa stal z pasami),
// tryb 4: okna mostka (ciemne szkło w ramach, odbija niebo).
// Wydanie 3.5 (decyzja 023): mokry, błyszczący pas kadłuba nad wodą, sól na burtach
// i każdy okręt trochę inaczej zniszczony (ziarno z położenia okrętu).

uniform int mode = 0;
uniform vec4 base_color : source_color = vec4(0.43, 0.47, 0.51, 1.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform float rust = 0.6;
uniform float bump_strength = 1.0;
// Malowanie floty (wydanie 1.6): 0 = jednolite, 1 = kamuflaż oślepiający (pasy), 2 = kamuflaż łamany (plamy).
uniform int pattern = 0;
uniform vec4 pattern_color : source_color = vec4(0.1, 0.1, 0.12, 1.0);
uniform vec4 antifoul : source_color = vec4(0.47, 0.17, 0.13, 1.0);



varying vec3 lp;
varying float wear;

float hash(vec2 p) {
	p = fract(p * vec2(233.34, 851.73));
	p += dot(p, p + 23.45);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.1;
		a *= 0.5;
	}
	return v;
}

// Linia spoiny między blachami/deskami, wygaszana gdy jest mniejsza niż piksel.
float seam(float coord, float period, float width) {
	float f = abs(fract(coord / period + 0.5) - 0.5) * period;
	float px = fwidth(coord) + 1e-5;
	float line = 1.0 - smoothstep(width, width + px * 1.5, f);
	return line * clamp(period / (px * 6.0), 0.0, 1.0);
}

float camo(vec2 p) {
	if (pattern == 1) {
		float k = (p.x * 1.0 + p.y * 2.4) / 0.16 + sin(p.x * 5.0) * 0.6;
		return step(0.5, fract(k)) * step(fract(p.x / 0.9), 0.82);
	}
	if (pattern == 2) {
		vec2 q = floor(p * vec2(9.0, 14.0)) + floor(p.yx * vec2(5.0, 7.0));
		return step(0.55, hash(q));
	}
	return 0.0;
}

void vertex() {
	lp = VERTEX;
	// Zużycie zależne od okrętu: ten sam szablon, inna rdza na każdym kadłubie.
	vec3 origin = MODEL_MATRIX[3].xyz;
	wear = 0.6 + 0.8 * fract(sin(dot(floor(origin.xz * 2.0), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 col = base_color.rgb;
	float rough = 0.55;
	float metal = 0.35;
	float height = 0.0;

	if (mode == 1 || mode == 3) {
		// Poszycie: poziome pasy blach i pionowe styki przesunięte co pas.
		float strake_h = 0.045;
		float strake = floor(lp.y / strake_h);
		float plate_len = 0.17;
		float x_off = hash(vec2(strake, 3.0)) * plate_len;
		float plate = floor((lp.x + x_off) / plate_len);
		float tone = (hash(vec2(plate, strake)) - 0.5) * 0.05;
		float seams = max(seam(lp.y, strake_h, 0.0008), seam(lp.x + x_off, plate_len, 0.0007));
		height -= seams;
		if (mode == 3) {
			col = vec3(0.14, 0.15, 0.16) * (1.0 + tone);
			rough = 0.75;
			metal = 0.2;
		} else if (lp.y < -0.005) {
			// Farba przeciwporostowa z nalotem przy linii wody.
			col = antifoul.rgb * (1.0 + tone);
			col = mix(col, vec3(0.16, 0.2, 0.14), smoothstep(-0.03, -0.005, lp.y) * 0.5 * fbm(lp.xz * 30.0));
			rough = 0.72;
			metal = 0.1;
		} else if (lp.y < 0.02) {
			col = vec3(0.09, 0.1, 0.11);
			rough = 0.25;
		} else {
			col = mix(base_color.rgb, pattern_color.rgb, camo(lp.xy)) * (1.0 + tone);
			// Zacieki rdzy spływające z pokładu i otworów ściekowych.
			float streak = fbm(vec2(lp.x * 70.0, lp.y * 2.5 + lp.z));
			float from_top = smoothstep(0.02, 0.16, lp.y);
			float rust_line = smoothstep(0.62, 0.8, streak) * from_top * rust * wear;
			col = mix(col, vec3(0.36, 0.2, 0.11), rust_line * 0.75);
			// Rząd iluminatorów pod pokładem (tylko w przedniej i środkowej części).
			vec2 ph = vec2(fract(lp.x / 0.055) - 0.5, (lp.y - 0.075) / 0.055);
			float port = 1.0 - smoothstep(0.16, 0.22, length(ph));
			port *= step(-0.25, lp.x / 2.0) * step(0.05, lp.y);
			col = mix(col, vec3(0.05, 0.06, 0.07), port * 0.85);
			// Brud tuż nad linią wody.
			col *= 1.0 - (1.0 - smoothstep(0.02, 0.06, lp.y)) * 0.25 * fbm(lp.xz * 25.0);
			rough = 0.5 + rust_line * 0.3;
			// Sól z bryzgów: jasny nalot w plamach na dolnej części burty.
			float salt = smoothstep(0.55, 0.75, fbm(lp.xz * 18.0 + lp.y * 9.0)) * (1.0 - smoothstep(0.03, 0.11, lp.y));
			col = mix(col, vec3(0.78, 0.8, 0.8), salt * 0.18);
			// Mokry pas tuż nad wodą: ciemniejszy i błyszczący.
			float wet = 1.0 - smoothstep(0.02, 0.07, lp.y);
			col *= 1.0 - wet * 0.18;
			rough = mix(rough, 0.18, wet);
		}
		col *= 1.0 - seams * 0.12;
	} else if (mode == 2) {
		// Pokład z desek wzdłuż okrętu.
		float plank_w = 0.022;
		float plank = floor(lp.z / plank_w);
		float plank_len = 0.42;
		float x_off = hash(vec2(plank, 7.0)) * plank_len;
		float piece = floor((lp.x + x_off) / plank_len);
		float tone = (hash(vec2(piece, plank)) - 0.5) * 0.16;
		float grain = noise(vec2(lp.x * 90.0, lp.z * 6.0 + plank * 3.1)) * 0.08;
		float seams = max(seam(lp.z, plank_w, 0.0012), seam(lp.x + x_off, plank_len, 0.001));
		col = vec3(0.40, 0.36, 0.30) * (1.0 + tone - grain);
		col = mix(col, vec3(0.12, 0.1, 0.08), seams * 0.55);
		height -= seams * 0.6;
		rough = 0.78;
		metal = 0.0;
	} else if (mode == 4) {
		vec3 wn = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float along = wn.x > wn.z ? lp.z : lp.x;
		float frame = seam(along, 0.018, 0.0016);
		col = mix(vec3(0.035, 0.05, 0.065), base_color.rgb * 0.9, frame);
		rough = mix(0.06, 0.5, frame);
		metal = mix(0.7, 0.3, frame);
		if (wn.y > 0.7) {
			col = base_color.rgb;
		}
	} else {
		// Stal nadbudówek: blachy w układzie trójpłaszczyznowym i przybrudzenia.
		vec3 n = abs(NORMAL);
		vec2 uv = lp.xy;
		vec3 wn = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		if (wn.y > 0.7) {
			uv = lp.xz;
		} else if (wn.x > wn.z) {
			uv = lp.zy;
		}
		float panel = 0.11;
		float seams = seam(uv.y, panel * 0.7, 0.0005) * 0.6;
		float tone = (hash(floor(uv / panel)) - 0.5) * 0.015;
		float grime = fbm(uv * 30.0) * 0.12;
		col = mix(base_color.rgb, pattern_color.rgb, camo(uv) * (1.0 - step(0.7, wn.y))) * (1.0 + tone - grime);
		float streak = smoothstep(0.65, 0.85, fbm(vec2(uv.x * 80.0, uv.y * 3.0))) * rust * 0.5 * wear;
		col = mix(col, vec3(0.32, 0.2, 0.12), streak * (1.0 - wn.y));
		col *= 1.0 - seams * 0.08;
		height -= seams * 0.5;
		rough = 0.5 + grime;
	}

	// Wypukłość spoin: gradient wysokości w przestrzeni ekranu (bez mapy normalnych).
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	float hx = dFdx(height);
	float hy = dFdy(height);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (hx * r1 + hy * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * 0.0006 * bump_strength);

	ALBEDO = col * tint.rgb;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = metal;
}
