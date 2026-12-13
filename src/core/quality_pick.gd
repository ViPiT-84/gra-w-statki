class_name QualityPick
extends RefCounted
## Jakość grafiki na pierwsze uruchomienie (wydanie 4.0, decyzja 023). Gra nie zna mocy karty,
## ale zna jej rodzaj i renderer: zgadujemy rozsądnie, a gracz może to zmienić w opcjach.

enum Level { LOW, MEDIUM, HIGH, ULTRA }
const NAMES := ["NISKA", "ŚREDNIA", "WYSOKA", "ULTRA"]

## Rodzaje urządzeń jak w RenderingDevice.DeviceType (bez zależności od silnika w logice).
const DEVICE_OTHER := 0
const DEVICE_INTEGRATED := 1
const DEVICE_DISCRETE := 2
const DEVICE_VIRTUAL := 3
const DEVICE_CPU := 4


## `forward_plus` = renderer Forward+ (Vulkan, D3D12, Metal); false = OpenGL (Compatibility).
## Ultra nigdy nie jest wybierana sama: to świadomy wybór gracza z mocną kartą.
static func for_device(device_type: int, forward_plus: bool) -> int:
	if not forward_plus:
		return Level.LOW if device_type in [DEVICE_CPU, DEVICE_VIRTUAL] else Level.MEDIUM
	match device_type:
		DEVICE_DISCRETE:
			return Level.HIGH
		DEVICE_INTEGRATED:
			return Level.MEDIUM
	return Level.LOW
