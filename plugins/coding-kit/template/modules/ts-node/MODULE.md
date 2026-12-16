# Module: ts-node

TypeScript on Node — senior defaults: **pnpm** (pinned via `packageManager` + mise, no
Corepack dependency), **strict tsconfig** (the `tsc --init` strict set + `nodenext` for
bundler-free Node ESM), **Biome** as formatter + linter (warnings fail the gate),
**vitest** for tests (colocated `*.test.ts`; projects `unit` and `integration`; tests and
`src/test-support/` excluded from builds via `tsconfig.build.json`). Node = current LTS
via mise; `engines` enforces the floor.

`{{CODEQL_LANGUAGES}}` → `javascript-typescript`

`{{CODEQL_BUILD_MODE}}` → `none`

## Parts

| Part | Notes |
|------|-------|
| `justfile` | replaces core justfile; `check` = Biome CI (format+lint) + `tsc --noEmit` + vitest project `unit`, then the features index, the workflow lint and the license gate; `license-check` runs the gate alone (`pnpm licenses list --prod --json`, in a workspace with `--recursive` for all its packages, which are not judged themselves → `scripts/license-check.sh`; devDependencies are not checked, so a bundled package belongs in `dependencies`; an empty list fails the gate when `pnpm-lock.yaml` has runtime dependencies); `features-index` regenerates the index table; `test-integration` runs the vitest project `integration` (outside `check`); `release-check TAG` compares the tag with `CHANGELOG.md` and the version in the root `package.json` |
| `mise.part.toml` | node (LTS major) + pnpm |
| `gitignore.part` | node_modules, dist, coverage |
| `CODING-STANDARDS.part.md` | TypeScript toolchain rules for §13 (module fragment) |
| `files/` | package.json, tsconfig(.build).json, biome.json, vitest.config.ts, src sample |

**Standards fragments:** `typescript-lang`, `vitest` — the language fragment with the
TypeScript rules that hold whatever toolchain runs the code, then the rules for the test
runner; the module's own `fragment:ts-node` holds only the rules of this toolchain.

**Signals:** `file:package.json`, `file:tsconfig.json`, `tool:node`
— a project with one of them but another module gets this one proposed (MANIFEST
§ Detection).

**Not covered:** `workspace:pnpm`, `workspace:npm`
— with a `pnpm-workspace.yaml` in the root, the license gate covers every package; Biome
covers every file; type check, tests, build and `release-check` are made for the package in
the root (MANIFEST § Detection). The key `workspaces` in `package.json` alone is not enough
for the gate: pnpm 12 writes that file from it, pnpm 11 does not. A project registers its
own recipes and configs for the other packages as `keep`.

## File policies (files/)

| File | Policy |
|------|--------|
| `package.json` | seed (scripts/deps evolve with the project; Renovate updates versions where it runs) |
| `tsconfig.json`, `tsconfig.build.json` | managed |
| `biome.json` | managed |
| `vitest.config.ts` | managed |
| `src/index.ts`, `src/index.test.ts` | seed (sample code — replace freely) |

## Maintenance notes

- Exact dependency versions in `package.json` and the `packageManager` pin are refreshed
  by Renovate where it runs (dependency update level `all`); the mise majors track the
  current LTS (bump deliberately on LTS change).
- `biome ci --error-on-warnings` enforces zero-warning policy; if a Biome major changes
  flags, `/update-conventions` carries the fix.
- `biome.json` keeps Biome on code: `files.includes` excludes Markdown and YAML. Newer
  Biome versions format both, but the template's docs, workflows and `pnpm-lock.yaml` are
  not written in Biome's style. An exclusion pattern works with every Biome 2 release; a
  `markdown` or `yaml` section would be refused by versions that predate them.
- `biome.json` turns on the `typescript-lang` rules Biome can check: `noEnum` and
  `useConsistentTypeDefinitions` (`noTsIgnore` is in the recommended preset). Their
  reason stands in the fragment. `noDefaultExport` stays off: Next.js pages and layouts
  and tool config files such as `vitest.config.ts` need a default export, Biome's `next`
  domain does not exempt them, and a list of exceptions per framework would go stale.
  The fix of `useConsistentTypeDefinitions` counts as unsafe, so `just format` does not
  apply it; `pnpm exec biome check --write --unsafe` does.
- `biome.json` resolves its `$schema` from `node_modules/@biomejs/biome` instead of a
  versioned biomejs.dev URL — the schema then always matches the installed CLI and cannot
  drift out of sync when the dependency is bumped (by Renovate or by hand).
- The seed sources carry no quote-style override, so they must match Biome's defaults
  (double quotes). Any change to `files/**/*.ts` runs through `biome check --write` before
  it lands, otherwise a fresh project starts with a red `just check`.
- `tsconfig.json` names `"types": ["node"]`: since TypeScript 6 the option defaults to
  `[]`, and without it `tsc` knows neither `process` nor `node:fs`. The sample code uses
  no Node API, so only a project's first such import would show it.
- `vitest.config.ts` splits the tests by name, the rules stand in the `vitest` fragment:
  `unit` drops `**/*.integration.test.ts` through `exclude`, which replaces vitest's
  default list and therefore starts with `configDefaults.exclude`. `integration` runs
  its files one after another (`fileParallelism: false`), because they share the
  services and a reset in one file would hit a test in another. The template ships no
  setup file for `integration`, because it does not know the services; a project adds
  its own with a `setupFiles` line there — an added line, which the three-way merge
  keeps. The scripts `test` and `test:integration` in the seed `package.json` mirror the
  two recipes.
- `tsconfig.build.json` excludes test files and `src/test-support/` for packaging:
  whatever `tsc` writes into `dist/` ships with it, and the package lists (`files`,
  `.npmignore`) filter only by path. A helper that application code imports is compiled
  anyway — the exclusion covers only files nothing imports.
- The `dev` recipe is a documented placeholder — projects wire their own entrypoint.
- **Publishing to npm:** `package.json` starts as `private`. A `files` list names the
  license files exactly, e.g. `"files": ["dist", "LICENSE-MIT", "LICENSE-APACHE"]` for
  the dual license: npm and pnpm add only `LICENSE` and `LICENSE.*` by themselves, and a
  pattern such as `LICENSE-*` also packs `license-policy.txt` with pnpm. Without a
  `files` list, every file the ignore rules let through is packed.
