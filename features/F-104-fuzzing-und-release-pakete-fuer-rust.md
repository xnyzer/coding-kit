---
id: F-104
title: Fuzzing und Release-Pakete für Rust-Projekte als Vorlage anbieten
type: feature
status: BACKLOG
size:
created: 2026-12-05
done:
depends-on:
superseded-by:
---

# F-104 — Fuzzing und Release-Pakete für Rust-Projekte als Vorlage anbieten

## Erfassung

**Problem:** Ein Rust-Kommandozeilenprojekt braucht früher oder später Fuzzing für seine
Parser und Release-Archive mit den Lizenzhinweisen seiner Abhängigkeiten. Das Template
bietet für beides nichts. Ein Downstream-Projekt hat es von Hand gebaut und dafür vier
managed Dateien als Abweichung eingetragen; weil die Werkzeuge nicht in `mise.toml`
stehen, meldet die Erkennung nichts, und das nächste Projekt fängt wieder bei null an.

**Ziel:** Als Nutzer möchte ich Fuzzing und Release-Pakete für ein Rust-Projekt aus dem
Template beziehen, sobald das Projekt sie braucht, damit ich sie nicht je Projekt von Hand
baue und dafür keine managed Dateien abweichen lassen muss.

**Lösungsskizze:**
- Mitgebrachte Option: zwei Katalog-Fragmente mit CI-Teil. `rust-fuzz` (Signal
  `file:fuzz/Cargo.toml`): cargo-fuzz mit einem gepinnten nightly über `mise exec`, ein
  Fuzz-Crate außerhalb des Workspace, das Rezept `just fuzz`, ein kurzer Fuzz-Lauf in der
  CI. `rust-release` (Signal `file:about.toml`): cargo-about für die Lizenzhinweise, die
  Rezepte `notices`, `dist`, `pack` und `release-check`, ein Release-Workflow per Tag mit
  Draft-Release über vier Targets.
- Andere Richtung: Fuzzing als Rust-Fragment; der Release-Pfad (Form des Changelogs,
  Prüfung von Tag, Version und Changelog, erst Draft, dann Veröffentlichen, Prüfsummen)
  als modulübergreifender Baustein, aus dem Modul kommen nur der Build-Schritt und das
  Werkzeug für die Lizenzhinweise. Vorbild für den Workflow ist F-066 im Kit selbst.
- Kleinster Einstieg: `rust-fuzz` mit dem heutigen Vertrag — Fragment-Text und
  `rust-fuzz.ci.yml`, das Rezept im Modul-justfile, ungenutzt, bis es `fuzz/` gibt.
- Die Werkzeuge kommen per `mise exec <tool>@<version>` nur für ihr Rezept, nicht über
  `mise.toml` (die `mise.lock` bleibt unverändert). Neue Abhängigkeiten nur permissiv
  lizenziert; libfuzzer-sys trägt `(MIT OR Apache-2.0) AND NCSA`.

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
