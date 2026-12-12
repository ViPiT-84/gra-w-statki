class_name RankBadge
extends Control
## Naszywka stopnia (decyzja 015) rysowana wektorowo jak GameIcon: pagon w kolorze
## granatowym z galonami. Marynarze mają belki, oficerowie paski, admirałowie gwiazdy.

const NAVY := Color("#16294a")
const NAVY_EDGE := Color("#0b1424")

var rank := 0:
	set(v):
		rank = v
		queue_redraw()


func _init(p_rank := 0, px := 34) -> void:
	rank = p_rank
	custom_minimum_size = Vector2(px * 0.78, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	var w := size.x
	var h := size.y
	var board := PackedVector2Array([Vector2(w * 0.12, h * 0.98), Vector2(w * 0.12, h * 0.2), Vector2(w * 0.5, h * 0.02), Vector2(w * 0.88, h * 0.2), Vector2(w * 0.88, h * 0.98)])
	var shadow := PackedVector2Array()
	for p in board:
		shadow.append(p + Vector2(1.5, 1.5))
	draw_colored_polygon(shadow, GameIcon.SHADOW)
	draw_colored_polygon(board, NAVY)
	var outline := board.duplicate()
	outline.append(board[0])
	draw_polyline(outline, NAVY_EDGE, 1.5, true)
	draw_circle(Vector2(w * 0.5, h * 0.2), w * 0.07, GameIcon.GOLD_DARK)
	var gold := GameIcon.GOLD
	var left := w * 0.22
	var right := w * 0.78
	if rank <= 3:
		# Marynarze i podoficerowie: belki (0 = pusty pagon z kotwiczką).
		if rank == 0:
			draw_line(Vector2(w * 0.5, h * 0.45), Vector2(w * 0.5, h * 0.8), gold, 1.6)
			draw_arc(Vector2(w * 0.5, h * 0.68), w * 0.16, 0.3, PI - 0.3, 10, gold, 1.6)
		for i in rank:
			var y := h * (0.86 - i * 0.14)
			draw_line(Vector2(left, y), Vector2(right, y), gold, h * 0.06)
	elif rank <= 10:
		# Oficerowie: gruby pasek u dołu i cienkie paski nad nim (1..7).
		var stripes := rank - 3
		draw_line(Vector2(left, h * 0.88), Vector2(right, h * 0.88), gold, h * 0.09)
		for i in mini(stripes, 6):
			var y := h * (0.76 - i * 0.085)
			draw_line(Vector2(left, y), Vector2(right, y), gold, h * 0.04)
	else:
		# Admirałowie: szeroki galon i gwiazdy (1..4).
		draw_rect(Rect2(Vector2(left, h * 0.62), Vector2(right - left, h * 0.32)), gold)
		var stars := rank - 10
		for i in stars:
			var cy := h * (0.48 - i * 0.12)
			_star(Vector2(w * 0.5, cy), w * 0.13, gold)


func _star(c: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, color)
