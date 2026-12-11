extends SceneTree
## Zrzuty ekranu nowych ekranów Rejsu (decyzja 010): menu, Stocznia, pasek broni,
## podgląd salwy i torpedy, pękniecie pancerza, ekran końca z nagrodami. Uruchomienie:
##   xvfb-run -a godot --resolution 1600x900 --script res://tools/capture_rejs.gd -- <katalog>

var out_dir := "user://shots_rejs"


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
	await _shot("20_menu", 30)
	var profile: PlayerProfile = game.profile
	profile.coins = 1500
	profile.medals = 3
	profile.last_win_day = ""  # zrzut końca partii pokazuje premię za pierwszą wygraną dnia
	profile.add_stat("wins", 4)
	profile.add_stat("games", 6)
	game.hud.refresh_wallet(profile)
	game.rejs = true
	game.hud.set_rejs_mode(true)
	await _shot("21_menu_rejs", 10)
	game.hud.shipyard.open(profile)
	await _shot("22_stocznia", 15)
	profile.buy_armor(2)
	profile.buy_armor(3)
	profile.buy_weapon_unlock(Weapons.SALVO)
	profile.buy_weapon_unlock(Weapons.TORPEDO)
	profile.buy_weapon_charge(Weapons.SALVO)
	game.hud.shipyard.open(profile)
	await _shot("23_stocznia_po_zakupach", 15)
	for scroll in game.hud.shipyard.find_children("*", "ScrollContainer", true, false):
		(scroll as ScrollContainer).scroll_vertical = 5000
	await _shot("24_stocznia_osiagniecia", 15)
	game.hud.shipyard.close()
	game._new_game()
	game._randomize_fleet()
	game._start_battle()
	game._set_view(CameraRig.View.MAP)
	game._cursor = Vector2i(5, 5)
	game._select_weapon(Weapons.SALVO)
	await _shot("25_salwa_podglad", 40)
	game._select_weapon(Weapons.TORPEDO)
	await _shot("26_torpeda_podglad", 20)
	game._torpedo_horizontal = false
	game._refresh_cursor()
	await _shot("27_torpeda_pionowo", 10)
	# Etykieta pola i menu pod prawym przyciskiem (decyzja 013).
	var tag: Array = game._describe_cell(Vector2i(6, 4))
	game.hud.show_cell_tag(tag[0], tag[1], Vector2(1080, 360))
	await _shot("32_etykieta_pola", 15)
	game._open_cell_menu(Vector2i(6, 4), Vector2(1080, 360))
	await _shot("33_menu_kontekstowe", 15)
	game.hud._cell_menu.hide()
	game.hud.hide_cell_tag()
	# Pęknięcie pancerza: strzał w pole z płytą u wroga.
	game._select_weapon(Weapons.BASIC)
	for ship in game.session.enemy_board.ships:
		if ship.armor_plates() > 0:
			for c in ship.cells():
				if ship.hp_at(c) == 2:
					game.session.enemy_board.shoot(c)
					game.enemy_grid.show_marker(c, BoardModel.CellState.DAMAGED)
					game.enemy_grid.add_damage(c)
			break
	game._set_view(CameraRig.View.DIORAMA)
	await _shot("28_pancerz_pekniecie_diorama", 40)
	game._set_view(CameraRig.View.MAP)
	await _shot("29_pancerz_pekniecie_mapa", 40)
	# Salwa krzyżowa w akcji.
	game._select_weapon(Weapons.SALVO)
	game._cursor = Vector2i(4, 4)
	game._fire_at_cursor()
	var guard := 0
	while game.state == game.State.ANIMATING and guard < 4000:
		guard += 1
		await process_frame
	await _shot("30_po_salwie", 30)
	# Koniec partii z nagrodą: zatapiamy całą flotę wroga.
	for ship in game.session.enemy_board.ships:
		for c in ship.cells():
			while game.session.enemy_board.can_target(c):
				game.session.enemy_board.shoot(c)
	game._enter(game.State.OVER)
	await _shot("31_koniec_nagroda", 30)
	quit()
