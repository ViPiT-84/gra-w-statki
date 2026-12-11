# Decyzja 011: domknięcie 0.8.0 (przegląd, balans, pierwsza wygrana dnia)

**Zgłoszenie kierownika (Piotr, 11.12):** przegląd PR #15 pokazał cztery rzeczy do poprawy. „Popraw i ewentualnie dodaj nowe rzeczy, skonsultuj to z zespołem.”

## Poprawki z przeglądu (bez głosowania, to błędy)

1. Brakujące pliki `.gd.uid` dla 13 nowych skryptów: dodane.
2. Ślad „pancerz wytrzymał” był cienką żółtą kreską, łatwą do przeoczenia i w kolorze trafienia. Teraz to rama płyty z pęknięciem w osobnym kolorze `Palette.ARMOR` (#cc79a7, Okabe-Ito). Ten sam kolor ma wpis „PANCERZ” w dzienniku i komunikat.
3. Raport po bitwie liczył salwę jako 1 strzał i 1 trafienie, więc salwa na 5 pól z jednym trafieniem dawała celność 100%. Logika liczy teraz także pola (`cells_fired`, `cells_hit`), a celność (ekran i osiągnięcie „Snajper”) liczy się po polach. Strzały do nagrody za oszczędność i osiągnięcia „Błyskawiczna wojna” nadal liczą się jako akcje (salwa = 1), bo tak opisuje decyzja 010.
4. Wersja 0.8.0 i notatki wydania.

## Pomysły na dodatki (z kolejki decyzji 010)

| # | Pomysł | Nakład |
|---|---|---|
| A | Symulacja balansu w CI (ryzyko 2 z decyzji 010) | M |
| B | Pierwsza wygrana dnia (premia raz dziennie) | S |
| C | XP i rangi | M |
| D | Misje dzienne | M |
| E | Nalot lub rozpoznanie 3×3 | M |
| F | Bronie przeciwnika | M |

## Głosowanie (każda rola wybiera 2)

- Kierownik: A, B
- Programista: A, F
- Grafik: B, C
- Tester: A, B
- Recenzent: A, F

**Wynik:** A 4 głosy, B 3, F 2, C 1. Wchodzą A i B. F wchodzi w zakresie wymuszonym przez wynik symulacji (niżej). C, D i E zostają w kolejce.

## Co pokazała symulacja

`tools/balance_sim.gd`: gracza zastępuje bot, który celuje jak komputer i używa salwy lub torpedy, gdy nikogo nie dobija. Bot „trudny” udaje mocnego gracza.

Przed zmianą (mocny gracz przeciw trudnemu komputerowi): klasycznie 52%, pełne ulepszenia **80%**, czyli powyżej kryterium 75% z decyzji 010. Rozbicie: sam pancerz 53%, same bronie (3 salwy, 2 torpedy) 80%. Przewagę daje broń, a nie pancerz, bo pancerz wroga już się skaluje.

Obcięcie ładunków nie wystarczało (1 salwa i 1 torpeda nadal dawały 71%) i odbierałoby sens ulepszeniom. Recenzent i Programista zaproponowali, żeby wróg też miał broń: **w Rejsie komputer dostaje salwy krzyżowe**: normalny 1, trudny 3, łatwy 0. Strzela salwą, gdy nikogo nie dobija i salwa obejmie co najmniej 4 nowe pola. Zasady jak u gracza: jawny wynik każdego pola, salwa kończy turę.

Po zmianie (60 partii na wariant, ziarna 1000+):

| Gracz / wróg | Klasycznie | Rejs bez ulepszeń | Rejs, pełne ulepszenia |
|---|---|---|---|
| normalny / łatwy | 87% | 87% | 100% |
| normalny / normalny | 53% | 48% | 78% |
| normalny / trudny | 2% | 0% | 0% |
| trudny / trudny | 48% | 30% | 65% |

Na większych próbach z innymi ziarnami mocny gracz z pełnymi ulepszeniami wygrywa z trudnym w 63% (150 partii) i 59% (100 partii). Ekonomia (wróg normalny, 5 partii dziennie, bot kupuje najtańsze ulepszenie): pierwsze ulepszenie po 2 partiach, komplet po 34, średnio ok. 100 monet za partię. Mieści się w widełkach z decyzji 010.

CI uruchamia symulację przy każdej zmianie i kończy się błędem, gdy mocny gracz z pełnymi ulepszeniami wygrywa z trudnym 75% partii lub więcej, gdy pierwsze ulepszenie przychodzi później niż po 4 partiach albo gdy komplet wypada poza 25–100 partii.

## Pierwsza wygrana dnia

+75 monet za pierwszą wygraną danego dnia, w każdym trybie (także w sieci). Premia nie podlega obniżce po 10 partiach. Dzień premii zapisuje się w profilu (`last_win_day`). Wzorzec: „first win of the day” z gier mobilnych i MOBA (decyzja 010). To nagroda za powrót, a nie kara za nieobecność: nie ma serii do stracenia.

## Ryzyka

- Bot to nie człowiek. Liczby to punkt odniesienia, a kryterium ma zapas (ok. 61% przy limicie 75%).
- Salwa wroga w widokach używa tej samej ścieżki co salwa gracza (`volley_id`), więc nie potrzebuje nowego kodu widoków. Sprawdzone testem logiki i zrzutami.
