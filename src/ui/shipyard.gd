class_name Shipyard
extends ColorRect
## Stocznia (decyzja 010): ulepszenia pancerza i broni za monety i medale oraz lista osiągnięć.
## Ekran nakładka, zmiany działają od razu. Po każdym zakupie wysyła `changed` (zapis profilu).

signal closed
signal changed

const WIDTH := 760

var profile: PlayerProfile
var _wallet: Label
var _body: VBoxContainer
var _note: Label


func _init() -> void:
	color = Color(0.02, 0.03, 0.04, 0.7)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var style := UiTheme.panel_box(Color("#101519f5"), Palette.STEEL_LINE, 12)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(WIDTH, 0)
	panel.add_child(box)
	var cap := Label.new()
	cap.text = "REJS  ·  ULEPSZENIA FLOTY"
	cap.theme_type_variation = "Caption"
	cap.add_theme_color_override("font_color", Palette.ACCENT)
	box.add_child(cap)
	var title := Label.new()
	title.text = "STOCZNIA"
	title.theme_type_variation = "Title"
	box.add_child(title)
	_wallet = Label.new()
	_wallet.theme_type_variation = "Mono"
	box.add_child(_wallet)
	_note = Label.new()
	_note.theme_type_variation = "Caption"
	_note.add_theme_color_override("font_color", Palette.VALID)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_note)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDTH, 460)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 12)
	scroll.add_child(pad)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	pad.add_child(_body)
	var done := Button.new()
	done.text = "GOTOWE"
	done.theme_type_variation = "ActionButton"
	done.focus_mode = Control.FOCUS_NONE
	done.pressed.connect(close)
	box.add_child(done)


func open(p_profile: PlayerProfile) -> void:
	profile = p_profile
	_note.text = ""
	_rebuild()
	visible = true


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func _rebuild() -> void:
	for child in _body.get_children():
		child.queue_free()
	_wallet.text = "Monety  %d      Medale  %d" % [profile.coins, profile.medals]
	_section("Pancerz okrętów")
	_body.add_child(_muted("Płyty pancerza dodają jeden punkt życia losowemu polu okrętu. Okręt tonie, gdy wszystkie pola mają 0. Wróg też ma pancerz, rosnący z poziomem trudności, a od poziomu normalnego także salwy krzyżowe."))
	for length in [4, 3, 2]:
		_armor_row(length)
	_body.add_child(_muted("Okręt podwodny (1 pole) nie dostaje pancerza."))
	_section("Bronie specjalne")
	_body.add_child(_muted("Bronie działają tylko w Rejsie, mają ładunki na bitwę i kończą turę nawet po trafieniu."))
	for weapon in Weapons.SPECIAL:
		_weapon_row(weapon)
	_section("Osiągnięcia")
	for a in Achievements.CATALOG:
		_achievement_row(a)


func _armor_row(length: int) -> void:
	var level := profile.armor_level(length)
	var max_level := Upgrades.armor_max(length)
	var name_text: String = ShipMeshFactory.CLASS_NAMES.get(length, "Okręt")
	var info := "%s (%d pola)  ·  poziom %d/%d" % [name_text, length, level, max_level]
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	if level >= max_level:
		button.text = "MAKSYMALNY"
		button.disabled = true
	else:
		var cost := Upgrades.armor_cost(length, level + 1)
		button.text = "ULEPSZ  ·  %d" % cost
		button.disabled = profile.coins < cost
		button.pressed.connect(func(): _buy(profile.buy_armor(length)))
	_row(info, button)


func _weapon_row(weapon: String) -> void:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	var info := Weapons.display_name(weapon)
	if not profile.is_unlocked(weapon):
		var coins := Upgrades.unlock_coins(weapon)
		var medals := Upgrades.unlock_medals(weapon)
		info += "  ·  zablokowana"
		button.text = "ODBLOKUJ  ·  %d" % coins if medals == 0 else "ODBLOKUJ  ·  %d + %d med." % [coins, medals]
		button.disabled = profile.coins < coins or profile.medals < medals
		button.pressed.connect(func(): _buy(profile.buy_weapon_unlock(weapon)))
	else:
		var level := profile.weapon_charges(weapon)
		var max_level := Upgrades.charge_max(weapon)
		info += "  ·  ładunki na bitwę %d/%d" % [level, max_level]
		if level >= max_level:
			button.text = "MAKSYMALNY"
			button.disabled = true
		else:
			var cost := Upgrades.charge_cost(weapon, level + 1)
			button.text = "+1 ŁADUNEK  ·  %d" % cost
			button.disabled = profile.coins < cost
			button.pressed.connect(func(): _buy(profile.buy_weapon_charge(weapon)))
	_row(info, button)
	_body.add_child(_muted(Weapons.description(weapon)))


func _achievement_row(a: Dictionary) -> void:
	var unlocked := profile.achievements.has(a["id"])
	var reward := "+%d monet" % int(a["coins"])
	if int(a["medals"]) > 0:
		reward += ", +%d med." % int(a["medals"])
	var name_text: String = a["name"]
	var desc: String = a["desc"]
	var status := ""
	if unlocked:
		status = "ZDOBYTE"
	elif a["hidden"]:
		name_text = "???"
		desc = "Ukryte osiągnięcie."
		status = reward
	else:
		status = "%d/%d  ·  %s" % [mini(profile.stat(a["stat"]), int(a["target"])), int(a["target"]), reward]
	var status_label := Label.new()
	status_label.theme_type_variation = "Mono"
	status_label.add_theme_font_size_override("font_size", 13)
	status_label.add_theme_color_override("font_color", Palette.VALID if unlocked else Palette.TEXT_MUTED)
	status_label.text = status
	_row("%s  ·  %s" % [name_text, desc], status_label)


func _buy(success: bool) -> void:
	if success:
		_note.text = ""
		for id in profile.last_unlocked:
			var a := Achievements.find(id)
			_note.text += "Nowe osiągnięcie: %s (+%d monet)\n" % [a.get("name", id), int(a.get("coins", 0))]
		changed.emit()
	_rebuild()


func _section(text: String) -> void:
	var l := Label.new()
	l.text = text.to_upper()
	l.theme_type_variation = "Caption"
	l.add_theme_color_override("font_color", Palette.ACCENT)
	_body.add_child(l)


func _muted(text: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = "Mono"
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = WIDTH - 20
	l.text = text
	return l


func _row(text: String, right: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	right.custom_minimum_size.x = 190
	row.add_child(right)
	_body.add_child(row)
