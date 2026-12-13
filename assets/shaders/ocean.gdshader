shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Realistyczne morze (decyzja 003): fale Gerstnera, drobne zmarszczki z mapy normalnych,
// piana na grzbietach i przy kadłubach, pierścienie fal po strzałach,
// a na tym siatka dwóch plansz w kolorze bieli map morskich.
// Ocean 2.0 (wydanie 3.2, decyzja 023): sześć fal zamiast czterech, prześwit grzbietów pod
// słońce, odbicie nieba zależne od kąta (Fresnel), plamy koloru łamiące powtarzalność
// mapy normalnych i delikatny połysk słońca.

uniform vec4 deep_color : source_color = vec4(0.015, 0.075, 0.105, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.06, 0.24, 0.28, 1.0);
uniform vec4 foam_color : source_color = vec4(0.92, 0.95, 0.96, 1.0);
uniform vec4 grid_color : source_color = vec4(0.86, 0.91, 0.93, 1.0);
uniform vec4 scorch_color : source_color = vec4(0.05, 0.04, 0.03, 1.0);
uniform vec4 sss_color : source_color = vec4(0.10, 0.42, 0.40, 1.0);
uniform float sss_strength = 0.6;
uniform sampler2D ripple_normal_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ripple_normal_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_noise : filter_linear_mipmap, repeat_enable;

uniform float grid_opacity = 0.5;

uniform sampler2D mask_a : filter_linear, repeat_disable;
uniform sampler2D mask_b : filter_linear, repeat_disable;
uniform vec2 hover_a = vec2(-10.0);
uniform vec2 hover_b = vec2(-10.0);
uniform vec4 hover_color_a : source_color = vec4(1.0);
uniform vec4 hover_color_b : source_color = vec4(1.0);
// xy = pozycja świata (x, z), z = czas startu, w = siła.
uniform vec4 ripples[8];
uniform bool far_plane = false;
uniform float far_hole = 0.0; // połowa boku głównej wody (lokalnie)
varying vec2 local_xz;

#include "res://assets/shaders/sea.gdshaderinc"
// Krótsze nazwy wspólnego stanu morza w tym pliku.
#define now sea_time
#define wave_scale sea_waves
#define board_a_center sea_board_a
#define board_b_center sea_board_b
#define board_half sea_board_half

varying vec3 world_pos;
varying float crest;

// Jedna fala Gerstnera: kierunek, stromość, długość fali.
vec3 gerstner(vec4 wave, vec3 p, inout vec3 tangent, inout vec3 binormal, float t) {
	float steep = wave.z;
	float wl = wave.w;
	float k = TAU / wl;
	float c = sqrt(9.8 / k) * 0.35;
	vec2 d = normalize(wave.xy);
	float f = k * (dot(d, p.xz) - c * t);
	float a = steep / k;
	tangent += vec3(-d.x * d.x * steep * sin(f), d.x * steep * cos(f), -d.x * d.y * steep * sin(f));
	binormal += vec3(-d.x * d.y * steep * sin(f), d.y * steep * cos(f), -d.y * d.y * steep * sin(f));
	return vec3(d.x * a * cos(f), a * sin(f), d.y * a * cos(f));
}

float ripple_field(vec2 xz) {
	float r = 0.0;
	for (int i = 0; i < 8; i++) {
		vec4 rp = ripples[i];
		if (rp.w <= 0.0) { continue; }
		float age = now - rp.z;
		if (age < 0.0 || age > 3.0) { continue; }
		float d = distance(xz, rp.xy);
		float ring = exp(-pow((d - age * 2.4) * 2.6, 2.0)) * (1.0 - age / 3.0);
		r += ring * rp.w;
	}
	return r;
}

void vertex() {
	local_xz = VERTEX.xz;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 tangent = vec3(1.0, 0.0, 0.0);
	vec3 binormal = vec3(0.0, 0.0, 1.0);
	float t = now;
	vec3 offset = vec3(0.0);
	offset += gerstner(vec4(1.0, 0.3, 0.06 * wave_scale, 9.0), p, tangent, binormal, t);
	offset += gerstner(vec4(0.6, 1.0, 0.05 * wave_scale, 5.3), p, tangent, binormal, t);
	offset += gerstner(vec4(-0.4, 0.8, 0.04 * wave_scale, 3.1), p, tangent, binormal, t);
	offset += gerstner(vec4(0.9, -0.5, 0.03 * wave_scale, 1.9), p, tangent, binormal, t);
	offset += gerstner(vec4(-0.8, -0.3, 0.025 * wave_scale, 1.3), p, tangent, binormal, t);
	offset += gerstner(vec4(0.2, -1.0, 0.02 * wave_scale, 0.85), p, tangent, binormal, t);
	offset.y += ripple_field(p.xz) * 0.05;
	// Nad planszami fale są przygaszone: znaczniki (pierścień, krzyżyk, kropka) leżą tuż nad
	// wodą, a pełne fale w sztormie sięgały 0.3 i zalewały je. Przesunięcie w bok też gasimy,
	// żeby siatka nie pływała względem znaczników. Normalne zostają, więc woda dalej żyje.
	float wave_h = offset.y;
	offset *= sea_calm(p.xz);
	if (far_plane) {
		// Dalekie morze: bez przesunięć, sama mapa normalnych.
		offset = vec3(0.0);
		tangent = vec3(1.0, 0.0, 0.0);
		binormal = vec3(0.0, 0.0, 1.0);
	}
	VERTEX += offset;
	NORMAL = normalize(cross(binormal, tangent));
	world_pos = p + offset;
	crest = far_plane ? 0.0 : wave_h;
}

float grid_line(vec2 cell_uv, float width) {
	vec2 d = min(cell_uv, 1.0 - cell_uv);
	return 1.0 - smoothstep(0.0, width, min(d.x, d.y));
}

// Siatka jednej planszy; zwraca kolor do dodania i aktualizuje pianę/ślady.
vec3 board_overlay(vec2 xz, vec2 center, sampler2D mask, vec2 hover, vec4 hover_col, inout float foam, inout float scorch, inout float hover_fill, inout float board_tint) {
	vec2 local = xz - center + vec2(board_half);
	vec2 size = vec2(board_half * 2.0);
	vec2 fw = fwidth(local);
	vec3 add = vec3(0.0);
	// Piana przy kadłubach liczona także tuż poza planszą (miękka maska).
	vec2 uv = local / size;
	if (uv.x > -0.1 && uv.y > -0.1 && uv.x < 1.1 && uv.y < 1.1) {
		vec4 m = texture(mask, uv);
		scorch += smoothstep(0.25, 0.8, m.g);
	}
	if (local.x < 0.0 || local.y < 0.0 || local.x > size.x || local.y > size.y) {
		return add;
	}
	vec2 cell = floor(local);
	vec2 cell_uv = fract(local);
	// Szerokość linii w pikselach ekranu, żeby siatka była ostra w każdym widoku.
	vec2 dl = min(cell_uv, 1.0 - cell_uv) / max(fw, vec2(1e-4));
	float lines = 1.0 - smoothstep(0.6, 1.4, min(dl.x, dl.y));
	vec2 edge = min(local, size - local) / max(fw, vec2(1e-4));
	float border = 1.0 - smoothstep(1.2, 2.4, min(edge.x, edge.y));
	add += grid_color.rgb * (lines * grid_opacity + border);
	board_tint = 1.0;
	if (cell == hover) {
		float frame = grid_line(cell_uv, 0.07);
		add += hover_col.rgb * frame * 1.4;
		hover_fill = 0.22;
	}
	return add;
}

void fragment() {
	if (far_plane && max(abs(local_xz.x), abs(local_xz.y)) < far_hole) {
		discard;
	}
	vec2 xz = world_pos.xz;
	vec2 flow = vec2(now * 0.03, now * 0.018);
	vec3 n1 = texture(ripple_normal_a, xz * 0.09 + flow).rgb;
	vec3 n2 = texture(ripple_normal_b, xz * 0.21 - flow * 1.7).rgb;
	// Trzecia, duża skala: długie smugi wiatru, żeby daleka woda nie wyglądała jak kafelki.
	vec3 n3 = texture(ripple_normal_a, xz * 0.023 - flow * 0.4).rgb;
	NORMAL_MAP = normalize(mix(mix(n1, n2, 0.5), n3, 0.3));
	// W ciszy woda jest gładsza i odbija okręty jak lustro, w sztormie mocno pomarszczona.
	float rough_sea = clamp((wave_scale - 0.7) / 1.0, 0.0, 1.0);
	NORMAL_MAP_DEPTH = mix(0.2, 0.62, rough_sea * rough_sea);
	// Plamy koloru (wiatr i prądy) w skali kilkunastu pól.
	float patch = texture(foam_noise, xz * 0.012 + flow * 0.05).r;

	// Wysokość grzbietu względem siły fal (pogoda, decyzja 014): w sztormie fale są wyższe,
	// ale kolor wody i grzywacze nie zalewają planszy białymi plamami.
	float h = clamp(crest / max(wave_scale, 0.3) * 3.0 + 0.5, 0.0, 1.0);
	vec3 water = mix(deep_color.rgb, shallow_color.rgb, h);
	water *= mix(0.86, 1.12, patch);
	// Prześwit: cienkie grzbiety fal patrzone pod słońce świecą turkusem (jak światło w wodzie).
	vec3 view_dir = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 sun = normalize(sea_sun_dir);
	float toward_sun = pow(clamp(dot(-view_dir, vec3(sun.x, 0.0, sun.z) * 0.9 + vec3(0.0, 0.15, 0.0)), 0.0, 1.0), 3.0);
	float thin = smoothstep(0.45, 1.0, h);
	water += sss_color.rgb * sss_strength * thin * (0.08 + toward_sun) * clamp(sun.y * 2.0, 0.2, 1.0);
	// Fresnel: pod niskim kątem woda jest ciemniejsza w sobie, a odbicie nieba robi resztę.
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	water = mix(water, water * 0.55, fresnel * 0.6);

	// Drobne grzywacze tylko na najwyższych grzbietach; przy wietrze trochę więcej.
	float crest_foam = smoothstep(0.9, 1.0, h) * 0.6 * clamp(wave_scale, 0.6, 1.35);
	float foam = 0.0;
	float scorch = 0.0;
	float hover_fill = 0.0;
	float board_tint = 0.0;
	vec3 overlay = vec3(0.0);
	if (!far_plane) {
	overlay += board_overlay(xz, board_a_center, mask_a, hover_a, hover_color_a, foam, scorch, hover_fill, board_tint);
	overlay += board_overlay(xz, board_b_center, mask_b, hover_b, hover_color_b, foam, scorch, hover_fill, board_tint);
	}
	// Na planszach grzywacze słabsze: siatka i znaczniki muszą być czytelne w każdą pogodę.
	foam += crest_foam * (1.0 - clamp(board_tint, 0.0, 1.0) * 0.75);
	foam += ripple_field(xz) * 0.9;

	float noise = texture(foam_noise, xz * 0.35 + flow).r;
	float fine = texture(foam_noise, xz * 1.7 - flow * 2.0).r;
	float foam_amount = clamp(foam * smoothstep(0.55, 0.8, fine * 0.7 + noise * 0.3 + foam * 0.25), 0.0, 1.0);

	// Pole planszy lekko przyciemnione, żeby siatka i okręty odcinały się od morza.
	vec3 col = mix(water, water * 0.8, board_tint * 0.5);
	col = mix(col, foam_color.rgb, foam_amount);
	col = mix(col, scorch_color.rgb, clamp(scorch, 0.0, 1.0) * 0.55 * noise);
	col = mix(col, grid_color.rgb, hover_fill);
	ALBEDO = col;
	// Iskry słońca na drobnych zmarszczkach (Ocean 2.0): gładsza woda odbija okręty,
	// a błyski z najmniejszej skali fal zostają.
	vec2 tilt = (n2.rg - 0.5) * 1.1 + (n1.rg - 0.5) * 0.5;
	vec3 fine_n = normalize(vec3(tilt.x, 1.0, tilt.y));
	vec3 refl = reflect(-view_dir, fine_n);
	float glint = pow(clamp(dot(refl, sun), 0.0, 1.0), 400.0) * (1.0 - foam_amount) * (1.0 - board_tint * 0.6) * (1.0 - rough_sea);
	EMISSION = overlay * 0.9 + vec3(1.0, 0.95, 0.85) * glint * 4.0 * clamp(sun.y * 3.0, 0.0, 1.0);
	ROUGHNESS = mix(mix(0.04, 0.09, patch), 0.7, foam_amount);
	METALLIC = 0.0;
	SPECULAR = mix(0.55, 0.75, fresnel);
}
