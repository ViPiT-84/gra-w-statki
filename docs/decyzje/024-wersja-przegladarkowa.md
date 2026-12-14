# Decyzja 024: wersja przeglądarkowa (wydanie 4.1)

**Zgłoszenie kierownika (Piotr, 14.12):** „Czy można tę grę przenieść na wersję przeglądarkową, jako alternatywną wersję? Rozważ możliwości.” Po analizie: „Ok, przygotuj jako oddzielną gałąź i zrób wydanie.”

## Próba przed decyzją

Eksport obecnej wersji 4.0.0 z Godota 4.7.2 (szablony web bez wątków) przeszedł bez zmian w kodzie po dodaniu presetu „Web” i `rendering_method.web="gl_compatibility"`. W Chromium działa menu, rozstawienie i pełna tura bitwy, bez błędów skryptów. Silnik `index.wasm` ma 39,5 MB (około 10 MB po kompresji gzip), gra `index.pck` 0,8 MB.

## Co ogranicza przeglądarka

| Obszar | Stan | Rozwiązanie w 4.1 |
|---|---|---|
| Grafika | Tylko renderer Compatibility (WebGL 2): Godot nie obsługuje jeszcze WebGPU, więc Forward+ nie działa. Bez SSR, SSAO, SSIL i mgły wolumetrycznej. | Na webie tylko jakość NISKA i ŚREDNIA (wyższe nic nie dodają). |
| Wątki | Eksport z wątkami wymaga nagłówków COOP/COEP i sprawia kłopoty w Safari. | Eksport bez wątków. |
| Muzyka | `MusicBank` liczy utwory w wątku; bez wątków liczenie trwa minuty i zatrzymuje grę. | Na webie gotowe nagrania tych samych utworów w `assets/music/*.pcm` (surowe 16 bit, mono, 22 050 Hz). Odświeża je `tools/bake_music.gd`. Paczki na komputer ich nie zawierają. |
| Gra sieciowa | Przeglądarka nie ma UDP, więc ENet nie działa. WebSocket i WebRTC wymagają serwera. | Zakładka SIEĆ ukryta na webie. |
| Wyjście | Gra nie może zamknąć karty przeglądarki. | Przycisk WYJŚCIE ukryty na webie. |
| Zapis | `user://` trafia do IndexedDB przeglądarki, osobno od wersji na komputer. | Bez zmian, opisane w notatkach wydania. |

Wykrywanie przeglądarki: `Platform.is_web()` (`src/platform.gd`). Argument `-- --web` udaje przeglądarkę na komputerze, np. `godot --headless --script res://tools/menu_fit.gd -- --web` (również w CI).

## Warianty

1. **Eksport Godota na web, tylko gra z komputerem.** Ten sam kod, czwarty preset, kilka warunków `Platform.is_web()`.
2. Wariant 1 plus gra sieciowa przez serwer WebSocket (stały serwer do utrzymania, drugi rodzaj połączenia w `NetMatch`).
3. Przepisanie na JavaScript (np. three.js): około 14 tys. linii od zera, jak w decyzji 021.

## Głosy

| Rola | Głos | Uzasadnienie |
|---|---|---|
| Kierownik projektu | 1 | Najmniej pracy, a gra trafia do ludzi, którzy nie chcą nic instalować. Sieć później, jeśli będzie popyt. |
| Programista | 1 | Kod logiki działa w przeglądarce bez zmian; serwer WebSocket to nowa infrastruktura do utrzymania. |
| Grafik / projektant UI | 1 | Ocean, plansze i UI wyglądają w WebGL 2 tak samo; tracimy tylko efekty z jakości Wysoka i Ultra. |
| Tester | 1 | Jeden dodatkowy eksport i `menu_fit -- --web` w CI. Płynność trzeba sprawdzić na prawdziwych przeglądarkach. |
| Recenzent | 1, potem 2 | Zgoda na 1. Gra sieciowa przez WebSocket ma sens, bo usunęłaby też przekierowanie portów w wersji na komputer. |

## Wynik

**Wariant 1, jednogłośnie.** Kierownik zatwierdził i poprosił o wydanie (4.1.0).

- Preset „Web” w `export_presets.cfg`, eksport i paczka `Statki-<tag>-web.zip` w `build.yml`.
- Strona gry na GitHub Pages: zadanie `pages` w `build.yml` publikuje `build/web` przy każdym tagu. Wymaga jednorazowego włączenia Pages w ustawieniach repozytorium (Settings → Pages → Source: GitHub Actions); bez tego wydanie i tak powstaje.
- Do sprawdzenia po wydaniu: płynność na zwykłym komputerze w Chrome, Firefoksie i Safari.

## Poprawka 4.1.1: zacięcia w przeglądarce

**Zgłoszenie kierownika (14.12):** „Uruchomiłem grę pod tym adresem, ale zacina się… w losowych momentach, nawet przy strzale, gdy jest pudło, na kilka sekund potrafi się zaciąć.” (Chrome na laptopie)

- **Przyczyna:** renderer Compatibility kompiluje wariant shadera przy pierwszym rysowaniu. Pierwsze światło (pocisk, pożar) zmienia wariant shaderów oceanu i okrętów, a każdy efekt ma własne shadery cząstek. W Chrome na Windows (ANGLE na Direct3D) taka kompilacja trwa najdłużej.
- **Pomiar:** `tools/hitch_probe.gd` (dwie bitwy o stałym ziarnie, OpenGL bez pamięci shaderów Mesy). Bez rozgrzewki w pierwszej bitwie łącznie 6,8 s przycięć, trzy dłuższe niż 1 s; druga bitwa prawie czysta, więc to kompilacja, a nie logika.
- **Poprawka:** `ShaderWarmup` (`src/views/shader_warmup.gd`). Przy starcie, gdy widać menu, dodaje po kolei pod lewym panelem menu światło, okręty, wszystkie efekty, planszę ze znacznikami i mały podgląd z kamery perspektywicznej, potem je usuwa. Działa tylko w rendererze Compatibility.
- **Wynik:** łącznie około 1,5 s przycięć w pierwszej bitwie, najdłuższe 0,34 s; reszta to głównie pierwsze użycie elementów interfejsu i praca procesora. Chrome dodatkowo zapamiętuje skompilowane shadery między wizytami.

## Poprawka 4.1.2: pierścień piany nie gasł

**Zgłoszenie kierownika (14.12):** „Gra działa o niebo lepiej, ale po strzale pojawia się okrąg na wodzie i nie znika od razu jak zwykle, tylko pozostaje kilka sekund.”

- **Przyczyna:** `AttackEffects.water_ring` gasi pierścień przez `GeometryInstance3D.transparency`, a renderer Compatibility tę właściwość ignoruje (dokumentacja Godota). Pierścień zostawał nieprzezroczysty do usunięcia po 2,6 s. W 4.1.0 zacięcie przy pierwszych pluskach dawało jedną długą klatkę, więc animacja przeskakiwała prawie do końca.
- **Poprawka:** w rendererze Compatibility każdy pierścień dostaje kopię materiału (ten sam shader, bez nowej kompilacji) i gaśnie przez `albedo_color.a`. Ramka rafy dostała półprzezroczysty materiał. `Platform.compatibility_renderer()` wykrywa renderer.

## Poprawka 4.1.3: plusk bez „aury”

**Uwaga kierownika (14.12):** „Po strzale tworzy się plusk i okrąg z piany, ale jeszcze mniejszy okrąg się tworzy, jakby aura, i nie znika od razu. Ma znikać od razu.”

- „Aura” to pierścień piany z `AttackEffects.splash` (`water_ring`), który gasł przez 2,2 s. Kierownik zdecydował: ma znikać od razu. Teraz gaśnie w 0,7 s i rośnie do 2,0 zamiast 2,4, na komputerze i w przeglądarce.
- Bez zmian: krąg fal w shaderze oceanu (`add_ripple`) i niebieski znacznik pudła na planszy.
