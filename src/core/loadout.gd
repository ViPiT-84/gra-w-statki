class_name Loadout
extends RefCounted
## Wyposażenie floty na jedną bitwę, wyliczone z profilu gracza (tylko tryb Rejs).

var armor: Dictionary = {}  # długość okrętu (int) -> poziom pancerza (int)
var charges: Dictionary = {}  # id broni (String) -> ładunki na bitwę (int)
var commander := ""  # dowódca (wydanie 1.5), pusty = brak


static func classic() -> Loadout:
	return Loadout.new()
