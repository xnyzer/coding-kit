---
id: F-081
title: Index-Prüfung genauer machen und die H1 am Titel ausrichten
type: fix
status: DONE
size: L
created: 2026-11-22
done: 2026-12-02
depends-on:
superseded-by:
---

# F-081 — Index-Prüfung genauer machen und die H1 am Titel ausrichten

## Erfassung

**Problem:** `features-index.sh check` lehnt gültige Indizes ab und lässt gleichzeitig
Regelverstöße durch.

**Ziel:**
- **Ist:**
  - Jede geschlossene F-Nummer im Text der empfohlenen Reihenfolge gilt als Fehler, auch
    in einer Begründung („Fund aus F-…“) und in einem Projektabschnitt zwischen der
    Reihenfolge und den Tabellen.
  - `created` nach `done` und ein Status-Wort am Ende des Titels fallen nicht auf.
  - Ändert sich der Titel, bleibt die H1 alt, und niemand bemerkt es.
  - Von Hand umbrochene Punkte der Reihenfolge werden nach dem Verlinken ungleichmäßig.
- **Soll:** Geprüft wird, was die Regeln sagen, nicht mehr und nicht weniger.

**Lösungsskizze:**
- Geprüft werden nur die Nummern am Anfang eines Punkts oder Strangs, also vor der
  Begründung. Die Reihenfolge endet an der nächsten `##`-Überschrift. MANIFEST
  § Features sagt, wo Projekttext im Index stehen darf.
- Neue Prüfungen:
  - `created` ≤ `done`
  - kein Status-Wort am Ende des Titels
  - die H1 lautet `# <id> — <title>`. `write` gleicht sie an, denn sie ist abgeleitet wie
    die Tabelle.
- Der `index-head` empfiehlt einen Punkt je Zeile. `write` bricht keinen Text des
  Nutzers um.
- Abschnitte zu melden, die `F-000` nicht kennt, entfällt (Nicht-Ziel in der
  Spezifikation).

**Abhängigkeiten:** keine. Das Kit nutzt das Skript selbst.

## Spezifikation

Grundlage ist der Code-Stand vom 2026-12-02 (nach F-102), nachgestellt an einer Kopie von
`features/`:
- Eine erledigte Nummer in einer Begründung („Fund aus F-093“), als Teilschritt
  („nach F-093c“) und in einem eigenen Abschnitt zwischen Reihenfolge und Tabellen ist je
  ein Fund „only open features belong there“.
- Für `created` nach `done`, ein Status-Wort am Titelende und die H1 gibt es keine
  Prüfung. Im Kit kommt keins davon vor; alle 102 H1 lauten `# <id> — <title>`, die
  Migration schreibt sie so.
- `write` schreibt nur `INDEX.md`. Ein Link macht eine Nummer etwa 40 Zeichen länger, von
  Hand umbrochene Punkte werden ungleichmäßig.
- Gegenbeispiel für Status-Wörter: der Titel „Standards-Coverage-Backstop in step-done“.

### Stories (nach Priorität)

1. Als Nutzer begründe ich einen Punkt der Reihenfolge mit einer erledigten Aufgabe
   („Fund aus F-…“), ohne dass `just check` rot wird.
2. Als Nutzer ändere ich einen Titel, und `just features-index` bringt die H1 mit.
3. Als Nutzer erfahre ich von `just check`, wenn ein Datum oder ein Titel gegen die Regeln
   verstößt, die der Kopf des Index nennt.
4. Als Nutzer lese ich die Reihenfolge auch nach dem Verlinken gleichmäßig.

### Regeln mit Beispielen

**R1 — Einträge und Erwähnungen.** Die Reihenfolge reicht vom Ende des Kopfbereichs bis
zur nächsten `##`-Überschrift nach ihrer eigenen, höchstens bis zur Startmarke der
Tabellen. In einem Punkt der Liste sind die **Einträge** die F-Nummern ganz am Anfang:
direkt nach der Aufzählung, nur durch `→`, Komma oder Schrägstrich verbunden;
Fettdruck, Kursiv und Links zählen nicht als Text dazwischen. Jede andere F-Nummer der
Reihenfolge ist eine **Erwähnung**, auch eine mit angehängtem Buchstaben (Teilschritt).
Ein Eintrag braucht eine Datei und einen offenen Status, eine Erwähnung nur eine Datei.
Abschnitte eines Projekts nach der Reihenfolge prüft `check` nicht; `write` verlinkt die
Nummern dort weiter wie bisher.
- Kein Fund: `1. **F-081 → F-080 → F-078** — …, vor F-068` (Einträge F-081, F-080,
  F-078; F-068 erwähnt), „Fund aus F-093“ und „nach F-093c“ in einer Begründung,
  `1. F-012, weil der Login zuerst kommt, dann F-013` mit F-013 erledigt, ein Abschnitt
  `## Notizen` nach der Reihenfolge mit einer erledigten Nummer.
- Fund: ein Eintrag mit Status `DONE`, ein Eintrag ohne Datei, eine Erwähnung ohne Datei
  (Tippfehler wie `F-9999`).

**R2 — Datum.** Sind `created` und `done` gültige Daten, liegt `done` nicht vor
`created`.
- Kein Fund: derselbe Tag, `done` leer.
- Fund: `created: 2026-12-02` mit `done: 2026-12-01`.

**R3 — Status-Wort im Titel.** Das letzte Wort des Titels, ohne runde oder eckige
Klammern drumherum, ist keins der Status-Tokens `BACKLOG`, `PLANNED`, `IN-PROGRESS`,
`DONE`, `DROPPED`, `SUPERSEDED` — genau so geschrieben, in Großbuchstaben.
- Fund: „Login bauen DONE“, „Login bauen (DONE)“, „Login bauen [IN-PROGRESS]“.
- Kein Fund: „Standards-Coverage-Backstop in step-done“, „Aufgaben als done markieren“,
  „DONE-Status anzeigen“.

**R4 — H1.** Die erste nicht leere Zeile nach dem Kopfblock lautet `# <id> — <title>`,
mit dem Gedankenstrich und je einem Leerzeichen. `check` meldet eine abweichende oder
fehlende H1. `write` gleicht sie an: Es ersetzt eine abweichende H1 und setzt eine
fehlende direkt hinter den Kopfblock. Es schreibt nur Dateien, deren H1 abweicht, jede
erst in eine Zwischendatei. Ist ein Kopfblock kaputt, schreibt `write` wie bisher gar
nichts. Der Pre-Commit-Hook prüft nur.
- `title` geändert, H1 alt → `check` meldet die Datei, `write` passt die H1 an, ein
  zweites `write` ändert nichts.
- Erste Zeile nach dem Kopfblock ist ein Kommentar → die H1 fehlt; `write` setzt sie
  davor. Eine `#`-Zeile weiter unten, etwa in einem Codeblock, bleibt unberührt.

**R5 — Ein Punkt je Zeile.** Der Kopf des Index empfiehlt, jeden Punkt der Reihenfolge in
eine Zeile zu schreiben; `write` bricht keinen Text um. Die Reihenfolge des Kits steht
danach so.

**R6 — Projekttext im Index.** MANIFEST § Features sagt, wo ein Projekt eigenen Text
im Index halten darf: in eigenen `##`-Abschnitten nach der Reihenfolge und vor den
Tabellen. Es nennt die neuen Prüfungen und die H1 als abgeleitet.

### Abnahmekriterien

- [x] AC-1 — Gegeben eine Reihenfolge mit den Beispielen aus R1, wenn `check` läuft, dann
  gibt es genau die Funde aus R1: den erledigten Eintrag, den Eintrag ohne Datei und die
  Erwähnung ohne Datei. Negativ: Erledigte Nummern in einer Begründung, als Teilschritt
  und in einem Abschnitt nach der Reihenfolge sind kein Fund. — belegt: Fälle in
  `tests/template-sync/features.sh` (Einträge und Erwähnungen, Abschnitt nach der
  Reihenfolge, fehlende Überschrift, fette, verlinkte und verbundene Einträge), Gruppe
  `features` grün; Gegenproben im Verlauf F-081a.
- [x] AC-2 — Gegeben eine Datei mit `done` vor `created`, wenn `check` läuft, dann ist
  das ein Fund, der beide Daten nennt, und `write` schreibt nichts. Negativ: Derselbe Tag
  und ein leeres `done` sind kein Fund. — belegt: Fälle „done before created“, „done on
  the day of created passes“, „no done date passes“ und „done before created: write
  fails / INDEX.md unchanged“ in `tests/template-sync/features.sh`, Gruppe `features`
  grün; Gegenproben im Verlauf F-081b.
- [x] AC-3 — Gegeben die Titel aus R3, wenn `check` läuft, dann ist jeder mit einem
  Status-Token als letztem Wort ein Fund. Negativ: Die drei Gegenbeispiele sind kein
  Fund. — belegt: Fälle zu R3 in `tests/template-sync/features.sh` (drei Funde, vier
  Gegenbeispiele), Gruppe `features` grün; Gegenproben im Verlauf F-081b.
- [x] AC-4 — Gegeben Dateien mit abweichender und fehlender H1, wenn `check` läuft, dann
  nennt je ein Fund die Datei; nach `write` lauten beide `# <id> — <title>`, ein zweites
  `write` meldet „up to date“, und der Rest jeder Datei ist Byte für Byte gleich.
  Negativ: Bei einem kaputten Kopfblock ändert `write` weder `INDEX.md` noch eine
  Feature-Datei. — belegt: Fälle zur H1 in `tests/template-sync/features.sh` (neun
  Dateien, Vergleich Byte für Byte mit der erwarteten Fassung, zweites `write` „up to
  date“, kaputter Kopfblock), Gruppe `features` grün; Gegenproben im Verlauf F-081c.
- [x] AC-5 — Gegeben der fertige Umbau, wenn `just check-all` und `just version-rule`
  laufen, dann sind beide grün; Kopf des Index (Template und Kit), MANIFEST § Features
  und CHANGELOG 3.11.0 mit `### Template` beschreiben R1 bis R6, und die Reihenfolge des
  Kits steht ein Punkt je Zeile. — belegt: `just check-all` grün (6.564 Prüfungen),
  `just version-rule` OK; Texte in Verlauf F-081a bis F-081c.

### Randfälle

**Daten**
- EC-1 — Einträge als Links (`[F-081](…)`) oder fett → wie ohne.
- EC-2 — Ein Punkt beginnt mit Text („Erst aufräumen: F-050“) → kein Eintrag; F-050 ist
  erwähnt.
- EC-3 — Ein Punkt beginnt mit einem Teilschritt („F-081a“) → Erwähnung von F-081, kein
  Eintrag.
- EC-4 — Keine `##`-Überschrift nach der Reihenfolge → sie reicht bis zur Startmarke.
- EC-5 — H1 mit Leerzeichen am Ende, mit `:` oder `-` statt `—` → weicht ab; `write`
  schreibt die richtige.
- EC-6 — Ein Titel mit `|` → die H1 enthält ihn wörtlich (nur die Tabelle maskiert ihn).
- EC-7 — Feature-Datei mit CR-Zeilenenden → verglichen wird ohne CR; die neue H1 bekommt
  dasselbe Zeilenende wie die übrigen Zeilen.

**Zustände und Fehler**
- EC-8 — Kopfblock kaputt → `write` schreibt nichts, auch keine H1 (wie heute beim Index).
- EC-9 — Schreiben scheitert mitten im Lauf → keine halbe Datei; die schon angepassten
  Dateien bleiben richtig, `check` meldet die übrigen.
- EC-10 — Viele Feature-Dateien → `write` fasst nur die mit abweichender H1 an.

**Migration**
- EC-11 — Ein Projekt mit abweichenden H1 bekommt das neue Skript über
  `update-conventions` → `check` wird rot, bis `just features-index` einmal läuft; der
  CHANGELOG sagt das. `created` nach `done` und Status-Wörter im Titel korrigiert der
  Nutzer von Hand.

### Nicht-Ziele

- Abschnitte einer Feature-Datei prüfen, die `F-000` nicht kennt: Die Überschriften
  stehen in der Doku-Sprache des Projekts, das Skript kennt deren Übersetzungen nicht.
- Text des Nutzers umbrechen oder umformatieren.
- Weitere Titelregeln prüfen (keine Version, keine Liste in Klammern); sie bleiben Text.
- F-Nummern im Text der Feature-Dateien prüfen.
- Skill-Texte ändern: `add-feature` verlangt schon eine Zeile je Eintrag, und `prep-step`
  ruft nach einer Titeländerung `just features-index` auf.

### Tests

- AC-1 bis AC-4 → neue Fälle in `tests/template-sync/features.sh`, je Regel Beispiele und
  Gegenbeispiele; Gegenproben in Wegwerf-Kopien, je eine Regel geändert.
- AC-5 → `just check-all`, `just version-rule`; Texte gegen R1 bis R6 lesen.

### Einbettung

- **Template, managed:** `scripts/features-index.sh` und die Zone `index-head` in
  `features/INDEX.md` (die Datei ist seed, die Zone managed). Projekte bekommen beide
  über `update-conventions`. Keine neue Template-Datei, das MANIFEST bekommt nur Text in
  § Features.
- **Kit:** `features/INDEX.md` (Zone `index-head`, Reihenfolge ein Punkt je Zeile),
  `tests/template-sync/features.sh`.
- **Doku und Version:** CHANGELOG unter der unveröffentlichten Version 3.11.0 mit
  `### Template`: was strenger, was lockerer wird, und dass `just features-index` die H1
  einmal angleicht.
- **Rückweg:** Die H1 lässt sich über Git zurückholen; sonst ändert sich keine Datei des
  Nutzers.
- **Andere Features:** keine neuen Aufgaben.
- **Ziele:** F-081 dient dem Ziel, jede Aufgabe durch denselben Zyklus zu führen — mit
  Checks, die prüfen, was die Regeln sagen. Es widerspricht keinem Nicht-Ziel. Das Kit
  hat keine ADRs.

### Offene Fragen

Keine.

### Entscheidungen

- 2026-12-02 — Einträge sind die Nummern ganz am Anfang eines Punkts; Erwähnungen
  brauchen nur eine Datei. Verworfen: alles vor dem ersten Gedankenstrich (hängt an
  einem Zeichen, das kein Skill vorschreibt) und nur fette Nummern (Fettdruck ist nicht
  vorgeschrieben). Entscheidung des Nutzers nach Empfehlung.
- 2026-12-02 — Als Status-Wort zählen nur die sechs Status-Tokens in Großbuchstaben als
  letztes Wort. Verworfen: gängige Wörter jeder Schreibweise (treffen echte Titel und
  brauchen eine Liste je Sprache) und keine Prüfung. Entscheidung des Nutzers nach
  Empfehlung.
- 2026-12-02 — `check` meldet eine abweichende oder fehlende H1, `write` gleicht sie an
  und setzt eine fehlende ein. Verworfen: nur melden (der vergessene Handgriff bliebe)
  und eine fehlende nur melden. Entscheidung des Nutzers nach Empfehlung.
- 2026-12-02 — Die H1 ist die erste nicht leere Zeile nach dem Kopfblock, nicht die
  erste `#`-Zeile der Datei: So überschreibt `write` nie eine Zeile in einem Codeblock.
- 2026-12-02 — Unbekannte Abschnitte zu melden (optional in der Erfassung) entfällt; siehe
  Nicht-Ziele.

## Plan

**Größe:** L. Aufwand und Unsicherheit liegen bei M: das Skript, seine Tests, der Kopf des
Index in Template und Kit, MANIFEST und CHANGELOG. Die Reichweite liegt bei L, weil das
Skript in `just check` und im Pre-Commit-Hook jedes Projekts läuft und `write` künftig in
Feature-Dateien schreibt. Einen Spike braucht es nicht: Die Nachstellung hat die Fehler
belegt, und die Regeln stehen mit Beispielen fest.

**Ansatz:** Alles bleibt in `features-index.sh`, in POSIX-sh und awk wie bisher.
- **Reihenfolge (R1):** Das Skript bestimmt ihre Grenzen — vom Ende des Kopfbereichs bis
  zur nächsten `##`-Überschrift nach ihrer eigenen, höchstens bis zur Startmarke. Nur
  dort sammelt es Nummern. In einer Zeile, die einen Punkt der Liste beginnt, liest es
  die Nummern ganz am Anfang und merkt sie als Einträge; alle anderen sind Erwähnungen.
  Einträge prüft es wie bisher auf Datei und offenen Status, Erwähnungen nur auf eine
  Datei. Das Verlinken bleibt, wie es ist.
- **Kopfblock (R2, R3):** zwei weitere Prüfungen in `check_feature`, gleichrangig mit den
  übrigen: Sie halten `write` an wie jeder kaputte Kopfblock.
- **H1 (R4):** Beim Lesen merkt sich das Skript je Datei die erste nicht leere Zeile nach
  dem Kopfblock. `check` meldet sie, wenn sie nicht `# <id> — <title>` lautet. Eine
  abweichende H1 hält `write` nicht an, denn `write` behebt sie: Für jede betroffene
  Datei entsteht die neue Fassung in einer Zwischendatei, die dann über die alte kopiert
  wird — wie beim Index. Der Titel kommt über die Umgebung ins awk, nicht über `-v`, damit
  ein Backslash darin bleibt, wie er ist.
- **Text:** Der Kopf des Skripts, die Zone `index-head` in Template und Kit und MANIFEST
  § Features beschreiben jede Regel im selben Teilschritt, in dem sie entsteht.

Jeder Teilschritt läuft für sich, hat einen eigenen Commit und endet mit grünem
`just check`. Alle teilen sich die unveröffentlichte Version 3.11.0; der CHANGELOG
bekommt je Teilschritt einen Punkt unter `### Template`. Der Release gehört nicht zu
F-081.

Neue Frameworks, Abhängigkeiten, Sprachen oder Werkzeuge kommen nicht dazu, ebenso keine
Config und keine Endpunkte.

Verworfen:
- Die H1 in einem eigenen Befehl oder Skript angleichen: zwei Wege für abgeleitete Daten,
  wo `write` schon die Tabelle erzeugt.
- Die Reihenfolge nach dem Verlinken neu umbrechen: `write` würde Text des Nutzers
  umformatieren (Nicht-Ziel); ein Punkt je Zeile löst das Problem ohne Code.
- Einträge per Suchmuster über die ganze Zeile finden: Die Nummern am Anfang liest ein
  kurzer Lauf über die Zeile vorn eindeutiger, und Links, Fettdruck und Trennzeichen
  lassen sich dort einzeln überspringen.

### F-081a — Reihenfolge: Einträge und Erwähnungen

- `features-index.sh`: Grenzen der Reihenfolge, Einträge und Erwähnungen, neue Meldung
  für eine Erwähnung ohne Datei; Kopf des Skripts.
- Zone `index-head` in Template und Kit: Einträge, Erwähnungen, ein Punkt je Zeile.
  MANIFEST § Features: wo eigener Projekttext im Index stehen darf.
- `features/INDEX.md` des Kits: Reihenfolge ein Punkt je Zeile (Vorschau vor dem
  Schreiben).
- `features.sh`: die Beispiele und Gegenbeispiele aus R1, EC-1 bis EC-4.
- CHANGELOG 3.11.0.
- Erfüllt AC-1 und den Teil von AC-5 zu R1, R5 und R6.

### F-081b — Kopfblock: Datum und Status-Wort

- `features-index.sh`: `created` ≤ `done`, kein Status-Token als letztes Wort des Titels;
  Kopf des Skripts.
- Zone `index-head` in Template und Kit und MANIFEST § Features: beide Regeln.
- `features.sh`: die Beispiele und Gegenbeispiele aus R2 und R3.
- CHANGELOG 3.11.0.
- Erfüllt AC-2, AC-3 und den Teil von AC-5 zu R2 und R3.

### F-081c — H1 aus dem Titel

- `features-index.sh`: `check` meldet eine abweichende oder fehlende H1, `write`
  gleicht sie an; Kopf des Skripts.
- Zone `index-head` in Template und Kit und MANIFEST § Features: die H1 ist abgeleitet.
- `features.sh`: die Beispiele aus R4, EC-5 bis EC-10 und eine Gegenprobe, dass
  `write` bei einem kaputten Kopfblock nichts schreibt.
- CHANGELOG 3.11.0 mit dem Hinweis für bestehende Projekte (EC-11).
- Erfüllt AC-4 und den Rest von AC-5: `just check-all`, `just version-rule`.

## Verlauf

### F-081a — fertig 2026-12-02

**Umgesetzt:**

- `features-index.sh`:
  - `order_end_line` bestimmt das Ende der Reihenfolge: die zweite `##`-Überschrift nach
    der Zone `index-head`, sonst die Startmarke. Nur bis dorthin sammelt `link_line`
    Nummern für die Prüfung; verlinkt wird wie bisher bis zur Startmarke.
  - `entries_end` liest in einer Zeile, die einen Punkt beginnt, die Nummern ganz vorn:
    bar oder verlinkt, verbunden durch Leerzeichen, `→`, `->`, Komma oder `/`, mit `*`
    und `_` dazwischen. Ein Teilschritt wie `F-001a` beendet sie. `link_line` zählt eine
    Nummer als Eintrag, wenn sie in diesem Bereich beginnt.
  - Ein Eintrag braucht eine Datei und einen offenen Status, eine Erwähnung nur eine
    Datei; die Meldung sagt `names` oder `mentions`. Ein fehlender Link nach der
    Reihenfolge heißt „in a section after the recommended order“.
  - Der Kopf des Skripts beschreibt Reihenfolge, Einträge und Erwähnungen.
- Zone `index-head` in Template und Kit, MANIFEST § Features: Einträge, Erwähnungen,
  Ende der Reihenfolge, eigene Abschnitte danach, ein Punkt je Zeile.
- `features/INDEX.md` des Kits: die Reihenfolge ein Punkt je Zeile, nach Freigabe; ohne
  Zeilenumbrüche Wort für Wort gleich, der Rest der Datei unverändert.
- `tests/template-sync/features.sh`: neue Fälle für Einträge und Erwähnungen, einen
  Abschnitt nach der Reihenfolge samt fehlendem Link, eine fehlende Überschrift, fette,
  verlinkte und verbundene Einträge, Verbindungen ohne Leerzeichen. Der alte Fall mit
  einer erledigten Nummer in der Begründung prüft jetzt einen erledigten Eintrag.
- CHANGELOG 3.11.0: ein Punkt unter `### Template` und ein Hinweis für bestehende
  Projekte.
- Belege:
  - Gruppe `features`: 213 Prüfungen, 0 Fehler; `just check` mit allen Gruppen grün
    (6.459 Prüfungen).
  - Gegenproben, je eine Zeile des Skripts verfälscht: jede Nummer als Eintrag, keine
    Nummer als Eintrag, kein Ende an einer Überschrift, keine Meldung für Erwähnungen,
    `*` und `_` nicht übersprungen, keine Verbindung ohne Leerzeichen, die alte Meldung
    für fehlende Links. Jede macht die Gruppe rot, mit 3 bis 18 Fehlern.

**Entscheidungen:**

- Ob eine Nummer ein Eintrag ist, entscheidet allein ihre Stelle am Anfang des Punkts.
  Direkt nach einer Nummer verbinden `/` und `->` zur nächsten, obwohl beide eine Nummer
  sonst „ankleben“; solche Nummern bleiben unverlinkt, werden aber geprüft.
- In eigenen Abschnitten nach der Reihenfolge prüft `check` weiter die Links, die
  `write` setzt, aber nicht die Nummern.

**Abweichung vom Plan:** keine.

**Funde:**

- Selbst-Review: Ein Apostroph in einem Kommentar hätte das awk-Programm zerbrochen,
  das in der Shell zwischen einfachen Anführungszeichen steht; entfernt.
- Unabhängiges Review, drei Befunde, alle am Code bestätigt und behoben:
  1. `F-001/F-002` und `F-001->F-002` ohne Leerzeichen zählten nur als Erwähnungen; ein
     erledigtes F-001 dort fiel nicht mehr auf. Jetzt verbinden `/` und `->` direkt nach
     einer Nummer; ein Fall prüft beide Formen.
  2. Der CHANGELOG nannte eine Nummer ohne Datei in einer Begründung als neuen Fund;
     das prüfte schon der alte Code. Der Satz ist weg.
  3. Ein fehlender Link in einem Abschnitt nach der Reihenfolge wurde als „in the
     recommended order“ gemeldet. Die Meldung nennt jetzt den Abschnitt, ein Fall prüft
     sie; Kommentar und CHANGELOG sagen, dass dort nur die Nummern nicht geprüft werden.
- Offen bis F-081c: AC-5 braucht am Ende noch `just check-all` und `just version-rule`.

### F-081b — fertig 2026-12-02

**Umgesetzt:**

- `features-index.sh`, `check_feature`:
  - `done` vor `created` ist ein Fehler im Kopfblock und nennt beide Daten; Daten der
    Form JJJJ-MM-TT vergleicht das Skript als Text.
  - Vom Titel nimmt es das letzte Wort, entfernt runde und eckige Klammern davor und
    dahinter und meldet es, wenn es eins der sechs Status-Tokens ist — nur in
    Großbuchstaben, wie die Schlüssel von `valid_status`.
  - Beide Fehler halten `write` an wie jeder andere im Kopfblock.
- Feldbeschreibung im Kopf des Skripts, Titelregel und Status-Absatz in der Zone
  `index-head` von Template und Kit (nach Freigabe), Felder-Tabelle in MANIFEST
  § Features.
- `tests/template-sync/features.sh`: Fälle zu R2 und R3; zu den Gegenbeispielen der
  Spezifikation kommt „Mark the import as done“.
- CHANGELOG 3.11.0: ein Unterpunkt unter `### Template` und ein Hinweis für bestehende
  Projekte.
- Belege:
  - Gruppe `features`: 240 Prüfungen, 0 Fehler; `just check` mit allen Gruppen grün
    (6.486 Prüfungen).
  - Gegenproben, je eine Zeile verfälscht: keine Datumsprüfung, derselbe Tag als Fehler,
    keine Klammern entfernt, ohne Rücksicht auf Groß- und Kleinschreibung, erstes statt
    letztes Wort. Jede macht die Gruppe rot, mit 6 bis 39 Fehlern; die Prüfung ohne
    Rücksicht auf die Schreibweise trifft auch den alten Testtitel „Later done“.

**Entscheidungen:**

- Die Datumsregel steht im Kopf des Index im Status-Absatz, weil es dort keinen eigenen
  Punkt für Daten gibt.

**Abweichung vom Plan:** Ein Gegenbeispiel mehr: „Mark the import as done“ endet auf ein
kleingeschriebenes „done“. Ohne es fiele eine Prüfung ohne Rücksicht auf die Schreibweise
nicht auf, denn die drei Gegenbeispiele der Spezifikation enden auf andere Wörter.

**Funde:**

- Selbst-Review: Die Hilfsvariable `last` ist lokal angelegt; im awk-Programm steht kein
  Apostroph.
- Unabhängiges Review, ein Befund, am Kommentar bestätigt und behoben: Er begründete
  „in step-done“ mit der Großschreibung; dort zählt aber, dass nur das ganze letzte Wort
  geprüft wird. Jetzt nennt er beide Gründe. Testkommentar, CHANGELOG und Spezifikation
  sagten es schon richtig.
- Offen bis F-081c: AC-5 braucht am Ende noch `just check-all` und `just version-rule`.

### F-081c — fertig 2026-12-02

**Umgesetzt:**

- `features-index.sh`:
  - `header_line` merkt sich die erste nicht leere Zeile nach dem Kopfblock (Zustand 4)
    und ob Kopfblock-Ende und H1 auf CR enden.
  - `wanted_h1` und `h1_differs`: Die H1 muss `# <id> — <title>` lauten; beginnt die Zeile
    nicht mit `# `, fehlt sie. `check` meldet beides.
  - `write_h1` schreibt eine Datei neu: Es ersetzt die H1 oder setzt sie mit Leerzeile
    hinter den Kopfblock, kopiert jede andere Zeile und prüft `close()`. `write` listet
    die neuen Dateien; die Shell legt je eine Kopie des Ziels mit `cp -p` an, schreibt
    hinein und ersetzt das Ziel mit `mv` in einem Schritt.
  - Auch das Schreiben von `INDEX.md` prüft jetzt `close()`.
  - Usage-Zeile und Kopf des Skripts nennen die H1.
- Titelregel im Kopf des Index (Template und Kit, nach Freigabe), MANIFEST § Features
  (Abschnitte und Skript), Kommentar zu `features-index` in den justfiles von Kit,
  Core-Template und den vier Modulen.
- `tests/template-sync/features.sh`: Hilfsfunktion `fx_body` und Fälle für eine H1, die
  abweicht, fehlt, einen Doppelpunkt oder ein Leerzeichen am Ende hat, CR-Zeilenenden,
  eine Datei, die nach dem Kopfblock endet, eine `#`-Zeile im Codeblock, `|` im Titel,
  Dateirechte, keine Zwischendatei, zweites `write`, kaputter Kopfblock.
- CHANGELOG 3.11.0: ein Unterpunkt unter `### Template` und ein Hinweis für bestehende
  Projekte.
- Belege:
  - Gruppe `features`: 318 Prüfungen, 0 Fehler; `just check-all`: 6.564 Prüfungen,
    0 Fehler; `just version-rule`: OK. Im Kit ändert `write` keine Datei, alle 102 H1
    stimmten schon.
  - Gegenproben, je eine Stelle verfälscht: keine H1-Prüfung, H1 nie ersetzt, ohne CR,
    ohne Leerzeile vor folgendem Text, erste `#`-Zeile statt erster nicht leerer Zeile,
    ohne `cp -p`. Jede macht die Gruppe rot, mit 3 bis 39 Fehlern.

**Entscheidungen:**

- Das Hauptprogramm schreibt die neuen Dateien selbst, statt den Titel über die Umgebung
  an ein zweites awk zu geben: Es kennt den Titel schon, und ein Backslash darin bleibt
  so ohnehin, wie er ist.
- Eine Datei wird über eine Kopie des Ziels und `mv` ersetzt, nicht mit `cat` überschrieben
  wie `INDEX.md`: Nur so bleibt nie eine halbe Datei (EC-9); `cp -p` hält die
  Dateirechte.
- Fehlt einer Datei der Zeilenumbruch am Ende, bekommt sie beim Angleichen einen. awk
  erkennt ein fehlendes letztes Zeilenende nicht portabel, und Dateien aus den Skills
  enden immer mit einem; Kopf des Skripts, MANIFEST und CHANGELOG sagen das.

**Abweichung vom Plan:** zwei Fälle mehr als geplant — ein Codeblock mit `#`-Zeile in
einer Datei ohne H1, ohne den die falsche Regel „erste `#`-Zeile“ unbemerkt bliebe, und
die Dateirechte.

**Funde:**

- Selbst-Review: zwei Belege für AC-4 fehlten wörtlich — „up to date“ beim zweiten
  `write` und `INDEX.md` unverändert bei kaputtem Kopfblock im selben Projekt; ergänzt.
- Unabhängiges Review, sechs Befunde, alle am Code bestätigt und behoben:
  1. Fehlt der Zeilenumbruch am Dateiende, kommt einer dazu; Texte versprachen
     „jede andere Zeile wie sie ist“. Sie nennen die Ausnahme jetzt, auch für das alte
     Schreiben von `INDEX.md`.
  2. `close()` wurde nicht geprüft; ein Schreibfehler am Ende hätte eine abgeschnittene
     Datei übernommen. Jetzt prüfen die H1-Dateien, ihre Liste und `INDEX.md` den
     Rückgabewert. Den Fehlerweg kann der Test nicht nachstellen, auf macOS fehlt
     `/dev/full`.
  3. Der Kommentar an `h1_differs` sprach von „ohne Funde“; die Bedingung ist eine
     gültige `id` und ein Titel.
  4. Die Usage-Zeile und die Rezept-Kommentare zu `features-index` nannten nur die
     Tabelle; jetzt auch die H1, in sechs justfiles.
  5. MANIFEST nannte das Skript den einzigen Schreiber der H1; auch `/add-feature` und
     die Migration schreiben sie.
  6. `fx_body` gab ohne Zeilen 1 zurück; die Bedingung ist jetzt ein `if`.
