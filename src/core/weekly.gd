class_name Weekly
extends RefCounted
## Wyzwania tygodnia (wydanie 2.7, decyzja 020): trzy zadania na tydzień (od poniedziałku),
## losowane z ziarna tygodnia, z nagrodą w monetach i medalu. Część wyzwań prowadzi do
## własnej bitwy i nowych akwenów, żeby gracz poznał nowe zasady.

const PER_WEEK := 3

## measure: co liczyć z partii. "max" = liczy się najlepszy wynik, nie suma.
const CATALOG := [
	{"id": "w_wins", "desc": "Wygraj %d bitew.", "measure": "wins", "target": 8, "coins": 150, "medals": 1},
	{"id": "w_sunk", "desc": "Zatop łącznie %d okrętów.", "measure": "sunk", "target": 60, "coins": 150, "medals": 1},
	{"id": "w_salvo", "desc": "Wygraj %d bitwy z zasadą salwy.", "measure": "salvo_wins", "target": 2, "coins": 180, "medals": 1},
	{"id": "w_reefs", "desc": "Wygraj %d bitwy na wodach z rafami.", "measure": "reef_wins", "target": 2, "coins": 180, "medals": 1},
	{"id": "w_mines", "desc": "Rozegraj %d bitwy z minami.", "measure": "mine_games", "target": 3, "coins": 150, "medals": 1},
	{"id": "w_big", "desc": "Wygraj %d bitwy na Morzu Północnym lub Atlantyku.", "measure": "big_sea_wins", "target": 2, "coins": 200, "medals": 1, "rank": 3},
	{"id": "w_streak", "desc": "Traf %d razy z rzędu w jednej bitwie.", "measure": "best_streak", "target": 7, "coins": 150, "medals": 1, "max": true},
	{"id": "w_hard", "desc": "Wygraj %d bitwy na poziomie trudnym.", "measure": "hard_wins", "target": 2, "coins": 200, "medals": 1},
]


static func find(id: String) -> Dictionary:
	for w in CATALOG:
		if w["id"] == id:
			return w
	return {}


static func describe(w: Dictionary) -> String:
	return str(w["desc"]) % int(w["target"])


## Klucz tygodnia: data poniedziałku (RRRR-MM-DD).
static func week_of(day: String) -> String:
	# Nieprawidłowa data (np. zepsuty zapis) to osobny „tydzień” zamiast błędu silnika.
	if not RegEx.create_from_string("^\\d{4}-\\d{2}-\\d{2}$").search(day):
		return day
	var t := Time.get_unix_time_from_datetime_string(day + "T12:00:00")
	var weekday := int(Time.get_datetime_dict_from_unix_time(t)["weekday"])  # 0 = niedziela
	var back := (weekday + 6) % 7
	return Time.get_date_string_from_unix_time(t - back * 86400)


## Wyzwania tygodnia (id). Wyzwania wymagające stopnia nie trafiają do zablokowanych graczy.
static func for_week(week: String, rank: int) -> Array[String]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("tydzien-" + week)
	var pool: Array = []
	for w in CATALOG:
		if rank >= int(w.get("rank", 0)):
			pool.append(w)
	var out: Array[String] = []
	while out.size() < PER_WEEK and not pool.is_empty():
		var i := rng.randi_range(0, pool.size() - 1)
		out.append(str(pool[i]["id"]))
		pool.remove_at(i)
	return out


static func amount(measure: String, s: MatchSummary) -> int:
	match measure:
		"wins":
			return 1 if s.won else 0
		"sunk":
			return s.sunk
		"salvo_wins":
			return 1 if s.won and s.salvo else 0
		"reef_wins":
			return 1 if s.won and s.reefs > 0 else 0
		"mine_games":
			return 1 if s.mines > 0 else 0
		"big_sea_wins":
			return 1 if s.won and s.sea != Seas.BALTIC else 0
		"best_streak":
			return int(s.stats.get("best_streak", 0))
		"hard_wins":
			return 1 if s.won and s.difficulty == AiOpponent.Difficulty.HARD else 0
	return 0


## Dolicza partię do wyzwań tygodnia. Zwraca id wyzwań ukończonych tą partią.
static func apply(profile: PlayerProfile, s: MatchSummary, today: String) -> Array[String]:
	var week := week_of(today)
	if profile.weekly_key != week:
		profile.weekly_key = week
		profile.weekly_ids = for_week(week, profile.rank())
		profile.weekly_progress = {}
		profile.weekly_claimed = {}
	var done: Array[String] = []
	for id in profile.weekly_ids:
		if profile.weekly_claimed.has(id):
			continue
		var w := find(id)
		var add := amount(str(w["measure"]), s)
		var before := int(profile.weekly_progress.get(id, 0))
		var value := maxi(before, add) if w.get("max", false) else before + add
		profile.weekly_progress[id] = mini(value, int(w["target"]))
		if value >= int(w["target"]):
			profile.weekly_claimed[id] = true
			profile.add_coins(int(w["coins"]))
			profile.add_medals(int(w["medals"]))
			done.append(id)
	return done
