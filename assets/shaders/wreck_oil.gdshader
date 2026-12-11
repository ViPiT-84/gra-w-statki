shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

// Miejsce zatonięcia (decyzja 007): plama ropy z tęczowym połyskiem i pływające szczątki.
// Unosi się na tych samych falach co ocean (czas i skalę fal ustawia Ocean).

uniform float now = 0.0;
uniform float wave_scale = 1.0;
uniform float water_y = 0.0;
// Rozlewanie się plamy po zatonięciu (0 → 1).
instance uniform float spread = 1.0;
instance uniform float seed = 0.0;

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
		p *= 2.07;
		a *= 0.5;
	}
	return v;
}

float wave_h(vec4 wave, vec2 xz, float t) {
	float k = TAU / wave.w;
	float c = sqrt(9.8 / k) * 0.35;
	vec2 d = normalize(wave.xy);
	return wave.z / k * sin(k * (dot(d, xz) - c * t));
}

varying vec2 obj;

void vertex() {
	obj = VERTEX.xz;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = 0.0;
	h += wave_h(vec4(1.0, 0.3, 0.06 * wave_scale, 9.0), p.xz, now);
	h += wave_h(vec4(0.6, 1.0, 0.05 * wave_scale, 5.3), p.xz, now);
	h += wave_h(vec4(-0.4, 0.8, 0.04 * wave_scale, 3.1), p.xz, now);
	h += wave_h(vec4(0.9, -0.5, 0.03 * wave_scale, 1.9), p.xz, now);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p.x, water_y + h + 0.012, p.z, 1.0)).xyz;
}

vec3 hue(float h) {
	return clamp(abs(fract(h + vec3(0.0, 0.67, 0.33)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	vec2 uv = UV - 0.5;
	vec2 q = uv * 4.0 + seed * 17.3;
	float warp = fbm(q + vec2(now * 0.03, 0.0));
	float d = length(uv * vec2(1.0, 1.0)) * 2.0 / max(spread, 0.001);
	float blob = 1.0 - smoothstep(0.55, 0.95, d + (warp - 0.5) * 0.55);
	// Cienkie warstwy ropy mienią się kolorami zależnie od grubości i kąta patrzenia.
	float thick = fbm(q * 2.3 - now * 0.02);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 sheen = hue(thick * 1.6 + fres * 0.5 + seed) * 0.35;
	vec3 col = vec3(0.012, 0.014, 0.016) + sheen * smoothstep(0.35, 0.75, thick) * (0.4 + fres);
	float alpha = blob * 0.82;
	// Szczątki: drobne ciemne deski i skrzynki dryfujące w plamie.
	vec2 cell = floor(obj * 6.0 + seed * 3.0);
	vec2 f = fract(obj * 6.0 + seed * 3.0) - 0.5;
	float r = hash(cell + seed);
	float ang = r * 6.283;
	vec2 rf = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * f;
	float plank = step(abs(rf.x), 0.28) * step(abs(rf.y), 0.06) * step(0.7, r) * step(d, 0.8);
	col = mix(col, vec3(0.16, 0.11, 0.07) * (0.7 + 0.6 * hash(cell * 1.7)), plank);
	alpha = max(alpha, plank * 0.95 * smoothstep(0.0, 0.4, spread));
	ALBEDO = col;
	ROUGHNESS = mix(0.04, 0.8, plank);
	SPECULAR = 0.9;
	METALLIC = 0.0;
	ALPHA = alpha;
}
