class_name WhatsNewPanel
extends ColorRect
## Okno „Co nowego w 2.0” (decyzja 015): karta z nowościami z całej drogi 1.1–2.0.

signal closed

const WIDTH := 760
const CARD_BG := Color(0.07, 0.12, 0.15, 0.82)
const CARD_BORDER := Color(0.32, 0.42, 0.48, 0.55)


func _init() -> void:
	color = Color(0.02, 0.03, 0.04, 0.72)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var style := UiTheme.panel_box(Color(0, 0, 0, 0), Palette.STEEL_LINE, 12)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	var backdrop := ChartBackdrop.new()
	add_child(backdrop)
	move_child(backdrop, 0)
	backdrop.follow = panel
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(WIDTH, 0)
	panel.add_child(box)
	box.add_child(SignalFlags.new("NEW"))
	var cap := Label.new()
	cap.text = "WERSJA %s  ·  EDYCJA PREMIUM" % WhatsNew.VERSION
	cap.theme_type_variation = "Caption"
	cap.add_theme_color_override("font_color", Palette.ACCENT)
	box.add_child(cap)
	var title := Label.new()
	title.text = "CO NOWEGO NA POKŁADZIE"
	title.theme_type_variation = "Title"
	box.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for item in WhatsNew.ITEMS:
		grid.add_child(_card(item))
	var done := Button.new()
	done.text = "DO BOJU!"
	done.focus_mode = Control.FOCUS_NONE
	done.custom_minimum_size.y = 40
	done.pressed.connect(close)
	UiTheme.juice(done)
	box.add_child(done)


func open() -> void:
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)


func close() -> void:
	if visible:
		visible = false
		closed.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func _card(item: Dictionary) -> Control:
	var card := PanelContainer.new()
	var st := UiTheme.panel_box(CARD_BG, CARD_BORDER, 6)
	st.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", st)
	card.custom_minimum_size.x = (WIDTH - 8) / 2.0
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var icon := GameIcon.new(GameIcon.Kind.get(str(item["icon"]), GameIcon.Kind.STAR), 28)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var t := Label.new()
	t.text = str(item["title"])
	t.add_theme_font_override("font", UiTheme.display(true, 1))
	t.add_theme_font_size_override("font_size", 17)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var v := Label.new()
	v.text = str(item["since"])
	v.theme_type_variation = "Caption"
	v.add_theme_font_size_override("font_size", 10)
	v.add_theme_color_override("font_color", GameIcon.GOLD)
	head.add_child(v)
	var d := Label.new()
	d.text = str(item["text"])
	d.theme_type_variation = "Mono"
	d.add_theme_font_size_override("font_size", 12)
	d.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = WIDTH / 2.0 - 70
	col.add_child(d)
	return card
