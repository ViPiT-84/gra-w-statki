extends Control
## Główna pętla gry: gracz kontra komputer, na razie w widoku 2D.
## Widoki izometryczny i 3D (sekwencja strzału) podłączymy w kolejnych etapach.

@onready var _player_view: BoardView2D = %PlayerBoard
@onready var _enemy_view: BoardView2D = %EnemyBoard
@onready var _status: Label = %Status

var _player_board := BoardModel.new()
var _enemy_board := BoardModel.new()
var _ai := AiOpponent.new()
var _game_over := false


func _ready() -> void:
	FleetPlacer.place_random(_player_board)
	FleetPlacer.place_random(_enemy_board)
	_player_view.board = _player_board
	_enemy_view.board = _enemy_board
	_enemy_view.cell_clicked.connect(_on_enemy_cell_clicked)
	_status.text = "Twoja tura: wybierz pole na planszy przeciwnika."


func _on_enemy_cell_clicked(cell: Vector2i) -> void:
	if _game_over:
		return
	var result := _enemy_board.shoot(cell)
	if result == BoardModel.ShotResult.INVALID:
		return
	if _enemy_board.all_sunk():
		_finish("Wygrana! Cała flota przeciwnika zatopiona.")
		return
	if result == BoardModel.ShotResult.MISS:
		_enemy_turn()
	else:
		_status.text = "Trafienie! Strzelasz dalej."


func _enemy_turn() -> void:
	while true:
		var target := _ai.choose_target(_player_board)
		var result := _player_board.shoot(target)
		_ai.report(_player_board, target, result)
		if _player_board.all_sunk():
			_finish("Przegrana. Przeciwnik zatopił twoją flotę.")
			return
		if result == BoardModel.ShotResult.MISS:
			break
	_status.text = "Twoja tura: wybierz pole na planszy przeciwnika."


func _finish(message: String) -> void:
	_game_over = true
	_status.text = message
	_enemy_view.reveal_ships = true
	_enemy_view.queue_redraw()
