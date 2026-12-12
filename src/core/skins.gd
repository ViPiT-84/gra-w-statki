class_name Skins
extends RefCounted
## Malowania floty (decyzja 015, wydanie 1.6): czysto kosmetyczne ujście na monety.
## Kolory są danymi (bez węzłów); widok podaje je shaderowi okrętów przez ShipMeshFactory.

const DEFAULT := "standard"

## hull/steel/deck/dark: kolory kadłuba i nadbudówek, pattern: 0 jednolite, 1 pasy, 2 plamy.
const CATALOG := [
	{"id": "standard", "name": "Szary bałtycki", "desc": "Klasyczna szarość okrętów wojennych.", "coins": 0, "medals": 0, "rank": 0,
		"hull": Color("#6d7782"), "steel": Color("#6d7782"), "pattern": 0},
	{"id": "granat", "name": "Granat marynarki", "desc": "Ciemnogranatowy kadłub i jasne nadbudówki jak na paradzie.", "coins": 400, "medals": 0, "rank": 0,
		"hull": Color("#22324a"), "steel": Color("#8d98a3"), "deck": Color("#5d6873"), "pattern": 0},
	{"id": "arktyka", "name": "Arktyka", "desc": "Biel i błękit w kamuflażu łamanym, jak konwoje polarne.", "coins": 600, "medals": 0, "rank": 2,
		"hull": Color("#c9d2d8"), "steel": Color("#c9d2d8"), "pattern": 2, "pattern_color": Color("#6f8ea6")},
	{"id": "olsniewajacy", "name": "Kamuflaż oślepiający", "desc": "Czarno-białe pasy z 1918 roku: wróg nie oceni kursu ani prędkości.", "coins": 800, "medals": 1, "rank": 4,
		"hull": Color("#d9dcdc"), "steel": Color("#d9dcdc"), "pattern": 1, "pattern_color": Color("#1b1d21")},
	{"id": "noc", "name": "Nocny łowca", "desc": "Prawie czarny kadłub i ciemne dno na nocne rajdy.", "coins": 900, "medals": 1, "rank": 6,
		"hull": Color("#25292e"), "steel": Color("#33383e"), "dark": Color("#1a1d20"), "pattern": 2, "pattern_color": Color("#1b1e22"), "antifoul": Color("#1c1012")},
	{"id": "admiral", "name": "Złota flota admirała", "desc": "Biel kadłuba i złote nadbudówki. Tylko dla flagowych dowódców.", "coins": 1500, "medals": 4, "rank": 11,
		"hull": Color("#ece8dc"), "steel": Color("#a8873f"), "deck": Color("#8f7334"), "pattern": 0, "antifoul": Color("#1f2a44")},
]


static func find(id: String) -> Dictionary:
	for s in CATALOG:
		if s["id"] == id:
			return s
	return {}


## Kolory dla widoku (bez opisów i cen). Standard daje pusty słownik.
static func livery(id: String) -> Dictionary:
	if id == DEFAULT:
		return {}
	var s := find(id)
	var out := {}
	for key in ["hull", "steel", "deck", "dark", "pattern", "pattern_color", "antifoul"]:
		if s.has(key):
			out[key] = s[key]
	return out
