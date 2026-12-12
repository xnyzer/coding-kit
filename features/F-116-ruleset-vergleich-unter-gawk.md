---
id: F-116
title: Ruleset-Vergleich in repo-protection.sh unter gawk reparieren
type: fix
status: PLANNED
size: S
created: 2026-12-12
done:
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
- Der Release-Ablauf des Kits pusht den Tag erst, wenn die CI auf `main` grün ist.
- Korrektur als 3.17.1; 3.17.0 bleibt als unveränderliches Release stehen.

**Abhängigkeiten:** keine. Berührt F-114 (DONE) und F-090 (CI-Lauf nach dem Push).

**Noch zu analysieren:** In der Spezifikation geklärt (EC-1, AC-3).

## Spezifikation

**Abnahmekriterien:**

- [ ] AC-1 — Gegeben gawk als awk, wenn `repo-protection.sh check` ein eigenes Ruleset
  mit abweichender Durchsetzung, Ausnahmen, Muster oder Regeln liest, dann meldet es
  `differs` mit denselben Aspekten wie unter mawk und dem macOS-awk, und `apply` stellt
  es wieder her. Negativfall: Ein Ruleset im Sollstand bleibt `active`. Die Testgruppe
  `protection` ist unter allen drei awks grün.
- [ ] AC-2 — Gegeben awk scheitert beim Vergleich eines Rulesets oder beim Erzeugen
  seines Bodys, wenn `check` oder `apply` läuft, dann endet das Skript mit Exit 1 und
  einer Meldung. Negativfall: Es meldet dabei kein `active`, und `apply` schreibt nichts.
- [ ] AC-3 — Gegeben der Release-Ablauf in der `CLAUDE.md`, dann pusht er zuerst `main`,
  wartet auf eine grüne CI und pusht erst danach den Tag. Negativfall: Ist die CI rot,
  bleibt der Tag lokal, bis die Ursache behoben ist.
- [ ] AC-4 — Gegeben die Versionsregel, dann steht die Korrektur unter 3.17.1
  („— unveröffentlicht“, ohne `### Template`), `just version-rule --since origin/main`
  und `just check` sind grün.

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
  Release hinaus.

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
- `CLAUDE.md`, Release-Ablauf: Schritt 3 pusht `main`, wartet auf die grüne CI und pusht
  erst dann den Tag.
- Erfüllt AC-1 bis AC-4.

**Erkennung:** entfällt — keine neuen Frameworks, Dependencies, Sprachen oder
Toolchains. **Neue Endpunkte, Config, Dependencies:** keine.
