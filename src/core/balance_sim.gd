class_name BalanceSim
extends RefCounted
## Symulacja balansu Rejsu (decyzja 011). Gracza zastępuje bot, który celuje jak komputer
## o podanym poziomie i używa broni specjalnych, gdy nikogo nie dobija. Czysta logika:
## wynik zależy tylko od ziarna, więc te same liczby wychodzą lokalnie i w CI.

const MAX_ACTIONS := 400


## Pełne ulepszenia z Stoczni (wszystkie poziomy pancerza i ładunków).
static func full_loadout() -> Loadout:
	var loadout := Loadout.new()
	for length in Upgrades.ARMOR_MAX:
		loadout.armor[length] = int(Upgrades.ARMOR_MAX[length])
	for weapon in Weapons.SPECIAL:
		loadout.charges[weapon] = Upgrades.charge_max(weapon)
	return loadout


## Jedna partia bota z komputerem. loadout == null oznacza grę klasyczną.
static func play(seed_value: int, enemy: AiOpponent.Difficulty, skill: AiOpponent.Difficulty, loadout: Loadout) -> MatchSummary:
	var session := GameSession.new(seed_value, enemy)
	if loadout != null:
		session.start_rejs(loadout)
	session.randomize_player_fleet()
	session.apply_player_armor()
	var bot := AiOpponent.new(seed_value + 7919, skill)
	var actions := 0
	while not session.is_over() and actions < MAX_ACTIONS:
		actions += 1
		var target := bot.choose_target(session.enemy_board)
		var weapon := _pick_weapon(session, target)
		var events := session.player_fire(weapon, target, true)
		if events.is_empty() and weapon != Weapons.BASIC:
			events = session.player_shoot(target)
		if events.is_empty():
			break
		for event in events:
			if event.shooter == ShotEvent.Shooter.PLAYER:
				bot.report(session.enemy_board, event.cell, event.result)
	return session.make_summary()


## Broń specjalna tylko wtedy, gdy bot nie dobija trafionego okrętu (wtedy liczy się precyzja),
## a broń obejmuje dość nieznanych pól.
static func _pick_weapon(session: GameSession, target: Vector2i) -> String:
	if session.mode != GameSession.Mode.REJS or session.enemy_board.has_unfinished_hits():
		return Weapons.BASIC
	if session.weapon_charges(Weapons.SALVO) > 0 and Weapons.targets(Weapons.SALVO, target, true, session.enemy_board).size() >= 4:
		return Weapons.SALVO
	if session.weapon_charges(Weapons.TORPEDO) > 0 and Weapons.targets(Weapons.TORPEDO, target, true, session.enemy_board).size() >= 3:
		return Weapons.TORPEDO
	if session.weapon_charges(Weapons.AIRSTRIKE) > 0 and Weapons.targets(Weapons.AIRSTRIKE, target, true, session.enemy_board).size() >= 4:
		return Weapons.AIRSTRIKE
	return Weapons.BASIC


## Odsetek wygranych bota w games partiach (ziarna first_seed, first_seed + 1, ...).
static func win_rate(games: int, first_seed: int, enemy: AiOpponent.Difficulty, skill: AiOpponent.Difficulty, loadout: Loadout) -> float:
	var wins := 0
	for i in games:
		if play(first_seed + i, enemy, skill, loadout).won:
			wins += 1
	return 0.0 if games == 0 else float(wins) / float(games)


## Ekonomia: profil od zera, po każdej partii bot kupuje w Stoczni najtańsze dostępne ulepszenie.
## Zwraca numer partii z pierwszym zakupem, partię z kompletem ulepszeń (-1 = nie zdążył)
## i średnią liczbę monet za partię (bez osiągnięć).
const SIM_START := 1767614400  # 2026-01-05 12:00 UTC

static func economy(games: int, first_seed: int, enemy: AiOpponent.Difficulty, skill: AiOpponent.Difficulty, games_per_day: int) -> Dictionary:
	var profile := PlayerProfile.new()
	var first_upgrade := -1
	var complete := -1
	var match_coins := 0
	for i in games:
		var summary := play(first_seed + i, enemy, skill, profile.make_loadout())
		# Prawdziwe daty od poniedziałku 5 stycznia 2026, żeby liczyły się też wyzwania tygodnia.
		var day := Time.get_date_string_from_unix_time(SIM_START + 86400 * (i / maxi(1, games_per_day)))
		var reward := Progression.finish_match(profile, summary, day)
		match_coins += reward.coins + reward.first_win_bonus
		var bought := buy_cheapest(profile)
		if bought > 0 and first_upgrade < 0:
			first_upgrade = i + 1
		if is_complete(profile):
			complete = i + 1
			break
	var played := complete if complete > 0 else games
	return {"first_upgrade": first_upgrade, "complete": complete, "coins_per_game": float(match_coins) / float(maxi(1, played))}


## Kupuje najtańsze dostępne ulepszenia, dopóki starcza monet. Zwraca liczbę zakupów.
static func buy_cheapest(profile: PlayerProfile) -> int:
	var bought := 0
	while true:
		var best := {}
		for length in Upgrades.ARMOR_MAX:
			var cost := Upgrades.armor_cost(length, profile.armor_level(length) + 1)
			if cost > 0 and cost <= profile.coins and (best.is_empty() or cost < int(best["cost"])):
				best = {"cost": cost, "kind": "armor", "id": length}
		for weapon in Weapons.SPECIAL:
			if not profile.is_unlocked(weapon):
				var unlock := Upgrades.unlock_coins(weapon)
				if unlock <= profile.coins and Upgrades.unlock_medals(weapon) <= profile.medals and profile.rank() >= Upgrades.unlock_rank(weapon) and (best.is_empty() or unlock < int(best["cost"])):
					best = {"cost": unlock, "kind": "unlock", "id": weapon}
			else:
				var charge := Upgrades.charge_cost(weapon, profile.weapon_charges(weapon) + 1)
				if charge > 0 and charge <= profile.coins and (best.is_empty() or charge < int(best["cost"])):
					best = {"cost": charge, "kind": "charge", "id": weapon}
		if best.is_empty():
			return bought
		var ok := false
		match best["kind"]:
			"armor":
				ok = profile.buy_armor(int(best["id"]))
			"unlock":
				ok = profile.buy_weapon_unlock(str(best["id"]))
			"charge":
				ok = profile.buy_weapon_charge(str(best["id"]))
		if not ok:
			return bought
		bought += 1
	return bought


static func is_complete(profile: PlayerProfile) -> bool:
	for length in Upgrades.ARMOR_MAX:
		if profile.armor_level(length) < int(Upgrades.ARMOR_MAX[length]):
			return false
	for weapon in Weapons.SPECIAL:
		if profile.weapon_charges(weapon) < Upgrades.charge_max(weapon):
			return false
	return true
