---
id: F-078
title: Template-Defaults korrigieren, actionlint und CI-Jobs aus Fragmenten
type: fix
status: DONE
size: L
created: 2026-11-22
done: 2026-12-03
depends-on:
superseded-by:
---

# F-078 — Template-Defaults korrigieren, actionlint und CI-Jobs aus Fragmenten

## Erfassung

**Problem:** Einige Voreinstellungen des Templates passen in Bestandsprojekten nicht oder
sind unsicher. Jedes Projekt muss sie einzeln umgehen.

**Ziel:**
- **Ist:**
  - `just setup` im Python-Modul (`uv sync`) gleicht die Umgebung exakt ab und entfernt
    dabei optionale Extras, die die Tests brauchen. Die CI ruft `just setup` auf und hat
    sie deshalb auch nicht.
  - `core/.gitignore` hat keine Muster für Schlüsselmaterial (`*.pem`, `*.key`).
  - `bug_report.yml` schlägt „Node 24“ auch in Go- und Python-Projekten vor.
  - Die Tabelle „Supported versions“ in `SECURITY.md` muss jedes Projekt mit Releases
    ändern, sie ist aber kein `template:adapt`-Punkt.
  - §13 der `CODING-STANDARDS.md` verweist auf `MANIFEST.md` § Standards fragments. Die
    Datei liegt im Kit-Template, nicht im Projekt, und eine Link-Prüfung meldet den
    Verweis als kaputt.
- **Soll:** sichere, modulneutrale Defaults, die ohne Abweichung passen.

**Lösungsskizze:**
- `setup` nutzt `uv sync --all-extras`, und MODULE.md sagt das. Das passt zu
  `license-check`, das Extras schon mitzählt. Verworfen: `--all-groups`, das die Gruppe
  `licenses` in `.venv` holen würde, und `--inexact`, das veraltete Pakete liegen ließe.
- Schlüsselformate in `core/.gitignore`, ein modulneutraler Platzhalter im Bug-Report,
  eine Regel statt der Tabelle in `SECURITY.md`, die Herkunft des Vertrags in §13.
- actionlint in `just check` über ein Core-Skript, in GitHub-Projekten per `mise.toml`.
- Fragmente dürfen CI-Jobs für die GitHub-CI mitbringen; das Fragment `docker` bekommt
  einen Job, der das Image baut.

**Abhängigkeiten:** keine. Die Kleinschreibung der Lizenz-Operatoren übernimmt F-099.

**Noch zu analysieren (Websuche):** wie sich `uv sync` aktuell verhält und ob uv eine
Einstellung für Standard-Extras kennt.

## Spezifikation

Grundlage ist der Code-Stand vom 2026-12-02 (nach F-080) und die Doku von uv vom selben Tag:
- Python-Modul: `just setup` ruft `uv sync` ohne Extras auf. uv installiert Extras nur mit
  `--extra` oder `--all-extras` und entfernt beim Abgleich alles, was nicht angefordert ist;
  `uv run` entfernt nichts. Eine Einstellung für Standard-Extras gibt es nicht
  (`tool.uv.default-groups` gilt nur für Dependency-Gruppen). `license-check` exportiert
  schon mit `--all-extras`.
- `core/.gitignore` kennt kein Schlüsselmaterial; `bug_report.yml` schlägt „macOS 15.5,
  Node 24“ vor; `SECURITY.md` hat eine Tabelle „pre-release“, die jedes Projekt mit
  Releases ändern muss. new-project führt `SECURITY.md` wegen anderer Anpassungsstellen
  ohnehin als `adapt`, ein weiterer `template:adapt`-Punkt brächte also nichts.
- §13 der `CODING-STANDARDS.md` verweist auf `MANIFEST.md`, das es im Projekt nicht gibt.
- `just check` gibt es in der Core-justfile (docs-only) und in den Modulen go, python,
  rust und ts-node; java und swift-ios sind Stubs ohne justfile.
- CI-Teile kennt nur der Modul-Vertrag (`ci.part.yml` unter `# module:ci-jobs` in der
  GitHub-CI), kein Modul nutzt ihn. Die Azure-Pipeline hat keinen Anhängepunkt.
  Fragmente sind reiner Text im Slot. „Ein Fragment anhängen“ in prep-step und step-done
  schreibt nur Slot und `FRAGMENTS`; den Snapshot setzen new-project, choose-stack,
  choose-license und update-conventions.
- Renovate erkennt GitHub-Actions nur unter `.github/workflows/`; ein Pin in einer Datei
  im Fragment-Katalog bliebe im Kit stehen.

### Regeln

**R1 — Python-Setup.** `just setup` im Python-Modul ruft `uv sync --all-extras` auf. Das
`MODULE.md` sagt warum: Tests und CI sehen dieselben Extras wie `license-check`.

**R2 — Schlüsselmaterial.** `core/.gitignore` ignoriert `*.pem`, `*.key`, `*.p12`, `*.pfx`,
`*.jks` und `*.keystore`. Ein Kommentar sagt, wie ein öffentliches Zertifikat trotzdem
ins Repo kommt (`git add -f` oder eine `!`-Zeile).

**R3 — Bug-Report.** Der Platzhalter nennt keinen Stack und keine Version, etwa „e.g. the
operating system and the runtime or toolchain, each with its version“.

**R4 — Unterstützte Versionen.** `SECURITY.md` nennt statt der Tabelle eine Regel, die
ohne Änderung gilt: Sicherheitskorrekturen gehen in das neueste Release, vor dem ersten
Release in `main`; ältere Releases bekommen keine. Ein Projekt mit anderer Politik passt
den Abschnitt an.

**R5 — Herkunft des Vertrags.** §13 nennt den Vertrag als Abschnitt im `MANIFEST.md` des
coding-kit-Templates, der nicht im Projekt liegt — als Text, nicht als Pfad oder Link.

**R6 — actionlint.** `core/mise.toml` bekommt `actionlint` in einem Block `host-github`.
Jedes `check`-Rezept (Core, go, python, rust, ts-node) ruft `actionlint` auf, wenn es
`.github/workflows` gibt; sonst nichts. Fehlt actionlint, obwohl es Workflows gibt,
schlägt `check` mit einer klaren Meldung fehl.

**R7 — CI-Teile von Fragmenten.** Ein Katalog-Fragment darf neben `<name>.md` eine Datei
`<name>.ci.yml` mit Jobs für die GitHub-CI haben. Ist das Fragment aktiv (vom Modul
deklariert oder in `FRAGMENTS`), hängt der Render sie unter `# module:ci-jobs` in
`.github/workflows/ci.yml` an: nach dem `ci.part.yml` des Moduls, in der Reihenfolge des
Slots. Projekte ohne GitHub-CI bekommen nichts. MANIFEST (§ Module contract, § Standards
fragments) beschreibt es; der Validator prüft, dass zu jeder `<name>.ci.yml` eine
`<name>.md` gehört.
- Ankunft: mit new-project, choose-stack und update-conventions, die rendern, mergen und
  den Snapshot setzen. „Ein Fragment anhängen“ in prep-step und step-done bringt nur den
  Text; der CI-Teil kommt mit dem nächsten Abgleich, und der Skill sagt das.

**R8 — Docker-Smoke-Test.** Das Fragment `docker` bekommt `docker.ci.yml`: Ein Job baut
das Image aus der `Dockerfile` im Wurzelordner (`docker build .`). Fehlt sie, endet er
erfolgreich mit einem Hinweis. Kein Push, keine Registry.

### Abnahmekriterien

- [x] AC-1 — Gegeben ein Python-Projekt mit einem Extra, wenn `just setup` läuft, dann
  ist das Extra installiert, und ein zweites `just setup` entfernt es nicht. Negativ:
  Ohne Extras im `pyproject.toml` läuft `just setup` wie bisher. — belegt: Fall „python:
  setup installs all extras“ in `tests/template-sync/render.sh`, Gruppe `render` grün;
  Versuch mit dem echten uv (Verlauf F-078a).
- [x] AC-2 — Gegeben ein gerendertes Projekt, wenn dort `server.key`, `cert.pem` oder
  `store.p12` neu entstehen, dann ignoriert git sie. Negativ: Mit `git add -f` oder einer
  `!`-Zeile lässt sich eine solche Datei aufnehmen; eine schon versionierte bleibt
  versioniert. — belegt: Fälle „key material“ in `tests/template-sync/render.sh` (sechs
  Formate, eine andere Datei, `!`-Zeile, `git add -f`, versionierte Datei), Gruppe
  `render` grün; Gegenproben im Verlauf F-078a.
- [x] AC-3 — Gegeben der Render jedes Moduls, wenn man `bug_report.yml`, `SECURITY.md`
  und `CODING-STANDARDS.md` liest, dann nennt der Bug-Report keinen Stack und keine
  Version, `SECURITY.md` die Regel aus R4 ohne Tabelle und §13 die Herkunft aus R5.
  Negativ: Kein Render enthält noch „Node 24“, die Tabelle „Supported versions“ oder
  einen Verweis auf `MANIFEST.md` ohne Herkunft. — belegt: Fälle je Modul in
  `run_template_default_cases` (`tests/template-sync/render.sh`), Gruppe `render` grün;
  Gegenproben im Verlauf F-078a.
- [x] AC-4 — Gegeben ein Projekt mit `.github/workflows` und einem fehlerhaften Workflow,
  wenn `just check` läuft, dann schlägt es mit dem Fund von actionlint fehl; ohne
  `.github/workflows` läuft es ohne actionlint. Negativ: Die Workflows, die das Template
  rendert (CI und CodeQL, je Modul und mit dem Docker-Job), haben keinen Fund. —
  belegt: Gruppe `workflow-lint` (Stellvertreter: Fund, kein Fund, ohne Workflows, ohne
  actionlint) und Aufruf in jedem `check`-Rezept (`render`), grün; echtes actionlint
  mit shellcheck über die Workflows aller fünf Module, über einen kaputten Workflow und
  über `ci.yml` mit Docker-Job (Verlauf F-078b, F-078d).
- [x] AC-5 — Gegeben Antworten mit Host `github` und `FRAGMENTS=docker`, wenn gerendert
  wird, dann steht der Docker-Job unter `# module:ci-jobs`, nach dem Job des Moduls.
  Negativ: Ohne das Fragment fehlt er; mit Host `azure` oder `git` gibt es weder
  `ci.yml` noch einen Fehler; eine `<name>.ci.yml` ohne `<name>.md` meldet der Validator.
  — belegt: Fälle „fragment ci parts“ und „docker fragment“ in
  `tests/template-sync/render.sh` (Reihenfolge nach dem Modul-Job, ohne Fragment kein
  Job, `azure` und `git` ohne `ci.yml`), Gruppe `render` grün; Validator am Klon mit
  verwaister `.ci.yml` (Verlauf F-078c).
- [x] AC-6 — Gegeben ein Projekt mit `Dockerfile` im Wurzelordner, wenn der Docker-Job
  läuft, dann baut er das Image. Negativ: Ohne `Dockerfile` endet er erfolgreich mit
  Hinweis, ein Fehler im Build lässt ihn scheitern. — belegt: das Schritt-Skript des
  Jobs mit echtem Docker — ohne `Dockerfile` Hinweis und Exit 0, mit gültiger Build und
  Exit 0, mit kaputter Exit 1 (Verlauf F-078d).
- [x] AC-7 — Gegeben der fertige Umbau, wenn `just check-all` und
  `just version-rule --since origin/main` laufen, dann sind beide grün; MANIFEST, die
  Fragment-Mechanik in choose-stack, `MODULE.md` von Python, die Renovate-Konfiguration
  des Kits und CHANGELOG mit `### Template` und „Nach dem Abgleich“ beschreiben R1 bis R8.
  — belegt: `just check-all` grün (7.002 Prüfungen), `just version-rule --since
  origin/main` OK; Texte in den Verlauf-Einträgen F-078a bis F-078d.

### Randfälle

- EC-1 — Extras, die einander ausschließen (`tool.uv.conflicts`) → `uv sync --all-extras`
  scheitert; das `MODULE.md` sagt, dass das Projekt dann seine Extras nennt und die
  Abweichung registriert.
- EC-2 — Eine schon versionierte `.pem` (etwa ein Test-Zertifikat) bleibt versioniert;
  „Nach dem Abgleich“ sagt das.
- EC-3 — Host `azure` oder `git` → kein actionlint in `mise.toml`, keine `ci.yml`;
  `check` überspringt actionlint, weil es keine Workflows gibt.
- EC-4 — Fragment `docker` aktiv, aber nur Compose-Dateien und keine `Dockerfile` im
  Wurzelordner → der Job endet erfolgreich mit Hinweis.
- EC-5 — Ein Projekt hat aus der Migration schon eigene Jobs für actionlint oder Docker →
  der Abgleich zeigt die Stelle als Konflikt oder doppelten Job; „Nach dem Abgleich“ sagt,
  wie man den eigenen Job entfernt.

### Nicht-Ziele

- Keine CI-Teile für Azure Pipelines — sie hat keinen Anhängepunkt, auch Module bringen
  dort keine Jobs.
- actionlint kommt nicht in die Toolchain des Kits selbst (bleibt wie in F-066).
- Kein Push von Images, kein Build über Compose, keine weiteren Fragmente mit CI-Teil.

### Tests

- AC-1 → Render-Fall: Die justfile des Python-Moduls ruft `uv sync --all-extras` auf;
  dazu einmal manuell in einem Wegwerf-Projekt mit Extra.
- AC-2 → Render-Fall mit `git check-ignore` für die sechs Muster, `git add -f` und eine
  versionierte Datei.
- AC-3 → Render-Fälle je Modul für die drei Texte.
- AC-4 → Render-Fall: jedes `check`-Rezept enthält den Aufruf; dazu einmal actionlint
  (`mise x actionlint@<aktuell> -- actionlint`) über die gerenderten Workflows und einen
  absichtlich kaputten.
- AC-5 → Render-Fälle mit und ohne Fragment und je Host; ein Fall für den Validator.
- AC-6 → manuell: der Befehl des Jobs einmal lokal mit und ohne `Dockerfile` und mit
  einer kaputten; actionlint ohne Fund.
- AC-7 → `just check-all`, `just version-rule --since origin/main`.

### Einbettung

- Template: `modules/python/justfile` und `MODULE.md`, `core/.gitignore`,
  `bug_report.yml`, `SECURITY.md`, `CODING-STANDARDS.md`, `core/mise.toml`, die fünf
  justfiles mit `check`, `modules/standards/docker.ci.yml` (neu) samt Katalog-README,
  MANIFEST.
- Plugin: Render in `template-sync.sh`; choose-stack (Fragment anhängen: Ankunft des
  CI-Teils); prep-step und step-done verweisen schon dorthin.
- Kit: `scripts/validate.py` (Prüfung der CI-Teile), Tests unter
  `tests/template-sync/`, `renovate.json` (Pins in `*.ci.yml` und `ci.part.yml` des
  Templates), CHANGELOG 3.11.0.
- Projekte bekommen alles über update-conventions; Python-Projekte installieren beim
  nächsten `just setup` die Extras nach, Projekte mit GitHub-CI brauchen `mise lock` für
  actionlint (der Abgleich bietet es an).
- Kein Widerspruch zu Zielen oder Nicht-Zielen; F-066 schließt actionlint nur für das Kit
  selbst aus.

### Offene Fragen

- [x] [CLARIFY] (nicht blockierend) Release: Wartet 3.11.0 auf ganz F-078, oder geht
  3.11.0 nach dem ersten Teilschritt (die fünf Korrekturen) raus und der CI-Teil in
  3.12.0? — entschieden 2026-12-02: 3.11.0 wartet auf ganz F-078.

### Entscheidungen

- 2026-12-02 — Der CI-Teil bleibt in F-078 (Nutzer; Empfehlung war eine eigene Aufgabe):
  Die Korrekturen stammen aus denselben Migrationsläufen.
- 2026-12-02 — `SECURITY.md` bekommt eine Regel statt der Tabelle, wie empfohlen; ein
  `template:adapt`-Punkt brächte nichts (siehe oben).
- 2026-12-02 — Alle gängigen Formate für Schlüssel, wie empfohlen, auch die Java-Keystores
  des Java-Moduls.
- 2026-12-02 — actionlint läuft in `just check` (Nutzer; Empfehlung war nur die
  GitHub-CI): lokal und in der CI dieselbe Prüfung.
- 2026-12-02 — Der Docker-Test kommt über einen erweiterten Fragment-Vertrag (Nutzer;
  Empfehlung war ein bedingter Schritt in der Core-CI): Fragmente können künftig weitere
  CI-Teile mitbringen.
- 2026-12-02 — Größe zuerst M gewählt; mit dem erweiterten Umfang L, vom Nutzer
  bestätigt.
- 2026-12-02 — Release 3.11.0 wartet auf ganz F-078 (Nutzer; Empfehlung war 3.11.0 nach
  den fünf Korrekturen, der CI-Teil in 3.12.0).
- 2026-12-02 — Ein CI-Teil kommt nur mit Skills an, die rendern, mergen und den Snapshot
  setzen. Brächte „Fragment anhängen“ ihn sofort, wiche `ci.yml` vom Snapshot ab, und
  step-done meldete eine unregistrierte Abweichung.

## Plan

**Größe:** L — etwa 20 Dateien in Template, Plugin, Validator, Tests und Renovate; der
Vertrag zwischen Skills und Template wird größer (CI-Teile von Fragmenten), und jede
Änderung erreicht alle Projekte über den Abgleich.

**Ansatz:**
- Die fünf Korrekturen sind Textänderungen an managed Dateien; die Render-Tests prüfen
  sie je Modul.
- actionlint steht an einer Stelle: ein neues Core-Skript `scripts/workflow-lint.sh`,
  das jedes `check`-Rezept aufruft (wie `features-index.sh`). Ohne `.github/workflows`
  endet es still; fehlt actionlint, meldet es das und endet mit Fehler; sonst gibt es
  den Exit-Code von actionlint weiter. Tests mit einem Stellvertreter für actionlint auf
  dem `PATH`, ohne echtes actionlint in der Toolchain des Kits.
- CI-Teile von Fragmenten nutzen den vorhandenen Anhängepunkt `# module:ci-jobs`: Der
  Render hängt nach dem Teil des Moduls die `<name>.ci.yml` der aktiven Fragmente an, in
  der Reihenfolge des Slots. Weil `ci.yml` nur bei Host `github` gerendert wird, kommen
  die Jobs nur dorthin. Ein Test-Fragment prüft den Mechanismus wie heute das
  Test-Modul den `ci.part.yml`.
- Renovate des Kits bekommt die Dateien `ci.part.yml` und `*.ci.yml` im Template als
  Fundstellen für GitHub-Actions; wie die Muster wirken, prüfe ich beim Bau in der
  Renovate-Doku.
- Verworfen:
  - actionlint als Zeile in jeder der fünf justfiles — fünfmal dieselbe Logik, ohne
    Test;
  - der CI-Teil sofort beim „Fragment anhängen“ — `ci.yml` wiche vom Snapshot ab (siehe
    Entscheidungen);
  - nur GitHub-CI für actionlint, ein bedingter Core-Schritt oder eine Begleithandlung
    für Docker (Entscheidungen des Nutzers).

### F-078a — Fünf Korrekturen

- Python-Modul: `setup` mit `uv sync --all-extras`, `MODULE.md` samt EC-1.
- `core/.gitignore` (R2), `bug_report.yml` (R3), `SECURITY.md` (R4), §13 der
  `CODING-STANDARDS.md` (R5).
- Render-Fälle für AC-1 bis AC-3, dazu einmal `just setup` in einem Wegwerf-Projekt mit
  Extra.
- CHANGELOG 3.11.0 mit `### Template` und „Nach dem Abgleich“ (EC-2).
- Erfüllt AC-1, AC-2, AC-3.

### F-078b — actionlint in just check

- `core/mise.toml`: `actionlint` im Block `host-github`.
- Neues Core-Skript `scripts/workflow-lint.sh` mit Kopf (Aufruf, Ausgaben, Exit-Codes),
  Zeile im MANIFEST; die fünf `check`-Rezepte rufen es auf.
- Tests: das Skript mit Stellvertreter (ohne Workflows, ohne actionlint, mit Fund, ohne
  Fund); Render-Fälle für die Rezepte und `mise.toml` je Host.
- Einmal echtes actionlint über die gerenderten Workflows je Modul und über einen
  kaputten Workflow.
- CHANGELOG.
- Erfüllt AC-4 (ohne den Docker-Job, der folgt in F-078d).

### F-078c — CI-Teile von Fragmenten

- Render in `template-sync.sh`; MANIFEST § Module contract und § Standards fragments;
  Katalog-README.
- Validator: zu jeder `<name>.ci.yml` eine `<name>.md`.
- Render-Fälle mit Test-Fragment: Reihenfolge nach dem Modul-Teil, ohne Fragment kein
  Job, Host `azure` und `git` ohne Fehler; ein Fall für den Validator.
- choose-stack („Ein Fragment anhängen“): Ankunft des CI-Teils mit dem nächsten Abgleich;
  prep-step und step-done verweisen schon dorthin.
- `renovate.json` des Kits.
- CHANGELOG.
- Erfüllt AC-5.

### F-078d — Docker-Job

- `modules/standards/docker.ci.yml` (R8), Katalog-README.
- actionlint über die `ci.yml` mit Docker-Job (Rest von AC-4).
- Manuell: der Befehl des Jobs mit und ohne `Dockerfile` und mit einer kaputten.
- CHANGELOG mit „Nach dem Abgleich“ (EC-5); am Ende `just check-all` und
  `just version-rule --since origin/main`.
- Erfüllt AC-6, AC-7.

**Erkennung:** Das Kit bekommt kein neues Werkzeug; actionlint kommt nur ins Template
(F-066 gilt weiter) und läuft hier einmal per `mise x`.
**Neue Config:** keine.

## Verlauf

### F-078a — fertig 2026-12-02

**Umgesetzt:**

- Python-Modul: `setup` ruft `uv sync --all-extras` auf; `MODULE.md` erklärt den Grund und
  was ein Projekt tut, dessen Extras einander ausschließen.
- `core/.gitignore`: ein Block „Key material“ mit `*.pem`, `*.key`, `*.p12`, `*.pfx`,
  `*.jks` und `*.keystore`, dazu der Hinweis auf `git add -f` oder eine `!`-Zeile.
- `bug_report.yml`: Platzhalter „e.g. operating system and version, runtime or toolchain
  and version“.
- `SECURITY.md`: Der Abschnitt „Supported versions“ nennt die Regel statt der Tabelle.
- §13 der `CODING-STANDARDS.md`: Der Vertrag für Fragmente ist der Abschnitt „Standards
  fragments“ des Manifests im coding-kit-Template, der nicht im Projekt liegt.
- `tests/template-sync/render.sh`: neue Fälle in `run_template_default_cases` — die
  justfile des Python-Moduls, die drei Texte im Render jedes vollen Moduls (docs-only,
  ts-node, go, rust, python), `git check-ignore` an einem gerenderten Projekt.
- CHANGELOG 3.11.0: fünf Punkte unter `### Template`, drei Hinweise unter „Nach dem
  Abgleich“.
- Belege:
  - Gruppe `render`: 1.467 Prüfungen, 0 Fehler; `just check` grün,
    `just version-rule --since origin/main` OK.
  - Gegenproben in Kopien des Kits, je eine Zeile zurückgenommen (uv ohne Extras,
    `*.jks`, `*.pem`, alter Platzhalter, Tabelle in `SECURITY.md`, Verweis auf
    `MANIFEST.md`): Jede macht die Gruppe rot, mit 3 bis 30 Fehlern.
  - Versuch mit dem echten uv an einem gerenderten Python-Projekt mit dem Extra `six`:
    `uv sync --all-extras` installiert es, ein zweiter Lauf lässt es stehen, `uv run`
    importiert es, das alte `uv sync` entfernt es; ohne Extras endet
    `uv sync --all-extras` mit Exit 0.
  - Der Befehl aus „Nach dem Abgleich“ (`git ls-files -ci --exclude-standard`) an einem
    Wegwerf-Repo: Er nennt nur die versionierte, jetzt ignorierte Datei.

**Entscheidungen:**

- Die Überschrift „Supported versions“ bleibt, damit der Abschnitt zu finden ist; nur
  die Tabelle ist ersetzt.
- AC-3 prüft die fünf vollen Module; die Stubs java und swift-ios rendern denselben Core.

**Abweichung vom Plan:** keine. Für den Versuch lief das uv-Programm direkt, weil mise der
`mise.toml` im Wegwerf-Projekt nicht vertraut.

**Funde:**

- Unabhängiges Review, ein Befund, am Code bestätigt und behoben: Die Schleifenvariable
  `gi` hieß wie der Render-Ordner `gi`; sie heißt jetzt `td_file`.

### F-078b — fertig 2026-12-02

**Umgesetzt:**

- `scripts/workflow-lint.sh` (Core, neu): Ohne `.github/workflows` endet es still; gibt
  es Workflows, aber kein actionlint, meldet es das und endet mit 1; sonst führt es
  actionlint im Wurzelordner des Projekts aus und gibt Funde und Exit-Code weiter. Der
  Kopf beschreibt Aufruf, Ausgaben und Exit-Codes.
- `check` der Core-justfile und der Module go, python, rust und ts-node ruft das Skript
  direkt nach der Prüfung des Index auf; die `MODULE.md` aller Module nennen den Aufruf.
- `core/mise.toml`: `actionlint = "1"` und `shellcheck = "0.11"` im Block `host-github`,
  leere Blöcke für `host-azure` und `host-git`.
- MANIFEST: Zeile für das Skript, Vertrag der Standard-Rezepte. Validator:
  `REQUIRED_RECIPES` als Paare, `check` braucht jetzt auch den Workflow-Lint.
- Tests: neue Gruppe `workflow-lint` (Stellvertreter für actionlint: ohne Fund, mit
  Fund, ohne Workflows, ohne actionlint; `mise.toml` je Host); in `render` der Aufruf je
  Modul; `tools_follow` überspringt Block-Marken.
- CHANGELOG 3.11.0: `### Template`, „Nach dem Abgleich“ für GitHub-Projekte, Validator
  und Tests.
- Belege:
  - Gruppen `workflow-lint` und `render`: 1.545 Prüfungen, 0 Fehler; `just check` grün,
    `just version-rule --since origin/main` OK.
  - Gegenproben in Kopien des Kits, je eine Zeile verfälscht (Schutz ohne Workflows,
    Exit-Code verschluckt, Prüfung auf fehlendes actionlint, Wechsel in den
    Projektordner, shellcheck-Pin, Aufruf im go-Rezept, Host-Block): Jede macht die
    Gruppen rot, mit 3 bis 456 Fehlern.
  - Echtes actionlint 1.7.12 mit shellcheck 0.11.0: Die gerenderten Workflows aller fünf
    Module (CI, CodeQL) haben keinen Fund; ein kaputter Workflow scheitert mit
    Syntaxfehler, unsicherem Ausdruck und Funden von shellcheck. Über das Skript in einem
    Git-Repo: sauber Exit 0, kaputt Exit 1 mit vier Funden.
  - `mise lock` und `template-sync.sh lock-check` an einem gerenderten GitHub-Projekt:
    actionlint und shellcheck sind für alle sieben Plattformen vollständig.

**Entscheidungen:**

- shellcheck kommt mit actionlint in die `mise.toml` (Nutzer, wie empfohlen): Die
  GitHub-Runner bringen shellcheck mit, lokal fehlt es oft; mit demselben Pin prüfen
  lokal und CI gleich.
- actionlint läuft ohne Argumente: So findet es die Workflows über das Git-Repository und
  liest eine `.github/actionlint.yaml` des Projekts.
- Leere Blöcke für `azure` und `git` zeigen, dass diese Hosts bewusst nichts bekommen;
  der Validator verlangt für jeden Host einen Block.

**Abweichung vom Plan:**

- shellcheck kam dazu (siehe Entscheidungen).
- Der Validator prüft den Aufruf jetzt mechanisch; dafür sind die Pflicht-Rezepte Paare
  statt einer Tabelle je Rezept.
- Der Test-Helfer `tools_follow` musste Block-Marken überspringen.

**Funde:**

- Außerhalb eines Git-Repos bricht actionlint ohne Argumente mit Exit 3 ab; Kit-Projekte
  sind immer Repos, der Kopf des Skripts sagt es.
- Unabhängiges Review, ein Befund, am Code bestätigt und behoben: Die `MODULE.md` aller
  sieben Module beschrieben `check` noch ohne den Workflow-Lint, docs-only schloss ihn
  sogar aus. Alle nennen ihn jetzt, docs-only auch actionlint und shellcheck bei
  GitHub.
- Offen bis F-078d: AC-4 braucht noch actionlint über die `ci.yml` mit Docker-Job.

### F-078c — fertig 2026-12-03

**Umgesetzt:**

- `template-sync.sh`:
  - `compose_ci_jobs` stellt die Jobs für `# module:ci-jobs` zusammen: das `ci.part.yml`
    des Moduls, dann die `<name>.ci.yml` neben jedem Fragment des Slots, in der
    Reihenfolge des Slots. Die Liste stammt aus `compose_slot`.
  - `join_parts` setzt die Teile beider Listen zusammen: ein wiederholter Schlüssel
    kommt einmal, jede Datei ohne Leerzeilen am Rand, eine Leerzeile zwischen zwei Teilen.
    `compose_slot` nutzt es jetzt ebenso.
  - `emit` setzt die Jobs einmal unter die Marke; `stage_source` legt die Arbeitskopie an,
    die vorher dreimal von Hand entstand.
- MANIFEST: § Module contract (Tabelle und Regeln der Zusammensetzung), § Standards
  fragments mit dem neuen Punkt „CI part“; README des Katalogs.
- choose-stack, „Ein Fragment anhängen“: Der CI-Job kommt mit dem Merge von `ci.yml` in
  choose-stack und update-conventions; hängen prep-step oder step-done ein Fragment
  allein an, sagen sie, dass er mit dem nächsten Abgleich kommt.
- Validator: `check_fragment_ci_parts` meldet eine `<name>.ci.yml` ohne `<name>.md`.
- `renovate.json` des Kits: Der Manager `github-actions` liest auch `ci.part.yml` der
  Module und `*.ci.yml` des Katalogs.
- Tests in `tests/template-sync/render.sh` mit drei Test-Fragmenten (zwei mit CI-Teil,
  eins ohne; go deklariert eins); Helfer `lines_in_order`, `two_blank_lines`,
  `job_count`.
- CHANGELOG 3.11.0.
- Belege:
  - Gruppe `render`: 1.524 Prüfungen, 0 Fehler; `just check` mit allen Gruppen grün,
    `just version-rule --since origin/main` OK.
  - Die Fälle: Modul-Job, dann die Fragmente in Slot-Reihenfolge; Leerzeilen zwischen
    den Jobs, nie zwei hintereinander; ein nicht aktives Fragment bringt keinen Job; ein
    doppelt genanntes einen; ohne Modul-Teil folgt der Job direkt der Marke; `azure`
    und `git` ohne `ci.yml` und ohne Fehler.
  - Validator an einem Klon mit einer verwaisten `orphan.ci.yml` und einer
    `docker.ci.yml`: genau ein Fund, für `orphan.ci.yml`.
  - Renovate-Doku (über Context7): eigene `managerFilePatterns` ergänzen die
    Standardmuster; die Muster treffen die CI-Teile, nicht die Fragment-Texte.
  - Gegenproben in Kopien des Kits, je eine Zeile verfälscht (kein Fragment-Teil, keine
    Entdopplung, kein Kürzen am Anfang und am Ende, keine Trennzeile, keine Einfügung,
    kein Modul-Teil): Jede macht die Gruppe rot, mit 3 bis 18 Fehlern.

**Entscheidungen:**

- Der CI-Teil liegt als `<name>.ci.yml` neben dem Fragment; `compose_ci_jobs` leitet ihn
  aus der Liste des Slots ab, so gelten Reihenfolge und Entdopplung des Slots ohne
  zweite Logik.
- Die neue Prüfung des Validators hat keinen automatischen Test: Die Katalog-Prüfungen
  des Validators haben kein Test-Gerüst; belegt ist sie durch den Lauf am Klon.

**Abweichung vom Plan:**

- `join_parts` und `stage_source` kamen dazu: Das Zusammensetzen stand nach dem ersten
  Bau zweimal im Skript (Befund 3 des Reviews), die Arbeitskopie dreimal.

**Funde:**

- Selbst-Review: Eine Zeile, die den Eintrag des Moduls übersprang, war überflüssig — für
  ihn gibt es nie einen CI-Teil —, und keine Gegenprobe hätte sie bemerkt; entfernt.
- Unabhängiges Review, drei Befunde, alle am Code bestätigt und behoben:
  1. Der Negativfall „ohne Fragment kein Job“ prüfte ein Projekt, das vor den
     Test-Fragmenten gerendert war, und konnte nie scheitern. Jetzt prüft er `tcd`, wo
     `zz-beta.ci.yml` bereitliegt, das Fragment aber nicht aktiv ist.
  2. Die Prüfung „eigene Leerzeilen gekürzt“ war auch ohne Kürzen grün, und die
     Leerzeile am Ende des Test-Teils prüfte nichts. Jetzt steht der Teil mit
     Leerzeilen zwischen zwei Jobs; jede ungekürzte gäbe zwei Leerzeilen hintereinander.
  3. Das Zusammensetzen war eine Kopie aus `compose_slot`; beide nutzen jetzt
     `join_parts`.
- Offen bis F-078d: AC-5 mit `FRAGMENTS=docker`.

### F-078d — fertig 2026-12-03

**Umgesetzt:**

- `modules/standards/docker.ci.yml` (neu): Job `docker-build` mit einem Kommentar zur
  Herkunft. Er checkt aus (gleicher Pin wie die Core-CI) und baut das Image aus der
  `Dockerfile` im Wurzelordner, ohne Tag für eine Registry und ohne Push; fehlt sie,
  gibt er einen Hinweis (`::notice::`).
- README des Katalogs: Die Zeile `docker` nennt den CI-Teil.
- `core/.github/workflows/ci.yml`: Der Kommentar an `# module:ci-jobs` nennt auch die
  Fragmente.
- Tests in `tests/template-sync/render.sh`: das Fragment `docker` mit und ohne, auf
  `azure`, dazu `same_checkout_pin`.
- CHANGELOG 3.11.0: `### Template` und „Nach dem Abgleich“ (EC-5).
- Belege:
  - `just check-all`: 7.002 Prüfungen, 0 Fehler; `just version-rule --since origin/main`
    OK.
  - Echtes actionlint 1.7.12 mit shellcheck 0.11.0 über die Workflows von go,
    docs-only und python mit Docker-Job, je in einem Git-Repo über
    `scripts/workflow-lint.sh`: kein Fund.
  - Das Schritt-Skript, wie es im gerenderten `ci.yml` steht, mit
    `bash -eo pipefail` und echtem Docker: ohne `Dockerfile` Hinweis und Exit 0, mit
    einer gültigen Build und Exit 0, mit einer kaputten (`RUN` in `scratch`) Exit 1.
  - Gegenproben in Kopien des Kits (anderer Checkout-Pin, umbenannter Job): beide rot.

**Entscheidungen:**

- Der Job baut ohne Tag und ohne Push; sein Image bleibt namenlos auf dem Runner. Ein
  Projekt, das veröffentlicht, braucht ohnehin einen eigenen Ablauf.
- `same_checkout_pin` hält den Pin des Jobs gleich dem der Core-CI; Renovate hebt beide
  zusammen.

**Abweichung vom Plan:**

- Der Kommentar an `# module:ci-jobs` und der Test auf den gleichen Pin kamen dazu.

**Funde:**

- Der erste Build-Versuch scheiterte am Testaufbau: Die `Dockerfile` kopierte
  `README.md`, die der Render ohne Seeds nicht hat; wiederholt mit `justfile`. Das
  namenlose Test-Image ist danach gezielt gelöscht.
- Unabhängiges Review, ein Befund, am Code bestätigt und behoben: Der Hinweis für
  Projekte mit eigenem Docker-Job ließ offen, welcher Job raus soll. Jetzt sagt er: der
  eigene, denn `docker-build` käme nach dem Löschen mit dem nächsten Abgleich zurück.
