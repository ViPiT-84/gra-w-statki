class_name GameSession
extends RefCounted
## Stan jednej partii: dwie plansze, przeciwnik komputerowy i ziarno losowości.
## Logika rozstrzyga strzały natychmiast i zwraca listę zdarzeń do pokazania.

var seed_value: int
var rng := RandomNumberGenerator.new()
var player_board := BoardModel.new()
var enemy_board := BoardModel.new()
var ai: AiOpponent
var player_shots := 0
var player_hits := 0
## Gra sieciowa: flota przeciwnika jest nieznana, a plansza wroga to tylko „cień” wyników.
var remote := false
var _over := false


func _init(p_seed: int = -1, difficulty: AiOpponent.Difficulty = AiOpponent.Difficulty.NORMAL, p_remote := false) -> void:
	remote = p_remote
	if p_seed < 0:
		var seeder := RandomNumberGenerator.new()
		seeder.randomize()
		p_seed = seeder.randi() & 0x7fffffff
	seed_value = p_seed
	rng.seed = p_seed
	ai = AiOpponent.new(p_seed, difficulty)
	if not remote:
		FleetPlacer.place_random(enemy_board, FleetRules.CLASSIC_FLEET, rng)


func randomize_player_fleet() -> void:
	FleetPlacer.place_random(player_board, FleetRules.CLASSIC_FLEET, rng)


func is_over() -> bool:
	return _over


func player_won() -> bool:
	return enemy_board.sunk_count() == FleetRules.CLASSIC_FLEET.size()


## Gra sieciowa: przeciwnik strzela w naszą planszę.
func resolve_incoming(cell: Vector2i) -> ShotEvent:
	if _over or not player_board.in_bounds(cell) or player_board.cell_state(cell) != BoardModel.CellState.UNKNOWN:
		return null
	var result := player_board.shoot(cell)
	var event := ShotEvent.new(ShotEvent.Shooter.ENEMY, cell, result, player_board.ship_at(cell))
	if player_board.all_sunk():
		_over = true
		event.ends_game = true
	return event


## Gra sieciowa: wynik naszego strzału przyszedł od przeciwnika.
func apply_outgoing(cell: Vector2i, result: BoardModel.ShotResult, ship_cells: Array) -> ShotEvent:
	var ship := enemy_board.record_result(cell, result, ship_cells)
	player_shots += 1
	if result != BoardModel.ShotResult.MISS:
		player_hits += 1
	var event := ShotEvent.new(ShotEvent.Shooter.PLAYER, cell, result, ship)
	if player_won():
		_over = true
		event.ends_game = true
	return event


## Strzał gracza. Zwraca strzał gracza i ewentualną odpowiedź przeciwnika
## (przeciwnik strzela dalej, dopóki trafia). Pusta lista = ruch niedozwolony.
func player_shoot(cell: Vector2i) -> Array[ShotEvent]:
	var events: Array[ShotEvent] = []
	if _over or not enemy_board.in_bounds(cell) or enemy_board.cell_state(cell) != BoardModel.CellState.UNKNOWN:
		return events
	var result := enemy_board.shoot(cell)
	player_shots += 1
	if result != BoardModel.ShotResult.MISS:
		player_hits += 1
	var event := ShotEvent.new(ShotEvent.Shooter.PLAYER, cell, result, enemy_board.ship_at(cell))
	events.append(event)
	if enemy_board.all_sunk():
		_over = true
		event.ends_game = true
		return events
	if result == BoardModel.ShotResult.MISS:
		events.append_array(_enemy_turn())
	return events


func _enemy_turn() -> Array[ShotEvent]:
	var events: Array[ShotEvent] = []
	while true:
		var target := ai.choose_target(player_board)
		var result := player_board.shoot(target)
		ai.report(player_board, target, result)
		var event := ShotEvent.new(ShotEvent.Shooter.ENEMY, target, result, player_board.ship_at(target))
		events.append(event)
		if player_board.all_sunk():
			_over = true
			event.ends_game = true
			break
		if result == BoardModel.ShotResult.MISS:
			break
	return events
