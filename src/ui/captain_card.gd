class_name CaptainCard
extends ColorRect
## Karta kapitana (wydanie 3.0, decyzja 020): stopień, rekordy z całej drogi 2.3–3.0,
## trzy najbliższe cele i galeria wszystkich osiągnięć w formie odznak.

signal closed

const WIDTH := 880
const CARD_BG := Color(0.07, 0.12, 0.15, 0.82)
const CARD_BORDER := Color(0.32, 0.42, 0.48, 0.55)
const EARNED_BG := Color(0.16, 0.13, 0.06, 0.85)
const GALLERY_COLUMNS := 5

var _badge: RankBadge
var _rank_label: Label
var _xp_label: Label
var _xp_bar: ProgressBar
var _stats: GridContainer
var _goals: VBoxContainer
var _gallery_title: Label
var _gallery: GridContainer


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
	style.set_content_margin_all(24)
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
	box.add_child(_build_header())
	_stats = GridContainer.new()
	_stats.columns = 4
	_stats.add_theme_constant_override("h_separation", 8)
	_stats.add_theme_constant_override("v_separation", 8)
	box.add_child(_stats)
	box.add_child(_section("NAJBLIŻSZE CELE"))
	_goals = VBoxContainer.new()
	_goals.add_theme_constant_override("separation", 4)
	box.add_child(_goals)
	_gallery_title = _section("GALERIA OSIĄGNIĘĆ")
	box.add_child(_gallery_title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDTH, 230)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_gallery = GridContainer.new()
	_gallery.columns = GALLERY_COLUMNS
	_gallery.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gallery.add_theme_constant_override("h_separation", 6)
	_gallery.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_gallery)
	var done := Button.new()
	done.text = "WRÓĆ"
	done.focus_mode = Control.FOCUS_NONE
	done.custom_minimum_size.y = 40
	done.pressed.connect(close)
	UiTheme.juice(done)
	box.add_child(done)


func _build_header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_badge = RankBadge.new(0, 64)
	row.add_child(_badge)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	row.add_child(col)
	var cap := Label.new()
	cap.text = "KARTA KAPITANA  ·  REKORDY  ·  OSIĄGNIĘCIA"
	cap.theme_type_variation = "Caption"
	cap.add_theme_color_override("font_color", Palette.ACCENT)
	col.add_child(cap)
	_rank_label = Label.new()
	_rank_label.theme_type_variation = "Title"
	_rank_label.add_theme_color_override("font_color", GameIcon.GOLD)
	col.add_child(_rank_label)
	var xp_row := HBoxContainer.new()
	xp_row.add_theme_constant_override("separation", 10)
	col.add_child(xp_row)
	_xp_bar = _bar(GameIcon.GOLD, 8)
	_xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xp_row.add_child(_xp_bar)
	_xp_label = _label("", Palette.TEXT_MUTED, 12)
	_xp_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	xp_row.add_child(_xp_label)
	row.add_child(SignalFlags.new("CPT"))
	return row


func open(profile: PlayerProfile) -> void:
	var rank := profile.rank()
	_badge.rank = rank
	_rank_label.text = Career.rank_name(rank).to_upper()
	var prog := Career.progress(profile.xp)
	_xp_bar.max_value = prog.y
	_xp_bar.value = prog.x
	_xp_label.text = "najwyższy stopień" if Career.is_max(rank) else "%d / %d XP do awansu" % [prog.x, prog.y]
	_clear(_stats)
	var games := profile.stat("games")
	var wins := profile.stat("wins")
	_tile("PARTIE", str(games))
	_tile("WYGRANE", "%d  (%d%%)" % [wins, 0 if games == 0 else roundi(100.0 * wins / games)])
	_tile("ZATOPIONE OKRĘTY", str(profile.stat("sunk")))
	_tile("NAJDŁUŻSZA SERIA", "×%d" % profile.stat("best_streak"))
	_tile("OKRĘTY FLAGOWE", str(profile.stat("flagships_sunk")))
	_tile("ZAGADKI FLOTY", str(profile.stat("puzzles_solved")))
	_tile("DNI W PORCIE", str(profile.stat("daily_claims")))
	var seas := 0
	for s in Seas.LIST:
		if Seas.is_unlocked(str(s["id"]), rank):
			seas += 1
	_tile("AKWENY", "%d/%d" % [seas, Seas.LIST.size()])
	_clear(_goals)
	var goals := Achievements.closest(profile, 3)
	if goals.is_empty():
		_goals.add_child(_label("Wszystkie jawne osiągnięcia zdobyte. Zostały tylko ukryte.", GameIcon.GOLD, 13))
	for a in goals:
		_goals.add_child(_goal_row(a, profile))
	_gallery_title.text = "GALERIA OSIĄGNIĘĆ  %d/%d" % [Achievements.earned(profile), Achievements.CATALOG.size()]
	_clear(_gallery)
	for a in Achievements.CATALOG:
		_gallery.add_child(_medal(a, profile))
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


## Wiersz celu: nazwa, opis, pasek postępu i nagroda.
func _goal_row(a: Dictionary, profile: PlayerProfile) -> Control:
	var card := PanelContainer.new()
	var st := UiTheme.panel_box(CARD_BG, CARD_BORDER, 6)
	st.set_content_margin_all(6)
	st.content_margin_left = 10
	card.add_theme_stylebox_override("panel", st)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var icon := GameIcon.new(GameIcon.Kind.STAR, 22)
	icon.dim = true
	row.add_child(icon)
	var name_label := _label(str(a["name"]), Palette.TEXT, 15)
	name_label.add_theme_font_override("font", UiTheme.display(true, 1))
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_label.custom_minimum_size.x = 210
	row.add_child(name_label)
	var desc := _label(str(a["desc"]), Palette.TEXT_MUTED, 11)
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(desc)
	var target := int(a["target"])
	var bar := _bar(Palette.ACCENT, 6)
	bar.max_value = target
	bar.value = mini(profile.stat(a["stat"]), target)
	bar.custom_minimum_size.x = 140
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var count := _label("%d/%d" % [mini(profile.stat(a["stat"]), target), target], Palette.TEXT, 12)
	count.autowrap_mode = TextServer.AUTOWRAP_OFF
	count.custom_minimum_size.x = 56
	row.add_child(count)
	var prize := _label("+%d" % int(a["coins"]), GameIcon.GOLD, 12)
	prize.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(prize)
	row.add_child(GameIcon.new(GameIcon.Kind.COIN, 16))
	return card


## Odznaka w galerii: złota, gdy zdobyta; ukryte pokazują „???” do zdobycia.
func _medal(a: Dictionary, profile: PlayerProfile) -> Control:
	var unlocked := profile.achievements.has(a["id"])
	var hidden: bool = a["hidden"] and not unlocked
	var card := PanelContainer.new()
	var st := UiTheme.panel_box(EARNED_BG if unlocked else CARD_BG, Color(GameIcon.GOLD, 0.6) if unlocked else CARD_BORDER, 6)
	st.set_content_margin_all(6)
	card.add_theme_stylebox_override("panel", st)
	card.custom_minimum_size.x = (WIDTH - 12 - 6 * (GALLERY_COLUMNS - 1)) / float(GALLERY_COLUMNS)
	card.tooltip_text = "Ukryte osiągnięcie." if hidden else "%s\n%s" % [a["name"], a["desc"]]
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	card.add_child(row)
	var icon := GameIcon.new(GameIcon.Kind.LOCK if hidden else (GameIcon.Kind.MEDAL if int(a["medals"]) > 0 else GameIcon.Kind.STAR), 22)
	icon.dim = not unlocked
	row.add_child(icon)
	var n := _label("???" if hidden else str(a["name"]), GameIcon.GOLD if unlocked else Palette.TEXT_MUTED, 12)
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	n.clip_text = true
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(n)
	return card


func _section(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = "Caption"
	l.add_theme_color_override("font_color", Palette.ACCENT)
	return l


func _bar(fill_color: Color, height: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, height)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.08)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


func _clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


func _label(t: String, col: Color, px: int) -> Label:
	var l := Label.new()
	l.text = t
	l.theme_type_variation = "Mono"
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
