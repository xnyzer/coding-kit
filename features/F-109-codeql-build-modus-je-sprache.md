---
id: F-109
title: CodeQL-Build-Modus je Sprache des Stack-Moduls festlegen
type: fix
status: BACKLOG
size:
created: 2026-12-09
done:
depends-on:
superseded-by:
---

# F-109 — CodeQL-Build-Modus je Sprache des Stack-Moduls festlegen

## Erfassung

**Problem:** Das Template setzt im CodeQL-Workflow `build-mode: none` für jede Sprache.
CodeQL unterstützt `none` nicht für jede Sprache; in einem Downstream-Projekt mit dem
Modul go brach der Lauf daran. Ein neues Projekt mit einer solchen Sprache startet so mit
einer roten Prüfung.

**Ziel:**
- **Ist:** `core/.github/workflows/codeql.yml` setzt `build-mode: none` für
  `{{CODEQL_LANGUAGES}}`. Für Go meldet die codeql-action, dass Go `none` noch nicht
  unterstützt (laut Projekt in `src/config-utils.ts`). Das Modul swift-ios vermerkt
  „build-mode support to be verified“, für java-kotlin und rust ist der Modus
  ungeprüft. Die MANIFEST-Zeile zu `{{CODEQL_LANGUAGES}}` nennt `java-kotlin` und
  `swift` nicht.
- **Soll:** Jede Sprache eines Moduls läuft in CodeQL mit einem Build-Modus, den CodeQL
  für sie unterstützt; der erste Lauf eines neuen Projekts ist grün.
- **Reproduzieren:** ein Projekt mit Modul go auf GitHub anlegen und pushen — der
  CodeQL-Job scheitert am Build-Modus.

**Lösungsskizze:**
- Im Projekt belegt: ein Matrix-Eintrag für Go mit `build-mode: autobuild`. Der erste
  Lauf war grün, las jede Go-Quelldatei außer Tests und jede HTML-Vorlage, und autobuild
  holte die Go-Version selbst aus der `toolchain`-Zeile von `go.mod`. Dort ist die
  Abweichung als `adapt`-Zeile registriert.
- Wege, offen bis prep-step: ein Platzhalter `CODEQL_BUILD_MODE`, den jedes Modul
  neben `{{CODEQL_LANGUAGES}}` festlegt (MANIFEST § Placeholders); `build-mode`
  weglassen und CodeQL wählen lassen, falls das für alle Modul-Sprachen trägt; eine
  Fallunterscheidung im Workflow.
- Die Modi je Sprache (go, python, javascript-typescript, rust, java-kotlin, swift) zur
  Laufzeit belegen: GitHub-Doku zu den CodeQL build modes und der Quellcode der
  codeql-action.
- Die MANIFEST-Zeile zu `{{CODEQL_LANGUAGES}}` um `java-kotlin` und `swift` ergänzen.
- Bestandsprojekte erreicht die Änderung über update-conventions; eine `adapt`-Zeile
  wie im Downstream-Projekt kann danach entfallen.

**Abhängigkeiten:** keine.

**Noch zu analysieren:**
- Welcher der drei Wege.
- Braucht `autobuild` die Toolchain aus mise im Job, oder holt es sie selbst wie bei Go
  beobachtet? Was ändert sich an der Laufzeit?
- swift: welcher Modus, welcher Runner.
