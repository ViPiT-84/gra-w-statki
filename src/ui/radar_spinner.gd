class_name RadarSpinner
extends Control
## Mały ekran radaru przy napisie tury (decyzja 013): kręci się, gdy ruch ma przeciwnik,
## żeby było widać, że gra „myśli”, a nie stoi.

const COLOR := Color("#56b4e9")

var _angle := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(22, 22)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_angle = fmod(_angle + delta * 4.0, TAU)
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - 1.0
	draw_circle(c, r, Color(COLOR, 0.12), true, -1.0, true)
	draw_arc(c, r, 0.0, TAU, 32, Color(COLOR, 0.7), 1.2, true)
	draw_arc(c, r * 0.5, 0.0, TAU, 24, Color(COLOR, 0.35), 1.0, true)
	# Smuga za wskazówką: kilka linii o malejącej jasności.
	for i in 8:
		var a := _angle - i * 0.12
		draw_line(c, c + Vector2(cos(a), sin(a)) * r, Color(COLOR, 0.9 - i * 0.11), 1.6 if i == 0 else 1.0, true)
	var blip := c + Vector2(cos(1.1), sin(1.1)) * r * 0.62
	var since := fmod(_angle - 1.1 + TAU, TAU)
	draw_circle(blip, 1.8, Color(Palette.ACCENT, clampf(1.0 - since / 2.5, 0.0, 1.0)), true, -1.0, true)
