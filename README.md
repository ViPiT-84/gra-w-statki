# Gra w statki

Gra w statki w silniku **Godot 4.7** (licencja MIT): plansza w 2D i w rzucie izometrycznym (2.5D), a każdy strzał pokazany jako krótka sekwencja w 3D. Inna animacja dla pudła, trafienia i zatopienia.

Platforma docelowa: komputer (Windows, Linux, macOS), renderer Forward+.

![Diorama](docs/zrzuty/09_po_turze_wroga.png)

## Co już działa (przyrost M1)

- Stół operacyjny 3D z dwiema planszami. **Mapa 2D** (klawisz 1) i **Diorama** izometryczna (klawisz 2), płynne przejście kamery.
- Rozstawianie floty myszą lub klawiaturą (R obraca), z podglądem i walidacją, albo losowo.
- **Kamera dowódcy**: każdy strzał to krótka sekwencja 3D. Pudło to plusk i pierścień na wodzie, trafienie to wybuch i ogień, zatopienie to przechył i pójście na dno.
- Sekwencje można pominąć (Spacja), pominąć całą turę wroga (Esc), przyspieszyć (Tempo) albo wyłączyć.
- Stany pól rozróżnione kształtem i kolorem (paleta bezpieczna dla daltonistów), skala interfejsu Ctrl +/−.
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

## Uruchomienie

1. Pobierz [Godot 4.7](https://godotengine.org/download) (wersja standardowa, nie .NET).
2. W menedżerze projektów wybierz **Importuj** i wskaż plik `project.godot`.
3. Uruchom klawiszem **F5**.

## Testy

```
godot --headless --script res://tests/run_tests.gd
```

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
