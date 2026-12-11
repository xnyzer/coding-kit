# {{PROJECT_NAME}} — Coding Standards

Binding rules for every code change. This document is the working instruction — whoever
writes or reviews code follows these rules. The language-agnostic rules below always
apply; **stack-specific rules are in the final section** (provided by the stack module).

---

## 1. Mindset

- **No workarounds.** Always fix the root cause. No `// HACK`, no `// TODO: fix later`.
- **Fix errors immediately.** Don't defer, don't ignore, don't dismiss as "pre-existing".
  Linter/diagnostic warnings count as errors.
- **Use established patterns.** Don't invent your own when a proven one exists. For
  anything security-critical (crypto, auth, session handling), use a vetted library —
  never hand-roll.
- **Code must be production-ready when first written.** No "good enough for now".
- **Simplest viable solution wins.** No over-engineering, no abstraction or extension point
  on speculation — introduce it when the second real use case arrives.
- **Write for the next maintainer.** Code is read far more often than written; the yardstick
  is whether a teammate new to this code understands it without your explanation.
- **Dead code is deleted.** No commented-out blocks, no unused imports, no unreachable paths.

---

## 2. Files & structure

- **File names:** use the stack's casing convention (see the stack section); descriptive,
  consistent.
- **Tests** live next to or mirror the code they test, following the stack's convention.
- **File length:** target under 300 lines — at 300, check whether it can be split.
  Hard limit 500. Exception: clearly delimited modules with section comments.
- **Section comments** structure large files: short, descriptive, visually set apart
  (ASCII rules). No rambling block comments.

---

## 3. Functions & methods

- **Target: under 30 lines** — a function does one thing. **Hard limit: 50 lines.**
  Exception: sequential orchestration functions up to ~80 lines.
- **Naming:** verb first — `parseConfig`, `renderGallery`. Follow the stack's casing.
- **Booleans:** `is`/`has`/`can`/`should` — `isExpired`, `hasChanges`.
- **Exported functions:** explicit return type where the language supports it.
- **Maximum 3 parameters** — beyond that, an options object/struct.

---

## 4. Naming & imports

- **Descriptive names**, no single letters except trivial loop indices. Names reveal intent.
- **No magic values** — named constants for timeouts, limits, defaults.
- **Imports grouped and ordered:** standard library, third-party, local. No unused
  imports. No wildcard imports where the language allows specificity.

---

## 5. Comments & documentation

- **Comment the "why", not the "what".** The code shows what it does; a comment earns its
  place by explaining a non-obvious reason, constraint, or trade-off — never by restating
  the code.
- **Document the public surface.** Every exported function, type, and non-obvious
  configuration field carries a doc-comment in the language's convention (JSDoc, docstring,
  GoDoc, …): purpose, parameters, and return value/units where not self-evident.
- **Language: English** for all comments, doc-comments, and identifiers. The only exception
  is user-facing text, which goes through the project's i18n/localisation layer — never
  hardcoded.

---

## 6. Control flow

- **Early returns / guard clauses** over deep nesting. Handle the error/edge case first,
  keep the happy path unindented.
- **No deeply nested conditionals or loops** (target max 2–3 levels).
- **Readable over clever.** No dense one-liners, long chains (nested comprehensions, stream
  pipelines) or nested loops that must be decoded before they can be changed — name the
  intermediate steps or extract a helper function.
- **Human-readable source, never minified.** Nothing is compressed or squeezed onto one
  line — JSON, CSS and configuration included — so a reviewer can check every change in
  the diff. Minified output comes only from the build tool and is never written or edited
  by hand.
- **Exhaustive handling** of enums/variants — no silent fall-through.

---

## 7. Error handling, resilience & concurrency

- **Typed/custom errors** with clear names. Raise in the core, handle centrally.
- **No empty catch / error-swallowing.** Never leak internal details (stack traces,
  internal paths) to users or clients.
- **Fail loud, fail early:** invalid state stops with a clear message; never continue
  with silently-wrong results. On security-relevant paths, fail **closed**.
- **No unhandled rejections/panics** on production paths.
- **Deduplicate concurrent async work.** Where shared mutable state, several independent
  async triggers, and expensive or side-effectful work meet (a token refresh, a migration,
  a cache populate, an external call), the first caller stores its in-flight promise/future
  and every concurrent caller awaits that same one — the operation never runs twice in
  parallel. Cheap idempotent reads need no such guard.
- **Completion marker last.** Set the "done" flag only after the awaited work has
  completed — never before, or concurrent readers observe a half-finished state as
  finished.

---

## 8. Secure coding & secrets

- **No hand-rolled crypto/auth.** Vetted libraries only. A project that encrypts, signs or
  manages keys itself also needs the catalog fragment `cryptography` in §13 (quantum-safe
  methods); where it is missing, `/prep-step` proposes it for the next task that touches
  cryptography.
- **Validate input at every trust boundary.** Anything from outside the process (requests,
  files, messages, upstream APIs) is parsed into typed values against an allowlist —
  accept only what is explicitly allowed, never filter with a blocklist.
- **No injection paths.** Parameterised queries only; spawn processes with an argument list,
  never a shell string built from foreign input; no dynamic code execution (`eval` and
  friends); encode output for its context (HTML, SQL, shell, logs).
- **Authorize every access, not only login.** Check server-side, on each operation, that the
  caller may act on this specific resource — never trust client-side checks or
  unguessable-looking identifiers.
- **Least privilege.** Processes, service accounts, tokens, and file permissions get only
  the rights they need — scoped narrowly and short-lived where possible.
- **Secure by default.** Fail closed and never leak internals in errors (§7); every
  boundary above is proven by negative tests (§10).
- **Never commit secrets or private identifiers** — no tokens, passwords, private keys,
  private emails, real names (people, customers, concrete projects), or deployment internals
  (IPs, hostnames, key names). Operational internals belong in `private/` (gitignored).
  gitleaks runs pre-commit; treat it as a backstop, not an excuse.
- **All secrets via config/env**; an example env file contains only placeholders and is
  always complete.
- **Config validation at startup** — missing/invalid values fail fast with a clear
  message, never silent misbehaviour.
- **No secrets in logs** (mask keys, tokens, credentials).
- **Vet every new dependency before adding it:** Is it maintained? How many packages does
  it pull in? Is its license allowed (next point)? Does it have known advisories? Would a
  few lines of your own code do? Every dependency is code you ship and keep up to date.
- **Pinned versions** instead of `latest` for images, actions, and dependencies.
  **All dependencies permissive-licensed — no GPL, AGPL or LGPL; MPL is fine.** Where the
  module has a license check, `just check` enforces this for the runtime dependencies
  against `license-policy.txt`; a deviation is a conscious decision, recorded there as an
  `except` line with its reason.

---

## 9. Configuration & observability

- **Everything configurable, nothing hardcoded:** endpoints, limits, ports, paths — via
  config/env with sane defaults.
- **Structured logging** where the project runs as a service; log level via env; relevant
  events measurable without leaking secrets.

---

## 10. Testing

- **Business logic has unit tests**, using the stack's standard test framework.
- **Negative tests are mandatory** wherever input is untrusted or a boundary is enforced:
  the invalid, the malformed, and the hostile case must be rejected — with a test proving it.
- **Never commit with red tests.** Fix pre-existing red tests anyway, or report them
  explicitly.
- `just check` (format check + lint + types + tests) must be green before any commit.
- **The fast gate runs without infrastructure.** Tests against real services (database,
  queue) run separately from `just check`, against the services instead of mocks, and
  carry their own name pattern or marker that the fast run excludes.
- **Tests are independent** of each other and of their order. Each test starts from a
  known state, established before the test, not cleaned up after it — cleanup that runs
  afterwards is skipped when a run aborts. Test data comes from factories: never fixed
  IDs, never production data.
- **A guard test is proven by sabotage, not by a green run.** A test that guards a check
  (a validation, an authorization, an exclusion) must turn red when that check is broken
  on purpose. Sabotage proves nothing with a shared, mutable fixture; with a fallback
  chain whose first link the test configuration never reaches; with an assertion on a
  substring that also occurs legitimately; with a list that stays empty for
  environmental reasons; or with layered guards that mask one another. The common
  thread: an assertion needs a setup that can break it.
- **Tests never run against a build output they did not produce themselves.** They load
  the sources or build as part of the test run — never a build output left over locally,
  which a fresh checkout and the CI do not have.
- **Test code and test helpers stay out of the shipped artifact.** Exclude them where the
  artifact is produced (compiler, bundler or build backend), not only in a packaging
  ignore list applied afterwards. Prove it: build, then look into the output.

---

## 11. Write-then-verify

- **After every edit, verify the result** — re-read the file, run the relevant check, or
  execute the affected path. Never report something as done without tool evidence.
- Applies to docs the same as to code: links resolve, referenced files exist, examples run.
- When a change spans several files, verify the **whole chain** once at the end
  (`just check` at minimum), not just the last file touched.

---

## 12. Commits, branches & pull requests

- **Conventional Commits**, English, imperative mood; justify trade-offs briefly in the
  body (`Decision: X over Y because …`).
- Body ends with `Co-Authored-By: Claude <noreply@anthropic.com>` where applicable.
<!-- template:optional:host-github -->
- **Commit email = GitHub noreply** — verify before each commit; never a private address.
<!-- /template:optional:host-github -->
<!-- template:optional:host-azure -->
- **Commit email = the address set for this project** — verify before each commit; never
  a private address.
<!-- /template:optional:host-azure -->
<!-- template:optional:host-git -->
- **Commit email = the address set for this project** — verify before each commit; never
  a private address.
<!-- /template:optional:host-git -->
- **Never auto-commit** — always wait for the owner's explicit "yes".
- **Focused commits** — one concern per commit.
<!-- template:optional:host-github -->
- **Trunk-based:** short-lived feature branches onto `main`; PRs optional for solo work
  but CI must be green either way; **squash-merge**; delete the branch after merge.
<!-- /template:optional:host-github -->
<!-- template:optional:host-azure -->
- **Trunk-based:** short-lived feature branches onto `main`; PRs optional for solo work
  but CI must be green either way; **squash-merge**; delete the branch after merge.
<!-- /template:optional:host-azure -->
<!-- template:optional:host-git -->
- **Trunk-based:** short-lived feature branches onto `main`; `just check` must be green
  before merging; **squash** each change into one commit; delete the branch after merge.
<!-- /template:optional:host-git -->

---

## 13. Stack-specific rules

Stack rules are composed here from **standards fragments** — one self-contained block per
language, toolchain or framework, each wrapped in `<!-- fragment:NAME -->` …
`<!-- /fragment:NAME -->` and appended inside the slot below. A stack module contributes the
rules of its toolchain plus the catalog fragments it declares, starting with the rules of its
language; a language used without its module brings only its language rules. Adding a
framework later appends its fragment, and nothing above this section changes. The
contract for fragments is the section "Standards fragments" of the manifest in the
coding-kit template — it is not part of this project.

<!-- module:coding-standards -->
_No stack module instantiated — this project runs docs-only. When a stack module is added
(`/choose-stack`), its fragments are appended here, each wrapped in `<!-- fragment:NAME -->`._
<!-- /module:coding-standards -->
