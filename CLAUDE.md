# Wskazówki dla agentów

- Silnik: Godot 4.7, GDScript, renderer Forward+. Nie używamy C#.
- Logika w `src/core/` nie może zależeć od węzłów ani widoków. Widoki słuchają sygnałów `BoardModel`.
- Każda zmiana w `src/core/` wymaga testu w `tests/` i zielonego `godot --headless --script res://tests/run_tests.gd`.
- Sceny i zasoby edytujemy jako tekst (.tscn, .tres). Nie commitujemy katalogu `.godot/` ani plików `.import`.
- Komentarze i teksty w grze po polsku, nazwy w kodzie po angielsku.
- Role zespołu i zakres odpowiedzialności: `docs/zespol.md`.
