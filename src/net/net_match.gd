class_name NetMatch
extends Node
## Gra przez sieć (decyzja 003). Jeden gracz tworzy grę (ENet, port UDP 24680),
## drugi dołącza po adresie IP. Każdy trzyma swoją flotę u siebie:
## strzelający wysyła pole, broniący się rozstrzyga strzał i odsyła wynik
## (pola statku tylko po zatopieniu), więc floty przeciwnika nie da się podejrzeć.
## Węzeł musi mieć tę samą ścieżkę u obu graczy: /root/Game/Net.

signal connected
signal status_changed(text: String)
signal match_started(my_turn: bool)
signal peer_left
signal outgoing_resolved(event: ShotEvent)
signal incoming_resolved(event: ShotEvent)

const PORT := 24680

var session: GameSession
var is_host := false
var my_turn := false
var active := false
var _peer_id := 0
var _local_ready := false
var _remote_ready := false
var _awaiting := false


func host() -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, 1)
	if err != OK:
		status_changed.emit("Nie udało się utworzyć gry (port %d zajęty?)" % PORT)
		return err
	_start(peer, true)
	status_changed.emit("Czekam na przeciwnika. Twój adres: %s, port %d" % [", ".join(local_addresses()), PORT])
	return OK


func join(address: String) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address.strip_edges(), PORT)
	if err != OK:
		status_changed.emit("Nieprawidłowy adres")
		return err
	_start(peer, false)
	status_changed.emit("Łączę z %s…" % address)
	return OK


func leave() -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	active = false
	_reset()


static func local_addresses() -> PackedStringArray:
	var out := PackedStringArray()
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	if out.is_empty():
		out.append("127.0.0.1")
	return out


func _start(peer: ENetMultiplayerPeer, as_host: bool) -> void:
	_reset()
	is_host = as_host
	active = true
	multiplayer.multiplayer_peer = peer
	if not multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.connect(_on_peer_connected)
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
		multiplayer.connection_failed.connect(_on_connection_failed)
		multiplayer.server_disconnected.connect(_on_peer_disconnected.bind(1))


func _reset() -> void:
	_peer_id = 0
	_local_ready = false
	_remote_ready = false
	_awaiting = false
	my_turn = false


func _on_peer_connected(id: int) -> void:
	if _peer_id != 0:
		return
	_peer_id = id
	status_changed.emit("Przeciwnik połączony. Rozstaw flotę.")
	connected.emit()


func _on_peer_disconnected(id: int) -> void:
	if id == _peer_id or not is_host:
		active = false
		peer_left.emit()


func _on_connection_failed() -> void:
	active = false
	status_changed.emit("Nie udało się połączyć")


# ---------- przebieg gry ----------

func set_ready() -> void:
	_local_ready = true
	_rpc_ready.rpc_id(_peer_id)
	if not _remote_ready:
		status_changed.emit("Flota gotowa. Czekam na przeciwnika…")
	_try_start()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_ready() -> void:
	if multiplayer.get_remote_sender_id() != _peer_id:
		return
	_remote_ready = true
	_try_start()


func _try_start() -> void:
	if _local_ready and _remote_ready:
		my_turn = is_host
		match_started.emit(my_turn)


func can_fire(cell: Vector2i) -> bool:
	return active and my_turn and not _awaiting and session.enemy_board.in_bounds(cell) \
		and session.enemy_board.cell_state(cell) == BoardModel.CellState.UNKNOWN


func fire(cell: Vector2i) -> bool:
	if not can_fire(cell):
		return false
	_awaiting = true
	_rpc_shot.rpc_id(_peer_id, cell)
	return true


@rpc("any_peer", "call_remote", "reliable")
func _rpc_shot(cell: Vector2i) -> void:
	if multiplayer.get_remote_sender_id() != _peer_id or my_turn:
		return
	var event := session.resolve_incoming(cell)
	if event == null:
		return
	var cells: Array = []
	if event.result == BoardModel.ShotResult.SUNK:
		cells = event.ship.cells()
	_rpc_result.rpc_id(_peer_id, cell, event.result, cells)
	if event.result == BoardModel.ShotResult.MISS:
		my_turn = true
	incoming_resolved.emit(event)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_result(cell: Vector2i, result: int, cells: Array) -> void:
	if multiplayer.get_remote_sender_id() != _peer_id or not _awaiting:
		return
	_awaiting = false
	var event := session.apply_outgoing(cell, result, cells)
	if result == BoardModel.ShotResult.MISS:
		my_turn = false
	outgoing_resolved.emit(event)
