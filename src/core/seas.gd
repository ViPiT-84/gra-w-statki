class_name Seas
extends RefCounted
## Akweny (wydanie 2.6, decyzja 020): rozmiar planszy i skład floty. Bałtyk to klasyczne
## zasady 10×10. Większe akweny odblokowuje stopień w karierze. Gęstość floty zostaje
## podobna (ok. 20% pól), więc bitwa jest dłuższa, ale nie pusta.

const BALTIC := "baltyk"
const NORTH := "polnocne"
const ATLANTIC := "atlantyk"

const LIST := [
	{"id": BALTIC, "name": "Bałtyk", "size": 10, "fleet": [4, 3, 3, 2, 2, 2, 1, 1, 1, 1], "rank": 0, "pay": 1.0,
		"desc": "Klasyczne zasady: plansza 10×10 i 10 okrętów."},
	{"id": NORTH, "name": "Morze Północne", "size": 12, "fleet": [4, 4, 3, 3, 3, 2, 2, 2, 2, 1, 1, 1, 1], "rank": 3, "pay": 1.3,
		"desc": "Plansza 12×12 i 13 okrętów, w tym dwa pancerniki."},
	{"id": ATLANTIC, "name": "Atlantyk", "size": 14, "fleet": [4, 4, 4, 3, 3, 3, 3, 2, 2, 2, 2, 1, 1, 1, 1, 1], "rank": 6, "pay": 1.6,
		"desc": "Plansza 14×14 i 16 okrętów. Długa bitwa dla wytrwałych."},
]


static func find(id: String) -> Dictionary:
	for s in LIST:
		if s["id"] == id:
			return s
	return LIST[0]


static func size_of(id: String) -> int:
	return int(find(id)["size"])


static func fleet_of(id: String) -> Array[int]:
	var out: Array[int] = []
	out.assign(find(id)["fleet"])
	return out


static func cells_of(id: String) -> int:
	var n := 0
	for l in fleet_of(id):
		n += l
	return n


## Mnożnik podstawy nagrody: większy akwen to dłuższa bitwa.
static func pay(id: String) -> float:
	return float(find(id).get("pay", 1.0))


static func required_rank(id: String) -> int:
	return int(find(id)["rank"])


static func is_unlocked(id: String, rank: int) -> bool:
	return rank >= required_rank(id)
