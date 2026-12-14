extends SceneTree
## Animacja widoku strzału „Lornetka” (wariant A, propozycja): rozmyte tło wokół wizjera,
## zoom na pole celu, blokada, strzał i trafienie. Klatki zapisuje do katalogu jako JPG.
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --resolution 1280x720 --fixed-fps 25 \
##     --script res://tools/gunner_anim.gd -- <katalog>
## Potem: ffmpeg -framerate 25 -i <katalog>/f%03d.jpg -pix_fmt yuv420p lornetka.mp4

const FPS := 25.0
## Oś czasu w sekundach.
const T_RAISE := 0.5   # lornetka „podnosi się”: rozmycie zaciska się do okręgu
const T_ZOOM := 1.7    # najazd i zoom na pole
const T_LOCK := 0.5    # blokada celu
const T_FLIGHT := 1.1  # lot pocisku
const T_HOLD := 1.8    # trafienie
const FOV_WIDE := 50.0
const FOV_ZOOM := 15.0

var out_dir := "/tmp/anim"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


const SCOPE_SHADER := """
shader_type canvas_item;
uniform sampler2D screen: hint_screen_texture, filter_linear_mipmap;
// Promień jako ułamek wysokości ekranu (płótno i bufor mogą mieć różne rozmiary).
uniform float radius = 0.44;
uniform float flash = 0.0;
void fragment() {
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float d = length((SCREEN_UV - 0.5) * vec2(aspect, 1.0));
	float m = smoothstep(radius - 0.002, radius + 0.007, d);
	vec3 b = vec3(0.0);
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			b += textureLod(screen, SCREEN_UV + vec2(float(x), float(y)) * SCREEN_PIXEL_SIZE * 6.0, 2.5).rgb;
		}
	}
	b /= 25.0;
	b = mix(b, vec3(0.05, 0.07, 0.09), 0.2) * 0.85;
	vec3 s = texture(screen, SCREEN_UV).rgb;
	// Lekkie przyciemnienie przy brzegu soczewki i odblask błysku wylotowego.
	s *= 1.0 - smoothstep(radius * 0.72, radius, d) * 0.35;
	s = mix(s, vec3(1.0, 0.9, 0.7), flash * 0.45);
	COLOR = vec4(mix(s, b, m), 1.0);
}
"""


## Wizjer: podziałka, znacznik celu, odczyty na rozmytym tle.
class Scope extends Control:
	var radius := 300.0
	var reticle := 1.0       # widoczność podziałki 0..1
	var target_px := Vector2.ZERO
	var show_target := false
	var lock := 0.0          # 0 szukanie, 1 zablokowany
	var progress := 0.0      # postęp namierzania 0..1
	var zoom := 1.0
	var phase := 0           # 0 namierzanie, 1 zablokowany, 2 ogień, 3 trafienie
	var cell_name := "D4"
	var range_m := 784
	var bearing := 96
	var hit_pop := 0.0
	var font: Font
	var font_bold: Font
	var k := 1.0

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		font = load("res://assets/fonts/Barlow-SemiBold.ttf")
		font_bold = load("res://assets/fonts/BarlowCondensed-Bold.ttf")

	func _t(pos: Vector2, s: String, fs: float, col: Color, align := 0, f: Font = null) -> void:
		var ff := f if f else font
		var size_px := int(fs * k)
		var w := ff.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
		if align == 1:
			pos.x -= w * 0.5
		elif align == 2:
			pos.x -= w
		draw_string(ff, pos + Vector2(1.5, 1.5) * k, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color(0, 0, 0, col.a * 0.55))
		draw_string(ff, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, col)

	func _draw() -> void:
		var vs := get_viewport_rect().size
		k = vs.y / 900.0
		var c := vs * 0.5
		var r := radius
		# Oprawa soczewki.
		draw_arc(c, r + 3 * k, 0, TAU, 160, Color(0.08, 0.09, 0.1, 0.9), 6 * k, true)
		draw_arc(c, r + 7 * k, 0, TAU, 160, Color(0.6, 0.66, 0.7, 0.25), 1.5 * k, true)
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
					_t(Vector2(x, c.y - 20 * k), str(absi(i) * 10), 14, ink, 1)
			for i in range(1, 6):
				var y := c.y + i * r * 0.15
				draw_line(Vector2(c.x - 9 * k, y), Vector2(c.x + 9 * k, y), ink, 1.5 * k)
			draw_circle(c, 3 * k, Color(0.9, 0.2, 0.1, reticle))
		# Znacznik celu: okrąg szukania, przy blokadzie zaciska się w narożniki.
		var amber := Color(1.0, 0.58, 0.15)
		var red := Color(1.0, 0.27, 0.18)
		if show_target:
			var col := amber.lerp(red, lock)
			var t := target_px
			if lock < 0.01:
				draw_arc(t, 24 * k, 0, TAU, 48, col, 2.5 * k, true)
				draw_line(t + Vector2(-36, 0) * k, t + Vector2(-27, 0) * k, col, 2.5 * k)
				draw_line(t + Vector2(27, 0) * k, t + Vector2(36, 0) * k, col, 2.5 * k)
				draw_line(t + Vector2(0, -36) * k, t + Vector2(0, -27) * k, col, 2.5 * k)
				_dashed(c, t, Color(amber, 0.7))
			else:
				var s := lerpf(70.0, 30.0, ease(lock, 0.4)) * k
				for sx in [-1, 1]:
					for sy in [-1, 1]:
						var p := t + Vector2(sx * s, sy * s)
						draw_line(p, p - Vector2(sx * 14 * k, 0), col, 3 * k)
						draw_line(p, p - Vector2(0, sy * 14 * k), col, 3 * k)
		# Odczyty po lewej i prawej, na rozmytym tle.
		var l := Vector2(c.x - r - 46 * k, c.y - 70 * k)
		_t(l, "POLE", 18, Palette.HOLO_DIM, 2)
		_t(l + Vector2(0, 50) * k, cell_name, 50, Palette.TEXT, 2, font_bold)
		_t(l + Vector2(0, 92) * k, "ODL. %d m" % range_m, 20, Palette.HOLO, 2)
		_t(l + Vector2(0, 124) * k, "PRZYBLIŻENIE ×%.1f" % zoom, 20, Palette.HOLO, 2)
		var rr := Vector2(c.x + r + 46 * k, c.y - 70 * k)
		var status: String = ["NAMIERZANIE", "CEL ZABLOKOWANY", "OGNIA!", "TRAFIONY!"][phase]
		var sc: Color = [amber, red, Color(1, 0.86, 0.55), Palette.HIT][phase]
		_t(rr, "STATUS", 18, Palette.HOLO_DIM)
		var pop := 1.0 + hit_pop * 0.35
		_t(rr + Vector2(0, 50) * k, status, 42 * pop, sc, 0, font_bold)
		_t(rr + Vector2(0, 92) * k, "NAMIAR %03d°" % bearing, 20, Palette.HOLO)
		# Pasek namierzania.
		var bw := 220 * k
		var bp := rr + Vector2(0, 112) * k
		draw_rect(Rect2(bp, Vector2(bw, 8 * k)), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(bp, Vector2(bw * progress, 8 * k)), amber.lerp(red, lock))

	func _dashed(a: Vector2, b: Vector2, col: Color) -> void:
		var n := int(a.distance_to(b) / (14.0 * k))
		for i in range(0, n, 2):
			draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), col, 1.5 * k)


var _frame := 0


func _capture() -> void:
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_jpg(out_dir.path_join("f%03d.jpg" % _frame), 0.9)
	_frame += 1


func _make_shell() -> Node3D:
	var n := Node3D.new()
	var core := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.06
	m.height = 0.12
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
	light.light_energy = 2.0
	light.omni_range = 2.0
	n.add_child(light)
	n.add_child(AttackEffects.shell_trail())
	return n


static func _smooth(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)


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
	var gun_cell := Vector2i.ZERO
	var best_x := -INF
	for s: Ship in game.session.player_board.ships:
		for cl in s.cells():
			var x: float = pg.cell_center(cl).x
			if x > best_x:
				best_x = x
				gun_cell = cl
	var gun: Vector3 = pg.cell_center(gun_cell)
	var tcell := Vector2i(5, 5)
	var tbest := INF
	for s: Ship in game.session.enemy_board.ships:
		for cl in s.cells():
			var d := Vector2(cl).distance_to(Vector2(4.5, 4.5))
			if d < tbest:
				tbest = d
				tcell = cl
	# Celujemy w środek wybuchu (nieco nad wodą), żeby trafienie wypadło w środku wizjera.
	var target: Vector3 = eg.cell_center(tcell) + Vector3(0, 0.25, 0)
	var dir := target - gun
	dir.y = 0
	dir = dir.normalized()

	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	var eye := gun + Vector3(0, 1.4, 0)
	cam.global_position = eye

	var layer := CanvasLayer.new()
	layer.layer = 50
	root.add_child(layer)
	var blur := ColorRect.new()
	blur.set_anchors_preset(Control.PRESET_FULL_RECT)
	blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SCOPE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	blur.material = mat
	layer.add_child(blur)
	var scope := Scope.new()
	layer.add_child(scope)
	scope.cell_name = BoardGrid3D.cell_name(tcell)
	scope.range_m = int(gun.distance_to(target) * 95.0)
	scope.bearing = int(fposmod(rad_to_deg(atan2(dir.x, -dir.z)), 360.0))

	# Rozgrzewka: kilka klatek bez zapisu (shadery, cząstki).
	for i in 30:
		await process_frame
	var vs: Vector2 = root.get_viewport().get_visible_rect().size
	var r_final := vs.y * 0.44

	var side := dir.cross(Vector3.UP).normalized()
	var aim_start := target + side * 2.6 + dir * 3.0
	var lock_node := eg.make_target_lock(tcell)
	lock_node.visible = false

	var set_aim := func(aim: Vector3, fov: float):
		cam.global_position = eye
		cam.fov = fov
		cam.look_at(aim)
		scope.zoom = tan(deg_to_rad(FOV_WIDE * 0.5)) / tan(deg_to_rad(fov * 0.5))

	# 1. Podniesienie lornetki: rozmycie zaciska się z krawędzi ekranu do okręgu.
	var n := int(T_RAISE * FPS)
	for i in n:
		var t := _smooth(float(i + 1) / n)
		var r := lerpf(vs.length() * 0.55, r_final, t)
		mat.set_shader_parameter("radius", r / vs.y)
		scope.radius = r
		scope.reticle = t
		set_aim.call(aim_start, FOV_WIDE)
		scope.queue_redraw()
		await _capture()
	# 2. Najazd i zoom na pole.
	scope.show_target = true
	n = int(T_ZOOM * FPS)
	for i in n:
		var t := _smooth(float(i + 1) / n)
		# Kierunek dochodzi do celu szybciej niż zoom, żeby pole nie uciekło z kadru.
		var ta := _smooth(minf(1.0, float(i + 1) / (n * 0.8)))
		set_aim.call(aim_start.lerp(target, ta), lerpf(FOV_WIDE, FOV_ZOOM, t))
		scope.target_px = cam.unproject_position(target)
		scope.progress = t * 0.9
		scope.queue_redraw()
		await _capture()
	# 3. Blokada celu.
	scope.phase = 1
	n = int(T_LOCK * FPS)
	for i in n:
		var t := float(i + 1) / n
		scope.lock = _smooth(t * 1.6)
		scope.progress = lerpf(0.9, 1.0, minf(1.0, t * 2.0))
		set_aim.call(target, FOV_ZOOM)
		scope.target_px = cam.unproject_position(target)
		scope.queue_redraw()
		await _capture()
	# 4. Strzał: błysk, wstrząs i pocisk w locie.
	scope.phase = 2
	var muzzle := eye + dir * 1.2 + Vector3(0, -0.9, 0)
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.7, 0.35)
	light.light_energy = 14.0
	light.omni_range = 8.0
	root.add_child(light)
	light.global_position = muzzle
	var shell := _make_shell()
	root.add_child(shell)
	var mid := (muzzle + target) * 0.5 + Vector3(0, 2.2, 0)
	n = int(T_FLIGHT * FPS)
	for i in n:
		var t := float(i + 1) / n
		var shake := maxf(0.0, 1.0 - t * 3.5)
		var jitter := Vector3(sin(i * 7.1), cos(i * 5.3) * 0.8, 0) * 0.12 * shake
		set_aim.call(target + jitter, FOV_ZOOM)
		mat.set_shader_parameter("flash", maxf(0.0, 1.0 - t * 6.0))
		light.light_energy = 14.0 * maxf(0.0, 1.0 - t * 5.0)
		var tt := t * t * 0.4 + t * 0.6
		shell.global_position = muzzle.lerp(mid, tt).lerp(mid.lerp(target, tt), tt)
		scope.target_px = cam.unproject_position(target)
		scope.queue_redraw()
		await _capture()
	light.queue_free()
	shell.queue_free()
	mat.set_shader_parameter("flash", 0.0)
	# 5. Trafienie.
	scope.phase = 3
	lock_node.visible = false
	scope.show_target = false
	eg.show_marker(tcell, BoardModel.CellState.HIT)
	eg.add_fire(tcell)
	eg.add_child(AttackEffects.explosion(eg.cell_local(tcell) + Vector3(0, 0.25, 0)))
	n = int(T_HOLD * FPS)
	for i in n:
		var t := float(i + 1) / n
		var shake := maxf(0.0, 1.0 - t * 2.5)
		set_aim.call(target + Vector3(sin(i * 6.3), cos(i * 4.7), 0) * 0.08 * shake, FOV_ZOOM)
		scope.hit_pop = maxf(0.0, 1.0 - t * 4.0)
		scope.queue_redraw()
		await _capture()
	print("klatek: ", _frame)
	quit()
