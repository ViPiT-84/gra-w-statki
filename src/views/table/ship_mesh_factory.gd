class_name ShipMeshFactory
extends RefCounted
## Proste, czytelne sylwetki low-poly z obrysem (bez zewnętrznych modeli).

const OUTLINE_SHADER := preload("res://assets/shaders/outline.gdshader")


static func material(color: Color, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.55
	m.metallic = 0.1
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE_SHADER
	m.next_pass = outline
	return m


## Buduje statek wzdłuż osi X, wyśrodkowany w (0,0,0). Długość w polach.
static func build(length: int, color: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "Ship%d" % length
	var hull_mat := material(color, 0.08)
	var deck_mat := material(color.darkened(0.25))
	var hull_len := length * 0.92 - 0.52

	var hull := MeshInstance3D.new()
	var hull_mesh := BoxMesh.new()
	hull_mesh.size = Vector3(hull_len, 0.26, 0.56)
	hull.mesh = hull_mesh
	hull.material_override = hull_mat
	hull.position.y = 0.13
	root.add_child(hull)

	for side in [-1, 1]:
		var tip := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.56, 0.28 if side == 1 else 0.14, 0.26)
		tip.mesh = prism
		tip.material_override = hull_mat
		tip.rotation_degrees = Vector3(90, 0, -90 * side)
		tip.position = Vector3(side * (hull_len * 0.5 + (0.14 if side == 1 else 0.07)), 0.13, 0)
		root.add_child(tip)

	var tower := MeshInstance3D.new()
	var tower_mesh := BoxMesh.new()
	tower_mesh.size = Vector3(maxf(0.3, length * 0.28), 0.22, 0.34)
	tower.mesh = tower_mesh
	tower.material_override = deck_mat
	tower.position = Vector3(-length * 0.08, 0.37, 0)
	root.add_child(tower)

	for i in maxi(0, length - 1):
		var turret := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.11
		cyl.bottom_radius = 0.13
		cyl.height = 0.1
		turret.mesh = cyl
		turret.material_override = deck_mat
		turret.position = Vector3(-hull_len * 0.5 + 0.25 + i * (hull_len / maxf(1.0, length - 1.0)), 0.31, 0)
		root.add_child(turret)
	return root
