class_name RewardCalculator
extends RefCounted
## Czysta funkcja nagrody za partię (decyzja 010, zmiana w decyzji 019). Nagroda to podstawa
## za poziom, łup z bitwy (BattleLoot, widoczny na żywo) i premia za tempo wygranej.
## Porażka płaci 25% podstawy, ale łup zostaje w całości: razem ok. 40% nagrody za wygraną.
## Po 10 partiach w ciągu dnia nagroda spada do 25%.

## Podstawa niższa o 20 niż w 2.2: tyle średnio dokłada łup za pola (bilans się nie zmienia).
const BASE := {AiOpponent.Difficulty.EASY: 20, AiOpponent.Difficulty.NORMAL: 40, AiOpponent.Difficulty.HARD: 70}
const SPEED_CAP := 100
const LOSS_FACTOR := 0.25
const DAILY_FULL_GAMES := 10
const DAILY_TAPER := 0.25
## Pierwsza wygrana dnia (decyzja 011): stała premia, raz dziennie, bez obniżki dziennej.
const FIRST_WIN_BONUS := 75


static func compute(summary: MatchSummary, games_today: int) -> Reward:
	var reward := Reward.new()
	reward.base = roundi(int(BASE.get(summary.difficulty, 40)) * Seas.pay(summary.sea))
	reward.loot = summary.loot if summary.loot >= 0 else BattleLoot.estimate(summary.cells_hit, summary.sunk)
	var raw := reward.base + reward.loot
	if summary.won:
		reward.speed_bonus = int(maxi(0, SPEED_CAP - summary.shots) / 2.0)
		raw += reward.speed_bonus
	else:
		raw = roundi(reward.base * LOSS_FACTOR) + reward.loot
	reward.factor = daily_factor(games_today)
	reward.coins = roundi(raw * reward.factor)
	return reward


## Mnożnik dzienny: pełna nagroda przez pierwsze partie dnia, potem obniżka.
static func daily_factor(games_today: int) -> float:
	return 1.0 if games_today < DAILY_FULL_GAMES else DAILY_TAPER
