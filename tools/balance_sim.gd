extends SceneTree
## Symulacja balansu Rejsu (decyzja 011). Uruchomienie:
##   godot --headless --script res://tools/balance_sim.gd -- [partie_na_wariant]
## Tabela: bot o poziomie „normalny” (przeciętny gracz) przeciw trzem poziomom, a osobno
## bot „trudny” (mocny gracz) przeciw trudnemu komputerowi. Kończy się błędem, gdy mocny gracz
## z pełnymi ulepszeniami wygrywa z trudnym 75% partii lub więcej albo ekonomia wypada poza widełki.

const NAMES := {AiOpponent.Difficulty.EASY: "łatwy", AiOpponent.Difficulty.NORMAL: "normalny", AiOpponent.Difficulty.HARD: "trudny"}
const HARD_FULL_LIMIT := 0.75
const SKILL := AiOpponent.Difficulty.NORMAL


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var games := int(args[0]) if args.size() > 0 else 60
	var ok := true
	var start := Time.get_ticks_msec()
	print("BALANS: %d partii na wariant, odsetek wygranych gracza-bota" % games)
	print("gracz / wróg         | klasycznie | Rejs bez ulepszeń | Rejs pełne ulepszenia")
	var hard_full := 0.0
	var rows := [
		[SKILL, AiOpponent.Difficulty.EASY],
		[SKILL, AiOpponent.Difficulty.NORMAL],
		[SKILL, AiOpponent.Difficulty.HARD],
		[AiOpponent.Difficulty.HARD, AiOpponent.Difficulty.HARD],
	]
	for row in rows:
		var skill: AiOpponent.Difficulty = row[0]
		var enemy: AiOpponent.Difficulty = row[1]
		var classic := BalanceSim.win_rate(games, 1000, enemy, skill, null)
		var bare := BalanceSim.win_rate(games, 1000, enemy, skill, Loadout.new())
		var full := BalanceSim.win_rate(games, 1000, enemy, skill, BalanceSim.full_loadout())
		var label := "%s / %s" % [NAMES[skill], NAMES[enemy]]
		print("%-20s | %9d%% | %16d%% | %20d%%" % [label, roundi(classic * 100), roundi(bare * 100), roundi(full * 100)])
		if skill == AiOpponent.Difficulty.HARD:
			hard_full = full
	if hard_full >= HARD_FULL_LIMIT:
		ok = false
		print("BŁĄD: mocny gracz z pełnymi ulepszeniami wygrywa z trudnym %d%% partii (limit %d%%)" % [roundi(hard_full * 100), roundi(HARD_FULL_LIMIT * 100)])
	var eco := BalanceSim.economy(200, 5000, AiOpponent.Difficulty.NORMAL, SKILL, 5)
	print("Ekonomia (wróg normalny, 5 partii dziennie): pierwsze ulepszenie po %d partiach, komplet po %d, średnio %d monet za partię" % [eco["first_upgrade"], eco["complete"], roundi(eco["coins_per_game"])])
	if eco["first_upgrade"] < 1 or eco["first_upgrade"] > 4:
		ok = false
		print("BŁĄD: pierwsze ulepszenie poza widełkami 1–4 partii")
	if eco["complete"] < 25 or eco["complete"] > 100:
		ok = false
		print("BŁĄD: komplet ulepszeń poza widełkami 25–100 partii")
	print("czas %.1f s" % ((Time.get_ticks_msec() - start) / 1000.0))
	print("BALANS: OK" if ok else "BALANS: BŁĄD")
	quit(0 if ok else 1)
