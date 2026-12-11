shader_type spatial;
render_mode unshaded, cull_front;

// Obrys sylwetki (akcent A4): powiększona kopia rysowana od tyłu.
uniform vec4 color : source_color = vec4(0.02, 0.04, 0.06, 1.0);
uniform float width = 0.035;

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = color.rgb;
}
