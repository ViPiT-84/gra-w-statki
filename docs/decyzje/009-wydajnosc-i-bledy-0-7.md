# 009: Wydajność i polowanie na błędy w 0.7.0

Prośba kierownika (11.12): „rozłóż grę na czynniki pierwsze, zoptymalizuj i wyłap błędy”.

## Pomiary (`tools/profile.gd`, xvfb, rendering programowy)
Liczby obiektów i wywołań rysowania są prawdziwe, czas klatki jest tylko względny.

| Moment | Wywołania rysowania przed → po | Trójkąty przed → po |
|---|---|---|
| Bitwa, izometria | 1200 → 344 | 204 tys. → 204 tys. |
| Po pełnej partii | 2460 → 750 | 688 tys. → 316 tys. |

## Gdzie szła wydajność
1. **Okręty**: każdy składał się z kilkudziesięciu osobnych obiektów (wieże, pudła, kominy), a każdy obiekt rysuje się osobno, także w przebiegach cieni. Teraz części łączą się w jedną siatkę na materiał (`ShipMeshFactory._merge_parts`), a materiały okrętów są wspólne (cache). Wygląd bez zmian.
2. **Znaczniki pudła**: domyślny `TorusMesh` ma ponad 8 tys. trójkątów, a każde pudło tworzyło własny. Teraz jedna wspólna, lekka siatka (ok. 400 trójkątów), wspólne materiały znaczników.
3. **Jakość grafiki** (nowe ustawienie): niska wyłącza wygładzanie, SSAO i poświatę, upraszcza cienie i siatkę fal. Pomiar: niska to ok. 3 razy mniej pracy renderowania niż wysoka i prawie 3 razy mniej pamięci wideo.

## Błędy znalezione testami
- `tools/fuzz.gd` (losowe działania w dowolnych stanach: strzały w złe pola, menu, nowa bitwa w trakcie salwy, zmiany ustawień) znalazł skrypt, który wywracał się na polu poza planszą (`cell_name`). Naprawione i zabezpieczone też w `_fire_at_cursor`.
- Podczas pracy nad łączeniem siatek test headless pokazał, że w trybie bez renderera siatki są puste. Łączenie to teraz pomija, więc CI przechodzi.

## Czego nie ruszamy
Siatka oceanu ma 135 tys. trójkątów, ale to dla karty graficznej drobiazg; na słabych komputerach zmniejsza ją jakość niska. Znaczniki pól nadal są osobnymi obiektami (ok. 300 po partii); zamiana na MultiMesh da niewiele, a skomplikuje animacje.
