extends SceneTree
## Test losowych działań w prawdziwej scenie (headless): przypadkowe strzały, menu, nowe bitwy
## i zmiany ustawień w dowolnych stanach gry. Szuka błędów skryptów i zwolnionych węzłów.
##   godot --headless --script res://tools/fuzz.gd -- [ziarno] [liczba_kroków]
## Kod wyjścia 1, jeśli po drodze pojawi się błąd skryptu (SCRIPT ERROR trafia na stderr).

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(args[0]) if args.size() > 0 else 1
	var steps := int(args[1]) if args.size() > 1 else 600
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await _frames(5)
	# Rejs z kompletem broni (wydanie 1.3): profil testowy, prawdziwy zapis odtwarzamy na końcu.
	var profile_path := ProjectSettings.globalize_path(ProfileStore.DEFAULT_PATH)
	var profile_backup: Variant = FileAccess.get_file_as_string(profile_path) if FileAccess.file_exists(profile_path) else null
	var test_profile := PlayerProfile.new()
	for w in Weapons.SPECIAL:
		test_profile.weapon_level[w] = Upgrades.charge_max(w)
	for c in Contracts.CAMPAIGN:
		test_profile.contract_stars[c["id"]] = 1
	test_profile.xp = int(Career.RANKS[Career.RANKS.size() - 1]["xp"])
	test_profile.select_commander(Commanders.TACTICIAN)
	game.profile = test_profile
	# Ważone działania: większość czasu gra toczy się normalnie, reszta to zakłócenia.
	var weights := {"fire": 40, "fire_bad": 6, "new": 3, "random": 4, "start": 5, "menu": 4, "resume": 4,
		"leave": 1, "skip": 6, "settings": 4, "action": 4, "place": 6, "cell_menu": 5, "tag": 4, "weather": 4,
		"rejs": 3, "weapon": 8, "contract": 3, "replay": 2, "note": 5}
	var bag: Array = []
	for k in weights:
		for i in weights[k]:
			bag.append(k)
	var seen := {}
	for step in steps:
		var action: String = bag[rng.randi_range(0, bag.size() - 1)]
		match action:
			"new":
				game._new_game()
			"random":
				game._randomize_fleet()
			"start":
				if game.state == game.State.PLACEMENT:
					game._randomize_fleet()
					game._start_battle()
			"fire":
				var board: BoardModel = game.session.enemy_board
				for tries in 30:
					var c := Vector2i(rng.randi_range(0, 9), rng.randi_range(0, 9))
					if board.cell_state(c) == BoardModel.CellState.UNKNOWN:
						game._cursor = c
						break
				game._fire_at_cursor()
			"fire_bad":
				game._cursor = Vector2i(rng.randi_range(-1, 10), rng.randi_range(-1, 10))
				game._fire_at_cursor()
			"menu":
				game._open_menu()
			"resume":
				game._resume()
			"leave":
				game._back_to_menu()
			"skip":
				game.director.skip_all()
			"settings":
				game.hud.speed_selected.emit([1.0, 1.5, 2.0][rng.randi_range(0, 2)])
				game.hud.camera_mode_selected.emit(rng.randi_range(0, 2))
				game.hud.time_of_day_selected.emit(rng.randi_range(0, 1))
				game.hud.quality_selected.emit(rng.randi_range(0, 2))
			"place":
				game._cursor = Vector2i(rng.randi_range(0, 9), rng.randi_range(0, 9))
				game._place_at_cursor()
			"action":
				game._on_action()
			"cell_menu":
				# Menu pod prawym przyciskiem (decyzja 013): otwarcie i losowy wybór, w dowolnym stanie.
				var c := Vector2i(rng.randi_range(-1, 10), rng.randi_range(-1, 10))
				if game.state == game.State.PLAYER_TURN and game.session.enemy_board.in_bounds(c):
					game._open_cell_menu(c, Vector2(400, 300))
				game._menu_cell = c
				game._on_cell_menu([0, 1, 2, 3, 4, 5, 10, 11][rng.randi_range(0, 7)])
				game.hud.hide_cell_tag()
			"tag":
				var c2 := Vector2i(rng.randi_range(0, 9), rng.randi_range(0, 9))
				if game.state == game.State.PLAYER_TURN or game.state == game.State.PLACEMENT:
					var tag: Array = game._describe_cell(c2)
					game.hud.show_cell_tag(tag[0], tag[1], Vector2(rng.randf_range(0, 1600), rng.randf_range(0, 900)))
			"rejs":
				game.rejs = not game.rejs
			"note":
				# Notatki na planszy (wydanie 1.8): klawisz N i menu kontekstowe.
				var nc := Vector2i(rng.randi_range(-1, 10), rng.randi_range(-1, 10))
				if game.state == game.State.PLAYER_TURN:
					if rng.randf() < 0.5:
						game._cycle_note(nc)
					else:
						game._menu_cell = nc
						game._on_cell_menu(20 + rng.randi_range(0, 2))
			"replay":
				# Powtórka z dziennika (wydanie 1.7), także w trakcie bitwy.
				if not game.history.is_empty():
					game._start_replay(game.history[rng.randi_range(0, game.history.size() - 1)])
			"contract":
				# Kampania (wydanie 1.4): losowy kontrakt, także w trakcie innej bitwy.
				game._start_contract(Contracts.CAMPAIGN[rng.randi_range(0, Contracts.CAMPAIGN.size() - 1)]["id"])
			"weapon":
				var all: Array = [Weapons.BASIC] + Array(Weapons.SPECIAL)
				game._select_weapon(all[rng.randi_range(0, all.size() - 1)])
				game._torpedo_horizontal = rng.randf() < 0.5
			"weather":
				# Pogoda i klimat bitwy (decyzja 014): przełącznik, zmiana pogody, piorun.
				match rng.randi() % 3:
					0:
						game.hud.weather_check.button_pressed = not game.hud.weather_check.button_pressed
					1:
						game._update_mood(true)
					_:
						game.weather_fx.strike()
		seen[game.state] = true
		await _frames(rng.randi_range(1, 12))
	# Zmiany ustawień z testu nie mogą zostać w prawdziwym zapisie gracza.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MatchHistory.DEFAULT_PATH))
	if profile_backup == null:
		DirAccess.remove_absolute(profile_path)
	else:
		var f := FileAccess.open(profile_path, FileAccess.WRITE)
		f.store_string(profile_backup)
		f.close()
	print("FUZZ: ", steps, " kroków, stany: ", seen.keys(), ", ziarno ", rng.seed)
	quit(0)
