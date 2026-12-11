class_name FleetPlacer
extends RefCounted
## Losowe rozstawienie floty zgodnie z FleetRules.

static func place_random(board: BoardModel, fleet: Array[int] = FleetRules.CLASSIC_FLEET, rng: RandomNumberGenerator = null) -> bool:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	for attempt in 100:
		board.ships.clear()
		if _try_place_all(board, fleet, rng):
			return true
	board.ships.clear()
	return false


static func _try_place_all(board: BoardModel, fleet: Array[int], rng: RandomNumberGenerator) -> bool:
	for length in fleet:
		var placed := false
		for tries in 500:
			var horizontal := rng.randi() % 2 == 0
			var origin := Vector2i(rng.randi_range(0, board.size - 1), rng.randi_range(0, board.size - 1))
			if board.place_ship(origin, length, horizontal) != null:
				placed = true
				break
		if not placed:
			return false
	return true
