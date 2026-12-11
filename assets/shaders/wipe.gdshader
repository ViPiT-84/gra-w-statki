shader_type canvas_item;
// Przejście ekranów (decyzja 012): ukośne pasy przesuwane z opóźnieniem,
// granat i stal z cienką krawędzią w kolorze sygnałowego pomarańczu.

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 navy : source_color = vec4(0.043, 0.094, 0.125, 1.0);
uniform vec4 steel : source_color = vec4(0.086, 0.106, 0.125, 1.0);
uniform vec4 edge_color : source_color = vec4(1.0, 0.416, 0.075, 1.0);
uniform float stripes = 9.0;

void fragment() {
	vec2 uv = UV;
	// Pas wzdłuż przekątnej; każdy kolejny pas rusza trochę później.
	float band = floor((uv.y * 0.9 + uv.x * 0.25) * stripes);
	float delay = band / stripes * 0.35;
	float p = clamp((progress * 1.35 - delay), 0.0, 1.0);
	float x = uv.x + (uv.y - 0.5) * 0.18;
	float front = p * 1.25 - 0.1;
	if (x > front) {
		discard;
	}
	vec4 col = mod(band, 2.0) < 1.0 ? navy : steel;
	float edge = smoothstep(0.012, 0.0, front - x);
	COLOR = mix(col, edge_color, edge);
}
