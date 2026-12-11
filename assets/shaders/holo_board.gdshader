shader_type spatial;
render_mode unshaded, cull_disabled;

// Holograficzna plansza: ciemna woda, siatka pól i podświetlenie celu.
uniform vec4 water_color : source_color = vec4(0.02, 0.08, 0.11, 1.0);
uniform vec4 line_color : source_color = vec4(0.36, 0.88, 0.90, 1.0);
uniform vec4 hover_color : source_color = vec4(0.36, 0.88, 0.90, 1.0);
uniform vec2 hover_cell = vec2(-10.0, -10.0);
uniform float board_size = 10.0;
uniform float line_strength = 0.55;
uniform float glow = 1.6;

float grid_line(vec2 cell_uv, float width) {
	vec2 d = min(cell_uv, 1.0 - cell_uv);
	return 1.0 - smoothstep(0.0, width, min(d.x, d.y));
}

void fragment() {
	vec2 p = UV * board_size;
	vec2 cell = floor(p);
	vec2 cell_uv = fract(p);

	// Delikatne „skanowanie” wody przesuwające się po planszy.
	float wave = sin(p.x * 1.7 + p.y * 0.9 + TIME * 1.2) * 0.5 + 0.5;
	float scan = smoothstep(0.96, 1.0, sin((p.y - TIME * 1.5) * 0.6) * 0.5 + 0.5);
	vec3 col = water_color.rgb * (0.85 + wave * 0.25) + line_color.rgb * scan * 0.06;

	float lines = grid_line(cell_uv, 0.035) * line_strength;
	vec2 edge = min(UV, 1.0 - UV) * board_size;
	float border = 1.0 - smoothstep(0.0, 0.06, min(edge.x, edge.y));
	col += line_color.rgb * (lines * 0.6 + border * glow);

	if (cell == hover_cell) {
		float frame = grid_line(cell_uv, 0.09);
		col += hover_color.rgb * (0.18 + frame * glow);
	}
	ALBEDO = col;
}
