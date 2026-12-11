# Decyzja 013: dopieszczenie i wydanie 1.0

**Zgłoszenie kierownika (Piotr, 11.12):** „Czas na wydanie 1.0 finalne. Dopieszczone ulepszenia graficzne, animowane akcenty, żeby gra była bardziej żywa i wszędzie coś się działo. Każdy przycisk i najazd myszką ma coś podświetlać, podpowiadać, menu kontekstowe i inne ulepszenia z researchu, potem burza mózgów. Na koniec testy finalne i wydanie.”

## Research

- **„Juice” to reakcja na każde działanie gracza**: krótki ruch, rozbłysk i dźwięk. Najlepiej działa wiele małych efektów naraz, a za dużo efektów zaczyna męczyć. ([Squeezing more juice out of your game design](https://www.gameanalytics.com/blog/squeezing-more-juice-out-of-your-game-design), [6 mistakes that'll drain the juice](https://gamedeveloper.com/design/6-mistakes-that-ll-drain-the-juice-out-of-your-game), [Tweens, Shake, and Feedback w Godot](https://bjamba.github.io/teach-me-engineering/learn-godot/module-06-juice-polish/lesson-01-tweens-feedback.html))
- **Mikrointerakcje w grach**: stan najechania, potwierdzenie kliknięcia i drobna animacja przy zmianie stanu mówią graczowi, że interfejs „żyje”. ([Micro animations: lessons from gaming UI](https://www.designer-daily.com/micro-animations-that-keep-users-playing-lessons-from-gaming-ui-212365), [UI feedback design](https://gamejuice.pages.dev/articles/ui-feedback-design))
- **Podpowiedzi**: pojawiają się z krótkim opóźnieniem, żeby nie migały przy przesuwaniu myszy, są krótkie, mówią, co się stanie, i podają skrót klawiszowy. ([Tooltips need a delay](https://daily.dev/posts/tooltips-need-a-delay-and-then-they-need-to-skip-it-master-dev-blog-iwdytbf63), [Tooltip guidelines](https://uxplanet.org/tooltip-guidelines-best-practices-and-common-mistakes-with-examples-bde5993048f0), [Unity Foundations: Tooltip](https://www.foundations.unity.com/components/tooltip))

## Burza mózgów

| # | Pomysł | Nakład |
|---|---|---|
| A | Podpowiedzi przy każdym przycisku (opóźnienie 0,45 s, skrót klawiszowy, styl gry) | S |
| B | Rozbłysk i ciche „tyknięcie” przy najechaniu na przycisk | S |
| C | Menu pod prawym przyciskiem na wodach wroga: broń, kierunek torpedy, widok | M |
| D | Etykieta pola przy kursorze: współrzędne, stan pola, co zrobić | S |
| E | Akcenty w bitwie: radar przy turze wroga, linia zmiany tury, „wskakujący” napis tury | S |
| F | Rozbłyski: nowy wpis w dzienniku, trafiony okręt na liście floty | S |
| G | „Oddychający” przycisk ognia, gdy czeka na strzał; wysuwane komunikaty | S |
| H | Drgania ekranu przy trafieniu | S |
| I | Ekran tytułowy przed menu | M |

## Głosowanie (każda rola wybiera 5)

- Kierownik: A, C, D, E, G
- Programista: A, B, C, D, F
- Grafik: B, E, F, G, I
- Tester: A, C, D, F, H
- Recenzent: A, B, C, E, F

**Wynik:** A i C po 4 głosy, B, D, E i F po 3, G 2, H i I po 1. Wchodzą A do G. Drgania ekranu (H) już są w kamerze dowódcy, a ekran tytułowy (I) opóźniałby wejście do gry.

## Testy końcowe

- Testy logiki: 46, 0 błędów. Playtest OK. Fuzz na 5 ziarnach (400 kroków) z nowymi działaniami: menu kontekstowe w dowolnym stanie i etykieta pola. Test sieci: weryfikacja SHA-256 OK. Symulacja balansu: OK.
- **Fuzz znalazł błąd**: statyczne wywołanie dźwięku najechania trzymało odwołanie do gry i przy zamykaniu Godot zwalniał pamięć dwa razy (`double free`). Gra czyści je teraz w `_exit_tree`, a CI kończy się błędem, jeśli fuzz znowu to zgłosi.
- Zrzuty: etykieta pola i menu kontekstowe (`tools/capture_rejs.gd`), animacje (`tools/capture_fx.gd`).
