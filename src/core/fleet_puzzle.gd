class_name FleetPuzzle
extends RefCounted
## Zagadka floty dnia (wydanie 2.5, decyzja 020), w stylu łamigłówek „Bimaru”:
## liczby przy wierszach i kolumnach mówią, ile pól okrętów jest w danej linii.
## Gracz zaznacza pola okrętów. Każde rozmieszczenie zgodne z liczbami, podpowiedziami
## i zasadami floty (proste okręty, bez stykania) jest poprawne, nawet jeśli różni się
## od wylosowanego.

const SIZE := FleetRules.BOARD_SIZE
const HINT_SHIPS := 3
const HINT_WATER := 3
const COINS := 80
const MEDALS := 1

var seed_value := 0
var solution: Dictionary = {}  # Vector2i -> true (pola okrętów)
var rows: Array[int] = []
var cols: Array[int] = []
var hints: Dictionary = {}  # Vector2i -> true (okręt) / false (woda), odkryte na start


static func for_day(today: String) -> FleetPuzzle:
	return from_seed(hash("zagadka" + today) & 0x7fffffff)


static func from_seed(p_seed: int) -> FleetPuzzle:
	var p := FleetPuzzle.new()
	p.seed_value = p_seed
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var board := BoardModel.new()
	FleetPlacer.place_random(board, FleetRules.CLASSIC_FLEET, rng)
	for ship in board.ships:
		for c in ship.cells():
			p.solution[c] = true
	p.rows.resize(SIZE)
	p.cols.resize(SIZE)
	p.rows.fill(0)
	p.cols.fill(0)
	for c in p.solution:
		p.rows[c.y] += 1
		p.cols[c.x] += 1
	# Podpowiedzi: końce dłuższych okrętów (najwięcej mówią) i kilka pól wody.
	var ship_cells: Array = []
	for ship in board.ships:
		if ship.length >= 2:
			ship_cells.append(ship.cells()[0])
	_shuffle(ship_cells, rng)
	for i in mini(HINT_SHIPS, ship_cells.size()):
		p.hints[ship_cells[i]] = true
	var guard := 0
	while p.hints.size() < HINT_SHIPS + HINT_WATER and guard < 500:
		guard += 1
		var c := Vector2i(rng.randi_range(0, SIZE - 1), rng.randi_range(0, SIZE - 1))
		if not p.solution.has(c) and not p.hints.has(c):
			p.hints[c] = false
	return p


static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = arr[i]
		arr[i] = arr[j]
		arr[j] = t


## Liczba zaznaczonych pól w wierszu / kolumnie (do podświetlania liczb w widoku).
static func count_row(marks: Dictionary, y: int) -> int:
	var n := 0
	for c in marks:
		if marks[c] and c.y == y:
			n += 1
	return n


static func count_col(marks: Dictionary, x: int) -> int:
	var n := 0
	for c in marks:
		if marks[c] and c.x == x:
			n += 1
	return n


## Czy zaznaczenie (Vector2i -> true dla okrętu) rozwiązuje zagadkę.
func is_solved(marks: Dictionary) -> bool:
	var ships := {}
	for c in marks:
		if marks[c]:
			ships[c] = true
	for c in hints:
		if bool(hints[c]) != ships.has(c):
			return false
	for i in SIZE:
		if count_row(ships, i) != rows[i] or count_col(ships, i) != cols[i]:
			return false
	# Okręty: spójne grupy pól w linii prostej, bez stykania (także rogami), skład jak flota.
	var lengths: Array[int] = []
	var seen := {}
	for c in ships:
		if seen.has(c):
			continue
		var group: Array[Vector2i] = []
		var stack: Array[Vector2i] = [c]
		seen[c] = true
		while not stack.is_empty():
			var cur: Vector2i = stack.pop_back()
			group.append(cur)
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = cur + d
				if ships.has(n) and not seen.has(n):
					seen[n] = true
					stack.append(n)
		var same_x := true
		var same_y := true
		for g in group:
			same_x = same_x and g.x == group[0].x
			same_y = same_y and g.y == group[0].y
		if not (same_x or same_y):
			return false
		for g in group:
			for d in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
				if ships.has(g + d):
					return false  # przekątna w prostym okręcie to zawsze inny okręt
		lengths.append(group.size())
	lengths.sort()
	var fleet: Array[int] = []
	for l in FleetRules.CLASSIC_FLEET:
		fleet.append(int(l))
	fleet.sort()
	return lengths == fleet


## Nagroda za pierwsze rozwiązanie dnia. Pusty słownik, gdy dziś już rozwiązana.
static func reward(profile: PlayerProfile, today: String) -> Dictionary:
	if profile.puzzle_day == today:
		return {}
	profile.puzzle_day = today
	profile.add_coins(COINS)
	profile.add_medals(MEDALS)
	profile.add_stat("puzzles_solved")
	return {"coins": COINS, "medals": MEDALS}
