# Gra w statki

Gra w statki w silniku **Godot 4.7** (licencja MIT): plansza w 2D i w rzucie izometrycznym (2.5D), a każdy strzał pokazany jako krótka sekwencja w 3D. Inna animacja dla pudła, trafienia i zatopienia.

Platforma docelowa: komputer (Windows, Linux, macOS), renderer Forward+.

![Diorama](docs/zrzuty/09_po_turze_wroga.png)

## Co już działa (przyrost M1)

- Stół operacyjny 3D z dwiema planszami. **Mapa 2D** (klawisz 1) i **Diorama** izometryczna (klawisz 2), płynne przejście kamery.
- Rozstawianie floty myszą lub klawiaturą (R obraca), z podglądem i walidacją, albo losowo.
- **Kamera dowódcy**: każdy strzał to krótka sekwencja 3D. Pudło to plusk i pierścień na wodzie, trafienie to wybuch i ogień, zatopienie to przechył i pójście na dno.
- Sekwencje można pominąć (Spacja), pominąć całą turę wroga (Esc), przyspieszyć (Tempo) albo wyłączyć.
- Stany pól rozróżnione kształtem i kolorem (paleta bezpieczna dla daltonistów), panele boczne chowane klawiszem Tab.
- Przeciwnik komputerowy, ekran końcowy ze statystykami.

## Nowe w M2 (decyzja 002)

- **Trzy poziomy przeciwnika** do wyboru w menu. Średnio do wygranej potrzebuje: łatwy 88, normalny 74, trudny 55 strzałów. Trudny liczy mapę prawdopodobieństwa wszystkich możliwych ułożeń floty.
- **Woda proceduralna**: fale, piana wokół kadłubów, pierścienie fal po każdym strzale, plamy paliwa po trafieniach.
- **Dźwięk proceduralny** generowany w kodzie (bez plików audio): wystrzał, plusk, wybuch, skrzypienie tonącego kadłuba, sonar na początku tury, kliknięcia, szum sali dowodzenia. Przycisk „Dźwięk” wycisza.

## Nowe w M3 (decyzja 003, uwagi kierownika)

- **Realistyczne okręty**: proceduralne kadłuby z linią wodną, farbą przeciwporostową, drewnianym pokładem, wieżami artyleryjskimi, nadbudówkami i kominami. Cztery klasy: pancernik, krążownik, niszczyciel, okręt podwodny.
- **Realistyczne morze**: jedno ciągłe morze z falami Gerstnera, drobnymi zmarszczkami, grzywaczami, niebem z nisko stojącym słońcem i mgłą na horyzoncie. Siatka plansz jest rysowana na wodzie jak na mapie morskiej.
- **Realistyczne efekty**: plusk to kolumna wody z mgiełką, trafienie to kula ognia, odłamki i słup dymu.
- **Gra sieciowa (LAN lub internet)**: „Utwórz grę” na jednym komputerze, „Dołącz” z adresem IP na drugim (port UDP 24680). Każdy gracz trzyma swoją flotę u siebie, a do przeciwnika idzie tylko wynik strzału.
- **Nowy układ interfejsu „Mostek okrętu”**, wzorowany na strategiach (Total War, Company of Heroes, Cold Waters, Victoria 3): górny pasek z turą i widokami, po lewej stan obu flot, po prawej dziennik ostrzału, w prawym dolnym rogu cel i przycisk ognia. Fonty Barlow, Barlow Condensed i IBM Plex Mono.

![Mapa 2D](docs/zrzuty/04_bitwa_mapa.png)

## Gra sieciowa

1. Gracz A: menu → **Utwórz grę**. Na ekranie pojawi się jego adres IP.
2. Gracz B: wpisuje ten adres → **Dołącz**.
3. Obaj rozstawiają flotę i klikają **Gotowy**. Zaczyna gospodarz, po pudle ruch przechodzi na drugą stronę.

Przez internet gospodarz musi przekierować port UDP 24680 na routerze. Test dwóch procesów na jednym komputerze: `tools/net_selftest.gd` (opis w pliku).

## Nowe w M4 (pierwsze wydanie, v0.1.0)

- **Uczciwa gra sieciowa**: przed bitwą każdy gracz wysyła skrót SHA-256 swojej floty z losową solą, po partii obaj ją ujawniają i gra sprawdza każdą odpowiedź na strzały. Oszustwo jest pokazywane na ekranie końcowym.
- **Wykluczanie pól wokół zatopionego okrętu** (decyzja 004): przygaszone kropki, strzał w nie jest zablokowany. Można to wyłączyć w ustawieniach.
- **Ustawienia w menu**: głośność, pełny ekran, wykluczanie pól. Zapis w `user://ustawienia.cfg`.
- **Gotowe paczki** na Windows, Linux i macOS budowane automatycznie przez GitHub Actions po wypchnięciu tagu `v*`.

## Nowe w 0.2.0 (decyzja 005)

- **Czytelny strzał**: namierzanie pola na mapie, płynny najazd kamery bez cięcia, pocisk w nieruchomym kadrze, powrót tą samą drogą.
- **Zakładka „Widok” w menu**: kamera dowódcy (każdy strzał / tylko trafienia / wyłączona), tempo animacji, włączanie i wyłączanie paneli. Klawisz Tab chowa panele w bitwie.
- **Skalowanie interfejsu usunięte.**

## Nowe w 1.0 (decyzje 013 i 014)

- **Pogoda dynamiczna**: cisza, wiatr, deszcz i sztorm z piorunami, zmiana co 4 tury.
- **Klimat bitwy**: przy wielu wrakach i małej flocie niebo robi się czerwone i mroczne; morska muzyka ambient (przybój, mewy, dzwon boi) spokojna, smutna albo groźna.
- **Lampki na masztach** i światła burtowe okrętów.
- **Podpowiedzi** przy każdym przycisku, ze skrótami klawiszowymi.
- **Menu pod prawym przyciskiem** na wodach wroga (broń, kierunek torpedy, widok) i **etykieta pola** przy kursorze.
- **Animowane akcenty**: rozbłyski i dźwięk przy najechaniu, radar przy turze wroga, linia zmiany tury, rozbłyski w dzienniku i na liście floty.

## Nowe w 0.9.0 (decyzja 012)

- **Nowy wygląd menu i Stoczni**: tło jak mapa morska z różą wiatrów, łopoczące flagi Międzynarodowego Kodu Sygnałowego, które literują „STATKI”.
- **Ikony** monet, medali, broni, pancerza i osiągnięć, rysowane w grze (bez plików graficznych).
- **Animacje i przejścia**: wsuwane menu, przejście pasami przy starcie bitwy, sprężyste przyciski, raport z odliczaniem monet i odznakami osiągnięć.
- Stocznia w kartach: poziom w rombach, cena z ikoną waluty, osiągnięcia z paskiem postępu.

## Nowe w 0.8.0 (decyzje 010 i 011)

- Tryb **Rejs (ulepszenia)** przeciwko komputerowi: za każdą partię dostajesz monety, a za osiągnięcia medale.
- **Stocznia** (przycisk w menu): pancerz okrętów (płyty +1 pole życia), salwa krzyżowa i torpeda (linia do 5 pól), ładunki na bitwę.
- 14 osiągnięć (3 ukryte). Profil zapisuje się w `user://profil.json` (kopia `.bak`).
- Klawisze w bitwie: Q działo, E salwa, F torpeda, R obrót torpedy. Gra sieciowa pozostaje klasyczna.
- **Pierwsza wygrana dnia**: +75 monet raz dziennie. W Rejsie wróg na poziomie normalnym i trudnym ma też salwy.
- Balans sprawdza `tools/balance_sim.gd` (także w CI): mocny gracz z kompletem ulepszeń wygrywa z trudnym w ok. 60% partii.

## Nowe w 0.7.0 (decyzja 009)

- **Wydajność**: ok. 3,5 raza mniej wywołań rysowania w bitwie dzięki łączeniu części okrętów i wspólnym materiałom, a znaczniki pudła są wielokrotnie lżejsze.
- **Jakość grafiki** w Ustawieniach: niska, średnia, wysoka.
- **Testy**: `tools/profile.gd` (pomiary) i `tools/fuzz.gd` (losowe działania, w CI).

## Nowe w 0.6.0 (decyzja 008)

- **Baner zatopienia** z klasą okrętu i liczbą okrętów, które zostały na wodzie.
- **Ślady trafień**: osmalenia na pokładzie i burtach, a uszkodzony okręt osiada i przechyla się na burtę.
- **Pora dnia** w ustawieniach: dzień albo zachód słońca.
- **Playtest** (`tools/playtest.gd`): automatyczne pełne partie w CI. Naprawione błędy zwolnionych węzłów w efektach.

## Nowe w 0.5.0 (decyzja 007)

- **Powrót do bitwy z menu**: MENU i Esc w trakcie gry otwierają menu z przyciskiem „Wróć do bitwy”. Gra z komputerem jest wtedy wstrzymana.
- **Nowy ekran ustawień** zamiast zakładek. Esc cofa o jeden poziom.
- **Ślad wraku**: po zatopieniu piana znika, a na wodzie zostaje plama ropy ze szczątkami i dym.

## Nowe w 0.4.0 (decyzja 006)

- **Nowe modele okrętów**: wieże o skośnych pancerzach z osłonami luf, piętrowe nadbudówki z oknami mostka i skrzydłami, maszty trójnożne z marsem, owalne kominy z czarnymi czapami, falochron, kotwice, wyrzutnie torped i bomby głębinowe na niszczycielach.
- **Nowy okręt podwodny**: kiosk ze sterami głębokości, peryskopy, działo pokładowe, stery na rufie.
- **Piana przy burtach**: okręty „siedzą” w wodzie, z falą dziobową i spienioną wodą za rufą, która porusza się razem z falami.

## Nowe w 0.3.0

- **Okręty z teksturami**: poszycie z widocznymi płytami i spawami, rdzawe zacieki, farba przeciwporostowa pod linią wody, iluminatory, drewniany pokład, szalupy, działka przeciwlotnicze i dalmierz.
- **Niebo i horyzont**: niebo z chmurami i słońcem, morze ciągnie się aż po horyzont, a kamera dowódcy patrzy niżej, więc w zbliżeniu widać linię horyzontu.
- **Nowe ustawienia domyślne**: tempo animacji 1,5×, kamera dowódcy tylko przy trafieniach (także dla zapisanych ustawień z 0.2.0, jednorazowo).

## Pobranie gotowej gry

Gotowe paczki są w zakładce [Releases](https://github.com/ViPiT-84/gra-w-statki/releases). Rozpakuj i uruchom, instrukcja w `CZYTAJ.txt`.

## Uruchomienie ze źródeł

1. Pobierz [Godot 4.7](https://godotengine.org/download) (wersja standardowa, nie .NET).
2. W menedżerze projektów wybierz **Importuj** i wskaż plik `project.godot`.
3. Uruchom klawiszem **F5**.

## Testy

```
godot --headless --script res://tests/run_tests.gd
godot --headless --script res://tools/playtest.gd
godot --headless --script res://tools/fuzz.gd -- 1 300
```

Te same testy i test gry sieciowej uruchamia GitHub Actions przy każdym pull requeście.

## Wydanie nowej wersji

1. Podnieś `config/version` w `project.godot` i wersje w `export_presets.cfg`.
2. Dopisz notatki w `docs/wydania/vX.Y.Z.md`.
3. Wypchnij tag `vX.Y.Z` albo uruchom ręcznie workflow „Testy i wydanie” (Actions → Run workflow) z polem `wydanie` = `vX.Y.Z`. Workflow zbuduje paczki, utworzy tag i opublikuje wydanie.

## Struktura

| Katalog | Zawartość |
|---|---|
| `src/core/` | Logika gry niezależna od grafiki: plansza, statki, sesja gry, przeciwnik komputerowy |
| `src/views/table/` | Morze, plansze 3D, modele okrętów, kamery mapa/diorama, wybór pola |
| `src/views/attack_3d/` | Reżyser sekwencji strzału i efekty proceduralne |
| `src/ui/` | HUD, karty floty, motyw i paleta |
| `src/audio/` | Synteza dźwięków i odtwarzacz efektów |
| `src/net/` | Gra sieciowa: połączenie ENet, protokół strzał/wynik, walidacja odpowiedzi |
| `assets/` | Shadery (ocean, nakładka kamery) i fonty (Barlow, Barlow Condensed, IBM Plex Mono, licencja OFL) |
| `tools/` | Zrzuty ekranu: `xvfb-run godot --script res://tools/capture.gd -- <katalog>` |
| `scenes/` | Sceny Godota |
| `tests/` | Testy logiki |
| `docs/` | Dokumentacja projektu i role zespołu |

## Zasady (klasyczne polskie)

Plansza 10×10, flota: 1× czteromasztowiec, 2× trójmasztowiec, 3× dwumasztowiec, 4× jednomasztowiec. Statki nie mogą się stykać, także rogami. Po trafieniu strzelasz dalej.

## Wersja 2.0 premium (decyzja 015)

- **Kariera dowódcy**: XP za każdą partię i 15 stopni marynarki z naszywkami; awans płaci monety, co trzeci stopień medal.
- **Misje dnia** (1.2): trzy zadania dziennie z nagrodą w monetach i XP, komplet daje medal.
- **Nalot i sonar** (1.3): bomby na kwadrat 2×2 i rozpoznanie obszaru 3×3 bez utraty tury.
- **Kampania bałtycka** (1.4): 10 kontraktów z warunkami i gwiazdkami.
- **Dowódcy** (1.5): pięciu oficerów z umiejętnościami, odblokowywanych awansami.
- **Malowania floty** (1.6): sześć malowań z kamuflażami, czysto kosmetyczne.
- **Dziennik kapitana i powtórki** (1.7): statystyki i kinowe powtórki 20 ostatnich bitew.
- **Notatki na planszy** (1.8): znaczniki „woda” i „tu może być okręt” (N lub środkowy przycisk).
- **Porady i tryb spokojny** (1.9): podpowiedzi dla nowych graczy i ustawienia dostępności.
- **Okno „Co nowego”** (2.0): przegląd wszystkich nowości po aktualizacji, potem z menu.
