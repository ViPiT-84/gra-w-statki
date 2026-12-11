class_name MatchSummary
extends RefCounted
## Wynik zakończonej partii, z którego liczone są nagrody i osiągnięcia.

var won := false
var shots := 0  # akcje strzału gracza (salwa lub torpeda to jedna akcja)
var hits := 0
var sunk := 0  # okręty wroga zatopione przez gracza
var own_lost := 0  # okręty gracza zatopione przez wroga
var difficulty := AiOpponent.Difficulty.NORMAL
var mode := 0  # GameSession.Mode
var stats: Dictionary = {}  # liczniki z partii: salvo_big_hits, torpedo_sinks, armor_absorbed


func accuracy() -> float:
	return 0.0 if shots == 0 else float(hits) / float(shots)
