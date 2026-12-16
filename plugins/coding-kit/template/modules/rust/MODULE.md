# Module: rust

Rust with **Cargo** as the single build tool — senior defaults: current stable Rust via
mise (with `clippy` and `rustfmt`), the current edition, **rustfmt** default style,
**clippy** with the `pedantic` group minus a few noisy lints plus single restriction
lints, **rustdoc**, **`cargo test`** (unit, integration and doc tests), `unsafe_code`
forbidden. The gate turns every lint warning of the compiler, clippy, rustdoc and Cargo
(such as an unused dependency) and every warning about `Cargo.toml` (such as a misspelled
table) into an error. Supply chain, all inside `just check`: the
**license gate** (`cargo tree` lists the packages, the core script
`scripts/license-check.sh` judges them against `license-policy.txt`) and **cargo-deny**
for bans and sources. `Cargo.lock` is committed, and the recipes run Cargo with
`--locked`.

`{{CODEQL_LANGUAGES}}` → `rust`

`{{CODEQL_BUILD_MODE}}` → `none`

## Prerequisites

Rust needs a linker, which mise does not install:

- **macOS:** the Xcode Command Line Tools — `xcode-select --install`.
- **Linux:** GCC or Clang from the distribution — on Debian and Ubuntu the package
  `build-essential`.
- **Windows:** the Visual Studio Build Tools with the workload "Desktop development with
  C++" (the MSVC linker and the Windows SDK).

Crates that build C code may need more; their documentation says what.

## Parts

| Part | Notes |
|------|-------|
| `justfile` | replaces core justfile; `check` = features index + workflow lint + `cargo fmt --check` (the project's own packages only) + `lint` (`manifest-check` + clippy + rustdoc) + `fuzz-check` + `cargo test` + license gate + `cargo deny check bans sources`, offline once `setup` ran; `license-check` runs the license gate alone (two `cargo tree` lists: the project's own packages, and all runtime dependencies for every target and Cargo feature; the own packages are left out → `scripts/license-check.sh`; a failed or empty list, or a line break in a license text, fails the gate; an exception names the crate); extra recipes: `manifest-check` (part of `lint`: fails on warnings that `cargo fetch` reports about `Cargo.toml` and, if there is one, `fuzz/Cargo.toml`), `fuzz` (cargo-fuzz on every target in `fuzz/`, 20 seconds each or `just fuzz SECONDS`; without a fuzz crate it names the command that creates one), `fuzz-check` (part of `check`: format and clippy of the fuzz crate, nothing without one) and `audit` (RustSec advisories, needs the network); `features-index` regenerates the index table; `release-check TAG` compares the tag with `CHANGELOG.md` and the version of every package of the project (`cargo tree`); `dist [SYSTEM…]` builds the release archives in `dist/` (this system without an argument) and `notices TARGET FILE` writes the license notices for one of them (cargo-about, with the licenses `license-policy.txt` allows) |
| `mise.part.toml` | rust (current stable major.minor with clippy + rustfmt: without `components`, mise uses the rustup profile of the machine, which may lack them) + cargo-deny (0.x, so pinned to its minor; the exact version is in `mise.lock`) |
| `gitignore.part` | target/, dist/, coverage output |
| `CODING-STANDARDS.part.md` | Rust toolchain rules for §13 (module fragment), including the build tools |
| `files/` | Cargo.toml (as `Cargo.toml.tmpl`), src/main.rs sample with a unit test, clippy.toml, rustfmt.toml, deny.toml, the form of the license notices (`scripts/notices.hbs`) and the notice of musl (`scripts/notices-musl.txt`) |

There is no `ci.part.yml`: every host runs the same gate, `just check`.

**Standards fragments:** `rust-lang` — the language fragment with the Rust rules that
hold whatever toolchain runs the code; the module's own `fragment:rust` holds only the
rules of this toolchain.

**Signals:** `file:Cargo.toml`, `tool:rust`
— a project with one of them but another module gets this one proposed (MANIFEST
§ Detection).

## File policies (files/)

| File | Policy |
|------|--------|
| `Cargo.toml.tmpl` | seed (evolves with the project; its `[lints]` tables are start values, too) |
| `clippy.toml` | managed |
| `rustfmt.toml` | managed (only the style edition, so editors format like `cargo fmt`) |
| `deny.toml` | managed (the project's own bans and exceptions survive the three-way merge) |
| `scripts/notices.hbs` | managed (the form of the license notices `just notices` writes) |
| `scripts/notices-musl.txt` | managed (the notice of musl, the C library inside every Linux archive) |
| `src/main.rs` | seed (sample code — replace freely) |

## Instantiation notes

- `Cargo.toml.tmpl` carries the `.tmpl` suffix because GitHub's dependency graph reads
  every `Cargo.toml` in the kit repo and fails on the placeholders.
- The project name becomes the package name. Cargo rejects a name that starts with a
  digit; in that case, choose another `name` in `Cargo.toml`.
- `license` stands in the block `template:optional:license`: while the license is "TBD",
  the render leaves it out, because Cargo expects a valid SPDX expression.
- `Cargo.lock` is created by `just setup` and committed, also for libraries. The recipes
  never change it: after editing the dependencies, update it with Cargo (e.g.
  `cargo add` or `cargo update`).

## Limits

- **Windows:** `just setup`, `just test` and `just dist` have run on GitHub's Windows
  runner, in Git Bash. The full gate and fuzzing are not tested there yet; the kit tests the
  license gate with Windows paths, but not on Windows itself.
- **Intel Macs:** cargo-deny publishes no binary for them, and mise installs it only as
  one, so `mise.lock` has no entry for `macos-x64` and `lock-check` reports a gap there.
  Without cargo-deny, `just check` and `just audit` stop at `cargo deny`. Install it
  there from source, as cargo-deny describes it, in the minor version of `mise.toml`:
  `cargo install --locked cargo-deny --version '~X.Y'` (Cargo's `bin` directory must be
  on `PATH`).
- **Workspaces:** the recipes cover all members (`--workspace`), but the files are made
  for one package. For several crates, move `[lints]` to `[workspace.lints]` in the root
  `Cargo.toml` and give every member `[lints] workspace = true`; a virtual workspace also
  sets `resolver = "3"`.

## Maintenance notes

- The `rust` pin in `mise.toml` and `rust-version` in `Cargo.toml` move together. Where
  Renovate runs, it raises only the pin, so raise `rust-version` by hand. A new Rust version can bring new
  warnings; fixing them is part of the update. A published library that supports older
  Rust versions keeps a lower `rust-version` on purpose and adds a CI job with exactly
  that version.
- `mise.toml` is the only source of the toolchain. A `rust-toolchain.toml` would compete
  with it: mise sets `RUSTUP_TOOLCHAIN`, which rustup ranks above that file.
- `mise.lock` holds only the version of `rust` (rustup installs it). cargo-deny comes as a
  prebuilt binary with a checksum per platform.
- **Library projects:** replace `src/main.rs` with `src/lib.rs`; `dev` then has nothing to
  run. Before a release on crates.io, remove `publish = false` and add an `include` list,
  e.g. `include = ["/src/**", "/README.md", "/LICENSE*"]`. Without it, Cargo packs every
  file git does not ignore, `CLAUDE.md` and `features/` included; `cargo package --list`
  shows the content. Every entry starts with `/`, so it matches only at the package root
  (`README.md` alone also packs `private/README.md`), and `/LICENSE*` takes the license
  files of every license kind.
- **Fuzz crate:** `cargo fuzz init` creates it, the template ships none. Once it is there,
  detection proposes the catalog fragment `rust-fuzz` with the rules and a CI job. The
  crate is a workspace of its own, so a fuzz target never ends up in a release build, and
  the license gate, `cargo deny` and `just audit` leave it out: nothing of it ships. Its
  `fuzz/Cargo.lock` is committed and, like the other one, never changed by a recipe: after
  a change of the dependencies or the version in `Cargo.toml`, `just check` fails until
  `cargo update --workspace --manifest-path fuzz/Cargo.toml` ran.
- **cargo-fuzz** stands with its exact version in the `justfile` (`cargo_fuzz`), not in
  `mise.toml`: `mise exec` fetches it for `just fuzz` alone. A new version comes with the
  template. `just fuzz` passes `--sanitizer none`, because the sanitizers of cargo-fuzz
  need nightly. It finds panics, overflows, failed assertions and inputs that hang, but no
  memory errors in `unsafe` code.
- **cargo-about** stands with its exact version in the `justfile` (`cargo_about`), for the
  same reasons; `mise exec` fetches its prebuilt program for `just notices` alone. There is
  none for Intel Macs, where `just dist` stops with a message from mise; the workflow
  builds that archive on Apple Silicon.
- **License notices:** `just notices` hands cargo-about the SPDX names of the `allow` lines
  in `license-policy.txt`. A package with an `except` line is accepted with the licenses it
  names itself. One that names none needs a license file cargo-about recognizes, and an
  `allow` line for that license: the `except` line does not cover it. A custom name
  (`LicenseRef-…`) always fails, because there is no text for it. Macro crates are listed
  as well, although nothing of them ends up in the program. Packages of the project are
  left out while they have `publish = false`; without it, one under a license the policy
  does not allow needs an `except` line, too. cargo-about skips a foreign package with
  `publish = false` (a copy in `vendor/`, for example) the same way; `just notices` then
  fails and names it. Remove the line in that copy.
- **What is inside a program besides its packages:** the standard library, whose notices
  come from the toolchain (`share/doc/rust/COPYRIGHT-library.html`), and on Linux the C
  library musl, which those notices leave out. `scripts/notices-musl.txt` is the file
  `COPYRIGHT` of musl, unchanged below its head; compare it when Rust moves to a new musl.
- **Compiler flags in the archives:** `just dist` passes two of its own.
  `--remap-path-prefix` writes `~` instead of the home folder into the program, so the user
  name of the developer stays out. `target-feature=+crt-static` links the C library into it;
  a Windows program then needs no Visual C++ runtime on the machine of the user. Next to
  them, `rustflags` under `[build]` in `.cargo/config.toml` and the variable `RUSTFLAGS` have
  no effect; flags every build needs belong under `[target.'cfg(all())']`. Once Cargo's `trim-paths` is stable, it
  replaces the first flag.
- **Cargo features:** the license gate covers all features; clippy, rustdoc and the tests
  use the default features. A crate with features adds `--all-features` there, unless
  its features exclude each other.
- **Untrusted input** (e.g. parsers): consider `expect_used`, `panic` and
  `indexing_slicing` in `[lints.clippy]`; `clippy.toml` already allows `expect` and
  `panic!` in tests.
- **Optional, not part of the module:**
  - CI jobs that run `cargo test --workspace --locked` on macOS and Windows. They work
    only on GitHub and can cost minutes in private repositories. Check the license of
    every third-party action first.
  - Tools: `cargo-nextest` (faster, but skips doc tests: keep `cargo test --doc`),
    `cargo-insta` (snapshots), `proptest` (property tests) and `cargo-llvm-cov`
    (coverage).
