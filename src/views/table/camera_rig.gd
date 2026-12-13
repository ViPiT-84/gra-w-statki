class_name CameraRig
extends Node3D
## Kamery stołu operacyjnego (decyzja 001, B1): jedna scena 3D,
## „Mapa” = kamera ortogonalna z góry (widok 2D), „Diorama” = ortogonalna izometryczna,
## „Kamera dowódcy” = perspektywiczna kamera strzału.

enum View { MAP, DIORAMA }

const ISO_PITCH := -35.264
const ISO_YAW := 45.0

var view: View = View.DIORAMA
var strategic: Camera3D
var attack: Camera3D
var focus := Vector3(0, 0, 0.3)
## Większe akweny (wydanie 2.6): kadr rośnie razem z planszą (1.0 = 10×10).
var board_scale := 1.0
var _tween: Tween


func _ready() -> void:
	strategic = Camera3D.new()
	strategic.projection = Camera3D.PROJECTION_ORTHOGONAL
	strategic.keep_aspect = Camera3D.KEEP_WIDTH
	strategic.near = 0.1
	strategic.far = 200.0
	add_child(strategic)
	attack = Camera3D.new()
	attack.fov = 48.0
	attack.near = 0.05
	add_child(attack)
	_apply(_pose(view))
	strategic.make_current()


func _pose(v: View) -> Dictionary:
	var basis: Basis
	var size: float
	match v:
		View.MAP:
			basis = Basis.from_euler(Vector3(deg_to_rad(-90), 0, 0))
			size = 40.0
		View.DIORAMA:
			basis = Basis.from_euler(Vector3(deg_to_rad(ISO_PITCH), deg_to_rad(ISO_YAW), 0), EULER_ORDER_YXZ)
			size = 35.0
	# Izometria: przesunięcie w prawo ekranu, bo lewa kolumna paneli jest wyższa od prawej.
	size *= board_scale
	var shift := 1.3 * board_scale if v == View.DIORAMA else 0.0
	var origin := focus - basis.x * shift + basis.z * 60.0
	return {"transform": Transform3D(basis, origin), "size": size}


func _apply(pose: Dictionary) -> void:
	strategic.global_transform = pose.transform
	strategic.size = pose.size


## Płynne przejście między widokiem 2D a izometrycznym.
func set_view(v: View, animate := true) -> void:
	view = v
	var to := _pose(v)
	if _tween:
		_tween.kill()
	if not animate or not is_inside_tree():
		_apply(to)
		return
	var from_q: Quaternion = strategic.global_transform.basis.get_rotation_quaternion()
	var to_transform: Transform3D = to.transform
	var to_q: Quaternion = to_transform.basis.get_rotation_quaternion()
	var from_size: float = strategic.size
	var to_size: float = to.size
	var from_origin: Vector3 = strategic.global_transform.origin
	var to_origin: Vector3 = to_transform.origin
	_tween = create_tween()
	_tween.tween_method(func(t: float):
		var b := Basis(from_q.slerp(to_q, t))
		strategic.global_transform = Transform3D(b, from_origin.lerp(to_origin, t))
		strategic.size = lerpf(from_size, to_size, t),
		0.0, 1.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


## Promień spod kursora na płaszczyznę stołu (y = 0).
func pick_table_point(screen_pos: Vector2) -> Variant:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var origin := cam.project_ray_origin(screen_pos)
	var dir := cam.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.0001:
		return null
	var t := -origin.y / dir.y
	if t < 0:
		return null
	return origin + dir * t


## Ustawia kamerę dowódcy za strzelającym, patrzącą na cel.
func attack_pose(target: Vector3, from_side: float, close: bool) -> Transform3D:
	var offset := Vector3(-2.4 * from_side, 1.4, 3.6) if close else Vector3(-6.5 * from_side, 5.0, 5.0)
	var pos := target + offset
	return Transform3D(Basis.looking_at(target + Vector3(0, 0.25, 0) - pos, Vector3.UP), pos)


## Ujęcie startowe kamery dowódcy: perspektywa z bardzo wąskim kątem ustawiona tam,
## skąd patrzy kamera strategiczna. Wygląda prawie jak widok ortogonalny, więc
## przełączenie kamer nie daje skoku obrazu, a potem płynnie najeżdżamy na cel.
const ESTABLISH_FOV := 8.0

func establishing_pose() -> Transform3D:
	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / maxf(vp.y, 1.0)
	var half_h := strategic.size / aspect * 0.5
	var dist := half_h / tan(deg_to_rad(ESTABLISH_FOV * 0.5))
	var basis := strategic.global_transform.basis
	var center := strategic.global_transform.origin - basis.z * 60.0
	return Transform3D(basis, center + basis.z * dist)


## Pośrednie ujęcie najazdu (t = 0 widok mapy, t = 1 kamera dowódcy przy celu).
## Punkt, na który patrzymy, przesuwa się ze środka mapy na cel, odległość maleje
## wykładniczo, a kąt widzenia rośnie, więc cel cały czas jest w kadrze i nic nie skacze.
var environment: Environment

func approach(target: Vector3, from_side: float, t: float) -> void:
	var e := smoothstep(0.0, 1.0, t)
	var start := establishing_pose()
	var close := attack_pose(target, from_side, true)
	var start_center := strategic.global_transform.origin - strategic.global_transform.basis.z * 60.0
	var look := start_center.lerp(target + Vector3(0, 0.25, 0), e)
	var d0 := start.origin.distance_to(start_center)
	var d1 := close.origin.distance_to(target + Vector3(0, 0.25, 0))
	var dist := d0 * pow(d1 / d0, e)
	var q := start.basis.get_rotation_quaternion().slerp(close.basis.get_rotation_quaternion(), e)
	var basis := Basis(q)
	attack.global_transform = Transform3D(basis, look + basis.z * dist)
	attack.fov = lerpf(ESTABLISH_FOV, 48.0, e)
	if environment:
		# Mgła horyzontu tylko w bliskim ujęciu; z daleka zasłoniłaby całą scenę.
		environment.fog_depth_begin = lerpf(dist + 40.0, 70.0, e)
		environment.fog_depth_end = lerpf(dist + 200.0, 260.0, e)


func enter_attack() -> void:
	attack.global_transform = establishing_pose()
	attack.fov = ESTABLISH_FOV
	attack.far = 4000.0
	attack.make_current()


func exit_attack() -> void:
	strategic.make_current()
	if environment:
		environment.fog_depth_begin = 70.0
		environment.fog_depth_end = 260.0
