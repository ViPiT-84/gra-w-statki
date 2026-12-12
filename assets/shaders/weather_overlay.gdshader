shader_type canvas_item;

// Warstwa pogody na ekranie (decyzja 014): smugi deszczu pochylone przez wiatr,
// czerwona, mroczna winieta końcówki bitwy i błysk pioruna. Widać ją z każdej kamery,
// także z mapy, gdzie deszcz w 3D byłby niewidoczny.

uniform float rain : hint_range(0.0, 1.0) = 0.0;
uniform float wind : hint_range(0.0, 1.0) = 0.0;
uniform float red : hint_range(0.0, 1.0) = 0.0;
uniform float dark : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
global uniform float sea_time;
#define now sea_time
uniform vec2 aspect = vec2(1.78, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

// Jedna warstwa kropli: siatka komórek, w każdej co najwyżej jedna smuga.
float rain_layer(vec2 uv, float scale, float speed, float density) {
	vec2 p = uv * vec2(scale, scale * 0.18);
	p.y += now * speed;
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float h = hash(cell);
	if (h > density) {
		return 0.0;
	}
	float x = hash(cell + 7.1) * 0.8 + 0.1;
	float width = 0.035;
	float line = smoothstep(width, 0.0, abs(f.x - x));
	float len = 0.35 + hash(cell + 3.3) * 0.5;
	float body = smoothstep(0.0, 0.08, f.y) * smoothstep(len, len - 0.25, f.y);
	return line * body;
}

void fragment() {
	vec2 uv = UV * aspect;
	// Wiatr pochyla smugi: przesunięcie x zależne od y.
	vec2 slanted = vec2(uv.x + uv.y * (0.12 + wind * 0.45), uv.y);
	float drops = 0.0;
	if (rain > 0.001) {
		drops += rain_layer(slanted, 70.0, 7.0, rain * 0.55) * 0.55;
		drops += rain_layer(slanted + 3.7, 42.0, 5.0, rain * 0.45) * 0.75;
		drops += rain_layer(slanted + 9.2, 24.0, 3.4, rain * 0.3);
	}
	vec2 c = UV - 0.5;
	float vignette = smoothstep(0.25, 0.85, length(c * vec2(1.0, 1.25)));

	vec3 col = vec3(0.0);
	float a = 0.0;
	// Mrok pogody: lekkie przyciemnienie brzegów kadru.
	a += vignette * dark * 0.35;
	// Czerwony klimat: pulsująca, krwista winieta i ledwie widoczny czerwony filtr.
	float pulse = 0.85 + 0.15 * sin(now * 1.6);
	vec3 blood = vec3(0.42, 0.02, 0.03);
	float red_a = red * (vignette * 0.55 * pulse + 0.08);
	col = mix(col, blood, red_a / max(a + red_a, 0.001));
	a += red_a;
	// Krople: jasnoszare smugi.
	vec3 drop_col = vec3(0.78, 0.82, 0.9);
	float drop_a = clamp(drops, 0.0, 1.0) * 0.32;
	col = mix(col, drop_col, drop_a / max(a + drop_a, 0.001));
	a += drop_a;
	// Piorun: krótki, chłodny błysk całego ekranu.
	vec3 flash_col = vec3(0.86, 0.9, 1.0);
	float flash_a = flash * 0.45;
	col = mix(col, flash_col, flash_a / max(a + flash_a, 0.001));
	a += flash_a;
	COLOR = vec4(col, clamp(a, 0.0, 0.85));
}
