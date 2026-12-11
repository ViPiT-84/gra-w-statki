extends SceneTree
## Zrzuty pogody i klimatu bitwy (decyzja 014): cisza, wiatr, deszcz, sztorm z piorunem
## i czerwona końcówka bitwy, w izometrii i na mapie. Uruchomienie:
##   xvfb-run -a godot --resolution 1600x900 --script res://tools/capture_weather.gd -- <katalog>

var out_dir := "user://shots_weather"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _shot(name: String, frames := 20) -> void:
	for i in frames:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("zapisano ", name)


func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.settings.weather_on = true
	game.weather_fx.enabled = true
	game._new_game()
	game._randomize_fleet()
	game._start_battle()
	game._set_view(CameraRig.View.DIORAMA)
	var fx: WeatherFx = game.weather_fx
	var kinds := {"40_cisza": Weather.Kind.CALM, "41_wiatr": Weather.Kind.BREEZE, "42_deszcz": Weather.Kind.RAIN, "43_sztorm": Weather.Kind.STORM}
	for shot in kinds:
		game.weather.kind = kinds[shot]
		game._update_mood(false)
		fx.snap()
		await _shot(shot, 40)
	fx.strike()
	await _shot("44_piorun", 2)
	# Końcówka bitwy: dużo wraków, mało okrętów. Czerwone niebo i groźna muzyka.
	game._own_sunk = 7
	for i in 6:
		game._enemy_sunk.append(1)
	game.weather.kind = Weather.Kind.STORM
	game._update_mood(false)
	fx.snap()
	await _shot("45_czerwony_klimat", 40)
	game._set_view(CameraRig.View.MAP)
	await _shot("46_czerwony_mapa", 40)
	print("muzyka: ", game.music.mood)
	# Ustawienia z przełącznikami muzyki i pogody.
	game._open_menu()
	game.hud.show_settings(true)
	await _shot("47_ustawienia", 20)
	game.queue_free()
	await process_frame
	quit()
