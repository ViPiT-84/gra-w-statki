# Decyzja 019: droga do 3.0, nagrody na żywo i motywacja do gry (wydania 2.3–3.0)

**Zgłoszenie kierownika (Piotr, 13.12):** „Wyjście z gry musi być dostępne z menu głównego jako duża ikona taka jak start nowej gry. Status, czyli ranga, ilość monet i medali, ma być widoczny zawsze podczas gry u góry i na żywo aktualizowany: jak trafisz statek, od razu widać, jak monety lecą od trafionego statku do góry i wpadają na pasek, i liczą się przy dźwięku. Dodaj takie ficzery, które poprawią wrażenia z gry i dają dopaminę. Podziel nowe funkcje na kilka wydań, zróbcie research po innych grach i niech cały zespół powymyśla nowe rzeczy, które przyciągną graczy i zatrzymają przy grze na długo. Celem jest wydanie 3.0.”

## Research (cały zespół)

Przejrzeliśmy wzorce z gier mobilnych i komputerowych oraz teksty o „soczystości” gier (m.in. wykład „Juice it or lose it”, analizy pętli nagród w grach usługowych, omówienia nagród dziennych i serii logowań):

1. **Nagroda w chwili czynu.** Najsilniej działa nagroda pokazana od razu, w miejscu akcji, a potem „dowieziona” do licznika (monety lecące do portfela, licznik odliczający z dźwiękiem). Nagroda liczona dopiero na ekranie końca jest słabsza.
2. **Rosnący dźwięk i licznik.** Kolejne monety brzmiące coraz wyżej i podskakujący licznik dają poczucie „uzbierało się”.
3. **Serie i mnożniki.** Kolejne trafienia z rzędu z rosnącym mnożnikiem (gry logiczne, strzelanki) nagradzają dobrą passę i nadają rytm.
4. **Mocny moment kulminacji.** Zwolnione tempo, wstrząs ekranu i błysk przy ostatnim trafieniu.
5. **Powód, żeby wrócić jutro.** Nagroda dzienna z serią dni, skrzynia z losową zawartością otwierana z animacją.
6. **Cele na tydzień i liga.** Wyzwania tygodnia i stopnie ligowe dają średnioterminowy cel ponad karierą.
7. **Wydarzenia specjalne.** Okazjonalna bitwa z „bossem” łamie rutynę.
8. **Kolekcja i wizytówka.** Galeria zdobyczy, karta kapitana, rekordy do pokazania.

Zasady, które przyjmujemy: nagrody uczciwe (bez płatności, bez kar za nieobecność), łagodne efekty dla osób wrażliwych na ruch, bilans ekonomii sprawdzany symulacją przy każdej zmianie.

## Burza mózgów

| # | Pomysł | Autor |
|---|---|---|
| A | Duże WYJŚCIE obok NOWEJ BITWY | Kierownik |
| B | Pasek statusu w bitwie: stopień, monety, medale | Kierownik |
| C | Łup z bitwy: monety za każde trafione pole i zatopienie, lecące z okrętu do paska z „dzyń” | Kierownik, grafik |
| D | Seria trafień z mnożnikiem łupu i napisem „SERIA ×3” | Programista |
| E | Wstrząs ekranu i zwolnione tempo przy ostatnim okręcie | Grafik |
| F | Nagroda dzienna z serią dni i skrzynia z animacją | Recenzent |
| G | Wyzwania tygodnia | Tester |
| H | Liga przeciw komputerowi (brąz, srebro, złoto) | Programista |
| I | Bitwa z okrętem flagowym (wydarzenie) | Grafik |
| J | Karta kapitana i galeria zdobyczy | Recenzent |
| K | Sklep z ofertami czasowymi | Tester |

## Głosowanie

Każdy wybierał po 6 pomysłów.

| Pomysł | Kierownik | Programista | Grafik | Tester | Recenzent | Razem |
|---|---|---|---|---|---|---|
| A | ✓ | ✓ | ✓ | ✓ | ✓ | 5 |
| B | ✓ | ✓ | ✓ | ✓ | ✓ | 5 |
| C | ✓ | ✓ | ✓ | ✓ | ✓ | 5 |
| D | ✓ | ✓ | ✓ | ✓ |  | 4 |
| E |  | ✓ | ✓ | ✓ | ✓ | 4 |
| F | ✓ |  | ✓ | ✓ | ✓ | 4 |
| G | ✓ | ✓ |  | ✓ | ✓ | 4 |
| H |  | ✓ |  |  | ✓ | 2 |
| I | ✓ |  | ✓ |  |  | 2 |
| J |  |  |  |  | ✓ | 1 |
| K |  |  |  |  |  | 0 |

**Wynik:** A–G do planu. H, I i J mają po 1–2 głosy; kierownik dołącza I (wydarzenie) i J (wizytówka) jako finał 3.0, bo domykają pętlę „graj, zbieraj, pokaż”. K odrzucony: oferty czasowe kojarzą się z presją zakupów, a gra nie ma płatności.

## Plan wydań

| Wydanie | Nazwa | Zakres |
|---|---|---|
| 2.3 | Łup na żywo | A, B, C |
| 2.4 | Seria i kulminacja | D, E |
| 2.5 | Port co dzień | F |
| 2.6 | Wyzwania tygodnia | G |
| 2.7 | Okręt flagowy | I |
| 3.0 | Karta kapitana | J, szlif, bilans końcowy |

## 2.3 „Łup na żywo”: ustalenia

- **Wyjście z gry** to duży przycisk obok „Nowej bitwy”, z ikoną zasilania, ciemny, żeby nie konkurował z główną akcją. W trakcie bitwy wymaga drugiego kliknięcia („NA PEWNO?”), poza bitwą zamyka od razu. Pozycja w OPCJACH zostaje.
- **Pasek statusu** w pasku górnym: naszywka stopnia, monety i medale, widoczne w menu i w bitwie.
- **Łup z bitwy** (`BattleLoot`, logika w `src/core/`): trafione pole daje 1 monetę, zatopienie dodatkowo 3. Pełna flota to 50 monet. Strzał zatrzymany przez pancerz i pudło nie płacą. Łup liczy się od razu przy rozstrzygnięciu (`ShotEvent.loot`, `GameSession.loot`), a widok pokazuje go dopiero, gdy strzał jest pokazany.
- **Animacja:** 3–10 monet wyskakuje z trafionego pola, rozsypuje się i leci do licznika u góry. Każda moneta dolicza swoją część z „dzyń” coraz wyżej, licznik i ikona podskakują.
- **Ekonomia bez inflacji:** podstawa nagrody niższa o 20 monet (20/40/70), bo tyle średnio dokłada łup z pól. Wygrana płaci tyle co w 2.2. Porażka płaci 25% podstawy plus cały łup: co zdobyłeś, to Twoje. Ekran końca pokazuje osobno „Łup z bitwy” i „Nagrodę za bitwę”.
- Issues: #45 (wyjście), #46 (pasek statusu i łup).

**Balans po zmianie** (`tools/balance_sim.gd`, 60 partii): BALANS OK. Odsetki wygranych bez zmian (łup nie wpływa na walkę). Ekonomia: pierwsze ulepszenie po 2 partiach, komplet po 33 (granice 25–100), średnio 108 monet za partię.

## 2.4 „Seria i kulminacja”: ustalenia

- **Seria trafień** (`BattleLoot.streak_bonus`, `GameSession.streak`): trafienie i zatopienie wydłużają serię, pudło i pancerz ją przerywają. Od 3. trafienia z rzędu +1 moneta za pole, od 6. +2. Pasek u góry pokazuje „SERIA ×N” z premią, a po przerwaniu „SERIA N · KONIEC”. Próg premii brzmi wyżej.
- **Wstrząs kamery** przy każdym zatopieniu i **zwolnione tempo** (0,3 przez 0,9 s) przy ostatnim okręcie bitwy. Tryb spokojny wyłącza oba.
- **Przekreślone nazwy** zatopionych okrętów na listach flot, kreska rysuje się od lewej (prośba kierownika z 13.12).
- **Osiągnięcia** „Na fali” (6 z rzędu) i „Burza ogniowa” (10 z rzędu). Rekord serii w profilu to maksimum, nie suma.
- **Balans:** BALANS OK, komplet ulepszeń po 33 partiach, średnio 110 monet za partię (2.3: 108).
- Issues: #48 (seria i kulminacja), #49 (przekreślone nazwy).
