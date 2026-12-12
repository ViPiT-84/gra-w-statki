extends SceneTree
## Zrzuty czytelności znaczników na falach (decyzja 016, wydanie 2.0.1): plansza wroga pełna
## pudeł, trafień, zatopień i kropek wykluczenia, sztorm, kilka chwil po sobie. Uruchomienie:
##   xvfb-run -a godot --resolution 1600x900 --script res://tools/capture_waves.gd -- <katalog>

var out_dir := "user://shots_waves"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _shot(name: String, frames := 20) -> void:
	for i in frames:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("zapisano ", name)


func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.settings.weather_on = true
	game.weather_fx.enabled = true
	game._new_game()
	game._randomize_fleet()
	game._start_battle()
	var grid: BoardGrid3D = game.enemy_grid
	for y in 10:
		for x in 10:
			var c := Vector2i(x, y)
			match (x * 7 + y * 3) % 5:
				0, 1:
					grid.show_marker(c, BoardModel.CellState.MISS)
				2:
					grid.show_excluded(c)
				3:
					grid.show_marker(c, BoardModel.CellState.HIT)
				4:
					grid.show_marker(c, BoardModel.CellState.SUNK)
	var fx: WeatherFx = game.weather_fx
	for kind in [Weather.Kind.BREEZE, Weather.Kind.STORM]:
		game.weather.kind = kind
		game._update_mood(false)
		fx.snap()
		var tag := "wiatr" if kind == Weather.Kind.BREEZE else "sztorm"
		game._set_view(CameraRig.View.DIORAMA)
		for i in 3:
			await _shot("fale_%s_izo_%d" % [tag, i], 37)
		game._set_view(CameraRig.View.MAP)
		await _shot("fale_%s_mapa" % tag, 40)
	game.queue_free()
	await process_frame
	quit()
