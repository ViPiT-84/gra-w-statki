# Decyzja 020: mapa pomysłów, urozmaicenie rozgrywki (wydania 2.5–3.0 i dalej)

**Zgłoszenie kierownika (Piotr, 13.12):** „Może czas na urozmaicenie: większa plansza przy trybie niestandardowym albo karierze, więcej statków, jakiś nowy mix zasad. Przemyślcie to, bo trzeba już zrobić mapę pomysłów do kolejnych wydań.” Oraz: „Na sam koniec prac zróbcie burzę mózgów za i przeciw przejściu przy nowym wydaniu na inny silnik, ale z ulepszeniem grafiki.”

## Co już wiemy o kodzie (programista)

- Rozmiar planszy to jedna stała `FleetRules.BOARD_SIZE`, a skład floty to `FleetRules.CLASSIC_FLEET`. Korzysta z nich 9 plików (logika, AI, rozstawianie, plansze 3D, listy flot). Zamiana stałych na „zasady bitwy” przekazywane do `GameSession` to praca na jedno wydanie, bez przebudowy całej gry.
- Morze i siatkę rysuje shader z globalnym `sea_board_half`, więc większa plansza to inna wartość, nie nowa geometria.
- AI szuka okrętów na mapie prawdopodobieństwa: działa dla każdego rozmiaru i floty, trzeba tylko sprawdzić czas na 14×14.
- Gra sieciowa zostaje przy 10×10, dopóki obie strony nie uzgodnią zasad w protokole (osobne wydanie).

## Warianty z innych gier i odmian „statków”

| Odmiana | Na czym polega |
|---|---|
| Salwa (Salvo) | Tyle strzałów w turze, ile masz pływających okrętów. Strata okrętu osłabia ogień. |
| Większe akweny | 12×12 lub 14×14 i więcej okrętów, dłuższe i bardziej taktyczne bitwy. |
| Rafy i wyspy | Pola, na których nie można stawiać ani strzelać. Każda mapa jest inna. |
| Miny | Kilka min na planszy gracza: kto trafi minę, traci następny strzał. |
| Ruchomy okręt podwodny | Raz na kilka tur jednomasztowiec może się przesunąć o pole, jeśli nie jest trafiony. |
| Konwój | Chronisz 3 transportowce. Wygrywasz, gdy przetrwają do określonej tury. |
| Mgła wojny | Trafienie mówi tylko „trafiony”, bez nazwy klasy okrętu; zatopienie widać dopiero po ostatnim polu. |
| Zagadka floty (jak „Bimaru”) | Gra jednoosobowa: liczby przy wierszach i kolumnach mówią, ile pól okrętów jest w linii. Codzienna zagadka. |

## Burza mózgów i głosy

Każdy wybierał po 5 pomysłów.

| Pomysł | Kierownik | Programista | Grafik | Tester | Recenzent | Razem |
|---|---|---|---|---|---|---|
| Akweny w karierze: Bałtyk 10×10, Morze Północne 12×12, Atlantyk 14×14, odblokowywane stopniem | ✓ | ✓ | ✓ | ✓ | ✓ | 5 |
| Tryb niestandardowy: własna bitwa (rozmiar, flota, zasady) | ✓ | ✓ |  | ✓ | ✓ | 4 |
| Salwa | ✓ | ✓ | ✓ | ✓ |  | 4 |
| Rafy i wyspy | ✓ |  | ✓ |  | ✓ | 3 |
| Miny |  | ✓ |  | ✓ | ✓ | 3 |
| Zagadka floty dnia | ✓ |  |  | ✓ | ✓ | 3 |
| Mgła wojny |  | ✓ | ✓ |  |  | 2 |
| Konwój |  |  | ✓ |  |  | 1 |
| Ruchomy okręt podwodny |  |  |  |  |  | 0 |

**Wynik:**
- Do planu idą akweny, tryb niestandardowy i salwa.
- Rafy, miny i zagadka mają po 3 głosy. Kierownik dołącza rafy i miny jako „mieszanki zasad” w trybie niestandardowym. Zagadka dnia trafia do 2.5 razem z nagrodą dzienną, bo obie dają powód do codziennego powrotu.
- Mgła i konwój zostają na liście na po 3.0.
- Ruchomy okręt odrzucony: łamie podstawę gry (strzał w puste pole jest pewną informacją).

## Nowa mapa wydań

| Wydanie | Nazwa | Zakres |
|---|---|---|
| 2.3 | Łup na żywo | wydane |
| 2.4 | Seria i kulminacja | seria trafień, wstrząs, zwolnione tempo, przekreślone nazwy |
| 2.5 | Port co dzień | nagroda dzienna z serią dni, skrzynia z animacją, zagadka floty dnia |
| 2.6 | Nowe akweny | zasady bitwy zamiast stałych; plansze 12×12 i 14×14 z większymi flotami; akweny w karierze odblokowywane stopniem |
| 2.7 | Własna bitwa | tryb niestandardowy: rozmiar, flota, salwa, rafy, miny; wyzwania tygodnia na różnych zasadach |
| 2.8 | Okręt flagowy | bitwa wydarzenia z „bossem”: pancerny okręt flagowy 5 pól i eskorta |
| 3.0 | Karta kapitana | karta kapitana, galeria zdobyczy, „Co nowego” dla 2.3–3.0, szlif i bilans końcowy |
| po 3.0 | Silnik i grafika | burza mózgów: za i przeciw przejściu na inny silnik z lepszą grafiką (decyzja na koniec prac) |

## Zasady dla nowych trybów

- Klasyczna bitwa 10×10 zostaje domyślna i niezmieniona. Nowe zasady to wybór gracza albo etap kariery, nigdy przymus.
- Każda nowa zasada ma test w `tests/` i przechodzi symulację bilansu (`tools/balance_sim.gd`) z własnym wierszem.
- Nagroda rośnie z rozmiarem akwenu (więcej pól to więcej łupu), ale tempo kariery sprawdzamy symulacją.
- Gra sieciowa: najpierw tylko 10×10, potem uzgadnianie zasad w protokole (`tools/net_selftest.gd`).

## 2.5 „Port co dzień”: ustalenia

- **Nagroda dnia** (`DailyReward`): 30, 40, 50, 60, 80, 100 monet, a siódmego dnia skrzynia (150 monet, medal i losowy dodatek 0–100 stały dla daty). Kolejny dzień podnosi serię, przerwa zaczyna ją od 1. Po skrzyni seria wraca do dnia 1.
- **Zagadka floty dnia** (`FleetPuzzle`): ta sama dla wszystkich graczy danego dnia, 3 podpowiedzi okrętów i 3 wody. Poprawne jest każde rozmieszczenie zgodne z liczbami, podpowiedziami i zasadami floty. Za pierwsze rozwiązanie dnia 80 monet i medal.
- **Port** to pierwszy przycisk zakładki GRAJ. Gdy czeka nagroda, otwiera się sam przy pierwszym wejściu do menu (gracz po co najmniej jednej partii). Odbiór puszcza monety z kafelka do portfela, a skrzynia najpierw się trzęsie i błyska.
- **Osiągnięcia:** „Stały bywalec” (7 odbiorów) i „Szyfrant” (5 zagadek).
- **Ekonomia:** port daje średnio ok. 73 monety dziennie plus zagadka 80. Przy 5 partiach dziennie to ok. 25% więcej monet z dnia; to celowa nagroda za powrót, a nie za granie. Bilans bitew bez zmian (port nie zmienia nagród za partię).
- Issues: #51 (port i skrzynia), #52 (zagadka floty).

## 2.6 „Nowe akweny”: ustalenia

- **Akweny** (`Seas`): Bałtyk 10×10 i 10 okrętów (klasyka), Morze Północne 12×12 i 13 okrętów (od stopnia Bosman), Atlantyk 14×14 i 16 okrętów (od stopnia Podporucznik). Gęstość floty 16–20% pól.
- `GameSession` dostaje akwen: rozmiar plansz, flotę gracza i wroga, flotę, której szuka AI (`AiOpponent.fleet`). Kampania i gra sieciowa zostają na Bałtyku.
- **Widok:** plansze odsuwają się od środka, kadr kamery rośnie z rozmiarem (`CameraRig.board_scale`), shader dostaje `sea_board_half`, kolumny do litery N. Listy flot powyżej 10 okrętów mają ciaśniejsze wiersze.
- **Nagroda:** podstawa ×1,3 na Morzu Północnym i ×1,6 na Atlantyku, łup rośnie sam z liczbą pól (25 i 31 pól zamiast 20).
- **Powtórki** pamiętają akwen.
- Wybór w zakładce GRAJ, sekcja „Akwen”; zablokowane akweny pokazują wymagany stopień.
- Issue: #54.

## 2.7 „Własna bitwa”: ustalenia

- **Tryb „Własna bitwa”** w zakładce GRAJ (obok Klasycznej i Rejsu), na dowolnym odblokowanym akwenie, bez ulepszeń ze Stoczni:
  - **Salwa**: strona strzela w turze tyle razy, ile jej okrętów pływa; trafienie nie daje dodatkowego strzału (`GameSession.salvo`, `salvo_shots`).
  - **Rafy**: brak, kilka (pół boku planszy) albo dużo (bok planszy). Te same pola na obu planszach, nie przy brzegu i nie obok siebie. Zapisane jak woda, więc nikt w nie nie celuje (`BoardModel.add_reef`).
  - **Miny**: 0, 3 albo 5 na wolnej wodzie każdej planszy, ukryte. Strzał w minę to pudło z wybuchem; strzelający traci kolejkę (w salwie: resztę salwy). Dwie stracone kolejki się znoszą.
- **Wyzwania tygodnia** (`Weekly`): 3 zadania od poniedziałku, 150–200 monet i medal za każde. Część prowadzi do nowych zasad (salwa, rafy, miny, duże akweny). Wyzwanie dużych akwenów tylko dla graczy od Bosmana.
- Powtórki pamiętają salwę, rafy i miny. Gra sieciowa zostaje klasyczna.
- Issues: #56 (własna bitwa), #57 (wyzwania tygodnia).

## 2.8 „Okręt flagowy”: ustalenia

- **Wydarzenie** w zakładce GRAJ od stopnia Mat: Rejs z ulepszeniami gracza na Bałtyku. Flota wroga to pięciopolowy okręt flagowy z płytą pancerza na każdym polu (10 punktów życia) i klasyczna eskorta bez pancernika. Wróg ma co najmniej dwie salwy.
- **Pasek życia** flagowca nad paskiem broni: nazwa okrętu, punkty i czerwony pasek z podziałką; każde trafienie błyska i drga, zatopienie gasi pasek.
- **Nagrody:** zatopienie flagowca to +30 monet łupu ponad zwykłe zatopienie; pierwsza wygrana dnia +120 monet i medal. Osiągnięcia „Pogromca flagowców” (1) i „Postrach admiralicji” (10).
- **Model 3D** flagowca: szerszy kadłub, cztery wieże główne, sześć wież burtowych, dwa kominy.
- `GameSession.enemy_fleet` oddziela flotę wroga od naszej; wygrana liczy się po flocie wroga.
- Przy okazji: opis trybu w pasku u góry ucina się wielokropkiem, żeby długie nazwy nie wypychały przycisku MENU.
- Issue: #59.

## 3.0 „Karta kapitana”: ustalenia

- **Karta kapitana** w zakładce KARIERA: naszywka i stopień z paskiem XP, osiem rekordów (partie, wygrane, zatopione, najdłuższa seria, flagowce, zagadki, dni w porcie, akweny), **trzy najbliższe cele** z paskami i nagrodą oraz **galeria** wszystkich 25 osiągnięć (złote zdobyte, przygaszone do zdobycia, ukryte jako „???”).
- Najbliższe cele wybiera logika (`Achievements.closest`): niezdobyte, jawne, z największym postępem. Ukrytych nie podpowiadamy.
- **„Co nowego w 3.0”** opisuje całą drogę 2.3–3.0 w dziesięciu kartach i pokaże się raz każdemu, kto już grał.
- Szlif i bilans: pełna symulacja `balance_sim` przed wydaniem (BALANS OK, 110 monet na partię, komplet ulepszeń po 31 partiach), testy wydajności, sieci i fuzz.
- Poprawka: symulacja balansu podawała wyzwaniom tygodnia nieprawdziwe daty, a `Weekly.week_of` sypał błędami silnika. Symulacja liczy teraz prawdziwe dni, a nieprawidłowa data nie wywołuje błędu.
- Issue: #61.
- To zamyka mapę 2.5–3.0. Następny krok to burza mózgów o silniku i grafice (decyzja 021).
