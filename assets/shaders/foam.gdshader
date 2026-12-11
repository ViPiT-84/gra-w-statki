shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Piana przy burtach okrętu (decyzja 006). UV.x wzdłuż obwodu kadłuba,
// UV.y od burty (0) na zewnątrz (1), COLOR.a = siła piany (mocniej przy dziobie i rufie).

uniform vec4 foam_color : source_color = vec4(0.93, 0.96, 0.98, 1.0);
uniform float opacity = 1.0;
// Te same fale co w ocean.gdshader (czas i skala ustawia Ocean co klatkę),
// żeby piana unosiła się na wodzie zamiast znikać pod grzbietami fal.
uniform float now = 0.0;
uniform float wave_scale = 1.0;
uniform float water_y = 0.0;
// Wygaszanie piany pojedynczego okrętu (np. gdy idzie na dno).
instance uniform float fade = 1.0;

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
		p *= 2.03;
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

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = 0.0;
	h += wave_h(vec4(1.0, 0.3, 0.06 * wave_scale, 9.0), p.xz, now);
	h += wave_h(vec4(0.6, 1.0, 0.05 * wave_scale, 5.3), p.xz, now);
	h += wave_h(vec4(-0.4, 0.8, 0.04 * wave_scale, 3.1), p.xz, now);
	h += wave_h(vec4(0.9, -0.5, 0.03 * wave_scale, 1.9), p.xz, now);
	vec3 target = vec3(p.x, water_y + h + 0.01, p.z);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(target, 1.0)).xyz;
}

void fragment() {
	float v = UV.y;
	float s = COLOR.a;
	// Piana odpływa od burty i powoli się rozpada.
	vec2 p = vec2(UV.x * 26.0, v * 3.0 - now * 0.35);
	float n = fbm(p + vec2(now * 0.08, 0.0));
	float bubbles = smoothstep(0.38 + v * 0.25, 0.62 + v * 0.2, n);
	float lap = 0.5 + 0.5 * sin(now * 1.3 + UV.x * 9.0);
	float edge = pow(1.0 - v, 1.3) * (0.75 + 0.25 * lap);
	float near_hull = 1.0 - smoothstep(0.0, 0.2, v);
	float a = clamp(edge * (bubbles * 1.1 + near_hull * 0.7 + 0.12), 0.0, 1.0) * s * opacity * fade;
	ALBEDO = foam_color.rgb;
	ALPHA = a;
}
