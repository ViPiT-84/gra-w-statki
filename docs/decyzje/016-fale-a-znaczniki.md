# Decyzja 016: fale zasłaniają znaczniki (poprawka 2.0.1)

**Zgłoszenie kierownika (Piotr, 12.12):** „Jak faluje woda podczas gry, w szczególności przy wietrze, ale nie tylko, są momenty, że fale zasłaniają znaczniki X, O i kropki, które pokazują, gdzie nie można już strzelać. To frustrujące.”

## Diagnoza (tester, programista)

- Fale Gerstnera w `ocean.gdshader` podnoszą wodę do ok. 0,16 × siła fal: 0,11 w ciszy, 0,18 przy wietrze, 0,27 w sztormie, plus 0,05 od kręgów po strzale.
- Znaczniki leżały tuż nad wodą: kropka wykluczenia i pole zatopienia na wysokości 0,10, pierścień pudła 0,12. Grzbiet fali przechodził więc przez nie nawet w ciszy, a w sztormie zakrywał je całe.
- Fale przesuwały też wodę w bok, więc siatka „pływała” względem znaczników.

## Karta

| # | Pomysł | Nakład |
|---|---|---|
| A | Podnieść znaczniki nad najwyższą falę | S |
| B | Spokojna woda nad planszami: fale gaszone nad siatką, pełne poza nią | S |
| C | Znaczniki rysowane zawsze na wierzchu (bez testu głębi) | S |
| D | Znaczniki kołyszą się na fali razem z wodą | M |

## Głosowanie (każda rola wybiera 2)

- Kierownik: B, A
- Programista: B, A
- Grafik: B, D
- Tester: B, A
- Recenzent: B, C

**Wynik:** B 5 głosów, A 3, C i D po 1. Wchodzą B i A.
Same wyższe znaczniki (A) w sztormie wisiałyby wysoko nad wodą i w izometrii przesuwały się względem pól; „zawsze na wierzchu” (C) przebijałoby okręty i dym. Kołysanie (D) nie usuwa problemu przesuwania siatki.

## Ustalenia

- Shader oceanu (`board_calm = 0.22`): nad planszami i w pasie wokół nich fale mają 22% wysokości i przesunięcia, z łagodnym przejściem do pełnego morza. Mapa normalnych i kolor grzbietów zostają, więc woda dalej żyje, a siatka stoi w miejscu.
- Najwyższa woda nad planszą w sztormie to ok. 0,07; znaczniki podniesione z zapasem: kropka i pole zatopienia 0,13, pierścień 0,14.
- Sprawdzenie: `tools/capture_waves.gd` (plansza pełna znaczników, wiatr i sztorm, kilka chwil po sobie, izometria i mapa), zrzuty przed i po.

## Dodatek: przycięcia przy rozstawianiu i salwie (issues #34, #35)

**Zgłoszenie kierownika (Piotr, 12.12):** „Podczas rozstawiania statków przy każdym kliknięciu jest mikro ścinka, cyklicznie. Także podczas salwy, jak się przybliża i robi wybuch, też są przycinki.”

**Pomiar (tester, `tools/perf_probe.gd`):**

| Co | Przed | Po |
|---|---|---|
| Najgorsze kliknięcie przy rozstawianiu | 65 ms | 3 ms |
| Rozstawienie całej floty (suma) | 470 ms | 24 ms |
| 30 efektów salwy (wybuch, plusk, ogień) | 153 ms | 1,2 ms |

**Przyczyny:**
- `BoardGrid3D.rebuild_ships()` po każdym kliknięciu budował od zera wszystkie okręty, a `ShipMeshFactory.build` generuje kadłub i nadbudówki z siatek (4–16 ms na okręt). Im więcej okrętów na planszy, tym dłuższa przerwa, stąd wrażenie cykliczności. Duch okrętu pod kursorem był budowany od zera przy każdym ruchu.
- `AttackEffects` przy każdym efekcie tworzył nowe materiały cząsteczek, siatki i tekstury gradientu, a pocisk dostawał nową kulę i materiał.

**Głosowanie nad rozwiązaniem:** wzorce budowane raz i kopiowane (programista, recenzent, tester, kierownik) przeciw przebudowie tylko nowego okrętu (grafik). Wybrane wzorce: naprawiają też ducha pod kursorem i odsłanianie floty wroga.

**Ustalenia:** wzorce okrętów według rodzaju, barwy i malowania (kopie dzielą siatki i materiały, lampki dostają własny rytm); wspólne zasoby cząsteczek według rodzaju efektu; wspólna kula pocisku; `AttackEffects.prewarm()` i `ShipMeshFactory.prewarm()` przy starcie gry.
