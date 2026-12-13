// Wspólny stan morza (wydanie 2.1): czas, siła fal i położenie plansz jako globalne
// parametry shaderów. Ocean ustawia je raz na klatkę jednym wywołaniem, zamiast
// wpisywać ten sam czas osobno do każdego materiału (woda, piana, ropa, niebo, deszcz).
global uniform float sea_time;
global uniform float sea_waves;
global uniform vec2 sea_board_a;
global uniform vec2 sea_board_b;
global uniform float sea_board_half;
global uniform float sea_board_calm;
// Kierunek DO słońca (wydanie 3.2): prześwit fal pod światło i blask na wodzie.
global uniform vec3 sea_sun_dir;

// 1 nad planszą i w pasie 0.6 wokół niej, dalej łagodnie do 0 (bez schodka na wodzie).
float sea_board_weight(vec2 xz, vec2 center) {
	vec2 d = abs(xz - center) - vec2(sea_board_half + 0.6);
	return 1.0 - smoothstep(0.0, 1.6, max(d.x, d.y));
}

// Mnożnik fal w punkcie: nad planszami spokojniej (decyzja 016), żeby fale nie zakrywały znaczników.
float sea_calm(vec2 xz) {
	float on_board = max(sea_board_weight(xz, sea_board_a), sea_board_weight(xz, sea_board_b));
	return mix(1.0, sea_board_calm, on_board);
}

float sea_wave_h(vec4 wave, vec2 xz, float t) {
	float k = TAU / wave.w;
	float c = sqrt(9.8 / k) * 0.35;
	vec2 d = normalize(wave.xy);
	return wave.z / k * sin(k * (dot(d, xz) - c * t));
}

// Wysokość wody w punkcie: te same sześć fal co w ocean.gdshader, z wyciszeniem nad planszami.
float sea_height(vec2 xz) {
	float h = 0.0;
	h += sea_wave_h(vec4(1.0, 0.3, 0.06 * sea_waves, 9.0), xz, sea_time);
	h += sea_wave_h(vec4(0.6, 1.0, 0.05 * sea_waves, 5.3), xz, sea_time);
	h += sea_wave_h(vec4(-0.4, 0.8, 0.04 * sea_waves, 3.1), xz, sea_time);
	h += sea_wave_h(vec4(0.9, -0.5, 0.03 * sea_waves, 1.9), xz, sea_time);
	h += sea_wave_h(vec4(-0.8, -0.3, 0.025 * sea_waves, 1.3), xz, sea_time);
	h += sea_wave_h(vec4(0.2, -1.0, 0.02 * sea_waves, 0.85), xz, sea_time);
	return h * sea_calm(xz);
}
