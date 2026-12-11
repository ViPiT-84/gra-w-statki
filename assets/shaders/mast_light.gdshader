shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

// Lampka na maszcie: zawsze zwrócona do kamery plamka światła z poświatą,
// błyskająca krótko co kilka sekund. Kolor, okres i faza są na lampkę (instance uniform),
// więc wszystkie okręty dzielą jeden materiał.

instance uniform vec4 light_color : source_color = vec4(1.0, 0.25, 0.2, 1.0);
instance uniform float period = 1.8;
instance uniform float phase = 0.0;
// 0 = błysk, 1 = światło stałe z lekkim migotaniem.
instance uniform float steady = 0.0;

void vertex() {
	// Billboard: obrót z kamery, pozycja i skala z okrętu.
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 c = UV - 0.5;
	float r = length(c) * 2.0;
	float core = smoothstep(0.3, 0.0, r);
	float halo = exp(-r * r * 6.0) * 0.7;
	float t = fract(TIME / period + phase);
	float blink = smoothstep(0.0, 0.03, t) * smoothstep(0.2, 0.08, t);
	float glow = mix(0.3 + blink * 1.4, 0.8 + 0.08 * sin(TIME * 9.0 + phase * 40.0), steady);
	vec3 col = light_color.rgb * (core * 3.0 + halo) * glow;
	ALBEDO = col;
	ALPHA = clamp(max(col.r, max(col.g, col.b)), 0.0, 1.0);
}
