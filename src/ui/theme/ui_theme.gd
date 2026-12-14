class_name UiTheme
extends RefCounted
## Motyw „Mostek okrętu” (decyzja 003): ostre, fazowane panele z matowej stali,
## Barlow Condensed w nagłówkach (wersaliki z rozstrzeleniem), Barlow w treści,
## IBM Plex Mono we współrzędnych i liczbach. Jeden akcent: sygnałowy pomarańcz.

const _DISPLAY_SEMI := preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const _DISPLAY_BOLD := preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const _BODY_REG := preload("res://assets/fonts/Barlow-Regular.ttf")
const _BODY_MED := preload("res://assets/fonts/Barlow-Medium.ttf")
const _BODY_SEMI := preload("res://assets/fonts/Barlow-SemiBold.ttf")
const _MONO := preload("res://assets/fonts/IBMPlexMono-Medium.ttf")
const HOVER_SCALE := 1.035

## Ostatnio zbudowany motyw: z niego biorą tła przyciski z ikoną.
static var current: Theme
## Wołane przy najechaniu na przycisk (cichy dźwięk w Hud). Puste = bez dźwięku.
static var hover_callback := Callable()

## Podpowiedzi do przycisków według napisu (decyzja 013). Mówią, co się stanie,
## a jeśli jest skrót klawiszowy, podają go na końcu.
const TOOLTIPS := {
	"ŁATWY": "Komputer strzela losowo i dobija trafione okręty.",
	"NORMALNY": "Komputer poluje po szachownicy i dobija wzdłuż osi okrętu.",
	"TRUDNY": "Komputer liczy, gdzie najpewniej stoją Twoje okręty. W Rejsie ma pełny pancerz i 3 salwy.",
	"KLASYCZNA": "Zwykłe zasady bez ulepszeń. Monety i tak wpadają za każdą partię.",
	"REJS (ULEPSZENIA)": "Grasz z pancerzem i broniami ze Stoczni. Wróg też jest mocniejszy.",
	"STOCZNIA": "Kup pancerz, salwy i torpedy za monety i medale. Tu też są osiągnięcia.",
	"NOWA BITWA": "Rozstaw flotę i zacznij nową partię z komputerem.",
	"WRÓĆ DO BITWY": "Wracasz tam, gdzie gra się zatrzymała.  [Esc]",
	"UTWÓRZ GRĘ": "Czekasz na drugiego gracza w sieci (port UDP 24680).",
	"DOŁĄCZ": "Łączysz się z grą gospodarza pod wpisanym adresem.",
	"USTAWIENIA": "Dźwięk, obraz, kamera, tempo animacji i panele.",
	"ZAKOŃCZ BITWĘ": "Porzucasz bitwę i wracasz do menu głównego.",
	"WYJŚCIE Z GRY": "Zamyka grę. Postęp jest już zapisany.",
	"MAPA 2D": "Plansze z góry, jak na mapie.  [1]",
	"IZOMETRIA": "Stół dowódcy z okrętami w 3D.  [2]",
	"DŹWIĘK": "Włącza i wyłącza dźwięk.",
	"MENU": "Otwiera menu i wstrzymuje grę z komputerem.  [Esc]",
	"LOSUJ": "Komputer rozstawia całą Twoją flotę.",
	"WYCZYŚĆ": "Zdejmuje wszystkie okręty z planszy.",
	"JESZCZE RAZ": "Nowa bitwa z tymi samymi ustawieniami.",
	"GOTOWE": "Zamyka ekran i zapisuje zmiany.",
	"←  WSTECZ": "Powrót do menu.  [Esc]",
	"DZIEŃ": "Południowe słońce i jasne morze.",
	"ZACHÓD SŁOŃCA": "Złote światło nisko nad horyzontem.",
	"NISKA": "Dla słabszych komputerów: bez wygładzania i poświaty.",
	"ŚREDNIA": "Kompromis między wyglądem a płynnością.",
	"WYSOKA": "Pełne cienie, wygładzanie i poświata.",
	"ZAWSZE": "Kamera dowódcy podpływa do celu przy każdym strzale.",
	"PRZY TRAFIENIU": "Zbliżenie tylko przy trafieniach.",
	"NIGDY": "Wszystkie strzały oglądasz z mapy.",
}


## Nagłówki: kondensowany krój z rozstrzeleniem liter.
static func display(bold := false, spacing := 2) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = _DISPLAY_BOLD if bold else _DISPLAY_SEMI
	f.spacing_glyph = spacing
	return f


static func body(weight := 400) -> Font:
	if weight >= 600:
		return _BODY_SEMI
	if weight >= 500:
		return _BODY_MED
	return _BODY_REG


static func mono() -> Font:
	return _MONO


## Zgodność wstecz: font(waga, mono).
static func font(weight: int, is_mono := false) -> Font:
	if is_mono:
		return _MONO
	if weight >= 700:
		return display(true, 1)
	return body(weight)


## Panel ze ściętymi rogami (corner_detail = 1 daje fazę 45° zamiast zaokrąglenia).
static func panel_box(bg: Color = Palette.PANEL, border: Color = Palette.PANEL_BORDER, chamfer := 6) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(chamfer)
	box.corner_detail = 1
	box.set_content_margin_all(12)
	box.anti_aliasing = false
	return box


static func build() -> Theme:
	var theme := Theme.new()
	current = theme
	theme.default_font = body(400)
	theme.default_font_size = 16

	theme.set_stylebox("panel", "PanelContainer", panel_box())
	theme.set_color("font_color", "Label", Palette.TEXT)

	var normal := panel_box(Color("#232a31"), Palette.STEEL_LINE, 4)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 7
	normal.content_margin_bottom = 7
	var hover := normal.duplicate()
	hover.bg_color = Color("#2b333b")
	hover.border_color = Color("#56616c")
	var pressed := normal.duplicate()
	pressed.bg_color = Color("#2a1a10")
	pressed.border_color = Palette.ACCENT
	var disabled := normal.duplicate()
	disabled.bg_color = Color("#1a1f24")
	disabled.border_color = Color("#262c32")
	var focus := normal.duplicate()
	focus.draw_center = false
	focus.border_color = Palette.ACCENT
	for state in [["normal", normal], ["hover", hover], ["pressed", pressed], ["hover_pressed", pressed], ["disabled", disabled], ["focus", focus]]:
		theme.set_stylebox(state[0], "Button", state[1])
	theme.set_font("font", "Button", display(false, 1))
	theme.set_font_size("font_size", "Button", 17)
	theme.set_color("font_color", "Button", Palette.TEXT)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", Palette.ACCENT)
	theme.set_color("font_hover_pressed_color", "Button", Palette.ACCENT)
	theme.set_color("font_disabled_color", "Button", Color("#4d5760"))

	# Główny przycisk akcji (OGNIA): jedyny element w pełnym kolorze akcentu.
	theme.add_type("ActionButton")
	theme.set_type_variation("ActionButton", "Button")
	var act := panel_box(Palette.ACCENT, Color("#ffa36b"), 10)
	act.content_margin_left = 28
	act.content_margin_right = 28
	act.content_margin_top = 14
	act.content_margin_bottom = 14
	var act_hover := act.duplicate()
	act_hover.bg_color = Color("#ff8340")
	var act_dis := act.duplicate()
	act_dis.bg_color = Color("#2a2520")
	act_dis.border_color = Color("#3a332c")
	theme.set_stylebox("normal", "ActionButton", act)
	theme.set_stylebox("hover", "ActionButton", act_hover)
	theme.set_stylebox("pressed", "ActionButton", act)
	theme.set_stylebox("disabled", "ActionButton", act_dis)
	theme.set_stylebox("focus", "ActionButton", StyleBoxEmpty.new())
	theme.set_font("font", "ActionButton", display(true, 3))
	theme.set_font_size("font_size", "ActionButton", 26)
	theme.set_color("font_color", "ActionButton", Color("#1a0d05"))
	theme.set_color("font_hover_color", "ActionButton", Color("#1a0d05"))
	theme.set_color("font_disabled_color", "ActionButton", Color("#6b5d50"))

	# Baner Stoczni (wydanie 4.2): tak duży jak „Nowa bitwa”, ale w złocie monet,
	# żeby od razu było widać, gdzie wydaje się łup. Stoi nad głównymi przyciskami.
	theme.add_type("ShipyardButton")
	theme.set_type_variation("ShipyardButton", "Button")
	var yard := panel_box(Color("#2a2112"), GameIcon.GOLD_DARK, 10)
	yard.content_margin_left = 24
	yard.content_margin_right = 24
	yard.content_margin_top = 10
	yard.content_margin_bottom = 10
	var yard_hover := yard.duplicate()
	yard_hover.bg_color = Color("#3b2d14")
	yard_hover.border_color = GameIcon.GOLD
	theme.set_stylebox("normal", "ShipyardButton", yard)
	theme.set_stylebox("hover", "ShipyardButton", yard_hover)
	theme.set_stylebox("pressed", "ShipyardButton", yard_hover)
	theme.set_stylebox("focus", "ShipyardButton", StyleBoxEmpty.new())
	theme.set_font("font", "ShipyardButton", display(true, 3))
	theme.set_font_size("font_size", "ShipyardButton", 24)
	theme.set_color("font_color", "ShipyardButton", GameIcon.GOLD)
	theme.set_color("font_hover_color", "ShipyardButton", Color("#ffd27a"))
	theme.set_color("font_pressed_color", "ShipyardButton", Color("#ffd27a"))

	# Wyjście z gry (wydanie 2.3): tak duże jak główny przycisk, ale ciemne, żeby nie kusiło.
	theme.add_type("ExitButton")
	theme.set_type_variation("ExitButton", "Button")
	var ex := panel_box(Color("#1d1a1a"), Color("#6b3a30"), 10)
	ex.content_margin_left = 56
	ex.content_margin_right = 24
	ex.content_margin_top = 14
	ex.content_margin_bottom = 14
	var ex_hover := ex.duplicate()
	ex_hover.bg_color = Color("#2c2020")
	ex_hover.border_color = Color("#e8735a")
	theme.set_stylebox("normal", "ExitButton", ex)
	theme.set_stylebox("hover", "ExitButton", ex_hover)
	theme.set_stylebox("pressed", "ExitButton", ex_hover)
	theme.set_stylebox("focus", "ExitButton", StyleBoxEmpty.new())
	theme.set_font("font", "ExitButton", display(true, 3))
	theme.set_font_size("font_size", "ExitButton", 26)
	theme.set_color("font_color", "ExitButton", Color("#e9d6cf"))
	theme.set_color("font_hover_color", "ExitButton", Color.WHITE)
	theme.set_color("font_pressed_color", "ExitButton", Color("#e8735a"))

	var line := StyleBoxFlat.new()
	line.bg_color = Color("#11161a")
	line.border_color = Palette.STEEL_LINE
	line.set_border_width_all(1)
	line.set_content_margin_all(8)
	theme.set_stylebox("normal", "LineEdit", line)
	var line_focus := line.duplicate()
	line_focus.border_color = Palette.ACCENT
	theme.set_stylebox("focus", "LineEdit", line_focus)
	theme.set_font("font", "LineEdit", mono())

	# Podpowiedzi: ciemny granat z pomarańczową krawędzią z lewej, krój jak w treści.
	var tip := panel_box(Color("#0d1a21f5"), Color("#2f4a58"), 4)
	tip.border_width_left = 3
	tip.border_color = Palette.ACCENT
	tip.content_margin_left = 12
	tip.content_margin_right = 12
	tip.content_margin_top = 7
	tip.content_margin_bottom = 7
	theme.set_stylebox("panel", "TooltipPanel", tip)
	theme.set_font("font", "TooltipLabel", body(500))
	theme.set_font_size("font_size", "TooltipLabel", 14)
	theme.set_color("font_color", "TooltipLabel", Palette.TEXT)

	# Menu kontekstowe w tym samym stylu.
	var pop := panel_box(Color("#0d1a21f8"), Color("#2f4a58"), 6)
	pop.set_content_margin_all(6)
	theme.set_stylebox("panel", "PopupMenu", pop)
	var pop_hover := StyleBoxFlat.new()
	pop_hover.bg_color = Color("#2a1a10")
	pop_hover.border_color = Palette.ACCENT
	pop_hover.border_width_left = 3
	theme.set_stylebox("hover", "PopupMenu", pop_hover)
	theme.set_font("font", "PopupMenu", display(false, 1))
	theme.set_font_size("font_size", "PopupMenu", 17)
	theme.set_color("font_color", "PopupMenu", Palette.TEXT)
	theme.set_color("font_hover_color", "PopupMenu", Palette.ACCENT)
	theme.set_color("font_disabled_color", "PopupMenu", Color("#4d5760"))
	theme.set_color("font_separator_color", "PopupMenu", Palette.TEXT_MUTED)
	theme.set_font("font_separator", "PopupMenu", display(false, 3))
	theme.set_font_size("font_separator_size", "PopupMenu", 13)
	theme.set_constant("v_separation", "PopupMenu", 8)
	theme.set_constant("item_start_padding", "PopupMenu", 10)
	theme.set_constant("item_end_padding", "PopupMenu", 14)

	theme.add_type("Title")
	theme.set_type_variation("Title", "Label")
	theme.set_font("font", "Title", display(true, 6))
	theme.set_font_size("font_size", "Title", 72)
	# Cień w kolorze przygaszonego akcentu: nagłówek jak nadruk na plakacie, a nie świecący napis.
	theme.set_color("font_shadow_color", "Title", Color("#7a3a14"))
	theme.set_constant("shadow_offset_x", "Title", 4)
	theme.set_constant("shadow_offset_y", "Title", 4)

	theme.add_type("Heading")
	theme.set_type_variation("Heading", "Label")
	theme.set_font("font", "Heading", display(true, 2))
	theme.set_font_size("font_size", "Heading", 22)

	theme.add_type("Caption")
	theme.set_type_variation("Caption", "Label")
	theme.set_font("font", "Caption", display(false, 3))
	theme.set_font_size("font_size", "Caption", 14)
	theme.set_color("font_color", "Caption", Palette.TEXT_MUTED)

	theme.add_type("Mono")
	theme.set_type_variation("Mono", "Label")
	theme.set_font("font", "Mono", mono())
	theme.set_font_size("font_size", "Mono", 15)
	return theme


## Animacja najechania (decyzja 012): przycisk lekko rośnie i wraca. Działa w kontenerach,
## bo kontenery ustawiają pozycję i rozmiar, a nie skalę.
## Dostępność (wydanie 1.9): bez powiększania i rozbłysku przycisków.
static var calm := false


static func juice(button: BaseButton) -> void:
	if button.has_meta("juiced"):
		return
	button.set_meta("juiced", true)
	var center := func(): button.pivot_offset = button.size / 2.0
	button.resized.connect(center)
	if button.tooltip_text == "" and button is Button and TOOLTIPS.has((button as Button).text):
		button.tooltip_text = TOOLTIPS[(button as Button).text]
	button.mouse_entered.connect(func():
		if button.is_inside_tree() and not button.disabled:
			center.call()
			if hover_callback.is_valid():
				hover_callback.call()
			if calm:
				button.modulate = Color(1.1, 1.1, 1.1)
				return
			var t := button.create_tween().set_parallel(true)
			t.tween_property(button, "scale", Vector2.ONE * HOVER_SCALE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			# Krótki rozbłysk: przycisk jaśnieje i wraca do lekkiego podświetlenia.
			button.modulate = Color(1.35, 1.3, 1.25)
			t.tween_property(button, "modulate", Color(1.08, 1.08, 1.08), 0.25))
	button.mouse_exited.connect(func():
		if button.is_inside_tree():
			var t := button.create_tween().set_parallel(true)
			t.tween_property(button, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			t.tween_property(button, "modulate", Color.WHITE, 0.15))


## Dodaje ikonę po lewej stronie napisu przycisku. Tła przycisku dostają większy lewy margines.
static func with_icon(button: Button, kind: GameIcon.Kind, px := 22, dim := false) -> GameIcon:
	var variation: String = button.theme_type_variation if button.theme_type_variation != "" else "Button"
	if current:
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			if not current.has_stylebox(state, variation) and not current.has_stylebox(state, "Button"):
				continue
			var base: StyleBox = current.get_stylebox(state, variation) if current.has_stylebox(state, variation) else current.get_stylebox(state, "Button")
			var box := base.duplicate() as StyleBox
			box.content_margin_left = base.content_margin_left + px + 8
			button.add_theme_stylebox_override(state, box)
	var icon := GameIcon.new(kind, px)
	icon.dim = dim
	button.add_child(icon)
	var place := func():
		var left := 10.0
		if current and current.has_stylebox("normal", variation):
			left = current.get_stylebox("normal", variation).content_margin_left
		icon.position = Vector2(left, (button.size.y - px) / 2.0)
		icon.size = Vector2(px, px)
	button.resized.connect(place)
	place.call()
	return icon
