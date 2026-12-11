# Decyzja 004: pola wokół zatopionego okrętu

**Zgłoszenie kierownika (Piotr):** po zatopieniu całego okrętu pola dookoła i tak nie mogą kryć innego okrętu (okręty nie mogą się stykać). Wykluczyć je, albo zrobić burzę mózgów nad lepszym rozwiązaniem.

## Burza mózgów

| Wariant | Opis | Za | Przeciw |
|---|---|---|---|
| A. Automatyczne wykluczenie | Po zatopieniu pola dookoła dostają przygaszoną kropkę i nie da się w nie strzelić | Zero pustych strzałów, szybsza gra, czytelna plansza | Mniej „myślenia” dla weteranów |
| B. Sama podpowiedź | Kropka jest, ale strzał nadal możliwy | Pełna swoboda | Strzał w pewne pudło to tylko strata tury, nic nie wnosi |
| C. Ręczne notatki | Gracz sam stawia znaczniki prawym przyciskiem, jak w sapera | Przydatne też przy trafieniach | Więcej klikania, nie rozwiązuje problemu z automatu |
| D. Ostrzeżenie przy celowaniu | Kursor na pewnym pudle zmienia kolor | Nic nie blokuje | Łatwo przeoczyć |

## Głosowanie (role zespołu)

- Projektant UI: **A**, bo każdy znacznik na planszy ma nieść informację, a wykluczenie usuwa szum.
- Programista: **A**, bo reguła wynika wprost z zasad (`ALLOW_TOUCHING = false`), więc jest zawsze prawdziwa.
- Tester: **A**, z możliwością wyłączenia dla graczy, którzy wolą grać „po staremu”.
- Recenzent: **A + wyłącznik w ustawieniach**.

**Wynik: A, 4/4.** Wykluczanie jest domyślnie włączone i można je wyłączyć w ustawieniach („Wykluczaj pola wokół zatopionych”). Wariant C zostaje w kolejce jako osobny pomysł.

## Konsekwencje
- `BoardModel.neighbours_of(ship)` zwraca pola dookoła okrętu (także po skosie).
- Gra trzyma zbiór pól wykluczonych na planszy wroga i blokuje w nie strzał z krótkim komunikatem. Przycisk akcji pokazuje „POLE WYKLUCZONE”.
- Przeciwnik komputerowy na poziomie trudnym już korzysta z tej reguły, normalny częściowo.
