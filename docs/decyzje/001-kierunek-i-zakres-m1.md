# Decyzja 001: kierunek wizualny i zakres przyrostu M1

Data: 2026-12-11. Głosowali: grafik/UI, programista, tester, kierownik projektu, recenzent.

## Część A: kierunek wizualny

| Opcja | Głosy |
|---|---|
| **A6 Holograficzny stół operacyjny admiralicji** | **3** (grafik, programista, recenzent) |
| A4 Pływowy Atlas | 2 (tester, kierownik) |
| A1, A2, A3, A5 | 0 |

Akcent: A4 (3 głosy) przed A2 (2 głosy).

**Wynik: A6 jako baza z akcentem A4.** Gra to stół operacyjny admiralicji w ciemnym pomieszczeniu. Widok 2D to mapa na blacie (kamera z góry), widok izometryczny to ta sama plansza jako diorama, a strzał to „kamera dowódcy”, która zjeżdża na miejsce uderzenia. Z A4 bierzemy: kolor i kształt kodują informację, sylwetki low-poly z obrysem, HUD w stylu karty planszówki.

## Część B: zakres najbliższego przyrostu

| Pomysł | Głosy |
|---|---|
| B1 Jedna scena 3D, kamery ortogonalne (góra = 2D, izo) i płynne przejścia | 4 |
| B2 AttackDirector: wynik od razu, prezentacja w kolejce, pomijanie i przyspieszanie | 4 |
| B6 Stany pól rozróżnione kształtem, paleta dla daltonistów, skala UI | 4 |
| B9 Pionowy wycinek M1 (menu, rozstawienie, partia, sekwencja 3D, ekran końcowy) | 4 |
| B5 Zapis = seed + log strzałów | 2 |
| B7 Sterowanie klawiaturą | 2 |
| B8 GdUnit4, wstrzykiwany seed, testy scen | 2 |
| B10 Kolejność „ryzyko najpierw” | 2 |
| B3 Proceduralna woda | 1 |
| B4, B11, B12 | 0 |

Remis o 5. miejsce (B5, B7, B8, B10) rozstrzyga kierownik projektu: **B10**.

**Wynik: B1, B2, B6, B9, B10.** Pozostałe pomysły trafiają do kolejki na M2, w kolejności głosów.

## Plan M1 (ryzyko najpierw)

1. Scena stołu 3D, plansze, kamera z trybami góra / izo i wybór pola myszą (z testem round-trip).
2. AttackDirector i trzy warianty sekwencji: pudło, trafienie, zatopienie. Pomijanie (Spacja/Esc) i przyspieszanie.
3. Znaczniki stanów pól rozróżnione kształtem i kolorem.
4. HUD, menu, rozstawienie floty, ekran końcowy.
