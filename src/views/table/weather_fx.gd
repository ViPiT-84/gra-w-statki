class_name WeatherFx
extends Node
## Pogoda na scenie (decyzja 014). Bierze liczby z Weather.look() i płynnie przenosi je
## na niebo, słońce, mgłę, fale, warstwę deszczu na ekranie, pioruny i pętle dźwięku.
## Logika pogody (co i kiedy) siedzi w Weather; tu jest tylko wygląd.

## Pogoda wyłączona w ustawieniach: zwykłe morze z 0.9.0, bez deszczu i czerwieni.
const STILL := {"waves": 1.0, "clouds": 0.52, "dark": 0.0, "rain": 0.0, "wind": 0.3, "lightning": 0.0, "red": 0.0}
const KEYS := ["waves", "clouds", "dark", "rain", "wind", "lightning", "red"]
const SKY_KEYS := ["zenith", "horizon", "below", "cloud_light", "cloud_shadow"]
## Barwy nieba w sztormie i w czerwonym klimacie końcówki bitwy.
const STORM_TONE := {"zenith": Color(0.2, 0.23, 0.27), "horizon": Color(0.42, 0.45, 0.48), "below": Color(0.04, 0.06, 0.08),
	"cloud_light": Color(0.55, 0.57, 0.6), "cloud_shadow": Color(0.2, 0.22, 0.26), "fog": Color(0.42, 0.45, 0.48)}
const RED_TONE := {"zenith": Color(0.16, 0.03, 0.04), "horizon": Color(0.62, 0.2, 0.12), "below": Color(0.06, 0.02, 0.02),
	"cloud_light": Color(0.85, 0.38, 0.28), "cloud_shadow": Color(0.22, 0.06, 0.07), "fog": Color(0.55, 0.2, 0.14)}

var sky_mat: ShaderMaterial
var sun: DirectionalLight3D
var env: Environment
var ocean: Ocean
var sound: Sound
## false = pogoda wyłączona w ustawieniach.
var enabled := true:
	set(value):
		enabled = value
		_retarget()

var kind: Weather.Kind = Weather.Kind.CALM
var tension := 0.0

var _base: Dictionary = {}
var _target: Dictionary = STILL.duplicate()
var _cur: Dictionary = STILL.duplicate()
var _flash := 0.0
## Dostępność (wydanie 1.9): mnożnik jasności błysków piorunów (1 = pełne, 0.15 = łagodne).
var flash_scale := 1.0
var _flicker_at := -1.0
var _thunder: Array = []  # [czas do grzmotu, głośność dB]
var _rng := RandomNumberGenerator.new()
var _overlay: ColorRect
var _overlay_mat: ShaderMaterial
var _clock := 0.0


func _ready() -> void:
	_rng.randomize()
	var layer := CanvasLayer.new()
	layer.layer = 1  # nad sceną 3D, pod interfejsem (Hud ma warstwę 10)
	add_child(layer)
	_overlay_mat = ShaderMaterial.new()
	_overlay_mat.shader = preload("res://assets/shaders/weather_overlay.gdshader")
	_overlay = ColorRect.new()
	_overlay.material = _overlay_mat
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_overlay)


## Bazowe światło pory dnia (Game.TIMES_OF_DAY); pogoda je przyciemnia i barwi.
func set_base(time_of_day: Dictionary) -> void:
	_base = time_of_day
	_last_sig = []  # nowa pora dnia: przeliczyć wszystko, nawet przy tej samej pogodzie
	_apply()


## Nowa pogoda i napięcie bitwy; zmiana dochodzi do celu w kilka sekund.
func set_weather(new_kind: Weather.Kind, new_tension: float) -> void:
	kind = new_kind
	tension = new_tension
	_retarget()


## Od razu do celu, bez przejścia (np. zrzuty ekranu, nowa partia).
func snap() -> void:
	_cur = _target.duplicate()
	_apply()


## Piorun teraz (pogoda sama je losuje; z zewnątrz do zrzutów i testów).
func strike() -> void:
	_flash = 1.0
	_flicker_at = _rng.randf_range(0.08, 0.16)
	_thunder.append([_rng.randf_range(0.35, 1.6), _rng.randf_range(-9.0, -2.0)])


func current(key: String) -> float:
	return float(_cur.get(key, 0.0))


func _retarget() -> void:
	_target = Weather.look(kind, tension) if enabled else STILL.duplicate()


func _process(delta: float) -> void:
	_clock += delta
	var k := 1.0 - exp(-delta * 0.45)
	for key in KEYS:
		_cur[key] = lerpf(float(_cur[key]), float(_target[key]), k)
	# Pioruny: proces Poissona o częstości z pogody (na minutę).
	var rate := float(_target["lightning"])
	if rate > 0.0 and _rng.randf() < delta * rate / 60.0:
		strike()
	if _flicker_at > 0.0:
		_flicker_at -= delta
		if _flicker_at <= 0.0:
			_flash = maxf(_flash, 0.8)  # drugi błysk tego samego wyładowania
	_flash = maxf(0.0, _flash - delta * 4.5)
	for i in range(_thunder.size() - 1, -1, -1):
		_thunder[i][0] -= delta
		if _thunder[i][0] <= 0.0:
			if sound:
				sound.play("thunder", _thunder[i][1], 0.12)
			_thunder.remove_at(i)
	_apply()


var _last_sig: Array = []


func _apply() -> void:
	if _base.is_empty():
		return
	var flash := _flash * flash_scale
	var dark := float(_cur["dark"])
	var red := float(_cur["red"]) * 0.8
	# Gdy pogoda się ustaliła, nic nie zmieniamy (wydanie 2.1). Wcześniej ok. 25 parametrów
	# nieba, światła i mgły szło do GPU w każdej klatce, a każda zmiana materiału nieba
	# przelicza od nowa mapę odbić.
	var size := _overlay.get_viewport_rect().size if _overlay and _overlay.is_inside_tree() else Vector2(16, 9)
	var sig := [size]
	for key in KEYS:
		sig.append(snappedf(float(_cur[key]), 0.002))
	sig.append(snappedf(flash, 0.002))
	if sig == _last_sig:
		return
	_last_sig = sig
	if sky_mat:
		sky_mat.set_shader_parameter("cloud_cover", float(_cur["clouds"]))
		sky_mat.set_shader_parameter("cloud_speed", 0.004 + float(_cur["wind"]) * 0.018)
		sky_mat.set_shader_parameter("flash", flash)
		for key in SKY_KEYS:
			var c := _tone(key, dark, red)
			var uniform_name: String = key + "_color" if key in ["zenith", "horizon", "below"] else key
			sky_mat.set_shader_parameter(uniform_name, Vector3(c.r, c.g, c.b))
	if sun:
		sun.light_energy = float(_base["energy"]) * (1.0 - dark * 0.6) + flash * 2.5
		sun.light_color = (_base["sun_color"] as Color).lerp(Color(1.0, 0.45, 0.32), red * 0.7)
	if env:
		env.ambient_light_energy = float(_base["ambient"]) * (1.0 - dark * 0.35) + flash * 0.8
		env.fog_light_color = _tone("fog", dark, red)
		env.fog_depth_end = lerpf(260.0, 150.0, float(_cur["rain"]))
		# Mgła wolumetryczna (wydanie 3.3, tylko jakość wysoka): w deszczu i sztormie gęstnieje.
		env.volumetric_fog_density = 0.003 + float(_cur["rain"]) * 0.012 + dark * 0.004
		env.volumetric_fog_albedo = _tone("fog", dark, red)
	if ocean:
		ocean.set_waves(float(_cur["waves"]))
	if _overlay_mat:
		_overlay_mat.set_shader_parameter("rain", float(_cur["rain"]))
		_overlay_mat.set_shader_parameter("wind", float(_cur["wind"]))
		_overlay_mat.set_shader_parameter("red", float(_cur["red"]))
		_overlay_mat.set_shader_parameter("dark", dark)
		_overlay_mat.set_shader_parameter("flash", flash)
		_overlay_mat.set_shader_parameter("aspect", Vector2(size.x / maxf(size.y, 1.0), 1.0))
		_overlay.visible = float(_cur["rain"]) > 0.01 or float(_cur["red"]) > 0.01 or dark > 0.01 or flash > 0.0
	if sound:
		sound.set_loop_level("rain", float(_cur["rain"]) * 0.9)
		sound.set_loop_level("wind", maxf(0.0, float(_cur["wind"]) - 0.2) * 0.7)


func _tone(key: String, dark: float, red: float) -> Color:
	var c: Color = _base[key]
	return c.lerp(STORM_TONE[key], dark).lerp(RED_TONE[key], red)
