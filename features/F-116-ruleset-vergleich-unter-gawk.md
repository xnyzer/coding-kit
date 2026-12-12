---
id: F-116
title: Ruleset-Vergleich in repo-protection.sh unter gawk reparieren
type: fix
status: DONE
size: S
created: 2026-12-12
done: 2026-12-12
depends-on:
superseded-by:
---

# F-116 — Ruleset-Vergleich in repo-protection.sh unter gawk reparieren

## Erfassung

**Problem:** `repo-protection.sh` aus 3.17.0 (F-114) vergleicht die Rulesets eines Repos
mit awk und übergibt dabei eine Variable namens `include`. In gawk ist der Name
reserviert; gawk bricht mit „cannot use gawk builtin `include' as variable name“ ab. Das
Skript wertet den Abbruch nicht aus: Der leere Vergleich gilt als „keine Abweichung“,
`check` meldet ein abgeschaltetes oder verändertes Ruleset als `active`, und `apply`
stellt es nicht wieder her — der Schutz versagt still. Betroffen sind Rechner, auf denen
awk gawk ist (etwa Fedora, Arch, die Ubuntu-Runner der CI), nicht macOS und mawk.

**Ziel:**
- Ist: Unter gawk meldet `check` ein Ruleset mit abweichender Durchsetzung, Ausnahmen,
  Mustern oder Regeln als `active`; die CI auf `main` ist seit 3.17.0 rot (8 Prüfungen
  der Gruppe `protection` unter gawk).
- Soll: Unter jedem awk meldet `check` die Abweichung wie unter mawk; scheitert awk beim
  Vergleich oder beim Erzeugen eines Rulesets, endet das Skript mit Exit 1, statt etwas
  anzunehmen.
- Reproduzieren: `sh tests/template-sync/run.sh protection` mit installiertem gawk — der
  Durchgang `protection/dash/gawk` ist rot.

**Lösungsskizze:**
- Die awk-Variable umbenennen, etwa in `pattern`; in einem Container mit gawk macht das
  alle Prüfungen grün.
- Den Exit-Code von awk beim Vergleich und beim Erzeugen der Ruleset-Bodies prüfen.
- Der Release-Ablauf des Kits prüft vor dem Push lokal mit `just check-all` unter mawk
  und gawk, im selben Umfang wie die CI.
- Korrektur als 3.17.1; 3.17.0 bleibt als unveränderliches Release stehen.

**Abhängigkeiten:** keine. Berührt F-114 (DONE) und F-090 (CI-Lauf nach dem Push).

**Noch zu analysieren:** In der Spezifikation geklärt (EC-1, AC-3).

## Spezifikation

**Abnahmekriterien:**

- [x] AC-1 — Gegeben gawk als awk, wenn `repo-protection.sh check` ein eigenes Ruleset
  mit abweichender Durchsetzung, Ausnahmen, Muster oder Regeln liest, dann meldet es
  `differs` mit denselben Aspekten wie unter mawk und dem macOS-awk, und `apply` stellt
  es wieder her. Negativfall: Ein Ruleset im Sollstand bleibt `active`. Die Testgruppe
  `protection` ist unter allen drei awks grün. — belegt: Testgruppe `protection` unter
  dem macOS-awk, mawk und gawk grün (376 Prüfungen); mit dem alten Namen `include` ist
  der gawk-Durchgang rot (Sabotage).
- [x] AC-2 — Gegeben awk scheitert beim Vergleich eines Rulesets oder beim Erzeugen
  seines Bodys, wenn `check` oder `apply` läuft, dann endet das Skript mit Exit 1 und
  einer Meldung. Negativfall: Es meldet dabei kein `active`, und `apply` schreibt nichts.
  — belegt: sieben neue Prüfungen je Durchgang mit einem Stellvertreter-awk (Exit 1,
  Meldung, kein `active`, kein Schreibaufruf); ohne die Prüfung beim Vergleich sind genau
  dessen 5 Fälle rot, ohne die beim Erzeugen genau dessen 2 (Sabotage).
- [x] AC-3 — Gegeben der Release-Ablauf in der `CLAUDE.md`, dann läuft vor dem
  Release-Commit `just check-all` mit installiertem mawk und gawk — derselbe Umfang wie
  die CI —, und erst danach folgen Commit, Tag und Push; nach dem Push prüft er
  Release-Lauf und CI auf `main`. Negativfall: Fehlt mawk oder gawk oder ist
  `just check-all` rot, hält der Ablauf vor dem Release-Commit an. — belegt: Schritte 1
  und 5 des Release-Ablaufs in der `CLAUDE.md`; README und `docs/skill-authoring.md`
  nennen mawk und gawk; `just check-all` lief lokal mit beiden grün. Angewandt beim
  Release 3.17.1.
- [x] AC-4 — Gegeben die Versionsregel, dann steht die Korrektur unter 3.17.1
  („— unveröffentlicht“, ohne `### Template`), `just version-rule --since origin/main`
  und `just check` sind grün. — belegt: `plugin.json` 3.17.1, CHANGELOG-Abschnitt 3.17.1
  „— unveröffentlicht“ ohne `### Template`; `just version-rule --since origin/main` OK;
  `just check` grün (11932 Prüfungen mit gawk-Durchgang).

**Randfälle:**

- EC-1 — Andere awk-Programme der Skripte → keine weiteren in gawk reservierten Namen:
  Die ganze Testsuite läuft lokal mit gawk-Durchgang grün bis auf die Gruppe
  `protection`, und eine Suche nach `-v` mit reservierten Namen findet nur diese Stelle.
- EC-2 — gawk fehlt auf dem Rechner → die Tests laufen wie bisher ohne gawk-Durchgang;
  die CI prüft gawk.

**Nicht-Ziele:**

- Den Vergleich ohne awk in reiner Shell schreiben.
- Eine Prüfung im Validator gegen gawk-reservierte Namen — die Tests unter gawk decken
  das ab.
- Eine Regel für alle Projekte, nach jedem Push die CI abzuwarten (→ F-090).

**Tests:**

- AC-1: Testgruppe `protection` unter dem macOS-awk, mawk und gawk; Sabotage: der alte
  Name `include` macht den gawk-Durchgang rot.
- AC-2: neue Fälle mit einem awk, das beim Vergleich bzw. beim Body scheitert: Exit 1,
  kein `active`, kein Schreibaufruf; per Sabotage bewiesen.
- AC-3: manuell — Diff des Release-Ablaufs; angewendet beim Release 3.17.1.
- AC-4: `just version-rule --since origin/main`, `just check`.

**Einbettung:** Berührt `plugins/coding-kit/scripts/repo-protection.sh`,
`tests/template-sync/protection.sh`, `plugin.json`, den CHANGELOG und den Release-Ablauf
der `CLAUDE.md`. Die Skills rufen das Skript unverändert auf. F-090 bleibt eigenständig.

**Offene Fragen:** keine.

**Entscheidungen:**

- 2026-12-12 — Die Variable heißt `pattern`; ein Fehler von awk im Vergleich oder beim
  Body beendet das Skript mit Exit 1, statt still „keine Abweichung“ anzunehmen.
- 2026-12-12 — Der Release-Ablauf des Kits pusht den Tag erst nach grüner CI auf `main`.
  So geht ein Fehler, den nur die CI findet, nicht mehr mit einem unveränderlichen
  Release hinaus. — ersetzt durch die Entscheidung unten
- 2026-12-12 — Statt den Tag erst nach grüner CI zu pushen, prüft der Release-Ablauf
  vorher lokal mit `just check-all` unter mawk und gawk. Grund: Der Marketplace
  installiert aus `main`, ein zurückgehaltener Tag schützt die Nutzer nicht; und bei
  roter CI verlangte die Versionsregel die nächste Patch-Version, sodass die Version nie
  ein Release bekäme. Empfehlung und Wahl des Nutzers.

## Plan

**Größe:** S — ein Skript mit seiner Testgruppe, dazu Version, CHANGELOG und ein Absatz
im Release-Ablauf; die Lösung ist im Container schon erprobt.

**Ansatz:**

- `repo-protection.sh`: Die awk-Variable `include` heißt `pattern`; `compare` und das
  Erzeugen der Ruleset-Bodies enden bei einem Fehler von awk mit Exit 1; der
  Kopfkommentar nennt das bei Exit 1.
- `tests/template-sync/protection.sh`: Fälle mit einem awk, das beim Vergleich bzw.
  beim Body scheitert — ein Stellvertreter, der nur diese Programme abbricht und sonst
  das awk des Durchgangs aufruft.
- `plugin.json` 3.17.1, CHANGELOG-Abschnitt 3.17.1 „— unveröffentlicht“.
- `CLAUDE.md`, Release-Ablauf: Schritt 1 lässt `just check-all` mit mawk und gawk
  laufen, bevor etwas entsteht oder gepusht wird; nach dem Push prüft er Release-Lauf
  und CI auf `main`.
- Erfüllt AC-1 bis AC-4.

**Erkennung:** entfällt — keine neuen Frameworks, Dependencies, Sprachen oder
Toolchains. **Neue Endpunkte, Config, Dependencies:** keine.

## Verlauf

### F-116 — fertig 2026-12-12

**Umgesetzt:** In `repo-protection.sh` heißt die awk-Variable des Ruleset-Vergleichs
`pattern` statt `include`, das gawk reserviert. Scheitert awk beim Vergleich oder beim
Erzeugen der Regeln eines Rulesets, endet das Skript mit Exit 1 und einer Meldung. Neue
Fälle in `tests/template-sync/protection.sh` lassen über ein Stellvertreter-awk genau
diese Stellen scheitern. Der Release-Ablauf der `CLAUDE.md` lässt vor dem Release-Commit
`just check-all` mit mawk und gawk laufen und prüft nach dem Push auch die CI auf `main`.
README und `docs/skill-authoring.md` empfehlen mawk und gawk. Version 3.17.1, CHANGELOG.

**Entscheidungen:**
- AC-3 geändert (Entscheidungen der Spezifikation): lokal vorher prüfen, statt den Tag
  erst nach grüner CI zu pushen.
- gawk ist jetzt lokal installiert; die Testsuite läuft damit wie die CI unter drei
  awks.

**Abweichung vom Plan:** README und `docs/skill-authoring.md` kamen dazu, weil beide gawk
als optional führten.

**Funde:** Eine erste Sabotage beim Vergleich ließ eine `fail`-Zeile stehen und bewies
nichts; sie wurde genau wiederholt. Das unabhängige Review fand zwei Befunde. AC-3 wich
vom gebauten Ablauf ab: verworfen mit Verweis auf die Entscheidung im Gespräch, die jetzt
in der Datei steht. Der Kommentar zum Stellvertreter-awk verschwieg, dass sein Text ein
Shell-Muster ist: behoben. Keine neuen Aufgaben.
