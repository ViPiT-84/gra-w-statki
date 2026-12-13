class_name BoardModel
extends RefCounted
## Model jednej planszy, niezależny od widoku (2D, izometria, 3D).
## Widoki tylko słuchają sygnałów i rysują stan.

signal shot_resolved(cell: Vector2i, result: ShotResult, ship: Ship)
signal fleet_destroyed

## DAMAGED (decyzja 010): trafione pole z pancerzem, które wytrzymało. Dopisane na końcu,
## żeby nie zmieniać numeracji używanej w sieci.
enum ShotResult { MISS, HIT, SUNK, INVALID, DAMAGED }
enum CellState { UNKNOWN, MISS, HIT, SUNK, DAMAGED }

var size: int
var ships: Array[Ship] = []
var _shots: Dictionary = {}  # Vector2i -> CellState
## Własna bitwa (wydanie 2.7): rafy (pola wyłączone z gry, znane obu stronom) i ukryte miny.
var reefs: Dictionary = {}  # Vector2i -> true
var mines: Dictionary = {}  # Vector2i -> true


func _init(p_size: int = FleetRules.BOARD_SIZE) -> void:
	size = p_size


func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size and cell.y < size


func ship_at(cell: Vector2i) -> Ship:
	for ship in ships:
		if ship.occupies(cell):
			return ship
	return null


func can_place(origin: Vector2i, length: int, horizontal: bool) -> bool:
	var candidate := Ship.new(origin, length, horizontal)
	for cell in candidate.cells():
		if not in_bounds(cell) or reefs.has(cell) or mines.has(cell):
			return false
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var neighbour := cell + Vector2i(dx, dy)
				var blocking := FleetRules.ALLOW_TOUCHING == false or (dx == 0 and dy == 0)
				if blocking and ship_at(neighbour) != null:
					return false
	return true


func place_ship(origin: Vector2i, length: int, horizontal: bool) -> Ship:
	if not can_place(origin, length, horizontal):
		return null
	var ship := Ship.new(origin, length, horizontal)
	ships.append(ship)
	return ship


## Rafa: pole bez okrętu i bez strzału. Zapisana jak woda, więc nikt w nią nie celuje.
func add_reef(cell: Vector2i) -> bool:
	if not in_bounds(cell) or ship_at(cell) != null or reefs.has(cell):
		return false
	reefs[cell] = true
	_shots[cell] = CellState.MISS
	return true


## Mina: tylko na wolnej wodzie. Strzał w nią to pudło, ale strzelający traci kolejkę.
func add_mine(cell: Vector2i) -> bool:
	if not in_bounds(cell) or ship_at(cell) != null or reefs.has(cell) or mines.has(cell) or cell_state(cell) != CellState.UNKNOWN:
		return false
	mines[cell] = true
	return true


func cell_state(cell: Vector2i) -> CellState:
	return _shots.get(cell, CellState.UNKNOWN)


## Pole można ostrzelać, gdy jest nieznane albo uszkodzone (pancerz jeszcze trzyma).
func can_target(cell: Vector2i) -> bool:
	if not in_bounds(cell):
		return false
	var state := cell_state(cell)
	return state == CellState.UNKNOWN or state == CellState.DAMAGED


func shoot(cell: Vector2i) -> ShotResult:
	if not can_target(cell):
		return ShotResult.INVALID
	var ship := ship_at(cell)
	if ship == null:
		_shots[cell] = CellState.MISS
		shot_resolved.emit(cell, ShotResult.MISS, null)
		return ShotResult.MISS
	ship.register_hit(cell)
	if ship.is_sunk():
		for c in ship.cells():
			_shots[c] = CellState.SUNK
		shot_resolved.emit(cell, ShotResult.SUNK, ship)
		if all_sunk():
			fleet_destroyed.emit()
		return ShotResult.SUNK
	if ship.hp_at(cell) > 0:
		_shots[cell] = CellState.DAMAGED
		shot_resolved.emit(cell, ShotResult.DAMAGED, ship)
		return ShotResult.DAMAGED
	_shots[cell] = CellState.HIT
	shot_resolved.emit(cell, ShotResult.HIT, ship)
	return ShotResult.HIT


func sunk_count() -> int:
	var n := 0
	for ship in ships:
		if ship.is_sunk():
			n += 1
	return n


## Plansza-cień przeciwnika w grze sieciowej: znamy tylko wyniki strzałów,
## a statek poznajemy dopiero po zatopieniu (dostajemy jego pola).
func record_result(cell: Vector2i, result: ShotResult, ship_cells: Array) -> Ship:
	match result:
		ShotResult.MISS:
			_shots[cell] = CellState.MISS
		ShotResult.HIT:
			_shots[cell] = CellState.HIT
		ShotResult.SUNK:
			var cells: Array[Vector2i] = []
			for c in ship_cells:
				cells.append(c)
			if cells.is_empty():
				cells.append(cell)
			cells.sort()
			var horizontal := cells.size() == 1 or cells[0].y == cells[1].y
			var ship := Ship.new(cells[0], cells.size(), horizontal)
			for c in cells:
				ship.register_hit(c)
				_shots[c] = CellState.SUNK
			ships.append(ship)
			return ship
	return null


func all_sunk() -> bool:
	if ships.is_empty():
		return false
	for ship in ships:
		if not ship.is_sunk():
			return false
	return true


## Czy na planszy jest trafiony, ale niezatopiony okręt (strzelający go dobija).
func has_unfinished_hits() -> bool:
	for state in _shots.values():
		if state == CellState.HIT or state == CellState.DAMAGED:
			return true
	return false


## Pola wokół okrętu (także po skosie), na których z zasady nie może stać inny okręt.
func neighbours_of(ship: Ship) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in ship.cells():
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var n := c + Vector2i(dx, dy)
				if in_bounds(n) and not ship.occupies(n) and not out.has(n):
					out.append(n)
	return out
