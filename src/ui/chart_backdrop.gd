class_name ChartBackdrop
extends Control
## Tło paneli menu (decyzja 012): granatowa mapa morska zamiast płaskiej szarości.
## Gradient głębi, siatka południków i równoleżników, linie głębokości
## i róża wiatrów, która bardzo powoli się obraca.

const DEEP := Color("#0b1820")
const SHALLOW := Color("#13303d")
const GRID := Color(0.55, 0.75, 0.85, 0.06)
const CONTOUR := Color(0.55, 0.8, 0.9, 0.07)
const ROSE := Color(0.85, 0.75, 0.55, 0.13)

var rose_center := Vector2(0.78, 0.86)  # względem rozmiaru
var rose_radius := 150.0
## Gdy ustawione, tło co klatkę przyjmuje prostokąt tej kontrolki (np. panelu w kontenerze).
var follow: Control:
	set(v):
		follow = v
		if v:
			set_anchors_preset(Control.PRESET_TOP_LEFT)
var _angle := 0.0
var _since_draw := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_angle += delta * 0.03
	if follow:
		global_position = follow.global_position
		size = follow.size
		pivot_offset = follow.pivot_offset
		scale = follow.scale
		modulate.a = follow.modulate.a
	# Róża obraca się o 1,7° na sekundę: 10 odświeżeń na sekundę wystarcza (wydanie 2.1),
	# wcześniej całe tło z siatką i liniami głębokości rysowało się od nowa w każdej klatce.
	_since_draw += delta
	if _since_draw >= 0.1:
		_since_draw = 0.0
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([SHALLOW, SHALLOW.lerp(DEEP, 0.5), DEEP, DEEP.lerp(SHALLOW, 0.25)]))
	var step := 64.0
	var x := fmod(step * 0.5, step)
	while x < w:
		draw_line(Vector2(x, 0), Vector2(x, h), GRID, 1.0)
		x += step
	var y := step * 0.5
	while y < h:
		draw_line(Vector2(0, y), Vector2(w, y), GRID, 1.0)
		y += step
	# Linie głębokości: łagodne krzywe jak na mapie nawigacyjnej.
	for k in 4:
		var pts := PackedVector2Array()
		for i in 41:
			var t := i / 40.0
			pts.append(Vector2(t * w, h * (0.30 + k * 0.17) + sin(t * 5.0 + k * 1.7) * 26.0 + sin(t * 11.0 + k) * 9.0))
		draw_polyline(pts, CONTOUR, 1.2, true)
	_draw_rose(Vector2(w * rose_center.x, h * rose_center.y), rose_radius)


func _draw_rose(c: Vector2, r: float) -> void:
	draw_arc(c, r, 0.0, TAU, 72, ROSE, 1.2, true)
	draw_arc(c, r * 0.86, 0.0, TAU, 72, ROSE, 1.0, true)
	for i in 32:
		var a := _angle + i * TAU / 32.0
		var inner := r * (0.86 if i % 4 else 0.78)
		draw_line(c + Vector2(cos(a), sin(a)) * inner, c + Vector2(cos(a), sin(a)) * r, ROSE, 1.0, true)
	for i in 8:
		var a := _angle + i * TAU / 8.0 - PI / 2.0
		var length := r * (0.74 if i % 2 == 0 else 0.46)
		var tip := c + Vector2(cos(a), sin(a)) * length
		var side := Vector2(cos(a + PI / 2.0), sin(a + PI / 2.0)) * r * 0.07
		draw_colored_polygon(PackedVector2Array([c + side, tip, c - side]), ROSE)
