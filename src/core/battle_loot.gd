class_name BattleLoot
extends RefCounted
## Łup z bitwy (wydanie 2.3, decyzja 019): monety za każde trafione pole i premia za zatopienie.
## Gracz widzi je od razu, gdy lecą z trafionego okrętu do paska u góry, a po bitwie
## zostają w nagrodzie w całości, także po porażce.

const HIT_COINS := 1
const SUNK_COINS := 3  # premia za zatopienie, ponad monetę za samo pole
## Seria trafień (wydanie 2.4): od 3. trafienia z rzędu każde pole daje 1 monetę więcej,
## od 6. dwie. Pudło i pancerz przerywają serię.
## Zatopienie okrętu flagowego (wydanie 2.8) to wielki łup.
const FLAGSHIP_COINS := 30
const STREAK_STEP := 3
const STREAK_MAX_BONUS := 2


## Monety za jeden rozstrzygnięty strzał gracza. Pudło i pancerz, który wytrzymał, nie płacą.
static func coins_for(result: BoardModel.ShotResult) -> int:
	match result:
		BoardModel.ShotResult.HIT:
			return HIT_COINS
		BoardModel.ShotResult.SUNK:
			return HIT_COINS + SUNK_COINS
	return 0


## Dodatkowe monety za trafienie w serii (streak to długość serii razem z tym trafieniem).
static func streak_bonus(streak: int) -> int:
	return clampi(streak / STREAK_STEP, 0, STREAK_MAX_BONUS)


## Łup odtworzony z liczników, gdy podsumowanie go nie ma (starsze zapisy, testy).
static func estimate(cells_hit: int, sunk: int) -> int:
	return HIT_COINS * maxi(cells_hit, sunk) + SUNK_COINS * sunk
