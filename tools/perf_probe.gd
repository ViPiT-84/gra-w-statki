extends SceneTree
## Pomiar przycięć (wydanie 2.0.1, issues #34 i #35): rozstawienie floty klik po kliku
## i seria efektów salwy w działającej grze. Uruchomienie:
##   godot --headless --script res://tools/perf_probe.gd
## Progi: kliknięcie poniżej 8 ms (pół klatki przy 60 FPS), 30 efektów poniżej 16 ms.
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	var t0 := Time.get_ticks_usec()
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	print("start gry: %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	game._new_game()
	await process_frame
	var worst := 0.0
	var total := 0.0
	var placed := 0
	for y in range(0, 10, 2):
		for x in range(0, 10, 5):
			if game._remaining_fleet().is_empty():
				break
			game._cursor = Vector2i(x, y)
			game._horizontal = true
			var t := Time.get_ticks_usec()
			game._place_at_cursor()
			var ms := (Time.get_ticks_usec() - t) / 1000.0
			worst = maxf(worst, ms)
			total += ms
			placed += 1
			await process_frame
	print("rozstawienie: %d okrętów, najgorsze kliknięcie %.2f ms, suma %.1f ms" % [placed, worst, total])
	var t := Time.get_ticks_usec()
	for i in 10:
		var n := AttackEffects.explosion(Vector3.ZERO, i % 2 == 0)
		n.free()
		AttackEffects.splash(Vector3.ZERO).free()
		AttackEffects.burning(Vector3.ZERO).free()
	var fx_ms := (Time.get_ticks_usec() - t) / 1000.0
	print("30 efektów: %.2f ms" % fx_ms)
	var ok := worst < 8.0 and fx_ms < 16.0
	print("WYDAJNOŚĆ: " + ("OK" if ok else "ZA WOLNO"))
	quit(0 if ok else 1)
