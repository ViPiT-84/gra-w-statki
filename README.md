# Statki

**Bitwa morska w 3D na klasycznych polskich zasadach.** Rozstaw flotę, poluj na okręty wroga i oglądaj każdy strzał z mostka. Grasz z komputerem albo z drugą osobą przez sieć. Gra powstała w Godot 4.

[**Pobierz najnowszą wersję**](https://github.com/ViPiT-84/gra-w-statki/releases/latest) · Windows · Linux · macOS

[**Zagraj w przeglądarce**](https://vipit-84.github.io/gra-w-statki/) · bez instalacji, gra z komputerem (od wersji 4.1)

![Okręt w ogniu, widok z kamery dowódcy](docs/zrzuty/bitwa_zblizenie.jpg)

## Co jest w grze

- **Dwa widoki planszy:** izometria z okrętami na falującym morzu albo czytelna mapa 2D. Przełączasz je klawiszami 1 i 2.
- **Okręty z detalami:** relingi, reflektory, mokry pas kadłuba nad wodą, sól z bryzgów i inna rdza na każdym okręcie.
- **Efekty:** wybuchy z błyskiem i falą uderzeniową na wodzie, plusk z koroną kropel i pierścieniem piany, smuga za pociskiem.
- **Kamera dowódcy:** każdy strzał to krótka scena. Kamera namierza cel, pocisk leci, potem widzisz plusk, wybuch, pożar albo zatopienie.
- **Ocean 2.0:** okręty i ogień odbijają się w wodzie, grzbiety fal prześwitują pod słońce, a w ciszy morze jest gładkie jak lustro.
- **Światło i niebo:** chmury prześwietlone słońcem, mgła wolumetryczna w deszczu i płonące okręty, które oświetlają pokład i wodę.
- **Grafika 4.0 i jakość Ultra:** cztery poziomy jakości (niska, średnia, wysoka, Ultra z globalnym oświetleniem SSIL i gęstszą mgłą). Przy pierwszym uruchomieniu gra sama dobiera jakość do karty graficznej.
- **Wersja przeglądarkowa:** ta sama gra w Chrome, Firefoksie i Safari, bez instalacji. Grafika w jakości niskiej lub średniej (WebGL 2), bez gry sieciowej; postęp zapisuje się w przeglądarce.
- **Pogoda i klimat bitwy:** cisza, wiatr, deszcz i sztorm z piorunami. Pod koniec bitwy niebo robi się czerwone, a muzyka groźna.
- **Trzy akweny:** Bałtyk 10×10, Morze Północne 12×12 z 13 okrętami i Atlantyk 14×14 z 16 okrętami. Większe akweny odblokowujesz awansami.
- **Własna bitwa:** salwa (tyle strzałów, ile masz okrętów), rafy i ukryte miny, do wyboru na każdym akwenie. Do tego wyzwania tygodnia.
- **Okręt flagowy:** wydarzenie z pancernym, pięciopolowym bossem, paskiem życia i wielkim łupem.
- **Rejs:** tryb z ulepszeniami. Masz pancerz, salwę, torpedę, nalot i sonar. Kupujesz je w Stoczni za monety z bitew.
- **Łup na żywo:** każde trafienie sypie monetami. Lecą z trafionego okrętu do paska u góry i liczą się z dźwiękiem. Pasek pokazuje stale Twój stopień, monety i medale. Seria trafień z rzędu dokłada monety za każde pole, a ostatni okręt wroga idzie na dno w zwolnionym tempie.
- **Port co dzień:** nagroda za codzienne odwiedziny, skrzynia siódmego dnia i zagadka floty dnia, ta sama dla wszystkich graczy.
- **Kariera:** 15 stopni, od marynarza do admirała floty, oraz trzy misje dnia.
- **Kampania:** 10 kontraktów z warunkami i gwiazdkami.
- **Dowódcy i malowania:** pięciu oficerów z umiejętnościami i sześć malowań floty, w tym kamuflaże z 1918 roku.
- **Dziennik i karta kapitana:** statystyki i kinowe powtórki 20 ostatnich bitew, a na karcie rekordy, galeria 25 osiągnięć i trzy najbliższe cele.
- **Notatki na planszy:** znaczniki „woda” i „tu może być okręt”, jak w saperze.
- **Gra sieciowa:** po partii gra sprawdza, czy przeciwnik odpowiadał uczciwie.
- **Dla każdego:** porady dla nowych graczy, tryb spokojny z łagodniejszymi błyskami i ruchem, trzy poziomy trudności komputera.

| | |
|---|---|
| ![Menu w zakładkach: BITWA](docs/zrzuty/menu.jpg) | ![Bitwa w izometrii](docs/zrzuty/bitwa_izometria.jpg) |
| ![Mapa 2D](docs/zrzuty/bitwa_mapa.jpg) | ![Zatopienie](docs/zrzuty/zatopienie.jpg) |
| ![Kampania](docs/zrzuty/kampania.jpg) | ![Stocznia: dowódcy](docs/zrzuty/dowodcy.jpg) |
| ![Stocznia: malowania](docs/zrzuty/malowania.jpg) | ![Dziennik kapitana](docs/zrzuty/dziennik.jpg) |

![Monety łupu lecą z zatopionego okrętu do paska u góry](docs/zrzuty/lup.jpg)

| | |
|---|---|
| ![Port: nagroda dnia i skrzynia](docs/zrzuty/port.jpg) | ![Zagadka floty dnia](docs/zrzuty/zagadka.jpg) |
| ![Atlantyk 14×14](docs/zrzuty/atlantyk.jpg) | ![Atlantyk na mapie 2D](docs/zrzuty/atlantyk_mapa.jpg) |
| ![Własna bitwa: salwa, rafy i miny](docs/zrzuty/wlasna_bitwa.jpg) | ![Wyzwania tygodnia](docs/zrzuty/wyzwania.jpg) |
| ![Okręt flagowy i pasek życia](docs/zrzuty/flagowiec.jpg) | ![Zatopienie okrętu flagowego](docs/zrzuty/flagowiec_zatopiony.jpg) |
| ![Karta kapitana: rekordy, cele i galeria osiągnięć](docs/zrzuty/karta_kapitana.jpg) | ![Co nowego w 3.0](docs/zrzuty/co_nowego_3_0.jpg) |
| ![Menu: wyprawy, kampania i okręt flagowy](docs/zrzuty/menu_wyprawy.jpg) | ![Menu w bitwie: wróć, zakończ bitwę, wyjście](docs/zrzuty/menu_w_bitwie.jpg) |

| | |
|---|---|
| ![Ocean 2.0 i niebo o zachodzie słońca](docs/zrzuty/niebo_zachod.jpg) | ![Pożar oświetla pokład](docs/zrzuty/pozar_swiatlo.jpg) |
| ![Wybuch z falą uderzeniową](docs/zrzuty/efekty_wybuch.jpg) | ![Plusk z koroną i pierścieniem piany](docs/zrzuty/efekty_plusk.jpg) |

![Relingi, reflektory i mokry kadłub](docs/zrzuty/okrety_relingi.jpg)

**Grafika 4.0, przed i po** (po lewej 3.1, po prawej 4.0 w jakości Ultra):

![Zachód słońca: 3.1 i 4.0](docs/zrzuty/grafika_4_0_przed_po.jpg)

![Zbliżenie: 3.1 i 4.0](docs/zrzuty/grafika_4_0_zblizenie.jpg)

![Bitwa o zachodzie słońca](docs/zrzuty/zachod.jpg)

## Zasady

Klasyczna plansza (Bałtyk) ma 10×10 pól. Flota to 1 czteromasztowiec, 2 trójmasztowce, 3 dwumasztowce i 4 jednomasztowce. Okręty nie mogą się stykać, nawet rogami. Po trafieniu strzelasz dalej, a po pudle ruch ma przeciwnik. W Rejsie okręty mogą mieć pancerz: pole z płytą trzeba trafić kilka razy, a strzał zatrzymany przez pancerz oddaje ruch przeciwnikowi.

## Sterowanie

| Klawisz | Działanie |
|---|---|
| Mysz | Celowanie i strzał; prawy przycisk obraca okręt przy rozstawianiu i otwiera menu pola w bitwie |
| Strzałki lub WASD, Enter | Celowanie z klawiatury |
| R | Obrót okrętu |
| N lub środkowy przycisk | Notatka na polu wroga |
| Q, E, F, G, V | Działo, salwa, torpeda, nalot, sonar (w Rejsie) |
| 1 / 2 | Mapa 2D / izometria |
| Spacja / Esc | Pomija animację / całą turę wroga |
| Tab | Chowa i przywraca panele boczne |
| Q / E w menu | Poprzednia / następna zakładka |

## Gra sieciowa

1. Pierwszy gracz wybiera w menu **Utwórz grę**. Gra pokaże jego adres IP.
2. Drugi gracz wpisuje ten adres i klika **Dołącz**.
3. Przez internet gospodarz musi przekierować port UDP 24680 na routerze.

Gra sieciowa działa tylko w wersji na komputer: przeglądarka nie obsługuje połączeń UDP (decyzja 024).

## Dla twórców

Projekt jest napisany w Godot 4.7 (GDScript, renderer Forward+). Otwórz `project.godot` w edytorze i uruchom grę klawiszem F5.

```
godot --headless --script res://tests/run_tests.gd    # testy logiki
godot --headless --script res://tools/playtest.gd     # cała partia bez okna
godot --headless --script res://tools/perf_probe.gd   # pomiar przycięć
godot --headless --script res://tools/menu_fit.gd -- --web   # menu wersji przeglądarkowej
```

| Katalog | Zawartość |
|---|---|
| `src/core/` | Logika gry bez grafiki: plansza, sesja, komputer, kariera, kampania, zapis bitew |
| `src/views/` | Morze, plansze 3D, okręty, kamery i efekty strzałów |
| `src/ui/` | Interfejs i motyw |
| `src/net/` | Gra sieciowa |
| `assets/` | Shadery i fonty |
| `docs/` | [Decyzje zespołu](docs/decyzje/), [notatki wydań](docs/wydania/), [role](docs/zespol.md) |

Każdy pull request przechodzi testy, playtest, fuzz i test gry sieciowej w GitHub Actions. Wydanie powstaje z tagu `v*` albo z ręcznie uruchomionego workflow „Testy i wydanie”. Notatki wydania muszą leżeć w `docs/wydania/<tag>.md`.

## Licencje

Kod: MIT. Silnik Godot: MIT. Fonty Barlow, Barlow Condensed i IBM Plex Mono: SIL OFL 1.1.
