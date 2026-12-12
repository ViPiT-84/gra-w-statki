class_name Campaign
extends ColorRect
## Kampania (decyzja 015, wydanie 1.4): lista kontraktów z warunkami, gwiazdkami i blokadą.
## Nakładka w stylu Stoczni. Wybór kontraktu wysyła `contract_chosen`.

signal closed
signal contract_chosen(id: String)

const WIDTH := 820
const CARD_BG := Color(0.07, 0.12, 0.15, 0.82)
const CARD_BORDER := Color(0.32, 0.42, 0.48, 0.55)

var profile: PlayerProfile
var _panel: PanelContainer
var _body: VBoxContainer
var _stars_label: Label
var _tween: Tween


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
	backdrop.rose_center = Vector2(0.88, 0.14)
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
	box.add_child(head)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	titles.add_child(SignalFlags.new("BALTYK"))
	var cap := Label.new()
	cap.text = "KONTRAKTY  ·  KAMPANIA BAŁTYCKA"
	cap.theme_type_variation = "Caption"
	cap.add_theme_color_override("font_color", Palette.ACCENT)
	titles.add_child(cap)
	var title := Label.new()
	title.text = "KAMPANIA"
	title.theme_type_variation = "Title"
	titles.add_child(title)
	var chip := HBoxContainer.new()
	chip.add_theme_constant_override("separation", 8)
	chip.size_flags_vertical = Control.SIZE_SHRINK_END
	chip.add_child(GameIcon.new(GameIcon.Kind.STAR, 28))
	_stars_label = Label.new()
	_stars_label.theme_type_variation = "Mono"
	_stars_label.add_theme_font_size_override("font_size", 22)
	_stars_label.add_theme_color_override("font_color", GameIcon.GOLD)
	chip.add_child(_stars_label)
	head.add_child(chip)
	var note := Label.new()
	note.theme_type_variation = "Mono"
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.text = "Każdy kontrakt to bitwa z własnymi warunkami. Wygrana odblokowuje następny i płaci nagrodę, a każda nowa gwiazdka dodaje %d monet." % Contracts.STAR_COINS
	box.add_child(note)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDTH, 470)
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
	done.text = "WRÓĆ"
	done.focus_mode = Control.FOCUS_NONE
	done.custom_minimum_size.y = 40
	done.pressed.connect(close)
	UiTheme.juice(done)
	box.add_child(done)


func open(p_profile: PlayerProfile) -> void:
	profile = p_profile
	_rebuild()
	if not visible:
		visible = true
		if _tween and _tween.is_valid():
			_tween.kill()
		modulate.a = 0.0
		_tween = create_tween()
		_tween.tween_property(self, "modulate:a", 1.0, 0.18)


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
		_body.remove_child(child)
		child.queue_free()
	_stars_label.text = "%d/%d" % [Contracts.total_stars(profile.contract_stars), Contracts.CAMPAIGN.size() * 3]
	for i in Contracts.CAMPAIGN.size():
		_body.add_child(_card(i, Contracts.CAMPAIGN[i]))


func _card(i: int, c: Dictionary) -> Control:
	var id: String = c["id"]
	var unlocked := Contracts.is_unlocked(id, profile.contract_stars)
	var stars := int(profile.contract_stars.get(id, 0))
	var card := PanelContainer.new()
	var st := UiTheme.panel_box(CARD_BG, Color(GameIcon.GOLD, 0.5) if stars == 3 else CARD_BORDER, 8)
	st.set_content_margin_all(10)
	st.content_margin_left = 14
	card.add_theme_stylebox_override("panel", st)
	card.modulate = Color(1, 1, 1, 1.0 if unlocked else 0.55)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var num := Label.new()
	num.text = "%02d" % (i + 1)
	num.add_theme_font_override("font", UiTheme.display(true, 1))
	num.add_theme_font_size_override("font_size", 30)
	num.add_theme_color_override("font_color", Palette.ACCENT if unlocked else Palette.TEXT_MUTED)
	num.custom_minimum_size.x = 40
	row.add_child(num)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 3)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	text.add_child(name_row)
	var name_label := Label.new()
	name_label.text = str(c["name"])
	name_label.theme_type_variation = "Heading"
	name_label.add_theme_font_size_override("font_size", 19)
	name_row.add_child(name_label)
	for s in 3:
		var icon := GameIcon.new(GameIcon.Kind.STAR, 18)
		icon.dim = s >= stars
		name_row.add_child(icon)
	text.add_child(_line(str(c["brief"]), Palette.TEXT, 12))
	text.add_child(_line(Contracts.conditions(c), Palette.TEXT_MUTED, 11))
	text.add_child(_line(Contracts.star_goals(c), Color(GameIcon.GOLD, 0.8), 11))
	var reward := HBoxContainer.new()
	reward.add_theme_constant_override("separation", 4)
	reward.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reward.add_child(GameIcon.new(GameIcon.Kind.COIN, 18))
	reward.add_child(_line(str(int(c["coins"])), GameIcon.GOLD, 14, false))
	if int(c["medals"]) > 0:
		reward.add_child(GameIcon.new(GameIcon.Kind.MEDAL, 18))
		reward.add_child(_line(str(int(c["medals"])), Color("#9cc9f0"), 14, false))
	if stars > 0:
		reward.modulate.a = 0.4
		reward.tooltip_text = "Nagroda za kontrakt już odebrana. Nowe gwiazdki nadal płacą."
	row.add_child(reward)
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(130, 40)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if unlocked:
		button.text = "WYPŁYŃ" if stars == 0 else "POWTÓRZ"
		button.theme_type_variation = "ActionButton" if stars == 0 else ""
		button.pressed.connect(func():
			close()
			contract_chosen.emit(id))
	else:
		button.text = "ZABLOKOWANY"
		button.disabled = true
		button.tooltip_text = "Wygraj poprzedni kontrakt."
	UiTheme.juice(button)
	row.add_child(button)
	return card


func _line(t: String, col: Color, px: int, wrap := true) -> Label:
	var l := Label.new()
	l.text = t
	l.theme_type_variation = "Mono"
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
