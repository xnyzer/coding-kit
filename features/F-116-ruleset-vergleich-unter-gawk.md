---
id: F-116
title: Ruleset-Vergleich in repo-protection.sh unter gawk reparieren
type: fix
status: BACKLOG
size:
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
- Korrektur als 3.17.1; 3.17.0 bleibt als unveränderliches Release stehen.

**Abhängigkeiten:** keine. Berührt F-114 (DONE) und F-090 (CI-Lauf nach dem Push).

**Noch zu analysieren:**
- Ob andere awk-Programme der Skripte weitere in gawk reservierte Namen nutzen.
- Ob der Release-Ablauf erst taggt, wenn die CI auf `main` grün ist: Der Fehler ging mit
  3.17.0 hinaus, weil CI und Release-Workflow gleichzeitig nach dem Push liefen.
