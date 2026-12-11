class_name AttackDirector
extends Node
## Reżyser sekwencji strzału (decyzja 001, B2).
## Logika gry rozstrzyga strzały od razu, a reżyser odtwarza je po kolei jako krótkie
## sceny 3D. Każdą sekwencję można pominąć (Spacja) albo pominąć całą kolejkę (Esc).

signal sequence_started(event: ShotEvent)
signal event_presented(event: ShotEvent)
signal queue_finished

var rig: CameraRig
var sound: Sound
var player_grid: BoardGrid3D
var enemy_grid: BoardGrid3D
var speed := 1.0
var cinematic := true
var playing := false
var skipping_all: bool:
	get: return _skip_all

var _queue: Array[ShotEvent] = []
var _tween: Tween
var _skip_all := false


func play(events: Array[ShotEvent]) -> void:
	_queue.append_array(events)
	if playing:
		return
	playing = true
	_skip_all = false
	while not _queue.is_empty():
		var event: ShotEvent = _queue.pop_front()
		await _present(event)
		event_presented.emit(event)
	playing = false
	queue_finished.emit()


func skip_current() -> void:
	if _tween and _tween.is_valid():
		_tween.custom_step(1000.0)


func skip_all() -> void:
	_skip_all = true
	skip_current()


func _grid_for(event: ShotEvent) -> BoardGrid3D:
	return enemy_grid if event.target_is_enemy_board() else player_grid


func _present(event: ShotEvent) -> void:
	sequence_started.emit(event)
	var grid := _grid_for(event)
	var target := grid.cell_center(event.cell)
	if not cinematic or _skip_all:
		_apply_result(event, grid, target, false)
		_tween = create_tween()
		_tween.tween_interval(0.0 if _skip_all else 0.35 / speed)
		await _tween.finished
		return

	var side := 1.0 if event.target_is_enemy_board() else -1.0
	var shooter_grid := player_grid if event.target_is_enemy_board() else enemy_grid
	var launch := shooter_grid.global_position + Vector3(0, 6.0, 0)
	var projectile := _make_projectile()

	_tween = create_tween()
	_tween.set_speed_scale(speed)
	_tween.tween_callback(func():
		_sfx("launch", -4.0)
		rig.enter_attack(target, side)
		get_tree().root.add_child(projectile)
		projectile.global_position = launch)
	# Najazd kamery dowódcy i lot pocisku równocześnie.
	_tween.tween_property(rig.attack, "global_transform", rig.attack_pose(target, side, true), 0.9) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_method(func(t: float):
		if is_instance_valid(projectile):
			var mid := (launch + target) * 0.5 + Vector3(0, 4.0, 0)
			projectile.global_position = launch.lerp(mid, t).lerp(mid.lerp(target, t), t),
		0.0, 1.0, 0.75).set_delay(0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func():
		if is_instance_valid(projectile):
			projectile.queue_free()
		_apply_result(event, grid, target, true))

	match event.result:
		BoardModel.ShotResult.MISS:
			_tween.tween_interval(0.75)
		BoardModel.ShotResult.HIT:
			_tween.tween_interval(0.95)
		BoardModel.ShotResult.SUNK:
			_tween.tween_interval(0.35)
			_add_sinking(event, grid)
			_tween.tween_interval(0.3)
	_tween.tween_callback(rig.exit_attack)
	await _tween.finished
	if is_instance_valid(projectile):
		projectile.queue_free()


const SUNK_TILT := Vector2(-12.0, 18.0)  # stopnie: przechył x, z
const SUNK_DEPTH := -1.2
## Zatopiony wrogi okręt pokazujemy w kolorze nadpalonej stali.
const SUNK_TINT := Color(0.55, 0.45, 0.4)


func _add_sinking(event: ShotEvent, grid: BoardGrid3D) -> void:
	var ship := event.ship
	# Statek wroga pojawia się dopiero po wybuchu, żeby nie zdradzić jego pozycji wcześniej.
	_tween.tween_callback(func():
		_sfx("creak", -2.0)
		var node := grid.reveal_ship(ship, SUNK_TINT)
		node.set_meta("sinking", true)
		grid.add_child(AttackEffects.bubbles(node.position, ship.length)))
	_tween.tween_method(func(t: float):
		var node := grid.ship_node(ship)
		if node:
			node.rotation.x = deg_to_rad(SUNK_TILT.x) * t
			node.rotation.z = deg_to_rad(SUNK_TILT.y) * t,
		0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	_tween.tween_method(func(y: float):
		var node := grid.ship_node(ship)
		if node:
			node.position.y = y,
		0.0, SUNK_DEPTH, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func():
		for cell in ship.cells():
			grid.show_marker(cell, BoardModel.CellState.SUNK))


func _sfx(name: String, volume_db := 0.0) -> void:
	if sound and not _skip_all:
		sound.play(name, volume_db)


func _apply_result(event: ShotEvent, grid: BoardGrid3D, target: Vector3, with_effects: bool) -> void:
	var quiet := 0.0 if with_effects else -8.0
	match event.result:
		BoardModel.ShotResult.MISS:
			_sfx("splash", quiet)
		BoardModel.ShotResult.HIT:
			_sfx("explosion", quiet)
		BoardModel.ShotResult.SUNK:
			_sfx("explosion_big", quiet)
	match event.result:
		BoardModel.ShotResult.MISS:
			grid.show_marker(event.cell, BoardModel.CellState.MISS)
			grid.add_ripple(event.cell, 1.0)
			if with_effects:
				grid.add_child(AttackEffects.splash(grid.to_local(target)))
		BoardModel.ShotResult.HIT:
			grid.show_marker(event.cell, BoardModel.CellState.HIT)
			grid.add_ripple(event.cell, 0.7)
			grid.add_fire(event.cell)
			if with_effects:
				grid.add_child(AttackEffects.explosion(grid.to_local(target) + Vector3(0, 0.25, 0)))
		BoardModel.ShotResult.SUNK:
			grid.add_ripple(event.cell, 1.4)
			for cell in event.ship.cells():
				grid.clear_fire(cell)
				if not with_effects:
					grid.show_marker(cell, BoardModel.CellState.SUNK)
			if with_effects:
				grid.add_child(AttackEffects.explosion(grid.to_local(target) + Vector3(0, 0.25, 0), true))
			else:
				var node := grid.reveal_ship(event.ship, SUNK_TINT)
				node.set_meta("sinking", true)
				node.rotation.x = deg_to_rad(SUNK_TILT.x)
				node.rotation.z = deg_to_rad(SUNK_TILT.y)
				node.position.y = SUNK_DEPTH


func _make_projectile() -> Node3D:
	var root := Node3D.new()
	var core := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.09
	sphere.height = 0.18
	core.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 0.95, 0.8)
	mat.emission_enabled = true
	mat.emission = Palette.HIT
	mat.emission_energy_multiplier = 6.0
	core.material_override = mat
	root.add_child(core)
	var light := OmniLight3D.new()
	light.light_color = Palette.HIT
	light.light_energy = 2.0
	light.omni_range = 2.5
	root.add_child(light)
	return root
