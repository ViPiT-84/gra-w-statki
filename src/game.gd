extends Node3D
## Główny skrypt gry: buduje scenę morską i prowadzi przepływ
## menu → (połączenie) → rozstawienie → bitwa → ekran końcowy.
## Tryby: gra z komputerem albo gra sieciowa przez LAN (NetMatch).

enum State { MENU, PLACEMENT, WAITING, PLAYER_TURN, ENEMY_TURN, ANIMATING, OVER }

const BOARD_OFFSET := 6.6  # środek planszy 10×10; większe akweny odsuwają plansze (wydanie 2.6)
const DIFFICULTY_NAMES := {AiOpponent.Difficulty.EASY: "łatwy", AiOpponent.Difficulty.NORMAL: "normalny", AiOpponent.Difficulty.HARD: "trudny"}

var _menu_cell := Vector2i(-1, -1)
var state: State = State.MENU
var session: GameSession
## Wybrany akwen (wydanie 2.6). Kampania i gra sieciowa są zawsze na Bałtyku.
var sea := Seas.BALTIC
var _buoys: Array[Node3D] = []
var rig: CameraRig
var director: AttackDirector
var sound: Sound
var hud: Hud
var net: NetMatch
var ocean: Ocean
var world_env: WorldEnvironment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
var player_grid: BoardGrid3D
var enemy_grid: BoardGrid3D

var online := false
var _cursor := Vector2i(4, 4)
var _horizontal := true
var _speeds := [1.0, 2.0, 3.0]
var _speed_index := 0
var _difficulty: AiOpponent.Difficulty = AiOpponent.Difficulty.NORMAL
var _turn := 0
var _last_shooter := -1
var _own_hits := {}          # indeks okrętu własnego -> liczba trafień (stan pokazany)
var _enemy_sunk: Array[int] = []  # długości zatopionych okrętów wroga (stan pokazany)
var _verdict := {}  # gra sieciowa: wynik FleetProof po partii
var _excluded := {}  # pola wokół zatopionych okrętów wroga (decyzja 004)
var auto_exclude := true  # ustawienie: automatyczne wykluczanie pól
var settings: GameSettings
var profile: PlayerProfile
var rejs := false  # tryb Rejs: gra z komputerem z ulepszeniami (decyzja 010)
## Własna bitwa (wydanie 2.7): salwa, liczba raf (0, kilka, dużo) i min.
var custom := false
## Okręt flagowy (wydanie 2.8): bitwa wydarzenia i pokazane punkty życia flagowca.
var _boss := false
var _boss_hp := 0
const FLAGSHIP_NAMES := ["Żelazny Kruk", "Grom Północy", "Stalowy Lewiatan", "Czarna Bryza", "Wilk Głębin"]
var custom_salvo := true
var custom_reefs := 1  # 0 brak, 1 kilka, 2 dużo
var custom_mines := 3
var _weapon: String = Weapons.BASIC
var _torpedo_horizontal := true
var _rewarded := false
var _reward: Reward
var weather: Weather
var weather_fx: WeatherFx
var music: MusicPlayer
var _own_sunk := 0  # zatopione okręty własne (stan pokazany)
var _fleets: Dictionary = {}  # rozstawienie obu flot z początku bitwy (zapis partii, wydanie 1.7)
var _shot_log: Array = []  # strzały partii do zapisu
var _recorded := false
var _is_replay := false  # bieżąca „partia” to powtórka z dziennika
var _replay_record: Dictionary = {}
var history: Array = []
var notes := BoardNotes.new()  # ręczne notatki na wodach wroga (wydanie 1.8)
var _contract: Dictionary = {}  # bieżący kontrakt kampanii (wydanie 1.4), pusty poza kampanią


func _ready() -> void:
	_build_world()
	rig = CameraRig.new()
	rig.environment = world_env.environment
	add_child(rig)
	player_grid = BoardGrid3D.new()
	player_grid.position.x = -BOARD_OFFSET
	player_grid.ocean = ocean
	player_grid.index = 0
	add_child(player_grid)
	enemy_grid = BoardGrid3D.new()
	enemy_grid.position.x = BOARD_OFFSET
	enemy_grid.ocean = ocean
	enemy_grid.index = 1
	add_child(enemy_grid)

	sound = Sound.new()
	add_child(sound)
	music = MusicPlayer.new()
	add_child(music)
	weather_fx = WeatherFx.new()
	weather_fx.sky_mat = sky_mat
	weather_fx.sun = sun
	weather_fx.env = world_env.environment
	weather_fx.ocean = ocean
	weather_fx.sound = sound
	add_child(weather_fx)
	director = AttackDirector.new()
	director.sound = sound
	director.rig = rig
	director.player_grid = player_grid
	director.enemy_grid = enemy_grid
	add_child(director)
	director.sequence_started.connect(_on_sequence_started)
	director.event_presented.connect(_on_event_presented)
	director.queue_finished.connect(_on_queue_finished)
	director.camera_entered.connect(_on_camera_entered)
	director.camera_left.connect(func(): hud.show_feed(false))

	# Ścieżka /root/Game/Net musi być identyczna u obu graczy (RPC).
	net = NetMatch.new()
	net.name = "Net"
	add_child(net)
	net.status_changed.connect(func(t: String): hud.set_net_status(t))
	net.connected.connect(_on_net_connected)
	net.match_started.connect(_on_net_match_started)
	net.peer_left.connect(_on_net_peer_left)
	net.outgoing_resolved.connect(_on_net_event)
	net.incoming_resolved.connect(_on_net_event)
	net.verified.connect(_on_net_verified)

	hud = Hud.new()
	add_child(hud)
	director.shake_layers = [hud] as Array[CanvasLayer]
	hud.view_selected.connect(_set_view)
	hud.speed_selected.connect(func(sp: float):
		director.speed = sp
		settings.anim_speed = sp
		settings.save())
	hud.shot_view_selected.connect(func(v: int):
		director.shot_view = v as AttackDirector.ShotView
		settings.shot_view = v
		settings.save())
	hud.camera_mode_selected.connect(func(m: int):
		director.camera_mode = m as AttackDirector.CameraMode
		settings.camera_mode = m
		settings.save())
	hud.panels_changed.connect(func():
		settings.show_fleets = hud.show_fleets
		settings.show_log = hud.show_log
		settings.show_hints = hud.show_hints
		settings.save())
	hud.new_game_requested.connect(_new_game)
	hud.again_requested.connect(func():
		if _is_replay:
			_start_replay(_replay_record)
		elif _boss:
			_start_flagship()
		elif _contract.is_empty():
			_new_game()
		else:
			_start_contract(_next_contract_id()))
	hud.flagship_requested.connect(func(): hud._wipe.cover(_start_flagship))
	hud.campaign_requested.connect(func(): hud.campaign.open(profile))
	hud.port_requested.connect(_open_port)
	hud.port.claim_requested.connect(_claim_daily)
	hud.port.puzzle_requested.connect(func(): hud.puzzle.open(_today(), profile.puzzle_day == _today()))
	hud.puzzle.solved.connect(_on_puzzle_solved)
	hud.puzzle.closed.connect(func():
		if hud.port.visible:
			hud.port.refresh())
	hud.campaign.contract_chosen.connect(func(id: String): hud._wipe.cover(func(): _start_contract(id)))
	hud.host_requested.connect(_host_game)
	hud.join_requested.connect(_join_game)
	hud.menu_requested.connect(_open_menu)
	hud.resume_requested.connect(_resume)
	hud.leave_requested.connect(_back_to_menu)
	hud.action_pressed.connect(_on_action)
	hud.randomize_requested.connect(_randomize_fleet)
	hud.clear_requested.connect(_clear_fleet)
	hud.quit_requested.connect(func(): get_tree().quit())
	hud.sound_toggled.connect(func(on: bool):
		sound.enabled = on
		settings.sound_on = on
		music.enabled = on and settings.music_on
		settings.save())
	hud.music_toggled.connect(func(on: bool):
		settings.music_on = on
		music.enabled = on and settings.sound_on
		settings.save())
	hud.weather_toggled.connect(func(on: bool):
		settings.weather_on = on
		weather_fx.enabled = on
		_update_mood(false)
		settings.save())
	hud.volume_changed.connect(func(v: float):
		sound.volume = v
		music.volume = v
		settings.volume = v
		settings.save())
	hud.fullscreen_toggled.connect(func(on: bool):
		settings.fullscreen = on
		_apply_display()
		settings.save())
	hud.auto_exclude_toggled.connect(func(on: bool):
		auto_exclude = on
		settings.auto_exclude = on
		settings.save())
	hud.quality_selected.connect(func(q: int):
		apply_quality(q)
		settings.quality = q
		settings.save())
	hud.time_of_day_selected.connect(func(m: int):
		apply_time_of_day(m)
		settings.time_of_day = m
		settings.save())
	hud.calm_toggled.connect(func(on: bool):
		settings.calm_mode = on
		_apply_calm()
		settings.save())
	hud.tips_toggled.connect(func(on: bool):
		profile.tips_on = on
		if on:
			profile.tips_seen.clear()
		else:
			hud.hide_tip()
		ProfileStore.save_profile(profile))
	hud.ui_clicked.connect(func(): sound.play("click", -6.0))
	# Kolejne monety łupu brzmią coraz wyżej, jak licznik w automacie (wydanie 2.3).
	hud.coin_landed.connect(func(i: int): sound.play("coin", -9.0, 0.02, 1.0 + 0.05 * mini(i, 9)))
	UiTheme.hover_callback = func(): sound.play("hover", -14.0, 0.08)
	hud.difficulty_selected.connect(func(d: AiOpponent.Difficulty): _difficulty = d)
	hud.sea_selected.connect(func(id: String): sea = id)
	hud.rejs_selected.connect(func(on: bool):
		rejs = on
		custom = false)
	hud.custom_selected.connect(func():
		custom = true
		rejs = false)
	hud.custom_rules_changed.connect(func(p_salvo: bool, p_reefs: int, p_mines: int):
		custom_salvo = p_salvo
		custom_reefs = p_reefs
		custom_mines = p_mines)
	hud.shipyard_requested.connect(func(): hud.shipyard.open(profile))
	hud.shipyard.changed.connect(_on_profile_changed)
	hud.weapon_selected.connect(_select_weapon)
	hud.cell_menu_chosen.connect(_on_cell_menu)

	settings = GameSettings.load_or_default()
	profile = ProfileStore.load_profile()
	profile.refresh_missions(Time.get_date_string_from_system())
	history = MatchHistory.load_records()
	hud.log_requested.connect(func(): hud.captains_log.open(profile, history))
	hud.captain_card_requested.connect(func(): hud.captain_card.open(profile))
	hud.captains_log.replay_chosen.connect(func(i: int):
		if i >= 0 and i < history.size():
			hud._wipe.cover(func(): _start_replay(history[i])))
	hud.refresh_wallet(profile)
	sound.volume = settings.volume
	sound.enabled = settings.sound_on
	music.volume = settings.volume
	music.enabled = settings.sound_on and settings.music_on
	weather_fx.enabled = settings.weather_on
	auto_exclude = settings.auto_exclude
	director.speed = settings.anim_speed
	director.camera_mode = settings.camera_mode as AttackDirector.CameraMode
	director.shot_view = settings.shot_view as AttackDirector.ShotView
	# Pierwsze uruchomienie (4.0): jakość dobrana do karty graficznej i renderera.
	# Przed hud.apply_settings, żeby w opcjach od razu był zaznaczony wybrany poziom.
	if settings.quality < 0:
		var forward_plus := RenderingServer.get_current_rendering_method() != "gl_compatibility"
		settings.quality = QualityPick.for_device(int(RenderingServer.get_video_adapter_type()), forward_plus)
		settings.save()
	# W przeglądarce (WebGL 2) Wysoka i Ultra nic nie dodają, a kosztują (decyzja 024).
	if Platform.is_web():
		settings.quality = mini(settings.quality, QualityPick.Level.MEDIUM)
	hud.apply_settings(settings)
	hud.tips_check.set_pressed_no_signal(profile.tips_on)
	_apply_calm()
	apply_time_of_day(settings.time_of_day)
	apply_quality(settings.quality)
	_apply_display()
	# Efekty i okręty przygotowane przy starcie, nie przy pierwszym kliknięciu czy wybuchu (2.0.1).
	AttackEffects.prewarm()
	ShipMeshFactory.prewarm(Skins.livery(profile.skin))
	# Renderer Compatibility (przeglądarka) kompiluje shadery przy pierwszym rysowaniu: bez rozgrzewki
	# pierwsze strzały zatrzymywały grę na sekundy (poprawka 4.1.1).
	if ShaderWarmup.needed():
		var warmup := ShaderWarmup.new()
		add_child(warmup)
		warmup.global_position = ShaderWarmup.hidden_point(rig.strategic)
	_prepare_session()
	_enter(State.MENU)


## Pora dnia (decyzja 008): 0 = dzień, 1 = zachód słońca. Zmienia słońce, niebo i mgłę.
const TIMES_OF_DAY := [
	{"sun": Vector3(-34, 150, 0), "sun_color": Color("#ffe6c4"), "energy": 1.3, "ambient": 0.8,
		"zenith": Color(0.16, 0.30, 0.48), "horizon": Color(0.66, 0.74, 0.80), "below": Color(0.05, 0.11, 0.15),
		"cloud_light": Color(1.0, 0.97, 0.92), "cloud_shadow": Color(0.42, 0.48, 0.56), "fog": Color(0.66, 0.74, 0.80)},
	{"sun": Vector3(-9, 155, 0), "sun_color": Color("#ffa060"), "energy": 1.15, "ambient": 0.6,
		"zenith": Color(0.13, 0.17, 0.32), "horizon": Color(0.95, 0.58, 0.36), "below": Color(0.05, 0.07, 0.1),
		"cloud_light": Color(1.0, 0.66, 0.44), "cloud_shadow": Color(0.3, 0.24, 0.32), "fog": Color(0.8, 0.55, 0.42)},
]


## Jakość grafiki: niska (słabe komputery), średnia, wysoka i Ultra (od 4.0). Zmienia wygładzanie
## krawędzi, SSAO, poświatę, odbicia, mgłę wolumetryczną, jakość cieni i gęstość siatki fal.
const QUALITY := [
	{"msaa": Viewport.MSAA_DISABLED, "smaa": false, "ssao": false, "glow": false, "ssr": false, "volumetric": false, "soft": 0.0, "shadows": 2048, "splits": DirectionalLight3D.SHADOW_ORTHOGONAL, "ocean": 100},
	{"msaa": Viewport.MSAA_2X, "smaa": false, "ssao": false, "glow": true, "ssr": false, "volumetric": false, "soft": 0.3, "shadows": 4096, "splits": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "ocean": 160},
	# Wysoka (od 3.2): odbicia w wodzie (SSR) nie działają z MSAA, więc krawędzie wygładza SMAA.
	{"msaa": Viewport.MSAA_DISABLED, "smaa": true, "ssao": true, "glow": true, "ssr": true, "volumetric": true, "soft": 0.6, "shadows": 4096, "splits": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "ocean": 260},
	# Ultra (wydanie 4.0): pośrednie światło odbite (SSIL), dokładniejsze odbicia i cienie,
	# gęstsza siatka fal. Dla mocnych kart; gra nigdy nie wybiera jej sama.
	{"msaa": Viewport.MSAA_DISABLED, "smaa": true, "ssao": true, "glow": true, "ssr": true, "volumetric": true, "soft": 0.8, "shadows": 8192, "splits": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "ocean": 360, "ssil": true, "ssr_steps": 96, "fog_detail": true},
]


func apply_quality(level: int) -> void:
	var q: Dictionary = QUALITY[clampi(level, 0, QUALITY.size() - 1)]
	get_viewport().msaa_3d = q.msaa
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if q.smaa else Viewport.SCREEN_SPACE_AA_DISABLED
	var env := world_env.environment
	env.ssao_enabled = q.ssao
	env.glow_enabled = q.glow
	# Odbicia okrętów i ognia w wodzie (wydanie 3.2); tylko w Forward+.
	env.ssr_enabled = q.ssr
	env.ssr_max_steps = int(q.get("ssr_steps", 48))
	env.ssil_enabled = bool(q.get("ssil", false))
	RenderingServer.environment_set_volumetric_fog_volume_size(160 if q.get("fog_detail", false) else 64, 128 if q.get("fog_detail", false) else 64)
	env.ssr_fade_in = 0.2
	env.ssr_fade_out = 1.5
	# Mgła wolumetryczna i miękkie cienie (wydanie 3.3): smugi światła w dymie i deszczu.
	env.volumetric_fog_enabled = q.volumetric
	sun.light_angular_distance = q.soft
	sun.shadow_blur = 1.0 + q.soft
	RenderingServer.directional_shadow_atlas_set_size(q.shadows, true)
	sun.directional_shadow_mode = q.splits
	ocean.set_detail(q.ocean)


func apply_time_of_day(mode: int) -> void:
	var t: Dictionary = TIMES_OF_DAY[clampi(mode, 0, TIMES_OF_DAY.size() - 1)]
	sun.rotation_degrees = t.sun
	# Kierunek do słońca dla wody (prześwit fal, wydanie 3.2).
	RenderingServer.global_shader_parameter_set("sea_sun_dir", Basis.from_euler(sun.rotation).z.normalized())
	sun.light_color = t.sun_color
	sun.light_energy = t.energy
	var env := world_env.environment
	env.ambient_light_energy = t.ambient
	env.fog_light_color = t.fog
	for key in ["zenith", "horizon", "below", "cloud_light", "cloud_shadow"]:
		var c: Color = t[key]
		var uniform_name: String = key + "_color" if key in ["zenith", "horizon", "below"] else key
		sky_mat.set_shader_parameter(uniform_name, Vector3(c.r, c.g, c.b))
	# Pogoda przyciemnia i barwi tę bazę (decyzja 014).
	if weather_fx:
		weather_fx.set_base(t)


func _build_world() -> void:
	# Niebo z chmurami i nisko stojące słońce: odbicia na wodzie i horyzont w kamerze dowódcy.
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = preload("res://assets/shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.2
	env.fog_enabled = true
	# Mgła w kolorze horyzontu nieba: daleka woda płynnie znika w niebie.
	env.fog_light_color = Color(0.66, 0.74, 0.80)
	# Mgła tylko w oddali (horyzont w kamerze dowódcy); kamery strategiczne stoją 60 m nad wodą.
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 70.0
	env.fog_depth_end = 260.0
	env.fog_depth_curve = 1.6
	env.fog_sky_affect = 0.0
	env.ssao_enabled = true
	# Mgła wolumetryczna (wydanie 3.3): bardzo rzadka przy ładnej pogodzie, gęstsza w deszczu.
	# Gęstość ustawia WeatherFx; tu kształt: rozpraszanie w przód daje smugi pod słońce.
	env.volumetric_fog_density = 0.003
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 90.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_ambient_inject = 0.4
	# Delikatne podbicie nasycenia i kontrastu (zamiast płaskiego obrazu z AgX).
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	var world := WorldEnvironment.new()
	world_env = world
	world.environment = env
	add_child(world)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)

	ocean = Ocean.new()
	add_child(ocean)

	# Linia boi rozdzielająca wody obu flot.
	var buoy_red := ShipMeshFactory._mat(Color("#b3261e"), 0.6, 0.1)
	var buoy_white := ShipMeshFactory._mat(Color("#e8e8e2"), 0.6, 0.1)
	for i in 7:
		var buoy := Node3D.new()
		buoy.position = Vector3(0, 0.02, -4.5 + i * 1.5)
		_buoys.append(buoy)
		ShipMeshFactory._cyl(buoy, 0.07, 0.12, 0.2, Vector3(0, 0.05, 0), buoy_red)
		ShipMeshFactory._cyl(buoy, 0.03, 0.06, 0.12, Vector3(0, 0.21, 0), buoy_white)
		add_child(buoy)


# ---------- przepływ gry ----------

## Stałe ziarno partii (-1 = losowe). Używają go zrzuty porównawcze grafiki, żeby ujęcia były te same.
var fixed_seed := -1


func _prepare_session(force_sea := "") -> void:
	if online:
		_contract = {}
	var use_sea := force_sea if force_sea != "" else (sea if _contract.is_empty() and not online and not _boss else Seas.BALTIC)
	session = GameSession.new(fixed_seed, int(_contract["difficulty"]) if not _contract.is_empty() else _difficulty, online, use_sea)
	if _boss and not online and _contract.is_empty():
		session.start_flagship(profile.make_loadout())
	_apply_sea(session.sea)
	if not session.boss:
		hud.hide_boss()
	if session.boss:
		pass
	elif not _contract.is_empty():
		session.start_contract(_contract, profile.make_loadout())
	elif custom and not online:
		var size := session.enemy_board.size
		session.start_custom(custom_salvo, [0, size / 2, size][clampi(custom_reefs, 0, 2)], custom_mines)
	elif rejs and not online:
		session.start_rejs(profile.make_loadout())
	net.session = session
	_weapon = Weapons.BASIC
	_fleets = {}
	_shot_log = []
	notes.clear()
	_recorded = false
	_rewarded = false
	_reward = null
	_turn = 0
	_last_shooter = -1
	_own_hits = {}
	_enemy_sunk = []
	_verdict = {}
	_excluded = {}
	_own_sunk = 0
	# Każda partia ma własny łańcuch pogody; zaczyna od ciszy albo lekkiego wiatru.
	weather = Weather.new(randi(), Weather.Kind.CALM if randf() < 0.6 else Weather.Kind.BREEZE)
	_update_mood(false)
	ocean.clear_ripples()
	player_grid.livery = Skins.livery(profile.skin)
	player_grid.setup(session.player_board, true, "FLOTA WŁASNA")
	enemy_grid.setup(session.enemy_board, false, "WODY WROGA")
	hud.clear_log()
	hud.set_turn_number(0)
	_refresh_cards()


## Plansze, kamera, boje i listy flot dopasowane do akwenu (wydanie 2.6).
func _apply_sea(id: String) -> void:
	var size := Seas.size_of(id)
	var offset := BOARD_OFFSET + (size - FleetRules.BOARD_SIZE) * 0.5
	player_grid.size = size
	enemy_grid.size = size
	player_grid.position.x = -offset
	enemy_grid.position.x = offset
	RenderingServer.global_shader_parameter_set("sea_board_half", size * 0.5)
	for i in _buoys.size():
		_buoys[i].position.z = (-4.5 + i * 1.5) * size / float(FleetRules.BOARD_SIZE)
	var scale := float(offset * 2.0 + size) / float(BOARD_OFFSET * 2.0 + FleetRules.BOARD_SIZE)
	if not is_equal_approx(scale, rig.board_scale):
		rig.board_scale = scale
		rig.set_view(rig.view, false)
	hud.player_card.set_fleet(session.fleet)
	hud.enemy_card.set_fleet(session.enemy_fleet)


## Menu w trakcie bitwy: gra z komputerem jest wstrzymana, sieciowa toczy się dalej.
func _open_menu() -> void:
	if state == State.MENU or hud.menu.visible:
		return
	hud.open_menu(true, not online)
	if not online:
		get_tree().paused = true


func _resume() -> void:
	get_tree().paused = false
	hud.close_menu()


## Porzuca bieżącą bitwę przed rozpoczęciem nowej z menu.
func _abandon() -> void:
	get_tree().paused = false
	director.cancel()
	hud.show_feed(false)
	if state != State.MENU:
		state = State.MENU
		hud.open_menu(false)


func _new_game() -> void:
	# Rozgrzewka stoi pod panelem menu; po jego zamknięciu byłaby widoczna.
	var warmup := get_node_or_null("ShaderWarmup")
	if warmup:
		warmup.queue_free()
	_contract = {}
	_is_replay = false
	_boss = false
	_abandon()
	net.leave()
	online = false
	hud.hide_end()
	var kind := "Własna bitwa" if custom else ("Rejs" if rejs else "Szybka gra")
	var where := "" if sea == Seas.BALTIC else " · " + str(Seas.find(sea)["name"])
	hud.set_mode("%s%s · poziom %s" % [kind, where, DIFFICULTY_NAMES[_difficulty]])
	_prepare_session()
	_enter(State.PLACEMENT)


## Okręt flagowy (wydanie 2.8): bitwa wydarzenia w Rejsie z ulepszeniami gracza.
func _start_flagship() -> void:
	_contract = {}
	_is_replay = false
	_abandon()
	net.leave()
	online = false
	_boss = true
	hud.hide_end()
	_prepare_session()
	var flag_name: String = FLAGSHIP_NAMES[session.seed_value % FLAGSHIP_NAMES.size()]
	hud.set_mode("Okręt flagowy · %s" % flag_name)
	_boss_hp = _flagship_hp()
	hud.show_boss(flag_name, _boss_hp, _boss_hp)
	_enter(State.PLACEMENT)


func _flagship_hp() -> int:
	var ship := session.flagship() if session else null
	if ship == null:
		return 0
	var hp := 0
	for c in ship.cells():
		hp += ship.max_hp_at(c)
	return hp


## Bitwa kontraktu kampanii (wydanie 1.4).
func _start_contract(id: String) -> void:
	var c := Contracts.find(id)
	if c.is_empty() or not Contracts.is_unlocked(id, profile.contract_stars):
		return
	_abandon()
	net.leave()
	online = false
	hud.hide_end()
	_is_replay = false
	_boss = false
	_contract = c
	_prepare_session()
	_update_contract_label()
	_enter(State.PLACEMENT)


## Po wygranym kontrakcie „Jeszcze raz” prowadzi do następnego (wydanie 1.9), po porażce powtarza.
func _next_contract_id() -> String:
	var id := str(_contract["id"])
	var i := Contracts.index_of(id)
	if session != null and session.is_over() and session.player_won() and i + 1 < Contracts.CAMPAIGN.size():
		return str(Contracts.CAMPAIGN[i + 1]["id"])
	return id


func _update_contract_label() -> void:
	if _contract.is_empty():
		return
	var text := "Kontrakt %02d · %s" % [Contracts.index_of(str(_contract["id"])) + 1, _contract["name"]]
	if session.shot_limit > 0:
		text += " · zostało %d strzałów" % session.shots_left()
	hud.set_mode(text)


func _host_game() -> void:
	_is_replay = false
	_abandon()
	net.leave()
	online = true
	_prepare_session()
	net.host()


func _join_game(address: String) -> void:
	_is_replay = false
	if address.strip_edges() == "":
		hud.set_net_status("Wpisz adres IP gospodarza")
		return
	_abandon()
	net.leave()
	online = true
	_prepare_session()
	net.join(address)


func _on_net_connected() -> void:
	hud.hide_end()
	hud.set_mode("Gra sieciowa · " + ("gospodarz" if net.is_host else "gość"))
	_enter(State.PLACEMENT)
	hud.flash_toast("Przeciwnik połączony", Palette.VALID)


func _on_net_match_started(my_turn: bool) -> void:
	_cursor = Vector2i(4, 4)
	_enter(State.PLAYER_TURN if my_turn else State.ENEMY_TURN)


func _on_net_peer_left() -> void:
	var checked := net.was_checked()
	net.leave()
	if session.is_over() and not checked:
		_verdict = {"ok": false, "reason": "przeciwnik rozłączył się przed sprawdzeniem floty"}
		_show_verdict()
	if state == State.OVER:
		hud.flash_toast("Przeciwnik opuścił grę", Palette.TEXT_MUTED)
		return
	if session.is_over():
		# Partia już rozstrzygnięta, tylko animacja trwa: pokaż wynik zamiast menu.
		director.skip_all()
		return
	director.skip_all()
	hud.flash_toast("Przeciwnik się rozłączył", Palette.INVALID)
	net.leave()
	online = false
	_enter(State.MENU)
	hud.set_net_status("Połączenie zakończone")


func _on_net_event(event: ShotEvent) -> void:
	if state != State.ANIMATING:
		_enter(State.ANIMATING)
	var events: Array[ShotEvent] = [event]
	director.play(events)


func _on_net_verified(ok: bool, reason: String) -> void:
	_verdict = {"ok": ok, "reason": reason}
	_show_verdict()


func _show_verdict() -> void:
	if state != State.OVER or _verdict.is_empty():
		return
	if _verdict.ok:
		enemy_grid.reveal_all(Palette.HOLO)
		hud.set_end_note("Flota przeciwnika sprawdzona: wszystkie odpowiedzi były uczciwe.", Palette.VALID)
	else:
		hud.set_end_note("Nie można potwierdzić wyniku: %s." % _verdict.reason, Palette.INVALID)


func _back_to_menu() -> void:
	_is_replay = false
	get_tree().paused = false
	director.cancel()
	net.leave()
	hud.set_net_status("")
	online = false
	director.skip_all()
	hud.hide_end()
	_enter(State.MENU)


func _enter(new_state: State) -> void:
	state = new_state
	if state != State.PLAYER_TURN and state != State.PLACEMENT:
		hud.hide_cell_tag()
	if state == State.MENU:
		hud.open_menu(false)
	elif not hud.menu_in_game:
		# Menu otwarte w trakcie bitwy zostaje (np. gdy w sieci przyjdzie strzał przeciwnika).
		hud.close_menu()
	hud.set_again_visible(not online)
	var fleet_done := _remaining_fleet().is_empty()
	hud.set_placement(state == State.PLACEMENT or state == State.WAITING, session.player_board.ships.size())
	if state != State.PLACEMENT and state != State.WAITING:
		_refresh_cards()
	player_grid.hide_ghost()
	player_grid.set_hover(Vector2i(-1, -1))
	enemy_grid.set_hover(Vector2i(-1, -1))
	enemy_grid.clear_preview()
	match state:
		State.MENU:
			hud.hide_tip()
			hud.hide_boss()
			if not _is_replay and WhatsNew.should_show(profile.news_seen, profile.stat("games")):
				profile.news_seen = WhatsNew.VERSION
				ProfileStore.save_profile(profile)
				hud.whats_new.open()
			elif _should_open_port():
				_port_shown = true
				_open_port()
			hud.set_turn("Oczekiwanie na rozkazy", false)
			hud.set_hint("")
			hud.set_cursor("")
		State.PLACEMENT:
			_tip("placement")
			hud.set_turn("Rozstawienie floty", true)
			hud.set_hint("Mysz/strzałki: pozycja · R lub PPM: obrót · Enter: postaw okręt")
			hud.set_action("GOTOWY" if online else "ROZPOCZNIJ BITWĘ", fleet_done)
			_cursor = Vector2i(0, 0)
			_refresh_cursor()
		State.WAITING:
			hud.set_turn("Czekam na przeciwnika", false)
			hud.set_hint("Przeciwnik kończy rozstawianie floty")
			hud.set_action("CZEKAM…", false)
			hud.set_cursor("")
		State.PLAYER_TURN:
			if session.mode == GameSession.Mode.REJS and not session.loadout.charges.is_empty() and profile.tips_seen.has("aim"):
				_tip("weapons")
			_tip("aim")
			if not online:
				_count_turn(ShotEvent.Shooter.PLAYER)
			if session.salvo:
				hud.set_turn("Salwa · %d %s" % [session.salvo_left, "strzał" if session.salvo_left == 1 else ("strzały" if session.salvo_left < 5 else "strzałów")], true)
			else:
				hud.set_turn("Twoja salwa", true)
			sound.play("ping", -8.0, 0.0)
			hud.set_hint("Q działo · E salwa · F torpeda (R obraca) · G nalot · V sonar · N notatka · wybierz cel na wodach wroga · Spacja pomija animację" if session.mode == GameSession.Mode.REJS else "Wybierz cel na wodach wroga · N notatka · 1/2 zmienia widok · Spacja pomija animację")
			_refresh_cursor()
		State.ENEMY_TURN:
			hud.set_turn("Ruch przeciwnika", false)
			hud.set_hint("Przeciwnik wybiera cel")
			hud.set_action("RUCH PRZECIWNIKA", false)
			hud.set_cursor("")
		State.ANIMATING:
			hud.set_action("SALWA W TOKU", false)
			hud.set_cursor("")
		State.OVER:
			hud.hide_boss()
			if not online:
				enemy_grid.reveal_all(Palette.HOLO)
			hud.set_action("KONIEC BITWY", false)
			var opponent := "Przeciwnik: gracz sieciowy" if online else "Poziom: %s" % DIFFICULTY_NAMES[session.ai.difficulty]
			_grant_rewards()
			_save_record()
			hud.hide_tip()
			if not online:
				_tip("rewards")
			hud.set_end_rewards(_reward_lines())
			var note := "Sprawdzam flotę przeciwnika…" if online and _verdict.is_empty() else ""
			if session.out_of_shots:
				note = "Skończyła się amunicja: limit %d strzałów kontraktu." % session.shot_limit
			hud.set_end_note(note, Palette.TEXT_MUTED)
			hud.set_again_text("NASTĘPNY KONTRAKT" if not _contract.is_empty() and _next_contract_id() != str(_contract["id"]) else "JESZCZE RAZ")
			hud.show_end(session.player_won(), "Tury  %d\n%s\nCelność  %d%%\n%s" % [_turn, _shots_text(), session.accuracy_percent(), opponent])
			_show_verdict()
			if online and _verdict.is_empty():
				# Przeciwnik, który nie ujawni floty w 10 s, nie dostaje potwierdzenia wyniku.
				get_tree().create_timer(10.0).timeout.connect(func():
					if state == State.OVER and online and _verdict.is_empty():
						_verdict = {"ok": false, "reason": "przeciwnik nie ujawnił swojej floty"}
						_show_verdict())
	hud.update_weapons(session, _weapon, state == State.PLAYER_TURN or state == State.ANIMATING or state == State.ENEMY_TURN)


## Zapis partii do dziennika kapitana (wydanie 1.7), raz na partię, bez powtórek i gry sieciowej.
func _save_record() -> void:
	if _recorded or online or _is_replay or _fleets.is_empty() or session == null:
		return
	_recorded = true
	var record := MatchRecord.make(session, _fleets, _shot_log, _turn, Time.get_datetime_string_from_system(false, true))
	history = MatchHistory.push(history, record)
	MatchHistory.save_records(history)


## Powtórka partii z dziennika: plansze odbudowane z zapisu, strzały pokazuje kamera dowódcy.
func _start_replay(record: Dictionary) -> void:
	if not MatchRecord.is_valid(record):
		return
	_abandon()
	net.leave()
	online = false
	hud.hide_end()
	_contract = {}
	_is_replay = true
	_replay_record = record
	var rep := MatchRecord.replay(record)
	_prepare_session(str(rep["sea"]))
	session.player_board = rep["player"]
	session.enemy_board = rep["enemy"]
	session.mode = int(record.get("mode", 0)) as GameSession.Mode
	session.salvo = bool(record.get("salvo", false))
	_rewarded = true
	_recorded = true
	player_grid.setup(session.player_board, true, "FLOTA WŁASNA")
	enemy_grid.setup(session.enemy_board, false, "WODY WROGA")
	_refresh_cards()
	hud.set_mode("Powtórka · %s · %s" % [str(record.get("date", "")).replace("T", " ").left(16), "zwycięstwo" if record.get("won", false) else "porażka"])
	_enter(State.ANIMATING)
	hud.set_turn("Powtórka bitwy", true)
	hud.set_hint("Spacja pomija strzał · Esc pomija resztę powtórki")
	var events: Array[ShotEvent] = rep["events"]
	if events.is_empty():
		_on_queue_finished()
		return
	director.play(events)


func _finish_replay() -> void:
	enemy_grid.reveal_all(Palette.HOLO)
	state = State.OVER
	hud.set_action("KONIEC POWTÓRKI", false)
	hud.set_end_rewards([])
	hud.set_again_text("OBEJRZYJ JESZCZE RAZ")
	hud.set_end_note("Powtórka z dziennika kapitana. Nagrody naliczono w oryginalnej partii.", Palette.TEXT_MUTED)
	var r := _replay_record
	hud.show_end(bool(r.get("won", false)), "Powtórka  %s\nStrzały  %d\nCelność  %d%%\nZatopione  %d · stracone %d" % [str(r.get("date", "")).replace("T", " ").left(16), int(r.get("shots", 0)), int(r.get("accuracy", 0)), int(r.get("sunk", 0)), int(r.get("lost", 0))])


## Nagroda za zakończoną partię (decyzja 010): raz na partię, tylko po jej faktycznym końcu.
func _grant_rewards() -> void:
	if _rewarded or session == null:
		return
	_rewarded = true
	_reward = Progression.finish_match(profile, session.make_summary(), Time.get_date_string_from_system())
	ProfileStore.save_profile(profile)
	hud.refresh_wallet(profile)


## Strzały na ekranie końca. Gdy były salwy lub torpedy, pokazujemy też pola,
## bo celność liczy się po polach.
func _shots_text() -> String:
	if session.cells_fired == session.player_shots:
		return "Strzały  %d\nTrafienia  %d" % [session.player_shots, session.cells_hit]
	return "Strzały  %d (pól: %d)\nTrafione pola  %d" % [session.player_shots, session.cells_fired, session.cells_hit]


## Wiersze nagród na ekranie końca (decyzja 012): ikona, tekst i liczba do odliczenia.
func _reward_lines() -> Array:
	var lines: Array = []
	if _reward == null:
		return lines
	var taper := "  (limit dzienny: 25%%)" if _reward.factor < 1.0 else ""
	var loot_paid := mini(roundi(_reward.loot * _reward.factor), _reward.coins)
	if loot_paid > 0:
		lines.append({"icon": GameIcon.Kind.COIN, "text": "Łup z bitwy  +%d monet", "value": loot_paid, "color": GameIcon.GOLD})
	lines.append({"icon": GameIcon.Kind.COIN, "text": "Nagroda za bitwę  +%d monet" + taper, "value": _reward.coins - loot_paid, "color": GameIcon.GOLD})
	if _reward.commander_coins > 0:
		lines.append({"icon": GameIcon.Kind.ANCHOR, "text": "Kwatermistrz  +%d monet", "value": _reward.commander_coins, "color": GameIcon.GOLD})
	if _reward.first_win_bonus > 0:
		lines.append({"icon": GameIcon.Kind.ANCHOR, "text": "Pierwsza wygrana dnia  +%d monet", "value": _reward.first_win_bonus, "color": GameIcon.GOLD})
	if _reward.achievement_coins > 0 or _reward.medals > 0:
		lines.append({"icon": GameIcon.Kind.MEDAL, "text": "Osiągnięcia  +%d monet, +%d medali" % [_reward.achievement_coins, _reward.medals], "color": Color("#9cc9f0")})
	if not _contract.is_empty():
		var stars := "★".repeat(_reward.contract_stars) + "☆".repeat(3 - _reward.contract_stars)
		var text := "Kontrakt: %s  %s" % [_contract["name"], stars]
		if _reward.contract_coins > 0:
			text += "  +%d monet" % _reward.contract_coins
		if _reward.contract_medals > 0:
			text += ", +%d medali" % _reward.contract_medals
		lines.append({"icon": GameIcon.Kind.STAR, "text": text, "color": GameIcon.GOLD, "badge": _reward.contract_new_stars > 0})
	for id in _reward.missions_done:
		var m := Missions.find(id)
		lines.append({"icon": GameIcon.Kind.ANCHOR, "text": "Misja dnia: %s  +%d monet" % [Missions.describe(m), int(m["coins"])], "color": Palette.VALID})
	if _reward.flagship_coins > 0:
		lines.append({"icon": GameIcon.Kind.SHIP, "text": "Okręt flagowy pokonany  +%d monet, +1 medal" % _reward.flagship_coins, "color": GameIcon.GOLD, "badge": true})
	for id in _reward.weekly_done:
		var w := Weekly.find(id)
		lines.append({"icon": GameIcon.Kind.MEDAL, "text": "Wyzwanie tygodnia: %s  +%d monet, +1 medal" % [Weekly.describe(w), int(w["coins"])], "color": GameIcon.GOLD, "badge": true})
	if _reward.mission_medals > 0:
		lines.append({"icon": GameIcon.Kind.MEDAL, "text": "Komplet misji dnia  +%d medal" % _reward.mission_medals, "color": Color("#9cc9f0"), "badge": true})
	lines.append({"icon": GameIcon.Kind.STAR, "text": "Doświadczenie  +%d XP", "value": _reward.xp, "color": Color("#9cc9f0")})
	for r in _reward.promotions:
		var extra := "  +%d monet" % Career.rank_up_coins(r)
		if Career.rank_up_medals(r) > 0:
			extra += ", +1 medal"
		lines.append({"icon": GameIcon.Kind.ANCHOR, "text": "Awans: %s%s" % [Career.rank_name(r), extra], "color": GameIcon.GOLD, "badge": true, "rank": r})
	for id in _reward.achievements:
		lines.append({"icon": GameIcon.Kind.STAR, "text": str(Achievements.find(id).get("name", id)), "color": GameIcon.GOLD, "badge": true})
	lines.append({"icon": GameIcon.Kind.COIN, "text": "Stan konta  %d monet, %d medali" % [profile.coins, profile.medals], "color": Palette.TEXT_MUTED})
	return lines


func _on_profile_changed() -> void:
	ProfileStore.save_profile(profile)
	hud.refresh_wallet(profile)
	# Nowe malowanie widać od razu, gdy okręty nie biorą udziału w bitwie.
	var livery := Skins.livery(profile.skin)
	if livery != player_grid.livery and (state == State.MENU or state == State.PLACEMENT):
		player_grid.livery = livery
		player_grid.rebuild_ships()


func _select_weapon(weapon: String) -> void:
	if state != State.PLAYER_TURN or online or session.mode != GameSession.Mode.REJS:
		return
	if weapon != Weapons.BASIC and session.weapon_charges(weapon) <= 0:
		hud.flash_toast("Brak ładunków: %s" % Weapons.display_name(weapon), Palette.TEXT_MUTED)
		sound.play("error", -4.0, 0.0)
		return
	_weapon = weapon
	hud.update_weapons(session, _weapon, true)
	_refresh_cursor()


func _count_turn(shooter: int) -> void:
	# Tura zaczyna się salwą strony, która rozpoczęła partię (w sieci: gospodarza),
	# dzięki temu obaj gracze widzą te same numery tur.
	var opener := ShotEvent.Shooter.PLAYER if (not online or net.is_host) else ShotEvent.Shooter.ENEMY
	if shooter != _last_shooter and shooter == opener:
		_turn += 1
		hud.set_turn_number(_turn)
		if _turn > 1 and (_turn - 1) % Weather.TURNS_PER_CHANGE == 0:
			_update_mood(true)
	if _turn == 0:
		_turn = 1
		hud.set_turn_number(_turn)
	_last_shooter = shooter


## Klimat bitwy (decyzja 014): napięcie z wraków i najmniejszej floty (stan pokazany),
## co kilka tur nowa pogoda, czerwone niebo i muzyka do sytuacji.
func _update_mood(change_weather: bool) -> void:
	if weather == null or session == null:
		return
	var fleet := session.fleet.size()
	var own := fleet - _own_sunk
	var enemy := fleet - _enemy_sunk.size()
	var t := Weather.tension(own, enemy, fleet)
	if change_weather:
		weather.advance(t)
	weather_fx.set_weather(weather.kind, t)
	music.mood = Weather.music_for(t, own, enemy)
	if not settings or settings.weather_on:
		var red := Weather.red_amount(t)
		var color := Palette.TEXT_MUTED.lerp(Palette.INVALID, 0.4 + red * 0.6) if red > 0.0 else (Palette.ACCENT if weather.kind == Weather.Kind.STORM else Palette.TEXT_MUTED)
		hud.set_weather(Weather.NAMES[weather.kind], color)
	else:
		hud.set_weather("", Palette.TEXT_MUTED)


func _remaining_fleet() -> Array:
	if session == null:
		return []
	return session.fleet.slice(session.player_board.ships.size())


func _randomize_fleet() -> void:
	if state != State.PLACEMENT:
		return
	session.player_board.ships.clear()
	session.randomize_player_fleet()
	player_grid.rebuild_ships()
	_enter(State.PLACEMENT)


func _clear_fleet() -> void:
	if state != State.PLACEMENT:
		return
	session.player_board.ships.clear()
	player_grid.rebuild_ships()
	_enter(State.PLACEMENT)


func _on_action() -> void:
	match state:
		State.PLACEMENT:
			_start_battle()
		State.PLAYER_TURN:
			_fire_at_cursor()


func _start_battle() -> void:
	if not _remaining_fleet().is_empty():
		return
	_cursor = Vector2i(4, 4)
	_shown_streak = 0
	hud.show_streak(0, 0)
	if online:
		_enter(State.WAITING)
		net.set_ready()
	else:
		session.apply_player_armor()
		session.begin_battle()
		_fleets = {"player": MatchRecord.snapshot_board(session.player_board), "enemy": MatchRecord.snapshot_board(session.enemy_board)}
		_enter(State.PLAYER_TURN)


func _place_at_cursor() -> void:
	var remaining := _remaining_fleet()
	if remaining.is_empty():
		return
	if session.player_board.place_ship(_cursor, remaining[0], _horizontal) != null:
		sound.play("click", -2.0)
		player_grid.rebuild_ships()
		_enter(State.PLACEMENT)
	else:
		hud.flash_toast("Tu nie zmieścisz okrętu", Palette.INVALID)
		sound.play("error", -4.0, 0.0)


func _fire_at_cursor() -> void:
	if not session.enemy_board.in_bounds(_cursor):
		return
	if _weapon == Weapons.SONAR and not online:
		_scan_at_cursor()
		return
	if _weapon != Weapons.BASIC and not online:
		var volley := session.player_fire(_weapon, _cursor, _torpedo_horizontal)
		if volley.is_empty():
			hud.flash_toast("Ta broń nie ma tu celu", Palette.TEXT_MUTED)
			sound.play("error", -4.0, 0.0)
			return
		if session.weapon_charges(_weapon) <= 0:
			_weapon = Weapons.BASIC
		_enter(State.ANIMATING)
		_play(volley)
		return
	if _is_excluded(_cursor):
		hud.flash_toast("Tu nie może stać okręt: pole obok zatopionego", Palette.TEXT_MUTED)
		sound.play("error", -4.0, 0.0)
		return
	if online:
		if not net.fire(_cursor):
			hud.flash_toast("To pole było już ostrzelane", Palette.TEXT_MUTED)
			sound.play("error", -4.0, 0.0)
			return
		_enter(State.ANIMATING)
		hud.set_turn("Salwa w drodze", true)
		return
	var events := session.player_shoot(_cursor)
	if events.is_empty():
		hud.flash_toast("To pole było już ostrzelane", Palette.TEXT_MUTED)
		sound.play("error", -4.0, 0.0)
		return
	_enter(State.ANIMATING)
	_play(events)


## Pokazuje strzały i dopisuje je do zapisu partii (gra z komputerem, nie powtórka).
func _play(events: Array[ShotEvent]) -> void:
	if not online and not _is_replay:
		for e in events:
			_shot_log.append(MatchRecord.shot_entry(e))
	director.play(events)


## Dostępność (wydanie 1.9): łagodne błyski piorunów i przyciski bez podskoków.
func _apply_calm() -> void:
	weather_fx.flash_scale = 0.15 if settings.calm_mode else 1.0
	UiTheme.calm = settings.calm_mode
	director.calm = settings.calm_mode


## Porada samouczka (wydanie 1.9): raz na gracza, przy pierwszej okazji. Nie w powtórce.
func _tip(id: String) -> void:
	if _is_replay or not Tutorial.should_show(id, profile.tips_seen, profile.tips_on):
		return
	profile.tips_seen[id] = true
	ProfileStore.save_profile(profile)
	hud.show_tip(Tutorial.title(id), Tutorial.text(id))


## Notatka na polu wroga (wydanie 1.8): N albo środkowy przycisk zmienia woda / podejrzenie / brak.
func _cycle_note(cell: Vector2i) -> void:
	if not session.enemy_board.in_bounds(cell) or not session.enemy_board.can_target(cell):
		hud.flash_toast("Notatki stawiasz na nieznanych polach", Palette.TEXT_MUTED)
		return
	var kind := notes.cycle(cell)
	enemy_grid.show_note(cell, kind)
	sound.play("click", -8.0)
	var tag := _describe_cell(cell)
	hud.flash_toast(tag[0], tag[1])


func _set_note(cell: Vector2i, kind: BoardNotes.Kind) -> void:
	if not session.enemy_board.in_bounds(cell) or not session.enemy_board.can_target(cell):
		return
	notes.set_note(cell, kind)
	enemy_grid.show_note(cell, kind)


## Sonar (wydanie 1.3): liczba pól okrętów w obszarze 3×3, bez strzału i bez końca tury.
## Pusty obszar wyklucza nieznane pola (jak pola wokół zatopionego okrętu).
func _scan_at_cursor() -> void:
	var count := session.player_scan(_cursor)
	if count < 0:
		hud.flash_toast("Sonar nie ma tu czego szukać", Palette.TEXT_MUTED)
		sound.play("error", -4.0, 0.0)
		return
	sound.play("ping", -2.0, 0.0)
	enemy_grid.add_ripple(_cursor, 1.4)
	enemy_grid.show_sonar(_cursor, count)
	var name := BoardGrid3D.cell_name(_cursor)
	if count == 0:
		for c in Weapons.footprint(Weapons.SONAR, _cursor, true, session.enemy_board):
			if session.enemy_board.cell_state(c) == BoardModel.CellState.UNKNOWN:
				_excluded[c] = true
				if auto_exclude:
					enemy_grid.show_excluded(c)
		hud.flash_toast("Sonar · %s: czysto, w tym obszarze nie ma okrętów" % name, Palette.MISS)
	else:
		hud.flash_toast("Sonar · %s: echo z %d %s" % [name, count, "pola" if count == 1 else "pól"], Palette.HIT)
	if session.weapon_charges(Weapons.SONAR) <= 0:
		_weapon = Weapons.BASIC
	hud.update_weapons(session, _weapon, true)
	_refresh_cursor()


func _on_sequence_started(event: ShotEvent) -> void:
	var mine := event.shooter == ShotEvent.Shooter.PLAYER
	_count_turn(event.shooter)
	hud.set_turn("Twoja salwa" if mine else "Przeciwnik prowadzi ostrzał", mine)
	if director.uses_scope(event):
		return  # lornetka pokazuje pole i status w wizjerze
	hud.flash_toast(("Namierzam %s" if mine else "Wróg namierza %s") % BoardGrid3D.cell_name(event.cell), Palette.ACCENT if mine else Palette.TEXT_MUTED)


func _on_camera_entered(event: ShotEvent) -> void:
	if director.uses_scope(event):
		# Lornetka ma własny wizjer i odczyty; z ujęcia zostaje tylko podpowiedź pomijania.
		hud.show_feed(true, "", false)
		return
	var who := "SALWA WŁASNA" if event.shooter == ShotEvent.Shooter.PLAYER else "OSTRZAŁ WROGA"
	hud.show_feed(true, "KAMERA DOWÓDCY  ·  %s  ·  CEL %s" % [who, BoardGrid3D.cell_name(event.cell)])


func _on_event_presented(event: ShotEvent) -> void:
	hud.show_feed(false)
	if event.shooter == ShotEvent.Shooter.PLAYER:
		match event.result:
			BoardModel.ShotResult.HIT:
				_tip("hit")
			BoardModel.ShotResult.MISS:
				_tip("miss")
			BoardModel.ShotResult.SUNK:
				_tip("sunk")
			BoardModel.ShotResult.DAMAGED:
				_tip("armor")
	if event.shooter == ShotEvent.Shooter.PLAYER and notes.get_note(event.cell) != BoardNotes.Kind.NONE:
		notes.set_note(event.cell, BoardNotes.Kind.NONE)
		enemy_grid.show_note(event.cell, 0)
	_update_contract_label()
	if event.loot > 0 and not _is_replay:
		_fly_loot(event)
	if session.boss and event.shooter == ShotEvent.Shooter.PLAYER and event.ship and event.ship == session.flagship() and event.result != BoardModel.ShotResult.MISS:
		_boss_hp = maxi(0, _boss_hp - 1)
		hud.update_boss(_boss_hp, event.result == BoardModel.ShotResult.SUNK)
	if event.shooter == ShotEvent.Shooter.PLAYER and not _is_replay:
		_show_streak(event)
	var mine := event.shooter == ShotEvent.Shooter.PLAYER
	var cell := BoardGrid3D.cell_name(event.cell)
	hud.add_log(maxi(_turn, 1), mine, cell, event.result)
	if event.result != BoardModel.ShotResult.MISS:
		if mine:
			if event.result == BoardModel.ShotResult.SUNK and event.ship:
				_enemy_sunk.append(event.ship.length)
				_exclude_around(event.ship)
		elif event.result != BoardModel.ShotResult.DAMAGED:
			# Pole z pancerzem, które wytrzymało, nie jest jeszcze zniszczone.
			var idx := session.player_board.ships.find(event.ship)
			if idx >= 0:
				_own_hits[idx] = _own_hits.get(idx, 0) + 1
			if event.result == BoardModel.ShotResult.SUNK:
				_own_sunk += 1
		_refresh_cards()
		if event.result == BoardModel.ShotResult.SUNK:
			_update_mood(false)
	if event.mine:
		hud.flash_toast(("Mina! · %s · tracisz kolejkę" if mine else "Wróg wszedł na minę · %s · traci kolejkę") % cell if not session.salvo else ("Mina! · %s · koniec salwy" if mine else "Wróg wszedł na minę · %s") % cell, Palette.HIT)
		return
	match event.result:
		BoardModel.ShotResult.MISS:
			hud.flash_toast(("Pudło · %s" if mine else "Wróg spudłował · %s") % cell, Palette.MISS)
		BoardModel.ShotResult.HIT:
			hud.flash_toast(("Trafiony · %s" if mine else "Wróg trafił · %s") % cell, Palette.HIT)
		BoardModel.ShotResult.DAMAGED:
			hud.flash_toast(("Pancerz wytrzymał · %s · ruch wroga" if mine else "Twój pancerz wytrzymał · %s · Twój ruch") % cell, Palette.ARMOR)
		BoardModel.ShotResult.SUNK:
			var cls: String = ShipMeshFactory.CLASS_NAMES.get(event.ship.length if event.ship else 1, "Okręt")
			var total := session.enemy_fleet.size() if mine else session.fleet.size()
			var lost := _enemy_sunk.size() if mine else _own_sunk  # stan pokazany, nie logiki
			hud.show_sunk_banner(cls, mine, total - lost)


## Łup z trafienia leci z pola na planszy wroga do paska u góry (wydanie 2.3).
func _fly_loot(event: ShotEvent) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var world := enemy_grid.cell_center(event.cell)
	var from := get_viewport().get_visible_rect().size / 2.0
	if not cam.is_position_behind(world):
		from = cam.unproject_position(world)
	hud.fly_coins(from, event.loot, event.loot * RewardCalculator.daily_factor(_games_today()))


## Seria trafień (wydanie 2.4): napis rośnie z każdym trafieniem, a próg premii brzmi wyżej.
var _shown_streak := 0


func _show_streak(event: ShotEvent) -> void:
	var broken := _shown_streak if event.streak == 0 else 0
	_shown_streak = event.streak
	hud.show_streak(event.streak, BattleLoot.streak_bonus(event.streak), broken)
	if event.streak >= BattleLoot.STREAK_STEP and event.streak % BattleLoot.STREAK_STEP == 0:
		sound.play("coin", -4.0, 0.0, 0.75 + 0.25 * (event.streak / BattleLoot.STREAK_STEP))


## Port co dzień (wydanie 2.5): przy pierwszym wejściu do menu w danej sesji, gdy czeka nagroda.
## Tylko w prawdziwej grze (narzędzia zrzutów i testy dodają grę jako zwykły węzeł).
var _port_shown := false


func _should_open_port() -> bool:
	return not _port_shown and not _is_replay and get_tree().current_scene == self \
		and profile.stat("games") > 0 and DailyReward.can_claim(profile, _today())


func _today() -> String:
	return Time.get_date_string_from_system()


func _open_port() -> void:
	hud.port.open(profile, _today())


func _claim_daily() -> void:
	var before := profile.coins
	var r := DailyReward.claim(profile, _today())
	if r.is_empty():
		return
	Progression.award(profile)
	ProfileStore.save_profile(profile)
	var gained := profile.coins - before
	var day := int(r["day"])
	var delay := hud.port.play_claim(day, bool(r.get("chest", false)))
	var from := hud.port.tile_center(day)
	get_tree().create_timer(delay).timeout.connect(func():
		sound.play("coin", -4.0, 0.0, 0.8)
		hud.fly_coins(from, clampi(gained / 10, 3, 10), float(gained), true))
	get_tree().create_timer(delay + 1.6).timeout.connect(func():
		hud.refresh_wallet(profile)
		if hud.port.visible:
			hud.port.refresh())


func _on_puzzle_solved() -> void:
	var before := profile.coins
	if FleetPuzzle.reward(profile, _today()).is_empty():
		return
	Progression.award(profile)
	ProfileStore.save_profile(profile)
	sound.play("coin", -4.0, 0.0, 1.2)
	hud.fly_coins(hud.puzzle.board_center(), 8, float(profile.coins - before), true)
	get_tree().create_timer(1.6).timeout.connect(func(): hud.refresh_wallet(profile))


## Partie rozegrane dziś (do mnożnika dziennego łupu na pasku).
func _games_today() -> int:
	return profile.games_today if profile.day == Time.get_date_string_from_system() else 0


func _exclude_around(ship: Ship) -> void:
	for cell in session.enemy_board.neighbours_of(ship):
		if session.enemy_board.cell_state(cell) == BoardModel.CellState.UNKNOWN:
			_excluded[cell] = true
			if auto_exclude:
				enemy_grid.show_excluded(cell)


## W sieci kropki są tylko podpowiedzią: zgłoszenia zatopień przychodzą od przeciwnika
## i są sprawdzane dopiero po partii, więc fałszywe nie mogą zablokować strzału.
func _is_excluded(cell: Vector2i) -> bool:
	return auto_exclude and not online and _excluded.has(cell)


func _refresh_cards() -> void:
	hud.player_card.set_state(_own_hits)
	# Wróg: znamy tylko zatopione okręty, przypisujemy je do wierszy o tej samej długości.
	var enemy_state := {}
	var used := {}
	for length in _enemy_sunk:
		for i in session.enemy_fleet.size():
			if session.enemy_fleet[i] == length and not used.has(i):
				used[i] = true
				enemy_state[i] = length
				break
	hud.enemy_card.set_state(enemy_state)


func _on_queue_finished() -> void:
	hud.show_feed(false)
	if state == State.MENU:
		return
	if _is_replay:
		_finish_replay()
		return
	if session.is_over():
		_enter(State.OVER)
	elif online:
		_enter(State.PLAYER_TURN if net.my_turn else State.ENEMY_TURN)
	else:
		_enter(State.PLAYER_TURN)


func _set_view(view: CameraRig.View) -> void:
	rig.set_view(view)
	hud.set_view_buttons(view)


# ---------- wejście ----------

func _active_grid() -> BoardGrid3D:
	return player_grid if state == State.PLACEMENT else enemy_grid


func _refresh_cursor() -> void:
	var grid := _active_grid()
	if state == State.PLACEMENT:
		var remaining := _remaining_fleet()
		if remaining.is_empty():
			player_grid.hide_ghost()
			player_grid.set_hover(Vector2i(-1, -1))
			hud.set_cursor("")
			return
		var valid := session.player_board.can_place(_cursor, remaining[0], _horizontal)
		player_grid.show_ghost(_cursor, remaining[0], _horizontal, valid)
		player_grid.set_hover(_cursor, Palette.VALID if valid else Palette.INVALID)
	elif state == State.PLAYER_TURN:
		var open := false
		var label := ""
		var preview: Array[Vector2i] = []
		if _weapon == Weapons.BASIC or online:
			var unknown := session.enemy_board.can_target(_cursor)
			open = unknown and not _is_excluded(_cursor)
			label = "OGNIA  ·  %s" % BoardGrid3D.cell_name(_cursor)
			if not unknown:
				label = "POLE OSTRZELANE"
			elif not open:
				label = "POLE WYKLUCZONE"
		else:
			var targets := Weapons.targets(_weapon, _cursor, _torpedo_horizontal, session.enemy_board)
			open = not targets.is_empty()
			preview = Weapons.footprint(_weapon, _cursor, _torpedo_horizontal, session.enemy_board)
			label = "%s  ·  %s" % [Weapons.display_name(_weapon).to_upper(), BoardGrid3D.cell_name(_cursor)] if open else "BRAK CELU"
		grid.set_hover(_cursor, Palette.ACCENT if open else Palette.TEXT_MUTED)
		grid.show_preview(preview)
		hud.set_action(label, open)
	hud.set_cursor(BoardGrid3D.cell_name(_cursor))


func _unhandled_input(event: InputEvent) -> void:
	if hud.menu.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				_set_view(CameraRig.View.MAP)
			KEY_2:
				_set_view(CameraRig.View.DIORAMA)
			KEY_SPACE:
				if state == State.ANIMATING:
					director.skip_current()
					get_viewport().set_input_as_handled()
					return
			KEY_ESCAPE:
				if state == State.ANIMATING:
					director.skip_all()
				else:
					_open_menu()
				get_viewport().set_input_as_handled()
				return
			KEY_R:
				if state == State.PLACEMENT:
					_horizontal = not _horizontal
					_refresh_cursor()
				elif state == State.PLAYER_TURN and _weapon == Weapons.TORPEDO:
					_torpedo_horizontal = not _torpedo_horizontal
					_refresh_cursor()
			KEY_Q:
				_select_weapon(Weapons.BASIC)
			KEY_E:
				_select_weapon(Weapons.SALVO)
			KEY_F:
				_select_weapon(Weapons.TORPEDO)
			KEY_N:
				if state == State.PLAYER_TURN:
					_cycle_note(_cursor)
			KEY_G:
				_select_weapon(Weapons.AIRSTRIKE)
			KEY_V:
				_select_weapon(Weapons.SONAR)
			KEY_TAB:
				if state != State.MENU:
					hud.toggle_focus()
					get_viewport().set_input_as_handled()

	if state != State.PLACEMENT and state != State.PLAYER_TURN:
		return

	if event is InputEventMouseMotion:
		var p = rig.pick_table_point(event.position)
		var cell := _active_grid().world_to_cell(p) if p != null else Vector2i(-1, -1)
		if cell.x >= 0 and cell != _cursor:
			_cursor = cell
			_refresh_cursor()
		if cell.x >= 0:
			var tag := _describe_cell(cell)
			hud.show_cell_tag(tag[0], tag[1], event.position)
		else:
			hud.hide_cell_tag()
	elif event is InputEventMouseButton and event.pressed:
		var p = rig.pick_table_point(event.position)
		var cell := _active_grid().world_to_cell(p) if p != null else Vector2i(-1, -1)
		if event.button_index == MOUSE_BUTTON_RIGHT and state == State.PLACEMENT:
			_horizontal = not _horizontal
			_refresh_cursor()
		elif event.button_index == MOUSE_BUTTON_RIGHT and state == State.PLAYER_TURN and cell.x >= 0:
			_cursor = cell
			_refresh_cursor()
			_open_cell_menu(cell, event.position)
		elif event.button_index == MOUSE_BUTTON_MIDDLE and state == State.PLAYER_TURN and cell.x >= 0:
			_cycle_note(cell)
		elif event.button_index == MOUSE_BUTTON_LEFT and cell.x >= 0:
			_cursor = cell
			_activate()
	elif event is InputEventKey and event.pressed:
		var move := Vector2i.ZERO
		match event.keycode:
			KEY_LEFT, KEY_A: move = Vector2i.LEFT
			KEY_RIGHT, KEY_D: move = Vector2i.RIGHT
			KEY_UP, KEY_W: move = Vector2i.UP
			KEY_DOWN, KEY_S: move = Vector2i.DOWN
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_activate()
				get_viewport().set_input_as_handled()
				return
		if move != Vector2i.ZERO:
			hud.hide_cell_tag()
			_cursor = (_cursor + move).clamp(Vector2i.ZERO, Vector2i(session.player_board.size - 1, session.player_board.size - 1))
			_refresh_cursor()
			get_viewport().set_input_as_handled()


## Etykieta pola przy kursorze (decyzja 013): [tekst, kolor znacznika].
func _describe_cell(cell: Vector2i) -> Array:
	var name := BoardGrid3D.cell_name(cell)
	if state == State.PLACEMENT:
		var remaining := _remaining_fleet()
		if remaining.is_empty():
			return ["%s  ·  flota rozstawiona" % name, Palette.VALID]
		var length: int = remaining[0]
		var valid := session.player_board.can_place(cell, length, _horizontal)
		var cls: String = ShipMeshFactory.CLASS_NAMES.get(length, "Okręt")
		return ["%s  ·  %s (%d)  ·  %s" % [name, cls, length, "R lub PPM obraca" if valid else "tu się nie zmieści, R lub PPM obraca"], Palette.VALID if valid else Palette.INVALID]
	match session.enemy_board.cell_state(cell):
		BoardModel.CellState.MISS:
			return ["%s  ·  pudło" % name, Palette.MISS]
		BoardModel.CellState.HIT:
			return ["%s  ·  trafiony, dobij go  ·  PPM menu" % name, Palette.HIT]
		BoardModel.CellState.SUNK:
			return ["%s  ·  zatopiony" % name, Palette.SUNK]
		BoardModel.CellState.DAMAGED:
			return ["%s  ·  pancerz wytrzymał, strzel jeszcze raz  ·  PPM menu" % name, Palette.ARMOR]
	if _is_excluded(cell):
		return ["%s  ·  tu nie może stać okręt" % name, Palette.TEXT_MUTED]
	match notes.get_note(cell):
		BoardNotes.Kind.WATER:
			return ["%s  ·  Twoja notatka: woda  ·  N zmienia" % name, Palette.MISS]
		BoardNotes.Kind.SUSPECT:
			return ["%s  ·  Twoja notatka: tu może być okręt  ·  N zmienia" % name, Palette.HIT]
	return ["%s  ·  nieznane wody  ·  PPM menu" % name, Palette.ACCENT]


## Menu pod prawym przyciskiem na wodach wroga: wybór broni i widoku dla tego pola.
func _open_cell_menu(cell: Vector2i, at: Vector2) -> void:
	_menu_cell = cell
	var items: Array = []
	var basic_ok := session.enemy_board.can_target(cell) and not _is_excluded(cell)
	items.append({"id": 0, "text": "Ogień z działa", "disabled": not basic_ok})
	if session.mode == GameSession.Mode.REJS and not online:
		var salvo := session.weapon_charges(Weapons.SALVO)
		items.append({"id": 1, "text": "Salwa krzyżowa  (ładunki: %d)" % salvo, "disabled": salvo <= 0 or Weapons.targets(Weapons.SALVO, cell, true, session.enemy_board).is_empty()})
		var torpedo := session.weapon_charges(Weapons.TORPEDO)
		items.append({"id": 2, "text": "Torpeda w prawo  (ładunki: %d)" % torpedo, "disabled": torpedo <= 0 or Weapons.targets(Weapons.TORPEDO, cell, true, session.enemy_board).is_empty()})
		items.append({"id": 3, "text": "Torpeda w dół  (ładunki: %d)" % torpedo, "disabled": torpedo <= 0 or Weapons.targets(Weapons.TORPEDO, cell, false, session.enemy_board).is_empty()})
		for extra in [[4, Weapons.AIRSTRIKE], [5, Weapons.SONAR]]:
			var w: String = extra[1]
			if int(session.loadout.charges.get(w, 0)) > 0:
				var left := session.weapon_charges(w)
				items.append({"id": extra[0], "text": "%s  (ładunki: %d)" % [Weapons.display_name(w), left], "disabled": left <= 0 or Weapons.targets(w, cell, true, session.enemy_board).is_empty()})
	if session.enemy_board.can_target(cell):
		items.append({"separator": "Notatka (N)"})
		items.append({"id": 20, "text": "Woda", "disabled": notes.get_note(cell) == BoardNotes.Kind.WATER})
		items.append({"id": 21, "text": "Tu może być okręt", "disabled": notes.get_note(cell) == BoardNotes.Kind.SUSPECT})
		if notes.get_note(cell) != BoardNotes.Kind.NONE:
			items.append({"id": 22, "text": "Usuń notatkę"})
	items.append({"separator": "Widok"})
	items.append({"id": 10, "text": "Mapa 2D  [1]"})
	items.append({"id": 11, "text": "Izometria  [2]"})
	hud.show_cell_menu("Pole %s" % BoardGrid3D.cell_name(cell), items, at)


func _on_cell_menu(id: int) -> void:
	if id == 10:
		_set_view(CameraRig.View.MAP)
		return
	if id == 11:
		_set_view(CameraRig.View.DIORAMA)
		return
	if state != State.PLAYER_TURN or _menu_cell.x < 0:
		return
	if id >= 20 and id <= 22:
		_set_note(_menu_cell, [BoardNotes.Kind.WATER, BoardNotes.Kind.SUSPECT, BoardNotes.Kind.NONE][id - 20])
		return
	_cursor = _menu_cell
	match id:
		0:
			_weapon = Weapons.BASIC
		1:
			_weapon = Weapons.SALVO
		2, 3:
			_weapon = Weapons.TORPEDO
			_torpedo_horizontal = id == 2
		4:
			_weapon = Weapons.AIRSTRIKE
		5:
			_weapon = Weapons.SONAR
	hud.update_weapons(session, _weapon, true)
	_refresh_cursor()
	_fire_at_cursor()


func _activate() -> void:
	if state == State.PLACEMENT:
		_place_at_cursor()
	elif state == State.PLAYER_TURN:
		_fire_at_cursor()


func _apply_display() -> void:
	var w := get_window()
	# Skalowanie interfejsu zostało usunięte (wersja 0.1.0 mogła zapisać za dużą skalę).
	w.content_scale_factor = 1.0
	if DisplayServer.get_name() == "headless":
		return
	var want := Window.MODE_FULLSCREEN if settings.fullscreen else Window.MODE_WINDOWED
	if w.mode != want and not (want == Window.MODE_WINDOWED and w.mode == Window.MODE_MAXIMIZED):
		w.mode = want


func _exit_tree() -> void:
	# Statyczne wywołanie trzyma odwołanie do tej gry; bez wyczyszczenia Godot przy zamykaniu
	# zwalniał je dwa razy (błąd pamięci wykryty fuzzem, decyzja 013).
	UiTheme.hover_callback = Callable()
