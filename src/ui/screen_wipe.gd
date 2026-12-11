class_name ScreenWipe
extends ColorRect
## Przejście między ekranami (decyzja 012): ukośne pasy w barwach flag sygnałowych
## zasłaniają ekran i odsłaniają nowy. Tylko wygląd: logika gry nie czeka na przejście,
## poza przyciskami, które najpierw zasłaniają ekran, a potem wysyłają sygnał.

const SHADER := preload("res://assets/shaders/wipe.gdshader")
const COVER_TIME := 0.26
const REVEAL_TIME := 0.48

var _tween: Tween


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	material = mat
	_set_progress(0.0)
	visible = false


func _set_progress(p: float) -> void:
	(material as ShaderMaterial).set_shader_parameter("progress", p)
	visible = p > 0.001


## Zasłania ekran, wywołuje `then` (np. start nowej bitwy) i odsłania.
func cover(then: Callable) -> void:
	_kill()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_tween = create_tween()
	_tween.tween_method(_set_progress, 0.0, 1.0, COVER_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		then.call()
		reveal())


## Odsłania ekran od stanu zasłoniętego (jeśli przejście już trwa, kończy je płynnie).
func reveal() -> void:
	_kill()
	_tween = create_tween()
	_tween.tween_method(_set_progress, 1.0, 0.0, REVEAL_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _kill() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
