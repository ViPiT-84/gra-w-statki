# Decyzja 023: droga „Grafika 4.0” (wydania 3.2–4.0)

**Zgłoszenie kierownika (Piotr, 13.12):** „Ok, dalej. Skoro ulepszacie grafikę, to zróbcie wersję 4.0.”

Kierownik przyjął rekomendację z decyzji 021: zostajemy w Godocie i podnosimy grafikę w kilku wydaniach, każde sprawdzone zrzutami przed i po.

## Narzędzie

- `tools/capture_gfx.gd` robi sześć stałych ujęć (bitwa, zbliżenie, horyzont, zachód, sztorm, mapa) z partii o stałym ziarnie (`Game.fixed_seed`).
- Zrzuty robimy w rendererze Forward+ (Vulkan). W kontenerze bez karty graficznej działa lavapipe: `apt-get install mesa-vulkan-drivers`, potem `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --resolution 1600x900 --script res://tools/capture_gfx.gd -- /tmp/gfx`. Bez Vulkana Godot przełącza się na OpenGL i część efektów (odbicia, mgła wolumetryczna) nie jest widoczna.

## Plan

| Wydanie | Zakres |
|---|---|
| 3.2 Ocean 2.0 | Więcej fal, prześwit grzbietów, Fresnel, odbicia okrętów (SSR), iskry słońca |
| 3.3 Światło i niebo | Mgła wolumetryczna, lepsze cienie i światło otoczenia, HDR |
| 3.4 Efekty | Dym, ogień, rozbryzgi, błysk wystrzału oświetlający wodę |
| 3.5 Okręty | Bogatsze modele i materiały (blachy, rdza, zużycie) |
| 4.0 Grafika 4.0 | Presety jakości z jakością „Ultra”, szlif, porównania przed i po, README |

## 3.2 „Ocean 2.0”: ustalenia

- **Fale:** sześć fal Gerstnera zamiast czterech, te same w `sea.gdshaderinc` (piana, ropa) i w `ocean.gdshader`.
- **Prześwit:** cienkie grzbiety patrzone pod słońce świecą turkusem. Nowy parametr globalny `sea_sun_dir` ustawia pora dnia.
- **Fresnel i plamy koloru:** pod niskim kątem woda jest ciemniejsza w sobie, a duże plamy koloru i trzecia skala zmarszczek łamią powtarzalność daleko od kamery.
- **Odbicia (SSR):** okręty, ogień i niebo odbijają się w wodzie na jakości wysokiej. SSR w Godocie nie działa razem z MSAA, więc jakość wysoka wygładza krawędzie przez SMAA. Średnia i niska bez zmian.
- **Gładkość zależna od pogody:** w ciszy woda jest prawie lustrem, w sztormie mocno pomarszczona. Iskry słońca liczymy osobno z najdrobniejszych zmarszczek, żeby gładka woda dalej błyszczała.
- Wydajność: `perf_probe` OK; testy, playtest, fuzz, sieć i `menu_fit` zielone.
- Issue: #65.

## Głosy

| Rola | Głos |
|---|---|
| Kierownik projektu | Za (zgłoszenie) |
| Grafik | Za: odbicia okrętów w wodzie to największa zmiana „na pierwszy rzut oka” |
| Programista | Za, SMAA zamiast MSAA na wysokiej |
| Tester | Za, porównania przed i po w sześciu ujęciach |
| Recenzent | Za |

## 3.3 „Światło i niebo”: ustalenia

- **Niebo:** chmury mają srebrne brzegi, gdy patrzymy pod słońce; nad nimi wysokie chmury pierzaste rozciągnięte wiatrem; szersza poświata słońca i ciepły pas horyzontu po jego stronie.
- **Mgła wolumetryczna** (tylko jakość wysoka, Forward+): bardzo rzadka przy ładnej pogodzie, gęstnieje w deszczu i sztormie i bierze barwę mgły z pogody (`WeatherFx`).
- **Światło pożarów** (`FireLight`): każdy pożar ma migoczące, ciepłe światło bez cieni. Ogień odbija się też w wodzie.
- **Miękkie cienie:** kąt słońca 0,3° na średniej i 0,6° na wysokiej.
- **Obraz:** lekkie podbicie nasycenia (1,08) i kontrastu (1,04).
- Iskry słońca na wodzie gasną w sztormie.
- Issue: #67.

## 3.4 „Efekty”: ustalenia

- **Wybuch:** krótka, bardzo jasna kula w środku (z poświatą), fala uderzeniowa przebiegająca po wodzie, iskry unoszone gorącym powietrzem; dym i iskry poruszane turbulencją.
- **Plusk:** korona kropel wyrzucona skośnie na boki i pierścień piany rozchodzący się po wodzie.
- **Pocisk:** smuga dymu i iskier zostająca w powietrzu.
- **Pożar:** dym z turbulencją.
- **Wydajność:** pierścienie na wodzie mają wspólną siatkę i materiał (na kolor), a gasną przez przezroczystość instancji. `perf_probe`: 30 efektów w ok. 2–3 ms (wcześniej ok. 10 ms).
- Nowe ujęcia w `capture_gfx.gd`: `efekty` (błysk, wybuch, plusk).
- Issue: #69.

## 3.5 „Okręty”: ustalenia

- **Relingi** wzdłuż obu burt: słupki co 7,5 cm i dwie linki po linii pokładu (z uniesieniem dziobu). Części łączą się z resztą okrętu w jedną siatkę, więc nie dokładają wywołań rysowania.
- **Reflektory** po obu stronach mostka (okręty od niszczyciela w górę).
- **Kadłub:** mokry, błyszczący pas tuż nad wodą, mokra linia wodna, sól z bryzgów w plamach na dolnej części burty.
- **Zużycie:** ilość rdzy i zacieków zależy od położenia okrętu, więc dwa takie same okręty nie wyglądają identycznie.
- Issue: #71.

## 4.0 „Szlif i presety”: ustalenia

- **Jakość Ultra:** wszystko z wysokiej oraz globalne oświetlenie SSIL, odbicia SSR z 96 krokami, cienie 8192, gęstsza siatka oceanu (360) i dokładniejsza mgła wolumetryczna (160×128).
- **Automatyczny dobór jakości** (`QualityPick`, logika w `src/core` z testem): przy pierwszym uruchomieniu karta dedykowana dostaje wysoką, zintegrowana średnią, a karta wirtualna lub programowa niską. Renderer zgodności nigdy nie dostaje więcej niż średnią. Ultra wybiera się tylko ręcznie.
- **Menu:** cztery przyciski jakości (NISKA, ŚREDNIA, WYSOKA, ULTRA) z podpowiedzią, menu nadal mieści się bez przewijania (`menu_fit`).
- **Co nowego 4.0:** podsumowanie całej drogi 3.2–4.0.
- **Przed i po:** ujęcia `capture_gfx.gd` w 3.1 i 4.0 (Ultra), w README i `docs/zrzuty/grafika_4_0_*.jpg`.
- Kolejna wersja wraca do rozgrywki według mapy pomysłów (decyzja 020).
