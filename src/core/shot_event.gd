class_name ShotEvent
extends RefCounted
## Jeden rozstrzygnięty strzał. Logika tworzy go od razu,
## a AttackDirector odtwarza go później jako sekwencję 3D.

enum Shooter { PLAYER, ENEMY }

var shooter: Shooter
var cell: Vector2i
var result: BoardModel.ShotResult
var ship: Ship
var ends_game := false


func _init(p_shooter: Shooter, p_cell: Vector2i, p_result: BoardModel.ShotResult, p_ship: Ship) -> void:
	shooter = p_shooter
	cell = p_cell
	result = p_result
	ship = p_ship


func target_is_enemy_board() -> bool:
	return shooter == Shooter.PLAYER
