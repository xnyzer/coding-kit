# log cases for tests/template-sync/run.sh — sourced, uses its helpers and those of
# sync.sh (ts, tgit, file_is). template-sync.sh log-start and log-end (F-091): the
# protocol of an update-conventions run in private/template-migration/, the header block
# of the protocol and that of proposals.md.

# The kit version the script reads from the plugin.json next to it.
lg_kit_version() {
  sed -n 's/.*"version"[ ]*:[ ]*"\([^"]*\)".*/\1/p' \
    "$ROOT/plugins/coding-kit/.claude-plugin/plugin.json" | sed -n 1p
}

# lg_project NAME RULES STAMP — a git work tree at $TMP/lg/NAME with RULES as its
# .gitignore ("-" for none) and STAMP in .claude/template-version ("-" for none), both
# in a first commit.
lg_project() {
  mkdir -p "$TMP/lg/$1"
  tgit "$TMP/lg/$1" init -q
  if [ "$2" != - ]; then printf '%s\n' "$2" > "$TMP/lg/$1/.gitignore"; fi
  if [ "$3" != - ]; then
    mkdir -p "$TMP/lg/$1/.claude"
    printf '%s\n' "$3" > "$TMP/lg/$1/.claude/template-version"
  fi
  tgit "$TMP/lg/$1" add -A
  tgit "$TMP/lg/$1" commit -q --allow-empty -m init
}

# lg_says OUT FORMAT COMMAND ARGS… — the command succeeds and prints exactly what printf
# FORMAT produces; output in $TMP/lg/OUT.out, stderr in $TMP/lg/OUT.err.
lg_says() {
  ls_out=$1 ls_format=$2
  shift 2
  ts "$@" > "$TMP/lg/$ls_out.out" 2> "$TMP/lg/$ls_out.err" && file_is "lg/$ls_out.out" "$ls_format"
}

# lg_lines_are FILE LINE… — FILE holds exactly these lines.
lg_lines_are() {
  la_file=$1
  shift
  printf '%s\n' "$@" > "$TMP/lg/expected-lines"
  cmp -s "$la_file" "$TMP/lg/expected-lines"
}

# lg_head_is LOG LINE… — LOG without its started line (line 2) is exactly these lines.
lg_head_is() {
  lh_file=$1
  shift
  sed 2d "$lh_file" > "$TMP/lg/head-actual"
  lg_lines_are "$TMP/lg/head-actual" "$@"
}

# lg_started_ok LOG — line 2 of LOG is the start of today with a time.
lg_started_ok() {
  sed -n 2p "$1" | grep -qx "started: $lg_today [0-2][0-9]:[0-5][0-9]:[0-5][0-9]"
}

# lg_refused OUT COMMAND ARGS… — the command fails; stderr in $TMP/lg/OUT.err.
lg_refused() {
  lr_out=$1
  shift
  ! ts "$@" > /dev/null 2> "$TMP/lg/$lr_out.err"
}

# lg_header FILE STARTED STATE — a protocol written by hand with a header block.
lg_header() {
  printf '%s\n' '---' "started: $2" 'stamp-before: 3.9.0' 'kit-version: 3.10.0' \
    'kind: sync' 'commit-before: none' 'previous-log: -' "state: $3" '---' '' 'body' > "$1"
}

# lg_bare NAME KIND — log-start for project NAME, the script called by its bare name in
# its own folder; output in $TMP/lg/NAME.out.
lg_bare() {
  (cd "${SCRIPT%/*}" && $SH template-sync.sh log-start "$TMP/lg/$1" "$2") > "$TMP/lg/$1.out"
}

# Sum of every file below the protocol folder of project NAME — to tell whether a refused
# command wrote there.
lg_folder_sum() {
  tree_sum "lg/$1/private/template-migration"
}

run_log_cases() {
  lg_rules='private/*
!private/README.md'
  lg_kv=$(lg_kit_version)
  lg_today=$(date +%Y-%m-%d)
  lg_dir=private/template-migration

  # --- log-start ------------------------------------------------------------------
  lg_project p "$lg_rules" 3.11.0
  lg_hash=$(tgit "$TMP/lg/p" rev-parse --short HEAD)
  lg_a=$lg_dir/log-$lg_today-3.11.0-to-$lg_kv.md
  lg_b=$lg_dir/log-$lg_today-3.11.0-to-$lg_kv-2.md
  lg_c=$lg_dir/log-$lg_today-3.11.0-to-$lg_kv-3.md
  check "log-start: names the new protocol and no previous one" \
    lg_says p1 "log\t$lg_a\nprevious\t-\t-\n" log-start "$TMP/lg/p" sync
  check "log-start: the start fields, the end fields still -" lg_head_is "$TMP/lg/p/$lg_a" \
    '---' 'stamp-before: 3.11.0' "kit-version: $lg_kv" 'kind: sync' \
    "commit-before: $lg_hash" 'previous-log: -' 'state: running' 'stamp-after: -' \
    'check: -' 'module: -' 'fragments: -' 'host: -' 'visibility: -' '---'
  check "log-start: started is today with a time" lg_started_ok "$TMP/lg/p/$lg_a"
  check "log-start: no temp file is left" \
    eval '[ "$(ls -A "$TMP/lg/p/$lg_dir")" = "${lg_a##*/}" ]'
  check "log-start: git does not see the protocol" \
    eval '[ -z "$(tgit "$TMP/lg/p" status --porcelain)" ]'
  check "log-start: the same name again gets -2, the first is the previous one" \
    lg_says p2 "log\t$lg_b\nprevious\t${lg_a##*/}\trunning\n" log-start "$TMP/lg/p" sync
  check "log-start: the header names the previous protocol" \
    grep -qx "previous-log: ${lg_a##*/}" "$TMP/lg/p/$lg_b"
  check "log-start: a third start gets -3" \
    lg_says p3 "log\t$lg_c\nprevious\t${lg_b##*/}\trunning\n" log-start "$TMP/lg/p" sync

  # The previous protocol is the one that started last, not the last by name: 3.10.0
  # sorts before 3.9.0, and a file without a header block is no protocol.
  lg_project o "$lg_rules" 3.10.0
  mkdir -p "$TMP/lg/o/$lg_dir"
  lg_header "$TMP/lg/o/$lg_dir/log-2026-05-01-3.9.0-to-3.10.0.md" '2026-05-01 10:00:00' complete
  lg_header "$TMP/lg/o/$lg_dir/log-2026-05-01-3.10.0-to-3.10.0.md" '2026-05-01 12:00:00' aborted
  printf '%s\n' 'notes from an earlier run, by hand' > "$TMP/lg/o/$lg_dir/log-hand.md"
  check "log-start: the previous protocol is the one with the latest start" \
    lg_says o1 "log\t$lg_dir/log-$lg_today-3.10.0-to-$lg_kv.md\nprevious\tlog-2026-05-01-3.10.0-to-3.10.0.md\taborted\n" \
    log-start "$TMP/lg/o" sync

  # Two runs that started in the same second: the -2 run is the later one.
  lg_project t "$lg_rules" 3.10.0
  mkdir -p "$TMP/lg/t/$lg_dir"
  lg_header "$TMP/lg/t/$lg_dir/log-2026-05-02-3.10.0-to-3.10.0.md" '2026-05-02 09:00:00' aborted
  lg_header "$TMP/lg/t/$lg_dir/log-2026-05-02-3.10.0-to-3.10.0-2.md" '2026-05-02 09:00:00' complete
  check "log-start: of two runs started in the same second the -2 run is the previous one" \
    lg_says t1 "log\t$lg_dir/log-$lg_today-3.10.0-to-$lg_kv.md\nprevious\tlog-2026-05-02-3.10.0-to-3.10.0-2.md\tcomplete\n" \
    log-start "$TMP/lg/t" sync

  # A migration: no stamp, no commit yet; a run of several kinds.
  mkdir -p "$TMP/lg/n"
  tgit "$TMP/lg/n" init -q
  printf '%s\n' "$lg_rules" > "$TMP/lg/n/.gitignore"
  lg_n=$lg_dir/log-$lg_today-none-to-$lg_kv.md
  check "log-start: without a stamp the name says none" \
    lg_says n1 "log\t$lg_n\nprevious\t-\t-\n" log-start "$TMP/lg/n" migration,features
  check "log-start: without stamp and commit both are none, the kinds as given" \
    lg_head_is "$TMP/lg/n/$lg_n" '---' 'stamp-before: none' "kit-version: $lg_kv" \
    'kind: migration,features' 'commit-before: none' 'previous-log: -' 'state: running' \
    'stamp-after: -' 'check: -' 'module: -' 'fragments: -' 'host: -' 'visibility: -' '---'

  # Called by its bare name in its own folder, the script still finds its plugin.json.
  lg_project r "$lg_rules" 3.11.0
  check "log-start: called by its bare name it reads the kit version" \
    eval 'lg_bare r sync &&
      file_is lg/r.out "log\t$lg_dir/log-$lg_today-3.11.0-to-$lg_kv.md\nprevious\t-\t-\n"'

  lg_project norule - 3.11.0
  check "log-start: without an ignore rule nothing is written" \
    lg_says norule 'not-ignored\n' log-start "$TMP/lg/norule" sync
  check "log-start: without an ignore rule no folder appears" test ! -e "$TMP/lg/norule/private"
  mkdir -p "$TMP/lg/nogit"
  check "log-start: outside a git work tree nothing is written" \
    lg_says nogit 'not-ignored\n' log-start "$TMP/lg/nogit" sync
  check "log-start: outside a git work tree no folder appears" test ! -e "$TMP/lg/nogit/private"

  lg_project bad "$lg_rules" '../../x'
  check "log-start: a stamp that is no version is refused" lg_refused bad1 log-start "$TMP/lg/bad" sync
  check "log-start: the refusal names the stamp" grep -q 'stamp' "$TMP/lg/bad1.err"
  lg_project k "$lg_rules" 3.11.0
  check "log-start: an unknown kind is refused" lg_refused k1 log-start "$TMP/lg/k" sync,foo
  check "log-start: the refusal names the kind" grep -q 'foo' "$TMP/lg/k1.err"
  check "log-start: an empty kind is refused" lg_refused k2 log-start "$TMP/lg/k" ''
  check "log-start: a kind list with an empty entry is refused" \
    lg_refused k3 log-start "$TMP/lg/k" sync,
  check "log-start: a refused kind writes nothing" test ! -e "$TMP/lg/k/private"
  check "log-start: a missing project is refused" \
    lg_refused k4 log-start "$TMP/lg/missing" sync
  check "log-start: one operand is wrong usage" lg_refused k5 log-start "$TMP/lg/k"

  # --- log-end --------------------------------------------------------------------
  # A body as the skill appends it, the last line without a line break.
  printf '\n# Protokoll\n\n## A2.5 Dateien\n\n- justfile — merged → übernommen (Nutzer)\nletzte Zeile' \
    >> "$TMP/lg/p/$lg_a"
  tail -n +16 "$TMP/lg/p/$lg_a" > "$TMP/lg/p-body"
  lg_started=$(sed -n 2p "$TMP/lg/p/$lg_a")
  answers "$TMP/lg/p/.claude/template-answers" python private HOST=github \
    FRAGMENTS=docker,react
  printf '%s\n' "$lg_kv" > "$TMP/lg/p/.claude/template-version"
  check "log-end: names the protocol and its state" \
    lg_says pe1 "ended\t$lg_a\tcomplete\n" log-end "$TMP/lg/p" "$lg_a" complete green
  sed -n 1,15p "$TMP/lg/p/$lg_a" > "$TMP/lg/p-head"
  check "log-end: the header block after the end" lg_lines_are "$TMP/lg/p-head" \
    '---' "$lg_started" 'stamp-before: 3.11.0' "kit-version: $lg_kv" 'kind: sync' \
    "commit-before: $lg_hash" 'previous-log: -' 'state: complete' "stamp-after: $lg_kv" \
    'check: green' 'module: python' 'fragments: docker,react' 'host: github' \
    'visibility: private' '---'
  check "log-end: the body stays byte for byte" \
    eval 'tail -n +16 "$TMP/lg/p/$lg_a" | cmp -s - "$TMP/lg/p-body"'
  lg_sum=$(cksum < "$TMP/lg/p/$lg_a")
  check "log-end: a protocol that is no longer running is refused" \
    lg_refused pe2 log-end "$TMP/lg/p" "$lg_a" aborted red
  check "log-end: the refusal names the state" grep -q 'complete' "$TMP/lg/pe2.err"
  check "log-end: a refused end leaves the protocol as it was" \
    eval '[ "$(cksum < "$TMP/lg/p/$lg_a")" = "$lg_sum" ]'

  # Answers from a stand-in: a missing key gives -.
  answers "$TMP/lg/stand-in" go public -OWNER
  check "log-end: --answers takes the answers from the stand-in" \
    lg_says pe3 "ended\t$lg_b\taborted\n" log-end --answers "$TMP/lg/stand-in" \
    "$TMP/lg/p" "$lg_b" aborted not-run
  check "log-end: the stand-in values, - where a key is missing" \
    eval 'sed -n 8,15p "$TMP/lg/p/$lg_b" > "$TMP/lg/pb-tail" &&
      lg_lines_are "$TMP/lg/pb-tail" "state: aborted" "stamp-after: $lg_kv" "check: not-run" \
        "module: go" "fragments: -" "host: -" "visibility: public" "---"'

  # Refusals, each before anything is written.
  printf '%s\n' 'notes by hand' > "$TMP/lg/p/$lg_dir/log-hand.md"
  lg_hand_sum=$(lg_folder_sum p)
  check "log-end: an unknown state is refused" \
    lg_refused pr1 log-end "$TMP/lg/p" "$lg_c" done green
  check "log-end: an unknown check is refused" \
    lg_refused pr2 log-end "$TMP/lg/p" "$lg_c" complete yellow
  check "log-end: a path out of the folder is refused" \
    lg_refused pr3 log-end "$TMP/lg/p" "$lg_dir/../../log-x.md" complete green
  check "log-end: a path in another folder is refused" \
    lg_refused pr4 log-end "$TMP/lg/p" private/other/log-x.md complete green
  check "log-end: a file that is no log-*.md is refused" \
    lg_refused pr5 log-end "$TMP/lg/p" "$lg_dir/notes.md" complete green
  check "log-end: a missing protocol is refused" \
    lg_refused pr6 log-end "$TMP/lg/p" "$lg_dir/log-missing.md" complete green
  check "log-end: a protocol without a header block is refused" \
    lg_refused pr7 log-end "$TMP/lg/p" "$lg_dir/log-hand.md" complete green
  # log-*.md matches a path through a folder log-a as well; the second check keeps the
  # protocol right in the folder. Without it, x.md (a running header) would be closed.
  mkdir -p "$TMP/lg/p/$lg_dir/log-a"
  lg_header "$TMP/lg/p/x.md" '2026-05-03 08:00:00' running
  lg_x_sum=$(cksum < "$TMP/lg/p/x.md")
  check "log-end: a path that leaves the folder through a log-* folder is refused" \
    lg_refused pr9 log-end "$TMP/lg/p" "$lg_dir/log-a/../../../x.md" complete green
  check "log-end: the file outside the folder stays as it was" \
    eval '[ "$(cksum < "$TMP/lg/p/x.md")" = "$lg_x_sum" ]'
  check "log-end: three operands are wrong usage" \
    lg_refused pr8 log-end "$TMP/lg/p" "$lg_c" complete
  check "log-end: the refusals wrote nothing" eval '[ "$(lg_folder_sum p)" = "$lg_hand_sum" ]'

  # Without answers and stamp every value is - or none; no proposals.md: nothing created.
  rm "$TMP/lg/p/.claude/template-answers" "$TMP/lg/p/.claude/template-version"
  check "log-end: --proposals without proposals.md says missing" \
    lg_says pe4 "ended\t$lg_c\tcomplete\nproposals\tmissing\n" log-end --proposals \
    "$TMP/lg/p" "$lg_c" complete red
  check "log-end: without answers and stamp the values are - and none" \
    eval 'sed -n 8,15p "$TMP/lg/p/$lg_c" > "$TMP/lg/pc-tail" &&
      lg_lines_are "$TMP/lg/pc-tail" "state: complete" "stamp-after: none" "check: red" \
        "module: -" "fragments: -" "host: -" "visibility: -" "---"'
  check "log-end: no proposals.md is created" test ! -e "$TMP/lg/p/$lg_dir/proposals.md"

  # --- proposals.md ---------------------------------------------------------------
  lg_project q "$lg_rules" 3.12.0
  lg_q=$lg_dir/log-$lg_today-3.12.0-to-$lg_kv.md
  ts log-start "$TMP/lg/q" sync > /dev/null
  # Two proposals; headings inside a fence, also one fenced in the other, do not count.
  printf '%s\n' '## template: add a foo fragment' 'category: tool' '' '~~~~' \
    '## Summary' '```' '## not a proposal' '```' '~~~~' '' \
    '## kit: update-conventions — step 5 offers no choice' '```text' '## Today' '```' \
    > "$TMP/lg/q/$lg_dir/proposals.md"
  cp "$TMP/lg/q/$lg_dir/proposals.md" "$TMP/lg/q-proposals"
  check "log-end: --proposals counts the proposals" \
    lg_says qe1 "ended\t$lg_q\tcomplete\nproposals\t2\n" log-end --proposals \
    "$TMP/lg/q" "$lg_q" complete green
  check "log-end: a proposals.md without header block gets one in front" \
    eval 'sed -n 1,6p "$TMP/lg/q/$lg_dir/proposals.md" > "$TMP/lg/q-head" &&
      lg_lines_are "$TMP/lg/q-head" "---" "updated: $lg_today" "run: 3.12.0-to-$lg_kv" \
        "count: 2" "---" ""'
  check "log-end: the proposals stay byte for byte" \
    eval 'tail -n +7 "$TMP/lg/q/$lg_dir/proposals.md" | cmp -s - "$TMP/lg/q-proposals"'

  # A header block that is there gets the new values in place.
  printf '%s\n' '' '## template: add a bar fragment' 'category: tool' \
    >> "$TMP/lg/q/$lg_dir/proposals.md"
  tail -n +6 "$TMP/lg/q/$lg_dir/proposals.md" > "$TMP/lg/q-proposals"
  lg_q2=$lg_dir/log-$lg_today-3.12.0-to-$lg_kv-2.md
  ts log-start "$TMP/lg/q" revise > /dev/null
  check "log-end: --proposals recounts" \
    lg_says qe2 "ended\t$lg_q2\tcomplete\nproposals\t3\n" log-end --proposals \
    "$TMP/lg/q" "$lg_q2" complete not-run
  check "log-end: the header block is set in place" \
    eval 'sed -n 1,5p "$TMP/lg/q/$lg_dir/proposals.md" > "$TMP/lg/q-head" &&
      lg_lines_are "$TMP/lg/q-head" "---" "updated: $lg_today" "run: 3.12.0-to-$lg_kv" \
        "count: 3" "---"'
  check "log-end: below the header block nothing changes" \
    eval 'tail -n +6 "$TMP/lg/q/$lg_dir/proposals.md" | cmp -s - "$TMP/lg/q-proposals"'
  check "log-end: git does not see protocols and proposals" \
    eval '[ -z "$(tgit "$TMP/lg/q" status --porcelain)" ]'
}
