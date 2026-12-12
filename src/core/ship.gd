class_name Ship
extends RefCounted
## Jeden statek na planszy: pozycja dziobu, długość, orientacja i punkty życia pól.
## Domyślnie każde pole ma 1 punkt życia. Pancerz (decyzja 010) dodaje wybranym
## polom +1, a statek tonie dopiero wtedy, gdy wszystkie pola mają 0.

var origin: Vector2i
var length: int
var horizontal: bool
var _hp: Dictionary = {}  # Vector2i -> pozostałe punkty życia pola
var _max_hp: Dictionary = {}  # Vector2i -> początkowe punkty życia pola


func _init(p_origin: Vector2i, p_length: int, p_horizontal: bool) -> void:
	origin = p_origin
	length = p_length
	horizontal = p_horizontal
	for c in cells():
		_hp[c] = 1
		_max_hp[c] = 1


func cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var step := Vector2i(1, 0) if horizontal else Vector2i(0, 1)
	for i in length:
		result.append(origin + step * i)
	return result


func occupies(cell: Vector2i) -> bool:
	return _hp.has(cell)


## Dodaje do losowych, różnych pól okrętu po jednej płycie pancerza (+1 punkt życia).
## Zwraca liczbę faktycznie dodanych płyt (nie więcej niż długość okrętu).
func add_armor(plates: int, rng: RandomNumberGenerator) -> int:
	var pool: Array[Vector2i] = cells()
	var added := 0
	while added < plates and not pool.is_empty():
		var i := rng.randi_range(0, pool.size() - 1)
		var c: Vector2i = pool[i]
		pool.remove_at(i)
		_hp[c] = int(_hp[c]) + 1
		_max_hp[c] = int(_max_hp[c]) + 1
		added += 1
	return added


## Płyta pancerza na wskazanym polu (odtwarzanie zapisu partii, wydanie 1.7).
func add_plate_at(cell: Vector2i) -> void:
	if _hp.has(cell):
		_hp[cell] = int(_hp[cell]) + 1
		_max_hp[cell] = int(_max_hp[cell]) + 1


func max_hp_at(cell: Vector2i) -> int:
	return int(_max_hp.get(cell, 0))


func armor_plates() -> int:
	var total := 0
	for c in _max_hp:
		total += int(_max_hp[c]) - 1
	return total


func hp_at(cell: Vector2i) -> int:
	return int(_hp.get(cell, 0))


func total_hp() -> int:
	var total := 0
	for c in _hp:
		total += int(_hp[c])
	return total


func register_hit(cell: Vector2i) -> void:
	if int(_hp.get(cell, 0)) > 0:
		_hp[cell] = int(_hp[cell]) - 1


func is_sunk() -> bool:
	for c in _hp:
		if int(_hp[c]) > 0:
			return false
	return true
