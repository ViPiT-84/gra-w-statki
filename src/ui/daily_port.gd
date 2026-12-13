class_name DailyPort
extends ColorRect
## Port co dzień (wydanie 2.5, decyzja 020): siedem dni nagród z serią, skrzynia siódmego
## dnia i wejście do zagadki floty dnia. Nakładka w stylu Kampanii.

signal closed
## Gracz odebrał nagrodę: game.gd zapisuje profil i puszcza monety z kafelka do portfela.
signal claim_requested
signal puzzle_requested

const TILE := Vector2(104, 132)

var profile: PlayerProfile
var today := ""
var _panel: PanelContainer
var _tiles: HBoxContainer
var _claim: Button
var _note: Label
var _puzzle_button: Button
var _tween: Tween
var _tile_nodes: Array[PanelContainer] = []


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
	backdrop.rose_center = Vector2(0.9, 0.16)
	backdrop.rose_radius = 100.0
	add_child(backdrop)
	move_child(backdrop, 0)
	backdrop.follow = _panel
	center.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_panel.add_child(box)
	box.add_child(SignalFlags.new("PORT"))
	var cap := Label.new()
	cap.text = "NAGRODA DNIA  ·  ZAGADKA FLOTY"
	cap.theme_type_variation = "Caption"
	cap.add_theme_color_override("font_color", Palette.ACCENT)
	box.add_child(cap)
	var title := Label.new()
	title.text = "PORT"
	title.theme_type_variation = "Title"
	box.add_child(title)
	var intro := Label.new()
	intro.theme_type_variation = "Mono"
	intro.add_theme_font_size_override("font_size", 13)
	intro.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	intro.text = "Zajrzyj do portu codziennie. Każdy kolejny dzień płaci więcej, a siódmy to skrzynia.\nPrzerwa niczego nie zabiera, seria zaczyna się tylko od nowa."
	box.add_child(intro)
	_tiles = HBoxContainer.new()
	_tiles.add_theme_constant_override("separation", 8)
	box.add_child(_tiles)
	_claim = Button.new()
	_claim.theme_type_variation = "ActionButton"
	_claim.focus_mode = Control.FOCUS_NONE
	_claim.pressed.connect(func(): claim_requested.emit())
	box.add_child(_claim)
	_note = Label.new()
	_note.theme_type_variation = "Mono"
	_note.add_theme_font_size_override("font_size", 13)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_note)
	box.add_child(_gap(4))
	_puzzle_button = Button.new()
	_puzzle_button.focus_mode = Control.FOCUS_NONE
	_puzzle_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_puzzle_button.custom_minimum_size.y = 44
	UiTheme.with_icon(_puzzle_button, GameIcon.Kind.SONAR, 22)
	_puzzle_button.pressed.connect(func(): puzzle_requested.emit())
	UiTheme.juice(_puzzle_button)
	box.add_child(_puzzle_button)
	var done := Button.new()
	done.text = "WRÓĆ"
	done.focus_mode = Control.FOCUS_NONE
	done.custom_minimum_size.y = 40
	done.pressed.connect(close)
	UiTheme.juice(done)
	box.add_child(done)


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c


func open(p_profile: PlayerProfile, p_today: String) -> void:
	profile = p_profile
	today = p_today
	refresh()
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


func refresh() -> void:
	for c in _tiles.get_children():
		_tiles.remove_child(c)
		c.queue_free()
	_tile_nodes.clear()
	var can := DailyReward.can_claim(profile, today)
	var current := DailyReward.streak_today(profile, today)
	for i in DailyReward.CYCLE.size():
		var day := i + 1
		var state := 0  # 0 przyszły, 1 dziś do odebrania, 2 odebrany
		if day < current or (day == current and not can):
			state = 2
		elif day == current:
			state = 1
		var tile := _tile(day, state)
		_tiles.add_child(tile)
		_tile_nodes.append(tile)
	_claim.disabled = not can
	_claim.text = "ODBIERZ NAGRODĘ DNIA %d" % current if can else "ODEBRANO  ·  WRÓĆ JUTRO"
	var r := DailyReward.reward_for(current, today)
	if can:
		_note.text = "Dziś: %d monet%s" % [int(r["coins"]), (" i skrzynia z medalem" if r.get("chest", false) else "")]
		_note.add_theme_color_override("font_color", GameIcon.GOLD)
	else:
		_note.text = "Seria: %d %s. Jutro dzień %d." % [profile.daily_streak, "dzień" if profile.daily_streak == 1 else "dni", profile.daily_streak % DailyReward.CYCLE.size() + 1]
		_note.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	var solved := profile.puzzle_day == today
	_puzzle_button.text = "ZAGADKA FLOTY DNIA  ·  %s" % ("ROZWIĄZANA ✓" if solved else "+%d MONET, +%d MEDAL" % [FleetPuzzle.COINS, FleetPuzzle.MEDALS])
	_puzzle_button.add_theme_color_override("font_color", Palette.VALID if solved else Palette.TEXT)
	if can and not UiTheme.calm:
		var t := _tile_nodes[current - 1]
		t.pivot_offset = TILE / 2.0
		var pulse := t.create_tween().set_loops()
		pulse.tween_property(t, "scale", Vector2(1.06, 1.06), 0.6).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(t, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)


func _tile(day: int, state: int) -> PanelContainer:
	var r: Dictionary = DailyReward.CYCLE[day - 1]
	var chest := bool(r.get("chest", false))
	var tile := PanelContainer.new()
	tile.custom_minimum_size = TILE
	var border := Palette.ACCENT if state == 1 else (Color(GameIcon.GOLD, 0.6) if chest else Palette.STEEL_LINE)
	var st := UiTheme.panel_box(Color(0.07, 0.12, 0.15, 0.9) if state != 1 else Color(0.2, 0.12, 0.05, 0.92), border, 8)
	st.set_content_margin_all(8)
	if state == 1:
		st.set_border_width_all(2)
	tile.add_theme_stylebox_override("panel", st)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)
	tile.add_child(col)
	var head := Label.new()
	head.text = "DZIEŃ %d" % day
	head.theme_type_variation = "Caption"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_color_override("font_color", Palette.ACCENT if state == 1 else Palette.TEXT_MUTED)
	col.add_child(head)
	var icon := GameIcon.new(GameIcon.Kind.CHEST if chest else GameIcon.Kind.COIN, 44 if chest else 36)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.dim = state == 2
	col.add_child(icon)
	var amount := Label.new()
	amount.theme_type_variation = "Mono"
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount.add_theme_font_size_override("font_size", 15)
	amount.text = "✓" if state == 2 else ("+%d +★" % int(r["coins"]) if chest else "+%d" % int(r["coins"]))
	amount.add_theme_color_override("font_color", Palette.VALID if state == 2 else GameIcon.GOLD)
	col.add_child(amount)
	tile.set_meta("icon", icon)
	return tile


## Środek kafelka dnia na ekranie (stąd wylatują monety nagrody).
func tile_center(day: int) -> Vector2:
	if day < 1 or day > _tile_nodes.size():
		return get_viewport_rect().size / 2.0
	return _tile_nodes[day - 1].get_global_rect().get_center()


## Animacja odbioru: kafelek podskakuje, a skrzynia najpierw się trzęsie, potem „pęka” błyskiem.
func play_claim(day: int, chest: bool) -> float:
	if day < 1 or day > _tile_nodes.size():
		return 0.0
	var tile := _tile_nodes[day - 1]
	var icon: GameIcon = tile.get_meta("icon")
	icon.pivot_offset = icon.size / 2.0
	var t := icon.create_tween()
	var delay := 0.0
	if chest and not UiTheme.calm:
		for k in 6:
			t.tween_property(icon, "rotation", 0.22 * (1 if k % 2 == 0 else -1), 0.07)
		t.tween_property(icon, "rotation", 0.0, 0.05)
		t.tween_property(icon, "scale", Vector2(1.6, 1.6), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(icon, "modulate", Color(2.2, 2.0, 1.4), 0.18)
		t.tween_property(icon, "scale", Vector2.ONE, 0.3)
		t.parallel().tween_property(icon, "modulate", Color.WHITE, 0.3)
		delay = 0.65
	else:
		t.tween_property(icon, "scale", Vector2(1.4, 1.4), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(icon, "scale", Vector2.ONE, 0.25)
	return delay
