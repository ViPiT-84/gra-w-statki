# Decyzja 021: inny silnik czy lepsza grafika w Godocie? Burza mózgów po 3.0

**Zgłoszenie kierownika (Piotr, 13.12):** „Na sam koniec prac zróbcie burzę mózgów: za i przeciw przejściu przy nowym wydaniu na inny silnik, ale z ulepszeniem grafiki.”

Stan wyjściowy (wydanie 3.0): Godot 4.7.2, GDScript, renderer Forward+, około 13,5 tys. linii kodu w `src/`, 74 testy logiki, test sieci na dwóch procesach, symulacja balansu, automatyczne wydania na trzy systemy. Gra nie ma prawie żadnych plików graficznych: okręty są budowane z kodu (`ShipMeshFactory`), morze, siatka i ślady rysuje jeden shader (`ocean.gdshader`), dźwięk jest proceduralny. Paczki wydania 2.7: Linux 29 MB, Windows 39 MB, macOS 61 MB.

## Research

- **Godot 4.7** (czerwiec 2026): wyjście HDR w 2D i 3D, nowe światło powierzchniowe `AreaLight3D`, podgląd shaderów w edytorze; trwają prace nad ray tracingiem w Vulkanie. 4.6 poprawiła SSR i lightmapper. Licencja MIT, zero opłat.
- **Unreal Engine 5** (od wersji 5.9 nowa umowa od 10.12.2026): tantiemy bez zmian, 5% po pierwszym milionie dolarów przychodu gry; licencja stanowiskowa dopiero dla firm powyżej 10 mln dolarów. Lumen, Nanite, wbudowany system wody, ale C++ albo Blueprinty, ciężki edytor i duże paczki gry.
- **Unity 6**: opłata za instalacje (Runtime Fee) odwołana; Personal do 200 tys. dolarów przychodu lub finansowania, Pro 2310 dolarów rocznie. HDRP i URP, język C#.

Źródła: [Godot 4.7 (Phoronix)](https://phoronix.com/news/godot-4.7-released), [umowa Unreal 5.9](https://www.unrealengine.com/news/whats-changing-in-the-unreal-engine-eula-with-5-9), [cennik Unity](https://unity.com/pricing-updates).

## Burza mózgów: za i przeciw

### Wariant A: przejście na Unreal Engine 5

| Za | Przeciw |
|---|---|
| Najlepsza grafika „z pudełka”: Lumen (światło globalne), Nanite, gotowa woda z falami i pianą, chmury i mgła wolumetryczna. | Przepisanie wszystkiego od zera: 13,5 tys. linii GDScript na C++ lub Blueprinty, testy, sieć, powtórki, symulacja balansu. Realnie kilka miesięcy bez nowych funkcji. |
| Marketplace (Fab) z gotowymi okrętami i efektami. | Paczka gry rośnie z ~30–60 MB do kilkuset MB, a wymagania sprzętowe do karty graficznej klasy gamingowej. Gra w statki traci słabsze laptopy. |
| Silna marka „zrobione w Unrealu”. | Eksport na macOS i Linux trudniejszy, budowanie w GitHub Actions wymaga dużych maszyn lub własnego serwera; obecny `build.yml` do wyrzucenia. |
| | 5% tantiem po pierwszym milionie dolarów (dziś nas nie dotyczy, ale to zależność). |
| | Styl gry (czytelna plansza, mapa 2D, kamera dowódcy) nie potrzebuje fotorealizmu; zysk widać głównie w zbliżeniach. |

### Wariant B: przejście na Unity 6

| Za | Przeciw |
|---|---|
| HDRP daje ładniejszą wodę i światło niż dzisiejszy Forward+, URP działa na słabszym sprzęcie. | Też pełne przepisanie (GDScript na C#), sceny i shader oceanu od nowa. |
| Duży sklep z zasobami i dużo poradników. | Historia nagłych zmian cennika (Runtime Fee 2023) to ryzyko na lata. Powyżej 200 tys. dolarów przychodu płatna licencja. |
| C# jest szybszy od GDScript przy ciężkich obliczeniach. | Nasza logika nie jest wąskim gardłem (test wydajności: OK), więc ten zysk nic nie zmienia. |

### Wariant C: zostajemy w Godocie, robimy „Grafikę 4.0”

| Za | Przeciw |
|---|---|
| Zero przepisywania: cały kod, testy, sieć, powtórki i wydania działają dalej. Nowe funkcje mogą wychodzić równolegle. | Godot nie dorównuje Unrealowi w fotorealizmie; trzeba więcej pracy ręcznej (shadery, modele). |
| Godot 4.7 daje to, czego realnie brakuje: HDR, światła powierzchniowe, lepsze odbicia (SSR), mgłę wolumetryczną, SDFGI, a w drodze ray tracing. | Modele okrętów z kodu mają sufit jakości; potrzebne prawdziwe modele (Blender, glTF) i tekstury PBR, czyli nowa umiejętność w zespole. |
| Lekka gra (30–60 MB) zostaje dostępna na słabszym sprzęcie; ustawienia jakości mogą włączać efekty tylko tam, gdzie jest moc. | Paczka urośnie po dodaniu tekstur (szacunek: 80–150 MB). |
| Licencja MIT, bez opłat i bez ryzyka zmian cennika. | |

### Pomysły graficzne do wariantu C (zebrane od całego zespołu)

1. **Ocean 2.0:** fale Gerstnera lub FFT w shaderze, piana na grzbietach i przy burtach, kilwater za okrętami, odbicia SSR nieba i ognia. Znaczniki zostają nad wodą (lekcja z 2.0.1).
2. **Prawdziwe modele okrętów** z Blendera (glTF) z teksturami PBR, zniszczenia jako osobne warstwy (dziury, osmalenia), opcjonalny „styl z kodu” dla słabych komputerów.
3. **Światło i niebo:** SDFGI lub lightmapy dla stołu, mgła wolumetryczna przy sztormie, `AreaLight3D` dla lamp na mostku, HDR na monitorach, które go mają.
4. **Efekty:** cząstki GPU dla dymu i ognia z ruchem po wietrze, błysk wystrzału oświetlający wodę, rozbryzg z kroplami na „obiektywie” w kamerze dowódcy (wyłączany w trybie spokojnym).
5. **Presety jakości** (Niska, Średnia, Wysoka, Ultra) z automatycznym wyborem po pierwszym uruchomieniu i pomiarem w `perf_probe`.
6. **Zrzuty porównawcze** przed i po w każdym wydaniu, jak dotąd.

## Głosy

| Rola | Głos | Uzasadnienie |
|---|---|---|
| Kierownik projektu | C | Przepisanie zatrzymałoby rozwój na miesiące, a gracze zobaczyliby tę samą grę, tylko ładniejszą. W Godocie dostaniemy większość efektu za ułamek pracy. |
| Programista | C | Sieć, powtórki i testy to nasza największa wartość; w nowym silniku trzeba by je pisać od nowa i znów łapać te same błędy. |
| Grafik / projektant UI | A, potem C | Unreal kusi wodą i światłem, ale nasz styl jest „morska mapa sztabowa”, nie fotorealizm. Zgadzam się na C, jeśli dostaniemy prawdziwe modele i nowy ocean. |
| Tester | C | Każdy nowy silnik to nowe błędy na trzech systemach. Wolę mierzyć wydajność presetów niż debugować eksport. |
| Recenzent | C | Ryzyko licencyjne (Unity) i rozmiar gry (Unreal) są realne, a zysk niepewny. Wracamy do tematu, gdy Godot dostanie ray tracing albo gdy gra trafi na konsole. |

## Wynik

**4 głosy za C, 1 za A (z poparciem C jako drugim wyborem).** Rekomendacja zespołu: **zostajemy w Godocie** i robimy duże wydanie graficzne „Grafika 4.0” w kilku krokach (ocean 2.0, modele okrętów, światło i niebo, efekty, presety jakości). Przejście na Unreal wracamy rozważyć tylko, jeśli gra miałaby trafić na konsole albo potrzebowalibyśmy fotorealizmu, którego Godot nie da.

Ostatnie słowo należy do kierownika projektu (Piotra).

## Propozycja kolejnych wydań (jeśli wariant C)

- 3.1 Ocean 2.0 i presety jakości.
- 3.2 Światło, niebo i HDR.
- 3.3 Efekty: dym, ogień, rozbryzgi.
- 3.4–3.5 Modele okrętów z teksturami PBR, malowania przeniesione na nowe modele.
- 4.0 „Grafika 4.0”: szlif, zrzuty porównawcze, nowe README.
