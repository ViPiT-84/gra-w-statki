class_name AttackEffects
extends RefCounted
## Efekty proceduralne na cząsteczkach GPU: plusk, wybuch, ogień, dym, bąble.


static func _particles(amount: int, lifetime: float, one_shot: bool, color_ramp: Gradient, size: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = one_shot
	p.explosiveness = 0.9 if one_shot else 0.0
	p.local_coords = false
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _soft_dot()
	quad.material = mat
	p.draw_pass_1 = quad
	var pm := ParticleProcessMaterial.new()
	var ramp := GradientTexture1D.new()
	ramp.gradient = color_ramp
	pm.color_ramp = ramp
	p.process_material = pm
	if one_shot:
		p.emitting = true
		p.finished.connect(p.queue_free)
	return p


static var _dot_cache: Texture2D

static func _soft_dot() -> Texture2D:
	if _dot_cache:
		return _dot_cache
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 64
	tex.height = 64
	_dot_cache = tex
	return tex


static func _ramp(colors: Array) -> Gradient:
	var offsets := PackedFloat32Array()
	for i in colors.size():
		offsets.append(float(i) / maxf(1.0, colors.size() - 1.0))
	var g := Gradient.new()
	g.offsets = offsets
	g.colors = PackedColorArray(colors)
	return g


## Pudło: kolumna wody i rozchodzący się pierścień.
static func splash(at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = at
	var p := _particles(90, 1.3, true, _ramp([Color(0.85, 0.95, 1.0, 0.95), Palette.MISS, Color(Palette.MISS, 0.0)]), 0.16)
	var pm: ParticleProcessMaterial = p.process_material
	pm.direction = Vector3.UP
	pm.spread = 14.0
	pm.initial_velocity_min = 3.5
	pm.initial_velocity_max = 6.5
	pm.gravity = Vector3(0, -11, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.12
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	root.add_child(p)
	root.add_child(_shockwave_ring(Palette.MISS))
	_auto_free(root, 1.6)
	return root


## Trafienie: błysk, kula ognia i odłamki.
static func explosion(at: Vector3, big := false) -> Node3D:
	var root := Node3D.new()
	root.position = at
	var fire := _particles(120 if big else 70, 0.9, true, _ramp([Color(1, 0.95, 0.7, 1), Palette.HIT, Palette.SUNK, Color(0.15, 0.12, 0.1, 0)]), 0.35 if big else 0.26)
	var pm: ParticleProcessMaterial = fire.process_material
	pm.direction = Vector3.UP
	pm.spread = 75.0
	pm.initial_velocity_min = 1.5
	pm.initial_velocity_max = 4.5 if big else 3.0
	pm.gravity = Vector3(0, -2, 0)
	pm.damping_min = 2.0
	pm.damping_max = 4.0
	pm.scale_min = 0.7
	pm.scale_max = 1.8
	root.add_child(fire)

	var light := OmniLight3D.new()
	light.light_color = Palette.HIT
	light.light_energy = 9.0 if big else 6.0
	light.omni_range = 6.0
	light.position.y = 0.6
	root.add_child(light)
	light.ready.connect(func():
		light.create_tween().tween_property(light, "light_energy", 0.0, 0.7))
	root.add_child(_shockwave_ring(Palette.HIT))
	_auto_free(root, 1.4)
	return root


## Trwały ogień na trafionym polu.
static func burning(at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = at
	var fire := _particles(28, 0.8, false, _ramp([Color(1, 0.9, 0.5, 0.9), Palette.HIT, Color(Palette.SUNK, 0)]), 0.18)
	var pm: ParticleProcessMaterial = fire.process_material
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 1.1
	pm.gravity = Vector3(0, 0.6, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.1
	fire.emitting = true
	root.add_child(fire)
	var smoke := _particles(18, 2.2, false, _ramp([Color(0.25, 0.25, 0.27, 0.0), Color(0.22, 0.22, 0.24, 0.55), Color(0.1, 0.1, 0.12, 0)]), 0.4)
	var sm: ParticleProcessMaterial = smoke.process_material
	sm.direction = Vector3.UP
	sm.spread = 18.0
	sm.initial_velocity_min = 0.4
	sm.initial_velocity_max = 0.8
	sm.gravity = Vector3(0.25, 0.3, 0)
	sm.scale_min = 0.8
	sm.scale_max = 2.2
	smoke.position.y = 0.25
	smoke.emitting = true
	root.add_child(smoke)
	return root


## Zatopienie: bąble i piana w miejscu, gdzie statek idzie na dno.
static func bubbles(at: Vector3, length: int) -> Node3D:
	var root := Node3D.new()
	root.position = at
	var p := _particles(40 * length, 1.6, true, _ramp([Color(0.9, 1, 1, 0.9), Palette.MISS, Color(Palette.MISS, 0)]), 0.12)
	var pm: ParticleProcessMaterial = p.process_material
	pm.direction = Vector3.UP
	pm.spread = 30.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 2.0
	pm.gravity = Vector3(0, -1.5, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(length * 0.45, 0.05, 0.3)
	p.explosiveness = 0.3
	root.add_child(p)
	_auto_free(root, 2.2)
	return root


static func _shockwave_ring(color: Color) -> Node3D:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.45
	torus.outer_radius = 0.5
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.0
	ring.material_override = mat
	ring.scale = Vector3(0.3, 0.2, 0.3)
	ring.position.y = 0.04
	ring.ready.connect(func():
		var tw := ring.create_tween().set_parallel()
		tw.tween_property(ring, "scale", Vector3(2.4, 0.2, 2.4), 0.8).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.8))
	return ring


static func _auto_free(node: Node, seconds: float) -> void:
	node.ready.connect(func():
		node.get_tree().create_timer(seconds).timeout.connect(node.queue_free))
