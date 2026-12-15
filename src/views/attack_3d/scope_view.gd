class_name ScopeView
extends CanvasLayer
## Wizjer lornetki dla widoku strzału „Lornetka”: rozmyte tło wokół okręgu (shader
## `scope.gdshader`), podziałka, znacznik celu i odczyty po bokach. Tylko rysuje;
## o stanie decyduje AttackDirector.
## Od 4.2.3 przybliża się tylko obraz w okręgu: tło wokół rysuje osobna kamera `wide_cam`
## w małym podglądzie (ćwierć rozdzielczości, i tak jest rozmyte), która zostaje w miejscu,
## gdy kamera główna dalej najeżdża na cel.

enum Phase { AIMING, LOCKED, FIRE, HIT, MISS, SUNK, ARMOR }

const STATUS := {
	Phase.AIMING: "NAMIERZANIE", Phase.LOCKED: "CEL ZABLOKOWANY", Phase.FIRE: "OGNIA!",
	Phase.HIT: "TRAFIONY!", Phase.MISS: "PUDŁO", Phase.SUNK: "ZATOPIONY!", Phase.ARMOR: "PANCERZ WYTRZYMAŁ",
}

## Promień okręgu jako ułamek wysokości ekranu.
var radius := 0.44:
	set(v):
		radius = v
		_mat.set_shader_parameter("radius", v)
		_reticle.queue_redraw()
var flash := 0.0:
	set(v):
		flash = v
		_mat.set_shader_parameter("flash", v)

## Widoczność podziałki i odczytów (0..1) przy przejściach z mapy i do mapy.
var fade := 1.0:
	set(v):
		fade = v
		_reticle.modulate.a = v
var _mat: ShaderMaterial
var _reticle: Reticle
var _wide: SubViewport
## Kamera tła wokół wizjera (świat 3D wspólny z główną).
var wide_cam: Camera3D


func _init() -> void:
	layer = 40
	visible = false
	var blur := ColorRect.new()
	blur.set_anchors_preset(Control.PRESET_FULL_RECT)
	blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://assets/shaders/scope.gdshader")
	blur.material = _mat
	add_child(blur)
	_wide = SubViewport.new()
	_wide.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_wide.size = Vector2i(320, 180)
	add_child(_wide)
	wide_cam = Camera3D.new()
	wide_cam.near = 0.05
	wide_cam.far = 4000.0
	_wide.add_child(wide_cam)
	_mat.set_shader_parameter("wide", _wide.get_texture())
	_reticle = Reticle.new()
	add_child(_reticle)


## Rozpoczyna nowe ujęcie: pole celu, odległość i namiar do odczytów.
func begin(cell_name: String, range_m: int, bearing: int) -> void:
	_reticle.cell_name = cell_name
	_reticle.range_m = range_m
	_reticle.bearing = bearing
	_reticle.phase = Phase.AIMING
	_reticle.lock = 0.0
	_reticle.progress = 0.0
	_reticle.show_target = false
	_reticle.pop = 0.0
	flash = 0.0
	fade = 1.0
	set_shake(Vector2.ZERO)
	var vs := get_viewport().get_visible_rect().size
	_wide.size = Vector2i(maxi(64, int(vs.x / 4.0)), maxi(36, int(vs.y / 4.0)))
	_wide.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	visible = true


func finish() -> void:
	visible = false
	flash = 0.0
	if _wide:
		_wide.render_target_update_mode = SubViewport.UPDATE_DISABLED


func set_state(phase: Phase, progress: float, lock: float, zoom: float, reticle: float) -> void:
	_reticle.phase = phase
	_reticle.progress = progress
	_reticle.lock = lock
	_reticle.zoom = zoom
	_reticle.reticle = reticle
	_reticle.queue_redraw()


func set_target(screen_pos: Vector2, shown: bool) -> void:
	_reticle.target_px = screen_pos
	_reticle.show_target = shown
	_reticle.queue_redraw()


func set_pop(pop: float) -> void:
	_reticle.pop = pop
	_reticle.queue_redraw()


## Wstrząs: wizjer (okrąg rozmycia, podziałka i odczyty) przesuwa się o `px` pikseli.
func set_shake(px: Vector2) -> void:
	_reticle.shake = px
	_reticle.queue_redraw()
	var vs := _reticle.get_viewport_rect().size
	_mat.set_shader_parameter("shift", px / vs if vs.x > 0 else Vector2.ZERO)


func phase() -> Phase:
	return _reticle.phase


class Reticle extends Control:
	var reticle := 1.0
	var target_px := Vector2.ZERO
	var show_target := false
	var lock := 0.0
	var progress := 0.0
	var zoom := 1.0
	var phase: int = Phase.AIMING
	var cell_name := ""
	var range_m := 0
	var bearing := 0
	var pop := 0.0
	var shake := Vector2.ZERO
	var _font: Font
	var _font_bold: Font
	var _k := 1.0

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_font = load("res://assets/fonts/Barlow-SemiBold.ttf")
		_font_bold = load("res://assets/fonts/BarlowCondensed-Bold.ttf")

	func _text(pos: Vector2, s: String, fs: float, col: Color, align := 0, bold := false) -> void:
		var f := _font_bold if bold else _font
		var px := int(fs * _k)
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if align == 1:
			pos.x -= w * 0.5
		elif align == 2:
			pos.x -= w
		draw_string(f, pos + Vector2(1.5, 1.5) * _k, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0, 0, 0, col.a * 0.55))
		draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

	func _draw() -> void:
		var vs := get_viewport_rect().size
		_k = vs.y / 900.0
		var k := _k
		var c := vs * 0.5 + shake
		var r: float = (get_parent() as ScopeView).radius * vs.y
		# Oprawa soczewki.
		draw_arc(c, r + 3 * k, 0, TAU, 160, Color(0.08, 0.09, 0.1, 0.9), 6 * k, true)
		draw_arc(c, r + 7 * k, 0, TAU, 160, Color(0.6, 0.66, 0.7, 0.25), 1.5 * k, true)
		# Podziałka milowa.
		var ink := Color(0.04, 0.06, 0.07, 0.9 * reticle)
		if reticle > 0.01:
			var gap := 22 * k
			draw_line(c - Vector2(r, 0), c - Vector2(gap, 0), ink, 2 * k)
			draw_line(c + Vector2(gap, 0), c + Vector2(r, 0), ink, 2 * k)
			draw_line(c + Vector2(0, gap), c + Vector2(0, r), ink, 2 * k)
			draw_line(c - Vector2(0, r * 0.25), c - Vector2(0, gap), Color(ink, ink.a * 0.6), 1.2 * k)
			for i in range(-10, 11):
				if i == 0:
					continue
				var x := c.x + i * r * 0.09
				var h := (13.0 if i % 5 == 0 else 6.0) * k
				draw_line(Vector2(x, c.y - h), Vector2(x, c.y + h), ink, 1.5 * k)
				if i % 5 == 0:
					_text(Vector2(x, c.y - 20 * k), str(absi(i) * 10), 14, ink, 1)
			for i in range(1, 6):
				var y := c.y + i * r * 0.15
				draw_line(Vector2(c.x - 9 * k, y), Vector2(c.x + 9 * k, y), ink, 1.5 * k)
			draw_circle(c, 3 * k, Color(0.9, 0.2, 0.1, reticle))
		# Znacznik celu: okrąg szukania, a przy blokadzie narożniki zaciskające się na polu.
		var amber := Palette.ACCENT
		var red := Color(1.0, 0.27, 0.18)
		if show_target:
			var col := amber.lerp(red, lock)
			var t := target_px
			if lock < 0.01:
				draw_arc(t, 24 * k, 0, TAU, 48, col, 2.5 * k, true)
				draw_line(t + Vector2(-36, 0) * k, t + Vector2(-27, 0) * k, col, 2.5 * k)
				draw_line(t + Vector2(27, 0) * k, t + Vector2(36, 0) * k, col, 2.5 * k)
				draw_line(t + Vector2(0, -36) * k, t + Vector2(0, -27) * k, col, 2.5 * k)
				var n := int(c.distance_to(t) / (14.0 * k))
				for i in range(0, n, 2):
					draw_line(c.lerp(t, float(i) / n), c.lerp(t, float(i + 1) / n), Color(amber, 0.7), 1.5 * k)
			else:
				var s := lerpf(70.0, 30.0, ease(lock, 0.4)) * k
				for sx in [-1, 1]:
					for sy in [-1, 1]:
						var p := t + Vector2(sx * s, sy * s)
						draw_line(p, p - Vector2(sx * 14 * k, 0), col, 3 * k)
						draw_line(p, p - Vector2(0, sy * 14 * k), col, 3 * k)
		# Odczyty po bokach wizjera, na rozmytym tle.
		var l := Vector2(c.x - r - 46 * k, c.y - 70 * k)
		_text(l, "POLE", 18, Palette.HOLO_DIM, 2)
		_text(l + Vector2(0, 50) * k, cell_name, 50, Palette.TEXT, 2, true)
		_text(l + Vector2(0, 92) * k, "ODL. %d m" % range_m, 20, Palette.HOLO, 2)
		_text(l + Vector2(0, 124) * k, ("PRZYBLIŻENIE ×%.1f" % zoom).replace(".", ","), 20, Palette.HOLO, 2)
		var rr := Vector2(c.x + r + 46 * k, c.y - 70 * k)
		var sc := amber
		match phase:
			Phase.LOCKED:
				sc = red
			Phase.FIRE:
				sc = Color(1, 0.86, 0.55)
			Phase.HIT, Phase.SUNK:
				sc = Palette.HIT
			Phase.MISS:
				sc = Palette.MISS
			Phase.ARMOR:
				sc = Palette.ARMOR
		_text(rr, "STATUS", 18, Palette.HOLO_DIM)
		_text(rr + Vector2(0, 50) * k, STATUS[phase], 42 * (1.0 + pop * 0.35), sc, 0, true)
		_text(rr + Vector2(0, 92) * k, "NAMIAR %03d°" % bearing, 20, Palette.HOLO)
		var bw := 220 * k
		var bp := rr + Vector2(0, 112) * k
		draw_rect(Rect2(bp, Vector2(bw, 8 * k)), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(bp, Vector2(bw * progress, 8 * k)), amber.lerp(red, lock))
