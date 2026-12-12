---
id: F-119
title: Importgruppen in Go-Projekten vom Gate prüfen lassen
type: feature
status: BACKLOG
size:
created: 2026-12-12
done:
depends-on:
superseded-by:
---

# F-119 — Importgruppen in Go-Projekten vom Gate prüfen lassen

## Erfassung

**Problem:** Das Fragment `go-lang` verlangt Importe in drei Gruppen: Standardbibliothek,
fremde, eigene Pakete. Die Config des Moduls go schaltet nur gofmt und goimports ein, und
beide übersehen einen eigenen Import zwischen den fremden. In einem Downstream-Projekt
waren so 61 von 66 betroffenen Dateien falsch gruppiert, bei grünem `just check`.

**Ziel:** Als Nutzer eines Go-Projekts möchte ich, dass `just check` falsch gruppierte
Importe meldet und `just format` sie behebt, damit die Regel ohne Reviewer gilt.

**Lösungsskizze:**
- Mitgebrachte Option: den Formatierer gci zusätzlich einschalten, mit den Abschnitten
  `standard`, `default` und `localmodule`. Er steckt schon in golangci-lint und liest den
  Modulpfad aus der `go.mod`; die Config braucht keinen Platzhalter.
- Die Texte des Moduls go nennen gci; `go-lang` bleibt, es gilt für jede Toolchain.
- Der CHANGELOG sagt, dass `just check` nach dem Abgleich rot sein kann, bis `just format`
  einmal lief, und rät, das Umformatieren einzeln und vor der neuen Config zu committen.
- Verworfen im Projekt: goimports mit `local-prefixes`. Es braucht den Modulpfad in der
  Config und gruppiert ohne Meldung nicht mehr, wenn er sich ändert.

**Abhängigkeiten:** keine. Nah an F-118 (ändert dieselben Kommentare im justfile), F-085
(Gates in Bestandscodebasen) und F-076 (Go-Code in einem Unterordner).

**Noch zu analysieren:**
- Ohne `go.mod` im Startordner bricht golangci-lint mit `localmodule` ab. Vorschlag: eine
  Zeile in `MODULE.md`.
- Umformatieren und `git blame`. Vorschlag: nur ein Hinweis auf `.git-blame-ignore-revs` im
  CHANGELOG. `blame.ignoreRevsFile` nicht empfehlen: `git blame` bricht dann in jedem
  Checkout ohne diese Datei ab.

**Material aus dem Vorschlag:** die Config, im Projekt im Einsatz.

```yaml
formatters:
  enable:
    - gofmt
    - goimports
    - gci
  settings:
    gci:
      sections:
        - standard
        - default
        - localmodule
```

Aus dem Projekt: Das Umformatieren änderte nur Importzeilen und Leerzeilen, und das
Ergebnis besteht auch unter der alten Config. Erzeugte Dateien werden übersprungen.
Nachgestellt am 2026-12-12 mit golangci-lint 2.16.0 und der Config des Templates: Der
falsche Import bleibt heute unbemerkt. Mit gci wird er gemeldet und behoben, und ein zweiter
Durchgang ändert nichts.
