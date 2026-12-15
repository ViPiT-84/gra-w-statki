# Decyzja 025: widok strzału z lornetki

**Zgłoszenie kierownika (Piotr, 14.12):** „W widoku podczas strzelania można by zrobić widok z pierwszej osoby z działka z celownikiem, i to działko namierza i strzela. Zrób przykładowe widoki i wybiorę.”

## Warianty (makiety z silnika: `tools/gunner_preview.gd`)

| Wariant | Opis |
|---|---|
| **A. Lornetka** | Okrągły wizjer z podziałką milową, przybliżenie, odczyty pola, odległości i namiaru obok. |
| B. Za działem | Wieża z lufami na pierwszym planie, błysk wylotowy i odrzut, prosty krzyżyk. |
| C. Taktyczny HUD | Kompas, drabinka kąta podniesienia, ramka celu, panel danych. |
| D. Mosiężny celownik | Retro: sepia, mosiężny pierścień, tabliczki. |

## Głosy

| Rola | Głos | Uzasadnienie |
|---|---|---|
| Grafik / projektant UI | B | Lufy dają najmocniejsze poczucie strzału. |
| Programista | A | Najmniej nowych modeli; działa tak samo na każdym akwenie i w przeglądarce. |
| Kierownik projektu | **A** | „Najbardziej mi się podoba wersja A”, z uwagami poniżej. |

## Wynik

Wariant **A** z poprawkami kierownika:
- tło wokół wizjera nie jest czarne, tylko rozmyte i lekko przygaszone (bez dodatkowych ozdób, „tam jest ok”),
- namierzanie to animacja: lornetka się podnosi, kamera najeżdża i przybliża pole, narożniki blokują cel, dopiero potem strzał.

Wdrożenie: `ScopeView` (`src/views/attack_3d/scope_view.gd`) i shader `assets/shaders/scope.gdshader`; sekwencję prowadzi `AttackDirector._present_scope`. Lornetka pokazuje tylko własne strzały, ostrzał wroga zostaje przy kamerze dowódcy. Domyślnie włączona; w Opcjach → Kamera i panele → „Widok własnego strzału” można wrócić do kamery dowódcy. Kiedy pokazywać ujęcie (zawsze, przy trafieniu, nigdy), decyduje dalej „Zbliżenie kamery przy strzale”.

Nagranie z bitwy: `tools/capture_scope.gd`.

## Poprawka 4.2.2

Uwaga kierownika: „ten najazd kamery przy celowaniu jest za długi, zrób go krócej bez obrotu (...), tylko najazd najkrótszą drogą”. Kamera lornetki zachowuje kierunek widoku mapy i zbliża się prosto do pola (`AttackDirector._scope_fly`); znika przelot na mostek i osobny zoom. Przy zatopieniu trzęsie się cały ekran (kamera, wizjer i interfejs, `AttackDirector.shake_layers`).

## Poprawka 4.2.3

Uwaga kierownika: „uprość tryb namierzania i przybliżania lunety, ma być lekki najazd i dopiero wtedy zoom, ale nie całego ekranu, tylko tej części nie zblurowanej; kiedy to ostatni strzał zatapiający statek, widok musi się lekko oddalić, żeby było widać, że statek tonie w całości”.
- Obie kamery (wizjer i tło) przelatują tylko `SCOPE_APPROACH` (30%) drogi z mapy; w tym czasie rozmycie zaciska się w okrąg.
- Dalej przybliża się tylko obraz w okręgu. Rozmyte tło rysuje osobna kamera `ScopeView.wide_cam` w podglądzie o ćwierci rozdzielczości, która zostaje w miejscu.
- Blokada celu jest końcówką przybliżenia, bez osobnego kroku.
- Przy zatopieniu obraz w okręgu oddala się na środek okrętu, aż cały mieści się w wizjerze (`AttackDirector.sunk_distance`), równolegle z przechyłem tonącego okrętu.
