extends SceneTree
## Minimalny runner testów logiki (bez dodatków). Uruchomienie:
##   godot --headless --script res://tests/run_tests.gd
## Docelowo zastąpimy go GdUnit4.

var _failures := 0
var _count := 0


func _initialize() -> void:
	_run_all.call_deferred()


func _run_all() -> void:
	for method in get_method_list():
		var name: String = method.name
		if name.begins_with("test_"):
			_count += 1
			call(name)
	print("%d testów, %d błędów" % [_count, _failures])
	quit(1 if _failures > 0 else 0)


func check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL: " + message)


func test_ship_cells() -> void:
	var ship := Ship.new(Vector2i(2, 3), 3, true)
	check(ship.cells() == [Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3)], "komórki statku poziomego")


func test_cannot_place_out_of_bounds() -> void:
	var board := BoardModel.new()
	check(board.place_ship(Vector2i(8, 0), 4, true) == null, "statek wystaje poza planszę")


func test_ships_cannot_touch() -> void:
	var board := BoardModel.new()
	board.place_ship(Vector2i(0, 0), 2, true)
	check(board.place_ship(Vector2i(2, 1), 1, true) == null, "styk rogiem jest zabroniony")
	check(board.place_ship(Vector2i(3, 0), 1, true) != null, "statek w odstępie 1 pola jest dozwolony")


func test_shoot_miss_hit_sunk() -> void:
	var board := BoardModel.new()
	board.place_ship(Vector2i(0, 0), 2, true)
	check(board.shoot(Vector2i(5, 5)) == BoardModel.ShotResult.MISS, "pudło")
	check(board.shoot(Vector2i(5, 5)) == BoardModel.ShotResult.INVALID, "drugi strzał w to samo pole")
	check(board.shoot(Vector2i(0, 0)) == BoardModel.ShotResult.HIT, "trafienie")
	check(board.shoot(Vector2i(1, 0)) == BoardModel.ShotResult.SUNK, "zatopienie")
	check(board.all_sunk(), "cała flota zatopiona")


func test_random_fleet_is_complete() -> void:
	var rng := RandomNumberGenerator.new()
	for seed_value in 50:
		rng.seed = seed_value
		var board := BoardModel.new()
		check(FleetPlacer.place_random(board, FleetRules.CLASSIC_FLEET, rng), "rozstawienie floty, seed %d" % seed_value)
		check(board.ships.size() == FleetRules.CLASSIC_FLEET.size(), "liczba statków, seed %d" % seed_value)


func test_ai_finishes_game_without_repeats() -> void:
	var rng := RandomNumberGenerator.new()
	for seed_value in 20:
		rng.seed = seed_value
		var board := BoardModel.new()
		FleetPlacer.place_random(board, FleetRules.CLASSIC_FLEET, rng)
		var ai := AiOpponent.new(seed_value)
		var shots := 0
		while not board.all_sunk() and shots < 100:
			var target := ai.choose_target(board)
			var result := board.shoot(target)
			check(result != BoardModel.ShotResult.INVALID, "AI nie powtarza strzałów, seed %d" % seed_value)
			ai.report(board, target, result)
			shots += 1
		check(board.all_sunk(), "AI kończy grę w 100 strzałach, seed %d" % seed_value)


func test_session_is_deterministic_for_seed() -> void:
	var a := GameSession.new(1234)
	var b := GameSession.new(1234)
	for i in a.enemy_board.ships.size():
		check(a.enemy_board.ships[i].cells() == b.enemy_board.ships[i].cells(), "ta sama flota wroga dla tego samego ziarna")


func test_session_miss_triggers_enemy_reply() -> void:
	var session := GameSession.new(7)
	session.randomize_player_fleet()
	var empty := Vector2i(-1, -1)
	for x in 10:
		for y in 10:
			if empty.x < 0 and session.enemy_board.ship_at(Vector2i(x, y)) == null:
				empty = Vector2i(x, y)
	var events := session.player_shoot(empty)
	check(events.size() >= 2, "po pudle gracza strzela przeciwnik")
	check(events[0].shooter == ShotEvent.Shooter.PLAYER and events[0].result == BoardModel.ShotResult.MISS, "pierwsze zdarzenie to pudło gracza")
	check(events[-1].result == BoardModel.ShotResult.MISS or events[-1].ends_game, "tura wroga kończy się pudłem albo końcem gry")
	check(session.player_shoot(empty).is_empty(), "drugi strzał w to samo pole jest odrzucany")


func test_session_hit_keeps_player_turn() -> void:
	var session := GameSession.new(7)
	session.randomize_player_fleet()
	var events := session.player_shoot(session.enemy_board.ships[0].cells()[0])
	check(events.size() == 1, "po trafieniu gracz strzela dalej")


func test_full_game_ends() -> void:
	var session := GameSession.new(99)
	session.randomize_player_fleet()
	var guard := 0
	while not session.is_over() and guard < 100:
		session.player_shoot(Vector2i(guard % 10, guard / 10))
		guard += 1
	check(session.is_over(), "partia kończy się najpóźniej po ostrzelaniu całej planszy")


func test_picking_round_trip_all_cells() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 900)
	root.add_child(vp)
	var rig := CameraRig.new()
	vp.add_child(rig)
	var grid := BoardGrid3D.new()
	grid.position.x = 6.6
	vp.add_child(grid)
	grid.setup(BoardModel.new(), false, "TEST")
	for view in [CameraRig.View.MAP, CameraRig.View.DIORAMA]:
		rig.set_view(view, false)
		var errors := 0
		for x in 10:
			for y in 10:
				var cell := Vector2i(x, y)
				if rig.strategic == null:
					check(false, "kamera nie została utworzona")
					return
				var screen := rig.strategic.unproject_position(grid.cell_center(cell))
				var hit = rig.pick_table_point(screen)
				if hit == null or grid.world_to_cell(hit) != cell:
					errors += 1
		check(errors == 0, "wybór pola myszą trafia we właściwe pole (widok %d, błędów: %d)" % [view, errors])
	vp.queue_free()


func _average_shots(difficulty: AiOpponent.Difficulty, games: int) -> float:
	var total := 0
	var rng := RandomNumberGenerator.new()
	for seed_value in games:
		rng.seed = 1000 + seed_value
		var board := BoardModel.new()
		FleetPlacer.place_random(board, FleetRules.CLASSIC_FLEET, rng)
		var ai := AiOpponent.new(seed_value, difficulty)
		var shots := 0
		while not board.all_sunk() and shots < 100:
			var target := ai.choose_target(board)
			var result := board.shoot(target)
			check(result != BoardModel.ShotResult.INVALID, "AI (poziom %d) nie powtarza strzałów" % difficulty)
			ai.report(board, target, result)
			shots += 1
		check(board.all_sunk(), "AI (poziom %d) kończy grę, seed %d" % [difficulty, seed_value])
		total += shots
	return float(total) / games


func test_difficulty_levels_are_ordered() -> void:
	var easy := _average_shots(AiOpponent.Difficulty.EASY, 25)
	var normal := _average_shots(AiOpponent.Difficulty.NORMAL, 25)
	var hard := _average_shots(AiOpponent.Difficulty.HARD, 25)
	print("średnia liczba strzałów do wygranej: łatwy %.1f, normalny %.1f, trudny %.1f" % [easy, normal, hard])
	check(easy > normal, "łatwy poziom potrzebuje więcej strzałów niż normalny")
	check(normal > hard, "normalny poziom potrzebuje więcej strzałów niż trudny")


func test_density_map_prefers_cells_next_to_hit() -> void:
	var board := BoardModel.new()
	board.place_ship(Vector2i(4, 4), 3, true)
	board.shoot(Vector2i(5, 4))
	var ai := AiOpponent.new(1, AiOpponent.Difficulty.HARD)
	var target := ai.choose_target(board)
	check(target in [Vector2i(4, 4), Vector2i(6, 4), Vector2i(5, 3), Vector2i(5, 5)], "trudne AI dobija obok trafienia, wybrało %s" % target)


## Gra sieciowa bez sieci: dwie sesje "zdalne" wymieniają strzały tak jak NetMatch.
func test_network_sessions_stay_in_sync() -> void:
	var a := GameSession.new(11, AiOpponent.Difficulty.NORMAL, true)
	var b := GameSession.new(22, AiOpponent.Difficulty.NORMAL, true)
	a.randomize_player_fleet()
	b.randomize_player_fleet()
	check(a.enemy_board.ships.is_empty(), "w grze sieciowej flota wroga nie jest losowana lokalnie")
	var shooter := a
	var target := b
	var guard := 0
	var next := {a: 0, b: 0}
	while not a.is_over() and not b.is_over() and guard < 400:
		guard += 1
		var i: int = next[shooter]
		next[shooter] = i + 1
		var cell := Vector2i(i % 10, i / 10)
		var incoming := target.resolve_incoming(cell)
		check(incoming != null, "strzał sieciowy w nowe pole jest przyjmowany")
		var cells: Array = incoming.ship.cells() if incoming.result == BoardModel.ShotResult.SUNK else []
		var outgoing := shooter.apply_outgoing(cell, incoming.result, cells)
		check(outgoing.result == incoming.result, "obie strony widzą ten sam wynik")
		check(shooter.enemy_board.cell_state(cell) == target.player_board.cell_state(cell), "plansza-cień zgadza się z planszą przeciwnika")
		if incoming.result == BoardModel.ShotResult.MISS:
			var t := shooter
			shooter = target
			target = t
	check(a.is_over() and b.is_over(), "obie strony wiedzą, że partia się skończyła")
	check(a.player_won() != b.player_won(), "dokładnie jedna strona wygrywa")
	check(b.resolve_incoming(Vector2i(0, 0)) == null, "po końcu partii strzały są odrzucane")


func test_game_flow_reaches_battle() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	if game == null or not game.has_method("_new_game"):
		check(false, "scena gry wczytuje się bez błędów skryptu")
		return
	root.add_child(game)
	check(game.state == game.State.MENU, "gra startuje w menu")
	game._new_game()
	check(game.state == game.State.PLACEMENT, "nowa gra przechodzi do rozstawienia")
	check(game.hud.action_button.disabled, "bitwy nie da się zacząć bez floty")
	game._randomize_fleet()
	check(not game.hud.action_button.disabled, "po wylosowaniu floty można zacząć bitwę")
	game._on_action()
	check(game.state == game.State.PLAYER_TURN, "przycisk akcji rozpoczyna bitwę")
	check(game.hud.action_button.text.begins_with("OGNIA"), "w turze gracza przycisk akcji to OGNIA")
	# Wykluczenie pól wokół zatopionego okrętu blokuje strzał (decyzja 004).
	var ship: Ship = game.session.enemy_board.ships[0]
	game.auto_exclude = true
	game._exclude_around(ship)
	var near: Vector2i = game.session.enemy_board.neighbours_of(ship)[0]
	game._cursor = near
	game._refresh_cursor()
	check(game.hud.action_button.disabled, "w pole wykluczone nie da się strzelić")
	# Zakładka Widok: wyłączenie dziennika chowa prawą kolumnę, Tab chowa panele boczne.
	game.hud.log_check.button_pressed = false
	check(not game.hud.side_right.visible, "wyłączony dziennik ostrzału znika z ekranu")
	game.hud.log_check.button_pressed = true
	game.hud.toggle_focus()
	check(not game.hud.side_left.visible and not game.hud.side_right.visible, "Tab chowa panele boczne")
	game.hud.toggle_focus()
	check(game.hud.side_left.visible, "drugi Tab przywraca panele")
	check(is_equal_approx(game.get_window().content_scale_factor, 1.0), "skala interfejsu jest zawsze 100%")
	game.queue_free()


func test_network_rejects_malformed_results() -> void:
	var net := NetMatch.new()
	net.session = GameSession.new(3, AiOpponent.Difficulty.NORMAL, true)
	var c := Vector2i(2, 2)
	check(net._valid_result(c, BoardModel.ShotResult.MISS, []), "zwykłe pudło jest przyjmowane")
	check(net._valid_result(c, BoardModel.ShotResult.SUNK, [Vector2i(2, 2), Vector2i(3, 2)]), "poprawne zatopienie jest przyjmowane")
	check(not net._valid_result(c, 7, []), "nieznany wynik jest odrzucany")
	check(not net._valid_result(c, BoardModel.ShotResult.SUNK, [Vector2i(5, 5)]), "zatopienie bez ostrzelanego pola jest odrzucane")
	check(not net._valid_result(c, BoardModel.ShotResult.SUNK, [Vector2i(2, 2), Vector2i(4, 2)]), "nieciągły okręt jest odrzucany")
	check(not net._valid_result(c, BoardModel.ShotResult.SUNK, ["x"]), "zły typ danych jest odrzucany")
	net.free()


func test_fleet_proof_detects_lies() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var real := BoardModel.new()
	FleetPlacer.place_random(real, FleetRules.CLASSIC_FLEET, rng)
	var fleet := FleetProof.encode(real)
	var salt := FleetProof.new_salt()
	var commit := FleetProof.commitment(salt, fleet)
	# Uczciwa gra: plansza-cień zbudowana z prawdziwych odpowiedzi.
	var shadow := BoardModel.new()
	var probe := BoardModel.new()
	for entry in fleet:
		probe.place_ship(Vector2i(entry[0], entry[1]), entry[2], entry[3] == 1)
	for i in 40:
		var cell := Vector2i(i % 10, i / 10)
		var r := probe.shoot(cell)
		var cells: Array = probe.ship_at(cell).cells() if r == BoardModel.ShotResult.SUNK else []
		shadow.record_result(cell, r, cells)
	check(FleetProof.verify(commit, salt, fleet, shadow).ok, "uczciwa flota przechodzi weryfikację")
	check(not FleetProof.verify(commit, "zla-sol", fleet, shadow).ok, "zła sól jest wykrywana")
	# Kłamstwo: pudło zgłoszone tam, gdzie stał okręt.
	var liar := BoardModel.new()
	var ship_cell: Vector2i = real.ships[0].origin
	liar.record_result(ship_cell, BoardModel.ShotResult.MISS, [])
	var verdict := FleetProof.verify(commit, salt, fleet, liar)
	check(not verdict.ok, "fałszywe pudło jest wykrywane")
	# Podmiana floty po bitwie.
	var other := BoardModel.new()
	rng.seed = 78
	FleetPlacer.place_random(other, FleetRules.CLASSIC_FLEET, rng)
	check(not FleetProof.verify(commit, salt, FleetProof.encode(other), shadow).ok, "podmiana floty jest wykrywana")


func test_neighbours_of_sunk_ship() -> void:
	var board := BoardModel.new()
	var ship := board.place_ship(Vector2i(0, 0), 2, true)
	var n := board.neighbours_of(ship)
	check(n.size() == 4, "okręt 2-masztowy w rogu ma 4 sąsiednie pola (jest %d)" % n.size())
	check(n.has(Vector2i(2, 1)) and not n.has(Vector2i(1, 0)), "sąsiedzi obejmują skos i pomijają sam okręt")
	var mid := BoardModel.new()
	check(mid.neighbours_of(mid.place_ship(Vector2i(4, 4), 1, true)).size() == 8, "pojedynczy okręt w środku ma 8 sąsiadów")
