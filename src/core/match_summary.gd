class_name MatchSummary
extends RefCounted
## Wynik zakończonej partii, z którego liczone są nagrody i osiągnięcia.

var won := false
var shots := 0  # akcje strzału gracza (salwa lub torpeda to jedna akcja)
var hits := 0  # akcje z co najmniej jednym trafieniem
var cells_fired := 0  # ostrzelane pola (salwa to do 5 pól)
var cells_hit := 0  # trafione pola
var sunk := 0  # okręty wroga zatopione przez gracza
var own_lost := 0  # okręty gracza zatopione przez wroga
var difficulty := AiOpponent.Difficulty.NORMAL
var mode := 0  # GameSession.Mode
var stats: Dictionary = {}  # liczniki z partii: salvo_big_hits, torpedo_sinks, armor_absorbed


## Celność liczona po polach, żeby salwa nie zawyżała wyniku. Starsze podsumowania
## (bez liczby pól) liczą po akcjach.
func accuracy() -> float:
	if cells_fired > 0:
		return float(cells_hit) / float(cells_fired)
	return 0.0 if shots == 0 else float(hits) / float(shots)
var contract_id := ""  # kontrakt kampanii (wydanie 1.4), pusty poza kampanią
var commander := ""  # dowódca w tej bitwie (wydanie 1.5)
var loot := -1  # łup z bitwy (wydanie 2.3), -1 = nieznany, liczony z trafień
var sea := "baltyk"  # akwen (wydanie 2.6)
var salvo := false  # własna bitwa (wydanie 2.7): salwa, rafy, miny
var reefs := 0
var mines := 0
var boss := false  # bitwa z okrętem flagowym (wydanie 2.8)
