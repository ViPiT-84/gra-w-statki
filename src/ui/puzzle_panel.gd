class_name PuzzlePanel
extends ColorRect
## Zagadka floty dnia (wydanie 2.5): plansza 10×10 z liczbami przy wierszach i kolumnach.
## Lewy przycisk: okręt → woda → puste. Prawy przycisk: woda. Podpowiedzi są zablokowane.

signal closed
signal solved

const CELL := 38.0
const LABEL := 30.0

var puzzle: FleetPuzzle
var marks: Dictionary = {}  # Vector2i -> true (okręt) / false (woda)
var done := false
var _board: Control
var _fleet_label: Label
var _status: Label
var _tween: Tween
var _day := ""


func _init() -> void:
	color = Color(0.02, 0.03, 0.04, 0.78)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var style := UiTheme.panel_box(Color(0.05, 0.08, 0.1, 0.96), Palette.STEEL_LINE, 12)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	panel.add_child(row)
	_board = Control.new()
	_board.custom_minimum_size = Vector2(LABEL + CELL * FleetPuzzle.SIZE + 2, LABEL + CELL * FleetPuzzle.SIZE + 2)
	_board.draw.connect(_draw_board)
	_board.gui_input.connect(_board_input)
	_board.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(_board)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 300
	side.add_theme_constant_override("separation", 10)
	row.add_child(side)
	var cap := Label.new()
	cap.text = "PORT  ·  CODZIENNA ŁAMIGŁÓWKA"
	cap.theme_type_variation = "Caption"
	cap.add_theme_color_override("font_color", Palette.ACCENT)
	side.add_child(cap)
	var title := Label.new()
	title.text = "ZAGADKA FLOTY"
	title.theme_type_variation = "Title"
	side.add_child(title)
	var rules := Label.new()
	rules.theme_type_variation = "Mono"
	rules.add_theme_font_size_override("font_size", 13)
	rules.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.text = "Ukryta jest cała flota: 1×4, 2×3, 3×2, 4×1. Liczby mówią, ile pól okrętów leży w wierszu i w kolumnie. Okręty się nie stykają, nawet rogami.\n\nLewy przycisk: okręt, woda, puste.\nPrawy przycisk: woda.\nZłote pola to podpowiedzi."
	side.add_child(rules)
	_fleet_label = Label.new()
	_fleet_label.theme_type_variation = "Mono"
	_fleet_label.add_theme_font_size_override("font_size", 14)
	side.add_child(_fleet_label)
	_status = Label.new()
	_status.add_theme_font_override("font", UiTheme.display(true, 3))
	_status.add_theme_font_size_override("font_size", 22)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_status)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(spacer)
	var clear := Button.new()
	clear.text = "WYCZYŚĆ"
	clear.focus_mode = Control.FOCUS_NONE
	clear.pressed.connect(func():
		if done:
			return
		marks.clear()
		_changed())
	UiTheme.juice(clear)
	side.add_child(clear)
	var back := Button.new()
	back.text = "WRÓĆ DO PORTU"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size.y = 40
	back.pressed.connect(close)
	UiTheme.juice(back)
	side.add_child(back)


## Otwiera zagadkę dnia. Zaznaczenia z tego samego dnia zostają (można wrócić i dokończyć).
func open(today: String, already_solved: bool) -> void:
	if _day != today:
		_day = today
		puzzle = FleetPuzzle.for_day(today)
		marks.clear()
	done = already_solved
	if done:
		marks = puzzle.solution.duplicate()
	_changed(false)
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


func _cell_at(pos: Vector2) -> Vector2i:
	var c := Vector2i(floori((pos.x - LABEL) / CELL), floori((pos.y - LABEL) / CELL))
	if c.x < 0 or c.y < 0 or c.x >= FleetPuzzle.SIZE or c.y >= FleetPuzzle.SIZE:
		return Vector2i(-1, -1)
	return c


func _board_input(event: InputEvent) -> void:
	if done or not (event is InputEventMouseButton) or not event.pressed:
		return
	var mb := event as InputEventMouseButton
	var c := _cell_at(mb.position)
	if c.x < 0 or puzzle.hints.has(c):
		return
	if mb.button_index == MOUSE_BUTTON_LEFT:
		if not marks.has(c):
			marks[c] = true
		elif marks[c]:
			marks[c] = false
		else:
			marks.erase(c)
	elif mb.button_index == MOUSE_BUTTON_RIGHT:
		if marks.has(c) and not marks[c]:
			marks.erase(c)
		else:
			marks[c] = false
	else:
		return
	_changed()


## Plansza z podpowiedziami jako zaznaczeniami (podpowiedzi też liczą się do wierszy).
func _all_marks() -> Dictionary:
	var all := marks.duplicate()
	for c in puzzle.hints:
		all[c] = puzzle.hints[c]
	return all


func _changed(check := true) -> void:
	_board.queue_redraw()
	var all := _all_marks()
	# Ile okrętów każdej długości już widać (zamknięte grupy w linii).
	var found := {}
	var seen := {}
	for c in all:
		if not all[c] or seen.has(c):
			continue
		var n := 0
		var stack: Array[Vector2i] = [c]
		seen[c] = true
		while not stack.is_empty():
			var cur: Vector2i = stack.pop_back()
			n += 1
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nb: Vector2i = cur + d
				if all.get(nb, false) and not seen.has(nb):
					seen[nb] = true
					stack.append(nb)
		found[n] = int(found.get(n, 0)) + 1
	var parts: Array[String] = []
	for length in [4, 3, 2, 1]:
		var need := FleetRules.CLASSIC_FLEET.count(length)
		var have := int(found.get(length, 0))
		parts.append("%s  %d/%d%s" % ["■".repeat(length).rpad(4, " "), have, need, "  ✓" if have == need else ""])
	_fleet_label.text = "\n".join(parts)
	if done:
		_status.text = "ROZWIĄZANA. Nowa zagadka jutro."
		_status.add_theme_color_override("font_color", Palette.VALID)
		return
	_status.text = ""
	if check and puzzle.is_solved(all):
		done = true
		_status.text = "ROZWIĄZANA! +%d monet, +%d medal" % [FleetPuzzle.COINS, FleetPuzzle.MEDALS]
		_status.add_theme_color_override("font_color", GameIcon.GOLD)
		_board.queue_redraw()
		solved.emit()


## Środek planszy na ekranie (stąd lecą monety nagrody).
func board_center() -> Vector2:
	return _board.get_global_rect().get_center()


func _draw_board() -> void:
	if puzzle == null:
		return
	var font := UiTheme.mono()
	var all := _all_marks()
	var n := FleetPuzzle.SIZE
	var origin := Vector2(LABEL, LABEL)
	_board.draw_rect(Rect2(origin, Vector2(CELL * n, CELL * n)), Color(0.06, 0.16, 0.22, 0.95))
	for i in n:
		var row_have := FleetPuzzle.count_row(all, i)
		var col_have := FleetPuzzle.count_col(all, i)
		_board.draw_string(font, Vector2(4, LABEL + CELL * i + CELL * 0.68), str(puzzle.rows[i]), HORIZONTAL_ALIGNMENT_CENTER, LABEL - 8, 18, _count_color(row_have, puzzle.rows[i]))
		_board.draw_string(font, Vector2(LABEL + CELL * i, LABEL - 8), str(puzzle.cols[i]), HORIZONTAL_ALIGNMENT_CENTER, CELL, 18, _count_color(col_have, puzzle.cols[i]))
	for y in n:
		for x in n:
			var c := Vector2i(x, y)
			var r := Rect2(origin + Vector2(x, y) * CELL, Vector2(CELL, CELL)).grow(-3)
			if not all.has(c):
				continue
			var hint := puzzle.hints.has(c)
			if all[c]:
				var hull := GameIcon.GOLD if hint else (Palette.VALID if done else Color("#c9d3da"))
				_board.draw_rect(r, hull)
				_board.draw_rect(r, Color(0, 0, 0, 0.35), false, 1.5)
			else:
				var dot := GameIcon.GOLD if hint else Color("#56b4e9")
				_board.draw_circle(r.get_center(), 4.0, dot)
	for i in n + 1:
		var a := float(i) * CELL
		var line := Color(1, 1, 1, 0.16 if i % 5 else 0.3)
		_board.draw_line(origin + Vector2(a, 0), origin + Vector2(a, CELL * n), line, 1.0)
		_board.draw_line(origin + Vector2(0, a), origin + Vector2(CELL * n, a), line, 1.0)


func _count_color(have: int, need: int) -> Color:
	if have == need:
		return Palette.VALID
	if have > need:
		return Palette.HIT
	return Palette.TEXT
