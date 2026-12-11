# Sync cases (status, changed, merge, result-check, snapshot, base-from-history) for
# tests/template-sync/run.sh — sourced, uses its helpers. Fixtures are small synthetic
# files: base = .claude/template-base/<target>.base, ours = the project, theirs = RENDER.

# put PATH FORMAT — printf FORMAT into $TMP/PATH, creating directories.
put() {
  mkdir -p "$(dirname "$TMP/$1")"
  # The format is the fixture itself: escapes like \n and \r are intended.
  printf "$2" > "$TMP/$1"
}

# fixture PROJECT TARGET BASE OURS THEIRS — "-" leaves that side out.
fixture() {
  if [ "$3" != - ]; then put "$1/.claude/template-base/$2.base" "$3"; fi
  if [ "$4" != - ]; then put "$1/$2" "$4"; fi
  if [ "$5" != - ]; then put "$1.render/$2" "$5"; fi
}

registry() {  # PROJECT ROWS… — writes a Files table, one "| path | kind | reason | since |" per row
  mkdir -p "$TMP/$1/.claude"
  {
    printf '# Convention Overrides\n\n## Files\n\n| Path | Kind | Reason | Since |\n'
    printf '|------|------|--------|-------|\n'
    for r_row in "$@"; do printf '%s\n' "$r_row"; done
    printf '\n## Rules\n\n| Rule | Deviation | Reason | Since |\n|---|---|---|---|\n'
  } > "$TMP/$1/.claude/convention-overrides.md"
}

# Field check on a result line: TSV NAME, TARGET, then the expected fields 2… (empty =
# any value).
row_is() {  # NAME TARGET F2 [F3 [F4]]
  awk -F'\t' -v t="$2" -v a="$3" -v b="${4:-}" -v c="${5:-}" '
    $1 == t { found = 1; ok = ($2 == a) && (b == "" || $3 == b) && (c == "" || $4 == c) }
    END { exit !(found && ok) }' "$TMP/$1.tsv"
}

no_row() {  # NAME TARGET
  ! cut -f1 "$TMP/$1.tsv" | grep -qxF -- "$2"
}

# The TSV NAME has exactly this line, its fields given one by one — for a path that has
# several lines.
line_in() {  # NAME FIELD…
  li_file=$TMP/$1.tsv
  li_line=$2
  shift 2
  for li_f in "$@"; do li_line=$li_line$(printf '\t')$li_f; done
  grep -qxF -- "$li_line" "$li_file"
}

# The project, template and result version of rc/NAME.txt for result-check.
rc_case() {  # NAME PROJECT TEMPLATE RESULT
  put "rc/$1.txt" "$2"
  put "rc.render/$1.txt" "$3"
  put "rco/$1.txt" "$4"
}

# A commit of the fixture kit $TMP/bk: its plugin.json gets VERSION, and FILE below the
# template gets CONTENT ("-" leaves the template as it is).
bk_commit() {  # VERSION FILE CONTENT
  mkdir -p "$TMP/bk/plugins/coding-kit/.claude-plugin"
  printf '{\n  "version": "%s"\n}\n' "$1" > "$TMP/bk/plugins/coding-kit/.claude-plugin/plugin.json"
  if [ "$2" != - ]; then
    mkdir -p "$(dirname "$TMP/bk/plugins/coding-kit/template/$2")"
    printf '%s\n' "$3" > "$TMP/bk/plugins/coding-kit/template/$2"
  fi
  tgit "$TMP/bk" add -A
  tgit "$TMP/bk" commit -q -m "$1 $2"
}

# $TMP/PATH holds exactly what printf FORMAT produces.
file_is() {  # PATH FORMAT
  printf "$2" > "$TMP/expected"
  cmp -s "$TMP/$1" "$TMP/expected"
}

ts() {  # COMMAND ARGS… — the script under test with the current shell
  $SH "$SCRIPT" "$@"
}

# Checksums of every file below $TMP/DIR, sorted — to tell whether a command wrote there.
tree_sum() {  # DIR
  (cd "$TMP/$1" && find . -type f -exec cksum {} + | LC_ALL=C sort)
}

# git without the user's hooks, signing or identity
tgit() {  # DIR ARGS…
  t_dir=$1
  shift
  git -C "$t_dir" -c user.name=test -c user.email=test@example.com -c commit.gpgsign=false \
    -c core.hooksPath=/dev/null "$@"
}

run_sync_cases() {
  S='<!-- module:coding-standards -->'
  E='<!-- /module:coding-standards -->'

  # --- merge: one target per edge case --------------------------------------------
  fixture mp eol.txt 'a\nb\nc\n' 'a\nb\nc\nP\n' 'A\nb\nc'
  fixture mp crlf.txt 'a\nb\nc\n' 'a\r\nb\r\nc\r\nP\r\n' 'A\nb\nc\n'
  fixture mp append.txt 'a\nb\n' 'a\nb\nP\n' 'a\nb\nT\n'
  fixture mp same.txt 'a\nb\n' 'a\nX\n' 'a\nX\n'
  fixture mp part.txt 'a\nb\nc\n' 'a\nX\nc\n' 'a\nX\nc\nd\n'
  fixture mp ident.txt 'a\n' 'a\n' 'a\n'
  fixture mp tonly.txt 'a\nb\n' 'a\nb\n' 'a\nB\n'
  fixture mp ponly.txt 'a\nb\n' 'a\nB\n' 'a\nb\n'
  fixture mp nobase.txt - 'x\n' 'y\n'
  fixture mp nobase-same.txt - 'x\n' 'x\n'
  fixture mp emptybase.txt '' 'a\nP\n' 'a\nT\n'
  fixture mp newfile.txt - - 'n\n'
  fixture mp gone.txt 'g\n' 'g\n' -
  fixture mp deleted.txt 'd\n' - 'd\n'
  fixture mp kept.txt 'a\nb\n' 'a\nP\n' 'a\nT\n'
  fixture mp .github/workflows/ci.yml 'c\n' 'C\n' 'c2\n'
  fixture mp STD.md "head\n$S\nOLD\n$E\ntail\n" "head\n$S\nFRAG-A\n\nFRAG-B\n$E\ntail\nproj\n" \
    "HEAD\n$S\nNEW\n$E\ntail\n"
  registry mp '| `kept.txt` | keep | project wins | 2026-10-24 |' \
    '| `.github/**`, `none.txt` | skip | no CI | 2026-10-24 |' \
    '| `same.txt` | | now in the template | 2026-10-24 |'
  check "merge runs" eval 'ts merge "$TMP/mp" "$TMP/mp.render" "$TMP/mo" > "$TMP/m.tsv" 2> "$TMP/m.err"'
  check "missing final newline merges cleanly" row_is m eol.txt merged 0
  check "missing final newline: result" file_is mo/eol.txt 'A\nb\nc\nP\n'
  check "CRLF project merges cleanly" row_is m crlf.txt merged 0
  check "CRLF project: result has LF ends" file_is mo/crlf.txt 'A\nb\nc\nP\n'
  check "both append at the end: conflict" row_is m append.txt conflict 1
  check "conflict result carries diff3 markers" grep -q '^<<<<<<< project' "$TMP/mo/append.txt"
  check "same change on both sides: caught-up" row_is m same.txt caught-up 0 registered
  check "project has part of the template change: merged" row_is m part.txt merged 0
  check "part of the change: result brings the rest" file_is mo/part.txt 'a\nX\nc\nd\n'
  check "no change: identical" row_is m ident.txt identical
  check "template-only change" row_is m tonly.txt template-only
  check "template-only: result is the template" file_is mo/tonly.txt 'a\nB\n'
  check "project-only change" row_is m ponly.txt project-only 0 none
  check "project-only: result is the project" file_is mo/ponly.txt 'a\nB\n'
  check "no base, different: two-way" row_is m nobase.txt two-way
  check "two-way: result is the template" file_is mo/nobase.txt 'y\n'
  check "no base, equal: identical" row_is m nobase-same.txt identical
  check "empty base: both added → conflict" row_is m emptybase.txt conflict
  check "project lacks a new target: new" row_is m newfile.txt new
  check "new: result is the template" file_is mo/newfile.txt 'n\n'
  check "no longer rendered: removed" row_is m gone.txt removed
  refute "removed: no result" test -e "$TMP/mo/gone.txt"
  check "project deleted it: missing" row_is m deleted.txt missing
  check "keep row: conflict resolved to the project" row_is m kept.txt kept 1 keep
  check "keep row: project side wins" file_is mo/kept.txt 'a\nP\n'
  check "glob skip row covers nested paths" row_is m .github/workflows/ci.yml skipped 0 skip
  refute "skipped: no result" test -e "$TMP/mo/.github/workflows/ci.yml"
  check "slot: merged outside the slot" row_is m STD.md merged 0
  check "slot: project fragments kept, template text merged" \
    file_is mo/STD.md "HEAD\n$S\nFRAG-A\n\nFRAG-B\n$E\ntail\nproj\n"
  refute "merge into a non-empty dir refused" ts merge "$TMP/mp" "$TMP/mp.render" "$TMP/mo"

  # --- merge: files git ignores (ignored, unignored) -------------------------------
  # ig-p is a git repository that ignores all of private/, *.pem and skipme.txt; the
  # template versions private/README.md and drops *.pem and skipme.txt.
  put ig-p/.gitignore 'private/\n*.pem\nbuild/\nskipme.txt\n'
  put ig-p.render/.gitignore 'private/*\n!private/README.md\nbuild/\n'
  fixture ig-p private/README.md - 'my notes\n' 'template readme\n'
  fixture ig-p private/same.txt - 's\n' 's\n'
  fixture ig-p build/tracked.txt - 'p\n' 't\n'
  fixture ig-p skipme.txt - 'mine\n' 'theirs\n'
  put ig-p/private/notes.md 'n\n'
  put ig-p/keys/server.pem 'k\n'
  put 'ig-p/my keys/schlüssel.pem' 'k\n'
  put ig-p/sub/.gitignore 'local.cfg\n'
  put ig-p/sub/local.cfg 'c\n'
  put ig-p/build/out.o 'o\n'
  put ig-p/notes.local 'x\n'
  registry ig-p '| `skipme.txt` | skip | the project keeps its own | 2026-11-22 |'
  tgit "$TMP/ig-p" init -q
  mkdir -p "$TMP/ig-p/.git/info"
  printf 'notes.local\n' >> "$TMP/ig-p/.git/info/exclude"
  printf 'cache.tmp\n' > "$TMP/ig-excludes"
  tgit "$TMP/ig-p" config core.excludesFile "$TMP/ig-excludes"
  put ig-p/cache.tmp 'c\n'
  tgit "$TMP/ig-p" add -A
  tgit "$TMP/ig-p" add -f build/tracked.txt
  tgit "$TMP/ig-p" commit -q -m base
  check "merge in a git project runs" eval 'ts merge "$TMP/ig-p" "$TMP/ig-p.render" "$TMP/ig-go" > "$TMP/ig-g.tsv"'
  check "ignored copy that differs: ignored" line_in ig-g private/README.md ignored 0 none -
  refute "ignored: no result" test -e "$TMP/ig-go/private/README.md"
  check "ignored copy equal to the template: identical" line_in ig-g private/same.txt identical 0 none -
  check "tracked copy under an ignore rule: two-way" line_in ig-g build/tracked.txt two-way 0 none -
  check "skip row wins over ignored" line_in ig-g skipme.txt skipped 0 skip -
  check "file the merged .gitignore exposes: unignored" line_in ig-g keys/server.pem unignored 0 none -
  check "unignored: name with a space and an umlaut" line_in ig-g 'my keys/schlüssel.pem' unignored 0 none -
  check "unignored: an ignored target too" line_in ig-g private/README.md unignored 0 none -
  check "unignored: registry kind of the path" line_in ig-g skipme.txt unignored 0 skip -
  check "still ignored by the result: not listed" no_row ig-g build/out.o
  check "still ignored by private/*: not listed" no_row ig-g private/notes.md
  check "ignored by a nested .gitignore: not listed" no_row ig-g sub/local.cfg
  check "ignored by .git/info/exclude: not listed" no_row ig-g notes.local
  check "ignored by core.excludesFile: not listed" no_row ig-g cache.tmp

  # A project without a .gitignore: .git/info/exclude ignores today, and a negation in
  # the new root .gitignore overrides it.
  put ig-e.render/.gitignore '*.log\n!secret.txt\n'
  put ig-e/secret.txt 's\n'
  put ig-e/other.txt 'o\n'
  tgit "$TMP/ig-e" init -q
  mkdir -p "$TMP/ig-e/.git/info"
  printf 'secret.txt\nother.txt\n' >> "$TMP/ig-e/.git/info/exclude"
  check "merge without a project .gitignore runs" eval 'ts merge "$TMP/ig-e" "$TMP/ig-e.render" "$TMP/ig-eo" > "$TMP/ig-e.tsv"'
  check "no project .gitignore: new" line_in ig-e .gitignore new 0 none -
  check "a negation in the new .gitignore exposes an excluded file" line_in ig-e secret.txt unignored 0 none -
  check "still excluded by .git/info/exclude: not listed" no_row ig-e other.txt

  # The project deleted its .gitignore: restoring brings the template's version back.
  fixture ig-m .gitignore '*.log\n' - '*.log\n!secret.txt\n'
  put ig-m/secret.txt 's\n'
  tgit "$TMP/ig-m" init -q
  mkdir -p "$TMP/ig-m/.git/info"
  printf 'secret.txt\n' >> "$TMP/ig-m/.git/info/exclude"
  check "merge with a deleted .gitignore runs" eval 'ts merge "$TMP/ig-m" "$TMP/ig-m.render" "$TMP/ig-mo" > "$TMP/ig-m.tsv"'
  check "deleted .gitignore: missing" line_in ig-m .gitignore missing 0 none -
  check "deleted .gitignore: the restored version would expose a file" line_in ig-m secret.txt unignored 0 none -

  # The same layout outside git: no ignore rules apply.
  put ig-n/.gitignore 'private/\n'
  put ig-n.render/.gitignore 'private/*\n!private/README.md\n'
  fixture ig-n private/README.md - 'my notes\n' 'template readme\n'
  check "merge outside git runs" eval 'ts merge "$TMP/ig-n" "$TMP/ig-n.render" "$TMP/ig-no" > "$TMP/ig-n.tsv"'
  check "outside git: never ignored" line_in ig-n private/README.md two-way 0 none -
  refute "outside git: no unignored lines" grep -q unignored "$TMP/ig-n.tsv"

  # The merged .gitignore equals the project's: nothing changes for ignored files.
  put ig-u/.gitignore '*.pem\n'
  put ig-u.render/.gitignore '*.pem\n'
  put ig-u/k.pem 'k\n'
  tgit "$TMP/ig-u" init -q
  tgit "$TMP/ig-u" add -A
  tgit "$TMP/ig-u" commit -q -m base
  check "merge with an unchanged .gitignore runs" eval 'ts merge "$TMP/ig-u" "$TMP/ig-u.render" "$TMP/ig-uo" > "$TMP/ig-u.tsv"'
  refute "unchanged .gitignore: no unignored lines" grep -q unignored "$TMP/ig-u.tsv"

  # An unresolved conflict in .gitignore counts with the template side winning.
  fixture ig-c .gitignore 'build/\n' 'build/\n*.pem\n' 'build/\n*.log\n'
  put ig-c/k.pem 'k\n'
  tgit "$TMP/ig-c" init -q
  tgit "$TMP/ig-c" add -A
  tgit "$TMP/ig-c" commit -q -m base
  check "merge with a .gitignore conflict runs" eval 'ts merge "$TMP/ig-c" "$TMP/ig-c.render" "$TMP/ig-co" > "$TMP/ig-c.tsv"'
  check ".gitignore conflict" line_in ig-c .gitignore conflict 1 none -
  check "conflict: the template side would expose the key" line_in ig-c k.pem unignored 0 none -

  # A project below the top level of its work tree: ignored works, unignored warns.
  put ig-sr/proj/.gitignore 'private/\n'
  put ig-sr/proj.render/.gitignore 'private/*\n!private/README.md\n'
  fixture ig-sr/proj private/README.md - 'my notes\n' 'template readme\n'
  tgit "$TMP/ig-sr" init -q
  tgit "$TMP/ig-sr" add -A
  tgit "$TMP/ig-sr" commit -q -m base
  check "merge below the top level runs" \
    eval 'ts merge "$TMP/ig-sr/proj" "$TMP/ig-sr/proj.render" "$TMP/ig-so" > "$TMP/ig-s.tsv" 2> "$TMP/ig-s.err"'
  check "below the top level: ignored" line_in ig-s private/README.md ignored 0 none -
  refute "below the top level: no unignored lines" grep -q unignored "$TMP/ig-s.tsv"
  check "below the top level: warning" grep -q 'below the top level' "$TMP/ig-s.err"

  # privacy-allowlist.txt: project lines survive a change of the template's head.
  pal_tpl=$TEMPLATE/core/privacy-allowlist.txt
  mkdir -p "$TMP/pal-p/.claude/template-base" "$TMP/pal-p.render"
  cp "$pal_tpl" "$TMP/pal-p/.claude/template-base/privacy-allowlist.txt.base"
  { cat "$pal_tpl"; printf 'allow 192.0.2.99 documented example host\n'; } \
    > "$TMP/pal-p/privacy-allowlist.txt"
  { printf '# A changed first line of the head.\n'; sed 1d "$pal_tpl"; } \
    > "$TMP/pal-p.render/privacy-allowlist.txt"
  check "merge of privacy-allowlist.txt runs" \
    eval 'ts merge "$TMP/pal-p" "$TMP/pal-p.render" "$TMP/pal-o" > "$TMP/pal-m.tsv"'
  check "privacy-allowlist.txt: template head and project line merge" \
    line_in pal-m privacy-allowlist.txt merged 0 none -
  check "privacy-allowlist.txt: the project line stays" \
    grep -qx 'allow 192.0.2.99 documented example host' "$TMP/pal-o/privacy-allowlist.txt"
  check "privacy-allowlist.txt: the new head arrives" \
    grep -qx '# A changed first line of the head.' "$TMP/pal-o/privacy-allowlist.txt"

  # --- merge: lists (template:union) -----------------------------------------------
  U='# template:union'
  # Without a base the project's own lines follow the template as a block.
  fixture un .gitignore - '.DS_Store\ndist/\n.env\n' "$U\n.DS_Store\n.env*\n*.pem\n"
  fixture un sorted.txt - 'b\na\n' "$U\na\nb\n"
  fixture un twice.txt - 'x\nx\n' "$U\nx\n"
  fixture un crlf.txt - 'a\r\nP\r\n' "$U\na\n"
  fixture un blank.txt - 'a\n\n  \nP\n' "$U\na\n"
  fixture un endblank.txt - 'P\n' "$U\na\n\n"
  fixture un spaced.txt - 'P\n' '  #   template:union  \na\n'
  fixture un inline.txt - 'P\n' '# see template:union\na\n'
  fixture un plain.txt - 'a\nP\n' 'a\n'
  # With a base a conflict keeps both sides, the project's lines first.
  fixture un ends.txt "$U\na\n" "$U\na\nout/\n" "$U\na\n.turbo/\n"
  fixture un kept.txt "$U\na\n" "$U\na\nP\n" "$U\na\nT\n"
  fixture un nomark.txt "$U\na\n" 'a\nP\n' "$U\na\nT\n"
  fixture un skip.txt - 'P\n' "$U\na\n"
  registry un '| `kept.txt` | keep | project wins | 2026-12-03 |' \
    '| `skip.txt` | skip | not here | 2026-12-03 |'
  check "merge of lists runs" eval 'ts merge "$TMP/un" "$TMP/un.render" "$TMP/uno" > "$TMP/un.tsv"'
  check "list without a base: two-way" line_in un .gitignore two-way 0 none -
  check "list without a base: the project's own lines follow as a block" \
    file_is uno/.gitignore "$U\n.DS_Store\n.env*\n*.pem\n\ndist/\n.env\n"
  check "list: only template lines in another order give the template" \
    file_is uno/sorted.txt "$U\na\nb\n"
  check "list: a line the project has twice and the template once comes once" \
    file_is uno/twice.txt "$U\nx\n\nx\n"
  check "list: CRLF lines of the project join with LF ends" file_is uno/crlf.txt "$U\na\n\nP\n"
  check "list: blank lines of the project do not count" file_is uno/blank.txt "$U\na\n\nP\n"
  check "list: no second blank line after a template that ends with one" \
    file_is uno/endblank.txt "$U\na\n\nP\n"
  check "list: the marker with blanks around it counts" \
    file_is uno/spaced.txt '  #   template:union  \na\n\nP\n'
  check "list: the marker inside a line does not count" \
    file_is uno/inline.txt '# see template:union\na\n'
  check "no marker: the two-way result is the template" file_is uno/plain.txt 'a\n'
  check "list with a base: a conflict keeps both sides" line_in un ends.txt merged 1 none -
  check "list with a base: the project's lines first" file_is uno/ends.txt "$U\na\nout/\n.turbo/\n"
  check "list with a keep row: kept" line_in un kept.txt kept 1 keep -
  check "list with a keep row: the project wins" file_is uno/kept.txt "$U\na\nP\n"
  check "project removed the marker: the render's marker decides" \
    line_in un nomark.txt merged 1 none -
  check "project removed the marker: both sides kept" file_is uno/nomark.txt 'a\nP\nT\n'
  check "list with a skip row: skipped" line_in un skip.txt skipped 0 skip -

  # A list git ignores stays ignored; a .gitignore without a base keeps the project's
  # lines, so the files only they ignore stay ignored.
  put un-g/.gitignore '*.pem\nprivate/\n'
  put un-g.render/.gitignore "$U\nbuild/\n"
  fixture un-g private/list.txt - 'mine\n' "$U\ntheirs\n"
  put un-g/k.pem 'k\n'
  tgit "$TMP/un-g" init -q
  tgit "$TMP/un-g" add -A
  tgit "$TMP/un-g" commit -q -m base
  check "merge of lists in a git project runs" \
    eval 'ts merge "$TMP/un-g" "$TMP/un-g.render" "$TMP/un-go" > "$TMP/un-g.tsv"'
  check "a list git ignores: ignored" line_in un-g private/list.txt ignored 0 none -
  check "a .gitignore without a base keeps the project's lines" \
    file_is un-go/.gitignore "$U\nbuild/\n\n*.pem\nprivate/\n"
  refute "files only the project's lines ignore: not unignored" grep -q unignored "$TMP/un-g.tsv"

  # --- result-check --------------------------------------------------------------------
  rc_case lost 'a\ndist/\n' 'a\n' 'a\n'
  rc_case union '.DS_Store\ndist/\n' "$U\n.DS_Store\n*.pem\n" "$U\n.DS_Store\n*.pem\n\ndist/\n"
  rc_case same 'a\n' 'a\n' 'a\n'
  rc_case declined 'a\n' 'a\nb\n' 'a\n'
  rc_case foreign 'a\n' 'a\n' 'a\nz\n'
  rc_case indent '  a\n' 'x\n' 'a\nx\n'
  rc_case twice 'x\nx\n' 'x\n' 'x\n'
  rc_case slot "h\n$S\nFRAG\n$E\n\n" "h\n$S\nNEW\n$E\n" "h\n$S\nOTHER\n$E\n\n\n"
  rc_case crlf 'a\r\nb\r\n' 'a\nb\n' 'a\nb'
  rc_case order 'c\nb\na\n' 'b\ny\n' 'y\n'
  rc_case both 'deploy:\n  steps:\n' 'check:\n  steps:\n' 'check:\n  steps:\ndeploy:\n  steps:\n'
  rc_case doubled 'name: CI\njobs:\n  deploy:\n' 'name: CI\njobs:\n  check:\n' \
    'name: CI\njobs:\n  check:\nname: CI\njobs:\n  deploy:\n'
  put rc.render/no-project.txt 'a\n'
  put rco/no-project.txt 'a\n'
  put rc/no-render.txt 'a\n'
  put rco/no-render.txt 'a\n'
  put rc/no-result.txt 'a\n'
  put rc.render/no-result.txt 'a\n'
  rc_before=$(tree_sum rc; tree_sum rc.render; tree_sum rco)
  for rc_n in lost union same declined foreign indent twice slot crlf order both doubled; do
    check "result-check runs: $rc_n" \
      eval 'ts result-check "$TMP/rc" "$TMP/rc.render" "$TMP/rco" "$rc_n.txt" > "$TMP/rc-$rc_n.out"'
  done
  check "result-check: a project line the result lacks is lost" \
    file_is rc-lost.out 'lost\tdist/\ntotal\t1\t0\t0\n'
  check "result-check: the union of a list loses nothing" file_is rc-union.out 'total\t0\t0\t0\n'
  check "result-check: a line in all three once gives no line" file_is rc-same.out 'total\t0\t0\t0\n'
  check "result-check: a template line the result lacks is declined" \
    file_is rc-declined.out 'declined\tb\ntotal\t0\t1\t0\n'
  check "result-check: a line in neither side is foreign" \
    file_is rc-foreign.out 'foreign\tz\ntotal\t0\t0\t1\n'
  check "result-check: indentation counts" file_is rc-indent.out 'lost\t  a\nforeign\ta\ntotal\t1\t0\t1\n'
  check "result-check: each occurrence counts" file_is rc-twice.out 'lost\tx\ntotal\t1\t0\t0\n'
  check "result-check: slot content and blank lines do not count" file_is rc-slot.out 'total\t0\t0\t0\n'
  check "result-check: line ends and the final newline do not count" \
    file_is rc-crlf.out 'total\t0\t0\t0\n'
  check "result-check: lines in the order of their file" \
    file_is rc-order.out 'lost\tc\nlost\tb\nlost\ta\ndeclined\tb\ntotal\t3\t1\t0\n'
  check "result-check: a second copy of a line both sides bring is foreign" \
    file_is rc-both.out 'foreign\t  steps:\ntotal\t0\t0\t1\n'
  check "result-check: the template with the whole project file behind it doubles lines" \
    file_is rc-doubled.out 'foreign\tname: CI\nforeign\tjobs:\ntotal\t0\t0\t2\n'
  refute "result-check: no project copy refused" \
    ts result-check "$TMP/rc" "$TMP/rc.render" "$TMP/rco" no-project.txt
  refute "result-check: not rendered refused" \
    ts result-check "$TMP/rc" "$TMP/rc.render" "$TMP/rco" no-render.txt
  refute "result-check: no result refused" \
    ts result-check "$TMP/rc" "$TMP/rc.render" "$TMP/rco" no-result.txt
  refute "result-check: a target outside the project refused" \
    ts result-check "$TMP/rc" "$TMP/rc.render" "$TMP/rco" ../lost.txt
  check "result-check writes nothing" \
    eval '[ "$(tree_sum rc; tree_sum rc.render; tree_sum rco)" = "$rc_before" ]'

  # A .git that git cannot read stops the merge instead of skipping the checks.
  put ig-b/.git 'gitdir: nowhere\n'
  fixture ig-b a.txt - 'a\n' 'b\n'
  refute "unreadable .git: merge refused" ts merge "$TMP/ig-b" "$TMP/ig-b.render" "$TMP/ig-bo"

  # --- status --------------------------------------------------------------------
  fixture sp same.txt 'a\nb\n' 'a\nb\n' -
  fixture sp crlf.txt 'a\nb\n' 'a\r\nb' -
  fixture sp dev.txt 'a\nb\n' 'a\nb\nP\n' -
  fixture sp rep.txt 'a\nb\n' 'a\nB\n' -
  fixture sp del.txt 'a\nb\n' 'a\n' -
  fixture sp gone.txt 'g\n' - -
  fixture sp STD.md "x\n$S\nOLD\n$E\n" "x\n$S\nNEW-FRAGMENT\n$E\n" -
  registry sp '| `dev.txt` | | reason | 2026-10-24 |'
  check "status runs" eval 'ts status "$TMP/sp" > "$TMP/s.tsv"'
  check "status: unchanged" row_is s same.txt unchanged none
  check "status: line ends and final newline ignored" row_is s crlf.txt unchanged
  check "status: lines only added: extends, with diffstat" row_is s dev.txt extends registered "+1 -0"
  check "status: a changed line: deviates" row_is s rep.txt deviates none "+1 -1"
  check "status: a deleted line: deviates" row_is s del.txt deviates none "+0 -1"
  check "status: missing" row_is s gone.txt missing
  check "status: slot content ignored" row_is s STD.md unchanged
  check "status: fifth field without deferred hunks" line_in s same.txt unchanged none - -
  mkdir -p "$TMP/nosnap"
  ts status "$TMP/nosnap" > /dev/null 2>&1
  check "status without snapshot: exit 3" test $? -eq 3
  registry sp '| `x` | sometimes | reason | 2026-10-24 |'
  refute "unknown kind in the registry refused" ts status "$TMP/sp"

  # --- changed -------------------------------------------------------------------
  fixture cp dev.txt 'a\n' 'a\n' -
  fixture cp calm.txt 'c\n' 'c\n' -
  fixture cp fresh.txt 'f\n' - -
  fixture cp gone.txt 'g\n' 'g\n' -
  put cp/.claude/template-base/dev.txt.deferred '## 2026-01-01 — later\n@@ -1,0 +2 @@\n+b\n'
  put cp/other.txt 'o\n'
  tgit "$TMP/cp" init -q
  tgit "$TMP/cp" add -A
  tgit "$TMP/cp" commit -q -m base
  rm "$TMP/cp/gone.txt"
  put cp/dev.txt 'a\nb\n'
  put cp/other.txt 'o2\n'
  put cp/fresh.txt 'F\n'
  put cp/.claude/template-base/calm.txt.base 'hand-edited\n'
  check "changed runs" eval 'ts changed "$TMP/cp" > "$TMP/c.tsv"'
  check "changed: touched managed file, lines only added: extends" row_is c dev.txt extends none
  check "changed: fifth field counts the deferred hunks" line_in c dev.txt extends none "+1 -0" 1
  check "changed: untracked managed file with a changed line: deviates" row_is c fresh.txt deviates
  check "changed: deleted managed file: missing" row_is c gone.txt missing none
  check "changed: hand edit of the snapshot" row_is c .claude/template-base/calm.txt.base snapshot-edited
  check "changed: file without base not listed" no_row c other.txt
  check "changed: untouched managed file not listed" no_row c calm.txt

  # --- --base: a rendered base instead of the snapshot ----------------------------
  put bp.base/a.txt 'a\nb\n'
  put bp.render/a.txt 'A\nb\n'
  put bp/a.txt 'a\nb\nP\n'
  check "status --base without snapshot" eval 'ts status --base "$TMP/bp.base" "$TMP/bp" > "$TMP/b.tsv"'
  check "status --base: lines only added" row_is b a.txt extends none "+1 -0"
  check "merge --base" eval 'ts merge --base "$TMP/bp.base" "$TMP/bp" "$TMP/bp.render" "$TMP/bo" > "$TMP/bm.tsv"'
  check "merge --base: merged" row_is bm a.txt merged 0
  check "merge --base: result" file_is bo/a.txt 'A\nb\nP\n'
  refute "merge --base: snapshot left alone" test -e "$TMP/bp/.claude/template-base"
  refute "--base needs a directory" ts status --base "$TMP/nope" "$TMP/bp"

  # --- snapshot ------------------------------------------------------------------
  fixture np keep.txt 'old\n' 'x\n' 'new\n'
  fixture np drop.txt 'old\n' 'x\n' -
  check "snapshot runs" eval 'ts snapshot "$TMP/np" "$TMP/np.render" keep.txt drop.txt > "$TMP/n.tsv"'
  check "snapshot: base set to the rendered version" file_is np/.claude/template-base/keep.txt.base 'new\n'
  check "snapshot: target without rendered version loses its base" \
    test ! -e "$TMP/np/.claude/template-base/drop.txt.base"
  check "snapshot: listing" row_is n drop.txt removed
  refute "snapshot: path outside the project refused" ts snapshot "$TMP/np" "$TMP/np.render" ../x
  fixture nz keep.txt 'old\n' 'x\n' 'new\n'
  refute "snapshot: targets in one argument refused" ts snapshot "$TMP/nz" "$TMP/nz.render" "keep.txt drop.txt"
  refute "snapshot: target neither rendered nor with a base refused" \
    ts snapshot "$TMP/nz" "$TMP/nz.render" keep.txt nope.txt
  check "snapshot: nothing written when one target is refused" \
    file_is nz/.claude/template-base/keep.txt.base 'old\n'

  # --- hunks, defer, snapshot --deferred -------------------------------------------
  # x.txt: the project added X; the template inserts z on top and changes b to B — two
  # hunks. other.txt has entries from an earlier deferral, calm.txt too and stays unnamed.
  today=$(date +%Y-%m-%d)
  DASH='\342\200\224'
  fixture dp x.txt 'a\nb\nc\n' 'a\nb\nc\nX\n' 'z\na\nB\nc\n'
  fixture dp other.txt 'o\n' 'o\n' 'O\n'
  fixture dp calm.txt 'c\n' 'c\n' 'c\n'
  put dp/.claude/template-base/other.txt.deferred '## 2026-01-01 — later\n@@ -1 +1 @@\n-o\n+O\n'
  put dp/.claude/template-base/calm.txt.deferred '## 2026-01-01 — later\n@@ -1 +1 @@\n-c\n+C\n'
  check "defer: merge runs" eval 'ts merge "$TMP/dp" "$TMP/dp.render" "$TMP/dpo" > "$TMP/dm.tsv"'
  check "merge: fifth field without deferred hunks" line_in dm x.txt merged 0 none -
  check "merge: fifth field counts the deferred hunks" line_in dm other.txt template-only 0 none 1
  check "hunks runs" eval 'ts hunks "$TMP/dp" "$TMP/dpo" x.txt > "$TMP/dh.out"'
  check "hunks: numbered, with lines of the project around them" \
    file_is dh.out 'hunk\t1\t+1 -0\n+z\n a\n b\nhunk\t2\t+1 -1\n a\n-b\n+B\n c\n X\n'
  put dq/y.txt 'a\nb\nc\nd\n'
  put dqo/y.txt 'a\nB\nC\nd\n'
  check "hunks: two changed neighbouring lines are one hunk" \
    eval '[ "$(ts hunks "$TMP/dq" "$TMP/dqo" y.txt | grep -c "^hunk")" -eq 1 ]'
  check "defer runs" \
    eval 'ts defer "$TMP/dp" "$TMP/dp.render" "$TMP/dpo" x.txt "wait for CI" 1 > "$TMP/dd.tsv"'
  check "defer: a line per hunk" line_in dd x.txt deferred 1 "$today"
  check "defer: the result without the hunk" file_is dpo/x.txt 'a\nB\nc\nX\n'
  check "defer: the prepared base is the render without the hunk" \
    file_is dpo/.deferred/x.txt.base 'a\nB\nc\n'
  printf "## %s $DASH wait for CI\n@@ -0,0 +1 @@\n+z\n" "$today" > "$TMP/dp.entries"
  check "defer: an entry with date, reason and hunk" \
    cmp -s "$TMP/dp.entries" "$TMP/dpo/.deferred/x.txt.deferred"
  check "snapshot --deferred runs" \
    eval 'ts snapshot --deferred "$TMP/dpo" "$TMP/dp" "$TMP/dp.render" x.txt other.txt > "$TMP/dn.tsv"'
  check "snapshot --deferred: listing" line_in dn x.txt deferred
  check "snapshot --deferred: the prepared base" file_is dp/.claude/template-base/x.txt.base 'a\nB\nc\n'
  check "snapshot --deferred: the entries" \
    cmp -s "$TMP/dp.entries" "$TMP/dp/.claude/template-base/x.txt.deferred"
  check "snapshot --deferred: a target without deferral gets the render" line_in dn other.txt set
  refute "snapshot --deferred: ... and loses its old entries" \
    test -e "$TMP/dp/.claude/template-base/other.txt.deferred"
  check "snapshot: an unnamed target keeps its entries" \
    test -e "$TMP/dp/.claude/template-base/calm.txt.deferred"
  # The skill takes the results; the next merge offers the deferred hunk again.
  cp "$TMP/dpo/x.txt" "$TMP/dp/x.txt"
  cp "$TMP/dpo/other.txt" "$TMP/dp/other.txt"
  check "merge after the deferral runs" eval 'ts merge "$TMP/dp" "$TMP/dp.render" "$TMP/dpo2" > "$TMP/dm2.tsv"'
  check "merge: the deferred hunk comes back, counted" line_in dm2 x.txt merged 0 none 1
  check "merge: the result has the deferred hunk again" file_is dpo2/x.txt 'z\na\nB\nc\nX\n'
  check "status after the deferral runs" eval 'ts status "$TMP/dp" > "$TMP/ds2.tsv"'
  check "status: only the project's own line counts" line_in ds2 x.txt extends none "+1 -0" 1
  printf "## 2020-01-01 $DASH earlier\n@@ -0,0 +1 @@\n+z\n" > "$TMP/dp/.claude/template-base/x.txt.deferred"
  check "defer again runs" \
    eval 'ts defer "$TMP/dp" "$TMP/dp.render" "$TMP/dpo2" x.txt "still waiting" 1 > "$TMP/dd2.tsv"'
  check "defer again: the first date stays" line_in dd2 x.txt deferred 1 2020-01-01
  printf "## 2020-01-01 $DASH still waiting\n@@ -0,0 +1 @@\n+z\n" > "$TMP/dp.entries2"
  check "defer again: the new reason" cmp -s "$TMP/dp.entries2" "$TMP/dpo2/.deferred/x.txt.deferred"
  # The template takes the deferred change back: nothing is offered, and the next
  # snapshot drops the entries; a target no longer rendered loses base and entries.
  put dp.render2/x.txt 'a\nB\nc\n'
  check "merge with the change taken back runs" \
    eval 'ts merge "$TMP/dp" "$TMP/dp.render2" "$TMP/dpo3" > "$TMP/dm3.tsv"'
  check "merge: nothing offered when the template takes the change back" \
    line_in dm3 x.txt project-only 0 none 1
  check "snapshot without --deferred runs" \
    eval 'ts snapshot "$TMP/dp" "$TMP/dp.render2" x.txt calm.txt > "$TMP/dn3.tsv"'
  refute "snapshot: the entries of a target set to the render are gone" \
    test -e "$TMP/dp/.claude/template-base/x.txt.deferred"
  check "snapshot: a target no longer rendered" line_in dn3 calm.txt removed
  refute "snapshot: ... loses its base" test -e "$TMP/dp/.claude/template-base/calm.txt.base"
  refute "snapshot: ... and its entries" test -e "$TMP/dp/.claude/template-base/calm.txt.deferred"
  refute "snapshot: --deferred takes no --seeds" \
    ts snapshot --seeds --deferred "$TMP/dpo" "$TMP/dp" "$TMP/dp.render" x.txt
  refute "snapshot: --deferred needs a directory" \
    ts snapshot --deferred "$TMP/nope" "$TMP/dp" "$TMP/dp.render" x.txt

  # All hunks deferred: the project stays as it is.
  fixture da x.txt 'a\nb\nc\n' 'a\nb\nc\nX\n' 'z\na\nB\nc\n'
  check "all hunks: merge runs" eval 'ts merge "$TMP/da" "$TMP/da.render" "$TMP/dao" > /dev/null'
  check "all hunks: defer runs" eval 'ts defer "$TMP/da" "$TMP/da.render" "$TMP/dao" x.txt later 1 2 > /dev/null'
  check "all hunks: the project stays" file_is dao/x.txt 'a\nb\nc\nX\n'
  check "all hunks: the base is the render without them" file_is dao/.deferred/x.txt.base 'a\nb\nc\n'
  check "all hunks: an entry per hunk" \
    eval '[ "$(grep -c "^## " "$TMP/dao/.deferred/x.txt.deferred")" -eq 2 ]'

  # Refusals write nothing. adj.txt: a conflict the skill resolved with both lines; its
  # only hunk borders the project's own line.
  fixture rp x.txt 'a\nb\nc\n' 'a\nb\nc\nX\n' 'z\na\nB\nc\n'
  fixture rp y.txt 'a\nb\nc\n' 'a\nb\nc\nY\n' 'z\na\nB\nc\n'
  fixture rp nobase.txt - 'x\n' 'y\n'
  fixture rp new.txt - - 'n\n'
  fixture rp adj.txt 'a\nb\nc\n' 'a\nP\nc\n' 'a\nT\nc\n'
  check "refusals: merge runs" eval 'ts merge "$TMP/rp" "$TMP/rp.render" "$TMP/rpo" > /dev/null'
  put rpo/adj.txt 'a\nP\nT\nc\n'
  check "refusals: a first defer" eval 'ts defer "$TMP/rp" "$TMP/rp.render" "$TMP/rpo" y.txt first 1 > /dev/null'
  tree_sum rpo > "$TMP/rp.before"
  refute "defer: an unknown hunk number" ts defer "$TMP/rp" "$TMP/rp.render" "$TMP/rpo" x.txt r 3
  refute "defer: hunk number 0" ts defer "$TMP/rp" "$TMP/rp.render" "$TMP/rpo" x.txt r 0
  refute "defer: a hunk number that is no number" ts defer "$TMP/rp" "$TMP/rp.render" "$TMP/rpo" x.txt r one
  refute "defer: no hunk number" ts defer "$TMP/rp" "$TMP/rp.render" "$TMP/rpo" x.txt r
  refute "defer: an empty reason" ts defer "$TMP/rp" "$TMP/rp.render" "$TMP/rpo" x.txt '' 1
  refute "defer: a reason of spaces" ts defer "$TMP/rp" "$TMP/rp.render" "$TMP/rpo" x.txt '  ' 1
  refute "defer: a reason with a tab" \
    ts defer "$TMP/rp" "$TMP/rp.render" "$TMP/rpo" x.txt "$(printf 'a\tb')" 1
  refute "defer: a reason with a line break" \
    ts defer "$TMP/rp" "$TMP/rp.render" "$TMP/rpo" x.txt "$(printf 'a\nb')" 1
  refute "defer: no base (two-way)" ts defer "$TMP/rp" "$TMP/rp.render" "$TMP/rpo" nobase.txt r 1
  refute "defer: no copy in the project (new)" ts defer "$TMP/rp" "$TMP/rp.render" "$TMP/rpo" new.txt r 1
  refute "defer: a second time into the same directory" \
    ts defer "$TMP/rp" "$TMP/rp.render" "$TMP/rpo" y.txt again 1
  refute "defer: a hunk next to a change of the project" \
    eval 'ts defer "$TMP/rp" "$TMP/rp.render" "$TMP/rpo" adj.txt r 1 2> "$TMP/adj.err"'
  check "defer: the refusal names the hunk" grep -q 'hunk 1 borders' "$TMP/adj.err"
  tree_sum rpo > "$TMP/rp.after"
  check "defer: refusals leave the merge directory as it was" cmp -s "$TMP/rp.before" "$TMP/rp.after"

  # The slot: no hunks inside it; the result keeps the project's fragments, the base
  # gets the rendered slot.
  fixture sl STD.md "head\nx\n$S\nOLD\n$E\ny\ntail\n" "head\nx\n$S\nFRAG\n$E\ny\ntail\nproj\n" \
    "HEAD\nx\n$S\nNEW\n$E\ny\ntail\n"
  check "slot: merge runs" eval 'ts merge "$TMP/sl" "$TMP/sl.render" "$TMP/slo" > /dev/null'
  check "slot: one hunk, outside the slot" \
    eval '[ "$(ts hunks "$TMP/sl" "$TMP/slo" STD.md | grep -c "^hunk")" -eq 1 ]'
  check "slot: defer runs" eval 'ts defer "$TMP/sl" "$TMP/sl.render" "$TMP/slo" STD.md r 1 > /dev/null'
  check "slot: the result keeps the project's fragments" \
    file_is slo/STD.md "head\nx\n$S\nFRAG\n$E\ny\ntail\nproj\n"
  check "slot: the base gets the rendered slot" \
    file_is slo/.deferred/STD.md.base "head\nx\n$S\nNEW\n$E\ny\ntail\n"

  # --base: the base of a migration, as merge takes it.
  put bb.base/x.txt 'a\nb\nc\n'
  put bb/x.txt 'a\nb\nc\nX\n'
  put bb.render/x.txt 'z\na\nB\nc\n'
  check "defer --base: merge runs" \
    eval 'ts merge --base "$TMP/bb.base" "$TMP/bb" "$TMP/bb.render" "$TMP/bbo" > /dev/null'
  refute "defer without the base of the migration" ts defer "$TMP/bb" "$TMP/bb.render" "$TMP/bbo" x.txt r 1
  check "defer --base runs" \
    eval 'ts defer --base "$TMP/bb.base" "$TMP/bb" "$TMP/bb.render" "$TMP/bbo" x.txt r 1 > /dev/null'
  check "defer --base: the prepared base" file_is bbo/.deferred/x.txt.base 'a\nB\nc\n'

  # A project with CRLF line ends: hunks and result as normalized as the merge.
  fixture cr x.txt 'a\nb\nc\n' 'a\r\nb\r\nc\r\nX\r\n' 'z\na\nB\nc\n'
  check "CRLF: merge runs" eval 'ts merge "$TMP/cr" "$TMP/cr.render" "$TMP/cro" > /dev/null'
  check "CRLF: defer runs" eval 'ts defer "$TMP/cr" "$TMP/cr.render" "$TMP/cro" x.txt r 1 > /dev/null'
  check "CRLF: the result has LF ends" file_is cro/x.txt 'a\nB\nc\nX\n'

  # The user's git setup cannot change the hunks: GIT_DIFF_OPTS asks for context lines,
  # and a textconv driver from the global attributes doubles every line.
  mkdir -p "$TMP/gh"
  printf '[core]\n\tattributesFile = %s\n[diff "twice"]\n\ttextconv = sed p\n' "$TMP/gh/attrs" \
    > "$TMP/gh/.gitconfig"
  printf '* diff=twice\n' > "$TMP/gh/attrs"
  fixture gp x.txt 'p1\np2\np3\np4\np5\np6\np7\n' 'p1\np2\np3\np4\np5\np6\np7\nX\n' \
    'p1\np2\nP3\np4\np5\np6\np7\n'
  check "git setup: merge runs" eval 'ts merge "$TMP/gp" "$TMP/gp.render" "$TMP/gpo" > /dev/null'
  check "git setup: hunks runs" \
    eval 'env HOME="$TMP/gh" GIT_DIFF_OPTS=--unified=1 $SH "$SCRIPT" hunks "$TMP/gp" "$TMP/gpo" x.txt > "$TMP/gh.out"'
  check "git setup: the hunk as without it" file_is gh.out 'hunk\t1\t+1 -1\n p1\n p2\n-p3\n+P3\n p4\n p5\n'
  check "git setup: defer runs" \
    eval 'env HOME="$TMP/gh" GIT_DIFF_OPTS=--unified=1 $SH "$SCRIPT" defer "$TMP/gp" "$TMP/gp.render" "$TMP/gpo" x.txt r 1 > /dev/null'
  check "git setup: no line lost" file_is gpo/x.txt 'p1\np2\np3\np4\np5\np6\np7\nX\n'
  check "git setup: the base keeps every line" \
    file_is gpo/.deferred/x.txt.base 'p1\np2\np3\np4\np5\np6\np7\n'

  # --- stand-ins: --registry and --snapshot instead of the files below .claude/ ---
  put op/a.txt 'a\nb\nc\nP\n'
  put op/k.txt 'a\nP\n'
  put op.snap/a.txt.base 'a\nb\nc\n'
  put op.snap/k.txt.base 'a\nb\n'
  put op.render/a.txt 'A\nb\nc\n'
  put op.render/k.txt 'a\nT\n'
  put op.reg '## Files\n\n| Path | Kind | Reason | Since |\n|---|---|---|---|\n| `k.txt` | keep | project wins | 2026-10-25 |\n'
  check "status with stand-ins runs" \
    eval 'ts status --registry "$TMP/op.reg" --snapshot "$TMP/op.snap" "$TMP/op" > "$TMP/os.tsv"'
  check "status: bases from the stand-in snapshot" row_is os a.txt extends none "+1 -0"
  check "status: kind from the stand-in registry" row_is os k.txt deviates keep
  ts status "$TMP/op" > /dev/null 2>&1
  check "status without stand-in: no snapshot, exit 3" test $? -eq 3
  check "merge with stand-ins runs" \
    eval 'ts merge --registry "$TMP/op.reg" --snapshot "$TMP/op.snap" "$TMP/op" "$TMP/op.render" "$TMP/oo" > "$TMP/om.tsv"'
  check "merge: stand-in base" row_is om a.txt merged 0
  check "merge: keep row of the stand-in registry" row_is om k.txt kept 1 keep
  check "snapshot into a stand-in folder" \
    eval 'ts snapshot --snapshot "$TMP/op.snap2" "$TMP/op" "$TMP/op.render" a.txt > /dev/null'
  check "snapshot: base written to the stand-in" file_is op.snap2/a.txt.base 'A\nb\nc\n'
  refute "snapshot: project left alone" test -e "$TMP/op/.claude"
  tgit "$TMP/op" init -q
  tgit "$TMP/op" add -A
  tgit "$TMP/op" commit -q -m base
  put op/a.txt 'a\nb\nc\nQ\n'
  check "changed with stand-ins runs" \
    eval 'ts changed --registry "$TMP/op.reg" --snapshot "$TMP/op.snap" "$TMP/op" > "$TMP/oc.tsv"'
  check "changed: touched file against the stand-in base" row_is oc a.txt extends none
  refute "an option the command does not take is refused" \
    ts render --registry "$TMP/op.reg" "$TEMPLATE" "$TMP/op.reg" "$TMP/ox"
  refute "snapshot takes no --base" ts snapshot --base "$TMP/op.snap" "$TMP/op" "$TMP/op.render" a.txt
  refute "unknown option refused" ts status --nope "$TMP/op"
  refute "--registry needs an existing file" ts status --registry "$TMP/none.md" "$TMP/op"

  # --- base-from-history (needs the full history of this checkout) ---------------
  if [ "$(git -C "$ROOT" rev-parse --is-shallow-repository 2> /dev/null)" = false ]; then
    for b_v in 0.11.2 0.13.2 1.0.0 1.2.1; do
      check "base-from-history $b_v" eval 'ts base-from-history "$ROOT" "$b_v" "$TMP/h-$b_v" > /dev/null'
      check "base-from-history $b_v: MANIFEST exported" test -f "$TMP/h-$b_v/template/MANIFEST.md"
    done
    check "base-from-history 0.13.2: version file" file_is h-0.13.2/template/VERSION '0.13.2\n'
    check "base-from-history 1.0.0: plugin.json" grep -q '"version": "1.0.0"' "$TMP/h-1.0.0/.claude-plugin/plugin.json"
    check "base-from-history 1.2.1 (no template change): plugin.json" \
      grep -q '"version": "1.2.1"' "$TMP/h-1.2.1/.claude-plugin/plugin.json"
    refute "base-from-history: unknown version refused" ts base-from-history "$ROOT" 0.0.1 "$TMP/h-x"
    refute "base-from-history: kit-only version before the move refused" \
      ts base-from-history "$ROOT" 0.20.0 "$TMP/h-w"
  fi
  refute "base-from-history: invalid version refused" ts base-from-history "$ROOT" 1.x "$TMP/h-y"
  refute "base-from-history: not a git checkout refused" ts base-from-history "$TMP/nosnap" 1.0.0 "$TMP/h-z"
  check "base-from-history: no git checkout — the message names the clone command" \
    eval '! ts base-from-history "$TMP/nosnap" 1.0.0 "$TMP/h-z" 2> "$TMP/h-z.err" && grep -q "git clone https://" "$TMP/h-z.err"'
  check "base-from-history: called by its bare name, the message still names the clone command" \
    eval '! (cd "${SCRIPT%/*}" && $SH template-sync.sh base-from-history "$TMP/nosnap" 1.0.0 "$TMP/h-z") 2> "$TMP/h-z.err" && grep -q "git clone https://" "$TMP/h-z.err"'

  # A small kit history: 9.1.0 changes core/a.txt twice; 9.2.0 bumps and changes the
  # template in one commit; 9.3.0 is bumped first and changes the template later; 9.4.0
  # changes only the MANIFEST twice; 9.5.0 is a release without a template change.
  mkdir -p "$TMP/bk/plugins/coding-kit/template"
  printf 'manifest\n' > "$TMP/bk/plugins/coding-kit/template/MANIFEST.md"
  tgit "$TMP/bk" init -q
  bk_commit 9.0.0 core/a.txt 0
  bk_commit 9.1.0 core/a.txt 1
  bk_commit 9.1.0 core/a.txt 2
  bk_commit 9.2.0 core/b.txt 1
  bk_commit 9.3.0 - -
  bk_commit 9.3.0 modules/m/x.txt 1
  bk_commit 9.4.0 MANIFEST.md 'manifest 2'
  bk_commit 9.4.0 MANIFEST.md 'manifest 3'
  bk_commit 9.5.0 - -
  for bk_v in 9.1.0 9.2.0 9.3.0 9.4.0 9.5.0; do
    check "base-from-history of the fixture kit runs: $bk_v" \
      eval 'ts base-from-history "$TMP/bk" "$bk_v" "$TMP/bk-$bk_v" > "$TMP/bk-$bk_v.tsv"'
  done
  check "base-from-history: the newest state of the version" file_is bk-9.1.0/template/core/a.txt '2\n'
  check "base-from-history: a file that changed within the version varies" \
    eval '[ "$(grep "^varies" "$TMP/bk-9.1.0.tsv")" = "$(printf "varies\tcore/a.txt")" ]'
  refute "base-from-history: bump and change in one commit — nothing varies" \
    grep -q '^varies' "$TMP/bk-9.2.0.tsv"
  check "base-from-history: bumped before the change — the change varies" \
    eval '[ "$(grep "^varies" "$TMP/bk-9.3.0.tsv")" = "$(printf "varies\tmodules/m/x.txt")" ]'
  refute "base-from-history: changes outside core/ and modules/ do not vary" \
    grep -q '^varies' "$TMP/bk-9.4.0.tsv"
  refute "base-from-history: a release without a template change does not vary" \
    grep -q '^varies' "$TMP/bk-9.5.0.tsv"
  git -c core.hooksPath=/dev/null clone -q --depth 1 "file://$TMP/bk" "$TMP/bk-shallow"
  check "base-from-history: a version missing from a shallow clone names fetch --unshallow" \
    eval '! ts base-from-history "$TMP/bk-shallow" 9.1.0 "$TMP/bk-s" 2> "$TMP/bk-s.err" && grep -q "fetch --unshallow" "$TMP/bk-s.err"'
  check "base-from-history: an unknown version in a full clone does not name it" \
    eval '! ts base-from-history "$TMP/bk" 8.0.0 "$TMP/bk-u" 2> "$TMP/bk-u.err" && ! grep -q unshallow "$TMP/bk-u.err"'

  # --- registry: rows outside ## Files and ## Rules ---------------------------------
  # The format before 1.1.0 has one table without a kind column: its keep row is not
  # read, and every command that reads the registry warns.
  fixture or justfile 'a\nb\n' 'a\nP\n' 'a\nT\n'
  mkdir -p "$TMP/or/.claude" "$TMP/or.seeds"
  printf '# Convention Overrides\n\n| File / rule | Deviation | Reason | Since |\n|---|---|---|---|\n| justfile | project keeps its version | own recipes | 2026-01-01 |\n' \
    > "$TMP/or/.claude/convention-overrides.md"
  tgit "$TMP/or" init -q
  tgit "$TMP/or" add -A
  tgit "$TMP/or" commit -q -m base
  check "old registry: merge runs" \
    eval 'ts merge "$TMP/or" "$TMP/or.render" "$TMP/or-m" > "$TMP/or-m.tsv" 2> "$TMP/or-m.err"'
  check "old registry: its keep row is not read" line_in or-m justfile conflict 1 none -
  check "old registry: merge warns" grep -q 'outside ## Files and ## Rules' "$TMP/or-m.err"
  check "old registry: status warns" \
    eval 'ts status "$TMP/or" > /dev/null 2> "$TMP/or-s.err" && grep -q "outside ## Files and ## Rules" "$TMP/or-s.err"'
  check "old registry: changed warns" \
    eval 'ts changed "$TMP/or" > /dev/null 2> "$TMP/or-c.err" && grep -q "outside ## Files and ## Rules" "$TMP/or-c.err"'
  check "old registry: zones warns" \
    eval 'ts zones "$TMP/or" "$TMP/or.seeds" "$TMP/or-z" > /dev/null 2> "$TMP/or-z.err" && grep -q "outside ## Files and ## Rules" "$TMP/or-z.err"'
  # Transferred into ## Files: kept and no warning; a rest of the old table still warns.
  fixture ot justfile 'a\nb\n' 'a\nP\n' 'a\nT\n'
  registry ot '| `justfile` | keep | own recipes | 2026-01-01 |'
  check "transferred registry: merge runs" \
    eval 'ts merge "$TMP/ot" "$TMP/ot.render" "$TMP/ot-m" > "$TMP/ot-m.tsv" 2> "$TMP/ot-m.err"'
  check "transferred registry: the keep row applies" line_in ot-m justfile kept 1 keep -
  refute "transferred registry: no warning" grep -q 'outside' "$TMP/ot-m.err"
  # The rest of the old table stands where it stood: under the title, before ## Files.
  {
    printf '# Convention Overrides\n\n| File / rule | Deviation | Reason | Since |\n|---|---|---|---|\n'
    sed 1d "$TMP/ot/.claude/convention-overrides.md"
  } > "$TMP/ot-registry"
  mv "$TMP/ot-registry" "$TMP/ot/.claude/convention-overrides.md"
  check "half transferred registry: still warns" \
    eval 'ts status "$TMP/ot" > /dev/null 2> "$TMP/ot-s.err" && grep -q "outside ## Files and ## Rules" "$TMP/ot-s.err"'

  # --- never-had: a rendered base against the project's git history ------------------
  # nh had gone.txt and deleted it, and has ab.txt; it never had never.txt and a*.txt
  # (as a glob, a*.txt would match ab.txt).
  put nh/keep.txt 'k\n'
  put nh/gone.txt 'g\n'
  put nh/ab.txt 'x\n'
  tgit "$TMP/nh" init -q
  tgit "$TMP/nh" add -A
  tgit "$TMP/nh" commit -q -m one
  rm "$TMP/nh/gone.txt"
  tgit "$TMP/nh" add -A
  tgit "$TMP/nh" commit -q -m two
  for nh_t in keep.txt gone.txt never.txt 'a*.txt'; do
    put "nh.base/$nh_t" 'n\n'
    put "nh.render/$nh_t" 'n\n'
  done
  check "merge --base in a git project runs" \
    eval 'ts merge --base "$TMP/nh.base" "$TMP/nh" "$TMP/nh.render" "$TMP/nh-m" > "$TMP/nh-m.tsv"'
  check "merge --base: never in the history: never-had" line_in nh-m never.txt never-had 0 none -
  check "never-had: the result is the template" file_is nh-m/never.txt 'n\n'
  check "merge --base: deleted in the history: missing" line_in nh-m gone.txt missing 0 none -
  check "merge --base: a name with a glob character counts literally" \
    line_in nh-m 'a*.txt' never-had 0 none -
  check "status --base in a git project runs" \
    eval 'ts status --base "$TMP/nh.base" "$TMP/nh" > "$TMP/nh-s.tsv"'
  check "status --base: never in the history: never-had" line_in nh-s never.txt never-had none - -
  check "status --base: deleted in the history: missing" line_in nh-s gone.txt missing none - -
  # Without --base the snapshot proves that the project had the file.
  put nh/.claude/template-base/never.txt.base 'n\n'
  check "merge with a snapshot runs" \
    eval 'ts merge "$TMP/nh" "$TMP/nh.render" "$TMP/nh-w" > "$TMP/nh-w.tsv"'
  check "merge with a snapshot: missing, not never-had" line_in nh-w never.txt missing 0 none -
  # Outside git there is no history to ask.
  put nn/keep.txt 'k\n'
  check "merge --base outside git runs" \
    eval 'ts merge --base "$TMP/nh.base" "$TMP/nn" "$TMP/nh.render" "$TMP/nn-m" > "$TMP/nn-m.tsv"'
  check "merge --base outside git: missing" line_in nn-m never.txt missing 0 none -
  # A project below the top level of its repository; a repository without a commit.
  put nhs/proj/keep.txt 'k\n'
  put nhs/proj/gone.txt 'g\n'
  tgit "$TMP/nhs" init -q
  tgit "$TMP/nhs" add -A
  tgit "$TMP/nhs" commit -q -m one
  rm "$TMP/nhs/proj/gone.txt"
  check "merge --base below the top level runs" \
    eval 'ts merge --base "$TMP/nh.base" "$TMP/nhs/proj" "$TMP/nh.render" "$TMP/nhs-m" > "$TMP/nhs-m.tsv" 2> /dev/null'
  check "below the top level: the history of the project folder counts" \
    line_in nhs-m gone.txt missing 0 none -
  check "below the top level: never-had" line_in nhs-m never.txt never-had 0 none -
  put nhu/keep.txt 'k\n'
  tgit "$TMP/nhu" init -q
  check "merge --base without a commit runs" \
    eval 'ts merge --base "$TMP/nh.base" "$TMP/nhu" "$TMP/nh.render" "$TMP/nhu-m" > "$TMP/nhu-m.tsv"'
  check "without a commit: never-had" line_in nhu-m gone.txt never-had 0 none -
}
