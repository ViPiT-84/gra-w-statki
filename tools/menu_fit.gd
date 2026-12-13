extends SceneTree
## Sprawdza, czy każda zakładka menu mieści się bez przewijania (wydanie 3.1).
##   xvfb-run -a godot --resolution 1280x720 --script res://tools/menu_fit.gd
## Wypisuje wysokość treści i miejsce na nią; kończy się „MENU: OK” albo „MENU: ZA WYSOKIE”.

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile.news_seen = WhatsNew.VERSION
	game.hud.whats_new.visible = false
	for f in 10:
		await process_frame
	var ok := true
	for in_game in [false, true]:
		game.hud.open_menu(in_game)
		for t in game.hud.TAB_NAMES.size():
			game.hud.select_tab(t)
			if t == 0 and game.hud.has_method("select_mode"):
				for m in 3:
					game.hud.select_mode(m)
					ok = await _measure(game, "%s/%s/tryb %d" % ["bitwa" if in_game else "menu", game.hud.TAB_NAMES[t], m]) and ok
				game.hud.select_mode(0)
			elif t == game.hud.Tab.OPTIONS:
				for o in game.hud.OPTION_PAGES.size():
					game.hud.select_option_page(o)
					ok = await _measure(game, "%s/OPCJE/%s" % ["bitwa" if in_game else "menu", game.hud.OPTION_PAGES[o]]) and ok
				game.hud.select_option_page(0)
			else:
				ok = await _measure(game, "%s/%s" % ["bitwa" if in_game else "menu", game.hud.TAB_NAMES[t]]) and ok
	print("MENU: OK" if ok else "MENU: ZA WYSOKIE")
	quit(0 if ok else 1)


func _measure(game, label: String) -> bool:
	for f in 4:
		await process_frame
	var scroll: ScrollContainer = game.hud._menu_scroll
	var content := scroll.get_child(0) as Control
	var need := content.get_combined_minimum_size().y
	var have := scroll.size.y
	var panel_need: float = game.hud._menu_panel.get_combined_minimum_size().y
	var fits := need <= have + 0.5 and panel_need <= root.get_visible_rect().size.y + 0.5
	print("%-28s treść %4d / miejsce %4d  panel %4d / ekran %4d  %s" % [label, need, have, panel_need, root.get_visible_rect().size.y, "ok" if fits else "PRZEWIJANIE"])
	return fits
