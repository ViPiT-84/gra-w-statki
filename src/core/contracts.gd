class_name Contracts
extends RefCounted
## Kontrakty, czyli kampania (decyzja 015, wydanie 1.4): dziesięć bitew z warunkami,
## odblokowywanych po kolei. Każda daje do trzech gwiazdek: wygrana, celność, szybkość.
## Pierwsza wygrana płaci nagrodę kontraktu, każda nowa gwiazdka dodatkowe monety.

const STAR_COINS := 30

## Pola: difficulty (AiOpponent.Difficulty), rejs (ulepszenia gracza), enemy_armor
## (klasa okrętu -> poziom, nadpisuje pancerz wroga), enemy_salvos, shot_limit (0 = bez limitu),
## accuracy (2. gwiazdka, ułamek), shots (3. gwiazdka: wygrana w najwyżej tylu strzałach).
const CAMPAIGN := [
	{"id": "c01", "name": "Patrol Zatoki", "brief": "Rozpoznanie bojem przy wejściu do zatoki. Przeciwnik jest niedoświadczony.",
		"difficulty": AiOpponent.Difficulty.EASY, "rejs": false, "enemy_armor": {}, "enemy_salvos": 0, "shot_limit": 0,
		"accuracy": 0.3, "shots": 75, "coins": 80, "medals": 0},
	{"id": "c02", "name": "Mgła nad Helem", "brief": "Mało amunicji na pokładzie: masz tylko 80 strzałów.",
		"difficulty": AiOpponent.Difficulty.EASY, "rejs": false, "enemy_armor": {}, "enemy_salvos": 0, "shot_limit": 80,
		"accuracy": 0.33, "shots": 65, "coins": 100, "medals": 0},
	{"id": "c03", "name": "Konwój do Gdyni", "brief": "Eskorta konwoju. Wróg ma opancerzone niszczyciele.",
		"difficulty": AiOpponent.Difficulty.NORMAL, "rejs": true, "enemy_armor": {2: 1}, "enemy_salvos": 0, "shot_limit": 0,
		"accuracy": 0.33, "shots": 70, "coins": 120, "medals": 1},
	{"id": "c04", "name": "Ławica Słupska", "brief": "Wróg strzela salwami krzyżowymi. Rozprosz flotę.",
		"difficulty": AiOpponent.Difficulty.NORMAL, "rejs": true, "enemy_armor": {}, "enemy_salvos": 3, "shot_limit": 0,
		"accuracy": 0.35, "shots": 65, "coins": 130, "medals": 0},
	{"id": "c05", "name": "Bez wsparcia", "brief": "Stocznia zamknięta: grasz bez ulepszeń, a wróg ma pancerz.",
		"difficulty": AiOpponent.Difficulty.NORMAL, "rejs": false, "enemy_armor": {2: 1, 3: 1}, "enemy_salvos": 0, "shot_limit": 0,
		"accuracy": 0.35, "shots": 70, "coins": 150, "medals": 1},
	{"id": "c06", "name": "Ostatnie pociski", "brief": "Magazyny prawie puste: 70 strzałów na całą bitwę.",
		"difficulty": AiOpponent.Difficulty.NORMAL, "rejs": true, "enemy_armor": {2: 1}, "enemy_salvos": 1, "shot_limit": 70,
		"accuracy": 0.38, "shots": 60, "coins": 160, "medals": 0},
	{"id": "c07", "name": "Pancerna eskadra", "brief": "Wszystkie duże okręty wroga mają pełny pancerz.",
		"difficulty": AiOpponent.Difficulty.NORMAL, "rejs": true, "enemy_armor": {2: 1, 3: 2, 4: 2}, "enemy_salvos": 1, "shot_limit": 0,
		"accuracy": 0.38, "shots": 70, "coins": 180, "medals": 1},
	{"id": "c08", "name": "Wilcze stado", "brief": "Doświadczony dowódca wroga. Każdy strzał się liczy.",
		"difficulty": AiOpponent.Difficulty.HARD, "rejs": true, "enemy_armor": {2: 1}, "enemy_salvos": 2, "shot_limit": 0,
		"accuracy": 0.4, "shots": 60, "coins": 220, "medals": 1},
	{"id": "c09", "name": "Sztorm na Głębi Gdańskiej", "brief": "Trudny przeciwnik i tylko 75 strzałów.",
		"difficulty": AiOpponent.Difficulty.HARD, "rejs": true, "enemy_armor": {2: 1, 3: 1}, "enemy_salvos": 2, "shot_limit": 75,
		"accuracy": 0.42, "shots": 60, "coins": 260, "medals": 2},
	{"id": "c10", "name": "Bitwa o Bałtyk", "brief": "Cała flota wroga w pełnym pancerzu, z salwami. Bitwa rozstrzygająca.",
		"difficulty": AiOpponent.Difficulty.HARD, "rejs": true, "enemy_armor": {2: 1, 3: 2, 4: 2}, "enemy_salvos": 3, "shot_limit": 0,
		"accuracy": 0.42, "shots": 65, "coins": 400, "medals": 3},
]


static func find(id: String) -> Dictionary:
	for c in CAMPAIGN:
		if c["id"] == id:
			return c
	return {}


static func index_of(id: String) -> int:
	for i in CAMPAIGN.size():
		if CAMPAIGN[i]["id"] == id:
			return i
	return -1


## Gwiazdki za partię: 0 = porażka, 1 = wygrana, +1 celność, +1 szybkość.
static func stars_for(contract: Dictionary, summary: MatchSummary) -> int:
	if contract.is_empty() or not summary.won:
		return 0
	var stars := 1
	if summary.accuracy() >= float(contract["accuracy"]):
		stars += 1
	if summary.shots <= int(contract["shots"]):
		stars += 1
	return stars


## Kontrakt jest dostępny, gdy poprzedni ma co najmniej jedną gwiazdkę.
static func is_unlocked(id: String, best: Dictionary) -> bool:
	var i := index_of(id)
	if i <= 0:
		return i == 0
	return int(best.get(CAMPAIGN[i - 1]["id"], 0)) > 0


static func total_stars(best: Dictionary) -> int:
	var total := 0
	for c in CAMPAIGN:
		total += int(best.get(c["id"], 0))
	return total


## Opis warunków do karty kontraktu.
static func conditions(contract: Dictionary) -> String:
	var parts: Array[String] = []
	parts.append("Poziom: " + ["łatwy", "normalny", "trudny"][int(contract["difficulty"])])
	parts.append("Twoje ulepszenia: " + ("tak" if contract["rejs"] else "nie"))
	if int(contract["shot_limit"]) > 0:
		parts.append("Limit: %d strzałów" % int(contract["shot_limit"]))
	if not (contract["enemy_armor"] as Dictionary).is_empty():
		parts.append("Wróg w pancerzu")
	if int(contract["enemy_salvos"]) > 0:
		parts.append("Salwy wroga: %d" % int(contract["enemy_salvos"]))
	return "  ·  ".join(parts)


static func star_goals(contract: Dictionary) -> String:
	return "★ wygrana   ★ celność %d%%   ★ najwyżej %d strzałów" % [roundi(float(contract["accuracy"]) * 100), int(contract["shots"])]
