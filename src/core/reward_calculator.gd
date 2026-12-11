class_name RewardCalculator
extends RefCounted
## Czysta funkcja nagrody za partię (decyzja 010). Porażka płaci 50% sumy podstawowej,
## czyli ok. 40% nagrody za wygraną. Po 10 partiach w ciągu dnia nagroda spada do 25%.

const BASE := {AiOpponent.Difficulty.EASY: 40, AiOpponent.Difficulty.NORMAL: 60, AiOpponent.Difficulty.HARD: 90}
const SUNK_BONUS := 3
const SPEED_CAP := 100
const LOSS_FACTOR := 0.5
const DAILY_FULL_GAMES := 10
const DAILY_TAPER := 0.25
## Pierwsza wygrana dnia (decyzja 011): stała premia, raz dziennie, bez obniżki dziennej.
const FIRST_WIN_BONUS := 75


static func compute(summary: MatchSummary, games_today: int) -> Reward:
	var reward := Reward.new()
	reward.base = int(BASE.get(summary.difficulty, 60))
	reward.sunk_bonus = SUNK_BONUS * summary.sunk
	var raw := reward.base + reward.sunk_bonus
	if summary.won:
		reward.speed_bonus = int(maxi(0, SPEED_CAP - summary.shots) / 2.0)
		raw += reward.speed_bonus
	else:
		raw = roundi(raw * LOSS_FACTOR)
	reward.factor = 1.0 if games_today < DAILY_FULL_GAMES else DAILY_TAPER
	reward.coins = roundi(raw * reward.factor)
	return reward
