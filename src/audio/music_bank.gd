class_name MusicBank
extends RefCounted
## Muzyka generowana w kodzie (decyzja 014), jak efekty w SfxBank: bez plików audio.
## Trzy zapętlone utwory pod Weather.Music: spokojny (D dorycki), smutny (a-moll)
## i groźny (D frygijski z ostinato i kotłami). Każda nuta liczy fazę od własnego
## początku i zawija się po indeksie, więc pętla nie ma szwu.

const RATE := 22050

## Ustawiane z wątku głównego, gdy gra się zamyka: przerywa liczenie.
var stop := false


func track(kind: int) -> AudioStreamWAV:
	match kind:
		Weather.Music.SAD:
			return _sad()
		Weather.Music.THREAT:
			return _threat()
	return _calm()


func _calm() -> AudioStreamWAV:
	var seconds := 16.0
	var out := _buffer(seconds)
	var chords := [
		[146.83, 220.0, 261.63, 329.63, 349.23],  # Dm9
		[146.83, 196.0, 246.94, 293.66],          # G/D
		[110.0, 164.81, 196.0, 261.63],           # Am7
		[130.81, 164.81, 196.0, 246.94],          # Cmaj7
	]
	for i in chords.size():
		for f in chords[i]:
			_note(out, i * 4.0 - 0.6, 5.4, f, 0.07, "pad")
	# Rzadka melodia z pentatoniki D, jak odległe dzwonki boi.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var scale := [587.33, 659.26, 698.46, 880.0, 987.77, 1174.66]
	for beat in 16:
		if rng.randf() < 0.45:
			_note(out, beat + rng.randf_range(0.0, 0.3), 1.6, scale[rng.randi() % scale.size()], 0.05, "pluck")
	return _finish(out, 0.55)


func _sad() -> AudioStreamWAV:
	var seconds := 20.0
	var out := _buffer(seconds)
	var chords := [
		[110.0, 164.81, 220.0, 261.63],   # a
		[87.31, 130.81, 174.61, 220.0],   # F
		[130.81, 196.0, 261.63, 329.63],  # C
		[82.41, 123.47, 164.81, 207.65],  # E
	]
	var melody := [[659.26, 523.25], [523.25, 440.0], [392.0, 329.63], [415.3, 329.63]]
	for i in chords.size():
		for f in chords[i]:
			_note(out, i * 5.0 - 0.8, 6.6, f, 0.075, "pad")
		# Niska linia jak wiolonczela: oktawa w dół od podstawy akordu.
		_note(out, i * 5.0 - 0.4, 5.8, chords[i][0] * 0.5, 0.09, "cello")
		for j in 2:
			_note(out, i * 5.0 + 0.5 + j * 2.2, 2.6, melody[i][j], 0.06, "pluck")
	return _finish(out, 0.5)


func _threat() -> AudioStreamWAV:
	var seconds := 12.0  # 5 taktów po 2,4 s (100 uderzeń na minutę)
	var out := _buffer(seconds)
	# Bordun D-A, dwie nakładające się warstwy, żeby nie było słychać oddechu.
	for start in [0.0, 6.0]:
		_note(out, start, 7.2, 73.42, 0.09, "pad")
		_note(out, start, 7.2, 110.0, 0.06, "pad")
	# Ostinato ósemkami z sekundą małą (Es), która robi niepokój.
	var pattern := [73.42, 73.42, 77.78, 73.42, 73.42, 87.31, 73.42, 77.78]
	for k in 40:
		var accent := 1.0 if k % 4 == 0 else 0.6
		_note(out, k * 0.3, 0.28, pattern[k % pattern.size()], 0.11 * accent, "pulse")
	# Kotły na raz i trzy każdego taktu.
	for bar in 5:
		_note(out, bar * 2.4, 1.2, 55.0, 0.32, "drum")
		_note(out, bar * 2.4 + 1.2, 1.0, 55.0, 0.2, "drum")
	# Wysokie smyczki z dysonansem w drugiej połowie pętli.
	_note(out, 5.0, 6.4, 220.0, 0.035, "tremolo")
	_note(out, 5.0, 6.4, 233.08, 0.03, "tremolo")
	return _finish(out, 0.6)


func _buffer(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(RATE * seconds))
	return out


## Dopisuje jedną nutę do bufora. Indeks zawija się na początek, faza liczy się od startu nuty.
func _note(out: PackedFloat32Array, start: float, dur: float, freq: float, amp: float, shape: String) -> void:
	if stop:
		return
	var n := out.size()
	var first := int(start * RATE)
	var count := int(dur * RATE)
	var w := TAU * freq
	for i in count:
		var t := float(i) / RATE
		var v := 0.0
		match shape:
			"pad":
				var env := _swell(t, dur, 1.4, 1.6)
				var trem := 1.0 + 0.08 * sin(TAU * 0.35 * t)
				v = (sin(w * t) + 0.5 * sin(w * 1.003 * t + 1.0) + 0.18 * sin(w * 2.0 * t)) * env * trem
			"cello":
				var env2 := _swell(t, dur, 0.8, 1.4)
				var vib := sin(TAU * 5.0 * t) * 0.004
				var ph := w * t * (1.0 + vib)
				v = (sin(ph) + 0.45 * sin(ph * 2.0) + 0.2 * sin(ph * 3.0)) * env2
			"pluck":
				var env3 := minf(1.0, t / 0.004) * exp(-t / 0.45)
				v = (sin(w * t) + 0.25 * sin(w * 3.0 * t) * exp(-t / 0.1)) * env3
			"pulse":
				var env4 := minf(1.0, t / 0.01) * exp(-t / 0.12)
				v = (sin(w * t) + 0.6 * sin(w * 2.0 * t) + 0.3 * sin(w * 3.0 * t)) * env4
			"drum":
				var glide := w * t + TAU * 40.0 * 0.08 * (1.0 - exp(-t / 0.08))  # start o 40 Hz wyżej
				v = sin(glide) * minf(1.0, t / 0.003) * exp(-t / 0.35)
			"tremolo":
				var env5 := _swell(t, dur, 2.0, 2.0)
				v = sin(w * t) * env5 * (0.6 + 0.4 * sin(TAU * 7.0 * t))
		var idx := (first + i) % n
		if idx < 0:
			idx += n
		out[idx] += v * amp


## Narastanie i wybrzmienie: łagodne łuki sinusowe na obu końcach nuty.
func _swell(t: float, dur: float, attack: float, release: float) -> float:
	var a := sin(minf(1.0, t / attack) * PI * 0.5)
	var r := sin(minf(1.0, maxf(0.0, dur - t) / release) * PI * 0.5)
	return a * r


## Normalizuje do zadanego szczytu i zamienia na zapętlony strumień.
func _finish(out: PackedFloat32Array, peak: float) -> AudioStreamWAV:
	var top := 0.0001
	for x in out:
		top = maxf(top, absf(x))
	var gain := peak / top
	for i in out.size():
		out[i] *= gain
	return SfxBank._to_stream(out, true)
