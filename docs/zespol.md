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
4. M3, uwagi kierownika: realistyczne okręty i morze, gra sieciowa, nowy układ interfejsu i fonty. **Gotowe** (decyzja 003).
5. M4, pierwsze wydanie v0.1.0: weryfikacja uczciwości w sieci, wykluczanie pól (decyzja 004), ustawienia, eksport i automatyczne wydania. **Gotowe.**
6. M5, rozwój floty i osiągnięcia (decyzja 010): pancerz, bronie specjalne, monety i medale, Stocznia. **Pierwszy przyrost gotowy (PR #15).**
7. Kolejka po M5: zapis i kinowa powtórka, ręczne notatki na planszy (wariant C z decyzji 004), testy scen (GdUnit4), podpisywanie paczek.
