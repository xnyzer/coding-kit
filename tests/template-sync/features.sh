# Features index cases for tests/template-sync/run.sh — sourced, uses its helpers.
# They test the template script scripts/features-index.sh as a project runs it: from the
# project root, on features/.

FI=$TEMPLATE/core/scripts/features-index.sh

# fx_run NAME MODE — runs the script in project NAME; output in $TMP/NAME.out.
fx_run() {
  (cd "$TMP/$1" && $SH "$FI" "$2") > "$TMP/$1.out" 2>&1
}

fx_ok() { fx_run "$1" check; }

# fx_finds NAME TEXT — the check fails and its output contains TEXT.
fx_finds() {
  ! fx_run "$1" check && grep -qF -- "$2" "$TMP/$1.out"
}

# fx_base NAME — project NAME with the rendered features/INDEX.md, next-feature F-100.
fx_base() {
  rm -rf "${TMP:?}/$1"
  mkdir -p "$TMP/$1/features"
  sed 's/^next-feature: .*/next-feature: F-100/' "$TMP/fx-render/features/INDEX.md" \
    > "$TMP/$1/features/INDEX.md"
}

# fx_feature NAME NUMBER STATUS TITLE [LINE]… — features/F-NUMBER-demo-NUMBER.md with a
# valid header block for STATUS; each LINE is one more header line.
fx_feature() {
  ff_name=$1 ff_num=$2 ff_status=$3 ff_title=$4
  shift 4
  {
    printf '%s\n' --- "id: F-$ff_num" "title: $ff_title" 'type: feature' \
      "status: $ff_status" 'created: 2026-10-01'
    [ $# -gt 0 ] && printf '%s\n' "$@"
    printf '%s\n' --- '' "# F-$ff_num — $ff_title"
  } > "$TMP/$ff_name/features/F-$ff_num-demo-$ff_num.md"
}

# fx_body NAME NUMBER TITLE LINE… — features/F-NUMBER-demo-NUMBER.md with a valid BACKLOG
# header block for TITLE, followed by LINE… as they are (no H1 of its own).
fx_body() {
  fb_name=$1 fb_num=$2 fb_title=$3
  shift 3
  {
    printf '%s\n' --- "id: F-$fb_num" "title: $fb_title" 'type: feature' 'status: BACKLOG' \
      'created: 2026-10-01' ---
    if [ $# -gt 0 ]; then printf '%s\n' "$@"; fi
  } > "$TMP/$fb_name/features/F-$fb_num-demo-$fb_num.md"
}

# fx_order NAME TEXT — the recommended order of project NAME says TEXT.
fx_order() {
  awk -v t="$2" '/^_Nothing planned yet/ { print t; next } { print }' \
    "$TMP/$1/features/INDEX.md" > "$TMP/$1.index" && mv "$TMP/$1.index" "$TMP/$1/features/INDEX.md"
}

# fx_block NAME — the lines from the start marker to the end marker of the table.
fx_block() {
  sed -n '/^<!-- features-index -->$/,/^<!-- \/features-index -->$/p' "$TMP/$1/features/INDEX.md"
}

# fx_outside NAME — INDEX.md without the table block.
fx_outside() {
  sed '/^<!-- features-index -->$/,/^<!-- \/features-index -->$/d' "$TMP/$1/features/INDEX.md"
}

fx_same_outside() {  # NAME BEFORE-FILE
  fx_outside "$1" | cmp -s - "$2"
}

fx_block_is() {  # NAME EXPECTED-FILE
  fx_block "$1" | cmp -s - "$2"
}

run_features_cases() {
  # A fresh render: the template index and the CLAUDE.md overview
  check "render with seeds for the features cases" render fx-render docs-only private --seeds
  check "fresh render: the features check passes" fx_ok fx-render
  check "fresh render: template file left out of the check" has fx-render/features/F-000-template.md
  check "fresh render: two empty tables" eval '[ "$(fx_block fx-render | wc -l | tr -d " ")" = 11 ]'
  for fx_h in '### Goals' '### Non-goals' '### Constraints'; do
    check "fresh render: CLAUDE.md overview has $fx_h" contains fx-render/CLAUDE.md "$fx_h"
  done
  check "ts-node render with seeds" render fx-ts ts-node public --seeds
  check "fresh ts-node render: the features check passes" fx_ok fx-ts

  # write: open table by number, closed table by latest done; the order gets its links
  fx_base fxw
  fx_feature fxw 003 BACKLOG 'Pipe | im Titel'
  fx_feature fxw 1000 PLANNED 'Above 999' 'size: M' 'depends-on: F-003, F-001'
  fx_feature fxw 001 DONE 'Größe ändern' 'done: 2026-10-05'
  fx_feature fxw 002 SUPERSEDED 'Merged' 'superseded-by: F-001,F-003'
  fx_feature fxw 004 DONE 'Later done' 'done: 2026-10-07'
  fx_feature fxw 005 DROPPED 'Dropped early' 'done: 2026-10-01'
  sed 's/^next-feature: .*/next-feature: F-1001/' "$TMP/fxw/features/INDEX.md" > "$TMP/fxw.index"
  mv "$TMP/fxw.index" "$TMP/fxw/features/INDEX.md"
  fx_order fxw '1. F-003 — first; then F-1000 (needs F-003a, see `F-003`, [F-1000](old-name.md)).'
  fx_outside fxw | sed 's#^1\. F-003 — first; then F-1000 (needs F-003a, see `F-003`, \[F-1000\](old-name.md))\.$#1. [F-003](F-003-demo-003.md) — first; then [F-1000](F-1000-demo-1000.md) (needs F-003a, see `F-003`, [F-1000](F-1000-demo-1000.md)).#' > "$TMP/fxw.outside"
  check "before write: the check reports the stale tables" fx_finds fxw "out of date"
  check "before write: the check reports the missing order links" fx_finds fxw "has no link to its file"
  check "write succeeds" fx_run fxw write
  printf '%s\n' '<!-- features-index -->' '### Open' '' '| ID | Title | Status | Done |' \
    '|----|-------|--------|------|' \
    '| [F-003](F-003-demo-003.md) | Pipe \| im Titel | BACKLOG |  |' \
    '| [F-1000](F-1000-demo-1000.md) | Above 999 | PLANNED |  |' \
    '' '### Closed' '' '| ID | Title | Status | Done |' \
    '|----|-------|--------|------|' \
    '| [F-004](F-004-demo-004.md) | Later done | DONE | 2026-10-07 |' \
    '| [F-001](F-001-demo-001.md) | Größe ändern | DONE | 2026-10-05 |' \
    '| [F-005](F-005-demo-005.md) | Dropped early | DROPPED | 2026-10-01 |' \
    '| [F-002](F-002-demo-002.md) | Merged | SUPERSEDED → F-001, F-003 |  |' \
    '<!-- /features-index -->' > "$TMP/fxw.expected"
  check "write: open by number, closed by latest done, titles as in the files" fx_block_is fxw "$TMP/fxw.expected"
  check "write: order linked, glued and code numbers kept, rest untouched" fx_same_outside fxw "$TMP/fxw.outside"
  check "after write: the check passes" fx_ok fxw
  cp "$TMP/fxw/features/INDEX.md" "$TMP/fxw.written"
  check "write again" fx_run fxw write
  check "write again: nothing changes" cmp -s "$TMP/fxw/features/INDEX.md" "$TMP/fxw.written"

  # A translated table head stays
  sed -e 's/^| ID | Title | Status | Done |$/| ID | Titel | Status | Fertig |/' \
    "$TMP/fxw/features/INDEX.md" > "$TMP/fxw.index"
  mv "$TMP/fxw.index" "$TMP/fxw/features/INDEX.md"
  check "translated head: write succeeds" fx_run fxw write
  check "translated head: kept" contains fxw/features/INDEX.md '| ID | Titel | Status | Fertig |'
  check "translated head: the check passes" fx_ok fxw
  sed -e 's/^### Open$/### Offen/' -e 's/^### Closed$/### Erledigt/' \
    "$TMP/fxw/features/INDEX.md" > "$TMP/fxw.index"
  mv "$TMP/fxw.index" "$TMP/fxw/features/INDEX.md"
  check "translated headings: write succeeds" fx_run fxw write
  check "translated headings: kept" eval 'fx_block fxw | grep -qx "### Offen" && fx_block fxw | grep -qx "### Erledigt"'
  check "translated headings: the check passes" fx_ok fxw

  # A hand edit in the table is reported
  sed 's/| Merged |/| Merged by hand |/' "$TMP/fxw/features/INDEX.md" > "$TMP/fxw.index"
  mv "$TMP/fxw.index" "$TMP/fxw/features/INDEX.md"
  check "hand-edited row: stale table" fx_finds fxw "out of date"

  # Header block findings, one project each
  fx_base fxr
  fx_feature fxr 001 BACKLOG 'Fine'
  check "valid single feature: write and check pass" fx_run fxr write

  fx_base fxm
  printf '%s\n' --- 'id: F-001' 'type: feature' 'status: BACKLOG' 'created: 2026-10-01' --- \
    > "$TMP/fxm/features/F-001-demo-001.md"
  check "missing title" fx_finds fxm '`title` is missing or empty'

  fx_base fxi
  fx_feature fxi 001 BACKLOG 'Fine'
  mv "$TMP/fxi/features/F-001-demo-001.md" "$TMP/fxi/features/F-002-demo-002.md"
  check "id does not match the file name" fx_finds fxi 'does not match the file name'

  fx_base fxs
  fx_feature fxs 001 OPEN 'Fine'
  check "unknown status" fx_finds fxs 'status `OPEN` is not one of'

  fx_base fxd
  fx_feature fxd 001 DONE 'Fine'
  check "DONE without done" fx_finds fxd 'status DONE needs a `done` date'

  fx_base fxo
  fx_feature fxo 001 PLANNED 'Fine' 'done: 2026-10-02'
  check "done set while open" fx_finds fxo '`done` is set, but the status PLANNED is open'

  fx_base fxdr
  fx_feature fxdr 001 DROPPED 'Fine'
  check "DROPPED without done passes" fx_run fxdr write

  fx_base fxsu
  fx_feature fxsu 001 SUPERSEDED 'Fine'
  check "SUPERSEDED without superseded-by" fx_finds fxsu 'status SUPERSEDED needs `superseded-by`'

  fx_base fxsb
  fx_feature fxsb 001 BACKLOG 'Fine' 'superseded-by: F-002'
  check "superseded-by on another status" fx_finds fxsb '`superseded-by` is set, but the status is BACKLOG'

  fx_base fxl
  fx_feature fxl 001 BACKLOG 'Fine' 'depends-on: F-1, other'
  check "list that is not F-numbers" fx_finds fxl 'depends-on is not a comma-separated list'

  fx_base fxt
  fx_t=
  fx_n=0
  while [ "$fx_n" -lt 70 ]; do
    fx_t="${fx_t}ä"
    fx_n=$((fx_n + 1))
  done
  fx_feature fxt 001 BACKLOG "$fx_t"
  check "title of 70 characters with umlauts passes" fx_run fxt write
  fx_feature fxt 001 BACKLOG "${fx_t}x"
  check "title of 71 characters" fx_finds fxt 'the title has 71 characters'

  fx_base fxq
  fx_feature fxq 001 BACKLOG '"Quoted"'
  check "quoted value" fx_finds fxq 'the value of `title` is quoted'

  # Titles that would break the header block as YAML front matter in a preview.
  fx_base fxy
  fx_feature fxy 001 BACKLOG 'install.sh: missing login'
  fx_feature fxy 002 BACKLOG 'Issue #12 fixed'
  fx_feature fxy 003 BACKLOG '[draft] Title'
  fx_feature fxy 004 BACKLOG '`code` first'
  fx_feature fxy 005 BACKLOG '- dash first'
  fx_feature fxy 006 BACKLOG 'Plain title - with dash, comma and v2.0'
  check "colon in the title" fx_finds fxy 'F-001-demo-001.md: the title contains a colon'
  check "# in the title" fx_finds fxy 'F-002-demo-002.md: the title contains `#`'
  check "bracket at the title start" fx_finds fxy 'F-003-demo-003.md: the title starts with `[`'
  check "backtick at the title start" fx_finds fxy 'F-004-demo-004.md: the title starts with `'
  check "dash at the title start" fx_finds fxy 'F-005-demo-005.md: the title starts with `-`'
  check "plain title with dash and comma passes" eval '! grep -qF "F-006-demo-006.md" "$TMP/fxy.out"'

  # Dates (F-081): done may not come before created; write then writes nothing.
  fx_base fxdt
  fx_feature fxdt 001 DONE 'Early done' 'done: 2026-09-30'
  fx_feature fxdt 002 DONE 'Same day' 'done: 2026-10-01'
  fx_feature fxdt 003 BACKLOG 'Still open'
  check "done before created" \
    fx_finds fxdt 'F-001-demo-001.md: done 2026-09-30 lies before created 2026-10-01'
  check "done on the day of created passes" eval '! grep -qF "F-002-demo-002.md" "$TMP/fxdt.out"'
  check "no done date passes" eval '! grep -qF "F-003-demo-003.md" "$TMP/fxdt.out"'
  cp "$TMP/fxdt/features/INDEX.md" "$TMP/fxdt.before"
  refute "done before created: write fails" fx_run fxdt write
  check "done before created: INDEX.md unchanged" cmp -s "$TMP/fxdt/features/INDEX.md" "$TMP/fxdt.before"

  # Status words (F-081): a status token in capitals as the last word of the title, alone
  # or in brackets, is reported; the same word in other places or cases passes.
  fx_base fxsw
  fx_feature fxsw 001 BACKLOG 'Login bauen DONE'
  fx_feature fxsw 002 BACKLOG 'Login bauen (DONE)'
  fx_feature fxsw 003 BACKLOG 'Login bauen [IN-PROGRESS]'
  fx_feature fxsw 004 BACKLOG 'Standards-Coverage-Backstop in step-done'
  fx_feature fxsw 005 BACKLOG 'Aufgaben als done markieren'
  fx_feature fxsw 006 BACKLOG 'DONE-Status anzeigen'
  fx_feature fxsw 007 BACKLOG 'Mark the import as done'
  fx_run fxsw check
  check "a status token as the last word of the title" \
    grep -qF 'F-001-demo-001.md: the title ends with the status DONE' "$TMP/fxsw.out"
  check "a status token in round brackets" \
    grep -qF 'F-002-demo-002.md: the title ends with the status DONE' "$TMP/fxsw.out"
  check "a status token in square brackets" \
    grep -qF 'F-003-demo-003.md: the title ends with the status IN-PROGRESS' "$TMP/fxsw.out"
  check "done in other places or cases passes" eval '! grep -qE "F-00[4-7]-demo" "$TMP/fxsw.out"'

  fx_base fxu
  fx_feature fxu 001 BACKLOG 'Fine' 'priority: high'
  check "unknown field" fx_finds fxu 'unknown header field `priority`'

  fx_base fxh
  printf '%s\n' '# F-001 — no header' > "$TMP/fxh/features/F-001-demo-001.md"
  : > "$TMP/fxh/features/F-002-demo-002.md"
  check "no header block" fx_finds fxh 'F-001-demo-001.md: no header block'
  check "empty file: no header block" fx_finds fxh 'F-002-demo-002.md: no header block'

  fx_base fxc
  printf '%s\n' --- 'id: F-001' 'title: Open end' > "$TMP/fxc/features/F-001-demo-001.md"
  check "header block not closed" fx_finds fxc 'no closing `---` line'

  fx_base fxn
  fx_feature fxn 001 BACKLOG 'Fine'
  mv "$TMP/fxn/features/F-001-demo-001.md" "$TMP/fxn/features/F-001-Demo.md"
  check "file name not lowercase" fx_finds fxn 'the file name is not F-NNN-short-name.md'

  # Index findings
  fx_base fxdup
  fx_feature fxdup 001 BACKLOG 'One'
  cp "$TMP/fxdup/features/F-001-demo-001.md" "$TMP/fxdup/features/F-001-other.md"
  check "duplicate number" fx_finds fxdup 'the number F-001 is used by more than one file'

  fx_base fxnf
  fx_feature fxnf 001 BACKLOG 'Fine'
  fx_run fxnf write
  sed 's/^next-feature: .*/next-feature: F-001/' "$TMP/fxnf/features/INDEX.md" > "$TMP/fxnf.index"
  mv "$TMP/fxnf.index" "$TMP/fxnf/features/INDEX.md"
  check "next-feature too low" fx_finds fxnf 'next-feature F-001 is not above the highest number F-001'
  grep -v '^next-feature:' "$TMP/fxnf/features/INDEX.md" > "$TMP/fxnf.index"
  mv "$TMP/fxnf.index" "$TMP/fxnf/features/INDEX.md"
  check "next-feature missing" fx_finds fxnf 'no `next-feature: F-NNN` line'

  fx_base fxdone
  fx_feature fxdone 001 DONE 'Finished' 'done: 2026-10-02'
  fx_feature fxdone 002 IN-PROGRESS 'Running'
  fx_run fxdone write
  fx_order fxdone '1. F-002 → F-001 — running, then done.'
  check "done feature in the order" fx_finds fxdone 'names F-001, which is DONE — only open features'
  check "open feature in the order is fine" eval '! grep -qF "names F-002" "$TMP/fxdone.out"'

  fx_base fxgone
  fx_feature fxgone 001 BACKLOG 'Fine'
  fx_run fxgone write
  fx_order fxgone '1. F-007 — not there.'
  check "order names a missing feature" fx_finds fxgone 'names F-007, which has no feature file'

  # Entries and mentions (F-081): only the F-numbers at the start of an item must be open;
  # any other number of the order needs a file; sections after the order are not checked.
  fx_base fxe
  fx_feature fxe 001 BACKLOG 'One'
  fx_feature fxe 002 PLANNED 'Two'
  fx_feature fxe 003 DONE 'Three' 'done: 2026-10-02'
  fx_feature fxe 004 IN-PROGRESS 'Four'
  fx_order fxe '1. **F-001 → F-002** — first; a find from F-003, after F-003c.\n2. F-004, then F-003 once it is done.\n- _F-002_, F-001 / F-004 -> F-001 — a strand with comma, slash and arrow.\n3. First clean up: F-003.\n4. F-003a — a substep at the start is a mention.'
  check "entries and mentions: write succeeds" fx_run fxe write
  check "entries and mentions: done features in reasons pass" fx_ok fxe
  check "entries and mentions: linked and bold entries stay entries" \
    contains fxe/features/INDEX.md '1. **[F-001](F-001-demo-001.md) → [F-002](F-002-demo-002.md)**'
  awk '/^## All features$/ { print "## Notes"; print ""; print "Lessons from F-003 and F-099."; print "" } { print }' \
    "$TMP/fxe/features/INDEX.md" > "$TMP/fxe.index"
  mv "$TMP/fxe.index" "$TMP/fxe/features/INDEX.md"
  check "a section after the order: write succeeds" fx_run fxe write
  check "a section after the order is not checked" fx_ok fxe
  sed 's/^Lessons from \[F-003\]([^)]*)/Lessons from F-003/' "$TMP/fxe/features/INDEX.md" > "$TMP/fxe.index"
  mv "$TMP/fxe.index" "$TMP/fxe/features/INDEX.md"
  check "a missing link in a section after the order is named as such" \
    fx_finds fxe 'an F-number in a section after the recommended order has no link'
  grep -v -e '^## Notes$' -e '^## All features$' "$TMP/fxe/features/INDEX.md" > "$TMP/fxe.index"
  mv "$TMP/fxe.index" "$TMP/fxe/features/INDEX.md"
  check "without a next heading the order runs to the tables" \
    fx_finds fxe 'mentions F-099, which has no feature file'

  fx_base fxf
  fx_feature fxf 001 BACKLOG 'One'
  fx_feature fxf 003 DONE 'Three' 'done: 2026-10-02'
  fx_order fxf '1. F-001 → F-003 — the second one is done.\n2. F-001 — mentions F-009, which has no file.'
  fx_run fxf write
  check "a done feature in a strand is found" fx_finds fxf 'names F-003, which is DONE'
  check "a mention without a file is found" fx_finds fxf 'mentions F-009, which has no feature file'
  check "an entry is named, not mentioned" eval '! grep -qF "mentions F-003" "$TMP/fxf.out"'

  fx_base fxb
  fx_feature fxb 001 BACKLOG 'One'
  fx_feature fxb 003 DONE 'Three' 'done: 2026-10-02'
  fx_order fxb '1. **[F-003](old-name.md)** — bold, linked and done.\n- _F-001_ / F-003 — done after a slash.'
  fx_run fxb write
  check "bold, linked and slash-joined entries are checked" \
    eval '[ "$(grep -cF "names F-003, which is DONE" "$TMP/fxb.out")" = 2 ]'

  fx_base fxj
  fx_feature fxj 001 BACKLOG 'One'
  fx_feature fxj 003 DONE 'Three' 'done: 2026-10-02'
  fx_order fxj '1. F-003/F-001 — joined by a slash without blanks.\n2. F-003->F-001 — joined by an arrow without blanks.\n3. F-001-x — glued to a word, a mention.'
  fx_run fxj write
  check "entries joined without blanks are checked" \
    eval '[ "$(grep -cF "names F-003, which is DONE" "$TMP/fxj.out")" = 2 ]'

  fx_base fxmk
  grep -v '^<!-- /features-index -->$' "$TMP/fxmk/features/INDEX.md" > "$TMP/fxmk.index"
  mv "$TMP/fxmk.index" "$TMP/fxmk/features/INDEX.md"
  check "end marker missing" fx_finds fxmk 'needs one `<!-- features-index -->` line'

  # H1 (F-081): the first line after the header block that is not blank reads
  # `# <id> — <title>`; check reports one that differs or is missing, write aligns it and
  # touches nothing else.
  fx_base fxh
  fx_body fxh 001 'New title' '' '# F-001 — Old title' '' 'Text with # F-001 — Old title in it.'
  fx_body fxh 002 'No H1' '' '<!-- a note -->' '' '```sh' '# not an H1' '```' '' '## Intake'
  fx_body fxh 003 'Colon form' '' '# F-003: Colon form'
  fx_body fxh 004 'Trailing blank' '' '# F-004 — Trailing blank '
  fx_body fxh 005 'Heading first' '## Intake' 'Text'
  fx_body fxh 006 'Code below' '' '# F-006 — Code below' '' '```sh' '# not an H1' '```'
  fx_body fxh 007 'Pipe | in title' '' '# F-007 — Pipe | in title'
  printf -- '---\r\nid: F-008\r\ntitle: Carriage\r\ntype: feature\r\nstatus: BACKLOG\r\ncreated: 2026-10-01\r\n---\r\n\r\n# F-008 — Old\r\n\r\nBody\r\n' \
    > "$TMP/fxh/features/F-008-demo-008.md"
  fx_body fxh 009 'Empty after header'
  for fx_n in 006 007; do
    cp "$TMP/fxh/features/F-$fx_n-demo-$fx_n.md" "$TMP/fxh.$fx_n"
  done
  fx_run fxh check
  check "H1 differs from the title" \
    grep -qF 'F-001-demo-001.md: the H1 is not `# F-001 — New title`' "$TMP/fxh.out"
  check "H1 missing before a comment" \
    grep -qF 'F-002-demo-002.md: no H1 after the header block, `# F-002 — No H1`' "$TMP/fxh.out"
  check "H1 with a colon instead of the dash" grep -qF 'F-003-demo-003.md: the H1 is not' "$TMP/fxh.out"
  check "H1 with a trailing blank" grep -qF 'F-004-demo-004.md: the H1 is not' "$TMP/fxh.out"
  check "H1 missing before a heading" grep -qF 'F-005-demo-005.md: no H1 after the header block' "$TMP/fxh.out"
  check "H1 differs in a file with CR line endings" grep -qF 'F-008-demo-008.md: the H1 is not' "$TMP/fxh.out"
  check "H1 missing in a file that ends after its header block" \
    grep -qF 'F-009-demo-009.md: no H1 after the header block' "$TMP/fxh.out"
  check "right H1s pass, a # line in code too, a pipe in the title too" \
    eval '! grep -qE "F-00[67]-demo" "$TMP/fxh.out"'
  chmod 640 "$TMP/fxh/features/F-001-demo-001.md"
  fx_mode=$(ls -l "$TMP/fxh/features/F-001-demo-001.md" | cut -c1-10)
  check "H1: write succeeds" fx_run fxh write
  check "H1: write names the files it aligned" \
    eval '[ "$(grep -c "H1 aligned in" "$TMP/fxh.out")" = 7 ]'
  printf '%s\n' --- 'id: F-001' 'title: New title' 'type: feature' 'status: BACKLOG' \
    'created: 2026-10-01' --- '' '# F-001 — New title' '' 'Text with # F-001 — Old title in it.' \
    > "$TMP/fxh.001"
  check "H1: a differing H1 is replaced, the rest kept" \
    cmp -s "$TMP/fxh/features/F-001-demo-001.md" "$TMP/fxh.001"
  check "H1: the file keeps its mode" \
    eval '[ "$(ls -l "$TMP/fxh/features/F-001-demo-001.md" | cut -c1-10)" = "$fx_mode" ]'
  printf '%s\n' --- 'id: F-002' 'title: No H1' 'type: feature' 'status: BACKLOG' \
    'created: 2026-10-01' --- '' '# F-002 — No H1' '' '<!-- a note -->' '' '```sh' '# not an H1' \
    '```' '' '## Intake' > "$TMP/fxh.002"
  check "H1: a missing H1 goes right after the header block, a # line in code stays" \
    cmp -s "$TMP/fxh/features/F-002-demo-002.md" "$TMP/fxh.002"
  printf '%s\n' --- 'id: F-005' 'title: Heading first' 'type: feature' 'status: BACKLOG' \
    'created: 2026-10-01' --- '' '# F-005 — Heading first' '' '## Intake' 'Text' > "$TMP/fxh.005"
  check "H1: a blank line separates it from text that follows at once" \
    cmp -s "$TMP/fxh/features/F-005-demo-005.md" "$TMP/fxh.005"
  printf -- '---\r\nid: F-008\r\ntitle: Carriage\r\ntype: feature\r\nstatus: BACKLOG\r\ncreated: 2026-10-01\r\n---\r\n\r\n# F-008 — Carriage\r\n\r\nBody\r\n' \
    > "$TMP/fxh.008"
  check "H1: CR line endings stay CR line endings" \
    cmp -s "$TMP/fxh/features/F-008-demo-008.md" "$TMP/fxh.008"
  printf '%s\n' --- 'id: F-009' 'title: Empty after header' 'type: feature' 'status: BACKLOG' \
    'created: 2026-10-01' --- '' '# F-009 — Empty after header' > "$TMP/fxh.009"
  check "H1: a file that ends after its header block gets one" \
    cmp -s "$TMP/fxh/features/F-009-demo-009.md" "$TMP/fxh.009"
  check "H1: right files stay as they were" \
    eval 'cmp -s "$TMP/fxh/features/F-006-demo-006.md" "$TMP/fxh.006" && cmp -s "$TMP/fxh/features/F-007-demo-007.md" "$TMP/fxh.007"'
  check "H1: no side file is left" eval '[ -z "$(ls -A "$TMP/fxh/features" | grep features-index)" ]'
  check "H1: the check passes after write" fx_ok fxh
  cp -R "$TMP/fxh/features" "$TMP/fxh.written"
  check "H1: write again" fx_run fxh write
  check "H1: write again aligns nothing" eval '! grep -q "H1 aligned" "$TMP/fxh.out"'
  check "H1: write again reports up to date" grep -q 'is up to date' "$TMP/fxh.out"
  check "H1: write again changes no file" diff -r "$TMP/fxh/features" "$TMP/fxh.written"

  # write with a broken header block leaves the H1 of the other files alone, too
  fx_base fxhb
  fx_body fxhb 001 'Fine' '' '# F-001 — Old'
  fx_feature fxhb 002 OPEN 'Broken'
  cp "$TMP/fxhb/features/F-001-demo-001.md" "$TMP/fxhb.001"
  cp "$TMP/fxhb/features/INDEX.md" "$TMP/fxhb.index"
  refute "broken header block: write fails" fx_run fxhb write
  check "broken header block: no H1 written" cmp -s "$TMP/fxhb/features/F-001-demo-001.md" "$TMP/fxhb.001"
  check "broken header block: INDEX.md unchanged too" cmp -s "$TMP/fxhb/features/INDEX.md" "$TMP/fxhb.index"

  # write refuses while a header block is broken, and leaves INDEX.md alone
  fx_base fxwr
  fx_feature fxwr 001 OPEN 'Fine'
  cp "$TMP/fxwr/features/INDEX.md" "$TMP/fxwr.before"
  refute "write with a broken header block fails" fx_run fxwr write
  check "write with a broken header block: INDEX.md unchanged" \
    cmp -s "$TMP/fxwr/features/INDEX.md" "$TMP/fxwr.before"

  # No INDEX.md at all
  rm -rf "${TMP:?}/fxnone"
  mkdir -p "$TMP/fxnone/features"
  refute "missing INDEX.md fails" fx_run fxnone check
  check "missing INDEX.md: names the migration" grep -qF 'migrates with /update-conventions' "$TMP/fxnone.out"
}
