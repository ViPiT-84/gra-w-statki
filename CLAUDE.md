# Wskazówki dla agentów

- Silnik: Godot 4.7, GDScript, renderer Forward+. Nie używamy C#.
- Logika w `src/core/` nie może zależeć od węzłów ani widoków. Widoki słuchają sygnałów `BoardModel`.
- Każda zmiana w `src/core/` wymaga testu w `tests/` i zielonego `godot --headless --script res://tests/run_tests.gd`.
- Sceny i zasoby edytujemy jako tekst (.tscn, .tres). Nie commitujemy katalogu `.godot/` ani plików `.import`.
- Komentarze i teksty w grze po polsku, nazwy w kodzie po angielsku.
- Role zespołu i zakres odpowiedzialności: `docs/zespol.md`.
- Logika rozstrzyga strzały od razu (`GameSession.player_shoot` zwraca `ShotEvent`y), a `AttackDirector` tylko je pokazuje. Widoki rysują stan POKAZANY, nie stan logiki.
- Decyzje zespołu zapisujemy w `docs/decyzje/` (karta, głosy, wynik). Remis rozstrzyga kierownik projektu.
- Menu nie może się przewijać: każdą zmianę menu sprawdza `godot --headless --script res://tools/menu_fit.gd` (również w CI).
- Zmiany wyglądu sprawdzamy zrzutami: `xvfb-run -a godot --resolution 1600x900 --script res://tools/capture.gd -- /tmp/shots`.
- Zmiany grafiki porównujemy ujęciami „przed i po”: `tools/capture_gfx.gd` w rendererze Forward+ (lavapipe, decyzja 023).
- Gra sieciowa: węzeł `NetMatch` musi mieć ścieżkę `/root/Game/Net` u obu graczy (RPC). Każda strona rozstrzyga strzały w swoją flotę, przeciwnik dostaje tylko wynik. Zmiany protokołu sprawdzamy `tools/net_selftest.gd` (dwa procesy: `host` i `client`).
- Plansze nie mają własnej geometrii: siatkę, podświetlenie i ślady rysuje shader `assets/shaders/ocean.gdshader` (klasa `Ocean`).
- Wydania: tag `v*` uruchamia `.github/workflows/build.yml` (testy, test sieci, eksport trzech platform, publikacja). Notatki wydania muszą istnieć w `docs/wydania/<tag>.md`.
