extends SceneTree
## Zrzuty ekranów z drogi do 2.0 (decyzje 015+): kariera, misje, nowe bronie i ekrany.
##   xvfb-run -a godot --resolution 1600x900 --script res://tools/capture_premium.gd -- <katalog> [etap]
## Etap (np. "kariera") ogranicza zrzuty do jednej grupy; bez niego robi wszystkie.

var out_dir := "user://shots_premium"
var only := ""


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	if args.size() > 1:
		only = args[1]
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _shot(name: String, frames := 20) -> void:
	for i in frames:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("zapisano ", name)


func _wants(group: String) -> bool:
	return only == "" or only == group


func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	var profile: PlayerProfile = game.profile
	profile.news_seen = WhatsNew.VERSION
	game.hud.whats_new.visible = false
	await _shot("00_start", 30)
	if _wants("kariera"):
		profile.coins = 820
		profile.medals = 2
		profile.xp = 1180
		game.hud.refresh_wallet(profile)
		await _shot("50_menu_kariera", 10)
		await _end_screen(game, profile)
		await _shot("51_awans_po_bitwie", 40)
	if _wants("misje"):
		profile.refresh_missions(Time.get_date_string_from_system())
		var ids := profile.missions_today()
		profile.mission_progress[ids[0]] = int(Missions.find(ids[0])["target"])
		profile.missions_claimed[ids[0]] = true
		game.hud.hide_end()
		game._back_to_menu()
		game.hud.refresh_wallet(profile)
		await _shot("52_menu_misje", 15)
		await _end_screen(game, profile)
		await _shot("53_misje_po_bitwie", 40)
	if _wants("bronie"):
		game.hud.hide_end()
		for w in Weapons.SPECIAL:
			profile.weapon_level[w] = Upgrades.charge_max(w)
		profile.xp = maxi(profile.xp, int(Career.RANKS[4]["xp"]))
		game.rejs = true
		game._new_game()
		game._randomize_fleet()
		game._start_battle()
		game._set_view(CameraRig.View.MAP)
		game._cursor = Vector2i(3, 3)
		game._select_weapon(Weapons.AIRSTRIKE)
		await _shot("54_nalot_podglad", 40)
		game._select_weapon(Weapons.SONAR)
		game._cursor = Vector2i(6, 5)
		game._refresh_cursor()
		await _shot("55_sonar_podglad", 15)
		game._fire_at_cursor()
		game._cursor = Vector2i(2, 7)
		game._fire_at_cursor()
		game._select_weapon(Weapons.BASIC)
		await _shot("56_sonar_wynik", 40)
		game._set_view(CameraRig.View.DIORAMA)
		await _shot("57_sonar_diorama", 50)
		game._back_to_menu()
		profile.xp = int(Career.RANKS[2]["xp"])
		profile.weapon_level.erase(Weapons.AIRSTRIKE)
		game.hud.shipyard.open(profile)
		for scroll in game.hud.shipyard.find_children("*", "ScrollContainer", true, false):
			(scroll as ScrollContainer).scroll_vertical = 820
		await _shot("58_stocznia_nowe_bronie", 20)
		game.hud.shipyard.close()
	if _wants("kampania"):
		game.hud.hide_end()
		game._back_to_menu()
		profile.contract_stars = {"c01": 3, "c02": 2, "c03": 1}
		game.hud.refresh_wallet(profile)
		game.hud.campaign.open(profile)
		await _shot("59_kampania", 20)
		game.hud.campaign.close()
		game._start_contract("c04")
		game._randomize_fleet()
		game._start_battle()
		game._set_view(CameraRig.View.DIORAMA)
		await _shot("60_kontrakt_bitwa", 40)
		for ship in game.session.enemy_board.ships:
			for c in ship.cells():
				while game.session.enemy_board.can_target(c):
					game.session.enemy_board.shoot(c)
		game.session.player_shots = 58
		game.session.cells_fired = 58
		game.session.cells_hit = 24
		game._enter(game.State.OVER)
		await _shot("61_kontrakt_wynik", 40)
	if _wants("dowodcy"):
		game.hud.hide_end()
		game._back_to_menu()
		profile.xp = int(Career.RANKS[5]["xp"]) + 100
		profile.select_commander(Commanders.SONARMAN)
		game.hud.refresh_wallet(profile)
		game.hud.shipyard.open(profile)
		await _shot("62_stocznia_dowodcy", 20)
		game.hud.shipyard.close()
	if _wants("malowania"):
		game.hud.hide_end()
		game._back_to_menu()
		profile.xp = int(Career.RANKS[12]["xp"])
		profile.coins = 6000
		profile.medals = 10
		for skin in Skins.CATALOG:
			profile.skins_owned[skin["id"]] = true
		profile.skin = "olsniewajacy"
		game.hud.refresh_wallet(profile)
		game.hud.shipyard.open(profile)
		for f in 5:
			await process_frame
		for scroll in game.hud.shipyard.find_children("*", "ScrollContainer", true, false):
			(scroll as ScrollContainer).scroll_vertical = 1400
		await _shot("63_stocznia_malowania", 20)
		game.hud.shipyard.close()
		for id in ["olsniewajacy", "arktyka", "noc", "admiral"]:
			profile.skin = id
			game._new_game()
			game._randomize_fleet()
			game._set_view(CameraRig.View.DIORAMA)
			await _shot("64_malowanie_" + id, 45)
	if _wants("dziennik"):
		game.hud.hide_end()
		game._new_game()
		game._randomize_fleet()
		game._start_battle()
		var guard := 0
		while game.state != game.State.OVER and guard < 3000:
			guard += 1
			if game.state == game.State.PLAYER_TURN:
				var board: BoardModel = game.session.enemy_board
				for t in 50:
					var c := Vector2i(randi() % 10, randi() % 10)
					if board.can_target(c) and not game._is_excluded(c):
						game._cursor = c
						break
				game._fire_at_cursor()
			game.director.skip_all()
			await process_frame
		game._back_to_menu()
		game.hud.captains_log.open(profile, game.history)
		await _shot("66_dziennik_kapitana", 20)
		game.hud.captains_log.close()
		game._start_replay(game.history[0])
		game._set_view(CameraRig.View.DIORAMA)
		await _shot("67_powtorka", 200)
		var wait := 0
		while game.state != game.State.OVER and wait < 2000:
			wait += 1
			game.director.skip_all()
			await process_frame
		await _shot("68_koniec_powtorki", 60)
	if _wants("notatki"):
		game.hud.hide_end()
		game._new_game()
		game._randomize_fleet()
		game._start_battle()
		game._set_view(CameraRig.View.MAP)
		for c in [Vector2i(2, 2), Vector2i(3, 2), Vector2i(7, 7)]:
			game._set_note(c, BoardNotes.Kind.WATER)
		for c in [Vector2i(5, 4), Vector2i(5, 5), Vector2i(1, 8)]:
			game._set_note(c, BoardNotes.Kind.SUSPECT)
		game._cursor = Vector2i(5, 5)
		game._refresh_cursor()
		var tag: Array = game._describe_cell(Vector2i(5, 5))
		await _shot("69_notatki_mapa", 40)
		game.hud.show_cell_tag(tag[0], tag[1], Vector2(1090, 450))
		game._open_cell_menu(Vector2i(6, 5), Vector2(1090, 450))
		await _shot("70_notatki_menu", 20)
		game.hud._cell_menu.hide()
	if _wants("porady"):
		game.hud.hide_end()
		profile.tips_on = true
		profile.tips_seen.clear()
		game._new_game()
		await _shot("71_porada_rozstawienie", 30)
		game._randomize_fleet()
		game._start_battle()
		await _shot("72_porada_strzal", 30)
		game.hud.hide_tip()
		game._back_to_menu()
		game.hud.show_settings(true)
		for f in 5:
			await process_frame
		for scroll in game.hud.find_children("*", "ScrollContainer", true, false):
			(scroll as ScrollContainer).scroll_vertical = 2000
		await _shot("73_ustawienia_dostepnosc", 20)
		game.hud.show_settings(false)
	if _wants("menu"):
		game.hud.hide_end()
		game._back_to_menu()
		for t in game.hud.TAB_NAMES.size():
			game.hud.select_tab(t)
			await _shot("76_menu_%s" % game.hud.TAB_NAMES[t].to_lower(), 30)
		# Wydanie 3.1: własna bitwa, podzakładki opcji i menu w trakcie bitwy.
		game.hud.select_tab(game.hud.Tab.BATTLE)
		game.hud.select_mode(2)
		await _shot("77_menu_bitwa_wlasna", 30)
		game.hud.select_mode(0)
		game.hud.select_tab(game.hud.Tab.OPTIONS)
		game.hud.select_option_page(1)
		await _shot("77_menu_opcje_kamera", 30)
		game.hud.select_option_page(0)
		game._start_battle()
		await _shot("_tmp", 20)
		game.hud.hide_tip()
		game.hud.open_menu(true)
		await _shot("78_menu_w_bitwie", 30)
		game.hud.leave_button.pressed.emit()
		await _shot("79_menu_zakoncz_na_pewno", 10)
		game.hud.close_menu()
		game._back_to_menu()
		game.hud.select_tab(0)
	if _wants("lup"):
		# Wydanie 2.3: wyjście obok nowej bitwy, pasek statusu i monety łupu lecące z trafienia.
		game.hud.hide_end()
		game._back_to_menu()
		profile.coins = 1240
		profile.medals = 7
		profile.xp = int(Career.RANKS[3]["xp"]) + 40
		game.hud.refresh_wallet(profile)
		await _shot("77_menu_wyjscie", 30)
		game.rejs = false
		game._new_game()
		game._randomize_fleet()
		game._start_battle()
		game._set_view(CameraRig.View.DIORAMA)
		await _shot("78_pasek_statusu", 40)
		var ship: Ship = null
		for sh in game.session.enemy_board.ships:
			if sh.length == 1:
				ship = sh
		game._cursor = ship.cells()[0]
		game._refresh_cursor()
		game._fire_at_cursor()
		for k in 30:
			await _shot("79_lup_%02d" % k, 3)
	if _wants("seria"):
		# Wydanie 2.4: seria trafień w pasku u góry i premia za kolejne trafienia.
		game.hud.hide_end()
		game._back_to_menu()
		game.rejs = false
		game._new_game()
		game._randomize_fleet()
		game._start_battle()
		game._set_view(CameraRig.View.DIORAMA)
		game.director.camera_mode = AttackDirector.CameraMode.OFF
		var big: Ship = null
		for sh in game.session.enemy_board.ships:
			if sh.length == 4:
				big = sh
		var k := 0
		for c in big.cells():
			game._cursor = c
			game._refresh_cursor()
			game._fire_at_cursor()
			await _shot("80_seria_%d" % k, 25)
			k += 1
			await _shot("80_seria_%d_b" % k, 60)
	if _wants("port"):
		# Wydanie 2.5: port co dzień (skrzynia siódmego dnia) i zagadka floty.
		game.hud.hide_end()
		game._back_to_menu()
		var today := Time.get_date_string_from_system()
		var yesterday := Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(today + "T12:00:00") - 86400)
		profile.daily_day = yesterday
		profile.daily_streak = 6
		profile.coins = 940
		game.hud.refresh_wallet(profile)
		await _shot("81_menu_port", 20)
		game._open_port()
		await _shot("82_port_skrzynia", 30)
		game._claim_daily()
		await _shot("83_port_otwarcie", 32)
		await _shot("84_port_monety", 14)
		await _shot("85_port_odebrane", 60)
		game.hud.puzzle.open(today, false)
		var pz: FleetPuzzle = game.hud.puzzle.puzzle
		var k := 0
		for c in pz.solution:
			if k < 11:
				game.hud.puzzle.marks[c] = true
			k += 1
		for y in 3:
			for x in 10:
				var w := Vector2i(x, y)
				if not pz.solution.has(w) and not pz.hints.has(w):
					game.hud.puzzle.marks[w] = false
		game.hud.puzzle._changed(false)
		await _shot("86_zagadka", 20)
		game.hud.puzzle.marks = pz.solution.duplicate()
		game.hud.puzzle._changed()
		await _shot("87_zagadka_rozwiazana", 30)
		game.hud.puzzle.close()
		game.hud.port.close()
	if _wants("akweny"):
		# Wydanie 2.6: wybór akwenu w menu, Morze Północne 12×12 i Atlantyk 14×14.
		game.hud.hide_end()
		game._back_to_menu()
		profile.xp = int(Career.RANKS[4]["xp"]) + 50
		game.hud.refresh_wallet(profile)
		(game.hud.sea_buttons[Seas.NORTH] as Button).emit_signal("pressed")
		await _shot("88_menu_akwen", 20)
		game.rejs = false
		game._new_game()
		await _shot("89_polnocne_rozstawienie", 40)
		game._randomize_fleet()
		game._start_battle()
		game._set_view(CameraRig.View.DIORAMA)
		await _shot("90_polnocne_bitwa", 40)
		game._back_to_menu()
		profile.xp = int(Career.RANKS[7]["xp"])
		game.hud.refresh_wallet(profile)
		(game.hud.sea_buttons[Seas.ATLANTIC] as Button).button_pressed = true
		(game.hud.sea_buttons[Seas.ATLANTIC] as Button).emit_signal("pressed")
		game._new_game()
		game._randomize_fleet()
		game._start_battle()
		game.director.camera_mode = AttackDirector.CameraMode.OFF
		for i in 30:
			var cell := Vector2i((i * 7) % 14, (i * 5) % 14)
			if game.session.enemy_board.can_target(cell) and game.state == game.State.PLAYER_TURN:
				game._cursor = cell
				game._fire_at_cursor()
				await _shot("_tmp", 2)
				while game.state != game.State.PLAYER_TURN and game.state != game.State.OVER:
					await process_frame
		await _shot("91_atlantyk_bitwa", 40)
		game._set_view(CameraRig.View.MAP)
		await _shot("92_atlantyk_mapa", 40)
	if _wants("wlasna"):
		# Wydanie 2.7: własna bitwa (salwa, rafy, miny) i wyzwania tygodnia.
		game.hud.hide_end()
		game._back_to_menu()
		profile.xp = int(Career.RANKS[4]["xp"]) + 50
		game.hud.refresh_wallet(profile)
		game.hud.custom_button.button_pressed = true
		game.hud.custom_button.emit_signal("pressed")
		await _shot("93_menu_wlasna", 20)
		game.hud.select_tab(game.hud.Tab.CAREER)
		await _shot("94_wyzwania_tygodnia", 20)
		game.hud.select_tab(0)
		game.sea = Seas.NORTH
		game._new_game()
		game._randomize_fleet()
		game._start_battle()
		game._set_view(CameraRig.View.DIORAMA)
		game.director.camera_mode = AttackDirector.CameraMode.OFF
		await _shot("95_wlasna_start", 30)
		var mine_cell: Vector2i = game.session.enemy_board.mines.keys()[0]
		var water: Array[Vector2i] = []
		for y in 12:
			for x in 12:
				var c := Vector2i(x, y)
				if game.session.enemy_board.can_target(c) and game.session.enemy_board.ship_at(c) == null and not game.session.enemy_board.mines.has(c):
					water.append(c)
		var targets: Array[Vector2i] = [game.session.enemy_board.ships[0].cells()[0], water[5], water[30]]
		for c in targets:
			game._cursor = c
			game._fire_at_cursor()
			await _shot("_tmp", 2)
			while game.state != game.State.PLAYER_TURN and game.state != game.State.OVER:
				await process_frame
		await _shot("96_wlasna_salwa", 30)
		game._cursor = mine_cell
		game._fire_at_cursor()
		await _shot("97_mina", 50)
		while game.state != game.State.PLAYER_TURN and game.state != game.State.OVER:
			await process_frame
		game._set_view(CameraRig.View.MAP)
		await _shot("98_wlasna_mapa", 40)
	if _wants("flagowiec"):
		# Wydanie 2.8: okręt flagowy, pasek życia i zatopienie.
		game.hud.hide_end()
		game._back_to_menu()
		profile.xp = int(Career.RANKS[4]["xp"]) + 50
		game.hud.refresh_wallet(profile)
		await _shot("99_menu_flagowiec", 20)
		game._start_flagship()
		game._randomize_fleet()
		game._start_battle()
		game._set_view(CameraRig.View.DIORAMA)
		game.director.camera_mode = AttackDirector.CameraMode.OFF
		var flag: Ship = game.session.flagship()
		game.enemy_grid.reveal_ship(flag, Color.WHITE)
		await _shot("a0_flagowiec_start", 30)
		var cells := flag.cells()
		for k in 5:
			game._cursor = cells[k % 5]
			game._fire_at_cursor()
			await _shot("_tmp", 2)
			while game.state != game.State.PLAYER_TURN and game.state != game.State.OVER:
				await process_frame
		await _shot("a1_flagowiec_trafiony", 20)
		game.director.camera_mode = AttackDirector.CameraMode.ALWAYS
		for k in 5:
			if game.session.enemy_board.can_target(cells[k]) and game.state == game.State.PLAYER_TURN:
				game._cursor = cells[k]
				game._fire_at_cursor()
				await _shot("_tmp", 2)
				while game.state != game.State.PLAYER_TURN and game.state != game.State.OVER:
					await process_frame
		await _shot("a2_flagowiec_zatopiony", 4)
	if _wants("kapitan"):
		# Wydanie 3.0: karta kapitana z rekordami, celami i galerią osiągnięć.
		game.hud.hide_end()
		game._back_to_menu()
		profile.xp = int(Career.RANKS[7]["xp"]) + 120
		var veteran := {"games": 64, "wins": 41, "sunk": 388, "best_streak": 9, "flagships_sunk": 6, "puzzles_solved": 4, "daily_claims": 12, "contract_stars": 17}
		for k in veteran:
			profile.stats[k] = veteran[k]
		Progression.award(profile)
		game.hud.refresh_wallet(profile)
		game.hud.select_tab(game.hud.Tab.CAREER)
		await _shot("a3_menu_kariera_3_0", 20)
		game.hud.captain_card.open(profile)
		await _shot("a4_karta_kapitana", 30)
		game.hud.captain_card.close()
		game.hud.select_tab(0)
		game.hud.whats_new.open()
		await _shot("a5_co_nowego_3_0", 30)
		game.hud.whats_new.close()
	if _wants("nowosci"):
		game.hud.hide_end()
		game._back_to_menu()
		await _shot("74_menu_2_0", 30)
		game.hud.whats_new.open()
		await _shot("75_co_nowego", 30)
		game.hud.whats_new.close()
	quit()


## Ekran końca wygranej partii z nagrodą (flota wroga zatopiona „ręcznie”).
func _end_screen(game, profile: PlayerProfile) -> void:
	game.hud.hide_end()
	game._new_game()
	game._randomize_fleet()
	game._start_battle()
	for ship in game.session.enemy_board.ships:
		for c in ship.cells():
			while game.session.enemy_board.can_target(c):
				game.session.enemy_board.shoot(c)
	game.session.player_shots = 48
	game.session.cells_fired = 48
	game.session.cells_hit = 22
	game._enter(game.State.OVER)
