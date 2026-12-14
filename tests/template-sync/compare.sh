# compare cases for tests/template-sync/run.sh — sourced, uses its helpers and those of
# sync.sh (ts, tgit, put, registry, tree_sum). template-sync.sh compare (F-092, F-108): a
# project against a fresh render of the bundled template, without snapshot or merge.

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
# have exactly one line for AREA, TARGET and PART, with STATE and, when given, COUNT and
# REGISTRY.
cp_finding() {
  awk -F'\t' -v a="$2" -v t="$3" -v p="$4" -v s="$5" -v c="${6:-}" -v r="${7:-}" '
    $1 == a && $2 == t && $3 == p { n++; ok = ($4 == s) && (c == "" || $5 == c) && (r == "" || $6 == r) }
    END { exit !(n == 1 && ok) }' "$TMP/$1/findings.tsv"
}

# cp_no_finding NAME AREA TARGET PART — no line for AREA, TARGET and PART.
cp_no_finding() {
  ! awk -F'\t' -v a="$2" -v t="$3" -v p="$4" '
    $1 == a && $2 == t && $3 == p { found = 1 } END { exit !found }' "$TMP/$1/findings.tsv"
}

# cp_key NAME AREA TARGET PART — the key of that line.
cp_key() {
  awk -F'\t' -v a="$2" -v t="$3" -v p="$4" '$1 == a && $2 == t && $3 == p { print $7 }' \
    "$TMP/$1/findings.tsv"
}

# cp_since NAME KEY SINCE [PART] — the line with KEY is SINCE (and has PART, when given).
cp_since() {
  awk -F'\t' -v k="$2" -v s="$3" -v p="${4:-}" '
    $7 == k { n++; ok = ($9 == s) && (p == "" || $3 == p) }
    END { exit !(n == 1 && ok) }' "$TMP/$1/findings.tsv"
}

# cp_all NAME FIELD VALUE… — every line has one of the VALUEs in FIELD (and there are
# lines).
cp_all() {
  ca_name=$1 ca_field=$2
  shift 2
  [ -s "$TMP/$ca_name/findings.tsv" ] \
    && awk -F'\t' -v f="$ca_field" -v vs=" $* " '
      index(vs, " " $f " ") == 0 { bad = 1 } END { exit bad }' "$TMP/$ca_name/findings.tsv"
}

# cp_report NAME [KEY] — a previous report from the findings of $TMP/NAME: a header
# block, then an entry with its comment line per finding that gets one (since not -),
# except KEY, whose entry lacks the line.
cp_report() {
  printf '%s\n' --- 'date: 2026-12-01' 'kit-version: 3.13.0' --- '' '## Managed Dateien'
  awk -F'\t' -v skip="${2:-}" '
    $9 == "-" || $9 == "gone" { next }
    { print "### " $2 " " $3 }
    $7 != skip { print "<!-- finding " $7 " " $8 " -->" }' "$TMP/$1/findings.tsv"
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
  printf '%s\n' /.claude/skills/README.md /docs/notes.md /.claude/instructions.md \
    >> "$TMP/cp/.git/info/exclude"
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
  # Leftovers: a target of the table of removed targets, an old format git ignores (it
  # holds private notes), files of the project's own in folders of managed targets — and
  # files the template expects there or that live in seed folders, the root or the
  # contract files.
  printf '# Progress\n' > "$TMP/cp/PROGRESS.md"
  printf 'secret-legacy-xyz\n' > "$TMP/cp/.claude/instructions.md"
  printf 'name: release\n' > "$TMP/cp/.github/workflows/release.yml"
  printf 'echo own\n' > "$TMP/cp/scripts/own.sh"
  printf '# F-001\n' > "$TMP/cp/features/F-001-demo.md"
  printf '# 1. Use x\n' > "$TMP/cp/docs/adr/0001-use-x.md"
  printf 'x = 1\n' > "$TMP/cp/tests/test_extra.py"
  printf '# Guide\n' > "$TMP/cp/docs/guide.md"
  printf 'own:\n' > "$TMP/cp/Makefile"
  # A workspace the module python does not cover.
  mkdir "$TMP/cp/work"
  printf '[tool.uv.workspace]\nmembers = ["libs/*"]\n' > "$TMP/cp/work/pyproject.toml"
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
  check "compare: an ignored copy has no hunk lines" \
    cp_no_finding cpo managed .claude/skills/README.md hunk:1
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
    cp_no_finding cpo seed features/INDEX.md section:index-head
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
  # The render with every file named NAME.render, as compare leaves it.
  cp -R "$TMP/cp.render" "$TMP/cp.render-sfx"
  find "$TMP/cp.render-sfx" -type f -exec sh -c 'for f do mv "$f" "$f.render"; done' sh {} +
  check "compare: render/ is the render with the seed files, each file with .render" \
    diff -r "$TMP/cp.render-sfx" "$TMP/cpo/render"
  check "compare: no CLAUDE.md or CLAUDE.local.md in the output" \
    eval '! find "$TMP/cpo" \( -name CLAUDE.md -o -name CLAUDE.local.md \) | grep -q .'
  refute "compare: no soll/ any more" test -e "$TMP/cpo/soll"
  check "compare: a target of the table of removed targets, whatever the stamp" \
    cp_finding cpo legacy PROGRESS.md - removed - none
  check "compare: an old instructions file git ignores is ignored" \
    cp_finding cpo legacy .claude/instructions.md - ignored - none
  check "compare: a second workflow is the project's own" \
    cp_finding cpo legacy .github/workflows/release.yml - own - none
  check "compare: a script of the project's own" cp_finding cpo legacy scripts/own.sh - own - none
  for cp_t in features/F-001-demo.md docs/adr/0001-use-x.md tests/test_extra.py docs/guide.md \
    Makefile .claude/template-answers .claude/template-version .github/workflows/ci.yml; do
    check "compare: $cp_t is no leftover" cp_no_finding cpo legacy "$cp_t" -
  done
  check "compare: the stamp against the kit" cp_finding cpo contract - stamp differs - -
  check "compare: lock-check without a lock file" \
    cp_finding cpo contract - lock-check:lockfile missing - -
  check "compare: lock-check platforms" cp_finding cpo contract - lock-check:platforms set - -
  check "compare: detect" cp_finding cpo contract - detect:module:python covered - -
  check "compare: host" cp_finding cpo contract - host git/none - -
  check "compare: a recipe of the standard set" \
    cp_finding cpo contract - recipe-check:recipe:features-index present - -
  check "compare: a gate of check" cp_finding cpo contract - recipe-check:gate:license-check called - -
  for cp_c in lock-check recipe-check detect host; do
    check "compare: the lines of $cp_c" test -s "$TMP/cpo/contract/$cp_c.tsv"
  done
  check "compare: the characteristic lines stand in contract/" \
    grep -q "$(printf '^characteristic\t')" "$TMP/cpo/contract/detect.tsv"
  refute "compare: a characteristic is no finding" \
    grep -q 'detect:characteristic:' "$TMP/cpo/findings.tsv"
  check "compare: the workspace line stands in contract/" grep -qxF \
    "$(printf 'workspace\tpython\tuncovered\tworkspace:uv (work/pyproject.toml)')" \
    "$TMP/cpo/contract/detect.tsv"
  refute "compare: a workspace is no finding" \
    grep -q 'detect:workspace:' "$TMP/cpo/findings.tsv"
  check "compare: a deviation without a row" \
    cp_finding cpo registry CONTRIBUTING.md - unregistered - none
  check "compare: a deleted target without a row" \
    cp_finding cpo registry docs/adr/README.md - unregistered - none
  check "compare: an addition needs no row" cp_no_finding cpo registry .editorconfig -
  check "compare: every finding has key, checksum and since" \
    awk -F'\t' 'NF != 9 || $7 == "" || $8 !~ /^[0-9]+$/ { bad = 1 } END { exit bad }' \
    "$TMP/cpo/findings.tsv"
  check "compare: without --previous every finding is new or without an entry" \
    cp_all cpo 9 new -
  check "compare: a finding with an entry is new" cp_since cpo managed:docs/adr/README.md new
  check "compare: an unchanged finding gets no entry" cp_since cpo seed:LICENSE -
  check "compare: a managed file with hunks gets no entry" cp_since cpo managed:CONTRIBUTING.md -
  check "compare: its hunk does" cp_since cpo "$(cp_key cpo managed CONTRIBUTING.md hunk:1)" new
  check "compare: a managed copy git ignores has no hunks and gets an entry" \
    cp_since cpo managed:.claude/skills/README.md new
  check "compare: a seed file that differs gets no entry" cp_since cpo seed:README.md -
  check "compare: its differing zone does" \
    cp_since cpo 'seed:README.md#section:readme-getting-started' new
  check "compare: a fragment the template has as well gets no entry" \
    cp_since cpo 'slot:CODING-STANDARDS.md#fragment:python' -
  check "compare: a stamp that differs gets an entry" cp_since cpo contract:-#stamp new
  check "compare: detect covered gets no entry" cp_since cpo contract:-#detect:module:python -
  check "compare: lock-check platforms set gets no entry" cp_since cpo contract:-#lock-check:platforms -
  check "compare: the host gets no entry" cp_since cpo contract:-#host -
  check "compare: a recipe that is there gets no entry" \
    cp_since cpo contract:-#recipe-check:recipe:features-index -
  check "compare: a gate that is called gets no entry" \
    cp_since cpo contract:-#recipe-check:gate:license-check -
  check "compare: an unregistered deviation gets an entry" cp_since cpo registry:CONTRIBUTING.md new
  check "compare: a leftover git ignores gets an entry" cp_since cpo legacy:.claude/instructions.md new
  refute "compare: since does not count -" grep -q "$(printf '^since\t-\t')" "$TMP/cpo.out"
  check "compare: the key of a file" test "$(cp_key cpo managed CONTRIBUTING.md -)" = managed:CONTRIBUTING.md
  check "compare: the key of a hunk holds no number" \
    eval 'case $(cp_key cpo managed CONTRIBUTING.md hunk:1) in
      "managed:CONTRIBUTING.md#hunk:"[0-9]*) ;;
      *) false ;;
    esac'
  check "compare: header without a previous comparison" cp_header cpo 'previous: -'
  check "compare: stdout without a previous comparison" \
    grep -qxF "$(printf 'previous\t-')" "$TMP/cpo.out"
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

  # --- the same project again, against the report of the first run (AC-4 of F-108) ---
  cp_report cpo > "$TMP/cp.prev0.md"
  check "compare against its own report runs" \
    eval 'ts compare --previous "$TMP/cp.prev0.md" "$TEMPLATE" "$TMP/cp" "$TMP/cpo2" > "$TMP/cpo2.out"'
  check "compare again: every entry is same, nothing new or gone" cp_all cpo2 9 same -
  refute "compare again: no since line for new" grep -q "$(printf '^since\tnew\t')" "$TMP/cpo2.out"
  check "compare again: the header counts the entries as same" \
    eval 'sed -n "2,/^---\$/p" "$TMP/cpo2/header.md" | grep -q "^since: same [0-9]*\$"'

  # --- a registry stand-in, an adapt marker in a zone, the protocol of a run ---------
  # A copy of the template whose README zone carries an adapt marker.
  mkdir -p "$TMP/cpk/.claude-plugin"
  cp "$ROOT/plugins/coding-kit/.claude-plugin/plugin.json" "$TMP/cpk/.claude-plugin/"
  cp -R "$TEMPLATE" "$TMP/cpk/template"
  cp_edit "$TMP/cpk/template/core/README.md" \
    '{ print } /^## Getting started$/ { print "<!-- template:adapt: how to run it -->" }'
  registry cp.reg '| `CONTRIBUTING.md` | keep | own title | 2026-12-09 |' \
    '| `SECURITY.md` | adapt | concretized | 2026-12-09 |' '| `README.md` | | own text | 2026-12-09 |' \
    '| `AI-DISCLOSURE.md` | | kept as is | 2026-12-09 |' '| `docs/old.md` | skip | gone | 2026-12-09 |'
  printf '%s\n' '| `module:go` | no Go module | scripts only | 2026-12-09 |' \
    "$(printf '| Docs\tin English | all | readers | 2026-12-09 |')" \
    >> "$TMP/cp.reg/.claude/convention-overrides.md"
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
  check "compare --registry: a row whose target still deviates" \
    cp_finding cpr registry CONTRIBUTING.md - deviates - keep
  check "compare --registry: a row whose target no longer deviates" \
    cp_finding cpr registry AI-DISCLOSURE.md - no-deviation - registered
  check "compare --registry: a row without a target" cp_finding cpr registry docs/old.md - no-target - skip
  check "compare --registry: a rules row that declines a proposal" \
    cp_finding cpr registry module:go rule declines - -
  check "compare --registry: a tab in a rules cell becomes a blank" \
    cp_finding cpr registry 'Docs in English' rule rule - -
  check "compare --registry: a registered deviation is not unregistered" \
    cp_finding cpr registry SECURITY.md - deviates - adapt
  refute "compare: a run log outside the protocol folder is refused" \
    ts compare --run-log docs/log-x.md "$TEMPLATE" "$TMP/cp" "$TMP/cpr2"
  refute "compare: a run log that is not there is refused" \
    ts compare --run-log private/template-migration/log-none.md "$TEMPLATE" "$TMP/cp" "$TMP/cpr3"
  refute "compare: nothing written for a refused run log" test -e "$TMP/cpr3"

  # --- the previous comparison (AC-2) -----------------------------------------------
  # A report of the first run with a comment line per entry, except one entry (its
  # finding counts as new), and an entry the project no longer has.
  {
    cp_report cpo legacy:PROGRESS.md
    printf '%s\n' '### GONE.md' '<!-- finding managed:GONE.md 1 -->'
  } > "$TMP/cp.prev.md"
  cp_ec_old=$(cp_key cpo managed .editorconfig hunk:1)
  cp_sec_hunk=$(cp_key cpo managed SECURITY.md hunk:1)
  cp_contrib_hunk=$(cp_key cpo managed CONTRIBUTING.md hunk:1)
  # A new hunk before the old one, two deviations taken back, a new own file, a row
  # for a deviation.
  cp_edit "$TMP/cp/.editorconfig" 'NR == 1 { print "# top rule" } { print }'
  cp "$TMP/cp.render/SECURITY.md" "$TMP/cp/SECURITY.md"
  cp "$TMP/cp.render/docs/adr/README.md" "$TMP/cp/docs/adr/README.md"
  printf 'echo other\n' > "$TMP/cp/scripts/other.sh"
  printf 'on: push\n' >> "$TMP/cp/.github/workflows/release.yml"
  registry cp.reg2 '| `CONTRIBUTING.md` | | own title | 2026-12-09 |'
  check "compare --previous runs" \
    eval 'ts compare --previous "$TMP/cp.prev.md" \
      --registry "$TMP/cp.reg2/.claude/convention-overrides.md" \
      "$TEMPLATE" "$TMP/cp" "$TMP/cpv" > "$TMP/cpv.out"'
  check "compare --previous: a finding without an entry stays -" cp_since cpv seed:LICENSE -
  check "compare --previous: an unchanged entry is same" \
    cp_since cpv managed:docs/adr/0000-template.md same
  check "compare --previous: an unchanged zone is same" \
    cp_since cpv 'seed:README.md#section:readme-getting-started' same
  check "compare --previous: a new row makes a hunk changed" \
    cp_since cpv "$cp_contrib_hunk" changed
  check "compare --previous: a hunk stays same behind a new hunk" \
    cp_since cpv "$cp_ec_old" same hunk:2
  check "compare --previous: the new hunk is new" \
    test "$(awk -F'\t' '$2 == ".editorconfig" && $3 == "hunk:1" { print $9 }' "$TMP/cpv/findings.tsv")" = new
  check "compare --previous: a new own file is new" cp_since cpv legacy:scripts/other.sh new
  check "compare --previous: an own file whose content changed is changed" \
    cp_since cpv legacy:.github/workflows/release.yml changed
  check "compare --previous: an own file as it was is same" cp_since cpv legacy:scripts/own.sh same
  check "compare --previous: a hunk taken back is gone" cp_since cpv "$cp_sec_hunk" gone
  check "compare --previous: a row no longer needed is gone" \
    cp_since cpv registry:docs/adr/README.md gone
  check "compare --previous: an unregistered deviation taken back is gone" \
    cp_since cpv registry:SECURITY.md gone
  check "compare --previous: a key only the previous report has is gone" \
    cp_since cpv managed:GONE.md gone
  check "compare --previous: a restored target loses its entry and is gone" \
    cp_since cpv managed:docs/adr/README.md gone
  check "compare --previous: and keeps its line with its state" \
    cp_finding cpv managed docs/adr/README.md - unchanged - none
  check "compare --previous: an unregistered deviation that got a row is gone" \
    cp_since cpv registry:CONTRIBUTING.md gone
  check "compare --previous: an entry without its comment line counts as new" \
    cp_since cpv legacy:PROGRESS.md new
  check "compare --previous: the date in the header" cp_header cpv 'previous: 2026-12-01'
  check "compare --previous: the date on stdout" \
    grep -qxF "$(printf 'previous\t2026-12-01')" "$TMP/cpv.out"
  check "compare --previous: the numbers by since on stdout" \
    grep -qxF "$(printf 'since\tgone\t6')" "$TMP/cpv.out"
  # A report written by hand: no comment lines, and one whose key holds a tab.
  printf '%s\n' '# Report written by hand' '- CONTRIBUTING.md deviates' \
    "$(printf '<!-- finding a\tb 1 -->')" > "$TMP/cp.hand.md"
  check "compare --previous without comment lines runs" \
    eval 'ts compare --previous "$TMP/cp.hand.md" "$TEMPLATE" "$TMP/cp" "$TMP/cph" > /dev/null'
  check "compare --previous: without comment lines every entry is new, none gone" \
    cp_all cph 9 new -
  check "compare --previous: a report without date" cp_header cph 'previous: unknown'
  refute "compare --previous needs a file" \
    ts compare --previous "$TMP/none.md" "$TEMPLATE" "$TMP/cp" "$TMP/cpn2"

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
  check "compare: without mise.toml a line instead of lock-check" \
    cp_finding cpn-o contract - lock-check no-mise-toml - -
  check "compare: without mise.toml an entry" cp_since cpn-o contract:-#lock-check new
  check "compare: without mise.toml the line of lock-check stands in contract/" \
    file_is cpn-o/contract/lock-check.tsv 'mise\tnone\n'
  check "compare: without a justfile one line" \
    cp_finding cpn-o contract - recipe-check no-justfile - -
  check "compare: without a justfile an entry" cp_since cpn-o contract:-#recipe-check new
  check "compare: outside git detect does not run" cp_finding cpn-o contract - detect no-git - -
  check "compare: outside git no files of the project's own" \
    eval '! cut -f4 "$TMP/cpn-o/findings.tsv" | grep -qx own'

  # --- a clean work tree without a rule for private/ ----------------------------------
  # The old instructions file is committed here: git does not ignore it.
  put cpc/README.md '# Mine\n'
  put cpc/justfile 'check:\n    sh scripts/workflow-lint.sh\n'
  put cpc/CODING-STANDARDS.md '# Mine\n'
  mkdir -p "$TMP/cpc/.claude"
  cp "$TMP/cpn.answers" "$TMP/cpc/.claude/template-answers"
  printf 'old instructions\n' > "$TMP/cpc/.claude/instructions.md"
  tgit "$TMP/cpc" init -q
  tgit "$TMP/cpc" add -A
  tgit "$TMP/cpc" commit -q -m init
  check "compare in a clean work tree runs" \
    eval 'ts compare "$TEMPLATE" "$TMP/cpc" "$TMP/cpc-o" > "$TMP/cpc-o.out"'
  check "compare: without the standards slot its fragments are unmarked" \
    cp_finding cpc-o slot CODING-STANDARDS.md fragment:python unmarked
  check "compare: the slot line of detect stands in contract/" \
    grep -qxF "$(printf 'slot\tCODING-STANDARDS.md\tmissing')" "$TMP/cpc-o/contract/detect.tsv"
  refute "compare: the slot line is no finding" grep -q 'detect:slot' "$TMP/cpc-o/findings.tsv"
  check "compare: a missing recipe" \
    cp_finding cpc-o contract - recipe-check:recipe:features-index missing - -
  check "compare: a missing recipe gets an entry" \
    cp_since cpc-o contract:-#recipe-check:recipe:features-index new
  check "compare: a gate check does not call gets an entry" \
    cp_since cpc-o contract:-#recipe-check:gate:license-check new
  check "compare: the gate it calls gets none" \
    cp_since cpc-o contract:-#recipe-check:gate:workflow-lint -
  check "compare: a clean commit" cp_header cpc-o "commit: $(tgit "$TMP/cpc" rev-parse --short HEAD)"
  check "compare: without a rule the report is not ignored" \
    grep -qxF "$(printf 'report\tprivate/template-migration/comparison.md\tnot-ignored')" "$TMP/cpc-o.out"
  check "compare: an old instructions file git does not ignore is old-format" \
    cp_finding cpc-o legacy .claude/instructions.md - old-format - none

  # --- a leftover git cannot judge: .claude/ is a symbolic link (F-108) ---------------
  put cps/README.md '# Mine\n'
  mkdir -p "$TMP/cps/real"
  cp "$TMP/cpn.answers" "$TMP/cps/real/template-answers"
  printf 'private notes\n' > "$TMP/cps/real/instructions.md"
  ln -s real "$TMP/cps/.claude"
  tgit "$TMP/cps" init -q
  refute "compare: a leftover git cannot judge stops the comparison" \
    eval 'ts compare "$TEMPLATE" "$TMP/cps" "$TMP/cps-o" > /dev/null 2> "$TMP/cps-o.err"'
  check "compare: the message names check-ignore" grep -q 'check-ignore failed' "$TMP/cps-o.err"
  refute "compare: nothing written when git cannot judge a leftover" test -e "$TMP/cps-o"
}
