---
id: F-119
title: Importgruppen in Go-Projekten vom Gate prüfen lassen
type: feature
status: DONE
size: S
created: 2026-12-12
done: 2026-12-12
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

## Spezifikation

**Abnahmekriterien:**

- [x] AC-1 — Gegeben ein Projekt mit dem Modul go und einem eigenen Import in der Gruppe der
  fremden oder der Standardbibliothek, wenn `just check` läuft, dann ist es rot und nennt
  Datei und Zeile; nach `just format` ist es grün, und ein zweites `just format` ändert
  nichts. Negativfall: Richtig gruppierter Code, die Startdateien des Moduls und erzeugte
  Dateien sind kein Fund.
  — belegt: echte Läufe in gerenderten Projekten (Host github und git): eigener Import
  zwischen den fremden und in der Standardbibliothek wird mit Datei und Zeile gemeldet,
  `just format` behebt ihn, ein zweiter Lauf ändert nichts; Startdateien und erzeugte Datei
  unberührt. Testgruppe `render`, per Sabotage bewiesen.
- [x] AC-2 — Gegeben Code, der mit der bisherigen Config grün ist, wenn `just format` mit der
  neuen läuft, dann ändern sich nur Importzeilen und Leerzeilen, jeder Kommentar bleibt bei
  seinem Import, und das Ergebnis besteht auch die bisherige Config. Das gilt für einen
  Modulpfad mit Domain (GitHub) und für den bloßen Projektnamen (Azure, ohne Git-Host).
  — belegt: dieselben Projekte, vorher grün: nur Importzeilen und Leerzeilen geändert,
  drei Kommentare an ihrem Platz, der Commit allein besteht mit der alten Config.
- [x] AC-3 — Gegeben ein Go-Projekt vor dem Abgleich auf 3.18.0, dann sagt der CHANGELOG unter
  `### Template`, dass `just check` rot sein kann, bis `just format` einmal lief, dass das
  Umformatieren ein eigener Commit vor der neuen Config sein soll und wie
  `.git-blame-ignore-revs` ihn aus `git blame` heraushält; `just version-rule --since
  origin/main` und `just check-all` sind grün.
  — belegt: CHANGELOG 3.18.0 gelesen, `git blame` mit und ohne die Datei nachgestellt;
  `just version-rule --since origin/main` und `just check-all` grün.

**Randfälle:**

- EC-1 — golangci-lint startet außerhalb des Go-Moduls, etwa im Root, wenn die `go.mod` nur
  in einem Unterordner liegt → es bricht mit einer Meldung ab, auch beim Formatieren. Die
  Rezepte laufen im Root; `MODULE.md` und der CHANGELOG nennen die Bedingung.
- EC-2 — Neuer, unsortierter Code mit Kommentaren an den Importen → goimports kann einen
  Kommentar an eine andere Importzeile schieben. Das tut es schon heute; gci ändert daran
  nichts.

**Nicht-Ziele:**

- goimports ersetzen: Es ergänzt fehlende und entfernt ungenutzte Importe, gci nicht.
- Go-Code in Unterordnern oder mehrere Go-Module (→ F-076).
- Eine `.git-blame-ignore-revs` im Template.

**Tests:**

- AC-1, AC-2: echter Lauf in zwei gerenderten Projekten (Host github und git); dazu in der
  Gruppe `render` die Config: gci eingeschaltet, die drei Abschnitte in dieser Reihenfolge.
- AC-3: CHANGELOG gelesen; `just version-rule --since origin/main`, `just check-all`.

**Einbettung:** Berührt im Modul go `.golangci.yml`, `CODING-STANDARDS.part.md`, `MODULE.md`
und einen Kommentar im justfile, dazu `modules/README.md`, die Tests und den CHANGELOG. Das
Fragment `go-lang` bleibt: Es nennt die Regel für jede Toolchain. Der Pre-Commit-Hook und die
CI lesen dieselbe Config.

**Offene Fragen:** keine.

**Entscheidungen:**

- 2026-12-12 — gci läuft neben goimports, nicht statt dessen. Grund: Ohne goimports ergänzt
  `just format` fehlende Importe nicht mehr (ausprobiert).
- 2026-12-12 — Ein Hinweis zu `git blame` nur im CHANGELOG. Grund: Er betrifft einen einzigen
  Commit je Projekt.

## Plan

**Größe:** S — wenige Zeilen Config, sonst Text; die Lösung ist erprobt. Das Gate kann in
Go-Projekten rot werden, ein `just format` behebt es.

**Ansatz:**

- `modules/go/files/.golangci.yml`: gci einschalten, Abschnitte `standard`, `default`,
  `localmodule`; ein Kommentar sagt, woher der Modulpfad kommt.
- `CODING-STANDARDS.part.md`, `MODULE.md`, `modules/README.md` und der Kommentar über
  `format` im justfile nennen gci; `MODULE.md` zusätzlich EC-1.
- `tests/template-sync/render.sh`: die Config wie oben; per Sabotage bewiesen.
- CHANGELOG 3.18.0: ein Punkt unter `### Template` nach AC-3.
- Erfüllt AC-1 bis AC-3.

**Erkennung:** entfällt — gci steckt in golangci-lint, das Modul go hat es schon.
**Neue Endpunkte, Config, Dependencies:** keine.

## Verlauf

### F-119 — fertig 2026-12-12

**Umgesetzt:** Die `.golangci.yml` des Moduls go schaltet gci mit den Abschnitten
`standard`, `default` und `localmodule` ein. `just check` meldet damit falsch gruppierte
Importe, `just format` behebt sie. Das Fragment des Moduls, `MODULE.md`, `modules/README.md`
und das justfile nennen gci. Der CHANGELOG 3.18.0 beschreibt, was nach dem Abgleich zu tun
ist. Ein Test in der Gruppe `render` hält die Config fest.

**Entscheidungen:** keine neuen.

**Abweichung vom Plan:** keine.

**Funde:** Bei einem Modulnamen ohne Domain (Azure, ohne Git-Host) ließ die alte Config einen
eigenen Import auch in der Gruppe der Standardbibliothek durchgehen. Das unabhängige Review
fand drei Punkte, alle bestätigt und behoben: ein missverständlicher Satz im CHANGELOG, eine
falsche Angabe, wo golangci-lint starten muss, und der fehlende Hinweis für Projekte mit der
`go.mod` in einem Unterordner.
