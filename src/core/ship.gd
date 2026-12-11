class_name Ship
extends RefCounted
## Jeden statek na planszy: pozycja dziobu, długość, orientacja i trafienia.

var origin: Vector2i
var length: int
var horizontal: bool
var _hits: Dictionary = {}


func _init(p_origin: Vector2i, p_length: int, p_horizontal: bool) -> void:
	origin = p_origin
	length = p_length
	horizontal = p_horizontal


func cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var step := Vector2i(1, 0) if horizontal else Vector2i(0, 1)
	for i in length:
		result.append(origin + step * i)
	return result


func occupies(cell: Vector2i) -> bool:
	return cell in cells()


func register_hit(cell: Vector2i) -> void:
	if occupies(cell):
		_hits[cell] = true


func is_sunk() -> bool:
	return _hits.size() == length
