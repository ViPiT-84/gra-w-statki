class_name CommanderPortrait
extends Control
## Portret dowódcy (wydanie 1.5) rysowany wektorowo: medalion w kolorze specjalności,
## mundur z pagonami, czapka z białym denkiem i złotym otokiem. Bez plików graficznych.

const SKIN := [Color("#e8b896"), Color("#d39c76"), Color("#f0c8a8"), Color("#c98d68"), Color("#e2ae8a")]

var data: Dictionary = {}
var dim := false:
	set(v):
		dim = v
		queue_redraw()


func _init(p_data: Dictionary = {}, px := 56) -> void:
	data = p_data
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _c(color: Color) -> Color:
	if not dim:
		return color
	var g := color.get_luminance() * 0.6 + 0.1
	return Color(g, g, g * 1.05, color.a)


func _draw() -> void:
	var s := minf(size.x, size.y) / 48.0
	draw_set_transform(Vector2((size.x - 48.0 * s) / 2.0, (size.y - 48.0 * s) / 2.0), 0.0, Vector2(s, s))
	var accent: Color = data.get("color", Palette.ACCENT)
	var idx := absi(hash(str(data.get("id", "")))) % SKIN.size()
	draw_circle(Vector2(24, 24), 23.5, _c(GameIcon.INK), true, -1.0, true)
	draw_circle(Vector2(24, 24), 22, _c(Color("#0f2533")), true, -1.0, true)
	draw_arc(Vector2(24, 24), 22, 0.0, TAU, 40, _c(accent), 2.2, true)
	# Mundur i kołnierz.
	var coat := PackedVector2Array([Vector2(7, 46), Vector2(9, 37), Vector2(17, 33), Vector2(31, 33), Vector2(39, 37), Vector2(41, 46)])
	draw_colored_polygon(coat, _c(RankBadge.NAVY))
	draw_colored_polygon(PackedVector2Array([Vector2(19, 33), Vector2(24, 40), Vector2(29, 33)]), _c(Color("#f2f2f2")))
	draw_line(Vector2(10, 37.5), Vector2(16, 35), _c(GameIcon.GOLD), 2.0, true)
	draw_line(Vector2(32, 35), Vector2(38, 37.5), _c(GameIcon.GOLD), 2.0, true)
	# Szyja i głowa.
	draw_rect(Rect2(Vector2(21, 28), Vector2(6, 6)), _c(SKIN[idx].darkened(0.1)))
	draw_circle(Vector2(24, 22), 8.2, _c(SKIN[idx]), true, -1.0, true)
	draw_circle(Vector2(21, 22.5), 0.9, _c(GameIcon.INK), true, -1.0, true)
	draw_circle(Vector2(27, 22.5), 0.9, _c(GameIcon.INK), true, -1.0, true)
	draw_line(Vector2(22, 26.4), Vector2(26, 26.4), _c(SKIN[idx].darkened(0.35)), 1.0, true)
	# Czapka: denko, otok, daszek.
	draw_colored_polygon(PackedVector2Array([Vector2(13, 16), Vector2(16, 10), Vector2(32, 10), Vector2(35, 16)]), _c(Color("#f4f4f2")))
	draw_rect(Rect2(Vector2(15, 15), Vector2(18, 3.6)), _c(Color("#1b1f2a")))
	draw_line(Vector2(15, 16.8), Vector2(33, 16.8), _c(GameIcon.GOLD), 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(16, 18.6), Vector2(32, 18.6), Vector2(29, 20.6), Vector2(19, 20.6)]), _c(GameIcon.INK))
	draw_circle(Vector2(24, 15.5), 1.6, _c(GameIcon.GOLD), true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
