class_name GameSession
extends RefCounted
## Stan jednej partii: dwie plansze, przeciwnik komputerowy i ziarno losowości.
## Logika rozstrzyga strzały natychmiast i zwraca listę zdarzeń do pokazania.

## CLASSIC: zwykła gra z komputerem. REJS: gra z ulepszeniami gracza (decyzja 010).
## ONLINE: gra sieciowa, zawsze klasyczna.
enum Mode { CLASSIC, REJS, ONLINE }

var seed_value: int
var rng := RandomNumberGenerator.new()
var player_board := BoardModel.new()
var enemy_board := BoardModel.new()
var ai: AiOpponent
var player_shots := 0
var player_hits := 0
## Gra sieciowa: flota przeciwnika jest nieznana, a plansza wroga to tylko „cień” wyników.
var remote := false
var mode: Mode = Mode.CLASSIC
var loadout: Loadout = Loadout.classic()
## Pozostałe ładunki broni specjalnych w tej bitwie (id broni -> liczba).
var charges: Dictionary = {}
## Liczniki z partii do osiągnięć.
var stats: Dictionary = {"salvo_big_hits": 0, "torpedo_sinks": 0, "armor_absorbed": 0}
var _over := false
var _player_armored := false
var _volley_counter := 0


func _init(p_seed: int = -1, difficulty: AiOpponent.Difficulty = AiOpponent.Difficulty.NORMAL, p_remote := false) -> void:
	remote = p_remote
	if remote:
		mode = Mode.ONLINE
	if p_seed < 0:
		var seeder := RandomNumberGenerator.new()
		seeder.randomize()
		p_seed = seeder.randi() & 0x7fffffff
	seed_value = p_seed
	rng.seed = p_seed
	ai = AiOpponent.new(p_seed, difficulty)
	if not remote:
		FleetPlacer.place_random(enemy_board, FleetRules.CLASSIC_FLEET, rng)


## Włącza tryb Rejs: wróg dostaje pancerz zależny od poziomu trudności,
## a gracz ulepszenia z profilu (jego pancerz nakłada apply_player_armor po rozstawieniu floty).
func start_rejs(p_loadout: Loadout) -> void:
	if remote:
		return
	mode = Mode.REJS
	loadout = p_loadout
	charges = p_loadout.charges.duplicate()
	_apply_armor(enemy_board, Upgrades.enemy_armor(ai.difficulty))


## Nakłada pancerz na rozstawioną flotę gracza. Wywoływać raz, przy starcie bitwy.
func apply_player_armor() -> void:
	if mode != Mode.REJS or _player_armored:
		return
	_player_armored = true
	_apply_armor(player_board, loadout.armor)


func _apply_armor(board: BoardModel, levels: Dictionary) -> void:
	for ship in board.ships:
		var plates := Upgrades.plates_for(ship.length, int(levels.get(ship.length, 0)))
		if plates > 0:
			ship.add_armor(plates, rng)


func weapon_charges(weapon: String) -> int:
	return int(charges.get(weapon, 0))


func randomize_player_fleet() -> void:
	FleetPlacer.place_random(player_board, FleetRules.CLASSIC_FLEET, rng)


func is_over() -> bool:
	return _over


func player_won() -> bool:
	return enemy_board.sunk_count() == FleetRules.CLASSIC_FLEET.size()


## Gra sieciowa: przeciwnik strzela w naszą planszę.
func resolve_incoming(cell: Vector2i) -> ShotEvent:
	if _over or not player_board.can_target(cell):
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
	if _over or not enemy_board.can_target(cell):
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


## Strzał bronią specjalną (tylko Rejs). Każde pole salwy ma jawny wynik, a broń specjalna
## kończy turę nawet po trafieniu. Pusta lista = ruch niedozwolony (brak ładunku, brak celu),
## wtedy ładunek nie jest zużywany.
func player_fire(weapon: String, cell: Vector2i, horizontal: bool = true) -> Array[ShotEvent]:
	if weapon == Weapons.BASIC:
		return player_shoot(cell)
	var events: Array[ShotEvent] = []
	if _over or remote or mode != Mode.REJS or weapon_charges(weapon) <= 0:
		return events
	var targets := Weapons.targets(weapon, cell, horizontal, enemy_board)
	if targets.is_empty():
		return events
	charges[weapon] = weapon_charges(weapon) - 1
	player_shots += 1
	_volley_counter += 1
	var non_miss := 0
	for target in targets:
		var result := enemy_board.shoot(target)
		if result == BoardModel.ShotResult.INVALID:
			continue
		var event := ShotEvent.new(ShotEvent.Shooter.PLAYER, target, result, enemy_board.ship_at(target))
		event.weapon = weapon
		event.volley_id = _volley_counter
		events.append(event)
		if result != BoardModel.ShotResult.MISS:
			non_miss += 1
		if result == BoardModel.ShotResult.SUNK and weapon == Weapons.TORPEDO:
			stats["torpedo_sinks"] = int(stats["torpedo_sinks"]) + 1
		if enemy_board.all_sunk():
			break
		if weapon == Weapons.TORPEDO and result != BoardModel.ShotResult.MISS:
			break
	if events.is_empty():
		return events
	if non_miss > 0:
		player_hits += 1
	if weapon == Weapons.SALVO and non_miss >= 3:
		stats["salvo_big_hits"] = int(stats["salvo_big_hits"]) + 1
	if enemy_board.all_sunk():
		_over = true
		events[-1].ends_game = true
		return events
	events.append_array(_enemy_turn())
	return events


## Podsumowanie zakończonej partii do naliczenia nagród.
func make_summary() -> MatchSummary:
	var summary := MatchSummary.new()
	summary.won = player_won()
	summary.shots = player_shots
	summary.hits = player_hits
	summary.sunk = enemy_board.sunk_count()
	summary.own_lost = player_board.sunk_count()
	summary.difficulty = ai.difficulty
	summary.mode = mode
	summary.stats = stats.duplicate()
	return summary


func _enemy_turn() -> Array[ShotEvent]:
	var events: Array[ShotEvent] = []
	while true:
		var target := ai.choose_target(player_board)
		var result := player_board.shoot(target)
		ai.report(player_board, target, result)
		if result == BoardModel.ShotResult.DAMAGED:
			stats["armor_absorbed"] = int(stats["armor_absorbed"]) + 1
		var event := ShotEvent.new(ShotEvent.Shooter.ENEMY, target, result, player_board.ship_at(target))
		events.append(event)
		if player_board.all_sunk():
			_over = true
			event.ends_game = true
			break
		if result == BoardModel.ShotResult.MISS:
			break
	return events
