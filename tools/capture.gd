extends SceneTree
## Narzędzie do zrzutów ekranu (wymaga ekranu, np. xvfb-run). Uruchomienie:
##   godot --script res://tools/capture.gd -- <katalog_wyjściowy>

var out_dir := "user://shots"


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


var _t0 := 0.0
var _clock := 0.0


## Zegar gry (suma delt klatek), bo pod xvfb klatki są wolniejsze niż czas rzeczywisty.
func _process(delta: float) -> bool:
	_clock += delta
	return false


## Zrzut w zadanej chwili (sekundy) od ostatniego strzału.
func _at(seconds: float, name: String) -> void:
	while _clock - _t0 < seconds:
		await process_frame
	await _shot(name, 1)


func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await _shot("01_menu", 40)
	game._new_game()
	game._cursor = Vector2i(2, 3)
	game._refresh_cursor()
	await _shot("02_rozstawienie")
	game._randomize_fleet()
	game._start_battle()
	game._cursor = Vector2i(5, 5)
	game._refresh_cursor()
	await _shot("03_bitwa_diorama")
	game._set_view(CameraRig.View.MAP)
	await _shot("04_bitwa_mapa", 50)
	game._set_view(CameraRig.View.DIORAMA)
	await _shot("x", 40)
	# Strzał w pole ze statkiem, żeby pokazać trafienie.
	var ship: Ship = game.session.enemy_board.ships[0]
	game._cursor = ship.cells()[0]
	_t0 = _clock
	game._fire_at_cursor()
	await _at(0.5, "05_sekwencja_namierzanie")
	await _at(1.4, "06_sekwencja_najazd")
	await _at(2.6, "06a_sekwencja_lot")
	await _at(3.05, "06b_sekwencja_trafienie")
	await _at(3.9, "06c_sekwencja_ogien")
	while game.state == game.State.ANIMATING:
		await process_frame
	await _shot("07_po_trafieniu", 30)
	# Dobij statek, żeby zobaczyć zatopienie.
	for cell in ship.cells().slice(1):
		if game.state != game.State.PLAYER_TURN:
			break
		game._cursor = cell
		game._fire_at_cursor()
		while game.state == game.State.ANIMATING:
			await process_frame
	await _shot("07a_baner_zatopienia", 12)
	# Wrak: plama ropy, szczątki i dym w miejscu zatonięcia (zbliżenie z osobnej kamery).
	var cells := ship.cells()
	var center: Vector3 = game.enemy_grid.to_global((game.enemy_grid.cell_local(cells[0]) + game.enemy_grid.cell_local(cells[-1])) * 0.5)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position = center + Vector3(-2.2, 1.5, 3.0)
	cam.look_at(center)
	cam.fov = 50
	cam.make_current()
	_t0 = _clock
	await _at(5.0, "07b_wrak")
	game.rig.strategic.make_current()
	cam.queue_free()
	# Pudło: znajdź puste pole.
	for x in 10:
		var c := Vector2i(x, 9)
		if game.session.enemy_board.ship_at(c) == null and game.session.enemy_board.cell_state(c) == BoardModel.CellState.UNKNOWN:
			game._cursor = c
			_t0 = _clock
			game._fire_at_cursor()
			await _at(3.1, "08b_pudlo_plusk")
			break
	game.director.skip_all()
	while game.state == game.State.ANIMATING:
		await process_frame
	await _shot("09_po_turze_wroga", 30)
	game._set_view(CameraRig.View.MAP)
	await _shot("10_mapa_po_turze", 50)
	# Menu w trakcie bitwy (gra wstrzymana) i ekran ustawień.
	game._open_menu()
	await _shot("11_menu_w_bitwie", 20)
	game.hud.show_settings(true)
	await _shot("12_ustawienia", 20)
	game._resume()
	await _shot("13_powrot_do_bitwy", 20)
	print("stan po powrocie: ", game.state, " pauza: ", paused)
	# Ślady trafień na własnym okręcie i zachód słońca (decyzja 008).
	var own: Ship = game.session.player_board.ships[0]
	for c in own.cells().slice(0, 2):
		game.player_grid.add_damage(c)
		game.player_grid.add_fire(c)
	var oc := own.cells()
	var own_center: Vector3 = game.player_grid.to_global((game.player_grid.cell_local(oc[0]) + game.player_grid.cell_local(oc[-1])) * 0.5)
	var cam2 := Camera3D.new()
	root.add_child(cam2)
	var hit_pos: Vector3 = game.player_grid.to_global(game.player_grid.cell_local(oc[0]))
	cam2.position = hit_pos + Vector3(1.2, 1.0, 1.8)
	cam2.look_at(hit_pos + Vector3(0, 0.1, 0))
	cam2.fov = 45
	cam2.make_current()
	await _shot("14_uszkodzony_okret", 40)
	game.apply_time_of_day(1)
	await _shot("15_zachod_okret", 40)
	cam2.position = own_center + Vector3(-1.0, 0.9, 5.5)
	cam2.look_at(own_center + Vector3(0, 0.6, -6.0))
	await _shot("16_zachod_horyzont", 30)
	game.rig.strategic.make_current()
	await _shot("17_zachod_mapa", 30)
	quit()
