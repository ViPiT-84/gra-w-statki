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
	var shift := 1.3 if v == View.DIORAMA else 0.0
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
	var offset := Vector3(-2.6 * from_side, 2.4, 3.0) if close else Vector3(-6.5 * from_side, 5.0, 5.0)
	var pos := target + offset
	return Transform3D(Basis.looking_at(target + Vector3(0, 0.25, 0) - pos, Vector3.UP), pos)


func enter_attack(target: Vector3, from_side: float) -> void:
	attack.global_transform = attack_pose(target, from_side, false)
	attack.make_current()


func exit_attack() -> void:
	strategic.make_current()
