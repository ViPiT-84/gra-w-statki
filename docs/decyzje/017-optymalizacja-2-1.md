# Decyzja 017: optymalizacja całej gry i nowe README (wydanie 2.1)

**Zgłoszenie kierownika (Piotr, 12.12):** „Wiesz już, co było przyczyną przycięć, więc poszukaj takich błędów w całej grze, gdzie coś mogłoby się raz renderować, a nie w kółko te same elementy. Zrób optymalizację całej gry. Przebuduj README: odświeżone, bez tylu rzeczy historycznych, ładne, schludne i z nowymi zrzutami. Daj to jako wydanie 2.1.”

## Przegląd (tester, programista, grafik)

Szukaliśmy rzeczy liczonych od nowa co klatkę albo przy każdej akcji, choć wynik się nie zmienia. Pomiar wywołań rysowania: `tools/perf_frames.gd`, przycięcia: `tools/perf_probe.gd`.

| # | Znalezisko | Koszt | Issue |
|---|---|---|---|
| A | Niebo używało wbudowanego czasu shadera, więc Godot co klatkę przeliczał mapę odbić (6 ścian sześcianu i filtrowanie), a pogoda co klatkę zmieniała materiał nieba | GPU przez całą grę | #36 |
| B | Flagi „STATKI” w menu: każdy z ~570 czworokątów osobnym poleceniem rysowania | 570 z 861 wywołań w menu | #37 |
| C | Pogoda wysyłała ~25 parametrów co klatkę; tło menu rysowało się od nowa co klatkę; ten sam czas wpisywany do 4 materiałów | CPU co klatkę | #38 |
| D | Piana przy burtach i ropa liczyły własne pełne fale, a woda nad planszami od 2.0.1 jest spokojniejsza | błąd widoczny w sztormie | #39 |
| E | Kropki, pola zatopienia, podgląd broni, celownik, pancerz i sonar tworzyły nową siatkę dla każdego pola; etykieta pola przeliczana przy każdym ruchu myszy | CPU przy akcjach | #40 |

## Głosowanie (każda rola wybiera 4)

- Kierownik: A, B, D, E
- Programista: A, B, C, D
- Grafik: A, B, D, C
- Tester: A, B, D, E
- Recenzent: B, C, D, E

**Wynik:** B i D po 5 głosów, A 4, C i E po 3. Wchodzi wszystko, bo każda poprawka jest mała i nie zmienia wyglądu (poza naprawą D).

## Ustalenia

- **Wspólny stan morza** (`assets/shaders/sea.gdshaderinc`, globalne parametry shaderów w `project.godot`): czas, siła fal, położenie plansz i wyciszenie fal. Ocean ustawia czas jednym wywołaniem na klatkę; woda, piana, ropa, niebo i deszcz czytają te same wartości. Piana i ropa używają tej samej funkcji wysokości co woda.
- **Niebo** bierze czas z `sea_time`, więc mapa odbić przelicza się tylko przy zmianie pogody lub pory dnia.
- **Pogoda** wysyła parametry tylko, gdy wartości się zmieniły (z dokładnością 0,002).
- **Flagi**: jedna siatka na cały sznur, odświeżana 30 razy na sekundę. **Tło menu**: 10 razy na sekundę i przy zmianie rozmiaru.
- **Znaczniki**: wspólne siatki i materiały. **Etykieta pola**: nowy tekst tylko przy zmianie pola.
- `docs/.gdignore`: zrzuty w dokumentacji nie są importowane przez edytor.

**Pomiar w menu:** 861 → 294 wywołania rysowania na klatkę.

## README

Nowe README opisuje grę taką, jaka jest dziś: co jest w grze, zrzuty, zasady, sterowanie, gra sieciowa i krótka część dla twórców. Historia wersji jest w `docs/wydania/` i `docs/decyzje/`. Zrzuty zostały zrobione na nowo w 2.1 (JPG, 2,5 MB zamiast 17 MB).
