extends SceneTree
## Podgląd modeli okrętów: xvfb-run godot --script res://tools/ship_preview.gd -- <plik.png>

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://ships.png"
	if OS.get_cmdline_user_args().size() > 0:
		out = OS.get_cmdline_user_args()[0]
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#30404c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8899aa")
	env.ambient_light_energy = 0.5
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -50, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var mode := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	if mode != "":
		# Prawdziwe morze i niebo z gry, żeby ocenić okręty w docelowym otoczeniu.
		var sky_mat := ShaderMaterial.new()
		sky_mat.shader = preload("res://assets/shaders/sky.gdshader")
		var sky := Sky.new()
		sky.sky_material = sky_mat
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = 0.8
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
		env.ssao_enabled = true
		world.add_child(Ocean.new())
	else:
		var water := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(12, 8)
		water.mesh = pm
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color("#1d3a4a")
		wm.roughness = 0.2
		water.material_override = wm
		world.add_child(water)
	for i in 4:
		var length := 4 - i
		var ship := ShipMeshFactory.build(length)
		ship.position = Vector3(-2.0 + (4 - length) * 0.3, 0, -1.8 + i * 1.2)
		world.add_child(ship)
	var cam := Camera3D.new()
	world.add_child(cam)
	match mode:
		"close":
			cam.position = Vector3(0.6, 0.9, -0.2)
			cam.look_at(Vector3(-1.6, 0.1, -1.8))
		"side":
			cam.position = Vector3(1.4, 0.35, 2.6)
			cam.look_at(Vector3(-0.6, 0.15, 0.2))
		"sub":
			cam.position = Vector3(0.3, 0.45, 2.3)
			cam.look_at(Vector3(-1.1, 0.05, 1.8))
		_:
			cam.position = Vector3(3.2, 3.0, 4.0)
			cam.look_at(Vector3(-0.8, 0, 0))
	cam.fov = 40
	cam.make_current()
	for f in 10:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()
