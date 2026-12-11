class_name Weapons
extends RefCounted
## Bronie z ich kształtami (decyzja 010). Czysta logika: tylko pola, bez widoków.
## BASIC to zwykły strzał w jedno pole, bronie specjalne działają tylko w trybie Rejs.

const BASIC := "basic"
const SALVO := "salvo"  # Salwa krzyżowa: pole celu i 4 sąsiednie (plus).
const TORPEDO := "torpedo"  # Torpeda: linia do 5 pól, zatrzymuje się na pierwszym trafieniu.
const SPECIAL: Array[String] = [SALVO, TORPEDO]
const TORPEDO_RANGE := 5


static func display_name(id: String) -> String:
	match id:
		SALVO:
			return "Salwa krzyżowa"
		TORPEDO:
			return "Torpeda"
	return "Działo"


static func description(id: String) -> String:
	match id:
		SALVO:
			return "Razi pole celu i cztery sąsiednie. Kończy turę nawet po trafieniu."
		TORPEDO:
			return "Leci wzdłuż linii (R zmienia kierunek) i zatrzymuje się na pierwszym trafieniu. Kończy turę."
	return "Jedno pole. Trafienie daje kolejny strzał."


## Pola w zasięgu broni, w kolejności rażenia, przycięte do planszy (do podglądu pod kursorem).
static func footprint(id: String, origin: Vector2i, horizontal: bool, board: BoardModel) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	match id:
		SALVO:
			var offsets: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]
			for o in offsets:
				var c := origin + o
				if board.in_bounds(c):
					out.append(c)
		TORPEDO:
			var step := Vector2i(1, 0) if horizontal else Vector2i(0, 1)
			for i in TORPEDO_RANGE:
				var c := origin + step * i
				if not board.in_bounds(c):
					break
				out.append(c)
		_:
			if board.in_bounds(origin):
				out.append(origin)
	return out


## Pola, w które broń faktycznie uderzy: bez pól już rozstrzygniętych.
static func targets(id: String, origin: Vector2i, horizontal: bool, board: BoardModel) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in footprint(id, origin, horizontal, board):
		if board.can_target(c):
			out.append(c)
	return out
