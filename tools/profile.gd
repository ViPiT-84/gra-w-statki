extends SceneTree
## Profil wydajności sceny (wymaga ekranu, np. xvfb-run):
##   godot --resolution 1600x900 --script res://tools/profile.gd -- [jakość 0..2]
## Dla kilku typowych momentów gry wypisuje liczbę węzłów, obiektów, wywołań rysowania,
## prymitywów, pamięć wideo i czas klatki. Czas klatki pod xvfb to rendering programowy,
## więc porównujemy go tylko względnie; liczby obiektów i wywołań rysowania są prawdziwe.

var _out: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _measure(label: String, frames := 40) -> void:
	await _frames(10)
	var t0 := Time.get_ticks_usec()
	await _frames(frames)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / frames
	var line := "%-34s | węzły %5d | obiekty %4d | draw %4d | prymitywy %8d | VRAM %5.1f MB | %6.1f ms/klatkę | sieroty %d" % [
		label,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		ms,
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
	]
	print(line)
	_out.append(line)


func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await _frames(3)
	var quality := int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else 2
	game.apply_quality(quality)
	print("jakość grafiki: ", quality)
	await _measure("menu")
	game._new_game()
	game._randomize_fleet()
	game._start_battle()
	await _measure("bitwa, izometria")
	game._set_view(CameraRig.View.MAP)
	await _measure("bitwa, mapa 2D")
	game._set_view(CameraRig.View.DIORAMA)
	# Wszystkie wrogie okręty widoczne i pożary: najcięższy kadr bitwy.
	game.enemy_grid.reveal_all(Palette.SUNK)
	for ship in game.session.player_board.ships:
		for c in ship.cells():
			game.player_grid.add_fire(c)
	await _measure("20 pożarów + wszystkie okręty")
	game.enemy_grid.setup(game.session.enemy_board, false, "WODY WROGA")
	for ship in game.session.player_board.ships:
		for c in ship.cells():
			game.player_grid.clear_fire(c)
	# Pełna partia: czy po niej węzłów nie przybywa (wycieki efektów).
	var before := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	for y in 10:
		for x in 10:
			if game.state == game.State.OVER:
				break
			if game.state != game.State.PLAYER_TURN:
				while game.state == game.State.ANIMATING:
					game.director.skip_all()
					await process_frame
			game._cursor = Vector2i(x, y)
			game._fire_at_cursor()
			while game.state == game.State.ANIMATING:
				game.director.skip_all()
				await process_frame
	await _frames(300)
	await _measure("po pełnej partii")
	var after := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	print("węzły przed partią %d, po %d" % [before, after])
	quit()
