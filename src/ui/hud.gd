class_name Hud
extends CanvasLayer
## Cały interfejs gry. Tylko trzy rzeczy stale na ekranie: tura, flota i ostatni wynik.

signal view_selected(view: CameraRig.View)
signal speed_toggled
signal cinematic_toggled(enabled: bool)
signal new_game_requested
signal start_battle_requested
signal randomize_requested
signal clear_requested
signal quit_requested
signal difficulty_selected(difficulty: AiOpponent.Difficulty)
signal sound_toggled(enabled: bool)
signal ui_clicked

const FEED_SHADER := preload("res://assets/shaders/feed_overlay.gdshader")

var root: Control
var turn_label: Label
var hint_label: Label
var cursor_label: Label
var toast: Label
var speed_button: Button
var cinematic_button: Button
var map_button: Button
var diorama_button: Button
var player_card: FleetCard
var enemy_card: FleetCard
var top_bar: Control
var bottom_bar: Control
var feed: Control
var feed_label: Label
var menu: Control
var placement: Control
var placement_info: Label
var start_button: Button
var end_screen: Control
var end_title: Label
var end_stats: Label
var _toast_tween: Tween


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.build()
	add_child(root)
	_build_feed()
	_build_top_bar()
	_build_bottom()
	_build_toast()
	_build_menu()
	_build_placement()
	_build_end()
	_wire_click_sounds(root)


func _wire_click_sounds(node: Node) -> void:
	for child in node.get_children():
		if child is BaseButton:
			(child as BaseButton).pressed.connect(func(): ui_clicked.emit())
		_wire_click_sounds(child)


# ---------- budowa ----------

func _build_top_bar() -> void:
	var bar := MarginContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	for side in ["left", "right", "top"]:
		bar.add_theme_constant_override("margin_" + side, 24)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar)
	top_bar = bar
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(row)

	var status := PanelContainer.new()
	var status_box := VBoxContainer.new()
	status_box.add_theme_constant_override("separation", 2)
	status.add_child(status_box)
	var caption := Label.new()
	caption.text = "STÓŁ OPERACYJNY · ADMIRALICJA"
	caption.theme_type_variation = "Caption"
	status_box.add_child(caption)
	turn_label = Label.new()
	turn_label.theme_type_variation = "Heading"
	turn_label.custom_minimum_size.x = 340
	status_box.add_child(turn_label)
	row.add_child(status)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)

	var views := PanelContainer.new()
	var vbox := HBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	views.add_child(vbox)
	var group := ButtonGroup.new()
	map_button = _toggle("Mapa 2D  ·  1", group)
	diorama_button = _toggle("Diorama  ·  2", group)
	diorama_button.button_pressed = true
	map_button.pressed.connect(func(): view_selected.emit(CameraRig.View.MAP))
	diorama_button.pressed.connect(func(): view_selected.emit(CameraRig.View.DIORAMA))
	vbox.add_child(map_button)
	vbox.add_child(diorama_button)
	row.add_child(views)

	var spacer2 := spacer.duplicate()
	row.add_child(spacer2)

	var opts := PanelContainer.new()
	var obox := HBoxContainer.new()
	obox.add_theme_constant_override("separation", 6)
	opts.add_child(obox)
	speed_button = Button.new()
	speed_button.focus_mode = Control.FOCUS_NONE
	speed_button.text = "Tempo 1×"
	speed_button.tooltip_text = "Szybkość sekwencji strzału"
	speed_button.pressed.connect(func(): speed_toggled.emit())
	obox.add_child(speed_button)
	cinematic_button = Button.new()
	cinematic_button.focus_mode = Control.FOCUS_NONE
	cinematic_button.toggle_mode = true
	cinematic_button.button_pressed = true
	cinematic_button.text = "Kamera dowódcy: wł."
	cinematic_button.toggled.connect(func(on: bool):
		cinematic_button.text = "Kamera dowódcy: wł." if on else "Kamera dowódcy: wył."
		cinematic_toggled.emit(on))
	obox.add_child(cinematic_button)
	var sound_button := Button.new()
	sound_button.focus_mode = Control.FOCUS_NONE
	sound_button.toggle_mode = true
	sound_button.button_pressed = true
	sound_button.text = "Dźwięk: wł."
	sound_button.toggled.connect(func(on: bool):
		sound_button.text = "Dźwięk: wł." if on else "Dźwięk: wył."
		sound_toggled.emit(on))
	obox.add_child(sound_button)
	row.add_child(opts)


func _toggle(text: String, group: ButtonGroup) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = group
	b.focus_mode = Control.FOCUS_NONE
	return b


func _build_bottom() -> void:
	var bar := MarginContainer.new()
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for side in ["left", "right", "bottom"]:
		bar.add_theme_constant_override("margin_" + side, 24)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar)
	bottom_bar = bar
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(row)
	player_card = FleetCard.new()
	player_card.setup("TWOJA FLOTA", Palette.OWN_SHIP)
	row.add_child(player_card)

	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.alignment = BoxContainer.ALIGNMENT_END
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cursor_label = Label.new()
	cursor_label.theme_type_variation = "Mono"
	cursor_label.add_theme_font_size_override("font_size", 28)
	cursor_label.add_theme_color_override("font_color", Palette.HOLO)
	cursor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	middle.add_child(cursor_label)
	hint_label = Label.new()
	hint_label.theme_type_variation = "Caption"
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	middle.add_child(hint_label)
	row.add_child(middle)

	enemy_card = FleetCard.new()
	enemy_card.setup("FLOTA WROGA", Palette.HOLO)
	row.add_child(enemy_card)


func _build_toast() -> void:
	toast = Label.new()
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.position.y = 150
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_font_override("font", UiTheme.font(800))
	toast.add_theme_font_size_override("font_size", 52)
	toast.add_theme_constant_override("outline_size", 10)
	toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	toast.modulate.a = 0.0
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast)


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
	skip.text = "SPACJA  pomiń     ESC  pomiń wszystkie"
	skip.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	skip.position = Vector2(72, -90)
	skip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	feed.add_child(skip)


func _overlay() -> PanelContainer:
	var dim := ColorRect.new()
	dim.color = Color(Palette.ROOM, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := PanelContainer.new()
	var box := UiTheme.panel_box(Color("#0c1620f2"), Palette.HOLO_DIM, 14)
	box.set_content_margin_all(36)
	panel.add_theme_stylebox_override("panel", box)
	center.add_child(panel)
	panel.set_meta("overlay", dim)
	return panel


func _build_menu() -> void:
	var panel := _overlay()
	menu = panel.get_meta("overlay")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size.x = 460
	panel.add_child(box)
	var cap := Label.new()
	cap.text = "STÓŁ OPERACYJNY ADMIRALICJI"
	cap.theme_type_variation = "Caption"
	cap.add_theme_color_override("font_color", Palette.HOLO)
	box.add_child(cap)
	var title := Label.new()
	title.text = "Statki"
	title.theme_type_variation = "Title"
	box.add_child(title)
	var sub := Label.new()
	sub.text = "Rozstaw flotę na mapie, przełączaj się między mapą a dioramą i prowadź ostrzał z kamery dowódcy."
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	box.add_child(sub)
	box.add_child(_gap(6))
	var diff_cap := Label.new()
	diff_cap.text = "POZIOM PRZECIWNIKA"
	diff_cap.theme_type_variation = "Caption"
	box.add_child(diff_cap)
	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 6)
	var diff_group := ButtonGroup.new()
	var labels := {AiOpponent.Difficulty.EASY: "Łatwy", AiOpponent.Difficulty.NORMAL: "Normalny", AiOpponent.Difficulty.HARD: "Trudny"}
	for d in labels:
		var b := _toggle(labels[d], diff_group)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.button_pressed = d == AiOpponent.Difficulty.NORMAL
		b.pressed.connect(func(): difficulty_selected.emit(d))
		diff_row.add_child(b)
	box.add_child(diff_row)
	var diff_hint := Label.new()
	diff_hint.theme_type_variation = "Caption"
	diff_hint.text = "Trudny liczy mapę prawdopodobieństwa wszystkich możliwych ułożeń twojej floty."
	diff_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(diff_hint)
	box.add_child(_gap(10))
	var play := Button.new()
	play.text = "Nowa bitwa"
	play.pressed.connect(func(): new_game_requested.emit())
	box.add_child(play)
	var quit := Button.new()
	quit.text = "Wyjście"
	quit.pressed.connect(func(): quit_requested.emit())
	box.add_child(quit)
	box.add_child(_gap(6))
	var keys := Label.new()
	keys.theme_type_variation = "Caption"
	keys.text = "1/2 widok · strzałki i Enter celowanie · R obrót · Ctrl +/− skala interfejsu"
	box.add_child(keys)
	play.call_deferred("grab_focus")


func _build_placement() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.position.x -= 24
	root.add_child(panel)
	placement = panel
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size.x = 280
	panel.add_child(box)
	var cap := Label.new()
	cap.text = "ROZSTAWIENIE FLOTY"
	cap.theme_type_variation = "Caption"
	cap.add_theme_color_override("font_color", Palette.HOLO)
	box.add_child(cap)
	placement_info = Label.new()
	placement_info.theme_type_variation = "Heading"
	placement_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(placement_info)
	var help := Label.new()
	help.text = "Kliknij pole na swojej mapie.\nR lub prawy przycisk obraca statek.\nStatki nie mogą się stykać."
	help.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	box.add_child(help)
	var rnd := Button.new()
	rnd.text = "Rozstaw losowo"
	rnd.focus_mode = Control.FOCUS_NONE
	rnd.pressed.connect(func(): randomize_requested.emit())
	box.add_child(rnd)
	var clr := Button.new()
	clr.text = "Wyczyść"
	clr.focus_mode = Control.FOCUS_NONE
	clr.pressed.connect(func(): clear_requested.emit())
	box.add_child(clr)
	start_button = Button.new()
	start_button.text = "Rozpocznij bitwę"
	start_button.focus_mode = Control.FOCUS_NONE
	start_button.pressed.connect(func(): start_battle_requested.emit())
	var go := UiTheme.panel_box(Palette.HOLO_DIM, Palette.HOLO, 8)
	go.set_content_margin_all(12)
	go.shadow_size = 0
	start_button.add_theme_stylebox_override("normal", go)
	box.add_child(start_button)
	placement.visible = false


func _build_end() -> void:
	var panel := _overlay()
	end_screen = panel.get_meta("overlay")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size.x = 420
	panel.add_child(box)
	end_title = Label.new()
	end_title.theme_type_variation = "Title"
	box.add_child(end_title)
	end_stats = Label.new()
	end_stats.theme_type_variation = "Mono"
	end_stats.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	box.add_child(end_stats)
	box.add_child(_gap(8))
	var again := Button.new()
	again.text = "Jeszcze raz"
	again.pressed.connect(func(): new_game_requested.emit())
	box.add_child(again)
	end_screen.visible = false


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c


# ---------- API ----------

func show_menu(on: bool) -> void:
	menu.visible = on


func show_placement(on: bool, remaining: Array = []) -> void:
	placement.visible = on
	if on:
		if remaining.is_empty():
			placement_info.text = "Flota gotowa do boju."
		else:
			var names := {4: "czteromasztowiec", 3: "trójmasztowiec", 2: "dwumasztowiec", 1: "jednomasztowiec"}
			placement_info.text = "Ustaw: %s (%d pola)\nZostało statków: %d" % [names[remaining[0]], remaining[0], remaining.size()]
		start_button.disabled = not remaining.is_empty()


func show_end(won: bool, shots: int, hits: int, difficulty_name := "") -> void:
	end_screen.visible = true
	end_title.text = "Zwycięstwo" if won else "Porażka"
	end_title.add_theme_color_override("font_color", Palette.HOLO if won else Palette.SUNK)
	var acc := 0.0 if shots == 0 else 100.0 * hits / shots
	end_stats.text = "Przeciwnik: %s\nStrzały: %d\nTrafienia: %d\nCelność: %.0f%%" % [difficulty_name, shots, hits, acc]


func hide_end() -> void:
	end_screen.visible = false


func set_turn(text: String) -> void:
	turn_label.text = text


func set_hint(text: String) -> void:
	hint_label.text = text


func set_cursor(text: String) -> void:
	cursor_label.text = text


func set_view_buttons(view: CameraRig.View) -> void:
	map_button.set_pressed_no_signal(view == CameraRig.View.MAP)
	diorama_button.set_pressed_no_signal(view == CameraRig.View.DIORAMA)


func show_feed(on: bool, text := "") -> void:
	feed.visible = on
	feed_label.text = text
	top_bar.visible = not on
	bottom_bar.visible = not on


func flash_toast(text: String, color: Color) -> void:
	toast.text = text
	toast.add_theme_color_override("font_color", color)
	if _toast_tween:
		_toast_tween.kill()
	toast.modulate.a = 0.0
	toast.scale = Vector2(1.15, 1.15)
	toast.pivot_offset = toast.size * 0.5
	_toast_tween = create_tween()
	_toast_tween.tween_property(toast, "modulate:a", 1.0, 0.12)
	_toast_tween.parallel().tween_property(toast, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_interval(1.0)
	_toast_tween.tween_property(toast, "modulate:a", 0.0, 0.35)
