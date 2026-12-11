class_name FleetRules
extends RefCounted
## Zasady floty. Klasyczny polski zestaw: 1×4, 2×3, 3×2, 4×1 na planszy 10×10.
## Statki nie mogą się stykać, także rogami.

const BOARD_SIZE := 10
const CLASSIC_FLEET: Array[int] = [4, 3, 3, 2, 2, 2, 1, 1, 1, 1]
const ALLOW_TOUCHING := false
