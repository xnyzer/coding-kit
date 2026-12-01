<!-- fragment:rust-lang -->
### Rust

Rules for all Rust code in the project, whatever toolchain runs it.

- **Formatting & lints:** rustfmt style; clippy clean — warnings are errors (§1).
- **Naming:** Rust conventions — `snake_case` for functions, modules and variables,
  `UpperCamelCase` for types and traits, `SCREAMING_SNAKE_CASE` for constants;
  conversions named `as_` (cheap view), `to_` (costly copy), `into_` (consumes self);
  getters without `get_`. The intent rules (§3) still apply.
- **Errors:** a fallible function returns `Result` and propagates with `?`. A library
  defines its own error types (typically with `thiserror`): `std::error::Error + Send +
  Sync + 'static`, `#[non_exhaustive]` when public, a short technical `Display` (lower
  case, no trailing period) for logs. It never returns ready-made user text — the program
  turns error variants into messages (§5 i18n) and exit codes. A program may add context
  on the way up (typically `anyhow`, one such type per program) and reports in `main`,
  which returns `Result` or `ExitCode`. Never discard a `Result`; `let _ =` only with a
  comment why.
- **Panics mean bugs:** expected failures (input, I/O, configuration) are errors, never
  panics. No `unwrap()` outside tests; `expect("…")` only where a failure would be a
  programming error, and its message states the broken invariant. No
  `todo!`/`unimplemented!` on production paths; no panic in `Drop`.
- **Untrusted input** (files, network, arguments) never panics: `get()` instead of
  indexing, `checked_*`/`saturating_*` arithmetic on sizes and offsets, `try_from`
  instead of lossy `as` casts, explicit limits on lengths, counts and recursion depth.
- **Types over primitives:** newtypes for units and identifiers, enums instead of
  string or boolean flags; parse input into typed values at the boundary (§8).
- **`unsafe`:** none by default (`unsafe_code = "forbid"`). Where an ADR allows it, the
  level becomes `deny` (`forbid` accepts no exceptions), and each use gets an
  `#[expect(unsafe_code, reason = "…")]`: the smallest possible block behind a safe
  interface, a `// SAFETY:` comment on each block that says why the invariants hold, and
  a `# Safety` section on each `unsafe fn`. Test it with Miri where possible (it needs
  nightly, so it runs outside the gate).
- **Public API:** every public item has a `///` doc comment — a one-line summary first,
  then `# Errors`, `# Panics`, `# Safety` where they apply, and in a library an example
  that runs as a doctest (using `?`, not `unwrap()`); the crate root has `//!` docs. Public types
  implement `Debug` (and `Clone`, `PartialEq`, `Default` where they make sense); fields
  stay private; types that may grow are `#[non_exhaustive]`.
- **Ownership:** take borrowed parameters (`&str`, `&[T]`, `impl AsRef<Path>`), return
  owned values; no `clone()` just to quiet the borrow checker; no `static mut` — shared
  globals via `OnceLock`/`LazyLock`.
- **Concurrency:** share through channels or short-held locks; scoped threads for
  fork-join work; no blocking calls inside async code.
- **Output:** a library never prints — it returns values and errors and logs through a
  facade (`log` or `tracing`); only the program writes to stdout and stderr.
- **Safe calls (core §8):** `Command::new(program).args([...])`, never `sh -c` with
  foreign input; paths through `Path`/`PathBuf`, never string concatenation; `OsStr` where
  a file name need not be UTF-8.
- **Tests:** unit tests in `#[cfg(test)] mod tests` beside the code, integration tests in
  `tests/` against the public API; negative tests for every boundary (§10); property
  tests for parsers and conversions.
- **Dependencies:** few and justified — a short comment in `Cargo.toml` says why when it
  is not obvious; `default-features = false` plus only the features in use; crates.io
  only; permissive licenses (§8); `Cargo.lock` committed.
<!-- /fragment:rust-lang -->
