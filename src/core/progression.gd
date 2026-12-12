class_name Progression
extends RefCounted
## Zamyka partię: nalicza nagrodę, aktualizuje statystyki i przyznaje osiągnięcia.


## Stosuje wynik zakończonej partii do profilu. Wywołuj raz na partię.
## today to data w formacie RRRR-MM-DD (podawana z zewnątrz, żeby dało się testować).
static func finish_match(profile: PlayerProfile, summary: MatchSummary, today: String) -> Reward:
	if profile.day != today:
		profile.day = today
		profile.games_today = 0
	var reward := RewardCalculator.compute(summary, profile.games_today)
	profile.games_today += 1
	profile.add_coins(reward.coins)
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
	for key in ["salvo_big_hits", "torpedo_sinks", "armor_absorbed"]:
		profile.add_stat(key, int(summary.stats.get(key, 0)))
	reward.xp = Career.xp_for(summary)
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
