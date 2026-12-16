<!-- fragment:ts-node -->
### TypeScript toolchain (ts-node module)

- **Runtime:** current Node LTS via mise; `engines` in `package.json` enforces the floor.
  **ESM only** (`"type": "module"`); relative imports carry the `.js` extension (nodenext).
- **Package manager: pnpm only** (pinned via `packageManager` + mise). No npm, no yarn.
- **tsconfig is strict** (`strict` plus `noUncheckedIndexedAccess`,
  `exactOptionalPropertyTypes`, `verbatimModuleSyntax`, `noUnusedLocals/Parameters`, …).
  `tsc --noEmit` is part of `just lint`.
- **Biome** is the single formatter + linter (`biome.json`); warnings fail the gate
  (`--error-on-warnings`). It enforces the `typescript-lang` rules it can check:
  `noExplicitAny`, `noEnum` and `useConsistentTypeDefinitions` are errors, `noTsIgnore`
  comes with the recommended preset. Default exports stay unchecked — frameworks and
  config files need them.
- **Tests: vitest** with the projects `unit` and `integration` (`vitest.config.ts`):
  `just test` runs the unit tests inside `just check`, `just test-integration` the
  `*.integration.test.ts` against real services. `tsconfig.build.json` keeps test files
  and `src/test-support/` out of `dist/` as long as application code imports nothing
  from them; look into `dist/` after `just build` (§10). The rules are in the `vitest`
  fragment.
- **Lock file:** `pnpm-lock.yaml` (committed) pins exact versions. With the dependency
  update level `all` (`DEPENDENCY_UPDATES` in `.claude/template-answers`), Renovate keeps
  the dependencies fresh; with any other level, raising them is a deliberate step of the
  project.
<!-- /fragment:ts-node -->
