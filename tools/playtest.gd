extends SceneTree
## Automatyczny test rozgrywki w prawdziwej scenie (działa też z --headless, tak jak w CI):
##   godot --headless --script res://tools/playtest.gd
## Gra kilka pełnych partii z komputerem (z pomijaniem animacji), sprawdza menu w trakcie
## animacji, nową bitwę w trakcie salwy, powrót do menu i koniec gry. Kod wyjścia 1 = błąd.

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fail += 1
		push_error("PLAYTEST FAIL: " + msg)
	else:
		print("ok  ", msg)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _wait_idle(game) -> void:
	var guard := 0
	while game.state == game.State.ANIMATING and guard < 3000:
		game.director.skip_all()
		await process_frame
		guard += 1


func _start(game) -> void:
	game._new_game()
	await _frames(2)
	game._randomize_fleet()
	game._start_battle()
	await _frames(2)


func _fire(game, cell: Vector2i) -> void:
	game._cursor = cell
	game._fire_at_cursor()


func _play_to_end(game) -> int:
	var shots := 0
	for y in 10:
		for x in 10:
			if game.state == game.State.OVER:
				return shots
			if game.state != game.State.PLAYER_TURN:
				await _wait_idle(game)
			if game.session.enemy_board.cell_state(Vector2i(x, y)) != BoardModel.CellState.UNKNOWN:
				continue
			_fire(game, Vector2i(x, y))
			shots += 1
			await _wait_idle(game)
	return shots


func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await _frames(10)
	_check(game.hud.menu.visible, "start w menu głównym")

	# 1. Menu w trakcie animacji: pauza, powrót, animacja kończy się normalnie.
	await _start(game)
	_check(game.state == game.State.PLAYER_TURN, "bitwa rozpoczęta")
	_fire(game, Vector2i(0, 0))
	await _frames(5)
	game._open_menu()
	_check(paused and game.hud.menu.visible and game.hud.menu_in_game, "menu w trakcie salwy wstrzymuje grę")
	await _frames(30)
	_check(game.state == game.State.ANIMATING, "w pauzie animacja stoi")
	game._resume()
	_check(not paused and not game.hud.menu.visible, "powrót do bitwy")
	await _wait_idle(game)
	_check(game.state == game.State.PLAYER_TURN or game.state == game.State.OVER, "po powrocie kolejka dokończona")

	# 2. Nowa bitwa z menu w trakcie salwy: stara kolejka nie przecieka do nowej partii.
	var free_cell := Vector2i(-1, -1)
	for c in 100:
		var cell := Vector2i(c % 10, c / 10)
		if game.session.enemy_board.cell_state(cell) == BoardModel.CellState.UNKNOWN:
			free_cell = cell
			break
	_fire(game, free_cell)
	await _frames(5)
	game._open_menu()
	await _start(game)
	await _frames(60)
	_check(not paused, "nowa bitwa zdejmuje pauzę")
	_check(game.state == game.State.PLAYER_TURN, "nowa bitwa w stanie PLAYER_TURN (%d)" % game.state)
	_check(game.session.player_shots == 0, "w nowej bitwie brak strzałów ze starej")
	_check(game.hud.log_list.get_child_count() <= 1, "dziennik nowej bitwy pusty")

	# 3. Pełne partie do końca na każdym poziomie trudności.
	for d in [AiOpponent.Difficulty.EASY, AiOpponent.Difficulty.NORMAL, AiOpponent.Difficulty.HARD]:
		game._difficulty = d
		await _start(game)
		var shots: int = await _play_to_end(game)
		await _wait_idle(game)
		_check(game.state == game.State.OVER, "partia (poziom %d) skończona po %d strzałach" % [d, shots])
		_check(game.hud.end_screen.visible, "ekran końcowy widoczny")
		_check(game.session.is_over(), "sesja rozstrzygnięta")

	# 4. Esc na ekranie końcowym i powrót do menu.
	game._back_to_menu()
	await _frames(5)
	_check(game.state == game.State.MENU and game.hud.menu.visible and not game.hud.menu_in_game, "powrót do menu głównego")
	_check(not game.hud.end_screen.visible, "ekran końcowy schowany")

	print("PLAYTEST: ", "OK" if _fail == 0 else "%d błędów" % _fail)
	quit(1 if _fail > 0 else 0)
