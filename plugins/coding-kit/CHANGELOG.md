# Changelog

Eine Version für Plugin und Template, seit 1.0.0
(`plugins/coding-kit/.claude-plugin/plugin.json`, semver). Jede inhaltliche Änderung an
Skills, Hooks, Skripten oder Template bumpt die Version und bekommt hier einen Eintrag;
`scripts/version-rule.py` prüft das vor jedem Commit und in der CI. Ab 1.0.0 erscheint
jede Version zusätzlich als Git-Tag `vX.Y.Z` und GitHub-Release mit ihrem Abschnitt von
hier.

- **`### Template`:** Ändert ein Release Template-Inhalt (`template/`), beschreibt dieser
  Abschnitt, was in Projekten ankommt — `/update-conventions` zeigt ihn als
  Update-Fenster. Fehlt er, betrifft das Release Projekte nicht.
- **Eingefrorene Abschnitte** unten stammen aus der Zeit getrennter Repos und werden nicht
  mehr geändert. Stempel unter 1.0.0 (`.claude/template-version`) gehören zur alten
  Template-Reihe und lesen nur „project-template bis 0.16.0"; Aufgaben-Nummern des
  Templates heißen dort `TPL-NNN`.

## 3.23.0 — unveröffentlicht

Seed-Zonen lassen sich zurückstellen, platzieren und nach Themen teilen (F-075).

- **Zonen zurückstellen (`template-sync.sh`):** `snapshot --defer-zone NAME GRUND` stellt
  eine Zone zurück, die der Datei fehlt. Die Basis bleibt der Render; neben ihr hält
  `<Ziel>.deferred-zones` je Zone Datum und Grund, und eine erneut zurückgestellte Zone
  behält ihr Datum. `zones` meldet die Zone danach als `deferred` statt als abgewählt und
  setzt sie nur mit ihrem Namen ein; steht ihr Text noch ohne Marker da, legt es nur die
  Marker darum. Ein Snapshot ohne die Option lässt den Eintrag fallen. Das gilt auch für
  die Kit-Regeln (`--snapshot`): Der Hinweis beim Session-Start bleibt still, weil die
  Basis der Render bleibt. Der Vergleich (`compare`) rechnet weiter ohne Rückstellungen.
- **Zonen platzieren (`template-sync.sh zones`):** Eine neue Zone kommt hinter die Zone,
  die ihr im Template vorausgeht, nur noch, wenn keine Überschrift der Datei dazwischen
  liegt; sonst vor die erste Überschrift oder Zone, die ihr im Template folgt und in der
  Datei steht. `claude-graphiti` landet so direkt unter dem Titel statt mitten in „Status
  & where to start“, und eine fehlende `claude-startup` am Ende dieses Abschnitts statt
  hinter `claude-graphiti`. Mit `--at NAME ZEILE` setzt das Skript eine Zone vor eine
  genannte Zeile oder verschiebt eine vorhandene dorthin, etwa bei übersetzten
  Überschriften, die die Regel nicht findet. `zones` schreibt sein Ergebnis erst, wenn
  alle Prüfungen bestanden sind; eine Ablehnung lässt den Ausgabeordner leer.
- **choose-license:** zieht die Lizenz in der Projekt-CLAUDE.md über die neue Zone
  `claude-license` nach; ihr Diff zeigt nur noch die Lizenz. Fehlt die Zone, weil
  `claude-conventions` im Projekt noch ungeteilt ist, verweist der Skill auf den Abgleich.
  Behoben: Ohne Antworten-Datei rief der Skill für die Projekt-CLAUDE.md den Abgleich der
  Zonen ohne Render auf, den das Skript ablehnt; jetzt weist er nur auf die Lizenzzeile
  hin.
- **update-conventions:** Jede Zone, die der Datei fehlt, bekommt neben „einsetzen“ und
  „abwählen“ ein echtes „diesmal nicht“ mit Grund — auch eine neue Zone und in den
  Kit-Regeln. Der nächste Lauf bietet sie mit Datum und Grund wieder an: einsetzen,
  weiter zurückstellen oder abwählen. Der Skill zeigt, wo eine Zone landet, und setzt sie
  auf Ansage über das Skript an eine andere Stelle; ebenso verschiebt er eine vorhandene.
  Die Teilung von `claude-conventions` bietet er als einen Schritt an. Hängt eine Zone an
  Dateien, die in diesem Lauf nicht kommen, sagt er das und empfiehlt „diesmal nicht“.
  Steht in der Datei schon ein eigener Languages-Block, auch in einer anderen Sprache,
  bietet er an, ihn zu entfernen, statt ihn zu verdoppeln. Für Dateien ohne Marker
  beschreibt A3 Schritt 4 den Ablauf in vier Schritten: Marker als reine Wrapper,
  `zones` erneut, Template-Inhalt übernehmen, eigene Zeilen als Projekttext dahinter.
- **compare-template:** Der Agent `deviation-analyst` liest zurückgestellte Zonen als
  Rückstellung mit Datum und Grund, wie zurückgestellte Hunks. Behoben: Bei einem
  unveränderten Fund ohne Grund prüfte er nur neue Protokolle; jetzt auch die
  Rückstellungen, so dass ein später zurückgestellter Hunk oder eine später
  zurückgestellte Zone ihren Grund bekommt.

### Template

- **`claude-conventions` nach Themen geteilt:** Die Zone behält die Überschrift
  „Conventions“ und den Languages-Block; Git, Lizenz, Toolchain und Secrets stehen jetzt
  in eigenen Zonen (`claude-git`, `claude-license`, `claude-toolchain`,
  `claude-privacy`). So lässt sich jedes Thema einzeln übernehmen, zurückstellen, abwählen
  oder per Override schützen — etwa die Lizenzzeile in einem Projekt mit eigener
  Lizenzpolitik. Der Text bleibt derselbe. Beim nächsten Abgleich ist `claude-conventions`
  geändert (sie wird kürzer), und die vier neuen Zonen kommen direkt dahinter; zusammen
  übernommen steht derselbe Text an derselben Stelle wie vorher, mit je einer Leerzeile
  zwischen den Zonen.
- **Zurückgestellte Zonen:** Stellt ein Abgleich eine Zone zurück, steht neben ihrer
  Basis in `.claude/template-base/` eine Datei `<Ziel>.deferred-zones` mit Datum, Grund
  und Name. Sie ist erzeugt wie die übrigen Basen; nie von Hand ändern.
- **Abhängige Zonen:** MANIFEST § Seed sections nennt jetzt, welche Zonen von welchen
  Dateien abhängen: `claude-license` von `license-policy.txt` und
  `scripts/license-check.sh`, `claude-toolchain` und `readme-getting-started` von
  `mise.toml`, `justfile` und `lefthook.yml`.

## 3.22.0 — 2026-12-16

Jedes Projekt wählt, wie seine Abhängigkeiten aktuell bleiben (F-074).

- **Vorauswahl für neue Projekte:** Der Installer fragt nach Host und Commit-Adresse, wie
  neue Projekte ihre Abhängigkeiten aktualisieren — `none`, `alerts`, `security` oder `all`
  (vorgeschlagen) —, und schreibt die Antwort als `CODING_KIT_DEFAULT_UPDATES` in die
  Personal-Config. Die Kit-Regeln nennen den Schlüssel mit seinen Werten; ihr Kopf sagt
  jetzt auch, dass Host und Stufe neuer Projekte ohne Abgleich gelten.
- **`template-sync.sh default-updates` (neu):** nennt die Stufe, mit der ein neues Projekt
  auf einem Host beginnt. Bietet der Host die gewünschte Stufe nicht, nennt es die höchste
  darunter, nie eine höhere. `render-global` meldet den Schlüssel wie die anderen Werte als
  gesetzt, leer oder fehlend.
- **`scripts/dependency-updates.sh` (neu):** `check` liest, ob die Stufe eines Projekts
  greift. Auf GitHub nennt es, ob Renovate läuft (Dashboard oder Update-PRs, mit Datum und
  dem Hinweis „stale“ nach 30 Tagen ohne Änderung), einen offenen Onboarding-PR, die
  Updates, die im Dashboard auf Freigabe warten, Issues, Dependabot-Warnungen samt Zahl
  der offenen und die Sicherheitsupdates. Auf Azure DevOps erkennt es Renovate an den
  Branches `renovate/`; ohne solche Branches bleibt der Stand „unbekannt“, weil Updates,
  die auf Freigabe warten, keine anlegen. Als Letztes steht `ok` oder `mismatch` mit den
  Abweichungen. `apply` setzt auf GitHub Warnungen und Sicherheitsupdates auf den Stand
  der Stufe und liest danach nach. Die Renovate-App für ein Repo freizugeben bleibt ein
  Klick in ihren Einstellungen.
- **`template-sync.sh updates` (neu):** nennt Host und Stufe eines Projekts; das Prüfskript
  liest sie dort, damit die Stufen je Host an einer Stelle stehen.
- **new-project:** fragt nach dem Git-Host die Stufe der Abhängigkeits-Updates — nur die
  Stufen, die der Host bietet, vorgeschlagen aus `CODING_KIT_DEFAULT_UPDATES` —, nennt im
  Plan, was sie einrichtet, und schreibt sie in die Antworten. Auf GitHub setzt es die
  Dependabot-Schalter gleich mit. Bei `all` wartet es nach dem ersten Push bis zu fünf
  Minuten, ob Renovate anläuft; sonst nennt es die zwei möglichen Gründe und den Weg zu
  den Einstellungen der App und bietet „erneut prüfen“ oder „später“ an. Auf Azure DevOps
  nennt der Bericht, woran man Renovate im Web erkennt.
- **update-conventions:** prüft in jedem Lauf die Stufe der Abhängigkeits-Updates. Fehlt
  sie, schlägt er eine vor — mit `renovate.json` `all`, sonst nach den
  Dependabot-Schaltern oder der Vorauswahl — und trägt sie nach Bestätigung ein; ohne
  Bestätigung bleibt alles wie bisher, und der nächste Lauf fragt wieder. Bei einer
  Abweichung bietet er an: angleichen (auf GitHub setzt er die Schalter), die Stufe ändern
  oder diesmal nicht. Läuft Renovate nicht, nennt er die Gründe und den Weg zu den
  Einstellungen der App. Ein Stufenwechsel — aus diesen Fragen oder ohne Anlass mit dem
  neuen Argument `Stufe <stufe>` — bringt `renovate.json` mit dem Abgleich oder nimmt sie
  weg; ein Host-Wechsel fragt nach einer Stufe, die der neue Host bietet. Eine Migration
  prüft jetzt auch den Repo-Schutz und die Abhängigkeits-Updates, nicht nur die Erkennung.
  Der Bericht nennt die Stufe, bei Renovate das Datum der letzten Dashboard-Änderung,
  wartende Freigaben und offene Warnungen; `status` berichtet nur. Mit `global` fragt er
  auf bestehenden Rechnern einmal nach der Vorauswahl `CODING_KIT_DEFAULT_UPDATES`.
- **explain-level:** zählt nur noch die drei eigenen Werte, seit `render-global` auch die
  Vorauswahl der Abhängigkeits-Updates meldet.
- **`dependency-updates.sh --answers FILE`:** nimmt die Antworten aus einer anderen Datei,
  wie die Befehle von `template-sync.sh`; so prüft der Abgleich die neue Stufe, bevor er
  unter `.claude/` schreiben darf.
- **Behoben:** Ein Wert aus zwei Namen wie „azure git“ ging als Standard-Host durch — in
  `set-global`, in `default-host` und im Installer, der danach mit einer unklaren Meldung
  abbrach. Ebenso nahmen `set-global` und `render-global` ein Erklär-Niveau wie „junior
  fortgeschritten“ an und renderten still `junior`. Jetzt wird so ein Wert abgelehnt bzw.
  als ungültig gemeldet.

### Template

- **Neue Antwort `DEPENDENCY_UPDATES`:** `none` (nichts), `alerts` (der Git-Dienst warnt
  vor bekannten Sicherheitslücken), `security` (er warnt und öffnet Pull Requests, die sie
  beheben) oder `all` (Renovate schlägt jedes Update vor). `renovate.json` kommt nur noch
  bei `all` ins Projekt. Fehlt der Wert, bleibt alles wie bisher: `all` auf GitHub und
  Azure DevOps, `none` ohne Host. Welche Stufen ein Git-Dienst bietet, steht in MANIFEST
  § Hosts: GitHub alle vier, Azure DevOps `none` und `all`, nur Git `none`. Einen Wert, den
  der Git-Dienst nicht bietet, lehnt der Render ab; der Abgleich fragt dann nach einer
  Stufe, die er bietet. Bestandsprojekten schlägt der Abgleich eine Stufe vor (siehe
  update-conventions oben).
- **Renovate nur noch, wo es läuft:** Die Standards-Fragmente von python und ts-node sagten,
  Renovate halte die Abhängigkeiten aktuell; jetzt gilt das nur mit der Stufe `all`, sonst
  hebt das Projekt sie selbst an. Ebenso der Kommentar zur mise-Version in
  `azure-pipelines.yml`.

## 3.21.0 — 2026-12-14

Der Abgleich prüft, ob ein Projekt den Vertrag erfüllt, und nennt jede Lücke (F-073).

- **Pflicht-Rezepte der justfile:** update-conventions prüft in jedem Lauf, ob die justfile
  alle Rezepte hat, die die Skills aufrufen, und ob `just check` die Index-Prüfung, den
  Workflow-Lint und das Lizenz-Gate startet. Für jede Lücke bietet es an, das Fehlende aus
  der Vorlage einzufügen, mit Diff und Bestätigung. Bisher blieb eine alte justfile mit
  `keep`-Zeile unbemerkt, obwohl dort etwa `just features-index` fehlte.
- **Grenze der Prüfung:** Sie liest nur die justfile und ihre Importe. Startet `check` eine
  der Prüfungen über ein eigenes Skript oder in einem String (`sh -c "…"`), meldet sie
  trotzdem eine Lücke; der Skill schaut deshalb vor dem Angebot in das Rezept.
- **Projekte ohne justfile:** Der Abgleich verlangt am Ende kein `just check` mehr, sondern
  nimmt die eigenen Checks des Projekts aus CLAUDE.md oder README. Nennt das Projekt keine,
  sagt er das und meldet nichts als grün.
- **Fehlender Slot für die Standards-Fragmente:** Fehlt in der `CODING-STANDARDS.md` das
  Markerpaar `module:coding-standards`, sagt update-conventions das und fragt, ob es ihn
  reparieren soll, bevor es Fragmente anbietet. Bisher galten die Fragmente des Moduls dann
  als abgedeckt, obwohl keine ihrer Regeln im Projekt stand. choose-stack nennt den
  fehlenden Slot vor dem Einbau eines Moduls.
- **Eigener Text im Slot geht nicht mehr verloren:** Standen im Slot noch keine Fragmente,
  ersetzte das Einsetzen des ersten alles, was dort stand, ohne es zu sagen. Jetzt weicht
  nur noch der Platzhaltertext der Vorlage, eigener Text bleibt stehen.
- **Projekte ohne `mise.toml`:** Die Prüfung der Lock-Datei sagt das in einer Zeile, statt
  mit einem Fehler abzubrechen.
- **Vollständiger Vergleich (compare-template):** führt fehlende Pflicht-Rezepte und
  Prüfungen im Bereich Vertrag auf, ebenso eine fehlende justfile. Beim nächsten Vergleich
  kommen sie als neue Funde hinzu.
- **`template-sync.sh`:** Der neue Befehl `recipe-check` liest die justfile als Text und
  führt nichts daraus aus. `detect` beginnt ohne unversehrten Slot mit der Zeile `slot
  <datei> <missing|broken>`, und ein vom Modul deklariertes Fragment ist dann `missing`.
  `lock-check` gibt ohne `mise.toml` die Zeile `mise none` aus und endet mit 0.

### Template

- **Keine Datei in Projekten ändert sich.** Nur der Vertrag im MANIFEST beschreibt die neuen
  Prüfungen. Der nächste Abgleich kann aber Lücken nennen, die es schon länger gibt: in der
  justfile oder beim Slot der `CODING-STANDARDS.md`.

## 3.20.0 — 2026-12-14

Das Lizenz-Gate prüft in Workspaces alle Pakete, und das Kit erkennt Workspaces (F-072).

- **Workspaces werden erkannt:** Liegen mehrere Pakete in einem Repo (pnpm, npm, Yarn, Bun,
  uv oder `go.work`), sagt das Kit, dass die Rezepte des Moduls für das Paket im Root
  gemacht sind. Alle Pakete prüft nur das Lizenz-Gate, und auch das nicht in jedem Fall,
  etwa nicht in einem Unterordner; die Bedingung je Sprache steht in der `MODULE.md` des
  Moduls. update-conventions meldet es im Abgleich, choose-stack vor der Wahl des Moduls,
  prep-step beim Planen und step-done, wenn ein Schritt den Workspace anlegt. Es ist nur ein
  Hinweis: Kein Skill fragt etwas oder schreibt eine Zeile, und der vollständige Vergleich
  führt ihn nicht als Abweichung.
- **`template-sync.sh detect`:** Zeile `workspace <modul> uncovered` mit allen Fundorten
  und Signal `workspace:` mit `pnpm`, `npm`, `uv` oder `go`. Eine `pnpm-workspace.yaml`,
  die nur Einstellungen enthält, zählt nicht.

### Template

- **`just license-check` in Workspaces (ts-node, python, go):** prüft die
  Laufzeit-Abhängigkeiten aller Pakete des Repos. Bisher war es nur das Paket im Root: Mit
  pnpm (ab 12.7 und in neueren 11er-Versionen) und uv meldete das Gate dann oft 0 geprüfte
  Pakete und war grün. Mit `go.work` blieben unter Linux die übrigen Module ungeprüft, auf
  dem Mac brach das Rezept mit einer awk-Meldung ab. rust prüfte schon alle Pakete. In einem
  Projekt mit nur einem Paket ändert sich nichts.
- **In einem Workspace kann das Gate nach dem Abgleich rot werden,** weil es manche Pakete
  zum ersten Mal prüft. Die Meldung nennt Paket und Lizenz: entweder die Lizenz mit `allow`
  erlauben, das Paket mit `except` und einem Grund ausnehmen (beides in
  `license-policy.txt`) oder das Paket ersetzen.
- **Nichts geprüft ist ein Fehler:** Nennt das Lizenz-Werkzeug kein einziges Paket, obwohl
  das Projekt Laufzeit-Abhängigkeiten hat, ist das Gate rot und sagt das. Ohne
  Abhängigkeiten bleibt es grün.
- **ts-node, `just license-check`:** zeigt den Fehler, wenn pnpm scheitert. Bisher war das
  Gate dann rot ohne Grund.
- **`HOW-TO-CODE-WITH-CLAUDE.md`:** nennt den Workspace-Hinweis bei der Erkennung in
  `/step-done`.
- **Projekte mit eigenem Lizenz-Rezept** vergleichen es am besten mit dem neuen: bei pnpm
  fehlt meist `--recursive`, bei uv `--all-packages` mit `--no-emit-workspace`, bei go der
  Ordner jedes Moduls aus `go list -m`.

## 3.19.0 — 2026-12-13

Releases per Tag für alle Module, mit Prüfung vorab und fertigen Archiven für Rust und Go
(F-117).

- **choose-stack:** beschreibt, dass ein Fragment eine eigene Workflow-Datei mitbringen kann
  und wann sie ins Projekt kommt.
- **new-project:** Sagt der Nutzer erst im Interview Ja zu einem Fragment mit CI- oder
  Workflow-Teil, kommt dieser Teil gleich mit, nicht erst beim nächsten Abgleich.
- **`template-sync.sh lock-check`:** liest bei `runs-on: ${{ matrix.os }}` die Werte, die im
  Workflow stehen. Bisher galt das System als unbekannt: Der Skill fragte nach, und eine
  Lücke in der `mise.lock` für macOS oder Windows hielt den Commit nicht auf.

### Template

- **Fragment `release` (neu, Eigenschaft „project publishes numbered versions“):** Regeln für
  Releases — eine `CHANGELOG.md` für Nutzer, die Schritte bis zum Tag, was nach einem
  gescheiterten Lauf zu tun ist. Auf GitHub bringt es den Workflow `release.yml` mit: Ein
  gepushter Tag `vX.Y.Z` wird mit `just check` und `just release-check` geprüft und danach
  mit seinem Abschnitt aus der `CHANGELOG.md` veröffentlicht. Scheitert etwas, erscheint
  nichts. Schreiben darf nur der letzte Job, und der führt keinen Code des Projekts aus. Der
  Abgleich fragt, ob das Projekt Versionen veröffentlicht, bis es sich entscheidet; ohne Ja
  ändert sich nichts.
- **Fragmente können einen eigenen Workflow mitbringen:** Aus `<name>.workflow.yml` neben dem
  Fragment wird `.github/workflows/<name>.yml`, nur auf GitHub und nur, solange das Fragment
  im Projekt ist.
- **Hat ein Projekt schon eine eigene `.github/workflows/release.yml`,** zeigt der Abgleich sie
  als Unterschied, sobald das Fragment dazukommt. Entweder die des Templates übernehmen oder
  die eigene mit dem Grund in `.claude/convention-overrides.md` eintragen.
- **`just release-check vX.Y.Z` (neu, alle Module):** sagt vor einem Release, ob alles
  zusammenpasst: Der Tag hat die Form `vX.Y.Z`, `CHANGELOG.md` hat einen Abschnitt
  `## [X.Y.Z] - JJJJ-MM-TT` mit Inhalt, und das Projekt nennt dieselbe Version. Gelesen wird
  sie bei rust aus jedem Paket des Workspace, bei python aus der `pyproject.toml`, bei ts-node
  aus der `package.json`; bei go und docs-only steht sie nur im Tag. Das Rezept nennt alles auf
  einmal, was nicht passt, und ändert nichts. Es gehört nicht zu `just check`: Ein Projekt
  ohne Releases braucht keine `CHANGELOG.md`.
- **`scripts/release.sh` (neu):** macht die Prüfung, gibt mit `notes vX.Y.Z` den Text des
  Abschnitts aus, etwa für ein GitHub-Release, und packt mit `pack ORDNER` die Archive.
- **rust und go, `just dist` (neu):** baut für das eigene System oder für die genannten je ein
  Archiv in `dist/`, mit allen Programmen des Projekts, README, Changelog, Lizenzdateien und
  den Lizenztexten von allem, was im Programm steckt, dazu eine SHA-256-Datei. Mit dem
  Fragment `release` baut der Workflow nach einem Tag fünf davon — macOS (Apple Silicon und
  Intel), Linux (x86-64 und ARM, auf jeder Distribution lauffähig) und Windows (x86-64) — und
  hängt sie an das Release; vorher laufen auf jedem System die Tests. Eine Bibliothek bekommt
  keine Archive, ihr Release erscheint trotzdem.
  - Der Benutzername bleibt draußen: Den Pfad des Home-Ordners, den Rust und Go sonst ins
    Programm schreiben, entfernt das Rezept.
  - rust: Compiler-Schalter unter `[build]` in `.cargo/config.toml` und aus der Variablen
    `RUSTFLAGS` wirken dabei nicht. Schalter, die jeder Bau braucht, gehören unter
    `[target.'cfg(all())']`.
  - go: Gebaut wird ohne C-Code. Ein Projekt, das ihn braucht, setzt `CGO_ENABLED=1`; braucht
    ihn ein Programm des Projekts selbst, hält das Rezept sonst an.
- **rust und go, `just notices` (neu):** schreibt die Lizenztexte für ein Zielsystem. Ein Paket
  mit nicht erlaubter Lizenz oder ohne Lizenztext hält den Bau an; erlaubt wird weiter nur in
  der `license-policy.txt`.
  - rust nutzt cargo-about. Das Werkzeug holt erst dieses Rezept; kein Projekt installiert es.
    Neu im Projekt sind `scripts/notices.hbs` (Form des Textes) und
    `scripts/notices-musl.txt` (Hinweis zur C-Bibliothek, die in jedem Linux-Programm steckt).
  - go sammelt die Texte mit `scripts/notices.sh` (neu) und prüft die Lizenzen je System: Ein
    Windows-Programm kann Module enthalten, die das Gate auf Linux nie sieht.
- **Hat ein Projekt schon ein eigenes Rezept `release-check`, `dist` oder `notices`,** steht
  es nach dem Abgleich doppelt im justfile, ohne dass der Merge einen Konflikt meldet, und
  just lehnt dann jedes Rezept ab, auch `just check`. Dasselbe gilt für die Variablen
  `this_system` und, bei rust, `cargo_about`. Vor dem Übernehmen eine der beiden Fassungen
  streichen. Eigene Dateien mit den Namen der neuen (`scripts/release.sh`, `scripts/notices.sh`,
  `scripts/notices.hbs`, `scripts/notices-musl.txt`) zeigt der Abgleich als Unterschied. Soll
  eine bleiben, gehört sie mit dem Grund in `.claude/convention-overrides.md`, und die Rezepte
  des Templates, die sie aufrufen, weichen.

## 3.18.0 — 2026-12-12

Fuzzing für Rust-Projekte (F-104); geprüfte Importgruppen in Go-Projekten (F-119); lesbare
Rezeptliste in `just --list` (F-118).

### Template

- **Modul rust, `just fuzz` (neu):** füttert jedes Ziel in `fuzz/` mit zufälligen Eingaben,
  20 Sekunden lang oder so lange, wie das Argument sagt (`just fuzz 300`). Ein Absturz oder
  eine Eingabe, die länger als 10 Sekunden braucht, beendet das Rezept mit einem Fehler;
  die Ausgabe nennt die Eingabe als Datei und als Base64, sodass ein Fund aus der CI lokal
  nachstellbar ist. Es läuft mit dem Rust des Projekts, ohne Nightly, deshalb ohne
  Speicherprüfung: Fehler in `unsafe`-Code findet es nicht. cargo-fuzz holt mise nur für
  dieses Rezept, `mise.toml` und `mise.lock` bleiben, wie sie sind. Ohne Fuzz-Crate nennt
  das Rezept den Befehl, der eines anlegt.
- **Fragment `rust-fuzz` (neu, Signal `file:fuzz/Cargo.toml`):** Regeln fürs Fuzzing — ein
  Ziel je Parser für fremde Eingaben, der Parser in einer Bibliothek, erfundene Seeds statt
  echter Daten, ein Fund wird zuerst ein Regressionstest. Es nennt auch den Lauf von Hand
  mit Nightly und Speicherprüfung, der sich bei `unsafe`-Code lohnt. Auf GitHub bringt es
  den Job `fuzz` mit, der `just fuzz` nach jedem Push auf `main` ausführt, nicht bei Pull
  Requests: Ein Zufallsfund soll keine fremde Änderung aufhalten. Ein Projekt mit `fuzz/`
  im Root bekommt das Fragment vorgeschlagen. Ohne das Modul rust fehlt dem Job das Rezept `fuzz`; das
  Projekt legt es selbst an oder lehnt das Fragment ab.
- **Modul rust, `just check`:** prüft ein vorhandenes Fuzz-Crate mit — Format und clippy
  (neues Rezept `fuzz-check`) und Warnungen zu `fuzz/Cargo.toml` (`manifest-check`). So
  fällt auf, wenn eine Änderung am Parser ein Fuzz-Ziel bricht; gefuzzt wird dabei nicht.
  `just setup` und `just format` nehmen das Crate mit. Projekte ohne `fuzz/Cargo.toml`
  merken davon nichts.
- **Hat ein Projekt schon ein eigenes Rezept `fuzz` oder `fuzz-check` oder eine Variable
  `cargo_fuzz`,** steht sie nach dem Abgleich doppelt im justfile, ohne dass der Merge
  einen Konflikt meldet, und just lehnt dann jedes Rezept ab, auch `just check`. Vor dem
  Übernehmen eine der beiden Fassungen streichen. Soll die eigene bleiben, etwa mit Nightly
  und Speicherprüfung, die des Templates streichen und das justfile mit dem Grund in
  `.claude/convention-overrides.md` eintragen.
- **Hat ein Projekt schon ein Fuzz-Crate,** prüft `just check` es ab jetzt mit. Seine
  `fuzz/Cargo.lock` muss committet und aktuell sein, sonst ist das Gate rot
  (`cargo update --workspace --manifest-path fuzz/Cargo.toml`).
- **Modul go, `.golangci.yml`:** schaltet den Formatierer gci ein, der die Importgruppen
  prüft: Standardbibliothek, fremde, eigene Pakete. Bisher fiel ein eigener Import zwischen
  den fremden nicht auf. goimports bleibt an, es ergänzt fehlende Importe. Den Modulpfad
  liest gci aus der `go.mod`, in der Config gibt es nichts anzupassen. Liegt die `go.mod`
  nur in einem Unterordner, muss golangci-lint dort starten, auch in `just format`: Im Root
  bricht es mit der neuen Config ab, und mit ihm der Pre-Commit-Hook.
- **Go-Projekte nach dem Abgleich:** `just check` ist rot, wenn Importe falsch gruppiert
  sind, bis `just format` einmal lief. Es ändert nur Importzeilen und Leerzeilen, und das
  Ergebnis besteht auch die alte Config. Deshalb das Umformatieren am besten als eigenen
  Commit sichern, vor dem Commit des Abgleichs. Wer ihn aus `git blame` heraushalten will,
  trägt den Hash des Umformatierungs-Commits in eine Datei `.git-blame-ignore-revs` im Root
  ein: Die Blame-Ansicht von GitHub liest sie von selbst, lokal geht es mit
  `git blame --ignore-revs-file .git-blame-ignore-revs <Datei>`. Die Datei nicht fest in die
  Git-Config eintragen: `git blame` bricht sonst in jedem Checkout ohne sie ab.
- **Core und alle Module, `just --list`:** zeigt je Rezept eine Zusammenfassung. Bisher
  stand bei einigen Rezepten nur der letzte Satzrest des Kommentars, weil just nur die
  letzte Zeile darüber anzeigt: überall bei `bump-tools`, in den Modulen bei
  `license-check`, im Modul rust auch bei `setup`, `lint`, `manifest-check`, `audit` und
  `format` (F-118). Es ändern sich nur Kommentare. Wer einen davon selbst umgeschrieben hat,
  sieht im Abgleich einen Konflikt, der nur Kommentarzeilen betrifft.
- **Fragment des Moduls rust und `MODULE.md`:** Ein Parser für fremde Eingaben bekommt ein
  Fuzz-Ziel. cargo-fuzz steht nicht mehr unter den optionalen Werkzeugen, die Nightly
  brauchen.

## 3.17.1 — 2026-12-12

Korrektur für `repo-protection.sh` unter gawk (F-116).

- **`repo-protection.sh`:** Der Vergleich der Rulesets nutzte eine awk-Variable namens
  `include`, die gawk reserviert. Unter gawk brach er deshalb ab, `check` meldete ein
  abgeschaltetes oder verändertes Ruleset als `active`, und `apply` stellte es nicht
  wieder her. Die Variable heißt jetzt `pattern`. Scheitert awk beim Vergleich oder beim
  Erzeugen eines Rulesets, endet das Skript mit Exit 1, statt eine fehlende Abweichung
  anzunehmen. Betroffen waren Rechner, auf denen awk gawk ist, etwa Fedora und Arch;
  unter macOS und mawk arbeitete 3.17.0 richtig.

## 3.17.0 — 2026-12-12

Schutz für GitHub-Repos: Rulesets und unveränderliche Releases (F-114).

- **`repo-protection.sh`** (neu): prüft (`check`) und richtet ein (`apply`) den Schutz
  eines GitHub-Repos — zwei Rulesets ohne Ausnahmen, `coding-kit-default-branch`
  (Standard-Branch: kein Löschen, kein Force-Push) und `coding-kit-release-tags` (Tags
  `v*`: kein Löschen, kein Verschieben, Anlegen erlaubt), dazu unveränderliche Releases.
  Die drei Teile sind ein Paket: Lässt GitHub die Rulesets nicht lesen (privates Repo im
  Free-Plan), meldet `check` den Schutz als `unavailable`, und `apply` ändert nichts.
  Rulesets mit anderem Namen listet das Skript nur. `apply` liest nach dem Einrichten
  zurück und endet nur bei aktivem Schutz erfolgreich; ein zweiter Lauf schreibt nichts.
- **`/coding-kit:update-conventions`:** Auf GitHub mit angemeldetem `gh` prüft der
  Abgleich den Repo-Schutz (`repo-protection.sh check`). Fehlt er, fragt er bis zur
  Entscheidung _(Default: diesmal nicht)_: Ja richtet ihn ein und nimmt den Block
  `repo-protection` in `OPTIONAL` der Antworten, sobald das Zurücklesen `active` ergibt;
  dauerhaft nein wird die Rules-Zeile `setting:repo-protection`. Ist der Schutz
  eingerichtet, aber ein Ruleset abgeschaltet oder geändert, bietet der Lauf das
  Wiederherstellen an; ist er nicht mehr verfügbar — etwa ein Repo im Free-Plan, das in
  den Settings privat gestellt wurde —, das Entfernen des Blocks. Mit der Prämisse
  `public` von go-public gilt die Frage dem Schutz nach dem Übergang. `status` meldet
  nur; `revise` bietet eine Ablehnung zum Austragen an, wenn der Schutz inzwischen aktiv
  ist.
- **`/coding-kit:new-project`:** Auf GitHub richtet der Skill den Repo-Schutz gleich nach
  dem Anlegen des Repos ein (§ 4a), damit der Render weiß, ob der Block
  `repo-protection` in die `CONTRIBUTING.md` gehört — er kommt nur in `OPTIONAL`, wenn
  das Zurücklesen `active` ergibt. Der Plan nennt den Schutz und lässt ihn abwählen;
  abgewählt wird er die Rules-Zeile `setting:repo-protection`. Bei einem privaten Repo
  ohne bezahlten Plan bleibt er übersprungen, und der Abschlussbericht verweist auf
  go-public.
- **`/coding-kit:go-public`:** Der Nachzug fragt über die Prämisse `public` nach dem
  Repo-Schutz und nimmt den Abschnitt dazu in den Nachzug-Commit; eingerichtet wird er
  nach dem Übergang (in Fall C nach dem Nachzug-Commit), der Abschluss-Check prüft ihn.
  Die Anleitung zum Umschreiben der Historie nennt für ein geschütztes Repo den
  Notfallweg: Secret rotieren, beide Rulesets kurz abschalten, und dass Tags
  unveränderlicher Releases dem Umschreiben nicht folgen.

### Template

- **`CONTRIBUTING.md`:** neuer optionaler Block `repo-protection` — ein Abschnitt
  „Repository protection“ mit dem Notfallweg (Secret rotieren, die blockierenden Rulesets
  kurz abschalten, die Handlung, wieder einschalten) und ein Satz beim Umschreiben der
  Historie, der auf ihn verweist. Er steht nur da, wenn `OPTIONAL` `repo-protection`
  enthält; `/coding-kit:update-conventions` (oben) bietet ihn an, sobald der Schutz
  eingerichtet ist. Ohne den Block ändert sich an der Datei nichts.
- **`.claude/convention-overrides.md`** (Zone `overrides-head`): erklärt die Rules-Zeile
  `setting:repo-protection`.
- **`HOW-TO-CODE-WITH-CLAUDE.md`:** Die Beschreibungen von `/update-conventions` und
  `/go-public` nennen den Repo-Schutz.
- **MANIFEST:** § Hosts beschreibt den Repo-Schutz, § Markers und § Answers den Block
  `repo-protection`, § Deviation registry die Rules-Zeile `setting:repo-protection`.

## 3.16.0 — 2026-12-12

Regeln für quantensichere Kryptografie (F-105); der Abgleich fragt nach offenen
Eigenschafts-Fragmenten (F-115).

- **`template-sync.sh detect`:** Ein voller Lauf — ohne `--changed` und ohne eigene
  Signale — listet zusätzlich jedes Eigenschafts-Fragment des Katalogs in einer Zeile
  `characteristic` mit Zustand und dem Wortlaut der Eigenschaft: `covered` (im Slot oder
  vom Modul deklariert), `declined` (Rules-Zeile `fragment:NAME`), sonst `open`. Die
  Zeilen stehen nach Modulen und Fragmenten, vor den Tools. `compare` übernimmt sie nicht
  in seine Befunde: Eine offene Eigenschaft ist eine Frage, keine Abweichung.
- **`/coding-kit:update-conventions`:** Die Erkennung fragt je offenem
  Eigenschafts-Fragment, ob die Eigenschaft auf das Projekt zutrifft (Default: diesmal
  nicht): Ja hängt das Fragment an wie ein fehlendes, dauerhaft nein wird eine Rules-Zeile
  `fragment:NAME`, diesmal nicht fragt beim nächsten Lauf wieder. Der Modus `status` nennt
  offene Eigenschaften nur. Eine abgelehnte Eigenschaft bietet die Registry-Revision nicht
  mehr zum Austragen an, weil `detect` sie als `declined` meldet. Der Modus `revise` ruft
  dafür jetzt die Erkennung auf; vorher fehlte ihm die Grundlage, um eine Ablehnung
  auszutragen.

### Template

- **Fragment `cryptography` (neu, Eigenschaft „project encrypts, signs or manages keys
  itself“):** Schlüsselaustausch und Public-Key-Verschlüsselung hybrid — ein klassisches
  Verfahren und ML-KEM-768 oder ML-KEM-1024 zusammen, die Konstruktion aus der Bibliothek
  oder dem Protokoll, nie selbst kombiniert. Der klassische Teil nutzt nur Standardkurven
  der Bibliothek, kein RSA für neuen Schlüsselaustausch. Nur TLS 1.3 mit der hybriden
  Gruppe zuerst, wo das Projekt TLS selbst konfiguriert; symmetrisch 256-Bit-Schlüssel;
  Hashes ab SHA-256. Signaturen bleiben austauschbar, langlebige sind hybrid oder
  hash-basiert; kein Classic McEliece in neuen Entwicklungen; jede Ausnahme wird ein ADR.
  Grundlage sind BSI TR-02102-1 (Version 2026-01), der BSI-Hinweis zu Classic McEliece und
  NIST IR 8547. Neue Projekte bekommen das Fragment über das Anforderungs-Interview,
  Bestandsprojekte fragt der Abgleich danach (`/coding-kit:update-conventions`, oben).
- **`CODING-STANDARDS.md`, §8:** Der Punkt „No hand-rolled crypto/auth“ nennt das Fragment
  `cryptography` für Projekte, die selbst verschlüsseln, signieren oder Schlüssel
  verwalten; fehlt es, fragt `/coding-kit:update-conventions` danach. Abschnittsnummern
  und Überschriften bleiben. Ohne eigene Änderung kommt die Datei als `template-only`;
  eigene Änderungen an anderen Stellen bleiben erhalten (`merged`).
- **Fragment `api-design`:** Sensible Felder werden mit den Verfahren aus `cryptography`
  verschlüsselt; die Regel zum Passwort-Hashing bleibt. Der Abgleich bietet das Fragment
  einzeln an.
- **Fragment `nginx`:** TLS endet mit nur TLS 1.3 (`ssl_protocols TLSv1.3;`) und der
  hybriden Gruppe zuerst (`ssl_ecdh_curve X25519MLKEM768:X25519;`); `X25519` bleibt als
  Rückfall. Fehlt der TLS-Bibliothek der Installation die hybride Gruppe, wechselt das
  Projekt auf ein Image oder Paket, das sie hat; bis dahin ist die Lücke ein ADR, wie ein
  Client, der TLS 1.2 braucht. Die Regel ersetzt „a modern cipher suite“. Der Abgleich
  bietet das Fragment einzeln an; die eigene nginx-Konfiguration ändert er nicht, sie
  zieht jedes Projekt selbst nach.
- **`HOW-TO-CODE-WITH-CLAUDE.md`:** Die Beschreibung von `/update-conventions` nennt die
  Frage nach Eigenschafts-Fragmenten. Ohne eigene Änderung kommt die Datei als
  `template-only`; eigene Änderungen an anderen Stellen bleiben erhalten (`merged`).

## 3.15.0 — 2026-12-11

Neue Regeln aus der Projektpraxis für TypeScript, React, APIs, Docker und neue
Dependencies (F-088) sowie für Tests (F-089).

### Template

- **Fragment `typescript-lang`:** vier neue Regeln, jede mit ihrem Grund — kein eigenes
  `enum` (Node führt eine `.ts`-Datei mit `enum` nicht direkt aus), `interface` für
  Objektformen und `type` für Unions und Kompositionen, nie `@ts-ignore` und
  `@ts-expect-error` nur mit Grund, keine Default-Exporte außer dort, wo ein Framework
  oder Werkzeug einen verlangt. Der Abgleich bietet das Fragment einzeln an.
- **Modul ts-node, `biome.json`:** schaltet `noEnum` und `useConsistentTypeDefinitions`
  als Fehler ein. Nach dem Abgleich scheitert `just check` an jedem `enum` und jedem
  `type X = { … }`; Unions, `A & { … }`, Mapped Types, `declare enum` und ein `enum` aus
  einer fremden Bibliothek bleiben erlaubt. Beheben: `type X = { … }` schreibt
  `pnpm exec biome check --write --unsafe` zu `interface X { … }` um — `just format`
  tut es nicht, Biome hält die Korrektur für unsicher; ein `enum` wird von Hand zu einer
  Union oder einem `as const`-Objekt. Wer erst später umstellt, behält die alte
  `biome.json` als Abweichung mit Grund. Ohne eigene Änderung kommt die Datei als
  `template-only`; eigene Änderungen an anderen Zeilen bleiben erhalten (`merged`).
  Default-Exporte prüft das Gate nicht: Seiten, Layouts und Config-Dateien brauchen sie.
- **Fragment des Moduls ts-node und `MODULE.md`:** nennen die Regeln des Gates und den
  Grund, warum Default-Exporte ungeprüft bleiben.
- **Fragment `react`:** Event-Handler heißen `handle…`, Callback-Props `on…`; jeder
  asynchrone Handler fängt seine Fehler ab und zeigt sie an, als Toast oder Feldfehler.
  API-Fehler erreichen den Nutzer über ihren `code` als Übersetzungsschlüssel, nie über
  den Text des Servers.
- **Fragment `api-design`:** Die Fehlerhülle wird `{ code, error, details? }`. `code` ist
  Pflicht und stabil, etwa `auth.token_expired`; `error` bleibt Text für Menschen.
  Clients entscheiden nur nach `code`, ein unerwarteter Fehler bekommt einen allgemeinen
  Code wie `internal`. Clients, die `error` lesen, laufen weiter; ein Server mit der
  alten Hülle ergänzt `code` in seinen Fehlerantworten.
- **Fragment `docker`:** In der `.dockerignore` beginnt ein Muster, das nur einen Datei-
  oder Ordnernamen nennt, mit `**/`. Ein bloßes `dist` greift nur auf oberster Ebene und
  lässt `backend/dist` ins Image, ein bloßes `.env` eine `backend/.env` samt Secrets.
  Den Kontext misst man, statt die Datei zu lesen: Das Fragment nennt einen Befehl, der
  den Kontext des echten Builds ohne Basis-Image in einen Ordner exportiert, auch bei
  einer eigenen `<Dockerfile>.dockerignore`. Der Healthcheck nutzt ein Werkzeug,
  das das Runtime-Image hat (Alpine hat `wget`, kein `curl`). Das Template liefert keine
  `.dockerignore`; die eigene prüft jedes Projekt nach der neuen Regel selbst nach.
- **`CODING-STANDARDS.md`, §8:** ein neuer Spiegelstrich mit fünf Fragen vor jeder neuen
  Dependency — gepflegt, Länge der Kette, Lizenz, bekannte Lücken, reichen ein paar
  eigene Zeilen. Abschnittsnummern und Überschriften bleiben. Ohne eigene Änderung kommt
  die Datei als `template-only`; eigene Änderungen an anderen Stellen bleiben erhalten
  (`merged`).
- **`CODING-STANDARDS.md`, §10:** fünf neue Regeln für Tests, für jede Sprache. Das Gate
  `just check` läuft ohne Dienste; Tests gegen echte Dienste (Datenbank, Queue) laufen
  getrennt, mit eigenem Namensmuster oder eigener Markierung. Jeder Test beginnt mit
  einem bekannten Zustand, hergestellt vor dem Test, mit Testdaten aus Factories. Ein
  Test, der eine Prüfung bewacht, wird durch Sabotage bewiesen; die Regel nennt die
  Fälle, in denen eine Sabotage nichts beweist. Tests laufen nie gegen ein
  Build-Ergebnis, das sie nicht selbst erzeugen, und Testcode bleibt aus dem
  ausgelieferten Artefakt — nachgewiesen durch Bauen und einen Blick in die Ausgabe. Der
  Abgleich läuft wie bei §8.
- **Fragment `vitest` (neu, Signal `npm:vitest`):** Unit-Tests heißen `*.test.ts`, Tests
  gegen echte Dienste `*.integration.test.ts`; die Config trennt sie in die Projekte
  `unit` und `integration`; `integration` lässt seine Dateien nacheinander laufen, weil
  sie die Dienste teilen. Eine Setup-Datei prüft die Umgebung und wirft einen Fehler,
  statt den Prozess zu beenden. Test-Helfer liegen in `src/test-support/`, der Build
  schließt den Ordner aus, und Anwendungscode importiert nie daraus — sonst baut der
  Compiler den Helfer doch mit. Das Modul ts-node zieht das Fragment nach
  `typescript-lang`, ein Projekt mit vitest ohne das Modul bekommt es vorgeschlagen; der
  Abgleich bietet es als neues Fragment an.
- **Modul ts-node, Tests:** `vitest.config.ts` hat die Projekte `unit` und
  `integration`, `just test` startet nur `unit`, das neue Rezept `just test-integration`
  startet `integration`. **Nach dem Abgleich laufen `*.integration.test.ts` nicht mehr in
  `just check`** — man startet sie mit `just test-integration`, sobald die Dienste
  laufen. `tsconfig.build.json` hält zusätzlich `src/test-support/` aus `dist/`; das
  Fragment des Moduls verweist auf das Fragment `vitest`. Ohne eigene Änderung kommen
  `vitest.config.ts`, `justfile` und `tsconfig.build.json` als `template-only`, eigene
  Änderungen an anderen Zeilen bleiben erhalten (`merged`). Die `vitest.config.ts`
  ändert sich fast ganz: Eigene Zeilen im Block `test` ergeben einen Konflikt, den der
  Abgleich zur Entscheidung vorlegt. Neue Projekte bekommen in der `package.json`
  passend dazu die Skripte `test` und `test:integration`.
- **Modul ts-node, `tsconfig.json`:** nennt `"types": ["node"]`. Seit TypeScript 6 ist
  die Liste voreingestellt leer; ohne die Zeile kennt `tsc` weder `process` noch
  `node:fs`, und `just check` scheitert am ersten Import einer Node-API. Ohne eigene
  Änderung kommt die Datei als `template-only`.
- **Fragmente `react`, `prisma`, `docker` und `api-design`, Tests:** `react` testet
  Komponenten über Rolle und sichtbaren Text, nicht über Markup oder Klassennamen.
  `prisma` baut die Test-Datenbank aus den committeten Migrationen
  (`prisma migrate deploy` bis Prisma ORM 7, `prisma db migrate` ab Prisma ORM 8), nie
  per `prisma db push`, und isoliert Tests per Truncation vor jedem Test statt per
  umschließender Transaktion, ohne Prismas eigene Tabellen und mit Testdateien, die
  nacheinander laufen. `docker` legt Test-Dienste in eine eigene `compose.test.yml` mit
  eigenem Projektnamen statt in ein Profil, weil Compose die Pflichtvariablen aller
  Dienste einer Datei auswertet. `api-design` verlangt Negativtests an der Auth-Grenze:
  ohne Token, mit abgelaufenem und fremdem Token, auf fremde Ressourcen, ohne
  Berechtigung. Der Abgleich bietet jedes Fragment einzeln an.

## 3.14.2 — 2026-12-11

CodeQL läuft in neuen Go-Projekten an (F-109).

- **`template-sync.sh render`:** leitet neben der CodeQL-Sprache auch den Build-Modus aus
  der `MODULE.md` des Moduls ab. Legt ein Modul eine Sprache fest, aber keinen Modus,
  bricht der Render ab, statt einen Workflow ohne Modus zu schreiben.

### Template

- **`.github/workflows/codeql.yml`:** Der Build-Modus kommt aus dem Stack-Modul, statt
  `none` für jede Sprache. Go bekommt `autobuild`: CodeQL kann Go nicht ohne Bau lesen,
  und ein neues Go-Projekt scheiterte bisher schon beim ersten Lauf. python, ts-node und
  rust bleiben bei `none`. Beim nächsten Abgleich kommt die Datei als `template-only`:
  Go-Projekte bekommen `'autobuild'`, die übrigen einmal `'none'` statt `none` — nur die
  Anführungszeichen, ohne Wirkung auf CodeQL. Hat ein Projekt den Go-Modus schon von Hand
  gesetzt, ist die Datei mit `'autobuild'` `caught-up`; ohne Anführungszeichen gibt es an
  dieser Zeile einen Konflikt — die Fassung des Templates nehmen. Eine Registry-Zeile für
  diese Abweichung kann danach entfallen. Private Projekte haben keinen CodeQL-Workflow,
  bei ihnen ändert sich nichts.
- **MANIFEST:** neuer Platzhalter `{{CODEQL_BUILD_MODE}}`, abgeleitet aus der `MODULE.md`
  wie `{{CODEQL_LANGUAGES}}` — kein Schlüssel in `.claude/template-answers`.
- **Geplante Module java und swift-ios** (`MODULE.md`): nennen den Modus, den CodeQL für
  ihre Sprache kann: java `none` (Kotlin bräuchte `autobuild`), swift-ios `autobuild`.
  Dass CodeQL für Swift einen macOS-Runner braucht, steht als offene Frage für den Bau
  des Moduls. In Projekten ändert sich dadurch keine Datei.

## 3.14.1 — 2026-12-11

Fehler im Template-Vergleich behoben (F-108). Der Render des Templates heißt `render`
statt `soll` (F-111).

- **`template-sync.sh compare`:** Das gerenderte Template liegt in der Ausgabe unter
  `render/` statt `soll/`, jede Datei mit der Endung `.render`. Der Arbeitsordner des
  Vergleichs liegt im Projekt; eine `CLAUDE.md` darin hätte Claude Code als Anweisung
  laden können, sobald der Agent dort liest. Eine Altlast, die Git ignoriert, hat jetzt
  den Zustand `ignored` wie andere ignorierte Dateien, statt `removed`, `renamed` oder
  `old-format`; kann Git das nicht beurteilen (etwa hinter einem symbolischen Link),
  bricht der Vergleich ab, statt die Datei als nicht ignoriert zu führen. Funde, die im
  Bericht keinen eigenen Eintrag bekommen, haben den Stand `-` statt `new` und zählen im
  Kopfblock nicht mehr mit; hatte ein solcher Fund im vorigen Bericht einen Eintrag, ist
  er `gone`. Bisher zählte jeder Vergleich alle unveränderten Dateien als neu.
- **Agent `deviation-analyst`:** liest das Template unter `render/<Ziel>.render`, liest
  keine Datei mit Zustand `ignored`, in keinem Bereich, und erkennt Funde ohne Eintrag am
  Stand `-` statt an einer eigenen Liste. Eine Zeile `proposal` gibt er nur noch für
  Einträge, die er im Lauf neu beschreibt: Ein Vorschlag, den man aus `proposals.md`
  übergeben und gelöscht hat, kam bisher bei jedem Vergleich wieder. Fehlt ihm eine
  Angabe, steht der Hinweis als Zeile `note` hinter dem Bericht statt darin. Neu erklärt
  sind jeder Zustand des Vergleichs und die Zählung der Hunk-Zeile, die umgekehrt zur
  Spalte Umfang zählt.
- **compare-template:** nennt die Hinweise des Agenten in der Zusammenfassung und zählt
  die Einträge aus dem Bericht; nach einer Verdichtung kommen nur neu beschriebene
  Einträge als Vorschlag.
- **`template-sync.sh`:** `merge`, `result-check`, `defer` und `snapshot` nennen das
  Argument für den Render in Usage und Kopfkommentar `RENDER` statt `SOLL`. Aufruf und
  Ausgaben bleiben gleich.
- **update-conventions, choose-stack, new-project:** Der Arbeitsordner des Renders heißt
  `<tmp>/render` statt `<tmp>/soll`; update-conventions sagt auch im Text „Render“ statt
  „Soll“.
- **choose-license:** spricht von vorgesehenen Lizenzdateien statt von Soll-Dateien.

### Template

- **Modul `rust`** (`MODULE.md` § Limits): Auf Macs mit Intel-Chip bricht `just check`
  an `cargo deny` ab, solange cargo-deny fehlt; ebenso `just audit`. Der Hinweis „Known
  limitation“ von 3.10.0 sagte, `just check` fehle dort nur cargo-deny — das stimmte
  nicht. `MODULE.md` nennt jetzt den Weg von Hand: cargo-deny aus dem Quelltext bauen,
  `cargo install --locked cargo-deny --version '~X.Y'` mit der Minor-Version aus
  `mise.toml`. Das Rezept `check` bleibt; in Projekten ändert sich keine Datei.

## 3.14.0 — 2026-12-10

Der unabhängige Reviewer von step-done läuft jetzt fest auf Opus mit Effort `xhigh`,
unabhängig vom Modell des Chats (F-106).

- **Agent `reviewer`:** `model: opus` und `effort: xhigh` im Kopfblock. Bisher lief er auf
  dem Modell des Chats; auf einem anderen Modell galt dessen Standard-Effort, der für ein
  Review zu niedrig liegt. Ein Vergleich an drei früheren Schritten mit bekannten Funden
  zeigte: Opus findet auf `xhigh` fast so viel wie Fable, für weniger als die Hälfte der
  Kosten; Sonnet auf `xhigh` und Opus auf `high` finden deutlich weniger, Sonnet auf `max`
  knapp weniger bei höheren Kosten. Läuft der Chat auf einem günstigeren Modell, ist das
  Review damit teurer als bisher.
- **`/coding-kit:step-done`:** startet den Reviewer ohne Angabe zu Modell oder Effort,
  damit der Kopfblock gilt. Wie man abweicht, sagt die README (Tägliche Nutzung).
- **README:** sagt ausdrücklich, dass das Kit auf Claude Code mit Claude-Modellen
  aufbaut; einzelne Agenten legen ihr Modell über Kurznamen fest.

## 3.13.0 — 2026-12-09

Jeder Abgleich bekommt ein Protokoll und sammelt seine Kit-Vorschläge in einer Datei
(F-091): `update-conventions` schreibt jede Entscheidung mit Grund hinein, das Skript legt
das Protokoll an und schließt es ab. Dazu kommt der vollständige Vergleich eines Projekts
mit dem Template (F-092): ein Skript-Befehl, der rechnet, und ein Hintergrund-Skill, der
daraus mit einem nur lesenden Agenten einen Bericht macht; `update-conventions` bietet ihn
nach jedem Lauf an.

- **`/coding-kit:update-conventions`:** führt in jedem Lauf, der ein Projekt bearbeitet
  (Abgleich, Migration, Dokumentmodell, Host-Wechsel, `revise`), ein Protokoll in
  `private/template-migration/` des Projekts — chronologisch je Schritt, jede
  Entscheidung gleich nach ihr mit Ort, Aktion, Entscheider und Grund, dazu die Tabellen
  von `merge` und `zones` und die Ergebnisse der Prüfungen, am Ende eine Übersicht. Auch
  ein abgebrochener Lauf schließt sein Protokoll, und ein unterbrochener voriger Lauf wird
  genannt. Nach einer Verdichtung des Kontexts liest der Skill dort nach, was schon
  entschieden ist. `status` und `global` allein schreiben keins. Seine Kit-Vorschläge —
  Tools ohne Vorlage, projektlokale Fragmente, bessere Projektfassungen und Fehler im
  Kit — trägt er über `propose-to-template` in `proposals.md` daneben ein; zu Beginn
  jedes Laufs nimmt er dort heraus, was das Kit inzwischen enthält. Nach einem Lauf, der
  vollständig endet, und am Ende von `status` fragt er ohne Vorauswahl, ob
  `compare-template` das Projekt vollständig mit dem Template vergleichen soll; bei
  `alle` einmal mit Auswahl der Projekte, bei `global` allein nicht.
- **`compare-template` (neu, Hintergrund):** vergleicht ein Projekt vollständig mit dem
  aktuellen Template und schreibt den Bericht `private/template-migration/comparison.md`,
  den jeder Vergleich ersetzt. Claude startet ihn nach einem Ja auf die Frage von
  `update-conventions` oder auf ausdrückliche Bitte, nie von sich aus. Er rechnet mit
  `template-sync.sh compare` in einem Arbeitsordner unter
  `private/template-migration/` des Projekts, den er danach löscht, lässt die Funde vom
  Agenten `deviation-analyst` beschreiben und setzt den Bericht aus dem Kopfblock des
  Skripts und dem Text des Agenten zusammen. Unveränderte Einträge kommen wörtlich aus
  dem vorigen Bericht; belegte Lücken im Template und Fehler im Kit gibt er an
  `propose-to-template` für `proposals.md`. Ohne Antworten leitet er sie ab, nur für den
  Vergleich; ignoriert Git den Bericht nicht, vergleicht er nicht. Sonst ändert er nichts
  am Projekt.
- **Agent `deviation-analyst` (neu):** nur lesend (`Read`, `Grep`, `Glob`), mit `model:
  sonnet` und `effort: medium`. Schreibt je Abweichung Ort, Art, Umfang, Beschreibung,
  Grund samt Herkunft (Registry, Rückstellung, Protokoll — auch ein von Hand angelegtes —,
  voriger Vergleich) und Kategorie: Projekt-Besonderheit, Lücke im Template,
  zurückgestellt, Fehler im Kit oder offen, wenn kein Grund belegt ist; eine Vermutung
  steht nur in der Beschreibung. Eine managed Datei steht mit je einem Eintrag je Hunk im
  Bericht, der eigene Inhalt einer Seed-Datei nur mit seinem Umfang. Projektfassungen,
  die Git ignoriert, liest er nicht.
- **`propose-to-template`:** kennt die Art „Fehler im Kit“ — eine Skill-Anweisung, die
  nicht passte, ein Skript, das sich falsch verhielt; Issue-Titel `kit: …` — und einen
  Dateimodus: Nennt der Aufrufer eine Vorschlagsdatei, hängt er das Issue ohne Frage nach
  dem Format als Abschnitt an, mit `category`, `source`, `date` und `kit-version` und dem
  Body in einem `~~~~`-Block, und trägt keinen Fund doppelt ein; so rufen ihn
  `update-conventions` und `compare-template` auf. Eine managed Datei kann auch eine
  Datei des Projekts sein, die das Template noch nicht hat; als Beleg gilt dann ihr
  Aufbau, und übergibt der Aufrufer den Abstand zum aktuellen Template (compare-template),
  gilt dieser statt des Diffs gegen den Snapshot. Das Prompt-Format verlangt bei einer
  globalen Regel und einem Fehler im Kit keinen Abschnitt `### Template` und kein
  MANIFEST mehr; bisher tat es das auch für die globale Regel.
- **`template-sync.sh log-start PROJECT KIND` (neu):** legt das Protokoll eines Laufs von
  `update-conventions` an —
  `private/template-migration/log-<Datum>-<Stempel>-to-<Kit-Version>.md`, ohne Stempel
  mit `none`, bei vergebenem Namen mit `-2`, `-3` …; ein Protokoll wird nie
  überschrieben. Geschrieben wird nur, wenn Git die Datei ignoriert, sonst meldet der
  Befehl `not-ignored`. Die neue Datei hat nur ihren Kopfblock: Startzeit, Stempel,
  Kit-Version, Art des Laufs, Commit davor, das vorige Protokoll (das mit der spätesten
  Startzeit) und `state: running`. Ausgabe: Pfad und voriges Protokoll mit seinem
  Zustand.
- **`template-sync.sh log-end [--answers FILE] [--proposals] PROJECT LOG STATE CHECK`
  (neu):** schließt ein laufendes Protokoll — Zustand (`complete`, `aborted`), Ergebnis
  von `just check`, Stempel danach sowie Modul, Fragmente, Host und Sichtbarkeit aus den
  Antworten. Nur der Kopfblock ändert sich, der Text darunter bleibt Byte für Byte. Mit
  `--proposals` setzt es auch den Kopfblock der `proposals.md` daneben — Datum und Lauf,
  der die Vorschläge zuletzt geprüft hat, und ihre Zahl — und stellt ihn voran, wo er
  fehlt.
- **`template-sync.sh compare [--answers FILE] [--registry FILE] [--run-log LOG]
  [--previous FILE] TEMPLATE PROJECT OUT` (neu):** vergleicht ein Projekt mit einem
  frischen Render des aktuellen Templates für seine Antworten — den ganzen Abstand, ohne
  Snapshot, Basis und frühere Läufe. Er schreibt nur in den Ausgabeordner, und nur wenn
  alles gelungen ist: den Render, eine Zeile je Fund in `findings.tsv`, die Hunks, Blöcke
  und Ausgaben dazu und einen Kopfblock (Datum, Kit-Version, Stempel, Antworten vorhanden
  oder abgeleitet, Modul, Fragmente, Host, Sichtbarkeit, Commit, Protokoll des Laufs,
  Zahl der Funde, voriger Vergleich). Die Funde:
  - managed Ziele mit ihren Hunks, Seed-Dateien mit ihren Zonen und dem Umfang ihres
    eigenen Inhalts, die Fragmente im Standards-Slot; ein Hunk oder eine Zone an einer
    `template:adapt`-Stelle heißt `adapt`;
  - Altlasten: Ziele aus der Tabelle der entfernten Ziele, unabhängig vom Stempel,
    `.claude/instructions.md` und eigene Dateien des Projekts direkt in Ordnern managed
    Ziele, etwa ein zweiter Workflow — Feature-Dateien und ADRs ausgenommen;
  - Vertrag: Stempel gegen Kit-Version und die Zeilen von `lock-check` (ohne `mise.toml`
    eine Zeile statt des Abbruchs), `detect` und `host`;
  - Registry: je Pfad einer Files-Zeile, ob ihre Ziele noch abweichen, die Rules-Zeilen
    und Abweichungen ohne Zeile.

  Jeder Fund hat einen Schlüssel aus seinem Ort und eine Prüfsumme über Inhalt und
  Registry-Zeile; ein Hunk erkennt sich an seinen Zeilen, nicht an seiner Nummer. Mit
  `--previous` (dem vorigen Bericht, dort zählen nur die Zeilen `<!-- finding … -->`)
  heißt jeder Fund `same`, `changed` oder `new`, und was nur der vorige Bericht kennt,
  `gone`. Eine Projektfassung, die Git ignoriert, kommt nur mit Zustand und Umfang, ohne
  Inhalt; ins Projekt schreibt der Befehl nichts, auch nicht in den Git-Index. Ausgabe:
  ob Git den Bericht in `private/template-migration/` ignoriert, der vorige Vergleich und
  die Zahlen je Zustand und Stand.
- **`template-sync.sh base-from-history`:** Im eigenen Ordner mit bloßem Namen aufgerufen
  (`sh template-sync.sh …`), fand das Skript die `plugin.json` daneben nicht, und der
  Hinweis auf den Klonbefehl nannte statt der Adresse nur einen Platzhalter.

### Template

- **`private/README.md`** (neuer Abschnitt `template-migration/`): Dort liegen die
  Protokolle von `/update-conventions`, eins je Lauf, die `proposals.md` mit den
  Vorschlägen fürs Kit und die `comparison.md` mit dem letzten vollständigen Vergleich
  mit dem Template; sie bleiben auf dem Rechner, was dauerhaft gilt, ist anderswo
  versioniert.
- **`HOW-TO-CODE-WITH-CLAUDE.md`** (Zeile `/update-conventions`): nennt das Protokoll je
  Lauf und die Vorschlagsdatei; der Vorschlag fürs Kit ist ein Issue-Text. Nach einem
  Lauf bietet `/update-conventions` den vollständigen Vergleich mit dem Template an, der
  nur auf ein ausdrückliches Ja läuft.

## 3.12.0 — 2026-12-03

Die Migration des alten Dokumentmodells wird nachweisbar (F-068): Ein neuer Befehl prüft
Zeile für Zeile, ob alles aus `PROGRESS.md` und `PROGRESS-ARCHIVE.md` in den
Feature-Dateien angekommen ist, und `update-conventions` löscht die Altdateien erst
danach.

- **`template-sync.sh migrate-check PROJECT OUT [FILE…]` (neu):** Jede Inhaltszeile der
  Altdateien muss in `OUT/features/F-*.md` oder einer genannten Datei (etwa der
  `CLAUDE.md`, in die Inhalt umgezogen ist) so oft stehen wie in den Altdateien —
  verglichen ohne Leerraum an den Enden, Zitat-Zeichen und Überschriften-Zeichen, egal in
  welcher Datei. Struktur zählt nicht: Leerzeilen und Trennlinien, der Titel jeder Datei,
  das Gerüst des FEATURE-INDEX-Blocks, Zonen des alten Templates, Tabellenköpfe und
  Sammel-Überschriften ohne eigenen Text. Ausgabe `lost` je Lauf fehlender Zeilen mit
  Bereich und erster Zeile, `zone` je ausgelassener Zone, `lost-lines` mit der Zahl;
  Exit 1, wenn etwas fehlt.
- **`template-sync.sh migrate`:** meldet den Text vor der ersten Überschrift als
  `unassigned … (preamble)`, und jede `unassigned`-Zeile nennt den F-Eintrag davor
  (`follows`). Eine Done-Tabelle ist nur noch eine Tabelle unter einer Überschrift wie
  „Done“ oder „Erledigt“ oder mit einem Datum in der letzten Spalte: Zeilen ohne F-Nummer
  darin werden als `(done row)` gemeldet statt still verworfen, andere Tabellen mit
  F-Nummern bleiben Inhalt und erzeugen keine Feature-Datei mehr. Kursive Zeilen und
  HTML-Kommentare zählen als Inhalt; bisher übersprang `migrate` sie still. Am Ende hängt
  es den Nachweis über sein Ergebnis an.
- **`template-sync.sh migrate`, Nummern und Status:** erkennt Teilschritt-Nummern mit
  Ziffer, kombiniert oder mit Bindestrich (`F-012b1`, `F-012b/c`, `F-012c-1`) und in
  Done-Tabellen auch fett gesetzte Nummern. Eine Überschrift, die nur eine Nummer nennt,
  gehört dieser Nummer (`assigned`); nennt sie mehrere, bleibt sie `unassigned` mit den
  Kandidaten. Tiefere Überschriften bleiben in ihrem Eintrag, eine fremde Nummer dort
  meldet `nested` — im Archiv, dessen Abschnitte die Ebene wechseln können, wird eine
  tiefere Überschrift in Eintragsform (`F-057 — …`) mit fremder Nummer ein eigener
  Eintrag. Status-Wörter auf Deutsch und Englisch, in jeder Schreibung und
  auch als Klammer vor dem Titel, setzen den Status (ERLEDIGT → DONE, VERWORFEN →
  DROPPED …); mehrdeutige wie GESCHLOSSEN und unbekannte meldet `status … unknown`. Ein
  ausdrücklicher Status geht dem abgeleiteten vor, ein abschließender bleibt auch mit
  Verlauf, und die Zeile `feature` nennt in einer neuen Spalte, woher der Status kommt;
  fehlt bei SUPERSEDED das Ziel, meldet es `missing … superseded-by`.
- **`template-sync.sh migrate`, verlustfrei:** Ein Zitatblock unter der Überschrift
  jeder Feature-Datei hält wörtlich, was die Altdateien über die Nummer sagten: ihre
  Index-Zeilen samt Teilschritten, ihre Done-Zeilen, eine abweichende Überschrift des
  offenen Eintrags und den ganzen Status-Absatz. Der Titel ist der kürzeste Kandidat,
  der die Titelregel erfüllt (Index-Zeile, Überschriften der Nummer selbst); passt
  keiner, meldet `title` den Grund, ohne jeden Kandidaten `title … none`. Datumsquellen
  sind auch Zeilen wie `**Abgeschlossen:** <Datum>` und Done-Zeilen einer Nummer mit
  Archiv-Abschnitt. Der Verlauf ist nach Datum sortiert, am selben Tag Teilschritte nach
  Buchstabe und die Nummer selbst zuletzt; eine Done-Zeile ohne Archiv-Abschnitt wird
  eine Überschrift `<Nummer> — <Beschreibung> (<Datum>)`. Bei Altdateien ohne Sonderfälle
  meldet der Nachweis danach keine verlorene Zeile mehr.
- **`/coding-kit:update-conventions`:** A4 Schritt 3 erklärt die neuen Zeilen —
  `assigned`, `nested`, Kandidaten, `status … unknown`, `title` mit Umbenennen der
  Datei, `missing … superseded-by`, die Herkunft des Status — und sagt, was mit dem
  Vorspann (als Stand-Absatz unter „Status & where to start“) und einem Ideenblock ohne
  Nummern geschieht (je Idee eine BACKLOG-Datei, eine Freigabe für alle); viele gleiche
  Git-Daten deuten auf einen Squash, dann fragt der Skill nach den Daten. Schritt 6
  prüft die neuen Dateien vor dem Kopieren mit dem Privacy-Lint des Templates (aus dem
  Projektordner, mit dessen Block- und Allowlist) und löscht die Altdateien
  erst, wenn `migrate-check` keinen Verlust mehr meldet oder der Nutzer jeden gemeldeten
  Bereich freigegeben hat; Schritt 7 sucht Verweise mit einem Muster, das das
  Status-Token `IN-PROGRESS` nicht trifft, und meldet Fundstellen in zurückgestellten
  Zonen, statt sie umzustellen.

Der Abgleich übernimmt nichts mehr ungesehen, reine Ergänzungen sind als solche
erkennbar, und einzelne Hunks einer Template-Änderung lassen sich zurückstellen (F-070):

- **`template-sync.sh merge`:** `caught-up` heißt nur noch, dass Projekt und Template
  gleich sind. Hatte das Projekt erst einen Teil einer Template-Änderung, meldete `merge`
  bisher ebenfalls `caught-up`, und der Rest kam ohne Diff ins Projekt; jetzt heißt das
  `merged`.
- **`template-sync.sh status` und `changed`:** Der neue Zustand `extends` steht für eine
  Datei, die gegenüber der Basis nur Zeilen ergänzt; `deviates` heißt jetzt, dass das
  Projekt Zeilen geändert oder gelöscht hat.
- **`template-sync.sh hunks PROJECT OUT TARGET` und `defer … TARGET REASON N…` (neu):**
  `hunks` nummeriert die Hunks des Diffs Projekt → Merge-Ergebnis, so geschnitten wie
  `git diff -U0` und unabhängig von der Git-Konfiguration. `defer` stellt einzelne davon
  mit Grund zurück: Das Ergebnis verliert sie, und die vorbereitete Basis ist der Render
  ohne sie — so bietet der nächste Merge sie von selbst wieder an, und `status` zählt sie
  nie als Abweichung. Daneben entsteht je Hunk ein Eintrag mit Datum und Grund; ein
  Hunk, der schon einmal zurückgestellt war, behält sein erstes Datum. `defer` schreibt
  nur in das Merge-Verzeichnis und verweigert, ohne etwas zu schreiben, wenn ein Hunk an
  eine eigene Änderung des Projekts grenzt oder der nächste Merge das Ergebnis nicht
  wieder herstellen würde.
- **`template-sync.sh snapshot --deferred OUT` (neu):** setzt für vorbereitete Ziele die
  Basis ohne die zurückgestellten Hunks und legt deren Einträge als `<ziel>.deferred`
  neben die Basis. Jedes andere Ziel bekommt wie bisher den Render und verliert alte
  Einträge, ein entferntes Ziel beides.
- **`template-sync.sh merge`, `status` und `changed`:** Jede Zeile hat ein fünftes Feld
  mit der Zahl der zurückgestellten Hunks des Ziels (`-` ohne).
- **`/coding-kit:update-conventions`:** Neuer Grundsatz — ein Ergebnis, das vom Projekt
  abweicht, wird nie ohne Diff übernommen. Auch `kept` und `conflict` nach der Auflösung
  zeigen jetzt den Diff Projekt → Ergebnis, `new`, `missing` und ein neues Fragment ihren
  Inhalt; `caught-up` hat nichts mehr zu übernehmen. Wo der Skill eine Registry-Zeile
  anbietet, sagt er, was sie bewirkt: Eine Zeile ohne Art oder mit `adapt` dokumentiert
  nur. Für `extends` bietet die Registry-Revision eine Zeile nur freiwillig an, und der
  Modus `status` führt Ergänzungen getrennt von Abweichungen. Bei `template-only`,
  `merged`, `kept` und `conflict` nach der Auflösung kann der Nutzer einzelne Hunks mit
  Grund zurückstellen (Schritt 5 über `hunks` und `defer`, Schritt 9 mit
  `snapshot --deferred`); der nächste Lauf zeigt sie mit Datum und Grund wieder, und der
  Modus `status` berichtet sie.
- **`/coding-kit:step-done`:** Der Backstop nennt eine Datei mit `extends` ohne Zeile nur
  und bietet die Zeile freiwillig an; als unregistrierte Abweichung im Verlauf zählt nur
  noch `deviates`. Eine gelöschte managed Datei (`missing`) lief bisher still durch;
  jetzt bietet er eine `skip`-Zeile oder das Zurücknehmen der Löschung an. Hat ein
  Schritt einen zurückgestellten Hunk von Hand übernommen, bietet er dafür keine Zeile
  an.
- **`/coding-kit:choose-stack`:** setzt den Snapshot mit `--deferred`, sodass Hunks, die
  beim Modulwechsel zurückgestellt wurden, im nächsten Abgleich wiederkommen.

Der erste Abgleich einer Datei ohne Basis verliert keine Projektinhalte mehr (F-071):

- **`template-sync.sh merge`, Listen:** `.gitignore`, `.gitattributes`,
  `privacy-allowlist.txt` und `license-policy.txt` werden vereinigt — erkennbar an der
  Zeile `# template:union` im Render. Ohne Basis ist das Ergebnis das Template und
  dahinter als Block jede Zeile, die das Projekt öfter hat als das Template. Bisher war es
  das Template allein, und eigene Zeilen des Projekts wie `*.pem` in der `.gitignore`
  gingen beim Übernehmen verloren. Mit Basis löst `merge` einen Konflikt mit beiden
  Seiten, die Zeilen des Projekts zuerst, und meldet `merged` mit der Zahl der Konflikte;
  eine `keep`-Zeile geht weiter vor.
- **`template-sync.sh result-check PROJECT SOLL OUT TARGET` (neu):** prüft ein Ergebnis
  Zeile für Zeile gegen Projekt und Template und meldet, was verloren ginge (`lost`), was
  vom Template fehlt (`declined`) und was öfter dasteht als im Projekt und als im
  Template (`foreign`), dazu die Summen. Leerzeilen und der Inhalt des Standards-Slots zählen
  nicht, Einrückung zählt.
- **`/coding-kit:update-conventions`:** Eine Datei ohne Basis (`two-way`) bekommt in
  Schritt 5 einen eigenen Punkt; vor jeder Wahl laufen `result-check` und der Diff. Eine
  Liste behält ihre Projektzeilen von selbst. Für jede andere Datei gibt es die Wahl
  **auf das Template umziehen**: Claude schreibt einen Vorschlag — das Template, dazu die
  eigenen Blöcke des Projekts wörtlich an passender Stelle —, `result-check` prüft ihn,
  und jede verlorene oder fremde Zeile wird einzeln bestätigt. Wer das Template allein
  übernimmt, sieht vorher, welche Zeilen nur das Projekt hat. Der Grundsatz nennt die
  beiden Fälle, in denen Claude selbst eine Fassung schreibt (Konfliktauflösung,
  Umzug); Schritte 9 und 10 sagen, dass eine umgezogene Datei danach als Ergänzung
  (`extends`) zählt. A3 Variante (b) beschreibt den Erstabgleich entsprechend.
- **`template-sync.sh merge --base` und `status --base`:** Eine Datei, die die Basis
  hat und die laut Git-Historie nie im Projekt war, heißt `never-had` statt `missing`
  — bisher sah sie bei der Migration aus wie gelöscht, und „diesmal nicht“ gab ihr eine
  Basis, sodass sie dauerhaft als gelöscht galt. `merge` legt ihr Ergebnis wie bei
  `new` an.
- **`template-sync.sh status`, `changed`, `merge` und `zones`:** warnen, wenn die
  Registry Tabellenzeilen außerhalb von `## Files` und `## Rules` hat — etwa die
  Alt-Tabelle von vor 1.1.0, die das Skript nicht liest.
- **`template-sync.sh base-from-history`:** Ohne Git-Checkout nennt die Meldung den
  Klonbefehl, fehlt die Version in einem flachen Klon, `git fetch --unshallow`. Hatte
  das Template einer Version mehrere Stände, folgt je Datei unter `core/` und
  `modules/`, die sich zwischen dem ersten Commit mit der Version und dem gewählten
  unterscheidet, eine Zeile `varies`.
- **`/coding-kit:update-conventions`, Migration (A3):** überführt die Registry vor der
  Basiswahl, sodass eine `keep`-Zeile schon im ersten Merge gilt (bisher meldete er dort
  `conflict` statt `kept`). Die Basiswahl empfiehlt die Template-Historie, sobald ein
  Stempel da ist, nennt die Folgen des zweiwegigen Abgleichs und erklärt, was die
  Historie kann: Stempel vor 1.0.0, Templates im Format 1, voller Klon statt
  Plugin-Cache, `varies`. Schritt 1 sagt, dass `YEAR` wegfällt. `never-had` behandelt
  der Skill wie `new` und gibt ihm ohne Anlegen keine Basis.

### Template

- **`MANIFEST.md` § Features:** Der Absatz zur Migration beschreibt den Zitatblock, die
  erkannten Nummern- und Status-Formen, die Datumsquellen und den Nachweis per
  `migrate-check`. Im Projekt ändert sich dadurch keine Datei.
- **`MANIFEST.md` § Base snapshot und § Deviation registry:** `status` unterscheidet
  `extends` (nur ergänzte Zeilen) von `deviates`. Für eine reine Ergänzung ist eine
  Registry-Zeile freiwillig, und eine Zeile ohne Art oder mit `adapt` ändert keine Datei
  und nicht den Merge. § Base snapshot beschreibt außerdem zurückgestellte Hunks: Die
  Basis ist der Render ohne sie, `<target>.deferred` hält je Hunk Datum, Grund und Hunk.
  Im Projekt ändert sich dadurch keine Datei.
- **`.claude/README.md`** (Abschnitt `template-base/`): Zurückgestellte Teile einer
  Template-Änderung fehlen in der Basis und kommen im nächsten Update wieder;
  `<file>.deferred` listet sie mit Datum und Grund.
- **`HOW-TO-CODE-WITH-CLAUDE.md`** (Zeile `/update-conventions`): nennt den Diff vor
  jeder Übernahme, das Zurückstellen einzelner Hunks mit Grund und dass reine
  Ergänzungen keine Registry-Zeile brauchen.
- **`.gitignore`, `.gitattributes`, `privacy-allowlist.txt`, `license-policy.txt`:** je
  eine Kommentarzeile und die Markerzeile `# template:union`; der nächste Abgleich bringt
  sie als Template-Änderung. Danach behält jeder Abgleich die eigenen Zeilen des
  Projekts in diesen Dateien, auch bei einem Konflikt.
- **`MANIFEST.md` § Policies, § Markers, Core-managed files und § Base snapshot:** die
  Policy `union` für die vier Listen und ihr Marker. Im Projekt ändert sich dadurch keine
  Datei.
- **`HOW-TO-CODE-WITH-CLAUDE.md`** (Zeile `/update-conventions`): Listen behalten beide
  Seiten, und eine Datei ohne Basis wird ohne Verlust auf das Template umgezogen.
- **`MANIFEST.md` § Base snapshot**, Punkt Migration: der Merge gegen eine Basis aus der
  Template-Historie und `never-had`. Im Projekt ändert sich dadurch keine Datei.
- **Nach dem Abgleich:**
  - Projekte im alten Format (`PROGRESS.md` mit FEATURE-INDEX): Die Migration (A4) meldet
    jetzt jede Zeile, die nicht ankommt, und löscht die Altdateien erst nach dem
    Nachweis.
  - Schon migrierte Projekte lassen sich nachträglich prüfen. Den Commit, der die
    Altdateien gelöscht hat, nennt `git log --diff-filter=D -1 --format=%h --
    PROGRESS.md`; aus dem Commit davor `PROGRESS.md` und `PROGRESS-ARCHIVE.md` in einen
    Wegwerf-Ordner holen (`git show <commit>^:PROGRESS.md > <ordner>/PROGRESS.md`) und
    `template-sync.sh migrate-check <ordner> <projekt>` aus dem Plugin aufrufen. Gemeldet
    werden auch Zeilen, die das alte `migrate` bewusst wegließ (Index-Zeilen,
    Done-Tabellen, Status-Zeilen), und solche, die seitdem in den Feature-Dateien
    geändert wurden. Was wirklich fehlt — Vorspann, Text hinter einem Status-Wort, falsch
    zugeordnete Abschnitte —, von Hand nachtragen. Ein neuer Lauf von `migrate` über die
    Altdateien zeigt, wohin eine Zeile gehört; seine Dateien ersetzen die seitdem
    weitergeführten Feature-Dateien nicht.
  - Registry-Zeilen für Dateien, die nur Zeilen ergänzen, dürfen bleiben; nötig sind sie
    dafür nicht mehr.

## 3.11.0 — 2026-12-03

Git-Adressen werden streng geprüft (F-093): Privacy-Lint und Validator erlauben die
festen SSH-Benutzer der öffentlichen Git-Hosts, aber nur als ganze Adresse, und folgen bei
E-Mail-Adressen denselben Regeln. Eine Lock-Datei mit Git-Abhängigkeiten über SSH
blockiert den Commit nicht mehr; SSH-Aliase, Benutzer und Passwörter in Adressen fallen
auf. Die Blocklist für private Namen legt ein neuer Befehl an, und `new-project` und
`update-conventions` bieten sie an.

- **`template-sync.sh blocklist PROJECT` (neu):** legt `private/blocklist.txt` an, nur
  mit erklärenden Kommentaren — die Namen trägt der Nutzer selbst ein. Ausgabe `created`;
  `exists`, wenn die Datei da ist, auch leer oder als Link — sie wird weder gelesen noch
  geändert; `not-ignored`, wenn Git den Pfad nicht ignoriert (kein Repo oder keine Regel
  für `private/`) — dann entsteht nichts. Der Text geht erst in eine Datei daneben und
  wird dann verschoben, ein abgebrochenes Schreiben hinterlässt keine halbe Datei.
- **`/coding-kit:new-project`:** bietet in Schritt 4f vor dem Personendaten-grep an, die
  Blocklist anzulegen, und wartet, bis der Nutzer die Namen eingetragen hat. Lehnt er ab,
  nennt der Abschlussbericht sie bei dem, was aufgeschoben wurde.
- **`/coding-kit:update-conventions`:** prüft im Abschluss (A2 Schritt 11) nur, ob
  `private/blocklist.txt` da ist, und bietet das Anlegen an, wenn sie fehlt — etwa auf
  einem neuen Rechner. Im Modus `status` berichtet er nur.
- **`/coding-kit:go-public`:** zählt im Privacy-Scan die festen SSH-Benutzer zu den
  erlaubten Werten, nur als ganze Adresse.
- Kein Skill fragt nach den Namen, liest die Blocklist, zeigt ihren Inhalt oder ändert eine
  vorhandene. Die README beschreibt im Abschnitt „Private Namen sperren“ das Angebot und
  die Regeln für Git-Adressen.

- **Validator (`just check` des Kits):** prüft E-Mail- und Git-Adressen neu.
  - Frei sind die SSH-Benutzer der Hosts, die das Kit erkennt (`git@github.com`,
    `git@ssh.github.com`, `git@gitlab.com`, `git@codeberg.org`, `git@ssh.dev.azure.com`),
    ohne Rücksicht auf Groß- und Kleinschreibung.
  - Eine Adresse zählt nur ganz. Geht sie nach dem Host weiter, etwa als SSH-Alias
    `git@github.com-<name>`, oder steht in einer URL etwas zwischen `://` und dem
    Benutzer, ist sie ein Fund, und die Meldung nennt die ganze Adresse. Steht die
    Adresse hinter dem ersten `/`, `?` oder `#` einer URL, zählt davor nichts mit. Ein
    Leerzeichen, Tab, Anführungszeichen oder eine Klammer beendet die URL davor.
  - Die Organisation oder ein Token vor dem `@` einer Azure-Adresse ist ein Fund; die
    Ausnahme `ALLOWED_URL_USER_HOSTS` entfällt.
  - Erlaubte Domains gelten wie im Lint: `example.com`, `example.net` und `example.org`
    samt Subdomains, die Endungen `.example`, `.test`, `.invalid` und `.localhost`,
    GitHub-noreply-Adressen und `anthropic.com`. Eine Domain, die nur auf eine erlaubte
    endet, ist ein Fund.
  - Er prüft sich bei jedem Lauf gegen die gemeinsamen Fälle in
    `tests/privacy-cases.txt`. Stimmt ein Fall nicht, fehlt die Datei oder ist eine Zeile
    unlesbar, nennt ein Fund die Zeile.
  - Viele Adressen in einem Wort kosten keine quadratische Laufzeit mehr (F-102): Den
    Teil einer URL vor einer Adresse sucht er nur noch ab der Adresse davor, statt für
    jede bis zum Wortanfang zurückzugehen. 10.000 Adressen in einem Wort, nur durch Komma
    getrennt, dauerten 45 s, jetzt Bruchteile einer Sekunde. Die Funde bleiben gleich;
    neue gemeinsame Fälle decken mehrere Adressen in einem Wort ab.
- **Tests:** Die Skript-Tests schicken dieselben Fälle durch den Privacy-Lint, dazu
  Git-Abhängigkeiten in Lock-Dateien und Zeilen der Allowlist mit ganzen Adressen.
  Clone-URLs mit Organisation oder Token vor dem Host setzen sie erst beim Lauf zusammen,
  damit der Validator sie nicht meldet. Für F-102 prüfen gezielte Fälle eine IP und einen
  Produktnamen am Zeilenanfang, `~` vor einem Pfad und Pfade in einem Wort. Ein Zeittest
  verlangt, dass der Lint fünf Arten langer Zeilen in höchstens 3 Sekunden prüft; der
  alte brauchte dafür 30 bis 60 Sekunden.

Der Stop-Hook unterscheidet, was offen ist (F-080): Liegen nur Feature-Dateien offen oder
hat ein Template-Abgleich das Projekt geändert, blockiert er nicht mehr, sondern zeigt
eine Notiz. Er schweigt, solange Claude auf Hintergrundaufgaben wartet, und mahnt
denselben Stand nur einmal an. Erfassungen und Pläne bekommen einen eigenen Doku-Commit,
statt im Commit eines fremden Features zu landen.

- **`/coding-kit:add-feature`:** bietet nach dem Schreiben einen eigenen Doku-Commit an
  (z. B. `docs: add F-NNN to the backlog`), statt „nicht committen“ zu sagen. Er umfasst
  nur die Dateien, die der Skill geschrieben hat; waren sie schon vorher ungesichert
  geändert, sagt das die Frage. Nur nach OK, mit grünem `just check`, der Commit-Adresse
  wie step-done und ohne Push. § 5 beschreibt den Ablauf für alle Skills.
- **`/coding-kit:prep-step`:** bietet nach Spezifikation und Plan denselben Doku-Commit
  an (`docs: specify and plan F-NNN`), bei M und L einen für beides.
- **`/coding-kit:step-done`:** nennt in der Vorschau ungesicherte Feature-Dateien einer
  anderen Nummer, mit der Wahl zwischen eigenem Doku-Commit davor und Mitnehmen.
- **`/coding-kit:update-conventions`:** setzt vor dem ersten Schreiben in ein Projekt die
  Sitzungsmarke des Stop-Hooks (`mark-sync` mit `${CLAUDE_SESSION_ID}`) und hebt sie am
  Ende des Laufs auf, auch bei Abbruch. Scheitert `mark-sync`, etwa weil die Sitzungs-ID
  nicht eingesetzt wurde, läuft der Abgleich ohne Marke weiter. Die Modi `status` und
  `revise` setzen keine Marke; `revise` endet ohne Commit-Frage.

- **`hooks/stop-reminder.sh`:**
  - Er ordnet die offenen Änderungen einer Art zu: Abgleich (`.claude/template-version`
    oder etwas unter `.claude/template-base/` geändert, oder eine gültige Sitzungsmarke),
    Doku (alles unter `features/`) oder Arbeit. Nur Arbeit blockiert mit dem Hinweis auf
    `/coding-kit:step-done`. Bei Abgleich und Doku hält Claude an, und der Nutzer sieht
    eine Notiz (`systemMessage`).
  - Er schweigt, solange die Liste `background_tasks` in der Eingabe nicht leer ist.
  - Nach jeder Ausgabe merkt er sich einen Fingerabdruck der offenen Änderungen in
    `.git/coding-kit-stop-hook`; ein Stopp mit demselben Stand bleibt still. Ist das
    Git-Verzeichnis nicht beschreibbar, gibt jeder Stopp aus wie bisher.
  - Neue Befehle `mark-sync DIR SESSION-ID` und `clear-sync DIR`: eine Marke in
    `.git/coding-kit-sync` mit Sitzungs-ID und aktuellem Commit. Sie gilt nur für Stopps
    derselben Sitzung, solange kein neuer Commit dazukommt. Eine Sitzungs-ID mit anderen
    Zeichen als Buchstaben, Ziffern, `.`, `_` und `-` lehnt `mark-sync` ab.
  - Vor dem ersten Commit vergleicht er mit dem leeren Baum. Ein frisches Repo ohne
    offene Dateien bleibt still, bisher blockierte er dort immer.
- **Tests:** Die Gruppe `hook` prüft jede Art, Hintergrundaufgaben, die Marke mit fremder
  Sitzung, altem Commit und abgelehnter ID, „einmal je Stand“ bei geänderten, neuen und
  gelöschten Dateien, auch hinter einem eingebetteten Repo, ein Repo ohne Commit (auch
  mit SHA-256), einen Worktree und ein schreibgeschütztes Git-Verzeichnis.

Neue Template-Defaults und actionlint in `just check` (F-078), die Einzelheiten stehen
unter „Template“. Dazu können Standards-Fragmente CI-Jobs mitbringen:

- **`template-sync.sh render`:** Liegt neben einem Katalog-Fragment eine
  `<name>.ci.yml`, kommen ihre Jobs unter `# module:ci-jobs` in
  `.github/workflows/ci.yml`, solange das Fragment im Slot ist — nach dem `ci.part.yml`
  des Moduls, in der Reihenfolge des Slots, jedes Fragment einmal, mit einer Leerzeile
  zwischen zwei Jobs. Ohne GitHub-CI kommt nichts an. MANIFEST (§ Module contract,
  § Standards fragments) und das README des Katalogs beschreiben den Vertrag.
- **`/coding-kit:choose-stack`:** Die Mechanik „Ein Fragment anhängen“ sagt, wann der
  CI-Job ankommt: mit choose-stack und update-conventions, die `ci.yml` mergen und den
  Snapshot nachziehen; hängen prep-step oder step-done ein Fragment allein an, mit dem
  nächsten Abgleich.
- **Validator (`just check` des Kits):** verlangt, dass jedes `check`-Rezept des
  Templates `sh scripts/workflow-lint.sh` aufruft, wie schon die Prüfung des Index, und
  meldet eine `<name>.ci.yml` ohne ihr Fragment `<name>.md`.
- **Renovate des Kits:** liest auch die CI-Teile der Module und Fragmente im Template,
  damit ihre Action-Pins aktuell bleiben.
- **Tests:** Die neue Gruppe `workflow-lint` lässt das Skript in gerenderten Projekten
  mit einem Stellvertreter für actionlint laufen: ohne Fund, mit Fund, ohne Workflows,
  ohne actionlint. Die Gruppe `render` prüft die Texte der Defaults je Modul, den Aufruf
  in jedem `check`-Rezept, `git check-ignore` für die Schlüsselformate und mit
  Test-Fragmenten die CI-Teile: Reihenfolge, Leerzeilen, ein doppelt genanntes Fragment,
  ein nicht aktives Fragment, ein Modul ohne eigenen Teil, die Hosts `azure` und `git`.

### Template

- **`scripts/privacy-lint.sh` (managed):** prüft E-Mail- und Git-Adressen wie der
  Validator des Kits.
  - Die SSH-Benutzer der Hosts, die das Kit erkennt (`git@github.com`,
    `git@ssh.github.com`, `git@gitlab.com`, `git@codeberg.org`, `git@ssh.dev.azure.com`),
    sind in jeder Datei frei, ohne Allowlist-Zeile und ohne Rücksicht auf Groß- und
    Kleinschreibung.
  - Eine Adresse zählt nur ganz. Geht sie nach dem Host weiter, etwa als SSH-Alias
    `git@<host>-<name>`, oder steht in einer URL etwas zwischen `://` und dem Benutzer,
    ist sie ein Fund, und die Meldung nennt die ganze Adresse. Hinter dem ersten `/`, `?`
    oder `#` einer URL zählt davor nichts mit.
  - Eine Zeile `allow` gibt genau die gemeldete ganze Adresse frei, auch mit
    Fortsetzung oder mit dem, was in einer URL davor steht, etwa `$TOKEN`. Ein Wert mit
    Benutzer und Passwort vor dem `@` ist eine ungültige Zeile.
  - Lange Zeilen bremsen den Lint nicht mehr (F-102). Die Suchen nach E-Mail-Adressen,
    IPs und einem Produktnamen vor einer IP setzen nur am Anfang einer Folge von
    Adresszeichen, Ziffern oder Buchstaben an statt ab jedem ihrer Zeichen. Den Teil
    einer URL vor einer Adresse und die Pfadzeichen vor einem lokalen Pfad findet je
    eine Suche, statt Zeichen für Zeichen zurückzugehen. Eine Zeile aus 300.000
    Buchstaben oder Ziffern dauerte Minuten, jetzt Bruchteile einer Sekunde; normale
    Dateien sind nicht langsamer. Die Funde bleiben gleich; zu tun ist nichts.
- **`privacy-allowlist.txt` (managed):** Der Kopf erklärt die ganze Adresse und nennt
  selbst betriebene Git-Server (`git@<host>`) und Azure-Adressen mit Organisation
  (`<org>@dev.azure.com`) als typische Zeilen. Eigene `allow`-Zeilen bleiben beim
  Abgleich erhalten.
- **`HOW-TO-CODE-WITH-CLAUDE.md` (managed):** Die Zeile zu `/update-conventions` nennt das
  Angebot einer fehlenden `private/blocklist.txt`. Die Zeilen und Beispiele zu
  `/add-feature` und `/prep-step` nennen den eigenen Doku-Commit, die Zeile zu
  `/step-done` die Frage zu ungesicherten Feature-Dateien einer anderen Nummer (F-080).
- **`scripts/features-index.sh` (managed) und Zone `index-head` in `features/INDEX.md`:**
  Der Index wird geprüft, wie die Regeln es sagen (F-081).
  - Offen sein müssen nur die Einträge: die F-Nummern ganz am Anfang eines Punkts, eine
    Aufgabe oder ein Strang wie `F-001 → F-002`. Eine Begründung darf jede Aufgabe
    nennen, auch eine erledigte oder einen Teilschritt; die Nummer braucht nur eine
    Datei.
  - Die Reihenfolge endet an der nächsten `##`-Überschrift. Eigene Abschnitte des
    Projekts danach verlinkt `just features-index` weiter; ihre Nummern prüft es nicht.
  - Der Kopf des Index empfiehlt einen Punkt je Zeile: Das Verlinken macht jede Nummer
    länger, und ein umbrochener Punkt wird ungleichmäßig.
  - Neu gemeldet werden ein `done`, das vor `created` liegt, und ein Status-Token in
    Großbuchstaben (`DONE`, `IN-PROGRESS` …) als letztes Wort des Titels, allein oder in
    Klammern. Wie jeder Fehler im Kopfblock halten beide `just features-index` an.
  - Die H1 einer Feature-Datei folgt dem Titel wie die Tabelle: Die erste nicht leere
    Zeile nach dem Kopfblock lautet `# F-NNN — Titel`. `just check` meldet eine H1, die
    abweicht oder fehlt; `just features-index` ersetzt sie oder setzt sie hinter den
    Kopfblock. Es schreibt nur diese Dateien neu, jede erst in eine Kopie, und lässt
    jede andere Zeile, die Zeilenenden und die Dateirechte, wie sie sind; nur ein
    fehlender Zeilenumbruch am Dateiende kommt dazu. Der Kommentar zu
    `just features-index` in den justfiles nennt das Angleichen der H1.
- Template-Defaults aus den Migrationsläufen (F-078):
  - **Python-Modul, `justfile` (managed):** `just setup` ruft `uv sync --all-extras` auf.
    Ohne den Schalter installiert uv keine Extras und entfernt vorhandene, Tests mit
    einem Extra scheiterten deshalb lokal und in der CI. `MODULE.md` erklärt das und was
    ein Projekt tut, dessen Extras einander ausschließen.
  - **`.gitignore` (managed):** ignoriert Schlüsselmaterial — `*.pem`, `*.key`, `*.p12`,
    `*.pfx`, `*.jks`, `*.keystore`. Ein öffentliches Zertifikat kommt mit `git add -f`
    oder einer `!`-Zeile trotzdem ins Repo.
  - **`.github/ISSUE_TEMPLATE/bug_report.yml` (managed):** Der Platzhalter für die
    Umgebung nennt keinen Stack und keine Version mehr.
  - **`SECURITY.md` (managed):** Statt der Tabelle „Supported versions“ steht eine Regel,
    die ohne Änderung gilt: Korrekturen gehen ins neueste Release, vor dem ersten
    Release in `main`.
  - **`CODING-STANDARDS.md` (managed), §13:** nennt den Vertrag für Fragmente als
    Abschnitt des Manifests im coding-kit-Template, nicht als Pfad `MANIFEST.md`, den es
    im Projekt nicht gibt.
- actionlint in `just check` (F-078):
  - **`scripts/workflow-lint.sh` (managed, neu):** prüft `.github/workflows` mit
    actionlint. Ohne den Ordner tut es nichts; gibt es Workflows, aber kein actionlint,
    meldet es das und endet mit Fehler; sonst gibt es Funde und Exit-Code von actionlint
    weiter. actionlint findet die Workflows über das Git-Repository und liest eine
    eigene `.github/actionlint.yaml`.
  - **`justfile` (managed), Core und Module go, python, rust, ts-node:** `check` ruft das
    Skript direkt nach der Prüfung des Index auf; die Beschreibungen der Module
    (`MODULE.md`, auch der geplanten java und swift-ios) nennen den Aufruf.
  - **`mise.toml` (managed):** Projekte auf GitHub bekommen `actionlint` und
    `shellcheck`. actionlint prüft damit auch die `run:`-Schritte, lokal mit derselben
    Version wie in der CI, deren Runner shellcheck sonst schon mitbringen. Projekte auf
    Azure DevOps und mit reinem Git bekommen nichts.
- CI-Job des Fragments `docker` (F-078):
  - **`.github/workflows/ci.yml` (managed):** Projekte auf GitHub mit dem Fragment
    `docker` bekommen den Job `docker-build`. Er baut das Image aus der `Dockerfile` im
    Wurzelordner einmal, ohne Tag für eine Registry und ohne Push; fehlt sie, endet er
    mit einem Hinweis. Der Kommentar an `# module:ci-jobs` nennt jetzt auch die
    Fragmente.
- **Nach dem Abgleich:**
  - Fehlt `private/blocklist.txt`, bietet der Abgleich an, sie anzulegen; die Namen trägt
    der Nutzer selbst ein.
  - Zeilen `allow` für einen der festen SSH-Benutzer, etwa `allow git@github.com …`, sind
    überflüssig und können raus.
  - Eine Adresse mit Fortsetzung oder mit etwas vor dem Benutzer ist jetzt ein Fund, auch
    wenn eine alte Zeile ihren Anfang freigab. Der Lint meldet sie beim nächsten Commit
    der Datei; `sh scripts/privacy-lint.sh --all` zeigt alle sofort. Ist der Zusatz
    privat, gehört er in die Blocklist und die Adresse aus der Datei, sonst gibt eine
    Zeile genau diese Adresse frei.
  - Steht ein Eintrag der Reihenfolge in einer Folgezeile seines Punkts, gilt er jetzt
    als Erwähnung und wird nicht mehr auf einen offenen Status geprüft. Den Punkt in eine
    Zeile ziehen, dann zählt er wieder als Eintrag.
  - Meldet `just check` ein `done` vor `created` oder ein Status-Token am Titelende, ist
    der Kopfblock der Feature-Datei von Hand zu korrigieren.
  - Weicht die H1 von Feature-Dateien vom Titel ab, wird `just check` rot, bis
    `just features-index` einmal läuft; es gleicht alle betroffenen Dateien an.
  - Python-Projekte: einmal `just setup`, damit die Extras in `.venv` kommen.
  - Schon versionierte Schlüssel- und Zertifikatsdateien bleiben versioniert;
    `git ls-files -ci --exclude-standard` zeigt sie. Ist ein echter privater Schlüssel
    darunter, gehört er aus dem Repo und erneuert.
  - Hat das Projekt die Tabelle in `SECURITY.md` schon angepasst, zeigt der Abgleich die
    Stelle; eine eigene Support-Politik bleibt als registrierte Abweichung stehen.
  - Projekte auf GitHub: `mise lock` (der Abgleich bietet es an) und `mise install`,
    sonst meldet `just check`, dass actionlint fehlt. Findet actionlint etwas in den
    eigenen Workflows, auch in `run:`-Schritten über shellcheck, gehört das korrigiert;
    bewusste Ausnahmen kommen mit Grund in eine `.github/actionlint.yaml`. Ein eigener
    Schritt oder Job, der actionlint schon aufruft, ist danach doppelt und kann raus.
  - Projekte mit dem Fragment `docker`: Baut ein eigener Job das Image schon, kommt der
    eigene Job aus `ci.yml` heraus — `docker-build` stammt aus dem Template und käme nach
    dem Löschen mit dem nächsten Abgleich zurück. Liegt die `Dockerfile` nicht im
    Wurzelordner, endet `docker-build` nur mit einem Hinweis; dann bleibt der eigene Job
    mit dem richtigen Pfad stehen, als registrierte Abweichung von `ci.yml`.

## 3.10.0 — 2026-12-02

Neu ist das Stack-Modul `rust` (F-099). Dafür versteht die Lizenzprüfung zusammengesetzte
Lizenzangaben, wie sie viele Rust-Pakete nutzen. Anführungszeichen und Backslashes in
der Projektbeschreibung machen keine Dateien mehr kaputt. Projekte können außerdem unter
zwei Lizenzen zur Wahl stehen, `MIT OR Apache-2.0` (F-100).

- **`template-sync.sh render`:** leitet aus `LICENSE_SPDX` die Lizenzart ab (MANIFEST
  § Answers). Genau `MIT OR Apache-2.0` oder `Apache-2.0 OR MIT` ist die Doppellizenz,
  `TBD` lässt die Lizenz offen, jeder andere Wert ist wie bisher eine Lizenz und wird
  nicht abgelehnt. Danach richten sich die Lizenzdateien, über die neuen Bedingungen
  `license:single` und `license:dual` in der Core-Tabelle (MANIFEST § Policies), und die
  Blöcke `license`, `license-single`, `license-dual` und `license-tbd`. In `OPTIONAL`
  lehnt der Render jeden Lizenzblock ab, auch die neuen.
- **`template-sync.sh render`:** erkennt Blockmarken auch als `#`-Kommentar auf einer
  eigenen Zeile, `# template:optional:NAME` … `# /template:optional:NAME`, für Dateien
  ohne HTML-Kommentare wie TOML (MANIFEST § Markers).
- **`MODULE.md` von python, rust und ts-node:** nennen die Lizenzangaben der Pakete. Bei
  rust steht eine `include`-Liste, deren Einträge mit `/` beginnen und die Lizenzdateien
  enthalten, bei ts-node eine `files`-Liste mit den genauen Dateinamen. Muster wie
  `README.md` ohne `/` oder `LICENSE-*` nahmen im Versuch fremde Dateien mit ins Paket.
- **`template-sync.sh render`:** maskiert `"` und `\` in den Werten der Platzhalter, wenn
  das Ziel auf `.toml`, `.json` oder `.py` endet (MANIFEST § Placeholders). In allen
  anderen Dateien, in Pfaden und in den globalen Kit-Regeln bleiben die Werte, wie sie
  sind.
- **Skills `new-project` und `choose-stack`:** zeigen im Plan, also vor der Bestätigung
  und der Installation, den Abschnitt `## Prerequisites` aus der `MODULE.md` des
  gewählten Moduls: Build-Werkzeuge, die mise nicht installiert, zuerst die für den
  eigenen Rechner. Ohne den Abschnitt zeigen sie nichts, und kein Skill installiert diese
  Werkzeuge selbst.
- **Skill `choose-license`:** bietet die Doppellizenz `MIT OR Apache-2.0` an und
  empfiehlt sie für Rust-Bibliotheken zum Veröffentlichen; andere Paare unterstützt das
  Kit nicht. Im Bestandsprojekt nimmt er Lizenzdateien und README-Abschnitt aus dem
  Render. Fehlende Dateien legt er an, vorhandene überschreibt oder löscht er nur nach
  Rückfrage. Haben laut Git auch andere beigetragen, nennt er nur ihre Anzahl und weist
  darauf hin, dass ein Wechsel ihre Zustimmung brauchen kann. Das Feld `license` gleicht
  er in `pyproject.toml`, `package.json` und jetzt auch `Cargo.toml` an, ergänzt es, wenn
  es fehlt, und entfernt es bei „TBD“. In der `pyproject.toml` gilt das ebenso für
  `license-files`. Vorhandene Dateilisten (`include`, `files`) prüft er auf die
  Lizenzdateien.
- **Skills `new-project` und `choose-stack`:** `new-project` übernimmt Lizenzdateien,
  Texte und Paketangaben aus dem Render, `choose-stack` die Paketangaben der neuen
  Modul-Dateien; beide entfernen bei „TBD“ nichts mehr von Hand. Einen eigenen
  Lizenztext setzt `new-project` nur bei einer anderen einzelnen Lizenz als Apache-2.0
  ein, bei MIT den der Vorlage. Rüstete `choose-stack` bisher in einem Projekt mit „TBD“
  ein Modul nach, stand in der neuen `pyproject.toml` der ungültige Wert „TBD“, und
  `uv sync` brach ab.
- **Skill `go-public`:** verlangt die Lizenzdateien passend zur Lizenz, bei der
  Doppellizenz `LICENSE-MIT` und `LICENSE-APACHE` statt einer `LICENSE`.
- **Skill `update-conventions`:** erkennt die Lizenz an den Lizenzdateien, auch die
  Doppellizenz; zwei vorhandene Dateien ergeben nie „TBD“. Passen Antworten und Dateien
  nicht zusammen, meldet er das, bevor er `CONTRIBUTING.md` anbietet, und bietet
  `/coding-kit:choose-license` an.
- **Validator (`just check` des Kits):** prüft die Lizenzprüfung auch im Modul rust und
  die Syntax von Quellen mit der Endung `.tmpl`, etwa `Cargo.toml.tmpl`. Die Blockmarken
  `template:optional` prüft er in beiden Schreibweisen: Der Name steht im MANIFEST, jede
  Marke steht allein auf ihrer Zeile, und die Blöcke sind geschlossen und nicht
  verschachtelt. Bisher fiel ein fehlerhafter Block erst beim Rendern auf.
- **Tests:** neue Fälle für `scripts/license-check.sh` des Templates: gültige und
  fehlerhafte Ausdrücke, bis zu 5.000 Klammerebenen und Namen, die „and“, „with“ oder
  Klammern enthalten. Jeder Fund muss mit Exit-Code 1 enden und Paket und Lizenz nennen.
  Die Render-Tests prüfen Beschreibungen mit Anführungszeichen und Backslashes, auch am
  Ende, und das Modul rust für alle drei Hosts. In der Gruppe `license` laufen dessen
  Rezepte `license-check` und `manifest-check` mit einem nachgestellten `cargo`, also
  ohne installiertes Rust. Als Beispiel für ein
  unbekanntes Tool dient in den Tests zur Erkennung jetzt `ruby`.
  Weitere Render-Tests prüfen jede der drei Lizenzarten mit jedem vollen Modul und auf
  jedem Host, die Doppellizenz in allen Kombinationen aus beiden. Dazu kommen beide
  Schreibweisen der Doppellizenz und Werte, die ihr nur ähnlich sehen, die Lizenzfelder
  in `pyproject.toml` und `Cargo.toml` und `#`-Blöcke, die nicht geschlossen oder
  verschachtelt sind.

### Template

- **Doppellizenz `MIT OR Apache-2.0` (neu):** Neue Projekte bekommen statt `LICENSE` die
  Dateien `LICENSE-MIT` und `LICENSE-APACHE` (beide seed). Die Urheberzeile im MIT-Text
  lautet `Copyright (c) The <Projektname> contributors`, ohne Jahr und Personennamen;
  ändern lässt sie sich in der Datei. README und CONTRIBUTING verweisen auf beide Dateien,
  und laut CONTRIBUTING stehen Beiträge unter beiden Lizenzen.
- **Lizenz „TBD“ in neuen Projekten:** Der Render legt keine `LICENSE` mehr an, und die
  README sagt „License: TBD“.
- **`CONTRIBUTING.md` (managed):** Bei einer Lizenz und bei „TBD“ bleibt der Text gleich.
  Projekte mit `LICENSE_SPDX=MIT OR Apache-2.0` oder `Apache-2.0 OR MIT` bekommen beim
  Update den Text für die Doppellizenz, der auf `LICENSE-MIT` und `LICENSE-APACHE`
  verweist. Diese Dateien legt das Update nicht an: Fehlen sie, meldet
  `/update-conventions` das vor der Übernahme, und `/choose-license` legt sie an.
- **Lizenzfelder in neuen Python- und Rust-Projekten (seed):** Die `pyproject.toml` hat
  zusätzlich `license-files = ["LICENSE*"]`. Damit enthalten Wheel und sdist die
  Lizenzdateien, bisher enthielten sie keine. Bei „TBD“ lässt der Render `license` und
  `license-files` weg, in der `Cargo.toml` das Feld `license`. **Bestehende
  Python-Projekte mit Lizenzdatei:** Das Update ändert die `pyproject.toml` nicht. Die
  Zeile `license-files = ["LICENSE*"]` unter `license` in `[project]` von Hand eintragen.
  Ohne Lizenzdatei, also bei „TBD“, nicht eintragen, denn dann bricht `uv build` ab.
- **Modul rust und Fragment `rust-lang` (neu):** Rust und cargo-deny kommen über mise.
  `just check` prüft Format, clippy, Rust-Doku, Tests, Lizenzen sowie mit cargo-deny
  Quellen und Verbote. Jede Lint-Warnung von Compiler, clippy, rustdoc und Cargo ist ein
  Fehler, ebenso jede Warnung zur `Cargo.toml`, etwa durch einen Tippfehler. `just audit` sucht bekannte
  Sicherheitslücken und braucht Netz. Welche Build-Werkzeuge vorher nötig sind, sagen
  der Abschnitt `## Prerequisites` der `MODULE.md` und im Projekt das Fragment `rust`.
  Unter Windows ist das Modul noch nicht getestet.
- **Projekte, die Rust schon nutzen** (`Cargo.toml` oder `rust` in `mise.toml`): Modul
  und Fragment werden jetzt vorgeschlagen, auch wenn die Rules-Tabelle `tool:rust`
  ablehnt; diese Zeile hat keine Wirkung mehr. Soll Rust Werkzeugsprache bleiben,
  stattdessen `module:rust` ablehnen. Das Fragment gilt dann trotzdem; nur wenn auch die
  Sprachregeln nicht gewünscht sind, zusätzlich `fragment:rust-lang` ablehnen.
- **`.editorconfig` (managed):** rückt `.rs`-Dateien mit vier Leerzeichen ein.
- **`HOW-TO-CODE-WITH-CLAUDE.md` (managed):** Die Skill-Übersicht nennt bei
  `/choose-stack`, dass der Plan die Voraussetzungen der Toolchain zeigt, und bei
  `/choose-license` die Doppellizenz und was der Skill im Bestandsprojekt nachzieht.
- **`scripts/license-check.sh` (managed):** wertet Lizenzangaben als Ausdruck aus.
  - `AND` bindet stärker als `OR`, und Klammern dürfen bis zu 20 Ebenen tief
    verschachtelt sein. `(MIT OR Apache-2.0) AND Unicode-3.0` ist jetzt erlaubt.
  - `<Lizenz> WITH <Ausnahme>` zählt als ein Name und braucht eine eigene Zeile `allow`.
    Andere Alternativen gelten trotzdem:
    `Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT` ist auch wegen MIT erlaubt.
  - Operatoren sind ganz groß oder ganz klein geschrieben, `MIT and ISC` ist also
    erlaubt, `MIT And ISC` nicht. Enthält eine Angabe ein großes `AND` oder `OR`, gehören
    „and“ und „or“ zu den Namen.
  - Gültige Angaben, die bisher erlaubt waren, bleiben es. Fehlt ein Name, passen die
    Klammern nicht oder steht ein `WITH` falsch, ist die ganze Angabe jetzt ein Fund,
    etwa `MIT OR AND` oder `MIT OR Apache-2.0 WITH`; bisher reichte dort meist eine
    erlaubte Alternative.
  - Mehrere Leerzeichen hintereinander zählen wie eines.
- **`license-policy.txt` (managed):** beschreibt diese Regeln und erlaubt zusätzlich
  `Unicode-3.0` und `Apache-2.0 WITH LLVM-exception`. Eigene Zeilen bleiben beim Update
  erhalten. Eine Ausnahme, die ein Projekt nur wegen verschachtelter Klammern, `WITH`
  oder kleingeschriebener Operatoren eingetragen hat, ist vielleicht nicht mehr nötig.
- **Projektbeschreibung in neuen Projekten (seed):** `pyproject.toml` und `__init__.py`
  (Modul python) und `package.json` (Modul ts-node) enthalten Anführungszeichen und
  Backslashes der Beschreibung jetzt richtig maskiert, ebenso die `Cargo.toml` des neuen
  Moduls rust. Bisher konnten beide Zeichen
  diese Dateien ungültig machen oder den Text verändern (aus `C:\temp` wurde `C:` mit
  einem Tabulator). In bestehenden Projekten ändert das Update diese Dateien nicht.
  Enthält die Beschreibung dort eines der Zeichen, die Dateien einmal prüfen und bei
  Bedarf von Hand berichtigen.

### Known limitation

- cargo-deny (Modul `rust`): Seit 0.21.0 gibt es kein fertiges Binary für `macos-x64`
  (Macs mit Intel-Chip). In der `mise.lock` fehlt dieser Eintrag deshalb, und `lock-check`
  meldet dort `gaps`. Auf diesen Macs fehlt `just check` damit cargo-deny. Die Lücke
  liegt beim Hersteller; die CI läuft auf Linux und ist nicht betroffen.

## 3.9.0 — 2026-12-01

Das Kit erkennt unter Windows, ob mise aktiv ist, und trägt dessen Shim-Ordner auf
Wunsch in den Benutzer-PATH ein (F-097); eine Personal-Config mit CRLF behält dort ihre
Zeilenenden (F-095). Der Installer schlägt den Projekte-Ordner nicht mehr unter den
Dokumenten vor, und das Kit weist auf einen Projekte-Ordner in einem Sync-Ordner hin
(F-096).

- **`template-sync.sh synced-folder`** (neu, F-096): meldet, ob ein Ordner — oder mit
  `--config` der Projekte-Ordner der Personal-Config — im Ordner eines Sync-Dienstes
  liegt: OneDrive über die Variablen `OneDrive`, `OneDriveConsumer` und
  `OneDriveCommercial`, Dropbox über `~/Dropbox`. Auf dem Mac erkennt der Befehl auch
  iCloud Drive (`icloud`) und die Dienste unter `~/Library/CloudStorage`
  (`cloudstorage`). Bei `~/Documents` und `~/Desktop` fragt er macOS über `osascript`,
  ob der Ordner in der Cloud liegt (`desktop-documents`), etwa durch „Schreibtisch &
  Dokumente“ in iCloud; ohne klare Antwort gilt der Ordner als lokal. Die Pfadformen
  `C:/…`, `C:\…` und `/c/…` gelten als gleich, Laufwerkspfade und auf dem Mac alle Pfade
  ohne Rücksicht auf Groß- und Kleinschreibung. Der Installer schlägt jetzt
  `~/Coding-Projects` vor statt eines Ordners unter den Dokumenten, fragt vor einem
  Ordner in einem Sync-Ordner nach und weist bei einer bestehenden Personal-Config
  darauf hin.
- **`/coding-kit:update-conventions global` (G1)** weist ebenso darauf hin, wenn der
  Projekte-Ordner der Personal-Config in einem Sync-Ordner liegt, auch im Modus
  `status`; er verschiebt nichts und schreibt nichts (F-096).
- **`template-sync.sh mise-check` unter Windows** (F-097): Er findet die Shims von mise
  jetzt unter `%LOCALAPPDATA%\mise` (bzw. `MISE_DATA_DIR`, `XDG_DATA_HOME`, auch in
  Windows-Schreibweise), erkennt die Shell auch als `bash.exe` und prüft per PowerShell,
  ob der Ordner im Benutzer-PATH steht (neue Zeile `userpath`). Statt einer Zeile für eine
  Startdatei urteilt er `offer-path` (Ordner vorn in den Benutzer-PATH), `restart` oder
  `manual` (Benutzer-PATH nicht lesbar oder überdeckt von außerhalb, etwa aus dem
  System-PATH). Bisher meldete er die Shims als fehlend, auch wenn sie im PATH standen.
  `tool-check` nutzt denselben Ordner und zählt einen Shim ohne Version unter Windows
  nicht mehr als vorhanden; `set-mise` lehnt Windows ab.
- **`template-sync.sh set-mise-path`** (neu, F-097): trägt unter Windows den Shim-Ordner
  von mise vorn in den Benutzer-PATH ein. Die übrigen Einträge bleiben in Reihenfolge und
  Schreibweise (`%USERPROFILE%`-Einträge bleiben variabel); steht der Ordner schon in
  anderer Schreibweise drin (etwa `%LOCALAPPDATA%\mise\shims`), rückt dieser Eintrag so
  nach vorn. Der Wert behält seinen Typ, und Windows bekommt die Änderung mitgeteilt.
- **Installer (Schritt 6) und `/coding-kit:update-conventions global` (G8)** bieten das
  Eintragen unter Windows bei `offer-path` an statt einer Zeile für eine Startdatei. Sie
  rufen `set-mise-path` erst nach Zustimmung auf und nennen sonst den Weg von Hand; die
  README beschreibt den Windows-Weg (F-097).
- **`template-sync.sh set-global`:** Eine Personal-Config mit CRLF-Zeilenenden behält
  sie jetzt auch unter Windows in jeder Zeile (F-095). Bisher entfernte das gawk der Git
  Bash das `\r` beim Lesen; die gesetzten Zeilen bekamen kein CRLF, die übrigen verloren
  es.

## 3.8.0 — 2026-11-23

Private Inhalte gelangen beim Abgleich und am Privacy-Lint vorbei nicht mehr unbemerkt
ins Repo, und der Lint meldet weniger Fehlalarme (F-069). Bestehende Projekte bekommen
Lint, Allowlist und Doku über `/update-conventions`; danach prüft der Lint auch
`private/README.md` und die `mise.lock`, und Funde dort sind echt.

- **`template-sync.sh merge`:** Eine Template-Datei, deren Projektfassung Git ignoriert
  und die vom Template abweicht, heißt jetzt `ignored` und bekommt kein Ergebnis — sie
  enthält vermutlich private Inhalte, etwa Notizen in `private/README.md`. Weicht das
  Ergebnis der `.gitignore` von der Projektfassung ab oder fehlt die Datei im Projekt,
  meldet `merge` außerdem jede heute ignorierte Datei, die damit sichtbar würde
  (`unignored`), etwa einen Schlüssel, den nur eine Projektzeile wie `*.pem`
  ausschloss. Ohne Git entfallen beide Prüfungen, ein Projekt unterhalb der Wurzel
  seines Repos bekommt statt `unignored` eine Warnung, und ein `.git`, das Git nicht
  lesen kann, bricht den Merge ab.
- **`/coding-kit:update-conventions`:** klärt `ignored` vor allen anderen Dateien
  (umbenennen, etwa nach `private/notes.md`, oder `skip`) und zeigt die
  `unignored`-Dateien, bevor er die `.gitignore` anbietet.
- **`/coding-kit:go-public`:** Die Liste erlaubter Platzhalter im Privacy-Scan nennt
  dieselben Beispiel-Domains wie der Privacy-Lint, dazu die Werte der
  `privacy-allowlist.txt` des Projekts.

### Template

- **`HOW-TO-CODE-WITH-CLAUDE.md` (managed):** Die Übersicht von `/update-conventions`
  nennt den Schutz für ignorierte Dateien.
- **`scripts/privacy-lint.sh` (managed):** prüft jede Datei, die er bekommt — auch
  unter `private/` und die `mise.lock`. Bisher übersprang er jeden Pfad mit `/private/`,
  unter macOS also alles unter `/private/tmp`, und ein versioniertes
  `private/README.md` blieb ungeprüft. Weniger Fehlalarme:
  - Eine IP zählt nur, wenn jede Zahl höchstens 255 ist und keine weitere Ziffer
    angrenzt.
  - In Lock-Dateien und Pin-Listen (`*.lock`, `package-lock.json`, `requirements*.txt`
    und andere) zählt eine IP nur als Host einer URL; Pfade, E-Mails und Blocklist
    gelten dort weiter.
  - Keine IP sind Abschnittsnummern nach `§` und Versionen direkt nach einem
    Produktnamen mit Schrägstrich, etwa in einem User-Agent.
  - Ein Pfad zählt nur, wenn vor seinem ersten Schrägstrich nichts Wortartiges steht —
    eine Spaltenliste wie „Name/Users/…“ ist keiner. Der Fund nennt jetzt den Pfad.
  - Erlaubt sind auch `example.net`, Subdomains der Beispiel-Domains und die Endungen
    `.example`, `.test`, `.invalid` und `.localhost`.

  Eine Datei, die er nicht prüfen kann, zählt jetzt als Fund, statt still
  durchzugehen; Dateinamen und Blocklist-Begriffe, die mit `-` beginnen, prüft er
  jetzt auch, und `--all` endet bei Funden überall mit 1 (GNU-xargs lieferte 123). Werte
  aus der neuen `privacy-allowlist.txt` (unten) lässt er durch. Der Lint braucht dafür
  awk neben grep; beides ist in Git Bash und WSL enthalten.
- **`privacy-allowlist.txt` (managed, neu):** gibt einzelne Werte frei, die der
  Privacy-Lint blockiert, im Projekt aber legitim sind — etwa die Netzadresse eines
  privaten Bereichs in einer dokumentierten Sperrliste. Je Zeile `allow <Wert> <Grund>`,
  der Wert genau so, wie der Lint ihn meldet, und er gilt in jeder Datei. Bereiche,
  Präfixlängen und Muster sind nicht erlaubt; eine Zeile, die der Lint nicht lesen kann,
  blockiert jeden Commit. Das Template bringt nur den erklärenden Kopf mit; eigene
  Zeilen bleiben beim Drei-Wege-Merge erhalten wie in `license-policy.txt`.
- **`CONTRIBUTING.md` (managed):** nennt die Allowlist im Abschnitt Secrets policy.
- **`private/README.md` (managed):** sagt, dass die Datei versioniert ist und keine
  Notizen aufnimmt — die gehören in eine andere Datei, etwa `private/notes.md`. Der
  Abschnitt zur Blocklist verweist für den umgekehrten Fall auf die Allowlist.

## 3.7.0 — 2026-11-22

Die Startwerte im Template stehen wieder auf aktuellen Versionen (F-062). Neue Projekte
bekommen sie beim Anlegen; bestehende sehen die Werte in managed Dateien als Angebot von
`/update-conventions` und entscheiden je Datei.

- **Doku (`docs/renovate-preset.md`):** Mehrere Startwerte zusammen hebt das Kit
  direkt auf main an, mit einem daraus gerenderten Projekt geprüft, Action-SHAs und
  mise-Version von Hand; der Weg über einen Dashboard-PR bleibt für einzelne Werte.

### Template

- **Workflows `ci.yml` und `codeql.yml` (managed):** `actions/checkout` v7.0.1,
  `jdx/mise-action` v5.3.0, `github/codeql-action` v4.39.4, jeweils als Commit-SHA.
  mise-action v5 installiert ohne feste mise-Version nur Releases, die mindestens 24
  Stunden alt sind.
- **`azure-pipelines.yml` (managed):** mise v2026.11.12.
- **Modul go — `mise.toml` (managed) und `go.mod` (nur neue Projekte):** go 1.27.
- **Modul python — `mise.toml` (managed):** python 3.15. Ein Projekt mit älterer
  `pyproject.toml` (`requires-python >=3.13`, uv_build 0.11) läuft damit weiter.
- **Modul python — `pyproject.toml` (nur neue Projekte):** `requires-python >=3.15`,
  `uv_build >=0.13,<0.14`, Untergrenzen pytest 9 und ruff 0.17.
- **Modul ts-node — `mise.toml` (managed):** node 26 (die aktuelle LTS) und pnpm 12. Ein
  Projekt mit älterer `package.json` läuft damit weiter: pnpm nimmt die Version aus
  `packageManager`, node 26 erfüllt `engines >=24`.
- **Modul ts-node — `justfile` (managed):** Der Kommentar zu `license-check` nennt,
  was pnpm 12 ohne Laufzeit-Abhängigkeiten ausgibt (`{}`); das Rezept selbst bleibt.
- **Modul ts-node — `package.json` (nur neue Projekte):** `engines >=26`,
  `packageManager` pnpm 12.21.0, TypeScript 7, vitest 5, Biome 2.6 und `@types/node`
  26.6.

## 3.6.0 — 2026-11-20

Die Lizenzprüfung hat eine gemeinsame Regel je Projekt (F-058): `license-policy.txt`
führt die erlaubten Lizenzen und Ausnahmen je Paket mit Grund, und ein Prüfskript im
Core bewertet die Liste, die das Modul liefert. Gesperrt bleiben GPL, AGPL und LGPL, MPL
ist erlaubt — die Regel in Worten nennt das jetzt auch so. Neben go prüfen jetzt auch
python und ts-node ihre Laufzeit-Abhängigkeiten in `just check`; eine bewusste Ausnahme
löst nicht mehr die ganze `justfile` aus dem Template.

- **Skills add-feature, prep-step und audit-code:** nennen die Regel „kein GPL, AGPL
  oder LGPL; MPL erlaubt; Ausnahmen begründet in `license-policy.txt`“ statt „kein
  GPL/AGPL“.
- **Validator (`just check` des Kits):** prüft, dass `check` in den `justfile`s der
  Module go, python und ts-node `just license-check` aufruft und dieses Rezept die Liste
  an `scripts/license-check.sh` gibt.
- **Tests:** neue Fälle für `scripts/license-check.sh` des Templates (`OR`, `AND`, „; “,
  `WITH`, Klammern, Ausnahmen mit und ohne Grund, leere Liste, Freigabeliste der
  Vorlage) unter dash, bash und mawk.
- **CHANGELOG 3.5.0:** Die beiden Hinweise zu eigener `justfile` (`keep`) sind
  richtiggestellt — das Update mergt ein, nur bei einem Konflikt gewinnt die
  Projektseite.

### Template

- **`license-policy.txt` (neu, managed):** die Lizenzregel des Projekts. Zeilen
  `allow <Lizenz>` in der Schreibweise der Werkzeuge (SPDX-Kürzel und ältere Namen) und
  `except <Paket> <Grund…>`; der Grund ist Pflicht. Eigene Zeilen bleiben beim Update
  erhalten.
- **`scripts/license-check.sh` (neu, managed):** bewertet eine Liste
  `Paket<TAB>Lizenz` gegen die Regel und meldet alle Verstöße auf einmal. Bei `OR`
  reicht eine erlaubte Alternative; bei `AND` und „; “ müssen alle Teile erlaubt sein;
  `WITH` und verschachtelte Klammern nur, wenn der ganze Text freigegeben ist.
- **`CODING-STANDARDS.md` § 8 und `CLAUDE.md` (Zone `claude-conventions`):** die Regel
  „keine GPL, AGPL oder LGPL; MPL erlaubt“, Ausnahmen mit Grund in `license-policy.txt`.
- **Modul go — `justfile`, Rezept `license-check`:** listet die Bibliotheken mit
  `go-licenses report`, ohne das eigene Modul, und gibt sie an
  `scripts/license-check.sh`. Das Ergebnis bleibt wie bisher (LGPL und GPL rot, MPL
  grün); neu ist die Ausnahme je Bibliothek in `license-policy.txt`. Eigene `justfile`
  (`keep`) mit Konflikt: das Rezept so übernehmen:

  ```just
  # License gate (part of check): every dependency's license must be allowed in
  # license-policy.txt. go-licenses (via mise) lists the libraries the code imports, tests
  # left out; the project's own module is not checked.
  license-check:
      #!/bin/sh
      set -eu
      report=$(mktemp)
      trap 'rm -f "$report" "$report.err" "$report.tsv"' EXIT
      if ! go-licenses report ./... > "$report" 2> "$report.err"; then
        cat "$report.err" >&2
        exit 1
      fi
      awk -v self="$(go list -m)" '{
        split($0, f, ","); lic = $0; sub(/^[^,]*,[^,]*,/, "", lic)
        if (f[1] != self && index(f[1], self "/") != 1) print f[1] "\t" lic
      }' "$report" > "$report.tsv"
      sh scripts/license-check.sh "$report.tsv"
  ```

- **Modul python — `justfile`, neues Rezept `license-check`, `check` ruft es am Ende:**
  exportiert die Laufzeit-Abhängigkeiten samt Extras (`uv export --no-dev
  --all-extras`), installiert sie in eine Wegwerf-Umgebung, listet sie mit
  `pip-licenses` und gibt die Liste an
  `scripts/license-check.sh`. `.venv`, die Gruppe `dev` und das Projekt selbst bleiben
  draußen.
- **Modul python — `pyproject.toml` (Seed), neue Gruppe `licenses`:** hält
  `pip-licenses`; die genaue Version steht in `uv.lock`, in die `.venv` kommt es nicht.
  Bestehende Projekte tragen die Gruppe unter `[dependency-groups]` von Hand nach — ohne
  sie bricht `just license-check` mit einem Hinweis ab — und führen danach `uv lock`
  aus:

  ```toml
  # Only for `just license-check`: not installed into .venv, the exact version is in uv.lock
  licenses = [
      "pip-licenses>=5.5",
  ]
  ```

- **Modul ts-node — `justfile`, neues Rezept `license-check`, `check` ruft es am Ende:**
  bewertet `pnpm licenses list --prod --json`; `devDependencies` zählen nicht — ein
  Paket, das ein Bundler mit ausliefert, gehört deshalb in `dependencies`.
- **Modul python — eigene `justfile` (`keep`) mit Konflikt:** in `check` als letzte
  Zeile `just license-check` ergänzen und das Rezept so übernehmen:

  ```just
  # License gate (part of check): every runtime dependency's license must be allowed in
  # license-policy.txt. The runtime dependencies, extras included, go into a throwaway
  # environment, where pip-licenses (group `licenses`, version in uv.lock) lists them;
  # .venv, the dev group and the project itself stay out. A license text spanning several
  # lines becomes one line.
  license-check:
      #!/bin/sh
      set -eu
      tmp=$(mktemp -d)
      trap 'rm -rf "$tmp"' EXIT
      if ! grep -q '^licenses[[:space:]]*=' pyproject.toml; then
        echo "license-check: pyproject.toml needs the dependency group licenses with pip-licenses" >&2
        exit 1
      fi
      uv export -q --only-group licenses --no-emit-project --no-hashes \
        --format requirements.txt -o "$tmp/tool.txt"
      uv export -q --no-dev --all-extras --no-emit-project --no-hashes \
        --format requirements.txt -o "$tmp/runtime.txt"
      uv venv -q "$tmp/env"
      uv pip install -q --python "$tmp/env/bin/python" -r "$tmp/runtime.txt"
      uv run -q --isolated --no-project --with-requirements "$tmp/tool.txt" \
        pip-licenses --python "$tmp/env/bin/python" --with-system --format=json \
        --output-file "$tmp/licenses.json" > /dev/null
      "$tmp/env/bin/python" -c 'import json, sys
      for p in json.load(open(sys.argv[1])):
          print(p["Name"] + "\t" + " ".join(p["License"].split()))' "$tmp/licenses.json" \
        > "$tmp/licenses.tsv"
      sh scripts/license-check.sh "$tmp/licenses.tsv"
  ```

- **Modul ts-node — eigene `justfile` (`keep`) mit Konflikt:** in `check` als letzte
  Zeile `just license-check` ergänzen und das Rezept so übernehmen:

  ```just
  # License gate (part of check): every runtime dependency's license must be allowed in
  # license-policy.txt. pnpm lists the `dependencies` with their licenses; devDependencies
  # and the project itself stay out. Without runtime dependencies pnpm prints a sentence
  # instead of JSON — that one means an empty list.
  license-check:
      #!/bin/sh
      set -eu
      tmp=$(mktemp -d)
      trap 'rm -rf "$tmp"' EXIT
      pnpm licenses list --prod --json > "$tmp/licenses.json"
      node -e '
        const fs = require("node:fs");
        const text = fs.readFileSync(process.argv[1], "utf8").trim();
        if (text === "No licenses in packages found") process.exit(0);
        for (const [license, packages] of Object.entries(JSON.parse(text))) {
          for (const p of packages) console.log(p.name + "\t" + license.replace(/\s+/g, " "));
        }
      ' "$tmp/licenses.json" > "$tmp/licenses.tsv"
      sh scripts/license-check.sh "$tmp/licenses.tsv"
  ```

## 3.5.0 — 2026-11-14

Die Lizenzprüfung des Go-Moduls läuft in `just check` (F-057): auf jedem Host gleich,
auch ohne CI und lokal vor jedem Commit. Vorher lief sie nur als eigener Job in der
GitHub-CI, auf Azure und ohne Host gar nicht. Dazu prüfen Installer und
`/coding-kit:update-conventions global`, ob mise in jeder Shell aktiv ist (F-060): Ohne
Aktivierung fehlen Tools, die es nur über mise gibt — etwa go-licenses —, oder es laufen
andere Versionen als die festgelegten. Und Renovate hebt die Tools in `mise.lock`
wöchentlich auf die neueste Version ihrer Hauptversion (F-059); vorher blieben sie auf dem
Stand der Projektanlage.

- **Renovate-Preset (`default.json`):** Lock File Maintenance für den Manager `mise` —
  einmal pro Woche `mise lock --bump`, ein PR für alle Tools, automatisch gemergt bei
  grüner CI. Wirkt in allen Projekten mit dem Preset, sobald der Stand auf `main` des
  Kit-Repos liegt, ohne `/update-conventions`. Die Sperrdateien der Stack-Module pflegt
  die Regel nicht. Ein selbst betriebenes Renovate (etwa auf Azure) braucht
  `"allowedUnsafeExecutions": ["mise"]` und ein Image mit mise
  (`docs/renovate-preset.md`).
- **`/coding-kit:new-project`:** erzeugt die `mise.lock` mit `mise lock --bump` vor
  `mise install` — ein neues Projekt startet mit der neuesten Version jeder Hauptversion
  statt mit der lokal installierten. Der Abschlussbericht für Azure nennt die
  Freischaltung von `mise` für Renovate. `/coding-kit:choose-stack` § Lock-Datei nennt
  die Ausnahme; bestehende Projekte bekommen kein `--bump`.
- **Validator (`just check` des Kits):** prüft, dass jede justfile des Templates das
  Rezept `bump-tools` mit `mise lock --bump` hat — wie schon die Rezepte für den
  Feature-Index.
- **Tests:** Ein Test-Modul hält den Mechanismus `ci.part.yml` geprüft, seit kein
  mitgeliefertes Modul ihn mehr nutzt; die Azure-Pipeline ist für go und docs-only gleich.
- **Modul java (Entwurf):** plant die Lizenzprüfung ebenfalls in `just check` statt als
  CI-Job über `ci.part.yml`.
- **`template-sync.sh mise-check`** (neu): meldet, ob die Shims von mise im `PATH`
  dieser Shell stehen, ob die Startdatei der Shell (zsh: `.zshrc`) die Aktivierung
  enthält — am Ende, weiter oben oder nur auskommentiert — und welches Werkzeug ein
  Ordner vor den Shims überdeckt, etwa node aus nvm; die Installationsordner von mise
  selbst, die eine Aktivierung ohne Shims nach vorn stellt, zählen nicht. Die letzte
  Zeile `verdict` sagt, was zu tun ist (`ok`, `commented`, `manual`, `restart`, `hook`,
  `offer`) — Installer und Skill formulieren nur. Liest nur die Umgebung, schreibt
  nichts.
- **`template-sync.sh set-mise`** (neu): schreibt die Startdatei mit der angehängten
  Aktivierung in einen Ausgabeordner; kopiert wird nach Freigabe.
- **Installer:** neuer Schritt 6 — meldet den Stand und bietet die Zeile für das Ende
  der `.zshrc` an (Standard: Nein). Ein zweiter Lauf im selben Terminal fragt nicht
  erneut, sondern nennt den Neustart. Für bash und fish nennt er nur die Zeile, für
  andere Shells den Verweis auf `mise activate --help`.
- **`/coding-kit:update-conventions global`:** neuer Schritt G8 mit derselben Prüfung;
  eingetragen wird nur nach Freigabe, mit `global <ordner>` (Test) nur berichtet.
- **`template-sync.sh tool-check`** (neu): meldet je Werkzeug, ob es außerhalb eines
  Projekts läuft — aus einem Ordner im `PATH`, der nicht zu mise gehört, oder mit einer
  globalen Version in mise. Shims und Installationsordner von mise zählen nicht.
- **Installer, Schritt 5:** prüft die Werkzeuge mit `tool-check`. Vorher hielt er einen
  Shim von mise ohne Version für vorhanden — oder, bei einer Aktivierung ohne Shims, die
  Version aus dem Projekt, in dem er gestartet wurde —, und `brew install` blieb aus.
- **README:** Abschnitt Toolchain nennt die Aktivierung von mise am Ende der `.zshrc`,
  den Neustart von Terminal und VS Code und die Kontrolle mit `mise doctor`.

### Template

- **`HOW-TO-CODE-WITH-CLAUDE.md`:** Die Skill-Übersicht nennt bei
  `/update-conventions global` die Prüfung, ob mise in jeder Shell aktiv ist; Schritt 3
  der Einrichtung erklärt die Aktivierung (Ende der `.zshrc`, nach nvm), den Neustart
  von Terminal und Editor und `mise doctor`.
- **`README.md` (Zone `readme-getting-started`) und `CONTRIBUTING.md`:** nennen die
  Aktivierung von mise einmal je Rechner, den Neustart und `mise doctor`.
- **Modul go — `justfile`:** `check` ruft am Ende `just license-check`; das Rezept prüft
  mit `go-licenses` aus mise statt per `go run …@latest`. Die Regel bleibt: keine
  Lizenzen der Typen `forbidden` und `restricted`.
- **Modul go — `justfile`, kein Programm mehr im Hauptverzeichnis:** `go build ./...`
  legte bei einem einzigen Hauptpaket eine Programmdatei mit dem Projektnamen ins
  Hauptverzeichnis, die `.gitignore` nicht ausschloss — sie konnte so ins Repo geraten.
  `check` baut jetzt mit `-o /dev/null` (prüft nur, dass alles kompiliert), `build`
  installiert Programme nach `bin/` und kompiliert Bibliotheken nur. Liegt die Datei
  schon im Repo: `git rm --cached <projektname>`.
- **Modul go — `mise.part.toml`:** neuer Eintrag `"go:github.com/google/go-licenses/v2" =
  "2"`. Nach dem Update `mise install` ausführen; mit `mise.lock` zuerst `mise lock`, sonst
  scheitert `mise install --locked` in der CI.
- **Modul go — `ci.part.yml` entfällt:** Der Job `license-check` verschwindet aus
  `.github/workflows/ci.yml`; der Job `check` deckt die Prüfung ab.
- **Modul go — `CODING-STANDARDS.md` (Fragment `go`):** nennt die Prüfung in `just check`
  statt des CI-Jobs.
- **`justfile` (Core und Module go, python, ts-node) — neues Rezept `bump-tools`:**
  `mise lock --bump` hebt jedes Tool in `mise.lock` auf die neueste Version seiner
  Hauptversion; `mise.toml` bleibt. Das ist der Handweg, wo Renovate nicht läuft (Host
  `git`) oder `mise` nicht ausführen darf. Wo Renovate läuft, tut es dasselbe
  wöchentlich über das Preset (siehe oben) — dafür muss das Projekt nichts tun. Eigene
  `justfile` (`keep`): Das Update mergt das Rezept ein; nur wenn es dabei einen Konflikt
  gibt, gewinnt die Projektseite — dann von Hand anhängen:

  ```just
  # Raise each tool in mise.lock to the newest version of its major; Renovate does the
  # same weekly where it runs and may execute mise.
  bump-tools:
      mise lock --bump
  ```

- **`mise.toml`:** Der Kopfkommentar nennt das wöchentliche Anheben durch Renovate (wo
  es läuft und `mise` ausführen darf) und `just bump-tools`.
- **Modul go — eigene `justfile` (`keep`):** Das Update mergt die Änderungen ein; nur
  wenn es dabei einen Konflikt gibt, gewinnt die Projektseite. Dann von Hand nachtragen:
  - im Rezept `check` als letzte Zeile `just license-check`, und `go build ./...` dort
    durch `go build -o /dev/null ./...` ersetzen;
  - das Rezept `license-check` auf
    `go-licenses check ./... --disallowed_types=forbidden,restricted` umstellen;
  - im Rezept `build` `go build ./...` durch `GOBIN="$PWD/bin" go install ./...`
    ersetzen.

## 3.4.0 — 2026-11-10

Azure DevOps Services als dritter Git-Host neben GitHub und „nur Git“ (F-052): Skript,
MANIFEST, Template und Skills kennen `azure`. Das Kit ruft dabei kein `az` auf und fasst
keinen Token an — das Repo legt der Nutzer im Web an, der Skill verbindet das Projekt
über die Clone-Adresse. Azure-Projekte sind immer privat: Azure DevOps legt keine
öffentlichen Projekte mehr an und stellt keines mehr um.

- **`/coding-kit:new-project`:** Host `azure` — zeigt die Schritte, um im Web ein leeres
  Repo anzulegen, prüft die genannte Clone-Adresse mit `remote-check` und setzt
  `origin` nur bei einem erreichbaren, leeren Repo; sonst andere Adresse, als „nur Git“
  weiter oder abbrechen. Keine Frage nach der Sichtbarkeit. Der Abschlussbericht nennt
  die Klicks zum Registrieren der Pipeline, den nötigen Agenten und den Renovate-Lauf der
  Organisation. Auf jedem Host prüft der Skill jetzt zuerst, ob es den Projektordner
  schon gibt — vorher blieb dann ein schon angelegtes Repo verwaist.
- **`/coding-kit:update-conventions`:** Bestandsprojekte mit Azure-Remote bekommen
  `HOST=azure` ohne Frage, die Azure-Dateien je Datei bestätigt. `… host` zieht nach
  Azure um (derselbe Web-Weg) oder von dort weg; ein öffentliches Projekt zieht nur um,
  wenn es privat wird. Bringt ein übernommener Text eine neue `template:adapt`-Stelle
  mit (etwa den privaten Meldeweg in `SECURITY.md` nach einem Wechsel auf „nur Git“),
  fragt der Skill sie jetzt ab, statt den Platzhalter stehen zu lassen.
- **`/coding-kit:go-public`:** auf `azure` kein Übergang — der Weg führt über den Umzug
  nach GitHub; der Preflight läuft auf Wunsch als reine Prüfung.
- **`/coding-kit:name-it`, `propose-to-template`, `/coding-kit:step-done`:** auf `azure`
  ohne `gh` wie bei „nur Git“; step-done fragt nach der Commit-Adresse für Azure, wenn
  `CODING_KIT_EMAIL_AZURE` fehlt.
- **README:** neuer Abschnitt „Auf Azure DevOps“ (Voraussetzungen, nur RSA-Schlüssel,
  Pipeline und Renovate); Personal-Config und Skill-Tabelle um `azure` ergänzt.
- **`template-sync.sh`:** `HOST=azure` gilt in den Antworten. `host` schlägt `azure` für
  Remotes auf `dev.azure.com`, `ssh.dev.azure.com` und `*.visualstudio.com` vor, statt
  sie als „nicht unterstützt“ zu melden; Azure DevOps Server mit eigenem Hostnamen
  bleibt `git`. `commit-email` liefert für Azure-Projekte `CODING_KIT_EMAIL_AZURE`, nie
  die Adresse eines anderen Hosts. Der Go-Modulpfad ist auf `azure` der Projektname.
  `host` gibt einen Hostnamen nur noch aus, wenn er aus Buchstaben, Ziffern, `.`, `_`
  und `-` besteht — ein Zeilenumbruch in der Remote-Adresse konnte eine Zeile der
  Ausgabe fälschen.
- **`template-sync.sh remote-check`** (neu): prüft eine Clone-Adresse, bevor ein
  Projekt damit verbunden wird — Zugangsdaten in der Adresse werden abgewiesen, ohne den
  Server zu fragen; sonst meldet `git ls-remote`, ob das Repo leer ist, Inhalt hat,
  nicht gefunden wird (Azure unterscheidet fehlendes Repo und fehlende Rechte nicht),
  den Host-Schlüssel noch nicht kennt, die Anmeldung ablehnt oder nicht antwortet. git
  fragt dabei nichts, und die Prüfung endet nach spätestens 60 Sekunden — Azure hält
  die Verbindung nach „Repo nicht gefunden“ sonst minutenlang offen. Ausgegeben werden
  nur Hostname und Ergebnis, nie Adresse, Token oder Meldungen von git.
- **`template-sync.sh lock-check`** liest auch die `azure-pipelines.yml`: Ein
  Microsoft-gehostetes Image nennt die Plattform (`ubuntu-*`, `windows-*`), ein Pool
  eigener Agenten meldet sie als unbekannt, und der Skill fragt nach ihr
  (`/coding-kit:choose-stack` § Lock-Datei). Vorher galt ein Azure-Projekt als „ohne
  CI“, und eine Lücke auf der Plattform des Agenten fiel erst in der Pipeline auf.
- **MANIFEST:** § Hosts mit der Zeile `azure` (kein `az`, Repo im Web anlegen,
  nur privat, Pipeline im Web registrieren) und dem Weg ohne Kommandozeilen-Werkzeug im
  Absatz „Host steps in a skill“. Die Policy `host:` darf mehrere Hosts nennen
  (`host:github/azure`); `render` lehnt `VISIBILITY=public` auf `azure` ab.
- **`just check`:** Jede Template-Datei mit Host-Blöcken braucht einen Block je Host;
  der Kontoname in Azure-Adressen (`<org>@vs-ssh.visualstudio.com`,
  `https://<org>@dev.azure.com`) gilt nicht als Mailadresse.
- **Globale Regeln:** neuer Schlüssel `CODING_KIT_EMAIL_AZURE`; `CODING_KIT_DEFAULT_HOST`
  nimmt auch `azure`. `/coding-kit:update-conventions global` bringt die Zeile auf den
  Rechner.
- **Renovate-Preset:** hält die mise-Version in `azure-pipelines.yml` aktuell
  (`MISE_VERSION`, Releases von jdx/mise).

### Template

- **`azure-pipelines.yml`** (neu, nur auf `azure`): dasselbe Prüftor wie lokal —
  mise in fester Version mit Prüfsumme installieren, `mise install --locked`,
  `just setup`, `just check`; läuft auf jedem Branch im Pool `Default` der Organisation
  (eigene Agenten). Einmal im Web registrieren; der Kopf der Datei nennt den Klickweg.
- **`.azuredevops/pull_request_template.md`** (neu, nur auf `azure`): dieselbe
  PR-Vorlage wie auf GitHub, aus derselben Quelle.
- **`renovate.json`** entsteht auf `github` und `azure`; den Renovate-Lauf stellt auf
  Azure die Organisation.
- **Host-Blöcke `host-azure`** in `CLAUDE.md`, `CODING-STANDARDS.md`, `CONTRIBUTING.md`,
  `CODE_OF_CONDUCT.md`, `HOW-TO-CODE-WITH-CLAUDE.md` und `SECURITY.md`: Commit-Adresse
  und privater Meldeweg wie ohne Host, Pull Requests und CI als Prüftor wie auf GitHub.
  Für GitHub- und Git-Projekte ändert sich am gerenderten Text nichts.

## 3.3.1 — 2026-11-04

GitHubs Abhängigkeitsgraph scheitert nicht mehr an der Go-Vorlage (F-056).

- **Go-Modul:** Die Vorlage heißt `files/go.mod.tmpl`. GitHub liest jede `go.mod` im
  Repo für seinen Abhängigkeitsgraphen; an den Platzhaltern der Vorlage schlug der Lauf
  „Graph Update: go_modules“ fehl. Ein Ausschluss je Pfad wirkt auf diese Läufe nicht.
- **Render:** Eine Datei unter `files/**`, deren Name auf `.tmpl` endet, landet ohne
  die Endung im Projekt (MANIFEST § Module contract). Projekte bekommen wie bisher
  `go.mod` mit demselben Inhalt.

## 3.3.0 — 2026-11-03

Git-Host je Projekt, mit „nur Git“ als Grundstufe (F-032, in Arbeit); step-done prüft
Reviewer-Befunde nach, bevor es sie übernimmt (F-055).

- **`template-sync.sh host`:** nennt den Git-Host eines Projekts und woher er kommt —
  `HOST` aus den Template-Antworten, sonst der Vorschlag aus dem Remote `origin`. Erkannt
  werden GitHub, Azure DevOps, GitLab und Forgejo (Codeberg) am Hostnamen; was das Kit
  noch nicht unterstützt, läuft als `git`, ebenso ein Pfad, ein Bare-Repo oder ein
  unbekannter Server. Widersprechen Antworten und Remote, meldet der Befehl das.
  Zugangsdaten in einer Remote-URL gibt er nie aus.
- **MANIFEST:** neuer Antworten-Schlüssel `HOST` und Abschnitt `## Hosts` mit den
  Fähigkeiten je Host (`github`, `git`); `just check` prüft, dass Skript und MANIFEST
  dieselben Hosts kennen.
- **Render nach Host:** `HOST` entscheidet, welche Template-Dateien ein Projekt bekommt
  (neue Policy `host:NAME`) und welche Textblöcke darin stehen (`host-github`,
  `host-git`, abgeleitet wie die Lizenz-Blöcke). Ein Projekt ohne `HOST` rendert wie
  `github` — Bestandsprojekte bleiben byte-gleich. Neuer abgeleiteter Platzhalter
  `{{GO_MODULE}}` für den Go-Modulpfad; bei `git` braucht kein Ziel mehr `OWNER`.
- **Commit-Adresse je Host:** Die Personal-Config trägt je Host eine Adresse
  (`CODING_KIT_EMAIL_GITHUB`, `CODING_KIT_EMAIL_GIT`); `set-global` schreibt sie. Der neue
  Befehl `template-sync.sh commit-email` nennt für ein Projekt die Adresse seines Hosts —
  nie die eines anderen. Der alte Schlüssel `CODING_KIT_GIT_NOREPLY_EMAIL` gilt bis zur
  Umbenennung als GitHub-Adresse; `install.sh` schreibt schon den neuen.
- **`step-done`** (§ 5a), **`new-project`** (Autor-Config) und **`go-public`** setzen die
  Adresse über `commit-email` statt fest die GitHub-Noreply-Adresse; fehlt sie, auf
  GitHub zur Laufzeit über `gh api user`, sonst fragen — immer nur im Projekt
  (`--local`). Eine erfragte Adresse kommt nur nach Freigabe in die Personal-Config.
- **Skills ohne GitHub:** Kann der Host einen Schritt nicht oder ist `gh` nicht
  angemeldet, weisen die Skills ihn als übersprungen aus (mit dem Hinweis `gh auth login`)
  und machen weiter — der Ablauf steht einmal im MANIFEST § Hosts. **`new-project`** fragt
  als Erstes nach dem Git-Host — vorgeschlagen wird `CODING_KIT_DEFAULT_HOST` aus der
  Personal-Config (neu, `template-sync.sh default-host` liest ihn) — und legt ein Projekt
  auf `git` per `git init` lokal an, ohne `gh`. **`go-public`** verweist bei `git` auf den Host-Wechsel und bietet den
  Preflight als reine Prüfung an. **`name-it`** prüft GitHub nur auf GitHub,
  **`propose-to-template`** gibt bei `git` Titel und Body ohne `gh`-Befehl aus,
  **`update-conventions`** sucht und gleicht die Sichtbarkeit nur mit angemeldetem `gh` ab.
  **`check-upstreams`** klont das Kit-Repo aus `homepage` statt aus dem eigenen Konto und
  holt den Ref ohne `gh` über `git ls-remote`.
- **README:** Der Abschnitt „Ohne GitHub (nur Git)“ beschreibt den Weg über die Skills
  statt eines Bootstraps von Hand.
- **`update-conventions`, Host je Projekt:** Ein Bestandsprojekt ohne `HOST` bekommt beim
  Abgleich seinen Host — auf GitHub ohne Frage, sonst die Frage, ob es bei Git bleibt
  oder umzieht. Das neue Argument `host` wechselt den Host eines Projekts: Repo privat
  anlegen, alten `origin` unter dem Namen des alten Hosts behalten, `HOST` umstellen,
  Dateien des neuen Hosts anbieten und die des alten zum Entfernen; gepusht wird nur
  auf Bitte. Mit `global` bietet er an, die alte Commit-Adresse nach
  `CODING_KIT_EMAIL_GITHUB` umzubenennen (`set-global --rename-legacy`; `render-global`
  meldet sie als `legacy`).
- **Globale Regeln**, Abschnitt Git & Commits: Commit-Adresse ist die des Projekt-Hosts
  aus der Personal-Config statt immer GitHub-Noreply. Auf jedem Rechner holt
  `/coding-kit:update-conventions global` den geänderten Abschnitt.
- **`step-done`, unabhängiges Review:** Jeder Befund des Reviewers wird zuerst am Code
  nachgeprüft — trifft er zu, gilt er für gleichartige Stellen genauso, trägt seine
  Grundlage? Erst dann wird er behoben, teils behoben oder mit Grund verworfen; die
  Befundliste in der Vorschau nennt je Befund, worauf die Entscheidung beruht. Ein
  Befund gegen eine Entscheidung, die nur im Gespräch fiel, wird verworfen, und die
  Entscheidung kommt in den Verlauf.
- **Reviewer-Agent:** nennt gleichartige Stellen im selben Befund, statt eine
  herauszugreifen.

### Template

- **`HOW-TO-CODE-WITH-CLAUDE.md`:** Der Abschnitt zu `/step-done` sagt, dass jeder
  Befund des Reviewers zuerst am Code nachgeprüft wird, auch an gleichartigen Stellen.
- **Host-Blöcke** in `CLAUDE.md`, `CODING-STANDARDS.md`, `CONTRIBUTING.md`,
  `CODE_OF_CONDUCT.md`, `HOW-TO-CODE-WITH-CLAUDE.md` und `SECURITY.md`: Die GitHub-Texte
  zu Commit-Adresse, Sicherheits- und Verhaltensmeldung sowie zu Pull Requests und CI
  stehen jetzt im Block `host-github`, daneben eine Fassung für Projekte ohne Host
  (`host-git`; Meldung privat an den Maintainer, `just check` statt CI als Prüftor). Für
  GitHub-Projekte ändert sich am gerenderten Text nichts.
- **Nur auf GitHub:** `.github/` (Issue- und PR-Vorlagen, CI, CodeQL) und
  `renovate.json` entstehen nur noch bei `HOST=github`.
- **Host im Projekt:** `.claude/template-answers` bekommt beim Update den Schlüssel
  `HOST` — GitHub-Projekte ohne Frage, alle anderen nach Rückfrage. Für GitHub-Projekte
  ändert sich an den Dateien nichts.
- **Go-Modul:** `go.mod` nutzt `{{GO_MODULE}}`; auf GitHub unverändert
  `github.com/<owner>/<name>`, ohne Host nur der Projektname.

## 3.2.1 — 2026-11-03

Die Auto-Memory-Übertragung meldet keine falschen Fehler mehr (F-051).

- **`update-conventions`, A5:** Ein Eintrag gilt als in den Graph übertragen, sobald
  `add_memory` „queued" meldet; dann wird seine Datei gelöscht. Bisher wartete A5, bis
  eine Abfrage der Gruppe die Episode listete. Die Abfrage liefert aber nur die ersten
  Episoden nach ID, nicht die neuesten, und eine frische ist oft noch in Verarbeitung —
  in jeder größeren Gruppe hieß es deshalb „nicht angekommen", und die Datei blieb
  liegen. Scheitert der Aufruf oder ist der Graph nicht erreichbar, bleibt die Datei wie
  bisher liegen. Der Bericht nennt den Rückweg: Der Text steht im Transkript der
  Session.

## 3.2.0 — 2026-11-01

Betrieb ohne Graphiti, Auto-Memory abgelöst (F-033). Projekte sollen auf jedem Rechner
gleich laufen. Wissen ohne Ort im Repo liegt deshalb im Graph, den mehrere Rechner
erreichen, oder in der getrackten `docs/notes.md`, nie in der Auto-Memory von Claude
Code, die nur auf einem Rechner liegt. Auf jedem Rechner holt
`/coding-kit:update-conventions global` die geänderten globalen Regeln, Projekte holen
die Vorlage per `/coding-kit:update-conventions`.

- **Globale Regeln**, Abschnitt Graphiti Memory (jetzt „Graphiti Memory und
  Projektnotizen“): Die Ablage wählt das Projekt, nicht der Rechner — mit Graphiti-Block
  der Graph, sonst `docs/notes.md`. Ohne Graphiti gibt es keine Wegweiser je Feature,
  das leistet `features/INDEX.md`. Hat ein Projekt einen Block, ist der Graph aber nicht
  erreichbar, wird nicht mehr still übersprungen: Was geschrieben werden sollte, meldet
  Claude in einem Satz mit dem Text zum Nachtragen. Die Auto-Memory wird in Projekten
  nie genutzt.
- **update-conventions:** Eine seed-Datei, die das Template neu hat und das Projekt nie
  hatte, wird zum Anlegen angeboten (bisher nur gemeldet); eine gelöschte bleibt beim
  Melden. Dafür kennt `template-sync.sh zones` den Zustand `new-file` — die Datei fehlt
  und hat keine Seed-Basis; das Ergebnis ist dann die ganze Datei aus dem Render.
- **step-done, new-project, go-public, add-feature, prep-step, refine-requirements:**
  Jede Graphiti-Schreibstelle schreibt nur mit Graphiti-Block. Ist der Graph dann nicht
  erreichbar, meldet der Skill in einem Satz, was er nicht schreiben konnte, mit dem Text
  zum Nachtragen; bisher übersprang er still.
- **new-project:** Die Frage nach der group_id ist mit dem Projektnamen vorbelegt, wenn
  die Session Graphiti-Werkzeuge hat, sonst mit „kein Graphiti"; der Hinweis nennt
  `docs/notes.md` und den Weg, den Block später nachzurüsten.
- **update-conventions global** (neu G7): bietet für `~/.claude/settings.json` zwei
  Werte an, jeden einzeln mit Grund und Diff — `"autoMemoryEnabled": false` (die
  Auto-Memory für alle Projekte aus) und `"cleanupPeriodDays": 365` (Transkripte ein
  Jahr statt 30 Tage). Ein passender Wert wird nur gemeldet, alle anderen Einträge
  bleiben. Die README nennt beide im Kasten zu den globalen Einstellungen. G6 stellt klar:
  Der Stand des Abgleichs kommt nur in den Datenordner des laufenden Plugins, nie in den
  einer anderen Plugin-Quelle (etwa des installierten Plugins bei einem Test mit
  `--plugin-dir`); sonst meldet deren Hook in jeder Session eine Änderung.
- **update-conventions** (neu A5, jeder Projektlauf): überträgt die Auto-Memory des
  aktuellen Projekts auf diesem Rechner — Projektwissen in den Graph bzw. nach
  `docs/notes.md`, Privates nach `private/`, Übergreifendes in die Graph-Gruppe `main` —
  nach einer gemeinsamen Freigabe mit dem umgeschriebenen Text je Eintrag. Gelöscht wird
  erst, wenn das Ziel den Eintrag nachweislich hat (im Graph: die Gruppe listet die
  Episode). Einen Ordner, den sich mehrere Projekte teilen, meldet der Schritt nur, ohne
  zu übertragen oder zu löschen; andere Projekte und Transkripte fasst er nie an.
- **`template-sync.sh`:** `settings` liest diese beiden Werte, `set-settings` schreibt
  sie in einen Ausgabeordner und ändert sonst kein Byte der Datei; ungültiges JSON wird
  abgelehnt. `memory-dir` findet den Auto-Memory-Ordner eines Projekts: über
  `autoMemoryDirectory`, den eigenen Ordnernamen per Umgebungsvariable, den aus dem
  Repo-Pfad gebildeten Namen (Worktrees teilen ihn) oder die Transkripte, die den Pfad
  nennen.

### Template

- **`.claude/settings.json`:** `"autoMemoryEnabled": false` — die Auto-Memory von Claude
  Code ist im Projekt aus, auch wenn sie global an ist. `.claude/README.md` erklärt den
  Grund.
- **`docs/notes.md`** (neu, seed): Projektnotizen für Wissen ohne anderen Ort im Repo,
  mit einem Kopf (Zone `notes-head`), der sagt, was hinein gehört und was nicht.
  Bestandsprojekte bekommen die Datei zum Anlegen angeboten.
- **`CLAUDE.md`:** Die Zone `claude-startup` lädt `docs/notes.md` per `@docs/notes.md`;
  die Zone `claude-graphiti` meldet nicht Geschriebenes statt es still zu überspringen.
- **`HOW-TO-CODE-WITH-CLAUDE.md`:** Die Zeile zu `/update-conventions` nennt die
  Übertragung der Auto-Memory, die zwei Settings mit `global` und das Angebot neuer
  Seed-Dateien. Schritt 4 der Einrichtung beschreibt Graph, Projektnotizen und die
  abgeschaltete Auto-Memory; Schritt 6 von step-done nennt die Meldung bei nicht
  erreichbarem Graph.

## 3.1.0 — 2026-10-30

Schlankere Graphiti-Schreibzugriffe (F-029). Ein Testlauf zeigte: Kurze Episoden mit
einem Thema halbieren die Entitäten und senken die Serverkosten um rund zwei Drittel,
ohne dass die Suche schlechter wird. Auf jedem Rechner holt
`/coding-kit:update-conventions global` die geänderten globalen Regeln, Projekte holen den
Template-Block per `/coding-kit:update-conventions`.

- **Globale Regeln**, Abschnitt Graphiti Memory: Ohne Nachfrage gespeichert wird nur
  Wissen ohne Ort im Repo (Stolperfallen, Infra-Fakten, Präferenzen,
  Projektübergreifendes) und je abgeschlossenem Feature ein kurzer Wegweiser;
  Entscheidungen und Details stehen in Feature-Datei und ADR. Neu ist eine Form-Regel:
  ein Thema, 2–4 Sätze, höchstens etwa 450 Zeichen, Geltendes im Präsens, keine
  Commit-Hashes, Testzahlen oder Konstantennamen außer als Thema. Die Anweisungen
  „dichte Inhalte in mehrere Episoden splitten“ und „Veraltetes per `delete_entity_edge`
  ersetzen“ entfallen.
- **step-done:** schreibt nur noch, wenn ein Feature `DONE` wird — einen kurzen Wegweiser
  mit F-Nummer, Titel, Pfad der Feature-Datei und Ergebnis. Bei einem Substep, nach dem
  das Feature `IN-PROGRESS` bleibt, schreibt es nichts.
- **add-feature, refine-requirements:** schreiben nicht mehr beim Anlegen oder Ändern.
- **add-feature, prep-step, refine-requirements:** Setzen sie ein Feature auf `DROPPED`
  oder `SUPERSEDED`, schreiben sie einen kurzen Wegweiser mit Grund bzw. Nachfolger;
  prep-step hat diesen Schreibschritt neu. Die Migration in update-conventions schreibt
  keinen.
- **new-project** (Gründungsepisode) und **go-public:** schreiben nach der neuen Regel —
  kurz, ohne Versionsstände.

### Template

- **`CLAUDE.md`**, Abschnitt `claude-graphiti`: Das Schreiben folgt der Graphiti-Regel
  der globalen Kit-Regeln; die Regel „Split dense content into multiple episodes“
  entfällt.
- **`HOW-TO-CODE-WITH-CLAUDE.md`:** Schritt 6 von „What `/step-done` does in detail“
  schreibt nur noch eine kurze Episode in den Graph, wenn das Feature `DONE` wird.

## 3.0.0 — 2026-10-30

Drei Themen: Der autonome `/goal`-Lauf entfällt (F-050), die Bau-Skills arbeiten nach
einem Senior-Maßstab (F-034), und step-done lässt jeden Schritt von einem unabhängigen
Reviewer prüfen (F-037). Hauptversion, weil ein Argument von build-step
wegfällt. Projekte holen die geänderte Vorlage per `/coding-kit:update-conventions`; auf
jedem Rechner holt `/coding-kit:update-conventions global` die geänderten globalen
Regeln.

**Autonomer Lauf entfällt (F-050).** build-step baut nur noch Substep für Substep mit
dir, und jeder Commit braucht deine Freigabe. Der Modus passte nicht zu einer
Arbeitsweise, in der jedes Ergebnis geprüft wird, brauchte Sonderregeln in mehreren
Skills und hing am Verhalten eines eingebauten Claude-Code-Befehls.

- **build-step:** Das Argument `autonom`, der Abschnitt zum autonomen Lauf und die
  Unterscheidung der Modi entfallen; jeder Substep endet mit der Empfehlung für
  step-done. Ein Argument, das der Skill nicht kennt (etwa `autonom` aus einem alten
  Prompt), nennt er und fragt nach.
- **step-done:** Die Ausnahme, unter der im autonomen Lauf ohne Nachfrage verbucht und
  committet wurde, entfällt. Neu steht ausdrücklich da: nie pushen, nie ältere Historie
  ändern — gepusht wird nur auf Bitte.
- **add-feature:** Der Sonderfall „autonomer Lauf ohne erreichbaren Nutzer" im
  Freigabe-Gate entfällt.
- **Globale Regeln**, Abschnitt Git & Commits: Die erste Regel lautet jetzt „Nie
  automatisch committen — erst fragen. Gepusht wird nur auf ausdrückliche Bitte." Die
  Lauf-Freigabe, die als Fragen zählte, entfällt; die Push-Regel stand bisher nur in
  diesem Satz und steht jetzt für sich.
- **README** und Skill-Konvention: Die Anleitung „Autonomer Lauf" und die Hinweise darauf
  entfallen.

**Senior-Maßstab (F-034).** Die Skills regeln den Ablauf, die `CODING-STANDARDS.md` des
Projekts den Inhalt; fehlt sie, gelten die Abschnitte Mindset, Control flow und Secure
coding der Vorlage aus dem Plugin.

- **build-step:** Vor der Fertig-Meldung prüft ein Selbst-Review den Diff nach fünf
  Fragen: verständlich, einfach, sicher, lesbar (nie minifiziert), kein Workaround.
  Funde werden behoben, die Ergebniszeile nennt den Maßstab (Projektdatei oder Ersatz).
  Vorhandene Fehler im berührten Code behebt der Skill gleich mit, mit Test und Vermerk;
  bei großen Korrekturen, bei geändertem Verhalten oder in einem anderen Projektteil
  fragt er vorher. Lässt der Plan keine saubere Lösung zu, hält er an und nennt Grund und
  Wege, statt einen Workaround zu bauen. Behoben: Ein Feature ohne Substeps (Größe S)
  setzt er als einen einzigen Schritt um — bisher hielt er die Stichpunkte des Plans für
  Substeps und stoppte nach dem ersten.
- **step-done:** Das Review prüft nach denselben fünf Fragen gegen denselben Maßstab und
  behebt vorhandene Fehler im berührten Code nach derselben Regel; sie stehen im
  Verlauf-Eintrag unter Funde. Die Zusammenfassung nennt das Review samt Maßstab in einer
  Zeile.
- **teach-step:** Die Kontrolle im Lehr-Loop prüft nach denselben fünf Fragen; vorhandene
  Fehler zeigt der Skill als Hinweis oder Frage, beheben tut sie der Nutzer.
- **prep-step:** lädt denselben Maßstab und plant als Ansatz die einfachste tragfähige
  Lösung, ohne Abstraktion auf Vorrat und ohne Workaround.
- **README:** Die Zeilen zu build-step, step-done und teach-step nennen die fünf Fragen
  und die Fehler-Regel, build-step dazu den Workaround-Stopp.

**Unabhängiges Review (F-037).** Wer den Code geschrieben hat, bestätigt beim Review
leicht seine eigenen Entscheidungen. Jetzt prüft ein zweiter Blick ohne die Begründungen
vom Bauen.

- **Neuer Agent `reviewer`** (`agents/reviewer.md`, der erste Agent des Plugins): darf
  nur lesen und suchen, kennt das Gespräch nicht, prüft den Diff gegen die Feature-Datei
  (Abnahmekriterien, Randfälle, Nicht-Ziele) und den Maßstab (die fünf Fragen,
  vorhandene Fehler) und antwortet nur mit einer Befundliste oder „keine Befunde".
- **step-done:** startet nach dem eigenen Review und grünen Checks genau einen Reviewer,
  bei jeder Größe. Er bekommt F-Nummer, Substep, Diff, neue Dateien und den Pfad des
  Maßstabs, keine Zusammenfassung vom Bauen. Jeder Befund wird behoben oder mit Grund
  verworfen; die Liste steht in der Vorschau vor dem Commit. Ein Lauf je Schritt, kein
  zweiter nach den Korrekturen. Ist der Reviewer nicht verfügbar, sagt step-done das und
  vermerkt es im Verlauf.
- **Validator:** prüft Agent-Dateien — Name gleich Dateiname, `description` und `tools`
  Pflicht, nur Felder, die bei Plugin-Agents wirken, nur lesende Werkzeuge.
- **README** und Skill-Konvention: Zeile zu step-done, Repo-Struktur, neuer Abschnitt
  „Plugin-Agents".

### Template

- **`CODING-STANDARDS.md`**, § 6 Control flow: neue Regel „Human-readable source, never
  minified" — nichts wird komprimiert oder auf eine Zeile gepresst, auch nicht JSON, CSS
  oder Konfiguration; Minifiziertes entsteht nur als Ausgabe des Build-Werkzeugs.
- **`HOW-TO-CODE-WITH-CLAUDE.md`:** Die Zeilen zu `/build-step`, `/step-done` und
  `/teach-step` nennen die fünf Prüffragen und die Fehler-Regel, `/build-step` dazu den
  Workaround-Stopp; „What `/step-done` does in detail" beschreibt das Review entsprechend.
  Dazu beschreiben die Zeile zu `/step-done` und derselbe Abschnitt das unabhängige
  Review durch den Reviewer-Agenten (F-037).

## 2.1.0 — 2026-10-28

Der Feature-Index wird übersichtlicher, und Titel halten den Kopfblock als YAML lesbar
(F-036).

- **`scripts/features-index.sh write`** erzeugt zwei Tabellen statt einer: oben die
  offenen Features nach Nummer, darunter die abgeschlossenen (`DONE`, `DROPPED`,
  `SUPERSEDED`), das zuletzt Fertige zuerst, ohne Datum zuletzt. Jede Tabelle steht unter
  einer Überschrift; Überschriften und Tabellenkopf darf ein Projekt übersetzen, das
  Skript behält sie. Der Titel kommt unverändert aus dem Kopfblock der Feature-Datei.
- **Links in der empfohlenen Reihenfolge:** `write` verlinkt jede F-Nummer dort auf ihre
  Datei und erneuert veraltete Ziele; eine Nummer, die an einem Wort, Pfad oder
  Code-Span hängt (z. B. ein Substep `F-001a`), bleibt Text. `check` meldet fehlende
  Links. Die Skills rufen `just features-index` nach jedem Schreiben schon auf.
- **Titelregel:** `check` meldet Titel mit Doppelpunkt, mit `#` oder mit einem
  Sonderzeichen am Anfang (Anführungszeichen, Klammer, Strich, Backtick u. a.) an der
  Feature-Datei. Markdown-Vorschauen lesen den Kopfblock als YAML-Front-Matter: Ein
  Titel wie `install.sh: …` machte ihn dort ungültig, `… #12` schnitt ihn still ab.
  Solange ein Titel die Regel bricht, schreibt `write` keine Tabelle.
- **add-feature** nennt die Regel in der Titelregel, **prep-step** verweist darauf.
  **update-conventions** A4: Migrierte Titel mit Doppelpunkt (sie entstehen oft aus
  Überschriften wie „Bereich: Thema") werden wie zu lange Titel umformuliert und als
  Vorschlag gezeigt.
- Skript-Tests: 30 neue Prüfungen (Titelregel, Sortierung, Links, übersetzte
  Überschriften).

### Template

- **`scripts/features-index.sh`:** zwei Tabellen, Links in der Reihenfolge, Titelregel.
  Nach dem Update meldet `just check` die alte Tabelle als veraltet — `just
  features-index` erzeugt das neue Format; Titel mit Doppelpunkt vorher in den
  Feature-Dateien umformulieren (Gedankenstrich statt Doppelpunkt).
- **`features/INDEX.md`**, Zone `index-head`: Titelregel um Doppelpunkt, `#` und
  Sonderzeichen am Anfang ergänzt; der Punkt zu den Tabellen beschreibt Ordnung,
  Übersetzung und Links. Der erzeugte Block der Vorlage hat die zwei leeren Tabellen.
  **`features/F-000-template.md`** und MANIFEST § Features nennen die Regel.

## 2.0.0 — 2026-10-28

Neues Dokumentmodell: eine Datei je Feature statt `PROGRESS.md`, Archiv und
`REQUIREMENTS.md` (F-036). Jedes Projekt muss migrieren, bevor es mit den
Skills dieser Version weiterarbeitet.

- **`scripts/features-index.sh`** (Template, POSIX-Shell und awk): `write` erzeugt die
  Tabelle aller Features in `features/INDEX.md` aus den Kopfblöcken der Feature-Dateien,
  sortiert nach Nummer und nur zwischen ihren Markern; ein übersetzter Tabellenkopf
  bleibt. `check` meldet kaputte Kopfblöcke (Pflichtfelder, `id` passend zum Dateinamen,
  erlaubte Werte für Typ, Status und Größe, Datumsformat, `done` und `superseded-by` je
  Status, Titel über 70 Zeichen), doppelte Nummern, eine veraltete Tabelle, eine fehlende
  oder zu niedrige `next-feature`-Zeile und Nummern in der empfohlenen Reihenfolge, die
  keine Datei haben oder nicht offen sind. Bei kaputtem Kopfblock schreibt `write`
  nichts.
- **`add-feature`** berät vor dem Anlegen: erst das Problem hinter der Idee (eine
  mitgebrachte Lösung wird Option), das stärkste Gegenargument, Alternativen bis „nichts
  bauen", dann eine von vier Empfehlungen — aufnehmen, an Bestehendes anhängen, anders
  lösen, nicht aufnehmen (auf Wunsch als Datei mit `DROPPED`). Er legt
  `features/F-NNN-kurzname.md` mit Kopfblock und Erfassung an (Ziel je `type`: Story,
  Ist/Soll, Ziel und was gleich bleibt), zählt `next-feature` hoch, erzeugt die Tabelle
  und schlägt einen Platz in der Reihenfolge vor.
- **`prep-step`** schätzt die Größe aus drei Signalen (Aufwand, Unsicherheit,
  Reichweite; das höchste zählt) und spezifiziert in der Tiefe je Größe — S ohne
  Interview, M mit Fragen zu offenen Punkten, L mit vollem Interview und Example
  Mapping: Abnahmekriterien `AC-n` als Gegeben/Wenn/Dann, Randfälle `EC-n`, Nicht-Ziele,
  Tests, Einbettung, offene Fragen `[CLARIFY]`, datierte Entscheidungen. Fragen aus den
  Blickwinkeln Nutzen, Umsetzung, Prüfung und Sicherheit; ab M eine Alternative; er darf
  abraten (`DROPPED`, `SUPERSEDED`). Danach der Plan mit Substeps, die Ready-Prüfung und
  `PLANNED`; bei M und L wird die Spezifikation vorab freigegeben.
- **`build-step`** liest Spezifikation und Plan aus der Feature-Datei, hält die
  Nicht-Ziele als Grenze ein, nennt je Abnahmekriterium den Beleg und sammelt
  Abweichungen und Entscheidungen für step-done; `IN-PROGRESS` macht beim ersten Substep
  ohne Verlauf-Eintrag weiter.
- **`step-done`** verbucht in der Feature-Datei statt in PROGRESS und Archiv: ein
  Verlauf-Eintrag je Substep (Umgesetzt, Entscheidungen, Abweichung vom Plan, Funde),
  die Abnahmekriterien mit Beleg abgehakt, Status `IN-PROGRESS` bzw. `DONE`, die
  Tabelle per Skript erzeugt, die Reihenfolge nachgezogen.
- **`teach-step`** führt aus der Feature-Datei (Plan, Abnahmekriterien, Nicht-Ziele).
- **Alle fünf** erkennen ein Projekt im alten Format (`PROGRESS.md` mit FEATURE-INDEX,
  keine `features/INDEX.md`) und verweisen auf die Migration; das Freigabe-Gate gilt für
  Feature-Dateien, `features/INDEX.md` und die Ziel-Abschnitte der CLAUDE.md, lange
  Entwürfe gehen nach `private/`. `docs/skill-authoring.md` beschreibt Dokumentmodell,
  Status, Altformat und das neue Gate; die README den Zyklus.
- **`define-requirements`** schreibt keine `REQUIREMENTS.md` mehr: Das Interview füllt
  Ziele, Nicht-Ziele und Rahmenbedingungen im Überblick der Projekt-CLAUDE.md (mit den
  bejahten Eigenschafts-Triggern als Rahmenbedingung), legt je Kern-Feature eine schlanke
  Datei mit `BACKLOG` an, schlägt die Reihenfolge vor und erzeugt die Tabelle;
  Grundsatzentscheidungen werden als ADR vorgeschlagen. Die Auflöse-Regel entfällt.
- **`refine-requirements`** arbeitet auf den Ziel-Abschnitten der CLAUDE.md, den
  Feature-Dateien und ADRs: Teilen und Zusammenlegen über `SUPERSEDED`, Streichen über
  `DROPPED`, Entscheidungen datiert in der Feature-Datei oder als ADR, Umplanung der
  Reihenfolge.
- **`new-project`, `handoff`, `audit-code`, `check-upstreams`** auf die neuen Dateien
  umgestellt; **`update-conventions`** und der **Stop-Hook** erkennen Kit-Projekte auch an
  `features/INDEX.md` (das alte Format weiter bis zur Migration), die Erinnerung des
  Stop-Hooks nennt die Verbuchung in der Feature-Datei.
- **Globale Kit-Regeln:** Aufgaben laufen als F-Nummern mit je einer Datei in
  `features/` (kommt über `update-conventions global`).
- **`scripts/template-sync.sh migrate`** überführt das alte Dokumentmodell eines Projekts
  wortgetreu in Feature-Dateien: Nummer, Titel und Status aus dem FEATURE-INDEX (beide
  Schreibweisen; „→ aufgegangen in" wird `SUPERSEDED` mit `superseded-by`), der offene
  Eintrag unter die Erfassung, seine offenen Substeps unter den Plan, Archiv-Abschnitte
  und Done-Zeilen ohne Archiv-Abschnitt als Verlauf, ältester zuerst; Überschriften
  behalten ihren Abstand, Code-Blöcke bleiben unberührt. Status aus `**Status:**`,
  Substeps und Verlauf (`IN-PROGRESS`, sobald etwas verbucht ist), Daten aus dem Verlauf
  und, wo keins steht, aus der Git-Historie; `type` immer `feature`. Was außerhalb eines
  F-Eintrags steht (die Reihenfolge, ein „Schritt 1.2"), wird mit Zeilenbereich gelistet,
  nicht geraten; mit `--index` kommt der gerenderte Index samt `next-feature` dazu, mit
  `--sections` heißen die Abschnitte in der Doku-Sprache.
- **`update-conventions`** migriert mit dem neuen Abschnitt A4: Index-Vorlage aus dem
  Render (ohne Antworten aus Hilfsantworten), Skript, dann das Urteil — Reihenfolge in den
  Index, `REQUIREMENTS.md` verteilen (Ziele in die CLAUDE.md, Entscheidungen als ADR oder
  in die Feature-Datei, Kern-Features ohne Nummer als neue Dateien), Unzugeordnetes
  klären, lange Titel kürzen —, Tabelle erzeugen, Vorschau gruppenweise mit Stichproben,
  übernehmen und erst danach die Altdateien löschen; Verweise auf die Altdateien in
  anderen Projektdateien stellt er mit Vorschau um. Das Argument `features` macht nur
  diese Migration, auch in einem Repo ohne Template-Antworten.
- **Testläufe** mit `--plugin-dir` an Stellvertreter-Projekten (zusammen 5,58 USD):
  define-requirements an einem neuen Projekt, add-feature mit Abraten (DROPPED),
  prep-step für ein S- und ein L-Feature, step-done für einen ersten Substep
  (IN-PROGRESS) und ein S-Feature (DONE), Migration eines Bestandsprojekts mit
  update-conventions — alle ohne Handarbeit, Endstand per Skript geprüft. Funde: prep-step
  nahm einmal einen leeren Abschnitt Verlauf aus der Vorlage mit (jetzt ausdrücklich
  ausgeschlossen); die Migration zog Verweise auf die Altdateien ohne Regel nach (jetzt
  A4 Schritt 7).
- **Kit:** Tests für den Stop-Hook (Projekt mit `features/INDEX.md`, altes Format,
  Stempel, sauberer Baum, unversionierte Datei, zweiter Stopp, fremdes Repo); der
  repo-lokale Skill `add-skill` nennt die Aufgabenliste des Kits nur noch allgemein — wo
  sie liegt, sagt die Kit-CLAUDE.md.
- **Kit:** Tests für Erzeugen und Prüfen unter dash und bash, mit System-awk und mawk;
  der Validator verlangt Prüfung und Erzeugen in jeder justfile des Templates und die
  Prüfung im Pre-Commit-Hook; der Test-Helfer für Markerpaare zählt nur Marker allein auf
  einer Zeile.

### Template

- **Neu:** `features/INDEX.md` (seed, Zone `index-head` mit Zweck, Titelregel und
  Status-Legende samt Weg zwischen den Status; darunter die empfohlene Reihenfolge, die
  erzeugte Tabelle und `next-feature`) und `features/F-000-template.md` (managed: die
  Vorlage einer Feature-Datei mit Kopfblock und den Abschnitten Erfassung,
  Spezifikation, Plan, Verlauf). MANIFEST § Features beschreibt Dateien, Kopfblock,
  Status, Index und Skript.
- **Entfernt:** `PROGRESS.md`, `PROGRESS-ARCHIVE.md` und `REQUIREMENTS.md` samt ihren
  Zonen; MANIFEST § Removed and renamed targets führt sie. Ihr Inhalt kommt über die
  Migration in `/update-conventions` in die neuen Dateien.
- **`CLAUDE.md`:** Der Überblick hat die Unterabschnitte Ziele, Nicht-Ziele und
  Rahmenbedingungen (Projektinhalt). Die Zonen `claude-startup`, `claude-conventions` und
  `claude-workflow` verweisen auf `features/`; Entscheidungen zu einem Feature stehen in
  seiner Datei, Grundsätzliches als ADR.
- **`justfile`** (core und alle Module): `just check` prüft den Index, `just
  features-index` erzeugt die Tabelle. **`lefthook.yml`:** Der Pre-Commit-Hook prüft,
  wenn Dateien in `features/` im Commit sind, und schreibt nie.
- HOW-TO, README, ADR-README, PR-Vorlage und `private/README.md` auf `features/`
  umgestellt.

## 1.7.0 — 2026-10-27

Neue Zonen erreichen bestehende Projekte und Rechner (F-049).

- **`scripts/template-sync.sh zones`** unterscheidet über eine Basis, ob eine fehlende
  Zone neu ist oder abgewählt wurde. Neue Zustände: `new` auch für Zonen (weder in der
  Datei noch in der Basis — etwa eine neue Kit-Zone oder `claude-graphiti`, nachdem
  Graphiti eingeschaltet wurde), `unconfirmed` (die Datei hat noch keine Basis) und
  `removed` (die Zone steht in Datei und Basis, das Template hat sie entfernt; mit
  Override-Zeile bleibt sie `local`). `opted-out` heißt jetzt: Die Basis kennt die Zone.
  Eine neue Zone setzt das Skript hinter ihren nächsten Vorgänger aus dem Render, ohne
  Vorgänger vor den nächsten Nachfolger, ohne beide ans Dateiende; eine entfernte löscht
  es samt Inhalt. Ohne Namen wendet es `differs`, `new` und `removed` an, `opted-out` und
  `unconfirmed` nur per Name — so lässt sich eine abgewählte Zone zurückholen. Die
  Zählung bei geschützten Blöcken gilt jetzt auch für Zonen.
- **`snapshot --seeds`** setzt die Basis von seed-Dateien als `<Ziel>.seed`; `status`,
  `merge` und `changed` lesen sie nicht. `zones` liest `.base`, sonst `.seed`.
- **`update-conventions`** bietet die neuen Zustände an: eine neue Zone **einsetzen**
  oder **nicht einsetzen** (dann gilt sie als abgewählt — ein „diesmal nicht" gibt es
  dafür nicht), eine gestrichene **entfernen** oder **behalten**, eine Zone ohne Basis
  einmal erfragen, eine abgewählte auf Wunsch zurückholen (Lauf mit dem Namen); bei
  geschützten Zonen zeigt er die Template-Änderung seit dem letzten Sync zur Info.
  Schritt 9 setzt die Seed-Basen in jedem Lauf, auch wenn Zonen abgelehnt wurden. Für
  die globalen Kit-Regeln (Teil G) gilt dasselbe; ihre Basis im Datenordner gibt es
  schon.
- **`new-project`** setzt die Seed-Basen beim Anlegen mit.
- **Text ohne Marker (`bare`, Fund aus dem ersten Testlauf):** Wer eine Zone abwählt,
  löscht ihr Markerpaar und behält meist den Text. Steht der Inhalt einer fehlenden Zone
  wörtlich außerhalb aller Zonen in der Datei und kennt die Basis sie nicht, meldet
  `zones` sie als `bare`; per Name legt das Skript nur die Marker um den Text, statt die
  Zone ein zweites Mal einzusetzen — ebenso beim Zurückholen einer abgewählten Zone.
  Fehlen einer Datei alle Marker, gilt eine Zone, die die Basis kennt, als `opted-out`
  statt `unmarked`. update-conventions bietet `bare` als **Marker setzen** / **so
  lassen** an; die Marker-Migration von Hand (A3) bleibt für Text, der sich geändert
  hat.
- **Kit:** Tests für neue, abgewählte, entfernte und umbenannte Zonen, Dateien ohne
  Basis, alle Einsetz-Stellen, die Auswahl per Name, `snapshot --seeds`, Graphiti nach
  dem Einschalten und eine neue Zone in den globalen Regeln.

### Template

- MANIFEST § Base snapshot: seed-Dateien mit Zonen bekommen eine eigene Basis
  (`<Ziel>.seed` unter `.claude/template-base/`), die nur der Zonen-Abgleich liest.
- MANIFEST § Seed sections: neue, abgewählte und entfernte Zonen und wo eine neue Zone
  eingesetzt wird. Projekte ohne diese Basis werden einmal je fehlender Zone gefragt;
  steht der Text einer Zone noch ohne Marker da, bekommt er auf Wunsch nur seine Marker
  zurück.

## 1.6.0 — 2026-10-27

Globale Kit-Regeln mit dem Plugin ausliefern und abgleichen, Erklär-Niveau (F-040);
Frontmatter-Pflichtfelder für alle Skills (F-048).

**Nach dem Update:** Wer die frühere Kit-Vorlage in `~/.claude/CLAUDE.md` hat, bekommt
beim nächsten Session-Start einen Hinweis. `/coding-kit:update-conventions global`
richtet dann die Kit-Regeln in `~/.claude/rules/coding-kit.md` ein und nimmt — nach
Bestätigung und mit Diff — den Kit-Teil aus der CLAUDE.md; persönliche Zeilen bleiben.
Bis dahin bleibt alles wie bisher. Eine selbst angelegte CLAUDE.md fasst das Kit nicht
an, und wer die Kit-Regeln nicht einrichtet, merkt vom Update nichts.

- **`global/coding-kit.md` (neu):** die globalen Regeln des Kits. Bisher lagen sie als
  Vorlage `templates/global-CLAUDE.md` im Repo-Root, die nur `install.sh` einmal nach
  `~/.claude/CLAUDE.md` kopierte. Jetzt kommen sie mit dem Plugin auf den Rechner und
  werden nach `~/.claude/rules/coding-kit.md` gerendert, das Claude Code in jeder Session
  lädt; `~/.claude/CLAUDE.md` bleibt allein dem Nutzer. Die Abschnitte sind
  `section:`-Zonen (`global-head` mit dem Kommentar für Menschen und dem Titel,
  `global-language`, `global-explain`, `global-git`, `global-graphiti`,
  `global-workflow`). Inhalt wie die Vorlage plus die Regel, nichts ohne ausdrückliche
  Erlaubnis als Artifact zu veröffentlichen; neu ist der Abschnitt Erklär-Niveau mit den
  Stufen `einsteiger`, `junior`, `fortgeschritten` und `senior` und einer freien Notiz.
  Antwortsprache, Stufe und Notiz kommen aus der Personal-Config
  (`CODING_KIT_REPLY_LANGUAGE`, `CODING_KIT_EXPLAIN_LEVEL`, `CODING_KIT_EXPLAIN_NOTE`);
  ohne Wert entfällt die Zeile.
- **`/coding-kit:update-conventions global` (Teil G):** richtet die Kit-Regeln auf dem
  Rechner ein und gleicht sie je Abschnitt über `zones` ab, auch außerhalb eines Projekts;
  jeder andere Lauf prüft sie einmal mit, sobald sie eingerichtet sind. Fehlen Werte,
  startet er `explain-level`; die env-Datei selbst gibt er nicht aus. Eine alte Kit-Kopie
  in `~/.claude/CLAUDE.md` (erkannt an der Kopfzeile der früheren Vorlage) migriert er in
  einem Schritt mit der Einrichtung: Die Kit-Abschnitte gehen hinaus, Persönliches bleibt,
  unklare Zeilen legt er einzeln vor.
  Eine selbst angelegte CLAUDE.md schreibt er nie, er meldet nur Widersprüche zu den
  Kit-Regeln. Der Stand des letzten Abgleichs liegt als Basis im Datenordner des Plugins
  (`snapshot --snapshot`); `global <ordner>` arbeitet mit einem Stellvertreter-Ordner.
  Eine Datei `rules/coding-kit.md` ohne Kennung des Kits fasst er nicht an.
- **Session-Hinweis (neu, `hooks/session-start.sh`):** Beim Start einer Session meldet
  er in einer Zeile eine alte Kit-Kopie in der CLAUDE.md, seit dem letzten Abgleich
  geänderte Kit-Regeln oder Werte (Render gegen die Basis im Datenordner) oder eine
  Personal-Config, die sich nicht lesen lässt. Er schreibt nichts, endet immer ohne
  Fehler und schweigt ohne eingerichtete Kit-Regeln, bei einer fremden Regeldatei und
  bei abgelehnten Änderungen.
- **`install.sh`** schreibt nichts Globales mehr: Schritt 4 meldet eine alte Kit-Kopie,
  eine eigene CLAUDE.md und ob die Kit-Regeln eingerichtet sind, und verweist auf
  `/coding-kit:update-conventions global`. Die Personal-Config legt er mit
  `CLAUDE_CONFIG_DIR` in diesem Ordner an. `templates/global-CLAUDE.md` und der
  `curl`-Weg im README entfallen — der Befehl überschrieb eine eigene CLAUDE.md ohne
  Rückfrage.
- **README:** Abschnitte zu den globalen Kit-Regeln (was das Kit mit den globalen
  Einstellungen macht, Antwortsprache und Erklär-Niveau samt Optionen, wie man sie setzt
  und ändert, eigene Abweichungen und Ergänzungen), zu den Aufrufen von
  `update-conventions` und zum Session-Hinweis.
- **`teach-step`** liest und schreibt kein Lernprofil mehr in Graphiti (ohne Graphiti
  fehlte es ganz): Die Vorauswahl der Vertrautheitsfrage kommt aus der Stufe
  (`einsteiger` → Neuland, `junior` → Grundlagen, ab `fortgeschritten` → Routiniert), die
  des Lernziels aus der Notiz; am Ende schlägt der Skill höchstens einen neuen Notiz-Text
  vor.
- **`propose-to-template`** kennt die Fund-Art „globale Regel": eine Regel aus der
  persönlichen CLAUDE.md oder eine auf dem Rechner geänderte Zone der Kit-Regeln, mit der
  Kit-Datei als Ziel (Material deutsch, Issue-Titel `global: …`).
- **`scripts/template-sync.sh render-global` (neu):** rendert die Kit-Regeln mit den
  Werten der Personal-Config nach `OUT/rules/coding-kit.md`. Die Datei liest das Skript
  als Shell-Syntax, ohne sie auszuführen (Kommentare hinter Werten erlaubt); es meldet je
  Wert `set`, `empty` oder `missing` und lehnt eine Stufe ohne Block ab. `zones`
  vergleicht das Ergebnis mit dem Claude-Config-Ordner wie mit einem Projekt.
- **`/coding-kit:explain-level` (neu):** legt Antwortsprache und Erklär-Niveau fest. Ein
  kurzes Interview (Programmieren, Shell, Git, Frameworks, Projekt-Werkzeuge, wie viel
  Code der Nutzer mitliest) führt zu einem Vorschlag für Stufe und Notiz samt Stufentext
  aus der Kit-Datei; nach Freigabe schreibt der Skill die Werte in die Personal-Config.
  Er ist die einzige Stelle, die diese Werte abfragt, und jederzeit erneut aufrufbar. Ein
  bewusst leerer Wert gilt als beantwortet; nur ein fehlender Schlüssel wird nachgefragt.
- **`scripts/template-sync.sh set-global` (neu):** schreibt die Werte der globalen Regeln
  in eine Kopie der Personal-Config unter `OUT` (Modus 600): je Schlüssel eine Zeile
  `NAME="Wert"` mit dem Kommentar aus der Kit-Datei, so maskiert, dass die Shell den Wert
  wörtlich liest. Die erste Zuweisung (auch hinter `export`) wird ersetzt, spätere
  desselben Schlüssels fallen weg, fehlende kommen ans Ende; alle anderen Zeilen bleiben.
  Eine Stufe ohne Block, andere Schlüssel und Tab, Zeilenumbruch oder `{{` in einem Wert
  lehnt es ab.
- **Skill-Frontmatter (F-048):** Jeder Skill setzt `disable-model-invocation` und
  `user-invocable` ausdrücklich; zwölf Skills mit Argument zeigen beim Tippen ein
  `argument-hint` (z. B. `[F-Nummer]`). Kein Skill startet anders als zuvor. Der
  Validator verlangt beide Flags wörtlich als `true` oder `false`, lehnt einen Skill ab,
  den niemand starten könnte, lässt nur die Felder zu, die Claude Code für Skills kennt —
  ein Tippfehler bliebe sonst ohne Meldung wirkungslos —, und prüft die Grenze von 1536
  Zeichen, über der Claude Code die Beschreibung kürzt. Die Authoring-Doku listet die
  Felder mit dem, was das Kit davon nutzt; `default-enabled` war nie ein Skill-Feld und ist
  gestrichen.
- **`finalize`** (Platzhalter und optionale Blöcke) erkennt seine Wertetabelle nicht mehr
  an `NR == FNR`: Mit einer leeren Tabelle hätte es die ganze Datei als Werte gelesen.
  `render` hat nie eine leere Tabelle, für Projekte ändert sich nichts.
- **Kit:** Der Validator prüft die Kit-Regeln (Kennung in der ersten Zeile, Zonen, flache
  Blöcke, Platzhalter nur aus `GLOBAL_KEYS` des Skripts, Stufenliste im
  Schlüssel-Kommentar gleich den Stufenblöcken) und die `claudeMdExcludes`-Zeile in
  `.claude/settings.json` des Repos, die `template/core/CLAUDE.md` aus Sessions im
  Kit-Repo heraushält. Die Versionsregel zählt `global/` zum Plugin-Inhalt; Skript-Tests
  für `render-global`, `set-global` (samt Gegenprobe, dass die Shell die geschriebenen
  Werte wörtlich liest), `zones` auf einem Stellvertreter-Config-Ordner und den
  Session-Hinweis; der Validator gleicht die Stufen im README mit der Kit-Datei ab. Die
  Authoring-Doku verbietet Skills einen eigenen Erklärstil: Wie ausführlich Claude
  erklärt, regelt das Erklär-Niveau.

### Template

- `HOW-TO-CODE-WITH-CLAUDE.md` — die Zeile zu `/update-conventions` nennt `global`: Es
  gleicht die globalen Kit-Regeln auf dem Rechner ab (Antwortsprache, Erklär-Niveau,
  Haus-Regeln), jeder andere Lauf prüft sie einmal mit.

## 1.5.0 — 2026-10-26

Zonen, Fragmente und Lock-Datei prüft das Skript statt des Modells (F-045).

- **`scripts/template-sync.sh zones` (neu):** vergleicht die markierten Blöcke eines
  Projekts mit dem Render (`render --seeds`) — die `section:NAME`-Zonen der seed-Dateien
  und die `fragment:NAME`-Blöcke im Standards-Slot. Je Block eine Zeile mit Zustand
  (`identical`, `differs`, `override`, `new`, `opted-out`, `unmarked`, `local`, `no-file`,
  `broken`, `skipped`) und Diffstat; bei geschützten Fragmenten zählt er, was das Template
  seit der Basis geändert hat. Das Ergebnis schreibt er wie `merge` nach `OUT/<Ziel>`:
  abweichende Blöcke ersetzt, neue Fragmente hinter ihrem nächsten Vorgänger aus dem
  Render, in einem Slot ohne Fragmente anstelle des Platzhaltertexts — alle oder nur die
  genannten. Die Blöcke für die Diffs liegen unter `OUT/.zones/`.
- **`scripts/template-sync.sh lock-check` (neu):** prüft die `mise.lock` eines Projekts
  gegen `lockfile_platforms` der `mise.toml` und die Plattformen der CI (`runs-on` der
  Workflows mit `jdx/mise-action`, nach den Runner-Labels von GitHub; Ausdrücke und
  self-hosted Runner ergeben `unknown`). Kopfzeilen für Plattformen, CI und eine fehlende
  Einstellung oder Lock-Datei, dann je Lock-Eintrag bzw. konfiguriertem Tool `complete`,
  `gaps`, `ci-gap` (die CI scheitert mit `--locked`), `no-url`, `unlocked` oder `stale`.
  Backends, die laut mise keine Download-URL aufzeichnen (`npm`, `cargo`, `pipx` …),
  gelten nie als Lücke; ein Eintrag ganz ohne Plattform-Tabellen, wie ihn `mise install`
  allein schreibt, dagegen schon. Gegengeprüft mit echtem `mise lock`.
- **`snapshot`** weist ein Ziel ab, das weder gerendert ist noch eine Basis hat, bevor er
  etwas schreibt. Mehrere Ziele in einem Argument (zsh teilt Variablen nicht in Wörter)
  liefen bisher still als `removed` durch (Fund aus F-043c).
- **`detect`** zählt einen Fragment-Marker nur, wenn er allein auf seiner Zeile steht.
- **Skills angebunden:** `update-conventions` gleicht Fragmente (Schritt 6) und
  seed-Zonen (Schritt 7) über `zones` ab — ausdrücklich erst nach dem Kopieren der
  Merge-Ergebnisse — und übernimmt das Ergebnis des Skripts, bei teilweiser Zustimmung
  über einen zweiten Lauf mit den angenommenen Namen; die Lock-Prüfung (Schritt 11,
  Migration, Modus `status`) läuft über `lock-check`. `choose-stack` wertet in
  § Lock-Datei die Zeilen von `lock-check` aus und setzt Fragmente in Modus B über
  `zones` ein (Tausch des Modul-Fragments: das neue als `new`, das alte `local` nach
  Bestätigung entfernt); „ein Fragment anhängen" heißt in allen Skills: Name in
  `FRAGMENTS`, `render --seeds`, `zones` mit dem Namen. Kein Skill vergleicht Zonen,
  Fragmente oder die Lock-Datei mehr selbst.
- **Fund aus dem Testlauf:** `choose-stack` § Lock-Datei fragt, bevor ein Skill
  `mise trust` für ein Projekt ausführt, statt selbst zu vertrauen — mise führt danach
  Teile der Projektkonfiguration aus. `/new-project` vertraut weiter der `mise.toml`, die
  es gerade aus der Vorlage gerendert hat.
- **Kit:** Der Validator verlangt, dass Zonen- und Fragment-Marker im Template allein auf
  ihrer Zeile stehen; Skript-Tests für alle Zustände, das Einsetzen, die Auswahl per Name
  und frische Renders (docs-only mit und ohne Graphiti, ts-node); `lock-check`-Tests mit
  Fixtures im Format von `mise lock`, ohne Netz und ohne mise.

### Template

- MANIFEST § Markers: Ein Marker gilt nur allein auf einer Zeile. Ein Override
  (HTML-Kommentar mit `override:` und Grund) mitten in einer Textzeile schützt eine Zone
  oder ein Fragment nicht mehr — wer so eines nutzt, setzt es auf eine eigene Zeile.
- MANIFEST §§ Seed sections und Standards fragments nennen `template-sync.sh zones` als
  Vergleich; ein neues Fragment kommt hinter seinen nächsten Vorgänger aus dem Render.
- Die Kopfzone der `.claude/convention-overrides.md` (`overrides-head`) beschreibt das
  Override ohne marker-ähnlichen Text. Bisher hielt eine wörtliche Suche die Zone deshalb
  für geschützt und bot sie nie zur Aktualisierung an.

### Known limitation

- pnpm (Modul `ts-node`), Nachtrag zum Hinweis aus Template 0.13.3: Für
  `linux-arm64-musl` gibt es wieder ein Release — die Gegenprobe zu `lock-check` am
  2026-10-26 (pnpm 11.21.0) fand den Eintrag. Für `macos-x64` fehlt es weiterhin;
  Projekte mit ts-node können pnpm auf Intel-Macs nicht über die Lock-Datei installieren.

## 1.4.0 — 2026-10-25

Tools ohne Vorlage werden erkannt und können dem Template vorgeschlagen werden (F-044).

- **`scripts/template-sync.sh detect`:** meldet nach Modulen und Fragmenten jedes Tool aus
  `[tools]` der `mise.toml`, für das das Template keine Konvention hat — Zeile
  `tool <name> unknown`, mit Rules-Zeile `tool:NAME` `declined`. Bekannt ist ein Tool aus
  der Core-`mise.toml`, aus der `mise.part.toml` eines Moduls oder als deklariertes
  `tool:`-Signal; Tools mit Backend-Präfix (`npm:…`, `cargo:…`) zählen nie. Gilt für den
  ganzen Baum, `--changed` und übergebene Signale.
- **`propose-to-template` (neu):** der erste Hintergrund-Skill (`user-invocable: false`,
  kein Slash-Command). Claude startet ihn mit einem Fund — Tool ohne Vorlage,
  projektlokales Fragment, Abweichung an einer managed Datei — und bekommt einen
  generalisierten, personendatenfreien Übernahme-Vorschlag fürs Template: als Issue
  (Standard, mit `gh issue create` als Text) oder als Prompt für eine Session im Kit-Repo
  bzw. einem Fork, beides kopierfertig. Er sendet nichts ab und schreibt nirgends hin.
  Das Material trennt immer, was aus dem Projekt stammt, von dem, was Claude ohne
  Projektbeleg vorschlägt; der Prompt ist ein Entwurfsauftrag — erst recherchieren,
  beide Teile gewichten, den Entwurf mit Begründung zeigen, nach Zustimmung bauen.
  Wörtliche Datei-Inhalte stehen als eigene Codeblöcke, Backticks werden nie
  verschachtelt (Funde aus dem Testlauf von F-044c).
  Die `CONTRIBUTING.md` des Kit-Repos beschreibt solche Vorschläge.
- **Skills angebunden:** Je Tool `unknown` bieten `update-conventions` (Schritt 2, jeder
  Lauf), `step-done` (§ 1a, nur neue Tools) und `prep-step` (§ 2a, geplante Tools) an, es
  über `propose-to-template` dem Template vorzuschlagen oder dauerhaft mit `tool:NAME`
  abzulehnen; `choose-stack` Modus B rät für ein unbekanntes Tool kein Modul. Projektlokale
  Fragmente und Abweichungen an managed Dateien laufen ebenfalls über den neuen Skill —
  der Abschnitt „Übernahme-Vorschlag" in `update-conventions` entfällt. Die
  Registry-Revision bietet eine `tool:NAME`-Zeile zum Austragen an, sobald das Template
  das Tool kennt.
- **Kit:** Die Erkennungs-Tests decken bekannte Tools, Backend-Tools, `[tools.NAME]`-Tabellen,
  mehrere mise-Dateien, Ablehnung, `--changed` und übergebene Signale ab; ein frischer Render
  jedes Moduls meldet kein unbekanntes Tool.

### Template

- MANIFEST § Detection: Tools ohne Konvention mit den Zuständen `unknown` und `declined`;
  § Deviation registry: die Rules-Zeile `tool:NAME` lehnt einen Tool-Vorschlag dauerhaft ab.
- Die Kopfzone der `.claude/convention-overrides.md` (`overrides-head`) erklärt die
  Rules-Zeile `tool:NAME`.
- Die Spalte **Since** der Registry hat ein festes Format: das Datum, an dem die Zeile
  angelegt wurde (`YYYY-MM-DD`); MANIFEST § Deviation registry und die Kopfzone nennen
  es. Bestehende Zeilen bleiben, wie sie sind.
- `HOW-TO-CODE-WITH-CLAUDE.md`: prep-step, step-done und update-conventions nennen Tools
  ohne Vorlage, den Übernahme-Vorschlag (kopierfertiges Issue oder Prompt, nichts wird
  abgeschickt) und die Rules-Zeile `tool:NAME`.

## 1.3.0 — 2026-10-25

Sprachregeln gelten auch dort, wo eine Sprache ohne ihr Modul läuft (F-043).

- **`scripts/template-sync.sh detect`:** Ein Fragment, das das Modul der Antworten
  deklariert, ist `covered`, auch ohne Marker im Slot — der Render bringt es mit. So bietet
  `update-conventions` das Sprachfragment in Projekten mit Modul nicht vorab als fehlend
  an.
- **`update-conventions`** (A2 Schritt 6): Neue Fragmente kommen an ihre Stelle aus dem
  Render (hinter den nächsten Vorgänger, der im Slot steht) statt ans Slot-Ende;
  Bestehendes wird weiterhin nie umsortiert. Ein durch Override geschütztes Fragment, das
  sich im Template geändert hat, zeigt den Diff zur Info.
- **`choose-stack`:** setzt Fragmente ebenso an ihre Stelle aus dem Render und führt
  `FRAGMENTS` beim Modulwechsel in beide Richtungen nach — was das neue Modul deklariert,
  kommt heraus, ein stehen gebliebenes Fragment des Alt-Moduls hinein.
- **`scripts/template-sync.sh base-from-history`:** findet auch Releases ohne
  Template-Änderung (etwa 1.2.1) — dann gilt das Template des Commits, der die Version
  gesetzt hat. Bisher suchte der Befehl nur unter Template-Commits und brach ab (Fund aus
  den Tests von F-043).
- **Begriffe:** `new-project`, `choose-stack` und `update-conventions` sprechen vom
  Modul-Fragment (dem eigenen Fragment eines Moduls) und vom Sprachfragment
  (`<sprache>-lang`).
- **Kit:** Die Render-Tests prüfen die Reihenfolge im Slot (Modul-Fragment, Sprachfragment,
  `FRAGMENTS`), ein deklariertes Fragment in `FRAGMENTS` erscheint nur einmal, und ein
  docs-only-Projekt mit Werkzeugsprache bekommt das Sprachfragment allein; die
  Erkennungs-Tests melden es dort als fehlend und mit den Antworten eines Moduls, das es
  deklariert, als `covered`. Der Validator lässt kein Katalog-Fragment zu, das wie ein
  Modul heißt — Modul- und Katalog-Fragmente teilen sich die Namen.

### Template

- Die Fragmente der Module `python`, `ts-node` und `go` sind aufgeteilt. Die Regeln, die für
  jeden Code der Sprache gelten, stehen in neuen Katalog-Fragmenten (`python-lang`,
  `typescript-lang`, `go-lang`); das eigene Fragment des Moduls (`fragment:python` usw.)
  behält nur die Regeln seiner Toolchain und heißt jetzt Modul-Fragment. Keine Regel ist
  neu oder entfallen.
- Jedes der drei Module deklariert sein Sprachfragment unter `Standards fragments:`.
  `/update-conventions` erneuert das Modul-Fragment und hängt das Sprachfragment an —
  beides zusammen übernehmen, sonst fehlen Regeln oder stehen doppelt da.
- Trägt das Modul-Fragment im Projekt ein Inline-`<!-- override: … -->`, bleibt es
  unverändert; die Regeln, die jetzt im Sprachfragment stehen, dort von Hand entfernen.
- Signale der Sprachfragmente: `python-lang` über `tool:python`, `file:pyproject.toml`,
  `file:requirements*.txt`; `typescript-lang` über `npm:typescript`, `file:tsconfig.json`;
  `go-lang` über `tool:go`, `file:go.mod`. Ein Projekt, das eine Sprache als
  Werkzeugsprache nutzt, bekommt ihr Sprachfragment vorgeschlagen; es kommt in
  `FRAGMENTS`.
- MANIFEST (§§ Answers, Markers, Module contract, Standards fragments, Detection),
  Fragment-Katalog und §13 der `CODING-STANDARDS.md` beschreiben Modul- und Sprachfragment.
- `ts-node`: `biome.json` beschränkt Biome auf Code — `files.includes` schließt Markdown
  und YAML aus. Biome 2.6 formatiert beide, und ohne Lock-Datei bekommt ein neues Projekt
  diese Version: `just check` war dann in jedem neuen ts-node-Projekt rot, und in
  Bestandsprojekten würde der Renovate-PR für Biome rot (Fund aus den Tests von F-043).
  Die Ausschlussmuster gelten auch mit älteren Biome-2-Versionen.

## 1.2.1 — 2026-10-25

Skills kommen weiter, wenn ein Schreibzugriff unter `.claude/` auf Freigabe wartet (Fund
aus den Tests von F-042).

- **`scripts/template-sync.sh`:** neue Optionen `--answers FILE` (`detect`),
  `--registry FILE` (`status`, `changed`, `merge`, `detect`) und `--snapshot DIR`
  (`status`, `changed`, `merge`; `snapshot` schreibt dorthin) — Stellvertreter für die
  Dateien unter `.claude/`, die der Skill vorbereitet hat. Die Optionen liest eine
  gemeinsame Stelle; ein Befehl weist eine Option ab, die er nicht nimmt.
- **`update-conventions`:** Ohne Freigabe für `.claude/` rechnen die folgenden Schritte
  per Option mit dem vorbereiteten Stand; das Skript anzupassen oder das Projekt zu
  spiegeln, ist ausgeschlossen. Im Test hatte ein nicht-interaktiver Lauf dafür eine
  Spiegelkopie mit angepasstem Skript gebaut.
- **Authoring-Doku:** Hilfsskripte, die Projektdateien unter `.claude/` lesen, nehmen
  Stellvertreter-Optionen.

## 1.2.0 — 2026-10-25

Neue Sprachen und Frameworks fallen auf, auch wenn das Template seine Vorlagen erst später
bekommt (F-042).

- **`scripts/template-sync.sh detect`** gleicht die Signale eines Projekts mit Modulen
  und Fragment-Katalog ab: `package.json` (auch minifiziert), `pyproject.toml` (inklusive
  Poetry und `[dependency-groups]`), `requirements*.txt`, `go.mod` (ohne `// indirect`),
  `[tools]` der `mise.toml` und Dateimuster über alles, was git für das Projekt listet,
  ohne Snapshot. Eine Zeile je Treffer mit Zustand `covered`, `declined` oder `missing`
  und den auslösenden Signalen samt Fundort. `--changed` meldet nur, was der Arbeitsbaum
  gegenüber HEAD neu hat; mit Signalen als Argumenten prüft es geplante Dependencies,
  ohne den Baum zu lesen.
- **`update-conventions`** gleicht bei jedem Lauf, vor dem Rendern, die Signale des
  Projekts mit dem aktuellen Template ab: Ein fehlendes Fragment wird zum Anhängen
  angeboten (samt `FRAGMENTS`), ein fehlendes Modul an `choose-stack` verwiesen. Wer
  dauerhaft ablehnt, bekommt eine Rules-Zeile `module:NAME` oder `fragment:NAME` — bei
  einer Werkzeugsprache mit `keep`-Zeilen für die handgebaute Toolchain; „diesmal nicht"
  bietet der nächste Lauf wieder an. `status` berichtet die Erkennung, die Revision bietet
  Ablehnungen ohne Signale zum Austragen an.
- **`prep-step`** (§ 2a) prüft geplante Frameworks, Sprachen und Toolchains als Signale
  per `detect` gegen Katalog und Module — ein fehlendes Modul führt zu `choose-stack` oder
  zur Werkzeugsprache. **`step-done`** (§ 1a) nutzt `detect --changed`: gemeldet wird nur,
  was der Schritt neu einführt, nie blockierend.
- **`choose-stack`** empfiehlt im Bestandsprojekt das Modul aus den Signalen und bietet
  beim Wechsel an, eine Ablehnung des neuen Moduls und ihre `keep`-Zeilen auszutragen.
- **Kit:** Der Validator prüft die Signale: nur Typen aus MANIFEST § Detection, im
  Katalog nur typisierte Signale in Backticks oder ein Eigenschafts-Auslöser, jedes volle
  Modul mit `Signals:`-Zeile, Stubs ohne, und das Skript kennt genau diese Typen. Die
  Skript-Tests decken `detect` ab, auch an frisch gerenderten Projekten jedes Moduls.

### Template

- MANIFEST: neuer Abschnitt `## Detection`. Signale haben einen Typ — `npm:`, `pypi:`,
  `go:` für Dependencies, `tool:` für `[tools]` der `mise.toml`, `file:` für Dateimuster —
  und werden aus den Dateien gelesen, die git für das Projekt listet. Ein Modul oder
  Fragment mit Treffer ist `covered`, `declined` oder `missing`; eine Sprache ohne ihr
  Modul gilt als Werkzeugsprache.
- Fragment-Katalog: Die Auslöser-Spalte nennt typisierte Signale (`npm:react`,
  `file:Dockerfile*` …). `docker` erkennt auch `compose.yaml` und Varianten wie
  `Dockerfile.prod`, `nginx` Konfigurationsdateien und `nginx/`-Ordner statt des
  mehrdeutigen `nginx`. `api-design` erkennt NestJS über `@nestjs/core` und gilt jetzt
  auch für Python (FastAPI, Flask, Django, Litestar) und Go (Gin, Echo, chi, Fiber);
  `go:`-Signale treffen jede Hauptversion des Modulpfads.
- Module: `ts-node`, `python` und `go` nennen ihre Signale auf einer `Signals:`-Zeile im
  `MODULE.md`, `docs-only` hat `(none)`; Stubs bleiben ohne.
- Abweichungs-Registry: Eine Rules-Zeile `module:NAME` oder `fragment:NAME` lehnt einen
  Erkennungs-Vorschlag dauerhaft ab — so steht es im MANIFEST und im Kopf der
  `.claude/convention-overrides.md` (Zone `overrides-head`).
- HOW-TO: `/prep-step` prüft geplante Frameworks, Sprachen und Toolchains gegen Katalog
  und Module, `/step-done` hat einen Erkennungs-Backstop für das, was ein Schritt neu
  einführt, `/choose-stack` empfiehlt aus den Projektsignalen, `/update-conventions`
  erkennt bei jedem Lauf, wofür das Template inzwischen Vorlagen hat.

## 1.1.0 — 2026-10-24

Projektzusätze in managed Dateien überstehen Template-Updates, und Abweichungen fallen
früh auf (F-041).

- **`update-conventions`** gleicht managed Dateien per Drei-Wege-Merge gegen den
  Basis-Snapshot ab: Projektzusätze bleiben, Template-Änderungen kommen an, nur
  Überschneidungen werden Konflikte — mit Lösungsvorschlag, je Datei bestätigt. Je Datei:
  übernehmen, diesmal nicht oder dauerhaft ablehnen; Konflikte auch als `keep`
  registrieren. Ohne Argument bearbeitet der Skill nur das Projekt im aktuellen Ordner,
  alle Projekte nur mit `alle`; `status` berichtet nur, `revise` prüft die Registry
  (veraltete Zeilen austragen, unregistrierte Abweichungen eintragen). Rendern und Merge
  laufen auch bei aktuellem Stempel. Die seed-Zonen kommen aus dem Renderer. Projekte
  ohne Snapshot werden migriert: Antworten aus dem Projekt zurückgewinnen, Basis aus der
  Template-Historie (Stempel-Version, eine ältere oder eine Mischbasis, damit früher
  übersprungene Änderungen wieder angeboten werden) oder einmal zweiwegig, Registry in
  die Tabellen Files und Rules überführen. Schreibzugriffe unter `.claude/` fragt Claude
  Code einzeln ab; ohne Freigabe bereitet der Skill die Dateien vor und nennt den
  Kopierbefehl.
- **`new-project`** instanziiert über den Renderer (`render --seeds`): Antworten-Datei
  schreiben, rendern, dann nur noch `template:adapt`-Stellen, Lizenztext und
  Begleithandlungen von Hand; konkretisierte managed Dateien bekommen eine `adapt`-Zeile.
  Antworten und Basis-Snapshot gehören in den Erst-Commit; `status` prüft danach, dass
  nur die `adapt`-Dateien abweichen.
- **`choose-stack`** rüstet Module über Render und Drei-Wege-Merge nach oder wechselt sie
  (Projektzusätze bleiben, Dateien des Alt-Moduls fallen als `removed` heraus) und zieht
  Antworten und Snapshot nach. Fragment-Einbau überall: Fragmente, die das Modul nicht
  deklariert, kommen in `FRAGMENTS`; ändert eine Begleithandlung managed Dateien, gehören
  `keep`-Zeilen in die Registry — `prep-step` und `step-done` weisen beides im Vorschlag
  aus.
- **`step-done`** bekommt einen zweiten Backstop (Schritt 1b): Geänderte managed Dateien
  ohne Registry-Zeile werden gemeldet, mit der Wahl registrieren, zurücknehmen oder dem
  Template vorschlagen; Handänderungen am Snapshot gelten als Fehler. Nie blockierend.
- **`choose-license`** setzt im Bestandsprojekt `LICENSE_SPDX` in den Antworten und zieht
  die lizenzabhängigen managed Dateien (z. B. `CONTRIBUTING.md`) über Render und Merge nach.
- **`go-public`** setzt `VISIBILITY=public` in den Antworten im Nachzug-Commit.
- **Authoring-Doku:** neuer Baustein „Hilfsskripte" (deterministische Arbeit ins Skript,
  Aufruf über `sh` mit aufgelöstem Pfad, Tests unter `tests/`).
- **`scripts/template-sync.sh`** (POSIX sh, ohne Sprachmodell):
  - `render` schreibt die reine Instanziierung des Templates für ein Projekt: Core-Ziele
    laut MANIFEST, Modul-Teile, Platzhalter, `optional`-Blöcke und Fragment-Slot —
    wiederholbar und byte-gleich. Eingabe ist die neue Antworten-Datei
    `.claude/template-answers`.
  - `merge` führt je Datei einen Drei-Wege-Merge mit `git merge-file` aus: Basis-Snapshot
    (`.claude/template-base/<Ziel>.base`), Projekt und Soll-Fassung. Zeilenenden, eine
    fehlende Endzeile und der Inhalt des Fragment-Slots zählen nicht als Unterschied.
    `status` und `changed` vergleichen das Projekt mit dem Snapshot, `snapshot` setzt
    ihn, `base-from-history` holt das Template einer alten Version aus der Kit-Historie.
    Abweichungen mit Grund stehen in einer Files-Tabelle der `convention-overrides.md`
    (Arten `skip`, `keep`, `adapt`). `status` und `merge` nehmen mit `--base` auch eine
    gerenderte Basis statt des Snapshots (Migration, Vorschau).
- **Kit:** Die Versionsregel zählt `plugins/coding-kit/scripts/` zum Plugin-Inhalt. Der
  Validator prüft Plugin-Skripte (ausführbar, `sh -n`), die Datei-Policies der Module, ob
  der Renderer jeden Modul-Teil des MANIFEST kennt, und den Snapshot-Vertrag
  (MANIFEST-Abschnitte, Registry-Tabellen, `.gitattributes`). `just check` testet das
  Skript unter `dash` und bash; der Pre-Commit-Hook nur, wenn Skript, Template oder Tests
  sich ändern.

### Template

- **Basis-Snapshot und Registry** (`manifest-format: 2`): Projekte tragen unter
  `.claude/template-base/` die reine Template-Fassung jeder managed Datei
  (`<Datei>.base`) und unter `.claude/template-answers` die Werte, aus denen sie
  gerendert wird. Die `convention-overrides.md` hat neu eine Files-Tabelle (Pfad, Art
  `skip`/`keep`/`adapt` oder leer, Grund) und eine Rules-Tabelle; der Kopf erklärt die
  Arten. `<!-- override: … -->` gilt nur noch für seed-Zonen und Fragmente.
  `/update-conventions` legt alles bei der Migration an.
- `.gitattributes`: `.claude/template-base/**` ist `linguist-generated`.
- `.claude/README.md` und HOW-TO beschreiben Snapshot, Antworten und Registry; die HOW-TO
  den Merge in `/update-conventions` und `/choose-stack`, den neuen Backstop in
  `/step-done` und den Nachzug in `/choose-license`.
- Fragmente `nextjs` und `astro`: Abweichungen an managed Dateien als `keep` registrieren
  (Template-Änderungen kommen weiter an, bei Konflikten gewinnt das Projekt); die
  Import-Ausnahme gehört in die Rules-Tabelle.
- MANIFEST: neuer Abschnitt `## Answers` (Format der Antworten-Datei) und exakte
  Einsetzregeln im Modul-Kontrakt. Das `MODULE.md` des Python-Moduls nennt `py.typed`
  mit vollem Pfad.
- `CONTRIBUTING.md`: Der Lizenzabsatz hat zwei Varianten. Mit gewählter Lizenz bleibt er
  wie bisher. Bei Lizenz TBD verweist er nicht mehr auf eine `LICENSE`-Datei, die es
  dann nicht gibt. Welche Variante gilt, folgt aus `LICENSE_SPDX` (optionale Blöcke
  `license` und `license-tbd`).

## 1.0.0 — 2026-10-24

Ein Repo für Plugin und Template (F-039): Das project-template liegt jetzt unter
`plugins/coding-kit/template/` und kommt mit dem Plugin; Plugin und Template teilen ab
hier eine Version.

- **Template-Import:** Historie des project-template bis 0.16.0 mit umgeschriebenen
  Pfaden übernommen; seine Aufgaben-Nummern heißen in den Commit-Messages und hier
  `TPL-NNN`. Repo-eigene Dateien des Templates (Governance-Doku, Tooling, eigene
  `VERSION`) sind entfallen.
- **Skills lesen das Template aus dem Plugin:** `choose-stack` § 0 löst es als
  `${CLAUDE_PLUGIN_ROOT}/template` auf — kein Klon, kein lokaler Checkout, kein
  `CODING_KIT_TEMPLATE_REPO` mehr; wer am Template arbeitet, testet mit
  `claude --plugin-dir`. Die übrigen Skills verweisen weiter auf § 0; `define-requirements`
  liest den Fragment-Katalog jetzt immer, `choose-license` nennt die mitgelieferte
  LICENSE, `go-public` spricht nicht mehr von einem Template-Checkout.
- **`new-project`:** legt ein leeres Repo an (`gh repo create … --clone` ohne
  `--template`), schreibt nur die MANIFEST-Ziele hinein (das Aufräumen entfällt) und
  stempelt die Plugin-Version; der Erst-Commit heißt
  `feat: bootstrap from coding-kit <Version> (<Modul> module)`. Der Optional-Block
  `security-tool`, den das Template längst nicht mehr hat, ist aus der Anleitung
  gestrichen.
- **`update-conventions`:** Update-Fenster aus den `### Template`-Abschnitten dieses
  CHANGELOG — Stempel unter 1.0.0 zusätzlich aus dem eingefrorenen Template-Abschnitt;
  ohne Template-Änderung seit dem Stempel nur neu stempeln. Entfernte und umbenannte
  Dateien kommen aus der neuen MANIFEST-Tabelle statt aus der Git-Historie eines
  Checkouts. Der Übernahme-Vorschlag geht an eine coding-kit-Session bzw. als Issue an
  das Repo aus der `homepage` in `plugin.json`. Der Ausweichpfad für ein Template ohne
  § Seed sections entfällt.
- **MANIFEST:** neue Tabelle `## Removed and renamed targets` (leer — seit 0.1.0 wurde
  kein Ziel entfernt oder umbenannt); Stempel und `TEMPLATE_VERSION` kommen aus der
  Plugin-Version; Übernahme-Vorschläge gehen an das coding-kit-Repo.
- **Validator:** prüft jetzt auch das Template — Platzhalter gegen die Registry im
  MANIFEST (statt einer festen Liste im Skript), Fragment- und Section-Marker, den
  Fragment-Katalog und eine private Blocklist. Dazu der Vertrag zwischen Skills und
  Template: dasselbe `manifest-format`, Core-Tabelle und `core/`-Dateien decken sich in
  beide Richtungen, Seed-Inventar und Marker passen, die Optional-Blöcke im MANIFEST,
  im Template und in den Skills stimmen überein, jeder in einem Skill genannte
  `${CLAUDE_PLUGIN_ROOT}/…`-Pfad existiert.
- **Versionsregel geprüft:** `scripts/version-rule.py` lässt Änderungen an Skills, Hooks
  oder Template nur mit einer Version über dem gepushten Stand und einem
  CHANGELOG-Eintrag dafür zu — vor jedem Commit und in der CI. Verlässt ein Ziel die
  Core-Tabelle, verlangt sie eine Zeile in `## Removed and renamed targets`.

- **Nach dem Release:** project-template ist archiviert (nur lesbar, die README verweist
  hierher); die Template-Einstellung bleibt, damit die „generated from"-Labels bestehender
  Projekte gültig bleiben. Plugins unter 1.0.0 lesen es weiter; ob GitHub aus dem
  archivierten Repo noch neue Repos erzeugt, ist nicht ausprobiert — das hätte ein Repo
  angelegt.

### Template

- `HOW-TO-CODE-WITH-CLAUDE.md` (managed): `/step-done` verbucht die PROGRESS erst nach
  einer Vorschau und einer Freigabe zusammen mit der Commit-Message; `/add-feature` darf
  auch Claude starten, eingetragen wird erst nach OK (Nachzug zu Plugin 0.20.0).
- `.claude/README.md` (managed): Der Abschnitt `template-version` beschreibt den Stempel
  jetzt als coding-kit-Version (Template und Skills teilen sie) statt als eigene
  Template-`VERSION`.

## Eingefroren: coding-kit-Plugin bis 0.20.0

### 0.20.0 — 2026-10-23

Freigabe-Gate für PROGRESS-Einträge (F-038a): Claude darf Skills wie `add-feature` selbst
starten, aber jeder neue oder geänderte Eintrag in `PROGRESS.md`, `PROGRESS-ARCHIVE.md`
oder im FEATURE-INDEX wird zuerst als Vorschau gezeigt und erst nach ausdrücklichem OK
geschrieben.

- **`step-done`:** § 4 bereitet Done-Zeile, Archiv-Eintrag und `(DONE)`-Marker nur noch
  vor; § 5 zeigt sie zusammen mit der Commit-Message in **einer** Frage (verbuchen und
  committen / nur verbuchen / Text ändern), erst danach wird geschrieben und committet.
  „Direkt tun, ohne zu fragen" entfällt. Graphiti (jetzt § 6) läuft erst nach der
  Verbuchung; Commit-E-Mail und Co-Authored-By heißen jetzt § 5a/5b.
- **`build-step`:** Claude startet `add-feature` für unterwegs entdeckte Ideen selbst
  (statt den Nutzer darum zu bitten); im autonomen Lauf werden sie nur gesammelt und im
  Abschluss vorgeschlagen. Die Start-Freigabe des Laufs gilt für Verbuchen **und**
  Commits der geplanten Substeps, nicht für neue Einträge.
- **`add-feature`:** Beschreibung und Einleitung sagen ausdrücklich, dass Claude den
  Skill selbst starten darf — der Skill war immer modellaufrufbar, der Text legte das
  Gegenteil nahe.
- **Authoring-Konvention** (`docs/skill-authoring.md`): neuer Pflicht-Baustein
  „Freigabe-Gate" mit Standardsatz, plus Hinweis, dass Skill-Texte einem modellaufrufbaren
  Skill nicht widersprechen dürfen.

### 0.19.1 — 2026-10-23

Fix (F-031): Projekte aus `/new-project` bekamen eine `mise.lock` ohne Plattform-Einträge,
weil nur `mise install` lief — die CI (`jdx/mise-action`, installiert mit `--locked`)
scheiterte daran auf `linux-x64` seit dem Bootstrap-Commit. Gegenstück zu
project-template 0.13.3 (`lockfile_platforms` in `core/mise.toml`):

- **`choose-stack` § Lock-Datei erzeugen und prüfen** (neu, gemeinsame Mechanik): nach
  `mise install` schlicht `mise lock`, ohne `--platform` — die Plattformliste kommt
  allein aus `lockfile_platforms`. Prüfung: jedes Tool hat einen Eintrag je Plattform
  der Liste; eine Lücke auf der Plattform des CI-Runners blockiert den Commit, übrige
  Lücken werden gemeldet und gegen die „Known limitation"-Einträge des
  Template-CHANGELOG abgeglichen.
- **`new-project` § 4d** und **`choose-stack` § 4** führen `mise lock` nach
  `mise install` aus und prüfen danach.
- **`update-conventions`:** Lock-Abgleich am Projektabschluss (A2.9), auch bei
  aktuellem Stempel (A2.1) — betroffen sind auch Projekte aus Template 0.13.3, die
  ein älterer Kit-Stand angelegt hat. Tooling-Nachrüstung (A3.5) erzeugt und prüft
  die Lock-Datei ebenso.

### 0.19.0 — 2026-09-16

Neuer Utility-Skill **handoff** (F-028): kopierfertiger Handoff-Prompt für einen
frischen Chat, wenn eine Session ans Kontextlimit kommt — ersetzt den jedes Mal neu
getippten Auftrag „nur Kontext übergeben, nichts bauen":

- **Übergibt nur Undokumentiertes:** Maßstab je Zeile ist, ob der neue Chat ohne sie
  etwas falsch macht, doppelt tut oder erneut fragt. Entscheidungen samt verworfener
  Alternativen, Fallstricke, Absprachen und halbfertige Arbeit wandern in den Prompt;
  was schon in Dateien, Git, CLAUDE.md oder Memory steht, nur als Verweis. Richtwert
  typisch bis ~150 Zeilen ohne Untergrenze — die eigentliche Grenze ist der Maßstab.
- **Orientierung zuerst:** die Gliederung beginnt mit Zuletzt (letzte Aktion und was
  darauf wartet), Stand und Als Nächstes; Entscheidungen, Fallstricke und Absprachen
  folgen als Hintergrund. Leere Abschnitte entfallen; die Schlussanweisung lässt den
  neuen Chat den Stand bestätigen und auf die nächste Anweisung warten — der Nutzer
  führt den nächsten Befehl selbst aus.
- **Reihenfolge-Vorgabe der Aufgabenliste:** hat das Projekt eine ausdrückliche
  Reihenfolge (eigene Überschrift oder Zeile, Wortlaut frei), nennt der Handoff die
  Fundstelle als verbindlich und den nächsten Eintrag laut Vorgabe — ohne sie zu
  kopieren, die Datei bleibt maßgeblich. Sonst gilt die Reihenfolge der offenen Einträge.
- **Ausgabe als ein Codeblock mit vier Backticks**, damit innere Code-Schnipsel die
  Kopiervorlage nicht zerbrechen; außerhalb höchstens eine Zeile.
- **Kontextsparsam gebaut:** knapper Skill-Text, leeres Argument ohne Rückfrage, höchstens
  ein Shell-Aufruf (Git-Stand plus Überschriften-Suche nach einer Reihenfolge-Vorgabe),
  keine Datei-Lesevorgänge. Schreibverbot per `disallowed-tools` (Write, Edit,
  NotebookEdit); auch kein Memory-Update — Dokumentationsbedarf steht im Prompt unter
  „Offen" und wird im neuen Chat auf Anweisung erledigt.
- Projektunabhängig: setzt weder Kit-Struktur noch Git voraus. Nur manuell aufrufbar;
  wie `refine-prompt` nicht in der Skill-Übersicht des project-templates.

### 0.18.0 — 2026-08-11

Begleithandlungen beim Fragment-Einbau (F-022) — Gegenstück zu **project-template
0.13.1** (dortiges TPL-016), das im `nextjs`-Fragment eine Handlung fordert, die bisher
kein Skill ausgeführt hat:

- **Neuer Abschnitt `/choose-stack` § Begleithandlungen** als einzige Fundstelle der
  Mechanik: Verlangt ein Fragment beim Einbau eine Handlung am Projekt und nicht nur
  den Text im Slot, wird sie im selben Schritt ausgeführt, im Plan ausgewiesen und
  einzeln bestätigt. **Generisch statt fragmentspezifisch** — was zu tun ist, liest der
  Skill zur Laufzeit aus dem Fragment; das Kit hardcodet kein Framework-Wissen (gleiche
  Arbeitsteilung wie beim Trigger-Mapping: Template = Daten, Kit = Logik).
- **Die Prüfung ist von der Idempotenz-Regel entkoppelt:** liegt `fragment:NAME` schon
  im Slot, wird der Text übersprungen, die Begleithandlung aber trotzdem geprüft. Ohne
  das bliebe jedes Projekt ungedeckt, das ein Fragment bekam, bevor es die Anforderung
  enthielt.
- **Vier Aufrufstellen referenzieren den Abschnitt**, statt ihn zu duplizieren:
  `new-project` (Fragment-Assembly bei der Instanziierung), `choose-stack` Modus B
  (Idempotenz-Hinweis), `prep-step` § 2a und `step-done` § 1a weisen die
  Begleithandlung im Vorschlag mit aus.
- **`update-conventions` Schritt 6 zusätzlich:** die Begleithandlung wird je Fragment
  im Slot auch bei **unverändertem** Fragment-Text geprüft und offene Fälle mit Diff
  angeboten. Das ist der einzige Pfad, der Bestandsprojekte erreicht — die anderen vier
  greifen nur beim Einbau.

Konkreter Anlass, im Fragment beschrieben und hier nur benannt: Nexts
Agent-Rules-Generator schreibt seinen Managed-Block bevorzugt in die Datei, die ihn
schon hostet, sonst in `AGENTS.md`, falls vorhanden, sonst in `CLAUDE.md`. Projekte aus
dem Template haben immer eine `CLAUDE.md` und nie eine `AGENTS.md` — ohne
Begleithandlung landet der Block also in der Governance-Datei und wird dort bei jedem
`next dev` erneuert; ein nachträglich angelegtes `AGENTS.md` holt ihn nicht mehr heraus.

### 0.17.0 — 2026-07-20

Neuer Pflege-Skill **go-public** (F-019): Projekt nachträglich public-ready machen —
geführter Übergang statt riskantem Handgriff:

- Drei Startfälle zur Laufzeit erkannt (`gh repo view`): privates Repo →
  Sichtbarkeit umstellen; nur lokal → Repo-Anlage + initialer Push; schon public →
  nur Preflight/Nachzug/Check.
- **Preflight blockierend, fail-closed** (vier Gates): Secrets-Scan über die volle
  Git-Historie (Scanner zur Laufzeit aus lefthook/mise aufgelöst, gitleaks nur
  Fallback; fehlt jeder Scanner, blockiert das Gate), Privacy-Scan des committeten
  Baums inkl. Commit-Metadaten (Autor-/Committer-E-Mails), LICENSE nicht TBD,
  private/-Hygiene über die Historie. History-Rewrite (`git filter-repo` +
  Force-Push) nur als dokumentierte Anleitung, nie automatisch; begründete
  False-Positive-Einstufungen werden protokolliert.
- **Reihenfolge verbindlich: Nachzug vor Übergang** — public-only-Dateien und
  ausstehende Template-Updates entstehen lokal via `update-conventions` und werden
  committet, bevor das Repo öffentlich wird; nie unvollständig online.
- Übergang je Fall nur nach expliziter Bestätigung; initialer Push nur mit
  ausdrücklicher laufbezogener Push-Freigabe (einzige Ausnahme vom Push-Tabu).
  Repo-Settings wie new-project § 4c; der Languages-Block bleibt unangetastet
  (Sprache ist sichtbarkeitsentkoppelt). Abschluss-Check: CodeQL läuft an,
  Vollständigkeit, Settings, `just check`.
- `update-conventions` — neue **Sichtbarkeits-Prämisse**: ein Aufrufer (go-public)
  kann „behandle als public" übergeben; die public-only-Policy folgt dann der
  Prämisse statt der tatsächlichen Sichtbarkeit (A2.3, gilt auch für die
  A3-Heuristik).

### 0.16.0 — 2026-07-20

Entfernte/umbenannte Template-Dateien im Sync behandeln (F-021b — schließt mit
F-021a die Vollabdeckung aller Template-Dokumente ab):

- `update-conventions` — neuer A2-Schritt 8: die Core-Tabelle des Stempel-Stands
  wird über die Git-Historie des Template-Checkouts aufgelöst (Commit mit
  passendem `VERSION`-Inhalt, dann `git show <commit>:MANIFEST.md`) und mit der
  aktuellen verglichen; verschwundene Ziele → Rückbau anbieten, umbenannte →
  Umzug anbieten — je Datei bestätigt, Overrides gelten. Fallback ohne
  auflösbaren Stempel-Commit: nur im CHANGELOG des Update-Fensters dokumentierte
  Entfernungen/Umbenennungen, nichts erraten. seed-Dateien werden nie gelöscht
  oder verschoben, nur gemeldet.

### 0.15.0 — 2026-07-20

seed-Abgleich abschnittsweise (F-021a; Gegenstück zu project-template 0.11.0,
`section:NAME`-Zonen-Vertrag in MANIFEST § Seed sections):

- `update-conventions` — neuer A2-Schritt 7: die markierten Zonen der sechs
  seed-Skelette werden instanziiert (rückaufgelöste Projektwerte) und einzeln
  gegen die Ist-Zone gedifft — je Zone übernehmen / lassen / Override, nie die
  ganze Datei; gelöschtes Markerpaar = dauerhafter Opt-out (nur melden);
  `claude-graphiti` fehlt legitim bei Projekten ohne Graphiti-Block.
  Feature-Detection in § 0: ohne § Seed sections im Template entfällt der Schritt
  still. Neuer A3-Schritt 7: Marker-Migration für Alt-Projekte (Wrapper aus dem
  Inventar um wiedererkennbare Zonen, je Datei bestätigt). Grundsatz präzisiert:
  seed nie als Ganzes, markierte Zonen abschnittsweise.
- `new-project` — Klarstellung in § 4b: `section:NAME`-Markerpaare bleiben bei
  der Instanziierung unverändert erhalten.

### 0.14.0 — 2026-07-19

Sprach-Matrix: Projektsprachen sind granular wählbar und von der Sichtbarkeit
entkoppelt (Gegenstück zu project-template 0.10.0, Languages-Block + fünf
`LANG_*`-Platzhalter):

- `new-project` — die Sprachfrage ist eine Preset-Frage (Arbeitssprache + Englisch
  nach außen [Default] / alles Englisch / alles Arbeitssprache / individuell je
  Dimension mit freier Sprachwahl); der Vorschlag leitet sich aus der Short-Info ab,
  nicht mehr aus der Sichtbarkeit. §4b füllt die fünf `LANG_*`-Platzhalter. Immer
  englisch bleiben Identifier, Conventional-Tokens, Status-Tokens, Governance-Doku.
- `step-done` — liest den Languages-Block (§0), prüft die Kommentar-/
  Docstring-Sprache im Review (§1) und schlägt Commit-Prosa in der Commit-Sprache
  des Projekts vor (§6; ohne Block englisch, Format-Tokens immer englisch).
- `build-step` — schreibt Kommentare/Docstrings in der Kommentar-Sprache des
  Projekts (§2).
- `update-conventions` — löst die fünf Sprachen bei der Platzhalter-Rückauflösung
  auf (A2.2) und bietet die **Languages-Block-Migration** als bestätigten Schritt an
  (neuer A3-Schritt 6 + Hinweis in A2.7; CLAUDE.md ist `seed` und wird nie
  automatisch angefasst). Migrations-Semantik prospektiv: Bestandsinhalte werden
  nicht übersetzt, neue Einträge folgen den gewählten Sprachen,
  Struktur-Überschriften optional.
- `templates/global-CLAUDE.md` — Haus-Default bleibt Englisch; ein
  Projekt-Languages-Block gewinnt je Dimension.

### 0.13.0 — 2026-07-19

Konventions-Vererbung fließt nur noch **abwärts** (Template → Projekt) — die
AUFWÄRTS-Richtung („promote") ist gestrichen:

- `update-conventions` — promote-Argument, Richtungsfrage und der komplette
  AUFWÄRTS-Abschnitt entfallen; das Entscheidungsset je Datei/Fragment ist
  dreiteilig (übernehmen / so lassen / Override registrieren). Wer die
  Projekt-Fassung für besser hält, ändert zuerst die Vorlage und synct dann
  herunter. Veralteter Querverweis „wie A2.6" auf „wie A2.7" korrigiert.
- **Neu: Übernahme-Vorschlag** (Ersatz für promote) — projektlokale Fragmente
  bleiben erlaubt, werden aber nie ins Template geschrieben. Stattdessen gibt es
  fertiges Material zum manuellen Anstoßen: kopierfertiger Prompt für eine
  Template-Session (generalisieren, Katalog-Datei + README-Zeile, Sync-Invariante)
  oder ein GitHub-Request ins Template-Repo (`gh issue create`, OWNER zur
  Laufzeit). Ausgegeben an drei Stellen: `update-conventions` (Bestandsfälle beim
  Sync), `prep-step` 2a Fall B (direkt nach der Anlage) und `step-done` 1a (neu
  angelegte Fragment-Blöcke im Diff, auch ad-hoc entstandene).

### 0.12.0 — 2026-07-19

Eigenschafts-Trigger des Fragment-Katalogs werden ausgewertet — Fragmente wie
`audit-logging`, deren Trigger eine Projekteigenschaft statt einer Dependency ist,
finden jetzt ihren Weg ins Projekt:

- `define-requirements` — neuer Interview-Punkt 5: die `*characteristic:*`-Zeilen
  des Katalogs werden zur Laufzeit gelesen und als Ja/Nein-Fragen gestellt
  (Default nein; ohne erreichbares Template stilles Überspringen). Treffer landen
  als Constraint + Decision-Log-Eintrag in der REQUIREMENTS.md und in der Rückgabe
  an den Aufrufer.
- `new-project` — komponiert die im Interview bejahten Eigenschafts-Fragmente bei
  der Instanziierung in den CODING-STANDARDS-Slot mit.
- `choose-stack` (Modus B) — Eigenschafts-Fragmente sind nachrüstbar: sie sind in
  keinem `MODULE.md` deklariert; je Trigger wird gefragt, ob die Eigenschaft
  zutrifft (Projektentscheidung, Default nein), angehängt wird nur nach
  Bestätigung (gleiche idempotente Mechanik).
- Der prep-step-Teil (Trigger-Match in der Feature-Analyse) kam bereits mit 0.10.0.

### 0.11.0 — 2026-07-19

`step-done` bekommt den Standards-Abdeckungs-Backstop — Frameworks, die erst
während der Umsetzung dazukamen, rutschen nicht mehr ohne ihr Fragment durch:

- Neuer Schritt „1a. Standards-Abdeckung (Backstop)", **diff-basiert**: läuft nur,
  wenn der Diff des Schritts neue Dependencies in Paket-Manifesten oder neue
  Signal-Dateien (Dockerfile, nginx.conf, …) einführt und das Projekt einen
  `module:coding-standards`-Slot hat; sonst stilles Überspringen. Ein
  Projekt-Vollaudit je Substep wäre unverhältnismäßig und bleibt `/audit-code`.
- Match gegen das zur Laufzeit gelesene Katalog-Mapping (wie prep-step 2a);
  `*characteristic:*`-Zeilen matchen diff-basiert naturgemäß nicht.
- Lücke → melden + Anhängen vorschlagen (Mechanik wie `/choose-stack`,
  idempotent). Der Abschluss wird nicht blockiert; eine abgelehnte Ergänzung wird
  im Archiv-Eintrag vermerkt.

### 0.10.0 — 2026-07-19

`prep-step` prüft die Standards-Abdeckung — „Standards wachsen mit":

- Neuer Schritt „2a. Standards-Abdeckung prüfen" mit Kosten-Gate: nur wenn die
  Aufgabe neue Frameworks/Dependencies einführt und das Projekt einen
  `module:coding-standards`-Slot hat; sonst stilles Überspringen (kein
  Template-Clone je Lauf).
- Gematcht werden **beide** Signaltypen des Fragment-Katalogs
  (`modules/standards/README.md`, zur Laufzeit gelesen): Dependency-Signale gegen
  die neuen Dependencies und `*characteristic:*`-Eigenschafts-Trigger gegen die
  Aufgabenbeschreibung (prep-step-Touchpoint von F-017).
- Vorschlags-Pfade: vorhandenes Katalog-Fragment → Anhängen als Plan-Bestandteil
  (Mechanik wie `/choose-stack`, idempotent); kein Katalog-Fragment → Autoring
  eines projektlokalen Fragments + Promote via `/update-conventions` anbieten.
  Nie still einbauen — Entscheidung fällt mit der Plan-Freigabe. Die Plan-Vorlage
  hat dafür eine neue Zeile „Standards-Abdeckung".

### 0.9.0 — 2026-07-19

`update-conventions` gleicht CODING-STANDARDS fragment-granular ab (Gegenstück zum
choose-stack-Einbau aus 0.8.0):

- **Zwei Diff-Ebenen abwärts:** Der Datei-Diff der `CODING-STANDARDS.md` hält den
  §13-Slot konstant (Ist-Slot wird in die Soll-Fassung injiziert) und zeigt nur
  Core-Änderungen; die `fragment:NAME`-Blöcke im Slot werden einzeln gegen ihr
  Template-Pendant gedifft — Entscheidung je Fragment (übernehmen / lassen /
  Override / promoten). Projektlokale Fragmente ohne Template-Pendant werden nie
  angefasst, nur aufgelistet; Inline-Override-Marker schützen einzelne Fragmente.
- **Neu deklarierte Fragmente:** Fehlt im Projekt ein inzwischen vom `MODULE.md`
  deklariertes Katalog-Fragment, bietet der Abwärts-Lauf das Anhängen an (Mechanik
  wie `/choose-stack`, idempotent; Bestehendes in-place, Neues ans Slot-Ende, nie
  umsortieren).
- **Promote:** Ein bewährtes projektlokales Fragment kann generalisiert in den
  Katalog wandern (`modules/standards/<name>.md` + Katalog-Zeile im README).

### 0.8.0 — 2026-07-19

`choose-stack` baut Standards-Fragmente komponierbar ein (Vertrag: project-template
MANIFEST § Standards fragments):

- Statt EINEN `CODING-STANDARDS.part.md` in den §13-Slot einzufügen, hängt Modus B
  jetzt die Fragmentliste des Moduls an: eigenes Sprachfragment plus die im
  `MODULE.md` deklarierten Katalog-Fragmente (`Standards fragments:`-Zeile, tolerant
  gelesen — fett/plain, `(none)`/leer/fehlend = keine). Idempotent je
  `fragment:NAME`-Marker: Vorhandenes wird nie doppelt eingebaut und nie erneuert
  (Erneuern bleibt `/update-conventions`); der Platzhaltertext im Slot fällt beim
  Erst-Einbau weg.
- Modulwechsel: das Sprachfragment wird getauscht, Katalog-Fragmente bleiben stehen
  und werden nur zur Prüfung aufgelistet — Entfernen ist Projektentscheidung.
- `new-project` referenziert den Modul-Einbau entsprechend (Standards-Fragmente
  anhängen statt „Slot füllen").

### 0.7.0 — 2026-07-14

`build-step` entkoppelt den step-done-Handoff vom Bauen:

- **Interaktiv (Normalfall):** build-step baut und verifiziert den Substep, startet
  step-done aber **nicht mehr automatisch** — es empfiehlt `/coding-kit:step-done`,
  damit du prüfen und ggf. anpassen kannst, bevor der Schritt fertig ist. Der nächste
  Substep folgt erst nach deinem Abschluss bzw. ausdrücklichem „weiter".
- **Autonomer `/goal`-Lauf:** unverändert — step-done läuft je Substep automatisch
  durch (die `/goal`-Abschlussbedingung verlangt genau das). Modus-Signal: ein aktiver
  `/goal`-Lauf mit erteilter Commit-Freigabe = autonom, jede andere Nutzung = interaktiv.

### 0.6.0 — 2026-07-13

Status-Marker-Konvention + schärfere Grenze zwischen add-feature und prep-step:

- PROGRESS-Einträge tragen jetzt eine sprachinvariante `**Status:**`-Zeile:
  `BACKLOG` (nur aufgenommen → prep-step) → `PLANNED` (geplant → build-step);
  fertig bleibt Done-Tabelle + `(DONE)` im FEATURE-INDEX. prep-step markiert
  zusätzlich die Index-Zeile mit `(PLANNED)`. Alt-Einträge ohne Status-Zeile
  werden tolerant gelesen (Substeps vorhanden ≈ geplant) und beim nächsten
  Kontakt nachgezogen.
- `add-feature` — „Mögliche Umsetzung" heißt jetzt „Lösungsskizze" und ist
  explizit eine grobe, unverbindliche Richtung: keine Dateilisten, keine
  Zerlegung in Schritte, keine Abnahmekriterien (das bleibt prep-step);
  optionale Ablauf-/Ansatz-Zusatzabschnitte gestrichen. Neue Einträge starten
  mit `Status: BACKLOG`.
- `prep-step` — hinterfragt die Lösungsskizze, statt sie blind zu übernehmen:
  jede Annahme gegen den aktuellen Codestand verifizieren, eigene/bessere
  Ansätze mit Begründung vorschlagen; Plan-Vorlage um „Bewertung der
  Lösungsskizze" ergänzt. Setzt nach Freigabe `Status: PLANNED` (auch bei
  kleinen Aufgaben) und zieht die Skizze auf den beschlossenen Stand nach.
- `build-step` — prüft beim Plan-Laden den Status-Marker: `BACKLOG` → erst
  prep-step empfehlen statt ungeplant zu bauen.
- `step-done` — `(DONE)` ersetzt ein `(PLANNED)`-Suffix im FEATURE-INDEX; die
  Status-Zeile wandert nicht mit ins Archiv.
- `docs/skill-authoring.md` — Status-Marker-Konvention als Pflicht-Baustein.

### 0.5.0 — 2026-07-13

Neue Skills:

- `build-step` (Workflow) — die bisher fehlende Implementierungsphase als Skill:
  prep-step-Plan laden, Substeps mit Verifikation je Schritt abarbeiten
  (Write-then-Verify, just-Checks, Abnahmekriterien gegen Tool-Ausgaben abhaken),
  je Substep an step-done übergeben; Scope-Schutz (Entdeckungen → add-feature statt
  still mitbauen), nie pushen. Mit Argument `autonom` baut er nicht, sondern
  bereitet einen `/goal`-Lauf vor: Regeln laden, einmalige laufbezogene
  Commit-Freigabe einholen, fertige Goal-Zeile ausgeben (Varianten mit/ohne
  Commit-Freigabe, Turn-Limit als Stopp-Klausel).

- `teach-step` (Workflow) — Feature geführt selbst umsetzen: der Skill agiert als
  Coding-Lehrer, der Nutzer schreibt allen Code selbst. Sokratischer Lehr-Loop je
  Häppchen (orientieren → Arbeitsauftrag → kontrollieren via git diff/Re-Lesen →
  Tests über just → Verständnisfrage), gestufte Hilfe (Leitfrage → Tipp → Hinweis →
  Pseudocode → Musterlösung nur auf Anfrage), Lern-Interview mit Defaults, optionales
  Graphiti-Lernprofil (persönliche group_id). Schreibverbot hart via
  `disallowed-tools: Write, Edit, NotebookEdit`; Bash nur lesend/prüfend erlaubt.
  Abschluss (PROGRESS, Scans, Commit) bleibt bei `step-done`.
- `refine-prompt` (Utility) — übergebenen Prompt analysieren (Ziel, Zielgruppe,
  Format, Kontext), Schwachstellen benennen, nach Prompt-Engineering-Best-Practices
  neu formulieren und den verbesserten Prompt anschließend ausführen. Nur manuell
  aufrufbar (`disable-model-invocation`).

Geänderte Skills & Vorlagen:

- `step-done` — Ausnahme-Regel zur Commit-Frage: Bei ausdrücklicher, laufbezogener
  Commit-Freigabe des Nutzers (autonomer build-step-Lauf) wird nach grünen Checks
  und Scans ohne erneute Nachfrage committet — nie gepusht, keine History-Rewrites.
  Ohne Freigabe im autonomen Lauf: Commit-Vorschlag festhalten und weiterarbeiten
  statt blockieren.
- `templates/global-CLAUDE.md` — Halbsatz zur Commit-Regel: eine ausdrückliche,
  laufbezogene Freigabe zählt als Fragen; Push bleibt auch dann tabu.

### 0.4.0 — 2026-07-07

Pflege-Skills:

- `update-conventions` — bidirektionaler Konventions-Sync. Abwärts: Projekte via
  Marker-Topic + lokale Checkouts finden, deterministischer Abgleich über
  template-version-Stempel + MANIFEST (Soll-Fassung instanziieren, Diff + Bestätigung
  je Datei, Override-Schutz vor dem Diffen, seed nie anfassen), Altprojekt-Migrationen
  als einzeln bestätigte Schritte (heuristischer Abgleich, instructions.md→CLAUDE.md,
  Core-Skill-Kopien entfernen bei installiertem Plugin, Renovate-Onboarding,
  Tooling-Nachrüstung, Stempel setzen). Aufwärts („promote"): projektlokale Änderung
  generalisieren und mit VERSION-Bump + CHANGELOG (+ MANIFEST) in den Kern heben —
  oder als Override registrieren.
- `check-upstreams` — Watchliste externer Vorbild-Repos (`upstreams.json` im Kit-Repo):
  Neuerungen seit dem persistierten Ref zusammenfassen (gh compare/releases),
  Übernahme-Vorschläge, Ref-Update nach Bestätigung. Startliste: die Muster-Quelle
  ai-coding-starter-kit (Ref auf Analysestand) und betterleaks als
  gitleaks-Nachfolge-Kandidat (Erstprüfung offen).

### 0.3.0 — 2026-07-07

- `new-project` — der Orchestrator: Short-Info-Erhebung (M1), Abfragen mit Defaults
  (Name/Lizenz/Sichtbarkeit/Modul/Doku-Sprache/group_id/Anforderungen, Sub-Skills
  aufrufbar, Aufschieben erlaubt), Plan mit Bestätigung, dann: `gh repo create
  --template` (kein git init), Instanziierung streng nach MANIFEST (Platzhalter,
  adapt-/optional-Marker, public-only, Modul-Kontrakt, Aufräumen der Template-Dateien),
  `template-version`-Stempel, Repo-Settings inkl. Marker-Topic `coding-kit`,
  Verifikation `mise install && just setup && just check`, Personendaten-grep,
  Erst-Commit nur nach OK, Graphiti-Seeding. Trockenlauf via Argument `dry-run`;
  jeder außenwirksame Schritt einzeln bestätigt. Prüft `manifest-format` und bricht
  bei unbekannter Formatversion ab.

### 0.2.0 — 2026-07-07

Begleit-Skills (einzeln nutzbar und von `/new-project` aufrufbar):

- `name-it` — Namenskandidaten nach Kriterien, Verfügbarkeits-Checks (GitHub/npm/PyPI,
  Domain optional) zur Laufzeit.
- `choose-license` — M1-Kurzinterview → Empfehlung (Default Apache-2.0; MIT/MPL-2.0
  als Alternativen; GPL/AGPL nur bewusst; „TBD" gültig).
- `choose-stack` — Modus Neuanlage (Modul-Empfehlung, Websuche-verifiziert) und Modus
  Bestandsprojekt (EIN Modul nachrüsten/wechseln, Diff + Bestätigung je Datei,
  Override-Schutz); Grenze zu `/update-conventions` dokumentiert.
- `define-requirements` — M1-Interview → REQUIREMENTS.md (M5-Struktur) → initiale
  PROGRESS.md (eine F-Nummer je Anforderung); verwaltet den Auflöse-Trigger.
- `refine-requirements` — M2-Diagnose mit drei Pfaden (Änderung von außen /
  Implementierungs-Lücke / Grundsatz-Challenge), darf Features splitten, schreibt
  datierte Decision-Log-Einträge.

### 0.1.0 — 2026-07-07

Erstes Grundgerüst:

- Vier Core-Skills: `add-feature`, `prep-step`, `step-done` (mit Privacy-Scan der
  lebenden Doku), `audit-code` — stack-agnostisch, personendatenfrei, F-NNN-tolerant.
- Projekterkennender Stop-Hook (PROGRESS.md mit FEATURE-INDEX oder
  `.claude/template-version`; blockt höchstens einmal pro Stopp).
- Marketplace `xnyzer` mit Plugin-Quelle im selben Repo.
- Renovate-Shareable-Preset (`default.json`): `config:recommended` + Action-Digest-
  Pinning + Label `dependencies`.
- Idempotenter Installer (`install.sh`) inkl. Personal-Config `~/.claude/coding-kit.env`.

## Eingefroren: project-template bis 0.16.0

All notable changes to the **template content** (`core/` + `modules/`) are documented here.
Every entry corresponds to a `VERSION` bump. `/update-conventions` reads this file to
explain pending updates to projects.

### [0.16.0] — 2026-10-23

#### Added
- `modules/standards/nextjs.md`: an adoption-time requirement up front, mirroring `astro`.
  On the `ts-node` module a Next project deviates from managed files and registers each in
  `.claude/convention-overrides.md` in the same step: `tsconfig.json` shaped for Next
  (bundler resolution, DOM libs, `include`, `next` plugin) — Next rewrites it in place on
  every `next dev` / `next build` / `next typegen` unless it uses `extends` or `references`,
  but leaves the non-fitting `lib` and `nodenext` resolution untouched; `justfile` recipes
  via `next dev` / `next build` and `next typegen` before `tsc --noEmit` in the gate;
  `tsconfig.build.json` removed; `.next/` and `next-env.d.ts` in `.gitignore`. `biome.json`
  needs no change (Biome's `next` domain activates from the dependency).

#### Migration note
- A project that adopted `nextjs` earlier: `/update-conventions` re-checks the requirement.
  Register the deviations the project already made; make the missing ones (most likely
  `next typegen` in the gate and `next-env.d.ts` in `.gitignore`).

### [0.15.0] — 2026-10-23

#### Added
- `modules/standards/astro.md`: new catalog fragment `astro` for static-first sites —
  islands only where needed (`client:only` names its framework, personal data never
  prerendered), Astro's built-in CSP via `security.csp` (not active under `astro dev`,
  `<ClientRouter />` and Shiki not covered, header-only directives from the proxy), build &
  quality gate (client-side imports as the shipped set, sharp/libvips licensing, self-hosted
  fonts, `astro check`, Biome's documented `.astro` override), and the extensionless-import
  exception to the `ts-node` fragment. Catalog row in `modules/standards/README.md`
  (trigger: `astro`).
- The fragment states an adoption-time requirement: on the `ts-node` module an Astro project
  changes the managed `tsconfig.json`, `biome.json` and `justfile`, registers each deviation
  in `.claude/convention-overrides.md` in the same step, and ignores `.astro/`.
- No module pulls the fragment by default. Like `nextjs` it is retrofitted per project via
  `/choose-stack` or `/prep-step`, because its import rule contradicts the `ts-node`
  fragment's `.js`-extension rule.

### [0.14.1] — 2026-10-23

#### Changed
- `core/HOW-TO-CODE-WITH-CLAUDE.md`: a short paragraph below *Overview: skills* states
  where the workflow skills come from (the coding-kit plugin, see *Contributor setup*),
  both call forms — the namespaced `/coding-kit:<skill>` and the short form, which works
  only while no other command or skill has the same name — and that the workflow also
  works by hand without the plugin (PROGRESS.md + `just` recipes).

### [0.14.0] — 2026-10-23

#### Added
- `core/CODING-STANDARDS.md` §1 (Mindset): two readability rules — *simplest viable
  solution wins* (no abstraction on speculation) and *write for the next maintainer*, with
  a checkable yardstick (a teammate new to the code understands it without explanation).
- `core/CODING-STANDARDS.md` §6 (Control flow): *readable over clever* — no dense
  one-liners, long chains or nested loops that must be decoded before changing them; name
  the intermediate steps or extract a helper.
- `core/CODING-STANDARDS.md` §8: secure-coding rules beyond secrets — validate input at
  every trust boundary (allowlist), no injection paths (parameterised queries, argument-list
  process spawning, no dynamic code execution, context-appropriate output encoding),
  authorize every access on the concrete resource (not only at login), least privilege,
  and *secure by default* linking §7 (fail closed, no leaked internals) and §10 (negative
  tests as proof).
- Language fragments `python`, `go`, `ts-node`: one *Safe calls* line each with the
  language's safe variant of the core §8 injection rule (`subprocess` argument lists and
  `yaml.safe_load`, no `pickle` on untrusted data; `exec.Command` with separate args and
  `database/sql` placeholders; `execFile`/`spawn` over `exec`, no `eval`).

#### Changed
- `core/CODING-STANDARDS.md` §8 is renamed from "Security & secrets" to "Secure coding &
  secrets". Section numbers §1–§13 are unchanged, so every "core §N" reference stays valid.
- `core/CODING-STANDARDS.md` §6: the nesting-depth rule now covers loops as well as
  conditionals (target max 2–3 levels).
- `modules/standards/api-design.md`: de-duplicated against core §8 — input validation and
  route authorization reference core §8; the "forbidden by default" list drops dynamic code
  execution, shell strings and interpolated SQL (now core §8) and keeps the web-specific
  items (raw HTML, browser web storage, unstructured logging). "No sensitive data in URLs"
  stays here because it is HTTP-specific.
- `modules/standards/api-design.md`, `modules/standards/nextjs.md`: "whitelist" →
  "allowlist", aligned with core §8.

#### Migration note
- The core changes sit outside the `module:coding-standards` slot of the managed
  `CODING-STANDARDS.md`; the fragment changes sit inside it. `/update-conventions` takes
  over both. Projects that edited §1, §6 or §8 locally merge the new rules by hand.

### [0.13.3] — 2026-10-23

#### Fixed
- `core/mise.toml`: `[settings]` now pins `lockfile_platforms` to the seven common mise
  platforms (`linux-x64`, `linux-x64-musl`, `linux-arm64`, `linux-arm64-musl`,
  `macos-x64`, `macos-arm64`, `windows-x64`), and the header names `mise lock` as the
  generator. Before, the header named `mise install`, which writes versions without
  download URLs for tools already installed on the machine; and a lockfile holding only
  some platforms kept exactly that set through every later `mise install` or plain
  `mise lock`. CI then failed with "No lockfile URL found … on platform linux-x64
  (--locked mode)" (reported from a downstream project). With the setting, plain
  `mise lock` always covers the full set — on first generation, when repairing an
  incomplete lockfile, and on Renovate updates (Renovate runs `mise lock` without a
  platform flag). The setting is the single source of the set; no `--platform` flag is
  used anywhere.
- `MANIFEST.md` § Version stamp: `mise.lock` is generated with `mise lock`, platform set
  from `lockfile_platforms`. Counterpart: coding-kit F-031 (`/new-project`,
  `/choose-stack` and `/update-conventions` run the lock command).

#### Migration note
- Existing projects regenerate `mise.lock` once with `mise lock` after taking over the
  new `core/mise.toml`, then commit it. `/update-conventions` performs this step; until
  it does, run the command by hand.

#### Not changed (recorded decision)
- The template CI (`core/.github/workflows/ci.yml`, `modules/go/ci.part.yml`) gets no
  explicit `--locked`: `jdx/mise-action` adds it on its own whenever the repository holds
  a `mise.lock`, so the lock is already enforced. An explicit `install_args` would only
  add diff to every downstream workflow.

#### Known limitation
- pnpm stopped publishing a `macos-x64` binary during the 11.x line, and the most recent
  releases also lack `linux-arm64-musl`. Projects on the `ts-node` module therefore
  cannot lock (or install) pnpm on those platforms. This is an upstream gap that the
  lockfile cannot close.

### [0.13.2] — 2026-08-11

#### Changed
- `core/HOW-TO-CODE-WITH-CLAUDE.md`: three skill rows now mention that a standards fragment
  can require a change in the project itself, not just the text in the `§13` slot —
  `/choose-stack` (the change is made in the same step and confirmed with it),
  `/update-conventions` (re-checked even when the fragment text is unchanged, the only route
  that reaches a project which adopted a fragment before it carried the requirement) and
  `/prep-step` (the change becomes part of the plan). Counterpart: coding-kit plugin 0.18.0
  / its F-022, which formulates the mechanism once in `/choose-stack` and references it from
  the other skills. `/step-done` is deliberately left as it stands — its backstop only
  reports gaps and its row is terse by design.

#### Not changed (recorded decision)
- The catalog does **not** get a column or marker announcing that a fragment carries such a
  requirement, and `MANIFEST.md` gets no field for it. The requirement lives in the fragment
  prose, which is also what the kit reads; any marker would be a second assertion about that
  prose which no check can enforce — "contains a requirement" is not mechanically decidable,
  so the validator cannot catch drift. A fragment that gains a requirement without gaining
  its marker would then be skipped silently, trading a cheap read of seven fragments for a
  fail-open gap. Revisit when several fragments carry requirements or one is missed in
  practice; the form to prefer then is a declaration line *inside the fragment*, next to the
  prose it summarises, rather than a catalog column — co-location is what keeps the two from
  drifting apart.

### [0.13.1] — 2026-08-11

#### Fixed
- `modules/standards/nextjs.md`: the `agentRules` rule described the wrong branch of Next's
  agent-file routing. It claimed the managed block always lands in `AGENTS.md` with only an
  import added to `CLAUDE.md` — that is the greenfield path, taken only when **neither** file
  exists. A project from this template always has a `CLAUDE.md` and never an `AGENTS.md`, so it
  hits the branch that writes the block **into `CLAUDE.md`**, rewriting the governance file on
  every `next dev` — the exact outcome the rule meant to prevent. The rule now states the
  routing by file state and requires `AGENTS.md` to be created when Next is adopted, before the
  first `next dev`, which is what makes the block land in `AGENTS.md`.
- Same rule: added the remediation order. Once the block sits in `CLAUDE.md`, adding an
  `AGENTS.md` afterwards does not move it — Next keeps updating whichever file hosts it, so the
  block has to be removed from `CLAUDE.md` in the same step. A project currently holding
  `agentRules: false` can drop that override once it creates `AGENTS.md`.

### [0.13.0] — 2026-08-11

#### Changed
- `core/.claude/settings.json`: the env enumeration introduced in 0.12.0 is replaced by a
  deny set that carves the `.env.example` exception out by hand, using positive character
  classes that exclude one letter each (`**/.env.[0-9a-df-z_-]*`, `**/.env.e[0-9a-wy-z_-]*`,
  `**/.env.ex[0-9b-z_-]*`, `**/.env.example?*`, plus `**/.env` and `**/.env[0-9a-z_-]*` for
  the undotted forms such as `.envrc`). Six patterns per tool; `.env.example` is the only
  spelling no deny rule matches, and its allow entries are back in force. The placeholder
  keeps its conventional name.
- `core/.gitignore`: `.env` + `.env.*` collapse to `.env*`, keeping `!.env.example`.
- `core/.claude/README.md`: the TPL-001 caveat about `.env.example` possibly being blocked is
  replaced by the rationale for the deny set, including the two matcher properties it depends
  on (no negation; case-insensitive matching) and the known residual.
- `modules/standards/nextjs.md`: the `agentRules` rule is reversed — the generator stays **on**.
  It writes a managed block into `AGENTS.md` and an import into `CLAUDE.md`, upserting both, so
  content outside the markers survives; the block is committed with the work rather than
  deleted. `AGENTS.md` is framework-owned, `CLAUDE.md` keeps its governance role. Turning the
  generator off is now the documented exception, not the rule.

#### Fixed
- 0.12.0 traded the template's documented fail-safe posture for a fail-open one: with the
  enumerated deny, unlisted variants such as `.env.bak` (a literal copy of a real `.env`),
  `.env.prod`, `.env.ci` or `.env.keys` were readable **without a prompt**, since read-only
  tools need no approval inside the working directory. The new deny set restores the
  fail-closed behaviour TPL-001 intended *and* keeps `.env.example` writable — 0.12.0 could
  only have one of the two.

### [0.12.0] — 2026-08-11

#### Added
- `modules/standards/nextjs.md`: new catalog fragment `nextjs` for the App Router — the
  server/client boundary (`"use client"` as a leaf, `server-only` on credential-bearing
  modules, `NEXT_PUBLIC_*` as a publication decision, Server Actions as public endpoints),
  routing & caching, assets & build (standalone `HOSTNAME`, `agentRules: false`), the
  `NODE_ENV`/`PORT` and `instrumentation.ts` configuration traps, and the extensionless-import
  exception to the `ts-node` fragment. Catalog row in `modules/standards/README.md`
  (trigger: `next`).
- No module pulls the fragment by default. Like `react` and `prisma` it is retrofitted per
  project via `/choose-stack` or `/prep-step`: `ts-node` stays framework-neutral, and its
  `.js`-extension rule directly contradicts Next's bundler resolution — declaring `nextjs` on
  the module would ship two contradictory import rules to every plain TypeScript project.

#### Fixed
- `core/.claude/settings.json`: the tracked `.env.example` placeholder was unreadable and
  unwritable. `permissions.deny` carried the broad `Read(**/.env.*)` / `Edit(**/.env.*)`,
  which shadowed the explicit `Read(**/.env.example)` / `Edit(**/.env.example)` allow entries —
  deny wins over allow, and a deny rule cannot carry allowlist exceptions. The broad pattern is
  replaced by the secret-bearing variants (`.env.local`, `.env.*.local`, `.env.development`,
  `.env.production`, `.env.test`, `.env.staging`), so every real env file stays blocked while
  the placeholder that `.gitignore` includes via `!.env.example` can be created and edited.

### [0.11.3] — 2026-08-11

#### Fixed
- `modules/ts-node`: a freshly instantiated project no longer starts with a red
  `just check` — `files/src/index.test.ts` and `files/vitest.config.ts` used single
  quotes while Biome (no quote-style override) formats to double quotes, so the very
  first `biome ci` failed on two format errors.

#### Changed
- `modules/ts-node/files/biome.json`: `$schema` now resolves from
  `./node_modules/@biomejs/biome/configuration_schema.json` instead of a version-pinned
  biomejs.dev URL, so it always matches the installed CLI and cannot drift when Renovate
  bumps the dependency; `linter.rules.recommended` replaced by `linter.rules.preset`
  (the former is deprecated and goes away in the next Biome major).

### [0.11.2] — 2026-07-20

#### Added
- `core/HOW-TO-CODE-WITH-CLAUDE.md`: new maintenance-table row for `/go-public` —
  the guided, fail-closed transition of a private or local-only project to public
  (blocking preflight audit, file catch-up before the switch, per-run push
  approval; counterpart: coding-kit plugin 0.17.0).

### [0.11.1] — 2026-07-20

#### Changed
- `core/HOW-TO-CODE-WITH-CLAUDE.md`: the `/update-conventions` row now reflects the
  seed-section sync — updates arrive per managed file, per standards fragment and per
  marked seed section (`section:NAME`); seed files are never replaced as a whole
  (counterpart: coding-kit plugin 0.15.0).

### [0.11.0] — 2026-07-20

#### Added
- Section-marker contract for updatable zones in seed files: seed files stay living
  documents, but template-owned zones are wrapped in `<!-- section:NAME -->` …
  `<!-- /section:NAME -->` markers that `/update-conventions` may diff and offer
  individually — never the whole file. `MANIFEST.md` registers the marker, adjusts the
  seed policy wording, and documents the contract plus the zone inventory in a new
  § Seed sections (CLAUDE.md Graphiti/startup/conventions/workflow zones; the PROGRESS,
  PROGRESS-ARCHIVE and REQUIREMENTS head notes; the README getting-started block; the
  convention-overrides head). `manifest-format` stays 1 — the change is additive and the
  kit feature-detects by marker presence. The validator's balanced-marker check now
  covers `section:` markers alongside `fragment:` and enforces unique section names per
  file. All six seed skeletons carry their markers (wrappers only, no prose changed).

### [0.10.0] — 2026-07-19

Per-dimension language matrix — project languages are chosen at instantiation and
decoupled from repo visibility.

#### Changed
- `core/CLAUDE.md`: the single living-doc language line becomes a **Languages block**
  with five independently chosen dimensions — living docs (`{{LANG_LIVING_DOCS}}`),
  CLAUDE.md prose (`{{LANG_CLAUDE_MD}}`), code comments & docstrings
  (`{{LANG_COMMENTS}}`), commit-message prose (`{{LANG_COMMITS}}`), README & public
  docs (`{{LANG_README}}`). Identifiers, Conventional-Commit tokens, status tokens,
  and governance docs stay English regardless. The git convention bullet now reads
  "Conventional Commits (tokens English), prose in {{LANG_COMMITS}}".
- `core/PROGRESS.md`, `core/REQUIREMENTS.md`, `core/HOW-TO-CODE-WITH-CLAUDE.md`:
  reference the new placeholders instead of `LIVING_DOC_LANGUAGE`.
- `MANIFEST.md` placeholder registry: `LIVING_DOC_LANGUAGE` replaced by the five
  `{{LANG_*}}` placeholders; the former visibility-coupled default
  ("German (private) / English (public)") is gone — values come from the
  `/new-project` language preset (default: English). Downstream, the coding-kit
  interview offers presets (all-English, working-language docs with English
  outward-facing content, all-working-language, custom per dimension).

#### Migration note
- Projects instantiated before 0.10.0 carry the old single-line language convention;
  `/update-conventions` migrates it to the Languages block (existing living-doc
  language kept, other dimensions defaulting to English).

### [0.9.0] — 2026-07-19

Docs alignment with the current coding-kit skill set; no rule text or file set changed.

#### Changed
- `core/HOW-TO-CODE-WITH-CLAUDE.md`: refresh the skill overview for the current coding-kit —
  `/prep-step` additionally checks standards coverage when a task introduces new
  frameworks/dependencies (matching the catalog's dependency signals **and** characteristic
  triggers; proposes appending missing catalog fragments, or authoring a project-local
  fragment with a manual adoption proposal for the template); `/step-done` gains a
  non-blocking, diff-based standards-coverage backstop (new manifest dependencies or signal
  files without a fragment are reported with an append proposal); `/choose-stack` composes
  the module's declared catalog fragments (append, idempotent per `fragment:NAME` marker)
  and retrofits characteristic fragments after confirmation; `/update-conventions` syncs
  fragment-granular and downward only, never touching project-local fragments;
  `/define-requirements` asks the catalog's characteristic triggers in the interview.
- `modules/standards/README.md`: describe trigger evaluation as implemented — `/prep-step`
  matches both signal types; characteristic triggers are asked in the requirements
  interview, at feature planning, and retrofittable via `/choose-stack`.
- Sync direction made explicit across the docs (`MANIFEST.md` § Sync direction, root
  `README.md`, root `CONTRIBUTING.md`): convention flow is exclusively downward
  (template → project); the former upstream/promote path is gone — contributions from
  projects arrive as manually initiated adoption proposals (template session or GitHub
  issue), never as automatic writes.

### [0.8.0] — 2026-07-18

#### Added
- `core/scripts/privacy-lint.sh` plus a `privacy-lint` pre-commit job in
  `core/lefthook.yml`: every project now blocks commits that would leak private
  identifiers. Generic patterns (absolute local paths, IPs and email addresses outside
  the documentation allowlists) always apply; an optional gitignored
  `private/blocklist.txt` adds project-private terms and is silently skipped where
  absent (e.g. in CI). POSIX sh + grep only — no new toolchain dependency. Convention
  documented in `core/private/README.md`; the secrets-policy section in
  `core/CONTRIBUTING.md` now names the full pre-commit gate; registered as a managed
  file in `MANIFEST.md`.

### [0.7.1] — 2026-07-18

#### Changed
- `modules/README.md`: clarify that `standards/` is not a stack module but the
  cross-cutting catalog of reusable CODING-STANDARDS fragments, with a pointer to its
  own README.

### [0.7.0] — 2026-07-18

#### Added
- Standards fragment `audit-logging` in the `modules/standards/` catalog: accountability
  trail for services with user/admin mutations — what must be logged (domain mutations,
  permission/role changes, auth and admin operations, including denied attempts), what an
  entry carries (actor, action, target, timestamp, outcome — never secrets or full
  payloads), properties (append-only, coupled to the mutation, queryable, deliberate
  retention), and the separation from application logging.

#### Changed
- `modules/standards/README.md`: the catalog mapping now supports **project-characteristic
  triggers** alongside dependency signals — for fragments (like `audit-logging`) that no
  package manifest can reveal; evaluating those triggers stays coding-kit logic.

### [0.6.0] — 2026-07-18

#### Added
- `core/CODING-STANDARDS.md` §7 (heading extended to "Error handling, resilience &
  concurrency"): two language-agnostic concurrency rules — deduplicate concurrent async
  work via an in-flight promise/future that every concurrent caller awaits (applies where
  shared mutable state, several independent async triggers, and expensive or side-effectful
  work meet; cheap idempotent reads need no guard), and set the completion marker only
  after the awaited work finishes, so concurrent readers never observe a half-finished
  state as done. No section renumbering.

### [0.5.0] — 2026-07-17

#### Added
- Standards fragments `api-design`, `docker`, and `nginx` in the `modules/standards/` catalog,
  completing the initial web set. `api-design` covers thin-routes/fat-services, URL/method/
  status conventions, schema-validated request/response, and the web security boundary
  (explicit authorization, rate limiting, forbidden patterns, credentials & data protection,
  security headers); `docker` covers multi-stage images, non-root runtime, layer caching,
  healthchecks, PID-1 signal handling, compose and entrypoint/startup; `nginx` covers the
  reverse-proxy hardening (per-location header re-declaration, WebSocket, compression, SPA
  cache strategy, HSTS placement). Generalized and senior-hardened; registered in the mapping.

### [0.4.0] — 2026-07-17

#### Added
- Standards fragments `react` and `prisma` in the `modules/standards/` catalog (the first
  entries), generalized from real full-stack sources and senior-hardened: `react` covers
  function-component/hooks discipline, component size, design-token/slot-based styling,
  accessibility, i18n and performance; `prisma` covers deliberate querying (no N+1,
  paginate, transactions, one client, explicit constraint handling) and immutable
  migrations with DB-enforced integrity. Registered in the framework→fragment mapping.

### [0.3.1] — 2026-07-17

#### Changed
- Migrated the existing stack modules to the fragment scheme: each module's
  `CODING-STANDARDS.part.md` (go/python/ts-node) is now wrapped in `<!-- fragment:<module> -->`
  … `<!-- /fragment:<module> -->` markers (content otherwise unchanged), and each `MODULE.md`
  declares its (empty) `Standards fragments` set. Makes the parts conform to the append
  contract without changing any rule text.

### [0.3.0] — 2026-07-17

#### Added
- Composable CODING-STANDARDS fragments — contract + scaffold. The §13 stack slot is now
  append-capable: standards fragments are each wrapped in `<!-- fragment:NAME -->` …
  `<!-- /fragment:NAME -->` and appended inside `<!-- module:coding-standards -->`, so a project
  composes several language/framework fragments instead of a single inserted block. Adds the
  `modules/standards/` catalog (`README.md` with the framework→fragment mapping; the fragments
  themselves are authored next) and documents the marker, the module `Standards fragments:`
  declaration, and the catalog in `MANIFEST.md`. Migrating the existing go/python/ts-node parts
  and validator support follow separately.

### [0.2.0] — 2026-07-17

Refinements surfaced by running `/update-conventions` against an instantiated project, and
one template bug it exposed. Project-specific divergences there (a pnpm toolchain, filled
`template:adapt` slots, a fuller stack-specific CODING-STANDARDS, a bilingual HOW-TO) stay as
registered overrides in that project and were not promoted.

#### Added
- `core/AI-DISCLOSURE.md`: a general "Why this matters" section (human/AI collaboration
  model), present for every project.
- `core/CODING-STANDARDS.md`: new language-agnostic section 5 "Comments & documentation"
  (comment the *why*; document the public surface; English identifiers) — sections 6–13
  renumbered accordingly.
- `core/CODING-STANDARDS.md` §8: the "never commit" list now names real identifiers
  (people, customers, concrete projects) alongside secrets and deployment internals.

#### Changed
- `core/CLAUDE.md`: add `/build-step` to the build chain in both "Status & where to start"
  (`prep-step → build-step → step-done`) and the "Workflow & skills" skill list.
- `core/CLAUDE.md`: scale the startup reading guidance — read `README`/`REQUIREMENTS` and
  `PROGRESS.md`'s open tasks + `FEATURE-INDEX`; scan (don't fully read) a large Done
  table/backlog; consult `PROGRESS-ARCHIVE.md` on demand, not at startup. Saves context.
- `core/HOW-TO-CODE-WITH-CLAUDE.md`: refresh the skill overview to match the current
  coding-kit — add `/build-step`, `/teach-step` and a grouped "project maintenance" table
  (`/choose-stack`, `/choose-license`, `/update-conventions`, define/refine-requirements);
  note `/audit-code`'s optional scope; rewrite Workflow 2 as the `prep-step → build-step →
  step-done` loop with the `BACKLOG → PLANNED → done` status markers.
- `modules/{go,python,ts-node}`: section cross-references follow the renumbering above —
  `CODING-STANDARDS.part.md` (§6→§7 errors, §9→§10 tests, §7→§8 licenses) and `MODULE.md`
  (§12→§13, the stack slot). References to §1–§4 are unaffected.

#### Removed
- `core/AI-DISCLOSURE.md`: the optional `security-tool` block. Its content was
  engineering-practice claims (vetted libraries, fail-closed, mandatory security review),
  not AI disclosure, and it duplicated `CODING-STANDARDS.md` §7/§8; the security policy
  belongs in `SECURITY.md`. The file is now identical in every project — `MANIFEST.md`
  updated accordingly (the `template:optional` mechanism remains, used by `graphiti`).

#### Fixed
- `core/private/README.md` now exists. `MANIFEST.md` listed it as a managed source and
  `.gitignore` whitelists it (`!private/README.md`), but the file was missing — every
  instantiation lacked the `private/` convention marker.

### [0.1.0] — 2026-07-07

#### Added
- Initial `core/`: governance documents (CODING-STANDARDS, CONTRIBUTING, SECURITY,
  HOW-TO-CODE-WITH-CLAUDE, AI-DISCLOSURE, CODE_OF_CONDUCT), PROGRESS/PROGRESS-ARCHIVE
  skeletons with FEATURE-INDEX, REQUIREMENTS template, hardened `.claude/settings.json`,
  convention-overrides registry, issue forms + PR template, hardened CI (`just check`),
  CodeQL toggle workflow, justfile/mise/lefthook/renovate/editorconfig/gitattributes/
  gitignore, `private/` convention, ADR scaffold, README scaffold, LICENSE default.
- Initial modules: `docs-only`, `ts-node`, `python`, `go` (full); `swift-ios`, `java` (stubs).
- `MANIFEST.md` (manifest-format 1) with placeholder/marker conventions and file policies.
