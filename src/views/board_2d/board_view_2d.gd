class_name BoardView2D
extends Control
## Prosty widok 2D planszy (placeholder do czasu style guide).
## Rysuje stan modelu i zgłasza kliknięte pole sygnałem.

signal cell_clicked(cell: Vector2i)

@export var reveal_ships := false
@export var cell_px := 40

const COLORS := {
	"water": Color("#0f2233"),
	"grid": Color("#2b4a63"),
	"ship": Color("#7d8b99"),
	"miss": Color("#4f7ea8"),
	"hit": Color("#f2a541"),
	"sunk": Color("#d9483b"),
}

var board: BoardModel:
	set(value):
		board = value
		if board:
			board.shot_resolved.connect(func(_c, _r, _s): queue_redraw())
		custom_minimum_size = Vector2(board.size, board.size) * cell_px if board else Vector2.ZERO
		queue_redraw()


func _draw() -> void:
	if board == null:
		return
	for x in board.size:
		for y in board.size:
			var cell := Vector2i(x, y)
			var rect := Rect2(Vector2(cell) * cell_px, Vector2.ONE * cell_px)
			draw_rect(rect, COLORS.water)
			if reveal_ships and board.ship_at(cell) != null:
				draw_rect(rect.grow(-4), COLORS.ship)
			match board.cell_state(cell):
				BoardModel.CellState.MISS:
					draw_circle(rect.get_center(), cell_px * 0.12, COLORS.miss)
				BoardModel.CellState.HIT:
					draw_rect(rect.grow(-8), COLORS.hit)
				BoardModel.CellState.SUNK:
					draw_rect(rect.grow(-4), COLORS.sunk)
			draw_rect(rect, COLORS.grid, false, 1.0)


func _gui_input(event: InputEvent) -> void:
	if board == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var cell := Vector2i((event.position / cell_px).floor())
		if board.in_bounds(cell):
			cell_clicked.emit(cell)
