# Hook cases for tests/template-sync/run.sh — sourced after global.sh, uses its helpers
# and put and tgit of sync.sh.
# The SessionStart hook runs with $SH against a stand-in Claude config folder
# (CLAUDE_CONFIG_DIR) and plugin data folder (CLAUDE_PLUGIN_DATA); it must never fail.
# The Stop hook runs with $SH in stand-in git repositories (CLAUDE_PROJECT_DIR).

HOOK=$ROOT/plugins/coding-kit/hooks/session-start.sh
STOP_HOOK=$ROOT/plugins/coding-kit/hooks/stop-reminder.sh

# The input of a stop in session s-1 with nothing running in the background.
STOP_INPUT='{"session_id": "s-1", "hook_event_name": "Stop", "stop_hook_active": false, "background_tasks": []}'

# stop_hook NAME [STDIN] — runs the Stop hook for the repository $TMP/NAME; stdout in
# $TMP/NAME.out, exit status in $TMP/NAME.rc.
stop_hook() {
  sh_input=$STOP_INPUT
  [ $# -gt 1 ] && sh_input=$2
  printf '%s' "$sh_input" |
    CLAUDE_PROJECT_DIR="$TMP/$1" $SH "$STOP_HOOK" > "$TMP/$1.out" 2> "$TMP/$1.err"
  echo $? > "$TMP/$1.rc"
}

# sync_cmd NAME COMMAND ARG… — runs mark-sync or clear-sync of the Stop hook; stdout in
# $TMP/NAME.cmd.out, exit status in $TMP/NAME.cmd.rc.
sync_cmd() {
  sc_name=$1
  shift
  $SH "$STOP_HOOK" "$@" > "$TMP/$sc_name.cmd.out" 2> "$TMP/$sc_name.cmd.err"
  echo $? > "$TMP/$sc_name.cmd.rc"
}

cmd_is() {  # NAME RC OUTPUT — exit status and output of the last sync_cmd
  [ "$(cat "$TMP/$1.cmd.rc")" = "$2" ] && [ "$(cat "$TMP/$1.cmd.out")" = "$3" ]
}

# repo NAME [FILE…] — a git repository with the files (empty content), all committed.
repo() {
  rp_name=$1
  shift
  rm -rf "${TMP:?}/$rp_name"
  mkdir -p "$TMP/$rp_name"
  git -C "$TMP/$rp_name" init -q
  for rp_file in "$@"; do
    mkdir -p "$(dirname "$TMP/$rp_name/$rp_file")"
    : > "$TMP/$rp_name/$rp_file"
  done
  tgit "$TMP/$rp_name" add -A
  tgit "$TMP/$rp_name" commit -q --allow-empty -m init
}

blocks() {  # NAME — exit 0 and the block decision in the output
  [ "$(cat "$TMP/$1.rc")" = 0 ] && grep -q '"decision": "block"' "$TMP/$1.out"
}

# notes NAME TEXT — exit 0, no decision, and a note for the user with TEXT.
notes() {
  [ "$(cat "$TMP/$1.rc")" = 0 ] && ! grep -q '"decision"' "$TMP/$1.out" &&
    grep -q '"systemMessage": "\[coding-kit\] ' "$TMP/$1.out" &&
    grep -qF -- "$2" "$TMP/$1.out"
}

# untracked_is NAME LIST — the untracked files of the repository, one per line.
untracked_is() {
  [ "$(git -C "$TMP/$1" ls-files --others --exclude-standard)" = "$2" ]
}

# in_git_dir NAME FILE — FILE lies in the git directory of the work tree $TMP/NAME.
in_git_dir() {
  [ -f "$(git -C "$TMP/$1" rev-parse --absolute-git-dir)/$2" ]
}

DOCS_NOTE='Only feature files changed'
SYNC_NOTE='Uncommitted changes from a template sync'

# hook NAME — runs the hook for $TMP/NAME.cfg and $TMP/NAME.data; stdout in
# $TMP/NAME.out, exit status in $TMP/NAME.rc.
hook() {
  printf '{"hook_event_name": "SessionStart", "source": "startup"}' |
    CLAUDE_CONFIG_DIR="$TMP/$1.cfg" CLAUDE_PLUGIN_ROOT="$ROOT/plugins/coding-kit" \
      CLAUDE_PLUGIN_DATA="$TMP/$1.data" $SH "$HOOK" > "$TMP/$1.out" 2> "$TMP/$1.err"
  echo $? > "$TMP/$1.rc"
}

silent() {  # NAME — exit 0 and no output
  [ "$(cat "$TMP/$1.rc")" = 0 ] && [ ! -s "$TMP/$1.out" ]
}

says() {  # NAME TEXT — exit 0 and TEXT in the output
  [ "$(cat "$TMP/$1.rc")" = 0 ] && grep -qF -- "$2" "$TMP/$1.out"
}

# The output is one line of SessionStart context in the documented JSON shape.
context_json() {  # NAME
  [ "$(wc -l < "$TMP/$1.out" | tr -d ' ')" = 1 ] &&
    grep -q '^{"hookSpecificOutput": {"hookEventName": "SessionStart", "additionalContext": "\[coding-kit\] .*"}}$' "$TMP/$1.out"
}

# synced NAME ENV-LINE… — config folder with the env lines, the rendered rules installed
# and the base of that sync set, as update-conventions global leaves them.
synced() {
  sy_name=$1
  shift
  mkdir -p "$TMP/$sy_name.cfg/rules"
  printf '%s\n' "$@" > "$TMP/$sy_name.cfg/coding-kit.env"
  ts render-global "$KIT" "$TMP/$sy_name.cfg/coding-kit.env" "$TMP/$sy_name.render" > /dev/null &&
    cp "$TMP/$sy_name.render/$G" "$TMP/$sy_name.cfg/$G" &&
    ts snapshot --snapshot "$TMP/$sy_name.data/global-base" "$TMP/$sy_name.cfg" \
      "$TMP/$sy_name.render" "$G" > /dev/null
}

run_hook_cases() {
  # Stop hook: open work in a project with features/INDEX.md gets the step-done reminder
  repo s-work features/INDEX.md
  : > "$TMP/s-work/code.txt"
  stop_hook s-work '{"session_id": "s-1", "stop_hook_active": true, "background_tasks": []}'
  check "stop hook: never blocks a stop a stop hook already blocked" silent s-work
  stop_hook s-work
  check "stop hook: open work blocks" blocks s-work
  check "stop hook: the reminder names step-done" says s-work '/coding-kit:step-done'
  check "stop hook: the state lies in the git directory" in_git_dir s-work coding-kit-stop-hook
  check "stop hook: nothing new in the work tree" untracked_is s-work code.txt
  repo s-clean features/INDEX.md
  stop_hook s-clean
  check "stop hook: features/INDEX.md, nothing open: silent" silent s-clean
  repo s-new features/INDEX.md
  : > "$TMP/s-new/untracked.txt"
  stop_hook s-new
  check "stop hook: an untracked file counts as open" blocks s-new
  repo s-old PROGRESS.md
  printf '<!-- FEATURE-INDEX\nnext-feature: F-002\n-->\n' > "$TMP/s-old/PROGRESS.md"
  stop_hook s-old
  check "stop hook: old format before the migration still blocks" blocks s-old
  repo s-stamp .claude/template-version
  : > "$TMP/s-stamp/work.txt"
  stop_hook s-stamp
  check "stop hook: a stamped project blocks" blocks s-stamp
  repo s-foreign README.md
  printf 'change\n' > "$TMP/s-foreign/README.md"
  : > "$TMP/s-foreign/PROGRESS.md"
  stop_hook s-foreign
  check "stop hook: a foreign repository stays silent" silent s-foreign

  # Background tasks (AC-1): Claude is woken when they end.
  repo s-bg features/INDEX.md
  : > "$TMP/s-bg/code.txt"
  stop_hook s-bg '{"session_id": "s-1", "background_tasks": [{"id": "task-001", "type": "shell", "status": "running"}]}'
  check "stop hook: silent while background tasks run" silent s-bg
  stop_hook s-bg "$(printf '{\n  "session_id": "s-1",\n  "background_tasks": [\n    {"id": "task-001"}\n  ]\n}\n')"
  check "stop hook: background tasks in pretty-printed input: silent" silent s-bg
  stop_hook s-bg '{"session_id": "s-1", "last_assistant_message": "see \"background_tasks\": [1]", "background_tasks": []}'
  check "stop hook: background_tasks inside a message do not count" blocks s-bg
  repo s-nobg features/INDEX.md
  : > "$TMP/s-nobg/code.txt"
  stop_hook s-nobg '{"session_id": "s-1", "hook_event_name": "Stop"}'
  check "stop hook: input without background_tasks blocks" blocks s-nobg

  # Kind of the open changes (AC-2): feature files only and syncs get a note.
  repo s-docs features/INDEX.md
  printf 'change\n' > "$TMP/s-docs/features/INDEX.md"
  : > "$TMP/s-docs/features/F-002-new.md"
  # A non-ASCII name, which git quotes unless core.quotePath is off.
  : > "$TMP/s-docs/features/$(printf 'F-003-gr\303\274\303\237e.md')"
  stop_hook s-docs
  check "stop hook: only feature files changed: a note, no block" notes s-docs "$DOCS_NOTE"
  check "stop hook: the docs note names a docs commit" says s-docs 'docs commit'
  repo s-space features/INDEX.md
  : > "$TMP/s-space/features/F-004 with spaces.md"
  stop_hook s-space
  check "stop hook: a feature file with spaces in its name is docs" notes s-space "$DOCS_NOTE"
  repo s-ren features/INDEX.md features/F-001-a.md
  tgit "$TMP/s-ren" mv features/F-001-a.md features/F-001-b.md
  stop_hook s-ren
  check "stop hook: a rename inside features/ is docs" notes s-ren "$DOCS_NOTE"
  repo s-move features/INDEX.md code.txt
  tgit "$TMP/s-move" mv code.txt features/code.txt
  stop_hook s-move
  check "stop hook: a move from outside into features/ is work" blocks s-move
  repo s-mixed features/INDEX.md
  printf 'change\n' > "$TMP/s-mixed/features/INDEX.md"
  : > "$TMP/s-mixed/code.txt"
  stop_hook s-mixed
  check "stop hook: feature files plus other work block" blocks s-mixed
  repo s-sync .claude/template-version features/INDEX.md
  printf '3.11.0\n' > "$TMP/s-sync/.claude/template-version"
  printf 'change\n' > "$TMP/s-sync/features/INDEX.md"
  : > "$TMP/s-sync/code.txt"
  stop_hook s-sync
  check "stop hook: a changed stamp is a sync: a note, no block" notes s-sync "$SYNC_NOTE"
  check "stop hook: the sync note names update-conventions" says s-sync '/coding-kit:update-conventions'
  repo s-base features/INDEX.md
  put s-base/.claude/template-base/justfile.base 'x\n'
  stop_hook s-base
  check "stop hook: a new file in the snapshot is a sync" notes s-base "$SYNC_NOTE"

  # Sync mark (AC-3): counts in its own session until the next commit.
  repo s-mark features/INDEX.md
  : > "$TMP/s-mark/code.txt"
  sync_cmd s-mark mark-sync "$TMP/s-mark" s-1
  check "mark-sync: prints marked" cmd_is s-mark 0 marked
  check "mark-sync: the mark lies in the git directory" in_git_dir s-mark coding-kit-sync
  stop_hook s-mark
  check "stop hook: a mark of this session makes open work a sync" notes s-mark "$SYNC_NOTE"
  check "stop hook: mark-sync writes nothing into the work tree" untracked_is s-mark code.txt
  repo s-other features/INDEX.md
  : > "$TMP/s-other/code.txt"
  sync_cmd s-other mark-sync "$TMP/s-other" s-2
  stop_hook s-other
  check "stop hook: a mark of another session does not count" blocks s-other
  repo s-nosess features/INDEX.md
  : > "$TMP/s-nosess/code.txt"
  sync_cmd s-nosess mark-sync "$TMP/s-nosess" s-1
  stop_hook s-nosess '{"hook_event_name": "Stop", "background_tasks": []}'
  check "stop hook: a mark without a session in the input does not count" blocks s-nosess
  repo s-later features/INDEX.md
  sync_cmd s-later mark-sync "$TMP/s-later" s-1
  tgit "$TMP/s-later" commit -q --allow-empty -m sync
  : > "$TMP/s-later/code.txt"
  stop_hook s-later
  check "stop hook: a mark from before the last commit does not count" blocks s-later
  repo s-clear features/INDEX.md
  : > "$TMP/s-clear/code.txt"
  sync_cmd s-clear mark-sync "$TMP/s-clear" s-1
  sync_cmd s-clear clear-sync "$TMP/s-clear"
  check "clear-sync: prints cleared" cmd_is s-clear 0 cleared
  refute "clear-sync: the mark is gone" in_git_dir s-clear coding-kit-sync
  stop_hook s-clear
  check "stop hook: after clear-sync open work blocks again" blocks s-clear
  sync_cmd s-clear clear-sync "$TMP/s-clear"
  check "clear-sync: without a mark still cleared" cmd_is s-clear 0 cleared
  repo s-bad features/INDEX.md
  sync_cmd s-bad mark-sync "$TMP/s-bad" ''
  check "mark-sync: an empty session id fails" cmd_is s-bad 2 ''
  # The literal text a skill would pass if Claude Code did not fill it in.
  sync_cmd s-bad mark-sync "$TMP/s-bad" '${CLAUDE_SESSION_ID}'
  check "mark-sync: an unexpanded session id fails" cmd_is s-bad 2 ''
  refute "mark-sync: a refused id leaves no mark" in_git_dir s-bad coding-kit-sync
  sync_cmd s-bad mark-sync "$TMP/s-bad"
  check "mark-sync: a missing argument fails" cmd_is s-bad 2 ''
  mkdir -p "$TMP/s-nogit"
  sync_cmd s-nogit mark-sync "$TMP/s-nogit" s-1
  check "mark-sync: outside a git work tree fails" cmd_is s-nogit 1 ''
  sync_cmd s-nogit frobnicate
  check "stop hook: an unknown command fails" cmd_is s-nogit 2 ''

  # Once per state (AC-4): a stop with the state of the last output is silent.
  repo s-once features/INDEX.md code.txt
  printf 'one\n' > "$TMP/s-once/code.txt"
  stop_hook s-once
  check "stop hook: first stop with open work blocks" blocks s-once
  stop_hook s-once
  check "stop hook: the same state again: silent" silent s-once
  printf 'two\n' > "$TMP/s-once/code.txt"
  stop_hook s-once
  check "stop hook: a changed tracked file blocks again" blocks s-once
  stop_hook s-once
  check "stop hook: unchanged after that: silent" silent s-once
  : > "$TMP/s-once/new.txt"
  stop_hook s-once
  check "stop hook: a new file blocks again" blocks s-once
  printf 'content\n' > "$TMP/s-once/new.txt"
  stop_hook s-once
  check "stop hook: changed content of a new file blocks again" blocks s-once
  rm "$TMP/s-once/new.txt"
  stop_hook s-once
  check "stop hook: a removed new file blocks again" blocks s-once
  rm "$TMP/s-once/code.txt"
  stop_hook s-once
  check "stop hook: a deleted tracked file blocks again" blocks s-once
  sync_cmd s-once mark-sync "$TMP/s-once" s-1
  stop_hook s-once
  check "stop hook: a new mark changes the kind and gives its note" notes s-once "$SYNC_NOTE"
  stop_hook s-once
  check "stop hook: the same sync state again: silent" silent s-once

  # A new entry that cannot be read (a nested repository) does not hide the content of
  # the new files listed after it.
  repo s-nest features/INDEX.md
  mkdir -p "$TMP/s-nest/a-nested"
  git -C "$TMP/s-nest/a-nested" init -q
  : > "$TMP/s-nest/a-nested/inside.txt"
  printf 'one\n' > "$TMP/s-nest/z-new.txt"
  stop_hook s-nest
  check "stop hook: a nested repository and a new file: blocks" blocks s-nest
  printf 'two\n' > "$TMP/s-nest/z-new.txt"
  stop_hook s-nest
  check "stop hook: changed content after a nested repository blocks again" blocks s-nest

  # Without a writable git directory the hook cannot remember: every stop gives output.
  # Skipped where chmod does not take writes away (no file modes, or running as root).
  repo s-ro features/INDEX.md
  : > "$TMP/s-ro/code.txt"
  chmod a-w "$TMP/s-ro/.git"
  # touch, not ": >": dash ends the whole shell when the redirection of a special built-in
  # such as ":" fails.
  if ! touch "$TMP/s-ro/.git/probe" 2> /dev/null; then
    stop_hook s-ro
    check "stop hook: read-only git directory: blocks" blocks s-ro
    stop_hook s-ro
    check "stop hook: read-only git directory: blocks every time" blocks s-ro
  fi
  chmod u+w "$TMP/s-ro/.git"

  # Before the first commit (EC-1): compared with the empty tree.
  rm -rf "${TMP:?}/s-unborn"
  mkdir -p "$TMP/s-unborn/features"
  git -C "$TMP/s-unborn" init -q
  : > "$TMP/s-unborn/features/INDEX.md"
  stop_hook s-unborn
  check "stop hook: no commit yet, only feature files: docs" notes s-unborn "$DOCS_NOTE"
  : > "$TMP/s-unborn/code.txt"
  stop_hook s-unborn
  check "stop hook: no commit yet, other files: blocks" blocks s-unborn
  sync_cmd s-unborn mark-sync "$TMP/s-unborn" s-1
  check "mark-sync: works before the first commit" cmd_is s-unborn 0 marked
  check "mark-sync: before the first commit the mark says -" \
    whole_line "s-unborn/.git/coding-kit-sync" 's-1 -'
  stop_hook s-unborn
  check "stop hook: no commit yet, marked: sync" notes s-unborn "$SYNC_NOTE"
  # The empty tree in the hash format of the project, not of the folder the hook runs
  # in (the tests run inside the kit's SHA-1 repository). Skipped where git cannot
  # create a SHA-256 repository.
  rm -rf "${TMP:?}/s-sha256"
  mkdir -p "$TMP/s-sha256/features"
  if git -C "$TMP/s-sha256" init -q --object-format=sha256 > /dev/null 2>&1; then
    : > "$TMP/s-sha256/features/INDEX.md"
    stop_hook s-sha256
    check "stop hook: no commit yet in a SHA-256 repository: docs" notes s-sha256 "$DOCS_NOTE"
  fi

  # A worktree keeps state and mark in its own git directory (EC-4).
  repo s-main features/INDEX.md
  tgit "$TMP/s-main" worktree add "$TMP/s-wt" > /dev/null 2>&1
  : > "$TMP/s-main/code.txt"
  : > "$TMP/s-wt/code.txt"
  sync_cmd s-wt mark-sync "$TMP/s-wt" s-1
  check "mark-sync: in a worktree prints marked" cmd_is s-wt 0 marked
  check "mark-sync: the mark lies in the git directory of the worktree" \
    in_git_dir s-wt coding-kit-sync
  refute "mark-sync: the main work tree has no mark" in_git_dir s-main coding-kit-sync
  stop_hook s-wt
  check "stop hook: the marked worktree gets the sync note" notes s-wt "$SYNC_NOTE"
  stop_hook s-main
  check "stop hook: the main work tree still blocks" blocks s-main

  # The header of the former template, shortened to the part the hook looks for.
  OLD_COPY='# Globale House-Defaults — Claude Code\n\n> Gepflegt als Vorlage im coding-kit; auf neuen Rechnern richtet der Installer sie ein.\n\n## Sprache & Stil\n'

  mkdir -p "$TMP/h-none.cfg"
  hook h-none
  check "hook: no global rules, no CLAUDE.md: silent" silent h-none

  put h-own.cfg/CLAUDE.md '# My rules\n\n- Answer in English.\n'
  hook h-own
  check "hook: only a CLAUDE.md of the user's own: silent" silent h-own

  put h-old.cfg/CLAUDE.md "$OLD_COPY"
  hook h-old
  check "hook: old kit copy is reported" says h-old 'is a copy of the former kit template'
  check "hook: old kit copy names the command" says h-old '/coding-kit:update-conventions global'
  check "hook: the hint is SessionStart context JSON" context_json h-old

  check "hook setup: synced rules" synced h-sync 'CODING_KIT_EXPLAIN_LEVEL=junior'
  hook h-sync
  check "hook: rules equal to the last sync: silent" silent h-sync

  check "hook setup: synced rules, change declined" synced h-dec 'CODING_KIT_EXPLAIN_LEVEL=junior'
  edit_rules h-dec.cfg '{ sub(/Conventional Commits, englisch/, "Conventional Commits, deutsch"); print }'
  hook h-dec
  check "hook: a declined or local change is not reported again" silent h-dec

  # A kit zone deferred at the sync: the base stays the render, so nothing to report.
  check "hook setup: synced rules, a kit zone deferred" synced h-def 'CODING_KIT_EXPLAIN_LEVEL=junior'
  edit_rules h-def.cfg '$0 == "<!-- section:global-workflow -->" { skip = 1 } !skip { print } $0 == "<!-- /section:global-workflow -->" { skip = 0 }'
  check "hook setup: the zone deferred at the sync" \
    ts snapshot --snapshot "$TMP/h-def.data/global-base" --defer-zone global-workflow 'not yet' \
    "$TMP/h-def.cfg" "$TMP/h-def.render" "$G"
  hook h-def
  check "hook: a deferred kit zone is not reported" silent h-def
  # A kit change after the deferral is reported as before (EC-10).
  awk '{ sub(/Direkt und präzise\./, "Direkt."); print }' "$TMP/h-def.data/global-base/$G.base" \
    > "$TMP/h-def.base.tmp" && mv "$TMP/h-def.base.tmp" "$TMP/h-def.data/global-base/$G.base"
  hook h-def
  check "hook: a kit change next to a deferred zone is reported" says h-def 'changed since the last sync'

  # An older kit text in the base stands in for a kit update since the last sync.
  check "hook setup: synced rules, kit changed" synced h-kit 'CODING_KIT_EXPLAIN_LEVEL=junior'
  awk '{ sub(/Direkt und präzise\./, "Direkt."); print }' "$TMP/h-kit.data/global-base/$G.base" \
    > "$TMP/h-kit.base.tmp" && mv "$TMP/h-kit.base.tmp" "$TMP/h-kit.data/global-base/$G.base"
  hook h-kit
  check "hook: kit rules changed since the last sync are reported" says h-kit 'changed since the last sync'
  check "hook: the change hint is SessionStart context JSON" context_json h-kit

  check "hook setup: synced rules, value changed" synced h-val 'CODING_KIT_EXPLAIN_LEVEL=junior'
  printf '%s\n' 'CODING_KIT_EXPLAIN_LEVEL=senior' > "$TMP/h-val.cfg/coding-kit.env"
  hook h-val
  check "hook: a changed value is reported" says h-val 'changed since the last sync'

  check "hook setup: synced rules, base missing" synced h-nob 'CODING_KIT_EXPLAIN_LEVEL=junior'
  rm -rf "$TMP/h-nob.data"
  hook h-nob
  check "hook: rules without a base are reported" says h-nob 'changed since the last sync'

  check "hook setup: synced rules, broken config" synced h-bad 'CODING_KIT_EXPLAIN_LEVEL=junior'
  printf '%s\n' 'CODING_KIT_EXPLAIN_LEVEL="junior' > "$TMP/h-bad.cfg/coding-kit.env"
  hook h-bad
  check "hook: an unreadable personal config is reported" says h-bad 'cannot be read'

  put h-for.cfg/rules/coding-kit.md '# my own rules file\n'
  hook h-for
  check "hook: a rules file without the kit identifier: silent" silent h-for

  check "hook setup: synced rules next to an old copy" synced h-both 'CODING_KIT_EXPLAIN_LEVEL=junior'
  put h-both.cfg/CLAUDE.md "$OLD_COPY"
  hook h-both
  check "hook: old copy next to synced rules is still reported" says h-both 'is a copy of the former kit template'
  refute "hook: synced rules next to an old copy are not reported as changed" \
    says h-both 'changed since the last sync'
}
