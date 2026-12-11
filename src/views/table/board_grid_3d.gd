class_name BoardGrid3D
extends Node3D
## Jedna plansza na stole operacyjnym. Rysuje to, co już zostało POKAZANE graczowi
## (stan prezentacji), a nie stan logiki, bo logika wyprzedza animacje.

const BOARD_SHADER := preload("res://assets/shaders/holo_board.gdshader")
const COLUMNS := "ABCDEFGHIJ"
## Woda leży nieco nad blatem, żeby fale nie chowały się pod stołem.
const WATER_LEVEL := 0.06

var board: BoardModel
var reveal_ships := false
var size := FleetRules.BOARD_SIZE

var _plane: MeshInstance3D
var _plane_mat: ShaderMaterial
var _ships_root: Node3D
var _markers_root: Node3D
var _ghost: Node3D
var _ship_nodes: Dictionary = {}  # Ship -> Node3D
var _markers: Dictionary = {}  # Vector2i -> Node3D
var _fires: Dictionary = {}  # Vector2i -> Node3D
var _mask: Image
var _mask_tex: ImageTexture
var _ripples: Array[Vector4] = []
var _ripple_slot := 0


func setup(p_board: BoardModel, p_reveal: bool, title: String) -> void:
	board = p_board
	reveal_ships = p_reveal
	for child in get_children():
		child.queue_free()
	_ship_nodes.clear()
	_markers.clear()
	_fires.clear()
	_ghost = null

	_plane = MeshInstance3D.new()
	var plane_mesh := PlaneMesh.new()
	plane_mesh.size = Vector2(size, size)
	plane_mesh.subdivide_width = 60
	plane_mesh.subdivide_depth = 60
	_plane.mesh = plane_mesh
	_plane_mat = ShaderMaterial.new()
	_plane_mat.shader = BOARD_SHADER
	_plane_mat.set_shader_parameter("line_color", Palette.HOLO)
	_plane_mat.set_shader_parameter("hover_color", Palette.HOLO)
	_plane.material_override = _plane_mat
	_plane.position.y = WATER_LEVEL
	add_child(_plane)
	_mask = Image.create(size, size, false, Image.FORMAT_RGB8)
	_mask_tex = ImageTexture.create_from_image(_mask)
	_plane_mat.set_shader_parameter("cell_mask", _mask_tex)
	_ripples.clear()
	for i in 8:
		_ripples.append(Vector4.ZERO)
	_plane_mat.set_shader_parameter("ripples", _ripples)

	_ships_root = Node3D.new()
	add_child(_ships_root)
	_markers_root = Node3D.new()
	add_child(_markers_root)
	_build_labels(title)
	rebuild_ships()


func _process(_delta: float) -> void:
	if _plane_mat:
		_plane_mat.set_shader_parameter("now", Time.get_ticks_msec() / 1000.0)


func cell_local(cell: Vector2i) -> Vector3:
	return Vector3(cell.x - size * 0.5 + 0.5, 0.0, cell.y - size * 0.5 + 0.5)


func cell_center(cell: Vector2i) -> Vector3:
	return to_global(cell_local(cell))


func world_to_cell(world: Vector3) -> Vector2i:
	var local := to_local(world)
	var cell := Vector2i(floori(local.x + size * 0.5), floori(local.z + size * 0.5))
	return cell if board != null and board.in_bounds(cell) else Vector2i(-1, -1)


static func cell_name(cell: Vector2i) -> String:
	return "%s%d" % [COLUMNS[cell.x], cell.y + 1]


func set_hover(cell: Vector2i, color: Color = Palette.HOLO) -> void:
	if _plane_mat == null:
		return
	_plane_mat.set_shader_parameter("hover_cell", Vector2(cell) if cell.x >= 0 else Vector2(-10, -10))
	_plane_mat.set_shader_parameter("hover_color", color)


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
			_add_ship_node(ship, Palette.OWN_SHIP)


## Pierścień fali na wodzie w miejscu strzału.
func add_ripple(cell: Vector2i, strength := 1.0) -> void:
	var uv := (Vector2(cell) + Vector2(0.5, 0.5)) / size
	var now := Time.get_ticks_msec() / 1000.0
	_ripples[_ripple_slot] = Vector4(uv.x, uv.y, now, strength)
	_ripple_slot = (_ripple_slot + 1) % _ripples.size()
	_plane_mat.set_shader_parameter("ripples", _ripples)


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
	var node := ShipMeshFactory.build(ship.length, color)
	var cells := ship.cells()
	node.position = (cell_local(cells[0]) + cell_local(cells[-1])) * 0.5
	if not ship.horizontal:
		node.rotation.y = -PI / 2
	_ships_root.add_child(node)
	_ship_nodes[ship] = node
	for c in cells:
		_set_mask(c, 0, 1.0, false)
	_mask_tex.update(_mask)


func show_ghost(origin: Vector2i, length: int, horizontal: bool, valid: bool) -> void:
	hide_ghost()
	_ghost = ShipMeshFactory.build(length, Palette.VALID if valid else Palette.INVALID)
	var last := origin + (Vector2i(length - 1, 0) if horizontal else Vector2i(0, length - 1))
	_ghost.position = (cell_local(origin) + cell_local(last)) * 0.5 + Vector3(0, 0.05, 0)
	if not horizontal:
		_ghost.rotation.y = -PI / 2
	add_child(_ghost)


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
			var torus := TorusMesh.new()
			torus.inner_radius = 0.2
			torus.outer_radius = 0.28
			ring.mesh = torus
			ring.material_override = _glow_mat(Palette.MISS, 2.2)
			ring.position.y = 0.11
			ring.scale.y = 0.4
			marker.add_child(ring)
		BoardModel.CellState.HIT:
			_add_cross(marker, Palette.HIT, 0.45)
		BoardModel.CellState.SUNK:
			var tile := MeshInstance3D.new()
			var quad := PlaneMesh.new()
			quad.size = Vector2(0.94, 0.94)
			tile.mesh = quad
			var mat := _glow_mat(Palette.SUNK, 1.2)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = 0.55
			tile.material_override = mat
			tile.position.y = 0.1
			marker.add_child(tile)
			_add_cross(marker, Palette.SUNK.lightened(0.25), 0.14)
	_markers_root.add_child(marker)
	_markers[cell] = marker
	match state:
		BoardModel.CellState.MISS:
			_set_mask(cell, 2, 1.0)
		BoardModel.CellState.HIT, BoardModel.CellState.SUNK:
			_set_mask(cell, 1, 1.0)
	return marker


func add_fire(cell: Vector2i) -> void:
	if _fires.has(cell):
		return
	var fire := AttackEffects.burning(cell_local(cell) + Vector3(0, 0.3, 0))
	add_child(fire)
	_fires[cell] = fire


func clear_fire(cell: Vector2i) -> void:
	if _fires.has(cell):
		_fires[cell].queue_free()
		_fires.erase(cell)


func _add_cross(parent: Node3D, color: Color, height: float) -> void:
	for angle in [45.0, -45.0]:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.78, 0.06, 0.12)
		bar.mesh = box
		bar.material_override = _glow_mat(color, 2.5)
		bar.rotation_degrees.y = angle
		bar.position.y = height
		parent.add_child(bar)


func _glow_mat(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


func _build_labels(title: String) -> void:
	var font := UiTheme.font(600, true)
	for i in size:
		var col := _flat_label(COLUMNS[i], font, 48)
		col.position = cell_local(Vector2i(i, 0)) + Vector3(0, 0.01, -0.85)
		add_child(col)
		var row := _flat_label(str(i + 1), font, 48)
		row.position = cell_local(Vector2i(0, i)) + Vector3(-0.9, 0.01, 0)
		add_child(row)
	var heading := _flat_label(title, UiTheme.font(700), 64)
	heading.position = Vector3(-size * 0.5, 0.01, size * 0.5 + 0.9)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	heading.modulate = Palette.HOLO
	add_child(heading)


func _flat_label(text: String, font: Font, font_size: int) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = font
	label.font_size = font_size
	label.pixel_size = 0.006
	label.modulate = Palette.TEXT_MUTED
	label.outline_size = 0
	label.rotation_degrees.x = -90
	label.shaded = false
	label.double_sided = false
	return label
