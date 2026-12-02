---
id: F-103
title: Hook-Test unter dash lauffähig machen
type: fix
status: DONE
size: S
created: 2026-12-03
done: 2026-12-03
depends-on:
superseded-by:
---

# F-103 — Hook-Test unter dash lauffähig machen

## Erfassung

**Problem:** Seit dem Push von 3.11.0 ist die CI auf main rot: Die Gruppe `hook` endet in
allen drei Durchläufen ohne Ergebnis. Der Fall „schreibgeschütztes Git-Verzeichnis“ aus
F-080a prüft mit `{ : > …/probe; } 2> /dev/null`, ob das Verzeichnis gesperrt ist;
scheitert die Umleitung eines speziellen Builtins wie `:`, beendet dash die ganze Shell.

**Ziel:**
- **Ist:** In der CI laufen die Testfälle in dash (`sh` auf Ubuntu). Der Job bricht nach
  dem Sperren ab, `.git` bleibt schreibgeschützt, und das Aufräumen scheitert. Lokal
  laufen sie in bash (`sh` auf macOS), dort fällt es nicht auf.
- **Soll:** Die Gruppe `hook` läuft unter dash und bash durch; die CI auf main ist wieder
  grün.
- **Reproduzieren:** `dash tests/template-sync/run.sh hook` als normaler Benutzer, nicht
  als root.

**Lösungsskizze:**
- Die Probe nutzt `touch` statt `: >`, ein Kommentar sagt warum. Schon gebaut: unter dash
  lokal und im Ubuntu-Container grün; der alte Stand bricht dort wie in der CI ab.

**Abhängigkeiten:** keine; die Probe stammt aus F-080a.

**Noch zu analysieren:**
- Die Testfälle selbst laufen in der Shell, die `run.sh` startet (macOS: bash, Ubuntu:
  dash); nur die geprüften Skripte laufen unter `$SH`. Ein Fehler, den nur eine Shell
  zeigt, fällt lokal deshalb nicht auf. Ob `run.sh` die Fälle in jeder Shell des
  Durchlaufs ausführen soll, ist eine eigene Frage; sein Kopf („Every case runs under
  dash and bash“) beschreibt das ungenau.

## Spezifikation

### Abnahmekriterien

- [x] AC-1 — Gegeben die Gruppe `hook` als normaler Benutzer, wenn `run.sh` unter dash
  läuft (`dash tests/template-sync/run.sh hook`, wie `sh` auf Ubuntu), dann endet jeder
  Job mit Ergebnis und ohne Fehler, und der Fall „schreibgeschütztes Git-Verzeichnis“
  läuft. Negativ: Mit der alten Probe bricht der Job dort ab. — belegt:
  `dash tests/template-sync/run.sh hook workflow-lint render` lokal (1.869 Prüfungen)
  und die Gruppe `hook` im Ubuntu-Container als normaler Benutzer (174 Prüfungen), beide
  grün; der alte Stand bricht unter dash wie in der CI ab (Verlauf F-103).
- [x] AC-2 — Gegeben der Push der Korrektur, wenn die CI auf main läuft, dann ist sie grün.
  — belegt: CI-Lauf nach dem Push von 795dfb0 grün (7.002 Prüfungen; dash und bash, gawk
  und mawk).

### Randfälle

- EC-1 — Als root nimmt `chmod` das Schreibrecht nicht weg → die Probe gelingt, der Fall
  wird wie bisher übersprungen.

### Tests

- AC-1 → Lauf unter dash, lokal und im Ubuntu-Container als normaler Benutzer;
  Gegenprobe mit der alten Probe.
- AC-2 → der CI-Lauf nach dem Push.

### Entscheidungen

- 2026-12-03 — `touch` statt `( : > … )`: ein normales Programm, dessen Fehler keine
  Shell beendet, und leichter zu lesen.

## Plan

**Größe:** S — eine Zeile in einem Testfall, die Lösung liegt auf der Hand, betroffen ist
nur dieser Fall.

- Die Probe in `tests/template-sync/hook.sh` nutzt `touch`, ein Kommentar nennt den Grund.
- Kein Versionssprung: Tests gehören nicht zum Plugin-Inhalt (`just version-rule` OK).

## Verlauf

### F-103 — fertig 2026-12-03

**Umgesetzt:**

- Die Probe des Falls „schreibgeschütztes Git-Verzeichnis“ in
  `tests/template-sync/hook.sh` nutzt `touch` statt `{ : > …; }`; ein Kommentar nennt
  den Grund.
- Belege:
  - Ursache im Ubuntu-Container nachgestellt: dash endet bei der gescheiterten
    Umleitung von `:` mit Exit 2, auch in `{ … }`; bash, eine Subshell `( … )` und
    `touch` laufen weiter. Das dash auf macOS verhält sich genauso.
  - Mit der Korrektur: Gruppe `hook` im Ubuntu-Container als normaler Benutzer grün
    (174 Prüfungen); lokal unter dash die Gruppen `hook`, `workflow-lint` und `render`
    grün (1.869 Prüfungen); `just check` grün, `just version-rule --since origin/main`
    OK.
  - Gegenprobe: Der alte Stand bricht unter dash lokal wie in der CI ab und lässt ein
    schreibgeschütztes `.git` im Temp-Verzeichnis zurück (aufgeräumt).
  - CI auf main nach dem Push von 795dfb0: grün, 7.002 Prüfungen.

**Entscheidungen:**

- Zwei Commits: der Fix mit AC-1 jetzt, der Abschluss mit AC-2 nach dem grünen CI-Lauf —
  den Beleg für AC-2 gibt es erst nach dem Push.

**Abweichung vom Plan:** keine.

**Funde:**

- Warum es lokal grün war: Die Testfälle laufen in der Shell, die `run.sh` startet —
  `sh` ist auf macOS bash, auf Ubuntu dash; `$SH` gilt nur für die geprüften Skripte.
  Die Frage steht unter „Noch zu analysieren“.
- Unabhängiges Review: keine Befunde.
