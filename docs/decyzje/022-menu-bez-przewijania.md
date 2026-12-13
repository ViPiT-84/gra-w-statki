# Decyzja 022: zakończenie bitwy w menu i zakładki bez przewijania (wydanie 3.1)

**Zgłoszenie kierownika (Piotr, 13.12):** „Brakuje w menu podczas rozgrywki zakończenia gry. Dodatkowo tryby gry w menu są chaotycznie przedstawione, uporządkuj to, może być w zakładkach, tak żeby nie było w menu w ogóle przewijania.”

## Co było nie tak

- „Zakończ bitwę” było schowane na samym dole zakładki OPCJE, a w bitwie widać było „Nową bitwę”, która też przerywa partię, ale bez ostrzeżenia.
- Zakładka GRAJ mieszała wszystko: port, przeciwnika, akwen, tryb, opcje własnej bitwy, Stocznię, kampanię i okręt flagowy. Treść miała 503 px przy 394–484 px miejsca, a OPCJE ponad 1000 px, więc obie się przewijały.

## Ustalenia

- **Menu w bitwie:** duże „WRÓĆ DO BITWY”, a pod nim „ZAKOŃCZ BITWĘ” i „WYJŚCIE”. Oba kończące przyciski pytają „NA PEWNO?” i działają dopiero po drugim kliknięciu. Przerwana partia nie liczy się do kariery. „Nowa bitwa” w trakcie bitwy znika, bo „Zakończ bitwę” robi to samo czytelniej.
- **Pięć zakładek:**
  - **BITWA:** tryb gry (Klasyczna, Rejs, Własna bitwa) na samej górze, potem przeciwnik i akwen. Opcje własnej bitwy pokazują się na dole tylko w tym trybie.
  - **WYPRAWY:** port (nagroda dnia i zagadka), kampania, okręt flagowy i Stocznia, każde z jednym zdaniem opisu.
  - **KARIERA**, **SIEĆ** bez zmian.
  - **OPCJE** w trzech podzakładkach: Ekran i dźwięk, Kamera i panele, Rozgrywka (tempo animacji, zasady, dostępność). „Wyjście z gry” zniknęło z opcji, bo jest duży przycisk.
- Notka „Gra wstrzymana” przeszła do linii klawiszy na dole, żeby oszczędzić wiersz.
- Panel menu ma tę samą szerokość w bitwie i poza nią.
- **Pilnowanie:** `tools/menu_fit.gd` mierzy każdą zakładkę, każdy tryb i każdą podzakładkę opcji, w menu i w bitwie. Działa w CI i kończy się błędem, gdy coś by się przewijało.

## Głosy

| Rola | Głos |
|---|---|
| Kierownik projektu | Za (zgłoszenie) |
| Projektant UI | Za: tryb gry jako pierwszy wybór, wszystko „specjalne” w jednej zakładce |
| Programista | Za, z testem `menu_fit` w CI |
| Tester | Za, sprawdzone zrzutami wszystkich zakładek |
| Recenzent | Za |

Issue: #63.
