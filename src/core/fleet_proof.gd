class_name FleetProof
extends RefCounted
## Uczciwość gry sieciowej bez serwera (schemat „zobowiąż i ujawnij”).
## Przed bitwą każdy gracz wysyła skrót SHA-256 swojej floty z losową solą.
## Po partii obaj ujawniają flotę i sól, a druga strona sprawdza skrót,
## poprawność rozstawienia i każdą odpowiedź na swoje strzały.


## Flota jako tablica [x, y, długość, poziomo] posortowana, żeby skrót był jednoznaczny.
static func encode(board: BoardModel) -> Array:
	var out: Array = []
	for ship in board.ships:
		out.append([ship.origin.x, ship.origin.y, ship.length, 1 if ship.horizontal else 0])
	out.sort_custom(func(a, b): return str(a) < str(b))
	return out


static func new_salt() -> String:
	var crypto := Crypto.new()
	return crypto.generate_random_bytes(16).hex_encode()


static func commitment(salt: String, fleet: Array) -> String:
	return (salt + "|" + JSON.stringify(fleet)).sha256_text()


## Sprawdza ujawnioną flotę przeciwnika względem jego zobowiązania i naszej planszy-cienia
## (wyniki, które nam podawał). Zwraca {ok: bool, reason: String, board: BoardModel}.
static func verify(expected: String, salt: String, fleet: Array, shadow: BoardModel) -> Dictionary:
	var fail := func(reason: String) -> Dictionary: return {"ok": false, "reason": reason, "board": null}
	if expected == "" or commitment(salt, fleet) != expected:
		return fail.call("ujawniona flota nie zgadza się ze skrótem sprzed bitwy")
	var board := BoardModel.new()
	var lengths: Array[int] = []
	for entry in fleet:
		if typeof(entry) != TYPE_ARRAY or entry.size() != 4:
			return fail.call("uszkodzone dane floty")
		for v in entry:
			if typeof(v) != TYPE_INT:
				return fail.call("uszkodzone dane floty")
		if board.place_ship(Vector2i(entry[0], entry[1]), entry[2], entry[3] == 1) == null:
			return fail.call("okręty ustawione niezgodnie z zasadami")
		lengths.append(entry[2])
	lengths.sort()
	var rules := FleetRules.CLASSIC_FLEET.duplicate()
	rules.sort()
	if lengths != rules:
		return fail.call("flota ma inny skład niż klasyczny")
	for x in shadow.size:
		for y in shadow.size:
			var cell := Vector2i(x, y)
			var claimed := shadow.cell_state(cell)
			if claimed == BoardModel.CellState.UNKNOWN:
				continue
			var real := board.shoot(cell)
			var said_miss := claimed == BoardModel.CellState.MISS
			if said_miss != (real == BoardModel.ShotResult.MISS):
				return fail.call("fałszywa odpowiedź na strzał w %s%d" % ["ABCDEFGHIJ"[cell.x], cell.y + 1])
	# Zatopienia: każdy okręt zgłoszony jako zatopiony musi istnieć i być w pełni trafiony.
	for ship in shadow.ships:
		var real_ship := board.ship_at(ship.origin)
		if real_ship == null or real_ship.origin != ship.origin or real_ship.length != ship.length or not real_ship.is_sunk():
			return fail.call("fałszywe zgłoszenie zatopienia")
	for real_ship in board.ships:
		if real_ship.is_sunk() and shadow.ships.filter(func(s: Ship): return s.origin == real_ship.origin).is_empty():
			return fail.call("zatajone zatopienie okrętu")
	return {"ok": true, "reason": "", "board": board}
