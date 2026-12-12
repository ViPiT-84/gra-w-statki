class_name Commanders
extends RefCounted
## Dowódcy (decyzja 015, wydanie 1.5): wybierany oficer z jedną umiejętnością bierną.
## Działa w Rejsie i w kontraktach z ulepszeniami, nigdy w grze klasycznej ani sieciowej.
## Dowódców odblokowuje stopień kariery, nie monety, więc to nagroda za grę, nie zakup.

const QUARTERMASTER := "kwatermistrz"
const GUNNER := "artylerzysta"
const SONARMAN := "hydroakustyk"
const AVIATOR := "lotnik"
const TACTICIAN := "taktyk"
const DEFAULT := QUARTERMASTER
const COIN_BONUS := 0.2  # kwatermistrz: +20% monet za samą partię

const CATALOG := [
	{"id": QUARTERMASTER, "name": "Bsm. Jan Wójcik", "role": "Kwatermistrz", "perk": "+20% monet za każdą bitwę Rejsu.", "rank": 0, "color": Color("#f2b541")},
	{"id": GUNNER, "name": "Kmdr ppor. Adam Nowak", "role": "Artylerzysta", "perk": "+1 salwa krzyżowa na bitwę (także bez zakupu w Stoczni).", "rank": 2, "color": Color("#ff6a13")},
	{"id": SONARMAN, "name": "Kpt. Ewa Wiśniewska", "role": "Hydroakustyk", "perk": "+2 użycia sonaru na bitwę.", "rank": 3, "color": Color("#56b4e9")},
	{"id": AVIATOR, "name": "Kpt. Marta Kamińska", "role": "Lotnik morski", "perk": "+1 nalot na bitwę.", "rank": 5, "color": Color("#e8c547")},
	{"id": TACTICIAN, "name": "Kadm. Piotr Lewandowski", "role": "Taktyk", "perk": "Wróg ma o jedną salwę krzyżową mniej.", "rank": 7, "color": Color("#7ee0a1")},
]


static func find(id: String) -> Dictionary:
	for c in CATALOG:
		if c["id"] == id:
			return c
	return {}


static func extra_charges(id: String) -> Dictionary:
	match id:
		GUNNER:
			return {Weapons.SALVO: 1}
		SONARMAN:
			return {Weapons.SONAR: 2}
		AVIATOR:
			return {Weapons.AIRSTRIKE: 1}
	return {}


## Dopisuje umiejętność dowódcy do wyposażenia na bitwę.
static func apply(loadout: Loadout, id: String) -> void:
	loadout.commander = id
	var extra := extra_charges(id)
	for w in extra:
		loadout.charges[w] = int(loadout.charges.get(w, 0)) + int(extra[w])


static func enemy_salvo_delta(id: String) -> int:
	return -1 if id == TACTICIAN else 0


static func coin_bonus(id: String) -> float:
	return COIN_BONUS if id == QUARTERMASTER else 0.0
