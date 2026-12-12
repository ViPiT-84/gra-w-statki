class_name SignalFlags
extends Control
## Sznur flag Międzynarodowego Kodu Sygnałowego (decyzja 012). Domyślnie „STATKI”.
## Flagi łopoczą: każda jest siatką małych czworokątów przesuwanych falą sinusa,
## mocniej przy swobodnym końcu niż przy drzewcu.

const RED := Color("#d52b1e")
const BLUE := Color("#1f4e9c")
const YELLOW := Color("#f6c700")
const WHITE := Color("#f2efe6")
const BLACK := Color("#15191c")
const COLS := 12
const ROWS := 8

var word := "STATKI"
var flag_size := Vector2(38, 27)
var gap := 7.0
var wave := 1.0  # siła łopotania (0 = flagi nieruchome)
var _t := 0.0
var _since_draw := 0.0
# Wszystkie czworokąty flag w jednej siatce (wydanie 2.1): wcześniej każdy był osobnym
# poleceniem rysowania, czyli ok. 570 wywołań GPU na klatkę w samym menu.
var _mesh := ArrayMesh.new()
var _verts := PackedVector2Array()
var _colors := PackedColorArray()


func _init(p_word := "STATKI") -> void:
	word = p_word
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(word.length() * (flag_size.x + gap) + 12, flag_size.y + 16)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	# Łopotanie wygląda płynnie przy 30 klatkach; nie przeliczamy siatki w każdej klatce ekranu.
	_since_draw += delta
	if _since_draw >= 1.0 / 30.0:
		_since_draw = 0.0
		queue_redraw()


func _draw() -> void:
	var top := 5.0
	# Fał (linka), na której wiszą flagi.
	draw_line(Vector2(0, top), Vector2(custom_minimum_size.x, top + 2.0), Color("#5d6b75"), 1.5, true)
	_verts.clear()
	_colors.clear()
	for i in word.length():
		var x0 := 8.0 + i * (flag_size.x + gap)
		draw_line(Vector2(x0, top), Vector2(x0, top + 4.0), Color("#5d6b75"), 1.2, true)
		_draw_flag(word[i], Vector2(x0, top + 4.0), i)
	_mesh.clear_surfaces()
	if _verts.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_COLOR] = _colors
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	draw_mesh(_mesh, null)


func _draw_flag(letter: String, origin: Vector2, index: int) -> void:
	var cw := flag_size.x / COLS
	var rh := flag_size.y / ROWS
	for cx in COLS:
		for ry in ROWS:
			var u := (cx + 0.5) / COLS
			var v := (ry + 0.5) / ROWS
			var color := _pattern(letter, u, v)
			if color.a <= 0.0:
				continue
			var a := origin + _warp(Vector2(cx * cw, ry * rh), index)
			var b := origin + _warp(Vector2((cx + 1) * cw, ry * rh), index)
			var c := origin + _warp(Vector2((cx + 1) * cw, (ry + 1) * rh), index)
			var d := origin + _warp(Vector2(cx * cw, (ry + 1) * rh), index)
			# Cieniowanie fałd: jaśniej na grzbiecie fali, ciemniej w dolinie.
			var shade := sin(_t * 3.2 - u * 5.0 + index * 0.9) * 0.08 * wave * u
			var col := color.lightened(maxf(shade, 0.0)).darkened(maxf(-shade, 0.0))
			_verts.append_array(PackedVector2Array([a, b, c, a, c, d]))
			for k in 6:
				_colors.append(col)


func _warp(p: Vector2, index: int) -> Vector2:
	var u := p.x / flag_size.x
	var amp := 2.2 * wave * u
	return p + Vector2(-amp * 0.25 * (1.0 + sin(_t * 3.2 - u * 5.0 + index * 0.9)), amp * sin(_t * 3.2 - u * 5.0 + index * 0.9))


## Wzór flagi w punkcie (u, v), u od drzewca. Przezroczysty kolor = wycięcie (jaskółczy ogon).
static func _pattern(letter: String, u: float, v: float) -> Color:
	match letter:
		"S":
			return BLUE if absf(u - 0.5) < 0.2 and absf(v - 0.5) < 0.22 else WHITE
		"T":
			return RED if u < 1.0 / 3.0 else (WHITE if u < 2.0 / 3.0 else BLUE)
		"A":
			if u > 0.72 and absf(v - 0.5) < (u - 0.72) * 1.8:
				return Color(0, 0, 0, 0)
			return WHITE if u < 0.5 else BLUE
		"K":
			return YELLOW if u < 0.5 else BLUE
		"I":
			var d := Vector2((u - 0.5) * 1.4, v - 0.5).length()
			return BLACK if d < 0.24 else YELLOW
		"W":
			var e := maxf(absf(u - 0.5) * 2.0, absf(v - 0.5) * 2.0)
			return RED if e < 0.34 else (WHITE if e < 0.66 else BLUE)
		"N":
			var checker := (int(u * 4.0) + int(v * 4.0)) % 2 == 0
			return BLUE if checker else WHITE
		"Y":
			return YELLOW if int((u + v) * 5.0) % 2 == 0 else RED
		"G":
			return YELLOW if int(u * 6.0) % 2 == 0 else BLUE
		"R":
			return YELLOW if absf(u - 0.5) < 0.1 or absf(v - 0.5) < 0.12 else RED
		"P":
			return WHITE if absf(u - 0.5) < 0.2 and absf(v - 0.5) < 0.22 else BLUE
		"O":
			return RED if v < u else YELLOW
		"C":
			var band := int(v * 5.0)
			return [BLUE, WHITE, RED, WHITE, BLUE][clampi(band, 0, 4)]
		"Z":
			var du := u - 0.5
			var dv := v - 0.5
			if absf(du) > absf(dv):
				return YELLOW if du < 0.0 else RED
			return BLACK if dv < 0.0 else BLUE
	return WHITE
