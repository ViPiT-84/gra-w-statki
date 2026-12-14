class_name WhatsNew
extends RefCounted
## Okno „Co nowego” (decyzja 015, od wydania 4.0 decyzja 023): podsumowanie drogi do 4.0,
## od 4.1 także wersja przeglądarkowa (decyzja 024), od 4.2 Stocznia na wierzchu menu.
## Pokazuje się raz po aktualizacji, potem jest dostępne z menu.

const VERSION := "4.2"

## Każda pozycja: ikona (nazwa z GameIcon.Kind), tytuł, opis, wersja. Droga 3.1–4.2 (decyzje 022–024).
const ITEMS := [
	{"icon": "ANCHOR", "title": "Stocznia na wierzchu", "text": "Złoty baner Stoczni nad Nową bitwą na każdej zakładce, a w Stoczni zakładki i licznik rzeczy do kupienia.", "since": "4.2"},
	{"icon": "STAR", "title": "Gra w przeglądarce", "text": "Statki działają też w przeglądarce, bez instalacji: gra z komputerem, kariera i Rejs. Gra sieciowa zostaje w wersji na komputer.", "since": "4.1"},
	{"icon": "ANCHOR", "title": "Ocean 2.0", "text": "Okręty i ogień odbijają się w wodzie, grzbiety fal prześwitują pod słońce, w ciszy morze jest jak lustro.", "since": "3.2"},
	{"icon": "STAR", "title": "Światło i niebo", "text": "Chmury prześwietlone słońcem, mgła wolumetryczna w deszczu, pożary oświetlają pokład.", "since": "3.3"},
	{"icon": "CANNON", "title": "Efekty", "text": "Wybuch z błyskiem i falą uderzeniową, plusk z koroną kropel, smuga za pociskiem.", "since": "3.4"},
	{"icon": "SHIP", "title": "Okręty", "text": "Relingi, reflektory, mokry pas kadłuba, sól z bryzgów i inna rdza na każdym okręcie.", "since": "3.5"},
	{"icon": "SONAR", "title": "Jakość Ultra", "text": "Nowy poziom jakości dla mocnych kart, a na start gra sama dobiera jakość do komputera.", "since": "4.0"},
	{"icon": "EXIT", "title": "Porządek w menu", "text": "Pięć zakładek bez przewijania i „Zakończ bitwę” w menu podczas gry.", "since": "3.1"},
	{"icon": "MEDAL", "title": "Karta kapitana", "text": "Rekordy, galeria osiągnięć i trzy najbliższe cele.", "since": "3.0"},
]


## Czy pokazać okno: gracz już grał (nowi gracze dostają porady) i nie widział nowości tej wersji.
static func should_show(seen: String, games: int) -> bool:
	return games > 0 and seen != VERSION
