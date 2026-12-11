class_name MusicBank
extends RefCounted
## Muzyka generowana w kodzie (decyzja 014), jak efekty w SfxBank: bez plików audio.
## Trzy zapętlone, morskie utwory ambient pod Weather.Music: spokojny (przybój, pady,
## dzwon boi, mewy), smutny (a-moll, wiolonczela, odległa mewa) i groźny (bordun,
## syrena mgłowa, ostinato, kotły). Każda nuta liczy fazę od własnego początku
## i zawija się po indeksie, więc pętla nie ma szwu.

const RATE := 22050

## Ustawiane z wątku głównego, gdy gra się zamyka: przerywa liczenie.
var stop := false
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 1984


func track(kind: int) -> AudioStreamWAV:
	match kind:
		Weather.Music.SAD:
			return _sad()
		Weather.Music.THREAT:
			return _threat()
	return _calm()


func _calm() -> AudioStreamWAV:
	# Ambient nad spokojnym morzem: przybój, szerokie pady, dzwon boi i mewy w oddali.
	var seconds := 32.0
	var out := _buffer(seconds)
	var chords := [
		[146.83, 220.0, 261.63, 329.63],  # Dm9 bez nony
		[130.81, 196.0, 246.94, 329.63],  # Cmaj7
		[116.54, 174.61, 220.0, 293.66],  # Bbmaj7
		[130.81, 196.0, 261.63, 293.66],  # Csus2
	]
	for i in 8:
		for f in chords[i % 4]:
			_note(out, i * 4.0 - 1.0, 6.0, f, 0.05, "pad")
	_surf_bed(out, seconds, 0.05)
	_buoy_bells(out, [3.0, 13.5, 24.0], 587.33, 0.05)
	_gulls(out, [5.0, 17.5, 27.0], 0.035)
	return _finish(out, 0.55)


func _sad() -> AudioStreamWAV:
	# Smutny ambient: wolne akordy a-moll, samotna linia wiolonczeli, odległy dzwon i jedna mewa.
	var seconds := 32.0
	var out := _buffer(seconds)
	var chords := [
		[110.0, 164.81, 220.0, 261.63],   # a
		[87.31, 130.81, 174.61, 220.0],   # F
		[130.81, 196.0, 261.63, 329.63],  # C
		[82.41, 123.47, 164.81, 207.65],  # E
	]
	var melody := [[659.26, 523.25], [523.25, 440.0], [392.0, 329.63], [415.3, 329.63]]
	for i in 4:
		for f in chords[i]:
			_note(out, i * 8.0 - 1.2, 10.4, f, 0.06, "pad")
		_note(out, i * 8.0 - 0.6, 9.2, chords[i][0] * 0.5, 0.07, "cello")
		for j in 2:
			_note(out, i * 8.0 + 1.0 + j * 3.5, 3.0, melody[i][j], 0.04, "pluck")
	_surf_bed(out, seconds, 0.06)
	_buoy_bells(out, [6.5, 22.5], 392.0, 0.045)
	_gulls(out, [14.0], 0.025)
	return _finish(out, 0.5)


func _threat() -> AudioStreamWAV:
	# Groźny ambient: ciężki przybój, bordun, syrena mgłowa, ostinato i kotły jak odległy ostrzał.
	var seconds := 24.0  # 10 taktów po 2,4 s (100 uderzeń na minutę)
	var out := _buffer(seconds)
	for start in [0.0, 12.0]:
		_note(out, start - 1.0, 14.0, 73.42, 0.08, "pad")
		_note(out, start - 1.0, 14.0, 110.0, 0.05, "pad")
	# Ostinato ósemkami z sekundą małą (Es), cichsze niż wcześniej, żeby nie męczyło.
	var pattern := [73.42, 73.42, 77.78, 73.42, 73.42, 87.31, 73.42, 77.78]
	for k in 80:
		var accent := 1.0 if k % 4 == 0 else 0.55
		_note(out, k * 0.3, 0.28, pattern[k % pattern.size()], 0.07 * accent, "pulse")
	for bar in 10:
		_note(out, bar * 2.4, 1.2, 55.0, 0.26 if bar % 2 == 0 else 0.18, "drum")
	_note(out, 2.0, 4.5, 98.0, 0.09, "horn")
	_note(out, 14.0, 4.5, 92.5, 0.09, "horn")
	_note(out, 9.0, 8.0, 220.0, 0.03, "tremolo")
	_note(out, 9.0, 8.0, 233.08, 0.025, "tremolo")
	_surf_bed(out, seconds, 0.09)
	return _finish(out, 0.6)


## Przybój: fale co ok. 6 s nachodzą na siebie, zawinięte w pętlę.
func _surf_bed(out: PackedFloat32Array, seconds: float, amp: float) -> void:
	var count := int(seconds / 6.0)
	for k in count:
		_note(out, k * (seconds / count) + _rng.randf_range(-0.4, 0.4), 8.5, 1.0, amp * _rng.randf_range(0.8, 1.15), "surf")


## Dzwon boi: dwa uderzenia z niharmonicznymi alikwotami (dzwon, nie sinus).
func _buoy_bells(out: PackedFloat32Array, times: Array, freq: float, amp: float) -> void:
	for t in times:
		_note(out, t, 4.5, freq, amp, "bell")
		_note(out, t + 1.3, 4.0, freq, amp * 0.7, "bell")


## Mewy: krótkie serie krzyków „kia-kia”, każdy z glissandem w dół i chropowatą barwą.
func _gulls(out: PackedFloat32Array, times: Array, amp: float) -> void:
	for t in times:
		var cries := _rng.randi_range(2, 4)
		var base := _rng.randf_range(1250.0, 1600.0)
		var at: float = t
		for c in cries:
			var dur := _rng.randf_range(0.28, 0.42) if c < cries - 1 else _rng.randf_range(0.5, 0.7)
			_note(out, at, dur, base * _rng.randf_range(0.94, 1.06), amp * _rng.randf_range(0.7, 1.0), "gull")
			at += dur + _rng.randf_range(0.06, 0.16)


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
	var phase := 0.0
	var lp := 0.0
	var lp2 := 0.0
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
			"surf":
				# Szum filtrowany: filtr otwiera się, gdy fala się łamie, potem syk cofającej się wody.
				var swell := _swell(t, dur, 2.6, 5.0)
				var cutoff := 0.015 + 0.09 * swell * swell
				lp += cutoff * (_rng.randf_range(-1.0, 1.0) - lp)
				lp2 += 0.5 * (lp - lp2)
				v = lp2 * 6.0 * swell
			"bell":
				var env6 := minf(1.0, t / 0.003)
				v = (sin(w * t) * exp(-t / 1.6) + 0.5 * sin(w * 2.76 * t) * exp(-t / 0.7)
					+ 0.3 * sin(w * 5.4 * t) * exp(-t / 0.3) + 0.2 * sin(w * 0.5 * t) * exp(-t / 2.2)) * env6
			"gull":
				# Krzyk mewy: szybki skok w górę, opadające glissando, chrypka z modulacji.
				var u := t / dur
				var f := freq * (1.0 + 0.25 * sin(minf(u * 4.0, 1.0) * PI * 0.5) - 0.45 * u * u)
				phase += TAU * f / RATE
				var rasp := 0.75 + 0.25 * sin(TAU * 72.0 * t)
				var env7 := sin(minf(1.0, u * 6.0) * PI * 0.5) * (1.0 - u) * (1.0 - u)
				v = (sin(phase) + 0.45 * sin(phase * 2.0) + 0.25 * sin(phase * 3.0)) * rasp * env7
			"horn":
				# Syrena mgłowa: niski, chropawy ton z wolnym narastaniem.
				var env8 := _swell(t, dur, 0.6, 1.2)
				v = (sin(w * t) + 0.6 * sin(w * 2.0 * t) + 0.4 * sin(w * 3.0 * t) + 0.25 * sin(w * 4.01 * t)) * env8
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
