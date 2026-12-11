# 007: Menu z powrotem do gry i ślad wraku

Uwagi kierownika (11.12): piana zostaje po zatopieniu, z menu nie da się wrócić do bitwy, a ustawienia (zwłaszcza zakładka „Widok”) są nieintuicyjne. Zgłoszenia #9, #10, #11.

## Wrak (#11), burza mózgów i głosowanie
| Pomysł | Grafik | Tech-art | Projektant | Suma |
|---|---|---|---|---|
| Plama ropy z tęczowym połyskiem | 2 | 2 | 1 | **5** |
| Kłęby dymu, które rzedną do cienkiej smugi | 2 | 1 | 2 | **5** |
| Szczątki (deski, skrzynki) w plamie | 1 | 2 | 1 | **4** |
| Wygaszenie piany przy burtach | 2 | 2 | 2 | **6** (to jest błąd, robimy na pewno) |
| Boja-znacznik wraku | 0 | 1 | 1 | 2 |
| Płonąca ropa | 1 | 0 | 0 | 1 (myli się z trafieniem) |

## Menu (#9, #10)
- „MENU” w bitwie nie kończy gry. Otwiera menu z przyciskiem „Wróć do bitwy”. Gra z komputerem jest wtedy wstrzymana, a sieciowa toczy się dalej.
- Esc cofa o jeden poziom: z ustawień do menu, z menu do bitwy. W bitwie Esc otwiera menu, a w trakcie animacji pomija ją jak dotąd.
- Zakładki GRA/WIDOK zastąpiliśmy jednym ekranem „Ustawienia” z sekcjami (dźwięk i ekran, strzał i kamera, panele, zasady). Każda opcja kamery ma opis.
- „Zakończ bitwę” jest osobnym przyciskiem. „Nowa bitwa” w trakcie gry porzuca bieżącą partię bez śladów starej animacji (`AttackDirector.cancel()`).
