---
id: F-111
title: Den Render des Templates überall render statt soll nennen
type: change
status: BACKLOG
size:
created: 2026-12-10
done:
depends-on: F-108
superseded-by:
---

# F-111 — Den Render des Templates überall render statt soll nennen

## Erfassung

**Problem:** Das Template, ausgefüllt mit den Antworten eines Projekts, heißt im Kit
„soll“: `<tmp>/soll` in update-conventions, choose-stack und new-project, das Argument
`SOLL` im Skript und in den Tests. F-108 benennt den Ordner des Vergleichs in `render/`
um, weil er im Projekt liegt; danach hat dieselbe Sache zwei Namen.

**Ziel:** Ein Name für den Render, überall `render` — Pfade, Argument, Variable, Tests.
Gleich bleiben muss das Verhalten: Befehle, Optionen und Ausgaben ändern nur den Namen.
Außerhalb des Vergleichs behalten die Dateien des Renders ihre echten Namen (`merge`
findet sie über den Zielpfad); die Endung `.render` bleibt dem Vergleich.

**Lösungsskizze:**
- `<tmp>/soll` → `<tmp>/render` in den Skills update-conventions, choose-stack und
  new-project.
- Im Skript das Argument `SOLL` in Kopfkommentar und Usage und die Variable im Code
  umbenennen.
- Die Tests nachziehen, vor allem `tests/template-sync/sync.sh` und `hook.sh`.
- Abgeschlossene Feature-Dateien und der CHANGELOG bleiben: Sie sind Geschichte.

**Abhängigkeiten:** F-108 (benennt den Ordner des Vergleichs zuerst um).

**Noch zu analysieren:**
- Welcher Name für die Variable im Skript, ohne Verwechslung mit dem Befehl `render`?
- Nennen README oder `docs/` den Begriff, oder steht er nur in Skills, Skript und Tests?
