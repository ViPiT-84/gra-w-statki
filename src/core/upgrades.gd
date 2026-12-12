class_name Upgrades
extends RefCounted
## Katalog ulepszeń i cen (decyzja 010). Liczby są wyjściowe i będą strojone symulacją.
## Pancerz: „płyty” na losowych polach okrętu (+1 punkt życia). Okręt o długości 1 nie dostaje płyt.

const ARMOR_MAX := {2: 1, 3: 2, 4: 2}
const ARMOR_COST := {2: [150], 3: [250, 500], 4: [400, 800]}
const SALVO_UNLOCK_COINS := 300
const SALVO_CHARGE_COSTS: Array[int] = [400, 800]  # poziom 2 i 3 (liczba ładunków na bitwę)
const TORPEDO_UNLOCK_COINS := 400
const TORPEDO_UNLOCK_MEDALS := 3
const TORPEDO_CHARGE_COSTS: Array[int] = [500]  # poziom 2
const AIRSTRIKE_UNLOCK_COINS := 500
const AIRSTRIKE_UNLOCK_MEDALS := 2
const AIRSTRIKE_CHARGE_COSTS: Array[int] = [700]
const SONAR_UNLOCK_COINS := 200
const SONAR_CHARGE_COSTS: Array[int] = [250, 500]
## Wymagany stopień kariery do odblokowania broni (wydanie 1.3).
const UNLOCK_RANK := {"sonar": 1, "airstrike": 4}
const ENEMY_SALVOS_NORMAL := 1
const ENEMY_SALVOS_HARD := 3


static func armor_max(length: int) -> int:
	return int(ARMOR_MAX.get(length, 0))


## Cena podniesienia pancerza klasy okrętu do danego poziomu, -1 gdy to niedozwolone.
static func armor_cost(length: int, to_level: int) -> int:
	if to_level < 1 or to_level > armor_max(length):
		return -1
	var costs: Array = ARMOR_COST[length]
	return int(costs[to_level - 1])


## Ile płyt dostaje okręt przy danym poziomie (nigdy nie więcej niż pól - 1).
static func plates_for(length: int, level: int) -> int:
	return maxi(0, mini(mini(level, armor_max(length)), length - 1))


static func charge_max(weapon: String) -> int:
	match weapon:
		Weapons.SALVO:
			return 1 + SALVO_CHARGE_COSTS.size()
		Weapons.TORPEDO:
			return 1 + TORPEDO_CHARGE_COSTS.size()
		Weapons.AIRSTRIKE:
			return 1 + AIRSTRIKE_CHARGE_COSTS.size()
		Weapons.SONAR:
			return 1 + SONAR_CHARGE_COSTS.size()
	return 0


## Cena podniesienia liczby ładunków do danego poziomu, -1 gdy to niedozwolone.
static func charge_cost(weapon: String, to_level: int) -> int:
	var costs: Array[int] = []
	match weapon:
		Weapons.SALVO:
			costs = SALVO_CHARGE_COSTS
		Weapons.TORPEDO:
			costs = TORPEDO_CHARGE_COSTS
		Weapons.AIRSTRIKE:
			costs = AIRSTRIKE_CHARGE_COSTS
		Weapons.SONAR:
			costs = SONAR_CHARGE_COSTS
	if to_level < 2 or to_level > 1 + costs.size():
		return -1
	return costs[to_level - 2]


static func unlock_coins(weapon: String) -> int:
	match weapon:
		Weapons.SALVO:
			return SALVO_UNLOCK_COINS
		Weapons.TORPEDO:
			return TORPEDO_UNLOCK_COINS
		Weapons.AIRSTRIKE:
			return AIRSTRIKE_UNLOCK_COINS
		Weapons.SONAR:
			return SONAR_UNLOCK_COINS
	return -1


static func unlock_medals(weapon: String) -> int:
	match weapon:
		Weapons.TORPEDO:
			return TORPEDO_UNLOCK_MEDALS
		Weapons.AIRSTRIKE:
			return AIRSTRIKE_UNLOCK_MEDALS
	return 0


static func unlock_rank(weapon: String) -> int:
	return int(UNLOCK_RANK.get(weapon, 0))


## Pancerz przeciwnika w Rejsie rośnie z poziomem trudności (klasa okrętu -> poziom).
static func enemy_armor(difficulty: int) -> Dictionary:
	match difficulty:
		AiOpponent.Difficulty.NORMAL:
			return {2: 1}
		AiOpponent.Difficulty.HARD:
			return {2: 1, 3: 2, 4: 2}
	return {}


## Salwy przeciwnika w Rejsie (decyzja 011): symulacja pokazała, że bronie gracza
## przeważają, więc wróg na wyższych poziomach też ma salwy krzyżowe.
static func enemy_weapons(difficulty: int) -> Dictionary:
	match difficulty:
		AiOpponent.Difficulty.NORMAL:
			return {Weapons.SALVO: ENEMY_SALVOS_NORMAL}
		AiOpponent.Difficulty.HARD:
			return {Weapons.SALVO: ENEMY_SALVOS_HARD}
	return {}
