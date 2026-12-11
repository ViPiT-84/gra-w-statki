class_name FleetCard
extends PanelContainer
## Karta floty w stylu planszówki: sylwetka każdego statku jako rząd pól,
## zatopione statki gasną i dostają kolor zatopienia.

var _rows: Array[HBoxContainer] = []
var _count_label: Label
var _accent: Color


func setup(title: String, accent: Color) -> void:
	_accent = accent
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var header := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = title
	name_label.theme_type_variation = "Caption"
	name_label.add_theme_color_override("font_color", accent)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name_label)
	_count_label = Label.new()
	_count_label.theme_type_variation = "Caption"
	header.add_child(_count_label)
	box.add_child(header)

	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	grid.custom_minimum_size.x = 300
	box.add_child(grid)
	for length in FleetRules.CLASSIC_FLEET:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		for i in length:
			var pip := ColorRect.new()
			pip.custom_minimum_size = Vector2(14, 14)
			pip.color = accent
			row.add_child(pip)
		grid.add_child(row)
		_rows.append(row)
	set_sunk([])


func set_sunk(sunk_indices: Array) -> void:
	for i in _rows.size():
		var sunk := i in sunk_indices
		for pip in _rows[i].get_children():
			(pip as ColorRect).color = Palette.SUNK if sunk else _accent
		_rows[i].modulate.a = 0.45 if sunk else 1.0
	var afloat := _rows.size() - sunk_indices.size()
	_count_label.text = "%d / %d na wodzie" % [afloat, _rows.size()]
