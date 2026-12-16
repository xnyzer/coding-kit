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
| `justfile` | replaces core justfile; `check` = features index + workflow lint + fmt-check + vet + golangci-lint + build + test -race + license gate; `license-check` runs the gate alone (`go-licenses report` for every module of the project, several with `go.work`, without these modules themselves → `scripts/license-check.sh`; an exception names the library path; an empty list fails the gate when the code imports modules); `features-index` regenerates the index table; `release-check TAG` compares the tag with `CHANGELOG.md` only: a Go module names its version nowhere else; `dist [SYSTEM…]` builds the release archives in `dist/` (this system without an argument) and `notices TARGET FILE` writes the license notices for one of them (`scripts/notices.sh`) |
| `mise.part.toml` | go (current major.minor) + golangci-lint + go-licenses v2 (Go backend, major only — the exact version is in `mise.lock`) |
| `gitignore.part` | bin, dist, coverage.out |
| `CODING-STANDARDS.part.md` | Go toolchain rules for §13 (module fragment) |
| `files/` | go.mod (as `go.mod.tmpl`), main.go + test sample, .golangci.yml, the script for the license notices (`scripts/notices.sh`) |

**Standards fragments:** `go-lang` — the language fragment with the Go rules that hold
whatever toolchain runs the code; the module's own `fragment:go` holds only the rules of
this toolchain.

**Signals:** `file:go.mod`, `tool:go`
— a project with one of them but another module gets this one proposed (MANIFEST
§ Detection).

**Not covered:** `workspace:go`
— with a `go.work` in the root, the license gate covers every module; gofmt covers every
file; all other recipes are made for the module in the root (MANIFEST § Detection). A project registers its
own recipes and configs for the others as `keep`.

## File policies (files/)

| File | Policy |
|------|--------|
| `go.mod.tmpl` | seed (module path + go directive evolve with the project) |
| `.golangci.yml` | managed |
| `scripts/notices.sh` | managed (collects the license notices for `just notices`) |
| `main.go`, `main_test.go` | seed (sample code — replace freely) |

## Maintenance notes

- The `go` directive in `go.mod` and the mise pin move together — bump deliberately on new
  Go releases (where Renovate runs, it proposes both).
- `.golangci.yml` runs goimports and gci side by side: goimports adds missing imports and
  removes unused ones, gci enforces the three import groups. gci reads the module path from
  `go.mod`, so golangci-lint stops with an error when it starts outside of the Go module.
  The recipes start in the project root; a project with `go.mod` only in a subfolder runs
  golangci-lint there, for `just format` too.
- Library projects: replace `main.go` with a package; the recipes are path-agnostic
  (`./...`).
- **Release archives:** `just dist` builds with `CGO_ENABLED=0` unless the environment says
  otherwise, so every machine builds all systems and a Linux program runs on every
  distribution. `-trimpath` keeps the paths of the machine out of the program. The recipe
  stops where Go would silently leave a program out: when one consists of C code
  (`import "C"`) while C is off, and when two have the same name. A program that only some
  systems have gets archives for those.
- **License notices:** `just notices` first runs the license gate for the system of the
  archive: a program for Windows can contain modules that `just check` on Linux has not
  seen. Then it collects the license and notice files of every module itself, because
  `go-licenses` knows only one file for each package. An `except` line in
  `license-policy.txt` lets a package pass; its module still needs a license file, and a
  README that names the license is none.
