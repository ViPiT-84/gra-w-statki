extends SceneTree
## Zrzuty porównawcze grafiki (droga do 4.0, decyzja 023): te same ujęcia przed i po każdej zmianie.
##   xvfb-run -a godot --resolution 1600x900 --script res://tools/capture_gfx.gd -- <katalog> [ujęcie|wszystko] [jakość 0–3]
## Najlepiej z rendererem Forward+ (Vulkan, np. lavapipe: VK_ICD_FILENAMES=.../lvp_icd.json).
## Ujęcia: bitwa, zblizenie, horyzont, zachod, sztorm, mapa, efekty. Partia ma stałe ziarno.

var out_dir := "user://shots_gfx"
var only := ""
var quality := 2


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	if args.size() > 1:
		only = args[1] if args[1] != "wszystko" else ""
	if args.size() > 2:
		quality = int(args[2])
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _shot(name: String, frames := 20) -> void:
	for i in frames:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("zapisano ", name)


var _clock := 0.0


func _process(delta: float) -> bool:
	_clock += delta
	return false


## Czeka zadany czas gry (pod xvfb klatki są wolne, więc liczymy sumę delt).
func _wait(seconds: float) -> void:
	var until := _clock + seconds
	while _clock < until:
		await process_frame


func _wants(group: String) -> bool:
	return only == "" or only == group


func _run() -> void:
	seed(4242)
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile.news_seen = WhatsNew.VERSION
	game.hud.whats_new.visible = false
	game.apply_quality(quality)
	game.fixed_seed = 4242
	game._new_game()
	game._randomize_fleet()
	game._start_battle()
	game.hud.hide_tip()
	game.director.camera_mode = AttackDirector.CameraMode.OFF
	game.weather_fx.set_weather(Weather.Kind.BREEZE, 0.2)
	game.weather_fx.snap()
	# Kilka trafień we własną flotę: ogień i dym na pokładzie.
	var own: Ship = game.session.player_board.ships[0]
	for c in own.cells().slice(0, 2):
		game.player_grid.add_damage(c)
		game.player_grid.add_fire(c)
	# Trafienia i zatopienie na wodach wroga.
	var enemy: Ship = game.session.enemy_board.ships[1]
	for c in enemy.cells():
		if game.state != game.State.PLAYER_TURN:
			break
		game._cursor = c
		game._fire_at_cursor()
		game.director.skip_all()
		while game.state == game.State.ANIMATING:
			await process_frame
	var oc := own.cells()
	var hit_pos: Vector3 = game.player_grid.to_global(game.player_grid.cell_local(oc[0]))
	var own_center: Vector3 = game.player_grid.to_global((game.player_grid.cell_local(oc[0]) + game.player_grid.cell_local(oc[-1])) * 0.5)
	if _wants("bitwa"):
		game._set_view(CameraRig.View.DIORAMA)
		await _shot("g1_bitwa", 60)
	# Zbliżenia bez interfejsu: liczy się sam obraz.
	game.hud.root.visible = false
	var cam := Camera3D.new()
	root.add_child(cam)
	if _wants("zblizenie"):
		cam.position = hit_pos + Vector3(1.4, 1.0, 2.0)
		cam.look_at(hit_pos + Vector3(0, 0.15, 0))
		cam.fov = 45
		cam.make_current()
		await _shot("g2_zblizenie", 40)
	if _wants("horyzont"):
		cam.position = own_center + Vector3(-1.0, 0.9, 5.5)
		cam.look_at(own_center + Vector3(0, 0.6, -6.0))
		cam.fov = 55
		cam.make_current()
		await _shot("g3_horyzont", 40)
	if _wants("zachod"):
		game.apply_time_of_day(1)
		game.weather_fx.snap()
		cam.position = own_center + Vector3(-1.0, 0.9, 5.5)
		cam.look_at(own_center + Vector3(0, 0.6, -6.0))
		cam.fov = 55
		cam.make_current()
		await _shot("g4_zachod", 40)
		game.apply_time_of_day(0)
	if _wants("sztorm"):
		game.weather_fx.set_weather(Weather.Kind.STORM, 0.9)
		game.weather_fx.snap()
		cam.position = own_center + Vector3(2.5, 2.2, 6.5)
		cam.look_at(own_center)
		cam.fov = 55
		cam.make_current()
		await _shot("g5_sztorm", 60)
		game.weather_fx.set_weather(Weather.Kind.BREEZE, 0.2)
		game.weather_fx.snap()
	if _wants("efekty"):
		# Wybuch i plusk z bliska, w chwili największego efektu (czas gry, nie klatki).
		var water := own_center + Vector3(0, 0, 3.2)
		water.y = 0.0
		cam.position = water + Vector3(-3.5, 1.6, 4.5)
		cam.look_at(water + Vector3(0, 0.8, 0))
		cam.fov = 50
		cam.make_current()
		var grid: Node3D = game.player_grid
		var boom := AttackEffects.explosion(grid.to_local(water + Vector3(-1.2, 0.25, 0)), true)
		grid.add_child(boom)
		await _wait(0.12)
		await _shot("g7_wybuch_blysk", 1)
		await _wait(0.35)
		await _shot("g7_wybuch", 1)
		grid.add_child(AttackEffects.splash(grid.to_local(water + Vector3(1.4, 0, 0.4))))
		await _wait(0.45)
		await _shot("g8_plusk", 1)
	if _wants("mapa"):
		game.hud.root.visible = true
		game.rig.strategic.make_current()
		game._set_view(CameraRig.View.MAP)
		await _shot("g6_mapa", 60)
	quit()
