# Decyzja 003: uwagi kierownika projektu i styl interfejsu M3

Data: 2026-12-11. Uwagi kierownika projektu: realistyczne modele statków, tryb wieloosobowy, realistyczna woda, fonty i układ „mniej AI slop”, wzorem popularnych strategii.

## Badanie (grafik/UI)

Wspólne wzorce w Civilization VI, XCOM 2, Total War, Company of Heroes 3 i Into the Breach:
- środek ekranu należy do planszy, a interfejs siedzi przy krawędziach;
- cienki pasek górny na całą szerokość (tura, stan, menu);
- lista jednostek i log zdarzeń w bocznych kolumnach;
- jeden duży przycisk akcji w prawym dolnym rogu;
- zero wielkich napisów na środku, powiadomienia to wąskie paski;
- ostre krawędzie, materiał zamiast świecących obrysów, jeden akcent kolorystyczny.

Źródła: [Into the Breach: UI](https://gamedeveloper.com/design/-i-into-the-breach-i-dev-on-ui-design-sacrifice-cool-ideas-for-the-sake-of-clarity-every-time-), [czcionka Civilization](https://madegooddesigns.com/civilization-font/), [czcionka XCOM](https://madegooddesigns.com/xcom-font/), [Total War: Chaos](https://www.typeroom.eu/pentagram-chaos-sega-total-war-bespoke-font-family).

## Głosowanie: styl interfejsu

| Opcja | Głosy |
|---|---|
| **L1 „Mostek okrętu”**: matowa stal, fazowane rogi, Barlow Condensed + Barlow + IBM Plex Mono, akcent sygnałowy pomarańcz | **4** (grafik, programista, tester, recenzent) |
| L2 „Sala map admiralicji”: papier mapy, Cormorant SC + Source Serif 4 | 0 |
| L3 Hybryda | 0 |

**Wynik: L1, jednogłośnie.**

## Konsekwencje dla sceny

Realistyczna woda nie pasuje do holograficznego blatu, dlatego plansze leżą teraz na jednym, ciągłym morzu z niebem i słońcem. Siatka pól jest rysowana na powierzchni wody. Kamera dowódcy widzi horyzont.

## Tryb wieloosobowy

Gra przez sieć (LAN lub internet z przekierowanym portem UDP 24680): jeden gracz tworzy grę, drugi dołącza po adresie IP. Każdy gracz trzyma swoją flotę u siebie, a strzały i wyniki idą przez sieć, więc nie da się podejrzeć floty przeciwnika.
