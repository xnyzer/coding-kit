# Module: docs-only

The default when no stack is chosen (`/new-project` → stack "open"). Provides **nothing**
— the project runs on the core defaults: the core `justfile` (no-op recipes that succeed;
`check` runs only the features index check and the workflow lint, `release-check` compares
a tag with `CHANGELOG.md`), core `mise.toml` (just/lefthook/gitleaks, on host `github`
also actionlint/shellcheck), core CI.

Intended for: documentation projects, specs, decision records, or projects whose stack is
decided later (`/choose-stack` retrofits a real module without touching `core/` files
beyond the documented merge points).

No `{{CODEQL_LANGUAGES}}`: `/new-project` removes the CodeQL workflow for docs-only
projects regardless of visibility.

**Signals:** (none) — nothing in a project points to docs-only; it is what a project
has without a stack (MANIFEST § Detection).
