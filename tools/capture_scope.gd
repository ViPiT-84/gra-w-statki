extends SceneTree
## Nagranie widoku strzału „Lornetka” w prawdziwej bitwie (wydanie 4.3): klatki JPG do katalogu.
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --resolution 1280x720 --fixed-fps 25 \
##     --script res://tools/capture_scope.gd -- <katalog> [trafienie|pudlo|zatopienie]
## Potem: ffmpeg -framerate 25 -i <katalog>/f%03d.jpg -pix_fmt yuv420p lornetka.mp4

var out_dir := "/tmp/scope"
var kind := "trafienie"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	if args.size() > 1:
		kind = args[1]
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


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
	game.weather_fx.set_weather(Weather.Kind.BREEZE, 0.2)
	game.weather_fx.snap()
	game.director.camera_mode = AttackDirector.CameraMode.ALWAYS
	game.director.shot_view = AttackDirector.ShotView.SCOPE
	for i in 30:
		await process_frame
	var cell := Vector2i(0, 0)
	var ships: Array = game.session.enemy_board.ships
	if kind == "trafienie":
		cell = ships[0].cells()[0]
	elif kind == "zatopienie":
		# Najmniejszy okręt: jeden strzał go zatapia.
		var small: Ship = ships[0]
		for s: Ship in ships:
			if s.length < small.length:
				small = s
		cell = small.cells()[0]
	else:
		for y in 10:
			for x in 10:
				if game.session.enemy_board.ship_at(Vector2i(x, y)) == null:
					cell = Vector2i(x, y)
	game._cursor = cell
	game._fire_at_cursor()
	var frame := 0
	while game.state == game.State.ANIMATING and frame < 400:
		await process_frame
		root.get_viewport().get_texture().get_image().save_jpg(out_dir.path_join("f%03d.jpg" % frame), 0.9)
		frame += 1
	print("klatek: ", frame)
	quit()
