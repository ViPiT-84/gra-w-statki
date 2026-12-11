class_name Hud
extends CanvasLayer
## Interfejs „Mostek okrętu” (decyzja 003), układ wzorowany na grach strategicznych:
## cienki pasek górny, lista floty po lewej, dziennik ostrzału po prawej,
## jeden duży przycisk akcji w prawym dolnym rogu, środek ekranu wolny dla planszy.

signal view_selected(view: CameraRig.View)
signal sound_toggled(enabled: bool)
signal new_game_requested
signal host_requested
signal join_requested(address: String)
signal menu_requested
signal action_pressed
signal randomize_requested
signal clear_requested
signal quit_requested
signal difficulty_selected(difficulty: AiOpponent.Difficulty)
signal ui_clicked
signal volume_changed(value: float)
signal fullscreen_toggled(on: bool)
signal speed_selected(speed: float)
signal camera_mode_selected(mode: int)
signal panels_changed
signal auto_exclude_toggled(on: bool)

const FEED_SHADER := preload("res://assets/shaders/feed_overlay.gdshader")
const SIDE_WIDTH := 280
const LOG_ROWS := 16

var root: Control
var top_bar: Control
var side_left: Control
var side_right: Control
var action_area: Control
var turn_label: Label
var turn_number: Label
var mode_label: Label
var hint_label: Label
var cursor_label: Label
var action_button: Button
var map_button: Button
var diorama_button: Button
var player_card: FleetCard
var enemy_card: FleetCard
var placement_tools: Control
var log_list: VBoxContainer
var notice: PanelContainer
var notice_label: Label
var notice_bar: ColorRect
var feed: Control
var feed_label: Label
var menu: Control
var net_status: Label
var address_edit: LineEdit
var end_screen: Control
var end_title: Label
var end_stats: Label
var end_again: Button
var end_note: Label
var volume_slider: HSlider
var fullscreen_check: CheckButton
var exclude_check: CheckButton
var speed_buttons := {}
var camera_buttons := {}
var fleets_check: CheckButton
var log_check: CheckButton
var hints_check: CheckButton
var show_fleets := true
var show_log := true
var show_hints := true
var _focus := false
var sound_button: Button
var _notice_tween: Tween


static func section_header(text: String) -> Control:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.PANEL_HEADER
	box.border_color = Palette.STEEL_LINE
	box.border_width_bottom = 1
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 7
	box.content_margin_bottom = 7
	panel.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var tick := ColorRect.new()
	tick.color = Palette.ACCENT
	tick.custom_minimum_size = Vector2(3, 14)
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tick)
	var label := Label.new()
	label.text = text.to_upper()
	label.theme_type_variation = "Caption"
	label.add_theme_color_override("font_color", Palette.TEXT)
	row.add_child(label)
	panel.add_child(row)
	return panel


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.build()
	add_child(root)
	_build_feed()
	_build_top_bar()
	_build_left()
	_build_right()
	_build_action()
	_build_notice()
	_build_menu()
	_build_end()
	_wire_click_sounds(root)


func _wire_click_sounds(node: Node) -> void:
	for child in node.get_children():
		if child is BaseButton:
			(child as BaseButton).pressed.connect(func(): ui_clicked.emit())
		_wire_click_sounds(child)


func _steel_panel(bg := Palette.PANEL) -> StyleBoxFlat:
	var b := UiTheme.panel_box(bg, Palette.PANEL_BORDER, 8)
	b.set_content_margin_all(0)
	return b


# ---------- pasek górny ----------

func _build_top_bar() -> void:
	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.custom_minimum_size.y = 46
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#12171bf2")
	style.border_color = Palette.STEEL_LINE
	style.border_width_bottom = 1
	style.content_margin_left = 16
	style.content_margin_right = 10
	bar.add_theme_stylebox_override("panel", style)
	root.add_child(bar)
	top_bar = bar
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	bar.add_child(row)

	var title := Label.new()
	title.text = "STATKI"
	title.add_theme_font_override("font", UiTheme.display(true, 5))
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Palette.TEXT)
	row.add_child(title)
	row.add_child(_vsep())
	mode_label = Label.new()
	mode_label.theme_type_variation = "Caption"
	row.add_child(mode_label)
	turn_number = Label.new()
	turn_number.theme_type_variation = "Mono"
	turn_number.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	row.add_child(turn_number)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	turn_label = Label.new()
	turn_label.add_theme_font_override("font", UiTheme.display(true, 4))
	turn_label.add_theme_font_size_override("font_size", 20)
	row.add_child(turn_label)
	var spacer2 := Control.new()
	spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer2)

	var group := ButtonGroup.new()
	map_button = _toggle("MAPA 2D", group)
	diorama_button = _toggle("IZOMETRIA", group)
	diorama_button.button_pressed = true
	map_button.tooltip_text = "Klawisz 1"
	diorama_button.tooltip_text = "Klawisz 2"
	map_button.pressed.connect(func(): view_selected.emit(CameraRig.View.MAP))
	diorama_button.pressed.connect(func(): view_selected.emit(CameraRig.View.DIORAMA))
	row.add_child(map_button)
	row.add_child(diorama_button)
	row.add_child(_vsep())
	var snd := _plain("DŹWIĘK")
	snd.toggle_mode = true
	snd.button_pressed = true
	snd.toggled.connect(func(on: bool): sound_toggled.emit(on))
	sound_button = snd
	row.add_child(snd)
	row.add_child(_vsep())
	var menu_btn := _plain("MENU")
	menu_btn.pressed.connect(func(): menu_requested.emit())
	row.add_child(menu_btn)


func _vsep() -> Control:
	var r := ColorRect.new()
	r.color = Palette.STEEL_LINE
	r.custom_minimum_size = Vector2(1, 22)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


func _plain(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	return b


func _toggle(text: String, group: ButtonGroup) -> Button:
	var b := _plain(text)
	b.toggle_mode = true
	b.button_group = group
	return b


# ---------- kolumny boczne ----------

func _build_left() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	col.offset_top = 58
	col.offset_left = 12
	col.offset_bottom = -12
	col.custom_minimum_size.x = SIDE_WIDTH
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(col)
	side_left = col
	player_card = FleetCard.new()
	player_card.add_theme_stylebox_override("panel", _steel_panel())
	player_card.setup("Flota własna", true)
	col.add_child(player_card)
	enemy_card = FleetCard.new()
	enemy_card.add_theme_stylebox_override("panel", _steel_panel())
	enemy_card.setup("Flota wroga", false)
	col.add_child(enemy_card)

	var tools := PanelContainer.new()
	tools.add_theme_stylebox_override("panel", _steel_panel())
	var tbox := VBoxContainer.new()
	tbox.add_theme_constant_override("separation", 0)
	tools.add_child(tbox)
	tbox.add_child(section_header("Rozstawienie"))
	var inner := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]:
		inner.add_theme_constant_override("margin_" + s, 12)
	tbox.add_child(inner)
	var ibox := VBoxContainer.new()
	ibox.add_theme_constant_override("separation", 8)
	inner.add_child(ibox)
	var help := Label.new()
	help.text = "Kliknij pole na swojej planszy. R lub prawy przycisk obraca okręt. Okręty nie mogą się stykać."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	help.add_theme_font_size_override("font_size", 14)
	ibox.add_child(help)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var rnd := _plain("LOSUJ")
	rnd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rnd.pressed.connect(func(): randomize_requested.emit())
	row.add_child(rnd)
	var clr := _plain("WYCZYŚĆ")
	clr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clr.pressed.connect(func(): clear_requested.emit())
	row.add_child(clr)
	ibox.add_child(row)
	col.add_child(tools)
	placement_tools = tools


func _build_right() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _steel_panel())
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_top = 58
	panel.offset_right = -12
	panel.offset_left = -12 - SIDE_WIDTH
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	side_right = panel
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)
	box.add_child(section_header("Dziennik ostrzału"))
	var cols := _log_row("TURA", "STRONA", "POLE", "WYNIK", Palette.TEXT_MUTED, true)
	box.add_child(cols)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_bottom", 8)
	box.add_child(m)
	log_list = VBoxContainer.new()
	log_list.add_theme_constant_override("separation", 0)
	log_list.custom_minimum_size.y = 24
	m.add_child(log_list)


func _log_row(turn: String, side: String, cell: String, result: String, color: Color, header := false) -> Control:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 3)
	margin.add_theme_constant_override("margin_bottom", 3)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	margin.add_child(row)
	var widths := [40, 64, 44, 0]
	var texts := [turn, side, cell, result]
	for i in 4:
		var l := Label.new()
		l.text = texts[i]
		if header:
			l.theme_type_variation = "Caption"
			l.add_theme_font_size_override("font_size", 12)
		else:
			l.theme_type_variation = "Mono"
			l.add_theme_font_size_override("font_size", 13)
			l.add_theme_color_override("font_color", color if i == 3 else Palette.TEXT if i == 2 else Palette.TEXT_MUTED)
		if widths[i] > 0:
			l.custom_minimum_size.x = widths[i]
		else:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
	return margin


# ---------- akcja ----------

func _build_action() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_right = -12
	box.offset_bottom = -12
	box.custom_minimum_size.x = SIDE_WIDTH
	box.alignment = BoxContainer.ALIGNMENT_END
	box.add_theme_constant_override("separation", 8)
	root.add_child(box)
	action_area = box
	var target := PanelContainer.new()
	target.add_theme_stylebox_override("panel", _steel_panel())
	var trow := HBoxContainer.new()
	var tm := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]:
		tm.add_theme_constant_override("margin_" + s, 10)
	target.add_child(tm)
	tm.add_child(trow)
	var cap := Label.new()
	cap.text = "CEL"
	cap.theme_type_variation = "Caption"
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_child(cap)
	cursor_label = Label.new()
	cursor_label.theme_type_variation = "Mono"
	cursor_label.add_theme_font_size_override("font_size", 24)
	cursor_label.text = "—"
	trow.add_child(cursor_label)
	box.add_child(target)
	action_button = Button.new()
	action_button.theme_type_variation = "ActionButton"
	action_button.text = "OGNIA"
	action_button.focus_mode = Control.FOCUS_NONE
	action_button.pressed.connect(func(): action_pressed.emit())
	box.add_child(action_button)

	hint_label = Label.new()
	hint_label.theme_type_variation = "Caption"
	hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint_label.offset_bottom = -16
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint_box := StyleBoxFlat.new()
	hint_box.bg_color = Color("#0e1215d0")
	hint_box.content_margin_left = 14
	hint_box.content_margin_right = 14
	hint_box.content_margin_top = 5
	hint_box.content_margin_bottom = 5
	hint_label.add_theme_stylebox_override("normal", hint_box)
	root.add_child(hint_label)


# ---------- powiadomienia ----------

func _build_notice() -> void:
	notice = PanelContainer.new()
	notice.add_theme_stylebox_override("panel", UiTheme.panel_box(Color("#12171bf2"), Palette.PANEL_BORDER, 0))
	notice.set_anchors_preset(Control.PRESET_CENTER_TOP)
	notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
	notice.offset_top = 58
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.modulate.a = 0.0
	root.add_child(notice)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	notice.add_child(row)
	notice_bar = ColorRect.new()
	notice_bar.custom_minimum_size = Vector2(4, 22)
	row.add_child(notice_bar)
	notice_label = Label.new()
	notice_label.add_theme_font_override("font", UiTheme.display(true, 3))
	notice_label.add_theme_font_size_override("font_size", 20)
	row.add_child(notice_label)


func _build_feed() -> void:
	feed = Control.new()
	feed.set_anchors_preset(Control.PRESET_FULL_RECT)
	feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feed.visible = false
	root.add_child(feed)
	var scan := ColorRect.new()
	scan.set_anchors_preset(Control.PRESET_FULL_RECT)
	scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = FEED_SHADER
	mat.set_shader_parameter("tint", Palette.HOLO)
	mat.set_shader_parameter("strength", 0.6)
	scan.material = mat
	feed.add_child(scan)
	var frame := FeedFrame.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feed.add_child(frame)
	feed_label = Label.new()
	feed_label.theme_type_variation = "Mono"
	feed_label.add_theme_color_override("font_color", Palette.HOLO)
	feed_label.position = Vector2(72, 66)
	feed.add_child(feed_label)
	var skip := Label.new()
	skip.theme_type_variation = "Caption"
	skip.text = "SPACJA  POMIŃ     ESC  POMIŃ WSZYSTKIE"
	skip.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	skip.position = Vector2(72, -90)
	skip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	feed.add_child(skip)


# ---------- menu ----------

func _build_menu() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.05, 0.06, 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	menu = shade
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#101519f5")
	style.border_color = Palette.STEEL_LINE
	style.border_width_right = 1
	style.content_margin_left = 48
	style.content_margin_right = 40
	style.content_margin_top = 56
	style.content_margin_bottom = 40
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	panel.custom_minimum_size.x = 500
	shade.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var cap := Label.new()
	cap.text = "BITWA MORSKA  ·  TRYB DOWÓDCY"
	cap.theme_type_variation = "Caption"
	cap.add_theme_color_override("font_color", Palette.ACCENT)
	box.add_child(cap)
	var title := Label.new()
	title.text = "STATKI"
	title.theme_type_variation = "Title"
	box.add_child(title)
	box.add_child(_gap(10))
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 4)
	var tab_group := ButtonGroup.new()
	var game_tab_btn := _toggle("GRA", tab_group)
	var view_tab_btn := _toggle("WIDOK", tab_group)
	game_tab_btn.button_pressed = true
	for b in [game_tab_btn, view_tab_btn]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_row.add_child(b)
	box.add_child(tab_row)
	var game_tab := VBoxContainer.new()
	game_tab.add_theme_constant_override("separation", 10)
	box.add_child(game_tab)
	var view_tab := VBoxContainer.new()
	view_tab.add_theme_constant_override("separation", 10)
	view_tab.visible = false
	box.add_child(view_tab)
	game_tab_btn.pressed.connect(func():
		game_tab.visible = true
		view_tab.visible = false)
	view_tab_btn.pressed.connect(func():
		game_tab.visible = false
		view_tab.visible = true)
	game_tab.add_child(_gap(18))

	game_tab.add_child(_menu_section("Pojedynek z komputerem"))
	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 4)
	var diff_group := ButtonGroup.new()
	var labels := {AiOpponent.Difficulty.EASY: "ŁATWY", AiOpponent.Difficulty.NORMAL: "NORMALNY", AiOpponent.Difficulty.HARD: "TRUDNY"}
	for d in labels:
		var b := _toggle(labels[d], diff_group)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.button_pressed = d == AiOpponent.Difficulty.NORMAL
		b.pressed.connect(func(): difficulty_selected.emit(d))
		diff_row.add_child(b)
	game_tab.add_child(diff_row)
	var play := Button.new()
	play.text = "NOWA BITWA"
	play.theme_type_variation = "ActionButton"
	play.focus_mode = Control.FOCUS_NONE
	play.pressed.connect(func(): new_game_requested.emit())
	game_tab.add_child(play)
	game_tab.add_child(_gap(18))

	game_tab.add_child(_menu_section("Gra sieciowa"))
	var host := _plain("UTWÓRZ GRĘ")
	host.pressed.connect(func(): host_requested.emit())
	game_tab.add_child(host)
	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 4)
	address_edit = LineEdit.new()
	address_edit.placeholder_text = "adres IP przeciwnika"
	address_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_row.add_child(address_edit)
	var join := _plain("DOŁĄCZ")
	join.pressed.connect(func(): join_requested.emit(address_edit.text))
	address_edit.text_submitted.connect(func(t: String): join_requested.emit(t))
	join_row.add_child(join)
	game_tab.add_child(join_row)
	net_status = Label.new()
	net_status.theme_type_variation = "Mono"
	net_status.add_theme_font_size_override("font_size", 13)
	net_status.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	net_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	net_status.text = "LAN lub internet (port UDP %d)." % NetMatch.PORT
	game_tab.add_child(net_status)

	game_tab.add_child(_gap(18))
	game_tab.add_child(_menu_section("Ustawienia"))
	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 12)
	var vol_label := Label.new()
	vol_label.text = "Głośność"
	vol_label.custom_minimum_size.x = 150
	vol_row.add_child(vol_label)
	volume_slider = HSlider.new()
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	volume_slider.focus_mode = Control.FOCUS_NONE
	volume_slider.value_changed.connect(func(v: float): volume_changed.emit(v))
	vol_row.add_child(volume_slider)
	game_tab.add_child(vol_row)
	fullscreen_check = CheckButton.new()
	fullscreen_check.text = "Pełny ekran"
	fullscreen_check.focus_mode = Control.FOCUS_NONE
	fullscreen_check.toggled.connect(func(on: bool): fullscreen_toggled.emit(on))
	game_tab.add_child(fullscreen_check)
	exclude_check = CheckButton.new()
	exclude_check.text = "Wykluczaj pola wokół zatopionych"
	exclude_check.focus_mode = Control.FOCUS_NONE
	exclude_check.toggled.connect(func(on: bool): auto_exclude_toggled.emit(on))
	game_tab.add_child(exclude_check)


	# ---- zakładka WIDOK: co pokazuje interfejs i jak wygląda strzał ----
	view_tab.add_child(_gap(8))
	view_tab.add_child(_menu_section("Kamera dowódcy"))
	var cam_row := HBoxContainer.new()
	cam_row.add_theme_constant_override("separation", 4)
	var cam_group := ButtonGroup.new()
	var cam_labels := {AttackDirector.CameraMode.ALWAYS: "KAŻDY STRZAŁ", AttackDirector.CameraMode.HITS_ONLY: "TYLKO TRAFIENIA", AttackDirector.CameraMode.OFF: "WYŁĄCZONA"}
	for m in cam_labels:
		var b := _toggle(cam_labels[m], cam_group)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): camera_mode_selected.emit(m))
		camera_buttons[m] = b
		cam_row.add_child(b)
	view_tab.add_child(cam_row)
	var speed_row := HBoxContainer.new()
	speed_row.add_theme_constant_override("separation", 4)
	var speed_label := Label.new()
	speed_label.text = "Tempo animacji"
	speed_label.custom_minimum_size.x = 150
	speed_row.add_child(speed_label)
	var speed_group := ButtonGroup.new()
	for sp in [1.0, 1.5, 2.0]:
		var b := _toggle(("%.1f×" % sp).replace(".0×", "×").replace(".", ","), speed_group)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): speed_selected.emit(sp))
		speed_buttons[sp] = b
		speed_row.add_child(b)
	view_tab.add_child(speed_row)
	view_tab.add_child(_gap(8))
	view_tab.add_child(_menu_section("Panele w bitwie"))
	fleets_check = _panel_check("Stan obu flot", func(on: bool): show_fleets = on)
	view_tab.add_child(fleets_check)
	log_check = _panel_check("Dziennik ostrzału", func(on: bool): show_log = on)
	view_tab.add_child(log_check)
	hints_check = _panel_check("Podpowiedzi sterowania", func(on: bool): show_hints = on)
	view_tab.add_child(hints_check)
	var tab_hint := Label.new()
	tab_hint.theme_type_variation = "Mono"
	tab_hint.add_theme_font_size_override("font_size", 12)
	tab_hint.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	tab_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tab_hint.text = "W bitwie klawisz Tab chowa i przywraca panele boczne."
	view_tab.add_child(tab_hint)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	var quit := _plain("WYJŚCIE")
	quit.pressed.connect(func(): quit_requested.emit())
	box.add_child(quit)
	var keys := Label.new()
	keys.theme_type_variation = "Mono"
	keys.add_theme_font_size_override("font_size", 12)
	keys.add_theme_color_override("font_color", Palette.HOLO_DIM)
	keys.text = "1/2 widok · strzałki + Enter celowanie · R obrót · Tab panele"
	box.add_child(keys)


func _panel_check(text: String, apply: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = true
	c.focus_mode = Control.FOCUS_NONE
	c.toggled.connect(func(on: bool):
		apply.call(on)
		_refresh_layout()
		panels_changed.emit())
	return c


func _menu_section(text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := Label.new()
	l.text = text.to_upper()
	l.theme_type_variation = "Caption"
	row.add_child(l)
	var line := ColorRect.new()
	line.color = Palette.STEEL_LINE
	line.custom_minimum_size.y = 1
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(line)
	return row


func _build_end() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.04, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	end_screen = shade
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var panel := PanelContainer.new()
	var style := UiTheme.panel_box(Color("#101519f5"), Palette.STEEL_LINE, 12)
	style.set_content_margin_all(36)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size.x = 440
	panel.add_child(box)
	var cap := Label.new()
	cap.text = "RAPORT Z BITWY"
	cap.theme_type_variation = "Caption"
	cap.add_theme_color_override("font_color", Palette.ACCENT)
	box.add_child(cap)
	end_title = Label.new()
	end_title.theme_type_variation = "Title"
	end_title.add_theme_font_size_override("font_size", 60)
	box.add_child(end_title)
	end_stats = Label.new()
	end_stats.theme_type_variation = "Mono"
	end_stats.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	box.add_child(end_stats)
	end_note = Label.new()
	end_note.theme_type_variation = "Caption"
	end_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_note.custom_minimum_size.x = 440
	box.add_child(end_note)
	box.add_child(_gap(8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var again := Button.new()
	again.text = "JESZCZE RAZ"
	again.theme_type_variation = "ActionButton"
	again.focus_mode = Control.FOCUS_NONE
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again.pressed.connect(func(): new_game_requested.emit())
	end_again = again
	row.add_child(again)
	var to_menu := _plain("MENU")
	to_menu.pressed.connect(func(): menu_requested.emit())
	row.add_child(to_menu)
	box.add_child(row)
	end_screen.visible = false


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c


# ---------- API ----------

func show_menu(on: bool) -> void:
	menu.visible = on
	_refresh_layout()


## Jedno miejsce, które decyduje, co widać w bitwie (menu, ujęcie kamery, zakładka Widok, Tab).
func _refresh_layout() -> void:
	var battle := not menu.visible and not feed.visible
	var placing := placement_tools.visible
	top_bar.visible = battle
	action_area.visible = battle
	var fleets := show_fleets and not _focus
	player_card.visible = fleets or placing
	enemy_card.visible = fleets and not placing
	side_left.visible = battle and (fleets or placing)
	side_right.visible = battle and show_log and not _focus
	hint_label.visible = battle and show_hints


func toggle_focus() -> void:
	_focus = not _focus
	_refresh_layout()


func set_placement(on: bool, placed: int) -> void:
	placement_tools.visible = on
	if on:
		player_card.set_placing(placed)
	_refresh_layout()


func set_mode(text: String) -> void:
	mode_label.text = text.to_upper()


func set_turn(text: String, mine: bool) -> void:
	turn_label.text = text.to_upper()
	turn_label.add_theme_color_override("font_color", Palette.ACCENT if mine else Palette.TEXT_MUTED)


func set_turn_number(n: int) -> void:
	turn_number.text = "TURA %02d" % n if n > 0 else ""


func set_hint(text: String) -> void:
	hint_label.text = text
	hint_label.self_modulate.a = 1.0 if text != "" else 0.0


func set_cursor(text: String) -> void:
	cursor_label.text = text if text != "" else "—"


func set_action(text: String, enabled: bool) -> void:
	action_button.text = text
	action_button.disabled = not enabled


func set_net_status(text: String) -> void:
	net_status.text = text


func set_view_buttons(view: CameraRig.View) -> void:
	map_button.set_pressed_no_signal(view == CameraRig.View.MAP)
	diorama_button.set_pressed_no_signal(view == CameraRig.View.DIORAMA)


func clear_log() -> void:
	for c in log_list.get_children():
		c.queue_free()


func add_log(turn: int, mine: bool, cell: String, result: BoardModel.ShotResult) -> void:
	var texts := {BoardModel.ShotResult.MISS: "PUDŁO", BoardModel.ShotResult.HIT: "TRAFIONY", BoardModel.ShotResult.SUNK: "ZATOPIONY"}
	var colors := {BoardModel.ShotResult.MISS: Palette.MISS, BoardModel.ShotResult.HIT: Palette.HIT, BoardModel.ShotResult.SUNK: Palette.SUNK}
	var row := _log_row("%02d" % turn, "MY" if mine else "WRÓG", cell, texts[result], colors[result])
	log_list.add_child(row)
	log_list.move_child(row, 0)
	while log_list.get_child_count() > LOG_ROWS:
		var last := log_list.get_child(log_list.get_child_count() - 1)
		log_list.remove_child(last)
		last.queue_free()


func show_end(won: bool, stats: String) -> void:
	end_screen.visible = true
	end_title.text = "ZWYCIĘSTWO" if won else "PORAŻKA"
	end_title.add_theme_color_override("font_color", Palette.TEXT if won else Palette.SUNK)
	end_stats.text = stats


func set_end_note(text: String, color: Color) -> void:
	end_note.text = text
	end_note.visible = text != ""
	end_note.add_theme_color_override("font_color", color)


## Ustawia kontrolki ustawień bez wysyłania sygnałów (np. po wczytaniu pliku).
func apply_settings(settings: GameSettings) -> void:
	volume_slider.set_value_no_signal(settings.volume)
	fullscreen_check.set_pressed_no_signal(settings.fullscreen)
	exclude_check.set_pressed_no_signal(settings.auto_exclude)
	sound_button.set_pressed_no_signal(settings.sound_on)
	for sp in speed_buttons:
		(speed_buttons[sp] as Button).set_pressed_no_signal(is_equal_approx(sp, settings.anim_speed))
	for m in camera_buttons:
		(camera_buttons[m] as Button).set_pressed_no_signal(m == settings.camera_mode)
	show_fleets = settings.show_fleets
	show_log = settings.show_log
	show_hints = settings.show_hints
	fleets_check.set_pressed_no_signal(show_fleets)
	log_check.set_pressed_no_signal(show_log)
	hints_check.set_pressed_no_signal(show_hints)
	_refresh_layout()


func set_again_visible(on: bool) -> void:
	end_again.visible = on


func hide_end() -> void:
	end_screen.visible = false


func show_feed(on: bool, text := "") -> void:
	feed.visible = on
	feed_label.text = text
	_refresh_layout()


func flash_toast(text: String, color: Color) -> void:
	notice_label.text = text.to_upper()
	notice_label.add_theme_color_override("font_color", Palette.TEXT)
	notice_bar.color = color
	if _notice_tween:
		_notice_tween.kill()
	notice.modulate.a = 0.0
	_notice_tween = create_tween()
	_notice_tween.tween_property(notice, "modulate:a", 1.0, 0.12)
	_notice_tween.tween_interval(1.6)
	_notice_tween.tween_property(notice, "modulate:a", 0.0, 0.4)
