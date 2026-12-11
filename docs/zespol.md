# Zespół agentów

| Rola | Zakres | Wynik pracy |
|---|---|---|
| Kierownik projektu | Plan etapów, kolejność zadań, pilnowanie zakresu, statusy | Mapa drogowa, lista zadań na etap |
| Programista | Logika gry, widoki, sterowanie, przeciwnik komputerowy | Kod, pull requesty |
| Grafik / projektant UI | Styl wizualny, motyw interfejsu, modele statków, efekty trafień | Style guide, makiety, zasoby, shadery |
| Tester | Testy automatyczne logiki, testy rozgrywki, raporty błędów | Testy w `tests/`, zgłoszenia |
| Recenzent | Przegląd kodu i UI, spójność z założeniami | Uwagi do PR, akceptacja etapu |

## Etapy

1. Szkielet projektu i logika gry z testami. **Gotowe.**
2. M1, pionowy wycinek: stół 3D, mapa/diorama, kamera dowódcy, rozstawienie, HUD. **Gotowe** (decyzja 001).
3. M2: dźwięk proceduralny, woda proceduralna, poziomy trudności AI. **Gotowe** (decyzja 002).
4. M3, kolejka z głosowania: zapis i kinowa powtórka, testy scen (GdUnit4), pełna klawiatura w menu, ekran ustawień, eksport na Windows/Linux/macOS.
