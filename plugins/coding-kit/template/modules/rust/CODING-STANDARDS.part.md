<!-- fragment:rust -->
### Rust toolchain (rust module)

- **Toolchain:** current stable Rust via mise, with clippy and rustfmt. `mise.toml` is the
  only source of the version (no `rust-toolchain.toml`); `rust-version` in `Cargo.toml`
  moves together with the pin. No nightly in the gate.
- **Build tools:** Rust needs a linker, which mise does not install. macOS: the Xcode
  Command Line Tools (`xcode-select --install`). Linux: GCC or Clang (on Debian and
  Ubuntu: `build-essential`). Windows: the Visual Studio Build Tools with the workload
  "Desktop development with C++".
- **Cargo only** for building, testing and running — through the `just` recipes, which
  pass `--locked`; `Cargo.lock` is committed, also for libraries.
- **Formatting:** rustfmt default style (`rustfmt.toml` only sets the style edition);
  `just check` fails on a diff.
- **Lint gate:** clippy over all targets, plus rustdoc. Every lint warning fails, also
  Cargo's own such as an unused dependency (`CARGO_BUILD_WARNINGS=deny`; `-D warnings`
  would miss Cargo's lints). Warnings about `Cargo.toml` fail, too: a misspelled table
  can switch checks off. The levels live in the `[lints]` tables of `Cargo.toml`:
  clippy's `pedantic` group without a few noisy lints, single restriction picks (among
  them `unwrap_used`, `print_stdout`/`print_stderr` and
  `allow_attributes_without_reason`), docs for every public item, and `unsafe_code`
  forbidden.
- **Deviations** from a lint: `#[expect(lint, reason = "…")]` at the narrowest scope,
  never a bare `#[allow]`. The program's own output is such a deviation: one place writes
  to stdout/stderr and says so. A change for the whole project gets a row in the Rules
  table of `.claude/convention-overrides.md`.
- **Tests:** `cargo test --workspace` runs unit tests (`#[cfg(test)] mod tests` beside the
  code), integration tests (`tests/`) and doc examples.
- **Fuzzing:** a parser that reads untrusted input (files, network) gets a fuzz target in
  `fuzz/`: random input finds the panics nobody wrote a test for. `just fuzz` runs the
  targets on the project's stable Rust; without a fuzz crate it names the command that
  creates one. `just check` checks the format and the lints of the fuzz crate, but does not
  fuzz.
- **Supply chain:** `just check` runs the license gate (§8; also alone:
  `just license-check`) and `cargo deny check bans sources` (crates.io only, no wildcard
  versions, the project's banned crates). `just audit` checks the RustSec advisories; it
  needs the network.
- **Release archives:** `just dist` builds every program of the project for one or more
  systems and packs it with the license notices of its packages. Linux programs are linked
  statically (musl) and run on every distribution. macOS builds both of its systems, any
  other machine only its own. The recipe needs the network; the fragment `release` says
  how the archives get into a release.
<!-- /fragment:rust -->
