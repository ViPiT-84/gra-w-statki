class_name Weapons
extends RefCounted
## Bronie z ich kształtami (decyzja 010). Czysta logika: tylko pola, bez widoków.
## BASIC to zwykły strzał w jedno pole, bronie specjalne działają tylko w trybie Rejs.

const BASIC := "basic"
const SALVO := "salvo"  # Salwa krzyżowa: pole celu i 4 sąsiednie (plus).
const TORPEDO := "torpedo"  # Torpeda: linia do 5 pól, zatrzymuje się na pierwszym trafieniu.
const AIRSTRIKE := "airstrike"  # Nalot (wydanie 1.3): bomby na kwadrat 2×2.
const SONAR := "sonar"  # Rozpoznanie sonarem (wydanie 1.3): liczy pola okrętów w obszarze 3×3, nie strzela.
const SPECIAL: Array[String] = [SALVO, TORPEDO, AIRSTRIKE, SONAR]
const TORPEDO_RANGE := 5


static func display_name(id: String) -> String:
	match id:
		SALVO:
			return "Salwa krzyżowa"
		TORPEDO:
			return "Torpeda"
		AIRSTRIKE:
			return "Nalot"
		SONAR:
			return "Sonar"
	return "Działo"


static func description(id: String) -> String:
	match id:
		SALVO:
			return "Razi pole celu i cztery sąsiednie. Kończy turę nawet po trafieniu."
		TORPEDO:
			return "Leci wzdłuż linii (R zmienia kierunek) i zatrzymuje się na pierwszym trafieniu. Kończy turę."
		AIRSTRIKE:
			return "Samoloty zrzucają bomby na kwadrat 2×2. Kończy turę."
		SONAR:
			return "Mówi, ile pól okrętów kryje obszar 3×3. Nie strzela i nie kończy tury. Pusty obszar zostaje wykluczony."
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
		AIRSTRIKE:
			for o in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var c: Vector2i = origin + o
				if board.in_bounds(c):
					out.append(c)
		SONAR:
			for y in range(-1, 2):
				for x in range(-1, 2):
					var c := origin + Vector2i(x, y)
					if board.in_bounds(c):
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


## Broń, która nie strzela (tylko rozpoznanie).
static func is_scan(id: String) -> bool:
	return id == SONAR


## Ile nierozstrzygniętych pól okrętów kryje obszar sonaru (stan prawdziwy planszy).
static func sonar_count(origin: Vector2i, board: BoardModel) -> int:
	var count := 0
	for c in footprint(SONAR, origin, true, board):
		if board.can_target(c) and board.ship_at(c) != null:
			count += 1
	return count
