extends SceneTree
## Minimalny runner testów logiki (bez dodatków). Uruchomienie:
##   godot --headless --script res://tests/run_tests.gd
## Docelowo zastąpimy go GdUnit4.

var _failures := 0
var _count := 0


func _init() -> void:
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
