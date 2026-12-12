extends SceneTree
## Podgląd malowań floty (wydanie 1.6): pancernik w każdym malowaniu, rząd obok rzędu.
##   xvfb-run -a godot --resolution 1600x900 --script res://tools/skin_preview.gd -- <plik.png>

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://malowania.png"
	if OS.get_cmdline_user_args().size() > 0:
		out = OS.get_cmdline_user_args()[0]
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#1d3442")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9aaabb")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -40, 0)
	sun.light_energy = 1.3
	world.add_child(sun)
	var i := 0
	for skin in Skins.CATALOG:
		var ship := ShipMeshFactory.build(4, Color.WHITE, false, Skins.livery(skin["id"]))
		ship.position = Vector3((i % 2) * 4.6 - 2.3, 0, (i / 2) * 2.0 - 2.0)
		world.add_child(ship)
		var label := Label3D.new()
		label.text = str(skin["name"])
		label.font_size = 40
		label.pixel_size = 0.005
		label.position = ship.position + Vector3(0, 0.75, -0.2)
		world.add_child(label)
		i += 1
	var cam := Camera3D.new()
	cam.fov = 38
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 4.2, 7.4), Vector3(0, 0, 0))
	for f in 20:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out)
	print("zapisano ", out)
	quit()
