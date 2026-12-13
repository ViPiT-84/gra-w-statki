class_name AiOpponent
extends RefCounted
## Przeciwnik komputerowy z trzema poziomami trudności (decyzja 002, C9):
## - EASY: losowe strzały, dobija trafiony statek bez ustalania kierunku,
## - NORMAL: „polowanie” po szachownicy (z pomyłkami) i dobijanie wzdłuż osi statku,
## - HARD: mapa prawdopodobieństwa liczona ze wszystkich możliwych ułożeń pozostałych statków.

enum Difficulty { EASY, NORMAL, HARD }

const HIT_WEIGHT := 25
const NORMAL_SLOPPINESS := 0.25

var difficulty: Difficulty
## Skład floty, której szuka przeciwnik (wydanie 2.6: zależy od akwenu).
var fleet: Array[int] = FleetRules.CLASSIC_FLEET
var _rng := RandomNumberGenerator.new()
var _targets: Array[Vector2i] = []
var _current_hits: Array[Vector2i] = []


func _init(seed_value: int = -1, p_difficulty: Difficulty = Difficulty.NORMAL) -> void:
	difficulty = p_difficulty
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


func choose_target(board: BoardModel) -> Vector2i:
	if difficulty == Difficulty.HARD:
		return _choose_by_density(board)
	while not _targets.is_empty():
		var cell: Vector2i = _targets.pop_back() if difficulty == Difficulty.NORMAL else _targets.pop_at(_rng.randi_range(0, _targets.size() - 1))
		if _is_open(board, cell):
			return cell
	var candidates: Array[Vector2i] = []
	var fallback: Array[Vector2i] = []
	for x in board.size:
		for y in board.size:
			var cell := Vector2i(x, y)
			if _is_open(board, cell):
				fallback.append(cell)
				if (x + y) % 2 == 0:
					candidates.append(cell)
	# Normalne AI poluje po szachownicy, ale co trzeci strzał oddaje „na czuja”.
	var disciplined := difficulty == Difficulty.NORMAL and _rng.randf() > NORMAL_SLOPPINESS
	var pool := candidates if disciplined and not candidates.is_empty() else fallback
	return pool[_rng.randi_range(0, pool.size() - 1)]


func report(board: BoardModel, cell: Vector2i, result: BoardModel.ShotResult) -> void:
	match result:
		BoardModel.ShotResult.HIT, BoardModel.ShotResult.DAMAGED:
			if not cell in _current_hits:
				_current_hits.append(cell)
			_rebuild_targets(board)
		BoardModel.ShotResult.SUNK:
			_current_hits.clear()
			_targets.clear()


## Mapa prawdopodobieństwa: dla każdego niezatopionego statku sprawdzamy każde
## ułożenie zgodne z tym, co już wiadomo. Ułożenia przez trafione pola liczą się mocniej.
func density_map(board: BoardModel) -> Dictionary:
	var counts := {}
	var hits: Array[Vector2i] = []
	for x in board.size:
		for y in board.size:
			if _is_hit_state(board.cell_state(Vector2i(x, y))):
				hits.append(Vector2i(x, y))
	for length in _remaining_lengths(board):
		for horizontal in [true, false]:
			for x in board.size:
				for y in board.size:
					var cells := Ship.new(Vector2i(x, y), length, horizontal).cells()
					var ok := true
					var covered_hits := 0
					for c in cells:
						if not board.in_bounds(c):
							ok = false
							break
						var state := board.cell_state(c)
						if state == BoardModel.CellState.MISS or state == BoardModel.CellState.SUNK or _touches_sunk(board, c):
							ok = false
							break
						if not FleetRules.ALLOW_TOUCHING and _touches_foreign_hit(board, c, cells):
							ok = false
							break
						if _is_hit_state(state):
							covered_hits += 1
					if not ok:
						continue
					if not hits.is_empty() and covered_hits == 0:
						continue
					var weight := 1 + covered_hits * HIT_WEIGHT
					for c in cells:
						if board.can_target(c):
							counts[c] = counts.get(c, 0) + weight
	return counts


func _choose_by_density(board: BoardModel) -> Vector2i:
	var counts := density_map(board)
	var best: Array[Vector2i] = []
	var best_value := -1
	for cell in counts:
		if counts[cell] > best_value:
			best_value = counts[cell]
			best = [cell]
		elif counts[cell] == best_value:
			best.append(cell)
	if best.is_empty():
		# Zabezpieczenie: brak spójnych ułożeń (nie powinno się zdarzyć) → zwykłe polowanie.
		difficulty = Difficulty.NORMAL
		var cell := choose_target(board)
		difficulty = Difficulty.HARD
		return cell
	return best[_rng.randi_range(0, best.size() - 1)]


func _remaining_lengths(board: BoardModel) -> Array[int]:
	var remaining: Array[int] = []
	remaining.assign(fleet)
	for ship in board.ships:
		if ship.is_sunk():
			remaining.erase(ship.length)
	return remaining


func _rebuild_targets(board: BoardModel) -> void:
	_targets.clear()
	var dirs: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	if difficulty == Difficulty.NORMAL and _current_hits.size() >= 2:
		var horizontal := _current_hits[0].y == _current_hits[1].y
		if horizontal:
			dirs = [Vector2i.LEFT, Vector2i.RIGHT]
		else:
			dirs = [Vector2i.UP, Vector2i.DOWN]
	# Uszkodzone pola (pancerz wytrzymał) trzeba ostrzelać ponownie. Trafiają na początek
	# listy, a cele z końca listy są brane pierwsze, więc najpierw sprawdzamy sąsiadów.
	for hit in _current_hits:
		if board.cell_state(hit) == BoardModel.CellState.DAMAGED and not hit in _targets:
			_targets.append(hit)
	for hit in _current_hits:
		for d in dirs:
			var cell: Vector2i = hit + d
			if _is_open(board, cell) and not cell in _targets:
				_targets.append(cell)


## Statki się nie stykają, więc ułożenie nie może dotykać trafienia, którego samo nie obejmuje.
func _touches_foreign_hit(board: BoardModel, cell: Vector2i, placement: Array[Vector2i]) -> bool:
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var n := cell + Vector2i(dx, dy)
			if n != cell and _is_hit_state(board.cell_state(n)) and not n in placement:
				return true
	return false


func _touches_sunk(board: BoardModel, cell: Vector2i) -> bool:
	if FleetRules.ALLOW_TOUCHING:
		return false
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if board.cell_state(cell + Vector2i(dx, dy)) == BoardModel.CellState.SUNK:
				return true
	return false


func _is_hit_state(state: BoardModel.CellState) -> bool:
	return state == BoardModel.CellState.HIT or state == BoardModel.CellState.DAMAGED


func _is_open(board: BoardModel, cell: Vector2i) -> bool:
	if not board.can_target(cell):
		return false
	# Pole uszkodzone na pewno należy do żywego okrętu: zawsze warto je dobić.
	if board.cell_state(cell) == BoardModel.CellState.DAMAGED:
		return true
	# Łatwe AI „nie pamięta”, że pola wokół zatopionego statku są na pewno puste,
	# normalne pamięta to tylko dla części pól (stałe dla danego pola, żeby nie migało).
	match difficulty:
		Difficulty.EASY:
			return true
		Difficulty.NORMAL:
			return (cell.x * 7 + cell.y * 3) % 2 == 0 or not _touches_sunk(board, cell)
	return not _touches_sunk(board, cell)
