class_name GameIcon
extends Control
## Ikony rysowane wektorowo (decyzja 012), bez plików graficznych. Styl „emaliowanej plakietki”:
## płaski kolor, ciemny kontur i przesunięty cień jak w druku z lekkim przesunięciem.
## Siatka rysunku to 24×24 jednostki, skalowana do rozmiaru kontrolki.

enum Kind { COIN, MEDAL, CANNON, SALVO, TORPEDO, ARMOR, STAR, LOCK, ANCHOR, SHIP, AIRSTRIKE, SONAR, EXIT, CHEST }

const INK := Color("#0b1014")
const SHADOW := Color(0.0, 0.0, 0.0, 0.45)
const GOLD := Color("#f2b541")
const GOLD_DARK := Color("#b8801c")
const SILVER := Color("#d9dfe4")
const SALVO_COLOR := Color("#ff6a13")
const TORPEDO_COLOR := Color("#2bb39a")
const STEEL := Color("#9aa7b1")
const AIRSTRIKE_COLOR := Color("#e8c547")
const SONAR_COLOR := Color("#56b4e9")
const FLAG_RED := Color("#d52b1e")
const FLAG_BLUE := Color("#1f4e9c")
const EXIT_COLOR := Color("#e8735a")

var kind: Kind = Kind.COIN
## Szara, przygaszona wersja (np. broń zablokowana, osiągnięcie niezdobyte).
var dim := false:
	set(v):
		dim = v
		queue_redraw()
var _shadow_pass := false


func _init(p_kind: Kind = Kind.COIN, px := 24) -> void:
	kind = p_kind
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


## Kolor ikony danej broni (pasek broni, Stocznia).
static func weapon_kind(weapon: String) -> Kind:
	match weapon:
		Weapons.SALVO:
			return Kind.SALVO
		Weapons.TORPEDO:
			return Kind.TORPEDO
		Weapons.AIRSTRIKE:
			return Kind.AIRSTRIKE
		Weapons.SONAR:
			return Kind.SONAR
	return Kind.CANNON


static func weapon_color(weapon: String) -> Color:
	match weapon:
		Weapons.SALVO:
			return SALVO_COLOR
		Weapons.TORPEDO:
			return TORPEDO_COLOR
		Weapons.AIRSTRIKE:
			return AIRSTRIKE_COLOR
		Weapons.SONAR:
			return SONAR_COLOR
	return SILVER


func _draw() -> void:
	var s := minf(size.x, size.y) / 24.0
	var origin := Vector2((size.x - 24.0 * s) / 2.0, (size.y - 24.0 * s) / 2.0)
	_shadow_pass = true
	draw_set_transform(origin + Vector2(1.3, 1.3) * s, 0.0, Vector2(s, s))
	_paint()
	_shadow_pass = false
	draw_set_transform(origin, 0.0, Vector2(s, s))
	_paint()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _c(color: Color) -> Color:
	if _shadow_pass:
		return SHADOW
	if dim:
		var g := color.get_luminance() * 0.6 + 0.12
		return Color(g, g, g * 1.05, color.a)
	return color


func _paint() -> void:
	match kind:
		Kind.COIN:
			_coin()
		Kind.MEDAL:
			_medal()
		Kind.CANNON:
			_cannon()
		Kind.SALVO:
			_salvo()
		Kind.TORPEDO:
			_torpedo()
		Kind.ARMOR:
			_armor()
		Kind.STAR:
			_star_badge()
		Kind.LOCK:
			_lock()
		Kind.ANCHOR:
			_anchor(Vector2(12, 12), 1.0, _c(SILVER))
		Kind.SHIP:
			_ship()
		Kind.AIRSTRIKE:
			_airstrike()
		Kind.SONAR:
			_sonar()
		Kind.EXIT:
			_exit()
		Kind.CHEST:
			_chest()


## Wyjście z gry (wydanie 2.3): znak zasilania, pierścień z przerwą u góry i kreska.
func _exit() -> void:
	draw_arc(Vector2(12, 13), 8.2, deg_to_rad(-55), deg_to_rad(235), 28, _c(INK), 4.6, true)
	draw_line(Vector2(12, 2.6), Vector2(12, 12.4), _c(INK), 4.6, true)
	draw_arc(Vector2(12, 13), 8.2, deg_to_rad(-55), deg_to_rad(235), 28, _c(EXIT_COLOR), 2.6, true)
	draw_line(Vector2(12, 3.4), Vector2(12, 11.6), _c(EXIT_COLOR), 2.6, true)


## Skrzynia (wydanie 2.5): drewniana skrzynia z okuciami i złotym zamkiem.
func _chest() -> void:
	var wood := Color("#8a5a2b")
	var wood_dark := Color("#5e3a1a")
	draw_rect(Rect2(2.5, 9.5, 19, 12), _c(INK))
	draw_colored_polygon(PackedVector2Array([Vector2(2.5, 10), Vector2(4, 4.5), Vector2(20, 4.5), Vector2(21.5, 10)]), _c(INK))
	draw_rect(Rect2(3.6, 10.6, 16.8, 9.8), _c(wood))
	draw_colored_polygon(PackedVector2Array([Vector2(3.8, 9.6), Vector2(5, 5.6), Vector2(19, 5.6), Vector2(20.2, 9.6)]), _c(wood_dark))
	for x in [6.0, 16.0]:
		draw_rect(Rect2(x, 5.6, 2.0, 14.8), _c(GOLD_DARK))
	draw_rect(Rect2(3.6, 9.6, 16.8, 1.6), _c(GOLD))
	draw_rect(Rect2(10.2, 8.6, 3.6, 4.6), _c(GOLD))
	if not _shadow_pass:
		draw_circle(Vector2(12, 10.8), 0.8, INK)


func _coin() -> void:
	draw_circle(Vector2(12, 12), 10.5, _c(INK), true, -1.0, true)
	draw_circle(Vector2(12, 12), 9.3, _c(GOLD), true, -1.0, true)
	draw_arc(Vector2(12, 12), 7.2, 0.0, TAU, 32, _c(GOLD_DARK), 1.2, true)
	if not _shadow_pass:
		_anchor(Vector2(12, 12.3), 0.52, _c(GOLD_DARK))
		draw_arc(Vector2(12, 12), 9.0, deg_to_rad(200), deg_to_rad(250), 8, Color(1, 1, 1, 0.55), 1.2, true)


func _anchor(c: Vector2, k: float, color: Color) -> void:
	var w := 2.2 * k * 1.6
	draw_line(c + Vector2(0, -8) * k, c + Vector2(0, 8) * k, color, w, true)
	draw_line(c + Vector2(-4.5, -4) * k, c + Vector2(4.5, -4) * k, color, w, true)
	draw_arc(c + Vector2(0, -9.5) * k, 2.2 * k, 0.0, TAU, 12, color, w * 0.8, true)
	draw_arc(c + Vector2(0, 1.5) * k, 7.0 * k, deg_to_rad(20), deg_to_rad(160), 14, color, w, true)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-8.4, 2.5) * k, c + Vector2(-5.2, 5.2) * k, c + Vector2(-8.8, 6.4) * k]), color)
	draw_colored_polygon(PackedVector2Array([c + Vector2(8.4, 2.5) * k, c + Vector2(5.2, 5.2) * k, c + Vector2(8.8, 6.4) * k]), color)


func _medal() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(5, 1), Vector2(10.5, 1), Vector2(14, 11), Vector2(9, 12)]), _c(FLAG_BLUE))
	draw_colored_polygon(PackedVector2Array([Vector2(13.5, 1), Vector2(19, 1), Vector2(15, 12), Vector2(10, 11)]), _c(FLAG_RED))
	draw_circle(Vector2(12, 15.5), 7.6, _c(INK), true, -1.0, true)
	draw_circle(Vector2(12, 15.5), 6.4, _c(GOLD), true, -1.0, true)
	draw_colored_polygon(_star_points(Vector2(12, 15.8), 4.6, 1.9), _c(GOLD_DARK))


func _cannon() -> void:
	var barrel := PackedVector2Array([Vector2(3, 13), Vector2(19.5, 5.5), Vector2(21, 9), Vector2(5, 17)])
	draw_colored_polygon(_grow(barrel, 1.2), _c(INK))
	draw_colored_polygon(barrel, _c(STEEL))
	draw_circle(Vector2(8, 17), 5.2, _c(INK), true, -1.0, true)
	draw_circle(Vector2(8, 17), 4.0, _c(Color("#8a5a32")), true, -1.0, true)
	draw_circle(Vector2(8, 17), 1.3, _c(INK), true, -1.0, true)
	if not _shadow_pass:
		draw_circle(Vector2(21.5, 4.0), 1.4, _c(SALVO_COLOR), true, -1.0, true)


func _salvo() -> void:
	var cells := [Vector2(9, 2), Vector2(2, 9), Vector2(9, 9), Vector2(16, 9), Vector2(9, 16)]
	for i in cells.size():
		var p: Vector2 = cells[i]
		draw_rect(Rect2(p - Vector2(0.8, 0.8), Vector2(7.6, 7.6)), _c(INK), true)
		draw_rect(Rect2(p, Vector2(6, 6)), _c(SALVO_COLOR if i == 2 else Color("#ffb37a")), true)


func _torpedo() -> void:
	var body := Rect2(Vector2(4, 9.5), Vector2(14, 5))
	draw_rect(body.grow(1.1), _c(INK), true)
	draw_circle(Vector2(18, 12), 3.6, _c(INK), true, -1.0, true)
	draw_rect(body, _c(TORPEDO_COLOR), true)
	draw_circle(Vector2(18, 12), 2.5, _c(TORPEDO_COLOR), true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(4, 12), Vector2(1, 8), Vector2(2.5, 12), Vector2(1, 16)]), _c(INK))
	if not _shadow_pass:
		draw_line(Vector2(9, 9.5), Vector2(9, 14.5), _c(Color("#156b5b")), 1.0)
		for i in 3:
			var y := 19.5 + i * 1.6
			draw_line(Vector2(3 + i * 3, y), Vector2(9 + i * 3, y), _c(Color(0.75, 0.9, 1.0, 0.7 - i * 0.18)), 1.0, true)


func _airstrike() -> void:
	# Sylwetka samolotu z góry i dwie spadające bomby.
	var plane := PackedVector2Array([Vector2(12, 1.5), Vector2(13.4, 6), Vector2(22, 9.5), Vector2(22, 11), Vector2(13.4, 10), Vector2(13, 14), Vector2(16, 16), Vector2(16, 17), Vector2(12, 16.2), Vector2(8, 17), Vector2(8, 16), Vector2(11, 14), Vector2(10.6, 10), Vector2(2, 11), Vector2(2, 9.5), Vector2(10.6, 6)])
	draw_colored_polygon(_grow(plane, 1.1), _c(INK))
	draw_colored_polygon(plane, _c(AIRSTRIKE_COLOR))
	for p in [Vector2(5.5, 19.5), Vector2(18.5, 19.5)]:
		draw_circle(p, 2.1, _c(INK), true, -1.0, true)
		draw_circle(p, 1.3, _c(STEEL), true, -1.0, true)


func _sonar() -> void:
	draw_circle(Vector2(12, 12), 10.5, _c(INK), true, -1.0, true)
	draw_circle(Vector2(12, 12), 9.4, _c(Color("#0f3346")), true, -1.0, true)
	for r in [3.2, 6.0, 8.6]:
		draw_arc(Vector2(12, 12), r, 0.0, TAU, 28, _c(Color(SONAR_COLOR, 0.8)), 1.0, true)
	draw_line(Vector2(12, 12), Vector2(19, 6), _c(SONAR_COLOR), 1.6, true)
	if not _shadow_pass:
		draw_circle(Vector2(16, 15), 1.5, _c(Palette.HIT), true, -1.0, true)


func _armor() -> void:
	var shield := PackedVector2Array([Vector2(12, 1.5), Vector2(21, 4.5), Vector2(20, 13), Vector2(12, 22.5), Vector2(4, 13), Vector2(3, 4.5)])
	draw_colored_polygon(_grow(shield, 1.3), _c(INK))
	draw_colored_polygon(shield, _c(Palette.ARMOR))
	if not _shadow_pass:
		var inner := PackedVector2Array([Vector2(12, 4.2), Vector2(18.4, 6.4), Vector2(17.6, 12.6), Vector2(12, 19.4)])
		draw_colored_polygon(inner, _c(Color("#e3a6c8")))
		for p in [Vector2(6.5, 6.5), Vector2(17.5, 6.5), Vector2(12, 17)]:
			draw_circle(p, 1.1, _c(INK), true, -1.0, true)


func _star_badge() -> void:
	var pts := _star_points(Vector2(12, 12.5), 11.0, 4.8)
	draw_colored_polygon(_grow(pts, 1.2), _c(INK))
	draw_colored_polygon(pts, _c(GOLD))
	if not _shadow_pass:
		draw_colored_polygon(_star_points(Vector2(12, 12.5), 5.5, 2.4), _c(Color("#ffd98a")))


func _lock() -> void:
	draw_arc(Vector2(12, 10), 5.0, PI, TAU, 16, _c(INK), 4.4, true)
	draw_arc(Vector2(12, 10), 5.0, PI, TAU, 16, _c(STEEL), 2.4, true)
	draw_rect(Rect2(Vector2(4.8, 9.8), Vector2(14.4, 11.4)), _c(INK), true)
	draw_rect(Rect2(Vector2(6, 11), Vector2(12, 9)), _c(Color("#6b7680")), true)
	if not _shadow_pass:
		draw_circle(Vector2(12, 14.6), 1.6, _c(INK), true, -1.0, true)
		draw_line(Vector2(12, 15), Vector2(12, 18), _c(INK), 1.4)


func _ship() -> void:
	var hull := PackedVector2Array([Vector2(1, 13), Vector2(23, 13), Vector2(20, 19), Vector2(4, 19)])
	draw_colored_polygon(_grow(hull, 1.1), _c(INK))
	draw_colored_polygon(hull, _c(STEEL))
	draw_rect(Rect2(Vector2(8, 8), Vector2(8, 5)), _c(INK), true)
	draw_rect(Rect2(Vector2(9, 9), Vector2(6, 4)), _c(SILVER), true)
	draw_rect(Rect2(Vector2(11, 4), Vector2(2.4, 5)), _c(INK), true)


static func _star_points(c: Vector2, outer: float, inner: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var r := outer if i % 2 == 0 else inner
		var a := -PI / 2.0 + i * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


## Powiększa wielokąt wypukły od środka ciężkości (kontur pod kształtem).
static func _grow(pts: PackedVector2Array, by: float) -> PackedVector2Array:
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + (p - c).normalized() * by)
	return out
