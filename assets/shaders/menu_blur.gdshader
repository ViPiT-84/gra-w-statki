shader_type canvas_item;
// Tło menu (wydanie 4.2): w trakcie bitwy i po niej plansza pod menu jest rozmyta,
// żeby nie odciągała wzroku od przycisków. `amount` = 0 to sam półprzezroczysty granat
// jak dawniej, 1 to pełne rozmycie z tym samym przyciemnieniem.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.03, 0.05, 0.06, 0.35);
uniform float radius = 6.0;
uniform float lod = 3.0;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * radius;
	float l = lod * amount;
	// Mipmapa ekranu i 9 próbek wokół: miękkie rozmycie bez schodków.
	vec3 c = textureLod(screen_tex, SCREEN_UV, l).rgb * 0.25;
	c += textureLod(screen_tex, SCREEN_UV + vec2(px.x, 0.0), l).rgb * 0.125;
	c += textureLod(screen_tex, SCREEN_UV - vec2(px.x, 0.0), l).rgb * 0.125;
	c += textureLod(screen_tex, SCREEN_UV + vec2(0.0, px.y), l).rgb * 0.125;
	c += textureLod(screen_tex, SCREEN_UV - vec2(0.0, px.y), l).rgb * 0.125;
	c += textureLod(screen_tex, SCREEN_UV + px, l).rgb * 0.0625;
	c += textureLod(screen_tex, SCREEN_UV - px, l).rgb * 0.0625;
	c += textureLod(screen_tex, SCREEN_UV + vec2(px.x, -px.y), l).rgb * 0.0625;
	c += textureLod(screen_tex, SCREEN_UV + vec2(-px.x, px.y), l).rgb * 0.0625;
	vec4 blurred = vec4(mix(c, tint.rgb, tint.a + 0.1), 1.0);
	COLOR = mix(tint, blurred, amount);
}
