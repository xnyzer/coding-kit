# Detect cases for tests/template-sync/run.sh — sourced after sync.sh, uses the helpers
# of both (put, tgit, answers, render). Projects are git repositories below $TMP and are
# matched against the bundled template.

# dt NAME [--changed] [--answers FILE] [--registry FILE] PROJECT [SIGNAL…] — output in
# $TMP/NAME.tsv, stderr in NAME.err.
dt() {
  d_name=$1
  shift
  d_opts=
  while :; do
    case ${1:-} in
      --changed)
        d_opts="$d_opts $1"
        shift
        ;;
      --answers | --registry)
        d_opts="$d_opts $1 $2"
        shift 2
        ;;
      *) break ;;
    esac
  done
  d_project=$TMP/$1
  shift
  # The options are split on purpose; temp paths carry no spaces.
  $SH "$SCRIPT" detect $d_opts "$TEMPLATE" "$d_project" "$@" \
    > "$TMP/$d_name.tsv" 2> "$TMP/$d_name.err"
}

# The hit KIND ITEM exists and has STATE.
hit_is() {  # NAME KIND ITEM STATE
  awk -F'\t' -v k="$2" -v i="$3" -v s="$4" '
    $1 == k && $2 == i { found = 1; ok = ($3 == s) }
    END { exit !(found && ok) }' "$TMP/$1.tsv"
}

no_hit() {  # NAME KIND ITEM
  ! awk -F'\t' -v k="$2" -v i="$3" '$1 == k && $2 == i { f = 1 } END { exit !f }' "$TMP/$1.tsv"
}

# The evidence of hit KIND ITEM contains TEXT.
evidence_has() {  # NAME KIND ITEM TEXT
  awk -F'\t' -v k="$2" -v i="$3" -v t="$4" '
    $1 == k && $2 == i && index($4, t) { f = 1 }
    END { exit !f }' "$TMP/$1.tsv"
}

no_state() {  # NAME STATE — no hit has STATE
  ! cut -f3 "$TMP/$1.tsv" | grep -qx -- "$2"
}

# The first line says that the slot of CODING-STANDARDS.md is STATE.
slot_first() {  # NAME STATE
  [ "$(sed -n 1p "$TMP/$1.tsv")" = "$(printf 'slot\tCODING-STANDARDS.md\t%s' "$2")" ]
}

# A complete result line, fields joined by tabs.
line_is() {  # NAME KIND ITEM STATE EVIDENCE
  grep -qxF -- "$(printf '%s\t%s\t%s\t%s' "$2" "$3" "$4" "$5")" "$TMP/$1.tsv"
}

# Answers for a project at its usual place.
project_answers() {  # PROJECT MODULE
  mkdir -p "$TMP/$1/.claude"
  answers "$TMP/$1/.claude/template-answers" "$2" private
}

run_detect_cases() {
  DS='<!-- module:coding-standards -->'
  DE='<!-- /module:coding-standards -->'

  # --- every reader, hits and non-hits ---------------------------------------------
  put dp/package.json '{\n  "name": "demo",\n  "scripts": { "express": "node x" },\n  "dependencies": {\n    "react": "^19.0.0",\n    "next": "15.0.0"\n  },\n  "devDependencies": { "prisma": "6.0.0" }\n}\n'
  put dp/apps/web/package.json '{"name":"web","dependencies":{"react-dom":"19","@prisma/client":"6"},"peerDependencies":{"hono":"4"}}'
  put dp/ignored/package.json '{"dependencies":{"koa":"2"}}\n'
  put dp/.gitignore 'ignored/\n'
  put dp/pyproject.toml '[project]\nname = "demo"\ndependencies = [\n  "FastAPI[standard]>=0.115",  # web\n  # "flask>=3",\n]\n\n[dependency-groups]\ndev = ["pytest", {include-group = "django"}]\n\n[tool.poetry.dependencies]\npython = "^3.12"\nLitestar = "^2"\n'
  put dp/requirements.txt '# pinned\n-r base.txt\nDjango>=5.1  # web\nhttps://example.com/pkg.whl\ngit+https://example.com/repo.git\n'
  put dp/go.mod 'module example.com/demo\n\ngo 1.23\n\nrequire github.com/go-chi/chi/v5 v5.1.0\n\nrequire (\n\tgithub.com/labstack/echo/v4 v4.12.0\n\tgithub.com/gin-gonic/gin v1.10.0 // indirect\n)\n'
  put dp/mise.toml '[tools]\njust = "1"\n"node" = "22"\npython = "3.14"\n\n[tools.go]\nversion = "1.23"\n\n[settings]\nlockfile = true\n'
  put dp/Dockerfile.prod 'FROM scratch\n'
  put dp/deploy/nginx/site.conf 'server {}\n'
  put dp/docs/compose-notes.md 'notes\n'
  put dp/.claude/template-base/compose.yaml 'services: {}\n'
  put dp/CODING-STANDARDS.md "# Standards\n$DS\n<!-- fragment:ts-node -->\nx\n<!-- /fragment:ts-node -->\n\n<!-- fragment:react -->\ny\n<!-- /fragment:react -->\n<!-- fragment:prisma --> is text, not a marker\n$DE\n<!-- fragment:nextjs -->\n"
  put dp/.claude/convention-overrides.md '# Convention Overrides\n\n## Files\n\n| Path | Kind | Reason | Since |\n|------|------|--------|-------|\n\n## Rules\n\n| Rule | Deviation | Reason | Since |\n|------|-----------|--------|-------|\n| `module:go` | Go only for one helper | reason | 2026-10-25 |\n| fragment:docker | images built elsewhere | reason | 2026-10-25 |\n| Living docs | other rule | reason | 2026-10-25 |\n'
  project_answers dp ts-node
  tgit "$TMP/dp" init -q
  tgit "$TMP/dp" add -A
  tgit "$TMP/dp" commit -q -m base
  put dp/compose.yaml 'services: {}\n'
  check "detect runs" dt d dp
  check "module of the answers: covered" hit_is d module ts-node covered
  check "several paths: first one plus count" \
    evidence_has d module ts-node 'file:package.json (apps/web/package.json +1)'
  check "missing module with every signal" line_is d module python missing \
    'file:pyproject.toml (pyproject.toml), file:requirements*.txt (requirements.txt), tool:python (mise.toml)'
  check "module declined by a Rules row" hit_is d module go declined
  check "[tools.NAME] table counts" evidence_has d module go 'tool:go (mise.toml)'
  check "modules come first" test "$(sed -n 1p "$TMP/d.tsv" | cut -f1)" = module
  check "fragment marker in the slot: covered" hit_is d fragment react covered
  check "fragment marker outside the slot does not count" hit_is d fragment nextjs missing
  check "fragment marker with text on its line does not count" hit_is d fragment prisma missing
  check "minified JSON and scoped names" evidence_has d fragment prisma 'npm:@prisma/client (apps/web/package.json)'
  check "peerDependencies count" evidence_has d fragment api-design 'npm:hono (apps/web/package.json)'
  refute "keys outside the dependency tables do not count" evidence_has d fragment api-design 'npm:express'
  refute "ignored files do not count" evidence_has d fragment api-design 'npm:koa'
  check "pyproject: extras dropped, name normalized" evidence_has d fragment api-design 'pypi:fastapi (pyproject.toml)'
  refute "pyproject: commented entry ignored" evidence_has d fragment api-design 'pypi:flask'
  check "inline table strings are not names; requirements read" \
    evidence_has d fragment api-design 'pypi:django (requirements.txt)'
  check "poetry keys count" evidence_has d fragment api-design 'pypi:litestar (pyproject.toml)'
  check "go.mod: single require with major suffix" evidence_has d fragment api-design 'go:github.com/go-chi/chi (go.mod)'
  check "go.mod: require block" evidence_has d fragment api-design 'go:github.com/labstack/echo (go.mod)'
  refute "go.mod: indirect requirement ignored" evidence_has d fragment api-design 'gin-gonic'
  check "fragment declined, backticks optional" hit_is d fragment docker declined
  check "file glob on the name" evidence_has d fragment docker 'file:Dockerfile* (Dockerfile.prod)'
  check "untracked file counts, snapshot does not" evidence_has d fragment docker 'file:compose.y*ml (compose.yaml)'
  check "file glob with a slash matches the path" line_is d fragment nginx missing 'file:*nginx/* (deploy/nginx/site.conf)'
  check "no signal, no hit" no_hit d fragment astro
  check "characteristic triggers are never detected" no_hit d fragment audit-logging
  check "characteristic triggers are never detected: cryptography" no_hit d fragment cryptography

  # --- characteristic fragments: listed in a full run only ---------------------------
  put dk/CODING-STANDARDS.md "# Standards\n$DS\n<!-- fragment:audit-logging -->\nx\n<!-- /fragment:audit-logging -->\n$DE\n"
  put dk/.claude/convention-overrides.md '## Rules\n\n| Rule | Deviation | Reason | Since |\n|---|---|---|---|\n| `fragment:cryptography` | no own crypto | reason | 2026-12-11 |\n'
  tgit "$TMP/dk" init -q
  tgit "$TMP/dk" add -A
  tgit "$TMP/dk" commit -q -m base
  check "characteristics: detect runs" dt k dk
  check "characteristic in the slot: covered, with its wording" \
    line_is k characteristic audit-logging covered 'service with user/admin mutations'
  check "characteristic with a Rules row: declined" \
    line_is k characteristic cryptography declined 'project encrypts, signs or manages keys itself'
  check "characteristics with --changed: detect runs" dt kc --changed dk
  check "--changed lists no characteristic" no_hit kc characteristic audit-logging
  check "characteristics with given signals: detect runs" dt ks dk npm:react
  check "given signals list no characteristic" no_hit ks characteristic cryptography
  put dk0/CODING-STANDARDS.md '# Standards\n'
  tgit "$TMP/dk0" init -q
  tgit "$TMP/dk0" add -A
  check "characteristics without slot or rows: detect runs" dt k0 dk0
  check "characteristic undecided: open" hit_is k0 characteristic cryptography open
  check "every characteristic undecided: open" hit_is k0 characteristic audit-logging open
  check "characteristic release: asks whether the project publishes versions" \
    line_is k0 characteristic release open 'project publishes numbered versions (releases)'

  # --- the standards slot: without it no fragment reaches the project (F-073) ---------
  put dsl/pyproject.toml '[project]\nname = "demo"\n'
  project_answers dsl python
  tgit "$TMP/dsl" init -q
  check "no CODING-STANDARDS.md: detect runs" dt sl0 dsl
  check "no CODING-STANDARDS.md: no slot line, the merge brings the file" no_hit sl0 slot CODING-STANDARDS.md
  check "no CODING-STANDARDS.md: a declared fragment is covered" hit_is sl0 fragment python-lang covered

  put dsl/CODING-STANDARDS.md "# Standards\n$DS\n$DE\n"
  check "slot without fragments: detect runs" dt sl1 dsl
  check "slot intact: no slot line" no_hit sl1 slot CODING-STANDARDS.md
  check "slot intact: a declared fragment is covered without its marker" \
    hit_is sl1 fragment python-lang covered

  put dsl/CODING-STANDARDS.md "# Standards\nThe slot $DS is gone.\n"
  check "no slot: detect runs" dt sl2 dsl
  check "no slot: the first line says so" slot_first sl2 missing
  check "no slot: a declared fragment is missing" hit_is sl2 fragment python-lang missing
  check "no slot: the module stays covered" hit_is sl2 module python covered

  put dsl/CODING-STANDARDS.md "# Standards\n$DS\n<!-- fragment:python-lang -->\nx\n<!-- /fragment:python-lang -->\n"
  check "slot never closed: detect runs" dt sl3 dsl
  check "slot never closed: broken" slot_first sl3 broken
  check "slot never closed: its fragment does not count" hit_is sl3 fragment python-lang missing
  put dsl/CODING-STANDARDS.md "# Standards\r\n  $DE  \r\n"
  check "slot never opened: detect runs" dt sl4 dsl
  check "slot never opened: broken" slot_first sl4 broken

  check "no slot, given signals: detect runs" dt sl5 dsl tool:python
  check "no slot, given signals: no slot line" no_hit sl5 slot CODING-STANDARDS.md
  check "no slot, given signals: a declared fragment is missing" hit_is sl5 fragment python-lang missing
  tgit "$TMP/dsl" add CODING-STANDARDS.md
  tgit "$TMP/dsl" commit -q -m base
  check "no slot, --changed: detect runs" dt sl6 --changed dsl
  check "no slot, --changed: no slot line" no_hit sl6 slot CODING-STANDARDS.md
  check "no slot, --changed: a declared fragment is missing" hit_is sl6 fragment python-lang missing
  put dsl/.claude/convention-overrides.md '## Rules\n\n| Rule | Deviation | Reason | Since |\n|---|---|---|---|\n| `fragment:python-lang` | own rules | reason | 2026-12-14 |\n'
  check "no slot, fragment declined: detect runs" dt sl7 dsl
  check "no slot: a declined fragment stays declined" hit_is sl7 fragment python-lang declined

  # --- rust-fuzz: the fuzz crate in the root folder is the signal (F-104b) ------------
  mkdir -p "$TMP/plain-rust"
  put df/Cargo.toml '[package]\nname = "x"\n'
  put df/crates/csv/fuzz/Cargo.toml '[package]\nname = "x-fuzz"\n'
  project_answers df rust
  tgit "$TMP/df" init -q
  check "rust without a fuzz crate: detect runs" dt f0 df
  check "a fuzz crate in another folder, which just fuzz does not use: no proposal" \
    no_hit f0 fragment rust-fuzz
  put df/fuzz/Cargo.toml '[package]\nname = "x-fuzz"\n'
  check "rust with a fuzz crate: detect runs" dt f1 df
  check "rust with a fuzz crate: the fragment is proposed" \
    line_is f1 fragment rust-fuzz missing 'file:fuzz/Cargo.toml (fuzz/Cargo.toml)'
  put df/CODING-STANDARDS.md "# Standards\n$DS\n<!-- fragment:rust-fuzz -->\nx\n<!-- /fragment:rust-fuzz -->\n$DE\n"
  check "rust with the fragment: detect runs" dt f2 df
  check "rust with the fragment: covered" hit_is f2 fragment rust-fuzz covered
  check "a planned fuzz crate: detect runs" dt f3 plain-rust file:fuzz/Cargo.toml
  check "a planned fuzz crate: the fragment is proposed" hit_is f3 fragment rust-fuzz missing

  # --- workspaces a module does not cover ---------------------------------------------
  # dw_is NAME FILE CONTENT MODULE SIGNAL — a project whose only manifest is FILE gets the
  # line that MODULE does not cover the workspace SIGNAL; SIGNAL none: it gets no such line.
  dw_is() {
    mkdir -p "$TMP/dw-$1"
    tgit "$TMP/dw-$1" init -q
    put "dw-$1/$2" "$3"
    dt "w-$1" "dw-$1" || return 1
    if [ "$5" = none ]; then
      no_state "w-$1" uncovered
    else
      line_is "w-$1" workspace "$4" uncovered "$5 ($2)"
    fi
  }
  check "workspace: pnpm" dw_is pnpm pnpm-workspace.yaml 'packages:\n  - "apps/*"\n' ts-node workspace:pnpm
  check "workspace: pnpm, below settings and with quotes" dw_is pnpm2 web/pnpm-workspace.yaml \
    '# settings\nautoInstallPeers: true\n"packages" : ["apps/*"]\n' ts-node workspace:pnpm
  check "workspace: no pnpm workspace with settings alone" dw_is pnpm3 pnpm-workspace.yaml \
    '# packages: none\nallowBuilds:\n  esbuild: true\ncatalogs:\n  packages:\n    react: "19"\n' ts-node none
  check "workspace: npm, also in minified JSON" dw_is npm package.json \
    '{"name":"x","workspaces":["apps/*"]}' ts-node workspace:npm
  check "workspace: npm, the form with an object" dw_is npm2 package.json \
    '{\n  "workspaces": { "packages": ["apps/*"] }\n}\n' ts-node workspace:npm
  check "workspace: no npm workspace by a key further down or a value" dw_is npm3 package.json \
    '{"name":"workspaces","config":{"workspaces":["apps/*"]},"files":["workspaces"]}' ts-node none
  check "workspace: uv" dw_is uv pyproject.toml \
    '[project]\nname = "x"\n\n[tool.uv.workspace]\nmembers = ["libs/*"]\n' python workspace:uv
  check "workspace: uv, as a key" dw_is uv2 pyproject.toml \
    '[tool.uv]\nworkspace = { members = ["libs/*"] }\n' python workspace:uv
  check "workspace: uv, as a dotted key" dw_is uv3 pyproject.toml \
    '[tool.uv]\nworkspace.members = ["libs/*"]\n' python workspace:uv
  check "workspace: no uv workspace by a source from one" dw_is uv4 pyproject.toml \
    '[tool.uv.sources]\nb = { workspace = true }\nworkspace = { path = "x" }\n' python none
  check "workspace: go" dw_is go go.work 'go 1.27\n\nuse ./svc\n' go workspace:go
  check "workspace: rust covers its own" dw_is cargo Cargo.toml '[workspace]\nmembers = ["a"]\n' rust none

  put dw/package.json '{"name":"x","private":true,"workspaces":["apps/*"]}\n'
  put dw/pnpm-workspace.yaml 'autoInstallPeers: true\n'
  project_answers dw ts-node
  tgit "$TMP/dw" init -q
  tgit "$TMP/dw" add -A
  tgit "$TMP/dw" commit -q -m base
  check "workspace --changed: detect runs" dt w0 --changed dw
  check "workspace --changed: the workspace HEAD had" no_state w0 uncovered
  put dw/pnpm-workspace.yaml 'autoInstallPeers: true\npackages:\n  - "apps/*"\n'
  check "workspace --changed: detect runs with a new one" dt w1 --changed dw
  check "workspace --changed: the new one alone" \
    line_is w1 workspace ts-node uncovered 'workspace:pnpm (pnpm-workspace.yaml)'
  check "workspace: one line for a module with two signals" dt w2 dw
  check "workspace: both signals in it" line_is w2 workspace ts-node uncovered \
    'workspace:pnpm (pnpm-workspace.yaml), workspace:npm (package.json)'
  check "workspace: the module itself stays covered" hit_is w2 module ts-node covered
  put dw/examples/pnpm-workspace.yaml 'packages:\n  - "demo"\n'
  check "workspace: detect runs with one more place" dt w5 dw
  check "workspace: every place is named, not only the first" line_is w5 workspace ts-node uncovered \
    'workspace:pnpm (examples/pnpm-workspace.yaml, pnpm-workspace.yaml), workspace:npm (package.json)'
  # Only the first line of a kind declares something; a later one is prose.
  cp -R "$TEMPLATE" "$TMP/dw-template"
  printf '\nSignals: `foo:bar` is prose.\nNot covered: `workspace:pnpm` too.\n' \
    >> "$TMP/dw-template/modules/go/MODULE.md"
  check "workspace: detect ignores a later line" eval \
    '$SH "$SCRIPT" detect "$TMP/dw-template" "$TMP/dw" > "$TMP/w6.tsv" 2> "$TMP/w6.err"'
  check "workspace: it declares nothing" no_hit w6 workspace go
  put dw.reg '## Rules\n\n| Rule | Deviation | Reason | Since |\n|---|---|---|---|\n| `module:ts-node` | tool language | reason | 2026-12-14 |\n'
  check "workspace: detect with a declined module runs" dt w3 --registry "$TMP/dw.reg" dw
  check "workspace: not for a declined module" no_state w3 uncovered
  mkdir -p "$TMP/plain-ws"
  check "workspace given: detect runs" dt w4 plain-ws workspace:uv
  check "workspace given: a planned one" line_is w4 workspace python uncovered 'workspace:uv (given)'
  refute "workspace given: an unknown kind is refused" dt x plain-ws workspace:cargo

  # --- --changed: only signals HEAD does not have ----------------------------------
  put dc/package.json '{\n  "dependencies": { "react": "19" }\n}\n'
  put dc/Dockerfile 'FROM scratch\n'
  put dc/go.mod 'module example.com/c\n\nrequire github.com/labstack/echo/v4 v4.12.0\n'
  project_answers dc docs-only
  tgit "$TMP/dc" init -q
  tgit "$TMP/dc" add -A
  tgit "$TMP/dc" commit -q -m base
  put dc/package.json '{\n  "dependencies": { "react": "19", "next": "15" }\n}\n'
  put dc/svc/Dockerfile.dev 'FROM scratch\n'
  put dc/go.mod 'module example.com/c\n\nrequire github.com/labstack/echo/v5 v5.0.0\n'
  put dc/pyproject.toml '[project]\ndependencies = ["flask"]\n'
  check "detect --changed runs" dt c --changed dc
  check "--changed: added dependency" line_is c fragment nextjs missing 'npm:next (package.json)'
  check "--changed: dependency HEAD had" no_hit c fragment react
  check "--changed: file signal HEAD had" no_hit c fragment docker
  check "--changed: new major of a known module path is not new" refute_go_evidence
  check "--changed: new untracked manifest" evidence_has c fragment api-design 'pypi:flask (pyproject.toml)'
  check "--changed: new module signal" line_is c module python missing 'file:pyproject.toml (pyproject.toml)'
  check "--changed: module signal HEAD had" no_hit c module ts-node
  put dn/package.json '{"dependencies":{"react":"19"}}\n'
  tgit "$TMP/dn" init -q
  check "--changed without HEAD: everything is new" dt n --changed dn
  check "--changed without HEAD: hit" hit_is n fragment react missing
  check "no answers: no module rows" no_hit n module ts-node
  check "no answers: note on stderr" err_mentions n 'module check skipped'

  # --- given signals ------------------------------------------------------------------
  check "detect with signals runs" dt g dp npm:next file:infra/Dockerfile pypi:Flask \
    go:github.com/labstack/echo/v5 tool:node
  check "given: dependency" line_is g fragment nextjs missing 'npm:next (given)'
  check "given: planned file matched by glob" line_is g fragment docker declined 'file:Dockerfile* (infra/Dockerfile)'
  check "given: PyPI name normalized" evidence_has g fragment api-design 'pypi:flask (given)'
  check "given: major suffix" evidence_has g fragment api-design 'go:github.com/labstack/echo (given)'
  check "given: module state from the answers" hit_is g module ts-node covered
  check "given: the tree is not read" no_hit g fragment react
  mkdir -p "$TMP/plain"
  check "given: no git needed" dt p plain npm:react
  check "given: hit in a plain folder" hit_is p fragment react missing
  check "given: no vitest, no vitest fragment" no_hit p fragment vitest
  check "given: vitest without the module ts-node runs" dt pv plain npm:vitest
  check "given: vitest without the module ts-node" line_is pv fragment vitest missing 'npm:vitest (given)'
  check "given: vitest with the module ts-node runs" dt gv dp npm:vitest
  check "given: vitest declared by the module ts-node" hit_is gv fragment vitest covered
  refute "unknown signal type refused" dt x dp nmp:next
  refute "signal without type refused" dt x dp react
  refute "signal without value refused" dt x dp npm:
  refute "--changed with signals refused" dt x --changed dp npm:next
  refute "scan outside git refused" dt x plain

  # --- stand-ins: answers and registry prepared outside .claude/ -----------------------
  put do/mise.toml '[tools]\npython = "3.14"\n'
  tgit "$TMP/do" init -q
  answers "$TMP/do.answers" docs-only private
  put do.reg '## Rules\n\n| Rule | Deviation | Reason | Since |\n|---|---|---|---|\n| `module:python` | tool language | stdlib scripts | 2026-10-25 |\n'
  check "detect with stand-ins runs" dt o --answers "$TMP/do.answers" --registry "$TMP/do.reg" do
  check "stand-ins: module check runs, decline read" hit_is o module python declined
  check "tool language: its language fragment missing" line_is o fragment python-lang missing \
    'tool:python (mise.toml)'
  check "without stand-ins: no answers, no module rows" dt o2 do
  check "without stand-ins: module check skipped" no_hit o2 module python
  answers "$TMP/dpy.answers" python private
  check "detect with the module's answers runs" dt o3 --answers "$TMP/dpy.answers" do
  check "declared by the module of the answers: covered without a marker" \
    hit_is o3 fragment python-lang covered
  check "without answers: the slot alone counts" hit_is o2 fragment python-lang missing
  refute "detect takes no --snapshot" ts detect --snapshot "$TMP/op.snap" "$TEMPLATE" "$TMP/do"

  # --- tools without a convention -----------------------------------------------------
  put du/mise.toml '[tools]\njust = "1"\nuv = "0"\npnpm = "11"\ngolangci-lint = "2"\ncargo-deny = "0"\npython = "3.14"\nruby = "3"\n"npm:markdownlint-cli2" = "0"\nterraform = "1"\n\n[tools.zig]\nversion = "0.14"\n\n[tools."cargo:ripgrep"]\nversion = "14"\n'
  put du/tools/.mise.toml '[tools]\nruby = "3"\n'
  put du/.claude/convention-overrides.md '## Rules\n\n| Rule | Deviation | Reason | Since |\n|---|---|---|---|\n| tool:terraform | infra only | no convention needed | 2026-10-25 |\n'
  project_answers du docs-only
  tgit "$TMP/du" init -q
  tgit "$TMP/du" add -A
  tgit "$TMP/du" commit -q -m base
  check "detect with unknown tools runs" dt u du
  check "characteristics after the hits, before the tools" awk -F'\t' '
    $1 == "module" || $1 == "fragment" { hits = NR }
    $1 == "characteristic" { if (!first) first = NR; last = NR }
    $1 == "tool" && !tools { tools = NR }
    END { exit !(first && tools && hits < first && last < tools) }' "$TMP/u.tsv"
  check "unknown tool, every mise file counted" line_is u tool ruby unknown 'tool:ruby (mise.toml +1)'
  check "unknown tool from a [tools.NAME] table" line_is u tool zig unknown 'tool:zig (mise.toml)'
  check "tool declined by a Rules row, backticks optional" hit_is u tool terraform declined
  for f_t in just uv pnpm golangci-lint cargo-deny python npm:markdownlint-cli2 cargo:ripgrep; do
    check "known or backend tool never reported: $f_t" no_hit u tool "$f_t"
  done
  check "tool lines come last" awk -F'\t' '$1 == "tool" { t = 1; next } t { bad = 1 } END { exit !(t && !bad) }' "$TMP/u.tsv"
  check "fragment hit before the tools" hit_is u fragment python-lang missing
  put du/mise.toml '[tools]\nruby = "3"\nzig = "0.14"\nnim = "2"\n'
  check "detect --changed with tools runs" dt uc --changed du
  check "--changed: added tool" line_is uc tool nim unknown 'tool:nim (mise.toml)'
  check "--changed: tool HEAD had" no_hit uc tool ruby
  check "--changed: tool HEAD had in a table" no_hit uc tool zig
  check "detect with tool signals runs" dt ug du tool:ruby tool:npm:foo tool:node
  check "given: unknown tool" line_is ug tool ruby unknown 'tool:ruby (given)'
  check "given: backend tool never reported" no_hit ug tool npm:foo
  check "given: known tool not reported" no_hit ug tool node
  put du.reg '## Rules\n\n| Rule | Deviation | Reason | Since |\n|---|---|---|---|\n| `tool:ruby` | helper only | reason | 2026-10-25 |\n'
  check "detect with a tool decline runs" dt ur --registry "$TMP/du.reg" du tool:ruby
  check "given: tool declined by the stand-in registry" hit_is ur tool ruby declined

  # --- rust: module and language fragment, no unknown tool (F-099) ------------------
  put dr/Cargo.toml '[package]\nname = "demo"\n'
  project_answers dr docs-only
  tgit "$TMP/dr" init -q
  check "rust: detect with Cargo.toml runs" dt r1 dr
  check "rust: module missing by Cargo.toml" line_is r1 module rust missing 'file:Cargo.toml (Cargo.toml)'
  check "rust: fragment missing by Cargo.toml" hit_is r1 fragment rust-lang missing
  put dm/mise.toml '[tools]\nrust = { version = "1", components = ["clippy"] }\n'
  project_answers dm docs-only
  tgit "$TMP/dm" init -q
  check "rust: detect with the mise tool runs" dt r2 dm
  check "rust: module missing by the tool" line_is r2 module rust missing 'tool:rust (mise.toml)'
  check "rust: fragment missing by the tool" hit_is r2 fragment rust-lang missing
  check "rust: no unknown tool" no_hit r2 tool rust
  answers "$TMP/drs.answers" rust private
  check "rust: detect with the rust module runs" dt r3 --answers "$TMP/drs.answers" dr
  check "rust: module covered" hit_is r3 module rust covered
  check "rust: fragment covered" hit_is r3 fragment rust-lang covered
  put dr.tool '## Rules\n\n| Rule | Deviation | Reason | Since |\n|---|---|---|---|\n| `tool:rust` | helper only | reason | 2026-12-01 |\n'
  check "rust: detect with an old tool decline runs" dt r4 --registry "$TMP/dr.tool" dm
  check "rust: an old tool decline does not decline the module" hit_is r4 module rust missing
  check "rust: an old tool decline does not decline the fragment" hit_is r4 fragment rust-lang missing
  put dr.both '## Rules\n\n| Rule | Deviation | Reason | Since |\n|---|---|---|---|\n| `module:rust` | tool language | reason | 2026-12-01 |\n| `fragment:rust-lang` | own rules | reason | 2026-12-01 |\n'
  check "rust: detect with both declines runs" dt r5 --registry "$TMP/dr.both" dm
  check "rust: module declined" hit_is r5 module rust declined
  check "rust: fragment declined" hit_is r5 fragment rust-lang declined

  # --- a fresh render detects only its own module ------------------------------------
  for f_m in ts-node python go rust docs-only; do
    render "fr-$f_m" "$f_m" private --seeds
    mkdir -p "$TMP/fr-$f_m/.claude"
    cp "$TMP/fr-$f_m.answers" "$TMP/fr-$f_m/.claude/template-answers"
    tgit "$TMP/fr-$f_m" init -q
    check "fresh $f_m: detect runs" dt "fr-$f_m.d" "fr-$f_m"
    check "fresh $f_m: nothing missing" no_state "fr-$f_m.d" missing
    check "fresh $f_m: no unknown tool" no_state "fr-$f_m.d" unknown
    check "fresh $f_m: no workspace" no_state "fr-$f_m.d" uncovered
    if [ "$f_m" = docs-only ]; then
      check "fresh docs-only: no hit at all, only the characteristics" \
        awk -F'\t' '$1 != "characteristic" { exit 1 }' "$TMP/fr-docs-only.d.tsv"
    else
      check "fresh $f_m: own module covered" hit_is "fr-$f_m.d" module "$f_m" covered
    fi
  done
}

# No go: signal in the evidence of api-design in the --changed run (echo/v4 → echo/v5).
refute_go_evidence() {
  ! evidence_has c fragment api-design 'go:'
}
