<!-- fragment:release -->
### Releases

A pushed tag `vX.Y.Z` publishes a release: the workflow `release.yml` checks the tagged
commit and creates the release on GitHub with the text of `CHANGELOG.md`. A pushed tag is
never moved, and a published release is never replaced, so find mistakes before the tag.

- **`CHANGELOG.md` speaks to the users** of the project: what changes for them and what
  they have to do, in the language of the README. It is no list of commits. The newest
  version stands at the top, its heading has exactly this form:

  ```markdown
  # Changelog

  ## [Unreleased]

  ## [1.2.0] - 2026-01-31

  ### Added

  - Export as CSV.
  ```
- **Write the entry with the change.** A change users notice adds its line below
  `[Unreleased]` in the same commit; nobody remembers it on the day of the release.
- **Version numbers** follow Semantic Versioning: a breaking change raises the first
  number, a new feature the second, a fix the third. A suffix such as `-rc.1` starts no
  release.
- **Before the tag:**
  1. Turn `[Unreleased]` into the heading of the version, with the date, and raise the
     version of the project where a file names it (`Cargo.toml`, `pyproject.toml`,
     `package.json`), together with its lock file.
  2. Run `just check` and `just release-check vX.Y.Z`. Both must be green.
  3. Commit, push, and wait until the CI is green.
- **The tag:** `git tag -a vX.Y.Z -m "vX.Y.Z"`, then `git push origin vX.Y.Z`.
- **A failed run publishes nothing, but the tag stays.** When the reason lies outside of
  the code (a service was down), run the failed jobs again or start the workflow by hand
  with the tag. When it lies in the code, fix it and release the next patch version; its
  section in `CHANGELOG.md` takes over the text of the failed one.
- **A broken release** is fixed by the next patch version.
- **Only the job `publish` may write**, and it runs no code of the project or of its
  dependencies. Keep it so when you extend the workflow.
- **Users can verify** what they downloaded, as long as releases are immutable (the
  repository protection in `CONTRIBUTING.md`). Say so in the README:
  `gh release verify-asset vX.Y.Z <file> -R <owner>/<repository>` checks a file of the
  release, `gh release verify vX.Y.Z -R <owner>/<repository>` the release itself.
- **A private repository pays for each job**, and a minute on macOS costs about ten times
  a minute on Linux.
- **Without GitHub** there is no workflow. The steps up to the tag are the same;
  `sh scripts/release.sh notes vX.Y.Z` prints the text for a release made by hand.
<!-- template:optional:archives -->

**Archives.** `just dist` packs the programs for the system it runs on, together with the
license notices of everything inside them. On GitHub the workflow does that for five
systems, after `just test` on each of them, and adds the archives to the release. Their
names hold no version, so the README can link to the newest one:
`https://github.com/<owner>/<repository>/releases/latest/download/<archive>`.

- **Run `just dist` before the first tag** and whenever a dependency changes. It stops at a
  package whose license is missing or not allowed (`license-policy.txt`).
- **Read the license notices once.** For a Rust package that brings no license file, they
  hold the standard text of its license, without the name of the author. Where that name
  matters, ask the author to add the file. In Go, a module without one stops the build.
- **A system the project does not support:** delete it in the job `build` of
  `release.yml`. Updates of the template leave it out, too.
- **Rust with C code in a dependency:** the Linux archives then need a C compiler for musl;
  without it the build names `musl-gcc`. Add this step before `just dist`:

  ```yaml
      - if: runner.os == 'Linux'
        run: sudo apt-get update && sudo apt-get install -y musl-tools
  ```
- **Go with C code:** the archives are built without C, so that they run everywhere. A
  program or a dependency that needs C then stops the build, or fails only when it runs,
  although `just test` passes. Start a packed program once before the first release. If
  the project cannot do without C, set `CGO_ENABLED: 1` as `env` of the job `build`; the
  Linux program then needs the C library of the distribution it was built on.
- **The programs are not signed.** macOS blocks one that a browser has downloaded, Windows
  warns about it. Tell the users in the README: verify the file first (see above), then run
  `xattr -d com.apple.quarantine <program>` on macOS, or choose "More info" and "Run
  anyway" on Windows.
- **Your user name stays out of the programs.** Compilers write the paths of the sources into
  them; `just dist` removes the path of your home folder. C code in a dependency of a Rust
  program can still hold it. Before you publish an archive from your own machine, search
  for the name: `grep -a -c "<user name>" <program>` must print 0.
<!-- /template:optional:archives -->
<!-- /fragment:release -->
