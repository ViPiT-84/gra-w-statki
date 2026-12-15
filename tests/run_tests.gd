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
	check(game.weather != null and game.hud.weather_label.text != "", "partia ma pogodę widoczną w górnym pasku")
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


# --- M5: pancerz, bronie specjalne, ekonomia i osiągnięcia (decyzja 010) ---

func _armored_ship(origin: Vector2i, length: int, horizontal: bool, plates: int) -> Ship:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var ship := Ship.new(origin, length, horizontal)
	ship.add_armor(plates, rng)
	return ship


func test_armor_adds_hp_on_distinct_cells() -> void:
	var ship := _armored_ship(Vector2i(0, 0), 3, true, 2)
	check(ship.armor_plates() == 2, "dwie płyty pancerza")
	check(ship.total_hp() == 5, "okręt 3-polowy z 2 płytami ma 5 punktów życia")
	var rng := RandomNumberGenerator.new()
	var tiny := Ship.new(Vector2i(0, 0), 2, true)
	check(tiny.add_armor(5, rng) == 2, "nie więcej płyt niż pól okrętu")


func test_armored_cell_survives_first_hit_and_ship_sinks_last() -> void:
	var board := BoardModel.new()
	var ship := board.place_ship(Vector2i(2, 2), 2, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	ship.add_armor(1, rng)
	var plain: Vector2i = ship.cells()[0] if ship.hp_at(ship.cells()[0]) == 1 else ship.cells()[1]
	var plated: Vector2i = ship.cells()[1] if plain == ship.cells()[0] else ship.cells()[0]
	check(board.shoot(plain) == BoardModel.ShotResult.HIT, "zwykłe pole zniszczone jednym strzałem")
	check(board.shoot(plated) == BoardModel.ShotResult.DAMAGED, "pole z płytą wytrzymuje pierwsze trafienie")
	check(board.cell_state(plated) == BoardModel.CellState.DAMAGED, "pole jest oznaczone jako uszkodzone")
	check(not ship.is_sunk() and not board.all_sunk(), "okręt jeszcze nie zatonął")
	check(board.can_target(plated), "uszkodzone pole można ostrzelać ponownie")
	check(board.shoot(plain) == BoardModel.ShotResult.INVALID, "zniszczone pole nie przyjmuje strzału")
	check(board.shoot(plated) == BoardModel.ShotResult.SUNK, "drugie trafienie topi okręt")
	check(board.cell_state(plated) == BoardModel.CellState.SUNK and board.cell_state(plain) == BoardModel.CellState.SUNK, "po zatopieniu wszystkie pola to SUNK")


func test_armor_block_ends_turn() -> void:
	check(GameSession.keeps_turn(BoardModel.ShotResult.HIT), "trafienie: strzelasz dalej")
	check(GameSession.keeps_turn(BoardModel.ShotResult.SUNK), "zatopienie: strzelasz dalej")
	check(not GameSession.keeps_turn(BoardModel.ShotResult.MISS), "pudło: ruch przeciwnika")
	check(not GameSession.keeps_turn(BoardModel.ShotResult.DAMAGED), "pancerz wytrzymał: ruch przeciwnika")
	# Gracz trafia w pole z płytą pancerza: po strzale odpowiada przeciwnik.
	var session := GameSession.new(77)
	session.start_rejs(Loadout.new())
	session.randomize_player_fleet()
	var plated := Vector2i(-1, -1)
	for ship in session.enemy_board.ships:
		if ship.length >= 2:
			ship.add_plate_at(ship.cells()[0])
			plated = ship.cells()[0]
			break
	var events := session.player_shoot(plated)
	check(events.size() >= 2 and events[0].result == BoardModel.ShotResult.DAMAGED, "pierwszy strzał w płytę: pancerz wytrzymał")
	check(events.size() >= 2 and events[1].shooter == ShotEvent.Shooter.ENEMY, "po pancerzu strzela przeciwnik")
	# Przeciwnik też traci turę na naszym pancerzu: jego seria kończy się na płycie.
	for e in events.slice(1):
		if e.result == BoardModel.ShotResult.DAMAGED:
			check(e == events[-1], "seria wroga kończy się na naszym pancerzu")


func test_battle_loot_live() -> void:
	check(BattleLoot.coins_for(BoardModel.ShotResult.HIT) == 1, "trafienie: 1 moneta łupu")
	check(BattleLoot.coins_for(BoardModel.ShotResult.SUNK) == 4, "zatopienie: 1 + 3 monety łupu")
	check(BattleLoot.coins_for(BoardModel.ShotResult.MISS) == 0 and BattleLoot.coins_for(BoardModel.ShotResult.DAMAGED) == 0, "pudło i pancerz nie płacą")
	# Gracz trafia każde pole floty wroga: łup to 20 pól i 10 premii za zatopienie.
	var session := GameSession.new(91)
	session.randomize_player_fleet()
	var shown := 0
	for ship in session.enemy_board.ships.duplicate():
		for cell in ship.cells():
			for e in session.player_shoot(cell):
				if e.shooter == ShotEvent.Shooter.PLAYER:
					shown += e.loot
				else:
					check(e.loot == 0, "strzały wroga nie dają łupu")
	check(session.player_won(), "cała flota wroga zatopiona")
	# 20 pól i 10 zatopień to 50, a seria 20 trafień bez pudła dokłada 3×1 + 15×2 (wydanie 2.4).
	check(session.loot == 83 and shown == 83, "łup z pełnej floty bez pudła: 83 (jest %d, pokazany %d)" % [session.loot, shown])
	var summary := session.make_summary()
	check(summary.loot == 83, "podsumowanie niesie łup")
	check(RewardCalculator.compute(summary, 0).loot == 83, "nagroda wypłaca łup")
	check(BattleLoot.estimate(20, 10) == 50, "łup odtworzony z liczników zgadza się z pełną flotą")
	check(is_equal_approx(RewardCalculator.daily_factor(0), 1.0) and is_equal_approx(RewardCalculator.daily_factor(10), 0.25), "mnożnik dzienny")


func test_hit_streak() -> void:
	check(BattleLoot.streak_bonus(1) == 0 and BattleLoot.streak_bonus(2) == 0, "pierwsze dwa trafienia bez premii")
	check(BattleLoot.streak_bonus(3) == 1 and BattleLoot.streak_bonus(5) == 1, "od 3. trafienia +1")
	check(BattleLoot.streak_bonus(6) == 2 and BattleLoot.streak_bonus(20) == 2, "od 6. trafienia +2, nie więcej")
	var session := GameSession.new(93)
	session.randomize_player_fleet()
	var big: Ship = null
	for ship in session.enemy_board.ships:
		if ship.length == 4:
			big = ship
	var loots: Array[int] = []
	for cell in big.cells():
		var e: ShotEvent = session.player_shoot(cell)[0]
		loots.append(e.loot)
	check(session.streak == 4, "cztery trafienia z rzędu (jest %d)" % session.streak)
	check(loots == [1, 1, 2, 5], "łup w serii: 1, 1, 1+1, 4+1 (jest %s)" % str(loots))
	# Pudło przerywa serię.
	var water := Vector2i(-1, -1)
	for y in 10:
		for x in 10:
			if water.x < 0 and session.enemy_board.ship_at(Vector2i(x, y)) == null and session.enemy_board.can_target(Vector2i(x, y)):
				water = Vector2i(x, y)
	var miss: ShotEvent = session.player_shoot(water)[0]
	check(miss.streak == 0 and session.streak == 0 and session.best_streak == 4, "pudło zeruje serię, rekord zostaje")
	check(int(session.make_summary().stats["best_streak"]) == 4, "rekord serii trafia do podsumowania")
	var profile := PlayerProfile.new()
	Progression.finish_match(profile, session.make_summary(), "2026-12-13")
	var other := _summary(false, 10, 2, 0, AiOpponent.Difficulty.NORMAL)
	other.stats = {"best_streak": 2}
	Progression.finish_match(profile, other, "2026-12-13")
	check(profile.stat("best_streak") == 4, "rekord serii w profilu to maksimum, nie suma")


func test_daily_reward_streak() -> void:
	check(DailyReward.days_between("2026-12-31", "2027-01-01") == 1, "dni między datami przez nowy rok")
	var p := PlayerProfile.new()
	var r1 := DailyReward.claim(p, "2026-12-13")
	check(int(r1["day"]) == 1 and p.coins == 30, "pierwszy dzień: 30 monet")
	check(DailyReward.claim(p, "2026-12-13").is_empty(), "drugi raz tego samego dnia nic")
	for d in range(14, 20):
		DailyReward.claim(p, "2026-12-%d" % d)
	check(p.daily_streak == 7, "siedem dni z rzędu (jest %d)" % p.daily_streak)
	check(p.medals == 1, "siódmy dzień to skrzynia z medalem")
	var chest := DailyReward.reward_for(7, "2026-12-19")
	check(chest == DailyReward.reward_for(7, "2026-12-19"), "skrzynia stała dla danego dnia")
	check(int(chest["extra"]) >= 0 and int(chest["extra"]) <= DailyReward.CHEST_EXTRA_MAX, "dodatek w skrzyni w granicach")
	check(DailyReward.streak_today(p, "2026-12-20") == 1, "po skrzyni seria zaczyna się od nowa")
	check(DailyReward.streak_today(p, "2026-12-25") == 1, "przerwa zaczyna serię od 1")
	var back := PlayerProfile.from_dict(p.to_dict())
	check(back.daily_day == "2026-12-19" and back.daily_streak == 7, "seria dni zapisuje się w profilu")


func test_fleet_puzzle() -> void:
	var a := FleetPuzzle.for_day("2026-12-13")
	var b := FleetPuzzle.for_day("2026-12-13")
	check(a.rows == b.rows and a.cols == b.cols and a.hints == b.hints, "zagadka dnia jest taka sama dla wszystkich")
	var total := 0
	for n in a.rows:
		total += n
	check(total == 20, "liczby w wierszach sumują się do 20 pól floty")
	check(a.hints.size() == FleetPuzzle.HINT_SHIPS + FleetPuzzle.HINT_WATER, "6 podpowiedzi")
	check(a.is_solved(a.solution.duplicate()), "rozwiązanie wzorcowe jest poprawne")
	var wrong := a.solution.duplicate()
	wrong.erase(wrong.keys()[0])
	check(not a.is_solved(wrong), "brak jednego pola to nie rozwiązanie")
	check(not a.is_solved({}), "pusta plansza to nie rozwiązanie")
	# Inne ziarna: wzorzec zawsze poprawny.
	for s in 20:
		var p := FleetPuzzle.from_seed(1000 + s)
		check(p.is_solved(p.solution.duplicate()), "wzorzec ziarna %d poprawny" % s)
	var prof := PlayerProfile.new()
	check(int(FleetPuzzle.reward(prof, "2026-12-13").get("coins", 0)) == FleetPuzzle.COINS, "nagroda za zagadkę")
	check(FleetPuzzle.reward(prof, "2026-12-13").is_empty(), "nagroda za zagadkę raz dziennie")


func test_seas() -> void:
	check(Seas.size_of(Seas.BALTIC) == 10 and Seas.fleet_of(Seas.BALTIC) == FleetRules.CLASSIC_FLEET, "Bałtyk to klasyczne zasady")
	check(Seas.is_unlocked(Seas.BALTIC, 0) and not Seas.is_unlocked(Seas.ATLANTIC, 0), "Atlantyk zablokowany na starcie")
	check(Seas.is_unlocked(Seas.ATLANTIC, Seas.required_rank(Seas.ATLANTIC)), "stopień odblokowuje Atlantyk")
	check(Seas.find("nieznany")["id"] == Seas.BALTIC, "nieznany akwen to Bałtyk")
	for id in [Seas.NORTH, Seas.ATLANTIC]:
		var density := float(Seas.cells_of(id)) / float(Seas.size_of(id) * Seas.size_of(id))
		check(density > 0.14 and density < 0.22, "%s: gęstość floty %.2f" % [id, density])
		for difficulty in [AiOpponent.Difficulty.EASY, AiOpponent.Difficulty.HARD]:
			var session := GameSession.new(40 + difficulty, difficulty, false, id)
			session.randomize_player_fleet()
			check(session.player_board.size == Seas.size_of(id) and session.enemy_board.ships.size() == Seas.fleet_of(id).size(), "%s: plansze i flota" % id)
			# Gracz strzela po kolei, przeciwnik odpowiada; partia musi się skończyć.
			var guard := 0
			while not session.is_over() and guard < 400:
				guard += 1
				var cell := Vector2i(guard % session.enemy_board.size, (guard / session.enemy_board.size) % session.enemy_board.size)
				if session.enemy_board.can_target(cell):
					session.player_shoot(cell)
			check(session.is_over(), "%s, poziom %d: partia się kończy" % [id, difficulty])
	var s1 := _summary(true, 100, 30, 16, AiOpponent.Difficulty.NORMAL)
	s1.sea = Seas.ATLANTIC
	s1.loot = 0
	check(RewardCalculator.compute(s1, 0).base == roundi(40 * Seas.pay(Seas.ATLANTIC)), "Atlantyk płaci więcej")
	# Powtórka pamięta akwen.
	var session := GameSession.new(5, AiOpponent.Difficulty.NORMAL, false, Seas.NORTH)
	session.randomize_player_fleet()
	var fleets := {"player": MatchRecord.snapshot_board(session.player_board), "enemy": MatchRecord.snapshot_board(session.enemy_board)}
	var c: Vector2i = session.enemy_board.ships[0].cells()[0]
	var shots := [MatchRecord.shot_entry(session.player_shoot(c)[0])]
	var rep := MatchRecord.replay(MatchRecord.make(session, fleets, shots, 1, "2026-12-13"))
	check(rep["sea"] == Seas.NORTH and (rep["enemy"] as BoardModel).size == 12, "powtórka odbudowuje plansze 12×12")
	check((rep["enemy"] as BoardModel).ships.size() == 13, "powtórka odbudowuje całą flotę Morza Północnego")
	check(GameSession.new(1, AiOpponent.Difficulty.NORMAL, true, Seas.ATLANTIC).sea == Seas.BALTIC, "gra sieciowa zawsze na Bałtyku")


func _water_cell(board: BoardModel) -> Vector2i:
	for y in board.size:
		for x in board.size:
			var c := Vector2i(x, y)
			if board.ship_at(c) == null and board.can_target(c) and not board.mines.has(c):
				return c
	return Vector2i(-1, -1)


func test_custom_battle_rules() -> void:
	# Rafy: te same pola na obu planszach, bez okrętów i bez strzałów.
	var s := GameSession.new(11, AiOpponent.Difficulty.NORMAL, false, Seas.NORTH)
	s.start_custom(false, 6, 0)
	check(s.enemy_board.reefs.size() == 6 and s.player_board.reefs == s.enemy_board.reefs, "6 raf na obu planszach")
	check(s.enemy_board.ships.size() == Seas.fleet_of(Seas.NORTH).size(), "flota wroga rozstawiona omija rafy")
	for c in s.enemy_board.reefs:
		check(s.enemy_board.ship_at(c) == null and not s.enemy_board.can_target(c), "na rafie nie ma okrętu i nie da się w nią strzelić")
	s.randomize_player_fleet()
	for c in s.player_board.reefs:
		check(s.player_board.ship_at(c) == null, "flota gracza omija rafy")
	# Salwa: gracz ma tyle strzałów, ile ma pływających okrętów.
	var v := GameSession.new(12)
	v.start_custom(true, 0, 0)
	v.randomize_player_fleet()
	v.begin_battle()
	check(v.salvo_left == 10, "salwa: 10 strzałów na start (jest %d)" % v.salvo_left)
	var first := v.player_shoot(_water_cell(v.enemy_board))
	check(first.size() == 1 and v.salvo_left == 9, "po jednym strzale salwy przeciwnik jeszcze nie strzela")
	var turn: Array[ShotEvent] = []
	while v.salvo_left > 1:
		v.player_shoot(_water_cell(v.enemy_board))
	turn = v.player_shoot(_water_cell(v.enemy_board))
	var enemy_shots := 0
	for e in turn:
		if e.shooter == ShotEvent.Shooter.ENEMY:
			enemy_shots += 1
	check(enemy_shots == 10 or v.is_over(), "przeciwnik odpowiada salwą 10 strzałów (jest %d)" % enemy_shots)
	check(v.salvo_left == GameSession.salvo_shots(v.player_board), "nowa salwa gracza po turze wroga")
	# Miny: strzał w minę to pudło, a strzelający traci kolejkę (przeciwnik strzela dwa razy).
	var m := GameSession.new(13)
	m.start_custom(false, 0, 3)
	m.randomize_player_fleet()
	m.begin_battle()
	check(m.enemy_board.mines.size() == 3 and m.player_board.mines.size() == 3, "po 3 miny na planszy")
	for c in m.enemy_board.mines:
		check(m.enemy_board.ship_at(c) == null, "mina leży na wolnej wodzie")
	var mine_cell: Vector2i = m.enemy_board.mines.keys()[0]
	var ev := m.player_shoot(mine_cell)
	check(ev[0].mine and ev[0].result == BoardModel.ShotResult.MISS, "strzał w minę to pudło z miną")
	var enemy_misses := 0
	for e in ev.slice(1):
		if e.shooter == ShotEvent.Shooter.ENEMY and not GameSession.keeps_turn(e.result) and not e.mine:
			enemy_misses += 1
	check(enemy_misses >= 2 or m.is_over() or ev[-1].mine, "po minie przeciwnik ma dwie kolejki (pudła: %d)" % enemy_misses)
	var summary := m.make_summary()
	check(summary.mines == 3 and not summary.salvo, "podsumowanie zna zasady bitwy")
	# Partie z wszystkimi zasadami naraz zawsze się kończą.
	for seed_value in 6:
		var g := GameSession.new(200 + seed_value, AiOpponent.Difficulty.HARD, false, Seas.NORTH)
		g.start_custom(seed_value % 2 == 0, 5, 4)
		g.randomize_player_fleet()
		g.begin_battle()
		var guard := 0
		while not g.is_over() and guard < 600:
			guard += 1
			var c := Vector2i(guard % 12, (guard / 12) % 12)
			if g.enemy_board.can_target(c):
				g.player_shoot(c)
		check(g.is_over(), "ziarno %d: bitwa z salwą, rafami i minami się kończy" % seed_value)


func test_weekly_challenges() -> void:
	check(Weekly.week_of("2026-12-13") == "2026-12-07", "niedziela należy do tygodnia od poniedziałku 7.12")
	check(Weekly.week_of("2026-12-14") == "2026-12-14", "poniedziałek zaczyna tydzień")
	check(Weekly.week_of("dzien-3") == "dzien-3", "nieprawidłowa data nie wywraca wyzwań tygodnia")
	var ids := Weekly.for_week("2026-12-07", 0)
	check(ids.size() == 3 and ids == Weekly.for_week("2026-12-07", 0), "trzy wyzwania, te same dla tygodnia")
	check(not ("w_big" in ids), "wyzwanie dużych akwenów nie trafia do marynarza")
	var p := PlayerProfile.new()
	p.weekly_today("2026-12-13")
	p.weekly_ids.assign(["w_wins", "w_streak", "w_mines"])
	var s := _summary(true, 50, 20, 10, AiOpponent.Difficulty.NORMAL)
	s.mines = 3
	s.stats = {"best_streak": 7}
	var r := Progression.finish_match(p, s, "2026-12-13")
	check("w_streak" in r.weekly_done and not ("w_wins" in r.weekly_done), "seria 7 kończy wyzwanie serii")
	check(int(p.weekly_progress["w_mines"]) == 1 and int(p.weekly_progress["w_wins"]) == 1, "postęp wyzwań się dolicza")
	check(r.weekly_coins == 150 and r.weekly_medals == 1, "nagroda za wyzwanie tygodnia")
	s.stats = {"best_streak": 3}
	Progression.finish_match(p, s, "2026-12-13")
	check(int(p.weekly_progress["w_streak"]) == 7, "wyzwanie serii liczy najlepszy wynik, nie sumę")
	var back := PlayerProfile.from_dict(p.to_dict())
	check(back.weekly_key == "2026-12-07" and back.weekly_ids.size() == 3 and back.weekly_claimed.has("w_streak"), "wyzwania zapisują się w profilu")
	Progression.finish_match(p, s, "2026-12-14")
	check(p.weekly_key == "2026-12-14" and p.weekly_claimed.is_empty() or p.weekly_claimed.size() <= 1, "nowy tydzień losuje nowe wyzwania")


func test_captain_card_goals() -> void:
	var p := PlayerProfile.new()
	check(Achievements.earned(p) == 0, "nowy gracz bez osiągnięć")
	p.stats["sunk"] = 8
	p.stats["games"] = 1
	var goals := Achievements.closest(p, 3)
	check(goals.size() == 3, "trzy najbliższe cele")
	check(goals[0]["id"] == "sunk_10", "najbliżej: Zatapiacz (8/10)")
	for g in goals:
		check(not bool(g["hidden"]), "ukryte osiągnięcia nie są podpowiadane")
	check(is_equal_approx(Achievements.progress(Achievements.find("sunk_10"), p), 0.8), "postęp 80%")
	p.stats["sunk"] = 10
	Progression.award(p)
	check(Achievements.earned(p) == 1 and Achievements.progress(Achievements.find("sunk_10"), p) == 1.0, "zdobyte liczy się jako 100%")
	for g in Achievements.closest(p, 5):
		check(g["id"] != "sunk_10", "zdobyte znika z celów")
	check(WhatsNew.VERSION == "4.2" and WhatsNew.ITEMS.size() >= 8, "„Co nowego” opisuje drogę do 4.2")
	check(WhatsNew.ITEMS[0]["since"] == "4.2", "„Co nowego” zaczyna się od Stoczni na wierzchu")


func test_quality_pick() -> void:
	check(QualityPick.for_device(QualityPick.DEVICE_DISCRETE, true) == QualityPick.Level.HIGH, "karta dedykowana: wysoka")
	check(QualityPick.for_device(QualityPick.DEVICE_INTEGRATED, true) == QualityPick.Level.MEDIUM, "zintegrowana: średnia")
	check(QualityPick.for_device(QualityPick.DEVICE_CPU, true) == QualityPick.Level.LOW, "renderowanie na procesorze: niska")
	check(QualityPick.for_device(QualityPick.DEVICE_DISCRETE, false) == QualityPick.Level.MEDIUM, "OpenGL: co najwyżej średnia")
	check(QualityPick.for_device(QualityPick.DEVICE_VIRTUAL, false) == QualityPick.Level.LOW, "maszyna wirtualna na OpenGL: niska")
	for d in 5:
		for fp in [true, false]:
			check(QualityPick.for_device(d, fp) != QualityPick.Level.ULTRA, "Ultra tylko z wyboru gracza")
	check(QualityPick.NAMES.size() == 4, "cztery poziomy jakości")


func test_flagship_event() -> void:
	var s := GameSession.new(31, AiOpponent.Difficulty.NORMAL)
	s.start_flagship(Loadout.classic())
	var flag := s.flagship()
	check(flag != null and flag.length == 5, "wróg ma pięciopolowy okręt flagowy")
	check(s.enemy_board.ships.size() == 10 and s.fleet.size() == 10, "flota wroga 10 okrętów, nasza klasyczna")
	for c in flag.cells():
		check(flag.max_hp_at(c) >= 2, "każde pole okrętu flagowego ma pancerz")
	check(int(s.enemy_charges.get(Weapons.SALVO, 0)) >= 2, "wróg ma co najmniej dwie salwy")
	s.randomize_player_fleet()
	var loot_before := s.loot
	var sunk_event: ShotEvent = null
	for c in flag.cells():
		while s.enemy_board.can_target(c) and not s.is_over():
			for e in s.player_shoot(c):
				if e.shooter == ShotEvent.Shooter.PLAYER and e.result == BoardModel.ShotResult.SUNK:
					sunk_event = e
	check(sunk_event != null and sunk_event.loot >= BattleLoot.FLAGSHIP_COINS, "zatopienie okrętu flagowego daje wielki łup")
	check(int(s.stats["flagships_sunk"]) == 1, "licznik zatopionych flagowców")
	check(not s.player_won(), "jeszcze nie wygrana: eskorta pływa")
	for ship in s.enemy_board.ships:
		for c in ship.cells():
			while s.enemy_board.can_target(c) and not s.is_over():
				s.player_shoot(c)
	check(s.player_won() or s.is_over(), "zatopienie całej floty z flagowcem kończy bitwę")
	var summary := s.make_summary()
	check(summary.boss, "podsumowanie wie o okręcie flagowym")
	var p := PlayerProfile.new()
	summary.won = true
	var r := Progression.finish_match(p, summary, "2026-12-13")
	check(r.flagship_coins == Progression.FLAGSHIP_WIN_COINS and r.flagship_medals == 1, "pierwsza wygrana z flagowcem dnia")
	check("flagship_1" in r.achievements, "osiągnięcie Pogromca flagowców")
	check(Progression.finish_match(p, summary, "2026-12-13").flagship_coins == 0, "premia za flagowca raz dziennie")


func test_ai_finishes_games_against_armored_fleets() -> void:
	var rng := RandomNumberGenerator.new()
	for difficulty in [AiOpponent.Difficulty.EASY, AiOpponent.Difficulty.NORMAL, AiOpponent.Difficulty.HARD]:
		for seed_value in 8:
			rng.seed = 300 + seed_value
			var board := BoardModel.new()
			FleetPlacer.place_random(board, FleetRules.CLASSIC_FLEET, rng)
			for ship in board.ships:
				ship.add_armor(Upgrades.plates_for(ship.length, Upgrades.armor_max(ship.length)), rng)
			var ai := AiOpponent.new(seed_value, difficulty)
			var shots := 0
			var invalid := 0
			while not board.all_sunk() and shots < 250:
				var target := ai.choose_target(board)
				var result := board.shoot(target)
				if result == BoardModel.ShotResult.INVALID:
					invalid += 1
					break
				ai.report(board, target, result)
				shots += 1
			check(invalid == 0, "AI (poziom %d) nie strzela w niedozwolone pole przy pancerzu, seed %d" % [difficulty, seed_value])
			check(board.all_sunk(), "AI (poziom %d) kończy grę z pancerzem w 250 strzałach, seed %d" % [difficulty, seed_value])


func test_weapon_footprints() -> void:
	var board := BoardModel.new()
	check(Weapons.footprint(Weapons.SALVO, Vector2i(5, 5), true, board).size() == 5, "salwa w środku ma 5 pól")
	check(Weapons.footprint(Weapons.SALVO, Vector2i(0, 0), true, board).size() == 3, "salwa w rogu jest przycięta do 3 pól")
	check(Weapons.footprint(Weapons.TORPEDO, Vector2i(8, 3), true, board).size() == 2, "torpeda przy brzegu jest przycięta")
	check(Weapons.footprint(Weapons.TORPEDO, Vector2i(2, 2), false, board).size() == 5, "torpeda ma zasięg 5 pól")
	board.shoot(Vector2i(5, 5))
	check(not Vector2i(5, 5) in Weapons.targets(Weapons.SALVO, Vector2i(5, 5), true, board), "salwa pomija pola już rozstrzygnięte")


func _rejs_session(difficulty: AiOpponent.Difficulty, salvo: int, torpedo: int) -> GameSession:
	var session := GameSession.new(5, difficulty)
	var loadout := Loadout.new()
	if salvo > 0:
		loadout.charges[Weapons.SALVO] = salvo
	if torpedo > 0:
		loadout.charges[Weapons.TORPEDO] = torpedo
	session.start_rejs(loadout)
	session.randomize_player_fleet()
	session.enemy_board.ships.clear()
	return session


func _player_events(events: Array[ShotEvent]) -> Array[ShotEvent]:
	var out: Array[ShotEvent] = []
	for e in events:
		if e.shooter == ShotEvent.Shooter.PLAYER:
			out.append(e)
	return out


func test_torpedo_flies_along_line_and_stops_on_hit() -> void:
	var session := _rejs_session(AiOpponent.Difficulty.EASY, 0, 1)
	session.enemy_board.place_ship(Vector2i(3, 0), 2, true)
	var events := session.player_fire(Weapons.TORPEDO, Vector2i(0, 0), true)
	var mine := _player_events(events)
	check(mine.size() == 4, "torpeda ostrzeliwuje pola do pierwszego trafienia (jest %d)" % mine.size())
	check(mine[-1].result == BoardModel.ShotResult.HIT and mine[-1].cell == Vector2i(3, 0), "torpeda trafia pierwszy okręt na linii")
	check(mine[0].volley_id > 0 and mine[0].weapon == Weapons.TORPEDO, "zdarzenia mają numer salwy i broń")
	check(session.weapon_charges(Weapons.TORPEDO) == 0, "torpeda zużywa ładunek")
	check(events.size() > mine.size(), "po broni specjalnej strzela wróg (tura kończy się nawet po trafieniu)")
	check(session.player_fire(Weapons.TORPEDO, Vector2i(0, 5), true).is_empty(), "bez ładunku strzał jest odrzucany")
	check(session.weapon_charges(Weapons.TORPEDO) == 0, "ładunki nie schodzą poniżej zera")


func test_salvo_hits_plus_shape_and_counts_big_hit() -> void:
	var session := _rejs_session(AiOpponent.Difficulty.EASY, 1, 0)
	session.enemy_board.place_ship(Vector2i(5, 4), 3, false)
	session.enemy_board.place_ship(Vector2i(0, 9), 1, true)
	var events := session.player_fire(Weapons.SALVO, Vector2i(5, 5), true)
	var mine := _player_events(events)
	check(mine.size() == 5, "salwa krzyżowa to 5 pól (jest %d)" % mine.size())
	check(int(session.stats["salvo_big_hits"]) == 1, "trafienie 3 pól salwą jest policzone")
	check(session.enemy_board.sunk_count() == 1, "salwa zatopiła okręt w plusie")
	check(session.player_shots == 1, "salwa to jedna akcja strzału")


func test_special_weapons_need_rejs_mode_and_charges() -> void:
	var classic := GameSession.new(5)
	classic.randomize_player_fleet()
	check(classic.player_fire(Weapons.SALVO, Vector2i(5, 5), true).is_empty(), "w trybie klasycznym broń specjalna nie działa")
	var online := GameSession.new(5, AiOpponent.Difficulty.NORMAL, true)
	var loadout := Loadout.new()
	loadout.charges[Weapons.SALVO] = 3
	online.start_rejs(loadout)
	check(online.mode == GameSession.Mode.ONLINE, "gra sieciowa zawsze zostaje klasyczna")
	var dry := _rejs_session(AiOpponent.Difficulty.EASY, 0, 0)
	check(dry.player_fire(Weapons.SALVO, Vector2i(5, 5), true).is_empty(), "bez ładunków salwa jest odrzucana")


func test_rejs_enemy_armor_grows_with_difficulty() -> void:
	var expected := {AiOpponent.Difficulty.EASY: 0, AiOpponent.Difficulty.NORMAL: 3, AiOpponent.Difficulty.HARD: 9}
	for difficulty in expected:
		var session := GameSession.new(21, difficulty)
		session.start_rejs(Loadout.new())
		var plates := 0
		for ship in session.enemy_board.ships:
			plates += ship.armor_plates()
		check(plates == expected[difficulty], "pancerz wroga na poziomie %d: %d płyt (jest %d)" % [difficulty, expected[difficulty], plates])


func test_player_armor_is_applied_once() -> void:
	var session := GameSession.new(33)
	var loadout := Loadout.new()
	loadout.armor = {2: 1, 3: 2, 4: 2}
	session.start_rejs(loadout)
	session.randomize_player_fleet()
	session.apply_player_armor()
	session.apply_player_armor()
	var plates := 0
	for ship in session.player_board.ships:
		plates += ship.armor_plates()
	check(plates == 9, "pełny pancerz to 9 płyt na flotę (jest %d)" % plates)


func test_full_rejs_game_with_armor_and_weapons_ends() -> void:
	for seed_value in 5:
		var session := GameSession.new(400 + seed_value, AiOpponent.Difficulty.HARD)
		var loadout := Loadout.new()
		loadout.armor = {2: 1, 3: 2, 4: 2}
		loadout.charges = {Weapons.SALVO: 3, Weapons.TORPEDO: 2}
		session.start_rejs(loadout)
		session.randomize_player_fleet()
		session.apply_player_armor()
		var guard := 0
		var horizontal := true
		while not session.is_over() and guard < 600:
			guard += 1
			var cell := Vector2i(-1, -1)
			for i in 100:
				if session.enemy_board.can_target(Vector2i(i % 10, i / 10)):
					cell = Vector2i(i % 10, i / 10)
					break
			if cell.x < 0:
				break
			var weapon := Weapons.BASIC
			if guard % 7 == 0:
				weapon = Weapons.SALVO
			elif guard % 11 == 0:
				weapon = Weapons.TORPEDO
			horizontal = not horizontal
			var events := session.player_fire(weapon, cell, horizontal)
			if events.is_empty():
				events = session.player_shoot(cell)
			check(not events.is_empty(), "ruch na dostępnym polu zawsze daje zdarzenia, seed %d" % seed_value)
			if events.is_empty():
				break
		check(session.is_over(), "partia Rejsu z pancerzem i bronią kończy się, seed %d" % seed_value)
		check(session.weapon_charges(Weapons.SALVO) >= 0 and session.weapon_charges(Weapons.TORPEDO) >= 0, "ładunki nie są ujemne")


func test_career_xp_and_ranks() -> void:
	var win := Career.xp_for(_summary(true, 50, 25, 10, AiOpponent.Difficulty.NORMAL))
	var loss := Career.xp_for(_summary(false, 60, 20, 4, AiOpponent.Difficulty.NORMAL))
	check(win > loss and loss > 0, "wygrana daje więcej XP, porażka też coś (%d / %d)" % [win, loss])
	check(Career.xp_for(_summary(true, 50, 25, 10, AiOpponent.Difficulty.HARD)) > win, "trudny poziom daje więcej XP")
	check(Career.rank_for(0) == 0 and Career.rank_for(149) == 0 and Career.rank_for(150) == 1, "progi stopni")
	check(Career.is_max(Career.rank_for(Career.MAX_XP)), "najwyższy stopień na szczycie")
	var p := Career.progress(275)
	check(p == Vector2i(125, 250), "postęp do następnego stopnia (jest %s)" % p)
	for i in range(1, Career.RANKS.size()):
		check(int(Career.RANKS[i]["xp"]) > int(Career.RANKS[i - 1]["xp"]), "progi rosną, stopień %d" % i)


func test_profile_promotions_pay_once() -> void:
	var profile := PlayerProfile.new()
	var promoted := profile.add_xp(850)
	check(promoted.size() == 3 and promoted[0] == 1 and promoted[2] == 3, "skok o trzy stopnie naraz (jest %s)" % [promoted])
	check(profile.coins == Career.rank_up_coins(1) + Career.rank_up_coins(2) + Career.rank_up_coins(3), "monety za awanse")
	check(profile.medals == 1, "medal za trzeci stopień")
	check(profile.add_xp(10).is_empty(), "bez awansu bez nagrody")
	var back := PlayerProfile.from_dict(JSON.parse_string(JSON.stringify(profile.to_dict())))
	check(back.xp == 860 and back.rank() == 3, "XP przetrwa zapis")
	check(PlayerProfile.from_dict({"xp": -5}).xp == 0, "ujemne XP jest przycinane")
	var reward := Progression.finish_match(PlayerProfile.new(), _summary(true, 40, 25, 10, AiOpponent.Difficulty.HARD), "2026-12-12")
	check(reward.xp > 0 and reward.promotions.size() >= 1, "partia daje XP i awans z marynarza")


func test_daily_missions_are_stable_and_distinct() -> void:
	var a := Missions.for_day("2026-12-12")
	check(a == Missions.for_day("2026-12-12"), "ten sam dzień, te same misje")
	check(a.size() == Missions.PER_DAY, "trzy misje dziennie")
	check(a[0] != a[1] and a[1] != a[2] and a[0] != a[2], "misje się nie powtarzają")
	var differ := false
	for d in 10:
		if Missions.for_day("2026-12-%02d" % (d + 1)) != a:
			differ = true
	check(differ, "inne dni dają inne zestawy")
	for m in Missions.CATALOG:
		check(Missions.describe(m).find("%") < 0 or Missions.describe(m).find("40%") >= 0, "opis misji %s jest kompletny" % m["id"])


func test_daily_missions_progress_and_pay_once() -> void:
	var profile := PlayerProfile.new()
	var day := "2026-12-12"
	profile.refresh_missions(day)
	var ids := profile.missions_today()
	var coins_total := 0
	var paid := {}
	for i in 6:
		var reward := Progression.finish_match(profile, _rejs_summary(), day)
		for id in reward.missions_done:
			check(not paid.has(id), "misja %s płaci tylko raz" % id)
			paid[id] = true
		coins_total += reward.mission_coins
	for id in ids:
		check(profile.mission_done(id), "po 6 wygranych misja %s jest wykonana" % id)
	check(paid.size() == ids.size(), "każda misja wypłacona")
	var expected := 0
	for id in ids:
		expected += int(Missions.find(id)["coins"])
	check(coins_total == expected, "suma monet z misji (%d / %d)" % [coins_total, expected])
	var next := Progression.finish_match(profile, _rejs_summary(), "2026-12-13")
	check(profile.missions_day == "2026-12-13" and profile.missions_claimed.size() == next.missions_done.size(), "nowy dzień, nowe misje")
	var back := PlayerProfile.from_dict(JSON.parse_string(JSON.stringify(profile.to_dict())))
	check(back.missions_day == profile.missions_day and back.mission_progress == profile.mission_progress and back.missions_claimed.size() == profile.missions_claimed.size(), "misje przetrwają zapis")


func test_airstrike_and_sonar() -> void:
	var board := BoardModel.new()
	board.place_ship(Vector2i(0, 0), 2, true)
	var air := Weapons.footprint(Weapons.AIRSTRIKE, Vector2i(9, 9), true, board)
	check(air.size() == 1, "nalot w rogu planszy jest przycięty")
	check(Weapons.footprint(Weapons.AIRSTRIKE, Vector2i(3, 3), true, board).size() == 4, "nalot razi kwadrat 2×2")
	check(Weapons.sonar_count(Vector2i(0, 0), board) == 2, "sonar liczy pola okrętu w obszarze")
	board.shoot(Vector2i(0, 0))
	check(Weapons.sonar_count(Vector2i(0, 0), board) == 1, "sonar pomija pola już trafione")
	check(Weapons.sonar_count(Vector2i(6, 6), board) == 0, "pusty obszar")
	var session := GameSession.new(7, AiOpponent.Difficulty.EASY)
	var loadout := Loadout.new()
	loadout.charges = {Weapons.SONAR: 1, Weapons.AIRSTRIKE: 1}
	session.start_rejs(loadout)
	session.randomize_player_fleet()
	check(session.player_fire(Weapons.SONAR, Vector2i(4, 4)).is_empty(), "sonar nie strzela przez player_fire")
	var count := session.player_scan(Vector2i(4, 4))
	check(count >= 0 and count <= 9 and session.weapon_charges(Weapons.SONAR) == 0, "sonar zużywa ładunek i zwraca liczbę")
	check(session.player_scan(Vector2i(4, 4)) == -1, "bez ładunku sonar nie działa")
	check(session.player_shots == 0, "sonar nie jest strzałem")
	var events := session.player_fire(Weapons.AIRSTRIKE, Vector2i(2, 2))
	var player_cells := 0
	for e in events:
		if e.shooter == ShotEvent.Shooter.PLAYER:
			player_cells += 1
			check(e.weapon == Weapons.AIRSTRIKE, "zdarzenia nalotu mają broń")
	check(player_cells == 4 and session.weapon_charges(Weapons.AIRSTRIKE) == 0, "nalot razi 4 pola")
	var p := PlayerProfile.new()
	p.coins = 5000
	p.medals = 10
	check(not p.buy_weapon_unlock(Weapons.AIRSTRIKE), "nalot wymaga stopnia chorążego")
	p.xp = int(Career.RANKS[4]["xp"])
	check(p.buy_weapon_unlock(Weapons.AIRSTRIKE), "chorąży może odblokować nalot")
	check(GameSession.new(1, AiOpponent.Difficulty.EASY).player_scan(Vector2i(1, 1)) == -1, "sonar tylko w Rejsie")


func test_contracts_campaign() -> void:
	check(Contracts.CAMPAIGN.size() == 10, "dziesięć kontraktów")
	var best := {}
	check(Contracts.is_unlocked("c01", best) and not Contracts.is_unlocked("c02", best), "na start dostępny tylko pierwszy")
	best["c01"] = 1
	check(Contracts.is_unlocked("c02", best), "gwiazdka odblokowuje następny")
	var c := Contracts.find("c01")
	var s := _summary(true, 50, 25, 10, AiOpponent.Difficulty.EASY)
	s.cells_fired = 50
	s.cells_hit = 25
	check(Contracts.stars_for(c, s) == 3, "wygrana celna i szybka: 3 gwiazdki")
	check(Contracts.stars_for(c, _summary(false, 50, 25, 3, AiOpponent.Difficulty.EASY)) == 0, "porażka: 0")
	var profile := PlayerProfile.new()
	s.contract_id = "c01"
	var r1 := Progression.finish_match(profile, s, "2026-12-12")
	check(r1.contract_stars == 3 and r1.contract_coins == int(c["coins"]) + 3 * Contracts.STAR_COINS, "pierwsza wygrana płaci kontrakt i gwiazdki")
	var r2 := Progression.finish_match(profile, s, "2026-12-12")
	check(r2.contract_coins == 0 and r2.contract_new_stars == 0, "powtórka bez poprawy nic nie płaci")
	check(PlayerProfile.from_dict(JSON.parse_string(JSON.stringify(profile.to_dict()))).contract_stars.get("c01", 0) == 3, "gwiazdki przetrwają zapis")


func test_contract_session_shot_limit() -> void:
	var session := GameSession.new(11, AiOpponent.Difficulty.EASY)
	var c := Contracts.find("c02").duplicate()
	c["shot_limit"] = 3
	session.start_contract(c, Loadout.new())
	session.randomize_player_fleet()
	check(session.shots_left() == 3, "limit strzałów")
	var fired := 0
	for y in 10:
		for x in 10:
			if session.is_over():
				break
			if session.enemy_board.can_target(Vector2i(x, y)):
				session.player_shoot(Vector2i(x, y))
				fired += 1
	check(session.out_of_shots and not session.player_won() and session.player_shots == 3, "po 3 strzałach koniec amunicji, porażka")
	check(session.make_summary().contract_id == "c02", "podsumowanie zna kontrakt")
	var armored := GameSession.new(12, AiOpponent.Difficulty.EASY)
	armored.start_contract(Contracts.find("c07"), Loadout.new())
	var plates := 0
	for ship in armored.enemy_board.ships:
		plates += ship.armor_plates()
	check(plates > 0 and armored.enemy_charges.get(Weapons.SALVO, 0) == 1, "kontrakt ustawia pancerz i salwy wroga")


func test_commanders() -> void:
	var p := PlayerProfile.new()
	check(p.commander == Commanders.DEFAULT and p.commander_unlocked(Commanders.QUARTERMASTER), "kwatermistrz dostępny od początku")
	check(not p.select_commander(Commanders.TACTICIAN), "taktyk wymaga stopnia")
	p.xp = int(Career.RANKS[2]["xp"])
	check(p.select_commander(Commanders.GUNNER), "artylerzysta od stopnia mata")
	var l := p.make_loadout()
	check(l.commander == Commanders.GUNNER and int(l.charges.get(Weapons.SALVO, 0)) == 1, "artylerzysta daje salwę bez zakupu")
	var back := PlayerProfile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(back.commander == Commanders.GUNNER, "dowódca przetrwa zapis")
	check(PlayerProfile.from_dict({"commander": "kosmita"}).commander == Commanders.DEFAULT, "nieznany dowódca daje domyślnego")
	var taktyk := Loadout.new()
	Commanders.apply(taktyk, Commanders.TACTICIAN)
	var s := GameSession.new(3, AiOpponent.Difficulty.HARD)
	s.start_rejs(taktyk)
	check(int(s.enemy_charges.get(Weapons.SALVO, 0)) == Upgrades.ENEMY_SALVOS_HARD - 1, "taktyk zabiera wrogowi salwę")
	var q := PlayerProfile.new()
	var sum := _summary(true, 50, 25, 10, AiOpponent.Difficulty.NORMAL)
	sum.commander = Commanders.QUARTERMASTER
	var r := Progression.finish_match(q, sum, "2026-12-12")
	check(r.commander_coins == roundi(r.coins * Commanders.COIN_BONUS) and r.commander_coins > 0, "kwatermistrz dopłaca monety")
	var classic := GameSession.new(4, AiOpponent.Difficulty.NORMAL)
	check(classic.make_summary().commander == "", "w grze klasycznej dowódca nie działa")


func test_skins_shop() -> void:
	var p := PlayerProfile.new()
	check(p.skin == Skins.DEFAULT and p.owns_skin(Skins.DEFAULT), "standard od początku")
	check(Skins.livery(Skins.DEFAULT).is_empty(), "standard nie zmienia wyglądu")
	check(not p.buy_skin("granat"), "bez monet nie kupisz")
	p.coins = 1000
	check(p.buy_skin("granat") and p.skin == "granat" and p.coins == 600 + 50, "zakup ustawia malowanie (osiągnięcie dopłaca 50)")
	check(not p.buy_skin("granat"), "drugi raz nie kupisz")
	check(not p.buy_skin("arktyka"), "arktyka wymaga stopnia")
	check(p.select_skin(Skins.DEFAULT) and not p.select_skin("noc"), "wybór tylko posiadanych")
	p.select_skin("granat")
	var back := PlayerProfile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(back.skin == "granat" and back.owns_skin("granat"), "malowanie przetrwa zapis")
	check(PlayerProfile.from_dict({"skin": "noc"}).skin == Skins.DEFAULT, "nieposiadane malowanie z pliku jest odrzucane")
	for s in Skins.CATALOG:
		check(s.has("hull") and s.has("pattern"), "malowanie %s ma kolory" % s["id"])


func test_match_record_replays_identically() -> void:
	var session := GameSession.new(42, AiOpponent.Difficulty.NORMAL)
	var loadout := Loadout.new()
	loadout.armor = {2: 1, 3: 2, 4: 2}
	loadout.charges = {Weapons.SALVO: 2, Weapons.AIRSTRIKE: 1}
	session.start_rejs(loadout)
	session.randomize_player_fleet()
	session.apply_player_armor()
	var fleets := {"player": MatchRecord.snapshot_board(session.player_board), "enemy": MatchRecord.snapshot_board(session.enemy_board)}
	var bot := AiOpponent.new(99, AiOpponent.Difficulty.NORMAL)
	var log: Array = []
	var original: Array = []
	var guard := 0
	while not session.is_over() and guard < 300:
		guard += 1
		var target := bot.choose_target(session.enemy_board)
		var weapon := Weapons.SALVO if guard % 9 == 0 and session.weapon_charges(Weapons.SALVO) > 0 else Weapons.BASIC
		var events := session.player_fire(weapon, target)
		if events.is_empty():
			events = session.player_shoot(target)
		for e in events:
			log.append(MatchRecord.shot_entry(e))
			original.append([int(e.shooter), e.cell, int(e.result)])
			if e.shooter == ShotEvent.Shooter.PLAYER:
				bot.report(session.enemy_board, e.cell, e.result)
	check(session.is_over(), "partia testowa dobiegła końca")
	var record := MatchRecord.make(session, fleets, log, 30, "2026-12-12")
	record = JSON.parse_string(JSON.stringify(record))
	var rep := MatchRecord.replay(record)
	var events: Array = rep["events"]
	check(events.size() == original.size(), "powtórka ma tyle samo strzałów (%d / %d)" % [events.size(), original.size()])
	var same := true
	for i in mini(events.size(), original.size()):
		var e: ShotEvent = events[i]
		if [int(e.shooter), e.cell, int(e.result)] != original[i]:
			same = false
	check(same, "każdy strzał powtórki ma ten sam wynik (pancerz też)")
	check(events.size() > 0 and (events[-1] as ShotEvent).ends_game, "ostatni strzał kończy powtórkę")
	check(MatchRecord.replay({"player": "zle", "enemy": 5, "log": [[0, 99, 99, "basic", 0]]})["events"].is_empty(), "uszkodzony zapis nie wywraca powtórki")
	var list: Array = []
	for i in MatchHistory.MAX_RECORDS + 5:
		list = MatchHistory.push(list, {"won": i % 2 == 0, "shots": 40 + i, "accuracy": i, "player": [], "enemy": [], "log": []})
	check(list.size() == MatchHistory.MAX_RECORDS, "dziennik trzyma 20 ostatnich partii")
	var sm := MatchHistory.summary(list)
	check(sm["games"] == 20 and sm["best_accuracy"] == 24, "podsumowanie dziennika")


func test_board_notes() -> void:
	var notes := BoardNotes.new()
	var c := Vector2i(3, 4)
	check(notes.cycle(c) == BoardNotes.Kind.WATER, "pierwsze kliknięcie: woda")
	check(notes.cycle(c) == BoardNotes.Kind.SUSPECT, "drugie: podejrzenie")
	check(notes.cycle(c) == BoardNotes.Kind.NONE and notes.cells().is_empty(), "trzecie: brak notatki")
	var board := BoardModel.new()
	board.place_ship(Vector2i(0, 0), 2, true)
	notes.set_note(Vector2i(0, 0), BoardNotes.Kind.SUSPECT)
	notes.set_note(Vector2i(5, 5), BoardNotes.Kind.WATER)
	board.shoot(Vector2i(0, 0))
	var removed := notes.prune(board)
	check(removed.size() == 1 and removed[0] == Vector2i(0, 0), "ostrzelane pole traci notatkę")
	check(notes.count(BoardNotes.Kind.WATER) == 1 and notes.count(BoardNotes.Kind.SUSPECT) == 0, "liczniki notatek")


func test_tutorial_tips_once() -> void:
	var p := PlayerProfile.new()
	check(Tutorial.should_show("aim", p.tips_seen, p.tips_on), "nowy gracz widzi poradę")
	p.tips_seen["aim"] = true
	check(not Tutorial.should_show("aim", p.tips_seen, p.tips_on), "porada pokazuje się raz")
	check(not Tutorial.should_show("hit", p.tips_seen, false), "wyłączone porady")
	check(not Tutorial.should_show("nieznana", {}, true), "nieznana porada")
	p.tips_on = false
	var back := PlayerProfile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(back.tips_seen.has("aim") and not back.tips_on, "porady przetrwają zapis")
	for id in Tutorial.TIPS:
		check(Tutorial.title(id) != "" and Tutorial.text(id).length() > 20, "porada %s ma treść" % id)


func test_whats_new_once() -> void:
	var p := PlayerProfile.new()
	check(not WhatsNew.should_show(p.news_seen, 0), "nowy gracz nie dostaje okna nowości")
	check(WhatsNew.should_show(p.news_seen, 5), "gracz z poprzedniej wersji widzi nowości")
	p.news_seen = WhatsNew.VERSION
	var back := PlayerProfile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(not WhatsNew.should_show(back.news_seen, 5), "nowości pokazują się raz i przetrwają zapis")
	for item in WhatsNew.ITEMS:
		check(GameIcon.Kind.has(str(item["icon"])), "ikona %s istnieje" % item["icon"])
		check(str(item["title"]) != "" and str(item["text"]).length() > 20, "pozycja %s ma treść" % item["title"])


func _rejs_summary() -> MatchSummary:
	var s := _summary(true, 50, 25, 10, AiOpponent.Difficulty.HARD)
	s.mode = GameSession.Mode.REJS
	s.cells_fired = 50
	s.cells_hit = 25
	s.own_lost = 2
	return s


func _summary(won: bool, shots: int, hits: int, sunk: int, difficulty: AiOpponent.Difficulty) -> MatchSummary:
	var s := MatchSummary.new()
	s.won = won
	s.shots = shots
	s.hits = hits
	s.sunk = sunk
	s.difficulty = difficulty
	return s


func test_reward_values_and_loss_ratio() -> void:
	var win_summary := _summary(true, 74, 30, 10, AiOpponent.Difficulty.NORMAL)
	win_summary.loot = 50
	var win := RewardCalculator.compute(win_summary, 0)
	check(win.coins == 103, "wygrana na normalnym w 74 strzałach: 40 + łup 50 + 13 (jest %d)" % win.coins)
	var loss_summary := _summary(false, 60, 20, 6, AiOpponent.Difficulty.NORMAL)
	loss_summary.loot = 30
	var loss := RewardCalculator.compute(loss_summary, 0)
	check(loss.coins == 40, "porażka: 25%% podstawy + cały łup 30 (jest %d)" % loss.coins)
	check(loss.loot == 30, "łup zostaje w całości po porażce")
	var ratio := float(loss.coins) / float(win.coins)
	check(ratio >= 0.35 and ratio <= 0.45, "porażka płaci 35-45%% nagrody za wygraną (jest %.2f)" % ratio)
	var hard := RewardCalculator.compute(_summary(true, 55, 30, 10, AiOpponent.Difficulty.HARD), 0)
	check(hard.coins > win.coins, "trudny poziom płaci więcej niż normalny")
	var easy := RewardCalculator.compute(_summary(true, 88, 30, 10, AiOpponent.Difficulty.EASY), 0)
	check(easy.coins < win.coins, "łatwy poziom płaci mniej niż normalny")
	var taper := RewardCalculator.compute(win_summary, 10)
	check(taper.coins == roundi(103 * 0.25), "po 10 partiach dziennie nagroda spada do 25%")
	check(RewardCalculator.compute(_summary(false, 0, 0, 0, AiOpponent.Difficulty.EASY), 0).coins > 0, "nawet szybka porażka coś płaci")


func test_finish_match_updates_stats_and_awards() -> void:
	var profile := PlayerProfile.new()
	var reward := Progression.finish_match(profile, _summary(true, 50, 30, 10, AiOpponent.Difficulty.HARD), "2026-12-11")
	check(profile.stat("games") == 1 and profile.stat("wins") == 1 and profile.stat("hard_wins") == 1, "statystyki partii")
	check(profile.stat("sunk") == 10, "zatopione okręty są zliczone")
	check("wins_1" in reward.achievements and "hard_win" in reward.achievements, "osiągnięcia za pierwszą wygraną i trudny poziom")
	check("sniper" in reward.achievements and "quick_win" in reward.achievements, "celność 60% i 50 strzałów dają osiągnięcia")
	check(reward.medals == 5, "medale z osiągnięć: 1+2+1+1 (jest %d)" % reward.medals)
	check(profile.medals == reward.medals + reward.promotion_medals + reward.mission_medals, "medale trafiają do profilu")
	check(profile.coins == reward.total_coins(), "monety w profilu to nagroda za partię i osiągnięcia")
	check(Progression.award(profile).is_empty(), "osiągnięcia nie są przyznawane dwa razy")


func test_daily_taper_resets_on_new_day() -> void:
	var profile := PlayerProfile.new()
	var last: Reward = null
	for i in 11:
		last = Progression.finish_match(profile, _summary(false, 40, 10, 2, AiOpponent.Difficulty.NORMAL), "2026-12-11")
	check(is_equal_approx(last.factor, 0.25), "11. partia tego samego dnia płaci 25%")
	var next_day := Progression.finish_match(profile, _summary(false, 40, 10, 2, AiOpponent.Difficulty.NORMAL), "2026-12-12")
	check(is_equal_approx(next_day.factor, 1.0), "nowy dzień przywraca pełną nagrodę")
	check(profile.games_today == 1, "licznik dzienny zaczyna od nowa")


func test_purchases_respect_balance_and_limits() -> void:
	var profile := PlayerProfile.new()
	profile.coins = 100
	check(not profile.buy_armor(2) and profile.coins == 100 and profile.armor_level(2) == 0, "brak monet: zakup odrzucony, saldo bez zmian")
	profile.coins = 1000
	check(profile.buy_armor(2) and profile.armor_level(2) == 1, "pancerz 2-polowych można kupić")
	check("first_upgrade" in profile.last_unlocked, "pierwszy zakup daje osiągnięcie")
	check(profile.coins == 880, "pancerz kosztuje 150, a osiągnięcie dopłaca 30 monet (jest %d)" % profile.coins)
	check(not profile.buy_armor(2), "poziom pancerza ma limit")
	check(not profile.buy_armor(1), "okręt jednopolowy nie ma pancerza")
	profile.medals = 2
	check(not profile.buy_weapon_unlock(Weapons.TORPEDO), "torpeda wymaga 3 medali")
	profile.medals = 3
	check(profile.buy_weapon_unlock(Weapons.TORPEDO) and profile.medals == 0 and profile.coins == 480, "odblokowanie torpedy: 400 monet i 3 medale (monety: %d)" % profile.coins)
	check(profile.is_unlocked(Weapons.TORPEDO) and profile.weapon_charges(Weapons.TORPEDO) == 1, "torpeda startuje z 1 ładunkiem")
	profile.coins += 1000
	check(not profile.buy_weapon_unlock(Weapons.TORPEDO), "nie można odblokować dwa razy")
	check(profile.buy_weapon_charge(Weapons.TORPEDO) and profile.weapon_charges(Weapons.TORPEDO) == 2, "drugi ładunek torpedy")
	check(not profile.buy_weapon_charge(Weapons.TORPEDO), "ładunki mają limit")
	check(not profile.buy_weapon_charge(Weapons.SALVO), "nie ulepszysz broni, której nie masz")
	check(profile.coins >= 0, "monety nigdy nie schodzą poniżej zera")


func test_profile_round_trip_through_json() -> void:
	var profile := PlayerProfile.new()
	profile.coins = 777
	profile.medals = 4
	profile.armor = {2: 1, 3: 2}
	profile.weapon_level = {Weapons.SALVO: 3}
	profile.add_stat("wins", 12)
	profile.achievements = {"wins_1": true, "wins_10": true}
	profile.day = "2026-12-11"
	profile.games_today = 3
	var text := JSON.stringify(profile.to_dict())
	var copy := PlayerProfile.from_dict(JSON.parse_string(text))
	check(JSON.stringify(copy.to_dict(), "", true) == JSON.stringify(profile.to_dict(), "", true), "zapis i odczyt profilu zachowują wszystkie dane")
	check(copy.armor_level(3) == 2 and copy.weapon_charges(Weapons.SALVO) == 3 and copy.stat("wins") == 12, "klucze liczbowe wracają jako liczby")


func test_profile_survives_garbage_data() -> void:
	check(PlayerProfile.from_dict(null).coins == 0, "brak danych daje profil domyślny")
	check(PlayerProfile.from_dict("śmieci").medals == 0, "tekst zamiast słownika daje profil domyślny")
	var wild := PlayerProfile.from_dict({"coins": -5, "medals": 99999, "armor": {"3": 99, "x": 1}, "weapons": {"nuke": 3, "salvo": 99}, "achievements": ["nie_ma", "wins_1"], "stats": {"wins": -3}})
	check(wild.coins == 0, "ujemne monety są przycinane do zera")
	check(wild.medals == PlayerProfile.MAX_MEDALS, "medale mają górny limit")
	check(wild.armor_level(3) == 2, "poziom pancerza jest przycinany do limitu")
	check(wild.weapon_charges("nuke") == 0 and wild.weapon_charges(Weapons.SALVO) == 3, "nieznana broń jest pomijana, ładunki przycinane")
	check(wild.achievements.size() == 1 and wild.achievements.has("wins_1"), "nieznane osiągnięcia są pomijane")
	check(wild.stat("wins") == 0, "ujemne statystyki są przycinane do zera")


func test_profile_store_saves_and_recovers() -> void:
	var path := "user://test_profil.json"
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(path + suffix)
	check(ProfileStore.load_profile(path).coins == 0, "brak pliku daje profil domyślny")
	var profile := PlayerProfile.new()
	profile.coins = 10
	check(ProfileStore.save_profile(profile, path), "zapis się udaje")
	profile.coins = 20
	check(ProfileStore.save_profile(profile, path), "drugi zapis się udaje")
	check(ProfileStore.load_profile(path).coins == 20, "odczyt zwraca ostatni zapis")
	var broken := FileAccess.open(path, FileAccess.WRITE)
	broken.store_string("{to nie jest json")
	broken.close()
	check(ProfileStore.load_profile(path).coins == 10, "uszkodzony plik: odczyt z kopii zapasowej")
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(path + suffix)


func test_loadout_from_profile() -> void:
	var profile := PlayerProfile.new()
	profile.armor = {2: 1}
	profile.weapon_level = {Weapons.SALVO: 2}
	var loadout := profile.make_loadout()
	check(loadout.armor[2] == 1 and loadout.armor[3] == 0, "wyposażenie zawiera poziomy pancerza")
	check(loadout.charges.get(Weapons.SALVO, 0) == 2 and not loadout.charges.has(Weapons.TORPEDO), "ładunki tylko odblokowanych broni")


func test_catalogs_are_consistent() -> void:
	var ids := {}
	var hidden := 0
	var stat_keys := ["wins", "games", "sunk", "hard_wins", "sniper_wins", "quick_wins", "upgrades_bought", "armor_absorbed", "salvo_big_hits", "torpedo_sinks", "comebacks", "airstrike_sinks", "sonar_scans", "contract_stars", "skins_bought", "best_streak", "daily_claims", "puzzles_solved", "flagships_sunk"]
	for a in Achievements.CATALOG:
		check(not ids.has(a["id"]), "id osiągnięcia jest unikalne: %s" % a["id"])
		ids[a["id"]] = true
		check(a["stat"] in stat_keys, "osiągnięcie %s używa znanej statystyki" % a["id"])
		if a["hidden"]:
			hidden += 1
	check(hidden >= 2, "co najmniej 2 ukryte osiągnięcia")
	check(Achievements.total_medals() >= Upgrades.TORPEDO_UNLOCK_MEDALS, "medali z osiągnięć wystarczy na torpedę")
	for length in [2, 3, 4]:
		var previous := 0
		for level in range(1, Upgrades.armor_max(length) + 1):
			var cost := Upgrades.armor_cost(length, level)
			check(cost > previous, "cena pancerza rośnie z poziomem (długość %d, poziom %d)" % [length, level])
			previous = cost
		check(Upgrades.armor_cost(length, Upgrades.armor_max(length) + 1) == -1, "poziom ponad limit nie ma ceny")
	check(Upgrades.plates_for(1, 5) == 0 and Upgrades.plates_for(2, 5) == 1 and Upgrades.plates_for(3, 2) == 2, "liczba płyt zgodna z limitami")
	check(Upgrades.charge_cost(Weapons.SALVO, 2) < Upgrades.charge_cost(Weapons.SALVO, 3), "kolejne ładunki salwy są droższe")


# --- Decyzja 011: celność po polach, pierwsza wygrana dnia, salwy wroga, symulacja balansu ---


func test_accuracy_counts_cells_not_actions() -> void:
	var session := _rejs_session(AiOpponent.Difficulty.EASY, 1, 0)
	session.enemy_board.place_ship(Vector2i(5, 5), 1, true)
	session.enemy_board.place_ship(Vector2i(0, 9), 1, true)
	session.player_fire(Weapons.SALVO, Vector2i(5, 5), true)
	check(session.player_shots == 1 and session.player_hits == 1, "salwa to jedna akcja z trafieniem")
	check(session.cells_fired == 5 and session.cells_hit == 1, "salwa to 5 ostrzelanych pól, 1 trafione (jest %d/%d)" % [session.cells_hit, session.cells_fired])
	check(session.accuracy_percent() == 20, "celność po salwie 1 z 5 to 20%% (jest %d)" % session.accuracy_percent())
	var summary := session.make_summary()
	check(is_equal_approx(summary.accuracy(), 0.2), "podsumowanie liczy celność po polach")


func test_basic_shots_count_one_cell_each() -> void:
	var session := GameSession.new(77)
	session.randomize_player_fleet()
	var cell := Vector2i(-1, -1)
	for ship in session.enemy_board.ships:
		cell = ship.cells()[0]
		break
	session.player_shoot(cell)
	check(session.cells_fired == session.player_shots and session.cells_hit == session.player_hits, "zwykły strzał to jedno pole")
	check(session.accuracy_percent() == 100, "trafienie pierwszym strzałem to 100%")


func test_first_win_of_day_bonus_once_per_day() -> void:
	var profile := PlayerProfile.new()
	var loss := Progression.finish_match(profile, _summary(false, 40, 10, 2, AiOpponent.Difficulty.NORMAL), "2026-12-11")
	check(loss.first_win_bonus == 0, "porażka nie daje premii dnia")
	var first := Progression.finish_match(profile, _summary(true, 70, 20, 10, AiOpponent.Difficulty.NORMAL), "2026-12-11")
	check(first.first_win_bonus == RewardCalculator.FIRST_WIN_BONUS, "pierwsza wygrana dnia daje premię")
	var second := Progression.finish_match(profile, _summary(true, 70, 20, 10, AiOpponent.Difficulty.NORMAL), "2026-12-11")
	check(second.first_win_bonus == 0, "druga wygrana tego samego dnia jest bez premii")
	var next_day := Progression.finish_match(profile, _summary(true, 70, 20, 10, AiOpponent.Difficulty.NORMAL), "2026-12-12")
	check(next_day.first_win_bonus > 0, "następnego dnia premia wraca")
	var restored := PlayerProfile.from_dict(JSON.parse_string(JSON.stringify(profile.to_dict())))
	check(restored.last_win_day == "2026-12-12", "dzień premii przetrwa zapis profilu")


func test_first_win_bonus_ignores_daily_taper() -> void:
	var profile := PlayerProfile.new()
	for i in 12:
		Progression.finish_match(profile, _summary(false, 40, 10, 2, AiOpponent.Difficulty.NORMAL), "2026-12-11")
	var win := Progression.finish_match(profile, _summary(true, 70, 20, 10, AiOpponent.Difficulty.NORMAL), "2026-12-11")
	check(win.factor < 1.0 and win.first_win_bonus == RewardCalculator.FIRST_WIN_BONUS, "premia dnia jest pełna mimo limitu dziennego")


func test_enemy_salvos_only_in_rejs_and_scale_with_difficulty() -> void:
	var expected := {AiOpponent.Difficulty.EASY: 0, AiOpponent.Difficulty.NORMAL: Upgrades.ENEMY_SALVOS_NORMAL, AiOpponent.Difficulty.HARD: Upgrades.ENEMY_SALVOS_HARD}
	for difficulty in expected:
		var session := GameSession.new(50, difficulty)
		session.start_rejs(Loadout.new())
		check(int(session.enemy_charges.get(Weapons.SALVO, 0)) == expected[difficulty], "salwy wroga na poziomie %d" % difficulty)
	var classic := GameSession.new(50, AiOpponent.Difficulty.HARD)
	check(classic.enemy_charges.is_empty(), "w grze klasycznej wróg nie ma salw")


func test_enemy_salvo_is_one_volley_that_ends_turn() -> void:
	var session := GameSession.new(61, AiOpponent.Difficulty.HARD)
	session.start_rejs(Loadout.new())
	session.randomize_player_fleet()
	# Pudło gracza oddaje ruch wrogowi, a na czystej planszy wróg zaczyna od salwy.
	var miss := Vector2i(-1, -1)
	for i in 100:
		var c := Vector2i(i % 10, i / 10)
		if session.enemy_board.ship_at(c) == null:
			miss = c
			break
	var events := session.player_shoot(miss)
	var enemy: Array[ShotEvent] = []
	for e in events:
		if e.shooter == ShotEvent.Shooter.ENEMY:
			enemy.append(e)
	check(enemy.size() == 5, "pierwszy ruch trudnego wroga to salwa na 5 pól (jest %d)" % enemy.size())
	var volley := enemy[0].volley_id if not enemy.is_empty() else 0
	var same := true
	for e in enemy:
		same = same and e.weapon == Weapons.SALVO and e.volley_id == volley and volley != 0
	check(same, "pola salwy wroga mają wspólny numer salwy")
	check(int(session.enemy_charges[Weapons.SALVO]) == Upgrades.ENEMY_SALVOS_HARD - 1, "salwa wroga zużywa ładunek")
	check(not session.is_over(), "po salwie wroga gra toczy się dalej")


func test_has_unfinished_hits() -> void:
	var board := BoardModel.new()
	board.place_ship(Vector2i(0, 0), 2, true)
	check(not board.has_unfinished_hits(), "czysta plansza")
	board.shoot(Vector2i(0, 0))
	check(board.has_unfinished_hits(), "trafiony okręt czeka na dobicie")
	board.shoot(Vector2i(1, 0))
	check(not board.has_unfinished_hits(), "zatopiony okręt nie jest już celem")


func test_balance_sim_is_deterministic_and_finishes() -> void:
	var a := BalanceSim.play(11, AiOpponent.Difficulty.NORMAL, AiOpponent.Difficulty.NORMAL, BalanceSim.full_loadout())
	var b := BalanceSim.play(11, AiOpponent.Difficulty.NORMAL, AiOpponent.Difficulty.NORMAL, BalanceSim.full_loadout())
	check(a.won == b.won and a.shots == b.shots and a.cells_fired == b.cells_fired, "symulacja z tym samym ziarnem daje ten sam wynik")
	check(a.won or a.own_lost == FleetRules.CLASSIC_FLEET.size(), "symulowana partia kończy się wynikiem")
	var classic := BalanceSim.play(11, AiOpponent.Difficulty.EASY, AiOpponent.Difficulty.NORMAL, null)
	check(classic.mode == GameSession.Mode.CLASSIC, "bez wyposażenia symulacja gra klasycznie")


func test_balance_sim_shopping_buys_cheapest_first() -> void:
	var profile := PlayerProfile.new()
	profile.coins = 160
	check(BalanceSim.buy_cheapest(profile) == 1 and profile.armor_level(2) == 1, "za 160 monet najtańszy jest pancerz niszczyciela (150)")
	profile.coins = 100000
	profile.medals = 10
	profile.xp = int(Career.RANKS[4]["xp"])
	BalanceSim.buy_cheapest(profile)
	check(BalanceSim.is_complete(profile), "z dużą kasą bot kupuje komplet ulepszeń")


# --- Decyzja 014: pogoda i napięcie bitwy ---


func test_weather_is_deterministic_for_seed() -> void:
	var a := Weather.new(7)
	var b := Weather.new(7)
	var same := true
	for i in 40:
		same = same and a.advance(0.3) == b.advance(0.3)
	check(same, "ta sama pogoda dla tego samego ziarna")


func test_weather_visits_all_kinds_and_tension_brings_storms() -> void:
	var w := Weather.new(3)
	var seen := {}
	for i in 400:
		seen[w.advance(0.0)] = true
	check(seen.size() == 4, "bez napięcia pogoda odwiedza wszystkie stany (jest %d)" % seen.size())
	var calm_storms := 0
	var tense_storms := 0
	var c := Weather.new(11)
	var t := Weather.new(11)
	for i in 600:
		if c.advance(0.0) == Weather.Kind.STORM:
			calm_storms += 1
		if t.advance(1.0) == Weather.Kind.STORM:
			tense_storms += 1
	check(tense_storms > calm_storms * 2, "napięcie co najmniej podwaja sztormy (%d wobec %d)" % [tense_storms, calm_storms])
	var never_calm := true
	var full := Weather.new(5, Weather.Kind.STORM)
	for i in 200:
		never_calm = never_calm and full.advance(1.0) != Weather.Kind.CALM
	check(never_calm, "przy pełnym napięciu nie ma ciszy na morzu")


func test_battle_tension_grows_with_wrecks_and_few_ships() -> void:
	check(is_zero_approx(Weather.tension(10, 10)), "początek bitwy bez napięcia")
	check(Weather.tension(7, 8) < Weather.RED_FROM, "kilka wraków to jeszcze nie czerwony klimat")
	check(Weather.tension(3, 9) >= 0.3, "mała flota podnosi napięcie")
	check(is_equal_approx(Weather.tension(1, 4), 1.0), "ostatni okręt to pełne napięcie")
	check(Weather.tension(4, 4) > Weather.tension(6, 6), "więcej wraków, większe napięcie")
	check(is_zero_approx(Weather.red_amount(0.2)) and is_equal_approx(Weather.red_amount(1.0), 1.0), "czerwień od progu do pełni")


func test_music_follows_the_battle() -> void:
	check(Weather.music_for(0.1, 10, 10) == Weather.Music.CALM, "spokojna muzyka bez napięcia")
	check(Weather.music_for(0.9, 2, 6) == Weather.Music.SAD, "smutna, gdy przegrywamy")
	check(Weather.music_for(0.9, 6, 2) == Weather.Music.THREAT, "groźna w końcówce, gdy wygrywamy lub remis")


func test_weather_look_darkens_with_tension() -> void:
	var calm := Weather.look(Weather.Kind.CALM, 0.0)
	var tense := Weather.look(Weather.Kind.CALM, 1.0)
	check(float(tense["dark"]) > float(calm["dark"]) and float(tense["lightning"]) > 0.0, "napięcie dodaje mroku i piorunów")
	check(is_zero_approx(float(Weather.look(Weather.Kind.STORM, 0.0)["red"])), "sztorm bez napięcia nie jest czerwony")
	check(float(Weather.look(Weather.Kind.STORM, 0.0)["rain"]) > float(Weather.look(Weather.Kind.RAIN, 0.0)["rain"]), "w sztormie pada mocniej")


## Wydanie 4.2: licznik „do kupienia” na banerze i zakładkach Stoczni zgadza się z zakupami.
func test_affordable_counts_match_purchases() -> void:
	var p := PlayerProfile.new()
	check(p.affordable_upgrades() == 0 and p.affordable_skins() == 0, "bez monet nic do kupienia")
	p.coins = Upgrades.armor_cost(2, 1)
	var n := p.affordable_upgrades()
	check(n >= 1, "stać na pancerz dwumasztowca")
	check(p.buy_armor(2), "zakup, który licznik obiecał, się udaje")
	p.coins = 1000000
	p.medals = 1000
	var skins := p.affordable_skins()
	var bought := 0
	for s in Skins.CATALOG:
		if p.buy_skin(s["id"]):
			bought += 1
	check(skins == bought, "licznik malowań = liczba udanych zakupów (%d/%d)" % [skins, bought])
	check(p.affordable_skins() == 0, "po kupieniu wszystkich dostępnych nie ma nic więcej")
	var upgrades := p.affordable_upgrades()
	var ok := 0
	for length in [4, 3, 2]:
		if p.buy_armor(length):
			ok += 1
	for w in Weapons.SPECIAL:
		if p.is_unlocked(w):
			if p.buy_weapon_charge(w):
				ok += 1
		elif p.buy_weapon_unlock(w):
			ok += 1
	check(upgrades == ok, "licznik ulepszeń = liczba udanych zakupów (%d/%d)" % [upgrades, ok])


func test_scope_watches_from_nearest_afloat_ship() -> void:
	var board := BoardModel.new()
	var far_ship := board.place_ship(Vector2i(0, 0), 2, true)
	var near_ship := board.place_ship(Vector2i(8, 5), 1, true)
	# Cel 3 pola na prawo od planszy gracza (przesunięcie siatek o 10 pól).
	var cell := AttackDirector.gun_cell(board, Vector2i(1, 5), Vector2(10, 0))
	check(cell == Vector2i(8, 5), "lornetka na okręcie najbliżej celu")
	board.shoot(Vector2i(8, 5))
	check(near_ship.is_sunk(), "jednomasztowiec zatopiony")
	cell = AttackDirector.gun_cell(board, Vector2i(1, 5), Vector2(10, 0))
	check(cell == Vector2i(1, 0), "zatopiony okręt nie strzela; najbliższe pole następnego")
	for c in far_ship.cells():
		board.shoot(c)
	check(AttackDirector.gun_cell(board, Vector2i(1, 5), Vector2(10, 0)) == Vector2i(-1, -1), "bez okrętów brak pola")


func test_scope_pulls_back_to_show_whole_sinking_ship() -> void:
	var d_end := AttackDirector.SCOPE_CELL_HALF / tan(deg_to_rad(AttackDirector.SCOPE_FOV_END * 0.5))
	var fov := AttackDirector.SCOPE_FOV_END
	for length in [1, 2, 3, 4, 5]:
		var d := AttackDirector.sunk_distance(length, d_end)
		check(d >= d_end, "zatopienie nigdy nie przybliża (%d pól)" % length)
		# Promień okręgu wizjera w świecie na odległości d mieści cały okręt z zapasem.
		var circle := d * tan(deg_to_rad(fov * 0.5)) * AttackDirector.SCOPE_RADIUS * 2.0
		check(circle >= length * 0.5 + 0.5, "cały okręt w wizjerze (%d pól)" % length)
	check(AttackDirector.sunk_distance(5, d_end) > AttackDirector.sunk_distance(2, d_end), "dłuższy okręt, dalsze ujęcie")


func test_shot_view_setting_defaults_to_scope() -> void:
	var s := GameSettings.new()
	check(s.shot_view == AttackDirector.ShotView.SCOPE, "domyślnie lornetka")
