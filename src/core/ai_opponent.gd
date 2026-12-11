class_name AiOpponent
extends RefCounted
## Przeciwnik komputerowy: tryb „polowania” (szachownica) i „dobijania” trafionego statku.

var _rng := RandomNumberGenerator.new()
var _targets: Array[Vector2i] = []
var _current_hits: Array[Vector2i] = []


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


func choose_target(board: BoardModel) -> Vector2i:
	while not _targets.is_empty():
		var cell: Vector2i = _targets.pop_back()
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
	var pool := candidates if not candidates.is_empty() else fallback
	return pool[_rng.randi_range(0, pool.size() - 1)]


func report(board: BoardModel, cell: Vector2i, result: BoardModel.ShotResult) -> void:
	match result:
		BoardModel.ShotResult.HIT:
			_current_hits.append(cell)
			_rebuild_targets(board)
		BoardModel.ShotResult.SUNK:
			_current_hits.clear()
			_targets.clear()


func _rebuild_targets(board: BoardModel) -> void:
	_targets.clear()
	var dirs: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	if _current_hits.size() >= 2:
		var horizontal := _current_hits[0].y == _current_hits[1].y
		if horizontal:
			dirs = [Vector2i.LEFT, Vector2i.RIGHT]
		else:
			dirs = [Vector2i.UP, Vector2i.DOWN]
	for hit in _current_hits:
		for d in dirs:
			var cell: Vector2i = hit + d
			if _is_open(board, cell) and not cell in _targets:
				_targets.append(cell)


func _is_open(board: BoardModel, cell: Vector2i) -> bool:
	if not board.in_bounds(cell) or board.cell_state(cell) != BoardModel.CellState.UNKNOWN:
		return false
	if not FleetRules.ALLOW_TOUCHING:
		# Statki się nie stykają, więc pola wokół zatopionego statku są na pewno puste.
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				if board.cell_state(cell + Vector2i(dx, dy)) == BoardModel.CellState.SUNK:
					return false
	return true
