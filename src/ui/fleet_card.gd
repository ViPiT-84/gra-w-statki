class_name FleetCard
extends PanelContainer
## Lista floty w bocznej kolumnie (jak lista jednostek w strategiach):
## klasa okrętu, sylwetka z polami i stan (sprawny / uszkodzony / zatopiony).

var _rows: Array[Dictionary] = []
var _count_label: Label
var _own := true
var _last_hits: Dictionary = {}
var _box: VBoxContainer
var _fleet: Array[int] = []
## Duże floty (wydanie 2.6) mają ciaśniejsze wiersze, żeby obie listy zmieściły się w kolumnie.
var _compact := false


func setup(title: String, own: bool) -> void:
	_own = own
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	add_child(box)
	box.add_child(Hud.section_header(title, Palette.MISS if own else Palette.SUNK, GameIcon.Kind.SHIP))
	_count_label = Label.new()
	_count_label.theme_type_variation = "Mono"
	_count_label.add_theme_font_size_override("font_size", 13)
	_count_label.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	var count_row := MarginContainer.new()
	count_row.add_theme_constant_override("margin_left", 12)
	count_row.add_theme_constant_override("margin_top", 6)
	count_row.add_theme_constant_override("margin_bottom", 4)
	count_row.add_child(_count_label)
	box.add_child(count_row)
	_box = box
	set_fleet(FleetRules.CLASSIC_FLEET)


## Ustawia skład floty (akwen, wydanie 2.6) i buduje wiersze od nowa.
func set_fleet(fleet: Array[int]) -> void:
	if fleet == _fleet:
		set_state({})
		return
	_fleet = fleet.duplicate()
	_compact = fleet.size() > 10
	for r in _rows:
		(r.root as Control).queue_free()
	_rows.clear()
	_last_hits.clear()
	for length in fleet:
		_box.add_child(_make_row(length))
	set_state({})


func _make_row(length: int) -> Control:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 0 if _compact else 3)
	margin.add_theme_constant_override("margin_bottom", 0 if _compact else 3)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	margin.add_child(row)
	var name := Label.new()
	name.text = ShipMeshFactory.CLASS_NAMES[length]
	name.custom_minimum_size.x = 104
	name.add_theme_font_size_override("font_size", 13 if _compact else 15)
	row.add_child(name)
	# Przekreślenie nazwy zatopionego okrętu (wydanie 2.4): kreska rysuje się od lewej.
	var strike := ColorRect.new()
	strike.color = Palette.SUNK
	strike.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strike.anchor_top = 0.5
	strike.anchor_bottom = 0.5
	strike.offset_top = -1
	strike.offset_bottom = 1
	strike.offset_left = -2
	strike.visible = false
	name.add_child(strike)
	var pips := HBoxContainer.new()
	pips.add_theme_constant_override("separation", 2)
	pips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pips.alignment = BoxContainer.ALIGNMENT_BEGIN
	for i in length:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(12, 8)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pips.add_child(pip)
	row.add_child(pips)
	var status := Label.new()
	status.theme_type_variation = "Mono"
	status.add_theme_font_size_override("font_size", 12)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.custom_minimum_size.x = 64
	row.add_child(status)
	_rows.append({"root": margin, "name": name, "pips": pips, "status": status, "length": length, "strike": strike})
	return margin


## state: indeks okrętu (kolejność floty) -> liczba trafień; length = zatopiony.
func set_state(state: Dictionary) -> void:
	var afloat := 0
	for i in _rows.size():
		var r := _rows[i]
		var hits: int = state.get(i, 0)
		var length: int = r.length
		var sunk := hits >= length
		if not sunk:
			afloat += 1
		var pips: HBoxContainer = r.pips
		for p in pips.get_child_count():
			var rect := pips.get_child(p) as ColorRect
			if sunk:
				rect.color = Palette.SUNK
			elif p < hits:
				rect.color = Palette.HIT
			else:
				rect.color = Palette.OWN_SHIP if _own else Palette.HOLO_DIM
		var status: Label = r.status
		if sunk:
			status.text = "ZATOPIONY"
			status.add_theme_color_override("font_color", Palette.SUNK)
		elif hits > 0:
			status.text = "USZK. %d/%d" % [hits, length]
			status.add_theme_color_override("font_color", Palette.HIT)
		else:
			status.text = "SPRAWNY" if _own else "NA WODZIE"
			status.add_theme_color_override("font_color", Palette.TEXT_MUTED)
		(r.name as Label).add_theme_color_override("font_color", Palette.TEXT_MUTED if sunk else Palette.TEXT)
		var strike: ColorRect = r.strike
		if sunk and not strike.visible:
			strike.visible = true
			var name_label: Label = r.name
			var font := name_label.get_theme_font("font")
			strike.offset_right = font.get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13 if _compact else 15).x + 2.0
			strike.pivot_offset = Vector2.ZERO
			if is_visible_in_tree() and hits > int(_last_hits.get(i, 0)):
				strike.scale.x = 0.0
				strike.create_tween().tween_property(strike, "scale:x", 1.0, 0.45).set_delay(0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			else:
				strike.scale.x = 1.0
		elif not sunk:
			strike.visible = false
		# Nowe trafienie: wiersz rozbłyska kolorem (żółty trafienie, czerwony zatopienie) i „drga”.
		if hits > int(_last_hits.get(i, 0)) and is_visible_in_tree():
			_flash(r.root as Control, Palette.SUNK if sunk else Palette.HIT)
		_last_hits[i] = hits
	_count_label.text = "%d z %d na wodzie" % [afloat, _rows.size()]


func _flash(row: Control, color: Color) -> void:
	row.modulate = Color(color.r * 1.8, color.g * 1.8, color.b * 1.8)
	row.pivot_offset = Vector2(0, row.size.y / 2.0)
	row.scale = Vector2(1.04, 1.04)
	var t := row.create_tween().set_parallel(true)
	t.tween_property(row, "modulate", Color.WHITE, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(row, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Rozstawianie: wyróżnij okręt, który teraz stawiamy.
func set_placing(index: int) -> void:
	for i in _rows.size():
		var r := _rows[i]
		var placed := i < index
		(r.strike as ColorRect).visible = false
		(r.status as Label).text = "USTAWIONY" if placed else ("TERAZ" if i == index else "")
		(r.status as Label).add_theme_color_override("font_color", Palette.ACCENT if i == index else Palette.TEXT_MUTED)
		(r.name as Label).add_theme_color_override("font_color", Palette.ACCENT if i == index else (Palette.TEXT if placed else Palette.TEXT_MUTED))
