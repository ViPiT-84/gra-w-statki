class_name Career
extends RefCounted
## Kariera dowódcy (decyzja 015): doświadczenie (XP) za każdą partię i stopnie marynarki.
## Czysta logika. XP nie wpływa na zasady bitwy, a awans płaci jednorazowo monety (i medal
## co trzeci stopień), więc jest dodatkową nagrodą, a nie przewagą.

## Stopnie: nazwa i próg XP. Liczba galonów to rysunek naszywki (RankBadge).
const RANKS := [
	{"name": "Marynarz", "xp": 0},
	{"name": "Starszy marynarz", "xp": 150},
	{"name": "Mat", "xp": 400},
	{"name": "Bosman", "xp": 800},
	{"name": "Chorąży", "xp": 1300},
	{"name": "Podporucznik", "xp": 2000},
	{"name": "Porucznik", "xp": 2900},
	{"name": "Kapitan", "xp": 4000},
	{"name": "Komandor podporucznik", "xp": 5400},
	{"name": "Komandor porucznik", "xp": 7100},
	{"name": "Komandor", "xp": 9200},
	{"name": "Kontradmirał", "xp": 11800},
	{"name": "Wiceadmirał", "xp": 15000},
	{"name": "Admirał", "xp": 19000},
	{"name": "Admirał floty", "xp": 24000},
]
const MAX_XP := 9999999
const XP_GAME := 20
const XP_WIN := 60
const XP_PER_SUNK := 6
const XP_ACCURACY := 40  # za 100% celności w wygranej (proporcjonalnie)
const DIFFICULTY_FACTOR := {AiOpponent.Difficulty.EASY: 0.75, AiOpponent.Difficulty.NORMAL: 1.0, AiOpponent.Difficulty.HARD: 1.4}
const RANK_UP_COINS := 25  # razy numer nowego stopnia


## XP za zakończoną partię. Porażka też coś daje, żeby kariera szła naprzód.
static func xp_for(summary: MatchSummary) -> int:
	var xp := XP_GAME + XP_PER_SUNK * summary.sunk
	if summary.won:
		xp += XP_WIN + roundi(XP_ACCURACY * summary.accuracy())
	return roundi(xp * float(DIFFICULTY_FACTOR.get(summary.difficulty, 1.0)))


## Numer stopnia (0 = Marynarz) dla danej liczby XP.
static func rank_for(xp: int) -> int:
	var rank := 0
	for i in RANKS.size():
		if xp >= int(RANKS[i]["xp"]):
			rank = i
	return rank


static func rank_name(rank: int) -> String:
	return str(RANKS[clampi(rank, 0, RANKS.size() - 1)]["name"])


static func is_max(rank: int) -> bool:
	return rank >= RANKS.size() - 1


## Postęp do następnego stopnia: [zdobyte w tym stopniu, potrzebne do awansu]. Na szczycie [1, 1].
static func progress(xp: int) -> Vector2i:
	var rank := rank_for(xp)
	if is_max(rank):
		return Vector2i(1, 1)
	var low := int(RANKS[rank]["xp"])
	var high := int(RANKS[rank + 1]["xp"])
	return Vector2i(xp - low, high - low)


static func rank_up_coins(rank: int) -> int:
	return RANK_UP_COINS * rank


static func rank_up_medals(rank: int) -> int:
	return 1 if rank > 0 and rank % 3 == 0 else 0
