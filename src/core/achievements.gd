class_name Achievements
extends RefCounted
## Katalog osiągnięć (decyzja 010). Każde to „statystyka ≥ próg”, więc pasek postępu jest
## zawsze dostępny, a sprawdzanie jest jedną pętlą. Ukryte pokazują opis dopiero po zdobyciu.

const CATALOG := [
	{"id": "wins_1", "name": "Pierwsze zwycięstwo", "desc": "Wygraj partię.", "stat": "wins", "target": 1, "coins": 50, "medals": 1, "hidden": false},
	{"id": "wins_10", "name": "Wilk morski", "desc": "Wygraj 10 partii.", "stat": "wins", "target": 10, "coins": 150, "medals": 1, "hidden": false},
	{"id": "wins_50", "name": "Admirał floty", "desc": "Wygraj 50 partii.", "stat": "wins", "target": 50, "coins": 500, "medals": 3, "hidden": false},
	{"id": "games_5", "name": "Rekrut", "desc": "Rozegraj 5 partii.", "stat": "games", "target": 5, "coins": 50, "medals": 0, "hidden": false},
	{"id": "sunk_10", "name": "Zatapiacz", "desc": "Zatop łącznie 10 okrętów.", "stat": "sunk", "target": 10, "coins": 50, "medals": 0, "hidden": false},
	{"id": "sunk_100", "name": "Postrach mórz", "desc": "Zatop łącznie 100 okrętów.", "stat": "sunk", "target": 100, "coins": 300, "medals": 1, "hidden": false},
	{"id": "hard_win", "name": "Na trudnym szlaku", "desc": "Wygraj na poziomie trudnym.", "stat": "hard_wins", "target": 1, "coins": 200, "medals": 2, "hidden": false},
	{"id": "sniper", "name": "Snajper", "desc": "Wygraj z celnością co najmniej 50%.", "stat": "sniper_wins", "target": 1, "coins": 100, "medals": 1, "hidden": false},
	{"id": "quick_win", "name": "Błyskawiczna wojna", "desc": "Wygraj w co najwyżej 50 strzałach.", "stat": "quick_wins", "target": 1, "coins": 150, "medals": 1, "hidden": false},
	{"id": "first_upgrade", "name": "Stocznia", "desc": "Kup pierwsze ulepszenie.", "stat": "upgrades_bought", "target": 1, "coins": 30, "medals": 0, "hidden": false},
	{"id": "tough_nut", "name": "Twardy orzech", "desc": "Pancerz wytrzymał 25 trafień.", "stat": "armor_absorbed", "target": 25, "coins": 100, "medals": 0, "hidden": false},
	{"id": "carpet", "name": "Dywanowy nalot", "desc": "Trafij salwą krzyżową co najmniej 3 pola naraz.", "stat": "salvo_big_hits", "target": 1, "coins": 100, "medals": 1, "hidden": true},
	{"id": "torpedo_sink", "name": "Zatopiony torpedą", "desc": "Zatop okręt torpedą.", "stat": "torpedo_sinks", "target": 1, "coins": 100, "medals": 0, "hidden": true},
	{"id": "sonar_10", "name": "Słuchacz głębin", "desc": "Użyj sonaru 10 razy.", "stat": "sonar_scans", "target": 10, "coins": 100, "medals": 1, "hidden": false},
	{"id": "airstrike_sink", "name": "Eskadra", "desc": "Zatop okręt nalotem.", "stat": "airstrike_sinks", "target": 1, "coins": 100, "medals": 0, "hidden": true},
	{"id": "campaign_10", "name": "Kampania bałtycka", "desc": "Zdobądź 10 gwiazdek w kontraktach.", "stat": "contract_stars", "target": 10, "coins": 150, "medals": 1, "hidden": false},
	{"id": "campaign_30", "name": "Pan Bałtyku", "desc": "Zdobądź wszystkie 30 gwiazdek w kontraktach.", "stat": "contract_stars", "target": 30, "coins": 500, "medals": 3, "hidden": false},
	{"id": "skin_1", "name": "Świeża farba", "desc": "Kup pierwsze malowanie floty.", "stat": "skins_bought", "target": 1, "coins": 50, "medals": 0, "hidden": false},
	{"id": "streak_6", "name": "Na fali", "desc": "Traf 6 razy z rzędu w jednej bitwie.", "stat": "best_streak", "target": 6, "coins": 100, "medals": 1, "hidden": false},
	{"id": "streak_10", "name": "Burza ogniowa", "desc": "Traf 10 razy z rzędu w jednej bitwie.", "stat": "best_streak", "target": 10, "coins": 250, "medals": 2, "hidden": false},
	{"id": "port_7", "name": "Stały bywalec", "desc": "Odbierz nagrodę dnia 7 razy.", "stat": "daily_claims", "target": 7, "coins": 100, "medals": 1, "hidden": false},
	{"id": "puzzle_5", "name": "Szyfrant", "desc": "Rozwiąż 5 zagadek floty.", "stat": "puzzles_solved", "target": 5, "coins": 150, "medals": 1, "hidden": false},
	{"id": "flagship_1", "name": "Pogromca flagowców", "desc": "Zatop okręt flagowy.", "stat": "flagships_sunk", "target": 1, "coins": 150, "medals": 1, "hidden": false},
	{"id": "flagship_10", "name": "Postrach admiralicji", "desc": "Zatop 10 okrętów flagowych.", "stat": "flagships_sunk", "target": 10, "coins": 400, "medals": 3, "hidden": false},
	{"id": "comeback", "name": "Cudem", "desc": "Wygraj, tracąc co najmniej 8 własnych okrętów.", "stat": "comebacks", "target": 1, "coins": 150, "medals": 1, "hidden": true},
]


static func find(id: String) -> Dictionary:
	for a in CATALOG:
		if a["id"] == id:
			return a
	return {}


static func total_medals() -> int:
	var total := 0
	for a in CATALOG:
		total += int(a["medals"])
	return total


## Postęp osiągnięcia od 0 do 1 (wydanie 3.0, karta kapitana).
static func progress(a: Dictionary, profile: PlayerProfile) -> float:
	if profile.achievements.has(a["id"]):
		return 1.0
	return clampf(float(profile.stat(a["stat"])) / maxf(1.0, float(a["target"])), 0.0, 1.0)


## Ile osiągnięć gracz już zdobył.
static func earned(profile: PlayerProfile) -> int:
	var n := 0
	for a in CATALOG:
		if profile.achievements.has(a["id"]):
			n += 1
	return n


## Najbliższe cele: niezdobyte, jawne osiągnięcia z największym postępem (remis: kolejność katalogu).
static func closest(profile: PlayerProfile, count: int = 3) -> Array:
	var open: Array = []
	for i in CATALOG.size():
		var a: Dictionary = CATALOG[i]
		if profile.achievements.has(a["id"]) or bool(a["hidden"]):
			continue
		open.append({"a": a, "p": progress(a, profile), "i": i})
	open.sort_custom(func(x, y): return x["p"] > y["p"] or (x["p"] == y["p"] and x["i"] < y["i"]))
	var out: Array = []
	for e in open.slice(0, count):
		out.append(e["a"])
	return out
