# MANIFEST

`manifest-format: 2`

The contract between this template and the coding-kit skills (`/new-project`,
`/update-conventions`, `/choose-stack`). Template and skills ship together in the
coding-kit plugin and share its version (`version` in the plugin's
`.claude-plugin/plugin.json`); the skills check the **manifest format version** above.

## Placeholders

Only these tokens may appear in template content. Placeholders are UPPERCASE with
underscores, wrapped in `{{…}}` (GitHub Actions' `${{ github.* }}` expressions are
lowercase and therefore never collide).

| Token | Meaning | Resolved from |
|-------|---------|---------------|
| `{{PROJECT_NAME}}` | Repository/project name | `/new-project` input (or `/name-it`) |
| `{{PROJECT_NAME_SNAKE}}` | Name with `-` → `_` (Python packages, Go idents) | derived |
| `{{PROJECT_DESCRIPTION}}` | One-line short-info | `/new-project` step 0 |
| `{{OWNER}}` | GitHub login | `gh api user --jq .login` |
| `{{YEAR}}` | Current year | runtime |
| `{{GROUP_ID}}` | Graphiti group id | defaults to project name |
| `{{LANG_LIVING_DOCS}}` | Language of living docs (feature files and their index, § Features) | `/new-project` language preset (default: English) |
| `{{LANG_CLAUDE_MD}}` | Language of CLAUDE.md prose | `/new-project` language preset (default: English) |
| `{{LANG_COMMENTS}}` | Language of code comments & docstrings | `/new-project` language preset (default: English) |
| `{{LANG_COMMITS}}` | Language of commit-message prose (Conventional tokens stay English) | `/new-project` language preset (default: English) |
| `{{LANG_README}}` | Language of README & public docs | `/new-project` language preset (default: English) |
| `{{LICENSE_SPDX}}` | Chosen license SPDX id | `/choose-license` ("TBD" allowed) |
| `{{GO_MODULE}}` | Go module path: `github.com/<OWNER>/<PROJECT_NAME>` on GitHub, the bare `<PROJECT_NAME>` on `azure` and `git` | derived from `HOST`, `OWNER`, `PROJECT_NAME` |
| `{{CODEQL_LANGUAGES}}` | CodeQL language for the module | stack module (`javascript-typescript`, `python`, `go`, `rust`; planned: `java-kotlin`, `swift`) |
| `{{CODEQL_BUILD_MODE}}` | CodeQL build mode for that language — one CodeQL supports for it | stack module (`none` for `javascript-typescript`, `python`, `rust`; `autobuild` for `go`) |
| `{{TEMPLATE_VERSION}}` | Plugin version at instantiation | `version` in the plugin's `.claude-plugin/plugin.json` |

**Escaping:** in a target ending in `.toml`, `.json` or `.py` (without a `.tmpl` suffix),
the render puts a backslash before every backslash and double quote of a value, so a
description such as `Say "hi"` reads back unchanged. In these files a placeholder
therefore stands only inside a double-quoted string, or its value has neither of these
characters (e.g. `{{PROJECT_NAME_SNAKE}}` in an import). Every other target, the target
paths and the global rules get the value as it is.

## Answers

`.claude/template-answers` in a project records the values it was instantiated with, so
the template can be rendered again without guessing. `/new-project` writes it; a skill
that changes one of these values updates it in the same step.

Format: one `KEY=value` per line; lines starting with `#` are comments. The value is
everything after the first `=`, trimmed and taken literally (no quoting, no expansion);
it must not contain a tab or `{{`.

| Key | Value |
|-----|-------|
| `PROJECT_NAME`, `PROJECT_DESCRIPTION`, `OWNER`, `YEAR`, `GROUP_ID`, `LANG_LIVING_DOCS`, `LANG_CLAUDE_MD`, `LANG_COMMENTS`, `LANG_COMMITS`, `LANG_README`, `LICENSE_SPDX` | the placeholder of the same name (§ Placeholders); a key no rendered file needs may be left out |
| `MODULE` | the stack module (`docs-only` without a stack) — required |
| `VISIBILITY` | `public` or `private`; decides the public-only targets — required. Always `private` on `azure`: Azure DevOps has no public projects, and the render refuses `public` there |
| `HOST` | the project's git host, a name from § Hosts; decides the host targets (§ Policies) and the host blocks. Projects from before it lack the key and render as `github`; `template-sync.sh host` suggests a value from the remote |
| `DEPENDENCY_UPDATES` | how the project's dependencies are kept up to date — one of the levels `none`, `alerts`, `security`, `all` (§ Hosts, Dependency updates) that its host offers; decides `renovate.json` (§ Policies `updates:LEVEL`). Missing or empty: `all` where the host offers it, else `none` — so projects from before the key render as they did. A value that is no level, or one the host does not offer, stops the render |
| `OPTIONAL` | the `template:optional` blocks the project keeps by choice, comma-separated (e.g. `graphiti`; `repo-protection` for the repository protection of § Hosts, with its exception for `/go-public`); missing or empty = none; the license blocks are derived, never listed |
| `FRAGMENTS` | standards fragments beyond the module's own and its declared ones (characteristic fragments the project chose, fragments from a detection proposal, the language fragment of a tool language), comma-separated, in slot order |

Derived, never stored: `PROJECT_NAME_SNAKE` (from `PROJECT_NAME`), `GO_MODULE` (from
`HOST`, `OWNER` and `PROJECT_NAME`), `CODEQL_LANGUAGES` and `CODEQL_BUILD_MODE`
(from the module's `MODULE.md`; a module without a language gets no target that needs
it, so a docs-only project has no CodeQL workflow, and a module with a language but
without a build mode stops the render), `TEMPLATE_VERSION` (the plugin version) and
the license kind with its blocks. `LICENSE_SPDX` exactly `MIT OR Apache-2.0` or
`Apache-2.0 OR MIT` is the dual license, `TBD` leaves the license open, any other value
(also a missing one) is one license — other expressions, such as `MPL-2.0 OR MIT`, render
as before and are not refused. `license` is kept for one license and for the dual
license, `license-single` and `license-dual` for their kind, `license-tbd` while the
license is open. Likewise the host blocks: `host-<HOST>` is kept, the blocks of the other
hosts are dropped. And the archive blocks: `archives` is kept when the justfile of the module
has the recipe `dist`, which builds the archives of a release, `no-archives` otherwise; a
recipe of that name the project itself adds does not count.

## Hosts

The git host belongs to the project: `HOST` in its answers. Skills look up what the host
can do in this table instead of calling a host CLI unconditionally; a step the host
cannot do is reported as skipped, never failed. `git` is the base level — a project
without a host, with no remote or any plain git remote (a bare repository on a disk or
NAS, a server the kit does not know) — and always carries the whole workflow.

| Host | CLI | Create repository | Repository settings | Description, topics | Visibility | Issues | Commit address | Dependency updates | CI |
|------|-----|-------------------|---------------------|---------------------|------------|--------|----------------|----------|----|
| `github` | `gh` | `gh repo create` | yes — merge method, branch cleanup, secret scanning (`gh repo edit`, `gh api`); repository protection (`scripts/repo-protection.sh`, below) | yes | per repository | yes | noreply `<id>+<login>@users.noreply.github.com` | `none`, `alerts`, `security`, `all` — alerts and security updates are Dependabot settings of the repository; `all` is the Renovate app (platform `github`) | `.github/workflows/` |
| `azure` | — (the kit never calls `az`) | no — the user creates an empty repository in the web; the skill checks its clone URL (`template-sync.sh remote-check`) and sets `origin` | no — never a branch policy | no | private only — Azure DevOps creates no public projects and makes none public | no — work items, the kit creates none | set by the user, never a private one | `none`, `all` — `all` is `renovate.json` in the project; the run is the organization's | `azure-pipelines.yml`, registered once in the web; needs an agent |
| `git` | — | no — `git init`, a remote is any git URL | no | no | no | no | set by the user, never a private one | `none` | no |

`template-sync.sh host PROJECT` names the host in effect: `HOST` from the answers, else
the value the remote `origin` suggests. It recognizes these servers by host name: GitHub
(`github.com`), Azure DevOps Services (`dev.azure.com`, `ssh.dev.azure.com`,
`*.visualstudio.com`), GitLab (`gitlab.com`) and Forgejo (`codeberg.org`). A recognized
host without a row above runs as `git` until it gets one; any other server — GitHub
Enterprise Server, Azure DevOps Server or a self-hosted one — is `git` as well.

**Host steps in a skill.** Before a step that needs the host, a skill (1) takes the host
from `template-sync.sh host` — before the project exists, from the user's choice —, (2)
looks the step up in the table above, and (3) for a host with a CLI checks that it is
logged in (`gh auth status` on `github`). If a check fails, the skill reports the step as
skipped with the reason — for a CLI that is not logged in, with its login command
(`gh auth login`) — and goes on. A host step never fails a run.

A host without a CLI (`azure`) takes the web path: the user does the step in the web —
the skill names the clicks —, the skill takes back what the step yields (the clone URL of
the new repository) and checks it with `template-sync.sh remote-check` before it connects
the project. The skill never asks for a token, never logs in and never repeats a URL the
check refused for its credentials. What only the web can do afterwards (registering the
pipeline) the skill's report names as the user's step, with its clicks.

**Repository protection** (`github`). The plugin's `scripts/repo-protection.sh` checks
(`check`) and sets up (`apply`) one package: the ruleset `coding-kit-default-branch`
(the default branch: no deletion, no force push), the ruleset `coding-kit-release-tags`
(tags `v*`: no deletion, no update; creating stays allowed), both without bypass, and
immutable releases. When GitHub refuses to read the rulesets — a private repository on
GitHub Free —, the package is unavailable until the repository is public or on a paid
plan. `/new-project` sets it up right after creating the repository, `/go-public` after
the transition, and `/update-conventions` offers it to existing projects on `github`.
The block `repo-protection` (§ Answers, `OPTIONAL`) describes it in `CONTRIBUTING.md`,
with the emergency path, while it is set up — with one deliberate exception:
`/go-public` adds the block in its catch-up before the transition, so the repository goes
public complete, and sets the protection up right after it. If that fails, the next
`/update-conventions` offers to restore the protection or to drop the block.

**Dependency updates.** A project chooses how its dependencies are kept up to date:
`DEPENDENCY_UPDATES` in its answers (§ Answers). The levels, lowest first: `none` — nothing;
`alerts` — the host warns about known vulnerabilities in the dependencies; `security` — it
warns and opens pull requests that fix them; `all` — Renovate proposes every update with the
kit's preset (`renovate.json`). The column "Dependency updates" above names the levels each
host offers, before the dash and lowest first; `template-sync.sh` holds the same list
(`HOST_UPDATES`), and `just check` compares the two. Where the personal config suggests a
level for a new project (`CODING_KIT_DEFAULT_UPDATES`, `template-sync.sh default-updates`)
and the host does not offer it, the highest level of the host below it counts — never a
higher one. The plugin's `scripts/dependency-updates.sh` checks a project against its level
(`check`) and sets the Dependabot settings on `github` (`apply`, then it reads them back);
`/new-project` and `/update-conventions` call it. How each host sets a level up and how the
kit checks it:

- `github`: alerts and security updates are Dependabot settings of the repository; the kit
  sets them after a confirmation and reads them back, both with admin rights on the
  repository. With `all` the alerts stay on and the security updates go off once Renovate
  runs — Renovate and Dependabot never do the same job. Renovate runs when `renovate[bot]`
  keeps its dependency dashboard (an issue) or opens update pull requests. Whether the
  Renovate app covers the repository is the user's choice in the app's settings; the kit
  cannot make it.
- `azure`: `all` is `renovate.json` in the project, run by the organization; nothing warns.
  Renovate counts as running when `origin` has branches `renovate/` (`git ls-remote`); none
  found means unknown, never off — updates that wait for approval in the dashboard make no
  branch.
- `git`: only `none`; there is nothing to set up or check.

## Markers

| Marker | Meaning |
|--------|---------|
| `<!-- template:adapt: hint -->` | Spot `/new-project` must concretise from the short-info — never raw-copy. |
| `<!-- template:optional:NAME -->` … `<!-- /template:optional:NAME -->` | Block kept or removed at instantiation (used: `graphiti`, `repo-protection`, `license`, `license-single`, `license-dual`, `license-tbd`, `host-github`, `host-azure`, `host-git`, `archives`, `no-archives`). Blocks are flat: none opens inside another. |
| `# template:optional:NAME` … `# /template:optional:NAME` | The same block as a `#` comment, for files without HTML comments such as TOML (`license` in `pyproject.toml` and `Cargo.toml`). |
| `<!-- module:coding-standards -->` … `<!-- /module:coding-standards -->` | Slot in `CODING-STANDARDS.md` §13 where standards fragments are **appended** (each wrapped in `fragment:NAME`), not single-inserted. |
| `<!-- fragment:NAME -->` … `<!-- /fragment:NAME -->` | Wraps one self-contained standards fragment inside the `module:coding-standards` slot. `NAME` = a catalog fragment (`modules/standards/`) or a stack module's own module fragment. See § Standards fragments. |
| `<!-- section:NAME -->` … `<!-- /section:NAME -->` | Marks a template-owned zone inside a **seed** file that `/update-conventions` may diff and offer individually — never the whole file. Names are lowercase-kebab, unique across the template. See § Seed sections. |
| `<!-- features-index -->` … `<!-- /features-index -->` | The generated tables of all features in `features/INDEX.md`, open and closed; only `scripts/features-index.sh write` writes between them (§ Features). |
| `# module:gitignore` / `# module:ci-jobs` | Append points for module parts in non-HTML files. |
| `# template:union` | Marks a list target (§ Policies `union`): `/update-conventions` merges it as a union. Stands in the template file of every target with that policy, and only there. |
| `<!-- override: reason -->` | Project-local deviation inside a seed zone or a standards fragment: `/update-conventions` leaves that zone or fragment alone. Whole files are registered in § Deviation registry instead. |

A marker counts only on a line of its own (surrounding whitespace allowed). The same text
inside a line — e.g. in prose that explains a marker — is not a marker.

## Sync direction

Convention flow is **exclusively downward**: template → project, via `/new-project` and
`/update-conventions`. There is no automated upstream path. Conventions always originate
in this template; an improvement discovered in a project reaches the template as a
**manually initiated adoption proposal** (a session in the coding-kit repository, or an
issue there) — never as an automatic write from a project.

## Policies

- **managed** — owned by the template. `/update-conventions` merges template updates
  three-way against the base snapshot (§ Base snapshot): project additions stay, only
  overlapping changes conflict, every result is shown and confirmed per file; registered
  deviations follow their kind (§ Deviation registry).
- **seed** — instantiated once, then a living document. Updates never touch it — except
  zones explicitly marked `section:NAME`, which `/update-conventions` may offer
  individually (diff shown, confirmed per section); the file as a whole is never offered.
- **public-only** — instantiated only for public repositories.
- **host:NAME** — instantiated only for projects on host `NAME` (§ Hosts), e.g. the
  `.github/` files only on `github`; `host:NAME/NAME…` names several hosts.
- **updates:LEVEL** — instantiated only for projects with the dependency update level
  `LEVEL` (§ Answers `DEPENDENCY_UPDATES`), e.g. `renovate.json` only with `all`.
- **license:single** / **license:dual** — instantiated only for that license kind
  (§ Answers): `LICENSE` for one license, `LICENSE-MIT` and `LICENSE-APACHE` for the dual
  license; while the license is `TBD`, neither.
- **module** — provided/replaced by the stack module; synced like managed.
- **union** — a managed list whose every line is a rule of its own (`.gitignore`,
  `.gitattributes`, `privacy-allowlist.txt`, `license-policy.txt`); its template file
  carries the marker `# template:union` (§ Markers), which `/update-conventions` reads
  from the render. The merge keeps both sides: without a base the result is the template
  followed by the project's own lines as a block; with a base a conflict keeps both, the
  project's lines first — a `keep` row still lets the project win.

## Base snapshot

`.claude/template-base/` holds, for every managed target a project has, the pure
instantiation of the template at its last sync — without the hunks the user deferred
(below) —, as `<target>.base`. The suffix keeps tools from reading the copies: Biome
rejects a second root `biome.json`, Renovate updates `mise.toml` and workflows in any
folder, git applies nested `.gitignore` and `.gitattributes` files.

- **Content:** what `scripts/template-sync.sh render` in the plugin writes for the
  project's answers (§ Answers) — managed core targets, module parts and managed
  `files/**`; placeholders filled, `template:adapt` markers left raw. Seed files are not
  merged; their zones are synced by marker (§ Seed sections).
- **Seed bases:** for seed files with zones, the seed render at the last sync as
  `<target>.seed` (`template-sync.sh snapshot --seeds`). Only the zone sync reads it — it
  tells a zone the template added since then from one the project opted out of;
  `status`, `merge` and the `/step-done` backstop read `.base` and `.deferred` files only.
- **Deferred zones:** `/update-conventions` can hold back a zone the file lacks
  (`template-sync.sh snapshot --defer-zone`). The base stays the render;
  `<target>.deferred-zones` next to it holds one entry per zone — a line
  `## <date> — <reason>`, then `section:<name>` — and `zones` reports the zone
  `deferred` until a later sync takes it, defers it again (the date stays) or opts it
  out. A snapshot that does not defer the zone drops its entry.
- **Merge:** `/update-conventions` merges each target three-way (`git merge-file`: base,
  project, current template): project additions stay, template changes arrive, only
  overlapping changes conflict. Line ends, a missing final newline and the content of the
  standards slot do not count as differences — fragments are synced one by one. A list
  (§ Policies `union`) keeps both sides: without a base the project's own lines follow
  the template as a block, and a conflict keeps both, the project's lines first.
- **Migration:** a project without a snapshot is merged once against a base rendered
  from the template history of its stamp (`template-sync.sh merge --base`). Such a base
  does not prove that the project had a file: one its git history never had is
  `never-had` and is offered like a new target, not as a deletion.
- **Deferred hunks:** `/update-conventions` can hold back single hunks of a template
  change (`template-sync.sh hunks`, `defer`, then `snapshot --deferred`). The base is then
  the render without them, so the next merge offers them again and they never count as
  a deviation. `<target>.deferred` next to the base holds one entry per hunk — a line
  `## <date> — <reason>`, then the hunk — for display; `merge`, `status` and `changed`
  report their number. A snapshot that sets the full render drops the file.
- **Deviation:** what a project changed is `diff(base, project)` — computed, never
  described. `template-sync.sh status` calls a file that only added lines `extends`, one
  that changed or deleted lines `deviates`. `/step-done` reports changed managed files
  that have no registry row.
- **Generated:** written only by the skills, after the user confirmed the result; never
  edited by hand. `.gitattributes` marks the folder `linguist-generated`.

## Deviation registry

`.claude/convention-overrides.md` (seed, zone `overrides-head`) records **why** a project
deviates, in two tables after the zone:

- **`## Files`** — machine-read: `| Path | Kind | Reason | Since |`, one row per path or
  glob (several comma-separated paths allowed; `*` also matches `/`, as in `.github/**`).
- **`## Rules`** — `| Rule | Deviation | Reason | Since |`, for deviations that are not
  about one file (e.g. a different rule for living docs); read by people — except a row
  whose Rule cell is `module:NAME`, `fragment:NAME` or `tool:NAME` (backticks allowed):
  it declines that detection proposal for good (§ Detection), and its Deviation cell says
  what the project does instead.
  A row whose Rule cell is `setting:repo-protection` declines the repository
  protection of § Hosts for good: `/update-conventions` no longer offers it.

In both tables **Since** is the date the row was added, `YYYY-MM-DD`; a row that is
changed later keeps it.

The kind decides how updates treat a file:

| Kind | Effect |
|------|--------|
| `skip` | never created, changed or offered (e.g. no CI in a local-only project) |
| `keep` | template changes still merge in; on a conflict the project side wins |
| `adapt` | carries spots concretised for this project (`template:adapt`); merged normally |
| *(empty)* | merged normally; the row documents the reason |

A row with an empty kind or `adapt` changes no file and not the merge — it only records
the reason; a template change is declined for good by the base snapshot, not by the row.
A deviation without a row is merged like any other and reported as unregistered until it
has one — except a pure addition (`extends`), for which a row is optional. A row whose
file no longer deviates, or whose deviation the template now contains itself, is offered
for removal.

## Core-managed files

| Source | Target in project | Policy |
|--------|-------------------|--------|
| `core/CLAUDE.md` | `CLAUDE.md` | seed |
| `core/features/INDEX.md` | same path | seed |
| `core/features/F-000-template.md` | same path | managed |
| `core/README.md` | `README.md` | seed |
| `core/LICENSE` | `LICENSE` | seed, license:single (default Apache-2.0; `/choose-license` may replace) |
| `core/LICENSE` | `LICENSE-APACHE` | seed, license:dual (the same source as `LICENSE`) |
| `core/LICENSE-MIT` | `LICENSE-MIT` | seed, license:dual |
| `core/CODE_OF_CONDUCT.md` | `CODE_OF_CONDUCT.md` | managed, public-only |
| `core/CODING-STANDARDS.md` | `CODING-STANDARDS.md` | managed (contains module slot) |
| `core/CONTRIBUTING.md` | `CONTRIBUTING.md` | managed |
| `core/SECURITY.md` | `SECURITY.md` | managed (contains adapt slots) |
| `core/HOW-TO-CODE-WITH-CLAUDE.md` | `HOW-TO-CODE-WITH-CLAUDE.md` | managed |
| `core/AI-DISCLOSURE.md` | `AI-DISCLOSURE.md` | managed (identical in every project) |
| `core/.claude/settings.json` | `.claude/settings.json` | managed |
| `core/.claude/README.md` | `.claude/README.md` | managed |
| `core/.claude/convention-overrides.md` | `.claude/convention-overrides.md` | seed |
| `core/.claude/skills/README.md` | `.claude/skills/README.md` | managed |
| `core/.github/ISSUE_TEMPLATE/bug_report.yml` | same path | managed, host:github |
| `core/.github/ISSUE_TEMPLATE/feature_request.yml` | same path | managed, host:github |
| `core/.github/ISSUE_TEMPLATE/config.yml` | same path | managed, host:github |
| `core/.github/PULL_REQUEST_TEMPLATE.md` | same path | managed, host:github |
| `core/.github/workflows/ci.yml` | same path | managed, host:github (module may append jobs) |
| `core/.github/workflows/codeql.yml` | same path | managed, public-only, host:github |
| `core/.github/PULL_REQUEST_TEMPLATE.md` | `.azuredevops/pull_request_template.md` | managed, host:azure (the same source as on `github`) |
| `core/azure-pipelines.yml` | `azure-pipelines.yml` | managed, host:azure |
| `core/justfile` | `justfile` | module (core ships the docs-only default) |
| `core/mise.toml` | `mise.toml` | managed (module merges `[tools]`) |
| `core/lefthook.yml` | `lefthook.yml` | managed |
| `core/renovate.json` | `renovate.json` | managed, updates:all |
| `core/.editorconfig` | `.editorconfig` | managed |
| `core/.gitattributes` | `.gitattributes` | managed, union |
| `core/.gitignore` | `.gitignore` | managed, union (module appends below marker) |
| `core/private/README.md` | `private/README.md` | managed |
| `core/scripts/privacy-lint.sh` | `scripts/privacy-lint.sh` | managed |
| `core/privacy-allowlist.txt` | `privacy-allowlist.txt` | managed, union (project lines `allow` survive the merge) |
| `core/scripts/features-index.sh` | same path | managed |
| `core/scripts/license-check.sh` | same path | managed |
| `core/scripts/release.sh` | same path | managed |
| `core/scripts/workflow-lint.sh` | same path | managed |
| `core/license-policy.txt` | `license-policy.txt` | managed, union (project lines `allow`/`except` survive the merge) |
| `core/docs/adr/README.md` | same path | managed |
| `core/docs/adr/0000-template.md` | same path | managed |
| `core/docs/notes.md` | same path | seed |

## Removed and renamed targets

Declared history of targets that left the core-managed table, so `/update-conventions`
can offer moving or removing them in projects without reading git history. One row per
target: `Version` is the release that removed or renamed it, `New target` is the new path
or `removed`, `Policy` is the target's policy before the change. A change that drops a
target from the core-managed table adds its row in the same commit (`just version-rule`
enforces it).

| Version | Old target | New target | Policy |
|---------|------------|------------|--------|
| 2.0.0 | `PROGRESS.md` | removed | seed |
| 2.0.0 | `PROGRESS-ARCHIVE.md` | removed | seed |
| 2.0.0 | `REQUIREMENTS.md` | removed | seed |

The three files of the old document model are replaced by `features/` (§ Features).
Their content is not moved by this table: `/update-conventions` migrates it into feature
files and the overview of `CLAUDE.md`, and deletes the old files only after that.

## Module contract

Each `modules/<name>/` may provide (all optional except `MODULE.md`):

| Part | Target | Mechanics | Policy |
|------|--------|-----------|--------|
| `MODULE.md` | — (not copied) | documents the module, its tools, per-file policies, the signals that point to it and the workspaces it does not cover (both § Detection), its CodeQL language and build mode (§ Placeholders; one line each, as in `modules/go/MODULE.md`) and, if it has any, its prerequisites (see below) | — |
| `justfile` | `justfile` | **replaces** the core justfile; must implement the standard recipe set | managed |
| `mise.part.toml` | `mise.toml` | `[tools]` entries merged into the core file | managed |
| `gitignore.part` | `.gitignore` | appended below the `# module:gitignore` marker | managed |
| `CODING-STANDARDS.part.md` | `CODING-STANDARDS.md` | the module's own module fragment (the rules of its toolchain) — appended in the `module:coding-standards` slot, wrapped as `fragment:<module>`; a module may also declare catalog fragments, its language fragment first (§ Standards fragments) | managed |
| `ci.part.yml` | `.github/workflows/ci.yml` | jobs appended below the `# module:ci-jobs` marker, before the CI jobs of the fragments (§ Standards fragments) | managed |
| `files/**` | project root (same relative path, without a `.tmpl` suffix) | copied after placeholder substitution | per file, see `MODULE.md` |

**Composition rules.** Rendering must be reproducible byte for byte, so the mechanics
above are exact. The plugin's `scripts/template-sync.sh render` implements them:

- `mise.part.toml` holds a `[tools]` table only; its entries follow the last entry of the
  core `[tools]` table, in file order.
- `gitignore.part` is inserted directly below its marker line. Below `# module:ci-jobs`
  follow the CI jobs: `ci.part.yml`, then the CI part of every catalog fragment of the
  slot that has one (§ Standards fragments), in the order of the slot and each fragment
  once. Each comes without surrounding blank lines, one blank line between two.
- The fragments replace the placeholder text of the slot, in this order: the module
  fragment, its declared catalog fragments, the project's `FRAGMENTS` (§ Answers). Each
  comes without surrounding blank lines, one blank line between two.
- A kept `template:optional` block loses only its two marker lines; a dropped one goes
  with its content.
- `files/**`: the table `## File policies (files/)` in `MODULE.md` names every file by its
  full path below `files/`; the first word of its policy cell (`managed` or `seed`) is
  machine-read.
- `files/**`: a name ending in `.tmpl` loses the suffix in the target
  (`go.mod.tmpl` → `go.mod`). It is for sources a tool in the kit repo would otherwise
  read as real — GitHub's dependency graph parses every `go.mod` and `Cargo.toml` and
  fails on the placeholders. Two sources with the same target stop the render.

**Prerequisites:** if a toolchain needs something mise does not install (e.g. a linker),
`MODULE.md` lists it per operating system in a section `## Prerequisites`.
`/new-project` and `/choose-stack` show that section before they install the toolchain;
without it they show nothing. Because `MODULE.md` is not copied, the module fragment
names the prerequisites as well.

**Standard recipe set** every module's justfile must implement (skills call only these):
`setup`, `dev`, `test`, `lint`, `format`, `check`, `build`, `features-index`,
`bump-tools`, `release-check`. `check` is the full gate (format check + lint + types +
tests) and must be green before any commit; it also runs
`sh scripts/features-index.sh check` and
`sh scripts/workflow-lint.sh` — actionlint over `.github/workflows`, with the actionlint
and shellcheck that the core `mise.toml` pins for host `github`; without workflows it
does nothing, with workflows but without actionlint it fails. `features-index` runs
`sh scripts/features-index.sh write` (§ Features). `bump-tools`
runs `mise lock --bump`: it raises each tool in `mise.lock` to the newest version of its
major — what Renovate's weekly lock file maintenance (the kit's preset) does where
Renovate runs and may execute mise — and leaves the majors in `mise.toml` as they are.
`release-check TAG` says before a release whether the tag `vX.Y.Z`, the version of the
project and `CHANGELOG.md` fit: the module reads the versions its manifest names and passes
them to `sh scripts/release.sh check`, one line `<place> <version>` each; a module whose
language names the version only in the tag passes none.
A module whose programs run without a toolchain may add `dist [SYSTEM…]`, which builds the
archives of a release. It takes the names `macos-arm64`, `macos-x64`, `linux-x64`,
`linux-arm64` and `windows-x64` (without one: the system it runs on), puts the programs,
without the path of the home folder inside them, and the license notices of everything they
contain into a folder `<project>-<system>` and passes that to `sh scripts/release.sh pack`,
which adds the files every archive has and writes the archive and its SHA-256 file to
`dist/`. An unknown name starts nothing; a project without a program gets no archive and no
error. With this recipe, the render keeps the `archives` blocks (§ Answers).
A module with dependencies also implements `license-check`, and `check` runs it: it
lists every runtime dependency as `package<TAB>license`, without the project itself,
and passes the list to `sh scripts/license-check.sh`, which judges it against
`license-policy.txt` (allowed licenses and per-package exceptions with a reason). In a
workspace it lists what any of the packages needs, not only the one in the root. An option
asks the tool for that, never its default, which can change with an update. If the tool
lists nothing although the project has runtime dependencies, the recipe fails; whether
there are any, it reads from another source, such as the lock file.

`scripts/template-sync.sh recipe-check` in the plugin compares the justfile of a project
with this contract: whether it has the recipes of the standard set and `license-check`, and
whether `check` reaches the features index check, the workflow lint and the license gate —
each as far as the justfile of the project's module has it. It reads the file as text and
executes nothing. `/update-conventions` runs it every time and offers to add what is
missing; the comparison (`compare`) lists it. There is no permanent "no": the skills call
these names, and a recipe that has nothing to do prints a line, as in the core justfile.

## Standards fragments

`modules/standards/` is a catalog of reusable `CODING-STANDARDS` fragments for languages and
frameworks (e.g. `python-lang`, `react`, `docker`), separate from the per-language stack
modules — a fragment can be pulled by any module or project that needs it. Each fragment is
a self-contained file `modules/standards/<name>.md` whose body is wrapped in
`<!-- fragment:<name> -->` … `<!-- /fragment:<name> -->` and **appended** inside the
`<!-- module:coding-standards -->` slot of a project's `CODING-STANDARDS.md`.

- **Catalog** — `modules/standards/README.md` lists every fragment and its triggers: typed
  signals (§ Detection) or a project characteristic. Signals are found by script;
  characteristics no file shows, so `/prep-step` and `/define-requirements` ask for them,
  and `/update-conventions` asks for each one the project has not decided (§ Detection).
- **Declaration** — a stack module contributes its own module fragment (its
  `CODING-STANDARDS.part.md`, wrapped as `fragment:<module>`, with the rules that hold only
  with its toolchain) implicitly, and declares any additional catalog fragments — in order —
  via a `Standards fragments:` line in its `MODULE.md` (omit the line, or leave it empty, to
  pull none).
- **Language fragments** — the catalog fragment `<language>-lang` (`python-lang`,
  `typescript-lang`, `go-lang`, `rust-lang`) holds the rules of a language that hold
  whatever toolchain runs the code. The module of a language declares it first, so a project with the module
  gets both; a project that uses the language as a tool language (§ Detection) gets the
  language fragment alone. Module and catalog fragments share the `fragment:` names, hence
  the suffix.
- **CI part** — a catalog fragment may bring jobs for the GitHub CI as
  `modules/standards/<name>.ci.yml`, indented as jobs of `.github/workflows/ci.yml`.
  While the fragment is in the slot (declared by the module or in `FRAGMENTS`), the
  render puts them below `# module:ci-jobs`, after the module's `ci.part.yml` (§ Module
  contract); projects without GitHub CI get nothing. The jobs reach a project through
  the render: with `/new-project`, `/choose-stack` and `/update-conventions`, which merge
  `ci.yml` and set its base. A fragment appended alone (text in the slot, name in
  `FRAGMENTS`) brings its CI part with the next `/update-conventions`.
- **Workflow part** — a catalog fragment that needs a trigger of its own, such as a tag, may
  bring a whole workflow as `modules/standards/<name>.workflow.yml`. While the fragment is in
  the slot, the render of a project on host `github` writes it to
  `.github/workflows/<name>.yml`, a managed file like any other; other hosts get nothing. It
  reaches a project on the same ways as a CI part. When the fragment leaves the slot,
  `/update-conventions` offers to remove the file.
- **Policy** — managed. `/update-conventions` refreshes each fragment by its `fragment:NAME`
  marker — fragment-granular and downward only (template → project), respecting override
  lines (§ Markers). `scripts/template-sync.sh zones` in the plugin compares the fragments
  with the render and puts a new one behind its nearest predecessor of the render order
  that the slot holds (without one at the start of the slot). In a slot without fragments
  it replaces the placeholder text of the template; any other text there stays.
  A project-added fragment not in the catalog is never written to; it is reported as a
  manually triggerable adoption proposal for the template (see § Sync direction).
- **Assembly** — appending the fragments at instantiation / `/choose-stack` is coding-kit logic;
  this manifest defines only the contract and the data.

## Detection

`scripts/template-sync.sh detect` in the plugin compares what a project uses with what the
template has conventions for — the stack modules and the catalog fragments. Skills only
propose what it finds; nothing is applied without confirmation. `/prep-step` checks the
signals a task plans, `/step-done` the signals a step adds, `/update-conventions` the
whole project.

A **signal** is written `type:value`:

| Signal | Matches | Read from |
|--------|---------|-----------|
| `npm:NAME` | dependency `NAME` | `package.json`: `dependencies`, `devDependencies`, `peerDependencies`, `optionalDependencies` |
| `pypi:NAME` | dependency `NAME`, compared normalized (lowercase, each run of `-`, `_`, `.` as one `-`) | `pyproject.toml`: `dependencies` of `[project]`, `[project.optional-dependencies]`, `[dependency-groups]`, `[tool.poetry.dependencies]`, `[tool.poetry.group.*.dependencies]`; `requirements*.txt` |
| `go:PATH` | required module `PATH`, also with a major-version suffix (`PATH/v2` …) | `go.mod`: `require`, except lines marked `// indirect` |
| `tool:NAME` | tool `NAME` | `[tools]` of `mise.toml` and `.mise.toml` |
| `workspace:KIND` | a workspace, several packages in one repository, of the kind `pnpm`, `npm`, `uv` or `go` | `pnpm-workspace.yaml` with the key `packages` (without it, the file holds settings); `package.json` with `workspaces`, as npm, Yarn and Bun use it; `pyproject.toml` with `[tool.uv.workspace]`; a `go.work` |
| `file:GLOB` | a file whose name matches `GLOB` (sh pattern); a `GLOB` with `/` matches the path from the project root, and its `*` also matches `/` | the file list |

The **file list** is what git lists for the project — tracked files plus untracked ones
that are not ignored — without `.claude/template-base/`. Manifests count wherever they
appear in it, by file name. Detection only reads; nothing in a project file is executed.

**Declared in:**

- **Modules** — the `Signals:` line of `MODULE.md`: the signals comma-separated in
  backticks, all on that one line; `(none)` for a module nothing points to (`docs-only`).
  Stub modules carry no line and are never proposed — a module gets its line when it is
  built out. A second line of the same form, `Not covered:`, names the `workspace:` signals
  the module has no recipes for, and the text behind it says when the license gate still
  covers every package; a module without it covers its workspaces (`rust`) or has none.
  Only the first line of each form counts.
- **Fragments** — the trigger column of the catalog (`modules/standards/README.md`), as
  signals in backticks. A *characteristic:* trigger has none.

**Evaluation.** A module or fragment with at least one matching signal is a hit, in one of
three states:

| State | Module | Fragment |
|-------|--------|----------|
| `covered` | it is `MODULE` in the answers (§ Answers) | its `fragment:NAME` marker is in the standards slot of `CODING-STANDARDS.md`, or the module of the answers declares it and the slot is intact (the render brings it) |
| `declined` | the Rules table of the registry has the row `module:NAME` | the Rules table has the row `fragment:NAME` |
| `missing` | otherwise | otherwise |

Without an answers file the module check is skipped, and fragments count by the slot
alone. A missing module is proposed via `/choose-stack`; a missing fragment is appended
like any other (§ Standards fragments) and goes into `FRAGMENTS`. A permanent "no" is a
Rules row (§ Deviation registry); "not this time" is not recorded. A project keeps one
stack module: a language whose module the project does not have — next to another module,
or in a `docs-only` project — is a tool language. Its module is declined with a reason,
and the hand-built toolchain is registered as `keep`. Its language fragment (§ Standards
fragments) still applies: it carries the language's signals and is proposed like any other
fragment.

**Slot.** A fragment reaches a project only through the standards slot of its
`CODING-STANDARDS.md`. When the file lacks an intact one, no fragment counts as `covered`,
and a full run — no `--changed`, no signals given — starts with the line `slot <file>
<state>`: `missing` without either marker, `broken` when one of them is there alone or
they stand in the wrong order. `/update-conventions` offers to set the two markers again,
before it offers any fragment. A project without the file gets no such line: the merge
brings the file with its slot. The comparison (`compare`) keeps the line out of its
findings: the fragments and the hunks of the file show it already.

**Workspaces.** A workspace in the project that a module names in its `Not covered:` line
gets a line of its own, before the modules, with the state `uncovered` and every place it
was found in. It also comes for a module the project does not have, because it matters
before one is chosen; only declining the module turns it off. It is a notice, nothing is
asked: the recipes of the module are made for the package in the root. Only its license
gate covers every package (§ Module contract) — in a project that has the module, and in a
place that meets the condition the text behind the `Not covered:` line names. The
comparison (`compare`) keeps these lines out of its findings: the kit knows the limit, a
project cannot fix it.

**Characteristics.** A fragment with a *characteristic:* trigger has no signal, so no
file makes it a hit. A full run — no `--changed`, no signals given — lists each such
fragment of the catalog in a line of its own, after the modules and fragments, with the
characteristic as the catalog words it:

| State | Characteristic fragment |
|-------|-------------------------|
| `covered` | as for a fragment: its marker is in the slot, or the module of the answers declares it and the slot is intact |
| `declined` | the Rules table of the registry has the row `fragment:NAME` |
| `open` | otherwise — the project has not answered the characteristic yet |

An `open` line is a question to the project, not a finding: `/update-conventions` asks
the characteristic; "yes" appends the fragment like a missing one, a permanent "no" is
the Rules row, "not this time" is not recorded. The comparison (`compare`) keeps these
lines out of its findings.

**Tools without a convention.** A tool in `[tools]` of a project's `mise.toml` is
**known** when the template names it: in `[tools]` of the core `mise.toml` or of a
module's `mise.part.toml`, or as a declared `tool:` signal. A tool name with a backend
prefix (`npm:…`, `pipx:…`, `cargo:…`, `aqua:…` — any name with `:`) installs a package,
not a language, and is never reported. Every other tool gets a line of its own, after the
modules, fragments and characteristics, in one of two states:

| State | Tool |
|-------|------|
| `declined` | the Rules table of the registry has the row `tool:NAME` |
| `unknown` | otherwise — the template has no module or fragment for it |

Only tools can be `unknown`; dependencies and files without a convention are not
reported. An `unknown` tool is proposed to the template — as a module or a fragment, the
kit decides — never added to the project. Stub modules (`modules/README.md`) declare no
signals, so their languages count as `unknown` too. A tool that needs no convention (an
infra CLI, a linter) is declined with a Rules row.

## Features

Every task of a project is a **feature**: an F-number with one file
`features/F-NNN-short-name.md` that grows over its whole life — intake, specification, plan,
history — and is never moved or renamed. The short name comes from the title (lowercase
ASCII letters, digits, hyphens; about 40 characters) and stays when the title changes.
`features/F-000-template.md` (managed) is the template; `features/INDEX.md` (seed) is the
overview. A project's goals, non-goals and constraints live in the overview of `CLAUDE.md`.

**Header block.** A feature file starts with a block between two `---` lines of plain
`key: value` lines — no quotes, no multi-line values, lists comma-separated:

| Field | Value | Required |
|-------|-------|----------|
| `id` | `F-NNN`, the number of the file name | yes |
| `title` | at most 70 characters; says what changes — not how, not why; no colon, no `#`, no special character at the start (the header block stays valid YAML for Markdown previews); no status token as its last word, alone or in brackets | yes |
| `type` | `feature` (new behaviour), `fix` (wrong behaviour), `change` (rework, docs, upkeep, audit) | yes |
| `status` | see below | yes |
| `size` | `S`, `M`, `L`; empty until `/prep-step` sets it | — |
| `created` | `YYYY-MM-DD` | yes |
| `done` | `YYYY-MM-DD`, not before `created`; required for `DONE`, allowed for `DROPPED` and `SUPERSEDED`, empty while open | — |
| `depends-on` | F-numbers | — |
| `superseded-by` | F-numbers; required for `SUPERSEDED`, empty otherwise | — |

**Status.** Open: `BACKLOG` (captured), `PLANNED` (specification and plan approved),
`IN-PROGRESS` (first substep booked). Closed: `DONE` (final; follow-up work gets a new
number), `DROPPED` (not, or no further, implemented; the reason is in the file),
`SUPERSEDED` (merged into or split across the features in `superseded-by`). The way
through and who sets what: the zone `index-head` of `features/INDEX.md`.

**Sections** of a feature file, headed in the language of the living docs: intake,
specification, plan, history — the template carries them with their hints. Above them
stands the H1 `# <id> — <title>`, the first line after the header block that is not
blank; it follows the title like the table does.

**Index.** `features/INDEX.md` has the zone `index-head`, then the recommended order
(written by hand, one item per line; the F-numbers at the start of an item are its
entries and must be open, its reason may name any feature that has a file; the order ends
at the next `##` heading), then sections a project keeps of its own, if any, then the
tables of all features between the marker lines `<!-- features-index -->` and
`<!-- /features-index -->`, then the line `next-feature: F-NNN`. The tables are
generated, never edited by hand: first the open features by number, then the closed ones
(`DONE`, `DROPPED`, `SUPERSEDED`) with the latest done date first, each under a heading;
one row per feature — ID linked to the file, the title exactly as in its header block,
status (`SUPERSEDED → F-NNN`), done date. Headings and table head may be translated; the
script keeps them. The title rule is checked in the feature file, never adjusted in the
table. `write` also links the F-numbers between the zone and the tables to their files.

**Script.** `scripts/features-index.sh` (managed, POSIX sh + awk) is the only writer of
the tables: `write` regenerates them and also aligns an H1 that differs or is missing,
touching no other line of the feature file but a missing newline at its end;
`/add-feature` and the migration write the H1 of a new file the same way. `check` reports
broken header blocks (a title that breaks the rule among them), duplicate numbers, stale
tables or order links, a missing or too low `next-feature`, F-numbers in the recommended
order without a file, entries there that are not open and an H1 that differs or is
missing. Every justfile runs `check` in `just check` and `write` as `just features-index`
(§ Module contract); the pre-commit hook runs `check` when files in `features/` are
staged and never writes.

**Migration from the model before 2.0.0.** A project with `PROGRESS.md` (and its
`FEATURE-INDEX` block), `PROGRESS-ARCHIVE.md` and possibly `REQUIREMENTS.md` moves once,
through `/update-conventions`. The mechanical part is `scripts/template-sync.sh migrate`
in the plugin: every F-number becomes a feature file, word for word — the open entry
under intake (its open substeps under plan), the archive sections and Done rows of the
number as history, sorted by date; a quote block below the H1 keeps what the old files
said about the number as a whole (its index lines, Done rows, status paragraph, a
heading that differs from the title). F-numbers count with any substep suffix
(`F-012b1`, `F-012c-1`); status words in German and English (`ERLEDIGT`, `VERWORFEN` …)
set the status, ambiguous ones are listed; the title is the shortest candidate that
keeps the title rule. Dates come from what is written — the history, Done rows, lines
like `**Abgeschlossen:** <date>` — and from git: `created` is the earliest of both, `done`
takes the git day only when nothing is written; `type` is always `feature`.
Whatever stands outside an F-entry (an old "Schritt 1.2", the recommended order, the
text before the first heading) is listed, never guessed. `template-sync.sh
migrate-check` proves the result: every content line of the old files must stand in a
feature file or a file it moved to. The skill does what needs judgment: it places the
order text in the index, rewords the titles `migrate` lists, asks about ambiguous status
words and unassigned blocks, turns a list of ideas without numbers into backlog files,
distributes `REQUIREMENTS.md` (goals, non-goals and constraints into the overview of
`CLAUDE.md`, decisions into an ADR or a feature file, core features without a number
into new files), and deletes the old files only when the proof finds nothing lost — or
the user released each range it lists — and the new files are confirmed.

## Seed sections

Seed files are living documents and never updated as a whole — but some carry
**template-owned zones** (structure and guidance that evolve with the template). Those
zones are wrapped in `<!-- section:NAME -->` … `<!-- /section:NAME -->` markers so
`/update-conventions` can diff and offer each section individually; everything unmarked
stays untouchable. A project that deletes a marker pair permanently opts that zone out
of updates; an override line inside a zone protects it (§ Markers). The plugin's
`scripts/template-sync.sh zones` compares each zone with the render and the seed base
(§ Base snapshot):

- **New zone** — in the render, neither in the file nor in its seed base (added by the
  template, or by an optional block the answers switched on since): offered and inserted
  behind the nearest zone before it in the render that the file has, unless a heading the
  file has lies between them; else before the first heading or zone that follows it in
  the render and stands in the file; else at the end of the file — headings count outside
  every zone and fenced code. On request the script puts it before a line the user names
  instead — and moves a zone the file already has the same way (`zones --at`); the skill
  never moves zones by hand.
- **Deferred zone** — not in the file, with an entry in `<target>.deferred-zones` (§ Base
  snapshot): offered again with the date and reason of its deferral — before every other
  state of a missing zone. Taking it back only wraps its text where that still stands; in
  a file without zone markers it waits for the markers otherwise.
- **Opted-out zone** — in the seed base, not in the file (also when the file lost all its
  markers): listed only; taken back only on request. Without a seed base (projects
  synced before seed bases existed) a missing zone is asked about once.
- **Zone text without markers** — the base lacks the zone, but its content stands
  verbatim in the file outside every zone (a marker pair deleted, the text kept): on
  request only its markers are put around that text instead of inserting it a second
  time; the same holds for an opted-out zone taken back.
- **Removed zone** — in the file and its seed base, no longer in the render: removing it
  with its content is offered; with an override line it stays as project text. A
  renamed zone shows as one removed and one new zone.
- **New seed file** — the project lacks the file and has no seed base for it (the
  template added the file since): creating it from the render is offered. With a seed
  base the project deleted the file; that is only listed.

This manifest defines the contract and the inventory:

| Seed file | Sections |
|-----------|----------|
| `core/CLAUDE.md` | `claude-graphiti` (inside the `template:optional:graphiti` block), `claude-startup`, `claude-conventions`, `claude-git`, `claude-license`, `claude-toolchain`, `claude-privacy`, `claude-workflow` |
| `core/features/INDEX.md` | `index-head` |
| `core/README.md` | `readme-getting-started` |
| `core/.claude/convention-overrides.md` | `overrides-head` |
| `core/docs/notes.md` | `notes-head` |

A zone can describe what only some managed targets bring. While one of them stays out of
a sync — not taken this time, a `skip` row, or missing in the project —,
`/update-conventions` offers the zone with that note and recommends deferring it:

| Zone | Depends on |
|------|------------|
| `claude-license` | `license-policy.txt`, `scripts/license-check.sh` |
| `claude-toolchain` | `mise.toml`, `justfile`, `lefthook.yml` |
| `readme-getting-started` | `mise.toml`, `justfile`, `lefthook.yml` |

## Version stamp

`/new-project` writes the plugin version into `.claude/template-version`, next to
`.claude/template-answers` (§ Answers) and the base snapshot (§ Base snapshot).
`/update-conventions` shows the update window from the plugin `CHANGELOG.md` — the
`### Template` sections of the releases above the stamp; stamps below 1.0.0 belong to the
former project-template series and also read its frozen section — then renders the
template from the answers and merges against the snapshot, also when the stamp is
current (answers can change). A project without snapshot or answers is migrated first:
the answers are recovered from the project, the base comes from the template of the stamp
version (or an older one) in the coding-kit history, or the first sync compares two-way.
`mise.lock` is generated per project at instantiation with `mise lock --bump` — the newest
version of each major, the platform set from `lockfile_platforms` in `core/mise.toml` —
and never shipped by the template.
