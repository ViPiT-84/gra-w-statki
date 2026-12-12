class_name BoardNotes
extends RefCounted
## Ręczne notatki gracza na wodach wroga (decyzja 004, wariant C; wydanie 1.8).
## Notatka to tylko podpowiedź dla gracza: nie zmienia zasad ani nie blokuje strzału.
## Rozstrzygnięte pole (pudło, trafienie) traci notatkę.

enum Kind { NONE, WATER, SUSPECT }

var _notes: Dictionary = {}  # Vector2i -> Kind


func get_note(cell: Vector2i) -> Kind:
	return _notes.get(cell, Kind.NONE)


func set_note(cell: Vector2i, kind: Kind) -> void:
	if kind == Kind.NONE:
		_notes.erase(cell)
	else:
		_notes[cell] = kind


## Kolejno: brak -> woda -> podejrzenie -> brak. Zwraca nowy stan.
func cycle(cell: Vector2i) -> Kind:
	var next: Kind = (int(get_note(cell)) + 1) % 3 as Kind
	set_note(cell, next)
	return next


## Usuwa notatki z pól, które nie są już nieznane. Zwraca usunięte pola.
func prune(board: BoardModel) -> Array[Vector2i]:
	var removed: Array[Vector2i] = []
	for cell in _notes.keys():
		if not board.can_target(cell):
			removed.append(cell)
	for cell in removed:
		_notes.erase(cell)
	return removed


func count(kind: Kind) -> int:
	var n := 0
	for c in _notes:
		if _notes[c] == kind:
			n += 1
	return n


func clear() -> void:
	_notes.clear()


func cells() -> Array:
	return _notes.keys()
