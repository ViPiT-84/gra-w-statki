extends SceneTree
## Test gry sieciowej na jednym komputerze (dwa procesy):
##   godot --headless --script res://tools/net_selftest.gd -- host
##   godot --headless --script res://tools/net_selftest.gd -- client
## Każdy proces rozstawia flotę, strzela po kolei i na końcu wypisuje wynik.

var net: NetMatch
var role := "host"
var _next := 0
var _order: Array[Vector2i] = []


func _initialize() -> void:
	role = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "host"
	var game := Node.new()
	game.name = "Game"
	root.add_child(game)
	net = NetMatch.new()
	net.name = "Net"
	game.add_child(net)
	net.session = GameSession.new(11 if role == "host" else 22, AiOpponent.Difficulty.NORMAL, true)
	net.session.randomize_player_fleet()
	for i in 100:
		var c := Vector2i(i % 10, i / 10)
		_order.append(c if role == "host" else Vector2i(9 - c.x, 9 - c.y))
	net.status_changed.connect(func(t): print("[%s] %s" % [role, t]))
	net.connected.connect(func(): net.set_ready())
	net.match_started.connect(func(mine): print("[%s] start, mój ruch: %s" % [role, mine]); _try_fire())
	net.outgoing_resolved.connect(_on_event)
	net.incoming_resolved.connect(_on_event)
	net.verified.connect(func(ok, reason): print("[%s] WERYFIKACJA: %s %s" % [role, "OK" if ok else "BŁĄD", reason]); create_timer(0.7).timeout.connect(func(): quit(0 if ok else 4)))
	net.peer_left.connect(func():
		if net.was_checked():
			return
		print("[%s] przeciwnik wyszedł" % role)
		quit(2))
	if role == "host":
		net.host.call_deferred()
	else:
		net.join.call_deferred("127.0.0.1")
	create_timer(60.0).timeout.connect(func(): print("[%s] TIMEOUT" % role); quit(3))


func _on_event(event: ShotEvent) -> void:
	if event.ends_game:
		var won := net.session.player_won()
		print("[%s] KONIEC: %s, strzały %d, trafienia %d, zatopione u mnie %d, u wroga %d" % [role, "wygrana" if won else "przegrana", net.session.player_shots, net.session.player_hits, net.session.player_board.sunk_count(), net.session.enemy_board.sunk_count()])
		create_timer(5.0).timeout.connect(func(): print("[%s] brak weryfikacji" % role); quit(5))
		return
	_try_fire.call_deferred()


func _try_fire() -> void:
	while _next < _order.size() and net.my_turn:
		var cell := _order[_next]
		if net.session.enemy_board.cell_state(cell) != BoardModel.CellState.UNKNOWN:
			_next += 1
			continue
		if net.fire(cell):
			_next += 1
		return
