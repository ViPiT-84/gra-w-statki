class_name BattleLoot
extends RefCounted
## Łup z bitwy (wydanie 2.3, decyzja 019): monety za każde trafione pole i premia za zatopienie.
## Gracz widzi je od razu, gdy lecą z trafionego okrętu do paska u góry, a po bitwie
## zostają w nagrodzie w całości, także po porażce.

const HIT_COINS := 1
const SUNK_COINS := 3  # premia za zatopienie, ponad monetę za samo pole


## Monety za jeden rozstrzygnięty strzał gracza. Pudło i pancerz, który wytrzymał, nie płacą.
static func coins_for(result: BoardModel.ShotResult) -> int:
	match result:
		BoardModel.ShotResult.HIT:
			return HIT_COINS
		BoardModel.ShotResult.SUNK:
			return HIT_COINS + SUNK_COINS
	return 0


## Łup odtworzony z liczników, gdy podsumowanie go nie ma (starsze zapisy, testy).
static func estimate(cells_hit: int, sunk: int) -> int:
	return HIT_COINS * maxi(cells_hit, sunk) + SUNK_COINS * sunk
