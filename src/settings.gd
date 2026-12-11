class_name GameSettings
extends RefCounted
## Ustawienia gracza zapisywane w user://ustawienia.cfg.

const PATH := "user://ustawienia.cfg"

var volume := 0.8
var fullscreen := false
var ui_scale := 1.0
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
		s.ui_scale = clampf(float(cfg.get_value("display", "ui_scale", s.ui_scale)), 0.8, 2.0)
		s.auto_exclude = bool(cfg.get_value("game", "auto_exclude", s.auto_exclude))
	return s


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("audio", "on", sound_on)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "ui_scale", ui_scale)
	cfg.set_value("game", "auto_exclude", auto_exclude)
	cfg.save(PATH)
