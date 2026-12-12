# Decyzja 015: droga do wersji 2.0 (premium)

**Zgłoszenie kierownika (Piotr, 12.12):** „Powołaj zespół od speców kreatywnych i etapami ulepszajcie tę grę do gry premium, możecie zrobić cokolwiek chcecie. Przeprowadźcie ulepszenia i wydajcie wersję 2.0, ale etapami: 1.1, 1.2, 1.3, 1.4 i tak dalej. Działacie w pełni samodzielnie.”

## Research

- **Meta-gra ma dawać cel między partiami**, ale nie może zmieniać samej rozgrywki w grind. Najlepiej działają systemy, które nagradzają to, co gracz i tak robi (partie, celność, zatopienia). ([Meta game: adding purpose or shoehorning design?](https://www.gamedeveloper.com/design/meta-game-adding-purpose-or-shoehorning-design-), [An examination of meta game mechanics](https://www.gamedeveloper.com/design/an-examination-of-meta-game-mechanics-))
- **Ekonomia gry**: kilka źródeł nagród o różnym rytmie (partia, dzień, kamień milowy) i jasne „ujścia” na waluty. Nagrody kosmetyczne nie psują balansu. ([Game economy design essentials, part 2](https://www.gamedeveloper.com/game-platforms/game-economy-design-essentials-part-2-best-practices))
- **Gra premium nie sprzedaje przewagi**: wszystko zdobywa się grą, bez mikropłatności. ([The F2P feedback loop's impact on P2W design](https://www.gamedeveloper.com/design/the-f2p-feedback-loop-s-impact-on-p2w-design))

## Burza mózgów (kolejka po 1.0 z `docs/zespol.md` i nowe pomysły)

| # | Pomysł | Nakład |
|---|---|---|
| A | XP i stopnie marynarki z nagrodą za awans | S |
| B | Misje dzienne (3 na dzień, z ziarna daty) | S |
| C | Nowe bronie: nalot i rozpoznanie sonarem | M |
| D | Kontrakty: bitwy z warunkami i modyfikatorami (kampania) | M |
| E | Dowódcy z umiejętnościami biernymi | M |
| F | Skórki floty (malowania kadłubów) | M |
| G | Zapis partii i kinowa powtórka | M |
| H | Ręczne notatki na planszy wroga (wariant C z decyzji 004) | S |
| I | Dostępność: tryb dla daltonistów, większy tekst, testy scen | M |
| J | Dziennik kapitana: statystyki i historia partii | S |
| K | Samouczek dla nowych graczy | M |
| L | Sezony z przepustką | L |
| M | Ranking online | L |

## Głosowanie (każda rola wybiera 8)

- Kierownik: A, B, C, D, E, G, I, K
- Programista: A, B, C, D, G, H, I, J
- Grafik: A, C, E, F, G, I, J, K
- Tester: A, B, C, D, G, H, I, K
- Recenzent: A, B, C, D, E, F, H, J

**Wynik:** A i C po 5 głosów, B, D, G, I po 4, E, H, J, K po 3, F po 2, L i M po 0.
Sezony (L) i ranking (M) wymagają serwera, którego gra nie ma; odpadają. Skórki (F) zostają, bo są jedynym ujściem monet bez wpływu na balans (research: ekonomia).

## Plan wydań

| Wersja | Zakres |
|---|---|
| 1.1 | Kariera: XP i stopnie (A) |
| 1.2 | Misje dzienne (B) |
| 1.3 | Nalot i rozpoznanie (C) |
| 1.4 | Kontrakty, czyli kampania z warunkami (D) |
| 1.5 | Dowódcy (E) |
| 1.6 | Skórki floty (F) |
| 1.7 | Zapis partii i powtórka, dziennik kapitana (G, J) |
| 1.8 | Notatki na planszy (H) |
| 1.9 | Dostępność, samouczek, szlif (I, K) |
| 2.0 | Domknięcie, balans, testy końcowe, wydanie premium |

Każde wydanie: kod z testami, zielone CI (testy, playtest, fuzz, sieć, balans), zrzuty, notatki w `docs/wydania/`.

## 1.1: kariera dowódcy

- Logika w `src/core/career.gd` (klasa `Career`): 15 stopni od marynarza do admirała floty, progi XP rosnące coraz szybciej.
- XP za partię: 20 za grę, 6 za każdy zatopiony okręt, za wygraną 60 i do 40 za celność. Mnożnik poziomu: łatwy 0,75, normalny 1, trudny 1,4. Porażka też daje XP.
- Awans płaci 40 monet razy numer stopnia (od 1.2: 25, patrz niżej), co trzeci stopień także medal. XP nie zmienia zasad bitwy.
- Widok: naszywka stopnia rysowana wektorowo (`src/ui/rank_badge.gd`: belki, paski, gwiazdy), pasek XP w menu, wiersz XP i awansu w raporcie z bitwy.
- XP liczy się w każdym trybie, także w grze sieciowej.

## 1.2: misje dzienne

- Logika w `src/core/missions.gd` (klasa `Missions`): katalog 9 misji, trzy na dzień losowane z ziarna daty (każdy gracz ma tego dnia te same).
- Postęp liczy się z podsumowań partii w `Progression.finish_match`, nagroda (monety i XP) wpada od razu. Komplet trzech misji daje medal.
- Profil zapisuje dzień, postęp i wypłacone misje; nowy dzień zeruje postęp.
- Widok: ramka „Misje dnia” w menu (postęp i nagroda przy każdej), wiersze wykonanych misji w raporcie z bitwy.
- Symulacja ekonomii (`tools/balance_sim.gd`) pokazała, że misje i awanse razem skracają drogę do kompletu ulepszeń do 22 partii (widełki 25–100). Nagroda za awans spada z 40 do 25 monet razy numer stopnia, a misje płacą 40–80 monet. Po zmianie: komplet po 26 partiach.

## 1.3: nalot i rozpoznanie sonarem

- **Nalot** (`Weapons.AIRSTRIKE`, klawisz G): bomby na kwadrat 2×2, kończy turę jak inne bronie specjalne. Odblokowanie: 500 monet i 2 medale, od stopnia chorążego; drugi ładunek 700 monet.
- **Sonar** (`Weapons.SONAR`, klawisz V): podaje, ile nierozstrzygniętych pól okrętów kryje obszar 3×3. Nie strzela, nie kończy tury i nie liczy się do celności. Pusty obszar zostaje wykluczony (jak pola wokół zatopionego). Odblokowanie: 200 monet od stopnia starszego marynarza; ładunki do 3 (250 i 500 monet).
- `GameSession.player_scan` rozstrzyga sonar w logice; na planszy zostaje ramka obszaru z liczbą (`BoardGrid3D.show_sonar`).
- Stocznia pokazuje wymagany stopień na przycisku. Pasek broni pokazuje tylko bronie, które gracz ma.
- Dwa nowe osiągnięcia: „Słuchacz głębin” (10 użyć sonaru) i ukryte „Eskadra” (zatopienie nalotem).
- Fuzz dostał Rejs z kompletem broni i losowy wybór broni (profil testowy, prawdziwy zapis jest odtwarzany).
- Balans (60 partii na wariant): mocny gracz z pełnymi ulepszeniami wygrywa z trudnym 67% (limit 75%), komplet ulepszeń po 36 partiach.

## 1.4: kampania bałtycka (kontrakty)

- Logika w `src/core/contracts.gd` (klasa `Contracts`): 10 kontraktów odblokowywanych po kolei. Każdy ma poziom komputera, zgodę lub zakaz ulepszeń gracza, pancerz i salwy wroga oraz opcjonalny limit strzałów.
- Gwiazdki: wygrana, celność powyżej progu, wygrana w limicie strzałów. Pierwsza wygrana płaci nagrodę kontraktu (80–400 monet, do 3 medali), każda nowa gwiazdka 30 monet. Rekord gwiazdek w profilu.
- `GameSession.start_contract` ustawia warunki, a limit strzałów kończy partię porażką („skończyła się amunicja”).
- Widok: ekran „Kampania” (`src/ui/campaign.gd`) z kartami kontraktów, warunkami i celami gwiazdek; przycisk w menu z liczbą gwiazdek; nazwa kontraktu i pozostałe strzały na pasku górnym; gwiazdki w raporcie. „Jeszcze raz” powtarza ten sam kontrakt.
- Dwa osiągnięcia: 10 i 30 gwiazdek.

## 1.5: dowódcy

- Logika w `src/core/commanders.gd` (klasa `Commanders`): pięciu dowódców, każdy z jedną umiejętnością bierną. Odblokowuje ich stopień kariery (bez monet): kwatermistrz od razu (+20% monet za bitwę Rejsu), artylerzysta od mata (+1 salwa), hydroakustyk od bosmana (+2 sonary), lotnik od podporucznika (+1 nalot), taktyk od kapitana (wróg ma o jedną salwę mniej).
- Umiejętność działa w Rejsie i w kontraktach z ulepszeniami (przez `Loadout.commander`), nigdy w grze klasycznej ani sieciowej.
- Widok: sekcja „Dowódca floty” na górze Stoczni z portretami rysowanymi wektorowo (`src/ui/commander_portrait.gd`), wiersz premii kwatermistrza w raporcie.
- Ekonomia bez zmian w widełkach (komplet ulepszeń po 36 partiach).

## 1.6: malowania floty

- Logika w `src/core/skins.gd` (klasa `Skins`): sześć malowań od szarego bałtyckiego po złotą flotę admirała. Ceny 400–1500 monet, droższe także medale i stopień kariery. Czysto kosmetyczne: ujście na monety bez wpływu na balans (research: ekonomia).
- Shader okrętów (`assets/shaders/ship.gdshader`) dostał wzory: kamuflaż oślepiający (pasy z 1918 r.) i łamany (plamy), kolor wzoru i kolor farby przeciwporostowej. `ShipMeshFactory.build` przyjmuje malowanie, `BoardGrid3D.livery` stosuje je tylko do własnej floty.
- Stocznia: sekcja „Malowanie floty” z próbkami (`src/ui/skin_swatch.gd`). Nowe malowanie widać od razu w menu i przy rozstawianiu.
- Osiągnięcie „Świeża farba”. Podgląd wszystkich malowań: `tools/skin_preview.gd`.

## 1.7: dziennik kapitana i powtórki

- Logika w `src/core/match_record.gd` (klasa `MatchRecord`): zapis partii to rozstawienie obu flot z pancerzem z początku bitwy i lista strzałów. Powtórka odbudowuje plansze i rozstrzyga strzały od nowa, więc wyniki są identyczne (test porównuje każdy strzał, z pancerzem i salwami). Uszkodzony zapis nie wywraca gry.
- `src/core/match_history.gd`: 20 ostatnich partii w `user://dziennik.json`, podsumowanie (najlepsza celność, najszybsza wygrana).
- Widok: „Dziennik kapitana” (`src/ui/captains_log.gd`) z kafelkami statystyk i listą bitew; „Powtórka” odtwarza bitwę kamerą dowódcy (Spacja pomija strzał, Esc resztę), a na końcu raport bez nagród. Gra sieciowa nie jest zapisywana.
- Poprawki znalezione przy powtórkach: linia zmiany tury rozlewała się na cały pasek górny (pasek błyskał kolorem), a baner zatopienia własnego okrętu liczył stan logiki zamiast pokazanego.

## 1.8: notatki na planszy (wariant C z decyzji 004)

- Logika w `src/core/board_notes.gd` (klasa `BoardNotes`): notatka „woda” albo „tu może być okręt” na nieznanym polu wroga. Tylko podpowiedź: nie zmienia zasad i nie blokuje strzału; ostrzelane pole traci notatkę.
- Sterowanie: klawisz N albo środkowy przycisk myszy przełącza woda / podejrzenie / brak, a menu pod prawym przyciskiem ma sekcję „Notatka”. Etykieta pola mówi o notatce.
- Widok: niebieska fala „~” i żółty „?” na wodzie (`BoardGrid3D.show_note`). Działa w każdym trybie, także w grze sieciowej (notatki są tylko u gracza).

## 1.9: porady, dostępność i ciągłość

- Logika w `src/core/tutorial.gd` (klasa `Tutorial`): osiem porad (rozstawianie, celowanie, bronie, trafienie, pudło, zatopienie, pancerz, nagrody). Każda pokazuje się raz, profil pamięta obejrzane (`tips_seen`), a porady można wyłączyć w ustawieniach (`tips_on`). Research: samouczek „w trakcie gry” zamiast osobnego ekranu nauki.
- Dostępność: „Tryb spokojny” w ustawieniach (`GameSettings.calm_mode`) przygasza błyski piorunów i wyłącza podskok przycisków. To odpowiedź na wytyczne dostępności gier (ograniczanie błysków i ruchu).
- Ciągłość: po wygranym kontrakcie przycisk w raporcie prowadzi do następnego kontraktu, a po powtórce pozwala obejrzeć ją jeszcze raz.

## 2.0: domknięcie

- Okno „Co nowego na pokładzie” (`src/core/whats_new.gd`, `src/ui/whats_new_panel.gd`): osiem kart z nowościami 1.1–1.9. Pokazuje się raz graczom, którzy grali przed aktualizacją (nowi gracze dostają porady z 1.9), potem z przycisku w menu. Profil pamięta wersję (`news_seen`).
- Końcowy balans (`tools/balance_sim.gd`, 60 partii na wariant): BALANS OK. Trudny bot z pełnymi ulepszeniami wygrywa z trudnym 67% (limit 75%), komplet ulepszeń po 36 partiach, średnio 99 monet za partię.
- Testy końcowe: 64 testy logiki, playtest, fuzz (ziarna 1–3) i dwuprocesowy test sieci.

**Wynik:** plan 1.1–2.0 zrealizowany w całości.
