---
id: F-111
title: Den Render des Templates überall render statt soll nennen
type: change
status: DONE
size: M
created: 2026-12-10
done: 2026-12-11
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
  new-project; „Soll“ als Hauptwort im Fließtext von update-conventions und
  choose-license.
- Im Skript das Argument `SOLL` in Kopfkommentar und Usage und die Variable im Code in
  `RENDER` umbenennen.
- Die Tests nachziehen, vor allem `tests/template-sync/sync.sh` und `hook.sh`.
- Abgeschlossene Feature-Dateien und der CHANGELOG bleiben: Sie sind Geschichte.

**Abhängigkeiten:** F-108 (benennt den Ordner des Vergleichs zuerst um).

**Noch zu analysieren:** geklärt, siehe Spezifikation (Grundlage, Entscheidungen).

## Spezifikation

Grundlage, geprüft am 2026-12-11 am Code:
- update-conventions (6×), choose-stack (3×) und new-project (1×) rendern das Template
  nach `<tmp>/soll` und geben den Ordner an `merge`, `result-check`, `defer` und
  `snapshot`. Keiner der Skills nutzt bisher einen Arbeitsordner `<tmp>/render`.
- Das Skript nennt das Argument dieser vier Befehle `SOLL`: im Kopfkommentar, in der
  Usage und als Variable im Code. Die Fehlermeldungen sagen schon „rendered template“
  und zeigen nur den Pfad.
- Die Tests legen den Render als `<Name>.soll` an: `sync.sh` (Helfer `fixture` und
  direkte Aufrufe von `put`), `hook.sh` (Render der globalen Regeln). `compare.sh` nennt
  seinen Render schon `<Name>.render`.
- README und `docs/` nennen den Begriff nicht. Als Hauptwort steht „Soll“ in
  update-conventions für den Render („Soll rendern“, „Projekt und Soll direkt“) und in
  choose-license für die Lizenzdateien, die das Projekt haben soll („Soll-Dateien“) —
  dort auch ohne Render.

### Abnahmekriterien

- [x] AC-1 — Gegeben update-conventions, choose-stack und new-project, wenn sie das
  Template für den Merge rendern, dann heißt der Ordner des Renders an jeder Stelle
  `<tmp>/render` (Render, `merge`, `result-check`, `defer`, `snapshot`). Negativfall: In
  `plugins/coding-kit/skills/` steht kein `<tmp>/soll` mehr. — belegt: Suche nach
  `<tmp>/soll` in `plugins/coding-kit/skills/` leer; die zehn Stellen gelesen, jeder
  Befehl bekommt `<tmp>/render`.
- [x] AC-2 — Gegeben `template-sync.sh`, dann heißt das Argument von `merge`,
  `result-check`, `defer` und `snapshot` in Kopfkommentar und Usage `RENDER` und die
  Variable im Code `RENDER`; die Sätze des Kopfkommentars lesen sich mit dem neuen
  Namen. Negativfall: Im Skript steht kein `SOLL` mehr; Befehle, Optionen, Reihenfolge
  der Argumente, Ausgaben und Fehlermeldungen bleiben gleich — kein Test ändert eine
  erwartete Ausgabe, nur Pfade seiner Fixtures. — belegt: Suche nach `SOLL` im Skript
  leer; Usage-Ausgabe gelesen; `just check-all` grün (8523 Checks); die 91 geänderten
  Testzeilen gleichen nach Rückbenennung den alten.
- [x] AC-3 — Gegeben die Skript-Tests, dann heißen die Ordner des Renders in `sync.sh`
  und `hook.sh` `<Name>.render`, der Kopfkommentar von `sync.sh` nennt die Seite des
  Templates `RENDER`, und `just check-all` ist grün. Negativfall: In `tests/` steht
  `soll` nur noch im Test von `compare.sh`, der prüft, dass `soll/` nicht wiederkommt.
  — belegt: `just check-all` grün unter dash und bash, mit System-awk und mawk; Suche
  nach `soll` in `tests/` trifft nur diesen Test.
- [x] AC-4 — Gegeben update-conventions, dann heißt Schritt 3 „Template rendern“ und die
  zweiwegige Stelle „Projekt und Render direkt“; in choose-license heißen die
  „Soll-Dateien“ „vorgesehene Lizenzdateien“, und „zum Soll gehören“ sagt dasselbe ohne
  „Soll“. Negativfall: In Skills, Agenten, Skript, Tests, README und `docs/` steht „Soll“
  nicht mehr als Hauptwort für den Render oder für Dateien; das Verb „soll“ und „Ist,
  Soll“ in add-feature (Gliederung eines Fehlerberichts) bleiben. — belegt: Schritt 3
  und die Stelle in Migration A3 (b) gelesen; die Suche nach „Soll“ in Skills, Agenten,
  Skript, Tests, README, `docs/` und den repo-lokalen Skills trifft nur das Verb
  (go-public, prep-step) und „Ist, Soll“ in add-feature.
- [x] AC-5 — Gegeben die Änderung, dann steht sie im CHANGELOG-Eintrag von 3.14.1, ohne
  Abschnitt `### Template`, und `just version-rule` ist grün. Negativfall: Abgeschlossene
  Feature-Dateien, `docs/project-template-history.md` und die CHANGELOG-Einträge bis
  3.14.0 bleiben unverändert. — belegt: drei Punkte im Eintrag 3.14.1, alle vor dessen
  `### Template`; `just version-rule --since origin/main` OK; `git diff --stat` seit dem
  Plan-Commit zeigt keine andere Feature-Datei, nichts in `docs/` und im CHANGELOG nur
  Zeilen von 3.14.1.

### Randfälle

- EC-1 — Ein Satz, in dem der neue Name doppelt klänge („rendered RENDER“, „RENDER a
  render with --seeds“) → umformulieren, nicht nur ersetzen.
- EC-2 — Skills aus einem älteren Plugin-Stand rufen das neue Skript mit `<tmp>/soll`
  auf → geht weiter: Der Ordner ist nur ein Pfad-Argument, das Skript nimmt jeden Namen.
- EC-3 — Gleicher Testname in zwei Gruppen: `compare.sh` hat schon `cp.render`, `sync.sh`
  einen Fall `cp` → keine Kollision: `fixture cp` legt keinen Render an (Seite des
  Templates `-`), und jede Testgruppe läuft in einem eigenen Temp-Ordner.

### Nicht-Ziele

- Das Argument `SEEDS` von `zones` und der Ordner `<tmp>/seeds` bleiben: Sie nennen
  einen Render mit `--seeds` nach seiner Art, nicht „soll“.
- Außerhalb des Vergleichs bekommen die Dateien des Renders keine Endung `.render`:
  `merge` findet sie über den Zielpfad.
- Geschichte bleibt: abgeschlossene Feature-Dateien, `docs/project-template-history.md`
  und veröffentlichte CHANGELOG-Einträge.

### Tests

- AC-1: Suche nach `<tmp>/soll` in `plugins/coding-kit/skills/` ist leer; die
  geänderten Schritte gelesen — jeder Befehl bekommt `<tmp>/render`.
- AC-2: Suche nach `SOLL` im Skript ist leer; Usage-Ausgabe gelesen; `just check-all`
  grün, im Diff der Tests keine geänderte Erwartung.
- AC-3: `just check-all` grün; Suche nach `soll` in `tests/` trifft nur den Test von
  `compare.sh`.
- AC-4: Suche nach „Soll“ in Skills, Agenten, README und `docs/`; jede Fundstelle
  gelesen.
- AC-5: `just check`, `just version-rule --since <Stand vor F-111>`; `git diff --stat`
  zeigt keine anderen Feature-Dateien und kein älteres CHANGELOG.

### Einbettung

Berührt: `scripts/template-sync.sh` (Kopfkommentar, Usage, `merge`, `result-check`,
`defer`, `snapshot` und ihre Helfer `merge_one`, `ignored_deviation`,
`report_unignored`), `tests/template-sync/sync.sh` und `hook.sh`, die Skills
update-conventions, choose-stack, new-project und choose-license (über `/add-skill`),
der CHANGELOG-Eintrag 3.14.1. `plugin.json` bleibt auf 3.14.1, Beschreibungen der Skills
und README ändern sich nicht. Das MANIFEST bleibt, das Template ist nicht berührt —
Projekte merken nichts. Kein ADR, kein Widerspruch zu Zielen oder Nicht-Zielen, keine
Folge-Nummer.

### Offene Fragen

Keine.

### Entscheidungen

- 2026-12-11 — Argument und Variable heißen `RENDER` (Nutzer, Empfehlung): ein Name für
  Ordner, Argument und Tests. In der Usage sind Platzhalter groß und Befehle klein
  geschrieben, der Befehl `render` bleibt also unterscheidbar; in der Shell stören sich
  Variable und Funktion gleichen Namens nicht. Verworfen: `RENDERED` — dieselbe Sache
  hätte zwei Wortformen.
- 2026-12-11 — Auch der Fließtext ändert sich, in update-conventions und choose-license.
  Empfehlung war nur update-conventions, weil „Soll-Dateien“ in choose-license nicht den
  Render meint; entschieden: beide (Nutzer), damit „Soll“ nirgends mehr als Hauptwort für
  Dateien steht.
- 2026-12-11 — F-111 kommt in Version 3.14.1, danach ein Release für F-108 und F-111
  (Nutzer, Empfehlung); die Commits bleiben getrennt.
- 2026-12-11 — Der Test „compare: no soll/ any more“ bleibt: Er sichert, dass der alte
  Name nicht zurückkommt.

## Plan

**Größe:** M — sieben Dateien und rund 150 Zeilen über Skript, Tests und vier Skills; die
Unsicherheit ist klein, die Arbeit eine Umbenennung ohne neues Verhalten.

**Ansatz:** Umbenennen und jede Stelle lesen, nicht blind ersetzen: Im Skript wird
`SOLL` zu `RENDER`, und Sätze, die dadurch doppelt klängen, werden umformuliert (EC-1).
In den Tests ist `.soll` nur die Endung von Ordnern und wird mechanisch `.render`; dass
sich am Verhalten nichts ändert, zeigen die Tests selbst (AC-2). Die Skills folgen im
zweiten Schritt. Verworfen: nur die Ordner der Skills umbenennen und `SOLL` im Skript
lassen — kleiner, aber der alte Name bliebe in Skript und Tests, genau das Problem der
Erfassung. Keine neuen Frameworks, Dependencies, Endpunkte oder Config.

### F-111a — Skript und Tests

Erfüllt AC-2, AC-3 und AC-5 für das Skript; Randfälle EC-1 und EC-3.
- `template-sync.sh`: `SOLL` → `RENDER` in Kopfkommentar und Usage von `merge`,
  `result-check`, `defer` und `snapshot` und im Code dieser Befehle und ihrer Helfer;
  Sätze nach EC-1 umformulieren.
- `tests/template-sync/sync.sh` und `hook.sh`: Ordner `<Name>.soll` → `<Name>.render`,
  dazu der Kopfkommentar von `sync.sh`.
- `just check-all`: alle Gruppen, unter dash und bash, mit System-awk und mawk.
- CHANGELOG 3.14.1: eine Zeile zum neuen Namen; die Einleitung nennt F-111 mit.
- Für sich lauffähig: Die Skills geben `<tmp>/soll` noch als Pfad weiter, das Skript
  nimmt jeden Namen (EC-2).

### F-111b — Skills

Erfüllt AC-1, AC-4 und AC-5 für die Skills; Randfall EC-2.
- Über `/add-skill`: update-conventions, choose-stack und new-project nennen den Ordner
  `<tmp>/render`; update-conventions sagt „Template rendern“ und „Projekt und Render
  direkt“.
- choose-license: „Soll-Dateien“ → „vorgesehene Lizenzdateien“, „zum Soll gehören“ ohne
  „Soll“.
- Suchen nach § Tests; CHANGELOG 3.14.1 ergänzen.
- Danach 3.14.1 veröffentlichen, nach dem Ablauf in CLAUDE.md, jeder Schritt nach
  Freigabe.

## Verlauf

### F-111a — fertig 2026-12-11

**Umgesetzt:**
- `template-sync.sh`: Das Argument von `merge`, `result-check`, `defer` und `snapshot`
  heißt in Kopfkommentar, Usage und Code `RENDER`; Sätze, die doppelt klängen, sind
  umformuliert (EC-1), etwa „RENDER from render --seeds“. Die Fehlermeldungen sind
  unverändert, sie sagen schon „rendered template“.
- Tests: Die Ordner des Renders heißen in `sync.sh` und `hook.sh` `<Name>.render`, auch
  der zweite Render `dp.render2`; der Kopfkommentar von `sync.sh` sagt „theirs = RENDER“.
- CHANGELOG 3.14.1: Die Einleitung nennt F-111, ein Punkt beschreibt den neuen Namen.

**Entscheidungen:**
- AC-5 bleibt bis F-111b offen: Der Teil des Skripts steht im CHANGELOG, der der Skills
  nicht.

**Abweichung vom Plan:** Die Beschreibung von `render` sagt jetzt, dass `merge`,
`result-check`, `defer` und `snapshot` dessen OUT als RENDER nehmen — gebaut wie der
Satz zu SEEDS bei `render-global`. Ohne ihn sagte kein Kommentar mehr, woher RENDER
kommt; das hatte bisher das Wort „rendered SOLL“ getragen.

**Funde:**
- Unabhängiges Review: keine Befunde.
- EC-3 bestätigt: Alle Testgruppen laufen grün, `cp.render` aus `compare.sh` und der
  Fall `cp` aus `sync.sh` kommen sich nicht in die Quere.

### F-111b — fertig 2026-12-11

**Umgesetzt:**
- update-conventions, choose-stack und new-project: Der Arbeitsordner des Renders heißt
  an allen zehn Stellen `<tmp>/render`. update-conventions sagt „Template rendern“
  (Schritt 3) und „Projekt und Render direkt“ (Migration A3 (b)).
- choose-license: „vorgesehene Lizenzdateien“ statt „Soll-Dateien“ an vier Stellen,
  „nicht vorgesehen sind“ statt „nicht zum Soll gehören“.
- CHANGELOG 3.14.1: je ein Punkt für die drei Skills und für choose-license.

**Entscheidungen:** keine über die Spezifikation hinaus.

**Abweichung vom Plan:** keine.

**Funde:**
- Unabhängiges Review: keine Befunde.
- Keine Probe mit `--plugin-dir`: Die Skills geben den Ordner nur als Pfad an das
  Skript, das jeden Namen nimmt (EC-2).
