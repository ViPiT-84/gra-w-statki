class_name Shipyard
extends ColorRect
## Stocznia (decyzje 010 i 012): ulepszenia pancerza i broni za monety i medale oraz osiągnięcia.
## Każda pozycja to karta z ikoną, poziomem w rombach i ceną z ikoną waluty.
## Ekran nakładka, zmiany działają od razu. Po każdym zakupie wysyła `changed` (zapis profilu).
## Od wydania 4.2 w zakładkach: ulepszenia, dowódcy, malowania i osiągnięcia (Q / E przełącza).

signal closed
signal changed

const WIDTH := 800
const CARD_BG := Color(0.07, 0.12, 0.15, 0.82)
const CARD_BORDER := Color(0.32, 0.42, 0.48, 0.55)

var profile: PlayerProfile
var _panel: PanelContainer
var _coins_label: Label
var _medals_label: Label
var _wallet_row: Control
var _body: VBoxContainer
var _note: Label
var _tween: Tween
enum Tab { UPGRADES, COMMANDERS, SKINS, ACHIEVEMENTS }
const TAB_NAMES := ["ULEPSZENIA", "DOWÓDCY", "MALOWANIA", "OSIĄGNIĘCIA"]
const TAB_ICONS := [GameIcon.Kind.ARMOR, GameIcon.Kind.ANCHOR, GameIcon.Kind.SHIP, GameIcon.Kind.STAR]
var _tab := Tab.UPGRADES
var _tab_buttons: Array[Button] = []
## Złote plakietki „ile do kupienia” na zakładkach (puste = nic).
var _tab_badges: Array[Label] = []
var _scroll: ScrollContainer


func _init() -> void:
	color = Color(0.02, 0.03, 0.04, 0.72)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	var style := UiTheme.panel_box(Color(0, 0, 0, 0), Palette.STEEL_LINE, 12)
	style.set_content_margin_all(28)
	_panel.add_theme_stylebox_override("panel", style)
	var backdrop := ChartBackdrop.new()
	backdrop.rose_center = Vector2(0.9, 0.12)
	backdrop.rose_radius = 110.0
	add_child(backdrop)
	move_child(backdrop, 0)
	backdrop.follow = _panel
	center.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(WIDTH, 0)
	_panel.add_child(box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	box.add_child(head)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 2)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	titles.add_child(SignalFlags.new("STOCZNIA"))
	var cap := Label.new()
	cap.text = "REJS  ·  ULEPSZENIA FLOTY"
	cap.theme_type_variation = "Caption"
	cap.add_theme_color_override("font_color", Palette.ACCENT)
	titles.add_child(cap)
	var title := Label.new()
	title.text = "STOCZNIA"
	title.theme_type_variation = "Title"
	titles.add_child(title)
	_wallet_row = _build_wallet()
	_wallet_row.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(_wallet_row)

	_note = Label.new()
	_note.theme_type_variation = "Caption"
	_note.add_theme_color_override("font_color", GameIcon.GOLD)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_note)
	box.add_child(_build_tab_bar())
	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.custom_minimum_size = Vector2(WIDTH, 400)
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
	UiTheme.juice(done)
	box.add_child(done)


## Pasek zakładek (wydanie 4.2): każda kategoria osobno zamiast jednej długiej listy.
func _build_tab_bar() -> Control:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	var group := ButtonGroup.new()
	for t in TAB_NAMES.size():
		var b := Button.new()
		b.text = TAB_NAMES[t]
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.button_pressed = t == _tab
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 44
		b.add_theme_font_size_override("font_size", 16)
		UiTheme.with_icon(b, TAB_ICONS[t], 22)
		b.pressed.connect(func(): select_tab(t))
		UiTheme.juice(b)
		var badge := Label.new()
		badge.theme_type_variation = "Mono"
		badge.add_theme_font_size_override("font_size", 12)
		badge.add_theme_color_override("font_color", Color("#1a0d05"))
		var bs := UiTheme.panel_box(GameIcon.GOLD, GameIcon.GOLD_DARK, 4)
		bs.content_margin_left = 6
		bs.content_margin_right = 6
		bs.content_margin_top = 1
		bs.content_margin_bottom = 1
		badge.add_theme_stylebox_override("normal", bs)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		badge.offset_left = -6
		badge.offset_right = -6
		badge.offset_top = -8
		badge.offset_bottom = -8
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		badge.visible = false
		b.add_child(badge)
		bar.add_child(b)
		_tab_buttons.append(b)
		_tab_badges.append(badge)
	return bar


func select_tab(t: int) -> void:
	_tab = clampi(t, 0, TAB_NAMES.size() - 1)
	for i in _tab_buttons.size():
		_tab_buttons[i].set_pressed_no_signal(i == _tab)
	if profile:
		_rebuild()
	if _scroll:
		_scroll.scroll_vertical = 0


func _build_wallet() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_coins_label = _chip(row, GameIcon.Kind.COIN, GameIcon.GOLD)
	_medals_label = _chip(row, GameIcon.Kind.MEDAL, Color("#9cc9f0"))
	return row


func _chip(row: HBoxContainer, kind: GameIcon.Kind, color: Color) -> Label:
	var chip := PanelContainer.new()
	var st := UiTheme.panel_box(Color(0.03, 0.06, 0.08, 0.9), Color(color, 0.55), 6)
	st.content_margin_left = 10
	st.content_margin_right = 14
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	chip.add_theme_stylebox_override("panel", st)
	var inner := HBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	chip.add_child(inner)
	inner.add_child(GameIcon.new(kind, 28))
	var l := Label.new()
	l.theme_type_variation = "Mono"
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", color)
	inner.add_child(l)
	row.add_child(chip)
	return l


func open(p_profile: PlayerProfile) -> void:
	profile = p_profile
	_note.text = ""
	_rebuild()
	if not visible:
		visible = true
		_animate_in()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _animate_in() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	modulate.a = 0.0
	_panel.scale = Vector2.ONE * 0.94
	_panel.pivot_offset = Vector2(WIDTH + 56, 620) / 2.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", 1.0, 0.18)
	_tween.tween_property(_panel, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key := (event as InputEventKey).keycode
	if key == KEY_ESCAPE:
		close()
	elif key == KEY_Q or key == KEY_E:
		select_tab(wrapi(_tab + (-1 if key == KEY_Q else 1), 0, TAB_NAMES.size()))
	else:
		return
	get_viewport().set_input_as_handled()


func _rebuild() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_coins_label.text = str(profile.coins)
	_medals_label.text = str(profile.medals)
	_refresh_badges()
	match _tab:
		Tab.UPGRADES:
			_build_upgrades()
		Tab.COMMANDERS:
			_build_commanders()
		Tab.SKINS:
			_build_skins()
		Tab.ACHIEVEMENTS:
			_build_achievements()


## Plakietki na zakładkach: ile rzeczy można kupić, a przy osiągnięciach licznik zdobytych.
func _refresh_badges() -> void:
	var counts := [profile.affordable_upgrades(), 0, profile.affordable_skins(), 0]
	for t in _tab_badges.size():
		var n: int = counts[t]
		_tab_badges[t].visible = n > 0
		_tab_badges[t].text = str(n)
		_tab_badges[t].tooltip_text = "Do kupienia teraz: %d" % n
	_tab_buttons[Tab.ACHIEVEMENTS].text = "OSIĄGNIĘCIA %d/%d" % [_earned(), Achievements.CATALOG.size()]


func _earned() -> int:
	var earned := 0
	for a in Achievements.CATALOG:
		if profile.achievements.has(a["id"]):
			earned += 1
	return earned


func _build_upgrades() -> void:
	_section("Pancerz okrętów", GameIcon.Kind.ARMOR, Palette.ARMOR)
	_body.add_child(_muted("Płyta pancerza dodaje jeden punkt życia losowemu polu okrętu. Okręt tonie, gdy wszystkie pola mają 0. Wróg też ma pancerz, rosnący z poziomem trudności, a od poziomu normalnego także salwy krzyżowe."))
	for length in [4, 3, 2]:
		_armor_card(length)
	_body.add_child(_muted("Okręt podwodny (1 pole) nie dostaje pancerza."))
	_section("Bronie specjalne", GameIcon.Kind.SALVO, GameIcon.SALVO_COLOR)
	_body.add_child(_muted("Bronie działają tylko w Rejsie, mają ładunki na bitwę i kończą turę nawet po trafieniu."))
	for weapon in Weapons.SPECIAL:
		_weapon_card(weapon)


func _build_commanders() -> void:
	_body.add_child(_spacer(4))
	_body.add_child(_muted("Dowódca daje jedną umiejętność w Rejsie i w kontraktach z ulepszeniami. Nowych dowódców odblokowują stopnie kariery."))
	for c in Commanders.CATALOG:
		_commander_card(c)


func _build_skins() -> void:
	_body.add_child(_spacer(4))
	_body.add_child(_muted("Malowania są tylko ozdobą: nie zmieniają zasad. Widać je na Twoich okrętach od następnego rozstawienia."))
	for skin in Skins.CATALOG:
		_skin_card(skin)


func _build_achievements() -> void:
	_body.add_child(_spacer(4))
	_body.add_child(_muted("Za każde osiągnięcie dostajesz monety, za niektóre także medale."))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(grid)
	for a in Achievements.CATALOG:
		grid.add_child(_achievement_card(a))


func _commander_card(c: Dictionary) -> void:
	var id: String = c["id"]
	var unlocked := profile.commander_unlocked(id)
	var portrait := CommanderPortrait.new(c, 48)
	portrait.dim = not unlocked
	var button := Button.new()
	if profile.commander == id:
		button.text = "NA MOSTKU"
		button.disabled = true
	elif unlocked:
		button.text = "WYBIERZ"
		button.pressed.connect(func():
			profile.last_unlocked.clear()
			_buy(profile.select_commander(id)))
	else:
		button.text = "OD: %s" % Career.rank_name(int(c["rank"])).to_upper()
		button.disabled = true
	_card(portrait, "%s  ·  %s" % [c["role"], c["name"]], str(c["perk"]), Control.new(), null, button)


func _skin_card(skin: Dictionary) -> void:
	var id: String = skin["id"]
	var owned := profile.owns_skin(id)
	var swatch := SkinSwatch.new(skin)
	var button := Button.new()
	var price: Control = null
	if profile.skin == id:
		button.text = "NA OKRĘTACH"
		button.disabled = true
	elif owned:
		button.text = "MALUJ"
		button.pressed.connect(func():
			profile.last_unlocked.clear()
			_buy(profile.select_skin(id)))
	elif profile.rank() < int(skin["rank"]):
		button.text = "OD: %s" % Career.rank_name(int(skin["rank"])).to_upper()
		button.disabled = true
		swatch.dim = true
		price = _price(int(skin["coins"]), int(skin["medals"]))
	else:
		button.text = "KUP"
		button.disabled = profile.coins < int(skin["coins"]) or profile.medals < int(skin["medals"])
		button.pressed.connect(func(): _buy(profile.buy_skin(id)))
		price = _price(int(skin["coins"]), int(skin["medals"]))
	_card(swatch, str(skin["name"]), str(skin["desc"]), Control.new(), price, button)


func _armor_card(length: int) -> void:
	var level := profile.armor_level(length)
	var max_level := Upgrades.armor_max(length)
	var name_text: String = ShipMeshFactory.CLASS_NAMES.get(length, "Okręt")
	var button := Button.new()
	var price: Control = null
	if level >= max_level:
		button.text = "MAKS."
		button.disabled = true
	else:
		var cost := Upgrades.armor_cost(length, level + 1)
		button.text = "ULEPSZ"
		button.disabled = profile.coins < cost
		button.pressed.connect(func(): _buy(profile.buy_armor(length)))
		price = _price(cost, 0)
	_card(GameIcon.new(GameIcon.Kind.ARMOR, 40), "%s  ·  %d pola" % [name_text, length], "Płyty: +%d pkt życia" % Upgrades.plates_for(length, level), Pips.new(level, max_level, Palette.ARMOR), price, button)


func _weapon_card(weapon: String) -> void:
	var icon := GameIcon.new(GameIcon.weapon_kind(weapon), 40)
	var button := Button.new()
	var price: Control = null
	var pips: Control
	var color := GameIcon.weapon_color(weapon)
	if not profile.is_unlocked(weapon):
		icon.dim = true
		var lock := GameIcon.new(GameIcon.Kind.LOCK, 18)
		icon.add_child(lock)
		lock.position = Vector2(24, 24)
		var coins := Upgrades.unlock_coins(weapon)
		var medals := Upgrades.unlock_medals(weapon)
		var need_rank := Upgrades.unlock_rank(weapon)
		button.text = "ODBLOKUJ"
		button.disabled = profile.coins < coins or profile.medals < medals or profile.rank() < need_rank
		if profile.rank() < need_rank:
			button.text = "OD: %s" % Career.rank_name(need_rank).to_upper()
			button.tooltip_text = "Wymaga stopnia: %s" % Career.rank_name(need_rank)
		button.pressed.connect(func(): _buy(profile.buy_weapon_unlock(weapon)))
		price = _price(coins, medals)
		pips = Pips.new(0, Upgrades.charge_max(weapon), color)
	else:
		var level := profile.weapon_charges(weapon)
		var max_level := Upgrades.charge_max(weapon)
		pips = Pips.new(level, max_level, color)
		if level >= max_level:
			button.text = "MAKS."
			button.disabled = true
		else:
			var cost := Upgrades.charge_cost(weapon, level + 1)
			button.text = "+1 ŁADUNEK"
			button.disabled = profile.coins < cost
			button.pressed.connect(func(): _buy(profile.buy_weapon_charge(weapon)))
			price = _price(cost, 0)
	_card(icon, Weapons.display_name(weapon), Weapons.description(weapon), pips, price, button)


func _card(icon: Control, title: String, desc: String, pips: Control, price: Control, button: Button) -> void:
	var card := PanelContainer.new()
	var st := UiTheme.panel_box(CARD_BG, CARD_BORDER, 8)
	st.set_content_margin_all(10)
	st.content_margin_left = 12
	card.add_theme_stylebox_override("panel", st)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 3)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 12)
	var name_label := Label.new()
	name_label.text = title
	name_label.theme_type_variation = "Heading"
	name_label.add_theme_font_size_override("font_size", 19)
	name_row.add_child(name_label)
	name_row.add_child(pips)
	text.add_child(name_row)
	var d := Label.new()
	d.text = desc
	d.theme_type_variation = "Mono"
	d.add_theme_font_size_override("font_size", 12)
	d.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(d)
	if price:
		price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(price)
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(150, 40)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.juice(button)
	row.add_child(button)
	_body.add_child(card)


## Cena: ikona monety i liczba, opcjonalnie ikona medalu.
func _price(coins: int, medals: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.add_child(GameIcon.new(GameIcon.Kind.COIN, 20))
	row.add_child(_num(str(coins), GameIcon.GOLD if profile.coins >= coins else Palette.TEXT_MUTED))
	if medals > 0:
		row.add_child(_num(" +", Palette.TEXT_MUTED))
		row.add_child(GameIcon.new(GameIcon.Kind.MEDAL, 20))
		row.add_child(_num(str(medals), Color("#9cc9f0") if profile.medals >= medals else Palette.TEXT_MUTED))
	return row


func _num(text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = "Mono"
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", color)
	return l


func _achievement_card(a: Dictionary) -> Control:
	var unlocked := profile.achievements.has(a["id"])
	var hidden: bool = a["hidden"] and not unlocked
	var card := PanelContainer.new()
	var st := UiTheme.panel_box(Color(0.16, 0.13, 0.06, 0.85) if unlocked else CARD_BG, Color(GameIcon.GOLD, 0.6) if unlocked else CARD_BORDER, 8)
	st.set_content_margin_all(8)
	card.add_theme_stylebox_override("panel", st)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var icon := GameIcon.new(GameIcon.Kind.LOCK if hidden else GameIcon.Kind.STAR, 30)
	icon.dim = not unlocked
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 2)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	var name_label := Label.new()
	name_label.text = "???" if hidden else str(a["name"])
	name_label.add_theme_font_override("font", UiTheme.display(true, 1))
	name_label.add_theme_font_size_override("font_size", 17)
	name_label.add_theme_color_override("font_color", GameIcon.GOLD if unlocked else Palette.TEXT)
	text.add_child(name_label)
	var desc := Label.new()
	desc.text = "Ukryte osiągnięcie." if hidden else str(a["desc"])
	desc.theme_type_variation = "Mono"
	desc.add_theme_font_size_override("font_size", 11)
	desc.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 250
	text.add_child(desc)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	text.add_child(foot)
	if not unlocked and not hidden:
		var target := int(a["target"])
		var bar := ProgressBar.new()
		bar.max_value = target
		bar.value = mini(profile.stat(a["stat"]), target)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(90, 7)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(1, 1, 1, 0.08)
		var fill := StyleBoxFlat.new()
		fill.bg_color = GameIcon.GOLD
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fill)
		foot.add_child(bar)
		foot.add_child(_small("%d/%d" % [int(bar.value), target], Palette.TEXT_MUTED))
	elif unlocked:
		foot.add_child(_small("ZDOBYTE", GameIcon.GOLD))
	foot.add_child(GameIcon.new(GameIcon.Kind.COIN, 14))
	foot.add_child(_small(str(int(a["coins"])), Palette.TEXT_MUTED))
	if int(a["medals"]) > 0:
		foot.add_child(GameIcon.new(GameIcon.Kind.MEDAL, 14))
		foot.add_child(_small(str(int(a["medals"])), Palette.TEXT_MUTED))
	return card


func _small(text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = "Mono"
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", color)
	return l


func _buy(success: bool) -> void:
	if success:
		_note.text = ""
		for id in profile.last_unlocked:
			var a := Achievements.find(id)
			_note.text += "Nowe osiągnięcie: %s (+%d monet)\n" % [a.get("name", id), int(a.get("coins", 0))]
		changed.emit()
		_pop(_wallet_row)
	_rebuild()


## Krótkie „podskoczenie” elementu (portfel po zakupie).
func _pop(node: Control) -> void:
	node.pivot_offset = node.size / 2.0
	node.scale = Vector2.ONE * 1.12
	create_tween().tween_property(node, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _section(text: String, kind: GameIcon.Kind, color: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(GameIcon.new(kind, 22))
	var l := Label.new()
	l.text = text.to_upper()
	l.theme_type_variation = "Heading"
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", color)
	row.add_child(l)
	var line := ColorRect.new()
	line.color = Color(color, 0.35)
	line.custom_minimum_size = Vector2(0, 2)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(line)
	_body.add_child(_spacer(6))
	_body.add_child(row)


func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c


func _muted(text: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = "Mono"
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = WIDTH - 20
	l.text = text
	return l
