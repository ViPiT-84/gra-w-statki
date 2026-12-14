extends SceneTree
## Przycięcia w rendererze Compatibility (poprawka 4.1.1): dwie bitwy po 14 strzałów o stałym ziarnie,
## wypisuje każdą klatkę dłuższą niż 60 ms z fazą gry. Pierwsza bitwa pokazuje kompilację shaderów,
## druga to, co zostaje. Bez pamięci shaderów Mesy i bez rozgrzewki (porównanie):
##   MESA_SHADER_CACHE_DISABLE=true xvfb-run -a godot --rendering-method gl_compatibility \
##     --resolution 480x270 --script res://tools/hitch_probe.gd -- --web [--no-warmup]
var _phase := "start"
var _last := 0
var _spikes := []
var _game

func _init() -> void:
	_run.call_deferred()

func _process(_d: float) -> bool:
	var now := Time.get_ticks_usec()
	if _last > 0:
		var ms := (now - _last) / 1000.0
		if ms > 60.0:
			_spikes.append("%s %.0f ms" % [_phase, ms])
	_last = now
	return false

func _hits(b) -> int:
	var n := 0
	for yy in 10:
		for xx in 10:
			if b.cell_state(Vector2i(xx, yy)) != BoardModel.CellState.UNKNOWN:
				n += 1
	return n

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	_game = load("res://scenes/main.tscn").instantiate()
	_game.fixed_seed = 4242
	root.add_child(_game)
	if "--no-warmup" in OS.get_cmdline_user_args():
		var w = _game.get_node_or_null("ShaderWarmup")
		if w:
			w.free()
	_phase = "menu"
	await _frames(120)
	for round in 2:
		await _battle(round)
	for s in _spikes:
		print("SPIKE ", s)
	print("SPIKES: ", _spikes.size())
	quit()

func _battle(round: int) -> void:
	_phase = "nowa gra %d" % round
	_game._new_game()
	await _frames(30)
	_game._randomize_fleet()
	_game._start_battle()
	await _frames(60)
	var shots := 0
	for y in 10:
		for x in 10:
			if shots >= 14 or _game.state == _game.State.OVER:
				break
			var g := 0
			while _game.state != _game.State.PLAYER_TURN and g < 2000:
				await process_frame
				g += 1
			if _game.session.enemy_board.cell_state(Vector2i(x, y)) != BoardModel.CellState.UNKNOWN:
				continue
			var hitsb: int = _hits(_game.session.player_board)
			_phase = "gra %d strzał %d (%d,%d)" % [round, shots, x, y]
			_game._cursor = Vector2i(x, y)
			_game._fire_at_cursor()
			_phase += " ja:%d wróg:+%d" % [_game.session.enemy_board.cell_state(Vector2i(x, y)), _hits(_game.session.player_board) - hitsb]
			shots += 1
			await _frames(5)
	_phase = "koniec"
	await _frames(30)
