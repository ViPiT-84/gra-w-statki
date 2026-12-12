# Decyzja 018: menu w zakładkach i pancerz kończący turę (wydanie 2.2)

**Zgłoszenie kierownika (Piotr, 12.12):** „Przeplanuj menu całkowicie, bo już jest za dużo rzeczy. Porób kategorie w zakładkach, zrób to intuicyjnie, wzoruj się na najlepszych. Oprócz menu przebuduj lekko mechanikę: jak ktoś trafi w pancerz, niech traci turę, bo inaczej to nie ma sensu, bo może drugi raz strzelać.”

## Research (projektant UI)

Wnioski z analiz menu gier (m.in. studium menu Rainbow Six Siege na UX Collective, wytyczne Unity o UI gier, tekst GamesRadar o projektowaniu menu głównych):
- jedna wyraźna akcja główna („Graj”), zawsze w tym samym miejscu;
- kilka kategorii najwyżej pierwszego poziomu, każda z jednym celem; mniej rzeczy naraz to mniejsze obciążenie uwagi;
- stan gracza (poziom, waluta) stale w nagłówku, a nie jako pozycja na liście;
- szybkie przełączanie kategorii klawiszami (Q/E jak zakładki na padzie).

## Karta: układ menu

| # | Pomysł |
|---|---|
| A | Zakładki GRAJ · KARIERA · SIEĆ · OPCJE, nagłówek ze stopniem i portfelem, przypięty przycisk „Nowa bitwa” |
| B | Pełnoekranowy „hub” z kafelkami trybów (jak w grach usługowych) |
| C | Zostawić listę, ale zwinąć sekcje (akordeon) |

## Głosowanie

- Kierownik: A
- Programista: A
- Grafik: B
- Tester: A
- Recenzent: A

**Wynik:** A (4 głosy). Hub z kafelkami (B) zasłoniłby morze i plansze, które są tłem menu, a akordeon (C) zostawia ten sam tłok po rozwinięciu.

## Pancerz

Wszyscy za: strzał zatrzymany przez pancerz kończy turę strzelca, jak pudło. Jedna reguła w logice (`GameSession.keeps_turn`) dla gracza i komputera; trafienie i zatopienie nadal dają kolejny strzał. Porada „Pancerz” i komunikat w bitwie mówią o utracie tury.

**Balans po zmianie** (`tools/balance_sim.gd`, 60 partii): BALANS OK. Trudny z pełnymi ulepszeniami przeciw trudnemu: 73% (limit 75%). Rejs bez ulepszeń przeciw trudnemu spadł z 30% do 8%, bo trudny przeciwnik ma 9 płyt pancerza, a każda teraz kosztuje turę; to zachęta do Stoczni, zgodna z rolą Rejsu.

## Ustalenia

- Zakładki: **GRAJ** (przeciwnik, tryb, Stocznia, kampania), **KARIERA** (misje dnia, dziennik kapitana, nowości), **SIEĆ** (utwórz, dołącz), **OPCJE** (dawne ustawienia, zakończenie bitwy, wyjście).
- Nagłówek: flagi, tytuł, stopień z paskiem XP, monety i medale.
- Na dole zawsze „Nowa bitwa” (a w bitwie także „Wróć do bitwy”). Esc wraca do zakładki GRAJ, a z niej do bitwy.
- Issues: #42 (menu), #43 (pancerz).
