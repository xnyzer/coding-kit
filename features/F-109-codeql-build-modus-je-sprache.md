---
id: F-109
title: CodeQL-Build-Modus je Sprache des Stack-Moduls festlegen
type: fix
status: DONE
size: L
created: 2026-12-09
done: 2026-12-11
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
- Ein Platzhalter `CODEQL_BUILD_MODE`, den jedes Modul neben `{{CODEQL_LANGUAGES}}`
  festlegt (MANIFEST § Placeholders); der Render leitet ihn ab.
- Die Modi je Sprache (go, python, javascript-typescript, rust, java-kotlin, swift) zur
  Laufzeit belegen: GitHub-Doku zu den CodeQL build modes und der Quellcode der
  codeql-action.
- Die MANIFEST-Zeile zu `{{CODEQL_LANGUAGES}}` um `java-kotlin` und `swift` ergänzen.
- Bestandsprojekte erreicht die Änderung über update-conventions; eine `adapt`-Zeile
  wie im Downstream-Projekt kann danach entfallen.

**Abhängigkeiten:** keine.

**Noch zu analysieren:** geklärt, siehe Spezifikation (Grundlage, Entscheidungen).

## Spezifikation

Grundlage, geprüft am 2026-12-11 am Code, in der GitHub-Doku zu CodeQL und im Quellcode
von CodeQL und codeql-action:
- `core/.github/workflows/codeql.yml` setzt `build-mode: none` für jede Sprache.
- Die Build-Modi je Sprache stehen in den Extraktoren von CodeQL 2.27.5, der Version der
  gepinnten codeql-action (`build_modes` in `codeql-extractor.yml`); Java laut
  GitHub-Doku, sein Extraktor ist nicht öffentlich:

  | Sprache | Modi | Modul |
  |---------|------|-------|
  | `go` | `autobuild`, `manual` | go |
  | `python` | `none` | python |
  | `javascript-typescript` | `none` | ts-node |
  | `rust` | `none` (braucht `rustup` und `cargo` auf dem Runner) | rust |
  | `swift` | `autobuild`, `manual`, nur auf macOS | swift-ios (Stub) |
  | `java-kotlin` | `none`, `autobuild`, `manual`; Kotlin ohne `none` | java (Stub) |

- Die codeql-action prüft den Modus nicht je Sprache, sie gibt ihn an CodeQL weiter; ohne
  Angabe gibt sie keinen weiter. Was CodeQL dann je Sprache tut, beschreibt die Doku für
  eigene Workflows nicht.
- Der Go-Extraktor installiert die Go-Version aus der `go`-Zeile der `go.mod`, wenn der
  Runner eine ältere hat (Test `newer-go-needed` mit nur `go 1.22`); die `go.mod` des
  Moduls hat `go 1.27` ohne `toolchain`-Zeile. Im Downstream-Projekt läuft Go mit
  `autobuild` grün.
- Das Skript leitet `CODEQL_LANGUAGES` aus der Zeile „`{{CODEQL_LANGUAGES}}` → `<Wert>`“
  der `MODULE.md` ab; ohne sie entfällt der Workflow (docs-only). Ein Platzhalter ohne
  Wert bricht den Render ab („unresolved placeholder in <Ziel>“).
- Die YAML-Prüfung von `just check` lehnt `{{…}}` ohne Anführungszeichen ab: YAML liest
  es als verschachtelte Zuordnung.
- java und swift-ios sind Stubs (`/choose-stack` führt sie als geplant).

**Stories**, nach Priorität:
1. Wer ein neues Go-Projekt anlegt, sieht CodeQL beim ersten Push grün.
2. Wer ein Go-Projekt aus dem Template hat, bekommt die Korrektur über
   update-conventions und kann eine Abweichung, die er dafür von Hand eingetragen hat,
   danach streichen.
3. Wer ein Modul baut, sieht im Modulvertrag, dass es einen Build-Modus festlegen muss,
   und der Render hält an, wenn er fehlt.

**Regeln mit Beispielen:**
- R1 — Jedes gebaute Modul mit CodeQL-Sprache legt einen Modus fest, den CodeQL für diese
  Sprache kann. Beispiele: go → `autobuild`; python, ts-node, rust → `none`.
  Gegenbeispiel: go → `none` (heute; CodeQL bricht ab).
- R2 — Der Render setzt den Modus in `codeql.yml`. Beispiel: go → `build-mode:
  'autobuild'`. Gegenbeispiele: docs-only hat weder Sprache noch Modus und bekommt keinen
  Workflow; ein Modul mit Sprache ohne Modus hält den Render an.
- R3 — Bestandsprojekte bekommen den Modus über update-conventions. Beispiele: ein
  Go-Projekt ohne Abweichung bekommt `'autobuild'`; ein python-Projekt einmal `'none'`
  statt `none`. Gegenbeispiel: ein privates Projekt hat keinen CodeQL-Workflow, bei ihm
  ändert sich nichts.
- R4 — Geplante Module nennen den belegten Modus. Beispiele: java → `none`, Kotlin
  bräuchte `autobuild`; swift-ios → `autobuild` auf einem macOS-Runner.

### Abnahmekriterien

- [x] AC-1 — Gegeben ein öffentliches Projekt mit Modul go, wenn das Template gerendert
  wird, dann steht in `.github/workflows/codeql.yml` `build-mode: 'autobuild'`; mit
  python, ts-node oder rust `build-mode: 'none'`. Negativfall: Kein gebautes Modul
  rendert einen Modus, den CodeQL für seine Sprache nicht kann — go nie `none`. — belegt:
  Render-Tests „go: CodeQL builds the code, Go has no mode none“ und „… reads the code
  without a build“ für ts-node, rust und python öffentlich; von Hand gerendert,
  actionlint ohne Befund.
- [x] AC-2 — Gegeben ein Modul, das `{{CODEQL_LANGUAGES}}` festlegt, aber kein
  `CODEQL_BUILD_MODE`, wenn es gerendert wird, dann bricht der Render ab und nennt
  `CODEQL_BUILD_MODE` als Platzhalter ohne Wert. Negativfall: docs-only, das weder das
  eine noch das andere festlegt, rendert weiter, ohne CodeQL-Workflow. — belegt: Test „go
  without a CodeQL build mode renders“ scheitert, die Meldung nennt `codeql.yml` und
  `CODEQL_BUILD_MODE`; Test „docs-only: no CodeQL workflow“.
- [x] AC-3 — Gegeben das MANIFEST, dann hat § Placeholders eine Zeile für
  `CODEQL_BUILD_MODE` mit dem Stack-Modul als Quelle, der Absatz der abgeleiteten
  Werte nennt ihn, und die Zeile zu `{{CODEQL_LANGUAGES}}` nennt auch `java-kotlin` und
  `swift`. Negativfall: Kein neuer Schlüssel in `.claude/template-answers` — der Wert
  wird abgeleitet, nie gespeichert; `just check` meldet keinen Platzhalter ohne Zeile. —
  belegt: MANIFEST gelesen; § Answers im Diff unverändert; Validator in `just check` OK.
- [x] AC-4 — Gegeben die Stubs java und swift-ios, dann legt java `none` fest, mit dem
  Hinweis, dass Kotlin `autobuild` bräuchte, und swift-ios `autobuild`, mit einer offenen
  Frage zum macOS-Runner. Negativfall: „build-mode support to be verified“ steht nicht
  mehr da. — belegt: beide `MODULE.md` gelesen; `module_value` des Skripts liest aus
  ihnen Sprache und Modus; Suche nach „to be verified“ in `modules/` leer.
- [x] AC-5 — Gegeben die Änderung, dann beschreibt der CHANGELOG-Eintrag 3.14.2 unter
  `### Template`, was Bestandsprojekte beim nächsten Abgleich bekommen (Go `'autobuild'`,
  sonst einmal `'none'` statt `none`) und dass eine Abweichung für den Go-Modus danach
  entfallen kann; `plugin.json` steht auf 3.14.2, `just version-rule` ist grün.
  Negativfall: Die Skills bleiben unverändert — sie geben den Modulnamen weiter, den Wert
  leitet der Render ab. — belegt: Abgleich von Projekten aus 3.14.1 im Scratchpad
  (Verlauf F-109c), CHANGELOG gelesen; `plugin.json` 3.14.2, `just version-rule` OK;
  `git diff --name-only origin/main` nennt keine Skill-Datei.

### Randfälle

- EC-1 — Die `go`-Zeile der `go.mod` ist neuer als das Go des Runners → `autobuild` holt
  die Version selbst (Grundlage); kein mise im CodeQL-Job.
- EC-2 — Ein Go-Projekt mit privaten Abhängigkeiten → `autobuild` kann sie ohne Zugang
  nicht laden; das Projekt setzt dann `manual` mit eigenen Bauschritten und registriert
  die Abweichung (Nicht-Ziel).
- EC-3 — Ein Projekt hat den Go-Modus schon von Hand gesetzt (Abweichung in der Registry)
  → der Abgleich sieht auf beiden Seiten dieselbe Änderung, oder einen Konflikt nur
  wegen der Anführungszeichen; die Template-Fassung nehmen und die Registry-Zeile
  streichen.
- EC-4 — Ein privates Projekt → hat keinen CodeQL-Workflow (public-only), nichts ändert
  sich; wird es öffentlich, bringt go-public den Workflow mit dem richtigen Modus.
- EC-5 — `autobuild` führt im CodeQL-Job Bauschritte des Repos aus (`make`, `./build.sh`,
  sonst `go` über die `go.mod`) → die Rechte des Jobs bleiben gleich; die CI führt den
  Code des Repos ohnehin aus.
- EC-6 — Ein Modul mit Sprache ohne Modus → der Render hält an (AC-2), statt einen
  Workflow ohne Modus zu schreiben.

### Nicht-Ziele

- Kein `manual` und keine eigenen Bauschritte im Template; ein Projekt, das sie braucht,
  registriert sie als Abweichung.
- Der macOS-Runner für Swift und der Bau der Module java und swift-ios gehören zum Bau
  dieser Module, nicht zu F-109.
- Die Version der gepinnten codeql-action bleibt; sie wird als Startwert bewusst
  angehoben (`docs/renovate-preset.md`).

### Tests

- AC-1: Render-Tests in `tests/template-sync/render.sh` — go, ts-node und rust prüfen die
  Zeile `build-mode` ihres `codeql.yml`; neu ein öffentlicher python-Render, der dasselbe
  prüft.
- AC-2: Render-Test mit einer Kopie des Templates, deren go-`MODULE.md` die Zeile für den
  Modus fehlt: Der Render scheitert und nennt `CODEQL_BUILD_MODE`. Der vorhandene Test
  „docs-only: no CodeQL workflow“ deckt den Negativfall.
- AC-3: `just check` (Platzhalter-Registry), MANIFEST gelesen; § Answers im Diff
  unverändert.
- AC-4: beide `MODULE.md` gelesen.
- AC-5: CHANGELOG gelesen, `just version-rule`; im Diff keine geänderte Skill-Datei.
- Alle: `just check-all` unter dash und bash, mit System-awk und mawk.

### Einbettung

Berührt: `template/core/.github/workflows/codeql.yml` (managed, public-only,
host:github), `template/MANIFEST.md` (§ Placeholders, abgeleitete Werte),
`scripts/template-sync.sh` (Ableitung der Werte aus der `MODULE.md`), die `MODULE.md` von
go, python, rust, ts-node, java und swift-ios, `tests/template-sync/render.sh`, CHANGELOG
mit `### Template` und `plugin.json` (3.14.2). Bestandsprojekte holen die Änderung über
update-conventions (Abschnitt `### Template`); go-public bringt den Workflow beim Wechsel
auf öffentlich mit. Die Skills nennen `CODEQL_LANGUAGES` nur als Rückgabe des Modulnamens
und bleiben. Passt zum Ziel „neue Projekte mit einem Befehl aufsetzen“; kein ADR, kein
Widerspruch zu Zielen oder Nicht-Zielen. Folge-Nummern: keine — Swift und Java kommen mit
dem Bau ihrer Module.

### Offene Fragen

Keine.

### Entscheidungen

- 2026-12-11 — Ein eigener Platzhalter `CODEQL_BUILD_MODE` je Modul (Nutzer, Empfehlung):
  Das Wissen über die Sprache bleibt beim Modul, ein neues Modul trägt eine Zeile ein,
  und der Render hält an, wenn sie fehlt. Verworfen: eine Fallunterscheidung im Workflow
  (Sprachwissen in der gemeinsamen Datei aller Projekte) und `build-mode` weglassen (was
  CodeQL dann tut, ist nicht beschrieben).
- 2026-12-11 — Größe L (Nutzer, Empfehlung): Die Änderung erreicht als managed Datei
  jedes öffentliche Projekt.
- 2026-12-11 — Nachweis ohne Probe in einem öffentlichen Repo (Nutzer, Empfehlung):
  Downstream-Lauf, Doku, Extraktor-Dateien und der Test des Go-Extraktors belegen es,
  nichts verlässt den Rechner.
- 2026-12-11 — Die Stubs bekommen den belegten Stand (Nutzer, Empfehlung).
- 2026-12-11 — Der Platzhalter steht in Anführungszeichen wie die Sprache: Ohne sie lehnt
  die YAML-Prüfung die Datei ab. Dafür bekommen python-, ts-node- und rust-Projekte
  einmal `'none'` statt `none`, ohne Wirkung auf CodeQL.
- 2026-12-11 — Version 3.14.2: eine Fehlerkorrektur ohne neuen Antworten-Schlüssel.
- 2026-12-11 — Das Skript prüft die Werte nicht gegen eine Liste erlaubter Modi: Die
  Render-Tests halten den Modus je Modul fest, und ein neues Modul kommt mit eigenem
  Test.

## Plan

**Größe:** L — rund 12 Dateien und 100 Zeilen; die Unsicherheit ist durch die Belege
klein, aber die Änderung erreicht als managed Datei jedes öffentliche Projekt und
erweitert den Vertrag zwischen Template und Modulen.

**Ansatz:** Jedes Modul legt seinen Modus in der `MODULE.md` neben der Sprache fest,
mit derselben Zeilenform „`{{…}}` → `<Wert>`“. Das Skript liest beide Werte mit einer
Funktion, die den Namen des Platzhalters bekommt, statt einer eigenen Funktion je Wert;
`codeql.yml` setzt `build-mode:` auf `CODEQL_BUILD_MODE` in Anführungszeichen. Fehlt
einem Modul mit Sprache der Modus, hält der vorhandene Abbruch für Platzhalter ohne Wert
den Render an — keine neue Prüfung. Verworfen: eine Fallunterscheidung im Workflow und
`build-mode` weglassen (Spezifikation, Entscheidungen). Keine neuen Frameworks,
Dependencies, Endpunkte oder Config.

### F-109a — Modus je Modul ableiten und setzen

Erfüllt AC-1, AC-2 und AC-3; Randfälle EC-5 (die Rechte des Jobs bleiben) und EC-6.
- `template-sync.sh`: die Ableitung aus der `MODULE.md` nimmt den Namen des Platzhalters;
  der Render leitet `CODEQL_BUILD_MODE` ab wie `CODEQL_LANGUAGES`. Kopfkommentar
  nachziehen.
- `MODULE.md` von go (`autobuild`), python, ts-node und rust (`none`): je eine Zeile.
- `core/.github/workflows/codeql.yml`: `build-mode:` mit `CODEQL_BUILD_MODE` in
  Anführungszeichen.
- MANIFEST: Zeile in § Placeholders, der Absatz der abgeleiteten Werte, die Zeile zu
  `{{CODEQL_LANGUAGES}}` mit `java-kotlin` und `swift`, § Module contract nennt die
  beiden Zeilen der `MODULE.md`.
- Tests in `tests/template-sync/render.sh` nach § Tests (AC-1, AC-2).
- Version 3.14.2 in `plugin.json`, CHANGELOG-Eintrag mit `### Template`.

### F-109b — Stubs java und swift-ios

Erfüllt AC-4.
- java: `CODEQL_BUILD_MODE` → `none`, mit dem Hinweis, dass Kotlin `autobuild`
  bräuchte.
- swift-ios: `CODEQL_BUILD_MODE` → `autobuild`; offene Frage zum macOS-Runner, weil
  `codeql.yml` auf ubuntu läuft. „build-mode support to be verified“ entfällt.
- CHANGELOG 3.14.2 ergänzen.

### F-109c — Wirkung auf Bestandsprojekte belegen

Erfüllt AC-5; Randfälle EC-3 und EC-4.
- Im Scratchpad: mit `base-from-history` das Template von 3.14.1 holen, je ein
  öffentliches Projekt mit go und mit python rendern und den Snapshot setzen; dann
  `merge` gegen den neuen Render. Erwartet: go `template-only` mit `'autobuild'`, python
  `template-only` mit `'none'`. Dazu ein Go-Projekt, das `autobuild` schon von Hand hat
  (EC-3), und ein privates Projekt (EC-4).
- Den Abschnitt `### Template` des CHANGELOG nach dem Ergebnis fassen; `just check-all`.
- Danach 3.14.2 veröffentlichen, nach dem Ablauf in CLAUDE.md, jeder Schritt nach
  Freigabe.

## Verlauf

### F-109a — fertig 2026-12-11

**Umgesetzt:**
- `template-sync.sh`: Die Ableitung aus der `MODULE.md` heißt jetzt `module_value` und
  bekommt den Namen des Platzhalters; der Render liest damit Sprache und Build-Modus.
  Fehlt der Modus, bleibt der Platzhalter in `codeql.yml` offen, und der vorhandene
  Abbruch greift.
- Module: go legt `autobuild` fest, mit kurzer Begründung; python, ts-node und rust
  legen `none` fest — je eine Zeile unter der CodeQL-Sprache.
- `codeql.yml`: `build-mode:` mit dem Platzhalter in Anführungszeichen.
- MANIFEST: eine Zeile für den neuen Platzhalter, die Zeile der Sprache mit den geplanten
  `java-kotlin` und `swift`, die abgeleiteten Werte und der Modulvertrag.
- Render-Tests: der Modus je gebautem Modul, ein öffentlicher python-Render und ein
  Abbruchtest mit einer Template-Kopie, deren Go-Modul die Zeile fehlt.
- Version 3.14.2 mit CHANGELOG-Eintrag samt `### Template`; die Wirkung auf
  Bestandsprojekte kommt mit F-109c dazu.

**Entscheidungen:**
- Der Modulvertrag im MANIFEST verweist für die Form der Zeilen auf
  `modules/go/MODULE.md`, statt sie auszuschreiben: In der Tabellenzelle stünden sonst
  Backticks in Backticks.

**Abweichung vom Plan:** keine.

**Funde:**
- Unabhängiges Review: keine Befunde.
- Von Hand je ein öffentliches Go- und python-Projekt gerendert und `codeql.yml` mit
  actionlint geprüft: ohne Befund.

### F-109b — fertig 2026-12-11

**Umgesetzt:**
- java: In der CodeQL-Zeile steht `CODEQL_BUILD_MODE` → `none`, mit dem Hinweis, dass
  CodeQL Kotlin-Code damit überspringt; neue offene Frage, ob Kotlin dazugehört — dann
  wird der Modus `autobuild`.
- swift-ios: `CODEQL_BUILD_MODE` → `autobuild`, weil CodeQL Swift nur mit Xcode auf macOS
  baut; neue offene Frage zum Runner, weil `codeql.yml` auf ubuntu läuft.
- CHANGELOG 3.14.2: ein Punkt unter `### Template`, mit dem Hinweis, dass sich in
  Projekten keine Datei ändert.

**Entscheidungen:**
- In den Stubs stehen Sprache und Modus in einer gemeinsamen Zeile ihrer Aufzählung,
  nicht in zwei Absätzen wie bei den gebauten Modulen: Die Stubs führen CodeQL schon als
  Punkt der Liste, und das Skript liest auch diese Form — `module_value` auf beide Stubs
  angewandt, gibt Sprache und Modus richtig zurück.

**Abweichung vom Plan:** keine.

**Funde:**
- Unabhängiges Review: keine Befunde.

### F-109c — fertig 2026-12-11

**Umgesetzt:**
- Im Scratchpad mit `base-from-history` das Template von 3.14.1 geholt, damit Projekte
  gerendert, ihren Snapshot gesetzt und sie per `merge` gegen das neue Template
  abgeglichen. Ergebnis für `codeql.yml`: go und python öffentlich `template-only` mit
  `'autobuild'` bzw. `'none'`; der Go-Modus von Hand mit Anführungszeichen `caught-up`,
  ohne sie `conflict` — auch mit einer `adapt`-Zeile in der Registry; ein privates
  Projekt ohne die Datei, alles `identical`.
- CHANGELOG 3.14.2: Der Punkt zu `codeql.yml` unter `### Template` beschreibt diese Fälle
  und dass eine Registry-Zeile für die Abweichung danach entfallen kann.

**Entscheidungen:** keine über die Spezifikation hinaus.

**Abweichung vom Plan:** Zusätzlich geprüft: der Go-Modus von Hand mit
Anführungszeichen und eine `adapt`-Zeile in der Registry, damit der CHANGELOG jeden
Weg eines Projekts mit Abweichung beschreibt.

**Funde:**
- Unabhängiges Review: keine Befunde.
