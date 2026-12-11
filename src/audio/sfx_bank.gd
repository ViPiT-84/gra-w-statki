class_name SfxBank
extends RefCounted
## Dźwięki generowane w kodzie przy starcie (decyzja 002, C3), bez plików audio.
## Każdy dźwięk to krótka synteza: szum filtrowany, sinusy z obwiednią, glissanda.

const RATE := 22050


static func _to_stream(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = samples.size()
	return s


static func _env(t: float, attack: float, decay: float) -> float:
	return minf(1.0, t / maxf(attack, 0.0001)) * exp(-t / decay)


## Pudło: syk wody (szum z opadającym filtrem) i kilka „bulgotów”.
static func splash(rng: RandomNumberGenerator) -> AudioStreamWAV:
	var n := int(RATE * 1.1)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var cutoff := lerpf(0.55, 0.06, minf(1.0, t / 0.8))
		lp += cutoff * (rng.randf_range(-1, 1) - lp)
		var bubble := sin(TAU * (380.0 + 260.0 * sin(t * 31.0)) * t) * 0.18 * _env(t - 0.15, 0.02, 0.18) if t > 0.15 else 0.0
		out[i] = lp * 1.6 * _env(t, 0.01, 0.32) + bubble
	return _to_stream(out)


## Trafienie: niski huk (sinus opadający 90→35 Hz) + trzask szumu.
static func explosion(rng: RandomNumberGenerator, big := false) -> AudioStreamWAV:
	var length := 2.2 if big else 1.4
	var n := int(RATE * length)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * lerpf(90.0, 32.0, minf(1.0, t / 0.6)) / RATE
		lp += 0.08 * (rng.randf_range(-1, 1) - lp)
		var crack := rng.randf_range(-1, 1) * _env(t, 0.002, 0.05)
		var rumble := lp * 2.2 * _env(t, 0.01, 0.6 if big else 0.4)
		out[i] = sin(phase) * 0.8 * _env(t, 0.005, 0.5 if big else 0.32) + rumble + crack * 0.5
	return _to_stream(out)


## Zatopienie: metaliczne skrzypienie kadłuba (wolne glissando z drganiem).
static func creak(rng: RandomNumberGenerator) -> AudioStreamWAV:
	var n := int(RATE * 1.8)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := 140.0 - t * 45.0 + sin(t * 23.0) * 6.0
		phase += TAU * f / RATE
		var tone := sin(phase) + 0.4 * sin(phase * 2.01) + 0.2 * sin(phase * 3.03)
		var grit := rng.randf_range(-1, 1) * 0.15
		out[i] = (tone * 0.3 + grit) * _env(t, 0.25, 0.9)
	return _to_stream(out)


## Wystrzał: krótki „whoosh” (szum z rosnącym filtrem).
static func launch(rng: RandomNumberGenerator) -> AudioStreamWAV:
	var n := int(RATE * 0.8)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var hp_prev := 0.0
	for i in n:
		var t := float(i) / RATE
		var cutoff := lerpf(0.04, 0.35, t / 0.8)
		lp += cutoff * (rng.randf_range(-1, 1) - lp)
		var hp := lp - hp_prev
		hp_prev = lp
		var thump := sin(TAU * 70.0 * t) * _env(t, 0.003, 0.06)
		out[i] = (lp * 0.9 + hp * 0.6) * _env(t, 0.25, 0.5) + thump * 0.7
	return _to_stream(out)


## Sonar: ping z echem, sygnał tury gracza.
static func ping() -> AudioStreamWAV:
	var n := int(RATE * 1.2)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var s := sin(TAU * 1320.0 * t) * _env(t, 0.004, 0.12)
		if t > 0.32:
			s += sin(TAU * 1320.0 * (t - 0.32)) * _env(t - 0.32, 0.004, 0.18) * 0.3
		out[i] = s * 0.45
	return _to_stream(out)


## Klik interfejsu.
static func click() -> AudioStreamWAV:
	var n := int(RATE * 0.06)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		out[i] = sin(TAU * lerpf(1800.0, 900.0, t / 0.06) * t) * _env(t, 0.001, 0.015) * 0.35
	return _to_stream(out)


## Najechanie na przycisk (decyzja 013): bardzo krótkie, ciche „tyknięcie” w górę.
static func hover() -> AudioStreamWAV:
	var n := int(RATE * 0.035)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		out[i] = sin(TAU * lerpf(2400.0, 3000.0, t / 0.035) * t) * _env(t, 0.001, 0.008) * 0.18
	return _to_stream(out)


## Błąd: dwa niskie piknięcia.
static func error() -> AudioStreamWAV:
	var n := int(RATE * 0.25)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var local := fmod(t, 0.12)
		out[i] = signf(sin(TAU * 220.0 * t)) * _env(local, 0.002, 0.04) * 0.12
	return _to_stream(out)


## Tło sali dowodzenia: niski szum wentylacji i buczenie, zapętlone bez szwu.
static func ambient(rng: RandomNumberGenerator) -> AudioStreamWAV:
	var seconds := 4.0
	var n := int(RATE * seconds)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp += 0.02 * (rng.randf_range(-1, 1) - lp)
		# Częstotliwości będące wielokrotnością 1/seconds gwarantują ciągłość pętli.
		var hum := sin(TAU * 55.0 * t) * 0.25 + sin(TAU * 110.0 * t) * 0.08 + sin(TAU * 0.5 * t) * sin(TAU * 165.0 * t) * 0.04
		out[i] = (hum + lp * 1.5) * 0.35
	# Łagodne zszycie końca z początkiem pętli dla szumu.
	var fade := int(RATE * 0.2)
	for i in fade:
		var a := float(i) / fade
		out[n - fade + i] = lerpf(out[n - fade + i], out[i], a)
	return _to_stream(out, true)
