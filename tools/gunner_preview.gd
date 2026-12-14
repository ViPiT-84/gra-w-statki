extends SceneTree
## Makiety widoku strzału z pierwszej osoby (propozycja do wyboru, nie część gry).
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --resolution 1600x900 \
##     --script res://tools/gunner_preview.gd -- <katalog> [A|B|C|D]
## Każdy wariant: trzy ujęcia (namierzanie, strzał, trafienie) z tej samej partii (stałe ziarno).
## A „Lornetka” – okrągły wizjer z podziałką, przybliżenie.
## B „Za działem” – wieża z lufami na pierwszym planie, prosty krzyżyk.
## C „Taktyczny” – nowoczesny HUD: ramki, kompas, drabinka kąta podniesienia.
## D „Mosiężny celownik” – retro, sepia, celownik pierścieniowy.

var out_dir := "/tmp/gun"
var only := ""
var _clock := 0.0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	if args.size() > 1:
		only = args[1]
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _process(delta: float) -> bool:
	_clock += delta
	return false


func _wait(seconds: float) -> void:
	var until := _clock + seconds
	while _clock < until:
		await process_frame


func _shot(name: String, frames := 12) -> void:
	for i in frames:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("zapisano ", name)


## Nakładka celownika rysowana w 2D (jeden skrypt, cztery style).
class Sight extends Control:
	var variant := "A"
	var phase := 0  # 0 namierzanie, 1 strzał, 2 trafienie
	var target_px := Vector2.ZERO
	var cell_name := "E6"
	var range_m := 1340
	var bearing := 82.0
	var elevation := 3.4
	var font: Font
	var font_bold: Font
	var vs := Vector2(1600, 900)

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		font = load("res://assets/fonts/Barlow-SemiBold.ttf")
		font_bold = load("res://assets/fonts/BarlowCondensed-Bold.ttf")

	func _text(pos: Vector2, s: String, fs: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, f: Font = null, width := -1.0) -> void:
		var ff := f if f else font
		if align == HORIZONTAL_ALIGNMENT_CENTER:
			var w := ff.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			pos.x -= w * 0.5
		elif align == HORIZONTAL_ALIGNMENT_RIGHT:
			pos.x -= ff.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(ff, pos + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, width, fs, Color(0, 0, 0, col.a * 0.6))
		draw_string(ff, pos, s, HORIZONTAL_ALIGNMENT_LEFT, width, fs, col)

	func _draw() -> void:
		vs = get_viewport_rect().size
		if phase == 1 and variant != "B":
			draw_rect(Rect2(Vector2.ZERO, vs), Color(1.0, 0.85, 0.6, 0.18))
		match variant:
			"A": _draw_binocular()
			"B": _draw_gun()
			"C": _draw_tactical()
			"D": _draw_brass()

	# ---------- A: lornetka / peryskop ----------
	func _draw_binocular() -> void:
		var c := vs * 0.5
		var r := vs.y * 0.46
		# Czarna maska poza okręgiem: pierścień z grubą obwódką.
		var mask := Color(0.02, 0.03, 0.04)
		var far := vs.length()
		for i in 128:
			var a0 := i * TAU / 128.0
			var a1 := (i + 1) * TAU / 128.0
			draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a0) * r, c + Vector2.from_angle(a1) * r, c + Vector2.from_angle(a1) * far, c + Vector2.from_angle(a0) * far]), mask)
		for i in 6:
			draw_arc(c, r - i * 3.0, 0, TAU, 128, Color(0, 0, 0, 0.28 - i * 0.045), 4.0, true)
		draw_arc(c, r, 0, TAU, 128, Color(0.15, 0.17, 0.18), 3.0, true)
		var ink := Color(0.05, 0.07, 0.08, 0.9)
		# Podziałka milowa.
		draw_line(c - Vector2(r, 0), c - Vector2(24, 0), ink, 2.0)
		draw_line(c + Vector2(24, 0), c + Vector2(r, 0), ink, 2.0)
		draw_line(c + Vector2(0, 24), c + Vector2(0, r), ink, 2.0)
		for i in range(-10, 11):
			if i == 0:
				continue
			var x := c.x + i * r * 0.09
			var h := 14.0 if i % 5 == 0 else 7.0
			draw_line(Vector2(x, c.y - h), Vector2(x, c.y + h), ink, 1.6)
			if i % 5 == 0:
				_text(Vector2(x, c.y - 22), str(absi(i) * 10), 15, ink, HORIZONTAL_ALIGNMENT_CENTER)
		for i in range(1, 6):
			var y := c.y + i * r * 0.15
			draw_line(Vector2(c.x - 10, y), Vector2(c.x + 10, y), ink, 1.6)
		# Kropka środka.
		draw_circle(c, 3.0, Color(0.9, 0.2, 0.1))
		# Namierzanie: znacznik celu i odczyt.
		var amber := Color(1.0, 0.55, 0.12)
		if phase == 0:
			var t := target_px
			draw_arc(t, 26, 0, TAU, 48, amber, 2.5, true)
			draw_line(t + Vector2(-38, 0), t + Vector2(-28, 0), amber, 2.5)
			draw_line(t + Vector2(28, 0), t + Vector2(38, 0), amber, 2.5)
			_dashed(c, t, amber)
		# Odczyty w czarnym polu.
		var l := Vector2(c.x - r - 40, c.y - 60)
		_text(l, "POLE", 18, Palette.HOLO_DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		_text(l + Vector2(0, 46), cell_name, 44, Palette.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, font_bold)
		_text(l + Vector2(0, 90), "ODL. %d m" % range_m, 20, Palette.HOLO, HORIZONTAL_ALIGNMENT_RIGHT)
		var rr := Vector2(c.x + r + 40, c.y - 60)
		var status: String = ["NAMIERZANIE…", "OGNIA!", "TRAFIONY!"][phase]
		var sc: Color = [amber, Color(1, 0.85, 0.5), Palette.HIT][phase]
		_text(rr, "STATUS", 18, Palette.HOLO_DIM)
		_text(rr + Vector2(0, 46), status, 40, sc, HORIZONTAL_ALIGNMENT_LEFT, font_bold)
		_text(rr + Vector2(0, 90), "NAMIAR %03d°" % int(bearing), 20, Palette.HOLO)

	# ---------- B: za działem ----------
	func _draw_gun() -> void:
		var c := vs * 0.5
		var col := Color(1, 1, 1, 0.9)
		if phase == 0:
			col = Color(1.0, 0.6, 0.2, 0.95)
		var gap := 14.0 if phase == 0 else 8.0
		var seg := 26.0
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_line(c + d * gap, c + d * (gap + seg), Color(0, 0, 0, 0.5), 5.0)
			draw_line(c + d * gap, c + d * (gap + seg), col, 2.5)
		draw_arc(c, 54, 0, TAU, 64, Color(col, 0.5), 2.0, true)
		if phase == 0:
			draw_arc(target_px, 22, 0, TAU, 40, Color(1, 0.6, 0.2), 2.5, true)
			_dashed(c, target_px, Color(1, 0.6, 0.2, 0.8))
		# Pasek ładowania / gotowości u dołu.
		var bw := 360.0
		var bp := Vector2(c.x - bw * 0.5, vs.y - 70)
		draw_rect(Rect2(bp, Vector2(bw, 10)), Color(0, 0, 0, 0.45))
		var fill: float = [0.65, 1.0, 0.15][phase]
		draw_rect(Rect2(bp, Vector2(bw * fill, 10)), Palette.ACCENT)
		var label: String = ["CELOWANIE  " + cell_name, "OGNIA!", "PRZEŁADOWANIE"][phase]
		_text(Vector2(c.x, bp.y - 14), label, 24, Palette.TEXT, HORIZONTAL_ALIGNMENT_CENTER, font_bold)
		if phase == 2:
			_text(Vector2(c.x, c.y - 90), "TRAFIONY!", 64, Palette.HIT, HORIZONTAL_ALIGNMENT_CENTER, font_bold)

	# ---------- C: taktyczny HUD ----------
	func _draw_tactical() -> void:
		var c := vs * 0.5
		var holo := Color(0.62, 0.95, 0.85, 0.95)
		var dim := Color(holo, 0.45)
		# Lekkie ściemnienie brzegów kadru.
		draw_rect(Rect2(Vector2.ZERO, Vector2(vs.x, 70)), Color(0, 0.05, 0.06, 0.35))
		# Taśma kompasu.
		var cx := c.x
		for deg in range(int(bearing) - 30, int(bearing) + 31):
			var x := cx + (deg - bearing) * 14.0
			if deg % 5 == 0:
				var h := 16.0 if deg % 10 == 0 else 8.0
				draw_line(Vector2(x, 20), Vector2(x, 20 + h), holo, 1.5)
				if deg % 10 == 0:
					_text(Vector2(x, 58), "%03d" % posmod(deg, 360), 15, holo, HORIZONTAL_ALIGNMENT_CENTER)
		draw_colored_polygon(PackedVector2Array([Vector2(cx, 40), Vector2(cx - 7, 50), Vector2(cx + 7, 50)]), Palette.ACCENT)
		# Drabinka kąta podniesienia po lewej.
		var lx := 120.0
		for i in range(-6, 7):
			var y := c.y + i * 34.0
			var w := 26.0 if i % 2 == 0 else 14.0
			draw_line(Vector2(lx, y), Vector2(lx + w, y), dim, 1.5)
			if i % 2 == 0:
				_text(Vector2(lx + 34, y + 6), "%+d" % (-i), 14, dim)
		var ey := c.y - elevation * 17.0
		draw_colored_polygon(PackedVector2Array([Vector2(lx - 4, ey), Vector2(lx - 16, ey - 7), Vector2(lx - 16, ey + 7)]), Palette.ACCENT)
		_text(Vector2(lx - 20, ey - 14), "%.1f°" % elevation, 16, Palette.ACCENT, HORIZONTAL_ALIGNMENT_RIGHT)
		# Środkowy celownik: cztery kąty.
		var s := 46.0
		for sx in [-1, 1]:
			for sy in [-1, 1]:
				var p := c + Vector2(sx * s, sy * s)
				draw_line(p, p - Vector2(sx * 16, 0), holo, 2.0)
				draw_line(p, p - Vector2(0, sy * 16), holo, 2.0)
		draw_circle(c, 2.5, holo)
		# Ramka celu z etykietą.
		var t := target_px if phase == 0 else c
		var lock_col: Color = [Palette.ACCENT, Color(1, 0.3, 0.2), Palette.HIT][phase]
		var b := 64.0 if phase == 0 else 30.0
		var rect := Rect2(t - Vector2(b, b), Vector2(b, b) * 2)
		draw_rect(rect, lock_col, false, 2.5)
		_text(rect.position + Vector2(0, -10), "CEL %s" % cell_name, 18, lock_col, HORIZONTAL_ALIGNMENT_LEFT, font_bold)
		var tag: String = ["NAMIERZANIE 72%", "ZABLOKOWANY · OGIEŃ", "TRAFIENIE POTWIERDZONE"][phase]
		_text(rect.position + Vector2(0, rect.size.y + 24), tag, 16, lock_col)
		if phase == 0:
			_dashed(c, t, Color(Palette.ACCENT, 0.6))
		# Panel danych po prawej.
		var px := vs.x - 300.0
		draw_rect(Rect2(px, c.y - 90, 240, 180), Color(0, 0.08, 0.1, 0.45))
		draw_rect(Rect2(px, c.y - 90, 240, 180), dim, false, 1.0)
		var rows := [["ODLEGŁOŚĆ", "%d m" % range_m], ["NAMIAR", "%03d°" % int(bearing)], ["CZAS LOTU", "2,4 s"], ["AMUNICJA", "PP-152"]]
		for i in rows.size():
			_text(Vector2(px + 14, c.y - 60 + i * 42), rows[i][0], 14, dim)
			_text(Vector2(px + 226, c.y - 60 + i * 42), rows[i][1], 20, holo, HORIZONTAL_ALIGNMENT_RIGHT, font_bold)

	# ---------- D: mosiężny celownik ----------
	func _draw_brass() -> void:
		var c := vs * 0.5
		var brass := Color(0.78, 0.6, 0.3)
		var dark := Color(0.25, 0.17, 0.08)
		# Duży pierścień celownika z prętami.
		draw_arc(c, 230, 0, TAU, 128, dark, 14.0, true)
		draw_arc(c, 230, 0, TAU, 128, brass, 8.0, true)
		draw_arc(c, 120, 0, TAU, 96, dark, 7.0, true)
		draw_arc(c, 120, 0, TAU, 96, brass, 4.0, true)
		for a in [0.0, PI * 0.5, PI, PI * 1.5]:
			var d := Vector2.from_angle(a)
			draw_line(c + d * 18, c + d * 230, dark, 6.0)
			draw_line(c + d * 18, c + d * 230, brass, 3.0)
		for i in 24:
			var d := Vector2.from_angle(i * TAU / 24.0)
			draw_line(c + d * 222, c + d * 238, dark, 3.0)
		# Muszka.
		draw_colored_polygon(PackedVector2Array([c + Vector2(-7, 22), c + Vector2(7, 22), c + Vector2(0, 2)]), brass)
		# Szczerbinka na dole kadru.
		var by := vs.y - 40
		draw_rect(Rect2(c.x - 260, by - 60, 520, 120), dark)
		draw_rect(Rect2(c.x - 254, by - 54, 508, 108), Color(0.5, 0.36, 0.16))
		draw_rect(Rect2(c.x - 24, by - 54, 48, 40), dark)
		# Tabliczki.
		_plate(Vector2(80, 80), "CEL", cell_name)
		_plate(Vector2(vs.x - 300, 80), "ODLEGŁOŚĆ", "%d m" % range_m)
		if phase == 0:
			var t := target_px
			draw_arc(t, 24, 0, TAU, 40, Color(0.95, 0.3, 0.15), 3.0, true)
		var word: String = ["", "OGNIA!", "TRAFIONY!"][phase]
		if word != "":
			_text(Vector2(c.x, 150), word, 72, Color(0.95, 0.85, 0.6), HORIZONTAL_ALIGNMENT_CENTER, font_bold)

	func _plate(pos: Vector2, label: String, value: String) -> void:
		draw_rect(Rect2(pos, Vector2(220, 92)), Color(0.25, 0.17, 0.08))
		draw_rect(Rect2(pos + Vector2(4, 4), Vector2(212, 84)), Color(0.72, 0.55, 0.28))
		for p in [Vector2(12, 12), Vector2(208, 12), Vector2(12, 80), Vector2(208, 80)]:
			draw_circle(pos + p, 4, Color(0.35, 0.24, 0.1))
		draw_string(font, pos + Vector2(20, 32), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.2, 0.12, 0.05))
		draw_string(font_bold, pos + Vector2(20, 74), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color(0.15, 0.08, 0.03))

	func _dashed(a: Vector2, b: Vector2, col: Color) -> void:
		var n := int(a.distance_to(b) / 14.0)
		for i in range(0, n, 2):
			draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), col, 1.5)


const SEPIA := """
shader_type canvas_item;
uniform sampler2D screen: hint_screen_texture, filter_linear;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 s = vec3(g * 1.07, g * 0.9, g * 0.68);
	vec2 d = SCREEN_UV - 0.5;
	float v = 1.0 - smoothstep(0.35, 0.75, length(d * vec2(1.6, 1.0)));
	float n = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) * 0.06;
	COLOR = vec4(s * (0.35 + 0.65 * v) + n - 0.03, 1.0);
}
"""


func _make_turret() -> Node3D:
	var root_n := Node3D.new()
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.36, 0.39, 0.42)
	steel.metallic = 0.6
	steel.roughness = 0.45
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.13, 0.14)
	dark.metallic = 0.5
	dark.roughness = 0.5
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.42
	bm.bottom_radius = 0.48
	bm.height = 0.22
	base.mesh = bm
	base.material_override = steel
	root_n.add_child(base)
	var house := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.5, 0.2, 0.5)
	house.mesh = hm
	house.position = Vector3(0, 0.18, 0.05)
	house.material_override = steel
	root_n.add_child(house)
	for sx in [-0.13, 0.13]:
		var barrel := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.035
		cm.bottom_radius = 0.05
		cm.height = 1.5
		barrel.mesh = cm
		barrel.material_override = dark
		barrel.rotation.x = -PI * 0.5 + 0.06
		barrel.position = Vector3(sx, 0.22, -0.95)
		root_n.add_child(barrel)
		var tip := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.05
		tm.bottom_radius = 0.05
		tm.height = 0.12
		tip.mesh = tm
		tip.material_override = dark
		tip.rotation.x = -PI * 0.5 + 0.06
		tip.position = Vector3(sx, 0.265, -1.68)
		root_n.add_child(tip)
	return root_n


func _make_shell() -> Node3D:
	var n := Node3D.new()
	var core := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.09
	m.height = 0.18
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 0.95, 0.8)
	mat.emission_enabled = true
	mat.emission = Palette.HIT
	mat.emission_energy_multiplier = 6.0
	m.material = mat
	core.mesh = m
	n.add_child(core)
	var light := OmniLight3D.new()
	light.light_color = Palette.HIT
	light.light_energy = 3.0
	light.omni_range = 3.0
	n.add_child(light)
	n.add_child(AttackEffects.shell_trail())
	return n


func _muzzle_flash(at: Vector3, visible_fx: bool) -> Node3D:
	var n := Node3D.new()
	n.position = at
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.7, 0.35)
	light.light_energy = 12.0
	light.omni_range = 6.0
	n.add_child(light)
	if not visible_fx:
		return n
	var flash := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.09
	m.height = 0.18
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 0.85, 0.5)
	mat.emission_enabled = true
	mat.emission = Color(1, 0.6, 0.2)
	mat.emission_energy_multiplier = 8.0
	m.material = mat
	flash.mesh = m
	flash.scale = Vector3(2.2, 1.2, 1.2)
	n.add_child(flash)
	var puff := AttackEffects.explosion(Vector3.ZERO)
	puff.scale = Vector3.ONE * 0.35
	n.add_child(puff)
	return n


func _run() -> void:
	seed(4242)
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile.news_seen = WhatsNew.VERSION
	game.hud.whats_new.visible = false
	game.apply_quality(2)
	game.fixed_seed = 4242
	game._new_game()
	game._randomize_fleet()
	game._start_battle()
	game.hud.hide_tip()
	game.director.camera_mode = AttackDirector.CameraMode.OFF
	game.weather_fx.set_weather(Weather.Kind.BREEZE, 0.2)
	game.weather_fx.snap()
	game.hud.root.visible = false
	for b in game._buoys:
		b.visible = false
	var pg: BoardGrid3D = game.player_grid
	var eg: BoardGrid3D = game.enemy_grid
	# Działo na okręcie gracza najbliżej wód wroga.
	var gun_ship: Ship
	var gun_cell := Vector2i.ZERO
	var best_x := -INF
	for s: Ship in game.session.player_board.ships:
		for cl in s.cells():
			var x: float = pg.cell_center(cl).x
			if x > best_x:
				best_x = x
				gun_ship = s
				gun_cell = cl
	var gun: Vector3 = pg.cell_center(gun_cell)
	# Cel: pole okrętu wroga bliżej środka planszy.
	var tcell := Vector2i(5, 5)
	var tbest := INF
	for s: Ship in game.session.enemy_board.ships:
		for cl in s.cells():
			var d := Vector2(cl).distance_to(Vector2(4.5, 4.5))
			if d < tbest:
				tbest = d
				tcell = cl
	var target: Vector3 = eg.cell_center(tcell)
	var dir := (target - gun)
	dir.y = 0
	dir = dir.normalized()
	var bearing := fposmod(rad_to_deg(atan2(dir.x, -dir.z)), 360.0)
	var range_m := int(gun.distance_to(target) * 95.0)
	var cname := BoardGrid3D.cell_name(tcell)
	print("działo ", gun_cell, " cel ", cname)

	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	var layer := CanvasLayer.new()
	layer.layer = 50
	root.add_child(layer)
	var tint := ColorRect.new()
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SEPIA
	var smat := ShaderMaterial.new()
	smat.shader = sh
	tint.material = smat
	tint.visible = false
	layer.add_child(tint)
	var sight := Sight.new()
	layer.add_child(sight)
	sight.cell_name = cname
	sight.range_m = range_m
	sight.bearing = bearing

	var turret := _make_turret()
	root.add_child(turret)
	turret.visible = false

	var variants := {
		"A": {"fov": 20.0, "eye": Vector3(0, 1.4, 0), "off": Vector3(0.6, 0, -0.9)},
		"B": {"fov": 50.0, "eye": Vector3(0, 0.62, 0), "off": Vector3(1.4, 0, -2.0)},
		"C": {"fov": 26.0, "eye": Vector3(0, 1.1, 0), "off": Vector3(1.0, 0, -1.6)},
		"D": {"fov": 22.0, "eye": Vector3(0, 0.9, 0), "off": Vector3(0.8, 0, 1.2)},
	}
	var lock := eg.make_target_lock(tcell)
	var first := true
	for key in ["A", "B", "C", "D"]:
		if only != "" and only != key:
			continue
		var v: Dictionary = variants[key]
		sight.variant = key
		tint.visible = key == "D"
		turret.visible = key == "B"
		var eye: Vector3 = gun + v.eye
		if key == "B":
			turret.global_position = gun + Vector3(0, 0.3, 0)
			var aim0: Vector3 = target + v.off
			turret.look_at(Vector3(aim0.x, turret.global_position.y, aim0.z))
			var side := dir.cross(Vector3.UP).normalized()
			eye = gun + Vector3(0, 0.3, 0) - dir * 1.25 + Vector3(0, 0.72, 0) - side * 0.42
		cam.fov = v.fov
		# 1. Namierzanie: celownik jeszcze obok celu.
		cam.global_position = eye
		cam.look_at(target + v.off + Vector3(0, 0.4 if key == "B" else 0.0, 0))
		lock.visible = true
		sight.phase = 0
		sight.target_px = cam.unproject_position(target)
		sight.elevation = 1.6
		sight.queue_redraw()
		await _shot("%s1_namierzanie" % key, 40 if first else 15)
		first = false
		# 2. Strzał: celownik na polu, błysk wylotowy i pocisk w locie.
		cam.look_at(target + Vector3(0, 0.4 if key == "B" else 0.0, 0))
		if key == "B":
			turret.look_at(Vector3(target.x, turret.global_position.y, target.z))
		sight.phase = 1
		sight.elevation = 3.4
		sight.queue_redraw()
		var muzzle_pos: Vector3 = turret.global_position + dir * 1.8 + Vector3(0, 0.27, 0) if key == "B" else eye + dir * 1.5 + Vector3(0, -0.9, 0)
		var flash := _muzzle_flash(muzzle_pos, key == "B")
		root.add_child(flash)
		var shell := _make_shell()
		root.add_child(shell)
		var from := muzzle_pos
		var mid := (from + target) * 0.5 + Vector3(0, 3.0, 0)
		var k := 0.3
		shell.global_position = from.lerp(mid, k).lerp(mid.lerp(target, k), k)
		if key == "B":
			cam.global_position = eye - dir * 0.05  # odrzut
		await _wait(0.06)
		await _shot("%s2_strzal" % key, 4)
		flash.queue_free()
		shell.queue_free()
		cam.global_position = eye
		# 3. Trafienie: wybuch w celowniku.
		lock.visible = false
		sight.phase = 2
		sight.queue_redraw()
		var marker := eg.show_marker(tcell, BoardModel.CellState.HIT)
		eg.add_fire(tcell)
		eg.add_child(AttackEffects.explosion(eg.cell_local(tcell) + Vector3(0, 0.25, 0)))
		await _wait(0.35)
		await _shot("%s3_trafienie" % key, 4)
		eg.clear_fire(tcell)
		if marker:
			marker.queue_free()
		await _wait(3.5)
	quit()
