class_name UiTheme
extends RefCounted
## Buduje wspólny motyw interfejsu w kodzie, żeby był czytelny w diffach.

const FONT_SANS := preload("res://assets/fonts/InterTight.ttf")
const FONT_MONO := preload("res://assets/fonts/JetBrainsMono.ttf")


static func font(weight: int, mono := false) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = FONT_MONO if mono else FONT_SANS
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return f


static func panel_box(bg: Color = Palette.PANEL, border: Color = Palette.PANEL_BORDER, radius := 10) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(14)
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 12
	return box


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font = font(450)
	theme.default_font_size = 17

	theme.set_stylebox("panel", "PanelContainer", panel_box())
	theme.set_color("font_color", "Label", Palette.TEXT)

	var normal := panel_box(Color("#132331"), Palette.PANEL_BORDER, 8)
	normal.set_content_margin_all(10)
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	normal.shadow_size = 0
	var hover := normal.duplicate()
	hover.bg_color = Color("#18303f")
	hover.border_color = Palette.HOLO
	var pressed := normal.duplicate()
	pressed.bg_color = Palette.HOLO_DIM
	pressed.border_color = Palette.HOLO
	var disabled := normal.duplicate()
	disabled.bg_color = Color("#0d1821")
	disabled.border_color = Color("#1a2a36")
	var focus := normal.duplicate()
	focus.draw_center = false
	focus.border_color = Palette.HOLO
	focus.set_border_width_all(2)

	for state in [["normal", normal], ["hover", hover], ["pressed", pressed], ["hover_pressed", pressed], ["disabled", disabled], ["focus", focus]]:
		theme.set_stylebox(state[0], "Button", state[1])
	theme.set_font("font", "Button", font(600))
	theme.set_color("font_color", "Button", Palette.TEXT)
	theme.set_color("font_hover_color", "Button", Palette.HOLO)
	theme.set_color("font_pressed_color", "Button", Palette.TEXT)
	theme.set_color("font_hover_pressed_color", "Button", Palette.TEXT)
	theme.set_color("font_disabled_color", "Button", Color("#4b5d68"))

	theme.add_type("Title")
	theme.set_type_variation("Title", "Label")
	theme.set_font("font", "Title", font(800))
	theme.set_font_size("font_size", "Title", 64)

	theme.add_type("Heading")
	theme.set_type_variation("Heading", "Label")
	theme.set_font("font", "Heading", font(700))
	theme.set_font_size("font_size", "Heading", 20)

	theme.add_type("Caption")
	theme.set_type_variation("Caption", "Label")
	theme.set_font("font", "Caption", font(500, true))
	theme.set_font_size("font_size", "Caption", 13)
	theme.set_color("font_color", "Caption", Palette.TEXT_MUTED)

	theme.add_type("Mono")
	theme.set_type_variation("Mono", "Label")
	theme.set_font("font", "Mono", font(600, true))
	return theme
