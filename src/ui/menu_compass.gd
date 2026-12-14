class_name MenuCompass
extends Control
## Animowana róża wiatrów na rozmytym tle menu (wydanie 4.2.1, uwaga kierownika: „blur jest
## smutny, niech coś się dzieje”). Stoi po prawej od panelu menu, nad rozmytą planszą.
## Pierścień stopni się kręci, róża i igła kołyszą się jak na rozkołysanym okręcie,
## a wiązka namiaru obiega tarczę jak na radarze.

const GOLD := Color(0.95, 0.80, 0.52)
const STEEL := Color(0.62, 0.80, 0.90)
const ACCENT := Color(1.0, 0.42, 0.075)
const LETTERS := ["N", "E", "S", "W"]

## Lewa krawędź wolnego miejsca (prawy brzeg panelu menu), w pikselach.
var left_edge := 540.0
## Panel menu: róża stoi na środku miejsca po jego prawej stronie.
var panel: Control
var _t := 0.0
var _font: Font


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_font = get_theme_default_font()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or modulate.a <= 0.01:
		return
	_t += delta
	if panel:
		left_edge = panel.position.x + panel.size.x
	queue_redraw()


func _draw() -> void:
	var free_w := size.x - left_edge
	if free_w < 200.0:
		return
	var c := Vector2(left_edge + free_w * 0.5, size.y * 0.5)
	var r := minf(free_w * 0.36, size.y * 0.38)
	# Delikatna poświata pod tarczą, oddycha.
	var breathe := 0.5 + 0.5 * sin(_t * 0.8)
	for i in 6:
		var k := 1.0 - i / 6.0
		draw_circle(c, r * (0.3 + 0.9 * (1.0 - k)), Color(STEEL, 0.018 + 0.01 * breathe))
	# Zewnętrzny pierścień ze stopniami: obraca się powoli w prawo.
	var outer := _t * 0.05
	draw_arc(c, r * 1.12, 0.0, TAU, 128, Color(STEEL, 0.30), 1.5, true)
	draw_arc(c, r * 1.04, 0.0, TAU, 128, Color(STEEL, 0.18), 1.0, true)
	for i in 72:
		var a := outer + i * TAU / 72.0
		var inner := r * (1.06 if i % 2 else 1.02)
		if i % 6 == 0:
			inner = r * 0.98
		var d := Vector2(cos(a), sin(a))
		draw_line(c + d * inner, c + d * r * 1.12, Color(STEEL, 0.38 if i % 6 == 0 else 0.2), 1.0, true)
	# Wiązka namiaru obiega tarczę (jak radar), z zanikającym śladem.
	var sweep := _t * 0.9
	var trail := 22
	for i in trail:
		var a0 := sweep - i * 0.035
		var alpha := 0.16 * (1.0 - float(i) / trail)
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * r * 1.02,
			c + Vector2(cos(a0 - 0.035), sin(a0 - 0.035)) * r * 1.02]), Color(STEEL, alpha))
	draw_line(c, c + Vector2(cos(sweep), sin(sweep)) * r * 1.02, Color(STEEL, 0.45), 1.5, true)
	# Wewnętrzna róża z literami stron świata: północ zostaje u góry, róża tylko lekko się kołysze.
	var rose := sin(_t * 0.45) * 0.05
	draw_arc(c, r * 0.80, 0.0, TAU, 96, Color(GOLD, 0.30), 1.2, true)
	draw_arc(c, r * 0.72, 0.0, TAU, 96, Color(GOLD, 0.16), 1.0, true)
	for i in 16:
		var a := rose + i * TAU / 16.0 - PI / 2.0
		var length := r * (0.78 if i % 4 == 0 else (0.56 if i % 2 == 0 else 0.36))
		var width := r * (0.085 if i % 4 == 0 else 0.06)
		var tip := c + Vector2(cos(a), sin(a)) * length
		var side := Vector2(cos(a + PI / 2.0), sin(a + PI / 2.0)) * width
		var shade := 0.34 if i % 4 == 0 else 0.2
		# Każde ramię z dwóch połówek: jasnej i ciemnej, jak na mapach.
		draw_colored_polygon(PackedVector2Array([c, tip, c + side]), Color(GOLD, shade))
		draw_colored_polygon(PackedVector2Array([c, tip, c - side]), Color(GOLD, shade * 0.45))
	if _font:
		for i in 4:
			var a := rose + i * TAU / 4.0 - PI / 2.0
			var p := c + Vector2(cos(a), sin(a)) * r * 0.90
			var fs := int(r * 0.11)
			var s := _font.get_string_size(LETTERS[i], HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
			draw_string(_font, p - Vector2(s.x * 0.5, -s.y * 0.3), LETTERS[i], HORIZONTAL_ALIGNMENT_CENTER, -1, fs,
				Color(ACCENT if i == 0 else GOLD, 0.6 if i == 0 else 0.35))
	# Igła kompasu kołysze się wokół północy, jak na rozkołysanym okręcie.
	var needle := sin(_t * 0.7) * 0.22 + sin(_t * 1.9) * 0.05 - PI / 2.0
	var nd := Vector2(cos(needle), sin(needle))
	var ns := Vector2(-nd.y, nd.x) * r * 0.045
	draw_colored_polygon(PackedVector2Array([c + ns, c + nd * r * 0.62, c - ns]), Color(ACCENT, 0.55))
	draw_colored_polygon(PackedVector2Array([c + ns, c - nd * r * 0.62, c - ns]), Color(STEEL, 0.30))
	draw_circle(c, r * 0.05, Color(GOLD, 0.55))
	draw_circle(c, r * 0.025, Color(0.05, 0.08, 0.1, 0.9))
	# Fala namiaru: pierścień rozchodzi się od środka co kilka sekund.
	var ping := fmod(_t * 0.35, 1.0)
	draw_arc(c, r * 1.12 * ping, 0.0, TAU, 96, Color(STEEL, 0.22 * (1.0 - ping)), 2.0, true)
