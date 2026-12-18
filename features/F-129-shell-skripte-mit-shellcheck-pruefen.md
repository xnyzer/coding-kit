---
id: F-129
title: Shell-Skripte des Projekts in just check mit shellcheck prüfen
type: feature
status: BACKLOG
size:
created: 2026-12-18
done:
depends-on:
superseded-by:
---

# F-129 — Shell-Skripte des Projekts in just check mit shellcheck prüfen

## Erfassung

**Problem:** Das Template pinnt shellcheck und lässt es über actionlint die `run:`-Schritte
der Workflows prüfen, aber nichts prüft die Shell-Skripte unter `scripts/`, von denen das
Template die meisten selbst liefert. Ein Fehler beim Quoting oder bei Exit-Codes zeigt sich
erst, wenn das Skript läuft. Ein Downstream-Projekt hat die Prüfung selbst eingebaut und
dafür drei Regeln für die Kit-Skripte ausnehmen müssen, weil sie dort Fehlalarme geben.

**Ziel:** Als Nutzer möchte ich, dass `just check` jedes Projekts die Skripte unter
`scripts/` mit shellcheck in voller Stufe prüft und die Skripte des Templates dabei sauber
durchlaufen, damit Fehler in Skripten vor dem Commit auffallen und kein Projekt eigene
Ausnahmen für Kit-Dateien pflegen muss.

**Lösungsskizze:**
- `check` im core-justfile und in jedem Modul, das `scripts/workflow-lint.sh` aufruft,
  prüft zusätzlich `scripts/*.sh` mit shellcheck auf der Standard-Stufe; MANIFEST
  § Module contract nennt es neben der Prüfung der Workflows.
- Nicht die Stufe `warning`: Sie lässt SC2086 aus (Variable ohne Anführungszeichen, Stufe
  `info`), den häufigsten Fehler.
- Die drei Fehlalarme in den Skripten des Templates bekommen je eine Zeile
  `# shellcheck disable=…` mit Grund: `features-index.sh` (SC2016, das awk-Programm steht
  absichtlich in einfachen Anführungszeichen), `notices.sh` im Modul go (SC1003,
  `tr '\\' /` meint einen Backslash), `privacy-lint.sh` (SC2094, die Datei wird nur
  gelesen).
- Option: ein Skript `scripts/shell-lint.sh` nach dem Vorbild von `workflow-lint.sh`, das
  bei fehlendem shellcheck auf `mise install` verweist.
- Template-Inhalt: MANIFEST im selben Commit, CHANGELOG mit `### Template`. Danach kann
  das Projekt seine Ausnahme streichen; der Abgleich bietet die neue Zeile in `check` an.

**Abhängigkeiten:** keine.

**Noch zu analysieren:**
- shellcheck steht in der core-`mise.toml` nur im Block für den Host `github`, weil es
  dort actionlint dient; für die Skripte braucht es jeder Host.
- Ob Shell-Skripte außerhalb von `scripts/` dazugehören; im Template gibt es heute keine.
- Ob das Kit-Repo dabei auch seine eigenen Skripte prüft (Plugin-Skripte, Hook,
  `scripts/` des Repos); sie laufen heute ohne shellcheck.
- Wie der Abgleich die neue Zeile anbietet, wenn `check` eines Projekts schon eine eigene
  shellcheck-Zeile hat.
