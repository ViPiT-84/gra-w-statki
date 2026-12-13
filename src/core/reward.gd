class_name Reward
extends RefCounted
## Co gracz dostał za partię: do pokazania na ekranie po bitwie.

var coins := 0  # monety za samą partię (po obniżce dziennej)
var base := 0
var loot := 0  # łup z bitwy (wydanie 2.3), wypłacany w całości także po porażce
var speed_bonus := 0
var factor := 1.0  # 1.0 albo obniżka po wielu partiach w ciągu dnia
var first_win_bonus := 0  # premia za pierwszą wygraną dnia (nie podlega obniżce dziennej)
var achievement_coins := 0
var medals := 0
var achievements: Array[String] = []  # id nowo zdobytych osiągnięć
var xp := 0  # doświadczenie za partię (decyzja 015)
var promotions: Array[int] = []  # nowe stopnie zdobyte tą partią
var promotion_coins := 0
var promotion_medals := 0
var missions_done: Array[String] = []  # misje dnia wykonane tą partią (wydanie 1.2)
var mission_coins := 0
var mission_medals := 0  # premia za komplet misji dnia
var commander_coins := 0  # premia kwatermistrza (wydanie 1.5)
var flagship_coins := 0  # pierwsza wygrana z okrętem flagowym dnia (wydanie 2.8)
var flagship_medals := 0
var weekly_done: Array[String] = []  # wyzwania tygodnia ukończone tą partią (wydanie 2.7)
var weekly_coins := 0
var weekly_medals := 0
var contract_stars := 0  # gwiazdki tej partii kontraktu (wydanie 1.4)
var contract_new_stars := 0  # o ile poprawiony rekord
var contract_coins := 0
var contract_medals := 0


func total_coins() -> int:
	return coins + first_win_bonus + achievement_coins + promotion_coins + mission_coins + contract_coins + commander_coins + weekly_coins + flagship_coins
