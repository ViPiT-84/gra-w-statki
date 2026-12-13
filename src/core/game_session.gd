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
## Akcje strzału gracza (salwa i torpeda to jedna akcja) i akcje z co najmniej jednym trafieniem.
var player_shots := 0
var player_hits := 0
## Ostrzelane pola i pola trafione (pancerz też się liczy): z nich liczona jest celność.
var cells_fired := 0
var cells_hit := 0
## Gra sieciowa: flota przeciwnika jest nieznana, a plansza wroga to tylko „cień” wyników.
var remote := false
var mode: Mode = Mode.CLASSIC
## Akwen (wydanie 2.6): rozmiar planszy i flota. Gra sieciowa jest zawsze na Bałtyku.
var sea := Seas.BALTIC
var fleet: Array[int] = FleetRules.CLASSIC_FLEET
var loadout: Loadout = Loadout.classic()
## Pozostałe ładunki broni specjalnych w tej bitwie (id broni -> liczba).
var charges: Dictionary = {}
## Ładunki przeciwnika (tylko Rejs, zależne od poziomu trudności).
var enemy_charges: Dictionary = {}
## Liczniki z partii do osiągnięć.
var stats: Dictionary = {"salvo_big_hits": 0, "torpedo_sinks": 0, "armor_absorbed": 0, "airstrike_sinks": 0, "sonar_scans": 0, "best_streak": 0, "flagships_sunk": 0}
## Kontrakt (wydanie 1.4): id, limit strzałów gracza (0 = brak) i czy skończyła się amunicja.
var contract_id := ""
var shot_limit := 0
var out_of_shots := false
## Łup z bitwy (wydanie 2.3): monety zebrane trafieniami, liczone od razu przy rozstrzygnięciu.
var loot := 0
## Seria trafień gracza z rzędu (wydanie 2.4) i najdłuższa seria w bitwie.
var streak := 0
var best_streak := 0
## Własna bitwa (wydanie 2.7): salwa (tyle strzałów, ile pływa własnych okrętów), rafy i miny.
## Okręt flagowy (wydanie 2.8): wydarzenie z „bossem”. Flota wroga ma inny skład niż nasza.
var boss := false
var enemy_fleet: Array[int] = FleetRules.CLASSIC_FLEET
var salvo := false
var reef_count := 0
var mine_count := 0
var salvo_left := 0  # strzały gracza w tej turze salwy
var _skip_player := false  # gracz wszedł na minę: traci najbliższą kolejkę
var _skip_enemy := false
var _mines_armed := false
var _over := false
var _player_armored := false
var _volley_counter := 0


func _init(p_seed: int = -1, difficulty: AiOpponent.Difficulty = AiOpponent.Difficulty.NORMAL, p_remote := false, p_sea := Seas.BALTIC) -> void:
	remote = p_remote
	if remote:
		mode = Mode.ONLINE
		p_sea = Seas.BALTIC
	sea = p_sea
	fleet = Seas.fleet_of(sea)
	enemy_fleet = fleet
	player_board = BoardModel.new(Seas.size_of(sea))
	enemy_board = BoardModel.new(Seas.size_of(sea))
	if p_seed < 0:
		var seeder := RandomNumberGenerator.new()
		seeder.randomize()
		p_seed = seeder.randi() & 0x7fffffff
	seed_value = p_seed
	rng.seed = p_seed
	ai = AiOpponent.new(p_seed, difficulty)
	ai.fleet = fleet
	if not remote:
		FleetPlacer.place_random(enemy_board, fleet, rng)


## Włącza tryb Rejs: wróg dostaje pancerz zależny od poziomu trudności,
## a gracz ulepszenia z profilu (jego pancerz nakłada apply_player_armor po rozstawieniu floty).
func start_rejs(p_loadout: Loadout) -> void:
	if remote:
		return
	mode = Mode.REJS
	loadout = p_loadout
	charges = p_loadout.charges.duplicate()
	enemy_charges = Upgrades.enemy_weapons(ai.difficulty)
	_apply_commander()
	_apply_armor(enemy_board, Upgrades.enemy_armor(ai.difficulty))


## Okręt flagowy (wydanie 2.8): Rejs z flotą wroga, w której zamiast pancernika płynie
## pięciopolowy okręt flagowy z płytą pancerza na każdym polu. Wróg ma też dwie salwy.
const FLAGSHIP_LENGTH := 5
const FLAGSHIP_FLEET: Array[int] = [5, 3, 3, 2, 2, 2, 1, 1, 1, 1]
const FLAGSHIP_SALVOS := 2


func start_flagship(p_loadout: Loadout) -> void:
	if remote:
		return
	boss = true
	sea = Seas.BALTIC
	enemy_fleet = FLAGSHIP_FLEET
	enemy_board.ships.clear()
	FleetPlacer.place_random(enemy_board, enemy_fleet, rng)
	start_rejs(p_loadout)
	enemy_charges[Weapons.SALVO] = maxi(int(enemy_charges.get(Weapons.SALVO, 0)), FLAGSHIP_SALVOS)
	var ship := flagship()
	for c in ship.cells():
		if ship.max_hp_at(c) < 2:
			ship.add_plate_at(c)


## Okręt flagowy wroga (null poza wydarzeniem).
func flagship() -> Ship:
	for ship in enemy_board.ships:
		if ship.length == FLAGSHIP_LENGTH:
			return ship
	return null


## Bitwa kontraktu (wydanie 1.4): warunki z katalogu Contracts. Ulepszenia gracza tylko wtedy,
## gdy kontrakt na to pozwala; pancerz i salwy wroga zawsze z kontraktu.
func start_contract(contract: Dictionary, p_loadout: Loadout) -> void:
	if remote or contract.is_empty():
		return
	mode = Mode.REJS
	contract_id = str(contract["id"])
	shot_limit = int(contract["shot_limit"])
	loadout = p_loadout if contract["rejs"] else Loadout.classic()
	charges = loadout.charges.duplicate()
	enemy_charges = {Weapons.SALVO: int(contract["enemy_salvos"])} if int(contract["enemy_salvos"]) > 0 else {}
	_apply_commander()
	_apply_armor(enemy_board, contract["enemy_armor"])


## Taktyk zabiera wrogowi jedną salwę (wydanie 1.5).
func _apply_commander() -> void:
	var delta := Commanders.enemy_salvo_delta(loadout.commander)
	if delta != 0 and enemy_charges.has(Weapons.SALVO):
		enemy_charges[Weapons.SALVO] = maxi(0, int(enemy_charges[Weapons.SALVO]) + delta)


func shots_left() -> int:
	return maxi(0, shot_limit - player_shots) if shot_limit > 0 else -1


## Po akcji gracza: gdy limit strzałów się wyczerpał, a flota wroga pływa, partia jest przegrana.
func _check_shot_limit(events: Array[ShotEvent]) -> bool:
	if shot_limit <= 0 or player_shots < shot_limit or enemy_board.all_sunk() or events.is_empty():
		return false
	_over = true
	out_of_shots = true
	events[-1].ends_game = true
	return true


## Własna bitwa (wydanie 2.7): zasady wybrane przez gracza. Wywołać zaraz po utworzeniu sesji,
## przed rozstawieniem floty gracza. Rafy są takie same na obu planszach (lustrzane odbicie
## nie jest potrzebne, bo każda strona widzi tylko swoje i cudze rafy jako znane pola).
func start_custom(p_salvo: bool, reefs: int, mines: int) -> void:
	if remote:
		return
	mode = Mode.CLASSIC
	salvo = p_salvo
	reef_count = reefs
	mine_count = mines
	enemy_board.ships.clear()
	var size := enemy_board.size
	var placed := 0
	var guard := 0
	while placed < reefs and guard < 500:
		guard += 1
		var c := Vector2i(rng.randi_range(0, size - 1), rng.randi_range(0, size - 1))
		# Rafa nie przy brzegu planszy i nie obok innej rafy, żeby flota zawsze się zmieściła.
		if c.x == 0 or c.y == 0 or c.x == size - 1 or c.y == size - 1:
			continue
		var crowded := false
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			if enemy_board.reefs.has(c + d):
				crowded = true
		if crowded or not enemy_board.add_reef(c):
			continue
		player_board.add_reef(c)
		placed += 1
	FleetPlacer.place_random(enemy_board, fleet, rng)
	salvo_left = 0


## Start bitwy po rozstawieniu floty gracza: miny na wolnej wodzie obu plansz i pierwsza salwa.
func begin_battle() -> void:
	if not _mines_armed:
		_mines_armed = true
		for board in [player_board, enemy_board]:
			var placed := 0
			var guard := 0
			while placed < mine_count and guard < 1000:
				guard += 1
				var c := Vector2i(rng.randi_range(0, board.size - 1), rng.randi_range(0, board.size - 1))
				if (board as BoardModel).add_mine(c):
					placed += 1
	if salvo and salvo_left <= 0:
		salvo_left = salvo_shots(player_board)


## Ile strzałów ma strona w salwie: tyle, ile jej okrętów jeszcze pływa.
static func salvo_shots(own: BoardModel) -> int:
	return maxi(1, own.ships.size() - own.sunk_count())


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
	FleetPlacer.place_random(player_board, fleet, rng)


func is_over() -> bool:
	return _over


func player_won() -> bool:
	return enemy_board.sunk_count() == enemy_fleet.size()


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
	_count_shot(result != BoardModel.ShotResult.MISS)
	var event := ShotEvent.new(ShotEvent.Shooter.PLAYER, cell, result, ship)
	_add_loot(event)
	if player_won():
		_over = true
		event.ends_game = true
	return event


func _add_loot(event: ShotEvent) -> void:
	event.loot = BattleLoot.coins_for(event.result)
	if event.result == BoardModel.ShotResult.SUNK and event.ship and event.ship.length >= FLAGSHIP_LENGTH:
		event.loot += BattleLoot.FLAGSHIP_COINS
		stats["flagships_sunk"] = int(stats.get("flagships_sunk", 0)) + 1
	if keeps_turn(event.result):
		streak += 1
		best_streak = maxi(best_streak, streak)
		stats["best_streak"] = best_streak
		event.loot += BattleLoot.streak_bonus(streak)
	else:
		streak = 0
	event.streak = streak
	loot += event.loot


## Czy strzelec strzela dalej (wydanie 2.2): tylko po trafieniu i zatopieniu. Pudło i strzał,
## który zatrzymał pancerz, oddają ruch przeciwnikowi; inaczej pancerz nic by nie kosztował,
## bo w to samo pole można było od razu strzelić drugi raz.
static func keeps_turn(result: BoardModel.ShotResult) -> bool:
	return result == BoardModel.ShotResult.HIT or result == BoardModel.ShotResult.SUNK


## Strzał gracza. Zwraca strzał gracza i ewentualną odpowiedź przeciwnika
## (przeciwnik strzela dalej, dopóki trafia). Pusta lista = ruch niedozwolony.
func player_shoot(cell: Vector2i) -> Array[ShotEvent]:
	var events: Array[ShotEvent] = []
	if _over or not enemy_board.can_target(cell):
		return events
	var result := enemy_board.shoot(cell)
	_count_shot(result != BoardModel.ShotResult.MISS)
	var event := ShotEvent.new(ShotEvent.Shooter.PLAYER, cell, result, enemy_board.ship_at(cell))
	event.mine = enemy_board.mines.has(cell)
	_add_loot(event)
	events.append(event)
	if enemy_board.all_sunk():
		_over = true
		event.ends_game = true
		return events
	if _check_shot_limit(events):
		return events
	if salvo:
		salvo_left -= 1
		if event.mine:
			salvo_left = 0  # mina przerywa salwę
		if salvo_left > 0:
			return events
		_end_player_turn(events)
		if not _over:
			salvo_left = salvo_shots(player_board)
		return events
	if event.mine:
		_skip_player = true
	if not keeps_turn(result) or event.mine:
		_end_player_turn(events)
	return events


## Koniec tury gracza: odpowiada przeciwnik, a miny mogą odebrać komuś kolejkę.
func _end_player_turn(events: Array[ShotEvent]) -> void:
	if _skip_enemy and _skip_player:
		# Obie strony straciły kolejkę: znoszą się i gra toczy się zwyczajnie.
		_skip_enemy = false
		_skip_player = false
	if _skip_enemy:
		_skip_enemy = false  # przeciwnik wszedł wcześniej na minę: gracz strzela dalej
		return
	events.append_array(_enemy_turn())
	while _skip_player and not _over:
		_skip_player = false
		if _skip_enemy:
			_skip_enemy = false
			break
		events.append_array(_enemy_turn())


## Strzał bronią specjalną (tylko Rejs). Każde pole salwy ma jawny wynik, a broń specjalna
## kończy turę nawet po trafieniu. Pusta lista = ruch niedozwolony (brak ładunku, brak celu),
## wtedy ładunek nie jest zużywany.
func player_fire(weapon: String, cell: Vector2i, horizontal: bool = true) -> Array[ShotEvent]:
	if weapon == Weapons.BASIC:
		return player_shoot(cell)
	var events: Array[ShotEvent] = []
	if _over or remote or mode != Mode.REJS or weapon_charges(weapon) <= 0 or Weapons.is_scan(weapon):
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
		_add_loot(event)
		events.append(event)
		cells_fired += 1
		if result != BoardModel.ShotResult.MISS:
			non_miss += 1
			cells_hit += 1
		if result == BoardModel.ShotResult.SUNK and weapon == Weapons.TORPEDO:
			stats["torpedo_sinks"] = int(stats["torpedo_sinks"]) + 1
		if result == BoardModel.ShotResult.SUNK and weapon == Weapons.AIRSTRIKE:
			stats["airstrike_sinks"] = int(stats["airstrike_sinks"]) + 1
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
	if _check_shot_limit(events):
		return events
	events.append_array(_enemy_turn())
	return events


## Rozpoznanie sonarem (wydanie 1.3): zużywa ładunek, nie strzela i nie kończy tury.
## Zwraca liczbę nierozstrzygniętych pól okrętów w obszarze 3×3 albo -1, gdy nie wolno.
func player_scan(cell: Vector2i) -> int:
	if _over or remote or mode != Mode.REJS or weapon_charges(Weapons.SONAR) <= 0:
		return -1
	if not enemy_board.in_bounds(cell) or Weapons.targets(Weapons.SONAR, cell, true, enemy_board).is_empty():
		return -1
	charges[Weapons.SONAR] = weapon_charges(Weapons.SONAR) - 1
	stats["sonar_scans"] = int(stats.get("sonar_scans", 0)) + 1
	return Weapons.sonar_count(cell, enemy_board)


## Podsumowanie zakończonej partii do naliczenia nagród.
func make_summary() -> MatchSummary:
	var summary := MatchSummary.new()
	summary.won = player_won()
	summary.shots = player_shots
	summary.hits = player_hits
	summary.cells_fired = cells_fired
	summary.cells_hit = cells_hit
	summary.sunk = enemy_board.sunk_count()
	summary.loot = loot
	summary.sea = sea
	summary.salvo = salvo
	summary.boss = boss
	summary.reefs = reef_count
	summary.mines = mine_count
	summary.own_lost = player_board.sunk_count()
	summary.difficulty = ai.difficulty
	summary.mode = mode
	summary.stats = stats.duplicate()
	summary.contract_id = contract_id
	summary.commander = loadout.commander if mode == Mode.REJS else ""
	return summary


## Przeciwnik strzela salwą, gdy ma ładunek, nikogo nie dobija i salwa obejmie co najmniej 4 nowe pola.
func _enemy_wants_salvo(target: Vector2i) -> bool:
	if salvo or mode != Mode.REJS or int(enemy_charges.get(Weapons.SALVO, 0)) <= 0:
		return false
	if player_board.has_unfinished_hits():
		return false
	return Weapons.targets(Weapons.SALVO, target, true, player_board).size() >= 4


## Salwa przeciwnika: jak salwa gracza, każde pole ma jawny wynik i salwa kończy turę.
func _enemy_salvo(target: Vector2i) -> Array[ShotEvent]:
	var events: Array[ShotEvent] = []
	enemy_charges[Weapons.SALVO] = int(enemy_charges[Weapons.SALVO]) - 1
	_volley_counter += 1
	for cell in Weapons.targets(Weapons.SALVO, target, true, player_board):
		var result := player_board.shoot(cell)
		ai.report(player_board, cell, result)
		if result == BoardModel.ShotResult.DAMAGED:
			stats["armor_absorbed"] = int(stats["armor_absorbed"]) + 1
		var event := ShotEvent.new(ShotEvent.Shooter.ENEMY, cell, result, player_board.ship_at(cell))
		event.weapon = Weapons.SALVO
		event.volley_id = _volley_counter
		events.append(event)
		if player_board.all_sunk():
			_over = true
			event.ends_game = true
			break
	return events


## Zwykły strzał w jedno pole: jedna akcja i jedno pole.
func _count_shot(hit: bool) -> void:
	player_shots += 1
	cells_fired += 1
	if hit:
		player_hits += 1
		cells_hit += 1


## Celność gracza w procentach pól (salwa na 5 pól z jednym trafieniem to 20%, nie 100%).
func accuracy_percent() -> int:
	return 0 if cells_fired == 0 else roundi(100.0 * cells_hit / cells_fired)


func _enemy_turn() -> Array[ShotEvent]:
	var events: Array[ShotEvent] = []
	var shots := salvo_shots(enemy_board) if salvo else 0
	while true:
		var target := ai.choose_target(player_board)
		if not salvo and _enemy_wants_salvo(target):
			return _enemy_salvo(target)
		var result := player_board.shoot(target)
		ai.report(player_board, target, result)
		if result == BoardModel.ShotResult.DAMAGED:
			stats["armor_absorbed"] = int(stats["armor_absorbed"]) + 1
		var event := ShotEvent.new(ShotEvent.Shooter.ENEMY, target, result, player_board.ship_at(target))
		event.mine = player_board.mines.has(target)
		events.append(event)
		if player_board.all_sunk():
			_over = true
			event.ends_game = true
			break
		if event.mine:
			if not salvo:
				_skip_enemy = true
			break
		if salvo:
			shots -= 1
			if shots <= 0:
				break
		elif not keeps_turn(result):
			break
	return events
