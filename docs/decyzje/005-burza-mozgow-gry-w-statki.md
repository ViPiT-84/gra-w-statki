# Decyzja 005: burza mózgów na podstawie topowych gier w statki

**Zgłoszenie kierownika (Piotr):** usunąć skalowanie interfejsu (po powiększeniu nie dało się wrócić), uporządkować animację strzału (podświetlenie celu, najazd kamery, strzał zamiast chaosu), dodać w menu zakładkę „Widok” z możliwością chowania zbędnych paneli, a zespół ma zrobić burzę mózgów na podstawie najlepszych gier w statki.

## Co mówią gry i gracze

- **Sea Battle 2** (App Store, 4,6): tryb klasyczny i zaawansowany (samoloty, okręty podwodne, miny, radar), rangi, skórki floty. Chwalony wygląd, krytyka reklam i nagłych skoków trudności AI. [App Store](https://apps.apple.com/gb/app/sea-battle-2/id913173849)
- **Fleet Battle** (App Store, 4,7, ok. 11 tys. ocen): warianty strzałów (Salvo, Multi Shot, Chainfire), formacja bez stykania się okrętów, rangi i medale. [App Store](https://apps.apple.com/us/app/fleet-battle-sea-battle-game/id904275738)
- **Hasbro's BATTLESHIP** (Steam, 83% pozytywnych): tryb Commanders, 6 dowódców z umiejętnościami. [Steam](https://store.steampowered.com/app/893050/Hasbros_BATTLESHIP/)
- **Battleship (2016), recenzja Gaming Age:** dobrze oceniony strzał rozpoznawczy, ale efektowna oprawa przykrywa podstawy gry. [Gaming Age](https://gaming-age.com/2016/09/battleship-review-xbox-one/amp/)
- **Pominięcie animacji:** gracze kart i strategii chcą pomijać i przyspieszać animacje, gdy znają już wynik. [Forum Blizzarda](https://us.forums.blizzard.com/en/hearthstone/t/feature-request-animation-turning-off-and-battle-skip/145908)
- **Wzorce UX:** informacja kontekstowa w jednym miejscu, stopniowe odsłanianie, ważne zdarzenia jako wyraźne wskaźniki. [Game Developer](https://www.gamedeveloper.com/design/ui-strategy-game-design-dos-and-don-ts), [UX Collective](https://uxdesign.cc/how-to-not-overwhelm-players-c0e1d14c6b4c)

## Pomysły

| # | Pomysł | Źródło | Nakład |
|---|---|---|---|
| 1 | Tryb skupienia: panele boczne chowane klawiszem | Game Developer, UX Collective | S |
| 2 | Jeden panel celu przy przycisku OGNIA | Game Developer, UX Collective | S |
| 3 | Skrócony dziennik | UX Collective | S |
| 4 | Banery zdarzeń zamiast czytania dziennika | Game Developer | S |
| 5 | Kamera dowódcy tylko dla trafień (opcja) | Forum Blizzarda | S |
| 6 | Pomijanie i tempo animacji | Forum Blizzarda | S |
| 7 | Spokojna kamera: jedno płynne ujęcie | Gaming Age | M |
| 8 | Strzał rozpoznawczy 3×3 | Battleship 2016 | M |
| 9 | Warianty strzałów (Salwa, Multi-shot) | Fleet Battle | M |
| 10 | Tryb zaawansowany (miny, radar, samoloty) | Sea Battle 2 | L |
| 11 | Dowódcy z umiejętnościami | Hasbro's BATTLESHIP | L |
| 12 | Rangi, medale i statystyki | Sea Battle 2, Fleet Battle | M |

## Głosowanie (każda rola wybiera 5)

- Projektant: 1, 5, 7, 8, 12
- Programista: 1, 2, 3, 5, 6
- Tester: 1, 4, 5, 6, 7
- Recenzent: 1, 2, 5, 6, 7

**Wynik:** 1 i 5 po 4 głosy, 6 i 7 po 3, 2 dwa głosy, potem 4. Najpierw porządek w interfejsie i animacji, potem nowe mechaniki (Gaming Age: dodatki nie mogą przykryć rdzenia gry).

## Co weszło w tej wersji

- **(7) Spokojna kamera:** strzał ma cztery kroki: pomarańczowy znacznik namierza pole na mapie, kamera jednym płynnym ruchem zjeżdża z widoku mapy nad cel (bez cięcia), pocisk wlatuje w nieruchomy kadr, a po efekcie kamera wraca tą samą drogą.
- **(5) Kamera dowódcy: każdy strzał / tylko trafienia / wyłączona** w zakładce Widok. Pudła bez kamery też pokazują namierzanie i plusk na mapie.
- **(6) Tempo animacji 1× / 1,5× / 2×** w zakładce Widok, Spacja i Esc pomijają jak wcześniej.
- **(1) Tryb skupienia:** klawisz Tab chowa i przywraca panele boczne.
- **Zakładka Widok:** włączanie i wyłączanie paneli „Stan obu flot”, „Dziennik ostrzału”, „Podpowiedzi sterowania”. Pasek górny odchudzony (tempo i kamera przeniesione do menu).
- **Skalowanie interfejsu usunięte**, a zapisana wcześniej skala jest ignorowana (zawsze 100%).

## Kolejka

Pomysły 2 i 4 (panel celu z wynikiem ostatniego strzału, banery zdarzeń) w następnym kroku, 8–12 do dyskusji po uporządkowaniu UI.
