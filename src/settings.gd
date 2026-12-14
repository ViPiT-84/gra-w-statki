class_name GameSettings
extends RefCounted
## Ustawienia gracza zapisywane w user://ustawienia.cfg.

const PATH := "user://ustawienia.cfg"
## Wersja zapisu; 2 = domyślne z 0.3.0 (tempo 1,5×, kamera tylko przy trafieniach).
const FORMAT := 2

var volume := 0.8
var fullscreen := false
var anim_speed := 1.5
var camera_mode := 1  # AttackDirector.CameraMode (1 = tylko trafienia)
var shot_view := 1  # AttackDirector.ShotView: 0 kamera dowódcy, 1 lornetka (wydanie 4.3)
var show_fleets := true
var show_log := true
var show_hints := true
var auto_exclude := true
var sound_on := true
var quality := -1  # Game.QUALITY: 0 niska, 1 średnia, 2 wysoka, 3 Ultra; -1 = dobierz przy starcie (4.0)
var time_of_day := 0  # Game.TIMES_OF_DAY: 0 dzień, 1 zachód słońca
var player_name := "Dowódca"
var music_on := true
var weather_on := true  # pogoda dynamiczna i klimat bitwy (decyzja 014)
var calm_mode := false  # dostępność (wydanie 1.9): słabsze błyski piorunów, bez podskakujących przycisków


static func load_or_default() -> GameSettings:
	var s := GameSettings.new()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		s.volume = clampf(float(cfg.get_value("audio", "volume", s.volume)), 0.0, 1.0)
		s.sound_on = bool(cfg.get_value("audio", "on", s.sound_on))
		s.music_on = bool(cfg.get_value("audio", "music", s.music_on))
		s.weather_on = bool(cfg.get_value("view", "weather", s.weather_on))
		s.calm_mode = bool(cfg.get_value("view", "calm", s.calm_mode))
		s.fullscreen = bool(cfg.get_value("display", "fullscreen", s.fullscreen))
		s.anim_speed = clampf(float(cfg.get_value("view", "anim_speed", s.anim_speed)), 1.0, 2.0)
		s.camera_mode = clampi(int(cfg.get_value("view", "camera_mode", s.camera_mode)), 0, 2)
		s.shot_view = clampi(int(cfg.get_value("view", "shot_view", s.shot_view)), 0, 1)
		s.show_fleets = bool(cfg.get_value("view", "fleets", s.show_fleets))
		s.show_log = bool(cfg.get_value("view", "log", s.show_log))
		s.show_hints = bool(cfg.get_value("view", "hints", s.show_hints))
		s.auto_exclude = bool(cfg.get_value("game", "auto_exclude", s.auto_exclude))
		s.quality = clampi(int(cfg.get_value("view", "quality", s.quality)), -1, 3)
		s.time_of_day = clampi(int(cfg.get_value("view", "time_of_day", s.time_of_day)), 0, 1)
		if int(cfg.get_value("meta", "format", 1)) < FORMAT:
			# Zapis sprzed 0.3.0 trzymał stare domyślne; przechodzimy na nowe raz.
			s.anim_speed = 1.5
			s.camera_mode = 1
	return s


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "format", FORMAT)
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("audio", "on", sound_on)
	cfg.set_value("audio", "music", music_on)
	cfg.set_value("view", "weather", weather_on)
	cfg.set_value("view", "calm", calm_mode)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("view", "anim_speed", anim_speed)
	cfg.set_value("view", "camera_mode", camera_mode)
	cfg.set_value("view", "shot_view", shot_view)
	cfg.set_value("view", "fleets", show_fleets)
	cfg.set_value("view", "log", show_log)
	cfg.set_value("view", "hints", show_hints)
	cfg.set_value("game", "auto_exclude", auto_exclude)
	cfg.set_value("view", "time_of_day", time_of_day)
	cfg.set_value("view", "quality", quality)
	cfg.save(PATH)
