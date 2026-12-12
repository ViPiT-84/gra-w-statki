extends SceneTree
## Pomiar czasu klatki (wydanie 2.1): menu, rozstawienie i bitwa w sztormie, po 240 klatek.
## Liczy średni i najgorszy czas klatki oraz czas skryptów. Uruchomienie z ekranem:
##   xvfb-run -a godot --resolution 1600x900 --script res://tools/perf_frames.gd

func _init() -> void:
	_run.call_deferred()


func _measure(label: String, frames := 240) -> void:
	for i in 30:
		await process_frame
	var worst := 0.0
	var script_ms := 0.0
	var t0 := Time.get_ticks_usec()
	var last := t0
	for i in frames:
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
		script_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var avg := (Time.get_ticks_usec() - t0) / 1000.0 / frames
	print("%-22s klatka śr. %6.2f ms  najgorsza %6.2f ms  skrypty %5.2f ms  obiekty %d  wywołania rysowania %d" % [label, avg, worst, script_ms / frames, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])


func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.settings.weather_on = true
	game.weather_fx.enabled = true
	await _measure("menu")
	game._new_game()
	await _measure("rozstawienie")
	game._randomize_fleet()
	game._start_battle()
	game.weather.kind = Weather.Kind.STORM
	game._update_mood(false)
	game.weather_fx.snap()
	game._set_view(CameraRig.View.DIORAMA)
	await _measure("bitwa sztorm izometria")
	game._set_view(CameraRig.View.MAP)
	await _measure("bitwa sztorm mapa")
	quit()
