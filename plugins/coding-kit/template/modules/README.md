# modules/

Per-stack additions, instantiated by `/new-project` (or retrofitted by `/choose-stack`).
The module contract — which parts exist and how each is applied — is defined in
[`MANIFEST.md`](../MANIFEST.md) (§ Module contract). Ongoing updates of instantiated
modules are handled by `/update-conventions`, not by `/choose-stack`.

| Module | Status | Toolchain |
|--------|--------|-----------|
| `docs-only` | full (default) | none — core defaults |
| `ts-node` | full | Node LTS + pnpm + TypeScript strict + Biome + vitest |
| `python` | full | current Python + uv + ruff + pyright + pytest |
| `go` | full | current Go + gofmt/goimports/gci + golangci-lint + go-licenses |
| `rust` | full | current Rust + Cargo + rustfmt + clippy + cargo-deny |
| `swift-ios` | stub — documented, not implemented | — |
| `java` | stub — documented, not implemented | — |

A full module names the signals that point to it on a `Signals:` line in its `MODULE.md`,
so detection can propose it to projects that use the language without it (MANIFEST
§ Detection); stubs carry no line and are never proposed. A `Not covered:` line names the
workspaces it has no recipes for.

`standards/` is not a stack module but the cross-cutting catalog of reusable
CODING-STANDARDS fragments a module declares or a project pulls — see
[`standards/README.md`](standards/README.md).

A module is additive by design: its files live in its own folder. It touches `core/` only
where its language needs something every project shares, such as its indentation in
`.editorconfig` or the license texts its packages use.
