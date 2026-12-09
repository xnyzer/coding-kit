---
id: F-108
title: Fehler in compare-template, im Rust-Modul und im Testkopf beheben
type: fix
status: BACKLOG
size:
created: 2026-12-09
done:
depends-on:
superseded-by:
---

# F-108 — Fehler in compare-template, im Rust-Modul und im Testkopf beheben

## Erfassung

**Problem:** Der Reviewer-Vergleich in F-106a hat acht Fehler im heutigen Kit gefunden,
am Code bestätigt. Sechs stecken in compare-template und seinem Agenten
deviation-analyst, die seit 3.13.0 ausgeliefert sind und bald an echten Projekten laufen
sollen; zwei davon betreffen fremde Anweisungen und private Dateien. Dazu kommen ein
falscher Satz im Rust-Modul, der in Projekte gelangt, und ein veralteter Testkopf.

**Ziel:**
- **Ist:**
  - Der Arbeitsordner von compare-template enthält in `soll/` die gerenderte
    `CLAUDE.md`. Liest deviation-analyst dort, kann Claude Code sie als Anweisung laden
    — den Effekt, den die Strukturregel für `template/core/` per `claudeMdExcludes`
    ausschließt.
  - Altlasten (`removed`, `renamed`, `old-format`), die Git ignoriert, behalten ihren
    Zustand; das Skript leert nur ihre Prüfsumme. Der Agent schützt nur Funde mit
    Zustand `ignored` und läse sie, obwohl sie Privates enthalten können.
  - deviation-analyst gibt je Eintrag der Kategorie Lücke im Template oder Fehler im Kit
    eine Zeile `proposal`, auch für unveränderte (`same`). Wer übergebene Abschnitte aus
    `proposals.md` löscht, wie es die README in `private/` des Templates sagt, bekommt
    sie bei jedem Vergleich neu eingetragen.
  - `since` zählt Funde ohne Eintrag bei jedem Vergleich als `new`, weil nur Einträge
    ihren Schlüssel im Bericht hinterlassen.
  - Fehlt dem Agenten eine Angabe, meldet er das „in einer Zeile vor dem Bericht“; der
    Skill schreibt alles vor `<!-- end of report -->` in den Bericht, die Zeile landet
    also darin.
  - Die Hunk-Zeile `hunk <n> <+a -d>` nutzt dieselbe Schreibweise wie die Spalte Umfang,
    zählt aber umgekehrt; viele Zustände (`bare`, `unconfirmed`, `stale` …) sind dem
    Agenten nicht erklärt.
  - Modul rust, MODULE.md § Limits und der CHANGELOG-Eintrag dazu: Auf Intel-Macs
    „fehle“ `just check` cargo-deny. Das Rezept ruft `cargo deny` ohne Bedingung auf;
    ohne das Werkzeug bricht `just check` dort ab.
  - Der Kopf von `tests/template-sync/compare.sh` nennt die Helfer `line_in` und
    `file_is`, die die Datei nicht nutzt; `registry` fehlt.
- **Soll:** Der Agent lädt keine Anweisungen aus dem Arbeitsordner und liest keine
  Datei, die Git ignoriert; übergebene Vorschläge kommen nicht wieder; Zählungen und
  Texte stimmen; MODULE.md beschreibt, was auf Intel-Macs geschieht; der Testkopf nennt
  die genutzten Helfer.
- **Reproduzieren:** Fälle und Belege im Verlauf F-106a (Funde). Für die
  `CLAUDE.md` in `soll/` steht der Beleg aus, dass Claude Code sie beim Lesen eines
  Agenten wirklich lädt.

**Lösungsskizze:**
- Zuerst die zwei mit Gewicht: die `CLAUDE.md` des Renders unwirksam machen (etwa
  ausschließen oder beim Ablegen umbenennen) und Altlasten, die Git ignoriert, als
  `ignored` melden wie andere Funde.
- `proposal` nur für `new` und `changed`.
- `since`, die Hinweiszeile und die Erklärungen für den Agenten richtigstellen.
- MODULE.md des Moduls rust richtigstellen (Template-Inhalt, also `### Template` im
  CHANGELOG); den Testkopf nachziehen.
- Je Fehler ein Test, wo das Skript betroffen ist.

**Abhängigkeiten:** keine; der Vergleich (F-092) ist fertig. F-107 baut auf einem
verlässlichen Bericht auf.

**Noch zu analysieren:**
- Lädt Claude Code eine `CLAUDE.md` in einem Unterordner, den Git ignoriert, wenn ein
  Agent dort liest? Eine Probe vor dem Bau.
- Ist die Zählung von `since` ein Fehler oder nach R3 von F-092 so gewollt?
- Wird der Text des schon veröffentlichten CHANGELOG-Eintrags korrigiert, oder nur
  MODULE.md?
