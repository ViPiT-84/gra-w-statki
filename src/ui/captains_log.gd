class_name CaptainsLog
extends ColorRect
## Dziennik kapitana (wydanie 1.7): statystyki kariery i ostatnie partie z powtórką.

signal closed
signal replay_chosen(index: int)

const WIDTH := 820
const CARD_BG := Color(0.07, 0.12, 0.15, 0.82)
const CARD_BORDER := Color(0.32, 0.42, 0.48, 0.55)
const MODE_NAMES := ["Szybka gra", "Rejs", "Sieć"]
const LEVELS := ["łatwy", "normalny", "trudny"]

var _body: VBoxContainer
var _stats: GridContainer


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
	box.add_child(SignalFlags.new("LOG"))
	var cap := Label.new()
	cap.text = "STATYSTYKI  ·  OSTATNIE BITWY  ·  POWTÓRKI"
	cap.theme_type_variation = "Caption"
	cap.add_theme_color_override("font_color", Palette.ACCENT)
	box.add_child(cap)
	var title := Label.new()
	title.text = "DZIENNIK KAPITANA"
	title.theme_type_variation = "Title"
	box.add_child(title)
	_stats = GridContainer.new()
	_stats.columns = 4
	_stats.add_theme_constant_override("h_separation", 8)
	_stats.add_theme_constant_override("v_separation", 8)
	box.add_child(_stats)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDTH, 360)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 12)
	scroll.add_child(pad)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 6)
	pad.add_child(_body)
	var done := Button.new()
	done.text = "WRÓĆ"
	done.focus_mode = Control.FOCUS_NONE
	done.custom_minimum_size.y = 40
	done.pressed.connect(close)
	UiTheme.juice(done)
	box.add_child(done)


func open(profile: PlayerProfile, records: Array) -> void:
	for c in _stats.get_children():
		_stats.remove_child(c)
		c.queue_free()
	var games := profile.stat("games")
	var wins := profile.stat("wins")
	var sm := MatchHistory.summary(records)
	_tile("PARTIE", str(games))
	_tile("WYGRANE", "%d  (%d%%)" % [wins, 0 if games == 0 else roundi(100.0 * wins / games)])
	_tile("ZATOPIONE OKRĘTY", str(profile.stat("sunk")))
	_tile("STOPIEŃ", Career.rank_name(profile.rank()))
	_tile("NAJLEPSZA CELNOŚĆ", "%d%%" % sm["best_accuracy"] if records.size() > 0 else "–")
	_tile("NAJSZYBSZA WYGRANA", "%d strzałów" % sm["fastest_win"] if sm["fastest_win"] > 0 else "–")
	_tile("GWIAZDKI KAMPANII", "%d/%d" % [Contracts.total_stars(profile.contract_stars), Contracts.CAMPAIGN.size() * 3])
	_tile("PANCERZ WYTRZYMAŁ", "%d razy" % profile.stat("armor_absorbed"))
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	if records.is_empty():
		_body.add_child(_label("Brak zapisanych bitew. Każda partia z komputerem trafia do dziennika i można ją obejrzeć jeszcze raz.", Palette.TEXT_MUTED, 13))
	for i in records.size():
		_body.add_child(_row(i, records[i]))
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


func _tile(caption: String, value: String) -> void:
	var tile := PanelContainer.new()
	var st := UiTheme.panel_box(CARD_BG, CARD_BORDER, 6)
	st.set_content_margin_all(8)
	tile.add_theme_stylebox_override("panel", st)
	tile.custom_minimum_size.x = (WIDTH - 24) / 4.0
	var col := VBoxContainer.new()
	tile.add_child(col)
	var c := Label.new()
	c.text = caption
	c.theme_type_variation = "Caption"
	c.add_theme_font_size_override("font_size", 10)
	c.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	col.add_child(c)
	var v := Label.new()
	v.text = value
	v.add_theme_font_override("font", UiTheme.display(true, 1))
	v.add_theme_font_size_override("font_size", 20)
	v.add_theme_color_override("font_color", GameIcon.GOLD)
	col.add_child(v)
	_stats.add_child(tile)


func _row(i: int, r: Dictionary) -> Control:
	var card := PanelContainer.new()
	var won := bool(r.get("won", false))
	var st := UiTheme.panel_box(CARD_BG, Color(GameIcon.GOLD, 0.45) if won else CARD_BORDER, 6)
	st.set_content_margin_all(8)
	st.content_margin_left = 12
	card.add_theme_stylebox_override("panel", st)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var result := _label("ZWYCIĘSTWO" if won else "PORAŻKA", GameIcon.GOLD if won else Palette.SUNK, 17)
	result.add_theme_font_override("font", UiTheme.display(true, 1))
	result.custom_minimum_size.x = 120
	row.add_child(result)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var mode: String = MODE_NAMES[clampi(int(r.get("mode", 0)), 0, 2)]
	var contract := Contracts.find(str(r.get("contract", "")))
	if not contract.is_empty():
		mode = "Kontrakt: " + str(contract["name"])
	info.add_child(_label("%s  ·  poziom %s" % [mode, LEVELS[clampi(int(r.get("difficulty", 1)), 0, 2)]], Palette.TEXT, 13))
	info.add_child(_label("%s  ·  tury %d  ·  strzały %d  ·  celność %d%%  ·  zatopione %d, stracone %d" % [str(r.get("date", "")).replace("T", " ").left(16), int(r.get("turns", 0)), int(r.get("shots", 0)), int(r.get("accuracy", 0)), int(r.get("sunk", 0)), int(r.get("lost", 0))], Palette.TEXT_MUTED, 11))
	var b := Button.new()
	b.text = "POWTÓRKA"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(130, 36)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.tooltip_text = "Obejrzyj tę bitwę jeszcze raz z kamerą dowódcy."
	b.pressed.connect(func():
		close()
		replay_chosen.emit(i))
	UiTheme.juice(b)
	row.add_child(b)
	return card


func _label(t: String, col: Color, px: int) -> Label:
	var l := Label.new()
	l.text = t
	l.theme_type_variation = "Mono"
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
