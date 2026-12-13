class_name WhatsNew
extends RefCounted
## Okno „Co nowego” (decyzja 015, od wydania 3.0 także decyzja 020): podsumowanie drogi do 3.0.
## Pokazuje się raz po aktualizacji, potem jest dostępne z menu.

const VERSION := "3.0"

## Każda pozycja: ikona (nazwa z GameIcon.Kind), tytuł, opis, wersja. Droga 2.3–3.0 (decyzje 019 i 020).
const ITEMS := [
	{"icon": "COIN", "title": "Łup na żywo", "text": "Monety wylatują z trafionego okrętu i wpadają na pasek statusu z brzękiem.", "since": "2.3"},
	{"icon": "EXIT", "title": "Wyjście w menu", "text": "Duży przycisk wyjścia obok nowej gry, zawsze pod ręką.", "since": "2.3"},
	{"icon": "STAR", "title": "Seria trafień", "text": "Trafienia z rzędu mnożą łup, zatopienie trzęsie kamerą, ostatni strzał w zwolnionym tempie.", "since": "2.4"},
	{"icon": "CHEST", "title": "Port i zagadka floty", "text": "Nagroda dnia z kufrem co tydzień i codzienna zagadka logiczna.", "since": "2.5"},
	{"icon": "ANCHOR", "title": "Nowe akweny", "text": "Morze Północne 12×12 i Atlantyk 14×14 z większą flotą i lepszą płacą.", "since": "2.6"},
	{"icon": "SALVO", "title": "Własna bitwa", "text": "Salwy, rafy i miny: złóż własny mix zasad.", "since": "2.7"},
	{"icon": "MEDAL", "title": "Wyzwania tygodnia", "text": "Trzy większe zadania na tydzień z medalami.", "since": "2.7"},
	{"icon": "SHIP", "title": "Okręt flagowy", "text": "Pięciopolowy pancernik z paskiem życia i wielką premią raz dziennie.", "since": "2.8"},
	{"icon": "SONAR", "title": "Karta kapitana", "text": "Twoje rekordy, galeria osiągnięć i trzy najbliższe cele.", "since": "3.0"},
	{"icon": "CANNON", "title": "Wszystko z 2.0", "text": "Kariera, kampania, dowódcy, bronie, malowania, dziennik i powtórki.", "since": "1.1–2.0"},
]


## Czy pokazać okno: gracz już grał (nowi gracze dostają porady) i nie widział nowości tej wersji.
static func should_show(seen: String, games: int) -> bool:
	return games > 0 and seen != VERSION
