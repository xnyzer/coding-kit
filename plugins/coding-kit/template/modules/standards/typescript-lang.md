<!-- fragment:typescript-lang -->
### TypeScript

Rules for all TypeScript code in the project, whatever toolchain runs it.

- **Strict types:** the compiler runs strict; never weaken it per file — fix the types.
- **No `any`** — use `unknown` and narrow.
- **No `enum` of your own** — declare a union of literals
  (`type Status = "open" | "closed"`) or an `as const` object with a type derived from
  it. Node runs a `.ts` file by stripping its types and refuses an `enum`, which needs
  generated code; the alternatives need none and are just as safe. Using an `enum` from
  a library, or a `declare enum` that describes foreign code, is fine.
- **`interface` for object shapes, `type` for unions and compositions**
  (`type Admin = User & { role: "admin" }`, mapped types) — every object shape is
  declared the same way.
- **Never `@ts-ignore`;** `@ts-expect-error` only with its reason in the same comment
  (`// @ts-expect-error: <why>`). It fails as soon as the error it silences is gone,
  while `@ts-ignore` also hides every error that comes later.
- **Named exports only** — no default export, except where a framework or tool requires
  one (pages and layouts, config files such as `*.config.ts`). A named export has the
  same name wherever it is imported, so search and rename find every use.
- **Safe calls (core §8):** `execFile`/`spawn` with an argument array, never `exec` with a
  string built from foreign input; no `eval`/`new Function`.
- **Naming:** camelCase for values/functions, PascalCase for types/classes,
  kebab-case file names.
- **Dependencies:** pinned in a committed lock file; permissive licenses only (§8).
<!-- /fragment:typescript-lang -->
