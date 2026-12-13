class_name DailyReward
extends RefCounted
## Port co dzień (wydanie 2.5, decyzja 020): nagroda za odwiedziny raz dziennie.
## Seria kolejnych dni rośnie do 7, a siódmy dzień to skrzynia. Przerwa nie odbiera
## niczego, tylko zaczyna serię od nowa.

const CYCLE := [
	{"coins": 30},
	{"coins": 40},
	{"coins": 50},
	{"coins": 60},
	{"coins": 80},
	{"coins": 100},
	{"coins": 150, "medals": 1, "chest": true},
]
## Losowy dodatek w skrzyni (stały dla danego dnia, więc nie da się go „przelosować”).
const CHEST_EXTRA_MAX := 100


## Liczba dni między datami RRRR-MM-DD (b później niż a daje wynik dodatni).
static func days_between(a: String, b: String) -> int:
	if a == "" or b == "":
		return 9999
	var ta := Time.get_unix_time_from_datetime_string(a + "T12:00:00")
	var tb := Time.get_unix_time_from_datetime_string(b + "T12:00:00")
	return roundi((tb - ta) / 86400.0)


static func can_claim(profile: PlayerProfile, today: String) -> bool:
	return profile.daily_day != today


## Który dzień serii przypada dziś (1..7): kolejny po wczorajszym albo znów pierwszy.
static func streak_today(profile: PlayerProfile, today: String) -> int:
	if not can_claim(profile, today):
		return profile.daily_streak
	if days_between(profile.daily_day, today) == 1:
		return profile.daily_streak % CYCLE.size() + 1
	return 1


## Nagroda dla dnia serii (1..7). Skrzynia dostaje losowy dodatek zależny od daty.
static func reward_for(streak: int, today: String) -> Dictionary:
	var r: Dictionary = CYCLE[clampi(streak, 1, CYCLE.size()) - 1].duplicate()
	r["day"] = streak
	if r.get("chest", false):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("skrzynia" + today)
		r["extra"] = rng.randi_range(0, CHEST_EXTRA_MAX / 10) * 10
	return r


## Odbiera nagrodę dnia. Pusty słownik, gdy dziś już odebrana.
static func claim(profile: PlayerProfile, today: String) -> Dictionary:
	if not can_claim(profile, today):
		return {}
	var streak := streak_today(profile, today)
	var r := reward_for(streak, today)
	profile.daily_day = today
	profile.daily_streak = streak
	profile.add_coins(int(r.get("coins", 0)) + int(r.get("extra", 0)))
	profile.add_medals(int(r.get("medals", 0)))
	profile.add_stat("daily_claims")
	return r
