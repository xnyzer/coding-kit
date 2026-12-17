# Render cases for tests/template-sync/run.sh — sourced, uses its helpers.

# filled_plainly RENDERED SOURCE — RENDERED is byte for byte SOURCE with the plain values
# of the escaping cases below, without the marker lines of its kept # blocks.
filled_plainly() {
  sed -e '/^# template:optional:[a-z0-9-]*$/d' -e '/^# \/template:optional:[a-z0-9-]*$/d' \
    -e 's/[{][{]PROJECT_NAME[}][}]/demo-app/g' -e 's/[{][{]LICENSE_SPDX[}][}]/Apache-2.0/g' \
    -e "s/[{][{]PROJECT_DESCRIPTION[}][}]/It's a tool: fast \\& small/g" "$2" | cmp -s - "$TMP/$1"
}

# lines_in_order FILE LINE… — each LINE occurs in FILE, every one after the one before.
lines_in_order() {
  lio_file=$TMP/$1
  shift
  lio_last=0
  for lio_line in "$@"; do
    lio_at=$(grep -nxF -- "$lio_line" "$lio_file" | head -n 1 | cut -d: -f1)
    [ -n "$lio_at" ] && [ "$lio_at" -gt "$lio_last" ] || return 1
    lio_last=$lio_at
  done
}

# conventions_zones FILE — the conventions of the project CLAUDE.md are five zones back to
# back behind claude-startup, each with its topic, the commit address in claude-git.
conventions_zones() {
  awk '
    function name(t) { sub(/^<!-- \/?section:/, "", t); sub(/ -->$/, "", t); return t }
    /^<!-- section:[a-z-]+ -->$/ {
      z = name($0); order = order " " z; adjacent[z] = (NR == closed + 1); inz = z
      next
    }
    /^<!-- \/section:[a-z-]+ -->$/ { closed = NR; inz = ""; next }
    inz != "" && first[inz] == "" && $0 != "" { first[inz] = $0 }
    inz == "claude-git" && index($0, "Commit email") { email = 1 }
    END {
      ok = order ~ / claude-startup claude-conventions claude-git claude-license claude-toolchain claude-privacy claude-workflow$/
      ok = ok && first["claude-conventions"] == "## Conventions" && first["claude-git"] ~ /^- Git:/
      ok = ok && first["claude-license"] ~ /^- License:/ && first["claude-toolchain"] ~ /^- Toolchain:/
      ok = ok && first["claude-privacy"] ~ /^- Secrets/ && email
      ok = ok && adjacent["claude-git"] && adjacent["claude-license"]
      ok = ok && adjacent["claude-toolchain"] && adjacent["claude-privacy"]
      exit !ok
    }' "$TMP/$1"
}

# two_blank_lines FILE — FILE has two empty lines in a row somewhere.
two_blank_lines() {
  awk 'prev == "" && $0 == "" && NR > 1 { found = 1 } { prev = $0 } END { exit !found }' "$TMP/$1"
}

# job_count FILE LINE N — LINE occurs exactly N times in FILE.
job_count() {
  [ "$(grep -cxF -- "$2" "$TMP/$1")" = "$3" ]
}

# same_action_pins FRAGMENT — the CI part of the fragment pins each of its actions like the
# core CI, commit and version comment, so the two never drift apart.
same_action_pins() {
  sap_uses=$(grep 'uses: ' "$TEMPLATE/modules/standards/$1.ci.yml") || return 1
  printf '%s\n' "$sap_uses" | while IFS= read -r sap_line; do
    grep -qxF -- "$sap_line" "$TEMPLATE/core/.github/workflows/ci.yml" || exit 1
  done
}

# job_of WORKFLOW JOB — the lines of one job, up to the next line indented like a job.
job_of() {
  awk -v job="  $2:" '$0 == job { f = 1; print; next } f && /^  [^ ]/ { exit } f' "$TMP/$1"
}

# job_has WORKFLOW JOB TEXT — some line of the job contains TEXT.
job_has() { job_of "$1" "$2" | grep -qF -- "$3"; }

# all_pinned FILE — FILE uses actions, and each by commit, with its version as a comment.
all_pinned() {
  grep -q 'uses: ' "$TMP/$1" &&
    ! grep 'uses: ' "$TMP/$1" | grep -qvE 'uses: [a-z-]+/[a-z-]+@[0-9a-f]{40} # v[0-9]+\.[0-9]+\.[0-9]+$'
}

# kept_blocks SOURCE KEEP DROP — SOURCE with the # block KEEP without its marker lines and
# without the block DROP, worked out apart from the script.
kept_blocks() {
  awk -v keep="$2" -v drop="$3" '
    { t = $0; gsub(/^ +| +$/, "", t) }
    t == "# template:optional:" keep || t == "# /template:optional:" keep { next }
    t == "# template:optional:" drop { out = 1; next }
    t == "# /template:optional:" drop { out = 0; next }
    !out' "$1"
}

# The workflow of the fragment release (F-117b): rw is the one of a module that builds
# archives (rust), rwp the one of a module without.
run_release_workflow_cases() {
  rw=rw-archives/.github/workflows/release.yml
  rwp=rw-python/.github/workflows/release.yml
  rw_source=$M/standards/release.workflow.yml
  check "release fragment, archives: renders" render rw-archives rust public FRAGMENTS=release
  check "release fragment, archives: the module builds them" contains rw-archives/justfile 'dist *systems='
  check "release fragment, archives on git: renders" render rw-git rust public HOST=git -OWNER FRAGMENTS=release
  check "release fragment, archives: exactly the parts for archives" \
    eval 'kept_blocks "$rw_source" archives no-archives | cmp -s - "$TMP/$rw"'
  for rw_module in docs-only python ts-node; do
    check "release fragment, $rw_module: renders" render "rw-$rw_module" "$rw_module" public FRAGMENTS=release
    check "release fragment, $rw_module: exactly the parts without archives" eval \
      'kept_blocks "$rw_source" no-archives archives | cmp -s - "$TMP/rw-$rw_module/.github/workflows/release.yml"'
    check "release fragment, $rw_module: ci.yml stays as it is" cmp -s \
      "$TMP/rw-$rw_module/.github/workflows/ci.yml" "$TMP/docs-pub/.github/workflows/ci.yml"
  done
  check "release fragment: the workflow is managed" \
    grep -qxF "$(printf '.github/workflows/release.yml\tmanaged\tmodule')" "$TMP/rw-python.tsv"
  check "release fragment: listing matches the files" listing_matches rw-python
  check "release fragment: after the language fragment" \
    slot_order rw-python/CODING-STANDARDS.md "python python-lang release"
  refute "without the release fragment: no workflow" has go/.github/workflows/release.yml
  refute "release fragment on git: no workflow" test -e "$TMP/rw-git/.github"
  check "release fragment on azure renders" render rw-azure go private HOST=azure -OWNER FRAGMENTS=release
  refute "release fragment on azure: no workflow" test -e "$TMP/rw-azure/.github"
  for rw_block in archives no-archives; do
    refute "OPTIONAL names $rw_block: refused" render "rw-$rw_block-listed" python public "OPTIONAL=$rw_block"
    check "OPTIONAL names $rw_block: explained" err_mentions "rw-$rw_block-listed" 'derived from the module'
  done

  for rw_file in "$rw" "$rwp"; do
    # It starts for a tag vX.Y.Z or by hand, for nothing else.
    check "release workflow: starts for a tag vX.Y.Z" whole_line "$rw_file" '    tags: ["v[0-9]+.[0-9]+.[0-9]+"]'
    check "release workflow: and by hand" whole_line "$rw_file" '  workflow_dispatch:'
    refute "release workflow: not for branches" contains "$rw_file" 'branches:'
    refute "release workflow: not for pull requests" contains "$rw_file" 'pull_request'

    # Rights: none by default, reading for the jobs that run code, writing only for
    # publish, which runs none.
    check "release workflow: no right by default" whole_line "$rw_file" 'permissions: {}'
    check "release workflow: publish may write" job_has "$rw_file" publish '      contents: write'
    check "release workflow: one right to write in all" job_count "$rw_file" '      contents: write' 1
    for rw_text in actions/checkout mise-action 'just ' 'sh scripts/'; do
      refute "release workflow: publish runs no code of the project ($rw_text)" \
        job_has "$rw_file" publish "$rw_text"
    done
    refute "release workflow: no cache action" contains "$rw_file" 'actions/cache'

    # The tag reaches commands only through the environment.
    check "release workflow: the tag stands in the environment" \
      whole_line "$rw_file" '  TAG: ${{ inputs.tag || github.ref_name }}'
    check "release workflow: and else only in the concurrency group" \
      test "$(grep -cE 'inputs\.tag|github\.ref_name' "$TMP/$rw_file")" = 2
    refute "release workflow: no command has the tag in its text" \
      eval 'grep -F "env.TAG" "$TMP/$rw_file" | grep -qv "^          ref: "'

    # Nothing is published unless everything before has passed: no job has a condition
    # that would let it run after a failure.
    check "release workflow: the gate, then the release check, then the notes" lines_in_order "$rw_file" \
      '      - run: just setup' '      - run: just check' '      - run: just release-check "$TAG"' \
      '      - run: sh scripts/release.sh notes "$TAG" > release-notes.md'
    check "release workflow: an existing release stops the run before that" \
      line_after "$rw_file" '          if gh release view "$TAG"' \
      '            echo "The release $TAG exists already; nothing was changed." >&2'
    refute "release workflow: no job runs under a condition" grep -qE '^ +if:' "$TMP/$rw_file"
    refute "release workflow: no failure is passed over" contains "$rw_file" 'continue-on-error'
    check "release workflow: publish has one needs" \
      test "$(job_of "$rw_file" publish | grep -c '^    needs: ')" = 1
    check "release workflow: every action is pinned" all_pinned "$rw_file"
  done
  check "release workflow: publish waits for both jobs" job_has $rw publish '    needs: [check, build]'
  check "release workflow: without archives for the one" job_has $rwp publish '    needs: check'

  for rw_job in check build; do
    check "release workflow: $rw_job may read" job_has $rw $rw_job '      contents: read'
    refute "release workflow: $rw_job may not write" job_has $rw $rw_job ': write'
    check "release workflow: $rw_job takes the state of the tag" \
      job_has $rw $rw_job '          ref: refs/tags/${{ env.TAG }}'
    check "release workflow: $rw_job leaves no token behind" \
      job_has $rw $rw_job '          persist-credentials: false'
    check "release workflow: $rw_job uses no cache" job_has $rw $rw_job '          cache: false'
  done
  for rw_action in actions/checkout jdx/mise-action; do
    check "release workflow: $rw_action like in ci.yml" eval \
      'test "$(grep -hF "uses: $rw_action@" "$TMP/$rw" "$TEMPLATE/core/.github/workflows/ci.yml" | sort -u | wc -l)" -eq 1'
  done

  # Archives: tested, then built, on a runner for each system.
  check "release workflow: build waits for check" job_has $rw build '    needs: check'
  check "release workflow: tests before the archives" lines_in_order $rw \
    '      - run: just test' '      - run: just dist ${{ matrix.systems }}'
  for rw_system in macos-arm64 macos-x64 linux-x64 linux-arm64 windows-x64; do
    check "release workflow: an archive for $rw_system" \
      test "$(job_of $rw build | grep '  systems: ' | grep -cw -- "$rw_system")" = 1
  done
  check "release workflow: the archives go to the release" \
    contains $rw 'gh release create "$TAG" --verify-tag --notes-file release-notes.md archives/*'
  check "release workflow: without archives only the notes" \
    whole_line $rwp '        run: gh release create "$TAG" --verify-tag --notes-file release-notes.md'
  refute "release workflow: without archives no runner but Linux" \
    grep -qiE 'macos|windows|matrix|just dist' "$TMP/$rwp"

  # The platforms the lock file must serve are known, without a question to the user.
  check "release workflow: lock-check runs" eval '$SH "$SCRIPT" lock-check "$TMP/rw-archives" > "$TMP/rwl.tsv"'
  for rw_ci in linux-x64:ubuntu-latest linux-arm64:ubuntu-24.04-arm macos-arm64:macos-latest windows-x64:windows-latest; do
    check "release workflow: lock-check knows ${rw_ci#*:}" grep -qxF \
      "$(printf 'ci\t%s\t%s\t.github/workflows/release.yml' "${rw_ci%%:*}" "${rw_ci#*:}")" "$TMP/rwl.tsv"
  done
  refute "release workflow: lock-check leaves nothing unknown" grep -q unknown "$TMP/rwl.tsv"

  # The update brings the file with the fragment and takes it along when the fragment goes.
  # A project that deletes a system keeps that when the template changes elsewhere.
  mkdir -p "$TMP/rw-new" "$TMP/rw-gone/.github/workflows" "$TMP/rw-gone/.claude/template-base/.github/workflows"
  check "release workflow: merge with the new fragment" \
    eval '$SH "$SCRIPT" merge "$TMP/rw-new" "$TMP/rw-python" "$TMP/rw-new.out" > "$TMP/rwn.tsv"'
  check "release workflow: comes as a new file" row_is rwn .github/workflows/release.yml new
  cp "$TMP/$rw" "$TMP/rw-gone/.github/workflows/release.yml"
  cp "$TMP/$rw" "$TMP/rw-gone/.claude/template-base/.github/workflows/release.yml.base"
  check "release workflow: merge without the fragment" \
    eval '$SH "$SCRIPT" merge "$TMP/rw-gone" "$TMP/pypub" "$TMP/rw-gone.out" > "$TMP/rwg.tsv"'
  check "release workflow: is offered for removal" row_is rwg .github/workflows/release.yml removed
  grep -v 'windows' "$TMP/$rw" > "$TMP/rw-gone/.github/workflows/release.yml"
  mkdir -p "$TMP/rw-next/.github/workflows"
  sed 's/retention-days: 7/retention-days: 5/' "$TMP/$rw" > "$TMP/rw-next/.github/workflows/release.yml"
  check "release workflow: merge with a changed template" \
    eval '$SH "$SCRIPT" merge "$TMP/rw-gone" "$TMP/rw-next" "$TMP/rw-next.out" > "$TMP/rwc.tsv"'
  check "release workflow: without a conflict" row_is rwc .github/workflows/release.yml merged 0
  refute "release workflow: the deleted system stays away" \
    contains rw-next.out/.github/workflows/release.yml 'windows'
  check "release workflow: the change arrives" \
    contains rw-next.out/.github/workflows/release.yml 'retention-days: 5'
}

run_render_cases() {
  M=$TEMPLATE/modules

  # docs-only, private, managed targets only
  check "docs-only renders" render docs docs-only private
  check "docs-only: listing matches the files" listing_matches docs
  check "docs-only: no placeholder left" no_placeholders docs
  check "docs-only: every managed core target" all_core_present docs private
  check "docs-only: managed only, no seed row" no_seed_rows docs
  refute "docs-only: no seed file" has docs/CLAUDE.md
  refute "private: no public-only file" has docs/CODE_OF_CONDUCT.md
  refute "docs-only: no CodeQL workflow" has docs/.github/workflows/codeql.yml
  check "docs-only: core justfile" same_but_first_line docs/justfile "$TEMPLATE/core/justfile"
  for_host "$TEMPLATE/core/CODING-STANDARDS.md" github cs.github
  check "docs-only: slot keeps its placeholder text" same_but_first_line docs/CODING-STANDARDS.md "$TMP/cs.github"

  # docs-only, public: public-only files, still no CodeQL (no language)
  check "docs-only public renders" render docs-pub docs-only public
  check "public: public-only file" has docs-pub/CODE_OF_CONDUCT.md
  check "docs-only public: every core target but CodeQL" all_core_present docs-pub public .github/workflows/codeql.yml
  refute "docs-only public: no CodeQL workflow" has docs-pub/.github/workflows/codeql.yml

  # ts-node, public
  check "ts-node renders" render ts ts-node public
  check "ts-node: listing matches the files" listing_matches ts
  check "ts-node: no placeholder left" no_placeholders ts
  check "ts-node: markers paired" markers_paired ts
  check "ts-node: every managed core target" all_core_present ts public
  check "ts-node: CodeQL language" contains ts/.github/workflows/codeql.yml "'javascript-typescript'"
  check "ts-node: CodeQL reads the code without a build" \
    whole_line ts/.github/workflows/codeql.yml "            build-mode: 'none'"
  for t_f in biome.json tsconfig.json tsconfig.build.json vitest.config.ts; do
    check "ts-node: managed module file $t_f" has "ts/$t_f"
  done
  check "ts-node: Biome refuses enum" contains ts/biome.json '"noEnum": "error"'
  check "ts-node: Biome wants interfaces for object shapes" \
    contains ts/biome.json '"useConsistentTypeDefinitions": "error"'
  refute "ts-node: seed module file left out" has ts/package.json
  check "ts-node: module justfile replaces the core one" same_but_first_line ts/justfile "$M/ts-node/justfile"
  check "ts-node: project name in the justfile head" contains ts/justfile demo-app
  check "ts-node: tools follow the core tools" tools_follow ts ts-node
  check "ts-node: gitignore part below its marker" line_after ts/.gitignore "# module:gitignore" "$(first_line "$M/ts-node/gitignore.part")"
  check "ts-node: module fragment opens the slot" line_after ts/CODING-STANDARDS.md "<!-- module:coding-standards -->" "<!-- fragment:ts-node -->"
  check "ts-node: vitest fragment closes the slot" line_before ts/CODING-STANDARDS.md "<!-- /module:coding-standards -->" "<!-- /fragment:vitest -->"
  check "ts-node: module fragment, language fragment, then vitest" slot_order ts/CODING-STANDARDS.md "ts-node typescript-lang vitest"
  # Tests against real services stay out of the gate and out of the build (F-089).
  check "ts-node: test runs only the unit project" whole_line ts/justfile "    pnpm exec vitest run --project unit"
  check "ts-node: test-integration runs the integration project" \
    line_after ts/justfile "test-integration:" "    pnpm exec vitest run --project integration"
  check "ts-node: unit drops the integration tests" \
    contains ts/vitest.config.ts 'exclude: [...configDefaults.exclude, "**/*.integration.test.ts"]'
  check "ts-node: integration files run one after another" \
    contains ts/vitest.config.ts 'fileParallelism: false,'
  check "ts-node: the build leaves out the test helpers" \
    contains ts/tsconfig.build.json '"src/test-support/**"'
  # Since TypeScript 6, types defaults to []: without it tsc knows neither process nor node:fs.
  check "ts-node: tsc loads the Node types" contains ts/tsconfig.json '"types": ["node"]'

  # go, public: the license gate runs in just check, not as an extra CI job (F-057)
  check "go renders" render go go public
  check "go: no placeholder left" no_placeholders go
  refute "go: no license job in the CI" contains go/.github/workflows/ci.yml 'license-check'
  check "go: check runs the license gate" contains go/justfile 'just license-check'
  refute "go: no @latest in the module" grep -rqF '@latest' "$M/go"
  # go build of a single main package writes a program into the project root — check
  # discards it, build installs programs into the ignored bin/ (and works for libraries)
  check "go: check build discards the program" contains go/justfile 'go build -o /dev/null ./...'
  check "go: build installs into bin/" contains go/justfile 'GOBIN="$PWD/bin" go install ./...'
  check "go: bin/ is ignored" contains go/.gitignore 'bin/'
  check "go: CodeQL language" contains go/.github/workflows/codeql.yml "'go'"
  check "go: CodeQL builds the code, Go has no mode none" \
    whole_line go/.github/workflows/codeql.yml "            build-mode: 'autobuild'"
  check "go: managed module file" has go/.golangci.yml
  # gofmt and goimports accept an import of the project itself among the third-party ones;
  # only gci with these sections reports it (F-119).
  check "go: gci enforces the import groups" lines_in_order go/.golangci.yml 'formatters:' \
    '  enable:' '    - goimports' '    - gci' '  settings:' '    gci:' '      sections:' \
    '        - standard' '        - default' '        - localmodule'
  refute "go: seed module file left out" has go/go.mod
  check "go: tools follow the core tools" tools_follow go go
  check "go: module fragment, then language fragment" slot_order go/CODING-STANDARDS.md "go go-lang"

  # rust, public: the same gate on every host, no extra CI job (F-099)
  check "rust with seeds renders" render rs rust public --seeds
  check "rust: listing matches the files" listing_matches rs
  check "rust: no placeholder left" no_placeholders rs
  check "rust: markers paired" markers_paired rs
  refute "rust: no .tmpl suffix left" tmpl_left rs
  for r_recipe in setup dev test lint format check build features-index bump-tools \
    license-check audit; do
    check "rust: recipe $r_recipe" grep -q "^$r_recipe:" "$TMP/rs/justfile"
  done
  check "rust: check runs the license gate" whole_line rs/justfile '    just license-check'
  check "rust: check runs cargo-deny without advisories" \
    whole_line rs/justfile '    cargo deny --workspace --locked check bans sources'
  check "rust: audit covers the workspace" \
    whole_line rs/justfile '    cargo deny --workspace --locked check advisories'
  check "rust: lint checks Cargo.toml first" line_after rs/justfile 'lint:' '    just manifest-check'
  check "rust: format leaves libraries outside the project alone" whole_line rs/justfile '    cargo fmt'
  check "rust: so does check" whole_line rs/justfile '    cargo fmt --check'
  check "rust: no extra CI job" cmp -s "$TMP/rs/.github/workflows/ci.yml" "$TMP/docs-pub/.github/workflows/ci.yml"
  check "rust: CodeQL language" contains rs/.github/workflows/codeql.yml "'rust'"
  check "rust: CodeQL reads the code without a build" \
    whole_line rs/.github/workflows/codeql.yml "            build-mode: 'none'"
  check "rust: Cargo.toml is a seed file" grep -qxF "$(printf 'Cargo.toml\tseed\tmodule')" "$TMP/rs.tsv"
  check "rust: deny.toml is managed" grep -qxF "$(printf 'deny.toml\tmanaged\tmodule')" "$TMP/rs.tsv"
  refute "rust: no second source of the toolchain version" has rs/rust-toolchain.toml
  r_pin=$(sed -n 's/^rust = { version = "\([0-9.]*\)".*/\1/p' "$M/rust/mise.part.toml")
  check "rust: rust-version matches the mise pin" whole_line rs/Cargo.toml "rust-version = \"$r_pin\""
  check "rust: tools follow the core tools" tools_follow rs rust
  check "rust: module fragment, then language fragment" slot_order rs/CODING-STANDARDS.md "rust rust-lang"
  check "rust: indentation of .rs files" line_after rs/.editorconfig '[*.rs]' 'indent_size = 4'
  check "rust on git renders" render rsg rust public --seeds HOST=git -OWNER
  refute "rust on git: no .github" test -e "$TMP/rsg/.github"
  check "rust on git: same recipes" cmp -s "$TMP/rsg/justfile" "$TMP/rs/justfile"
  check "rust on git: no placeholder left" no_placeholders rsg

  # python, public: the CodeQL workflow with its language and build mode
  check "python public renders" render pypub python public
  check "python public: CodeQL language" contains pypub/.github/workflows/codeql.yml "'python'"
  check "python public: CodeQL reads the code without a build" \
    whole_line pypub/.github/workflows/codeql.yml "            build-mode: 'none'"

  # python with seeds, graphiti kept, a characteristic fragment
  check "python with seeds renders" render py python private --seeds OPTIONAL=graphiti FRAGMENTS=audit-logging
  check "python: listing matches the files" listing_matches py
  check "python: no placeholder left" no_placeholders py
  check "python: markers paired" markers_paired py
  check "python: seed rows listed" has_seed_rows py
  check "python: package dir renamed" has py/src/demo_app/__init__.py
  check "python: empty marker file kept" has py/src/demo_app/py.typed
  refute "python: marker file stays empty" test -s "$TMP/py/src/demo_app/py.typed"
  check "python: seed file" has py/pyproject.toml
  check "python: graphiti zone kept" contains py/CLAUDE.md "<!-- section:claude-graphiti -->"
  check "python: auto memory off" contains py/.claude/settings.json '"autoMemoryEnabled": false'
  check "python: project notes" contains py/docs/notes.md "<!-- section:notes-head -->"
  check "python: CLAUDE.md imports the project notes" contains py/CLAUDE.md "@docs/notes.md"
  refute "python: optional markers removed" grep -rq "template:optional" "$TMP/py"
  check "python: description taken literally" contains py/README.md 'Demo & tools / a\b | c'
  check "python: blank line between fragments" line_after py/CODING-STANDARDS.md "<!-- /fragment:python -->" ""
  check "python: characteristic fragment follows" line_before py/CODING-STANDARDS.md "<!-- fragment:audit-logging -->" ""
  check "python: characteristic fragment closes the slot" line_before py/CODING-STANDARDS.md "<!-- /module:coding-standards -->" "<!-- /fragment:audit-logging -->"
  check "python: module, language, then FRAGMENTS" slot_order py/CODING-STANDARDS.md "python python-lang audit-logging"
  check "python: core §8 names the cryptography fragment" contains py/CODING-STANDARDS.md 'catalog fragment `cryptography` in §13'

  # a declared fragment in FRAGMENTS comes once; a tool language gets its language fragment
  check "declared fragment in FRAGMENTS renders" render pyd python private FRAGMENTS=python-lang
  check "declared fragment in FRAGMENTS: only once" slot_order pyd/CODING-STANDARDS.md "python python-lang"
  check "tool language renders" render tl docs-only private FRAGMENTS=python-lang
  check "tool language: language fragment alone" slot_order tl/CODING-STANDARDS.md "python-lang"
  refute "tool language: placeholder text replaced" contains tl/CODING-STANDARDS.md "No stack module instantiated"

  # a characteristic fragment comes only when FRAGMENTS names it
  check "cryptography in FRAGMENTS renders" render pyc python private FRAGMENTS=cryptography
  check "cryptography: module, language, then the fragment" slot_order pyc/CODING-STANDARDS.md "python python-lang cryptography"
  refute "cryptography: absent without its FRAGMENTS entry" contains py/CODING-STANDARDS.md "<!-- fragment:cryptography -->"

  # determinism
  check "same answers render again" render py2 python private --seeds OPTIONAL=graphiti FRAGMENTS=audit-logging
  check "rendering is deterministic (files)" diff -r "$TMP/py" "$TMP/py2"
  check "rendering is deterministic (listing)" cmp -s "$TMP/py.tsv" "$TMP/py2.tsv"

  # graphiti dropped: its zone goes, GROUP_ID is no longer needed
  check "without graphiti renders (no GROUP_ID)" render nog docs-only private --seeds -GROUP_ID
  refute "without graphiti: zone dropped" contains nog/CLAUDE.md "section:claude-graphiti"
  check "without graphiti: no placeholder left" no_placeholders nog
  check "without graphiti: auto memory off" contains nog/.claude/settings.json '"autoMemoryEnabled": false'
  check "without graphiti: project notes" contains nog/docs/notes.md "<!-- section:notes-head -->"
  check "without graphiti: CLAUDE.md imports the project notes" contains nog/CLAUDE.md "@docs/notes.md"

  # repository protection: its section and its pointer come only with OPTIONAL repo-protection
  check "repo-protection renders" render rprot docs-only public OPTIONAL=repo-protection
  check "repo-protection: section kept" contains rprot/CONTRIBUTING.md "## Repository protection"
  check "repo-protection: pointer at the force-push" \
    contains rprot/CONTRIBUTING.md "blocks that force-push; take its emergency path"
  refute "repo-protection: block markers removed" grep -rq "template:optional" "$TMP/rprot"
  refute "repo-protection: no two blank lines in a row" two_blank_lines rprot/CONTRIBUTING.md
  refute "without repo-protection: no section" contains py/CONTRIBUTING.md "Repository protection"
  refute "without repo-protection: no pointer" contains py/CONTRIBUTING.md "emergency path"
  refute "without repo-protection: no two blank lines in a row" two_blank_lines py/CONTRIBUTING.md

  # a stub module renders on docs-only level
  check "stub module renders" render java java private
  refute "stub module: no module files" has_module_rows java

  # Quotes and backslashes in the description, both also at its end: escaped in TOML, JSON
  # and Python strings, unchanged in Markdown (MANIFEST § Placeholders, F-099)
  esc_raw='Say "hi" from C:\temp\"'
  esc_str='Say \"hi\" from C:\\temp\\\"'
  for e_m in python ts-node rust; do
    check "escaping: $e_m renders" render "esc-$e_m" "$e_m" private --seeds \
      -PROJECT_DESCRIPTION "PROJECT_DESCRIPTION=$esc_raw"
    check "escaping: $e_m README unchanged" whole_line "esc-$e_m/README.md" "$esc_raw"
    check "escaping: $e_m CLAUDE.md unchanged" whole_line "esc-$e_m/CLAUDE.md" "$esc_raw"
  done
  check "escaping: pyproject.toml" whole_line esc-python/pyproject.toml "description = \"$esc_str\""
  check "escaping: __init__.py" whole_line esc-python/src/demo_app/__init__.py "\"\"\"$esc_str\"\"\""
  check "escaping: Cargo.toml" whole_line esc-rust/Cargo.toml "description = \"$esc_str\""
  check "escaping: package.json" whole_line esc-ts-node/package.json "  \"description\": \"$esc_str\","
  # Without these characters nothing is escaped.
  for e_m in python ts-node rust; do
    check "escaping: $e_m with a plain description renders" render "plain-$e_m" "$e_m" private --seeds \
      -PROJECT_DESCRIPTION "PROJECT_DESCRIPTION=It's a tool: fast & small"
  done
  check "escaping: plain pyproject.toml byte for byte" \
    filled_plainly plain-python/pyproject.toml "$M/python/files/pyproject.toml"
  check "escaping: plain __init__.py byte for byte" \
    filled_plainly plain-python/src/demo_app/__init__.py "$M"/python/files/src/*/__init__.py
  check "escaping: plain package.json byte for byte" \
    filled_plainly plain-ts-node/package.json "$M/ts-node/files/package.json"
  check "escaping: plain Cargo.toml byte for byte" \
    filled_plainly plain-rust/Cargo.toml "$M/rust/files/Cargo.toml.tmpl"

  # warnings and refusals
  check "unknown key renders" render typo docs-only private LANG_COMENTS=x
  check "unknown key: warning" err_mentions typo LANG_COMENTS
  refute "missing MODULE refused" render e1 docs-only private -MODULE
  check "missing MODULE: message" err_mentions e1 MODULE
  refute "unknown module refused" render e2 nope private
  refute "invalid visibility refused" render e3 docs-only internal
  refute "duplicate key refused" render e4 docs-only private OWNER=other
  refute "braces in a value refused" render e5 docs-only private -PROJECT_DESCRIPTION "PROJECT_DESCRIPTION=bad {{ x"
  refute "missing value refused" render e6 docs-only private -OWNER
  check "missing value: names the placeholder" err_mentions e6 OWNER
  refute "unknown fragment refused" render e7 docs-only private FRAGMENTS=nope
  refute "invalid optional name refused" render e8 docs-only private OPTIONAL=Bad_Name
  mkdir -p "$TMP/full" && : > "$TMP/full/x"
  answers "$TMP/full.answers" docs-only private
  refute "non-empty output dir refused" $SH "$SCRIPT" render "$TEMPLATE" "$TMP/full.answers" "$TMP/full"
  $SH "$SCRIPT" > /dev/null 2>&1
  check "no command: usage exit 2" test $? -eq 2
  $SH "$SCRIPT" render "$TEMPLATE" "$TMP/full.answers" > /dev/null 2>&1
  check "missing argument: usage exit 2" test $? -eq 2

  # --- host: targets and blocks per HOST (MANIFEST § Hosts, § Policies) --------------
  check "host github renders" render hgh go public --seeds HOST=github
  check "host missing renders" render hno go public --seeds
  check "host: missing HOST renders like github" diff -r "$TMP/hgh" "$TMP/hno"
  check "host github: exactly the github targets" core_exactly hgh public github
  check "host github: Go module path" grep -qx 'module github.com/octo/demo-app' "$TMP/hgh/go.mod"
  refute "host github: no target keeps the .tmpl suffix" tmpl_left hgh
  check "host github: noreply rule kept" contains hgh/CONTRIBUTING.md 'users.noreply.github.com'
  refute "host github: no block markers left" grep -rq template:optional "$TMP/hgh"
  check "host github: the conventions in five zones" conventions_zones hgh/CLAUDE.md

  # .tmpl: a source next to its suffixed twin has the same target — the render stops
  cp -R "$TEMPLATE" "$TMP/tpl-dup"
  cp "$TEMPLATE/modules/go/files/go.mod.tmpl" "$TMP/tpl-dup/modules/go/files/go.mod"
  awk '{ print } /^\| `go\.mod\.tmpl` \|/ { print "| `go.mod` | seed |" }' \
    "$TEMPLATE/modules/go/MODULE.md" > "$TMP/tpl-dup/modules/go/MODULE.md"
  t_template=$TEMPLATE
  TEMPLATE=$TMP/tpl-dup
  refute "tmpl twin renders" render tdup go public --seeds
  TEMPLATE=$t_template
  check "tmpl twin: names the target" err_mentions tdup 'two sources render to go.mod'

  # A module with a CodeQL language but without a build mode stops the render
  cp -R "$TEMPLATE" "$TMP/tpl-nomode"
  grep -v CODEQL_BUILD_MODE "$TEMPLATE/modules/go/MODULE.md" > "$TMP/tpl-nomode/modules/go/MODULE.md"
  t_template=$TEMPLATE
  TEMPLATE=$TMP/tpl-nomode
  refute "go without a CodeQL build mode renders" render tnomode go public
  TEMPLATE=$t_template
  check "no build mode: names the workflow" err_mentions tnomode 'codeql.yml'
  check "no build mode: names the placeholder" err_mentions tnomode 'CODEQL_BUILD_MODE'

  # ci.part.yml: no shipped module uses it now, a test module keeps the mechanism checked
  cp -R "$TEMPLATE" "$TMP/tpl-ci"
  printf '%s\n' '  extra-job:' '    runs-on: ubuntu-latest' > "$TMP/tpl-ci/modules/docs-only/ci.part.yml"
  t_template=$TEMPLATE
  TEMPLATE=$TMP/tpl-ci
  check "ci part renders" render tci docs-only public
  TEMPLATE=$t_template
  check "ci part: job below its marker" line_after tci/.github/workflows/ci.yml "# module:ci-jobs" '  extra-job:'

  # CI parts of fragments (F-078c): test fragments in the same copy. zz-alpha and zz-beta
  # bring a job, zz-gamma none; go declares zz-alpha, docs-only declares nothing. The CI
  # part of zz-alpha starts and ends with a blank line; it stands between two jobs, where
  # either would make two blank lines in a row.
  for t_frag in zz-alpha zz-beta zz-gamma zz-flow; do
    printf '%s\n' "<!-- fragment:$t_frag -->" "Rules of $t_frag." "<!-- /fragment:$t_frag -->" \
      > "$TMP/tpl-ci/modules/standards/$t_frag.md"
  done
  printf '%s\n' '' '  alpha-job:' '    runs-on: ubuntu-latest' '' > "$TMP/tpl-ci/modules/standards/zz-alpha.ci.yml"
  printf '%s\n' '  beta-job:' '    runs-on: ubuntu-latest' > "$TMP/tpl-ci/modules/standards/zz-beta.ci.yml"
  printf '%s\n' "name: Flow of {{""PROJECT_NAME}}" 'run: ${{ github.ref_name }}' \
    > "$TMP/tpl-ci/modules/standards/zz-flow.workflow.yml"
  awk '{ sub(/Standards fragments:\*\* `go-lang`/, "Standards fragments:** `go-lang`, `zz-alpha`, `zz-flow`"); print }' \
    "$TEMPLATE/modules/go/MODULE.md" > "$TMP/tpl-ci/modules/go/MODULE.md"
  TEMPLATE=$TMP/tpl-ci
  check "fragment ci parts render" render tcf docs-only public FRAGMENTS=zz-alpha,zz-gamma,zz-beta
  check "fragment ci parts: declared fragment renders" render tcd go public
  check "fragment ci parts: declared fragment in FRAGMENTS renders" render tcdd go public FRAGMENTS=zz-alpha,zz-flow
  check "fragment ci parts: host azure renders" render tcaz docs-only private HOST=azure -OWNER FRAGMENTS=zz-alpha
  check "fragment ci parts: host git renders" render tcgit docs-only public HOST=git -OWNER FRAGMENTS=zz-alpha
  TEMPLATE=$t_template
  check "fragment ci parts: module job, then the fragments in slot order" \
    lines_in_order tcf/.github/workflows/ci.yml '  extra-job:' '  alpha-job:' '  beta-job:'
  check "fragment ci parts: a blank line before the first fragment job" \
    line_before tcf/.github/workflows/ci.yml '  alpha-job:' ''
  check "fragment ci parts: a blank line before the next one" line_before tcf/.github/workflows/ci.yml '  beta-job:' ''
  refute "fragment ci parts: blank lines of a part are trimmed, never two in a row" \
    two_blank_lines tcf/.github/workflows/ci.yml
  refute "fragment ci parts: an inactive fragment brings no job" contains tcd/.github/workflows/ci.yml 'beta-job'
  check "fragment ci parts: without a module part the job follows the marker" \
    line_after tcd/.github/workflows/ci.yml "# module:ci-jobs" '  alpha-job:'
  check "fragment ci parts: declared twice, one job" job_count tcdd/.github/workflows/ci.yml '  alpha-job:' 1
  refute "fragment ci parts: host azure has no ci.yml" test -e "$TMP/tcaz/.github/workflows/ci.yml"
  refute "fragment ci parts: host git has no ci.yml" test -e "$TMP/tcgit/.github/workflows/ci.yml"
  check "fragment workflow part: a declared fragment brings it, also when FRAGMENTS names it again" \
    job_count tcdd.tsv "$(printf '.github/workflows/zz-flow.yml\tmanaged\tmodule')" 1
  check "fragment workflow part: placeholders are filled, expressions of GitHub stay" \
    lines_in_order tcd/.github/workflows/zz-flow.yml 'name: Flow of demo-app' 'run: ${{ github.ref_name }}'
  refute "fragment workflow part: an inactive fragment brings none" has tcf/.github/workflows/zz-flow.yml

  # The docker fragment brings its CI job (F-078d).
  check "docker fragment renders" render tdk go public FRAGMENTS=docker
  check "docker fragment: its job follows the marker" line_after tdk/.github/workflows/ci.yml \
    "# module:ci-jobs" '  # From the standards fragment docker: builds the image of the Dockerfile in the root'
  check "docker fragment: the job is there" contains tdk/.github/workflows/ci.yml '  docker-build:'
  refute "without the docker fragment: no docker job" contains go/.github/workflows/ci.yml 'docker-build'
  check "docker fragment on azure renders" render tdka go private HOST=azure -OWNER FRAGMENTS=docker
  refute "docker fragment on azure: no ci.yml" test -e "$TMP/tdka/.github/workflows/ci.yml"
  check "docker job pins its actions like the core CI" same_action_pins docker

  # The rust-fuzz fragment brings a job that fuzzes after a push (F-104b).
  check "rust-fuzz fragment renders" render trf rust public FRAGMENTS=rust-fuzz
  check "rust-fuzz fragment: after the language fragment" \
    slot_order trf/CODING-STANDARDS.md "rust rust-lang rust-fuzz"
  check "rust-fuzz fragment: its job follows the marker" line_after trf/.github/workflows/ci.yml \
    "# module:ci-jobs" '  # From the standards fragment rust-fuzz: fuzzes every target for a few seconds. Not for'
  check "rust-fuzz fragment: one job" job_count trf/.github/workflows/ci.yml '  fuzz:' 1
  check "rust-fuzz fragment: not for pull requests" \
    line_after trf/.github/workflows/ci.yml '  fuzz:' "    if: github.event_name != 'pull_request'"
  check "rust-fuzz fragment: the job runs the recipe" \
    whole_line trf/.github/workflows/ci.yml '      - run: just fuzz'
  check "rust-fuzz fragment: the module has the recipe" grep -q '^fuzz ' "$TMP/trf/justfile"
  refute "without the rust-fuzz fragment: no fuzz job" contains rs/.github/workflows/ci.yml 'just fuzz'
  check "rust-fuzz fragment on git renders" render trfg rust public HOST=git -OWNER FRAGMENTS=rust-fuzz
  refute "rust-fuzz fragment on git: no ci.yml" test -e "$TMP/trfg/.github/workflows/ci.yml"
  check "rust-fuzz job pins its actions like the core CI" same_action_pins rust-fuzz

  run_release_workflow_cases

  check "host git renders without OWNER" render hgit go public --seeds HOST=git -OWNER
  check "host git: listing matches the files" listing_matches hgit
  check "host git: exactly the git targets" core_exactly hgit public git
  refute "host git: no .github" test -e "$TMP/hgit/.github"
  refute "host git: no renovate.json" has hgit/renovate.json
  check "host git: public-only files still there" has hgit/CODE_OF_CONDUCT.md
  check "host git: no placeholder left" no_placeholders hgit
  check "host git: bare Go module" grep -qx 'module demo-app' "$TMP/hgit/go.mod"
  refute "host git: no block markers left" grep -rq template:optional "$TMP/hgit"
  check "host git: the conventions in five zones" conventions_zones hgit/CLAUDE.md
  refute "host git: no GitHub noreply rule" grep -rqF 'users.noreply.github.com' \
    "$TMP/hgit/CONTRIBUTING.md" "$TMP/hgit/CODING-STANDARDS.md" "$TMP/hgit/CLAUDE.md" \
    "$TMP/hgit/HOW-TO-CODE-WITH-CLAUDE.md"
  refute "host git: no GitHub security tab" grep -qF 'Security tab' \
    "$TMP/hgit/SECURITY.md" "$TMP/hgit/CODE_OF_CONDUCT.md"
  refute "host git: no CI gate" grep -qF 'CI must be green' \
    "$TMP/hgit/CONTRIBUTING.md" "$TMP/hgit/CODING-STANDARDS.md"
  check "host git: just check is the gate" contains hgit/CONTRIBUTING.md '`just check` must be green'
  check "host git: private reporting channel to adapt" contains hgit/SECURITY.md 'contact the maintainer privately'
  for_host "$TEMPLATE/core/SECURITY.md" git sec.git
  check "host git: SECURITY is the git variant" cmp -s "$TMP/hgit/SECURITY.md" "$TMP/sec.git"

  # azure: commit address and private reporting like git, pull requests and CI like
  # GitHub (F-052 R5); the pipeline, the PR template and renovate.json, no .github.
  check "host azure renders without OWNER" render haz go private --seeds HOST=azure -OWNER
  check "host azure: listing matches the files" listing_matches haz
  check "host azure: exactly the azure targets" core_exactly haz private azure
  refute "host azure: no .github" test -e "$TMP/haz/.github"
  check "host azure: pipeline is the template's" \
    cmp -s "$TMP/haz/azure-pipelines.yml" "$TEMPLATE/core/azure-pipelines.yml"
  check "host azure: PR template from the GitHub source" \
    cmp -s "$TMP/haz/.azuredevops/pull_request_template.md" "$TEMPLATE/core/.github/PULL_REQUEST_TEMPLATE.md"
  check "host azure: renovate.json" cmp -s "$TMP/haz/renovate.json" "$TEMPLATE/core/renovate.json"
  check "host azure: no placeholder left" no_placeholders haz
  check "host azure: bare Go module" grep -qx 'module demo-app' "$TMP/haz/go.mod"
  refute "host azure: no block markers left" grep -rq template:optional "$TMP/haz"
  check "host azure: the conventions in five zones" conventions_zones haz/CLAUDE.md
  refute "host azure: no GitHub noreply rule" grep -rqF 'users.noreply.github.com' \
    "$TMP/haz/CONTRIBUTING.md" "$TMP/haz/CODING-STANDARDS.md" "$TMP/haz/CLAUDE.md" \
    "$TMP/haz/HOW-TO-CODE-WITH-CLAUDE.md"
  check "host azure: commit address set for the project" \
    contains haz/CODING-STANDARDS.md 'Commit email = the address set for this project'
  check "host azure: CI is the gate" contains haz/CONTRIBUTING.md 'CI must be green'
  check "host azure: pull requests section" contains haz/CONTRIBUTING.md '## Pull requests'
  for_host "$TEMPLATE/core/SECURITY.md" azure sec.azure
  check "host azure: SECURITY is the azure variant" cmp -s "$TMP/haz/SECURITY.md" "$TMP/sec.azure"
  check "host azure: private reporting like git" cmp -s "$TMP/sec.azure" "$TMP/sec.git"
  check "host azure docs-only renders" render hazd docs-only private HOST=azure -OWNER
  check "host azure: same pipeline for go and docs-only" \
    cmp -s "$TMP/haz/azure-pipelines.yml" "$TMP/hazd/azure-pipelines.yml"
  check "host azure rust renders" render hazr rust private --seeds HOST=azure -OWNER
  check "host azure: no placeholder left in rust" no_placeholders hazr
  check "host azure: same pipeline for rust and docs-only" \
    cmp -s "$TMP/hazr/azure-pipelines.yml" "$TMP/hazd/azure-pipelines.yml"
  check "host azure: same rust recipes as on GitHub" cmp -s "$TMP/hazr/justfile" "$TMP/rs/justfile"
  refute "host azure public refused" render hazp docs-only public --seeds HOST=azure -OWNER
  check "host azure public: refusal names the reason" err_mentions hazp 'no public projects'

  refute "host: unknown HOST refused" render hx1 docs-only private HOST=gitlab
  check "host: refusal lists the hosts" err_mentions hx1 'github azure git'
  refute "host: empty HOST refused" render hx2 docs-only private HOST=
  refute "host: host block in OPTIONAL refused" render hx3 docs-only private OPTIONAL=host-git
  check "host: OPTIONAL refusal names the derivation" err_mentions hx3 'derived from HOST'

  run_updates_cases
  run_template_default_cases
  run_license_kind_cases
}

# --- dependency updates: renovate.json follows DEPENDENCY_UPDATES (F-074a) ----------------

# copy_without NAME FILE — a copy of the render NAME without FILE, in $TMP/NAME-without.
copy_without() {
  rm -rf "$TMP/$1-without"
  cp -R "$TMP/$1" "$TMP/$1-without"
  rm -f "$TMP/$1-without/$2"
}

run_updates_cases() {
  # Without the key a project renders as before: all where the host offers it, else none.
  # Private, so that docs-only — without a CodeQL language — has every core target.
  check "updates missing on github renders" render ukey docs-only private
  check "updates missing on github: renovate.json" \
    cmp -s "$TMP/ukey/renovate.json" "$TEMPLATE/core/renovate.json"
  check "updates all on github renders" render uall docs-only private DEPENDENCY_UPDATES=all
  check "updates all on github: exactly the targets" core_exactly uall private github all
  check "updates all: renders like the missing key" diff -r "$TMP/ukey" "$TMP/uall"
  refute "updates all: no warning about an unknown key" err_mentions uall 'not used by this template'
  check "updates empty renders" render uempty docs-only private DEPENDENCY_UPDATES=
  check "updates empty: renders like the missing key" diff -r "$TMP/ukey" "$TMP/uempty"
  copy_without uall renovate.json
  for uc_level in none alerts security; do
    check "updates $uc_level on github renders" render "u$uc_level" docs-only private \
      "DEPENDENCY_UPDATES=$uc_level"
    refute "updates $uc_level on github: no renovate.json" has "u$uc_level/renovate.json"
    check "updates $uc_level on github: exactly the targets" \
      core_exactly "u$uc_level" private github "$uc_level"
    check "updates $uc_level on github: everything else as with all" \
      diff -r "$TMP/uall-without" "$TMP/u$uc_level"
  done

  # azure offers none and all, git only none (without the key: the cases host azure and
  # host git above).
  check "updates all on azure renders" render uaza docs-only private HOST=azure -OWNER \
    DEPENDENCY_UPDATES=all
  check "updates all on azure: renovate.json" has uaza/renovate.json
  check "updates none on azure renders" render uazn docs-only private HOST=azure -OWNER \
    DEPENDENCY_UPDATES=none
  refute "updates none on azure: no renovate.json" has uazn/renovate.json
  check "updates none on azure: exactly the targets" core_exactly uazn private azure none
  refute "updates security on azure refused" render uazs docs-only private HOST=azure -OWNER \
    DEPENDENCY_UPDATES=security
  check "updates security on azure: the refusal names host and levels" \
    err_mentions uazs 'DEPENDENCY_UPDATES security is not offered on HOST azure (offered: none all)'
  check "updates security on azure: nothing written" test ! -e "$TMP/uazs"
  refute "updates alerts on azure refused" render uazl docs-only private HOST=azure -OWNER \
    DEPENDENCY_UPDATES=alerts
  check "updates none on git renders" render ugn docs-only public HOST=git -OWNER \
    DEPENDENCY_UPDATES=none
  check "updates none on git: exactly the targets" core_exactly ugn public git none
  refute "updates all on git refused" render uga docs-only public HOST=git -OWNER \
    DEPENDENCY_UPDATES=all
  check "updates all on git: the refusal names host and levels" \
    err_mentions uga 'DEPENDENCY_UPDATES all is not offered on HOST git (offered: none)'

  # Values that are no level.
  refute "updates: an unknown level refused" render ux1 docs-only public DEPENDENCY_UPDATES=weekly
  check "updates: the refusal lists the levels" \
    err_mentions ux1 "DEPENDENCY_UPDATES must be one of: none alerts security all — not 'weekly'"
  refute "updates: two levels refused" render ux2 docs-only public 'DEPENDENCY_UPDATES=alerts security'
  refute "updates: upper case refused" render ux3 docs-only public DEPENDENCY_UPDATES=All

  # The condition in MANIFEST: a level the script does not know stops the render.
  rm -rf "$TMP/tpl-upd"
  cp -R "$TEMPLATE" "$TMP/tpl-upd"
  sed 's/managed, updates:all/managed, updates:weekly/' "$TEMPLATE/MANIFEST.md" > "$TMP/tpl-upd/MANIFEST.md"
  uc_template=$TEMPLATE
  TEMPLATE=$TMP/tpl-upd
  refute "updates: an unknown level in MANIFEST stops the render" render uxm docs-only public
  TEMPLATE=$uc_template
  check "updates: the stop names the condition" err_mentions uxm "unknown condition 'updates:weekly'"
}

# --- template defaults (F-078a) ---------------------------------------------------------

run_template_default_cases() {
  check "python: setup installs all extras" whole_line py/justfile '    uv sync --all-extras'

  # The core texts are the same in the render of every module.
  for td in docs ts go rs py; do
    check "$td: bug report placeholder names no stack" whole_line \
      "$td/.github/ISSUE_TEMPLATE/bug_report.yml" \
      '      placeholder: e.g. operating system and version, runtime or toolchain and version'
    refute "$td: bug report without Node" contains "$td/.github/ISSUE_TEMPLATE/bug_report.yml" 'Node 24'
    check "$td: SECURITY.md states the support rule" contains "$td/SECURITY.md" \
      'Security fixes go into the latest release only'
    refute "$td: SECURITY.md has no version table" contains "$td/SECURITY.md" '| Version | Supported |'
    check "$td: section 13 names the origin of the contract" contains "$td/CODING-STANDARDS.md" \
      'of the manifest in the'
    refute "$td: CODING-STANDARDS.md names no MANIFEST.md" contains "$td/CODING-STANDARDS.md" 'MANIFEST.md'
    # F-078b: every check recipe runs the workflow lint.
    check "$td: check runs the workflow lint" contains "$td/justfile" '    sh scripts/workflow-lint.sh'
  done

  # Key material is ignored in a rendered project; a public certificate can still go in.
  check "key material case renders" render gi docs-only private
  git -C "$TMP/gi" init -q
  mkdir -p "$TMP/gi/fixtures"
  for td_file in server.key cert.pem store.p12 id.pfx app.jks release.keystore notes.txt \
    fixtures/ca.pem fixtures/test.pem; do
    : > "$TMP/gi/$td_file"
  done
  for td_file in server.key cert.pem store.p12 id.pfx app.jks release.keystore; do
    check "key material: $td_file is ignored" git -C "$TMP/gi" check-ignore -q "$td_file"
  done
  refute "key material: other files are not ignored" git -C "$TMP/gi" check-ignore -q notes.txt
  printf '%s\n' '!fixtures/ca.pem' >> "$TMP/gi/.gitignore"
  refute "key material: a ! line lets a certificate in" git -C "$TMP/gi" check-ignore -q fixtures/ca.pem
  check "key material: git add -f takes a certificate" git -C "$TMP/gi" add -f fixtures/test.pem
  refute "key material: a tracked certificate is not ignored" \
    git -C "$TMP/gi" check-ignore -q fixtures/test.pem
}

# --- license kinds follow LICENSE_SPDX (MANIFEST § Answers, § Policies, F-100) ----------

# The license files in the root of rendered NAME are exactly FILES (space-separated, in
# the order the shell sorts them; empty for none).
license_files() {  # NAME FILES
  lf_got=
  for lf_f in "$TMP/$1"/LICENSE*; do
    if [ -e "$lf_f" ]; then lf_got="$lf_got ${lf_f##*/}"; fi
  done
  [ "$lf_got" = "${2:+ $2}" ]
}

# The license files that README.md and CONTRIBUTING.md of NAME link or name in backticks
# are exactly FILES (space-separated, sorted), and each of them exists.
license_refs() {  # NAME FILES
  lr_got=$(awk '{
      s = $0
      while (match(s, /LICENSE(-[A-Z]+)?[`)]/)) {
        print substr(s, RSTART, RLENGTH - 1)
        s = substr(s, RSTART + RLENGTH)
      }
    }' "$TMP/$1/README.md" "$TMP/$1/CONTRIBUTING.md" | LC_ALL=C sort -u | tr '\n' ' ')
  [ "$lr_got" = "$2 " ] || return 1
  for lr_f in $2; do
    [ -f "$TMP/$1/$lr_f" ] || return 1
  done
}

# LICENSE-MIT of NAME is the template's text with the project name of the test answers.
mit_text_filled() {  # NAME
  sed 's/[{][{]PROJECT_NAME[}][}]/demo-app/g' "$TEMPLATE/core/LICENSE-MIT" | cmp -s - "$TMP/$1/LICENSE-MIT"
}

run_license_kind_cases() {
  # The test answers carry no YEAR: no license text may need it.
  refute "license: the test answers have no YEAR" grep -q '^YEAR=' "$TMP/rs.answers"

  # One license: LICENSE with the Apache text, README and CONTRIBUTING as before. The
  # renders above cover every full module (docs-only below) and every host.
  for l_name in rs rsg py hgh hgit haz hazr esc-ts-node; do
    check "one license ($l_name): only LICENSE" license_files "$l_name" LICENSE
  done
  check "one license: LICENSE is the template's" cmp -s "$TMP/rs/LICENSE" "$TEMPLATE/core/LICENSE"
  check "one license: the texts name only LICENSE" license_refs rs LICENSE
  check "one license: README line" whole_line rs/README.md 'Apache-2.0 — see [LICENSE](LICENSE).'
  check "one license: license sentence" contains rs/CONTRIBUTING.md 'licensed under **Apache-2.0** (see `LICENSE`)'
  refute "one license: no TBD sentence" contains rs/CONTRIBUTING.md "No license has been chosen"
  refute "one license: no block markers left" grep -rq template:optional "$TMP/rs"
  # Values that only look like the dual license are one license, as before (R1, EC-2).
  l_n=0
  for l_spdx in 'MIT' 'MIT or Apache-2.0' 'MIT AND Apache-2.0' 'MPL-2.0 OR MIT' \
    'MIT OR Apache-2.0 OR ISC' 'MIT  OR Apache-2.0'; do
    l_n=$((l_n + 1))
    check "one license [$l_spdx] renders" render "one$l_n" docs-only private --seeds \
      -LICENSE_SPDX "LICENSE_SPDX=$l_spdx"
    check "one license [$l_spdx]: only LICENSE" license_files "one$l_n" LICENSE
    check "one license [$l_spdx]: the texts name only LICENSE" license_refs "one$l_n" LICENSE
    check "one license [$l_spdx]: README line" whole_line "one$l_n/README.md" "$l_spdx — see [LICENSE](LICENSE)."
    check "one license [$l_spdx]: license sentence" \
      contains "one$l_n/CONTRIBUTING.md" "licensed under **$l_spdx** (see \`LICENSE\`)"
  done
  # A missing value is one license, too: the files that need it report it, as before.
  refute "license value missing refused" render lmiss docs-only private --seeds -LICENSE_SPDX
  check "license value missing: names the placeholder" err_mentions lmiss LICENSE_SPDX

  # Dual license on every full module and host, the two spellings in turn (R1, R2, R3).
  l_n=0
  for l_module in docs-only go python rust ts-node; do
    for l_host in github azure git; do
      l_n=$((l_n + 1))
      if [ $((l_n % 2)) -eq 1 ]; then l_spdx='MIT OR Apache-2.0'; else l_spdx='Apache-2.0 OR MIT'; fi
      l_vis=public
      if [ "$l_host" = azure ]; then l_vis=private; fi
      l_owner=
      if [ "$l_host" != github ]; then l_owner=-OWNER; fi
      l_name=dual-$l_module-$l_host
      # $l_owner is empty or one word, so it stays unquoted.
      check "dual license: $l_module on $l_host renders" render "$l_name" "$l_module" "$l_vis" \
        --seeds "HOST=$l_host" $l_owner -LICENSE_SPDX "LICENSE_SPDX=$l_spdx"
      check "dual license: $l_module on $l_host, both files, no LICENSE" \
        license_files "$l_name" 'LICENSE-APACHE LICENSE-MIT'
      check "dual license: $l_module on $l_host, the texts name both files" \
        license_refs "$l_name" 'LICENSE-APACHE LICENSE-MIT'
      check "dual license: $l_module on $l_host, listing matches the files" listing_matches "$l_name"
      check "dual license: $l_module on $l_host, no placeholder left" no_placeholders "$l_name"
      refute "dual license: $l_module on $l_host, no block markers left" \
        grep -rq template:optional "$TMP/$l_name"
      check "dual license: $l_module on $l_host, spelling kept" \
        contains "$l_name/CONTRIBUTING.md" "licensed under **$l_spdx**:"
      # The package fields (R4).
      case $l_module in
        python)
          check "dual license: python on $l_host, license field" \
            whole_line "$l_name/pyproject.toml" "license = \"$l_spdx\""
          check "dual license: python on $l_host, license files" \
            whole_line "$l_name/pyproject.toml" 'license-files = ["LICENSE*"]'
          ;;
        rust)
          check "dual license: rust on $l_host, license field" \
            whole_line "$l_name/Cargo.toml" "license = \"$l_spdx\""
          ;;
      esac
    done
  done
  check "dual license: LICENSE-APACHE is the Apache LICENSE" \
    cmp -s "$TMP/dual-docs-only-github/LICENSE-APACHE" "$TEMPLATE/core/LICENSE"
  check "dual license: LICENSE-MIT is the template's text" mit_text_filled dual-docs-only-github
  check "dual license: copyright line" \
    whole_line dual-docs-only-github/LICENSE-MIT 'Copyright (c) The demo-app contributors'
  check "dual license: one copyright line" \
    test "$(grep -c '^Copyright' "$TMP/dual-docs-only-github/LICENSE-MIT")" -eq 1
  refute "dual license: no bracket placeholder in LICENSE-MIT" \
    contains dual-docs-only-github/LICENSE-MIT '['
  refute "dual license: no owner in the license files" grep -q octo \
    "$TMP/dual-docs-only-github/LICENSE-MIT" "$TMP/dual-docs-only-github/LICENSE-APACHE"
  check "dual license: README names both licenses" \
    contains dual-docs-only-github/README.md 'MIT OR Apache-2.0 — at your option, either the MIT License'
  check "dual license: contributions under both" \
    contains dual-docs-only-github/CONTRIBUTING.md 'licensed under both, as above, without any additional terms'
  refute "dual license: no one-license sentence" \
    contains dual-docs-only-github/CONTRIBUTING.md '(see `LICENSE`)'
  # Both spellings give the same files (EC-1).
  check "dual license reversed renders" render dual-rev docs-only public --seeds \
    -LICENSE_SPDX 'LICENSE_SPDX=Apache-2.0 OR MIT'
  check "dual license reversed: same listing" cmp -s "$TMP/dual-rev.tsv" "$TMP/dual-docs-only-github.tsv"
  for l_f in LICENSE-MIT LICENSE-APACHE; do
    check "dual license reversed: same $l_f" cmp -s "$TMP/dual-rev/$l_f" "$TMP/dual-docs-only-github/$l_f"
  done
  check "dual license reversed: README keeps the spelling" \
    contains dual-rev/README.md 'Apache-2.0 OR MIT — at your option'

  # Open license: no license file, README says so, CONTRIBUTING as before (R2, R3). Every
  # full module once, every host at least once.
  for l_pair in docs-only:github go:azure python:git rust:azure ts-node:github; do
    l_module=${l_pair%%:*}
    l_host=${l_pair#*:}
    l_name=tbd-$l_module
    l_owner=
    if [ "$l_host" != github ]; then l_owner=-OWNER; fi
    # $l_owner is empty or one word, so it stays unquoted.
    check "TBD license: $l_module on $l_host renders" render "$l_name" "$l_module" private --seeds \
      "HOST=$l_host" $l_owner -LICENSE_SPDX LICENSE_SPDX=TBD
    check "TBD license: $l_module on $l_host, no license file" license_files "$l_name" ''
    check "TBD license: $l_module on $l_host, README line" \
      whole_line "$l_name/README.md" 'License: TBD — no license has been chosen yet.'
    refute "TBD license: $l_module on $l_host, README links no license file" \
      contains "$l_name/README.md" '](LICENSE'
    check "TBD license: $l_module on $l_host, TBD sentence" \
      contains "$l_name/CONTRIBUTING.md" "No license has been chosen yet (TBD)"
    refute "TBD license: $l_module on $l_host, no pointer to a LICENSE file" \
      contains "$l_name/CONTRIBUTING.md" '(see `LICENSE'
    refute "TBD license: $l_module on $l_host, no block markers left" \
      grep -rq template:optional "$TMP/$l_name"
    check "TBD license: $l_module on $l_host, no placeholder left" no_placeholders "$l_name"
  done
  # No license fields while the license is open: Cargo and uv refuse "TBD", and
  # license-files fails the build without a license file (R4).
  refute "TBD license: no license fields in pyproject.toml" \
    grep -qE '^license(-files)? =' "$TMP/tbd-python/pyproject.toml"
  refute "TBD license: no license field in Cargo.toml" grep -qE '^license(-files)? =' "$TMP/tbd-rust/Cargo.toml"
  check "TBD license: pyproject.toml keeps its other fields" \
    whole_line tbd-python/pyproject.toml 'requires-python = ">=3.15"'
  check "TBD license: Cargo.toml keeps its other fields" whole_line tbd-rust/Cargo.toml 'readme = "README.md"'

  # One license: the field as chosen, in Python with the license files (R4). The block
  # markers in the sources are # comments, gone from the result.
  check "one license: python license field" whole_line py/pyproject.toml 'license = "Apache-2.0"'
  check "one license: python license files" whole_line py/pyproject.toml 'license-files = ["LICENSE*"]'
  check "one license: rust license field" whole_line rs/Cargo.toml 'license = "Apache-2.0"'
  refute "one license: no license-files in Cargo.toml" contains rs/Cargo.toml 'license-files'
  check "one license: # markers in pyproject.toml source" \
    grep -qx '# template:optional:license' "$TEMPLATE/modules/python/files/pyproject.toml"
  check "one license: # markers in Cargo.toml source" \
    grep -qx '# template:optional:license' "$TEMPLATE/modules/rust/files/Cargo.toml.tmpl"
  refute "one license: no # markers left in pyproject.toml" contains py/pyproject.toml 'template:optional'
  refute "one license: no # markers left in Cargo.toml" contains rs/Cargo.toml 'template:optional'

  # A # block opened but not closed, or opened inside another, stops the render.
  cp -R "$TEMPLATE" "$TMP/tpl-hash"
  printf '%s\n' '# template:optional:license' 'x = 1' >> "$TMP/tpl-hash/modules/python/files/pyproject.toml"
  l_template=$TEMPLATE
  TEMPLATE=$TMP/tpl-hash
  refute "unclosed # block refused" render lhash1 python private --seeds
  TEMPLATE=$l_template
  check "unclosed # block: names the file" \
    err_mentions lhash1 'unbalanced or nested template:optional block in pyproject.toml'
  awk '{ print } /^# template:optional:license$/ { print "# template:optional:graphiti" }' \
    "$TEMPLATE/modules/rust/files/Cargo.toml.tmpl" > "$TMP/tpl-hash/modules/rust/files/Cargo.toml.tmpl"
  TEMPLATE=$TMP/tpl-hash
  refute "nested # block refused" render lhash2 rust private --seeds
  TEMPLATE=$l_template
  check "nested # block: names the file" \
    err_mentions lhash2 'unbalanced or nested template:optional block in Cargo.toml'

  # The license blocks are derived, never listed (EC-15).
  for l_block in license license-single license-dual license-tbd; do
    refute "license block $l_block in OPTIONAL refused" render "e9-$l_block" docs-only private \
      "OPTIONAL=$l_block"
    check "license block $l_block: refusal names the derivation" \
      err_mentions "e9-$l_block" 'derived from LICENSE_SPDX'
  done

  # An unknown license condition in the MANIFEST stops the render, also without --seeds.
  cp -R "$TEMPLATE" "$TMP/tpl-lic"
  awk '/^\| `core\/LICENSE-MIT` \|/ { sub(/license:dual/, "license:triple") } { print }' \
    "$TEMPLATE/MANIFEST.md" > "$TMP/tpl-lic/MANIFEST.md"
  l_template=$TEMPLATE
  TEMPLATE=$TMP/tpl-lic
  refute "unknown license condition refused" render lcond docs-only private
  TEMPLATE=$l_template
  check "unknown license condition: names it" err_mentions lcond "unknown condition 'license:triple'"
}
