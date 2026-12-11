# Decyzja 010: rozwój floty, bronie specjalne i osiągnięcia (M5, wydanie 0.8.0)

**Zgłoszenie kierownika (Piotr, 11.12):** klasyczna gra w statki działa dobrze. Teraz rozwój: ulepszanie okrętów (więcej życia), nowe bronie rażące więcej pól (mocniejsze po ulepszeniu), system monet i innych walut, osiągnięcia, tak żeby każda partia coś dawała. Wzorce z gier, zwłaszcza mobilnych.

## Co mówią wzorce

- **Ekonomia gier mobilnych:** waluta miękka z gry, źródła (faucets) i ujścia (sinks), krzywa cen w kształcie litery S: szybki start, potem spokojny rytm. [Unity: game economy](https://unity.com/resources/game-economy-design-guide)
- **Postęp między partiami (roguelite):** nic nie jest zmarnowane, ale zbyt mocny postęp trywializuje grę. Slay the Spire daje głównie warianty, a nie siłę; Hades płaci także za porażkę. [GameBrief](https://www.gamebrief.net/glossary/meta-progression), [Meta as variety, not power](https://saschb2b.github.io/game-mechanics/concepts/meta-as-variety-not-power)
- **Osiągnięcia:** stopniowane (tiery) i przyrostowe z widocznym paskiem postępu, kilka ukrytych, pierwsze osiągalne w godzinę. [Google Play Games](https://developer.android.com/games/pgs/achievements?hl=en)
- **Codzienna pętla:** „pierwsza wygrana dnia”, misje dzienne i tygodniowe. [Riot: Wild Rift](https://support.riotgames.com/en-us/wild-rift/store/missions-tab-weekly-chests)
- **Gry w statki:** Hasbro Battleship daje dowódców z umiejętnościami i zaznacza, że zakupy nie wpływają na balans ([App Store](https://apps.apple.com/gb/app/battleship/id1336026283)). W grach z ulepszeniami okrętów gracze skarżą się na pay-to-win ([przykład recenzji](https://apps.apple.com/us/app/id1609068907?l=en-us)).

## Pomysły

| # | Pomysł | Nakład |
|---|---|---|
| 1 | Monety za każdą partię (porażka płaci ok. 40%) | S |
| 2 | Medale: rzadka waluta z osiągnięć, odblokowują nowe bronie | S |
| 3 | Ranga i XP | M |
| 4 | Pancerz okrętów (dodatkowe punkty życia na polach) | M |
| 5 | Ulepszenia siły broni | M |
| 6 | Salwa krzyżowa (5 pól w plusie) | M |
| 7 | Torpeda (linia pól, zatrzymuje się na trafieniu) | M |
| 8 | Nalot (kilka pól losowo w obszarze 3×3) | M |
| 9 | Rozpoznanie 3×3 (liczba pól okrętów, bez obrażeń) | M |
| 10 | Ładunki broni specjalnej na bitwę | S |
| 11 | Pierwsza wygrana dnia, misje dzienne, skrzynia tygodniowa | M |
| 12 | Osiągnięcia stopniowane, część ukryta | M |
| 13 | Kontrakty przed bitwą (warunki za premię) | M |
| 14 | Pancerz przeciwnika rośnie z poziomem trudności | S |
| 15 | Sieć zostaje klasyczna i uczciwa, ale daje monety | S |
| 16 | Ekran Stoczni (ulepszenia, waluty, koszty) | L |
| 17 | Dowódcy z umiejętnościami | L |
| 18 | Skórki okrętów za medale | M |
| 19 | Seria dni z łagodną karą | S |

## Głosowanie (każda rola wybiera 7)

- Kierownik: 1, 2, 4, 6, 7, 10, 16
- Programista: 1, 4, 6, 7, 8, 10, 16
- Grafik: 1, 3, 4, 6, 7, 10, 16
- Tester: 1, 4, 6, 10, 14, 15, 16
- Recenzent: 1, 4, 6, 10, 12, 15, 16

**Wynik:** 1, 4, 6, 10 i 16 po 5 głosów, 7 trzy głosy, 15 dwa (Programista: to reguła, nie osobna funkcja), pozostałe po jednym.

## Co wchodzi do 0.8.0

Pakiet z głosowania (1, 4, 6, 7, 10, 15, 16) plus dwie zmiany kierownika: **osiągnięcia z medalami (2, 12)** w małym zakresie, bo to wprost życzenie zgłoszenia, a medale są potrzebne do odblokowania torpedy. Rangę (3), nalot (8), rozpoznanie (9), misje (11), kontrakty (13), dowódców i skórki odkładamy.

### Zasady, które trzymają rdzeń gry (uwagi Recenzenta i Testera)

1. **Sieć jest zawsze klasyczna.** Bez pancerza i broni specjalnych, protokół i skrót SHA-256 floty się nie zmieniają. Sieć tylko nalicza monety.
2. **Ulepszenia działają tylko w trybie „Rejs”** (gra z komputerem z ulepszeniami). „Szybka gra” z komputerem jest klasyczna.
3. **Pancerz jest ograniczony:** to „płyty” na wybranych losowo polach okrętu (pole z płytą ma 2 punkty życia). Okręt o długości 1 nie dostaje płyt. Maksymalnie 2 płyty na okręt, razem 9 na flotę (przy 20 polach okrętów).
4. **Wróg skaluje się:** pancerz przeciwnika zależy od poziomu trudności (łatwy 0 płyt, normalny 3, trudny 9 w Rejsie), więc pełne ulepszenia dają równość z trudnym, a nie przewagę.
5. **Broń specjalna kończy turę nawet po trafieniu** (zwykły strzał po trafieniu daje kolejny). Każde pole salwy to jawny wynik, a ładunki są na bitwę i nie przechodzą dalej. Salwa zadaje 1 obrażenie na pole.
6. **Trafienie w pancerz** jest pokazane jako „pancerz wytrzymał” (osobny stan `DAMAGED`), a zatopienie nadal się ogłasza. Strzelający nie dowiaduje się, ile punktów życia zostało.
7. **Brak walut za prawdziwe pieniądze, brak zegarów i energii.** Porażka płaci 50% sumy podstawowej (ok. 40% nagrody za wygraną).

### Waluty i nagrody

- **Monety** (każda partia) kupują pancerz, odblokowanie salwy i torpedy oraz ładunki.
- **Medale** (tylko osiągnięcia) odblokowują torpedę (3 medale).
- Nagroda za partię: `podstawa(poziom) + 3 za każdy zatopiony okręt wroga` plus, przy wygranej, `(100 − strzały) / 2` za oszczędność strzałów. Podstawa: łatwy 40, normalny 60, trudny 90. Porażka: `0,5 × (podstawa + 3 × zatopione)`. Po 10 partiach w ciągu dnia nagroda spada do 25% (ochrona przed farmieniem).
- Ceny (monety): płyty okrętów długości 2: 150; długości 3: 250 i 500; długości 4: 400 i 800. Salwa: 300 (ładunki: 1, po ulepszeniach 2 za 400 i 3 za 800). Torpeda: 400 monet i 3 medale (ładunki: 1, drugi za 500).
- Liczby wyjściowe do strojenia: pierwsze ulepszenie po 2–4 partiach, pełny zestaw po 40–80 partiach.

### Osiągnięcia (14, każde = statystyka ≥ próg)

Stopniowane: wygrane 1 / 10 / 50, zatopienia 10 / 100. Pojedyncze: 5 partii, wygrana na trudnym, wygrana z celnością ≥ 50%, wygrana w ≤ 50 strzałach, pierwsze ulepszenie. Ukryte: trafienie salwą 3 pól naraz, zatopienie torpedą, wygrana mimo straty 8 okrętów. Nagrody: monety i medale (razem 9 medali w całej grze).

## Podział etapu

- **0.8.0a (ta wersja):** logika w `src/core/` z testami (pancerz, `DAMAGED`, bronie, profil, zapis, nagrody, osiągnięcia), tryb „Rejs”, ekran nagród po partii, Stocznia, pasek broni w bitwie.
- **Kolejka:** XP i rangi, misje dzienne, kontrakty, nalot i rozpoznanie, bronie przeciwnika, dowódcy, skórki, symulacja balansu w CI (1000 partii na poziom).

## Ryzyka (z głosów ról)

1. Zmiana znaczenia strzału (`DAMAGED`, salwy) dotyka AI, widoków, reżysera ataku i shadera. Dlatego testy regresji i małe kroki.
2. Balans bez symulacji: liczby są wyjściowe, a stroi je kolejny etap. Kryterium: z pełnymi ulepszeniami wygrana na trudnym poniżej 75%.
3. Uszkodzony zapis: wersjonowanie, kopia zapasowa, odczyt z walidacją zakresów (zapis solo, więc bez podpisu).
4. W środowisku autora nie ma Godota, więc zielone testy i zrzuty potwierdza dopiero CI i ręczny test na komputerze.
