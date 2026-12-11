class_name Weather
extends RefCounted
## Pogoda i napięcie bitwy (decyzja 014). Czysta logika: łańcuch stanów pogody z ziarnem
## i liczby, z których widoki robią niebo, fale, deszcz, pioruny i muzykę.
## Napięcie rośnie, gdy przybywa wraków, a którejś stronie zostaje mało okrętów;
## wtedy pogoda ciąży ku sztormowi, a klimat robi się czerwony i mroczny.

enum Kind { CALM, BREEZE, RAIN, STORM }
enum Music { CALM, SAD, THREAT }

const NAMES := {Kind.CALM: "Cisza na morzu", Kind.BREEZE: "Wiatr", Kind.RAIN: "Deszcz", Kind.STORM: "Sztorm"}
## Co ile tur pogoda może się zmienić.
const TURNS_PER_CHANGE := 4
## Od jakiego napięcia zaczyna się czerwony klimat.
const RED_FROM := 0.35

## Wagi przejść łańcucha (z obecnego stanu do następnego) przy zerowym napięciu.
const TRANSITIONS := {
	Kind.CALM: {Kind.CALM: 4, Kind.BREEZE: 4, Kind.RAIN: 1, Kind.STORM: 0},
	Kind.BREEZE: {Kind.CALM: 3, Kind.BREEZE: 3, Kind.RAIN: 3, Kind.STORM: 1},
	Kind.RAIN: {Kind.CALM: 1, Kind.BREEZE: 3, Kind.RAIN: 3, Kind.STORM: 2},
	Kind.STORM: {Kind.CALM: 0, Kind.BREEZE: 2, Kind.RAIN: 3, Kind.STORM: 3},
}

## Wygląd każdej pogody: fale, chmury, mrok, deszcz (0..1), wiatr (0..1), pioruny na minutę.
const PARAMS := {
	Kind.CALM: {"waves": 0.7, "clouds": 0.32, "dark": 0.0, "rain": 0.0, "wind": 0.1, "lightning": 0.0},
	Kind.BREEZE: {"waves": 1.15, "clouds": 0.55, "dark": 0.1, "rain": 0.0, "wind": 0.55, "lightning": 0.0},
	Kind.RAIN: {"waves": 1.35, "clouds": 0.8, "dark": 0.4, "rain": 0.6, "wind": 0.6, "lightning": 0.5},
	Kind.STORM: {"waves": 1.7, "clouds": 0.95, "dark": 0.7, "rain": 1.0, "wind": 1.0, "lightning": 6.0},
}

var kind: Kind = Kind.CALM
var rng := RandomNumberGenerator.new()


func _init(seed_value: int = 0, start: Kind = Kind.CALM) -> void:
	rng.seed = seed_value
	kind = start


## Losuje następną pogodę. Napięcie (0..1) przesuwa wagi ku deszczowi i sztormowi.
func advance(tension: float) -> Kind:
	var weights: Dictionary = TRANSITIONS[kind].duplicate()
	var t := clampf(tension, 0.0, 1.0)
	weights[Kind.CALM] = float(weights[Kind.CALM]) * (1.0 - t)
	weights[Kind.BREEZE] = float(weights[Kind.BREEZE]) * (1.0 - t * 0.5)
	weights[Kind.RAIN] = float(weights[Kind.RAIN]) + 2.0 * t
	weights[Kind.STORM] = float(weights[Kind.STORM]) + 5.0 * t
	var total := 0.0
	for k in weights:
		total += float(weights[k])
	var roll := rng.randf() * total
	for k in [Kind.CALM, Kind.BREEZE, Kind.RAIN, Kind.STORM]:
		roll -= float(weights[k])
		if roll <= 0.0:
			kind = k
			return kind
	kind = Kind.STORM
	return kind


## Napięcie bitwy 0..1: wraki (zatopione okręty obu stron) i najmniejsza flota na wodzie.
## fleet to liczba okrętów floty (10 w zasadach klasycznych).
static func tension(own_afloat: int, enemy_afloat: int, fleet: int = 10) -> float:
	var wrecks := (fleet - own_afloat) + (fleet - enemy_afloat)
	var fewest := mini(own_afloat, enemy_afloat)
	var from_wrecks := clampf((wrecks - 6.0) / 8.0, 0.0, 1.0)
	var from_few := clampf((4.0 - fewest) / 3.0, 0.0, 1.0)
	return clampf(maxf(from_wrecks, from_few), 0.0, 1.0)


## Ile czerwonego klimatu (0..1) przy danym napięciu.
static func red_amount(t: float) -> float:
	return clampf((t - RED_FROM) / (1.0 - RED_FROM), 0.0, 1.0)


## Muzyka do sytuacji: spokojna bez napięcia, smutna, gdy przegrywamy, groźna w końcówce.
static func music_for(t: float, own_afloat: int, enemy_afloat: int) -> Music:
	if t < RED_FROM:
		return Music.CALM
	return Music.SAD if own_afloat < enemy_afloat else Music.THREAT


## Parametry wyglądu z uwzględnieniem napięcia: mrok i pioruny rosną z czerwonym klimatem.
static func look(k: Kind, t: float) -> Dictionary:
	var p: Dictionary = PARAMS[k].duplicate()
	var red := red_amount(t)
	p["red"] = red
	p["dark"] = clampf(float(p["dark"]) + red * 0.35, 0.0, 0.9)
	p["clouds"] = clampf(float(p["clouds"]) + red * 0.3, 0.0, 1.0)
	p["lightning"] = float(p["lightning"]) + red * 4.0
	return p
