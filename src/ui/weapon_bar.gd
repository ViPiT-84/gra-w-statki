class_name WeaponBar
extends PanelContainer
## Pasek broni w bitwie Rejsu (decyzja 010): działo i bronie specjalne z liczbą ładunków.
## Klawisze: Q działo, E salwa krzyżowa, F torpeda. Widoczność ustawia Hud.

signal weapon_selected(weapon: String)

const KEYS := {Weapons.BASIC: "Q", Weapons.SALVO: "E", Weapons.TORPEDO: "F"}
const SHORT_NAMES := {Weapons.BASIC: "DZIAŁO", Weapons.SALVO: "SALWA", Weapons.TORPEDO: "TORPEDA"}

var _buttons := {}


func _init() -> void:
	add_theme_stylebox_override("panel", UiTheme.panel_box(Color("#101519f0"), Palette.STEEL_LINE, 6))
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	for id in [Weapons.BASIC, Weapons.SALVO, Weapons.TORPEDO]:
		var b := Button.new()
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 14)
		b.tooltip_text = Weapons.description(id)
		b.pressed.connect(func(): weapon_selected.emit(id))
		box.add_child(b)
		_buttons[id] = b


## Odświeża napisy: liczba ładunków, blokada broni bez ładunków, zaznaczenie wybranej.
func refresh(session: GameSession, selected: String) -> void:
	for id in _buttons:
		var b: Button = _buttons[id]
		var text := "[%s] %s" % [KEYS[id], SHORT_NAMES[id]]
		var usable := true
		if id != Weapons.BASIC:
			var charges := session.weapon_charges(id)
			text += "  x%d" % charges
			usable = charges > 0
		b.text = text
		b.disabled = not usable
		b.set_pressed_no_signal(id == selected)
