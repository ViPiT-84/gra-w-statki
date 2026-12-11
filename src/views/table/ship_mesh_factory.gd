class_name ShipMeshFactory
extends RefCounted
## Proceduralne modele okrętów (decyzja 003): kadłub budowany z przekrojów
## (ostry dziób, pawęż na rufie, linia wodna w kolorze antyporostowym),
## nadbudówki, wieże artyleryjskie z lufami, kominy i maszty.
## Klasy wg długości: 4 = pancernik, 3 = krążownik, 2 = niszczyciel, 1 = okręt podwodny.

const CLASS_NAMES := {4: "Pancernik", 3: "Krążownik", 2: "Niszczyciel", 1: "Okręt podwodny"}

const HULL_GREY := Color("#6d7782")
const DECK_GREY := Color("#4f5862")
const DECK_WOOD := Color("#6f6352")
const ANTIFOUL := Color("#7c2f25")
const BOOT_TOP := Color("#1c1f22")
const STEEL_DARK := Color("#3b4148")
const SUB_BLACK := Color("#24282c")


const SHIP_SHADER := preload("res://assets/shaders/ship.gdshader")


## Zwykły materiał (boje i drobne elementy spoza okrętów).
static func _mat(color: Color, roughness := 0.65, metallic := 0.35) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


## Materiał okrętu z proceduralną teksturą (shader ship.gdshader, tryby opisane w nim).
static func _ship_mat(mode: int, color: Color, tint: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHIP_SHADER
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("base_color", color)
	m.set_shader_parameter("tint", tint)
	return m


static func _hull_mat(tint: Color, sub := false) -> ShaderMaterial:
	return _ship_mat(3 if sub else 1, HULL_GREY, tint)


## Kadłub: przekroje wzdłuż osi X. half_w(t) daje połowę szerokości, t w [-1, 1] (rufa → dziób).
static func _hull(length: float, beam: float, freeboard: float, draft: float, rings := 28, sub := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var section := 9
	var rows: Array = []
	for i in rings + 1:
		var t := lerpf(-1.0, 1.0, float(i) / rings)
		var w: float
		if sub:
			w = beam * 0.5 * sqrt(maxf(0.0, 1.0 - pow(absf(t), 2.6)))
		elif t > 0.0:
			w = beam * 0.5 * (1.0 - pow(t, 2.2))  # ostry dziób
		else:
			w = beam * 0.5 * (1.0 - pow(-t, 5.0) * 0.55)  # pełna rufa z pawężą
		var sheer := freeboard + (pow(maxf(t, 0.0), 2.0) * freeboard * 0.6 if not sub else 0.0)
		var x := t * length * 0.5
		var ring: Array = []
		for j in section + 1:
			var a := float(j) / section  # 0 = pokład, 1 = stępka
			var y := lerpf(sheer, -draft, a)
			var shape := cos(a * PI * 0.5) if not sub else sin((1.0 - a) * PI * 0.5 + 0.0001)
			var z := w * (0.35 + 0.65 * shape) if not sub else w * sin(a * PI)
			if sub:
				y = lerpf(sheer, -draft, 0.5 - 0.5 * cos(a * PI))
			ring.append(Vector3(x, y, z))
		rows.append(ring)

	for side in [1.0, -1.0]:
		for i in rings:
			for j in section:
				var quad := [rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]]
				var pts: Array[Vector3] = []
				for p in quad:
					pts.append(Vector3(p.x, p.y, p.z * side))
				var order := [0, 1, 2, 0, 2, 3] if side > 0 else [0, 2, 1, 0, 3, 2]
				for k in order:
					var p: Vector3 = pts[k]
					var c := HULL_GREY
					if sub:
						c = SUB_BLACK
					elif p.y < -0.005:
						c = ANTIFOUL
					elif p.y < 0.02:
						c = BOOT_TOP
					st.set_color(c)
					st.add_vertex(p)
	# Pawęż (płaska rufa) i pokład.
	if not sub:
		var stern: Array = rows[0]
		for j in section:
			for tri in [[Vector3(stern[j].x, stern[j].y, stern[j].z), Vector3(stern[j + 1].x, stern[j + 1].y, stern[j + 1].z), Vector3(stern[j].x, stern[j].y, -stern[j].z)],
					[Vector3(stern[j + 1].x, stern[j + 1].y, stern[j + 1].z), Vector3(stern[j + 1].x, stern[j + 1].y, -stern[j + 1].z), Vector3(stern[j].x, stern[j].y, -stern[j].z)]]:
				for p in tri:
					st.set_color(HULL_GREY if p.y > 0.02 else ANTIFOUL)
					st.add_vertex(p)
	st.generate_normals()
	var mesh := st.commit()

	var deck := SurfaceTool.new()
	deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	deck.set_color(DECK_WOOD if not sub else SUB_BLACK)
	for i in rings:
		var a: Vector3 = rows[i][0]
		var b: Vector3 = rows[i + 1][0]
		var lift := Vector3(0, 0.002, 0)
		for p in [Vector3(a.x, a.y, -a.z), Vector3(b.x, b.y, -b.z), Vector3(b.x, b.y, b.z), Vector3(a.x, a.y, -a.z), Vector3(b.x, b.y, b.z), Vector3(a.x, a.y, a.z)]:
			deck.set_normal(Vector3.UP)
			deck.add_vertex(p + lift)
	deck.commit(mesh)
	return mesh


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, rot := Vector3.ZERO, segments := 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = segments
	c.rings = 1
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


## Wieża artyleryjska z lufami skierowanymi w stronę `facing` (+1 dziób, -1 rufa).
static func _turret(parent: Node3D, pos: Vector3, scale: float, barrels: int, facing: float, mat: Material, dark: Material) -> void:
	var t := Node3D.new()
	t.position = pos
	parent.add_child(t)
	_cyl(t, 0.07 * scale, 0.085 * scale, 0.05 * scale, Vector3(0, 0.025 * scale, 0), mat, Vector3.ZERO, 16)
	_box(t, Vector3(0.1 * scale, 0.05 * scale, 0.11 * scale), Vector3(0.03 * scale * facing, 0.045 * scale, 0), mat)
	for i in barrels:
		var z := (float(i) - (barrels - 1) * 0.5) * 0.035 * scale
		_cyl(t, 0.009 * scale, 0.012 * scale, 0.2 * scale, Vector3(facing * 0.16 * scale, 0.05 * scale, z), dark, Vector3(0, 0, -90.0 * facing + 4.0 * facing), 8)


## Drobne detale, które robią różnicę w zbliżeniu: łodzie ratunkowe, działka plot,
## i dalmierz na mostku.
static func _details(root: Node3D, L: float, length: int, grey: Material, dark: Material, tint: Color) -> void:
	var boat := _ship_mat(0, Color("#a9a69c"), tint)
	var beam := {4: 0.56, 3: 0.46, 2: 0.32}[length] as float
	var deck_y := {4: 0.13, 3: 0.12, 2: 0.095}[length] as float
	# Łodzie ratunkowe po obu burtach przy kominach.
	if length >= 3:
		for side in [-1.0, 1.0]:
			var b := _cyl(root, 0.022, 0.022, 0.16, Vector3(-L * 0.06, deck_y + 0.05, side * beam * 0.36), boat, Vector3(0, 0, 90), 8)
			b.scale = Vector3(1.0, 1.0, 0.6)
	# Działka przeciwlotnicze.
	var aa_count := {4: 3, 3: 2, 2: 1}[length] as int
	for i in aa_count:
		for side in [-1.0, 1.0]:
			var x := L * (0.12 - i * 0.12)
			_cyl(root, 0.018, 0.022, 0.025, Vector3(x, deck_y + 0.012, side * beam * 0.4), grey, Vector3.ZERO, 8)
			_cyl(root, 0.003, 0.003, 0.05, Vector3(x + 0.02, deck_y + 0.03, side * beam * 0.4), dark, Vector3(0, 0, 60), 4)
	# Dalmierz na szczycie mostka.
	if length >= 3:
		var top_y := 0.44 if length == 4 else 0.33
		_box(root, Vector3(0.025, 0.02, 0.2 if length == 4 else 0.15), Vector3(L * (0.08 if length == 4 else 0.13), top_y, 0), dark)


static func build(length: int, tint: Color = Color.WHITE) -> Node3D:
	var root := Node3D.new()
	root.name = CLASS_NAMES.get(length, "Okret")
	var hull_mat := _hull_mat(tint, length == 1)
	var grey := _ship_mat(0, HULL_GREY, tint)
	var deck_grey := _ship_mat(0, DECK_GREY, tint)
	var dark := _ship_mat(0, STEEL_DARK, tint)
	var deck_mat := _ship_mat(3 if length == 1 else 2, DECK_WOOD, tint)
	var L := length * 0.94
	var hull := MeshInstance3D.new()
	match length:
		4:
			hull.mesh = _hull(L, 0.56, 0.12, 0.12)
			root.add_child(hull)
			_turret(root, Vector3(L * 0.30, 0.13, 0), 1.25, 3, 1.0, grey, dark)
			_turret(root, Vector3(L * 0.17, 0.17, 0), 1.25, 3, 1.0, grey, dark)
			_turret(root, Vector3(-L * 0.30, 0.13, 0), 1.25, 3, -1.0, grey, dark)
			_box(root, Vector3(L * 0.22, 0.12, 0.3), Vector3(-L * 0.01, 0.18, 0), deck_grey)
			_box(root, Vector3(L * 0.1, 0.12, 0.2), Vector3(L * 0.05, 0.3, 0), grey)
			_box(root, Vector3(0.12, 0.06, 0.26), Vector3(L * 0.08, 0.39, 0), dark)
			_cyl(root, 0.06, 0.07, 0.26, Vector3(-L * 0.08, 0.36, 0), deck_grey, Vector3(0, 0, 8))
			_cyl(root, 0.012, 0.016, 0.42, Vector3(L * 0.04, 0.6, 0), dark)
			_box(root, Vector3(0.012, 0.012, 0.22), Vector3(L * 0.04, 0.7, 0), dark)
			_box(root, Vector3(L * 0.12, 0.08, 0.2), Vector3(-L * 0.17, 0.18, 0), deck_grey)
		3:
			hull.mesh = _hull(L, 0.46, 0.11, 0.1)
			root.add_child(hull)
			_turret(root, Vector3(L * 0.28, 0.12, 0), 1.0, 3, 1.0, grey, dark)
			_turret(root, Vector3(-L * 0.30, 0.12, 0), 1.0, 3, -1.0, grey, dark)
			_box(root, Vector3(L * 0.2, 0.1, 0.24), Vector3(L * 0.08, 0.16, 0), deck_grey)
			_box(root, Vector3(0.12, 0.1, 0.16), Vector3(L * 0.13, 0.26, 0), grey)
			_cyl(root, 0.045, 0.05, 0.2, Vector3(-L * 0.02, 0.28, 0), deck_grey, Vector3(0, 0, 6))
			_cyl(root, 0.045, 0.05, 0.2, Vector3(-L * 0.12, 0.28, 0), deck_grey, Vector3(0, 0, 6))
			_cyl(root, 0.01, 0.013, 0.36, Vector3(L * 0.1, 0.48, 0), dark)
		2:
			hull.mesh = _hull(L, 0.32, 0.09, 0.08)
			root.add_child(hull)
			_turret(root, Vector3(L * 0.27, 0.1, 0), 0.75, 1, 1.0, grey, dark)
			_turret(root, Vector3(-L * 0.32, 0.1, 0), 0.75, 1, -1.0, grey, dark)
			_box(root, Vector3(L * 0.16, 0.09, 0.18), Vector3(L * 0.12, 0.14, 0), deck_grey)
			_box(root, Vector3(0.08, 0.06, 0.13), Vector3(L * 0.15, 0.21, 0), grey)
			_cyl(root, 0.035, 0.04, 0.16, Vector3(-L * 0.02, 0.2, 0), deck_grey, Vector3(0, 0, 8))
			for side in [-1.0, 1.0]:
				_cyl(root, 0.012, 0.012, 0.16, Vector3(-L * 0.14, 0.12, side * 0.06), dark, Vector3(0, 0, 90), 8)
			_cyl(root, 0.008, 0.01, 0.28, Vector3(L * 0.1, 0.36, 0), dark)
		_:
			hull.mesh = _hull(L, 0.24, 0.05, 0.08, 20, true)
			root.add_child(hull)
			_box(root, Vector3(0.18, 0.13, 0.07), Vector3(L * 0.06, 0.1, 0), _ship_mat(0, SUB_BLACK, tint))
			_box(root, Vector3(0.05, 0.012, 0.2), Vector3(L * 0.1, 0.12, 0), _ship_mat(0, SUB_BLACK, tint))
			_cyl(root, 0.006, 0.006, 0.12, Vector3(L * 0.07, 0.22, 0.01), dark)
			_cyl(root, 0.005, 0.005, 0.09, Vector3(L * 0.04, 0.2, -0.01), dark)
	if length >= 2:
		_details(root, L, length, grey, dark, tint)
	hull.mesh.surface_set_material(0, hull_mat)
	hull.mesh.surface_set_material(1, deck_mat)
	for child in root.get_children():
		if child is GeometryInstance3D:
			(child as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return root
