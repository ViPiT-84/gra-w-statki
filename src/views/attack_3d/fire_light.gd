class_name FireLight
extends OmniLight3D
## Migoczące światło pożaru (wydanie 3.3, decyzja 023): ogień oświetla pokład, sąsiednie
## okręty i wodę, co najbardziej widać o zachodzie słońca i w sztormie.

var _t := randf() * 10.0
var _base := 0.55


func _init(strength := 0.55) -> void:
	_base = strength
	light_color = Color(1.0, 0.55, 0.22)
	light_energy = strength
	omni_range = 1.1
	omni_attenuation = 1.4
	shadow_enabled = false
	light_specular = 0.15


func _process(delta: float) -> void:
	_t += delta
	# Dwie nałożone sinusoidy i odrobina szumu: nieregularne, ale płynne migotanie.
	var f := 0.8 + 0.12 * sin(_t * 11.0) + 0.08 * sin(_t * 23.7 + 1.3) + randf() * 0.06
	light_energy = _base * f
