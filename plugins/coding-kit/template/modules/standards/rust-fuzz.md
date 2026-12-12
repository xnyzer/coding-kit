<!-- fragment:rust-fuzz -->
### Fuzzing (cargo-fuzz)

Fuzzing feeds a parser random input and keeps every input that reaches new code. It finds
the panics, overflows and endless loops nobody wrote a test for.

- **One target per parser of untrusted input** (files, network, arguments). A target only
  hands the bytes to the parser and ignores the result: an error is a correct answer, a
  panic is a finding.
- **The parser lives in a library** (`src/lib.rs`), next to a thin `main.rs`. A fuzz
  target cannot use a program: Cargo only warns about the dependency, then the target does
  not compile.
- **Create the fuzz crate with the command `just fuzz` prints** (`cargo fuzz init
  --fuzzing-workspace=true`), in the root folder of the project. It makes `fuzz/` a
  workspace of its own, so nothing of it ships. In a workspace without a package in its
  root, correct the dependency in `fuzz/Cargo.toml` afterwards: the command picks one
  crate and writes `path = ".."` instead of the folder of that crate.
- **Commit** `fuzz/Cargo.toml`, `fuzz/Cargo.lock`, the targets and the seeds. The
  `fuzz/.gitignore` the command creates leaves out the rest.
- **Seeds** are small valid inputs in `fuzz/seeds/<target>/`; they bring the fuzzer past
  the first checks of the format. They are made up, never real data (§10). A seed is
  bytes, not text. The line `seeds/** -text` in `fuzz/.gitattributes` keeps git from
  changing it, and this block in `fuzz/.editorconfig` switches off the rules of the
  project for editors (`unset`, because `insert_final_newline = false` would remove a
  line break at the end):

  ```ini
  [seeds/**]
  charset = unset
  end_of_line = unset
  insert_final_newline = unset
  trim_trailing_whitespace = unset
  ```
- **A finding becomes a test before it is fixed.** The output shows the input as Base64;
  `base64 -d` turns it back into the file. Make it a regression test of the parser, see it
  fail, then fix the parser.
- **Run a new target locally first, and longer** (`just fuzz 600`). The CI fuzzes for a
  few seconds after every push to `main`, and in a public repository everybody can read
  its log, including the input that crashes the parser.
- **Memory errors need a run by hand.** `just fuzz` uses stable Rust without a sanitizer
  and misses a read past the end of a buffer. When the parser, or a library it hands the
  input to, contains `unsafe` code, run the target on nightly, which checks memory with
  AddressSanitizer. Take the tool from `cargo_fuzz` in the justfile, run `just fuzz` once
  before (it creates the corpus folder), leave out the seeds folder if there is none, and
  stop with Ctrl+C:

  ```sh
  mise exec rust@nightly 'cargo:cargo-fuzz@<version>' -- \
    cargo fuzz run <target> fuzz/corpus/<target> fuzz/seeds/<target>
  ```
- **`just fuzz` comes with the rust module.** A project that uses Rust without the module
  writes the recipe itself; until then the job `fuzz` in the CI fails.
<!-- /fragment:rust-fuzz -->
