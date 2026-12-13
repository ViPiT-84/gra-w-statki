class_name Sound
extends Node
## Odtwarzacz efektów: pula kanałów, losowa wysokość dla naturalności, wyciszanie
## (tylko dźwięków gry, bez ruszania globalnej szyny Master).

var enabled := true:
	set(value):
		enabled = value
		if _ambient:
			_ambient.stream_paused = not value
		for l in _loops.values():
			(l as AudioStreamPlayer).stream_paused = not value
		if not value:
			for p in _players:
				p.stop()

## Głośność efektów 0..1 (ustawienia).
var volume := 1.0:
	set(value):
		volume = clampf(value, 0.0, 1.0)
		if _ambient:
			_ambient.volume_db = -14.0 + _gain_db()
		for key in _loops:
			set_loop_level(key, _loop_levels.get(key, 0.0))

var _rng := RandomNumberGenerator.new()
var _bank := {}
var _players: Array[AudioStreamPlayer] = []
var _ambient: AudioStreamPlayer
## Pętle pogody (deszcz, wiatr): grają cały czas, a pogoda zmienia tylko ich głośność.
var _loops := {}
var _loop_levels := {}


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
		"coin": SfxBank.coin(),
		"hover": SfxBank.hover(),
		"error": SfxBank.error(),
		"thunder": SfxBank.thunder(_rng),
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
	for key in ["rain", "wind"]:
		var lp := AudioStreamPlayer.new()
		lp.stream = SfxBank.rain_loop(_rng) if key == "rain" else SfxBank.wind_loop(_rng)
		lp.volume_db = -80.0
		add_child(lp)
		lp.play()
		lp.stream_paused = not enabled
		_loops[key] = lp


## Głośność pętli pogody 0..1 (0 = cisza).
func set_loop_level(key: String, level: float) -> void:
	if not _loops.has(key):
		return
	_loop_levels[key] = level
	var p: AudioStreamPlayer = _loops[key]
	p.volume_db = -80.0 if level <= 0.01 else linear_to_db(level) - 10.0 + _gain_db()


## pitch to bazowa wysokość (np. rosnące „dzyń” kolejnych monet łupu).
func play(name: String, volume_db := 0.0, pitch_jitter := 0.06, pitch := 1.0) -> void:
	if not enabled or not _bank.has(name):
		return
	var player := _free_player()
	player.stream = _bank[name]
	player.volume_db = volume_db + _gain_db()
	player.pitch_scale = pitch + _rng.randf_range(-pitch_jitter, pitch_jitter)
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


func _exit_tree() -> void:
	# Zatrzymane pętle nie zostają w pamięci przy wyjściu z gry.
	for p in _loops.values():
		(p as AudioStreamPlayer).stop()
		(p as AudioStreamPlayer).stream = null
	if _ambient:
		_ambient.stop()
		_ambient.stream = null
