class_name Sound
extends Node
## Odtwarzacz efektów: pula kanałów, losowa wysokość dla naturalności, wyciszanie
## (tylko dźwięków gry, bez ruszania globalnej szyny Master).

var enabled := true:
	set(value):
		enabled = value
		if _ambient:
			_ambient.stream_paused = not value
		if not value:
			for p in _players:
				p.stop()

## Głośność efektów 0..1 (ustawienia).
var volume := 1.0:
	set(value):
		volume = clampf(value, 0.0, 1.0)
		if _ambient:
			_ambient.volume_db = -14.0 + _gain_db()

var _rng := RandomNumberGenerator.new()
var _bank := {}
var _players: Array[AudioStreamPlayer] = []
var _ambient: AudioStreamPlayer


func _ready() -> void:
	_rng.seed = 42
	_bank = {
		"splash": SfxBank.splash(_rng),
		"explosion": SfxBank.explosion(_rng),
		"explosion_big": SfxBank.explosion(_rng, true),
		"creak": SfxBank.creak(_rng),
		"launch": SfxBank.launch(_rng),
		"ping": SfxBank.ping(),
		"click": SfxBank.click(),
		"hover": SfxBank.hover(),
		"error": SfxBank.error(),
	}
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_ambient = AudioStreamPlayer.new()
	_ambient.stream = SfxBank.ambient(_rng)
	_ambient.volume_db = -14.0 + _gain_db()
	add_child(_ambient)
	_ambient.play()


func play(name: String, volume_db := 0.0, pitch_jitter := 0.06) -> void:
	if not enabled or not _bank.has(name):
		return
	var player := _free_player()
	player.stream = _bank[name]
	player.volume_db = volume_db + _gain_db()
	player.pitch_scale = 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter)
	player.play()


func _gain_db() -> float:
	return linear_to_db(maxf(volume, 0.001))


func _free_player() -> AudioStreamPlayer:
	var oldest := _players[0]
	for p in _players:
		if not p.playing:
			return p
		if p.get_playback_position() > oldest.get_playback_position():
			oldest = p
	return oldest
