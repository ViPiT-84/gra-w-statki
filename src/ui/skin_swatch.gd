class_name SkinSwatch
extends Control
## Próbka malowania (wydanie 1.6): sylwetka okrętu z boku w kolorach i wzorze malowania.

var data: Dictionary = {}
var dim := false


func _init(p_data: Dictionary = {}, w := 84, h := 40) -> void:
	data = p_data
	custom_minimum_size = Vector2(w, h)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _col(c: Color) -> Color:
	if not dim:
		return c
	var g := c.get_luminance() * 0.6 + 0.1
	return Color(g, g, g * 1.05)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var hull: Color = data.get("hull", Color("#6d7782"))
	var steel: Color = data.get("steel", hull)
	var pc: Color = data.get("pattern_color", hull)
	var anti: Color = data.get("antifoul", Color("#7c2f25"))
	var pattern := int(data.get("pattern", 0))
	draw_rect(Rect2(Vector2(0, h * 0.72), Vector2(w, h * 0.28)), Color("#0f3346"))
	var top := h * 0.5
	var water := h * 0.76
	var hull_pts := PackedVector2Array([Vector2(w * 0.03, top), Vector2(w * 0.97, top - 2), Vector2(w * 0.88, water), Vector2(w * 0.1, water)])
	draw_colored_polygon(hull_pts, _col(hull))
	# Wzór: pasy albo plamy, przycięte do sylwetki kadłuba (rysowane jako krótkie odcinki).
	if pattern == 1:
		for i in 8:
			var x := w * (0.08 + i * 0.11)
			draw_colored_polygon(PackedVector2Array([Vector2(x, top), Vector2(x + w * 0.05, top), Vector2(x - w * 0.02, water), Vector2(x - w * 0.07, water)]), _col(pc))
	elif pattern == 2:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 9:
			var p := Vector2(rng.randf_range(w * 0.12, w * 0.85), rng.randf_range(top + 1, water - 4))
			draw_rect(Rect2(p, Vector2(rng.randf_range(5, 11), rng.randf_range(3, 6))), _col(pc))
	draw_rect(Rect2(Vector2(w * 0.1, water - 2), Vector2(w * 0.78, 3)), _col(anti))
	# Nadbudówka, komin, wieże.
	draw_rect(Rect2(Vector2(w * 0.42, top - h * 0.2), Vector2(w * 0.18, h * 0.2)), _col(steel))
	draw_rect(Rect2(Vector2(w * 0.47, top - h * 0.36), Vector2(w * 0.06, h * 0.16)), _col(steel.darkened(0.25)))
	draw_rect(Rect2(Vector2(w * 0.2, top - h * 0.09), Vector2(w * 0.1, h * 0.09)), _col(steel))
	draw_rect(Rect2(Vector2(w * 0.7, top - h * 0.09), Vector2(w * 0.1, h * 0.09)), _col(steel))
	draw_line(Vector2(w * 0.3, top - h * 0.06), Vector2(w * 0.38, top - h * 0.08), _col(steel.darkened(0.3)), 1.5)
	var outline := hull_pts.duplicate()
	outline.append(hull_pts[0])
	draw_polyline(outline, GameIcon.INK, 1.2, true)
