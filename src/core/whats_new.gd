class_name WhatsNew
extends RefCounted
## Okno „Co nowego” (decyzja 015, wydanie 2.0): podsumowanie drogi od 1.1 do 2.0.
## Pokazuje się raz po aktualizacji, potem jest dostępne z menu.

const VERSION := "2.0"

## Każda pozycja: ikona (nazwa z GameIcon.Kind), tytuł, opis, wersja.
const ITEMS := [
	{"icon": "STAR", "title": "Kariera i stopnie", "text": "XP za każdą partię, 15 stopni od marynarza do admirała floty, monety i medale za awanse.", "since": "1.1"},
	{"icon": "MEDAL", "title": "Misje dnia", "text": "Trzy nowe zadania każdego dnia, premia za komplet.", "since": "1.2"},
	{"icon": "AIRSTRIKE", "title": "Nalot i sonar", "text": "Nalot 2×2 i rozpoznanie sonarem 3×3 w Rejsie.", "since": "1.3"},
	{"icon": "ANCHOR", "title": "Kampania", "text": "Dziesięć kontraktów z warunkami i trzema gwiazdkami.", "since": "1.4"},
	{"icon": "CANNON", "title": "Dowódcy floty", "text": "Pięciu dowódców z umiejętnościami, odblokowywanych awansami.", "since": "1.5"},
	{"icon": "SHIP", "title": "Malowania floty", "text": "Kamuflaże historyczne i złota flota admirała.", "since": "1.6"},
	{"icon": "SALVO", "title": "Dziennik kapitana", "text": "Statystyki, ostatnie bitwy i kinowe powtórki.", "since": "1.7"},
	{"icon": "SONAR", "title": "Notatki i porady", "text": "Notatki na wodach wroga (N), porady dla nowych graczy i tryb spokojny.", "since": "1.8–1.9"},
]


## Czy pokazać okno: gracz już grał (nowi gracze dostają porady) i nie widział nowości tej wersji.
static func should_show(seen: String, games: int) -> bool:
	return games > 0 and seen != VERSION
