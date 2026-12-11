shader_type canvas_item;

// Nakładka „kamery dowódcy”: linie skanowania, winieta i lekkie migotanie.
uniform float strength = 1.0;
uniform vec4 tint : source_color = vec4(0.36, 0.88, 0.90, 1.0);

void fragment() {
	float lines = sin(UV.y * 900.0) * 0.5 + 0.5;
	float vignette = smoothstep(0.35, 0.95, distance(UV, vec2(0.5)));
	float flicker = 0.92 + 0.08 * sin(TIME * 47.0);
	float a = (lines * 0.07 + vignette * 0.55) * strength * flicker;
	COLOR = vec4(mix(vec3(0.0), tint.rgb * 0.25, lines * 0.4), a);
}
