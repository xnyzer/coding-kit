<!-- fragment:go -->
### Go toolchain (go module)

- **Go version:** pinned via mise + the `go.mod` directive (they move together). No `latest`.
- **Formatting:** `just format` runs gofmt/goimports/gci; `just check` fails on a diff. gci
  enforces the import groups (§4) and takes the project's own packages from `go.mod`.
- **Linting:** `golangci-lint` clean (v2, `standard` set — errcheck, govet, ineffassign,
  staticcheck, unused).
- **License gate:** `just check` runs `go-licenses` (also alone: `just license-check`) and
  enforces the permissive licenses (§8).
- **Release archives:** `just dist` builds every program of the project for one or more
  systems, without C code (`CGO_ENABLED=0`), and packs it with the license notices of its
  modules. Every machine builds all systems. The fragment `release` says how the archives
  get into a release.
<!-- /fragment:go -->
