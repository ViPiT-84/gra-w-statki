class_name MatchRecord
extends RefCounted
## Zapis partii i powtórka (decyzja 015, wydanie 1.7). Zapis to zwykły słownik JSON:
## rozstawienie obu flot (z pancerzem) z początku bitwy i kolejne strzały. Powtórka odbudowuje
## plansze i rozstrzyga strzały od nowa, więc wyniki wychodzą te same co w partii.

const VERSION := 1


## Rozstawienie floty: [{x, y, l, h, armor: [[x, y], ...]}].
static func snapshot_board(board: BoardModel) -> Array:
	var out: Array = []
	for ship in board.ships:
		var armor: Array = []
		for c in ship.cells():
			for i in ship.max_hp_at(c) - 1:
				armor.append([c.x, c.y])
		out.append({"x": ship.origin.x, "y": ship.origin.y, "l": ship.length, "h": ship.horizontal, "armor": armor})
	return out


static func restore_board(data: Variant, size := FleetRules.BOARD_SIZE) -> BoardModel:
	var board := BoardModel.new(size)
	_restore_into(board, data)
	return board


static func _cells(d: Dictionary) -> Array:
	var out: Array = []
	for c in d:
		out.append([c.x, c.y])
	return out


static func _read_cells(data: Variant) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if typeof(data) == TYPE_ARRAY:
		for a in data:
			if typeof(a) == TYPE_ARRAY and a.size() == 2:
				out.append(Vector2i(int(a[0]), int(a[1])))
	return out


static func _restore_into(board: BoardModel, data: Variant) -> void:
	if typeof(data) != TYPE_ARRAY:
		return
	for entry in data:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var ship := board.place_ship(Vector2i(int(entry.get("x", -9)), int(entry.get("y", -9))), int(entry.get("l", 0)), bool(entry.get("h", true)))
		if ship == null:
			continue
		var armor: Variant = entry.get("armor", [])
		if typeof(armor) == TYPE_ARRAY:
			for a in armor:
				if typeof(a) == TYPE_ARRAY and a.size() == 2:
					ship.add_plate_at(Vector2i(int(a[0]), int(a[1])))


## Wpis strzału: [strzelec, x, y, broń, numer salwy].
static func shot_entry(event: ShotEvent) -> Array:
	return [int(event.shooter), event.cell.x, event.cell.y, event.weapon, event.volley_id]


## Zapis zakończonej partii. fleets: wynik snapshot_board obu stron z początku bitwy.
static func make(session: GameSession, fleets: Dictionary, shots: Array, turns: int, date: String) -> Dictionary:
	return {
		"version": VERSION,
		"date": date,
		"seed": session.seed_value,
		"difficulty": int(session.ai.difficulty),
		"mode": int(session.mode),
		"contract": session.contract_id,
		"sea": session.sea,
		"salvo": session.salvo,
		"reefs": _cells(session.enemy_board.reefs),
		"mines_player": _cells(session.player_board.mines),
		"mines_enemy": _cells(session.enemy_board.mines),
		"won": session.player_won(),
		"turns": turns,
		"shots": session.player_shots,
		"accuracy": session.accuracy_percent(),
		"sunk": session.enemy_board.sunk_count(),
		"lost": session.player_board.sunk_count(),
		"player": fleets.get("player", []),
		"enemy": fleets.get("enemy", []),
		"log": shots.duplicate(true),
	}


## Odbudowa partii: {player: BoardModel, enemy: BoardModel, events: Array[ShotEvent]}.
## Strzały, które na odbudowanej planszy są niedozwolone (uszkodzony zapis), są pomijane.
static func replay(record: Dictionary) -> Dictionary:
	var size := Seas.size_of(str(record.get("sea", Seas.BALTIC)))
	var player := BoardModel.new(size)
	var enemy := BoardModel.new(size)
	for c in _read_cells(record.get("reefs", [])):
		player.add_reef(c)
		enemy.add_reef(c)
	_restore_into(player, record.get("player", []))
	_restore_into(enemy, record.get("enemy", []))
	for c in _read_cells(record.get("mines_player", [])):
		player.mines[c] = true
	for c in _read_cells(record.get("mines_enemy", [])):
		enemy.mines[c] = true
	var events: Array[ShotEvent] = []
	var raw_log: Variant = record.get("log", [])
	if typeof(raw_log) == TYPE_ARRAY:
		for entry in raw_log:
			if typeof(entry) != TYPE_ARRAY or entry.size() < 5:
				continue
			var shooter := ShotEvent.Shooter.PLAYER if int(entry[0]) == 0 else ShotEvent.Shooter.ENEMY
			var board := enemy if shooter == ShotEvent.Shooter.PLAYER else player
			var cell := Vector2i(int(entry[1]), int(entry[2]))
			var result := board.shoot(cell)
			if result == BoardModel.ShotResult.INVALID:
				continue
			var event := ShotEvent.new(shooter, cell, result, board.ship_at(cell))
			event.mine = board.mines.has(cell)
			event.weapon = str(entry[3])
			event.volley_id = int(entry[4])
			events.append(event)
			if board.all_sunk():
				event.ends_game = true
				break
	return {"player": player, "enemy": enemy, "events": events, "sea": str(record.get("sea", Seas.BALTIC))}


static func is_valid(record: Variant) -> bool:
	return typeof(record) == TYPE_DICTIONARY and record.has("player") and record.has("enemy") and record.has("log")
