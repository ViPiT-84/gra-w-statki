class_name BoardGrid3D
extends Node3D
## Jedna plansza na stole operacyjnym. Rysuje to, co już zostało POKAZANE graczowi
## (stan prezentacji), a nie stan logiki, bo logika wyprzedza animacje.

const COLUMNS := "ABCDEFGHIJKLMN"

var board: BoardModel
## Wspólne morze, na którym shader rysuje siatkę tej planszy.
var ocean: Ocean
## 0 = plansza gracza, 1 = plansza przeciwnika (sloty w shaderze morza).
var index := 0
var reveal_ships := false
var size := FleetRules.BOARD_SIZE

var _ships_root: Node3D
var _markers_root: Node3D
var _ghost: Node3D
var _preview_root: Node3D
var _preview_mat: StandardMaterial3D
## Malowanie własnych okrętów (wydanie 1.6), puste = standard.
var livery: Dictionary = {}
var _notes: Dictionary = {}  # Vector2i -> Node3D (ręczne notatki, wydanie 1.8)
var _ship_nodes: Dictionary = {}  # Ship -> Node3D
var _markers: Dictionary = {}  # Vector2i -> Node3D
var _fires: Dictionary = {}  # Vector2i -> Node3D
var _mask: Image
var _mask_tex: ImageTexture


func setup(p_board: BoardModel, p_reveal: bool, title: String) -> void:
	board = p_board
	reveal_ships = p_reveal
	for child in get_children():
		child.queue_free()
	_ship_nodes.clear()
	_markers.clear()
	_fires.clear()
	_notes.clear()
	_ghost = null
	_preview_root = null

	_mask = Image.create(size, size, false, Image.FORMAT_RGB8)
	_mask_tex = ImageTexture.create_from_image(_mask)
	if ocean:
		ocean.configure_board(index, global_position, _mask_tex)
		ocean.set_hover(index, Vector2i(-1, -1), Palette.HOLO)

	_ships_root = Node3D.new()
	add_child(_ships_root)
	_markers_root = Node3D.new()
	add_child(_markers_root)
	_build_labels(title)
	rebuild_ships()
	for c in board.reefs:
		show_reef(c)


func _process(_delta: float) -> void:
	# Delikatne kołysanie okrętów na fali (bez tych, które właśnie toną).
	var t := Time.get_ticks_msec() / 1000.0
	for ship in _ship_nodes:
		var node: Node3D = _ship_nodes[ship]
		if node.has_meta("sinking") or not node.has_meta("base_y"):
			continue
		var phase: float = node.get_meta("phase")
		# Uszkodzony okręt osiada niżej i przechyla się na burtę (decyzja 008).
		var dmg: int = node.get_meta("damage", 0)
		node.position.y = node.get_meta("base_y") - dmg * 0.012 + sin(t * 1.1 + phase) * 0.018
		var roll := sin(t * 0.8 + phase * 1.7) * 0.035 + dmg * 0.03
		var pitch := sin(t * 0.6 + phase) * 0.012
		node.rotation = Vector3(roll, node.get_meta("yaw"), pitch) if ship.horizontal else Vector3(pitch, node.get_meta("yaw"), roll)


func cell_local(cell: Vector2i) -> Vector3:
	return Vector3(cell.x - size * 0.5 + 0.5, 0.0, cell.y - size * 0.5 + 0.5)


func cell_center(cell: Vector2i) -> Vector3:
	return to_global(cell_local(cell))


func world_to_cell(world: Vector3) -> Vector2i:
	var local := to_local(world)
	var cell := Vector2i(floori(local.x + size * 0.5), floori(local.z + size * 0.5))
	return cell if board != null and board.in_bounds(cell) else Vector2i(-1, -1)


static func cell_name(cell: Vector2i) -> String:
	if cell.x < 0 or cell.x >= COLUMNS.length() or cell.y < 0:
		return ""
	return "%s%d" % [COLUMNS[cell.x], cell.y + 1]


func set_hover(cell: Vector2i, color: Color = Palette.HOLO) -> void:
	if ocean:
		ocean.set_hover(index, cell, color)


func rebuild_ships() -> void:
	for node in _ships_root.get_children():
		node.queue_free()
	_ship_nodes.clear()
	for x in size:
		for y in size:
			_set_mask(Vector2i(x, y), 0, 0.0, false)
	_mask_tex.update(_mask)
	if reveal_ships:
		for ship in board.ships:
			_add_ship_node(ship, Color.WHITE)


## Pierścień fali na wodzie w miejscu strzału.
func add_ripple(cell: Vector2i, strength := 1.0) -> void:
	if ocean:
		ocean.add_ripple(cell_center(cell), strength)


func _set_mask(cell: Vector2i, channel: int, value: float, upload := true) -> void:
	var c := _mask.get_pixelv(cell)
	c[channel] = value
	_mask.set_pixelv(cell, c)
	if upload:
		_mask_tex.update(_mask)


func ship_node(ship: Ship) -> Node3D:
	return _ship_nodes.get(ship)


func reveal_ship(ship: Ship, color: Color = Palette.SUNK) -> Node3D:
	if not _ship_nodes.has(ship):
		_add_ship_node(ship, color)
	return _ship_nodes[ship]


func reveal_all(color: Color) -> void:
	for ship in board.ships:
		if not _ship_nodes.has(ship):
			_add_ship_node(ship, color)


func _add_ship_node(ship: Ship, color: Color) -> void:
	var node := ShipMeshFactory.build(ship.length, color, true, livery if reveal_ships else {})
	var cells := ship.cells()
	node.position = (cell_local(cells[0]) + cell_local(cells[-1])) * 0.5
	if not ship.horizontal:
		node.rotation.y = -PI / 2
	node.set_meta("base_y", node.position.y)
	node.set_meta("yaw", node.rotation.y)
	node.set_meta("phase", float(cells[0].x * 3 + cells[0].y * 7))
	_ships_root.add_child(node)
	_ship_nodes[ship] = node
	for c in cells:
		_set_mask(c, 0, 1.0, false)
	_mask_tex.update(_mask)


func show_ghost(origin: Vector2i, length: int, horizontal: bool, valid: bool) -> void:
	hide_ghost()
	_ghost = ShipMeshFactory.build(length, Palette.VALID if valid else Palette.INVALID, false)
	_ghost.position.y = 0.05
	var last := origin + (Vector2i(length - 1, 0) if horizontal else Vector2i(0, length - 1))
	_ghost.position = (cell_local(origin) + cell_local(last)) * 0.5 + Vector3(0, 0.04, 0)
	if not horizontal:
		_ghost.rotation.y = -PI / 2
	add_child(_ghost)


## Podgląd pól rażenia broni specjalnej pod kursorem (półprzezroczyste kafelki). Pusta lista czyści.
func show_preview(cells: Array[Vector2i]) -> void:
	clear_preview()
	if cells.is_empty():
		return
	if _preview_mat == null:
		_preview_mat = _new_glow_mat(Palette.ACCENT, 1.4)
		_preview_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_preview_mat.albedo_color.a = 0.35
	_preview_root = Node3D.new()
	if _preview_quad == null:
		_preview_quad = PlaneMesh.new()
		_preview_quad.size = Vector2(0.9, 0.9)
	for c in cells:
		var tile := MeshInstance3D.new()
		tile.mesh = _preview_quad
		tile.material_override = _preview_mat
		tile.position = cell_local(c) + Vector3(0, 0.09, 0)
		tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_preview_root.add_child(tile)
	add_child(_preview_root)


func clear_preview() -> void:
	if _preview_root:
		_preview_root.queue_free()
		_preview_root = null


func hide_ghost() -> void:
	if _ghost:
		_ghost.queue_free()
		_ghost = null


## Pokazuje znacznik stanu pola. Każdy stan ma inny KSZTAŁT (decyzja 001, B6):
## pudło = pierścień, trafienie = krzyżyk, zatopienie = wypełnione pole z krzyżykiem.
func show_marker(cell: Vector2i, state: BoardModel.CellState) -> Node3D:
	if _markers.has(cell):
		_markers[cell].queue_free()
	var marker := Node3D.new()
	marker.position = cell_local(cell)
	match state:
		BoardModel.CellState.MISS:
			var ring := MeshInstance3D.new()
			ring.mesh = _ring_mesh()
			ring.material_override = _glow_mat(Palette.MISS, 2.2)
			ring.position.y = 0.14
			ring.scale.y = 0.4
			marker.add_child(ring)
		BoardModel.CellState.HIT:
			_add_cross(marker, Palette.HIT, 0.45)
		BoardModel.CellState.DAMAGED:
			# Pancerz wytrzymał: rama płyty z pęknięciem, własny kolor i kształt (inne niż trafienie).
			_add_plate(marker, Palette.ARMOR, 0.45)
		BoardModel.CellState.SUNK:
			var tile := MeshInstance3D.new()
			if _sunk_quad == null:
				_sunk_quad = PlaneMesh.new()
				_sunk_quad.size = Vector2(0.94, 0.94)
			tile.mesh = _sunk_quad
			if _tile_mat == null:
				_tile_mat = _new_glow_mat(Palette.SUNK, 1.2)
				_tile_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				_tile_mat.albedo_color.a = 0.55
			tile.material_override = _tile_mat
			tile.position.y = 0.13
			marker.add_child(tile)
			_add_cross(marker, Palette.SUNK.lightened(0.25), 0.16)
	for g in marker.get_children():
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_markers_root.add_child(marker)
	_markers[cell] = marker
	match state:
		BoardModel.CellState.MISS:
			_set_mask(cell, 2, 1.0)
		BoardModel.CellState.HIT, BoardModel.CellState.SUNK:
			_set_mask(cell, 1, 1.0)
		BoardModel.CellState.DAMAGED:
			_set_mask(cell, 1, 0.5)
	return marker


## Znacznik namierzania celu: cztery pomarańczowe narożniki nad polem.
## Reżyser strzału animuje jego skalę („zaciśnięcie” na celu) i usuwa go po strzale.
func make_target_lock(cell: Vector2i) -> Node3D:
	var lock := Node3D.new()
	lock.position = cell_local(cell) + Vector3(0, 0.16, 0)
	var mat := _glow_mat(Palette.ACCENT, 3.0)
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		for axis in 2:
			var bar := MeshInstance3D.new()
			bar.mesh = _box(Vector3(0.22, 0.03, 0.05) if axis == 0 else Vector3(0.05, 0.03, 0.22))
			bar.material_override = mat
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var off := Vector3(0.11, 0, 0) if axis == 0 else Vector3(0, 0, 0.11)
			bar.position = Vector3(corner.x * 0.47, 0, corner.y * 0.47) - Vector3(off.x * corner.x, 0, off.z * corner.y)
			lock.add_child(bar)
	add_child(lock)
	return lock


## Pole wykluczone (sąsiaduje z zatopionym okrętem, więc nie może tam stać inny):
## mała, przygaszona kropka, wyraźnie słabsza od znacznika pudła.
static var _rock_mesh: SphereMesh
static var _rock_mat: StandardMaterial3D
static var _mine_mesh: SphereMesh


## Rafa (wydanie 2.7): trzy omszałe skały wystające z wody. Pole jest wyłączone z gry.
func show_reef(cell: Vector2i) -> void:
	if _rock_mesh == null:
		_rock_mesh = SphereMesh.new()
		_rock_mesh.radius = 0.22
		_rock_mesh.height = 0.3
		_rock_mesh.radial_segments = 10
		_rock_mesh.rings = 5
		_rock_mat = StandardMaterial3D.new()
		_rock_mat.albedo_color = Color("#4b4f47")
		_rock_mat.roughness = 0.95
	var marker := Node3D.new()
	marker.position = cell_local(cell)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cell)
	for k in 3:
		var rock := MeshInstance3D.new()
		rock.mesh = _rock_mesh
		rock.material_override = _rock_mat
		var a := TAU * k / 3.0 + rng.randf() * 0.8
		rock.position = Vector3(cos(a) * 0.18, 0.04 + rng.randf() * 0.05, sin(a) * 0.18)
		var sc := rng.randf_range(0.7, 1.25)
		rock.scale = Vector3(sc, sc * rng.randf_range(0.8, 1.4), sc)
		marker.add_child(rock)
	var frame := MeshInstance3D.new()
	if _preview_quad == null:
		_preview_quad = PlaneMesh.new()
		_preview_quad.size = Vector2(0.9, 0.9)
	frame.mesh = _preview_quad
	frame.position.y = 0.12
	if Platform.compatibility_renderer():
		# Compatibility ignoruje `transparency` węzła (4.1.2): półprzezroczystość w materiale.
		if _reef_frame_mat == null:
			_reef_frame_mat = _new_glow_mat(Color("#7a6a4a"), 0.5)
			_reef_frame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_reef_frame_mat.albedo_color.a = 0.45
		frame.material_override = _reef_frame_mat
	else:
		frame.material_override = _glow_mat(Color("#7a6a4a"), 0.5)
		frame.transparency = 0.55
	marker.add_child(frame)
	_markers_root.add_child(marker)
	_markers[cell] = marker
	_set_mask(cell, 2, 1.0)


## Mina, w którą ktoś strzelił: czarna kula z kolcami na polu pudła.
func show_mine(cell: Vector2i) -> void:
	if _mine_mesh == null:
		_mine_mesh = SphereMesh.new()
		_mine_mesh.radius = 0.16
		_mine_mesh.height = 0.32
	var marker := show_marker(cell, BoardModel.CellState.MISS)
	var ball := MeshInstance3D.new()
	ball.mesh = _mine_mesh
	ball.material_override = _glow_mat(Palette.HIT, 0.9)
	ball.position.y = 0.16
	ball.scale = Vector3(1, 0.6, 1)
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.add_child(ball)


func show_excluded(cell: Vector2i) -> void:
	if _markers.has(cell):
		return
	var marker := Node3D.new()
	marker.position = cell_local(cell)
	var dot := MeshInstance3D.new()
	if _dot_mesh == null:
		_dot_mesh = CylinderMesh.new()
		_dot_mesh.top_radius = 0.07
		_dot_mesh.bottom_radius = 0.07
		_dot_mesh.height = 0.02
		_dot_mesh.radial_segments = 16
	dot.mesh = _dot_mesh
	dot.material_override = _glow_mat(Palette.TEXT_MUTED, 0.6)
	dot.position.y = 0.13
	dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.add_child(dot)
	_markers_root.add_child(marker)
	_markers[cell] = marker


## Ręczna notatka gracza (wydanie 1.8): 0 usuwa, 1 woda (niebieska kreska), 2 podejrzenie („?”).
func show_note(cell: Vector2i, kind: int) -> void:
	if _notes.has(cell):
		(_notes[cell] as Node3D).queue_free()
		_notes.erase(cell)
	if kind == 0:
		return
	var label := _flat_label("~" if kind == 1 else "?", UiTheme.display(true, 0), 96 if kind == 2 else 110)
	label.modulate = Color(Palette.MISS, 0.75) if kind == 1 else Palette.HIT
	label.position = cell_local(cell) + Vector3(0, 0.16, 0)
	_markers_root.add_child(label)
	_notes[cell] = label
	label.scale = Vector3.ONE * 1.5
	create_tween().tween_property(label, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Wynik sonaru (wydanie 1.3): ramka obszaru 3×3 i liczba pól okrętów na środku.
func show_sonar(cell: Vector2i, count: int) -> Node3D:
	var root := Node3D.new()
	root.position = cell_local(cell)
	var color := Palette.MISS if count == 0 else Palette.HIT
	var mat := _glow_mat(color, 1.2)
	for side in 4:
		var bar := MeshInstance3D.new()
		bar.mesh = _box(Vector3(3.0, 0.02, 0.05))
		bar.material_override = mat
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := side * PI / 2.0
		bar.rotation.y = a
		bar.position = Vector3(sin(a), 0.11, cos(a)) * 1.5 + Vector3(0, 0.11, 0)
		root.add_child(bar)
	var label := _flat_label(str(count), UiTheme.display(true, 0), 120)
	label.modulate = color
	label.position.y = 0.2
	root.add_child(label)
	_markers_root.add_child(root)
	# Fala sonaru rozchodzi się od środka.
	root.scale = Vector3(0.2, 1, 0.2)
	create_tween().tween_property(root, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return root


func add_fire(cell: Vector2i) -> void:
	if _fires.has(cell):
		return
	var fire := AttackEffects.burning(cell_local(cell) + Vector3(0, 0.3, 0))
	add_child(fire)
	_fires[cell] = fire


## Okręt idzie na dno: piana przy burtach gaśnie, a na wodzie zostaje wrak
## (plama ropy, szczątki i dym). `instant` pomija wygaszanie (pominięta animacja).
func mark_wreck(ship: Ship, instant := false) -> void:
	var node: Node3D = _ship_nodes.get(ship)
	if node:
		# Wrak nie świeci: lampki gasną.
		var lamps := node.get_node_or_null("Lampy") as Node3D
		if lamps:
			lamps.visible = false
		var foam := node.get_node_or_null("Piana") as GeometryInstance3D
		if foam:
			if instant:
				foam.visible = false
			else:
				var tw := foam.create_tween()
				tw.tween_method(func(v: float): foam.set_instance_shader_parameter("fade", v), 1.0, 0.0, 0.8)
				tw.tween_callback(func(): foam.visible = false)
	var cells := ship.cells()
	var center := (cell_local(cells[0]) + cell_local(cells[-1])) * 0.5
	center.y = 0.0
	add_child(AttackEffects.wreck_site(center, ship.length, ship.horizontal, randf()))


## Ślad trafienia na widocznym okręcie: osmalenie pokładu i burt (dwa Decale związane
## z okrętem) oraz rosnący przechył. Okręty wroga są ukryte do zatopienia, więc tylko nasze.
func add_damage(cell: Vector2i) -> void:
	var ship := board.ship_at(cell)
	if ship == null or not _ship_nodes.has(ship):
		return
	var node: Node3D = _ship_nodes[ship]
	node.set_meta("damage", int(node.get_meta("damage", 0)) + 1)
	var cells := ship.cells()
	var idx := cells.find(cell)
	var along := (float(idx) - (cells.size() - 1) * 0.5) * 1.0
	# Pozycja w układzie okrętu: oś X wzdłuż kadłuba (także po obrocie okrętu pionowego).
	var x := along
	for horizontal in [false, true]:
		var d := Decal.new()
		d.texture_albedo = ShipMeshFactory.burn_texture()
		d.size = Vector3(0.75, 0.5, 0.75) if not horizontal else Vector3(0.75, 0.8, 0.45)
		d.cull_mask = ShipMeshFactory.SHIP_LAYER
		d.normal_fade = 0.3
		d.upper_fade = 0.05
		d.lower_fade = 0.05
		d.position = Vector3(x + randf_range(-0.12, 0.12), 0.12, 0.0)
		d.rotation = Vector3(PI * 0.5, 0.0, 0.0) if horizontal else Vector3(0.0, randf() * TAU, 0.0)
		node.add_child(d)


func clear_fire(cell: Vector2i) -> void:
	if _fires.has(cell):
		_fires[cell].queue_free()
		_fires.erase(cell)


static var _ring_cache: TorusMesh
# Wspólne siatki znaczników (wydanie 2.1): kropka, pole zatopienia i podgląd broni
# powstawały od nowa dla każdego pola.
static var _dot_mesh: CylinderMesh
static var _sunk_quad: PlaneMesh
static var _preview_quad: PlaneMesh
static var _boxes: Dictionary = {}


## Wspólna belka o danym rozmiarze (celownik, płyta pancerza, sonar).
static func _box(box_size: Vector3) -> BoxMesh:
	if not _boxes.has(box_size):
		var box := BoxMesh.new()
		box.size = box_size
		_boxes[box_size] = box
	return _boxes[box_size]
static var _cross_cache: BoxMesh
static var _glow_cache: Dictionary = {}
static var _tile_mat: StandardMaterial3D
static var _reef_frame_mat: StandardMaterial3D


## Wspólna siatka pierścienia pudła: domyślny torus miał ponad 8000 trójkątów na znacznik.
static func _ring_mesh() -> TorusMesh:
	if _ring_cache == null:
		_ring_cache = TorusMesh.new()
		_ring_cache.inner_radius = 0.2
		_ring_cache.outer_radius = 0.28
		_ring_cache.rings = 24
		_ring_cache.ring_segments = 8
	return _ring_cache


## Znacznik „pancerz wytrzymał”: kwadratowa rama płyty i ukośne pęknięcie przez środek.
## Rama jest widoczna z daleka (mapa i izometria), pęknięcie mówi, że płyta jest uszkodzona.
func _add_plate(parent: Node3D, color: Color, height: float) -> void:
	var mat := _glow_mat(color, 2.5)
	var edge := 0.72
	var thick := 0.1
	for i in 4:
		var bar := MeshInstance3D.new()
		bar.mesh = _box(Vector3(edge, 0.06, thick))
		bar.material_override = mat
		bar.rotation_degrees.y = 90.0 * i
		bar.position = Vector3(0, height, 0) + Vector3(0, 0, (edge - thick) / 2.0).rotated(Vector3.UP, deg_to_rad(90.0 * i))
		parent.add_child(bar)
	var crack := MeshInstance3D.new()
	crack.mesh = _box(Vector3(edge * 1.2, 0.06, 0.1))
	crack.material_override = mat
	crack.rotation_degrees.y = 45.0
	crack.position.y = height
	parent.add_child(crack)


func _add_cross(parent: Node3D, color: Color, height: float) -> void:
	if _cross_cache == null:
		_cross_cache = BoxMesh.new()
		_cross_cache.size = Vector3(0.78, 0.06, 0.12)
	for angle in [45.0, -45.0]:
		var bar := MeshInstance3D.new()
		bar.mesh = _cross_cache
		bar.material_override = _glow_mat(color, 2.5)
		bar.rotation_degrees.y = angle
		bar.position.y = height
		parent.add_child(bar)


func _glow_mat(color: Color, energy: float) -> StandardMaterial3D:
	var key := [color, energy]
	if _glow_cache.has(key):
		return _glow_cache[key]
	var m := _new_glow_mat(color, energy)
	_glow_cache[key] = m
	return m


func _new_glow_mat(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


func _build_labels(title: String) -> void:
	var font := UiTheme.mono()
	for i in size:
		var col := _flat_label(COLUMNS[i], font, 48)
		col.position = cell_local(Vector2i(i, 0)) + Vector3(0, 0.15, -0.85)
		add_child(col)
		var row := _flat_label(str(i + 1), font, 48)
		row.position = cell_local(Vector2i(0, i)) + Vector3(-0.9, 0.15, 0)
		add_child(row)
	var heading := _flat_label(title, UiTheme.display(true, 4), 72)
	heading.position = Vector3(-size * 0.5, 0.15, size * 0.5 + 0.9)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	heading.modulate = Palette.HOLO
	add_child(heading)


func _flat_label(text: String, font: Font, font_size: int) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = font
	label.font_size = font_size
	label.pixel_size = 0.006
	label.modulate = Palette.HOLO
	label.outline_size = 10
	label.outline_modulate = Color(0, 0, 0, 0.55)
	label.rotation_degrees.x = -90
	label.shaded = false
	label.double_sided = false
	# Opisy leżą na wodzie: przy wysokiej fali (sztorm, decyzja 014) nie mogą znikać pod grzbietami.
	label.no_depth_test = true
	return label
