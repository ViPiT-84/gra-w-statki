shader_type canvas_item;
// Wizjer lornetki (widok strzału „Lornetka”): ostry obraz w okręgu, rozmyte
// i przygaszone tło dookoła oraz krótki rozbłysk przy strzale.
// Tło bierzemy z osobnej, szerszej kamery (`wide`, ćwierć rozdzielczości), więc przy
// przybliżeniu zmienia się tylko obraz w okręgu (wydanie 4.2.3).
uniform sampler2D screen: hint_screen_texture, filter_linear;
uniform sampler2D wide: filter_linear;
// Promień okręgu jako ułamek wysokości ekranu (płótno i bufor mogą mieć różne rozmiary).
uniform float radius = 0.44;
uniform float flash = 0.0;
// Przesunięcie wizjera przy wstrząsie, w ułamkach ekranu.
uniform vec2 shift = vec2(0.0);

void fragment() {
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float d = length((SCREEN_UV - 0.5 - shift) * vec2(aspect, 1.0));
	float m = smoothstep(radius - 0.002, radius + 0.007, d);
	vec3 b = vec3(0.0);
	vec2 texel = 1.0 / vec2(textureSize(wide, 0));
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			b += texture(wide, SCREEN_UV + vec2(float(x), float(y)) * texel * 2.4).rgb;
		}
	}
	b /= 25.0;
	b = mix(b, vec3(0.05, 0.07, 0.09), 0.2) * 0.85;
	vec3 s = texture(screen, SCREEN_UV).rgb;
	s *= 1.0 - smoothstep(radius * 0.72, radius, d) * 0.35;
	s = mix(s, vec3(1.0, 0.9, 0.7), flash * 0.45);
	COLOR = vec4(mix(s, b, m), 1.0);
}
