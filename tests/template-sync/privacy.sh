# Privacy lint cases for tests/template-sync/run.sh — sourced after sync.sh, uses the
# helpers of both. They test the template script scripts/privacy-lint.sh along the rule
# table of F-069 (R1 to R8), run the shared cases of tests/privacy-cases.txt, which the
# kit's validator checks itself against too, test the blocklist command of
# template-sync.sh (F-093) and the time the lint takes on long lines (F-102). Values the
# kit's own validator would report as leaks (IP addresses, local paths, email addresses)
# are put together at run time, so this file holds none of them.

PL=$TEMPLATE/core/scripts/privacy-lint.sh

# Pieces of the test values.
PL_AT=@
PL_USERS=/Users
PL_HOME=/home

pl_ip() {  # A B C D → A.B.C.D
  printf '%s.%s.%s.%s' "$1" "$2" "$3" "$4"
}

# pl_put PATH LINE… — writes LINE… into $TMP/pl-files/PATH.
pl_put() {
  pp_path=$TMP/pl-files/$1
  shift
  mkdir -p "$(dirname "$pp_path")"
  printf '%s\n' "$@" > "$pp_path"
}

# pl_scan FILE… — runs the lint in $TMP/pl-files; output in $TMP/pl-out, exit code in
# PL_RC.
pl_scan() {
  (cd "$TMP/pl-files" && $SH "$PL" "$@") > "$TMP/pl-out" 2>&1
  PL_RC=$?
}

# pl_finds FILE VALUE — scanning FILE fails and names VALUE.
pl_finds() {
  pl_scan "$1"
  [ "$PL_RC" = 1 ] && grep -qF -- " leaked — $2" "$TMP/pl-out"
}

# pl_clean FILE… — scanning FILE… passes without a finding.
pl_clean() {
  pl_scan "$@"
  [ "$PL_RC" = 0 ] && [ ! -s "$TMP/pl-out" ]
}

# pl_bad_line LINE — with LINE as line 2 of privacy-allowlist.txt, scanning a clean file
# fails and names that line.
pl_bad_line() {
  pl_put privacy-allowlist.txt '# project allowlist' "$1"
  pl_put clean.md 'nothing to report'
  pl_scan clean.md
  [ "$PL_RC" = 1 ] && grep -q '^privacy-allowlist.txt:2: invalid allow line' "$TMP/pl-out"
}

# pl_count FILE VALUE N — scanning FILE names VALUE exactly N times.
pl_count() {
  pl_scan "$1"
  [ "$(grep -cF -- " leaked — $2" "$TMP/pl-out")" = "$3" ]
}

# pl_names FILE VALUE — scanning FILE fails, and one finding names exactly VALUE, not a
# longer or shorter value.
pl_names() {
  pl_scan "$1"
  [ "$PL_RC" = 1 ] && sed -n 's/.* leaked — //p' "$TMP/pl-out" | grep -qxF -- "$2"
}

# pl_long_lines — one line each of the five kinds that took time in the square of their
# length before F-102: 40,000 letters, 40,000 digits, 40,000 letters before an address,
# 1,000 email addresses in one word and 1,000 local paths in one word. They hold 1,001
# findings — the address and the email addresses; the paths stand inside a word.
pl_long_lines() {
  awk -v ip="$(pl_ip 10 1 2 3)" -v at="$PL_AT" -v users="$PL_USERS" '
    function run(piece, count,    i) {
      for (i = 0; i < count; i++) printf "%s", piece
    }
    BEGIN {
      run("a", 40000); print ""
      run("1", 40000); print ""
      run("a", 40000); print ip
      for (i = 0; i < 1000; i++) printf "x%d%scorp.lan,", i, at
      print ""
      run("a" users "/b", 1000); print ""
    }'
}

# pl_case KIND VALUE TEXT — a shared case: scanning TEXT gives no finding (clean) or
# exactly one, the email address VALUE (find).
pl_case() {
  printf '%s\n' "$3" > "$TMP/pl-files/case.md"
  pl_scan case.md
  if [ "$1" = clean ]; then
    [ "$PL_RC" = 0 ] && [ ! -s "$TMP/pl-out" ]
    return
  fi
  [ "$PL_RC" = 1 ] && [ "$(grep -c ' leaked — ' "$TMP/pl-out")" = 1 ] &&
    [ "$(sed -n 's/^case\.md:1: email address leaked — //p' "$TMP/pl-out")" = "$2" ]
}

# run_shared_privacy_cases — every case of tests/privacy-cases.txt (`clean <text>` or
# `find <value> <text>`, @ written as {at}) through the lint.
run_shared_privacy_cases() {
  pc_file=$ROOT/tests/privacy-cases.txt
  check "privacy cases: the shared case file exists" test -f "$pc_file"
  [ -f "$pc_file" ] || return 0
  pc_number=0
  pc_ran=0
  while IFS= read -r pc_line <&3; do
    pc_number=$((pc_number + 1))
    pc_line=$(printf '%s\n' "$pc_line" | sed 's/{at}/@/g')
    case $pc_line in
      '' | '#'*) ;;
      'clean '?*)
        pc_ran=$((pc_ran + 1))
        check "privacy cases: line $pc_number" pl_case clean - "${pc_line#clean }"
        ;;
      'find '*' '?*)
        pc_ran=$((pc_ran + 1))
        pc_rest=${pc_line#find }
        check "privacy cases: line $pc_number" pl_case find "${pc_rest%% *}" "${pc_rest#* }"
        ;;
      *) check "privacy cases: line $pc_number is a case" false ;;
    esac
  done 3< "$pc_file"
  check "privacy cases: the file holds cases" test "$pc_ran" -gt 0
}

# bl_project NAME RULES — a git work tree at $TMP/bl/NAME with RULES as its .gitignore
# ("-" for none).
bl_project() {
  mkdir -p "$TMP/bl/$1"
  tgit "$TMP/bl/$1" init -q
  if [ "$2" != - ]; then printf '%s\n' "$2" > "$TMP/bl/$1/.gitignore"; fi
}

# bl_is NAME LINE — template-sync.sh blocklist for $TMP/bl/NAME succeeds and prints
# exactly LINE.
bl_is() {
  bl_out=$(ts blocklist "$TMP/bl/$1" 2> "$TMP/bl/$1.err") && [ "$bl_out" = "$2" ]
}

# run_blocklist_cases — template-sync.sh blocklist (F-093): it creates
# private/blocklist.txt with comments only, never over a file that is there, and only
# where git ignores the path.
run_blocklist_cases() {
  bl_rules='private/*
!private/README.md'

  bl_project new "$bl_rules"
  check "blocklist: created where git ignores it, private/ included" bl_is new created
  check "blocklist: the new file holds comments only" \
    eval '! grep -v "^#" "$TMP/bl/new/private/blocklist.txt"'
  check "blocklist: the new file points to private/README.md" \
    grep -q 'More: private/README.md' "$TMP/bl/new/private/blocklist.txt"
  check "blocklist: no temp file is left" \
    eval '[ "$(ls -A "$TMP/bl/new/private")" = blocklist.txt ]'
  # A term the lint read from the new file would stand verbatim in its copy.
  cp "$TMP/bl/new/private/blocklist.txt" "$TMP/bl/new/notes.md"
  check "blocklist: the lint reads no term from the new file" \
    eval '(cd "$TMP/bl/new" && $SH "$PL" notes.md) > "$TMP/bl/new.lint" 2>&1'
  bl_sum=$(cksum < "$TMP/bl/new/private/blocklist.txt")
  check "blocklist: a second run finds the file" bl_is new exists
  check "blocklist: a second run leaves it as it was" \
    eval '[ "$(cksum < "$TMP/bl/new/private/blocklist.txt")" = "$bl_sum" ]'

  bl_project empty "$bl_rules"
  mkdir -p "$TMP/bl/empty/private"
  : > "$TMP/bl/empty/private/blocklist.txt"
  check "blocklist: an empty file counts as there" bl_is empty exists
  check "blocklist: an empty file stays empty" test ! -s "$TMP/bl/empty/private/blocklist.txt"

  bl_project own "$bl_rules"
  mkdir -p "$TMP/bl/own/private"
  printf 'Codename Falcon\n' > "$TMP/bl/own/private/blocklist.txt"
  bl_sum=$(cksum < "$TMP/bl/own/private/blocklist.txt")
  check "blocklist: a file with terms counts as there" bl_is own exists
  check "blocklist: a file with terms stays as it was" \
    eval '[ "$(cksum < "$TMP/bl/own/private/blocklist.txt")" = "$bl_sum" ]'

  # Only where the system makes real links (Git Bash may copy instead).
  bl_project link "$bl_rules"
  mkdir -p "$TMP/bl/link/private"
  if ln -s nowhere.txt "$TMP/bl/link/private/blocklist.txt" 2> /dev/null &&
    [ -L "$TMP/bl/link/private/blocklist.txt" ]; then
    check "blocklist: a link counts as there, even a broken one" bl_is link exists
    check "blocklist: a link stays a link" test -L "$TMP/bl/link/private/blocklist.txt"
  fi

  bl_project norule -
  check "blocklist: without an ignore rule nothing is written" bl_is norule not-ignored
  check "blocklist: without an ignore rule no folder appears" test ! -e "$TMP/bl/norule/private"
  mkdir -p "$TMP/bl/nogit"
  check "blocklist: outside a git work tree nothing is written" bl_is nogit not-ignored
  check "blocklist: outside a git work tree no folder appears" test ! -e "$TMP/bl/nogit/private"

  bl_project locked "$bl_rules"
  mkdir -p "$TMP/bl/locked/private"
  chmod 500 "$TMP/bl/locked/private"
  # Only where the folder really is read-only (not as root).
  if ! (: > "$TMP/bl/locked/private/probe") 2> /dev/null; then
    check "blocklist: a failed write fails the command" \
      eval '! ts blocklist "$TMP/bl/locked" > /dev/null 2>&1'
    check "blocklist: a failed write leaves no file" \
      eval '[ -z "$(ls -A "$TMP/bl/locked/private")" ]'
  fi
  chmod 700 "$TMP/bl/locked/private"

  # An interrupted write: a stand-in for cat writes half a line, then kills the command.
  mkdir -p "$TMP/bl-killcat"
  printf '#!/bin/sh\nprintf "# Private blo"\nkill -KILL "$PPID"\n' > "$TMP/bl-killcat/cat"
  chmod +x "$TMP/bl-killcat/cat"
  bl_project cut "$bl_rules"
  check "blocklist: an interrupted write leaves no blocklist.txt" \
    eval '(PATH="$TMP/bl-killcat:$PATH" ts blocklist "$TMP/bl/cut") > /dev/null 2>&1; test ! -e "$TMP/bl/cut/private/blocklist.txt"'

  refute "blocklist: without a project it is a usage error" ts blocklist
  refute "blocklist: a missing project is refused" ts blocklist "$TMP/bl/missing"
}

run_privacy_cases() {
  mkdir -p "$TMP/pl-files"
  pl_mail=jane.roe${PL_AT}mailbox.org
  pl_host=$(pl_ip 10 1 2 3)
  pl_version=$(pl_ip 7 1 3 4)

  # R1 — every file it gets is scanned, also below private/.
  pl_put private/README.md "Notes: $pl_mail"
  check "privacy R1: a staged private/README.md is scanned" pl_finds private/README.md "$pl_mail"
  pl_put abs/private/tmp/x.md "$pl_mail"
  check "privacy R1: a file below /private/ given by its absolute path is scanned" \
    pl_finds "$TMP/pl-files/abs/private/tmp/x.md" "$pl_mail"
  check "privacy R1: the template's private/README.md passes" \
    pl_clean "$TEMPLATE/core/private/README.md"
  pl_put mise.lock '[tools.x]' "maintainer = \"$pl_mail\"" "path = \"$PL_HOME/jane/.local\""
  check "privacy R1: mise.lock is scanned for emails" pl_finds mise.lock "$pl_mail"
  check "privacy R3: a local path in mise.lock is found" pl_finds mise.lock "$PL_HOME/jane"
  check "privacy R3: the kit's own mise.lock passes" pl_clean "$ROOT/mise.lock"

  # R2 — four numbers of at most 255, nothing digit-like next to them.
  pl_put r2-found.md "host $pl_host, port $pl_host:8080 and at the end $pl_host."
  check "privacy R2: an address in text, with a port and at a sentence end" \
    pl_count r2-found.md "$pl_host" 3
  pl_put r2-clean.md "dated 2024.1.1.1, five parts $(pl_ip 1 2 3 4).5," \
    "pinned 2.31.0.20240406, too big $(pl_ip 1 2 3 256)"
  check "privacy R2: date versions, five parts, long and too big numbers pass" pl_clean r2-clean.md

  # R3 — in lock files and pin lists an address counts only as the host of a URL.
  pl_put uv.lock "url = \"https://$(pl_ip 10 9 8 7)/simple\"" \
    "source = \"git${PL_AT}$(pl_ip 10 9 8 6):repo\"" "version = \"$pl_version\""
  check "privacy R3: a URL host in a lock file is found" pl_finds uv.lock "$(pl_ip 10 9 8 7)"
  check "privacy R3: a host after @ in a lock file is found" pl_finds uv.lock "$(pl_ip 10 9 8 6)"
  check "privacy R3: a version in a lock file is not" eval '! grep -qF -- "$pl_version" "$TMP/pl-out"'
  pl_put Gemfile.lock "    rails ($pl_version)"
  check "privacy R3: Gemfile.lock versions pass" pl_clean Gemfile.lock
  pl_put requirements.txt "opencv-python==$(pl_ip 4 10 0 84)"
  check "privacy R3: requirements.txt pins pass" pl_clean requirements.txt
  pl_put notes.md "upgrade rails to $pl_version"
  check "privacy R3: the same version outside a lock file is found" pl_finds notes.md "$pl_version"

  # R4 — a number after § is a section number.
  pl_put r4.md "see § $(pl_ip 4 1 2 3) and §$(pl_ip 4 1 2 3) of the RFC"
  check "privacy R4: section numbers pass" pl_clean r4.md

  # R5 — four numbers right after a product name with a slash are a version.
  pl_put r5-clean.ts \
    "ua = \"Mozilla/5.0 (X11) AppleWebKit/537.36 Chrome/$(pl_ip 131 0 0 0) Safari/537.36\"" \
    "edge = \"Edg/$(pl_ip 131 0 0 0)\""
  check "privacy R5: browser versions pass" pl_clean r5-clean.ts
  pl_put r5-found.md "/srv/$(pl_ip 10 1 2 4) and example.com/$(pl_ip 10 1 2 5)"
  check "privacy R5: an address in a path is found" pl_finds r5-found.md "$(pl_ip 10 1 2 4)"
  check "privacy R5: an address in a URL path is found" pl_finds r5-found.md "$(pl_ip 10 1 2 5)"

  # R6 — a path counts when nothing word-like stands before its first slash.
  pl_put r6-found.md "at $PL_USERS/jane, C:$PL_USERS/bob, \"$PL_HOME/eve/x\"," \
    "on a disk /Volumes/Data$PL_USERS/joe"
  check "privacy R6: a path in text is found and named" pl_finds r6-found.md "$PL_USERS/jane"
  check "privacy R6: a Windows path with a slash is found" pl_finds r6-found.md "$PL_USERS/bob"
  check "privacy R6: a quoted path is found" pl_finds r6-found.md "$PL_HOME/eve"
  check "privacy R6: a deeper path is found" pl_finds r6-found.md "$PL_USERS/joe"
  pl_put r6-clean.md "Columns: Name$PL_USERS/Groups" "relative: src$PL_HOME/x"
  check "privacy R6: a word list and a relative path pass" pl_clean r6-clean.md

  # F-102 — the IP and path searches start only where a run begins and find what stands
  # in front with one search. Each of these ways has a case of its own.
  pl_put f102-ip.md "$(pl_ip 10 1 2 6) is the host"
  check "privacy F-102: an address at the start of a line is found" \
    pl_finds f102-ip.md "$(pl_ip 10 1 2 6)"
  pl_put f102-name.ts "Chrome/$(pl_ip 131 0 0 0) is a version"
  check "privacy F-102: a product name at the start of a line passes" pl_clean f102-name.ts
  pl_put f102-tilde.md "see ~$PL_USERS/jane"
  check "privacy F-102: a tilde is no word before a path" pl_finds f102-tilde.md "$PL_USERS/jane"
  pl_put f102-word.md "Name$PL_USERS/Groups$PL_HOME/Teams"
  check "privacy F-102: paths in a word at the start of a line pass" pl_clean f102-word.md
  pl_put f102-paths.md "$PL_USERS/jane$PL_USERS/joe"
  check "privacy F-102: two paths in a row are both found" \
    eval 'pl_count f102-paths.md "$PL_USERS/jane" 1 && pl_count f102-paths.md "$PL_USERS/joe" 1'

  # F-102 — a long line costs time in proportion to its length. The old lint needed 30
  # to 60 seconds for these lines, the new one well under one; 3 seconds leave room for
  # slow and busy machines. A return of the old behaviour fails after about a minute
  # instead of hanging.
  pl_long_lines > "$TMP/pl-files/f102-long.md"
  pl_start=$(date +%s)
  pl_scan f102-long.md
  pl_seconds=$(($(date +%s) - pl_start))
  check "privacy F-102: five kinds of long line take at most 3 seconds" \
    test "$pl_seconds" -le 3
  check "privacy F-102: the long lines give their 1,001 findings" \
    eval '[ "$PL_RC" = 1 ] && [ "$(grep -c " leaked — " "$TMP/pl-out")" = 1001 ]'

  # R7 — reserved example domains pass, look-alikes do not.
  pl_put r7-found.md "jane${PL_AT}example.co and jane${PL_AT}example.com.evil.de"
  check "privacy R7: a look-alike domain is found" pl_finds r7-found.md "jane${PL_AT}example.co"
  check "privacy R7: example.com inside a longer domain is found" \
    pl_finds r7-found.md "jane${PL_AT}example.com.evil.de"
  pl_put r7-clean.md "admin${PL_AT}mail.example.com jane${PL_AT}x.example jane${PL_AT}example.net" \
    "jane${PL_AT}ci.test jane${PL_AT}host.invalid jane${PL_AT}box.localhost JANE${PL_AT}EXAMPLE.ORG" \
    "1+octo${PL_AT}users.noreply.github.com noreply${PL_AT}anthropic.com" \
    "$(pl_ip 192 0 2 7) $(pl_ip 198 51 100 7) $(pl_ip 203 0 113 7) $(pl_ip 127 0 0 1)"
  check "privacy R7: documentation domains and addresses pass" pl_clean r7-clean.md

  # Git addresses (F-093): the shared cases, then git dependencies in lock files.
  run_shared_privacy_cases
  pl_put package-lock.json \
    "\"resolved\": \"git+ssh://git${PL_AT}github.com/o/r.git#abc\"," \
    "\"resolved\": \"git+ssh://GIT${PL_AT}GitLab.com/o/r.git#abc\""
  check "privacy git addresses: SSH users of git dependencies in a lock file pass" \
    pl_clean package-lock.json
  pl_put Cargo.lock "source = \"git+ssh://git${PL_AT}github.com-kunde/o/r.git#abc\""
  check "privacy git addresses: an SSH alias in a lock file is found whole" \
    pl_names Cargo.lock "git${PL_AT}github.com-kunde"

  # Files the lint cannot misread: names awk would take as an assignment, spaces, binary.
  pl_put 'a=b.md' "$pl_mail"
  check "privacy: a file name with = is scanned" pl_finds 'a=b.md' "$pl_mail"
  pl_put 'with space.md' "$pl_mail"
  check "privacy: a file name with a space is scanned" pl_finds 'with space.md' "$pl_mail"
  pl_put '-dash.md' "$pl_mail"
  check "privacy: a file name that starts with - is scanned" pl_finds '-dash.md' "$pl_mail"
  printf 'x\000%s\n' "$pl_mail" > "$TMP/pl-files/binary.bin"
  : > "$TMP/pl-files/empty.md"
  check "privacy: binary, empty and missing files are skipped" \
    pl_clean binary.bin empty.md missing.md
  check "privacy: no file, no finding" pl_clean

  # The blocklist still applies; it lives in the working folder.
  pl_put private/blocklist.txt '# private names' 'Codename Falcon' '-inner-name'
  pl_put bl.md 'the codename falcon release' 'host -inner-name'
  check "privacy: a blocklisted term is found" pl_finds bl.md 'Codename Falcon'
  check "privacy: a blocklisted term that starts with - is found" pl_finds bl.md '-inner-name'
  rm "$TMP/pl-files/private/blocklist.txt"

  # Fail closed: a file that cannot be scanned blocks the commit.
  mkdir -p "$TMP/pl-noawk"
  printf '#!/bin/sh\nexit 2\n' > "$TMP/pl-noawk/awk"
  chmod +x "$TMP/pl-noawk/awk"
  check "privacy: a file awk cannot scan is a finding" \
    eval '(cd "$TMP/pl-files" && PATH="$TMP/pl-noawk:$PATH" $SH "$PL" r6-clean.md) > "$TMP/pl-out" 2>&1; [ $? = 1 ] && grep -q "^r6-clean.md: could not be scanned" "$TMP/pl-out"'
  pl_put locked.md 'text'
  chmod 000 "$TMP/pl-files/locked.md"
  # Only where the file really is unreadable (not as root).
  if [ ! -r "$TMP/pl-files/locked.md" ]; then
    check "privacy: an unreadable file is a finding" \
      eval 'pl_scan locked.md; [ "$PL_RC" = 1 ] && grep -q "^locked.md: could not be scanned" "$TMP/pl-out"'
  fi
  chmod 644 "$TMP/pl-files/locked.md"

  # R8 — exact values of privacy-allowlist.txt pass in every file; a broken line blocks.
  pl_range=$(pl_ip 10 0 0 0)
  pl_put privacy-allowlist.txt '# project allowlist' '' \
    "allow $pl_range SSRF block list in the docs" \
    "allow JANE.ROE${PL_AT}MAILBOX.ORG public contact" \
    "allow $PL_HOME/user placeholder in the install guide"
  pl_put r8.md "blocked: $pl_range/8" "mail $pl_mail" "path $PL_HOME/user/project"
  check "privacy R8: allowed values pass, emails in any case" pl_clean r8.md privacy-allowlist.txt
  pl_put r8-found.md "next $(pl_ip 10 0 0 1) and $PL_HOME/eve"
  check "privacy R8: the next address of the range is still found" \
    pl_finds r8-found.md "$(pl_ip 10 0 0 1)"
  check "privacy R8: another path is still found" pl_finds r8-found.md "$PL_HOME/eve"
  check "privacy R8: a line without a reason is an error" pl_bad_line "allow $pl_range"
  check "privacy R8: a prefix length is an error" pl_bad_line "allow $pl_range/8 the whole range"
  check "privacy R8: a pattern is an error" pl_bad_line 'allow 10.* every host'
  check "privacy R8: an unknown keyword is an error" pl_bad_line 'permit something because'
  rm "$TMP/pl-files/privacy-allowlist.txt"
  check "privacy R8: without the file only the built-in values pass" pl_finds r8.md "$pl_range"
  # The lint reads a line as an entry once its first field is allow, indented or not.
  check "privacy R8: the template's allowlist frees nothing" \
    eval '! grep -Eq "^[[:space:]]*allow[[:space:]]" "$TEMPLATE/core/privacy-allowlist.txt"'

  # Git addresses (F-093): a line frees exactly the whole address the lint reports.
  pl_put privacy-allowlist.txt '# project allowlist' \
    "allow git${PL_AT}github.com-kunde the alias the docs name" \
    "allow org${PL_AT}dev.azure.com organization of the clone URL" \
    "allow git${PL_AT}git.corp.lan the self-hosted git server" \
    "allow git${PL_AT}github.com an old line, now built in" \
    "allow \$TOKEN${PL_AT}github.com the variable in the CI docs"
  pl_put ga-clean.md "git${PL_AT}github.com-kunde:o/r and GIT${PL_AT}GitHub.com-Kunde:o/r" \
    "https://org${PL_AT}dev.azure.com/org/proj/_git/r and git${PL_AT}git.corp.lan:o/r" \
    "git clone https://\$TOKEN${PL_AT}github.com/o/r.git"
  check "privacy git addresses: allowed whole addresses pass, in any case and with a URL part" \
    pl_clean ga-clean.md privacy-allowlist.txt
  pl_put ga-found.md "git${PL_AT}github.com-kunde-x:o/r" \
    "https://org:t0ken${PL_AT}dev.azure.com/org/proj/_git/r" "git${PL_AT}github.com-other:o/r"
  check "privacy git addresses: a longer alias than the allowed one is found" \
    pl_names ga-found.md "git${PL_AT}github.com-kunde-x"
  check "privacy git addresses: a token in front of an allowed organization is found" \
    pl_names ga-found.md "org:t0ken${PL_AT}dev.azure.com"
  check "privacy git addresses: an old line for the SSH user frees no alias" \
    pl_names ga-found.md "git${PL_AT}github.com-other"
  check "privacy git addresses: a user and password are an invalid line" \
    pl_bad_line "allow jane:git${PL_AT}github.com a public clone URL"
  check "privacy git addresses: the line names why" \
    grep -q 'credentials are never allowed' "$TMP/pl-out"
  rm "$TMP/pl-files/privacy-allowlist.txt"
  check "privacy git addresses: without a line the organization is found" \
    pl_names ga-clean.md "org${PL_AT}dev.azure.com"
  check "privacy git addresses: without a line the self-hosted server is found" \
    pl_names ga-clean.md "git${PL_AT}git.corp.lan"

  # --all scans the tracked files only.
  mkdir -p "$TMP/pl-git/private"
  printf 'Notes: %s\n' "$pl_mail" > "$TMP/pl-git/private/README.md"
  printf 'clean\n' > "$TMP/pl-git/a.md"
  tgit "$TMP/pl-git" init -q
  tgit "$TMP/pl-git" add -A
  tgit "$TMP/pl-git" commit -q -m base
  printf 'Untracked: %s\n' "$pl_mail" > "$TMP/pl-git/untracked.md"
  check "privacy --all: a tracked private/README.md is found" \
    eval '(cd "$TMP/pl-git" && $SH "$PL" --all) > "$TMP/pl-all" 2>&1; [ $? = 1 ] && grep -q "^private/README.md:1:" "$TMP/pl-all"'
  check "privacy --all: untracked files are left out" eval '! grep -q untracked.md "$TMP/pl-all"'

  run_blocklist_cases

  # The template itself has nothing to report. Run where no blocklist lies — the kit's
  # own private blocklist must not reach the test output.
  check "privacy: every template file passes" \
    eval '(cd "$TMP/pl-files" && find "$TEMPLATE" -type f -exec $SH "$PL" {} +) > "$TMP/pl-template" 2>&1'
}
