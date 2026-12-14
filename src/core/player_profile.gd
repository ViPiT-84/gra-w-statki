class_name PlayerProfile
extends RefCounted
## Postęp gracza: waluty, ulepszenia, statystyki i osiągnięcia (decyzja 010).
## Czysta logika bez plików. Zapis i odczyt: ProfileStore.

const VERSION := 1
const MAX_COINS := 999999
const MAX_MEDALS := 999
const MAX_STAT := 1000000

var coins := 0
var medals := 0
var stats: Dictionary = {}  # String -> int
var achievements: Dictionary = {}  # id (String) -> true
var armor: Dictionary = {}  # długość okrętu (int) -> poziom pancerza (int)
var weapon_level: Dictionary = {}  # id broni (String) -> poziom (0 = zablokowana, >=1 = liczba ładunków)
var day := ""  # data ostatniej nagrodzonej partii (RRRR-MM-DD)
var games_today := 0
var last_win_day := ""  # dzień ostatniej premii „pierwsza wygrana dnia” (RRRR-MM-DD)
var xp := 0  # doświadczenie dowódcy (decyzja 015)
var missions_day := ""  # dzień, którego dotyczą misje (RRRR-MM-DD)
var mission_progress: Dictionary = {}  # id misji -> postęp
var missions_claimed: Dictionary = {}  # id misji -> true (nagroda wypłacona)
var commander := Commanders.DEFAULT  # wybrany dowódca (wydanie 1.5)
var skin := Skins.DEFAULT  # malowanie floty (wydanie 1.6)
var skins_owned: Dictionary = {}  # id malowania -> true
var tips_seen: Dictionary = {}  # porady samouczka już pokazane (wydanie 1.9)
var tips_on := true
var news_seen := ""  # wersja, której okno „Co nowego” gracz już widział (wydanie 2.0)
## Port co dzień (wydanie 2.5): dzień ostatniej odebranej nagrody, dzień serii (1..7)
## i dzień ostatniej rozwiązanej zagadki floty.
var daily_day := ""
var daily_streak := 0
var puzzle_day := ""
## Wyzwania tygodnia (wydanie 2.7): poniedziałek tygodnia, wylosowane id, postęp i odebrane.
var flagship_day := ""  # dzień ostatniej nagrody za okręt flagowy (wydanie 2.8)
var weekly_key := ""
var weekly_ids: Array[String] = []
var weekly_progress: Dictionary = {}
var weekly_claimed: Dictionary = {}
var contract_stars: Dictionary = {}  # id kontraktu -> najlepszy wynik w gwiazdkach (wydanie 1.4)
## Nowo zdobyte osiągnięcia po ostatnim zakupie (nie jest zapisywane).
var last_unlocked: Array[String] = []


func stat(key: String) -> int:
	return int(stats.get(key, 0))


func add_stat(key: String, amount: int = 1) -> void:
	stats[key] = clampi(stat(key) + amount, 0, MAX_STAT)


func armor_level(length: int) -> int:
	return int(armor.get(length, 0))


func weapon_charges(weapon: String) -> int:
	return int(weapon_level.get(weapon, 0))


func is_unlocked(weapon: String) -> bool:
	return weapon_charges(weapon) > 0


func add_coins(amount: int) -> void:
	coins = clampi(coins + amount, 0, MAX_COINS)


func add_medals(amount: int) -> void:
	medals = clampi(medals + amount, 0, MAX_MEDALS)


## Ustawia misje na dany dzień; nowy dzień zeruje postęp.
func refresh_missions(today: String) -> void:
	if missions_day == today:
		return
	missions_day = today
	mission_progress = {}
	missions_claimed = {}


## Wyzwania bieżącego tygodnia (losuje je, gdy zaczął się nowy tydzień).
func weekly_today(today: String) -> Array[String]:
	var week := Weekly.week_of(today)
	if weekly_key != week:
		weekly_key = week
		weekly_ids = Weekly.for_week(week, rank())
		weekly_progress = {}
		weekly_claimed = {}
	return weekly_ids


func missions_today() -> Array[String]:
	return Missions.for_day(missions_day)


func mission_value(id: String) -> int:
	return int(mission_progress.get(id, 0))


func mission_done(id: String) -> bool:
	return missions_claimed.has(id)


func owns_skin(id: String) -> bool:
	return id == Skins.DEFAULT or skins_owned.has(id)


## Kupuje malowanie (monety, medale, wymagany stopień). Kupione od razu staje się aktywne.
func buy_skin(id: String) -> bool:
	var s := Skins.find(id)
	if s.is_empty() or owns_skin(id) or rank() < int(s["rank"]) or coins < int(s["coins"]) or medals < int(s["medals"]):
		return false
	coins -= int(s["coins"])
	medals -= int(s["medals"])
	skins_owned[id] = true
	skin = id
	add_stat("skins_bought")
	last_unlocked = Progression.award(self)
	return true


func select_skin(id: String) -> bool:
	if not owns_skin(id):
		return false
	skin = id
	return true


func commander_unlocked(id: String) -> bool:
	var c := Commanders.find(id)
	return not c.is_empty() and rank() >= int(c["rank"])


func select_commander(id: String) -> bool:
	if not commander_unlocked(id):
		return false
	commander = id
	return true


func rank() -> int:
	return Career.rank_for(xp)


## Dodaje XP i wypłaca nagrody za każdy zdobyty stopień. Zwraca numery nowych stopni.
func add_xp(amount: int) -> Array[int]:
	var before := rank()
	xp = clampi(xp + maxi(amount, 0), 0, Career.MAX_XP)
	var promoted: Array[int] = []
	for r in range(before + 1, rank() + 1):
		promoted.append(r)
		add_coins(Career.rank_up_coins(r))
		add_medals(Career.rank_up_medals(r))
	return promoted


## Zakupy zwracają true tylko wtedy, gdy się udały. Przy braku środków nic się nie zmienia.
func buy_armor(length: int) -> bool:
	var cost := Upgrades.armor_cost(length, armor_level(length) + 1)
	if cost < 0 or coins < cost:
		return false
	coins -= cost
	armor[length] = armor_level(length) + 1
	_after_purchase()
	return true


func buy_weapon_unlock(weapon: String) -> bool:
	var cost := Upgrades.unlock_coins(weapon)
	var medal_cost := Upgrades.unlock_medals(weapon)
	if cost < 0 or is_unlocked(weapon) or coins < cost or medals < medal_cost or rank() < Upgrades.unlock_rank(weapon):
		return false
	coins -= cost
	medals -= medal_cost
	weapon_level[weapon] = 1
	_after_purchase()
	return true


func buy_weapon_charge(weapon: String) -> bool:
	if not is_unlocked(weapon):
		return false
	var cost := Upgrades.charge_cost(weapon, weapon_charges(weapon) + 1)
	if cost < 0 or coins < cost:
		return false
	coins -= cost
	weapon_level[weapon] = weapon_charges(weapon) + 1
	_after_purchase()
	return true


## Ile ulepszeń (pancerz, odblokowanie broni, ładunek) można kupić teraz (wydanie 4.2).
## Warunki jak w `buy_armor`, `buy_weapon_unlock` i `buy_weapon_charge`. Liczy po jednym
## kolejnym poziomie każdej pozycji, bez sumowania cen.
func affordable_upgrades() -> int:
	var n := 0
	for length in [4, 3, 2]:
		var cost := Upgrades.armor_cost(length, armor_level(length) + 1)
		if cost >= 0 and coins >= cost:
			n += 1
	for weapon in Weapons.SPECIAL:
		if not is_unlocked(weapon):
			var c := Upgrades.unlock_coins(weapon)
			if c >= 0 and coins >= c and medals >= Upgrades.unlock_medals(weapon) and rank() >= Upgrades.unlock_rank(weapon):
				n += 1
		else:
			var c := Upgrades.charge_cost(weapon, weapon_charges(weapon) + 1)
			if c >= 0 and coins >= c:
				n += 1
	return n


## Ile malowań można kupić teraz (warunki jak w `buy_skin`).
func affordable_skins() -> int:
	var n := 0
	for s in Skins.CATALOG:
		if not owns_skin(s["id"]) and rank() >= int(s["rank"]) and coins >= int(s["coins"]) and medals >= int(s["medals"]):
			n += 1
	return n


func _after_purchase() -> void:
	add_stat("upgrades_bought")
	last_unlocked = Progression.award(self)


func make_loadout() -> Loadout:
	var loadout := Loadout.new()
	for length in Upgrades.ARMOR_MAX:
		loadout.armor[length] = armor_level(length)
	for weapon in Weapons.SPECIAL:
		var charges := weapon_charges(weapon)
		if charges > 0:
			loadout.charges[weapon] = charges
	if commander_unlocked(commander):
		Commanders.apply(loadout, commander)
	return loadout


func to_dict() -> Dictionary:
	var armor_out := {}
	for length in armor:
		armor_out[str(length)] = int(armor[length])
	return {
		"version": VERSION,
		"coins": coins,
		"medals": medals,
		"stats": stats.duplicate(),
		"achievements": achievements.keys(),
		"armor": armor_out,
		"weapons": weapon_level.duplicate(),
		"day": day,
		"games_today": games_today,
		"last_win_day": last_win_day,
		"xp": xp,
		"missions_day": missions_day,
		"mission_progress": mission_progress.duplicate(),
		"missions_claimed": missions_claimed.keys(),
		"contracts": contract_stars.duplicate(),
		"commander": commander,
		"skin": skin,
		"skins": skins_owned.keys(),
		"tips_seen": tips_seen.keys(),
		"tips_on": tips_on,
		"news_seen": news_seen,
		"daily_day": daily_day,
		"daily_streak": daily_streak,
		"puzzle_day": puzzle_day,
		"flagship_day": flagship_day,
		"weekly_key": weekly_key,
		"weekly_ids": weekly_ids.duplicate(),
		"weekly_progress": weekly_progress.duplicate(),
		"weekly_claimed": weekly_claimed.keys(),
	}


## Wczytuje profil z danych JSON. Dane uszkodzone lub dziwne dają profil domyślny (albo jego część),
## a wartości są przycinane do dozwolonych zakresów (zapis to zwykły plik tekstowy).
static func from_dict(data: Variant) -> PlayerProfile:
	var profile := PlayerProfile.new()
	if typeof(data) != TYPE_DICTIONARY:
		return profile
	var d: Dictionary = data
	profile.coins = clampi(int(d.get("coins", 0)), 0, MAX_COINS)
	profile.medals = clampi(int(d.get("medals", 0)), 0, MAX_MEDALS)
	var raw_stats: Variant = d.get("stats", {})
	if typeof(raw_stats) == TYPE_DICTIONARY:
		for key in raw_stats:
			profile.stats[str(key)] = clampi(int(raw_stats[key]), 0, MAX_STAT)
	var raw_ach: Variant = d.get("achievements", [])
	if typeof(raw_ach) == TYPE_ARRAY:
		for id in raw_ach:
			if not Achievements.find(str(id)).is_empty():
				profile.achievements[str(id)] = true
	var raw_armor: Variant = d.get("armor", {})
	if typeof(raw_armor) == TYPE_DICTIONARY:
		for key in raw_armor:
			var length := int(str(key))
			profile.armor[length] = clampi(int(raw_armor[key]), 0, Upgrades.armor_max(length))
	var raw_weapons: Variant = d.get("weapons", {})
	if typeof(raw_weapons) == TYPE_DICTIONARY:
		for key in raw_weapons:
			var weapon := str(key)
			if weapon in Weapons.SPECIAL:
				profile.weapon_level[weapon] = clampi(int(raw_weapons[key]), 0, Upgrades.charge_max(weapon))
	profile.day = str(d.get("day", ""))
	profile.games_today = clampi(int(d.get("games_today", 0)), 0, MAX_STAT)
	profile.last_win_day = str(d.get("last_win_day", ""))
	profile.xp = clampi(int(d.get("xp", 0)), 0, Career.MAX_XP)
	profile.missions_day = str(d.get("missions_day", ""))
	var raw_mp: Variant = d.get("mission_progress", {})
	if typeof(raw_mp) == TYPE_DICTIONARY:
		for key in raw_mp:
			if not Missions.find(str(key)).is_empty():
				profile.mission_progress[str(key)] = clampi(int(raw_mp[key]), 0, MAX_STAT)
	var raw_cmd := str(d.get("commander", Commanders.DEFAULT))
	profile.commander = raw_cmd if not Commanders.find(raw_cmd).is_empty() else Commanders.DEFAULT
	var raw_tips: Variant = d.get("tips_seen", [])
	if typeof(raw_tips) == TYPE_ARRAY:
		for key in raw_tips:
			if Tutorial.TIPS.has(str(key)):
				profile.tips_seen[str(key)] = true
	profile.tips_on = bool(d.get("tips_on", true))
	profile.news_seen = str(d.get("news_seen", ""))
	profile.daily_day = str(d.get("daily_day", ""))
	profile.daily_streak = clampi(int(d.get("daily_streak", 0)), 0, DailyReward.CYCLE.size())
	profile.puzzle_day = str(d.get("puzzle_day", ""))
	profile.flagship_day = str(d.get("flagship_day", ""))
	profile.weekly_key = str(d.get("weekly_key", ""))
	var raw_wi: Variant = d.get("weekly_ids", [])
	if typeof(raw_wi) == TYPE_ARRAY:
		for key in raw_wi:
			if not Weekly.find(str(key)).is_empty():
				profile.weekly_ids.append(str(key))
	var raw_wp: Variant = d.get("weekly_progress", {})
	if typeof(raw_wp) == TYPE_DICTIONARY:
		for key in raw_wp:
			if not Weekly.find(str(key)).is_empty():
				profile.weekly_progress[str(key)] = clampi(int(raw_wp[key]), 0, MAX_STAT)
	var raw_wc: Variant = d.get("weekly_claimed", [])
	if typeof(raw_wc) == TYPE_ARRAY:
		for key in raw_wc:
			if not Weekly.find(str(key)).is_empty():
				profile.weekly_claimed[str(key)] = true
	var raw_skins: Variant = d.get("skins", [])
	if typeof(raw_skins) == TYPE_ARRAY:
		for key in raw_skins:
			if not Skins.find(str(key)).is_empty():
				profile.skins_owned[str(key)] = true
	var raw_skin := str(d.get("skin", Skins.DEFAULT))
	profile.skin = raw_skin if profile.owns_skin(raw_skin) else Skins.DEFAULT
	var raw_cs: Variant = d.get("contracts", {})
	if typeof(raw_cs) == TYPE_DICTIONARY:
		for key in raw_cs:
			if not Contracts.find(str(key)).is_empty():
				profile.contract_stars[str(key)] = clampi(int(raw_cs[key]), 0, 3)
	var raw_mc: Variant = d.get("missions_claimed", [])
	if typeof(raw_mc) == TYPE_ARRAY:
		for key in raw_mc:
			if not Missions.find(str(key)).is_empty():
				profile.missions_claimed[str(key)] = true
	return profile
