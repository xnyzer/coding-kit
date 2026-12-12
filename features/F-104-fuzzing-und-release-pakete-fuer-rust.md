---
id: F-104
title: Fuzzing für Rust-Projekte als Vorlage anbieten
type: feature
status: DONE
size: M
created: 2026-12-05
done: 2026-12-12
depends-on:
superseded-by:
---

# F-104 — Fuzzing für Rust-Projekte als Vorlage anbieten

## Erfassung

**Problem:** Ein Rust-Kommandozeilenprojekt braucht früher oder später Fuzzing für seine
Parser und Release-Archive mit den Lizenzhinweisen seiner Abhängigkeiten. Das Template
bietet für beides nichts. Ein Downstream-Projekt hat es von Hand gebaut und dafür vier
managed Dateien als Abweichung eingetragen; weil die Werkzeuge nicht in `mise.toml`
stehen, meldet die Erkennung nichts, und das nächste Projekt fängt wieder bei null an.

**Ziel:** Als Nutzer möchte ich Fuzzing und Release-Pakete für ein Rust-Projekt aus dem
Template beziehen, sobald das Projekt sie braucht, damit ich sie nicht je Projekt von Hand
baue und dafür keine managed Dateien abweichen lassen muss.

**Zuschnitt (2026-12-12):** Dieses Feature liefert nur das Fuzzing. Die Release-Pakete
sind F-117; das Material und die Rückmeldungen unten gelten für beide.

**Lösungsskizze:**
- Ein Katalog-Fragment `rust-fuzz` (Signal `file:fuzz/Cargo.toml`) mit Regeltext und
  CI-Job.
- Das Rezept `just fuzz` im Modul rust. Es nutzt cargo-fuzz mit dem normalen Rust des
  Projekts und ohne Speicherprüfung (`--sanitizer none`), ohne Nightly.
- `just check` prüft das Fuzz-Crate mit, sobald es eines gibt.
- Das Fuzz-Crate legt `cargo fuzz init` an; das Template liefert keine Startdateien.

**Abhängigkeiten:** keine. Setzt auf F-099 (Rust-Modul) auf; F-066 ist Vorbild für den
Release-Workflow. Berührt F-087 (Sicherheitsprüfung, `just audit` in der CI) und F-076
(das Fuzz-Crate ist ein eigener Workspace).

**Noch zu analysieren:**
- Vertrag: Fragmente bringen heute Text und CI-Jobs. Rezepte, ein zweiter Workflow und
  Startdateien (`fuzz/Cargo.toml`, `about.toml`, `scripts/dist.sh`, `scripts/release.sh`)
  bräuchten neue Fragment-Teile — oder die Rezepte gehören ins Modul-justfile und der
  Workflow in den Core.
- Erprobung: Alle drei Punkte sind im Projekt einmal gelaufen — `just fuzz` auf einem
  Entwicklerrechner und in der CI, die CI-Jobs unter macOS und Windows, der
  Release-Workflow bis zur Veröffentlichung (Rückmeldungen unten). Belegt ist das in
  einem Projekt; ob ein zweites abgewartet wird, entscheidet prep-step.
- Erkennung: Ein Projekt, das `fuzz/` oder `about.toml` schon von Hand hat, soll den
  Vorschlag bekommen; Werkzeuge über `mise exec` sieht `detect` nicht.
- Das Fuzz-Crate liegt außerhalb des Workspace: Lizenz-Gate, Workspace-Lints und
  `just check` sehen es nicht.
- Die Pins im justfile hätten keine Renovate-Regel (Idee aus dem Material, ungeprüft).

**Material aus dem Vorschlag:** der Issue-Entwurf des Downstream-Projekts, wörtlich und
englisch, ohne den `gh`-Befehl drumherum. Titel: `standards: add rust-fuzz and
rust-release fragments`.

~~~~markdown
## Summary

The rust module covers building, linting and testing, but nothing for two things a Rust
command-line project needs sooner or later: fuzzing its parsers (cargo-fuzz, which needs
a nightly toolchain) and shipping release archives with third-party license notices
(cargo-about). A downstream project built both by hand; this proposes two catalog
fragments so the next project does not start from zero.

## Today

A downstream project with the rust module added, outside the gate:

- a fuzz crate outside the workspace and a `just fuzz` recipe that fetches a pinned
  nightly and cargo-fuzz through `mise exec`, for that recipe alone;
- `just notices` (cargo-about, offline), `just dist` / `just pack` (release build per
  target, archive, SHA-256 file) and `just release-check <tag>` (tag, workspace version
  and changelog section must agree; the script has its own tests in `just check`);
- CI jobs below `# module:ci-jobs` (tests on macOS and Windows, `just audit`, a short
  fuzz run — for pushes to `main` and on demand) and a release workflow started by a
  tag (draft release, four targets, published at the end).

Neither tool stands in `mise.toml`, so `template-sync.sh detect` reports nothing and the
gate installs nothing more. The changed managed files (`justfile`, `ci.yml`,
`.gitignore`, `.editorconfig`) are registered in the deviation registry.

## Proposal

Two catalog fragments, each with a CI part, pulled by projects that need them:

- `rust-fuzz` — signals:

  ```
  `file:fuzz/Cargo.toml`
  ```

- `rust-release` — signals:

  ```
  `file:about.toml`
  ```

Open questions for the kit:

- A fragment brings text and CI jobs, but the recipes live in the module's `justfile`.
  Should the recipes ship with the rust module (always there, unused until `fuzz/` or
  `about.toml` exists), or does a fragment need a justfile part?
- The release workflow is a second workflow file, not jobs of `ci.yml`. Is that a new
  kind of fragment part, or a core feature for every module?
- The release path (changelog form, tag/version/changelog check, draft-then-publish) is
  not Rust-specific. Only the build step and the notices tool are.

## Material

### From the project

Pins in the `justfile`, fetched per recipe (versions coarse here; the nightly is pinned
by date):

```just
fuzz_toolchain := "nightly-YYYY-MM-DD"
cargo_fuzz := "cargo:cargo-fuzz@0.13"
cargo_about := "cargo:cargo-about[features=cli]@0.9"
build_commit := `git describe --always --dirty --abbrev=12 --exclude '*' 2>/dev/null || true`
```

Recipes:

```just
fuzz seconds='20':
    #!/bin/sh
    set -eu
    targets=$(mise exec '{{cargo_fuzz}}' -- cargo fuzz list)
    if [ -z "$targets" ]; then
      echo "fuzz: fuzz/ names no target" >&2
      exit 1
    fi
    for target in $targets; do
      mkdir -p "fuzz/corpus/$target"
      mise exec 'rust@{{fuzz_toolchain}}' '{{cargo_fuzz}}' -- \
        cargo fuzz run "$target" "fuzz/corpus/$target" "fuzz/seeds/$target" -- \
        -max_total_time='{{seconds}}'
    done

notices:
    mkdir -p dist
    mise exec '{{cargo_about}}' -- cargo about generate --locked --offline --fail \
      --config about.toml --manifest-path <path of the program crate>/Cargo.toml \
      --output-file dist/THIRD-PARTY-LICENSES.txt about.hbs

dist target='': notices (pack target)

pack target='':
    <PROJECT>_BUILD_COMMIT='{{build_commit}}' sh scripts/dist.sh dist/THIRD-PARTY-LICENSES.txt {{target}}

release-check tag:
    sh scripts/release.sh check '{{tag}}'
```

`format` also runs `cargo fmt --manifest-path fuzz/Cargo.toml`; `check` runs the tests of
the release script.

The fuzz crate, `fuzz/Cargo.toml`:

```toml
[package]
name = "{{PROJECT_NAME}}-fuzz"
version = "0.0.0"
edition = "2024"
publish = false

[package.metadata]
cargo-fuzz = true

# Makes the crate the root of a workspace of its own.
[workspace]

[dependencies]
libfuzzer-sys = "0.4"

[[bin]]
name = "<target>"
path = "fuzz_targets/<target>.rs"
test = false
doc = false
bench = false
```

`.gitignore`:

```
dist/
fuzz/artifacts/
fuzz/corpus/
fuzz/coverage/
```

What the scripts do:

- `scripts/dist.sh NOTICES [TARGET]` — `rustup target add` when the target is not the
  host; `cargo build --locked --release --package <program> --target <target>`; one
  folder with the program, the license files and the notices; ad-hoc `codesign` for
  `*-apple-darwin`; `.tar.gz`, for Windows a `.zip` written by the system's own
  `tar.exe -a`; `sha256sum` or `shasum -a 256` into `<archive>.sha256`.
- `scripts/release.sh check|notes TAG` and `version` — the tag has the form `vX.Y.Z`,
  `version` in `[workspace.package]` equals it, `CHANGELOG.md` has a non-empty section
  `## [X.Y.Z] - YYYY-MM-DD`; `notes` prints that section for the release.
- `scripts/release-test.sh` — builds small projects in a temporary folder and runs the
  check on them, mismatches included; part of `just check`.

CI jobs below the module mark:

```yaml
  test:
    if: github.ref == 'refs/heads/main' || github.event_name == 'workflow_dispatch'
    strategy:
      fail-fast: false
      matrix:
        os: [macos-latest, windows-latest]
    runs-on: ${{ matrix.os }}
    defaults:
      run:
        shell: bash
    steps:
      - uses: actions/checkout@<pinned>
      - uses: jdx/mise-action@<pinned>
      - run: just test

  fuzz:
    if: github.ref == 'refs/heads/main' || github.event_name == 'workflow_dispatch'
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@<pinned>
      - uses: jdx/mise-action@<pinned>
      - run: just fuzz
```

Release workflow, started by a tag `v[0-9]+.[0-9]+.[0-9]+`: job `prepare` (the check,
`just notices`, `gh release create --draft` with the notes and the notices file), job
`build` as a matrix over four targets (`just test` on each system, `gh release download`
of the notices, `just pack <target>`, `gh release upload`), job `publish`
(`gh release edit --draft=false`). Only the token of the run is used.

What the project learned on the way:

- cargo-about installs no program through the cargo backend of mise unless the feature
  is named: `cargo:cargo-about[features=cli]@…`.
- `cargo about generate --offline` reads the license texts from the downloaded
  packages; the config key `no-clearly-defined` was refused by the version in use.
- `about.toml` needs `private = { ignore = true }` for unpublished workspace crates, and
  `targets` when one notices file is to serve several platforms.
- `mise exec <tool>@<version>` for a tool that is not in `mise.toml` left `mise.lock`
  unchanged.
- libfuzzer-sys carries `(MIT OR Apache-2.0) AND NCSA`. Outside the workspace the crate
  is not seen by the license gate, the workspace lints or `just check`.
- A seed for a fuzz target must not get a final line break from the editor:

  ```
  [fuzz/seeds/**]
  insert_final_newline = false
  ```

Not covered by the project so far: the release workflow and the jobs on macOS and
Windows have not run yet, and the fuzz recipe has not run on a developer machine.

### Suggested, not from the project (unverified)

- A Renovate rule (regex manager) for the pins in the `justfile`, so they do not have to
  be raised by hand.
- A cache for the tools that `mise exec` builds from source in CI.
- A justfile part for fragments, so that a fragment can bring its recipes.
- Rules for the fragment text: one fuzz target per parser, seeds from sound inputs, a
  finding becomes a regression test before it is fixed.

## Kit rules

MANIFEST in the same commit, version bump and CHANGELOG with "### Template", `just check`
green.
~~~~

**Zwischenstand aus dem Projekt (2026-12-05):** wörtlich, wie gemeldet.

~~~~markdown
Gelaufen: `just fuzz` auf einem Entwicklerrechner (macOS, Apple Silicon), festgelegte
Nightly per `mise exec rust@nightly-JJJJ-MM-TT`, cargo-fuzz über das Cargo-Backend von
mise. Zwei Ziele je 20 Sekunden, kein Absturz, kein Fund. Der erste Lauf lud die Nightly
(etwa eine halbe Minute) und baute den Fuzzer; `mise.toml` und `mise.lock` blieben
unverändert.

Was schiefging:
- Eine Firewall, die je Programm filtert, ließ `rustup` und `mise` nicht ins Netz,
  während `cargo` durfte. Die Nightly und die Standardbibliothek eines fremden Ziels
  ließen sich erst laden, nachdem das geklärt war. Für eine Vorlage heißt das: Das
  Rezept braucht beim ersten Lauf Netz für `rustup` und `mise`, nicht nur für `cargo`.

Was gegenüber dem Material im Vorschlag geändert wurde:
- Die Rezepte mit Argument (`fuzz`, `pack`, `release-check`) nehmen es jetzt als
  Positionsparameter (`[positional-arguments]`, im Rezept `"$1"`) statt als Text in der
  Shell-Zeile (`'{{seconds}}'`, `'{{tag}}'`, `{{target}}`). Ein Wert mit Anführungszeichen
  bleibt so ein Argument und wird nicht ausgeführt.
- Ein Beispiel-Tag mit vier Zahlen im Testskript des Release-Abgleichs sieht für den
  Privacy-Lint wie eine IP-Adresse aus; es steht jetzt mit Begründung in der
  Ausnahmeliste.

Zusätzlich belegt: `just dist <ziel>` baut auf Apple Silicon auch das Intel-Programm für
macOS (das Skript holt die Standardbibliothek mit `rustup target add`).

Noch nicht gelaufen: der Release-Workflow und die CI-Jobs unter macOS und Windows. Die
Rückmeldung dazu folgt nach dem ersten Push.
~~~~

**Rückmeldung aus dem Projekt nach dem ersten Push (2026-12-05):** wörtlich, wie gemeldet.

~~~~markdown
Alle drei Punkte sind einmal gelaufen.

1. `just fuzz` auf einem Entwicklerrechner (macOS, Apple Silicon): lief, zwei Ziele je
   20 Sekunden ohne Fund. Stolperstein war eine Firewall je Programm, die `rustup` und
   `mise` blockte, während `cargo` durfte. In der CI (ubuntu-24.04) dauerte der Job
   159 Sekunden, davon der größte Teil für Nightly und den Bau von cargo-fuzz.

2. CI-Jobs unter macOS und Windows: mise, just und die sh-Rezepte liefen auf
   `windows-2025` unverändert, mit `shell: bash` im Job. macOS war sofort grün
   (61 Sekunden), Windows brauchte zwei Korrekturrunden (121 Sekunden je Lauf). Beide
   betrafen Tests des Projekts, nicht die Vorlage:
   - Tests suchten Pfade im rohen Text einer JSON-Datei; JSON schreibt die Backslashes
     eines Windows-Pfads doppelt.
   - Tests nannten Unix-Pfade wie /var/cache als „vollen Pfad"; unter Windows ist das
     keiner. Und ein erwarteter Pfad war mit Schrägstrich in einem Stück gebaut.
   Für die Vorlage brauchbar: `cargo test` brach nach dem ersten gescheiterten
   Testprogramm ab, sodass der erste Windows-Lauf nur einen Teil zeigte. Das Rezept
   `test` läuft jetzt mit `--no-fail-fast`; der zweite Lauf zeigte dann alles auf einmal.

3. Release-Workflow: lief im ersten Anlauf durch und hat veröffentlicht. Nichts musste
   geändert werden. Im Einzelnen hat funktioniert:
   - Entwurf anlegen, die Lizenzhinweise als Datei des Entwurfs ablegen und in den
     Bau-Jobs mit `gh release download <tag>` wieder holen (der Entwurf wird über den
     Tag gefunden), `gh release upload`, am Ende `gh release edit --draft=false`.
   - Das Token nur in den vier `gh`-Schritten, dazu `GH_REPO` für den ganzen Workflow
     und `persist-credentials: false` beim Checkout.
   - Statischer Linux-Bau (`x86_64-unknown-linux-musl`) und Intel-Bau für macOS auf dem
     Apple-Silicon-Runner, beide nur mit `rustup target add`.
   - ZIP unter Windows mit dem `tar.exe` des Systems (`-a`), aus Git Bash heraus.
   - Laufzeiten: Vorbereitung 164 Sekunden (darin der Bau von cargo-about aus dem
     Quelltext), Bau-Jobs 54 bis 168 Sekunden, Veröffentlichen 3 Sekunden.

Was unterwegs sonst geändert wurde (aus dem unabhängigen Review):
- Die Systeme der Jobs stehen mit Version statt als `latest` da, wegen der Regel zu
  festen Versionen in den CODING-STANDARDS; die Vorlage selbst nutzt `ubuntu-latest`.
  Das im Projekt festgelegte actionlint kannte `ubuntu-26.04` noch nicht, deshalb
  `ubuntu-24.04`.
- Alle Rezepte bauen mit `--locked`; nach einer Versionsänderung zieht ein eigenes
  Rezept beide Lock-Dateien nach (`cargo update --workspace`, auch für die Fuzz-Crate),
  und `just fuzz` prüft seine Lock-Datei vorab mit `cargo fetch --locked`.
- Rezepte mit Argument nehmen es als Positionsparameter statt als Text in der
  Shell-Zeile.
- Hinweis zur Vorlage: Der Block „Getting started" im README hat Befehle mit
  `#`-Kommentar in derselben Zeile eines Code-Blocks. Wer die Zeile ganz kopiert,
  übergibt den Kommentar je nach Shell als Argumente.
~~~~

## Spezifikation

**Abnahmekriterien:**

- [x] AC-1 — Gegeben ein Projekt mit dem Modul rust und mindestens einem Fuzz-Ziel in
  `fuzz/`, wenn `just fuzz` läuft, dann fuzzt es jedes Ziel 20 Sekunden mit dem Rust aus
  `mise.toml`, ohne Nightly, und endet ohne Fund mit 0; `just fuzz 60` setzt die Zeit je
  Ziel. `mise.toml` und `mise.lock` bleiben unverändert. Negativfall: Ein Argument, das
  keine ganze Zahl ab 1 ist, wird mit einer Meldung abgelehnt und nie als Befehl
  ausgeführt.
  — belegt: Testgruppe `fuzz` (Aufrufe, Zeit, zehn ungültige Argumente); echte Läufe
  unter macOS (ARM) und in Ubuntu 24.04 (x86-64) mit zwei gesunden Zielen bzw. einem, nur
  stabiles Rust installiert; unter macOS `mise.toml`, `mise.lock` und beide `Cargo.lock`
  per Prüfsumme unverändert.
- [x] AC-2 — Gegeben ein Parser, der bei einer bestimmten Eingabe abstürzt oder nicht
  endet, wenn `just fuzz` diese Eingabe findet, dann endet es mit einem Fehler, und die
  Ausgabe nennt die gespeicherte Datei und die Eingabe als Base64, sodass ein Fund aus
  der CI lokal nachstellbar ist.
  — belegt: echte Läufe auf beiden Systemen mit eingebautem Absturz (Eingabe ab 300
  Byte) und eingebauter Endlosschleife: Exit 1, Datei genannt, das Base64 der Ausgabe
  ergibt byte-genau die gespeicherte Datei.
- [x] AC-3 — Gegeben ein Projekt ohne `fuzz/Cargo.toml`, wenn `just setup`, `just format`
  oder `just check` läuft, dann verhalten sie sich wie bisher; `just fuzz` endet mit einem
  Fehler und nennt den Befehl, der das Fuzz-Crate anlegt.
  — belegt: Testgruppe `fuzz` (nur die bisherigen Aufrufe); `just setup`,
  `just format` und `just check` in einem gerenderten Projekt ohne `fuzz/` grün, `just fuzz`
  nennt den Befehl, und der Befehl legt das Crate an.
- [x] AC-4 — Gegeben ein Fuzz-Crate, wenn `just check` läuft, dann prüft es auch dessen
  Format und lässt clippy darüber laufen, nach `just setup` ohne Netz. Negativfall: Passt
  ein Fuzz-Ziel nicht mehr zum Parser, ist es nicht formatiert, oder meldet clippy eine
  Warnung, ist `just check` rot. `just format` formatiert das Fuzz-Crate mit.
  — belegt: `just check` in einem gerenderten Projekt mit Fuzz-Crate bei gesperrtem
  Netz grün; rot bei umbenannter Parser-Funktion, falschem Format und clippy-Warnung.
- [x] AC-5 — Gegeben das Katalog-Fragment `rust-fuzz` mit dem Signal
  `file:fuzz/Cargo.toml`, wenn `detect` ein Projekt mit dieser Datei prüft, dann meldet es
  das Fragment als `missing`, mit dem Fragment im Slot als `covered`; ein Projekt ohne die
  Datei bekommt keinen Vorschlag. Der Text regelt:
  - ein Ziel je Parser, der fremde Eingaben liest; der Parser liegt in einer Bibliothek;
  - Anlegen mit `cargo fuzz init --fuzzing-workspace=true`;
  - Startbeispiele in `fuzz/seeds/<ziel>/` sind erfunden, nie echte Daten;
  - ein Fund wird zuerst ein Regressionstest, dann behoben;
  - wann sich ein Lauf mit Nightly und Speicherprüfung lohnt und wie er von Hand geht.
  — belegt: Testgruppe `detect` (kein Treffer ohne Fuzz-Crate und bei einem in einem
  anderen Ordner, `missing`, `covered`, geplantes Signal), per Sabotage bewiesen; in einem
  gerenderten Projekt `missing` nach `cargo fuzz init`, `covered` mit dem Fragment; Text
  gegen die Liste gelesen, der Nightly-Befehl im echten Lauf geprüft.
- [x] AC-6 — Gegeben ein Projekt auf GitHub mit dem Fragment, wenn das Template gerendert
  wird, dann hat `ci.yml` einen Job `fuzz`, der `just fuzz` bei einem Push auf `main`
  ausführt, nicht bei Pull Requests, und bei Handstart nur, wenn das Projekt ihn einschaltet
  (`workflow_dispatch`); actionlint ist grün. Negativfall: Ein Projekt ohne das Fragment
  bekommt keinen Job.
  — belegt: Testgruppe `render` (Job mit und ohne Fragment, Bedingung, Action-Versionen
  wie in `ci.yml`), per Sabotage bewiesen; `scripts/workflow-lint.sh` mit actionlint 1.7.12
  über das gerenderte `ci.yml`; `just fuzz` in einem frischen Klon ohne `just setup`.
- [x] AC-7 — Gegeben ein Rust-Projekt ohne Fuzzing, dann erfährt es davon: Das Fragment
  des Moduls nennt `just fuzz` für Parser fremder Eingaben, `just --list` zeigt das Rezept,
  und `MODULE.md` nennt cargo-fuzz nicht mehr als Werkzeug, das Nightly braucht.
  — belegt: `just --list` zeigt `fuzz` mit Zusammenfassung; Diff von `MODULE.md` und
  `CODING-STANDARDS.part.md`.
- [x] AC-8 — Gegeben die feste Version von cargo-fuzz im justfile des Moduls, wenn eine
  neue erscheint, dann listet das Renovate des Kits sie wie die anderen Startwerte des
  Templates. Negativfall: Projekte bekommen dafür keinen eigenen Update-PR.
  — belegt: Renovate über eine Kopie des Repos: mit 0.13.1 im justfile schlägt es
  0.13.2 vor, Branch `renovate/template-cargo-fuzz-0.x`, nur nach Freigabe im Dashboard;
  die Regel steht nur in der `renovate.json` des Kits. Das Dashboard zeigt sie nach dem
  Push.
- [x] AC-9 — Gegeben die Versionsregel, dann stehen Version 3.18.0 und ein
  CHANGELOG-Abschnitt mit `### Template`, der auch EC-4 erklärt; `just version-rule
  --since origin/main` und `just check-all` sind grün.
  — belegt: `plugin.json` 3.18.0, CHANGELOG-Abschnitt mit `### Template` und dem
  Hinweis zum doppelten Rezept; `just version-rule --since origin/main` und
  `just check-all` grün (12312 Prüfungen).

**Randfälle:**

- EC-1 — Eine Eingabe braucht länger als 10 Sekunden → gilt als Fund. Ohne diese Grenze
  hinge der Lauf an einer Endlosschleife bis zu 20 Minuten (Vorgabe von libFuzzer).
- EC-2 — Projekt nur mit `src/main.rs` → ein Fuzz-Ziel kann den Parser nicht einbinden,
  Cargo meldet das nur als Warnung. Das Fragment verlangt den Parser in `src/lib.rs`.
- EC-3 — Workspace ohne Paket im Root → `cargo fuzz init` trägt einen falschen Pfad zum
  Parser-Crate ein. Das Fragment nennt die Korrektur; `fuzz/` liegt immer im Root.
- EC-4 — Projekt hat schon ein eigenes Rezept `fuzz` → nach dem Abgleich stünde es doppelt
  da, und just lehnt dann das ganze justfile ab. Der CHANGELOG sagt, dass eines der beiden
  weichen muss, und wie eine eigene Fassung als Abweichung bleibt.
- EC-5 — `fuzz/` ohne Ziel → `just fuzz` endet mit einem Fehler statt still grün.
- EC-6 — `fuzz/seeds/<ziel>` fehlt → das Ziel läuft ohne Startbeispiele.
- EC-7 — Rust ohne das Modul (Werkzeugsprache) → `detect` schlägt das Fragment vor, das
  Rezept fehlt aber. Das Fragment sagt, dass `just fuzz` aus dem Modul rust kommt und ein
  solches Projekt es selbst anlegt; ohne Rezept ist der CI-Job rot, nicht still grün.
- EC-8 — Ein Fund steht im CI-Log, bei einem öffentlichen Repo für alle sichtbar → das
  Fragment sagt es und rät, neue Ziele zuerst lokal länger laufen zu lassen.
- EC-9 — Erster Lauf ohne Netz → cargo-fuzz lässt sich nicht holen, `just fuzz` scheitert
  mit der Meldung von mise. `just check` braucht cargo-fuzz nicht.

**Nicht-Ziele:**

- Release-Pakete, Lizenzhinweise und Release-Workflow (→ F-117).
- Ein Rezept mit Nightly und Speicherprüfung; das Fragment nennt nur den Weg von Hand.
- Dauer-Fuzzing über Stunden, Zeitplan, Abdeckungsberichte, gespeicherter Korpus in der CI.
- Fuzzing für go, python und ts-node.
- Lizenz-Gate und cargo-deny für das Fuzz-Crate: Nichts daraus wird ausgeliefert.
- Windows: ungetestet, steht so in `MODULE.md`.

**Tests:**

- AC-1 bis AC-4: Die Rezepte aus dem gerenderten justfile laufen in der Testsuite mit
  Stellvertretern für `cargo` und `mise` (wie `license-check`): Aufrufe, Exit-Codes,
  Meldungen, ungültige Argumente, fehlende Startbeispiele, kein Ziel; per Sabotage
  bewiesen. Dazu einmal echt: ein gerendertes Projekt mit eingebautem Absturz und
  eingebauter Endlosschleife, auf macOS und in einem Linux-Container mit x86-64.
- AC-5: Gruppe `detect` (missing, covered, kein Treffer); der Text manuell gegen die Liste.
- AC-6: Gruppe `render` (mit und ohne Fragment); actionlint über das gerenderte `ci.yml`.
- AC-7: manuell — Diff der beiden Dateien, Ausgabe von `just --list`.
- AC-8: Prüfprogramm von Renovate für die Config, das Muster gegen die echte Zeile; nach
  dem Push das Dashboard.
- AC-9: `just version-rule --since origin/main`, `just check-all`.

**Einbettung:**

- Berührt im Modul rust: justfile (`setup`, `format`, `check`, neu `fuzz` und
  `fuzz-check`), `MODULE.md`, `CODING-STANDARDS.part.md`. Im Katalog: `rust-fuzz.md`,
  `rust-fuzz.ci.yml`, `README.md`. Im Kit: `renovate.json`, `docs/renovate-preset.md`,
  Tests, CHANGELOG, `plugin.json`.
- Der Vertrag im MANIFEST reicht: Fragmente mit CI-Teil gibt es schon, das Rezept gehört
  zum Modul. Keine neue Datei im Projekt, keine Skill-Änderung.
- Bestehende Rust-Projekte bekommen das justfile über den Abgleich; ohne `fuzz/` ändert
  sich für sie nichts.
- `.gitignore` bleibt unberührt: `cargo fuzz init` legt eine eigene in `fuzz/` an. Auch
  die Ausnahme für Startbeispiele (kein Zeilenende vom Editor) passt in eine
  `.editorconfig` in `fuzz/`. Damit entfallen zwei der vier Abweichungen aus dem Material.
- F-087 (Sicherheitsprüfung) und F-076 (Monorepos) finden das Fuzz-Crate als eigenen
  Workspace mit eigener Lock-Datei vor.

**Offene Fragen:** keine.

**Entscheidungen:**

- 2026-12-12 — Aufgeteilt: F-104 liefert das Fuzzing, F-117 die Release-Pakete. Grund:
  Fuzzing passt in den heutigen Vertrag; der Release-Teil braucht eine neue Fähigkeit und
  die Entscheidung zwischen eigenen Skripten und dem Werkzeug dist. Empfehlung und Wahl des
  Nutzers.
- 2026-12-12 — Normales Rust ohne Speicherprüfung statt fester Nightly. Grund: Eine
  Nightly veraltet, sobald das Projekt sein Rust anhebt, und ist ein zweiter Compiler auf
  jedem Rechner. Ausprobiert: cargo-fuzz 0.13.2 mit Rust 1.100 findet einen eingebauten
  Absturz auf macOS und unter Linux (beide ARM) in rund 10 Sekunden samt Bauzeit. Preis:
  Speicherfehler in `unsafe`-Code fremder Bibliotheken bleiben unentdeckt. Empfehlung und
  Wahl des Nutzers.
- 2026-12-12 — `just check` prüft das Fuzz-Crate mit (gemessen: 7 Sekunden beim ersten
  Mal). Grund: Sonst bricht eine Umbenennung im Parser den Fuzzer unbemerkt. Empfehlung und
  Wahl des Nutzers.
- 2026-12-12 — Der CI-Job läuft nicht bei Pull Requests. Grund: Ein Zufallsfund soll keinen
  fremden Pull Request aufhalten. Empfehlung und Wahl des Nutzers.
- 2026-12-12 — cargo-fuzz steht mit genauer Version im justfile, nicht in `mise.toml`.
  Grund: Sonst installiert jedes Rust-Projekt es mit, auch ohne Fuzzing; und ohne Eintrag
  in `mise.lock` legt nur die genaue Version fest, was läuft.
- 2026-12-12 — AC-6 angepasst: Handstart nur, wenn ein Projekt ihn selbst einschaltet. Grund:
  Der CI-Workflow des Templates hat keinen Auslöser dafür; ihn zu ergänzen, änderte den
  Workflow jedes GitHub-Projekts, auch ohne Rust. Empfehlung und Wahl des Nutzers.

**Alternativen (verworfen):**

- Feste Nightly mit Speicherprüfung, wie im Material — siehe Entscheidung.
- Alles ins Modul, ohne Fragment — jedes Rust-Projekt bekäme einen CI-Job, der meist nichts
  zu tun hat.
- Fuzz-Crate als Mitglied des Haupt-Workspace — Lizenz-Gate und Release-Build nähmen es
  mit, obwohl nichts davon ausgeliefert wird.

## Plan

**Größe:** M — rund 14 Dateien und 350 Zeilen, Tests eingeschlossen; die Lösung ist auf
macOS und unter Linux ausprobiert. Das Gate ändert sich nur für Rust-Projekte, die schon
ein Fuzz-Crate haben; deshalb nicht L wie F-088 und F-089, die es für alle änderten.

**Ansatz:** Das Rezept gehört zum Modul rust, Regeln und CI-Job kommen als
Katalog-Fragment. So passt alles in den heutigen Vertrag, und Projekte ohne Fuzzing
bekommen weder Dateien noch CI-Jobs. Die Version von cargo-fuzz steht an genau einer
Stelle, im justfile; das Fragment verweist auf `just fuzz`, das den Befehl zum Anlegen
selbst ausgibt. Verworfen: feste Nightly, alles ins Modul, Fuzz-Crate im Haupt-Workspace
(siehe Spezifikation, Alternativen).

### F-104a — Rezepte und Gate im Modul rust

- `modules/rust/justfile`: die Version von cargo-fuzz als Variable; neu `fuzz` (Zeit als
  Positionsparameter, geprüft; jedes Ziel mit Zeitgrenze je Eingabe; Startbeispiele nur,
  wenn es sie gibt) und `fuzz-check` (Format und clippy für das Fuzz-Crate, ohne das Crate
  nichts). `check` ruft `fuzz-check` auf, `setup` lädt die Abhängigkeiten des Fuzz-Crates
  mit, `format` formatiert es mit.
- `modules/rust/MODULE.md`: neue Rezepte, cargo-fuzz nicht mehr unter „optional, needs
  nightly“, Windows ungetestet. `modules/rust/CODING-STANDARDS.part.md`: Ein Parser für
  fremde Eingaben bekommt ein Fuzz-Ziel, `just fuzz` sagt, wie.
- `renovate.json` des Kits: eine Regel liest die Version aus dem justfile des Moduls; ein
  Satz dazu in `docs/renovate-preset.md`.
- Neue Testgruppe `tests/template-sync/fuzz.sh`, eingetragen in `run.sh`: die Rezepte mit
  Stellvertretern für `cargo` und `mise`; per Sabotage bewiesen.
- Echter Lauf: gerendertes Projekt mit eingebautem Absturz und eingebauter Endlosschleife,
  auf macOS und in einem Linux-Container mit x86-64.
- Version 3.18.0, CHANGELOG „— unveröffentlicht“ mit `### Template`, darin der Hinweis
  zum doppelten Rezept (EC-4).
- Erfüllt AC-1 bis AC-4, AC-7, AC-8 und AC-9 für diesen Teil.

### F-104b — Fragment `rust-fuzz` mit CI-Job

- `modules/standards/rust-fuzz.md`: die Regeln aus AC-5 und die Hinweise aus EC-2, EC-3,
  EC-7 und EC-8, je mit Grund.
- `modules/standards/rust-fuzz.ci.yml`: Job `fuzz`, nicht bei Pull Requests; die Actions
  wie in `ci.yml` auf Commit-SHAs festgelegt.
- Katalogzeile in `modules/standards/README.md` mit dem Signal `file:fuzz/Cargo.toml`.
- Tests: `detect.sh` (missing, covered, kein Treffer), `render.sh` (Job mit und ohne
  Fragment, gleiche Action-Versionen wie `ci.yml`); actionlint über das gerenderte
  `ci.yml`.
- CHANGELOG ergänzen.
- Erfüllt AC-5, AC-6 und AC-9.

**Erkennung:** entfällt für das Kit, das selbst kein neues Werkzeug bekommt.
**Neue Dependencies in Projekten mit Fuzzing:** cargo-fuzz (MIT OR Apache-2.0) als
Werkzeug, libfuzzer-sys ((MIT OR Apache-2.0) AND NCSA) nur im Fuzz-Crate, nicht
ausgeliefert. **Neue Endpunkte, Config:** keine.

## Verlauf

### F-104a — fertig 2026-12-12

**Umgesetzt:** Das Modul rust hat die Rezepte `fuzz` und `fuzz-check`
(`modules/rust/justfile`). `just fuzz` holt cargo-fuzz in fester Version über `mise exec`
und lässt jedes Ziel 20 Sekunden oder die angegebene Zeit laufen, mit dem Rust des Projekts
und ohne Speicherprüfung. Ein Fund beendet den Lauf mit einem Fehler, und die Eingabe steht
als Datei und als Base64 in der Ausgabe. `just check` ruft `fuzz-check` auf (Format und
clippy für das Fuzz-Crate); `setup`, `format` und `manifest-check` nehmen das Crate mit,
ohne `fuzz/Cargo.toml` tun alle dasselbe wie vorher. `MODULE.md` und das Fragment des Moduls
beschreiben es. Eine Regel in der `renovate.json` des Kits liest die Version aus dem
justfile. Neue Testgruppe `fuzz` mit Stellvertretern für cargo, mise und lefthook. Version
3.18.0, CHANGELOG mit dem Hinweis für Projekte mit eigenem Rezept `fuzz`.

**Entscheidungen:**
- Das Rezept gibt die Eingabe eines Funds selbst aus. Der Fuzzer zeigt nur kurze Eingaben
  als Base64; bei einer mit 301 Byte fehlte sie, und die CI hebt keine Dateien auf.
- Auch eine Eingabe, die nur langsam war, beendet den Lauf mit einem Fehler (EC-1). Der
  Fuzzer sieht nur alle paar Sekunden auf die Uhr und lässt eine Eingabe von 12 Sekunden
  durchgehen; er speichert sie aber, und daran erkennt das Rezept sie.
- `fuzz/Cargo.lock` wird wie die andere Lock-Datei nie von einem Rezept geändert. Nach einer
  Änderung an Version oder Abhängigkeiten ist `just check` rot, bis sie nachgezogen ist;
  `MODULE.md` nennt den Befehl.
- Die Renovate-Regel vergleicht nach `semver`: Nach den Regeln von Cargo wäre `0.13.2` ein
  Bereich, der 0.13.3 schon einschließt.

**Abweichung vom Plan:** `manifest-check` liest auch `fuzz/Cargo.toml`: Ein Tippfehler wie
`[[bins]]` ließe sonst ein Ziel unbemerkt verschwinden. Im justfile des Moduls steht bei
jedem Rezept die Zusammenfassung jetzt in der letzten Kommentarzeile, weil `just --list` nur
diese zeigt.

**Funde:** Das unabhängige Review fand vier Punkte, alle am Code oder im echten Lauf
bestätigt und behoben: langsame Eingaben ohne Fehler, Satzreste in `just --list`, ein
falscher Kommentar zu `fuzz-check` und `just setup`, das an einer übrig gebliebenen
`fuzz/Cargo.lock` ohne Crate scheiterte. Die Satzreste gibt es auch im justfile des Core und
der Module go, python und ts-node (`bump-tools`, `license-check`); das wird eine eigene
Aufgabe. Der Lauf unter x86-64 lag vor diesen Korrekturen; sie ändern nur die Auswertung im
Rezept, die die Tests unter dash und bash und der Lauf unter macOS belegen.

### F-104b — fertig 2026-12-12

**Umgesetzt:** Das Katalog-Fragment `rust-fuzz` (`modules/standards/rust-fuzz.md`) regelt das
Fuzzing: ein Ziel je Parser für fremde Eingaben, der Parser in einer Bibliothek, erfundene
Seeds, ein Fund wird zuerst ein Test, der Lauf mit Nightly und Speicherprüfung von Hand. Sein
CI-Teil `rust-fuzz.ci.yml` bringt den Job `fuzz`, der `just fuzz` nach jedem Push auf `main`
ausführt. Das Signal `file:fuzz/Cargo.toml` schlägt es Projekten mit einem Fuzz-Crate im Root
vor. `MODULE.md` verweist darauf, der CHANGELOG 3.18.0 beschreibt es.

**Entscheidungen:**
- AC-6 angepasst, siehe Spezifikation.
- Das Signal trifft nur `fuzz/` im Root: Ein Fuzz-Crate in einem anderen Ordner benutzt
  `just fuzz` nicht.

**Abweichung vom Plan:** In einem Workspace ohne Paket im Root legt `cargo fuzz init` das
Crate direkt im Root an; nur der Pfad zum Parser-Crate muss danach korrigiert werden (EC-3).
Der Test für gleiche Action-Versionen gilt jetzt für jeden CI-Teil und jede Action, vorher nur
für `actions/checkout` im Fragment `docker`.

**Funde:** Das unabhängige Review fand drei Punkte. Zwei am echten Lauf bzw. an der
EditorConfig-Spezifikation bestätigt und behoben: Der Nightly-Befehl überging die Seeds, und
die genannten Editor-Einstellungen ließen Zeilenenden und Zeichensatz weiter ändern. Der
dritte, der fehlende Handstart, war schon entschieden (AC-6).
