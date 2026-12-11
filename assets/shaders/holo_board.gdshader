shader_type spatial;
render_mode unshaded, cull_disabled;

// Holograficzna woda (decyzja 002, C2): fale, piana przy kadłubach,
// pierścienie po strzałach i ślady trafień, a na to siatka pól i podświetlenie celu.
uniform vec4 water_color : source_color = vec4(0.02, 0.08, 0.11, 1.0);
uniform vec4 deep_color : source_color = vec4(0.01, 0.03, 0.05, 1.0);
uniform vec4 line_color : source_color = vec4(0.36, 0.88, 0.90, 1.0);
uniform vec4 hover_color : source_color = vec4(0.36, 0.88, 0.90, 1.0);
uniform vec4 foam_color : source_color = vec4(0.75, 0.95, 1.0, 1.0);
uniform vec4 scorch_color : source_color = vec4(0.90, 0.40, 0.05, 1.0);
uniform vec2 hover_cell = vec2(-10.0, -10.0);
uniform float board_size = 10.0;
uniform float line_strength = 0.55;
uniform float glow = 1.6;
uniform float wave_height = 0.028;
// R = statek widoczny na polu (piana), G = ślad trafienia, B = ślad pudła.
uniform sampler2D cell_mask : filter_linear, repeat_disable;
// xy = środek pierścienia w UV, z = czas startu, w = siła (0 = pusty slot).
uniform vec4 ripples[8];
// Czas gry w sekundach (z Time.get_ticks_msec), wspólny z czasem startu pierścieni.
uniform float now = 0.0;

varying float v_wave;

float waves(vec2 p, float t) {
	float w = sin(dot(p, vec2(0.9, 0.4)) * 1.6 + t * 1.3) * 0.5;
	w += sin(dot(p, vec2(-0.5, 0.85)) * 2.3 + t * 1.7) * 0.3;
	w += sin(dot(p, vec2(0.2, -1.0)) * 4.1 + t * 2.4) * 0.2;
	return w;
}

float ripple_field(vec2 uv, float t) {
	float r = 0.0;
	for (int i = 0; i < 8; i++) {
		vec4 rp = ripples[i];
		if (rp.w <= 0.0) { continue; }
		float age = t - rp.z;
		if (age < 0.0 || age > 3.0) { continue; }
		float d = distance(uv, rp.xy) * board_size;
		float front = age * 2.2;
		float ring = exp(-pow((d - front) * 3.0, 2.0)) * (1.0 - age / 3.0);
		r += ring * rp.w;
	}
	return r;
}

void vertex() {
	vec2 p = UV * board_size;
	float w = waves(p, TIME) + ripple_field(UV, now);
	VERTEX.y += w * wave_height;
	v_wave = w;
}

float grid_line(vec2 cell_uv, float width) {
	vec2 d = min(cell_uv, 1.0 - cell_uv);
	return 1.0 - smoothstep(0.0, width, min(d.x, d.y));
}

void fragment() {
	vec2 p = UV * board_size;
	vec2 cell = floor(p);
	vec2 cell_uv = fract(p);

	// Kolor wody zależny od fal: grzbiety jaśniejsze, doliny głębsze.
	float crest = smoothstep(0.1, 0.9, v_wave * 0.5 + 0.5);
	vec3 col = mix(deep_color.rgb, water_color.rgb * 1.4, crest);
	float scan = smoothstep(0.96, 1.0, sin((p.y - TIME * 1.5) * 0.6) * 0.5 + 0.5);
	col += line_color.rgb * scan * 0.06;

	// Piana: miękka obwódka wokół pól zajętych przez widoczne kadłuby.
	vec4 mask = texture(cell_mask, UV);
	float near_ship = smoothstep(0.08, 0.35, mask.r) * (1.0 - smoothstep(0.55, 0.95, mask.r));
	float foam_noise = sin(p.x * 13.0 + TIME * 2.0) * sin(p.y * 11.0 - TIME * 1.6) * 0.5 + 0.5;
	col += foam_color.rgb * near_ship * (0.25 + foam_noise * 0.35);

	// Ślady: rozlana plama paliwa przy trafieniu, jasna smuga przy pudle.
	col = mix(col, scorch_color.rgb * 0.35, smoothstep(0.2, 0.8, mask.g) * 0.6);
	col += vec3(0.3, 0.6, 0.8) * smoothstep(0.3, 0.9, mask.b) * 0.08;

	// Pierścienie fal po strzałach.
	col += foam_color.rgb * ripple_field(UV, now) * 0.8;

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
