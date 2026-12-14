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
signal resume_requested
signal leave_requested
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
signal shot_view_selected(view: int)
signal panels_changed
signal auto_exclude_toggled(on: bool)
signal time_of_day_selected(mode: int)
signal quality_selected(level: int)
signal rejs_selected(on: bool)
signal shipyard_requested
signal weapon_selected(weapon: String)
signal cell_menu_chosen(id: int)
signal music_toggled(on: bool)
signal weather_toggled(on: bool)
signal again_requested
signal campaign_requested
signal log_requested
signal captain_card_requested
signal calm_toggled(on: bool)
signal tips_toggled(on: bool)
## Moneta łupu wpadła do paska u góry (index: która z kolei w tym strzale, do wysokości dźwięku).
signal coin_landed(index: int)
signal port_requested
signal sea_selected(id: String)
## Własna bitwa (wydanie 2.7).
signal custom_selected
signal flagship_requested
signal custom_rules_changed(salvo: bool, reefs: int, mines: int)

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
var weather_label: Label
var music_check: CheckButton
var weather_check: CheckButton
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
var menu_title: Label
## Menu otwarte w trakcie bitwy (można do niej wrócić).
var menu_in_game := false
var resume_button: Button
var resume_note: Label
var new_game_button: Button
var shipyard_banner: Button
var _shipyard_badge: Label
const MENU_BLUR_SHADER := preload("res://assets/shaders/menu_blur.gdshader")
var _menu_blur: ShaderMaterial
var _blur_tween: Tween
var _menu_compass: MenuCompass
var exit_button: Button
## Pasek statusu w bitwie (wydanie 2.3): stopień, monety i medale, zawsze u góry.
var status_rank: RankBadge
var status_coins: Label
var status_medals: Label
var _status_coin_icon: GameIcon
var _status_base := 0  # monety z profilu na początku bitwy
var _status_loot := 0.0  # łup, który już doleciał do paska
var _status_pulse: Tween
var _fly_to_menu := false
## Seria trafień (wydanie 2.4): plakietka „SERIA ×N” obok monet.
var status_streak: Label
var _streak_tween: Tween
var _exit_armed := false
var leave_button: Button
var camera_note: Label
var _main_page: VBoxContainer
var _settings_page: VBoxContainer
# Menu w zakładkach (wydanie 2.2, od 3.1 pięć zakładek bez przewijania):
# BITWA (tryb, przeciwnik, akwen), WYPRAWY (port, kampania, flagowiec), KARIERA, SIEĆ, OPCJE.
# Stocznia (od 4.2) to baner nad „Nową bitwą”, widoczny niezależnie od zakładki.
enum Tab { BATTLE, VOYAGES, CAREER, NET, OPTIONS }
const TAB_NAMES := ["BITWA", "WYPRAWY", "KARIERA", "SIEĆ", "OPCJE"]
const OPTION_PAGES := ["EKRAN I DŹWIĘK", "KAMERA I PANELE", "ROZGRYWKA"]
var _tab_pages: Array[VBoxContainer] = []
var _tab_buttons: Array[Button] = []
var _tab := Tab.BATTLE
var _option_pages: Array[VBoxContainer] = []
var _option_buttons: Array[Button] = []
var _mode_buttons: Array[Button] = []
var _keys_label: Label
var _new_game_row: Control
var _leave_armed := false
var _menu_scroll: ScrollContainer
var net_status: Label
var address_edit: LineEdit
var end_screen: Control
var end_title: Label
var end_stats: Label
var end_again: Button
var end_note: Label
var weapon_bar: WeaponBar
var shipyard: Shipyard
var campaign: Campaign
var captains_log: CaptainsLog
var captain_card: CaptainCard
var whats_new: WhatsNewPanel
## Port co dzień i zagadka floty (wydanie 2.5).
var port: DailyPort
var puzzle: PuzzlePanel
var port_button: Button
## Akweny (wydanie 2.6): przyciski wyboru i opis.
var sea_buttons: Dictionary = {}
var sea_note: Label
var custom_button: Button
var custom_box: VBoxContainer
var _custom := {"salvo": true, "reefs": 1, "mines": 3}
var weekly_title: Label
## Okręt flagowy (wydanie 2.8): przycisk wydarzenia i pasek życia flagowca.
var flagship_button: Button
var boss_bar: PanelContainer
var _boss_name: Label
var _boss_hp: Label
var _boss_fill: ColorRect
var _boss_track: Control
var _boss_max := 1
var weekly_box: VBoxContainer
var _sea := Seas.BALTIC
var tip_card: PanelContainer
var _tip_title: Label
var _tip_text: Label
var _tip_tween: Tween
var calm_check: CheckButton
var tips_check: CheckButton
var campaign_button: Button
var wallet_label: Label
var medals_label: Label
var _wallet_row: Control
var rank_badge: RankBadge
var rank_label: Label
var rank_xp_label: Label
var rank_bar: ProgressBar
var missions_box: VBoxContainer
var missions_title: Label
var _menu_panel: PanelContainer
var _menu_tween: Tween
var _end_panel: PanelContainer
var _end_rewards: VBoxContainer
var _end_tween: Tween
var _wipe: ScreenWipe
var _cell_menu: PopupMenu
var _cell_tag: PanelContainer
var _cell_tag_label: Label
var _cell_tag_bar: ColorRect
var _tag_tween: Tween
var _turn_line: ColorRect
var _radar: RadarSpinner
var _last_turn_text := ""
var mode_note: Label
var classic_button: Button
var rejs_button: Button
var _weapons_on := false
var volume_slider: HSlider
var fullscreen_check: CheckButton
var exclude_check: CheckButton
var speed_buttons := {}
var camera_buttons := {}
var shot_view_buttons := {}
var _feed_chrome: Array[Control] = []
var time_buttons := {}
var quality_buttons := {}
var fleets_check: CheckButton
var log_check: CheckButton
var hints_check: CheckButton
var show_fleets := true
var show_log := true
var show_hints := true
var _focus := false
var sound_button: Button
var banner: Control
var _banner_caption: Label
var _banner_title: Label
var _banner_sub: Label
var _banner_lines: Array[ColorRect] = []
var _banner_tween: Tween
var _notice_tween: Tween


## Nagłówek panelu. Kolor znacznika mówi, czyje to jest (decyzja 012): niebieski — nasze,
## czerwony — wroga, pomarańcz — reszta. Opcjonalna ikona przed napisem.
static func section_header(text: String, tick_color: Color = Palette.ACCENT, icon: int = -1) -> Control:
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
	tick.color = tick_color
	tick.custom_minimum_size = Vector2(3, 14)
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tick)
	if icon >= 0:
		row.add_child(GameIcon.new(icon as GameIcon.Kind, 18))
	var label := Label.new()
	label.text = text.to_upper()
	label.theme_type_variation = "Caption"
	label.add_theme_color_override("font_color", Palette.TEXT)
	row.add_child(label)
	panel.add_child(row)
	return panel


func _ready() -> void:
	layer = 10
	# Interfejs działa też wtedy, gdy gra jest wstrzymana (otwarte menu).
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	_build_banner()
	_build_menu()
	_build_end()
	shipyard = Shipyard.new()
	root.add_child(shipyard)
	campaign = Campaign.new()
	root.add_child(campaign)
	captains_log = CaptainsLog.new()
	root.add_child(captains_log)
	captain_card = CaptainCard.new()
	root.add_child(captain_card)
	whats_new = WhatsNewPanel.new()
	root.add_child(whats_new)
	port = DailyPort.new()
	root.add_child(port)
	_build_boss_bar()
	puzzle = PuzzlePanel.new()
	root.add_child(puzzle)
	_build_tip_card()
	_build_cell_tools()
	_wipe = ScreenWipe.new()
	root.add_child(_wipe)
	_wire_click_sounds(root)


func _wire_click_sounds(node: Node) -> void:
	for child in node.get_children():
		if child is BaseButton:
			(child as BaseButton).pressed.connect(func(): ui_clicked.emit())
			UiTheme.juice(child as BaseButton)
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
	# Akcent zmiany tury: linia przebiega pod paskiem górnym (decyzja 013).
	_turn_line = ColorRect.new()
	_turn_line.color = Palette.ACCENT
	_turn_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turn_line.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_turn_line.offset_top = 45
	_turn_line.offset_bottom = 47
	_turn_line.scale.x = 0.0
	# Poza PanelContainerem: kontener rozciągał linię na cały pasek (cały pasek błyskał kolorem).
	root.add_child(_turn_line)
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
	# Długie opisy trybu (akwen, własna bitwa, flagowiec) skracamy, żeby nie wypychały przycisków.
	mode_label.clip_text = true
	mode_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mode_label.custom_minimum_size.x = 250
	mode_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(mode_label)
	turn_number = Label.new()
	turn_number.theme_type_variation = "Mono"
	turn_number.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	row.add_child(turn_number)
	weather_label = Label.new()
	weather_label.theme_type_variation = "Mono"
	weather_label.mouse_filter = Control.MOUSE_FILTER_STOP
	weather_label.tooltip_text = "Pogoda zmienia się co %d tury. Nie wpływa na celność,\ntylko na morze, niebo i nastrój. Wyłączysz ją w ustawieniach." % Weather.TURNS_PER_CHANGE
	row.add_child(weather_label)
	row.add_child(_vsep())
	row.add_child(_build_status_cluster())

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_radar = RadarSpinner.new()
	_radar.visible = false
	row.add_child(_radar)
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


func _build_status_cluster() -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.tooltip_text = "Twój stopień, monety i medale. Każde trafienie dokłada monety łupu od razu."
	status_rank = RankBadge.new(0, 26)
	box.add_child(status_rank)
	box.add_child(_gap_w(4))
	_status_coin_icon = GameIcon.new(GameIcon.Kind.COIN, 22)
	box.add_child(_status_coin_icon)
	status_coins = _wallet_num(GameIcon.GOLD)
	status_coins.custom_minimum_size.x = 52
	box.add_child(status_coins)
	box.add_child(GameIcon.new(GameIcon.Kind.MEDAL, 22))
	status_medals = _wallet_num(Color("#9cc9f0"))
	box.add_child(status_medals)
	box.add_child(_gap_w(6))
	status_streak = Label.new()
	status_streak.add_theme_font_override("font", UiTheme.display(true, 3))
	status_streak.add_theme_font_size_override("font_size", 20)
	status_streak.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status_streak.custom_minimum_size.x = 150
	status_streak.visible = false
	box.add_child(status_streak)
	return box


const FLAGSHIP_RANK := 2


## Pasek życia okrętu flagowego: nazwa, liczba punktów i czerwony pasek, który drga po trafieniu.
func _build_boss_bar() -> void:
	boss_bar = PanelContainer.new()
	var st := UiTheme.panel_box(Color(0.08, 0.04, 0.04, 0.88), Color("#8a2b22"), 6)
	st.set_content_margin_all(8)
	boss_bar.add_theme_stylebox_override("panel", st)
	# Nad paskiem broni na dole: u góry zasłaniałyby go porady i komunikaty.
	boss_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	boss_bar.offset_top = -168
	boss_bar.offset_bottom = -118
	boss_bar.offset_left = -260
	boss_bar.offset_right = 260
	boss_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_bar.visible = false
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	boss_bar.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	_boss_name = Label.new()
	_boss_name.add_theme_font_override("font", UiTheme.display(true, 3))
	_boss_name.add_theme_font_size_override("font_size", 17)
	_boss_name.add_theme_color_override("font_color", Color("#ffd6cc"))
	_boss_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_boss_name)
	_boss_hp = Label.new()
	_boss_hp.theme_type_variation = "Mono"
	_boss_hp.add_theme_font_size_override("font_size", 14)
	_boss_hp.add_theme_color_override("font_color", Color("#ffb3a6"))
	head.add_child(_boss_hp)
	_boss_track = Control.new()
	_boss_track.custom_minimum_size = Vector2(500, 12)
	_boss_track.draw.connect(func():
		_boss_track.draw_rect(Rect2(Vector2.ZERO, _boss_track.size), Color("#2a1210"))
		for i in range(1, _boss_max):
			var x := _boss_track.size.x * i / float(_boss_max)
			_boss_track.draw_line(Vector2(x, 0), Vector2(x, _boss_track.size.y), Color(0, 0, 0, 0.6), 2.0))
	col.add_child(_boss_track)
	_boss_fill = ColorRect.new()
	_boss_fill.color = Color("#e0442f")
	_boss_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_track.add_child(_boss_fill)
	root.add_child(boss_bar)


func show_boss(p_name: String, hp: int, max_hp: int) -> void:
	_boss_max = maxi(1, max_hp)
	_boss_name.text = "OKRĘT FLAGOWY  ·  %s" % p_name.to_upper()
	boss_bar.visible = true
	_set_boss_hp(hp)
	_boss_track.queue_redraw()


func _set_boss_hp(hp: int) -> void:
	_boss_hp.text = "%d / %d" % [hp, _boss_max] if hp > 0 else "ZATOPIONY"
	_boss_fill.size = Vector2(_boss_track.custom_minimum_size.x * hp / float(_boss_max), _boss_track.custom_minimum_size.y)


## Trafienie flagowca: pasek maleje, błyska i drga; zatopienie gasi pasek po chwili.
func update_boss(hp: int, sunk: bool) -> void:
	if not boss_bar.visible:
		return
	_set_boss_hp(hp)
	boss_bar.pivot_offset = boss_bar.size / 2.0
	boss_bar.modulate = Color(1.8, 1.5, 1.5)
	var t := boss_bar.create_tween()
	if not UiTheme.calm:
		boss_bar.scale = Vector2(1.06, 1.06)
		t.tween_property(boss_bar, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(boss_bar, "modulate", Color.WHITE, 0.4)
	if sunk:
		t.tween_interval(2.0)
		t.tween_property(boss_bar, "modulate:a", 0.0, 0.6)
		t.tween_callback(func(): boss_bar.visible = false)


func hide_boss() -> void:
	if boss_bar:
		boss_bar.visible = false


const STREAK_COLORS := [Color("#ffb347"), Color("#ffd23f"), Color("#ff5e3a")]


## Pokazuje serię trafień: od 2 trafień napis, od 3 premia. broken to długość serii, którą
## właśnie przerwało pudło lub pancerz (0, gdy nic nie przerwano).
func show_streak(streak: int, bonus: int, broken := 0) -> void:
	if _streak_tween and _streak_tween.is_valid():
		_streak_tween.kill()
	status_streak.pivot_offset = Vector2(0, status_streak.size.y / 2.0)
	if streak >= 2:
		status_streak.visible = true
		status_streak.modulate = Color.WHITE
		status_streak.text = "SERIA ×%d" % streak + ("  +%d" % bonus if bonus > 0 else "")
		status_streak.add_theme_color_override("font_color", STREAK_COLORS[clampi(bonus, 0, 2)])
		status_streak.scale = Vector2(1.45, 1.45) if not UiTheme.calm else Vector2.ONE
		_streak_tween = create_tween()
		_streak_tween.tween_property(status_streak, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif broken >= 2:
		status_streak.visible = true
		status_streak.scale = Vector2.ONE
		status_streak.text = "SERIA %d · KONIEC" % broken
		status_streak.add_theme_color_override("font_color", Palette.TEXT_MUTED)
		_streak_tween = create_tween()
		_streak_tween.tween_interval(1.4)
		_streak_tween.tween_property(status_streak, "modulate:a", 0.0, 0.5)
		_streak_tween.tween_callback(func(): status_streak.visible = false)
	else:
		status_streak.visible = false


## Monety łupu lecą z trafionego pola do paska u góry i liczą się przy każdym „dzyń” (wydanie 2.3).
## from to punkt na ekranie, amount to monety łupu, value to ich wartość po mnożniku dziennym.
func fly_coins(from: Vector2, amount: int, value: float, to_menu := false) -> void:
	if amount <= 0 or status_coins == null:
		return
	var n := clampi(amount * 2, 3, 10)
	_fly_to_menu = to_menu
	var target := (wallet_label if to_menu else _status_coin_icon as Control).get_global_rect().get_center()
	# Napis „+N” nad trafionym polem: widać od razu, ile dał strzał.
	var plus := Label.new()
	plus.text = "+%d" % amount
	plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plus.add_theme_font_override("font", UiTheme.display(true, 2))
	plus.add_theme_font_size_override("font_size", 34 if amount > 1 else 28)
	plus.add_theme_color_override("font_color", GameIcon.GOLD)
	plus.add_theme_color_override("font_outline_color", Color("#1a0d05"))
	plus.add_theme_constant_override("outline_size", 8)
	root.add_child(plus)
	plus.position = from + Vector2(-24, -64)
	var pt := plus.create_tween().set_parallel(true)
	pt.tween_property(plus, "position:y", plus.position.y - 46, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pt.tween_property(plus, "modulate:a", 0.0, 0.45).set_delay(0.55)
	pt.chain().tween_callback(plus.queue_free)
	for i in n:
		var coin := GameIcon.new(GameIcon.Kind.COIN, 30)
		coin.size = Vector2(30, 30)
		coin.pivot_offset = Vector2(15, 15)
		coin.position = from - Vector2(15, 15)
		coin.scale = Vector2(0.3, 0.3)
		root.add_child(coin)
		var burst := from + Vector2(randf_range(-70, 70), randf_range(-80, -20)) - Vector2(15, 15)
		var t := coin.create_tween()
		t.tween_interval(i * 0.06)
		t.set_parallel(true)
		t.tween_property(coin, "position", burst, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(coin, "scale", Vector2(1.15, 1.15), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.set_parallel(false)
		t.tween_interval(0.05)
		t.set_parallel(true)
		t.tween_property(coin, "position", target - Vector2(15, 15), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(coin, "scale", Vector2(0.7, 0.7), 0.55)
		t.set_parallel(false)
		t.tween_callback(_coin_arrived.bind(i, value / n))
		t.tween_callback(coin.queue_free)


func _coin_arrived(index: int, value: float) -> void:
	_status_loot += value
	status_coins.text = str(_status_base + roundi(_status_loot))
	coin_landed.emit(index)
	if _fly_to_menu:
		wallet_label.text = status_coins.text
		wallet_label.pivot_offset = wallet_label.size / 2.0
		wallet_label.scale = Vector2(1.3, 1.3)
		wallet_label.create_tween().tween_property(wallet_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	status_coins.pivot_offset = status_coins.size / 2.0
	_status_coin_icon.pivot_offset = _status_coin_icon.size / 2.0
	if _status_pulse and _status_pulse.is_valid():
		_status_pulse.kill()
	_status_pulse = create_tween().set_parallel(true)
	status_coins.scale = Vector2(1.28, 1.28)
	_status_coin_icon.scale = Vector2(1.3, 1.3)
	status_coins.modulate = Color(1.5, 1.35, 1.0)
	_status_pulse.tween_property(status_coins, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_status_pulse.tween_property(_status_coin_icon, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_status_pulse.tween_property(status_coins, "modulate", Color.WHITE, 0.35)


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
	# Przycisk akcji „oddycha”, gdy czeka na Twój strzał (wyłączony stoi spokojnie).
	var glow := func(v: float):
		action_button.self_modulate = Color.WHITE if action_button.disabled else Color.WHITE.lerp(Color(1.18, 1.12, 1.06), v)
	var breathe := action_button.create_tween().set_loops()
	breathe.tween_method(glow, 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	breathe.tween_method(glow, 1.0, 0.0, 0.9).set_trans(Tween.TRANS_SINE)

	weapon_bar = WeaponBar.new()
	weapon_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	weapon_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	weapon_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	weapon_bar.offset_bottom = -64
	weapon_bar.visible = false
	weapon_bar.weapon_selected.connect(func(w: String): weapon_selected.emit(w))
	root.add_child(weapon_bar)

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


## Karta porady samouczka (wydanie 1.9): pod paskiem górnym, nie zatrzymuje gry.
func _build_tip_card() -> void:
	tip_card = PanelContainer.new()
	var st := UiTheme.panel_box(Color("#0d1a21f2"), Palette.ACCENT, 8)
	st.set_content_margin_all(12)
	st.content_margin_left = 16
	tip_card.add_theme_stylebox_override("panel", st)
	tip_card.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tip_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tip_card.offset_top = 104
	tip_card.custom_minimum_size.x = 560
	tip_card.visible = false
	root.add_child(tip_card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	tip_card.add_child(row)
	row.add_child(GameIcon.new(GameIcon.Kind.ANCHOR, 30))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	row.add_child(col)
	var cap := Label.new()
	cap.text = "PORADA"
	cap.theme_type_variation = "Caption"
	cap.add_theme_color_override("font_color", Palette.ACCENT)
	col.add_child(cap)
	_tip_title = Label.new()
	_tip_title.add_theme_font_override("font", UiTheme.display(true, 1))
	_tip_title.add_theme_font_size_override("font_size", 20)
	col.add_child(_tip_title)
	_tip_text = Label.new()
	_tip_text.theme_type_variation = "Mono"
	_tip_text.add_theme_font_size_override("font_size", 13)
	_tip_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_text.custom_minimum_size.x = 380
	col.add_child(_tip_text)
	var buttons := VBoxContainer.new()
	buttons.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(buttons)
	var ok := _plain("ROZUMIEM")
	ok.pressed.connect(hide_tip)
	buttons.add_child(ok)
	var off := Button.new()
	off.text = "bez porad"
	off.flat = true
	off.focus_mode = Control.FOCUS_NONE
	off.add_theme_font_size_override("font_size", 12)
	off.pressed.connect(func():
		hide_tip()
		tips_check.button_pressed = false)
	buttons.add_child(off)


func show_tip(title: String, text: String) -> void:
	_tip_title.text = title
	_tip_text.text = text
	tip_card.visible = true
	if _tip_tween and _tip_tween.is_valid():
		_tip_tween.kill()
	tip_card.modulate.a = 0.0
	tip_card.offset_top = 90
	_tip_tween = create_tween().set_parallel(true)
	_tip_tween.tween_property(tip_card, "modulate:a", 1.0, 0.25)
	_tip_tween.tween_property(tip_card, "offset_top", 104.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hide_tip() -> void:
	tip_card.visible = false


## Baner zatopienia (decyzja 008): duży napis z klasą okrętu na środku ekranu,
## także nad obrazem z kamery dowódcy.
func _build_banner() -> void:
	# Pasek przyciemnienia przez całą szerokość ekranu, żeby napis był czytelny na każdym tle.
	banner = PanelContainer.new()
	var band := StyleBoxFlat.new()
	band.bg_color = Color(0.03, 0.045, 0.055, 0.72)
	band.content_margin_top = 18
	band.content_margin_bottom = 18
	banner.add_theme_stylebox_override("panel", band)
	banner.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	banner.anchor_top = 0.5
	banner.anchor_bottom = 0.5
	banner.offset_top = -190
	banner.offset_bottom = -20
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.modulate.a = 0.0
	banner.visible = false
	root.add_child(banner)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(col)
	_banner_caption = Label.new()
	_banner_caption.theme_type_variation = "Caption"
	_banner_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_caption.add_theme_font_size_override("font_size", 16)
	col.add_child(_banner_caption)
	col.add_child(_banner_line())
	_banner_title = Label.new()
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title.add_theme_font_override("font", UiTheme.display(true, 10))
	_banner_title.add_theme_font_size_override("font_size", 76)
	_banner_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	_banner_title.add_theme_constant_override("shadow_offset_y", 3)
	col.add_child(_banner_title)
	col.add_child(_banner_line())
	_banner_sub = Label.new()
	_banner_sub.theme_type_variation = "Mono"
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.add_theme_font_size_override("font_size", 15)
	_banner_sub.add_theme_color_override("font_color", Palette.TEXT)
	col.add_child(_banner_sub)


func _banner_line() -> Control:
	var holder := CenterContainer.new()
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(560, 2)
	line.pivot_offset = Vector2(280, 1)
	holder.add_child(line)
	_banner_lines.append(line)
	return holder


## Pokazuje baner zatopienia; `mine` = zatopiliśmy okręt wroga.
func show_sunk_banner(ship_class: String, mine: bool, remaining: int) -> void:
	var color := Palette.SUNK if mine else Palette.INVALID
	_banner_caption.text = "OKRĘT WROGA ZATOPIONY" if mine else "STRACILIŚMY OKRĘT"
	_banner_caption.add_theme_color_override("font_color", color)
	_banner_title.text = ship_class.to_upper()
	_banner_title.add_theme_color_override("font_color", Palette.TEXT)
	_banner_sub.text = ("Flocie wroga zostało %d z 10 okrętów" if mine else "Na wodzie zostało nam %d z 10 okrętów") % remaining
	for l in _banner_lines:
		l.color = color
		l.scale.x = 0.0
	if _banner_tween:
		_banner_tween.kill()
	banner.visible = true
	banner.modulate.a = 0.0
	_banner_title.scale = Vector2.ONE
	_banner_tween = create_tween()
	_banner_tween.tween_property(banner, "modulate:a", 1.0, 0.15)
	_banner_tween.set_parallel(true)
	for l in _banner_lines:
		_banner_tween.tween_property(l, "scale:x", 1.0, 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_banner_tween.set_parallel(false)
	_banner_tween.tween_interval(1.9)
	_banner_tween.tween_property(banner, "modulate:a", 0.0, 0.5)
	_banner_tween.tween_callback(func(): banner.visible = false)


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
	_feed_chrome.append(scan)
	var frame := FeedFrame.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feed.add_child(frame)
	_feed_chrome.append(frame)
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
	# Rozmycie planszy pod menu w trakcie bitwy i po niej (wydanie 4.2).
	_menu_blur = ShaderMaterial.new()
	_menu_blur.shader = MENU_BLUR_SHADER
	_menu_blur.set_shader_parameter("tint", shade.color)
	_menu_blur.set_shader_parameter("amount", 0.0)
	shade.material = _menu_blur
	root.add_child(shade)
	menu = shade
	# Animowana róża wiatrów nad rozmyciem, po prawej od panelu (wydanie 4.2.1).
	_menu_compass = MenuCompass.new()
	_menu_compass.modulate.a = 0.0
	shade.add_child(_menu_compass)
	var panel := PanelContainer.new()
	_menu_panel = panel
	_menu_compass.panel = panel
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = Palette.ACCENT_DIM
	style.border_width_right = 2
	style.content_margin_left = 48
	style.content_margin_right = 40
	style.content_margin_top = 26
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	panel.custom_minimum_size.x = 540  # od 3.1 tyle samo w bitwie i poza nią
	var backdrop := ChartBackdrop.new()
	shade.add_child(backdrop)
	backdrop.follow = panel
	shade.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var flags := SignalFlags.new("STATKI")
	box.add_child(flags)
	# Podtytuł obok napisu STATKI, a nie w osobnym wierszu (wydanie 4.2): zwolnione miejsce
	# zajmuje baner Stoczni, a menu dalej się nie przewija.
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 18)
	menu_title = Label.new()
	menu_title.text = "STATKI"
	menu_title.theme_type_variation = "Title"
	title_row.add_child(menu_title)
	var cap := Label.new()
	cap.text = "BITWA MORSKA\nTRYB DOWÓDCY"
	cap.theme_type_variation = "Caption"
	cap.add_theme_color_override("font_color", Palette.ACCENT)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(cap)
	box.add_child(title_row)
	# Nagłówek zawsze na wierzchu: stopień i portfel, niezależnie od zakładki.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	var career := _build_career_row()
	career.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(career)
	head.add_child(_build_wallet_row())
	box.add_child(head)
	box.add_child(_build_tab_bar())
	var scroll := ScrollContainer.new()
	_menu_scroll = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 14)
	scroll.add_child(pad)
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(pages)
	for t in TAB_NAMES.size():
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 10)
		page.visible = t == Tab.BATTLE
		pages.add_child(page)
		_tab_pages.append(page)
	_main_page = _tab_pages[Tab.BATTLE]
	_settings_page = _tab_pages[Tab.OPTIONS]
	_build_battle_tab(_tab_pages[Tab.BATTLE])
	_build_voyages_tab(_tab_pages[Tab.VOYAGES])
	_build_career_tab(_tab_pages[Tab.CAREER])
	_build_net_tab(_tab_pages[Tab.NET])
	_build_settings_page(_settings_page)
	# Główne przyciski przypięte pod zakładkami: zawsze w tym samym miejscu.
	box.add_child(_build_menu_actions())
	_keys_label = Label.new()
	_keys_label.theme_type_variation = "Mono"
	_keys_label.add_theme_font_size_override("font_size", 12)
	_keys_label.add_theme_color_override("font_color", Palette.HOLO_DIM)
	_keys_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_keys_label.text = "Q / E zakładki · Enter nowa bitwa · Esc powrót"
	box.add_child(_keys_label)


## Pasek zakładek menu (wydanie 2.2). Kategorie jak w grach z rozbudowanym menu:
## najpierw granie, potem postępy, gra z ludźmi i opcje.
func _build_tab_bar() -> Control:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 4)
	var group := ButtonGroup.new()
	for t in TAB_NAMES.size():
		var b := _toggle(TAB_NAMES[t], group)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 38
		b.button_pressed = t == Tab.BATTLE
		b.pressed.connect(func(): select_tab(t))
		# W przeglądarce nie ma gry sieciowej (decyzja 024).
		b.visible = _tab_available(t)
		bar.add_child(b)
		_tab_buttons.append(b)
	return bar


func _tab_available(t: int) -> bool:
	return not (t == Tab.NET and Platform.is_web())


func select_tab(t: int) -> void:
	var changed := t != _tab
	_tab = t
	for i in _tab_pages.size():
		_tab_pages[i].visible = i == t
		_tab_buttons[i].set_pressed_no_signal(i == t)
	if _menu_scroll:
		_menu_scroll.scroll_vertical = 0
	if changed and menu.visible:
		_stagger(_tab_pages[t])


func _build_wallet_row() -> Control:
	_wallet_row = HBoxContainer.new()
	_wallet_row.add_theme_constant_override("separation", 6)
	_wallet_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_wallet_row.add_child(GameIcon.new(GameIcon.Kind.COIN, 22))
	wallet_label = _wallet_num(GameIcon.GOLD)
	_wallet_row.add_child(wallet_label)
	_wallet_row.add_child(_gap_w(8))
	_wallet_row.add_child(GameIcon.new(GameIcon.Kind.MEDAL, 22))
	medals_label = _wallet_num(Color("#9cc9f0"))
	_wallet_row.add_child(medals_label)
	_wallet_row.tooltip_text = "Monety i medale: wydajesz je w Stoczni."
	return _wallet_row


## Przypięte przyciski. Poza bitwą: „Nowa bitwa” i „Wyjście”. W bitwie (wydanie 3.1):
## „Wróć do bitwy”, a pod nim „Zakończ bitwę” i „Wyjście”, oba z potwierdzeniem.
func _build_menu_actions() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.add_child(_build_shipyard_banner())
	resume_button = Button.new()
	resume_button.text = "WRÓĆ DO BITWY"
	resume_button.theme_type_variation = "ActionButton"
	resume_button.focus_mode = Control.FOCUS_NONE
	resume_button.pressed.connect(func(): resume_requested.emit())
	col.add_child(resume_button)
	# Stara notka pod przyciskiem trafiła do linii klawiszy (mniej wierszy, menu bez przewijania).
	resume_note = _muted("")
	resume_note.visible = false
	new_game_button = Button.new()
	new_game_button.text = "NOWA BITWA"
	new_game_button.theme_type_variation = "ActionButton"
	new_game_button.focus_mode = Control.FOCUS_NONE
	new_game_button.pressed.connect(func(): _wipe.cover(func(): new_game_requested.emit()))
	# Wyjście z gry obok nowej bitwy (wydanie 2.3): duże i widoczne, a nie schowane w opcjach.
	var main_row := HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 8)
	_new_game_row = main_row
	new_game_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_row.add_child(new_game_button)
	# Zakończenie bitwy w tym samym miejscu co „Nowa bitwa” (wydanie 3.1).
	leave_button = Button.new()
	leave_button.text = "ZAKOŃCZ BITWĘ"
	leave_button.theme_type_variation = "ExitButton"
	leave_button.focus_mode = Control.FOCUS_NONE
	leave_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leave_button.tooltip_text = "Przerywa bitwę i wraca do menu. Partia nie liczy się do kariery."
	leave_button.visible = false
	leave_button.pressed.connect(_on_leave_pressed)
	main_row.add_child(leave_button)
	exit_button = Button.new()
	exit_button.text = "WYJŚCIE"
	exit_button.theme_type_variation = "ExitButton"
	exit_button.focus_mode = Control.FOCUS_NONE
	exit_button.tooltip_text = "Zamyka grę. Postęp kariery jest zapisany."
	var power := GameIcon.new(GameIcon.Kind.EXIT, 30)
	power.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	power.position = Vector2(16, -15)
	exit_button.add_child(power)
	exit_button.pressed.connect(_on_exit_pressed)
	# Przeglądarka nie pozwala grze zamknąć karty (decyzja 024).
	exit_button.visible = not Platform.is_web()
	main_row.add_child(exit_button)
	col.add_child(main_row)
	# Główny przycisk delikatnie „oddycha”, żeby menu nie było martwe.
	var breathe := new_game_button.create_tween().set_loops()
	breathe.tween_property(new_game_button, "self_modulate", Color(1.16, 1.12, 1.08), 1.1).set_trans(Tween.TRANS_SINE)
	breathe.tween_property(new_game_button, "self_modulate", Color.WHITE, 1.1).set_trans(Tween.TRANS_SINE)
	return col


## Baner Stoczni (wydanie 4.2): duży złoty przycisk nad „Nową bitwą”, na każdej zakładce.
## Wcześniej Stocznia była schowana na dole zakładki WYPRAWY. W trakcie bitwy go nie ma:
## zakupy działają od następnej partii, a menu w bitwie ma już dwa rzędy przycisków.
func _build_shipyard_banner() -> Button:
	shipyard_banner = Button.new()
	shipyard_banner.text = "STOCZNIA"
	shipyard_banner.theme_type_variation = "ShipyardButton"
	shipyard_banner.alignment = HORIZONTAL_ALIGNMENT_LEFT
	shipyard_banner.focus_mode = Control.FOCUS_NONE
	shipyard_banner.custom_minimum_size.y = 52
	UiTheme.with_icon(shipyard_banner, GameIcon.Kind.ANCHOR, 30)
	shipyard_banner.pressed.connect(func(): shipyard_requested.emit())
	# Co jest w środku: po prawej, drobnym pismem, żeby nazwa została czytelna.
	var sub := Label.new()
	sub.text = "ULEPSZENIA · DOWÓDCY\nMALOWANIA"
	sub.theme_type_variation = "Caption"
	sub.add_theme_color_override("font_color", Color("#c9a35a"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	sub.offset_left = -220
	sub.offset_right = -22
	shipyard_banner.add_child(sub)
	# Złota plakietka „N DO KUPIENIA”, gdy stać gracza na ulepszenie albo malowanie.
	_shipyard_badge = Label.new()
	_shipyard_badge.theme_type_variation = "Mono"
	_shipyard_badge.add_theme_font_size_override("font_size", 12)
	_shipyard_badge.add_theme_color_override("font_color", Color("#1a0d05"))
	var bs := UiTheme.panel_box(GameIcon.GOLD, GameIcon.GOLD_DARK, 4)
	bs.content_margin_left = 8
	bs.content_margin_right = 8
	bs.content_margin_top = 1
	bs.content_margin_bottom = 1
	_shipyard_badge.add_theme_stylebox_override("normal", bs)
	_shipyard_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shipyard_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_shipyard_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_shipyard_badge.offset_left = -14
	_shipyard_badge.offset_right = -14
	_shipyard_badge.offset_top = -14
	_shipyard_badge.offset_bottom = -14
	_shipyard_badge.visible = false
	shipyard_banner.add_child(_shipyard_badge)
	return shipyard_banner


## Zakończenie bitwy też wymaga drugiego kliknięcia, żeby nie przerwać partii przypadkiem.
func _on_leave_pressed() -> void:
	if _leave_armed:
		_leave_armed = false
		leave_button.text = "ZAKOŃCZ BITWĘ"
		_wipe.cover(func(): leave_requested.emit())
		return
	_leave_armed = true
	leave_button.text = "NA PEWNO?"
	get_tree().create_timer(2.5).timeout.connect(func():
		_leave_armed = false
		leave_button.text = "ZAKOŃCZ BITWĘ")


## W trakcie bitwy wyjście wymaga drugiego kliknięcia, żeby nie przerwać partii przypadkiem.
func _on_exit_pressed() -> void:
	if not resume_button.visible or _exit_armed:
		quit_requested.emit()
		return
	_exit_armed = true
	exit_button.text = "NA PEWNO?"
	get_tree().create_timer(2.5).timeout.connect(func():
		_exit_armed = false
		exit_button.text = "WYJŚCIE")


## Zakładka BITWA (wydanie 3.1): najpierw tryb gry, potem przeciwnik i akwen.
## Opcje własnej bitwy pokazują się na dole tylko w tym trybie.
func _build_battle_tab(page: VBoxContainer) -> void:
	page.add_child(_menu_section("Tryb gry"))
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 4)
	var mode_group := ButtonGroup.new()
	classic_button = _toggle("KLASYCZNA", mode_group)
	classic_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	classic_button.button_pressed = true
	classic_button.pressed.connect(func():
		_describe_mode(false, false)
		rejs_selected.emit(false))
	mode_row.add_child(classic_button)
	rejs_button = _toggle("REJS", mode_group)
	rejs_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rejs_button.pressed.connect(func():
		_describe_mode(true, false)
		rejs_selected.emit(true))
	mode_row.add_child(rejs_button)
	custom_button = _toggle("WŁASNA BITWA", mode_group)
	custom_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_button.pressed.connect(func():
		_describe_mode(false, true)
		custom_selected.emit()
		_emit_custom())
	mode_row.add_child(custom_button)
	_mode_buttons = [classic_button, rejs_button, custom_button]
	page.add_child(mode_row)
	mode_note = _muted("")
	page.add_child(mode_note)
	page.add_child(_menu_section("Przeciwnik"))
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
	page.add_child(diff_row)
	page.add_child(_menu_section("Akwen"))
	var sea_row := HBoxContainer.new()
	sea_row.add_theme_constant_override("separation", 4)
	var sea_group := ButtonGroup.new()
	for entry in Seas.LIST:
		var id: String = entry["id"]
		var b := _toggle(str(entry["name"]).to_upper(), sea_group)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.button_pressed = id == Seas.BALTIC
		b.pressed.connect(func():
			_sea = id
			_describe_sea(-1)
			sea_selected.emit(id))
		sea_row.add_child(b)
		sea_buttons[id] = b
	page.add_child(sea_row)
	sea_note = _muted("")
	page.add_child(sea_note)
	page.add_child(_build_custom_box())
	_describe_mode(false)


## Wybiera tryb gry tak, jakby gracz kliknął (0 klasyczna, 1 Rejs, 2 własna bitwa).
func select_mode(m: int) -> void:
	var b := _mode_buttons[clampi(m, 0, _mode_buttons.size() - 1)]
	b.button_pressed = true
	b.pressed.emit()


## Zakładka WYPRAWY (wydanie 3.1): wszystko poza zwykłą bitwą. Port co dzień, kampania,
## okręt flagowy, każde z jednym zdaniem opisu. Stocznia ma baner nad głównymi przyciskami.
func _build_voyages_tab(page: VBoxContainer) -> void:
	page.add_child(_menu_section("Co dzień"))
	port_button = _plain("PORT")
	port_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	port_button.custom_minimum_size.y = 44
	UiTheme.with_icon(port_button, GameIcon.Kind.CHEST, 26)
	port_button.tooltip_text = "Nagroda za codzienne odwiedziny i zagadka floty dnia."
	port_button.pressed.connect(func(): port_requested.emit())
	page.add_child(port_button)
	page.add_child(_muted("Nagroda za odwiedziny, skrzynia co siedem dni i zagadka floty dnia."))
	page.add_child(_menu_section("Bitwy specjalne"))
	campaign_button = _plain("KAMPANIA  ·  KONTRAKTY")
	campaign_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UiTheme.with_icon(campaign_button, GameIcon.Kind.STAR, 20)
	campaign_button.tooltip_text = "Dziesięć bitew z warunkami, gwiazdki i nagrody."
	campaign_button.pressed.connect(func(): campaign_requested.emit())
	page.add_child(campaign_button)
	page.add_child(_muted("Dziesięć bitew z warunkami. Za każdą do trzech gwiazdek."))
	flagship_button = _plain("OKRĘT FLAGOWY  ·  WYDARZENIE")
	flagship_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UiTheme.with_icon(flagship_button, GameIcon.Kind.SHIP, 20)
	flagship_button.tooltip_text = "Bitwa z pięciopolowym okrętem flagowym w pełnym pancerzu i jego eskortą.\nGrasz z ulepszeniami Rejsu. Pierwsza wygrana dnia: +%d monet i medal." % Progression.FLAGSHIP_WIN_COINS
	flagship_button.pressed.connect(func(): flagship_requested.emit())
	page.add_child(flagship_button)
	page.add_child(_muted("Pancerny okręt flagowy z eskortą i paskiem życia. Grasz z ulepszeniami Rejsu."))
	# Stocznia od 4.2 ma własny baner nad „Nową bitwą”, widoczny na każdej zakładce.


## Zakładka KARIERA: misje dnia, dziennik kapitana z powtórkami i nowości.
func _build_career_tab(page: VBoxContainer) -> void:
	page.add_child(_build_missions_box())
	page.add_child(_build_weekly_box())
	page.add_child(_menu_section("Historia"))
	var card_button := _plain("KARTA KAPITANA  ·  OSIĄGNIĘCIA")
	card_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UiTheme.with_icon(card_button, GameIcon.Kind.STAR, 20)
	card_button.tooltip_text = "Rekordy, galeria osiągnięć i trzy najbliższe cele."
	card_button.pressed.connect(func(): captain_card_requested.emit())
	page.add_child(card_button)
	var log_button := _plain("DZIENNIK KAPITANA  ·  POWTÓRKI")
	log_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UiTheme.with_icon(log_button, GameIcon.Kind.SHIP, 20)
	log_button.tooltip_text = "Statystyki i ostatnie bitwy, każdą można obejrzeć jeszcze raz."
	log_button.pressed.connect(func(): log_requested.emit())
	page.add_child(log_button)
	var news_button := _plain("CO NOWEGO W WERSJI %s" % WhatsNew.VERSION)
	news_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UiTheme.with_icon(news_button, GameIcon.Kind.MEDAL, 20)
	news_button.pressed.connect(func(): whats_new.open())
	page.add_child(news_button)


## Zakładka SIEĆ: gra z drugim człowiekiem w sieci lokalnej albo przez internet.
func _build_net_tab(page: VBoxContainer) -> void:
	page.add_child(_menu_section("Utwórz grę"))
	page.add_child(_muted("Ty jesteś gospodarzem. Przeciwnik wpisze adres, który pokaże się poniżej."))
	var host := _plain("UTWÓRZ GRĘ")
	host.pressed.connect(func(): host_requested.emit())
	page.add_child(host)
	page.add_child(_menu_section("Dołącz do gry"))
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
	page.add_child(join_row)
	net_status = _muted("LAN lub internet (port UDP %d). Gra sieciowa toczy się na klasycznych zasadach." % NetMatch.PORT)
	page.add_child(net_status)


## Kariera dowódcy (decyzja 015): naszywka, stopień i pasek XP do następnego awansu.
func _build_career_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	rank_badge = RankBadge.new(0, 34)
	row.add_child(rank_badge)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	rank_label = Label.new()
	rank_label.add_theme_font_override("font", UiTheme.display(true, 1))
	rank_label.add_theme_font_size_override("font_size", 18)
	rank_label.add_theme_color_override("font_color", GameIcon.GOLD)
	rank_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(rank_label)
	rank_xp_label = Label.new()
	rank_xp_label.theme_type_variation = "Mono"
	rank_xp_label.add_theme_font_size_override("font_size", 12)
	rank_xp_label.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	top.add_child(rank_xp_label)
	rank_bar = ProgressBar.new()
	rank_bar.show_percentage = false
	rank_bar.custom_minimum_size = Vector2(0, 6)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.08)
	var fill := StyleBoxFlat.new()
	fill.bg_color = GameIcon.GOLD
	rank_bar.add_theme_stylebox_override("background", bg)
	rank_bar.add_theme_stylebox_override("fill", fill)
	col.add_child(rank_bar)
	row.tooltip_text = "Stopień dowódcy. XP zdobywasz w każdej partii, a awans daje monety (co trzeci stopień także medal)."
	return row


## Misje dnia (wydanie 1.2): trzy wiersze z postępem, odświeżane razem z portfelem.
func _build_missions_box() -> Control:
	var panel := PanelContainer.new()
	var st := UiTheme.panel_box(Color(0.04, 0.08, 0.1, 0.75), Color(Palette.STEEL_LINE, 0.8), 6)
	st.set_content_margin_all(8)
	st.content_margin_left = 10
	panel.add_theme_stylebox_override("panel", st)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	missions_title = Label.new()
	missions_title.theme_type_variation = "Caption"
	missions_title.add_theme_color_override("font_color", Palette.ACCENT)
	col.add_child(missions_title)
	missions_box = VBoxContainer.new()
	missions_box.add_theme_constant_override("separation", 3)
	col.add_child(missions_box)
	panel.tooltip_text = "Nowe misje codziennie o północy. Za komplet misji dnia dostajesz medal."
	return panel


## Wyzwania tygodnia (wydanie 2.7): ramka jak misje dnia, z postępem i nagrodą.
func _build_weekly_box() -> Control:
	var panel := PanelContainer.new()
	var st := UiTheme.panel_box(Color(0.06, 0.07, 0.1, 0.75), Color(GameIcon.GOLD, 0.45), 6)
	st.set_content_margin_all(8)
	st.content_margin_left = 10
	panel.add_theme_stylebox_override("panel", st)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	weekly_title = Label.new()
	weekly_title.theme_type_variation = "Caption"
	weekly_title.add_theme_color_override("font_color", GameIcon.GOLD)
	col.add_child(weekly_title)
	weekly_box = VBoxContainer.new()
	weekly_box.add_theme_constant_override("separation", 3)
	col.add_child(weekly_box)
	panel.tooltip_text = "Nowe wyzwania w każdy poniedziałek. Każde daje monety i medal."
	return panel


func _refresh_weekly(profile: PlayerProfile) -> void:
	for child in weekly_box.get_children():
		weekly_box.remove_child(child)
		child.queue_free()
	var ids := profile.weekly_today(Time.get_date_string_from_system())
	var done := 0
	for id in ids:
		var w := Weekly.find(id)
		var finished := profile.weekly_claimed.has(id)
		if finished:
			done += 1
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var mark := Label.new()
		mark.text = "✔" if finished else "★"
		mark.add_theme_color_override("font_color", Palette.VALID if finished else GameIcon.GOLD)
		mark.custom_minimum_size.x = 14
		row.add_child(mark)
		var text := Label.new()
		text.text = Weekly.describe(w)
		text.theme_type_variation = "Mono"
		text.add_theme_font_size_override("font_size", 12)
		text.add_theme_color_override("font_color", Palette.TEXT_MUTED if finished else Palette.TEXT)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(text)
		var value := Label.new()
		value.theme_type_variation = "Mono"
		value.add_theme_font_size_override("font_size", 12)
		value.add_theme_color_override("font_color", Palette.VALID if finished else GameIcon.GOLD)
		value.text = "OK" if finished else "%d/%d  +%d" % [int(profile.weekly_progress.get(id, 0)), int(w["target"]), int(w["coins"])]
		row.add_child(value)
		weekly_box.add_child(row)
	weekly_title.text = "WYZWANIA TYGODNIA  %d/%d  ·  MONETY I MEDAL ZA KAŻDE" % [done, ids.size()]


func _refresh_missions(profile: PlayerProfile) -> void:
	for child in missions_box.get_children():
		missions_box.remove_child(child)
		child.queue_free()
	var ids := profile.missions_today()
	var done := 0
	for id in ids:
		var m := Missions.find(id)
		var finished := profile.mission_done(id)
		if finished:
			done += 1
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var mark := Label.new()
		mark.text = "✔" if finished else "•"
		mark.add_theme_color_override("font_color", Palette.VALID if finished else Palette.TEXT_MUTED)
		mark.custom_minimum_size.x = 14
		row.add_child(mark)
		var text := Label.new()
		text.text = Missions.describe(m)
		text.theme_type_variation = "Mono"
		text.add_theme_font_size_override("font_size", 12)
		text.add_theme_color_override("font_color", Palette.TEXT_MUTED if finished else Palette.TEXT)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(text)
		var value := Label.new()
		value.theme_type_variation = "Mono"
		value.add_theme_font_size_override("font_size", 12)
		value.add_theme_color_override("font_color", Palette.VALID if finished else GameIcon.GOLD)
		value.text = "+%d" % int(m["coins"]) if not finished else "OK"
		if not finished and int(m["target"]) > 1:
			value.text = "%d/%d  +%d" % [profile.mission_value(id), int(m["target"]), int(m["coins"])]
		row.add_child(value)
		missions_box.add_child(row)
	missions_title.text = "MISJE DNIA  %d/%d" % [done, ids.size()] + ("  ·  KOMPLET" if done == ids.size() else "  ·  KOMPLET = +1 MEDAL")


## Ekran ustawień: wszystko w jednym miejscu, zmiany działają od razu i są zapisywane.
func _build_settings_page(outer: VBoxContainer) -> void:
	# Opcje w trzech podzakładkach (wydanie 3.1), żeby nic nie trzeba było przewijać.
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 4)
	var group := ButtonGroup.new()
	for i in OPTION_PAGES.size():
		var b := _toggle(OPTION_PAGES[i], group)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 13)
		b.button_pressed = i == 0
		b.pressed.connect(func(): select_option_page(i))
		bar.add_child(b)
		_option_buttons.append(b)
	outer.add_child(bar)
	outer.add_child(_muted("Zmiany działają od razu i są zapisywane."))
	for i in OPTION_PAGES.size():
		var sub := VBoxContainer.new()
		sub.add_theme_constant_override("separation", 10)
		sub.visible = i == 0
		outer.add_child(sub)
		_option_pages.append(sub)
	var page := _option_pages[0]
	page.add_child(_menu_section("Dźwięk i ekran"))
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
	page.add_child(vol_row)
	fullscreen_check = CheckButton.new()
	fullscreen_check.text = "Pełny ekran"
	fullscreen_check.focus_mode = Control.FOCUS_NONE
	fullscreen_check.toggled.connect(func(on: bool): fullscreen_toggled.emit(on))
	page.add_child(fullscreen_check)
	music_check = CheckButton.new()
	music_check.text = "Muzyka (nastrój bitwy)"
	music_check.focus_mode = Control.FOCUS_NONE
	music_check.tooltip_text = "Spokojna na początku, smutna, gdy przegrywasz,\ngroźna w końcówce bitwy."
	music_check.toggled.connect(func(on: bool): music_toggled.emit(on))
	page.add_child(music_check)
	weather_check = CheckButton.new()
	weather_check.text = "Pogoda dynamiczna"
	weather_check.focus_mode = Control.FOCUS_NONE
	weather_check.tooltip_text = "Cisza, wiatr, deszcz i sztorm z piorunami,\na pod koniec bitwy czerwone, mroczne niebo."
	weather_check.toggled.connect(func(on: bool): weather_toggled.emit(on))
	page.add_child(weather_check)
	var tod_row := HBoxContainer.new()
	tod_row.add_theme_constant_override("separation", 4)
	var tod_label := Label.new()
	tod_label.text = "Pora dnia"
	tod_label.custom_minimum_size.x = 150
	tod_row.add_child(tod_label)
	var tod_group := ButtonGroup.new()
	for m in [0, 1]:
		var b := _toggle(["DZIEŃ", "ZACHÓD SŁOŃCA"][m], tod_group)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): time_of_day_selected.emit(m))
		time_buttons[m] = b
		tod_row.add_child(b)
	page.add_child(tod_row)
	var q_row := HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 4)
	var q_label := Label.new()
	q_label.text = "Jakość grafiki"
	q_label.custom_minimum_size.x = 150
	q_row.add_child(q_label)
	var q_group := ButtonGroup.new()
	for lv in [0, 1, 2, 3]:
		var b := _toggle(QualityPick.NAMES[lv], q_group)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): quality_selected.emit(lv))
		quality_buttons[lv] = b
		# W przeglądarce (WebGL 2) nie ma odbić, mgły ani światła odbitego z Wysokiej i Ultra.
		b.visible = lv <= QualityPick.Level.MEDIUM or not Platform.is_web()
		q_row.add_child(b)
	page.add_child(q_row)
	if Platform.is_web():
		page.add_child(_muted("Niska: dla słabszych komputerów. Odbicia w wodzie, mgła i najlepsze cienie są tylko w wersji na komputer."))
	else:
		page.add_child(_muted("Niska: dla słabszych komputerów. Wysoka: odbicia w wodzie i mgła. Ultra: światło odbite i najlepsze cienie, dla mocnych kart."))

	page = _option_pages[1]
	page.add_child(_menu_section("Strzał i kamera"))
	var cam_label := Label.new()
	cam_label.text = "Zbliżenie kamery przy strzale"
	page.add_child(cam_label)
	var cam_row := HBoxContainer.new()
	cam_row.add_theme_constant_override("separation", 4)
	var cam_group := ButtonGroup.new()
	var cam_labels := {AttackDirector.CameraMode.ALWAYS: "ZAWSZE", AttackDirector.CameraMode.HITS_ONLY: "PRZY TRAFIENIU", AttackDirector.CameraMode.OFF: "NIGDY"}
	for m in cam_labels:
		var b := _toggle(cam_labels[m], cam_group)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			_describe_camera(m)
			camera_mode_selected.emit(m))
		camera_buttons[m] = b
		cam_row.add_child(b)
	page.add_child(cam_row)
	camera_note = _muted("")
	page.add_child(camera_note)
	var view_label := Label.new()
	view_label.text = "Widok własnego strzału"
	page.add_child(view_label)
	var view_row := HBoxContainer.new()
	view_row.add_theme_constant_override("separation", 4)
	var view_group := ButtonGroup.new()
	for v in [AttackDirector.ShotView.SCOPE, AttackDirector.ShotView.COMMANDER]:
		var b := _toggle("LORNETKA" if v == AttackDirector.ShotView.SCOPE else "KAMERA DOWÓDCY", view_group)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): shot_view_selected.emit(v))
		shot_view_buttons[v] = b
		view_row.add_child(b)
	page.add_child(view_row)

	page.add_child(_menu_section("Panele w bitwie"))
	fleets_check = _panel_check("Stan obu flot", func(on: bool): show_fleets = on)
	page.add_child(fleets_check)
	log_check = _panel_check("Dziennik ostrzału", func(on: bool): show_log = on)
	page.add_child(log_check)
	hints_check = _panel_check("Podpowiedzi sterowania", func(on: bool): show_hints = on)
	page.add_child(hints_check)
	page.add_child(_muted("W bitwie klawisz Tab chowa i przywraca panele boczne."))

	page = _option_pages[2]
	page.add_child(_menu_section("Tempo"))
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
	page.add_child(speed_row)
	page.add_child(_menu_section("Zasady"))
	exclude_check = CheckButton.new()
	exclude_check.text = "Wykluczaj pola wokół zatopionych"
	exclude_check.focus_mode = Control.FOCUS_NONE
	exclude_check.toggled.connect(func(on: bool): auto_exclude_toggled.emit(on))
	page.add_child(exclude_check)
	tips_check = CheckButton.new()
	tips_check.text = "Porady dla nowych graczy"
	tips_check.focus_mode = Control.FOCUS_NONE
	tips_check.tooltip_text = "Krótkie wskazówki przy pierwszym rozstawieniu, strzale, trafieniu...\nWłączenie pokazuje je wszystkie od nowa."
	tips_check.toggled.connect(func(on: bool): tips_toggled.emit(on))
	page.add_child(tips_check)
	page.add_child(_menu_section("Dostępność"))
	calm_check = CheckButton.new()
	calm_check.text = "Łagodne efekty (słabe błyski, mniej ruchu)"
	calm_check.focus_mode = Control.FOCUS_NONE
	calm_check.tooltip_text = "Pioruny prawie nie rozjaśniają ekranu, a przyciski nie podskakują.\nDla osób wrażliwych na błyski i ruch."
	calm_check.toggled.connect(func(on: bool): calm_toggled.emit(on))
	page.add_child(calm_check)


func select_option_page(i: int) -> void:
	for k in _option_pages.size():
		_option_pages[k].visible = k == i
		_option_buttons[k].set_pressed_no_signal(k == i)


func _muted(text: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = "Mono"
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = text
	return l


func _describe_camera(mode: int) -> void:
	match mode:
		AttackDirector.CameraMode.ALWAYS:
			camera_note.text = "Kamera dowódcy podpływa do celu przy każdym strzale."
		AttackDirector.CameraMode.HITS_ONLY:
			camera_note.text = "Zbliżenie tylko przy trafieniach; pudła widać od razu na mapie."
		_:
			camera_note.text = "Wszystkie strzały oglądasz z widoku mapy."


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
	_end_panel = panel
	var style := UiTheme.panel_box(Color(0, 0, 0, 0), Palette.STEEL_LINE, 12)
	style.set_content_margin_all(36)
	panel.add_theme_stylebox_override("panel", style)
	var backdrop := ChartBackdrop.new()
	backdrop.rose_center = Vector2(0.88, 0.2)
	backdrop.rose_radius = 90.0
	shade.add_child(backdrop)
	shade.move_child(backdrop, 0)
	backdrop.follow = panel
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
	_end_rewards = VBoxContainer.new()
	_end_rewards.add_theme_constant_override("separation", 6)
	_end_rewards.visible = false
	box.add_child(_end_rewards)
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
	again.pressed.connect(func(): _wipe.cover(func(): again_requested.emit()))
	end_again = again
	row.add_child(again)
	var to_menu := _plain("MENU")
	to_menu.pressed.connect(func(): _wipe.cover(func(): leave_requested.emit()))
	row.add_child(to_menu)
	box.add_child(row)
	end_screen.visible = false


## Menu kontekstowe pola i etykieta przy kursorze (decyzja 013).
func _build_cell_tools() -> void:
	_cell_menu = PopupMenu.new()
	_cell_menu.theme = root.theme
	_cell_menu.id_pressed.connect(func(id: int): cell_menu_chosen.emit(id))
	root.add_child(_cell_menu)
	_cell_tag = PanelContainer.new()
	var st := UiTheme.panel_box(Color("#0d1a21ec"), Color("#2f4a58"), 4)
	st.content_margin_left = 0
	st.content_margin_right = 10
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	_cell_tag.add_theme_stylebox_override("panel", st)
	_cell_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cell_tag.modulate.a = 0.0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_cell_tag.add_child(row)
	_cell_tag_bar = ColorRect.new()
	_cell_tag_bar.custom_minimum_size = Vector2(3, 0)
	row.add_child(_cell_tag_bar)
	_cell_tag_label = Label.new()
	_cell_tag_label.theme_type_variation = "Mono"
	_cell_tag_label.add_theme_font_size_override("font_size", 13)
	row.add_child(_cell_tag_label)
	root.add_child(_cell_tag)


## Pokazuje menu kontekstowe. items: {id, text, disabled} albo {separator: tekst}.
func show_cell_menu(title: String, items: Array, at: Vector2) -> void:
	hide_cell_tag()
	_cell_menu.clear()
	_cell_menu.add_separator(title)
	for item in items:
		var d: Dictionary = item
		if d.has("separator"):
			_cell_menu.add_separator(str(d["separator"]))
			continue
		_cell_menu.add_item(str(d["text"]), int(d["id"]))
		_cell_menu.set_item_disabled(_cell_menu.item_count - 1, bool(d.get("disabled", false)))
	_cell_menu.reset_size()
	var vp := root.get_viewport_rect().size
	var pos := at + Vector2(6, 6)
	pos.x = minf(pos.x, vp.x - _cell_menu.size.x - 8)
	pos.y = minf(pos.y, vp.y - _cell_menu.size.y - 8)
	_cell_menu.position = Vector2i(pos)
	_cell_menu.popup()


func is_cell_menu_open() -> bool:
	return _cell_menu.visible


## Etykieta pola przy kursorze myszy: współrzędne, stan i podpowiedź.
func show_cell_tag(text: String, color: Color, at: Vector2) -> void:
	if _cell_menu.visible:
		return
	# Ruch myszy w obrębie jednego pola przesuwa tylko etykietę (wydanie 2.1):
	# nowy tekst i ponowny układ tylko przy zmianie treści.
	if _cell_tag_label.text != text:
		_cell_tag_label.text = text
		_cell_tag.reset_size()
	_cell_tag_bar.color = color
	var vp := root.get_viewport_rect().size
	var pos := at + Vector2(22, 20)
	if pos.x + _cell_tag.size.x > vp.x - 8:
		pos.x = at.x - _cell_tag.size.x - 14
	_cell_tag.position = pos
	if _cell_tag.modulate.a < 1.0 and (_tag_tween == null or not _tag_tween.is_running()):
		_tag_tween = _cell_tag.create_tween()
		_tag_tween.tween_property(_cell_tag, "modulate:a", 1.0, 0.12)


func hide_cell_tag() -> void:
	if _tag_tween and _tag_tween.is_valid():
		_tag_tween.kill()
	_cell_tag.modulate.a = 0.0


func _gap_w(w: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.x = w
	return c


func _wallet_num(color: Color) -> Label:
	var l := Label.new()
	l.theme_type_variation = "Mono"
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", color)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c


# ---------- API ----------

func show_menu(on: bool) -> void:
	if on:
		open_menu(false)
	else:
		close_menu()


## Otwiera menu; `in_game` = w trakcie bitwy, więc pokazujemy „Wróć do bitwy”.
func open_menu(in_game: bool, paused := true) -> void:
	menu_in_game = in_game
	resume_button.visible = in_game
	leave_button.visible = in_game
	new_game_button.visible = not in_game
	shipyard_banner.visible = not in_game
	_leave_armed = false
	leave_button.text = "ZAKOŃCZ BITWĘ"
	if not in_game:
		_keys_label.text = "Q / E zakładki · Enter nowa bitwa · Esc powrót"
	elif paused:
		_keys_label.text = "Gra wstrzymana · Esc lub Enter wraca do bitwy · Q / E zakładki"
	else:
		_keys_label.text = "Gra sieciowa toczy się dalej · Esc wraca do bitwy · Q / E zakładki"
	select_tab(Tab.BATTLE)
	# Od 4.2.1 plansza pod menu jest rozmyta zawsze, także na pierwszym ekranie po uruchomieniu.
	_set_menu_blur(true)
	var was_visible := menu.visible
	menu.visible = true
	_refresh_layout()
	if not was_visible:
		_animate_menu_in()


## Rozmycie tła menu i róża wiatrów narastają płynnie.
func _set_menu_blur(on: bool) -> void:
	if _blur_tween and _blur_tween.is_valid():
		_blur_tween.kill()
	var target := 1.0 if on else 0.0
	if not menu.visible:
		_menu_blur.set_shader_parameter("amount", 0.0)
	if not menu.visible:
		_menu_compass.modulate.a = 0.0
	_blur_tween = create_tween().set_parallel(true)
	_blur_tween.tween_method(func(v: float): _menu_blur.set_shader_parameter("amount", v),
		float(_menu_blur.get_shader_parameter("amount")), target, 0.35).set_trans(Tween.TRANS_SINE)
	_blur_tween.tween_property(_menu_compass, "modulate:a", target, 0.6).set_trans(Tween.TRANS_SINE)


## Wejście menu: panel wsuwa się z lewej, a pozycje pojawiają się po kolei.
func _animate_menu_in() -> void:
	if _menu_tween and _menu_tween.is_valid():
		_menu_tween.kill()
	menu.modulate.a = 0.0
	_menu_panel.position.x = -48.0
	_menu_tween = create_tween().set_parallel(true)
	_menu_tween.tween_property(menu, "modulate:a", 1.0, 0.22)
	_menu_tween.tween_property(_menu_panel, "position:x", 0.0, 0.42).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_stagger(_tab_pages[_tab])


func _stagger(page: Control) -> void:
	var i := 0
	for child in page.get_children():
		if not (child is CanvasItem) or not (child as CanvasItem).visible:
			continue
		var item := child as CanvasItem
		item.modulate.a = 0.0
		var t := item.create_tween()
		t.tween_interval(0.05 + i * 0.035)
		t.tween_property(item, "modulate:a", 1.0, 0.24)
		i += 1


func close_menu() -> void:
	menu.visible = false
	menu_in_game = false
	_refresh_layout()


## Zakładka OPCJE (dawniej osobna strona ustawień).
func show_settings(on: bool) -> void:
	select_tab(Tab.OPTIONS if on else Tab.BATTLE)


## Esc w menu: z ustawień wraca do menu, z menu w trakcie bitwy wraca do gry.
func _unhandled_key_input(event: InputEvent) -> void:
	if not menu.visible or not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key := (event as InputEventKey).keycode
	if menu_overlay_open():
		return
	if key == KEY_Q or key == KEY_E:
		# Zakładki jak w grach na padzie: Q w lewo, E w prawo, w kółko.
		var step := -1 if key == KEY_Q else 1
		var next := wrapi(_tab + step, 0, TAB_NAMES.size())
		while not _tab_available(next):
			next = wrapi(next + step, 0, TAB_NAMES.size())
		select_tab(next)
		get_viewport().set_input_as_handled()
		return
	if key == KEY_ENTER or key == KEY_KP_ENTER:
		if address_edit.has_focus():
			return
		(resume_button if menu_in_game else new_game_button).pressed.emit()
		get_viewport().set_input_as_handled()
		return
	if key != KEY_ESCAPE:
		return
	if _tab != Tab.BATTLE:
		select_tab(Tab.BATTLE)
	elif menu_in_game:
		resume_requested.emit()
	get_viewport().set_input_as_handled()


## Okno nad menu (Stocznia, Kampania, Dziennik, Nowości) przejmuje klawisze.
func menu_overlay_open() -> bool:
	for o in [shipyard, campaign, captains_log, captain_card, whats_new, port, puzzle]:
		if o and (o as CanvasItem).visible:
			return true
	return false


## Jedno miejsce, które decyduje, co widać w bitwie (menu, ujęcie kamery, zakładka Widok, Tab).
func _refresh_layout() -> void:
	var battle := not menu.visible and not feed.visible
	var placing := placement_tools.visible
	top_bar.visible = battle
	_turn_line.visible = battle
	action_area.visible = battle
	var fleets := show_fleets and not _focus
	player_card.visible = fleets or placing
	enemy_card.visible = fleets and not placing
	side_left.visible = battle and (fleets or placing)
	side_right.visible = battle and show_log and not _focus
	hint_label.visible = battle and show_hints
	weapon_bar.visible = battle and _weapons_on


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
	_radar.visible = not mine
	if text == _last_turn_text:
		return
	_last_turn_text = text
	# Napis tury „wskakuje”, a pod paskiem przebiega linia w kolorze strony.
	turn_label.pivot_offset = turn_label.size / 2.0
	turn_label.scale = Vector2.ONE * 1.22
	turn_label.create_tween().tween_property(turn_label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_turn_line.color = Palette.ACCENT if mine else Palette.MISS
	_turn_line.pivot_offset = Vector2(_turn_line.size.x / 2.0, 0)
	_turn_line.scale.x = 0.0
	_turn_line.modulate.a = 1.0
	var t := _turn_line.create_tween()
	t.tween_property(_turn_line, "scale:x", 1.0, 0.35).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	t.tween_property(_turn_line, "modulate:a", 0.0, 0.6).set_delay(0.3)


func set_turn_number(n: int) -> void:
	turn_number.text = "TURA %02d" % n if n > 0 else ""


## Pogoda w górnym pasku: nazwa w kolorze nastroju, krótki „podskok” przy zmianie.
func set_weather(text: String, color: Color) -> void:
	if weather_label.text == text.to_upper():
		weather_label.add_theme_color_override("font_color", color)
		return
	weather_label.text = text.to_upper()
	weather_label.add_theme_color_override("font_color", color)
	if text == "" or not is_inside_tree():
		return
	weather_label.pivot_offset = weather_label.size * 0.5
	var tw := create_tween()
	tw.tween_property(weather_label, "scale", Vector2(1.18, 1.18), 0.12)
	tw.tween_property(weather_label, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)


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
	var texts := {BoardModel.ShotResult.MISS: "PUDŁO", BoardModel.ShotResult.HIT: "TRAFIONY", BoardModel.ShotResult.SUNK: "ZATOPIONY", BoardModel.ShotResult.DAMAGED: "PANCERZ"}
	var colors := {BoardModel.ShotResult.MISS: Palette.MISS, BoardModel.ShotResult.HIT: Palette.HIT, BoardModel.ShotResult.SUNK: Palette.SUNK, BoardModel.ShotResult.DAMAGED: Palette.ARMOR}
	var row := _log_row("%02d" % turn, "MY" if mine else "WRÓG", cell, texts[result], colors[result])
	log_list.add_child(row)
	log_list.move_child(row, 0)
	# Nowy wpis rozbłyska kolorem wyniku i gaśnie do zwykłego wyglądu.
	row.modulate = Color(colors[result].r * 1.6, colors[result].g * 1.6, colors[result].b * 1.6, 0.0)
	row.create_tween().tween_property(row, "modulate", Color.WHITE, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	while log_list.get_child_count() > LOG_ROWS:
		var last := log_list.get_child(log_list.get_child_count() - 1)
		log_list.remove_child(last)
		last.queue_free()


func show_end(won: bool, stats: String) -> void:
	var was_visible := end_screen.visible
	end_screen.visible = true
	end_title.text = "ZWYCIĘSTWO" if won else "PORAŻKA"
	end_title.add_theme_color_override("font_color", GameIcon.GOLD if won else Palette.SUNK)
	end_stats.text = stats
	if not was_visible:
		_animate_end_in()


## Raport wjeżdża: tło gaśnie, panel „wskakuje”, nagrody pojawiają się po kolei,
## a monety odliczają się od zera.
func _animate_end_in() -> void:
	if _end_tween and _end_tween.is_valid():
		_end_tween.kill()
	end_screen.modulate.a = 0.0
	_end_panel.pivot_offset = _end_panel.size / 2.0
	_end_panel.scale = Vector2.ONE * 0.9
	_end_tween = create_tween().set_parallel(true)
	_end_tween.tween_property(end_screen, "modulate:a", 1.0, 0.25)
	_end_tween.tween_property(_end_panel, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var i := 0
	for row in _end_rewards.get_children():
		var item := row as Control
		item.modulate.a = 0.0
		var t := item.create_tween()
		t.tween_interval(0.35 + i * 0.12)
		t.tween_property(item, "modulate:a", 1.0, 0.2)
		if item.has_meta("count_to"):
			var label: Label = item.get_meta("label")
			var fmt: String = item.get_meta("fmt")
			var target: int = item.get_meta("count_to")
			label.text = fmt % 0
			t.tween_method(func(v: float): label.text = fmt % roundi(v), 0.0, float(target), 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if item.has_meta("badge"):
			var icon: Control = item.get_meta("badge")
			icon.pivot_offset = icon.custom_minimum_size / 2.0
			icon.scale = Vector2.ZERO
			t.tween_property(icon, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1


## Nagrody pod raportem. Każdy wiersz: {icon: GameIcon.Kind, text: String z jednym %d,
## value: liczba do odliczenia (opcjonalnie), color, badge: wyróżnienie osiągnięcia}.
func set_end_rewards(lines: Array) -> void:
	for child in _end_rewards.get_children():
		_end_rewards.remove_child(child)
		child.queue_free()
	for line in lines:
		var d: Dictionary = line
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var icon: Control
		if d.has("rank"):
			icon = RankBadge.new(int(d["rank"]), 28)
		else:
			icon = GameIcon.new(d.get("icon", GameIcon.Kind.COIN), 24 if d.get("badge", false) else 20)
		row.add_child(icon)
		var label := Label.new()
		label.theme_type_variation = "Mono"
		label.add_theme_font_size_override("font_size", 15)
		label.add_theme_color_override("font_color", d.get("color", Palette.TEXT))
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var fmt: String = d.get("text", "")
		if d.has("value"):
			label.text = fmt % int(d["value"])
			row.set_meta("count_to", int(d["value"]))
			row.set_meta("fmt", fmt)
			row.set_meta("label", label)
		else:
			label.text = fmt
		if d.get("badge", false):
			label.add_theme_font_override("font", UiTheme.display(true, 1))
			label.add_theme_font_size_override("font_size", 19)
			row.set_meta("badge", icon)
		row.add_child(label)
		_end_rewards.add_child(row)
	_end_rewards.visible = not lines.is_empty()


## Pasek broni pokazujemy tylko w bitwie Rejsu (gdy gracz może strzelać).
func update_weapons(session: GameSession, selected: String, active: bool) -> void:
	_weapons_on = active and session != null and session.mode == GameSession.Mode.REJS
	if _weapons_on:
		weapon_bar.refresh(session, selected)
	_refresh_layout()


func refresh_wallet(profile: PlayerProfile) -> void:
	wallet_label.text = str(profile.coins)
	medals_label.text = str(profile.medals)
	var rank := profile.rank()
	_status_base = profile.coins
	_status_loot = 0.0
	status_coins.text = str(profile.coins)
	status_medals.text = str(profile.medals)
	status_rank.rank = rank
	status_rank.tooltip_text = Career.rank_name(rank)
	_refresh_port_button(profile)
	var to_buy := profile.affordable_upgrades() + profile.affordable_skins()
	_shipyard_badge.visible = to_buy > 0
	_shipyard_badge.text = "%d DO KUPIENIA" % to_buy
	_describe_sea(rank)
	var flag_open := rank >= FLAGSHIP_RANK
	flagship_button.disabled = not flag_open
	var flag_today := profile.flagship_day == Time.get_date_string_from_system()
	flagship_button.text = "OKRĘT FLAGOWY  ·  " + ("od stopnia %s" % Career.rank_name(FLAGSHIP_RANK) if not flag_open else ("POKONANY DZIŚ" if flag_today else "+%d MONET I MEDAL" % Progression.FLAGSHIP_WIN_COINS))
	flagship_button.add_theme_color_override("font_color", GameIcon.GOLD if flag_open and not flag_today else Palette.TEXT)
	show_streak(0, 0)
	rank_badge.rank = rank
	rank_label.text = Career.rank_name(rank).to_upper()
	var prog := Career.progress(profile.xp)
	rank_bar.max_value = prog.y
	rank_bar.value = prog.x
	_refresh_missions(profile)
	_refresh_weekly(profile)
	campaign_button.text = "KAMPANIA  ·  KONTRAKTY   %d/%d ★" % [Contracts.total_stars(profile.contract_stars), Contracts.CAMPAIGN.size() * 3]
	rank_xp_label.text = "%d XP · najwyższy stopień" % profile.xp if Career.is_max(rank) else "%d / %d XP do awansu" % [prog.x, prog.y]


## Opis akwenu i blokady według stopnia (rank -1 = bez zmiany blokad).
var _sea_rank := 0


func _describe_sea(rank: int) -> void:
	if rank >= 0:
		_sea_rank = rank
		for id in sea_buttons:
			var b: Button = sea_buttons[id]
			var open := Seas.is_unlocked(id, rank)
			b.disabled = not open
			b.tooltip_text = str(Seas.find(id)["desc"]) if open else "Odblokujesz w stopniu: %s" % Career.rank_name(Seas.required_rank(id))
			if not open and _sea == id:
				_sea = Seas.BALTIC
				(sea_buttons[Seas.BALTIC] as Button).button_pressed = true
				sea_selected.emit(Seas.BALTIC)
	var text := str(Seas.find(_sea)["desc"])
	if _sea != Seas.BALTIC:
		text += " Nagroda za bitwę ×%.1f." % Seas.pay(_sea)
	var locked: Array[String] = []
	for entry in Seas.LIST:
		if not Seas.is_unlocked(entry["id"], _sea_rank):
			locked.append("%s od stopnia %s" % [entry["name"], Career.rank_name(int(entry["rank"]))])
	if not locked.is_empty():
		text += "\n" + ", ".join(locked) + "."
	sea_note.text = text


func _refresh_port_button(profile: PlayerProfile) -> void:
	var today := Time.get_date_string_from_system()
	var gift := DailyReward.can_claim(profile, today)
	var riddle := profile.puzzle_day != today
	if gift:
		port_button.text = "PORT  ·  NAGRODA DNIA %d CZEKA" % DailyReward.streak_today(profile, today)
	elif riddle:
		port_button.text = "PORT  ·  ZAGADKA FLOTY DNIA"
	else:
		port_button.text = "PORT  ·  WSZYSTKO ODEBRANE, WRÓĆ JUTRO"
	port_button.add_theme_color_override("font_color", GameIcon.GOLD if gift else (Palette.TEXT if riddle else Palette.TEXT_MUTED))


## Ustawia przełącznik trybu bez wysyłania sygnału (np. po wczytaniu ustawień).
func set_rejs_mode(on: bool) -> void:
	classic_button.set_pressed_no_signal(not on)
	rejs_button.set_pressed_no_signal(on)
	_describe_mode(on)


func _describe_mode(rejs: bool, custom := false) -> void:
	if custom:
		mode_note.text = "Twoje zasady, bez ulepszeń ze Stoczni. Wybierz poniżej salwę, rafy i miny."
	else:
		mode_note.text = "Rejs: pancerz i bronie specjalne z Twojej Stoczni. Wróg ma pancerz, a na wyższych poziomach także salwy. Zakupy w Stoczni." if rejs else "Klasyczne zasady, bez ulepszeń. Monety dostajesz za każdą partię."
	if custom_box:
		custom_box.visible = custom


## Opcje własnej bitwy (wydanie 2.7): salwa, rafy i miny. Widoczne tylko w trybie „Własna bitwa”.
func _build_custom_box() -> Control:
	custom_box = VBoxContainer.new()
	custom_box.add_theme_constant_override("separation", 4)
	custom_box.visible = false
	var salvo := CheckButton.new()
	salvo.text = "Salwa: tyle strzałów, ile masz okrętów"
	salvo.focus_mode = Control.FOCUS_NONE
	salvo.button_pressed = true
	salvo.tooltip_text = "Każda strona strzela w turze tyle razy, ile jej okrętów jeszcze pływa.\nTrafienie nie daje dodatkowego strzału. Strata okrętu osłabia ogień."
	salvo.toggled.connect(func(on: bool):
		_custom["salvo"] = on
		_emit_custom())
	custom_box.add_child(salvo)
	custom_box.add_child(_option_row("RAFY", ["BRAK", "KILKA", "DUŻO"], [0, 1, 2], "reefs", "Skały na tych samych polach obu plansz. Nie da się tam postawić okrętu ani strzelić."))
	custom_box.add_child(_option_row("MINY", ["BRAK", "3", "5"], [0, 3, 5], "mines", "Ukryte na wolnej wodzie każdej planszy. Kto trafi minę, traci kolejkę (w salwie: resztę salwy)."))
	return custom_box


func _option_row(title: String, labels: Array, values: Array, key: String, tip: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.tooltip_text = tip
	var cap := Label.new()
	cap.text = title
	cap.theme_type_variation = "Caption"
	cap.custom_minimum_size.x = 64
	row.add_child(cap)
	var group := ButtonGroup.new()
	for i in labels.size():
		var b := _toggle(labels[i], group)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = tip
		b.button_pressed = int(values[i]) == int(_custom[key])
		var v: int = values[i]
		b.pressed.connect(func():
			_custom[key] = v
			_emit_custom())
		row.add_child(b)
	return row


func _emit_custom() -> void:
	custom_rules_changed.emit(bool(_custom["salvo"]), int(_custom["reefs"]), int(_custom["mines"]))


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
	music_check.set_pressed_no_signal(settings.music_on)
	weather_check.set_pressed_no_signal(settings.weather_on)
	calm_check.set_pressed_no_signal(settings.calm_mode)
	for sp in speed_buttons:
		(speed_buttons[sp] as Button).set_pressed_no_signal(is_equal_approx(sp, settings.anim_speed))
	for m in camera_buttons:
		(camera_buttons[m] as Button).set_pressed_no_signal(m == settings.camera_mode)
	_describe_camera(settings.camera_mode)
	for v in shot_view_buttons:
		(shot_view_buttons[v] as Button).set_pressed_no_signal(v == settings.shot_view)
	for m in time_buttons:
		(time_buttons[m] as Button).set_pressed_no_signal(m == settings.time_of_day)
	for lv in quality_buttons:
		(quality_buttons[lv] as Button).set_pressed_no_signal(lv == settings.quality)
	show_fleets = settings.show_fleets
	show_log = settings.show_log
	show_hints = settings.show_hints
	fleets_check.set_pressed_no_signal(show_fleets)
	log_check.set_pressed_no_signal(show_log)
	hints_check.set_pressed_no_signal(show_hints)
	_refresh_layout()


func set_again_text(text: String) -> void:
	end_again.text = text


func set_again_visible(on: bool) -> void:
	end_again.visible = on


func hide_end() -> void:
	end_screen.visible = false


## chrome = false: bez ramki i szumu kamery (lornetka rysuje własny wizjer).
func show_feed(on: bool, text := "", chrome := true) -> void:
	feed.visible = on
	feed_label.text = text
	for n in _feed_chrome:
		n.visible = chrome
	_refresh_layout()


func flash_toast(text: String, color: Color) -> void:
	notice_label.text = text.to_upper()
	notice_label.add_theme_color_override("font_color", Palette.TEXT)
	notice_bar.color = color
	if _notice_tween:
		_notice_tween.kill()
	notice.modulate.a = 0.0
	notice.offset_top = 46
	_notice_tween = create_tween()
	_notice_tween.set_parallel(true)
	_notice_tween.tween_property(notice, "modulate:a", 1.0, 0.12)
	_notice_tween.tween_property(notice, "offset_top", 58.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_notice_tween.set_parallel(false)
	_notice_tween.tween_interval(1.6)
	_notice_tween.tween_property(notice, "modulate:a", 0.0, 0.4)
