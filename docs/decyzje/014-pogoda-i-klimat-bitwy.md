# Decyzja 014: pogoda dynamiczna i klimat bitwy

**Zgłoszenie kierownika (Piotr, 11.12):** „Zrób jeszcze pogodę dynamiczną: deszcz, wiatr, sztorm, cisza na morzu. Do tego podczas gry, jak już będzie mało statków, a dużo wraków, czerwony klimat, taki ambientowy, niebo mroczne, pioruny i muzyka smutna albo groźna.”

## Karta

| # | Pomysł | Nakład |
|---|---|---|
| A | Cztery pogody (cisza, wiatr, deszcz, sztorm) jako łańcuch z ziarnem, zmiana co 4 tury | S |
| B | Napięcie bitwy z liczby wraków i najmniejszej floty; przy napięciu pogoda ciąży ku sztormowi | S |
| C | Czerwony, mroczny klimat: niebo, słońce, mgła i winieta ekranu barwią się na czerwono | M |
| D | Pioruny: błysk chmur, słońca i ekranu, grzmot z opóźnieniem jak w naturze | S |
| E | Deszcz jako warstwa ekranu (widoczny także na mapie 2D), pochylony przez wiatr | S |
| F | Muzyka generowana w kodzie: spokojna, smutna (gdy przegrywasz) i groźna (końcówka), przenikanie 4 s | M |
| G | Pętle dźwięku deszczu i wiatru zależne od pogody | S |
| H | Pogoda wpływa na celność (wiatr znosi pociski) | M |
| I | Deszcz jako cząsteczki 3D z rozbryzgami na wodzie | M |

## Głosowanie (każda rola wybiera 6)

- Kierownik: A, B, C, D, F, H
- Programista: A, B, D, E, F, G
- Grafik: A, C, D, E, F, I
- Tester: A, B, C, E, F, G
- Recenzent: A, B, C, D, F, G

**Wynik:** A i F po 5 głosów, B, C i D po 4, E i G po 3, H i I po 1. Wchodzą A do G.
Celność zależna od wiatru (H) zmieniłaby zasady i balans tuż przed 1.0, a deszcz 3D (I) byłby niewidoczny z kamery mapy; warstwa ekranu (E) daje ten sam efekt w każdym widoku.

## Ustalenia

- Logika w `src/core/weather.gd` (klasa `Weather`): stany, wagi przejść, napięcie `tension()`, czerwień `red_amount()`, muzyka `music_for()` i wygląd `look()`. Testy w `tests/run_tests.gd`.
- Napięcie liczy się ze stanu POKAZANEGO (zatopienia, które gracz już zobaczył), więc niebo nie czerwienieje przed animacją salwy.
- Pogoda jest kosmetyczna: nie zmienia zasad ani balansu. W grze sieciowej każdy gracz ma własną pogodę.
- Na planszach grzywacze są słabsze, a opisy pól nie chowają się pod falą: plansza ma być czytelna w każdą pogodę.
- Ustawienia: „Muzyka (nastrój bitwy)” i „Pogoda dynamiczna” (wyłączona daje spokojne morze z 0.9.0).

## Uzupełnienie kierownika (12.12)

„Muzykę zrób bardziej w morskim klimacie, jakiś ambient z delikatnie słyszalnym śpiewem mew, a na okrętach migające lampki na masztach, żeby więcej się działo.”

- Muzyka przerobiona na morski ambient: przybój (szum filtrowany falami co ok. 6 s), dzwon boi, ciche serie krzyków mew w spokojnym i smutnym utworze, syrena mgłowa w groźnym. Pętle wydłużone do 24–32 s, żeby mniej się powtarzały.
- Lampki: błyskające światło na szczycie każdego masztu (czerwone na głównym, białe na pozostałych) i stałe światła burtowe przy mostku (czerwone z lewej, zielone z prawej). Jeden wspólny materiał (`assets/shaders/mast_light.gdshader`), parametry na lampkę. Wrak gaśnie.

## Testy

- Testy logiki: 51, 0 błędów. Playtest OK, fuzz na 5 ziarnach z nowym działaniem „pogoda” (przełącznik, zmiana pogody, piorun), test sieci OK.
- Zrzuty: `tools/capture_weather.gd` (cisza, wiatr, deszcz, sztorm, piorun, czerwony klimat w izometrii i na mapie).
