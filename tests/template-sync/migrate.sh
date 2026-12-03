# migrate cases for tests/template-sync/run.sh — sourced, uses its helpers. A small old
# project (PROGRESS.md, PROGRESS-ARCHIVE.md) covers every rule of the command once; a
# word check compares the old text with the feature files independently of the script.

# mg_fixture DIR [yaml] — the old project in DIR; with yaml the FEATURE-INDEX uses the
# "features:" list form.
mg_fixture() {
  rm -rf "${1:?}"
  mkdir -p "$1"
  cat > "$1/PROGRESS.md" << 'EOF'
# demo — Progress

<!-- section:progress-head -->
Living task list.
<!-- /section:progress-head -->

---

## Done

| Step | Description | Completed |
|------|-------------|-----------|
| F-001 | Foundation laid without an archive entry | 2026-01-10 |
| F-002a | First part | 2026-02-01 |

---

## Open tasks — work top to bottom

### F-002 — Planned feature with substeps

**Status:** PLANNED

**Problem:** Something is missing.

#### Notes

A note under the intake.

#### F-002b — Second part

**What:** the rest.

```sh
# a comment, not a heading
```

---

## Feature ideas (backlog)

### F-003 — Idea in the backlog

**Problem:** later.

## Schritt 1.2 — old format entry

Text of an old step.

---

EOF
  if [ "${2:-}" = yaml ]; then
    printf '%s\n' '<!-- FEATURE-INDEX' 'next-feature: F-006' 'features:' \
      '  F-001: Foundation (DONE)' '  F-002: Planned feature with substeps (PLANNED)' \
      '  F-003: Idea in the backlog' '  F-004: Merged idea (→ aufgegangen in F-002/F-003)' \
      '  F-005: Number without content' '-->' >> "$1/PROGRESS.md"
  else
    printf '%s\n' '<!-- FEATURE-INDEX' 'next-feature: F-006' 'F-001 Foundation (DONE)' \
      'F-002 Planned feature with substeps (PLANNED)' 'F-003 Idea in the backlog' \
      'F-004 Merged idea (→ aufgegangen in F-002/F-003)' 'F-005 Number without content' \
      '-->' >> "$1/PROGRESS.md"
  fi
  cat > "$1/PROGRESS-ARCHIVE.md" << 'EOF'
# demo — Progress Archive

Finished tasks, newest first.

---

## F-002a — First part (2026-02-01)

Part of F-002.

### Details

Detail text.

---

## F-007b — Second step of an old feature (2026-01-06)

Second step text.

## F-007a — First step of an old feature (2026-01-05)

First step text.
EOF
}

mg_run() {  # NAME [OPTION…] — migrate $TMP/NAME.p into $TMP/NAME.out, listing in NAME.tsv
  mr_name=$1
  shift
  rm -rf "${TMP:?}/$mr_name.out"
  $SH "$SCRIPT" migrate "$@" "$TMP/$mr_name.p" "$TMP/$mr_name.out" > "$TMP/$mr_name.tsv" 2> "$TMP/$mr_name.err"
}

mg_line() {  # NAME LINE — the listing has exactly this tab-separated line
  grep -qxF -- "$2" "$TMP/$1.tsv"
}

mg_file() {  # NAME ID — path of the feature file for ID
  ls "$TMP/$1.out/features/$2"-*.md 2> /dev/null | sed -n 1p
}

mg_has() {  # NAME ID TEXT — the feature file contains the line TEXT
  mh_f=$(mg_file "$1" "$2") && [ -n "$mh_f" ] && grep -qxF -- "$3" "$mh_f"
}

lost_within() {  # NAME FILE FROM TO — a lost line of the listing overlaps these lines
  awk -F '\t' -v f="$2" -v a="$3" -v b="$4" '
    $1 == "lost" && $2 == f { split($3, r, "-"); if (r[1] + 0 <= b + 0 && r[2] + 0 >= a + 0) x = 1 }
    END { exit !x }' "$TMP/$1.tsv"
}

mg_before() {  # NAME ID FIRST SECOND — both lines in the file, FIRST above SECOND
  mb_f=$(mg_file "$1" "$2") && [ -n "$mb_f" ] || return 1
  awk -v a="$3" -v b="$4" '$0 == a && !x { x = NR } $0 == b && !y { y = NR } END { exit !(x && y && x < y) }' "$mb_f"
}

# Every content line of the old files stands in the feature files as often as there, and
# nothing else does — checked independently of migrate and migrate-check. Blocks the
# listing calls unassigned and the head before the first level-2 heading stay out; the
# FEATURE-INDEX lines, the Done rows and the status lines stand in the quote blocks; the
# main heading of an open entry gives way to the title line, and a Done row of a number
# without an archive section also becomes the history heading "<id> — <description>
# (<date>)". Headings count without their #, quoted lines without their >.
words_kept() {  # NAME
  awk -F '\t' -v tsv="$TMP/$1.tsv" '
    function norm(l) { sub(/\r$/, "", l); sub(/^>[ \t]?/, "", l); sub(/^#+[ \t]+/, "", l); gsub(/^[ \t]+|[ \t]+$/, "", l); return l }
    BEGIN {
      while ((getline l < tsv) > 0) {
        split(l, f, "\t")
        if (f[1] == "unassigned") { split(f[3], r, "-"); nu++; u_file[nu] = f[2]; u_from[nu] = r[1]; u_to[nu] = r[2] }
      }
    }
    FNR == 1 { file = FILENAME; sub(/.*\//, "", file); fence = 0; head = 1; inidx = 0; entry = 0 }
    function unassigned(    i) {
      for (i = 1; i <= nu; i++) if (u_file[i] == file && FNR >= u_from[i] && FNR <= u_to[i]) return 1
      return 0
    }
    file ~ /^PROGRESS/ {
      line = $0
      if (line ~ /^[ \t]*(```|~~~)/) fence = !fence
      if (!fence && line ~ /^## /) head = 0
      if (line ~ /^<!-- FEATURE-INDEX/) { inidx = 1; next }
      if (inidx) {
        if (line ~ /-->/) inidx = 0
        else if (line !~ /^[ \t]*(next-feature|features):/ && norm(line) != "") src[norm(line)]++
        next
      }
      if (head || unassigned()) next
      if (!fence && match(line, /^#+ /)) {
        lvl = RLENGTH - 1
        if (line ~ /^#+ F-[0-9][0-9][0-9]/) {
          if (!entry || lvl <= elvl) { entry = 1; elvl = lvl; if (file == "PROGRESS-ARCHIVE.md") arch[substr(line, lvl + 2, index(substr(line, lvl + 2), " ") - 1)] = 1
            if (file == "PROGRESS.md" && line !~ /^#+ F-[0-9]+[a-z][ :]/) next }
        } else if (lvl <= elvl) entry = 0
      }
      if (file == "PROGRESS.md" && line ~ /^\|[ \t]*F-[0-9]/) {
        n = split(line, c, "|"); row[c[2]] = c[3]; rdate[c[2]] = c[n - 1]; src[norm(line)]++
        next
      }
      if (file == "PROGRESS.md" && !entry) next
      l = norm(line)
      if (l == "" || l == "---") next
      src[l]++
      next
    }
    {
      if (FNR == 1) { fm = 0 }
      if ($0 == "---" && fm < 2) { fm++; next }
      if (fm < 2) next
      if ($0 ~ /^# F-/ || $0 ~ /^## / || $0 ~ /^<!-- migrated:/) next
      l = norm($0)
      if (l == "" || l == "---") next
      got[l]++
    }
    END {
      for (id in row) {
        k = id; gsub(/[ \t]/, "", k)
        d = rdate[id]; gsub(/^[ \t]+|[ \t]+$/, "", d)
        if (!(k in arch)) src[k " — " norm(row[id]) (d != "" ? " (" d ")" : "")]++
      }
      bad = 0
      for (l in src) if (got[l] != src[l]) { print "lost or doubled: " l; bad = 1 }
      for (l in got) if (!(l in src)) { print "invented: " l; bad = 1 }
      exit bad
    }' "$TMP/$1.p/PROGRESS.md" $(ls "$TMP/$1.p/PROGRESS-ARCHIVE.md" 2> /dev/null) \
    "$TMP/$1.out"/features/F-*.md
}

run_migrate_cases() {
  mg_fixture "$TMP/mg.p"
  check "migrate runs" mg_run mg
  check "migrate: open entry with history is IN-PROGRESS" mg_line mg "$(printf 'feature\tF-002\tIN-PROGRESS\tfeatures/F-002-planned-feature-with-substeps.md\tindex,open,archive:1\thistory')"
  check "migrate: done row without archive section is DONE" mg_line mg "$(printf 'feature\tF-001\tDONE\tfeatures/F-001-foundation.md\tindex,done-row:1\tindex:DONE')"
  check "migrate: backlog entry without status line" mg_line mg "$(printf 'feature\tF-003\tBACKLOG\tfeatures/F-003-idea-in-the-backlog.md\tindex,open\tdefault')"
  check "migrate: aufgegangen in is SUPERSEDED" mg_line mg "$(printf 'feature\tF-004\tSUPERSEDED\tfeatures/F-004-merged-idea.md\tindex\tindex:aufgegangen')"
  check "migrate: number without content is listed" mg_line mg "$(printf 'empty\tF-005')"
  check "migrate: archive-only number is DONE" mg_line mg "$(printf 'feature\tF-007\tDONE\tfeatures/F-007-first-step-of-an-old-feature.md\tarchive:2\thistory')"
  check "migrate: old format is listed, not guessed" mg_line mg "$(printf 'unassigned\tPROGRESS.md\t46-51\tSchritt 1.2 — old format entry\tfollows F-003')"
  check "migrate: text before the first heading is the preamble" mg_line mg "$(printf 'unassigned\tPROGRESS-ARCHIVE.md\t1-6\t(preamble)\tfollows -')"
  check "migrate: a closed zone is left out of the check" mg_line mg "$(printf 'zone\tPROGRESS.md\tprogress-head\t3-5')"
  check "migrate: nothing lost but the unassigned blocks" mg_line mg "$(printf 'lost-lines\t0')"
  refute "migrate: lines of unassigned blocks are not lost twice" \
    eval 'lost_within mg PROGRESS.md 46 51 || lost_within mg PROGRESS-ARCHIVE.md 1 6'
  check "migrate: next-feature above the highest number" mg_line mg "$(printf 'next-feature\tF-008')"
  check "migrate: dates unknown without git are listed" mg_line mg "$(printf 'missing\tF-003\tcreated')"
  check "migrate: type defaulted for every file" mg_line mg "$(printf 'type\tfeature\t6')"
  refute "migrate: no REQUIREMENTS.md, no requirements line" grep -q '^requirements' "$TMP/mg.tsv"
  check "migrate: superseded-by from the index" mg_has mg F-004 'superseded-by: F-002, F-003'
  check "migrate: status line moves to the quote block" mg_before mg F-002 '> **Status:** PLANNED' '## Intake'
  check "migrate: and leaves the intake" eval '[ "$(grep -c "Status:" "$(mg_file mg F-002)")" -eq 1 ]'
  check "migrate: intake text word for word" mg_has mg F-002 '**Problem:** Something is missing.'
  check "migrate: heading under the intake one level up" mg_has mg F-002 '### Notes'
  check "migrate: open substep in the plan" mg_before mg F-002 '## Plan' '### F-002b — Second part'
  check "migrate: code fence line untouched" mg_has mg F-002 '# a comment, not a heading'
  check "migrate: archive section in the history" mg_before mg F-002 '## History' '### F-002a — First part (2026-02-01)'
  check "migrate: heading inside an archive section keeps its distance" mg_has mg F-002 '#### Details'
  check "migrate: history oldest first" mg_before mg F-007 '### F-007a — First step of an old feature (2026-01-05)' '### F-007b — Second step of an old feature (2026-01-06)'
  check "migrate: created and done from the history" eval 'mg_has mg F-007 "created: 2026-01-05" && mg_has mg F-007 "done: 2026-01-06"'
  check "migrate: done row becomes a history entry" mg_has mg F-001 '### F-001 — Foundation laid without an archive entry (2026-01-10)'
  check "migrate: and stands in the quote block" mg_has mg F-001 '> | F-001 | Foundation laid without an archive entry | 2026-01-10 |'
  check "migrate: done row with archive section is not doubled" \
    eval '[ "$(grep -c "^### F-002a — First part (2026-02-01)$" "$(mg_file mg F-002)")" -eq 1 ]'
  check "migrate: empty number gets a note" mg_has mg F-005 '<!-- migrated: the old FEATURE-INDEX had only index lines for the number -->'
  check "migrate: every word kept, nothing invented" words_kept mg

  # Without the archive the Done row of a substep is the history of its feature.
  mg_fixture "$TMP/mgn.p"
  rm "$TMP/mgn.p/PROGRESS-ARCHIVE.md"
  check "migrate without archive runs" mg_run mgn
  check "migrate without archive: done row of a substep is history" mg_line mgn "$(printf 'feature\tF-002\tIN-PROGRESS\tfeatures/F-002-planned-feature-with-substeps.md\tindex,open,done-row:1\thistory')"
  check "migrate without archive: done row in the history" mg_has mgn F-002 '### F-002a — First part (2026-02-01)'
  refute "migrate without archive: no archive-only number" eval 'grep -q "F-007" "$TMP/mgn.tsv"'
  check "migrate without archive: every word kept" words_kept mgn

  # The list form of the index, a REQUIREMENTS.md and translated section names.
  mg_fixture "$TMP/mgy.p" yaml
  printf '# Requirements\n' > "$TMP/mgy.p/REQUIREMENTS.md"
  check "migrate with list index and requirements runs" mg_run mgy --sections Erfassung,Plan,Verlauf
  check "migrate: list index gives the same status" mg_line mgy "$(printf 'feature\tF-001\tDONE\tfeatures/F-001-foundation.md\tindex,done-row:1\tindex:DONE')"
  check "migrate: REQUIREMENTS.md is left to the skill" mg_line mgy "$(printf 'requirements\tREQUIREMENTS.md')"
  check "migrate: section names as given" eval 'mg_has mgy F-002 "## Erfassung" && mg_has mgy F-002 "## Verlauf"'
  check "migrate: a line of the list index stands trimmed in the quote block" mg_has mgy F-001 '> F-001: Foundation (DONE)'
  check "migrate: the list index loses nothing" mg_line mgy "$(printf 'lost-lines\t0')"

  # In git: dates from the history, then a valid index.
  mg_fixture "$TMP/mgg.p"
  git -C "$TMP/mgg.p" init -q
  git -C "$TMP/mgg.p" add -A
  GIT_AUTHOR_DATE=2026-03-03T12:00:00 GIT_COMMITTER_DATE=2026-03-03T12:00:00 \
    git -C "$TMP/mgg.p" -c user.name=test -c user.email=test@example.com commit -q -m old
  render mgg-seeds docs-only private --seeds
  check "migrate in git with index runs" mg_run mgg --index "$TMP/mgg-seeds/features/INDEX.md"
  check "migrate: created from git when no date is written" mg_line mgg "$(printf 'date\tF-003\tcreated\tgit')"
  check "migrate: created from git in the file" mg_has mgg F-003 'created: 2026-03-03'
  check "migrate: written date wins over a later git date" mg_has mgg F-002 'created: 2026-02-01'
  check "migrate: index copied with next-feature" contains mgg.out/features/INDEX.md 'next-feature: F-008'
  check "migrate: index listed" mg_line mgg "$(printf 'index\tfeatures/INDEX.md')"
  check "migrate: the features index accepts the result" \
    eval '$SH "$TEMPLATE/core/scripts/features-index.sh" write "$TMP/mgg.out/features" > /dev/null'

  # Refusals
  mkdir -p "$TMP/mgx.out"
  : > "$TMP/mgx.out/keep"
  mg_fixture "$TMP/mgx.p"
  refute "migrate refuses a non-empty OUT" eval '$SH "$SCRIPT" migrate "$TMP/mgx.p" "$TMP/mgx.out" > /dev/null 2>&1'
  refute "migrate refuses a project without PROGRESS.md" eval '$SH "$SCRIPT" migrate "$TMP/mgg-seeds" "$TMP/mgx2.out" > /dev/null 2>&1'

  run_done_table_cases
  run_heading_status_cases
  run_lossless_cases
  run_migrate_check_cases
}

# Done tables: only a table under a heading that names finished work, or whose first row
# with an F-number ends in a date; a row without an F-number is listed, never dropped.
run_done_table_cases() {
  rm -rf "${TMP:?}/mgd.p"
  mkdir -p "$TMP/mgd.p"
  cat > "$TMP/mgd.p/PROGRESS.md" << 'EOF'
# demo — Progress

## Erledigte Schritte

| Schritt | Beschreibung | Datum |
|---|---|---|
| F-001 | Grundlage | 2026-01-10 |
| Hotfix | Ohne Nummer | 2026-01-12 |

## Abhängigkeiten

| Nummer | Grund |
|---|---|
| F-013 | blockiert durch F-012 |

## Historie

| F-020 | Alter Schritt | 2026-02-02 |

<!-- FEATURE-INDEX
next-feature: F-021
F-001 Grundlage (DONE)
-->
EOF
  check "migrate with done tables runs" mg_run mgd
  check "migrate: a done row without a number is listed" mg_line mgd "$(printf 'unassigned\tPROGRESS.md\t8-8\t(done row)\tfollows -')"
  check "migrate: a done row under a heading with a done word" mg_line mgd "$(printf 'feature\tF-001\tDONE\tfeatures/F-001-grundlage.md\tindex,done-row:1\tindex:DONE')"
  check "migrate: a table ending in a date is a done table" mg_line mgd "$(printf 'feature\tF-020\tDONE\tfeatures/F-020-alter-schritt.md\tdone-row:1\thistory')"
  check "migrate: another table with F-numbers stays content" mg_line mgd "$(printf 'unassigned\tPROGRESS.md\t10-15\tAbhängigkeiten\tfollows -')"
  refute "migrate: another table makes no feature" grep -q 'F-013' "$TMP/mgd.tsv"

  # A deeper heading stays in its entry, with another number too; so does a table below
  # it, which is then no done table. The check follows migrate there: nothing is lost.
  rm -rf "${TMP:?}/mge.p"
  mkdir -p "$TMP/mge.p"
  printf '%s\n' '# demo' '' '## Offen' '' '### F-012 — Export' '' 'Text.' '' '#### F-020 — Fremd' '' \
    'Mehr.' '' '#### Erledigt' '' '| F-021 | Teil | 2026-03-01 |' '' '#### Umbau F-024 Login' '' \
    '#### Notizen zu F-012' > "$TMP/mge.p/PROGRESS.md"
  check "migrate with a deeper heading of another number runs" mg_run mge
  check "migrate: the number of another entry is listed as nested" mg_line mge "$(printf 'nested\tPROGRESS.md\t9\tF-020\tF-020 — Fremd')"
  check "migrate: so is the only number inside a deeper heading" mg_line mge "$(printf 'nested\tPROGRESS.md\t17\tF-024\tUmbau F-024 Login')"
  refute "migrate: a deeper heading naming its own number is not" grep -q 'Notizen zu F-012' "$TMP/mge.tsv"
  refute "migrate: a table inside an entry is no done table" grep -q 'F-021' "$TMP/mge.tsv"
  check "migrate: the table stays in the entry" mg_has mge F-012 '| F-021 | Teil | 2026-03-01 |'
  check "migrate: and the check follows" mg_line mge "$(printf 'lost-lines\t0')"

  # A status line in a code block of the intake is text, not the status; a code block
  # right after a status line ends its paragraph.
  rm -rf "${TMP:?}/mgf.p"
  mkdir -p "$TMP/mgf.p"
  printf '%s\n' '# demo' '' '## Offen' '' '### F-001 — Doku' '' 'Beispiel:' '' '```md' '**Status:** DONE' \
    '```' '' '### F-002 — Beispiel' '' '**Status:** PLANNED' '```sh' 'echo hi' '```' > "$TMP/mgf.p/PROGRESS.md"
  check "migrate with a status line in a code block runs" mg_run mgf
  check "migrate: it sets no status" mg_line mgf "$(printf 'feature\tF-001\tBACKLOG\tfeatures/F-001-doku.md\topen\tdefault')"
  check "migrate: and stays in the text" mg_has mgf F-001 '**Status:** DONE'
  check "migrate: a code block after a status line stays in the intake" \
    eval '[ "$(quote_of mgf F-002)" = "> **Status:** PLANNED" ] && mg_before mgf F-002 "## Intake" "\`\`\`sh"'
  check "migrate: nothing of it lost" mg_line mgf "$(printf 'lost-lines\t0')"
}

# Numbers in headings and status words: a fixture with every example of the rules.
run_heading_status_cases() {
  rm -rf "${TMP:?}/mgs.p"
  mkdir -p "$TMP/mgs.p"
  cat > "$TMP/mgs.p/PROGRESS.md" << 'EOF'
# demo — Progress

## Offen

### F-012 — Export

**Status:** IN-PROGRESS — wartet auf Freigabe

Text zu F-012.

#### F-012b1 — Teil b1

Text b1.

#### F-020 — Notiz

Notiz zu F-020.

### F-012c1 + F-012c2 — Teile c

Text c.

### Umbau F-013 Login

Text zu F-013.

### F-014 — Alte Idee (ersetzt durch F-020)

**Status:** Verworfen.

### Vergleich F-030 und F-031

Text zum Vergleich.

### F-017 — Export (v2)

**Status:** GESCHLOSSEN

### [ERLEDIGT] F-018 — Suche

Text zu F-018.

### Umbau F-022 Suche (ERLEDIGT)

Text zu F-022.

### [WIP] F-027 — Liste

Text zu F-027.

<!-- FEATURE-INDEX
next-feature: F-040
F-012 Export (IN-PROGRESS)
F-012a Export Teil a (DONE)
F-014 Alte Idee
F-015 [ERLEDIGT] Export alt
F-016 Suche (Gestrichen)
F-017 Export (v2) (PLANNED)
F-019 Aufräumen (WIP)
F-021 Alter Weg (Aufgegangen)
F-025 Export alt (Geschlossen)
F-026a Teil a (DONE)
-->
EOF
  printf '%s\n' '# demo — Progress Archive' '' '## F-016 — Suche (2026-01-05)' '' 'Suche fertig.' \
    > "$TMP/mgs.p/PROGRESS-ARCHIVE.md"
  check "migrate with numbers and status words runs" mg_run mgs

  # Numbers in headings
  check "migrate: substep suffixes with digits are substeps" mg_before mgs F-012 '## Plan' '### F-012b1 — Teil b1'
  check "migrate: a heading of two substeps is a substep" mg_before mgs F-012 '## Plan' '### F-012c1 + F-012c2 — Teile c'
  check "migrate: a deeper heading of another number stays" mg_has mgs F-012 '### F-020 — Notiz'
  check "migrate: and is listed as nested" mg_line mgs "$(printf 'nested\tPROGRESS.md\t15\tF-020\tF-020 — Notiz')"
  refute "migrate: a nested number gets no file" eval 'grep -q "^feature	F-020" "$TMP/mgs.tsv"'
  check "migrate: the only number inside a heading assigns it" mg_line mgs "$(printf 'assigned\tPROGRESS.md\t23\tF-013\tUmbau F-013 Login')"
  check "migrate: and makes the entry" grep -q '^feature	F-013	' "$TMP/mgs.tsv"
  check "migrate: two numbers are candidates, not guessed" mg_line mgs "$(printf 'unassigned\tPROGRESS.md\t31-34\tVergleich F-030 und F-031\tfollows F-014\tcandidates F-030,F-031')"
  refute "migrate: a number at the start wins over a mention" grep -q 'candidates.*F-020' "$TMP/mgs.tsv"
  refute "migrate: the index line of a substep makes no file" eval 'grep -q "^feature	F-012a" "$TMP/mgs.tsv"'

  # Status words
  check "migrate: a status word in another language" mg_line mgs "$(printf 'feature\tF-014\tDROPPED\tfeatures/F-014-alte-idee.md\tindex,open\tentry:Verworfen')"
  check "migrate: a status bracket in front of the index title" mg_line mgs "$(printf 'feature\tF-015\tDONE\tfeatures/F-015-export-alt.md\tindex\tindex:ERLEDIGT')"
  check "migrate: a closing status stays with history" mg_line mgs "$(printf 'feature\tF-016\tDROPPED\tfeatures/F-016-suche.md\tindex,archive:1\tindex:Gestrichen')"
  check "migrate: a status bracket in front of the number" mg_line mgs "$(printf 'feature\tF-018\tDONE\tfeatures/F-018-suche.md\topen\tentry:ERLEDIGT')"
  check "migrate: the status line wins and matches the index" mg_line mgs "$(printf 'feature\tF-012\tIN-PROGRESS\tfeatures/F-012-export.md\tindex,index-substeps:1,open\tentry:IN-PROGRESS')"
  check "migrate: a status bracket in an assigned heading" mg_line mgs "$(printf 'feature\tF-022\tDONE\tfeatures/F-022-umbau-f-022-suche.md\topen\tentry:ERLEDIGT')"
  check "migrate: an unknown bracket in front of the number" mg_line mgs "$(printf 'status\tF-027\tunknown\tWIP')"
  check "migrate: stays in the title" mg_has mgs F-027 'title: [WIP] Liste'
  check "migrate: an ambiguous word in a bracket, in any case" mg_line mgs "$(printf 'status\tF-025\tunknown\tGeschlossen')"
  check "migrate: only substep lines in the index" mg_line mgs "$(printf 'feature\tF-026\tBACKLOG\tfeatures/F-026-f-026.md\tindex-substeps:1\tdefault')"
  check "migrate: are listed as empty" mg_line mgs "$(printf 'empty\tF-026')"
  check "migrate: an ambiguous word is listed" mg_line mgs "$(printf 'status\tF-017\tunknown\tGESCHLOSSEN')"
  check "migrate: the index status applies then" mg_line mgs "$(printf 'feature\tF-017\tPLANNED\tfeatures/F-017-export-v2.md\tindex,open\tindex:PLANNED')"
  check "migrate: an unknown word in capitals is listed" mg_line mgs "$(printf 'status\tF-019\tunknown\tWIP')"
  check "migrate: and the status is derived" mg_line mgs "$(printf 'feature\tF-019\tBACKLOG\tfeatures/F-019-aufraeumen-wip.md\tindex\tdefault')"
  check "migrate: a bracket that is no status stays in the title" mg_has mgs F-017 'title: Export (v2)'
  refute "migrate: and is not listed" grep -q 'unknown	v2' "$TMP/mgs.tsv"
  refute "migrate: no conflict when line and index agree" grep -q '^conflict' "$TMP/mgs.tsv"
  check "migrate: superseded without a target" mg_line mgs "$(printf 'feature\tF-021\tSUPERSEDED\tfeatures/F-021-alter-weg.md\tindex\tindex:Aufgegangen')"
  check "migrate: lists the missing target" mg_line mgs "$(printf 'missing\tF-021\tsuperseded-by')"
  check "migrate: a number without any title is listed" mg_line mgs "$(printf 'title\tF-026\tnone')"
  check "migrate: every line of numbers and status words kept" mg_line mgs "$(printf 'lost-lines\t0')"
}

# quote_of NAME ID — the quote block of the feature file of ID, one line per line
quote_of() {
  grep '^>' "$(mg_file "$1" "$2")"
}

# Nothing lost: the quote block, titles, dates and the order of the history.
run_lossless_cases() {
  rm -rf "${TMP:?}/mgq.p"
  mkdir -p "$TMP/mgq.p"
  cat > "$TMP/mgq.p/PROGRESS.md" << 'EOF'
# demo — Progress

## Erledigt

| Schritt | Beschreibung | Datum |
|---|---|---|
| F-040a | Teil a fertig | 2026-04-02 |
| F-041 | Kleiner Schritt | 2026-04-06 |
| F-044 | Neue Liste | 2026-04-07

## Offen

### F-040 — CSV-Export

**Status:** IN-PROGRESS — wartet auf Freigabe,
zweite Zeile des Status-Absatzes.

Text zu F-040.

**Abgeschlossen:** 2026-03-01

**Fertig bis:** 2026-01-02

**Done-Tabelle:** bereinigt 2026-01-01

### F-042 — Bereich: Thema mit Doppelpunkt

Text zu F-042.

### F-043 — Suche [ERLEDIGT]

Text zu F-043.

<!-- FEATURE-INDEX
next-feature: F-050
F-040 Export der Rechnungen als CSV mit Filter, Vorschau, Spaltenwahl und Versand an alle Kunden (IN-PROGRESS)
F-040a Teil a (DONE)
F-040b Teil b
F-041 Kleiner Schritt (DONE)
F-042 Bereich: Thema mit Doppelpunkt
-->
EOF
  cat > "$TMP/mgq.p/PROGRESS-ARCHIVE.md" << 'EOF'
# demo — Progress Archive

## F-040 — Zwischenstand (2026-04-02)

Zwischenstand erreicht.

## F-040a — Teil a (2026-04-02)

Text a.

## F-040b — Teil b (2026-04-02)

Text b.

## F-041 — Kleiner Schritt (2026-04-05)

Kleiner Text.

## F-045 — Alt (2026-01-01)

Alter Text.
EOF
  check "migrate without a loss runs" mg_run mgq
  check "migrate: nothing lost" mg_line mgq "$(printf 'lost-lines\t0')"

  # Quote block
  check "migrate: index lines, done rows and the status paragraph in the quote block" \
    eval '[ "$(quote_of mgq F-040)" = "$(printf "%s\n" \
      "> F-040 Export der Rechnungen als CSV mit Filter, Vorschau, Spaltenwahl und Versand an alle Kunden (IN-PROGRESS)" \
      "> F-040a Teil a (DONE)" "> F-040b Teil b" ">" "> | F-040a | Teil a fertig | 2026-04-02 |" ">" \
      "> **Status:** IN-PROGRESS — wartet auf Freigabe," "> zweite Zeile des Status-Absatzes.")" ]'
  check "migrate: the status paragraph leaves the intake" \
    eval '! grep -q "^zweite Zeile des Status-Absatzes.$" "$(mg_file mgq F-040)"'
  check "migrate: the quote block stands before the intake" mg_before mgq F-040 '> F-040b Teil b' '## Intake'
  check "migrate: a heading that differs from the title is quoted" mg_has mgq F-043 '> F-043 — Suche [ERLEDIGT]'
  check "migrate: a done row of a number without an entry is quoted" mg_has mgq F-044 '> | F-044 | Neue Liste | 2026-04-07'
  refute "migrate: a number with only an archive section has no quote block" eval 'quote_of mgq F-045'

  # Titles
  check "migrate: the shortest title that keeps the rule" mg_line mgq "$(printf 'feature\tF-040\tIN-PROGRESS\tfeatures/F-040-csv-export.md\tindex,index-substeps:2,open,archive:3\tentry:IN-PROGRESS')"
  refute "migrate: a title that keeps the rule is not listed" grep -q '^title	F-040' "$TMP/mgq.tsv"
  check "migrate: without a title that keeps the rule, the fault is listed" mg_line mgq "$(printf 'title\tF-042\tcolon')"
  check "migrate: the heading of a listed title is quoted" mg_has mgq F-042 '> F-042 — Bereich: Thema mit Doppelpunkt'
  check "migrate: a done row is the title of last resort" mg_has mgq F-044 'title: Neue Liste'

  # Dates — a deadline or another label is no done date.
  check "migrate: a done date line is a written date" mg_has mgq F-040 'created: 2026-03-01'
  check "migrate: the done row of an archived number gives its date" \
    eval 'mg_has mgq F-041 "created: 2026-04-05" && mg_has mgq F-041 "done: 2026-04-06"'

  # History
  check "migrate: on the same date substeps by letter" mg_before mgq F-040 '### F-040a — Teil a (2026-04-02)' '### F-040b — Teil b (2026-04-02)'
  check "migrate: and the number itself last" mg_before mgq F-040 '### F-040b — Teil b (2026-04-02)' '### F-040 — Zwischenstand (2026-04-02)'
  check "migrate: a done row without a closing bar keeps its date" mg_has mgq F-044 '### F-044 — Neue Liste (2026-04-07)'

  # Forms found in real old files: numbers in bold and with hyphen suffixes, and archive
  # sections that change their level.
  rm -rf "${TMP:?}/mgv.p"
  mkdir -p "$TMP/mgv.p"
  printf '%s\n' '# demo' '' '## Erledigt' '' '| Schritt | Beschreibung | Datum |' '|---|---|---|' \
    '| **F-060** | **Fett gesetzt** | 2026-05-01 |' '| F-061c-1 | Teil c1 | 2026-05-02 |' '' \
    '<!-- FEATURE-INDEX' 'next-feature: F-070' 'F-061 Liste' '-->' > "$TMP/mgv.p/PROGRESS.md"
  printf '%s\n' '# demo — Progress Archive' '' '## F-061 — Liste (2026-05-03)' '' 'Text zu F-061.' '' \
    '### F-062 — Neu auf Ebene drei (2026-05-04)' '' 'Text zu F-062.' '' '#### Folge für F-063' '' \
    'Notiz.' '' '## F-061b-2 — Teil b2 (2026-05-02)' '' 'Text b2.' > "$TMP/mgv.p/PROGRESS-ARCHIVE.md"
  check "migrate with real-world forms runs" mg_run mgv
  check "migrate: a number in bold is a done row" mg_line mgv "$(printf 'feature\tF-060\tDONE\tfeatures/F-060-fett-gesetzt.md\tdone-row:1\thistory')"
  check "migrate: a hyphen suffix is a substep" mg_line mgv "$(printf 'feature\tF-061\tDONE\tfeatures/F-061-liste.md\tindex,archive:2,done-row:1\thistory')"
  check "migrate: substeps with hyphen suffixes in order" \
    eval 'mg_before mgv F-061 "### F-061b-2 — Teil b2 (2026-05-02)" "### F-061c-1 — Teil c1 (2026-05-02)" &&
      mg_before mgv F-061 "### F-061c-1 — Teil c1 (2026-05-02)" "### F-061 — Liste (2026-05-03)"'
  check "migrate: a deeper archive section of another number is its own entry" mg_line mgv "$(printf 'feature\tF-062\tDONE\tfeatures/F-062-neu-auf-ebene-drei.md\tarchive:1\thistory')"
  check "migrate: a mention below it stays nested" mg_line mgv "$(printf 'nested\tPROGRESS-ARCHIVE.md\t11\tF-063\tFolge für F-063')"
  refute "migrate: and makes no file" grep -q '^feature	F-063' "$TMP/mgv.tsv"
  check "migrate: nothing of the real-world forms lost" mg_line mgv "$(printf 'lost-lines\t0')"

  # A line migrate does not write — free text in the index block — is lost in its listing.
  rm -rf "${TMP:?}/mgl.p"
  mkdir -p "$TMP/mgl.p"
  printf '%s\n' '# demo' '' '## Offen' '' '### F-001 — Export' '' 'Text.' '' '<!-- FEATURE-INDEX' \
    'next-feature: F-002' 'Legende: (DONE) heißt fertig' 'F-001 Export' '-->' > "$TMP/mgl.p/PROGRESS.md"
  check "migrate with free text in the index runs" mg_run mgl
  check "migrate: a line it does not write is lost" mg_line mgl "$(printf 'lost\tPROGRESS.md\t11-11\tLegende: (DONE) heißt fertig')"
  check "migrate: and counted" mg_line mgl "$(printf 'lost-lines\t1')"
}

# mc_fixture DIR — an old project in DIR/p and a complete migration of it in DIR/out, by
# hand, so the check is tested on its own: every content line stands in a feature file,
# moved, quoted or at another level.
mc_fixture() {
  rm -rf "${1:?}"
  mkdir -p "$1/p" "$1/out/features"
  {
    printf '%s\n' '# demo — Progress' '' '<!-- section:progress-head -->' \
      'Template text of the zone.' '<!-- /section:progress-head -->' '' '---' '' \
      '## Erledigt' '' '| Schritt | Beschreibung | Datum |' '|---|---|---|' \
      '| F-001 | Grundlage gelegt | 2026-01-10 |' '' '## Offen' '' '### F-002 — Export' ''
    printf 'Erste Zeile.\r\n'
    printf '%s\n' 'Siehe oben.' ''
    printf 'Zweite\tZeile.\n'
    printf '%s\n' 'Siehe oben.' '' '```sh' '# kein Titel' '---' '```' '' '## Notizen' '' 'Ein Satz.' \
      '' '<!-- FEATURE-INDEX' 'next-feature: F-003' 'F-001 Grundlage (DONE)' 'F-002 Export' '-->'
  } > "$1/p/PROGRESS.md"
  printf '%s\n' '# demo — Progress Archive' '' '## F-002a — Teil a (2026-02-01)' '' \
    'Text zu Teil a.' > "$1/p/PROGRESS-ARCHIVE.md"
  printf '%s\n' '---' 'id: F-001' '---' '' '# F-001 — Grundlage' '' '> F-001 Grundlage (DONE)' \
    '> | F-001 | Grundlage gelegt | 2026-01-10 |' '' '### Notizen' '' 'Ein Satz.' \
    > "$1/out/features/F-001-grundlage.md"
  {
    printf '%s\n' '---' 'id: F-002' '---' '' '# F-002 — Export' '' '> F-002 Export' '' \
      '## Erfassung' '' 'Erste Zeile.' 'Siehe oben.' ''
    printf 'Zweite\tZeile.\n'
    printf '%s\n' 'Siehe oben.' '' '```sh' '# kein Titel' '---' '```' '' '## Verlauf' '' \
      '### F-002a — Teil a (2026-02-01)' '' 'Text zu Teil a.'
  } > "$1/out/features/F-002-export.md"
}

mc_run() {  # NAME [FILE…] — migrate-check $TMP/NAME/p against $TMP/NAME/out, listing in NAME.tsv
  mc_name=$1
  shift
  $SH "$SCRIPT" migrate-check "$TMP/$mc_name/p" "$TMP/$mc_name/out" "$@" > "$TMP/$mc_name.tsv" 2> "$TMP/$mc_name.err"
}

mc_drop() {  # NAME ID LINE [N] — removes the Nth line LINE (default the first) from the feature file of ID
  md_f=$(ls "$TMP/$1/out/features/$2"-*.md) || return 1
  awk -v l="$3" -v n="${4:-1}" '$0 == l && ++x == n { next } { print }' "$md_f" > "$md_f.new" &&
    mv "$md_f.new" "$md_f"
}

run_migrate_check_cases() {
  # The result of migrate itself, for an old project it moves without a loss.
  rm -rf "${TMP:?}/mcg"
  mkdir -p "$TMP/mcg/p"
  printf '%s\n' '# demo — Progress' '' '## Offen' '' '### F-001 — Export' '' 'Erste Zeile.' '' \
    '#### Notizen' '' 'Eine Notiz.' > "$TMP/mcg/p/PROGRESS.md"
  printf '%s\n' '# demo — Progress Archive' '' '## F-001a — Teil a (2026-02-01)' '' \
    'Text zu Teil a.' > "$TMP/mcg/p/PROGRESS-ARCHIVE.md"
  $SH "$SCRIPT" migrate "$TMP/mcg/p" "$TMP/mcg/out" > "$TMP/mcg-migrate.tsv" 2>&1
  check "migrate-check: the result of migrate passes" mc_run mcg
  check "migrate-check: nothing of it lost" mg_line mcg "$(printf 'lost-lines\t0')"
  mc_drop mcg F-001 'Eine Notiz.'
  refute "migrate-check: a line removed from it fails" mc_run mcg
  check "migrate-check: and is named" mg_line mcg "$(printf 'lost\tPROGRESS.md\t11-11\tEine Notiz.')"

  mc_fixture "$TMP/mc"
  check "migrate-check: a complete migration passes" mc_run mc
  check "migrate-check: nothing lost" mg_line mc "$(printf 'lost-lines\t0')"
  check "migrate-check: the closed zone is named" mg_line mc "$(printf 'zone\tPROGRESS.md\tprogress-head\t3-5')"
  check "migrate-check: structure, CR line ends and collection headings are not lost" \
    eval '! grep -q "^lost	" "$TMP/mc.tsv"'

  mc_fixture "$TMP/mcl"
  mc_drop mcl F-002 'Erste Zeile.'
  refute "migrate-check: a lost line fails" mc_run mcl
  check "migrate-check: the lost line is named" mg_line mcl "$(printf 'lost\tPROGRESS.md\t19-19\tErste Zeile.')"
  check "migrate-check: and counted" mg_line mcl "$(printf 'lost-lines\t1')"
  printf '%s\n' 'Erste Zeile.' > "$TMP/mcl/moved.md"
  check "migrate-check: a named file holds the line" mc_run mcl "$TMP/mcl/moved.md"

  mc_fixture "$TMP/mcm"
  mc_drop mcm F-002 'Erste Zeile.'
  printf '%s\n' 'Erste Zeile.' >> "$TMP/mcm/out/features/F-001-grundlage.md"
  check "migrate-check: a line in another feature file is not lost" mc_run mcm

  mc_fixture "$TMP/mcd"
  mc_drop mcd F-002 'Siehe oben.'
  mc_drop mcd F-002 '```sh'
  refute "migrate-check: a line written twice and kept once fails" mc_run mcd
  check "migrate-check: the later copy is lost, structure does not end the run" \
    mg_line mcd "$(printf 'lost\tPROGRESS.md\t23-25\tSiehe oben.')"

  mc_fixture "$TMP/mct"
  mc_drop mct F-002 "$(printf 'Zweite\tZeile.')"
  mc_drop mct F-002 '# kein Titel'
  mc_drop mct F-001 '### Notizen'
  refute "migrate-check: lost lines fail" mc_run mct
  check "migrate-check: a tab in a lost line becomes a blank" mg_line mct "$(printf 'lost\tPROGRESS.md\t22-22\tZweite Zeile.')"
  check "migrate-check: a line in a code block is content" mg_line mct "$(printf 'lost\tPROGRESS.md\t26-26\t# kein Titel')"
  check "migrate-check: a heading with text below it is content" mg_line mct "$(printf 'lost\tPROGRESS.md\t30-30\t## Notizen')"

  # The header block of a feature file holds no moved text: a rule in a code block that
  # went missing is not found there.
  mc_fixture "$TMP/mcr"
  mc_drop mcr F-002 '---' 3
  refute "migrate-check: a lost rule in a code block fails" mc_run mcr
  check "migrate-check: the header block does not hold it" mg_line mcr "$(printf 'lost\tPROGRESS.md\t27-27\t---')"

  mc_fixture "$TMP/mcn"
  rm "$TMP/mcn/p/PROGRESS-ARCHIVE.md"
  check "migrate-check without archive passes" mc_run mcn

  # A zone without its closing marker is no zone: its lines are content.
  rm -rf "${TMP:?}/mcz"
  mkdir -p "$TMP/mcz/p" "$TMP/mcz/out/features"
  printf '%s\n' '<!-- section:x -->' 'Text.' > "$TMP/mcz/p/PROGRESS.md"
  refute "migrate-check: an open zone is checked" mc_run mcz
  check "migrate-check: its lines are lost" mg_line mcz "$(printf 'lost\tPROGRESS.md\t1-2\t<!-- section:x -->')"

  # Refusals: nothing to check, no listing.
  refute "migrate-check refuses a project without PROGRESS.md" mc_run mcz-none
  rm -rf "${TMP:?}/mcf"
  mkdir -p "$TMP/mcf/p" "$TMP/mcf/out"
  : > "$TMP/mcf/p/PROGRESS.md"
  refute "migrate-check refuses an OUT without features" mc_run mcf
  refute "migrate-check refuses a missing FILE" mc_run mc "$TMP/mc/none.md"
  check "migrate-check: a refusal prints no listing" eval '[ ! -s "$TMP/mc.tsv" ]'
}
