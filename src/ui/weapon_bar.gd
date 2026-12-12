class_name WeaponBar
extends PanelContainer
## Pasek broni w bitwie Rejsu (decyzje 010 i 012): działo i bronie specjalne z ikonami
## i liczbą ładunków w rombach. Klawisze: Q działo, E salwa krzyżowa, F torpeda, G nalot, V sonar.
## Broń, której gracz nie ma w Stoczni, jest ukryta.

signal weapon_selected(weapon: String)

const KEYS := {Weapons.BASIC: "Q", Weapons.SALVO: "E", Weapons.TORPEDO: "F", Weapons.AIRSTRIKE: "G", Weapons.SONAR: "V"}
const SHORT_NAMES := {Weapons.BASIC: "DZIAŁO", Weapons.SALVO: "SALWA", Weapons.TORPEDO: "TORPEDA", Weapons.AIRSTRIKE: "NALOT", Weapons.SONAR: "SONAR"}

var _buttons := {}
var _icons := {}
var _pips := {}
var _selected := ""


func _init() -> void:
	add_theme_stylebox_override("panel", UiTheme.panel_box(Color("#0d1a21f0"), Palette.STEEL_LINE, 6))
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	for id in [Weapons.BASIC, Weapons.SALVO, Weapons.TORPEDO, Weapons.AIRSTRIKE, Weapons.SONAR]:
		var b := Button.new()
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 15)
		b.tooltip_text = Weapons.description(id)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(140 if id == Weapons.BASIC else 184, 44)
		b.text = "%s  [%s]" % [SHORT_NAMES[id], KEYS[id]]
		b.pressed.connect(func(): weapon_selected.emit(id))
		_icons[id] = UiTheme.with_icon(b, GameIcon.weapon_kind(id), 26)
		UiTheme.juice(b)
		if id != Weapons.BASIC:
			var pips := Pips.new(0, 0, GameIcon.weapon_color(id))
			pips.pip = 8.0
			b.add_child(pips)
			_pips[id] = pips
			b.resized.connect(func(): pips.position = Vector2(b.size.x - pips.custom_minimum_size.x - 8, (b.size.y - pips.custom_minimum_size.y) / 2.0))
		box.add_child(b)
		_buttons[id] = b


## Odświeża: ładunki jako romby, blokada broni bez ładunków, zaznaczenie wybranej.
func refresh(session: GameSession, selected: String) -> void:
	for id in _buttons:
		var b: Button = _buttons[id]
		b.visible = id == Weapons.BASIC or int(session.loadout.charges.get(id, 0)) > 0
		var usable := true
		if id != Weapons.BASIC:
			var charges := session.weapon_charges(id)
			var pips: Pips = _pips[id]
			pips.set_value(charges, maxi(charges, int(session.loadout.charges.get(id, charges))))
			pips.position = Vector2(b.size.x - pips.custom_minimum_size.x - 8, (b.size.y - pips.custom_minimum_size.y) / 2.0)
			usable = charges > 0
		b.disabled = not usable
		(_icons[id] as GameIcon).dim = not usable
		b.set_pressed_no_signal(id == selected)
	if selected != _selected:
		_selected = selected
		var b: Button = _buttons.get(selected)
		if b:
			b.pivot_offset = b.size / 2.0
			b.scale = Vector2.ONE * 1.08
			create_tween().tween_property(b, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
