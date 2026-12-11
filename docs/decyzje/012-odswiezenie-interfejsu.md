# Decyzja 012: odświeżenie interfejsu, animacje i ikony (0.9.0)

**Zgłoszenie kierownika (Piotr, 11.12):** „Brakuje polotu. Odśwież grafikę GUI i menu, dodaj nowe animacje w menu i ładne przejścia, ikonki przy broniach i ulepszeniach. Za smutno wszędzie. Nie ma wyglądać jak kolejna gra z AI.”

## Diagnoza (Grafik i Recenzent)

- Wszystko było w jednym tonie: szara stal, szary tekst, jeden pomarańczowy przycisk. Tak wyglądają gotowe szablony.
- Ekrany pojawiały się i znikały w jednej klatce, bez ruchu i bez przejść.
- Nowe elementy rozwoju (bronie, pancerz, waluty, osiągnięcia) były tylko tekstem.

## Pomysły

| # | Pomysł | Nakład |
|---|---|---|
| A | Flagi Międzynarodowego Kodu Sygnałowego jako motyw (prawdziwe wzory, łopoczą) | S |
| B | Tło menu jak mapa morska: granat, siatka, linie głębokości, róża wiatrów | S |
| C | Własne ikony wektorowe (moneta z kotwicą, medal na wstędze, działo, salwa, torpeda, tarcza pancerza, gwiazda, kłódka) | M |
| D | Przejście ekranów: ukośne pasy z pomarańczową krawędzią | S |
| E | Animacje: wsuwane menu, pozycje po kolei, „oddychający” przycisk, sprężyste najechanie | S |
| F | Stocznia jako karty: ikona, poziom w rombach, cena z ikoną waluty, osiągnięcia w siatce | M |
| G | Raport z bitwy: wskakujący panel, odliczanie monet, odznaki osiągnięć | S |
| H | Gradienty i neonowe poświaty | S |
| I | Ilustracje generowane z obrazów | M |

## Głosowanie (każda rola wybiera 5)

- Kierownik: A, C, D, E, F
- Programista: C, D, E, F, G
- Grafik: A, B, C, F, G
- Tester: C, D, E, F, G
- Recenzent: A, B, C, F, G

**Wynik:** C i F po 5 głosów, G 4, A, D i E po 3, B 2. Wchodzi wszystko od A do G. H i I odrzucone: Recenzent zwrócił uwagę, że właśnie neon, szkło i generowane obrazki dają wygląd „kolejnej gry z AI”, o który chodzi kierownikowi.

## Zasady stylu

1. **Motyw morski z prawdziwego świata, nie z szablonu.** Flagi sygnałowe mają autentyczne wzory (S, T, A, K, I, C, Z, N, …), a „STATKI” i „STOCZNIA” są nimi przeliterowane.
2. **Ikony jak emaliowane plakietki:** płaski kolor, ciemny kontur, cień przesunięty jak w druku. Bez gradientów i poświaty. Rysowane w kodzie (`GameIcon`), więc ostre w każdej rozdzielczości i bez plików graficznych.
3. **Kolor ma znaczenie:** złoto to monety, błękit to medale, pomarańcz to salwa, morska zieleń to torpeda, fiolet to pancerz (spójny ze znacznikiem na planszy), niebieski znacznik to nasza flota, czerwony to flota wroga.
4. **Ruch krótki i sprężysty:** 0,2–0,5 s, bez zapętlonych efektów poza łopoczącymi flagami, różą wiatrów i „oddychaniem” głównego przycisku.
5. **Logika nie czeka na animacje.** Przejście pasami zasłania ekran tylko po kliknięciu przycisku (nowa bitwa, menu). Kod gry, testy i fuzz wywołują te same funkcje bez opóźnień.

## Sprawdzenie

- Zrzuty `tools/capture_rejs.gd` i nowe `tools/capture_fx.gd` (klatki animacji w zwolnionym czasie, z nich GIF-y).
- Testy, playtest, fuzz i test sieci bez zmian: rdzeń gry nie był ruszany.
