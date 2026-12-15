class_name AttackDirector
extends Node
## Reżyser sekwencji strzału (decyzja 001, B2).
## Logika gry rozstrzyga strzały od razu, a reżyser odtwarza je po kolei jako krótkie
## sceny 3D. Każdą sekwencję można pominąć (Spacja) albo pominąć całą kolejkę (Esc).

signal sequence_started(event: ShotEvent)
signal event_presented(event: ShotEvent)
signal queue_finished
## Kamera dowódcy weszła / wyszła (HUD chowa się tylko na czas samego ujęcia).
signal camera_entered(event: ShotEvent)
signal camera_left

var rig: CameraRig
var sound: Sound
var player_grid: BoardGrid3D
var enemy_grid: BoardGrid3D
var speed := 1.0
## Tryb spokojny: bez wstrząsu kamery i zwolnienia czasu (wydanie 2.4).
var calm := false
var cinematic := true
var playing := false
var skipping_all: bool:
	get: return _skip_all

var _queue: Array[ShotEvent] = []
var _tween: Tween
var _skip_all := false
var _cancelled := false
var _last_volley := 0


func play(events: Array[ShotEvent]) -> void:
	_queue.append_array(events)
	if playing:
		return
	playing = true
	_skip_all = false
	_cancelled = false
	while not _queue.is_empty():
		var event: ShotEvent = _queue.pop_front()
		await _present(event)
		if _cancelled:
			break
		event_presented.emit(event)
	playing = false
	_last_volley = 0
	if _cancelled:
		_cancelled = false
		return
	queue_finished.emit()


## Porzuca kolejkę (np. nowa bitwa z menu w trakcie animacji): bez dalszych sygnałów.
func cancel() -> void:
	if not playing:
		return
	_cancelled = true
	_queue.clear()
	skip_all()


func skip_current() -> void:
	if _tween and _tween.is_valid():
		_tween.custom_step(1000.0)


func skip_all() -> void:
	_skip_all = true
	Engine.time_scale = 1.0
	skip_current()


func _grid_for(event: ShotEvent) -> BoardGrid3D:
	return enemy_grid if event.target_is_enemy_board() else player_grid


## Widok własnego strzału: lornetka z pierwszej osoby albo kamera dowódcy (zakładka Widok).
enum ShotView { COMMANDER, SCOPE }
var shot_view: ShotView = ShotView.SCOPE
var _scope: ScopeView
var _scope_cam: Camera3D


## Własne strzały oglądamy przez lornetkę; ostrzał wroga zawsze z kamery dowódcy.
func uses_scope(event: ShotEvent) -> bool:
	return shot_view == ShotView.SCOPE and event.target_is_enemy_board()


## Tryby kamery dowódcy (zakładka Widok): zawsze, tylko trafienia, wyłączona.
enum CameraMode { ALWAYS, HITS_ONLY, OFF }
var camera_mode: CameraMode = CameraMode.ALWAYS


func _wants_cinematic(event: ShotEvent) -> bool:
	if not cinematic or _skip_all:
		return false
	match camera_mode:
		CameraMode.OFF:
			return false
		CameraMode.HITS_ONLY:
			return event.result != BoardModel.ShotResult.MISS
	return true


## Kolejne pole tej samej salwy co poprzednio pokazane zdarzenie.
func _is_chained(event: ShotEvent) -> bool:
	return event.volley_id != 0 and event.volley_id == _last_volley


## Sekwencja strzału w czterech czytelnych krokach (decyzja 005):
## 1. namierzanie: pole celu podświetla się na mapie,
## 2. najazd: kamera płynnie zjeżdża z widoku mapy nad cel,
## 3. strzał: pocisk wlatuje w kadr, kamera stoi,
## 4. efekt i powrót tą samą drogą do mapy.
func _present(event: ShotEvent) -> void:
	sequence_started.emit(event)
	var chained := _is_chained(event)
	if event.volley_id != 0:
		_last_volley = event.volley_id
	var grid := _grid_for(event)
	var target := grid.cell_center(event.cell)
	var lock := grid.make_target_lock(event.cell)
	lock.scale = Vector3(1.8, 1, 1.8)
	# Słaba referencja: lambda nie może trzymać zwolnionego węzła (błąd „Lambda capture was freed”).
	var lock_ref: WeakRef = weakref(lock)
	var free_lock := func():
		var l = lock_ref.get_ref()
		if l:
			l.queue_free()

	# Salwa wielopolowa: kamera zjeżdża tylko przy pierwszym polu, reszta leci szybko (decyzja 010).
	if chained or not _wants_cinematic(event):
		_tween = create_tween()
		_tween.set_speed_scale(speed)
		if not _skip_all and not chained:
			_tween.tween_property(lock, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_tween.tween_interval(0.12)
		_tween.tween_callback(func():
			free_lock.call()
			_apply_result(event, grid, target, not _skip_all))
		# Bez ujęcia kamery zatopienie też musi odsłonić wrak i postawić krzyżyki na wszystkich
		# polach okrętu (przy pominięciu robi to od razu `_apply_result`).
		if event.result == BoardModel.ShotResult.SUNK and not _skip_all:
			_add_sinking(event, grid)
		_tween.tween_interval(0.0 if _skip_all else (0.18 if chained else 0.45))
		await _tween.finished
		free_lock.call()
		return

	if uses_scope(event):
		await _present_scope(event, grid, lock, free_lock)
		return

	var side := 1.0 if event.target_is_enemy_board() else -1.0
	var shooter_grid := player_grid if event.target_is_enemy_board() else enemy_grid
	var launch := shooter_grid.global_position + Vector3(-2.0 * side, 7.0, 4.0)
	var projectile := _make_projectile()

	_tween = create_tween()
	_tween.set_speed_scale(speed)
	# 1. Namierzanie na mapie.
	_tween.tween_callback(func(): _sfx("ping", -10.0))
	_tween.tween_property(lock, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(0.25)
	# 2. Najazd kamery: jedno płynne ujęcie z mapy nad cel.
	_tween.tween_callback(func():
		rig.enter_attack()
		camera_entered.emit(event))
	_tween.tween_method(func(t: float): rig.approach(target, side, t), 0.0, 1.0, 1.4)
	_tween.tween_interval(0.15)
	# 3. Strzał: pocisk wlatuje w nieruchomy kadr.
	_tween.tween_callback(func():
		_sfx("launch", -4.0)
		get_tree().root.add_child(projectile)
		projectile.global_position = launch)
	_tween.tween_method(func(t: float):
		if is_instance_valid(projectile):
			var mid := (launch + target) * 0.5 + Vector3(0, 3.0, 0)
			projectile.global_position = launch.lerp(mid, t).lerp(mid.lerp(target, t), t),
		0.0, 1.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# 4. Efekt.
	_tween.tween_callback(func():
		if is_instance_valid(projectile):
			projectile.queue_free()
		free_lock.call()
		_apply_result(event, grid, target, true))
	match event.result:
		BoardModel.ShotResult.MISS:
			_tween.tween_interval(0.9)
		BoardModel.ShotResult.HIT:
			_tween.tween_interval(1.1)
		BoardModel.ShotResult.DAMAGED:
			_tween.tween_interval(0.9)
		BoardModel.ShotResult.SUNK:
			_tween.tween_interval(0.4)
			_add_sinking(event, grid)
			_tween.tween_interval(0.3)
	# Powrót tą samą drogą do mapy.
	_tween.tween_method(func(t: float): rig.approach(target, side, t), 1.0, 0.0, 1.0)
	_tween.tween_callback(func():
		rig.exit_attack()
		camera_left.emit())
	await _tween.finished
	free_lock.call()
	if is_instance_valid(projectile):
		projectile.queue_free()
	rig.exit_attack()
	camera_left.emit()


## Widok „Lornetka” (wariant A z makiet): kamera najeżdża z mapy prosto na pole, rozmycie
## zaciska się w wizjer, narożniki blokują cel, strzał z błyskiem i wstrząsem, wynik w wizjerze.
const SCOPE_FOV_END := 24.0     # kąt widzenia w wizjerze na końcu najazdu
const SCOPE_ZOOM := 4.0         # przybliżenie pokazywane w odczycie po najeździe
const SCOPE_CELL_HALF := 1.1    # w pełnym przybliżeniu pół wysokości kadru to tyle pól
const SCOPE_RADIUS := 0.44
const SCOPE_AIM_LIFT := 0.25    # celujemy w środek wybuchu, nie w taflę wody
## Skala odległości w odczycie: jedno pole planszy to 95 m.
const METERS_PER_CELL := 95.0


## Pole najbliższego niezatopionego okrętu gracza: stamtąd patrzy lornetka.
static func gun_cell(board: BoardModel, target: Vector2i, target_offset: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := INF
	for ship in board.ships:
		if ship.is_sunk():
			continue
		for c in ship.cells():
			var d := (Vector2(c) - (Vector2(target) + target_offset)).length()
			if d < best_d:
				best_d = d
				best = c
	return best


static func _smooth(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)


func _ensure_scope() -> void:
	if _scope:
		return
	_scope = ScopeView.new()
	add_child(_scope)
	_scope_cam = Camera3D.new()
	_scope_cam.near = 0.05
	_scope_cam.far = 4000.0
	add_child(_scope_cam)


## Najazd z mapy na pole najkrótszą drogą (t = 0 ujęcie mapy, t = 1 wizjer nad celem).
## Kamera nie skręca: zachowuje kierunek widoku mapy, tylko zbliża się do celu. Punkt, na który
## patrzymy, przesuwa się ze środka mapy na cel, odległość maleje wykładniczo, a kąt widzenia
## rośnie, więc pierwsza i ostatnia klatka są identyczne z widokiem mapy i nic nie skacze.
func _scope_fly(t: float, look_end: Vector3, d_end: float, fov_end: float) -> void:
	var e := _smooth(t)
	var start := rig.establishing_pose()
	var start_center := rig.strategic.global_transform.origin - rig.strategic.global_transform.basis.z * 60.0
	var look := start_center.lerp(look_end, e)
	var d0 := start.origin.distance_to(start_center)
	var dist := d0 * pow(d_end / d0, e)
	_scope_cam.global_transform = Transform3D(start.basis, look + start.basis.z * dist)
	_scope_cam.fov = CameraRig.ESTABLISH_FOV * pow(fov_end / CameraRig.ESTABLISH_FOV, e)
	if rig.environment:
		rig.environment.fog_depth_begin = lerpf(dist + 40.0, 70.0, e)
		rig.environment.fog_depth_end = lerpf(dist + 200.0, 260.0, e)


func _present_scope(event: ShotEvent, grid: BoardGrid3D, lock: Node3D, free_lock: Callable) -> void:
	_ensure_scope()
	var ground := grid.cell_center(event.cell)
	var target := ground + Vector3(0, SCOPE_AIM_LIFT, 0)
	# Odczyty odległości i namiaru liczymy od najbliższego okrętu gracza.
	var grid_gap := Vector2(grid.global_position.x - player_grid.global_position.x, grid.global_position.z - player_grid.global_position.z)
	var gc := gun_cell(player_grid.board, event.cell, grid_gap)
	var gun := player_grid.cell_center(gc) if gc.x >= 0 else player_grid.global_position
	var dir := target - gun
	dir.y = 0.0
	dir = dir.normalized()
	var range_m := int(gun.distance_to(ground) * METERS_PER_CELL)
	var bearing := int(fposmod(rad_to_deg(atan2(dir.x, -dir.z)), 360.0))
	# Kadr końcowy: pole w środku wizjera, SCOPE_CELL_HALF pola nad i pod nim.
	var d_end := SCOPE_CELL_HALF / tan(deg_to_rad(SCOPE_FOV_END * 0.5))
	var cam := _scope_cam
	var scope := _scope
	var zoom := func(t: float) -> float:
		return lerpf(1.0, SCOPE_ZOOM, _smooth(t))
	var vp_size := get_viewport().get_visible_rect().size
	var far_radius := vp_size.length() / maxf(vp_size.y, 1.0) * 0.55
	var projectile := _make_projectile()
	# Pocisk leci z wód gracza, jak przy kamerze dowódcy.
	var launch := player_grid.global_position + Vector3(-2.0, 7.0, 4.0)
	var mid := (launch + target) * 0.5 + Vector3(0, 3.0, 0)
	var calm_k := 0.0 if calm else 1.0
	var result_phase := ScopeView.Phase.HIT
	match event.result:
		BoardModel.ShotResult.MISS:
			result_phase = ScopeView.Phase.MISS
		BoardModel.ShotResult.SUNK:
			result_phase = ScopeView.Phase.SUNK
		BoardModel.ShotResult.DAMAGED:
			result_phase = ScopeView.Phase.ARMOR

	_tween = create_tween()
	_tween.set_speed_scale(speed)
	# 1. Namierzanie na mapie, jak przy kamerze dowódcy.
	_tween.tween_callback(func(): _sfx("ping", -10.0))
	_tween.tween_property(lock, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# 2. Najazd prosto na pole; w drugiej połowie wizjer zaciska się do okręgu.
	_tween.tween_callback(func():
		scope.begin(BoardGrid3D.cell_name(event.cell), range_m, bearing)
		scope.radius = far_radius
		scope.set_state(ScopeView.Phase.AIMING, 0.0, 0.0, 1.0, 0.0)
		scope.fade = 0.0
		_scope_fly(0.0, target, d_end, SCOPE_FOV_END)
		cam.make_current()
		camera_entered.emit(event))
	_tween.tween_method(func(t: float):
		_scope_fly(t, target, d_end, SCOPE_FOV_END)
		var e := _smooth(smoothstep(0.4, 1.0, t))
		scope.radius = lerpf(far_radius, SCOPE_RADIUS, e)
		scope.fade = smoothstep(0.3, 0.75, t)
		scope.set_state(ScopeView.Phase.AIMING, t * 0.9, 0.0, zoom.call(t), e)
		scope.set_target(cam.unproject_position(target), t > 0.55)
		# Znacznik z mapy gaśnie, gdy zaciska się wizjer (w zbliżeniu byłby za duży).
		lock.visible = t < 0.45,
		0.0, 1.0, 1.0)
	# 3. Blokada celu.
	_tween.tween_callback(func(): _sfx("ping", -6.0))
	_tween.tween_method(func(t: float):
		scope.set_state(ScopeView.Phase.LOCKED, lerpf(0.9, 1.0, minf(1.0, t * 2.0)), _smooth(t * 1.6), SCOPE_ZOOM, 1.0)
		scope.set_target(cam.unproject_position(target), true),
		0.0, 1.0, 0.35)
	# 4. Strzał: błysk, wstrząs i pocisk lecący w cel.
	_tween.tween_callback(func():
		_sfx("launch", -4.0)
		get_tree().root.add_child(projectile)
		projectile.global_position = launch)
	_tween.tween_method(func(t: float):
		var shake := maxf(0.0, 1.0 - t * 3.5) * calm_k
		var i := t * 30.0
		cam.h_offset = sin(i * 7.1) * 0.06 * shake
		cam.v_offset = cos(i * 5.3) * 0.05 * shake
		scope.flash = maxf(0.0, 1.0 - t * 6.0) * (0.4 if calm else 1.0)
		if is_instance_valid(projectile):
			projectile.global_position = launch.lerp(mid, t).lerp(mid.lerp(target, t), t)
		scope.set_state(ScopeView.Phase.FIRE, 1.0, 1.0, SCOPE_ZOOM, 1.0)
		scope.set_target(cam.unproject_position(target), true),
		0.0, 1.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# 5. Wynik w wizjerze.
	_tween.tween_callback(func():
		cam.h_offset = 0.0
		cam.v_offset = 0.0
		scope.flash = 0.0
		if is_instance_valid(projectile):
			projectile.queue_free()
		free_lock.call()
		scope.set_target(Vector2.ZERO, false)
		scope.set_state(result_phase, 1.0, 1.0, SCOPE_ZOOM, 1.0)
		_apply_result(event, grid, ground, true))
	_tween.tween_method(func(t: float): scope.set_pop(maxf(0.0, 1.0 - t * 4.0)), 0.0, 1.0, 1.0 if event.result != BoardModel.ShotResult.MISS else 0.8)
	if event.result == BoardModel.ShotResult.SUNK:
		_add_sinking(event, grid)
	# 6. Powrót tą samą prostą drogą; wizjer rozszerza się, a podziałka i odczyty gasną.
	_tween.tween_method(func(t: float):
		_scope_fly(1.0 - t, target, d_end, SCOPE_FOV_END)
		var e := _smooth(smoothstep(0.0, 0.5, t))
		scope.radius = lerpf(SCOPE_RADIUS, far_radius, e)
		scope.fade = 1.0 - smoothstep(0.1, 0.45, t)
		scope.set_state(result_phase, 1.0, 1.0, zoom.call(1.0 - t), 1.0 - e),
		0.0, 1.0, 0.9)
	_tween.tween_callback(func():
		scope.finish()
		rig.exit_attack()
		camera_left.emit())
	await _tween.finished
	free_lock.call()
	if is_instance_valid(projectile):
		projectile.queue_free()
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	scope.finish()
	rig.exit_attack()
	camera_left.emit()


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
		grid.add_child(AttackEffects.bubbles(node.position, ship.length))
		grid.mark_wreck(ship))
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
		BoardModel.ShotResult.DAMAGED:
			_sfx("explosion", quiet - 6.0)
		BoardModel.ShotResult.SUNK:
			_sfx("explosion_big", quiet)
	match event.result:
		BoardModel.ShotResult.MISS:
			if event.mine:
				# Mina (wydanie 2.7): wybuch na wodzie i znacznik miny zamiast zwykłego pudła.
				grid.show_mine(event.cell)
				grid.add_ripple(event.cell, 1.4)
				_sfx("explosion", quiet - 2.0)
				if with_effects:
					grid.add_child(AttackEffects.explosion(grid.to_local(target) + Vector3(0, 0.1, 0)))
					_shake(0.5)
			else:
				grid.show_marker(event.cell, BoardModel.CellState.MISS)
				grid.add_ripple(event.cell, 1.0)
				if with_effects:
					grid.add_child(AttackEffects.splash(grid.to_local(target)))
		BoardModel.ShotResult.HIT:
			grid.show_marker(event.cell, BoardModel.CellState.HIT)
			grid.add_ripple(event.cell, 0.7)
			grid.add_fire(event.cell)
			grid.add_damage(event.cell)
			if with_effects:
				grid.add_child(AttackEffects.explosion(grid.to_local(target) + Vector3(0, 0.25, 0)))
		BoardModel.ShotResult.DAMAGED:
			grid.show_marker(event.cell, BoardModel.CellState.DAMAGED)
			grid.add_ripple(event.cell, 0.5)
			grid.add_damage(event.cell)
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
				_shake(1.4 if event.ends_game else 1.0)
				if event.ends_game:
					_slow_motion()
			else:
				var node := grid.reveal_ship(event.ship, SUNK_TINT)
				node.set_meta("sinking", true)
				node.rotation.x = deg_to_rad(SUNK_TILT.x)
				node.rotation.z = deg_to_rad(SUNK_TILT.y)
				node.position.y = SUNK_DEPTH
				grid.mark_wreck(event.ship, true)


## Warstwy interfejsu, które trzęsą się razem z obrazem przy zatopieniu (cały ekran, wydanie 4.2.2).
var shake_layers: Array[CanvasLayer] = []


## Wstrząs przy zatopieniu (wydanie 2.4): przesunięcie obrazu gasnące w pół sekundy.
## Kamera ortogonalna potrzebuje większego przesunięcia niż bliska kamera dowódcy.
## Od 4.2.2 trzęsie się cały ekran: kamera, wizjer lornetki i interfejs.
func _shake(strength: float) -> void:
	if calm or _skip_all:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var amp := strength * (0.45 if cam.projection == Camera3D.PROJECTION_ORTHOGONAL else 0.07)
	if cam == _scope_cam:
		amp = strength * 0.12
	var layers: Array[CanvasLayer] = shake_layers.duplicate()
	var scope := _scope if _scope and _scope.visible else null
	var px := strength * 16.0
	var seconds := 0.5 + strength * 0.25
	var t := create_tween()
	t.tween_method(func(k: float):
		var fall := (1.0 - k) * (1.0 - k)
		if is_instance_valid(cam):
			cam.h_offset = sin(k * 71.0) * amp * fall
			cam.v_offset = cos(k * 53.0) * amp * fall * 0.8
		for l in layers:
			if is_instance_valid(l):
				l.offset = Vector2(sin(k * 67.0 + 1.3), cos(k * 59.0)) * px * fall
		if scope and is_instance_valid(scope):
			scope.set_shake(Vector2(sin(k * 67.0 + 1.3), cos(k * 59.0)) * px * fall),
		0.0, 1.0, seconds)
	t.tween_callback(func():
		if is_instance_valid(cam):
			cam.h_offset = 0.0
			cam.v_offset = 0.0
		for l in layers:
			if is_instance_valid(l):
				l.offset = Vector2.ZERO
		if scope and is_instance_valid(scope):
			scope.set_shake(Vector2.ZERO))


## Ostatni okręt bitwy idzie na dno w zwolnionym tempie (wydanie 2.4). Licznik czasu
## ignoruje skalę czasu, więc zwolnienie trwa zawsze tyle samo.
func _slow_motion() -> void:
	if calm or _skip_all:
		return
	Engine.time_scale = 0.3
	get_tree().create_timer(0.9, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


static var _projectile_mesh: SphereMesh


## Pocisk: siatka i materiał wspólne dla wszystkich strzałów (wydanie 2.0.1, bez przycięć).
func _make_projectile() -> Node3D:
	if _projectile_mesh == null:
		_projectile_mesh = SphereMesh.new()
		_projectile_mesh.radius = 0.09
		_projectile_mesh.height = 0.18
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1, 0.95, 0.8)
		mat.emission_enabled = true
		mat.emission = Palette.HIT
		mat.emission_energy_multiplier = 6.0
		_projectile_mesh.material = mat
	var root := Node3D.new()
	var core := MeshInstance3D.new()
	core.mesh = _projectile_mesh
	root.add_child(core)
	var light := OmniLight3D.new()
	light.light_color = Palette.HIT
	light.light_energy = 2.0
	light.omni_range = 2.5
	root.add_child(light)
	# Smuga dymu i iskier za pociskiem (wydanie 3.4); cząstki w układzie świata zostają w powietrzu.
	root.add_child(AttackEffects.shell_trail())
	return root
