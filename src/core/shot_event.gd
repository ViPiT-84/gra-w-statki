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
## Broń, którą oddano strzał ("basic", "salvo", "torpedo"), i numer salwy.
## Zdarzenia jednej salwy mają ten sam volley_id (0 = zwykły strzał).
var weapon := "basic"
var volley_id := 0
## Monety łupu za ten strzał (wydanie 2.3). Tylko strzały gracza.
var loot := 0
## Seria trafień gracza po tym strzale (wydanie 2.4), 0 po pudle i pancerzu.
var streak := 0
## Strzał trafił w minę (wydanie 2.7): strzelający traci następną kolejkę.
var mine := false


func _init(p_shooter: Shooter, p_cell: Vector2i, p_result: BoardModel.ShotResult, p_ship: Ship) -> void:
	shooter = p_shooter
	cell = p_cell
	result = p_result
	ship = p_ship


func target_is_enemy_board() -> bool:
	return shooter == Shooter.PLAYER
