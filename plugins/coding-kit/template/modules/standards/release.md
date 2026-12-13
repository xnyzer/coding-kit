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
<!-- /fragment:release -->
