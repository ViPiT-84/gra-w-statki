class_name AttackEffects
extends RefCounted
## Efekty proceduralne na cząsteczkach GPU: plusk, wybuch, ogień, dym, bąble.
## Wydanie 3.4 (decyzja 023): kula ognia z błyskiem, fala uderzeniowa i pierścień piany
## na wodzie, korona rozbryzgu, iskry i dym poruszane turbulencją, smuga za pociskiem.


## Wspólne zasoby cząsteczek (wydanie 2.0.1): każdy wybuch, plusk i ogień tworzył od nowa
## materiał, siatkę i teksturę gradientu (5–7 ms na efekt, a trafienie z zatopieniem to
## kilka efektów naraz), co dawało przycięcia przy salwie. Teraz zasoby powstają raz na rodzaj.
static var _shared: Dictionary = {}


static func _particles(amount: int, lifetime: float, one_shot: bool, color_ramp: Gradient, size: float, additive := false, puff := false, variant: Variant = null) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = one_shot
	p.explosiveness = 0.9 if one_shot else 0.0
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if one_shot:
		p.emitting = true
		p.finished.connect(p.queue_free)
	# Wariant odróżnia efekty o tych samych barwach, ale innym kształcie emisji (np. wrak wzdłuż X i Z).
	var key := [color_ramp.colors, size, additive, puff, amount, lifetime, one_shot, variant]
	if _shared.has(key):
		p.draw_pass_1 = _shared[key][0]
		p.process_material = _shared[key][1]
		return p
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _puff() if puff else _soft_dot()
	mat.disable_receive_shadows = true
	quad.material = mat
	p.draw_pass_1 = quad
	var pm := ParticleProcessMaterial.new()
	var ramp := GradientTexture1D.new()
	ramp.gradient = color_ramp
	pm.color_ramp = ramp
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	p.process_material = pm
	_shared[key] = [quad, pm]
	return p


static var _dot_cache: Texture2D
static var _puff_cache: Texture2D

## Przygotowanie wszystkich efektów przy starcie gry, żeby pierwszy wybuch w bitwie
## nie płacił za budowę materiałów i tekstur (wydanie 2.0.1).
static func prewarm() -> void:
	_puff()
	var made: Array[Node] = [explosion(Vector3.ZERO), explosion(Vector3.ZERO, true), splash(Vector3.ZERO), burning(Vector3.ZERO), shell_trail()]
	for length in range(1, 5):
		made.append(bubbles(Vector3.ZERO, length))
		made.append(wreck_site(Vector3.ZERO, length, true, 0.0))
		made.append(wreck_site(Vector3.ZERO, length, false, 0.0))
	for n in made:
		n.free()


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


## Kłąb dymu/pary: miękki brzeg poszarpany szumem, żeby cząstki nie wyglądały jak kulki.
static func _puff() -> Texture2D:
	if _puff_cache:
		return _puff_cache
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.09
	noise.fractal_octaves = 4
	var size := 96
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var d := Vector2(x - size / 2.0, y - size / 2.0).length() / (size / 2.0)
			var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var a := clampf((1.0 - d) * 1.6 - (1.0 - n) * 0.9, 0.0, 1.0)
			var shade := 0.75 + n * 0.25
			img.set_pixel(x, y, Color(shade, shade, shade, a * a))
	_puff_cache = ImageTexture.create_from_image(img)
	return _puff_cache


static var _ring_cache: Texture2D
static var _ring_mesh: QuadMesh


## Pierścień (fala uderzeniowa, piana po pluśnięciu): jasny brzeg, przezroczysty środek.
static func _ring() -> Texture2D:
	if _ring_cache:
		return _ring_cache
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.62, 0.8, 0.9, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 128
	tex.height = 128
	_ring_cache = tex
	return tex


## Płaski pierścień na wodzie, który rośnie i gaśnie. Siatka i materiał są wspólne
## (na kolor), a gaśnięcie idzie przez przezroczystość instancji: bez nowych zasobów na efekt.
static var _ring_mats: Dictionary = {}


static func water_ring(color: Color, from_size: float, to_size: float, seconds: float, additive := false) -> MeshInstance3D:
	if _ring_mesh == null:
		_ring_mesh = QuadMesh.new()
		_ring_mesh.size = Vector2.ONE
		_ring_mesh.orientation = PlaneMesh.FACE_Y
	var key := [color, additive]
	var mat: StandardMaterial3D = _ring_mats.get(key)
	if mat == null:
		mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if additive:
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_texture = _ring()
		mat.albedo_color = color
		mat.disable_receive_shadows = true
		_ring_mats[key] = mat
	var ring := MeshInstance3D.new()
	ring.mesh = _ring_mesh
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale = Vector3.ONE * from_size
	# Renderer Compatibility (przeglądarka) ignoruje `transparency` węzła: pierścień zostawał
	# nieprzezroczysty aż do usunięcia (4.1.2). Tam wygaszamy kolor własnej kopii materiału
	# (ten sam shader, więc bez nowej kompilacji).
	var fade_mat: StandardMaterial3D = null
	if Platform.compatibility_renderer():
		fade_mat = mat.duplicate()
		ring.material_override = fade_mat
	ring.ready.connect(func():
		var tw := ring.create_tween().set_parallel(true)
		tw.tween_property(ring, "scale", Vector3.ONE * to_size, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if fade_mat:
			tw.tween_property(fade_mat, "albedo_color:a", 0.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		else:
			tw.tween_property(ring, "transparency", 1.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN))
	return ring


## Turbulencja: dym i iskry wiją się zamiast lecieć prosto.
static func _swirl(pm: ParticleProcessMaterial, strength: float, scale := 2.5) -> void:
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = strength
	pm.turbulence_noise_scale = scale
	pm.turbulence_noise_speed_random = 0.4
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.18


## Smuga za pociskiem: rozżarzone iskry i jasny dym zostające w powietrzu.
static func shell_trail() -> GPUParticles3D:
	var trail := _particles(60, 0.9, false, _ramp([Color(1.0, 0.8, 0.5, 0.7), Color(0.85, 0.82, 0.78, 0.45), Color(0.7, 0.7, 0.72, 0.0)]), 0.16, false, true, "trail")
	var pm: ParticleProcessMaterial = trail.process_material
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.15
	pm.gravity = Vector3(0.1, 0.15, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	trail.emitting = true
	return trail


static func _ramp(colors: Array) -> Gradient:
	var offsets := PackedFloat32Array()
	for i in colors.size():
		offsets.append(float(i) / maxf(1.0, colors.size() - 1.0))
	var g := Gradient.new()
	g.offsets = offsets
	g.colors = PackedColorArray(colors)
	return g


## Pudło: wysoka kolumna wody, rozbryzg i opadająca mgiełka.
static func splash(at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = at
	var white := Color(0.93, 0.96, 0.98, 0.95)
	var column := _particles(70, 1.4, true, _ramp([white, Color(0.85, 0.9, 0.93, 0.8), Color(0.8, 0.86, 0.9, 0.0)]), 0.28, false, true)
	var pm: ParticleProcessMaterial = column.process_material
	pm.direction = Vector3.UP
	pm.spread = 6.0
	pm.initial_velocity_min = 4.0
	pm.initial_velocity_max = 7.5
	pm.gravity = Vector3(0, -9.8, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.1
	pm.scale_min = 0.7
	pm.scale_max = 1.6
	root.add_child(column)
	var spray := _particles(80, 1.1, true, _ramp([white, Color(0.9, 0.94, 0.96, 0.0)]), 0.07)
	var sp: ParticleProcessMaterial = spray.process_material
	sp.direction = Vector3.UP
	sp.spread = 40.0
	sp.initial_velocity_min = 2.0
	sp.initial_velocity_max = 5.0
	sp.gravity = Vector3(0, -9.8, 0)
	root.add_child(spray)
	var mist := _particles(24, 2.4, true, _ramp([Color(0.9, 0.93, 0.95, 0.0), Color(0.88, 0.92, 0.94, 0.45), Color(0.85, 0.9, 0.92, 0.0)]), 0.9, false, true)
	var mm: ParticleProcessMaterial = mist.process_material
	mm.direction = Vector3.UP
	mm.spread = 60.0
	mm.initial_velocity_min = 0.3
	mm.initial_velocity_max = 1.0
	mm.gravity = Vector3(0.2, 0.05, 0)
	mm.damping_min = 0.5
	mm.damping_max = 1.0
	mm.scale_min = 0.8
	mm.scale_max = 1.8
	mm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mm.emission_sphere_radius = 0.3
	mist.explosiveness = 0.5
	mist.position.y = 0.3
	root.add_child(mist)
	# Korona: pierścień kropel wyrzucony skośnie na boki (3.4).
	var crown := _particles(48, 0.9, true, _ramp([white, Color(0.88, 0.92, 0.95, 0.0)]), 0.09, false, false, "crown")
	var cm: ParticleProcessMaterial = crown.process_material
	cm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	cm.emission_ring_axis = Vector3.UP
	cm.emission_ring_radius = 0.25
	cm.emission_ring_inner_radius = 0.2
	cm.emission_ring_height = 0.02
	cm.direction = Vector3.UP
	cm.spread = 25.0
	cm.initial_velocity_min = 1.6
	cm.initial_velocity_max = 2.8
	cm.radial_velocity_min = 0.8
	cm.radial_velocity_max = 1.4
	cm.gravity = Vector3(0, -9.8, 0)
	root.add_child(crown)
	# Piana rozchodząca się po wodzie: krótki błysk, który od razu gaśnie (4.1.3, uwaga kierownika:
	# przy 2,2 s jasna „aura” zostawała wokół pola jeszcze po plusku).
	var foam := water_ring(Color(0.95, 0.97, 1.0, 0.85), 0.3, 2.0, 0.7)
	foam.position.y = 0.03
	root.add_child(foam)
	_auto_free(root, 2.6)
	return root


## Trafienie: błysk, kula ognia, odłamki i słup ciemnego dymu.
static func explosion(at: Vector3, big := false) -> Node3D:
	var root := Node3D.new()
	root.position = at
	var k := 1.5 if big else 1.0
	var fire := _particles(int(60 * k), 0.8, true, _ramp([Color(1, 0.92, 0.7, 1), Color(1.0, 0.55, 0.15, 0.95), Color(0.55, 0.2, 0.05, 0.6), Color(0.1, 0.08, 0.07, 0)]), 0.45 * k, true, true)
	var pm: ParticleProcessMaterial = fire.process_material
	pm.direction = Vector3.UP
	pm.spread = 70.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 3.0 * k
	pm.gravity = Vector3(0, 0.5, 0)
	pm.damping_min = 3.0
	pm.damping_max = 5.0
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	root.add_child(fire)

	var smoke := _particles(int(40 * k), 3.0, true, _ramp([Color(0.2, 0.17, 0.15, 0.0), Color(0.16, 0.15, 0.14, 0.85), Color(0.3, 0.3, 0.31, 0.5), Color(0.4, 0.4, 0.42, 0)]), 0.7 * k, false, true)
	var sm: ParticleProcessMaterial = smoke.process_material
	sm.direction = Vector3.UP
	sm.spread = 25.0
	sm.initial_velocity_min = 0.8
	sm.initial_velocity_max = 2.2 * k
	sm.gravity = Vector3(0.35, 0.4, 0)
	sm.damping_min = 0.8
	sm.damping_max = 1.4
	sm.scale_min = 0.8
	sm.scale_max = 2.4
	smoke.explosiveness = 0.6
	_swirl(sm, 1.2)
	root.add_child(smoke)
	# Błysk: krótka, bardzo jasna kula w środku wybuchu (z poświatą).
	var core := _particles(1, 0.18, true, _ramp([Color(1.0, 0.95, 0.85, 1.0), Color(1.0, 0.7, 0.35, 0.0)]), 1.6 * k, true, false, "core")
	var cm: ParticleProcessMaterial = core.process_material
	cm.gravity = Vector3.ZERO
	cm.initial_velocity_min = 0.0
	cm.initial_velocity_max = 0.0
	cm.scale_min = 1.0
	cm.scale_max = 1.0
	root.add_child(core)
	# Fala uderzeniowa: jasny pierścień przebiegający po wodzie.
	var wave := water_ring(Color(1.0, 0.85, 0.6, 0.7), 0.4, 3.6 * k, 0.6, true)
	wave.position.y = -0.2
	root.add_child(wave)
	# Iskry unoszone gorącym powietrzem.
	var embers := _particles(int(26 * k), 2.2, true, _ramp([Color(1, 0.8, 0.4, 1), Color(1, 0.45, 0.1, 0.8), Color(0.6, 0.15, 0.05, 0)]), 0.04, true, false, "embers")
	var em: ParticleProcessMaterial = embers.process_material
	em.direction = Vector3.UP
	em.spread = 50.0
	em.initial_velocity_min = 1.2
	em.initial_velocity_max = 3.2 * k
	em.gravity = Vector3(0.2, 0.9, 0)
	em.damping_min = 1.0
	em.damping_max = 2.0
	_swirl(em, 2.4, 1.5)
	embers.explosiveness = 0.7
	root.add_child(embers)

	var debris := _particles(int(30 * k), 1.2, true, _ramp([Color(1, 0.85, 0.5, 1), Color(1, 0.4, 0.1, 0.8), Color(0.2, 0.1, 0.05, 0)]), 0.05, true)
	var dm: ParticleProcessMaterial = debris.process_material
	dm.direction = Vector3.UP
	dm.spread = 60.0
	dm.initial_velocity_min = 3.0
	dm.initial_velocity_max = 6.0 * k
	dm.gravity = Vector3(0, -9.8, 0)
	root.add_child(debris)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.light_energy = 9.0 if big else 6.0
	light.omni_range = 6.0
	light.position.y = 0.6
	root.add_child(light)
	light.ready.connect(func():
		light.create_tween().tween_property(light, "light_energy", 0.0, 0.7))
	_auto_free(root, 3.4)
	return root


## Trwały ogień na trafionym polu.
static func burning(at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = at
	var fire := _particles(28, 0.8, false, _ramp([Color(1, 0.85, 0.5, 0.9), Color(1.0, 0.45, 0.1, 0.8), Color(0.4, 0.12, 0.03, 0)]), 0.22, true, true)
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
	var smoke := _particles(26, 3.2, false, _ramp([Color(0.18, 0.17, 0.16, 0.0), Color(0.15, 0.14, 0.14, 0.7), Color(0.35, 0.35, 0.37, 0.0)]), 0.55, false, true)
	var sm: ParticleProcessMaterial = smoke.process_material
	sm.direction = Vector3.UP
	sm.spread = 18.0
	sm.initial_velocity_min = 0.4
	sm.initial_velocity_max = 0.8
	sm.gravity = Vector3(0.25, 0.3, 0)
	sm.scale_min = 0.8
	sm.scale_max = 2.2
	_swirl(sm, 0.9)
	smoke.position.y = 0.25
	smoke.emitting = true
	root.add_child(smoke)
	var glow := FireLight.new()
	glow.position.y = 0.15
	root.add_child(glow)
	return root


## Zatopienie: bąble i piana w miejscu, gdzie statek idzie na dno.
static func bubbles(at: Vector3, length: int) -> Node3D:
	var root := Node3D.new()
	root.position = at
	var p := _particles(40 * length, 1.6, true, _ramp([Color(0.95, 0.97, 0.98, 0.9), Color(0.85, 0.9, 0.92, 0.6), Color(0.8, 0.86, 0.9, 0)]), 0.14, false, true)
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


const OIL_SHADER := preload("res://assets/shaders/wreck_oil.gdshader")
static var _oil_mat: ShaderMaterial


## Wspólny materiał plam ropy; Ocean aktualizuje w nim czas fal.
static func oil_material() -> ShaderMaterial:
	if _oil_mat == null:
		_oil_mat = ShaderMaterial.new()
		_oil_mat.shader = OIL_SHADER
	return _oil_mat


## Miejsce zatonięcia (decyzja 007): plama ropy ze szczątkami, która rozlewa się
## przez kilka sekund, i kłęby ciemnego dymu, które z czasem rzedną do cienkiej smugi.
## `along_x` mówi, czy okręt leżał wzdłuż osi X planszy.
static func wreck_site(at: Vector3, length: int, along_x: bool, seed: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Wrak"
	root.position = at
	var oil := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(length * 1.05 + 0.5, 1.1) if along_x else Vector2(1.1, length * 1.05 + 0.5)
	plane.subdivide_width = 12
	plane.subdivide_depth = 12
	oil.mesh = plane
	oil.material_override = oil_material()
	oil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	oil.set_instance_shader_parameter("seed", seed)
	oil.set_instance_shader_parameter("spread", 0.0)
	root.add_child(oil)
	var ext := Vector3(length * 0.4, 0.05, 0.15) if along_x else Vector3(0.15, 0.05, length * 0.4)
	# Gęsty dym zaraz po zatonięciu.
	var heavy := _particles(14 * length, 3.5, false, _ramp([Color(0.08, 0.075, 0.07, 0.0), Color(0.1, 0.095, 0.09, 0.75), Color(0.3, 0.3, 0.32, 0.0)]), 0.7, false, true, along_x)
	_smoke_setup(heavy, ext, 0.5, 1.0)
	root.add_child(heavy)
	# Cienka smuga, która zostaje do końca bitwy.
	var wisp := _particles(4 * length, 5.0, false, _ramp([Color(0.2, 0.2, 0.2, 0.0), Color(0.25, 0.25, 0.26, 0.45), Color(0.5, 0.5, 0.52, 0.0)]), 0.5, false, true, along_x)
	_smoke_setup(wisp, ext * 0.6, 0.25, 0.5)
	root.add_child(wisp)
	root.ready.connect(func():
		var tw := root.create_tween()
		tw.tween_method(func(v: float): oil.set_instance_shader_parameter("spread", v), 0.0, 1.0, 4.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		# Tween związany z węzłem dymu: znika razem z nim (np. przy nowej bitwie).
		heavy.create_tween().tween_property(heavy, "emitting", false, 0.0).set_delay(9.0))
	return root


static func _smoke_setup(p: GPUParticles3D, ext: Vector3, v_min: float, v_max: float) -> void:
	var pm: ParticleProcessMaterial = p.process_material
	pm.direction = Vector3.UP
	pm.spread = 14.0
	pm.initial_velocity_min = v_min
	pm.initial_velocity_max = v_max
	pm.gravity = Vector3(0.1, 0.25, 0.03)
	pm.scale_min = 1.0
	pm.scale_max = 3.2
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = ext
	p.position.y = 0.1
	p.emitting = true


static func _auto_free(node: Node, seconds: float) -> void:
	node.ready.connect(func():
		node.create_tween().tween_callback(node.queue_free).set_delay(seconds))
