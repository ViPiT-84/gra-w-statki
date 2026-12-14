class_name MusicPlayer
extends Node
## Odtwarzacz muzyki (decyzja 014): trzy pętle z MusicBank grają równolegle,
## a słychać tę, którą wybiera klimat bitwy. Zmiana nastroju to płynne
## przenikanie (ok. 4 s). Utwory liczą się w osobnym wątku, żeby start gry nie stał.
## W przeglądarce (eksport bez wątków) liczenie trwałoby minuty i zatrzymałoby grę,
## więc tam grają gotowe nagrania tych samych utworów z `assets/music/` (decyzja 024).

const FADE_SECONDS := 4.0
const BASE_DB := -10.0
## Gotowe nagrania w kolejności Weather.Music (CALM, SAD, THREAT): surowe 16 bit, mono, MusicBank.RATE.
## Odświeża je `tools/bake_music.gd`, gdy zmienia się MusicBank.
const BAKED := ["res://assets/music/calm.pcm", "res://assets/music/sad.pcm", "res://assets/music/threat.pcm"]

## Muzyka włączona w ustawieniach i dźwięk gry włączony.
var enabled := true:
	set(value):
		enabled = value
		for p in _players:
			p.stream_paused = not value
var volume := 1.0
var mood: int = Weather.Music.CALM

var _players: Array[AudioStreamPlayer] = []
var _gains: Array[float] = [0.0, 0.0, 0.0]
var _bank := MusicBank.new()
var _thread: Thread


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 3:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		add_child(p)
		_players.append(p)
	if Platform.is_web():
		_load_baked.call_deferred(0)
		return
	_thread = Thread.new()
	_thread.start(_generate)


## Jedno nagranie na klatkę, najpierw spokojne (to słychać w menu).
func _load_baked(i: int) -> void:
	if i >= BAKED.size() or not is_inside_tree():
		return
	var bytes := FileAccess.get_file_as_bytes(BAKED[i])
	if not bytes.is_empty():
		_attach(i, baked_stream(bytes))
	_load_baked.call_deferred(i + 1)


static func baked_stream(bytes: PackedByteArray) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = MusicBank.RATE
	s.stereo = false
	s.data = bytes
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = bytes.size() / 2
	return s


func _generate() -> void:
	# Najpierw spokojny utwór: tego słychać w menu.
	for kind in [Weather.Music.CALM, Weather.Music.THREAT, Weather.Music.SAD]:
		if _bank.stop:
			return
		var stream := _bank.track(kind)
		_attach.call_deferred(kind, stream)


func _attach(kind: int, stream: AudioStreamWAV) -> void:
	var p := _players[kind]
	p.stream = stream
	p.play()
	p.stream_paused = not enabled


func is_ready(kind: int) -> bool:
	return _players[kind].stream != null


func _process(delta: float) -> void:
	for i in _players.size():
		var target := 1.0 if (i == mood and enabled) else 0.0
		_gains[i] = move_toward(_gains[i], target, delta / FADE_SECONDS)
		var g := _gains[i] * volume
		_players[i].volume_db = -80.0 if g <= 0.001 else linear_to_db(g) + BASE_DB


func _exit_tree() -> void:
	_bank.stop = true
	if _thread and _thread.is_started():
		_thread.wait_to_finish()
	for p in _players:
		p.stop()
		p.stream = null
