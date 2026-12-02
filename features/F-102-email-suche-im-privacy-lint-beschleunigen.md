---
id: F-102
title: Privacy-Lint und Validator auf langen Zeilen linear machen
type: fix
status: DONE
size: L
created: 2026-12-02
done: 2026-12-02
depends-on: F-093
superseded-by:
---

# F-102 — Privacy-Lint und Validator auf langen Zeilen linear machen

## Erfassung

**Problem:** Der Privacy-Lint läuft vor jedem Commit. Enthält eine Zeile eine lange
Folge von Zeichen, die vor dem `@` einer E-Mail-Adresse stehen dürfen — Buchstaben,
Ziffern, `.`, `_`, `%`, `+` und `-`, etwa ein base64url-Block —, wächst seine Laufzeit
quadratisch mit der Länge dieser Folge. Ab einigen zehntausend Zeichen hängt der Commit
Sekunden bis Minuten. Die Funde bleiben richtig.

**Ziel:**
- **Ist:** Gemessen beim Bau von F-093b mit dem System-awk von macOS und mit mawk, mit
  und ohne `@` in der Zeile gleich: 5.000 Zeichen 0,09 s, 10.000 Zeichen 0,3 s, 20.000
  Zeichen 1,15 s, 300.000 Zeichen über vier Minuten. Ohne die E-Mail-Suche läuft
  dieselbe Datei in 0,04 statt 1,18 s. Ursache: `match()` mit dem Suchmuster aus F-069
  probiert jede Startstelle in der Folge durch.
- **Soll:** Die Laufzeit wächst höchstens linear mit der Länge einer Zeile, und die Funde
  bleiben genau dieselben. Für den Validator gilt dasselbe; er ist seit F-093a nur bei
  Folgen ohne `@` linear.
- **Reproduzieren:** Eine Datei mit einer Zeile aus 20.000 Buchstaben ohne Leerzeichen →
  `sh scripts/privacy-lint.sh <datei>` braucht über eine Sekunde, mit 300.000 Buchstaben
  mehrere Minuten.

**Lösungsskizze:**
- Jede Suche setzt nur am Anfang einer Zeichenfolge an, statt ab jedem ihrer Zeichen;
  kein Lauf Zeichen für Zeichen über lange Strecken, weil der System-awk von macOS dabei
  quadratisch wird (Plan).
- Die Funde bleiben gleich, belegt über die gemeinsamen Fälle in
  `tests/privacy-cases.txt`, gezielte Fälle und einen einmaligen Vergleich alt gegen
  neu; ein Zeittest im Lint schützt vor einem Rückfall.
- Verworfen:
  - Nur Zeilen ohne `@` überspringen: Hilft nicht, sobald irgendwo in der Zeile ein `@`
    steht.
  - Lange Zeilen abschneiden: Ein Leck dahinter ginge verloren.

**Abhängigkeiten:** F-093 (die E-Mail-Suche mit ganzer Adresse, auf der der Umbau
aufsetzt).

**Noch zu analysieren:**
- Ob die IP-Suche bei langen Ziffernfolgen dasselbe Problem hat; bei Buchstabenfolgen
  hat sie es nicht.
- Wie die Zeitmessung als Test läuft, ohne auf langsamen Rechnern zu scheitern.

Beide sind in der Spezifikation beantwortet (Messung, R5).

## Spezifikation

Grundlage ist der Code-Stand vom 2026-12-02 (nach F-093c), gemessen mit dem System-awk
von macOS und mit mawk, je eine Zeile mit 20.000 Zeichen:

| Inhalt der Zeile | System-awk / mawk | Ursache |
|------------------|-------------------|---------|
| nur Buchstaben | 1,2 s / 2,5 s | E-Mail-Suche |
| nur Ziffern | 2,4 s / 5,0 s | E-Mail-Suche und IP-Suche, je etwa die Hälfte |
| Buchstaben, dahinter eine IP | 2,3 s / 4,4 s | dazu die Prüfung auf einen Produktnamen vor der IP |
| 2.500 Adressen, nur durch Komma getrennt | 55 s / 3,2 s | je Adresse der Weg zurück zum Wortanfang |
| 2.200 Pfade mit `/Users/` in einem Wort | 59 s / 3,5 s | je Pfad der Weg zurück über den ganzen Pfad |

- **Validator:** Lange Folgen ohne `@` sind schnell (300.000 Zeichen in 0,01 s). 2.500
  Adressen in einem Wort brauchen 2,7 s, 10.000 brauchen 45 s — auch hier der Weg zurück
  zum Wortanfang je Adresse.
- **System-awk von macOS:** Jeder Zugriff auf ein einzelnes Zeichen kostet so viel, wie
  die Zeile lang ist. Ein Lauf Zeichen für Zeichen über 100.000 Zeichen braucht 0,22 s,
  über 300.000 Zeichen 1,87 s; mawk braucht für beides 0,02 s.
- **Versuch:** Eine E-Mail-Suche, die nur am Anfang einer Zeichenfolge ansetzt, braucht
  für 300.000 Zeichen in beiden awk-Varianten 0,01 s.

### Stories (nach Priorität)

1. Als Nutzer committe ich eine Datei mit einer langen Zeile — minifizierter Code, ein
   base64url-Block, eine Liste von Hashes —, ohne dass der Pre-Commit-Hook spürbar
   länger braucht.
2. Als Nutzer bekomme ich genau dieselben Funde wie bisher: Der Umbau lässt kein Leck
   durch und meldet nichts Neues.
3. Als Pfleger des Kits läuft `just validate` auch über eine Datei mit vielen Adressen
   in einer Zeile schnell.

### Regeln mit Beispielen

**R1 — Funde unverändert.** Lint und Validator melden für jede Eingabe dieselben Funde,
in derselben Reihenfolge und mit demselben Text wie vorher. Alle Regeln aus F-069 und
F-093 gelten weiter, auch ihre Eigenheiten.
- Gleich: die 54 Fälle in `tests/privacy-cases.txt` und alle Fälle in `privacy.sh`.
- Gleich, auch wenn es überrascht: Stehen hinter `ssh://` zwei Adressen in einem Wort
  (`ssh://<a>@<host>,<b>@<host>`), meldet der Lint die zweite mit allem, was zwischen
  `://` und ihr steht.
- Gegenbeispiel: keins — jede Abweichung ist ein Fehler.

**R2 — Lange Zeile ohne Treffer: linear.** Die Laufzeit wächst mit der Länge der Zeile,
nicht mit ihrem Quadrat — für die E-Mail-, die IP- und die Pfad-Suche.
- Schnell: 300.000 Buchstaben, 300.000 Ziffern, 300.000 Zeichen base64url, eine lange
  Buchstabenfolge vor einer IP oder vor einem Pfad.
- Gegenbeispiel: Ein Treffer am Ende einer solchen Zeile bleibt ein Fund.

**R3 — Viele Treffer in einer Zeile.** Jeder Kandidat — eine mögliche Adresse, IP oder
ein Pfad — kostet höchstens wenige schnelle Durchläufe über seine Zeile, nie einen Weg,
der mit den Treffern davor wächst.
- Schnell: 2.500 Adressen nur durch Komma getrennt, 2.200 Pfade in einem Wort, viele
  vierteilige Zahlen in einer Zeile.
- Grenze: Eine Zeile mit zehntausenden Treffern kostet weiter mehr als linear, aber nur
  in schnellen Durchläufen (Nicht-Ziel).

**R4 — Werkzeuge.** Wie bisher nur POSIX-sh und awk, ohne neue Werkzeuge. Der Code
nutzt nur, was der System-awk von macOS, mawk und gawk gleich können: keine Intervalle
wie `{1,3}` im Suchmuster, kein `split` mit leerem Trenner (zerlegt in Zeichen, aber
nicht POSIX). Über lange Strecken läuft er nicht Zeichen für Zeichen, sondern mit
Suchmustern, die nur am Anfang einer Zeichenfolge ansetzen.

**R5 — Zeittest.** Eine Testdatei in `privacy.sh` hält die fünf Zeilenarten aus der
Messung, jede so lang, dass der alte Lint zusammen etwa 30 bis 60 Sekunden braucht. Der
Lint muss damit in höchstens 3 Sekunden fertig sein, gemessen in ganzen Sekunden mit
`date +%s`, unter dash und bash und mit jeder installierten awk-Variante. Die Zahl der
Funde stimmt dabei.

**R6 — Beleg der Gleichheit.** Beim Bauen laufen alter und neuer Lint über alle Dateien
des Kits und über einige tausend zufällig erzeugte Zeilen aus den Zeichen, auf die es
ankommt (Buchstaben, Ziffern, `.` `_` `%` `+` `-` `@` `/` `:` `?` `#` `~` `§`,
Leerzeichen, Klammern, Anführungszeichen), mit System-awk und mit mawk. Die Ausgaben
sind Zeichen für Zeichen gleich; für die E-Mail-Suche des Validators gilt dasselbe. Das
Ergebnis steht im Verlauf. Dauerhaft im Repo bleiben die gemeinsamen Fälle und neue
gezielte Fälle für jeden neuen Weg im Code.

### Abnahmekriterien

- [x] AC-1 — Gegeben eine Zeile mit 300.000 Zeichen nur aus Buchstaben, nur aus Ziffern
  oder aus base64url-Zeichen, wenn der Lint die Datei prüft, dann ist er mit System-awk
  und mit mawk in unter 1 Sekunde fertig, ohne Fund. Negativ: Steht am Ende der Zeile
  ein `@` mit gültigem Host, ist das weiter ein Fund. — belegt: Messung mit dem fertigen
  Lint (Verlauf F-102c), 300.000 Buchstaben, Ziffern oder base64url-Zeichen in 0,02 bis
  0,04 s mit System-awk und mawk; mit einer Adresse am Ende ein Fund in 0,07 bzw.
  0,05 s.
- [x] AC-2 — Gegeben die Testdatei aus R5, wenn der Zeittest in `privacy.sh` läuft, dann
  ist der Lint in jeder Kombination aus Shell und awk in höchstens 3 Sekunden fertig, mit
  der erwarteten Zahl an Funden. Negativ: Mit dem alten Lint in einer Wegwerf-Kopie wird
  der Test rot. — belegt: Zeittest „privacy F-102: five kinds of long line take at most
  3 seconds“ in `privacy.sh`, grün unter dash und bash, mit System-awk und mawk; mit dem
  alten Lint scheitert genau er, je Kombination einmal (Verlauf F-102c).
- [x] AC-3 — Gegeben die Dateien des Kits und die Zufallszeilen aus R6, wenn alter und
  neuer Lint sie prüfen, dann sind die Ausgaben mit System-awk und mit mawk Zeichen für
  Zeichen gleich; ebenso die Funde der E-Mail-Suche im alten und neuen Validator.
  Negativ: Eine absichtlich verfälschte Regel im neuen Lint macht den Vergleich rot —
  so ist belegt, dass er greift. — belegt: Vergleiche mit Wegwerf-Skripten (Verlauf
  F-102a bis F-102c): im Validator 0 Abweichungen über 281 Dateien und 20.500 Texte, im
  Lint Zeichen für Zeichen gleiche Ausgabe über 281 Dateien und 27 erzeugte Dateien mit
  38.195 Funden; jede der 13 verfälschten Kopien (3 im Validator, 10 im Lint) weicht ab.
- [x] AC-4 — Gegeben die gemeinsamen Fälle und neue gezielte Fälle für die neuen Wege
  (Treffer am Zeilenanfang, Adressen in einem Wort hinter `://`, Produktname am
  Zeilenanfang vor einer IP, viele Pfade in einem Wort), wenn `just check` läuft, dann
  bestehen Lint und Validator alle. Negativ: Je neuem Weg macht eine geänderte Regel in
  einer Wegwerf-Kopie die Gruppe `privacy` rot. — belegt: `just check` mit 62
  gemeinsamen und 5 gezielten Fällen, 6.423 Prüfungen, 0 Fehler; jede verfälschte Kopie
  scheitert an ihrem Fall (Verlauf F-102a bis F-102c).
- [x] AC-5 — Gegeben eine Zeile mit 10.000 Adressen nur durch Komma getrennt, wenn der
  Validator sie prüft, dann ist er in unter 1 Sekunde fertig, mit denselben 10.000
  Funden. Negativ: 300.000 Buchstaben bleiben so schnell wie heute. — belegt: Messung
  beim Bauen (Verlauf F-102a), 0,022 s mit 10.000 Funden statt 45 s; 300.000 Buchstaben
  0,005 s.
- [x] AC-6 — Gegeben der fertige Umbau, wenn `just check-all` und `just version-rule`
  laufen, dann sind beide grün; der CHANGELOG nennt die Änderung unter 3.11.0 mit einem
  Abschnitt `### Template`. — belegt: `just check-all` grün (6.423 Prüfungen),
  `just version-rule` OK; CHANGELOG 3.11.0 mit Punkten unter `### Template`, beim
  Validator und bei den Tests.

### Randfälle

**Daten**
- EC-1 — Ein Treffer ganz am Zeilenanfang (Adresse, IP, Pfad) → erkannt wie bisher; der
  Zeilenanfang zählt als Anfang einer Zeichenfolge.
- EC-2 — Ein Treffer direkt nach dem vorigen, ohne Trennzeichen dazwischen → wie bisher.
- EC-3 — Mehrere Adressen in einem Wort hinter `://` → die zweite mit allem dazwischen,
  wie in R1.
- EC-4 — Produktname vor einer IP am Zeilenanfang oder nach einem Öffner (Leerzeichen,
  Klammer, Anführungszeichen) → kein Fund wie bisher; nach einem anderen Zeichen → Fund.
- EC-5 — Pfad mit `~` vor dem ersten Schrägstrich → Fund wie bisher.
- EC-6 — Lange Fortsetzung nach dem Host einer Adresse → ganz gemeldet, ohne
  quadratische Laufzeit.
- EC-7 — Lange Zeile in einer Lock-Datei, wo eine IP nur als Host einer URL zählt → wie
  bisher.
- EC-8 — Zeilenenden mit CR → wie bisher.
- EC-9 — Dateien mit vielen kurzen Zeilen (der Normalfall) → nicht langsamer als vorher;
  verglichen über `--all` im Kit.

**Zustände und Fehler**
- EC-10 — Eine awk-Variante kann etwas nicht, das eine andere kann → nur gemeinsame
  Mittel nach R4; die Tests laufen mit jeder installierten Variante.
- EC-11 — Die Laufzeit wird wieder quadratisch → der Zeittest scheitert nach etwa einer
  Minute, er hängt nicht.
- EC-12 — Langsamer oder ausgelasteter Rechner → die 3-Sekunden-Grenze lässt etwa den
  dreißigfachen Spielraum.

**Sicherheit**
- EC-13 — Lesefehler und nicht prüfbare Dateien → Fund wie bisher (fail closed); keine
  Zeile wird abgeschnitten oder übersprungen.

**Migration**
- EC-14 — Bestehende Projekte → bekommen den Lint über `update-conventions`; die Funde
  sind gleich, zu tun ist nichts. Der Abschnitt `### Template` sagt das.

### Nicht-Ziele

- Regeln ändern: Was ein Fund ist, bleibt, wie es F-069 und F-093 festlegen.
- Zeilen mit zehntausenden Treffern linear machen (Grenze aus R3).
- Blocklist-Suche und Allowlist-Lesen umbauen; beide sind schon linear.
- IP- und Pfad-Suche des Validators; beide sind schon linear.
- Weitere awk-Varianten wie BusyBox prüfen.
- Ein Zeittest für den Validator; er wird beim Bauen gemessen.

### Tests

- AC-1, AC-5 → manuell: Messung beim Bauen, Ergebnis im Verlauf.
- AC-2 → Zeittest in `privacy.sh`; Gegenprobe mit dem alten Lint in einer Wegwerf-Kopie.
- AC-3 → einmaliger Vergleich alt gegen neu mit einem Wegwerf-Skript im Scratchpad;
  Ergebnis und Gegenprobe im Verlauf.
- AC-4 → neue Fälle in `tests/privacy-cases.txt` (gelten für Lint und Validator) und in
  `privacy.sh` (IP und Pfade, die nur der Lint so prüft); Gegenproben je neuem Weg.
- AC-6 → `just check-all`, `just version-rule`, CHANGELOG lesen.

### Einbettung

- **Template, managed:** `scripts/privacy-lint.sh`. Projekte bekommen den Lint über
  `update-conventions`. Keine neue Template-Datei, das MANIFEST bleibt.
- **Kit:** `scripts/validate.py` (die E-Mail-Suche), `tests/privacy-cases.txt`,
  `tests/template-sync/privacy.sh`. Die Zuordnung zur Testgruppe `privacy` besteht schon.
- **Doku und Version:** CHANGELOG unter der unveröffentlichten Version 3.11.0, mit
  `### Template`: Lint schneller auf langen Zeilen, Funde gleich, nichts zu tun. README
  und Skills nennen die Laufzeit nicht, sie bleiben.
- **Rückweg:** Reiner Umbau ohne Datenänderung; der alte Stand kommt über Git zurück.
- **Andere Features:** F-093 ist die Grundlage. Neue Aufgaben entstehen nicht.
- **Ziele:** F-102 dient den Zielen, Projekte aktuell zu halten, und der
  Publishing-Hygiene: Eine Sperre, die den Commit minutenlang aufhält, verleitet zum
  Umgehen. Es widerspricht keinem Nicht-Ziel. Das Kit hat keine ADRs.

### Offene Fragen

Keine.

### Entscheidungen

- 2026-12-02 — Umfang: alle quadratischen Stellen in Lint und Validator, nicht nur die
  E-Mail-Suche; der Titel ist angepasst. Verworfen: nur die E-Mail-Suche und eine neue
  Nummer für den Rest (das Soll gilt je Zeile, und eine zweite Aufgabe fasste dieselben
  Funktionen noch einmal an). Entscheidung des Nutzers nach Empfehlung.
- 2026-12-02 — Zeittest: ein fester Test mit 3 Sekunden Grenze. Verworfen: das
  Verhältnis bei doppelter Länge (schwankt bei so kurzen Zeiten) und kein Test (kein
  Schutz vor einem Rückfall). Der Validator wird nur beim Bauen gemessen. Entscheidung
  des Nutzers nach Empfehlung.
- 2026-12-02 — Gleichheit: ein einmaliger Vergleich alt gegen neu beim Bauen, dauerhaft
  gezielte Fälle. Verworfen: die alte Fassung als Referenz im Repo (toter Code, jede
  Regeländerung in zwei Kopien). Entscheidung des Nutzers nach Empfehlung.
- 2026-12-02 — Kein Lauf Zeichen für Zeichen über lange Strecken, weil der System-awk
  von macOS je Zeichenzugriff die ganze Zeile misst (gemessen). Verworfen: `split` mit
  leerem Trenner (nicht POSIX), Zeilen ohne `@` überspringen und lange Zeilen
  abschneiden (beides aus der Erfassung).

## Plan

**Größe:** L. Aufwand und Unsicherheit liegen bei M: etwa fünf Dateien und 200 bis 300
Zeilen, dazu die Unterschiede zwischen den awk-Varianten. Die Reichweite liegt bei L,
weil der Lint eine Datenschutz-Sperre in jedem Projekt ist. Einen Spike braucht es
nicht: Messung und Versuch haben Ursache und Weg belegt.

**Ansatz:** Jede Suche setzt nur noch dort an, wo eine Zeichenfolge beginnt. Kein Schritt
läuft mehr Zeichen für Zeichen über lange Strecken oder für jeden Treffer bis zum
Wortanfang zurück.
- **E-Mail-Suche (Lint):** Das Suchmuster verlangt vor dem Benutzerteil ein Zeichen, das
  nicht zu einer Adresse gehören kann. Vor den Rest der Zeile kommt dafür ein
  Leerzeichen, damit auch sein Anfang zählt. So prüft awk jede Folge von Adresszeichen
  einmal statt ab jedem ihrer Zeichen — wie der Validator seit F-093a.
- **Teil der URL vor der Adresse (Lint und Validator):** Statt für jede Adresse bis zum
  Wortanfang zurückzulaufen, sucht der Code das letzte Trennzeichen (Leerzeichen,
  Anführungszeichen, Klammer, `/`, `?`, `#`) nur in der Lücke seit der vorigen Adresse.
  Gibt es dort keins, gilt das der vorigen Adresse weiter, denn eine Adresse selbst
  enthält keins. Steht `://` direkt davor, gehört der Text dazwischen zur Adresse —
  dasselbe Ergebnis wie heute.
- **Fortsetzung nach dem Host (Lint):** ein am Anfang verankertes Suchmuster auf dem Rest
  der Zeile statt eines Laufs Zeichen für Zeichen.
- **IP-Suche (Lint):** derselbe Kniff wie bei den Adressen, für Folgen von Ziffern.
- **Produktname vor einer IP (Lint):** Das Suchmuster für den Namen vor dem `/` verlangt
  davor ein Zeichen, das nicht zu einem Namen gehört. So beginnt die Suche nur am Anfang
  des Namens.
- **Pfade (Lint):** Statt Zeichen für Zeichen zurückzulaufen, findet ein Suchmuster die
  Folge von Pfadzeichen vor dem Treffer in einem Zug; den ersten Schrägstrich darin
  liefert `index()`.
- Kommentare an den Suchen sagen, warum sie nur am Anfang einer Folge ansetzen, damit
  ein späterer Umbau den Fehler nicht zurückbringt.

Jeder Teilschritt läuft für sich, hat einen eigenen Commit und endet mit grünem
`just check`. Alle teilen sich die unveröffentlichte Version 3.11.0. Der Release gehört
nicht zu F-102.

Neue Frameworks, Abhängigkeiten, Sprachen oder Werkzeuge kommen nicht dazu, ebenso keine
Config und keine Endpunkte.

Verworfen:
- Ein Lauf Zeichen für Zeichen mit gemerkter Position, wie ihn die Lösungsskizze vorsah:
  in mawk und gawk linear, im System-awk von macOS quadratisch (gemessen).
- `split` mit leerem Trenner, das die Zeile in einzelne Zeichen zerlegt: linear in allen
  drei awk-Varianten, aber nicht POSIX.
- Die Suche in Python oder ein anderes Werkzeug verlegen: Der Lint läuft in Projekten nur
  mit sh und awk (Rahmenbedingung des Kits).
- Auch Zeilen mit zehntausenden Treffern streng linear machen: Der Code müsste dafür auf
  immer kürzeren Resten rechnen und würde schwerer lesbar, für einen Fall, der praktisch
  nicht vorkommt (Nicht-Ziel).

### F-102a — Validator und gemeinsame Fälle

- `scripts/validate.py`: Die E-Mail-Suche merkt sich das letzte Trennzeichen und sucht
  ein neues nur in der Lücke seit der vorigen Adresse.
- `tests/privacy-cases.txt`: neue Fälle für die Wege, die sich ändern — mehrere Adressen
  in einem Wort hinter `://`, eine Adresse am Zeilenanfang, eine direkt hinter der
  vorigen. Der alte Lint besteht sie schon, weil die Funde gleich bleiben.
- Vergleich alt gegen neu für die E-Mail-Suche des Validators über die Dateien des Kits
  und die Zufallszeilen; Messung mit 10.000 Adressen in einem Wort.
- CHANGELOG 3.11.0: ein Satz beim Validator.
- Erfüllt AC-5 und die Validator-Teile von AC-3 und AC-4.

### F-102b — Lint: E-Mail-Suche

- `privacy-lint.sh`: Suche ab dem Anfang einer Folge, Teil der URL aus der Lücke,
  Fortsetzung mit verankertem Suchmuster.
- Vergleich alt gegen neu für den ganzen Lint, mit System-awk und mawk; Gegenprobe mit
  einer verfälschten Regel. Messung mit 300.000 Buchstaben und 300.000 Zeichen
  base64url.
- CHANGELOG 3.11.0: ein Punkt unter `### Template`.
- Erfüllt die E-Mail-Teile von AC-1, AC-3 und AC-4.

### F-102c — Lint: IP und Pfade, Zeittest

- `privacy-lint.sh`: IP-Suche ab dem Anfang einer Ziffernfolge, Produktname mit einem
  Zeichen davor, Pfade mit einem Suchmuster statt eines Laufs zurück.
- `privacy.sh`: gezielte Fälle für IP und Pfade (Produktname am Zeilenanfang, viele Pfade
  in einem Wort, `~` vor dem Pfad) und der Zeittest. Seine Datei hält die fünf
  Zeilenarten, so lang, dass der alte Lint zusammen 30 bis 60 Sekunden braucht —
  Richtwert: je 40.000 Zeichen Buchstaben, Ziffern und Buchstaben vor einer IP, je 1.000
  Adressen und Pfade in einem Wort; die Längen stehen nach der Messung fest. Grenze 3
  Sekunden.
- Vergleich alt gegen neu über alles; Gegenprobe des Zeittests mit dem alten Lint;
  Messung mit 300.000 Ziffern; ein Lauf über `--all` im Kit vorher und nachher (EC-9).
- CHANGELOG 3.11.0: den Punkt unter `### Template` ergänzen.
- Erfüllt AC-2, AC-6 und die übrigen Teile von AC-1, AC-3 und AC-4.

## Verlauf

### F-102a — fertig 2026-12-02

**Umgesetzt:**

- `scripts/validate.py`: `email_leaks` merkt sich das letzte Zeichen, das den Teil einer
  URL vor einer Adresse beendet (`URL_PART_STOPS`: Leerzeichen, Tab, Zeilenende,
  Anführungszeichen, Klammern, `/`, `?`, `#`), und sucht ein neues nur in der Lücke seit
  der vorigen Adresse (`last_url_stop`). Endet an dieser Stelle ein `://`, gehört der
  Text dahinter zur Adresse (`whole_address`). Der Lauf zurück zum Wortanfang je Adresse
  ist weg; `WORD_BOUNDARIES` geht in `URL_PART_STOPS` auf.
- `tests/privacy-cases.txt`: sechs neue Fälle, jetzt 60 — mehrere Adressen in einem Wort
  hinter `ssh://`, getrennt durch Komma, `/`, ein zweites `ssh://` oder ein Leerzeichen,
  dazu zwei Adressen ohne URL und ein `://` ganz am Textanfang.
- CHANGELOG 3.11.0: ein Unterpunkt beim Validator.
- Belege:
  - Vergleich alt gegen neu mit einem Wegwerf-Skript: 281 Dateien des Kits und 20.500
    Zufallstexte aus den kritischen Zeichen, 0 Abweichungen bei 11.721 Funden, davon 391
    mit URL-Teil oder zweitem `@`. Drei verfälschte Kopien weichen 577-, 2- und 38-mal
    ab.
  - Alle 60 Fälle bestehen im alten und im neuen Validator. Die verfälschten Kopien
    scheitern daran, zwei nur an je einem der neuen Fälle.
  - Gruppe `privacy` mit dem unveränderten Lint: 423 Prüfungen unter dash und bash, mit
    System-awk und mawk, 0 Fehler.
  - 10.000 Adressen in einem Wort: 0,022 s statt 45 s; 300.000 Buchstaben oder Ziffern
    0,005 s.

**Entscheidungen:**

- Die letzte Stelle in der Lücke findet ein `rfind` je Zeichen aus `URL_PART_STOPS`
  statt eines Suchmusters: leichter zu lesen, und jede Lücke wird nur einmal je Zeichen
  durchsucht.

**Abweichung vom Plan:** Geplant war ein Fall „Adresse am Zeilenanfang“; den decken alte
Fälle schon ab. Neu ist stattdessen ein `://` ganz am Textanfang — ohne ihn bliebe eine
falsche Grenze im Code unbemerkt (Gegenprobe).

**Funde:**

- Selbst-Review: keine.
- Unabhängiges Review, ein Befund, am Text bestätigt und behoben: Der CHANGELOG sprach
  von 10.000 Adressen „in einer Zeile“; langsam waren sie nur in einem Wort. Die übrigen
  Stellen sagten schon „in einem Wort“.
- Offen bis F-102b und F-102c: AC-3 und AC-4 sind auf der Seite des Validators belegt,
  die Seite des Lints fehlt noch.

### F-102b — fertig 2026-12-02

**Umgesetzt:**

- `privacy-lint.sh`, `scan_emails`: Das Suchmuster verlangt vor dem Benutzerteil ein
  Zeichen, das nicht zu einer Adresse gehören kann; vor dem Rest der Zeile steht dafür
  ein Leerzeichen. So setzt die Suche nur am Anfang einer Folge von Adresszeichen an.
  Den Teil einer URL vor einer Adresse bestimmt das letzte Trennzeichen in der Lücke seit
  der vorigen Adresse (`url_stop` mit dem Suchmuster `last_stop` aus der Zeichenliste
  `stops`); fehlt dort eins, gilt das vorige. `whole_address` findet die Fortsetzung
  nach dem Host mit einem verankerten Suchmuster statt Zeichen für Zeichen. `word_ends`
  und der Lauf zurück zum Wortanfang sind weg. Der Kommentar an `scan_emails` nennt die
  drei Gründe und die Grenze aus R3.
- `tests/privacy-cases.txt`: zwei neue Fälle, jetzt 62 — eine Adresse direkt hinter der
  vorigen, ohne URL und hinter `ssh://`.
- CHANGELOG 3.11.0: ein Unterpunkt unter `### Template`.
- Belege:
  - Vergleich alt gegen neu mit einem Wegwerf-Skript, mit System-awk und mawk: 281
    Dateien des Kits und 20 erzeugte Dateien (2,6 MB, darunter Lock-Dateien und
    Pin-Listen) geben Zeichen für Zeichen dieselbe Ausgabe — 19.153 Funde, davon 10.674
    E-Mail-Adressen und 198 mit URL-Teil.
  - Fünf verfälschte Kopien, je eine Zeile anders (Trennzeichen ohne `/ ? #`, Grenze am
    Zeilenanfang, vorige Stelle vergessen, Fortsetzung bis zum letzten Satzzeichen, kein
    Leerzeichen vor dem Rest): Alle weichen im Vergleich ab, und die Gruppe `privacy`
    wird rot (21, 3, 3, 9 und 60 von 423 Prüfungen).
  - `just check` mit allen Gruppen: 6.402 Prüfungen, 0 Fehler.
  - Laufzeit mit System-awk / mawk: 20.000 Buchstaben 0,01 / 0,01 s (vorher 1,2 /
    2,5 s); 2.500 Adressen in einem Wort 0,42 / 0,03 s (vorher 55 / 3,2 s); 300.000
    Buchstaben und 300.000 Zeichen base64url je 0,03 / 0,02 s (vorher Minuten); 300.000
    Buchstaben mit Adresse am Ende 0,06 / 0,05 s mit einem Fund, der die ganze Adresse
    nennt; eine Fortsetzung von 300.000 Zeichen nach dem Host 0,06 s, ganz gemeldet
    (EC-6).

**Entscheidungen:**

- Die Trennzeichen stehen einmal als Zeichenliste `stops`, aus der das Suchmuster
  `last_stop` entsteht; `]` steht vorn in den Klammerausdrücken, wo es für sich selbst
  steht. System-awk und mawk lesen das gleich (Probe mit jedem Trennzeichen).
- 2.500 Adressen in einem Wort brauchen im System-awk noch 0,42 s: Jede Adresse kostet
  ein paar Durchläufe über ihre Zeile, und dieser awk misst bei jedem `substr()` die
  ganze Zeile. Das ist die Grenze aus R3.

**Abweichung vom Plan:** zwei gemeinsame Fälle mehr, siehe Funde.

**Funde:**

- Selbst-Review: keine.
- Unabhängiges Review, zwei Befunde, beide am Code bestätigt und behoben:
  1. Kein Fall prüfte eine Adresse direkt hinter der vorigen, deren Benutzerteil mitten
     in einer Folge von Adresszeichen beginnt. Der Plan von F-102a sah ihn vor, der Fall
     dort hatte aber ein Komma dazwischen. Zwei neue Fälle prüfen jetzt das Leerzeichen
     vor dem Rest nach der ersten Adresse, die leere Lücke und im Validator den Zweig
     `EMAIL_RE.match` in `next_email`. Gegenprobe: Ein Lint mit dem Leerzeichen nur am
     Zeilenanfang wird rot (6 von 429), ein Validator ohne den Zweig scheitert an genau
     diesen Fällen.
  2. Der Kommentar an `scan_emails` versprach lineare Laufzeit ohne Einschränkung; jetzt
     nennt er die Kosten je gefundener Adresse.
- Offen bis F-102c: AC-1 (Ziffern), AC-3 und AC-4 brauchen noch die IP- und
  Pfad-Suche; AC-3 belegt der letzte Vergleich über den fertigen Lint.

### F-102c — fertig 2026-12-02

**Umgesetzt:**

- `privacy-lint.sh`:
  - `scan_ips`: Das Suchmuster verlangt vor der ersten Ziffer ein Zeichen, das keine
    Ziffer ist; vor dem Rest der Zeile steht ein Leerzeichen. So setzt die Suche nur am
    Anfang einer Ziffernfolge an.
  - `is_ip`: Den Produktnamen vor einem `/` sucht ein Muster mit dem Zeichen davor,
    über dem Text davor mit einem Leerzeichen vorn — das steht für den Zeilenanfang und
    ist selbst ein Öffner. So setzt die Suche nur am Anfang eines Namens an.
  - `scan_paths`: Eine Suche findet die Folge von Pfadzeichen vor dem Treffer; der Teil
    vor ihrem ersten Schrägstrich entscheidet wie bisher. Der Lauf zurück Zeichen für
    Zeichen ist weg.
  - Die Kommentare an allen drei nennen den Grund und die Kosten je Treffer.
- `privacy.sh`: fünf gezielte Fälle — eine IP und ein Produktname am Zeilenanfang, `~`
  vor einem Pfad, Pfade in einem Wort am Zeilenanfang, zwei Pfade hintereinander — und
  der Zeittest. `pl_long_lines` schreibt die fünf Arten langer Zeilen (je 40.000
  Buchstaben, Ziffern und Buchstaben vor einer IP, je 1.000 Adressen und Pfade in einem
  Wort, zusammen 1.001 Funde); gemessen wird mit `date +%s`, die Grenze sind 3 Sekunden.
- CHANGELOG 3.11.0: Der Punkt unter `### Template` nennt jetzt auch IPs, Produktnamen
  und Pfade, der Punkt zu den Tests die Fälle und den Zeittest.
- Belege:
  - Vergleich alt gegen neu, mit System-awk und mawk: 281 Dateien des Kits und 27
    erzeugte Dateien, davon 7 aus Bausteinen für IPs und Pfade (8.236 Zeilen mit einem
    Namen vor einer IP, 114 mit `~` vor einem Pfad, 2.071 mit `§` vor einer IP), geben
    Zeichen für Zeichen dieselbe Ausgabe — 38.195 Funde, davon 16.014 IPs und 11.496
    Pfade.
  - Fünf verfälschte Kopien der IP- und Pfad-Suche weichen im Vergleich ab. In der
    Gruppe `privacy` blieben drei davon zuerst grün (IP am Zeilenanfang, `~` vor dem
    Pfad, Pfadzeichen am Zeilenanfang); mit den gezielten Fällen scheitert jede an ihrem
    Fall. Eine Namenssuche ab jedem Buchstaben erwischt zusätzlich der Zeittest.
  - Für die Datei des Zeittests braucht der alte Lint 38 s mit System-awk und 51 s mit
    mawk, der neue unter einer Sekunde; in den Tests scheitert mit dem alten genau der
    Zeittest, der Lauf dauert 58 s.
  - Laufzeit mit System-awk / mawk: 300.000 Ziffern 0,04 / 0,03 s; 20.000 Ziffern
    0,01 / 0,01 s (vorher 2,4 / 5,0 s); Buchstaben vor einer IP 0,02 / 0,01 s (vorher
    2,3 / 4,4 s); 2.200 Pfade in einem Wort 0,16 / 0,20 s (vorher 59 / 3,5 s).
  - EC-9: 10 MB Text des Kits in einer Datei 1,05 / 0,31 s statt 1,10 / 0,64 s.
  - `just check-all`: 6.423 Prüfungen, 0 Fehler; `just version-rule`: OK.

**Entscheidungen:**

- 2.500 IPs in einer Zeile brauchen im System-awk 0,55 statt 0,44 s, weil jeder Treffer
  seine Zeile einmal mehr kopiert. Das liegt in der Grenze aus R3; eine Abkürzung nur
  für diesen Fall wäre zusätzlicher Code ohne praktischen Nutzen.

**Abweichung vom Plan:** Der Vergleich bekam sieben Dateien aus Bausteinen für IPs und
Pfade, weil die Zufallszeilen kaum vollständige IPs enthielten.

**Funde:**

- Selbst-Review: Der Kommentar an `scan_paths` versprach zuerst zu viel; er nennt jetzt
  die Kosten je Treffer wie der an `scan_emails`.
- Unabhängiges Review, ein Befund, am Text bestätigt und behoben: Der CHANGELOG zählte
  den Produktnamen zu den Suchen, die nicht mehr Zeichen für Zeichen zurückgehen. Der
  alte Code war schon eine Suche, setzte aber bei jedem Buchstaben neu an; jetzt steht
  der Name bei den Suchen, die nur am Anfang einer Folge ansetzen. Plan und Kommentar
  im Lint sagten es schon richtig.
