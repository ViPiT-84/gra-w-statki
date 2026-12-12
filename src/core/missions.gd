class_name Missions
extends RefCounted
## Misje dzienne (decyzja 015, wydanie 1.2): trzy zadania na dzień, losowane z ziarna daty,
## więc każdy gracz ma tego dnia te same misje, a zmiana zegara nie daje nowych w tym samym dniu.
## Postęp liczy się z podsumowań partii (MatchSummary), nagroda wpada od razu po wykonaniu.

const PER_DAY := 3
const ALL_DONE_MEDALS := 1  # premia za komplet misji dnia

## measure: co liczyć z partii. Opis ma jedno %d (cel).
const CATALOG := [
	{"id": "play", "desc": "Rozegraj %d partie.", "measure": "games", "target": 3, "coins": 40, "xp": 40},
	{"id": "win", "desc": "Wygraj %d partie.", "measure": "wins", "target": 2, "coins": 60, "xp": 60},
	{"id": "sunk", "desc": "Zatop łącznie %d okrętów.", "measure": "sunk", "target": 15, "coins": 50, "xp": 50},
	{"id": "hits", "desc": "Traf łącznie %d pól.", "measure": "cells_hit", "target": 35, "coins": 50, "xp": 50},
	{"id": "sharp", "desc": "Wygraj %d raz z celnością co najmniej 40%%.", "measure": "sharp_wins", "target": 1, "coins": 60, "xp": 60},
	{"id": "fast", "desc": "Wygraj %d raz w najwyżej 60 strzałach.", "measure": "fast_wins", "target": 1, "coins": 70, "xp": 70},
	{"id": "tough", "desc": "Wygraj %d raz na poziomie normalnym lub trudnym.", "measure": "tough_wins", "target": 1, "coins": 60, "xp": 60},
	{"id": "rejs", "desc": "Wygraj %d raz w Rejsie.", "measure": "rejs_wins", "target": 1, "coins": 60, "xp": 60},
	{"id": "intact", "desc": "Wygraj %d raz, tracąc najwyżej 3 okręty.", "measure": "intact_wins", "target": 1, "coins": 80, "xp": 70},
]


static func find(id: String) -> Dictionary:
	for m in CATALOG:
		if m["id"] == id:
			return m
	return {}


static func describe(m: Dictionary) -> String:
	return str(m["desc"]) % int(m["target"])


## Misje danego dnia (id). Ta sama data daje zawsze te same misje.
static func for_day(day: String) -> Array[String]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("misje-" + day)
	var pool: Array = CATALOG.duplicate()
	var out: Array[String] = []
	while out.size() < PER_DAY and not pool.is_empty():
		var i := rng.randi_range(0, pool.size() - 1)
		out.append(str(pool[i]["id"]))
		pool.remove_at(i)
	return out


## Ile dana partia dodaje do miary misji.
static func amount(measure: String, s: MatchSummary) -> int:
	match measure:
		"games":
			return 1
		"wins":
			return 1 if s.won else 0
		"sunk":
			return s.sunk
		"cells_hit":
			return s.cells_hit
		"sharp_wins":
			return 1 if s.won and s.accuracy() >= 0.4 else 0
		"fast_wins":
			return 1 if s.won and s.shots <= 60 else 0
		"tough_wins":
			return 1 if s.won and s.difficulty != AiOpponent.Difficulty.EASY else 0
		"rejs_wins":
			return 1 if s.won and s.mode == GameSession.Mode.REJS else 0
		"intact_wins":
			return 1 if s.won and s.own_lost <= 3 else 0
	return 0
