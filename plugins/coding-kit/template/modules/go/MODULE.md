# Module: go

Go — distilled from a production Go service gold standard: **gofmt/goimports/gci** mandatory
(via `golangci-lint fmt`), **go vet + golangci-lint** (v2 config, `standard` linter set),
**tests with `-race`**, and a **license gate** inside `just check`, so every host and
every machine runs it: `go-licenses report` lists the libraries, and the core script
`scripts/license-check.sh` judges them against `license-policy.txt` (no GPL/AGPL/LGPL,
MPL allowed). Go version = current stable via mise + `go.mod` directive.

`{{CODEQL_LANGUAGES}}` → `go`

`{{CODEQL_BUILD_MODE}}` → `autobuild` — CodeQL has no `none` mode for Go; autobuild
builds the code and fetches the Go version that the `go` line of `go.mod` names.

## Parts

| Part | Notes |
|------|-------|
| `justfile` | replaces core justfile; `check` = features index + workflow lint + fmt-check + vet + golangci-lint + build + test -race + license gate; `license-check` runs the gate alone (`go-licenses report` without the project's own module → `scripts/license-check.sh`; an exception names the library path); `features-index` regenerates the index table; `release-check TAG` compares the tag with `CHANGELOG.md` only: a Go module names its version nowhere else |
| `mise.part.toml` | go (current major.minor) + golangci-lint + go-licenses v2 (Go backend, major only — the exact version is in `mise.lock`) |
| `gitignore.part` | bin, dist, coverage.out |
| `CODING-STANDARDS.part.md` | Go toolchain rules for §13 (module fragment) |
| `files/` | go.mod (as `go.mod.tmpl`), main.go + test sample, .golangci.yml |

**Standards fragments:** `go-lang` — the language fragment with the Go rules that hold
whatever toolchain runs the code; the module's own `fragment:go` holds only the rules of
this toolchain.

**Signals:** `file:go.mod`, `tool:go`
— a project with one of them but another module gets this one proposed (MANIFEST
§ Detection).

## File policies (files/)

| File | Policy |
|------|--------|
| `go.mod.tmpl` | seed (module path + go directive evolve with the project) |
| `.golangci.yml` | managed |
| `main.go`, `main_test.go` | seed (sample code — replace freely) |

## Maintenance notes

- The `go` directive in `go.mod` and the mise pin move together — bump deliberately on new
  Go releases (Renovate proposes both).
- `.golangci.yml` runs goimports and gci side by side: goimports adds missing imports and
  removes unused ones, gci enforces the three import groups. gci reads the module path from
  `go.mod`, so golangci-lint stops with an error when it starts outside of the Go module.
  The recipes start in the project root; a project with `go.mod` only in a subfolder runs
  golangci-lint there, for `just format` too.
- Library projects: replace `main.go` with a package; the recipes are path-agnostic
  (`./...`).
