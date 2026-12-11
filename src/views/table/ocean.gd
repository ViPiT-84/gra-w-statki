class_name Ocean
extends MeshInstance3D
## Jedno, ciągłe morze pod obiema planszami. Plansze nie mają własnej geometrii:
## ich siatka, podświetlenie, piana przy kadłubach i ślady są rysowane w shaderze wody.

const SHADER := preload("res://assets/shaders/ocean.gdshader")
const SIZE := 160.0

var _mat: ShaderMaterial
var _ripples: Array[Vector4] = []
var _slot := 0


func _init() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(SIZE, SIZE)
	plane.subdivide_width = 260
	plane.subdivide_depth = 260
	mesh = plane
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("ripple_normal_a", _normal_noise(7, 0.035))
	_mat.set_shader_parameter("ripple_normal_b", _normal_noise(19, 0.06))
	var foam := NoiseTexture2D.new()
	foam.seamless = true
	foam.width = 256
	foam.height = 256
	var fn := FastNoiseLite.new()
	fn.seed = 3
	fn.frequency = 0.05
	fn.fractal_octaves = 3
	foam.noise = fn
	_mat.set_shader_parameter("foam_noise", foam)
	for i in 8:
		_ripples.append(Vector4.ZERO)
	_mat.set_shader_parameter("ripples", _ripples)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _normal_noise(seed_value: int, freq: float) -> NoiseTexture2D:
	var tex := NoiseTexture2D.new()
	tex.seamless = true
	tex.as_normal_map = true
	tex.bump_strength = 6.0
	tex.width = 256
	tex.height = 256
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.frequency = freq
	n.fractal_octaves = 4
	tex.noise = n
	return tex


func _process(_delta: float) -> void:
	_mat.set_shader_parameter("now", Time.get_ticks_msec() / 1000.0)


func configure_board(index: int, center: Vector3, mask: Texture2D) -> void:
	var key := "a" if index == 0 else "b"
	_mat.set_shader_parameter("board_%s_center" % key, Vector2(center.x, center.z))
	_mat.set_shader_parameter("mask_%s" % key, mask)


func set_hover(index: int, cell: Vector2i, color: Color) -> void:
	var key := "a" if index == 0 else "b"
	_mat.set_shader_parameter("hover_%s" % key, Vector2(cell) if cell.x >= 0 else Vector2(-10, -10))
	_mat.set_shader_parameter("hover_color_%s" % key, color)


func add_ripple(world: Vector3, strength := 1.0) -> void:
	_ripples[_slot] = Vector4(world.x, world.z, Time.get_ticks_msec() / 1000.0, strength)
	_slot = (_slot + 1) % _ripples.size()
	_mat.set_shader_parameter("ripples", _ripples)


func clear_ripples() -> void:
	for i in _ripples.size():
		_ripples[i] = Vector4.ZERO
	_mat.set_shader_parameter("ripples", _ripples)
