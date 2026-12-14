class_name ShaderWarmup
extends Node3D
## Rozgrzewka shaderów w rendererze Compatibility (WebGL 2 w przeglądarce, OpenGL na komputerze).
## Ten renderer kompiluje wariant shadera dopiero przy pierwszym rysowaniu, a w przeglądarce
## kompilacja blokuje grę nawet na kilka sekund. Najgorzej jest przy pierwszym strzale: światło
## pocisku zmienia wariant shaderów oceanu i okrętów, a każdy efekt ma własne shadery cząstek.
## Dlatego zaraz po starcie, gdy widać menu, rysujemy po kolei wszystkie efekty, okręt i światła
## pod panelem menu (zasłonięte), a potem je usuwamy (decyzja 024, poprawka 4.1.1).

## Ile klatek każdy element jest na scenie, zanim dojdzie następny (kompilacja rozłożona w czasie).
const FRAMES_PER_ITEM := 2
## Ile klatek wszystko jeszcze stoi po ostatnim elemencie (cząstki kompilują się przy emisji).
const HOLD_FRAMES := 20

var _queue: Array[Callable] = []
var _grid: BoardGrid3D
var _ship_model: Ship
var _frame := 0
var _hold := -1


## Czy rozgrzewka jest potrzebna: tylko renderer Compatibility (Forward+ ma własną pamięć shaderów).
static func needed() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


## Punkt na wodzie pod lewym panelem menu, gdzie rozgrzewka jest zasłonięta.
static func hidden_point(camera: Camera3D) -> Vector3:
	var size := camera.get_viewport().get_visible_rect().size
	var screen := Vector2(size.x * 0.16, size.y * 0.62)
	var origin := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	if absf(dir.y) < 0.001:
		return origin
	return origin + dir * (-origin.y / dir.y)


func _init() -> void:
	name = "ShaderWarmup"
	_queue = [
		# Kamera dowódcy jest perspektywiczna (mapa ortogonalna): niebo i mgła w innym wariancie.
		func(): return _perspective_view(),
		# Światło pocisku i pożaru na oceanie i okręcie: nowe warianty shaderów sceny.
		func(): return _light(),
		func(): return _ship(4),
		func(): return _ship(1),
		func(): return FireLight.new(),
		func(): return AttackEffects.shell_trail(),
		func(): return AttackEffects.splash(Vector3.ZERO),
		func(): return AttackEffects.explosion(Vector3.ZERO),
		func(): return AttackEffects.explosion(Vector3.ZERO, true),
		func(): return AttackEffects.burning(Vector3.ZERO),
		func(): return AttackEffects.bubbles(Vector3.ZERO, 2),
		func(): return AttackEffects.wreck_site(Vector3.ZERO, 2, true, 0.0),
		func(): return AttackEffects.wreck_site(Vector3.ZERO, 2, false, 0.0),
		# Plansza z okrętem i wszystkimi znacznikami (pudło, trafienie, celownik, duch, pożar, wrak).
		func(): return _make_grid(),
		func(): _grid.show_ghost(Vector2i(0, 4), 3, true, true),
		func(): _grid.show_ghost(Vector2i(0, 4), 3, true, false),
		func(): _grid.show_marker(Vector2i(5, 5), BoardModel.CellState.MISS),
		func(): return _grid.make_target_lock(Vector2i(6, 6)),
		func(): _grid.show_marker(Vector2i(0, 0), BoardModel.CellState.HIT),
		func(): _grid.add_damage(Vector2i(1, 0)),
		func(): _grid.add_fire(Vector2i(0, 0)),
		func(): _grid.show_excluded(Vector2i(7, 7)),
		func(): _grid.show_note(Vector2i(8, 8), 0),
		func(): _grid.show_note(Vector2i(8, 9), 1),
		func(): return _grid.show_sonar(Vector2i(3, 6), 2),
		func(): _grid.show_mine(Vector2i(9, 0)),
		func(): _grid.show_reef(Vector2i(9, 2)),
		func(): _grid.mark_wreck(_ship_model, true),
	]


func _make_grid() -> Node3D:
	var board := BoardModel.new()
	_ship_model = board.place_ship(Vector2i(0, 0), 3, true)
	_grid = BoardGrid3D.new()
	_grid.scale = Vector3.ONE * 0.3
	add_child(_grid)
	_grid.setup(board, true, "")
	return null


## Mały podgląd tej samej sceny z kamery perspektywicznej, niewidoczny dla gracza.
func _perspective_view() -> Node:
	var vp := SubViewport.new()
	vp.size = Vector2i(160, 90)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	cam.fov = 48.0
	cam.near = 0.05
	cam.far = 4000.0
	vp.add_child(cam)
	add_child(vp)
	cam.look_at_from_position(global_position + Vector3(0, 1.2, 2.5), global_position)
	cam.current = true
	return vp


func _ship(length: int) -> Node3D:
	var ship := ShipMeshFactory.build(length)
	ship.scale = Vector3.ONE * 0.4
	return ship


func _light() -> Node3D:
	var light := OmniLight3D.new()
	light.light_energy = 0.01
	light.omni_range = 3.0
	light.position.y = 0.3
	return light


func _process(_delta: float) -> void:
	if _hold >= 0:
		_hold -= 1
		if _hold < 0:
			queue_free()
		return
	if _frame % FRAMES_PER_ITEM == 0:
		if _queue.is_empty():
			_hold = HOLD_FRAMES
			return
		var item = _queue.pop_front().call()
		# Elementy planszy dodają się same; efekty i światła dodajemy tutaj.
		if item is Node and not (item as Node).is_inside_tree():
			add_child(item)
	_frame += 1
