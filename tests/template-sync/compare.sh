# compare cases for tests/template-sync/run.sh — sourced, uses its helpers and those of
# sync.sh (ts, tgit, put, line_in, file_is, tree_sum). template-sync.sh compare (F-092):
# a project against a fresh render of the bundled template, without snapshot or merge.

# cp_project NAME — $TMP/NAME rendered from the template (python, public) with its answers
# and the stamp 3.0.0 below .claude/, a git work tree without a commit; the render alone
# stays in $TMP/NAME.render.
cp_project() {
  answers "$TMP/$1.answers" python public
  ts render --seeds "$TEMPLATE" "$TMP/$1.answers" "$TMP/$1.render" > /dev/null
  cp -R "$TMP/$1.render" "$TMP/$1"
  mkdir -p "$TMP/$1/.claude"
  cp "$TMP/$1.answers" "$TMP/$1/.claude/template-answers"
  printf '3.0.0\n' > "$TMP/$1/.claude/template-version"
  tgit "$TMP/$1" init -q
}

# cp_edit FILE AWK — FILE becomes what the awk program AWK makes of it.
cp_edit() {
  awk "$2" "$1" > "$1.edit"
  mv "$1.edit" "$1"
}

# cp_finding NAME AREA TARGET PART STATE [COUNT [REGISTRY]] — the findings of $TMP/NAME
# have exactly one line for TARGET and PART, with AREA, STATE and, when given, COUNT and
# REGISTRY.
cp_finding() {
  awk -F'\t' -v a="$2" -v t="$3" -v p="$4" -v s="$5" -v c="${6:-}" -v r="${7:-}" '
    $2 == t && $3 == p { n++; ok = ($1 == a) && ($4 == s) && (c == "" || $5 == c) && (r == "" || $6 == r) }
    END { exit !(n == 1 && ok) }' "$TMP/$1/findings.tsv"
}

# cp_no_finding NAME TARGET PART — no line for TARGET and PART.
cp_no_finding() {
  ! awk -F'\t' -v t="$2" -v p="$3" '$2 == t && $3 == p { found = 1 } END { exit !found }' \
    "$TMP/$1/findings.tsv"
}

# cp_header NAME LINE — the header block of $TMP/NAME has LINE.
cp_header() {
  sed -n '2,/^---$/p' "$TMP/$1/header.md" | grep -qxF -- "$2"
}

# cp_header_shape NAME — header.md is one header block: ---, then only "key: value"
# lines, then --- as its last line.
cp_header_shape() {
  awk '
    NR == 1 { ok = ($0 == "---"); next }
    $0 == "---" { closed = NR; next }
    closed || !/^[a-z][a-z-]*: [^ ]/ { ok = 0 }
    END { exit !(ok && closed == NR) }' "$TMP/$1/header.md"
}

# cp_porcelain DIR — what git status says about the work tree DIR, ignored files too.
cp_porcelain() {
  tgit "$1" status --porcelain --ignored
}

run_compare_cases() {
  cp_today=$(date +%Y-%m-%d)
  cp_kit=$(sed -n 's/.*"version"[ ]*:[ ]*"\([^"]*\)".*/\1/p' \
    "$ROOT/plugins/coding-kit/.claude-plugin/plugin.json" | sed -n 1p)

  # --- one project, the template files in every state (AC-1) -------------------------
  # Before the first commit: a target the history never has, and two files git ignores
  # (a managed and a seed file — they hold private notes below).
  cp_project cp
  rm "$TMP/cp/docs/adr/0000-template.md"
  printf '%s\n' /.claude/skills/README.md /docs/notes.md >> "$TMP/cp/.git/info/exclude"
  tgit "$TMP/cp" add -A
  tgit "$TMP/cp" commit -q -m init
  cp_commit=$(tgit "$TMP/cp" rev-parse --short HEAD)
  # A deviation, an addition, a deleted target, a deleted seed file with a zone, a
  # concretized adapt spot.
  cp_edit "$TMP/cp/CONTRIBUTING.md" 'NR == 1 { print "# Contributing to the demo"; next } { print }'
  printf '# own rule\n' >> "$TMP/cp/.editorconfig"
  rm "$TMP/cp/docs/adr/README.md" "$TMP/cp/features/INDEX.md"
  cp_edit "$TMP/cp/SECURITY.md" '
    !done && /<!-- template:adapt:/ { skip = 1 }
    skip { if (/-->/) { print "This demo handles no data."; skip = 0; done = 1 }; next }
    { print }'
  printf 'secret-note-xyz\n' >> "$TMP/cp/.claude/skills/README.md"
  cp_edit "$TMP/cp/docs/notes.md" '{ print } /^<!-- section:notes-head -->$/ { print "secret-seed-xyz" }'
  # Seed files: a differing zone with three lines outside it, a zone without its
  # markers, a zone whose template text mentions template:adapt in prose.
  printf '%s\n' '# Demo' 'Intro line' '<!-- section:readme-getting-started -->' 'Run it.' \
    '<!-- /section:readme-getting-started -->' '' 'Last line' > "$TMP/cp/README.md"
  cp_edit "$TMP/cp/CLAUDE.md" '!/^<!-- \/?section:claude-startup -->$/'
  cp_edit "$TMP/cp/.claude/convention-overrides.md" \
    '{ print } /^<!-- section:overrides-head -->$/ { print "Own note." }'
  # A fragment of the project's own in the standards slot.
  cp_edit "$TMP/cp/CODING-STANDARDS.md" '{ print } /^<!-- module:coding-standards -->$/ {
    print "<!-- fragment:own-rules -->"; print "Own rule."; print "<!-- /fragment:own-rules -->"
  }'
  cp_porcelain "$TMP/cp" > "$TMP/cp.porcelain"
  tree_sum cp > "$TMP/cp.sum"
  # An unchanged file with another time: a git status would now rewrite the index.
  touch -t 200001010000 "$TMP/cp/LICENSE"

  check "compare runs" \
    eval 'ts compare "$TEMPLATE" "$TMP/cp" "$TMP/cpo" > "$TMP/cpo.out" 2> "$TMP/cpo.err"'
  check "compare: the report path and whether git ignores it" \
    grep -qxF "$(printf 'report\tprivate/template-migration/comparison.md\tignored')" "$TMP/cpo.out"
  check "compare: a deviation" cp_finding cpo managed CONTRIBUTING.md - deviates '+1 -1' none
  check "compare: its hunk, counted from the project" \
    cp_finding cpo managed CONTRIBUTING.md hunk:1 deviates '+1 -1' none
  check "compare: the hunks of a deviation in hunks/" \
    grep -q "$(printf '^hunk\t1\t')" "$TMP/cpo/hunks/CONTRIBUTING.md.hunks"
  check "compare: an addition" cp_finding cpo managed .editorconfig - extends '+1 -0' none
  check "compare: a hunk that only adds is extends" \
    cp_finding cpo managed .editorconfig hunk:1 extends '+1 -0' none
  check "compare: a target deleted in the history is missing" \
    cp_finding cpo managed docs/adr/README.md - missing - none
  check "compare: a target the history never had is never-had" \
    cp_finding cpo managed docs/adr/0000-template.md - never-had - none
  check "compare: a hunk whose template side has an adapt marker is adapt" \
    cp_finding cpo managed SECURITY.md hunk:1 adapt '+1 -3' none
  check "compare: an unchanged target" cp_finding cpo managed AI-DISCLOSURE.md - unchanged - none
  check "compare: the slot content does not count for the file" \
    cp_finding cpo managed CODING-STANDARDS.md - unchanged - none
  check "compare: a managed copy git ignores is ignored, with its count" \
    cp_finding cpo managed .claude/skills/README.md - ignored '+1 -0' none
  check "compare: an ignored copy has no hunk lines" cp_no_finding cpo .claude/skills/README.md hunk:1
  refute "compare: an ignored copy has no hunks file" test -e "$TMP/cpo/hunks/.claude/skills/README.md.hunks"
  check "compare: a seed file that differs, with its lines outside the zones" \
    cp_finding cpo seed README.md - differs 3 none
  check "compare: a differing zone, counted from the project" \
    cp_finding cpo seed README.md section:readme-getting-started differs
  check "compare: the project's block of a differing zone" \
    test -f "$TMP/cpo/zones/section/readme-getting-started.project"
  check "compare: the template's block of a differing zone" \
    test -f "$TMP/cpo/zones/section/readme-getting-started.template"
  # The template text of this zone names template:adapt in prose: no marker.
  check "compare: a zone count counts from the project; adapt in prose is no marker" \
    cp_finding cpo seed .claude/convention-overrides.md section:overrides-head differs '+1 -0' none
  check "compare: zone text without its markers is bare" \
    cp_finding cpo seed CLAUDE.md section:claude-startup bare
  check "compare: an unchanged seed file" cp_finding cpo seed LICENSE - unchanged - none
  check "compare: a seed file the project deleted" \
    cp_finding cpo seed features/INDEX.md - missing - none
  check "compare: no zone lines for a file the project lacks" \
    cp_no_finding cpo features/INDEX.md section:index-head
  check "compare: a seed file git ignores is ignored" cp_finding cpo seed docs/notes.md - ignored
  check "compare: the zones of an ignored seed file keep their line" \
    cp_finding cpo seed docs/notes.md section:notes-head differs
  refute "compare: no blocks of an ignored seed file" \
    test -e "$TMP/cpo/zones/section/notes-head.project"
  refute "compare: nothing of an ignored copy in the output" grep -rq secret- "$TMP/cpo"
  check "compare: a fragment of the project's own is local" \
    cp_finding cpo slot CODING-STANDARDS.md fragment:own-rules local - none
  check "compare: its block" test -f "$TMP/cpo/zones/fragment/own-rules.project"
  check "compare: a fragment the template has as well" \
    cp_finding cpo slot CODING-STANDARDS.md fragment:python identical - none
  check "compare: soll/ is the render with the seed files" diff -r "$TMP/cp.render" "$TMP/cpo/soll"
  check "compare: the header block" cp_header_shape cpo
  check "compare: header date" cp_header cpo "date: $cp_today"
  check "compare: header kit version" cp_header cpo "kit-version: $cp_kit"
  check "compare: header stamp" cp_header cpo 'stamp: 3.0.0'
  check "compare: header answers present" cp_header cpo 'answers: present'
  check "compare: header module" cp_header cpo 'module: python'
  check "compare: header without fragments" cp_header cpo 'fragments: -'
  check "compare: header host" cp_header cpo 'host: github'
  check "compare: header visibility" cp_header cpo 'visibility: public'
  check "compare: header commit with uncommitted changes" cp_header cpo "commit: $cp_commit-dirty"
  check "compare: header without a run" cp_header cpo 'run-log: -'
  check "compare: header counts the hunks by state" cp_header cpo 'hunk: adapt 1, deviates 1, extends 1'
  check "compare: the same counts on stdout" \
    grep -qxF "$(printf 'count\thunk\tadapt\t1')" "$TMP/cpo.out"
  # The sum first: the git status below refreshes the index itself.
  tree_sum cp > "$TMP/cp.sum2"
  check "compare: nothing in the project changes, its git index neither" \
    cmp -s "$TMP/cp.sum" "$TMP/cp.sum2"
  cp_porcelain "$TMP/cp" > "$TMP/cp.porcelain2"
  check "compare: git status of the project stays as it was" \
    cmp -s "$TMP/cp.porcelain" "$TMP/cp.porcelain2"

  # --- a registry stand-in, an adapt marker in a zone, the protocol of a run ---------
  # A copy of the template whose README zone carries an adapt marker.
  mkdir -p "$TMP/cpk/.claude-plugin"
  cp "$ROOT/plugins/coding-kit/.claude-plugin/plugin.json" "$TMP/cpk/.claude-plugin/"
  cp -R "$TEMPLATE" "$TMP/cpk/template"
  cp_edit "$TMP/cpk/template/core/README.md" \
    '{ print } /^## Getting started$/ { print "<!-- template:adapt: how to run it -->" }'
  registry cp.reg '| `CONTRIBUTING.md` | keep | own title | 2026-12-09 |' \
    '| `SECURITY.md` | adapt | concretized | 2026-12-09 |' '| `README.md` | | own text | 2026-12-09 |'
  cp_log=private/template-migration/log-2026-12-09-3.0.0-to-3.13.0.md
  mkdir -p "$TMP/cp/private/template-migration"
  printf '%s\n' --- 'state: complete' --- > "$TMP/cp/$cp_log"
  check "compare with --registry and --run-log runs" \
    eval 'ts compare --registry "$TMP/cp.reg/.claude/convention-overrides.md" \
      --run-log "$cp_log" "$TMP/cpk/template" "$TMP/cp" "$TMP/cpr" > "$TMP/cpr.out"'
  check "compare --registry: the kind of the row on the file" \
    cp_finding cpr managed CONTRIBUTING.md - deviates '+1 -1' keep
  check "compare --registry: and on its hunks" cp_finding cpr managed CONTRIBUTING.md hunk:1 deviates '+1 -1' keep
  check "compare --registry: an adapt row" cp_finding cpr managed SECURITY.md - deviates '+1 -3' adapt
  check "compare --registry: a row without kind on a zone" \
    cp_finding cpr seed README.md section:readme-getting-started adapt '' registered
  check "compare: the run in the header" cp_header cpr 'run-log: log-2026-12-09-3.0.0-to-3.13.0.md'
  refute "compare: a run log outside the protocol folder is refused" \
    ts compare --run-log docs/log-x.md "$TEMPLATE" "$TMP/cp" "$TMP/cpr2"
  refute "compare: a run log that is not there is refused" \
    ts compare --run-log private/template-migration/log-none.md "$TEMPLATE" "$TMP/cp" "$TMP/cpr3"
  refute "compare: nothing written for a refused run log" test -e "$TMP/cpr3"

  # --- refusals: nothing written (AC-1) ----------------------------------------------
  put cpx/keep.txt 'x\n'
  tree_sum cpx > "$TMP/cpx.sum"
  refute "compare: an output folder that is not empty is refused" \
    ts compare "$TEMPLATE" "$TMP/cp" "$TMP/cpx"
  tree_sum cpx > "$TMP/cpx.sum2"
  check "compare: the output folder stays as it was" cmp -s "$TMP/cpx.sum" "$TMP/cpx.sum2"
  put cpn/README.md '# Mine\n'
  refute "compare: a project without answers needs --answers" \
    ts compare "$TEMPLATE" "$TMP/cpn" "$TMP/cpn-out"
  refute "compare: nothing written without answers" test -e "$TMP/cpn-out"
  answers "$TMP/cpn.bad" python public HOST=azure
  refute "compare: answers the render refuses" \
    ts compare --answers "$TMP/cpn.bad" "$TEMPLATE" "$TMP/cpn" "$TMP/cpn-bad"
  refute "compare: nothing written when the render refuses" test -e "$TMP/cpn-bad"
  refute "compare takes no --base" ts compare --base "$TMP/cp.render" "$TEMPLATE" "$TMP/cp" "$TMP/cpb"
  refute "compare needs three operands" ts compare "$TEMPLATE" "$TMP/cp"

  # --- derived answers outside git (EC-1) ---------------------------------------------
  answers "$TMP/cpn.answers" python private
  check "compare with --answers runs" \
    eval 'ts compare --answers "$TMP/cpn.answers" "$TEMPLATE" "$TMP/cpn" "$TMP/cpn-o" > "$TMP/cpn-o.out"'
  check "compare: answers derived" cp_header cpn-o 'answers: derived'
  check "compare: no stamp" cp_header cpn-o 'stamp: none'
  check "compare: outside git no commit" cp_header cpn-o 'commit: -'
  check "compare: outside git the report is not ignored" \
    grep -qxF "$(printf 'report\tprivate/template-migration/comparison.md\tnot-ignored')" "$TMP/cpn-o.out"
  check "compare: outside git a target the project lacks is missing" \
    cp_finding cpn-o managed CONTRIBUTING.md - missing - none
  check "compare: a seed file of the project" cp_finding cpn-o seed README.md - differs 1 none

  # --- a clean work tree without a rule for private/ ----------------------------------
  put cpc/README.md '# Mine\n'
  mkdir -p "$TMP/cpc/.claude"
  cp "$TMP/cpn.answers" "$TMP/cpc/.claude/template-answers"
  tgit "$TMP/cpc" init -q
  tgit "$TMP/cpc" add -A
  tgit "$TMP/cpc" commit -q -m init
  check "compare in a clean work tree runs" \
    eval 'ts compare "$TEMPLATE" "$TMP/cpc" "$TMP/cpc-o" > "$TMP/cpc-o.out"'
  check "compare: a clean commit" cp_header cpc-o "commit: $(tgit "$TMP/cpc" rev-parse --short HEAD)"
  check "compare: without a rule the report is not ignored" \
    grep -qxF "$(printf 'report\tprivate/template-migration/comparison.md\tnot-ignored')" "$TMP/cpc-o.out"
}
