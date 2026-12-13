shader_type sky;
render_mode use_quarter_res_pass;

// Czas z globalnego parametru zamiast wbudowanego czasu shadera (wydanie 2.1): niebo,
// które go używa, jest przeliczane do mapy odbić w każdej klatce, choć chmur tam nie ma.
global uniform float sea_time;

// Niebo nad morzem (wersja 0.3.0): gradient atmosfery, słońce z poświatą,
// warstwa chmur kłębiastych liczona szumem fBm na płaszczyźnie nieba
// i mglisty pas horyzontu, w który przechodzi daleka woda.
// Wydanie 3.3 (decyzja 023): prześwietlone słońcem brzegi chmur, wysokie pierzaste chmury,
// szersza poświata wokół słońca i ciepły pas przy horyzoncie od strony słońca.

uniform vec3 zenith_color : source_color = vec3(0.16, 0.30, 0.48);
uniform vec3 horizon_color : source_color = vec3(0.66, 0.74, 0.80);
uniform vec3 below_color : source_color = vec3(0.05, 0.11, 0.15);
uniform vec3 cloud_light : source_color = vec3(1.0, 0.97, 0.92);
uniform vec3 cloud_shadow : source_color = vec3(0.42, 0.48, 0.56);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.52;
uniform float cloud_speed = 0.004;
uniform float sun_size = 0.9997;
uniform float exposure = 1.0;
// Pogoda (decyzja 014): błysk pioruna rozświetlający chmury od środka.
uniform float flash = 0.0;
uniform vec3 flash_color : source_color = vec3(0.82, 0.86, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 6; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = EYEDIR;
	float h = dir.y;
	vec3 sun_dir = LIGHT0_DIRECTION;
	vec3 sun_col = LIGHT0_COLOR * LIGHT0_ENERGY;
	float sun_dot = max(dot(dir, sun_dir), 0.0);

	// Atmosfera: jaśniej przy horyzoncie, cieplej od strony słońca.
	vec3 col = mix(horizon_color, zenith_color, pow(clamp(h, 0.0, 1.0), 0.45));
	col += sun_col * 0.12 * pow(sun_dot, 6.0) * (1.0 - clamp(h, 0.0, 1.0));
	col += sun_col * 0.35 * pow(sun_dot, 64.0);
	// Szeroka poświata (rozpraszanie Mie) i ciepły pas horyzontu po stronie słońca.
	col += sun_col * 0.08 * pow(sun_dot, 3.0);
	col += sun_col * 0.10 * pow(sun_dot, 2.0) * exp(-abs(h) * 14.0);

	if (h > 0.0 && !AT_CUBEMAP_PASS) {
		// Chmury: rzut kierunku na płaszczyznę nieba, im bliżej horyzontu, tym dalej i drobniej.
		vec2 uv = dir.xz / (h + 0.08) * 0.9 + vec2(sea_time * cloud_speed, sea_time * cloud_speed * 0.4);
		float base = fbm(uv * 1.3);
		float detail = fbm(uv * 4.1 + 3.0);
		float d = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.32, base * 0.75 + detail * 0.35);
		// Oświetlenie: próbka przesunięta w stronę słońca daje cień od spodu chmury.
		float toward = fbm((uv + sun_dir.xz * 0.06) * 1.3);
		float lit = clamp(0.55 + (base - toward) * 4.0, 0.0, 1.0);
		vec3 cloud = mix(cloud_shadow, cloud_light, lit) + sun_col * 0.25 * pow(sun_dot, 8.0);
		// Srebrny brzeg: cienkie krawędzie chmur pod słońce świecą najjaśniej.
		float rim = d * (1.0 - d) * 4.0;
		cloud += sun_col * rim * 0.55 * pow(sun_dot, 5.0);
		float fade = smoothstep(0.0, 0.18, h);
		// Wysokie pierzaste chmury: smugi rozciągnięte wiatrem, nad kłębiastymi.
		vec2 cuv = dir.xz / (h + 0.3) * vec2(0.6, 2.4) + vec2(sea_time * cloud_speed * 0.5, 0.0);
		float cirrus = smoothstep(0.55, 0.85, fbm(cuv * 1.7)) * (1.0 - cloud_cover * 0.6);
		col = mix(col, cloud_light * 0.95 + sun_col * 0.15 * pow(sun_dot, 4.0), cirrus * fade * 0.35);
		// Piorun rozświetla gęste chmury mocniej niż przejaśnienia.
		cloud += flash_color * flash * (0.6 + d * 1.6);
		col = mix(col, cloud, d * fade * 0.92);
	} else if (h > 0.0) {
		// Do odbić i światła otoczenia wystarczy uśrednione zachmurzenie.
		col = mix(col, mix(cloud_shadow, cloud_light, 0.6), cloud_cover * 0.35 * smoothstep(0.0, 0.3, h));
	}

	// Tarcza słońca.
	col += sun_col * 6.0 * smoothstep(sun_size, sun_size + 0.0002, sun_dot);

	// Pod horyzontem: kolor dalekiego morza przechodzący w mgłę horyzontu.
	if (h < 0.0) {
		col = mix(horizon_color * 0.85, below_color, smoothstep(0.0, 0.25, -h));
	}
	if (h >= 0.0) {
		col += flash_color * flash * 0.35;
	}
	COLOR = col * exposure;
}
