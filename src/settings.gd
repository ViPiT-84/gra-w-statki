class_name GameSettings
extends RefCounted
## Ustawienia gracza zapisywane w user://ustawienia.cfg.

const PATH := "user://ustawienia.cfg"

var volume := 0.8
var fullscreen := false
var anim_speed := 1.0
var camera_mode := 0  # AttackDirector.CameraMode
var show_fleets := true
var show_log := true
var show_hints := true
var auto_exclude := true
var sound_on := true
var player_name := "Dowódca"


static func load_or_default() -> GameSettings:
	var s := GameSettings.new()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		s.volume = clampf(float(cfg.get_value("audio", "volume", s.volume)), 0.0, 1.0)
		s.sound_on = bool(cfg.get_value("audio", "on", s.sound_on))
		s.fullscreen = bool(cfg.get_value("display", "fullscreen", s.fullscreen))
		s.anim_speed = clampf(float(cfg.get_value("view", "anim_speed", s.anim_speed)), 1.0, 2.0)
		s.camera_mode = clampi(int(cfg.get_value("view", "camera_mode", s.camera_mode)), 0, 2)
		s.show_fleets = bool(cfg.get_value("view", "fleets", s.show_fleets))
		s.show_log = bool(cfg.get_value("view", "log", s.show_log))
		s.show_hints = bool(cfg.get_value("view", "hints", s.show_hints))
		s.auto_exclude = bool(cfg.get_value("game", "auto_exclude", s.auto_exclude))
	return s


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("audio", "on", sound_on)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("view", "anim_speed", anim_speed)
	cfg.set_value("view", "camera_mode", camera_mode)
	cfg.set_value("view", "fleets", show_fleets)
	cfg.set_value("view", "log", show_log)
	cfg.set_value("view", "hints", show_hints)
	cfg.set_value("game", "auto_exclude", auto_exclude)
	cfg.save(PATH)
