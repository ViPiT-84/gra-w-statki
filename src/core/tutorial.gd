class_name Tutorial
extends RefCounted
## Porady dla nowych graczy (decyzja 015, wydanie 1.9): każda pojawia się raz, przy pierwszej
## okazji (rozstawienie, pierwszy strzał, trafienie, pudło...). Gracz może je wyłączyć.

const TIPS := {
	"placement": {"title": "Rozstaw flotę", "text": "Kliknij pole na swojej planszy, żeby postawić okręt (R obraca). LOSUJ rozstawi wszystko za Ciebie. Okręty nie mogą się stykać, nawet rogami."},
	"aim": {"title": "Twój strzał", "text": "Kliknij pole na wodach wroga albo celuj strzałkami i naciśnij Enter. Prawy przycisk otwiera menu pola, a N stawia notatkę."},
	"hit": {"title": "Trafienie!", "text": "Trafienie daje kolejny strzał. Szukaj dalej w linii: okręty stoją poziomo albo pionowo."},
	"miss": {"title": "Pudło", "text": "Po pudle strzela przeciwnik. Spacja pomija animację, Esc całą turę wroga."},
	"sunk": {"title": "Okręt zatopiony", "text": "Pola wokół zatopionego okrętu są wykluczone (kropki): tam nie może stać żaden inny."},
	"armor": {"title": "Pancerz", "text": "Pancerz wytrzymał strzał i tracisz turę: ruch ma przeciwnik. To pole trzeba trafić jeszcze raz."},
	"weapons": {"title": "Bronie specjalne", "text": "W Rejsie masz bronie z ładunkami: E salwa, F torpeda, G nalot, V sonar. Kupujesz je w Stoczni."},
	"rewards": {"title": "Nagrody", "text": "Za każdą partię dostajesz monety i XP. Monety wydasz w Stoczni, a awanse odblokowują dowódców, bronie i malowania."},
}


## Czy pokazać poradę: istnieje, porady są włączone i nie była jeszcze pokazana.
static func should_show(id: String, seen: Dictionary, enabled: bool) -> bool:
	return enabled and TIPS.has(id) and not seen.has(id)


static func title(id: String) -> String:
	return str(TIPS.get(id, {}).get("title", ""))


static func text(id: String) -> String:
	return str(TIPS.get(id, {}).get("text", ""))
