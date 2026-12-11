class_name Pips
extends Control
## Rząd rombów poziomu lub ładunków (decyzja 012): pełne = zdobyte, puste = do kupienia.

var count := 0
var total := 0
var color := Palette.ACCENT
var pip := 9.0


func _init(p_count := 0, p_total := 0, p_color := Palette.ACCENT) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	set_value(p_count, p_total, p_color)


func set_value(p_count: int, p_total: int, p_color: Color = color) -> void:
	count = p_count
	total = p_total
	color = p_color
	custom_minimum_size = Vector2(maxi(total, 0) * (pip + 5.0), pip + 4.0)
	queue_redraw()


func _draw() -> void:
	for i in total:
		var c := Vector2(i * (pip + 5.0) + pip / 2.0 + 1.0, size.y / 2.0)
		var d := pip / 2.0
		var pts := PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)])
		if i < count:
			draw_colored_polygon(pts, color)
			pts.append(pts[0])
			draw_polyline(pts, color.lightened(0.35), 1.0, true)
		else:
			pts.append(pts[0])
			draw_polyline(pts, Color(color, 0.45), 1.2, true)
