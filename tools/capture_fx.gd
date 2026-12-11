extends SceneTree
## Klatki animacji interfejsu (decyzja 012): wejście menu, przejście do bitwy, raport z bitwy.
## Rendering programowy jest wolny, więc na czas nagrania czas gry jest spowolniony (SLOW),
## a klatki wychodzą równe. Nazwa klatki to czas gry w ms; GIF składa się z nich poza Godotem.
##   xvfb-run -a godot --resolution 960x540 --script res://tools/capture_fx.gd -- <katalog>

const SLOW := 0.05

var out_dir := "user://shots_fx"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	_run.call_deferred()


## Nagrywa `seconds` czasu gry.
func _clip(name: String, seconds: float) -> void:
	var dir := out_dir.path_join(name)
	DirAccess.make_dir_recursive_absolute(dir)
	var t0 := Time.get_ticks_msec()
	var game_time := 0.0
	while game_time < seconds:
		await process_frame
		game_time = (Time.get_ticks_msec() - t0) / 1000.0 * Engine.time_scale
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(dir.path_join("%06d.png" % roundi(game_time * 1000.0)))
	print("zapisano ", name)


func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	for i in 40:
		await process_frame
	game.hud.close_menu()
	for i in 5:
		await process_frame
	Engine.time_scale = SLOW
	# 1. Wejście menu: panel wsuwa się z lewej, pozycje pojawiają się po kolei.
	game.hud.open_menu(false)
	await _clip("menu", 1.2)
	# 2. Przejście: NOWA BITWA zasłania ekran pasami i odsłania bitwę.
	game.hud.new_game_button.pressed.emit()
	await _clip("przejscie", 1.1)
	# 3. Raport z bitwy: panel wskakuje, monety się odliczają.
	Engine.time_scale = 1.0
	for ship in game.session.enemy_board.ships:
		for c in ship.cells():
			while game.session.enemy_board.can_target(c):
				game.session.enemy_board.shoot(c)
	Engine.time_scale = SLOW
	game._enter(game.State.OVER)
	await _clip("raport", 1.6)
	Engine.time_scale = 1.0
	quit()
