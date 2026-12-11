extends Node3D
## Główny skrypt gry: buduje stół operacyjny i prowadzi przepływ
## menu → rozstawienie → bitwa → ekran końcowy.

enum State { MENU, PLACEMENT, PLAYER_TURN, ANIMATING, OVER }

const BOARD_OFFSET := 6.6

var state: State = State.MENU
var session: GameSession
var rig: CameraRig
var director: AttackDirector
var sound: Sound
var hud: Hud
var player_grid: BoardGrid3D
var enemy_grid: BoardGrid3D

var _cursor := Vector2i(4, 4)
var _horizontal := true
var _speeds := [1.0, 2.0, 3.0]
var _speed_index := 0
var _difficulty: AiOpponent.Difficulty = AiOpponent.Difficulty.NORMAL
const DIFFICULTY_NAMES := {AiOpponent.Difficulty.EASY: "łatwy", AiOpponent.Difficulty.NORMAL: "normalny", AiOpponent.Difficulty.HARD: "trudny"}
var _sunk := {ShotEvent.Shooter.PLAYER: [], ShotEvent.Shooter.ENEMY: []}


func _ready() -> void:
	_build_world()
	rig = CameraRig.new()
	add_child(rig)
	player_grid = BoardGrid3D.new()
	player_grid.position.x = -BOARD_OFFSET
	add_child(player_grid)
	enemy_grid = BoardGrid3D.new()
	enemy_grid.position.x = BOARD_OFFSET
	add_child(enemy_grid)

	sound = Sound.new()
	add_child(sound)
	director = AttackDirector.new()
	director.sound = sound
	director.rig = rig
	director.player_grid = player_grid
	director.enemy_grid = enemy_grid
	add_child(director)
	director.sequence_started.connect(_on_sequence_started)
	director.event_presented.connect(_on_event_presented)
	director.queue_finished.connect(_on_queue_finished)

	hud = Hud.new()
	add_child(hud)
	hud.view_selected.connect(_set_view)
	hud.speed_toggled.connect(_cycle_speed)
	hud.cinematic_toggled.connect(func(on: bool): director.cinematic = on)
	hud.new_game_requested.connect(_new_game)
	hud.start_battle_requested.connect(_start_battle)
	hud.randomize_requested.connect(_randomize_fleet)
	hud.clear_requested.connect(_clear_fleet)
	hud.quit_requested.connect(func(): get_tree().quit())
	hud.sound_toggled.connect(func(on: bool): sound.enabled = on)
	hud.ui_clicked.connect(func(): sound.play("click", -6.0))
	hud.difficulty_selected.connect(func(d: AiOpponent.Difficulty): _difficulty = d)

	_prepare_session()
	_enter(State.MENU)


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Palette.ROOM
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#3a5866")
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.set_glow_level(2, 1.0)
	env.set_glow_level(4, 0.6)
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 1.1
	sun.light_color = Color("#cfe6ff")
	sun.shadow_enabled = true
	add_child(sun)

	# Blat stołu operacyjnego z podświetloną krawędzią.
	var table := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(30, 0.6, 15.5)
	table.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Palette.TABLE
	mat.roughness = 0.85
	mat.metallic = 0.0
	table.material_override = mat
	table.position = Vector3(0, -0.32, 0.4)
	add_child(table)
	var rim := MeshInstance3D.new()
	var rim_box := BoxMesh.new()
	rim_box.size = Vector3(30.16, 0.5, 15.66)
	rim.mesh = rim_box
	var rim_mat := StandardMaterial3D.new()
	rim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim_mat.albedo_color = Palette.HOLO_DIM
	rim.material_override = rim_mat
	rim.position = Vector3(0, -0.4, 0.4)
	add_child(rim)


# ---------- przepływ gry ----------

func _prepare_session() -> void:
	session = GameSession.new(-1, _difficulty)
	_sunk = {ShotEvent.Shooter.PLAYER: [], ShotEvent.Shooter.ENEMY: []}
	player_grid.setup(session.player_board, true, "TWOJE WODY")
	enemy_grid.setup(session.enemy_board, false, "WODY WROGA")
	hud.player_card.set_sunk([])
	hud.enemy_card.set_sunk([])


func _new_game() -> void:
	hud.hide_end()
	_prepare_session()
	_enter(State.PLACEMENT)


func _enter(new_state: State) -> void:
	state = new_state
	hud.show_menu(state == State.MENU)
	hud.show_placement(state == State.PLACEMENT, _remaining_fleet())
	player_grid.hide_ghost()
	player_grid.set_hover(Vector2i(-1, -1))
	enemy_grid.set_hover(Vector2i(-1, -1))
	match state:
		State.MENU:
			hud.set_turn("Oczekiwanie na rozkazy")
			hud.set_hint("")
			hud.set_cursor("")
		State.PLACEMENT:
			hud.set_turn("Rozstaw swoją flotę")
			hud.set_hint("Mysz lub strzałki: pozycja · R: obrót · Enter: postaw statek")
			_cursor = Vector2i(0, 0)
			_refresh_cursor()
		State.PLAYER_TURN:
			hud.set_turn("Twoja salwa")
			sound.play("ping", -8.0, 0.0)
			hud.set_hint("Wybierz cel na wodach wroga · 1/2 zmienia widok")
			_refresh_cursor()
		State.ANIMATING:
			hud.set_cursor("")
		State.OVER:
			enemy_grid.reveal_all(Palette.HOLO)
			hud.show_end(session.player_won(), session.player_shots, session.player_hits, DIFFICULTY_NAMES[session.ai.difficulty])


func _remaining_fleet() -> Array:
	if session == null:
		return []
	return FleetRules.CLASSIC_FLEET.slice(session.player_board.ships.size())


func _randomize_fleet() -> void:
	session.randomize_player_fleet()
	player_grid.rebuild_ships()
	_enter(State.PLACEMENT)


func _clear_fleet() -> void:
	session.player_board.ships.clear()
	player_grid.rebuild_ships()
	_enter(State.PLACEMENT)


func _start_battle() -> void:
	if not _remaining_fleet().is_empty():
		return
	_cursor = Vector2i(4, 4)
	_enter(State.PLAYER_TURN)


func _place_at_cursor() -> void:
	var remaining := _remaining_fleet()
	if remaining.is_empty():
		return
	if session.player_board.place_ship(_cursor, remaining[0], _horizontal) != null:
		sound.play("click", -2.0)
		player_grid.rebuild_ships()
		hud.show_placement(true, _remaining_fleet())
		_refresh_cursor()
	else:
		hud.flash_toast("Tu nie zmieścisz statku", Palette.INVALID)
		sound.play("error", -4.0, 0.0)


func _fire_at_cursor() -> void:
	var events := session.player_shoot(_cursor)
	if events.is_empty():
		hud.flash_toast("To pole było już ostrzelane", Palette.TEXT_MUTED)
		sound.play("error", -4.0, 0.0)
		return
	_enter(State.ANIMATING)
	director.play(events)


func _on_sequence_started(event: ShotEvent) -> void:
	var who := "SALWA WŁASNA" if event.shooter == ShotEvent.Shooter.PLAYER else "OSTRZAŁ WROGA"
	hud.set_turn("Twoja salwa" if event.shooter == ShotEvent.Shooter.PLAYER else "Wróg prowadzi ostrzał")
	if director.cinematic and not director.skipping_all:
		hud.show_feed(true, "KAMERA DOWÓDCY  ·  %s  ·  CEL %s" % [who, BoardGrid3D.cell_name(event.cell)])


func _on_event_presented(event: ShotEvent) -> void:
	hud.show_feed(false)
	var mine := event.shooter == ShotEvent.Shooter.PLAYER
	var cell := BoardGrid3D.cell_name(event.cell)
	match event.result:
		BoardModel.ShotResult.MISS:
			hud.flash_toast("Pudło · %s" % cell, Palette.MISS)
		BoardModel.ShotResult.HIT:
			hud.flash_toast(("Trafiony · %s" if mine else "Wróg trafił · %s") % cell, Palette.HIT)
		BoardModel.ShotResult.SUNK:
			hud.flash_toast("Zatopiony!" if mine else "Straciłeś statek", Palette.SUNK)
			var board := session.enemy_board if mine else session.player_board
			_sunk[event.shooter].append(board.ships.find(event.ship))
			if mine:
				hud.enemy_card.set_sunk(_sunk[event.shooter])
			else:
				hud.player_card.set_sunk(_sunk[event.shooter])


func _on_queue_finished() -> void:
	hud.show_feed(false)
	if session.is_over():
		_enter(State.OVER)
	else:
		_enter(State.PLAYER_TURN)


func _set_view(view: CameraRig.View) -> void:
	rig.set_view(view)
	hud.set_view_buttons(view)


func _cycle_speed() -> void:
	_speed_index = (_speed_index + 1) % _speeds.size()
	director.speed = _speeds[_speed_index]
	hud.speed_button.text = "Tempo %d×" % int(_speeds[_speed_index])


# ---------- wejście ----------

func _active_grid() -> BoardGrid3D:
	return player_grid if state == State.PLACEMENT else enemy_grid


func _refresh_cursor() -> void:
	var grid := _active_grid()
	if state == State.PLACEMENT:
		var remaining := _remaining_fleet()
		if remaining.is_empty():
			player_grid.hide_ghost()
			player_grid.set_hover(Vector2i(-1, -1))
			hud.set_cursor("")
			return
		var valid := session.player_board.can_place(_cursor, remaining[0], _horizontal)
		player_grid.show_ghost(_cursor, remaining[0], _horizontal, valid)
		player_grid.set_hover(_cursor, Palette.VALID if valid else Palette.INVALID)
	elif state == State.PLAYER_TURN:
		var open := session.enemy_board.cell_state(_cursor) == BoardModel.CellState.UNKNOWN
		grid.set_hover(_cursor, Palette.HOLO if open else Palette.TEXT_MUTED)
	hud.set_cursor("Cel  %s" % BoardGrid3D.cell_name(_cursor))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				_set_view(CameraRig.View.MAP)
			KEY_2:
				_set_view(CameraRig.View.DIORAMA)
			KEY_SPACE:
				if state == State.ANIMATING:
					director.skip_current()
					get_viewport().set_input_as_handled()
					return
			KEY_ESCAPE:
				if state == State.ANIMATING:
					director.skip_all()
					return
			KEY_R:
				if state == State.PLACEMENT:
					_horizontal = not _horizontal
					_refresh_cursor()
			KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
				if event.ctrl_pressed:
					_scale_ui(0.1)
			KEY_MINUS, KEY_KP_SUBTRACT:
				if event.ctrl_pressed:
					_scale_ui(-0.1)

	if state != State.PLACEMENT and state != State.PLAYER_TURN:
		return

	if event is InputEventMouseMotion:
		var p = rig.pick_table_point(event.position)
		if p != null:
			var cell := _active_grid().world_to_cell(p)
			if cell.x >= 0 and cell != _cursor:
				_cursor = cell
				_refresh_cursor()
	elif event is InputEventMouseButton and event.pressed:
		var p = rig.pick_table_point(event.position)
		var cell := _active_grid().world_to_cell(p) if p != null else Vector2i(-1, -1)
		if event.button_index == MOUSE_BUTTON_RIGHT and state == State.PLACEMENT:
			_horizontal = not _horizontal
			_refresh_cursor()
		elif event.button_index == MOUSE_BUTTON_LEFT and cell.x >= 0:
			_cursor = cell
			_activate()
	elif event is InputEventKey and event.pressed:
		var move := Vector2i.ZERO
		match event.keycode:
			KEY_LEFT, KEY_A: move = Vector2i.LEFT
			KEY_RIGHT, KEY_D: move = Vector2i.RIGHT
			KEY_UP, KEY_W: move = Vector2i.UP
			KEY_DOWN, KEY_S: move = Vector2i.DOWN
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_activate()
				get_viewport().set_input_as_handled()
				return
		if move != Vector2i.ZERO:
			_cursor = (_cursor + move).clamp(Vector2i.ZERO, Vector2i(FleetRules.BOARD_SIZE - 1, FleetRules.BOARD_SIZE - 1))
			_refresh_cursor()
			get_viewport().set_input_as_handled()


func _activate() -> void:
	if state == State.PLACEMENT:
		_place_at_cursor()
	elif state == State.PLAYER_TURN:
		_fire_at_cursor()


func _scale_ui(delta: float) -> void:
	var w := get_window()
	w.content_scale_factor = clampf(w.content_scale_factor + delta, 0.8, 2.0)
	hud.flash_toast("Skala interfejsu %d%%" % roundi(w.content_scale_factor * 100), Palette.TEXT_MUTED)
