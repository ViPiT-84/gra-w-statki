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
static func juice(button: BaseButton) -> void:
	if button.has_meta("juiced"):
		return
	button.set_meta("juiced", true)
	var center := func(): button.pivot_offset = button.size / 2.0
	button.resized.connect(center)
	button.mouse_entered.connect(func():
		if button.is_inside_tree() and not button.disabled:
			center.call()
			button.create_tween().tween_property(button, "scale", Vector2.ONE * HOVER_SCALE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	button.mouse_exited.connect(func():
		if button.is_inside_tree():
			button.create_tween().tween_property(button, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT))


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
