<!-- fragment:vitest -->
### Vitest

- **Two projects, split by name.** Unit tests are `*.test.ts` next to the code; tests
  against real services (§10) are `*.integration.test.ts`. `vitest.config.ts` defines
  the projects `unit` and `integration`. `unit` takes every `*.test.ts` and drops the
  integration tests through `exclude` — a negation, not a list of folders, so a new
  folder is never missed. `exclude` replaces vitest's default list, so it starts with
  `...configDefaults.exclude`.
- **Always name the project.** `just test` runs `vitest run --project unit`,
  `just test-integration` runs `vitest run --project integration`. A bare `vitest run`
  starts every project, and the gate would then need the services.
- **Tests against real services run one file after another** — `fileParallelism: false`
  in the project `integration`. The files share the services, and a file that resets
  the database would wipe the data of a test running in another file. Parallel only
  with a database of its own per worker.
- **Check the environment before any test.** The project `integration` gets a setup
  file in `src/test-support/`, listed under `setupFiles`, that checks the variables the
  tests need before a test file imports application code. It throws an error that says
  what is missing and what to do — e.g.
  `throw new Error("DATABASE_URL is missing: start the test services first")` — and
  never calls `process.exit`: in a `globalSetup` file an exit ends the run without a
  report.
- **Test helpers live in `src/test-support/`** — factories, setup files, fakes. The
  build excludes the folder, so the helpers never ship. Application code never imports
  from it: the compiler builds an imported helper into the output anyway. After
  `just build`, the output holds neither test files nor helpers (§10).
- **CI for the tests against real services** is the project's own job: start the
  services, wait until they accept connections, set the variables, then run
  `just test-integration`. The template ships no such job, because it does not know the
  services.
<!-- /fragment:vitest -->
