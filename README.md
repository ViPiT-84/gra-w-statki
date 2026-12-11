# Gra w statki

Gra w statki w silniku **Godot 4.7** (licencja MIT): plansza w 2D i w rzucie izometrycznym (2.5D), a każdy strzał pokazany jako krótka sekwencja w 3D. Inna animacja dla pudła, trafienia i zatopienia.

Platforma docelowa: komputer (Windows, Linux, macOS), renderer Forward+.

## Uruchomienie

1. Pobierz [Godot 4.7](https://godotengine.org/download) (wersja standardowa, nie .NET).
2. W menedżerze projektów wybierz **Importuj** i wskaż plik `project.godot`.
3. Uruchom klawiszem **F5**.

## Testy

```
godot --headless --script res://tests/run_tests.gd
```

## Struktura

| Katalog | Zawartość |
|---|---|
| `src/core/` | Logika gry niezależna od grafiki: plansza, statki, zasady floty, przeciwnik komputerowy |
| `src/views/board_2d/` | Widok planszy 2D |
| `src/views/iso/` | Widok izometryczny (etap 4) |
| `src/views/attack_3d/` | Sekwencja strzału 3D (etap 5) |
| `src/ui/theme/` | Motyw interfejsu (etap 3) |
| `scenes/` | Sceny Godota |
| `tests/` | Testy logiki |
| `docs/` | Dokumentacja projektu i role zespołu |

## Zasady (klasyczne polskie)

Plansza 10×10, flota: 1× czteromasztowiec, 2× trójmasztowiec, 3× dwumasztowiec, 4× jednomasztowiec. Statki nie mogą się stykać, także rogami. Po trafieniu strzelasz dalej.
