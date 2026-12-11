class_name FeedFrame
extends Control
## Ramka „kamery dowódcy”: narożniki celownika i znacznik nagrywania.

func _draw() -> void:
	var r := Rect2(Vector2(48, 48), size - Vector2(96, 96))
	var l := 46.0
	var w := 3.0
	var c := Palette.HOLO
	for corner in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var sx := 1.0 if corner.x < size.x * 0.5 else -1.0
		var sy := 1.0 if corner.y < size.y * 0.5 else -1.0
		draw_line(corner, corner + Vector2(l * sx, 0), c, w)
		draw_line(corner, corner + Vector2(0, l * sy), c, w)
	var center := size * 0.5
	draw_arc(center, 34, 0, TAU, 48, Color(c, 0.6), 1.5)
	for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(center + d * 44, center + d * 64, Color(c, 0.6), 1.5)
