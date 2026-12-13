class_name Progression
extends RefCounted
## Zamyka partię: nalicza nagrodę, aktualizuje statystyki i przyznaje osiągnięcia.


## Pierwsza wygrana z okrętem flagowym w danym dniu (wydanie 2.8).
const FLAGSHIP_WIN_COINS := 120
const FLAGSHIP_WIN_MEDALS := 1


## Stosuje wynik zakończonej partii do profilu. Wywołuj raz na partię.
## today to data w formacie RRRR-MM-DD (podawana z zewnątrz, żeby dało się testować).
static func finish_match(profile: PlayerProfile, summary: MatchSummary, today: String) -> Reward:
	if profile.day != today:
		profile.day = today
		profile.games_today = 0
	var reward := RewardCalculator.compute(summary, profile.games_today)
	profile.games_today += 1
	profile.add_coins(reward.coins)
	reward.commander_coins = roundi(reward.coins * Commanders.coin_bonus(summary.commander))
	profile.add_coins(reward.commander_coins)
	if summary.won and profile.last_win_day != today:
		profile.last_win_day = today
		reward.first_win_bonus = RewardCalculator.FIRST_WIN_BONUS
		profile.add_coins(reward.first_win_bonus)
	profile.add_stat("games")
	profile.add_stat("sunk", summary.sunk)
	if summary.won:
		profile.add_stat("wins")
		if summary.difficulty == AiOpponent.Difficulty.HARD:
			profile.add_stat("hard_wins")
		if summary.shots <= 50:
			profile.add_stat("quick_wins")
		if summary.accuracy() >= 0.5:
			profile.add_stat("sniper_wins")
		if summary.own_lost >= 8:
			profile.add_stat("comebacks")
	if summary.boss and summary.won and profile.flagship_day != today:
		profile.flagship_day = today
		reward.flagship_coins = FLAGSHIP_WIN_COINS
		reward.flagship_medals = FLAGSHIP_WIN_MEDALS
		profile.add_coins(reward.flagship_coins)
		profile.add_medals(reward.flagship_medals)
	for key in ["salvo_big_hits", "torpedo_sinks", "armor_absorbed", "airstrike_sinks", "sonar_scans", "flagships_sunk"]:
		profile.add_stat(key, int(summary.stats.get(key, 0)))
	# Najdłuższa seria trafień (wydanie 2.4) to rekord, nie suma.
	var streak := int(summary.stats.get("best_streak", 0))
	if streak > profile.stat("best_streak"):
		profile.add_stat("best_streak", streak - profile.stat("best_streak"))
	reward.xp = Career.xp_for(summary)
	_apply_missions(profile, summary, today, reward)
	_apply_contract(profile, summary, reward)
	var wc := profile.coins
	var wm := profile.medals
	reward.weekly_done = Weekly.apply(profile, summary, today)
	reward.weekly_coins = profile.coins - wc
	reward.weekly_medals = profile.medals - wm
	var coins_before := profile.coins
	var medals_before := profile.medals
	reward.promotions = profile.add_xp(reward.xp)
	reward.promotion_coins = profile.coins - coins_before
	reward.promotion_medals = profile.medals - medals_before
	coins_before = profile.coins
	medals_before = profile.medals
	reward.achievements = award(profile)
	reward.achievement_coins = profile.coins - coins_before
	reward.medals = profile.medals - medals_before
	return reward


## Przyznaje osiągnięcia, których warunek jest już spełniony. Zwraca ich id.
static func award(profile: PlayerProfile) -> Array[String]:
	var unlocked: Array[String] = []
	for a in Achievements.CATALOG:
		var id: String = a["id"]
		if profile.achievements.has(id):
			continue
		if profile.stat(a["stat"]) >= int(a["target"]):
			profile.achievements[id] = true
			profile.add_coins(int(a["coins"]))
			profile.add_medals(int(a["medals"]))
			unlocked.append(id)
	return unlocked


## Misje dnia (wydanie 1.2): dolicza postęp z partii i wypłaca monety za wykonane misje.
## XP z misji dodaje się do XP partii (awans liczy się raz, z sumy).
static func _apply_missions(profile: PlayerProfile, summary: MatchSummary, today: String, reward: Reward) -> void:
	profile.refresh_missions(today)
	var today_ids := profile.missions_today()
	for id in today_ids:
		if profile.mission_done(id):
			continue
		var m := Missions.find(id)
		var value := profile.mission_value(id) + Missions.amount(str(m["measure"]), summary)
		profile.mission_progress[id] = mini(value, int(m["target"]))
		if value >= int(m["target"]):
			profile.missions_claimed[id] = true
			reward.missions_done.append(id)
			reward.mission_coins += int(m["coins"])
			reward.xp += int(m["xp"])
	profile.add_coins(reward.mission_coins)
	if not reward.missions_done.is_empty() and profile.missions_claimed.size() >= today_ids.size():
		reward.mission_medals = Missions.ALL_DONE_MEDALS
		profile.add_medals(reward.mission_medals)


## Kontrakt (wydanie 1.4): rekord gwiazdek, nagroda za pierwszą wygraną i monety za nowe gwiazdki.
static func _apply_contract(profile: PlayerProfile, summary: MatchSummary, reward: Reward) -> void:
	var contract := Contracts.find(summary.contract_id)
	if contract.is_empty():
		return
	var id := summary.contract_id
	var before := int(profile.contract_stars.get(id, 0))
	reward.contract_stars = Contracts.stars_for(contract, summary)
	if reward.contract_stars <= before:
		return
	reward.contract_new_stars = reward.contract_stars - before
	profile.contract_stars[id] = reward.contract_stars
	reward.contract_coins = Contracts.STAR_COINS * reward.contract_new_stars
	if before == 0:
		reward.contract_coins += int(contract["coins"])
		reward.contract_medals = int(contract["medals"])
	profile.add_coins(reward.contract_coins)
	profile.add_medals(reward.contract_medals)
	profile.add_stat("contract_stars", reward.contract_new_stars)
