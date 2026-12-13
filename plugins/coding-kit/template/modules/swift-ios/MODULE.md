# Module: swift-ios (stub — documented, not implemented)

Planned scope for a future Swift/iOS module. Nothing here is instantiated yet;
`/choose-stack` lists it as "planned".

## Intended shape

- **Toolchain:** Xcode (managed outside mise — document the required version in the
  project README), SwiftFormat + SwiftLint via mise/Homebrew.
- **Recipes:** `setup` (resolve SPM packages, lefthook install), `test`
  (`xcodebuild test` on a simulator destination), `lint` (SwiftLint), `format`
  (SwiftFormat), `check` (features index + workflow lint + format-check + lint + test),
  `build` (`xcodebuild build`), `dev` (open in Xcode), `features-index` and `bump-tools`
  (as in core), `release-check` (with the version of the Xcode project).
- **Structure:** SPM package or Xcode project; tests via XCTest/Swift Testing.
- **CI:** requires a macOS runner (`runs-on: macos-*`) — the module's `ci.part.yml` will
  add a separate job rather than extending the ubuntu job.
- **CodeQL:** `{{CODEQL_LANGUAGES}}` → `swift`; `{{CODEQL_BUILD_MODE}}` → `autobuild`
  (CodeQL has no `none` for Swift; it builds with Xcode, on macOS only).

## Open questions (resolve when building the module)

- [ ] SwiftFormat vs. swift-format (apple) — pick one, verify current state.
- [ ] Simulator destination pinning strategy for reproducible `just test`.
- [ ] Signing/profile handling for CI builds (likely out of scope for `check`).
- [ ] CodeQL runner: the core `codeql.yml` runs on `ubuntu-latest`, CodeQL for Swift
  needs a macOS runner — e.g. a placeholder for the runner, set by the module.
