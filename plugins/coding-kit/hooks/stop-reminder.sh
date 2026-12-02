#!/usr/bin/env bash
# coding-kit stop hook: reminds about uncommitted work in a kit-managed project, so
# /step-done (checks, secrets scan, docs, commit question) is not forgotten — but only
# where step-done fits, and only once per state of the open changes.
#
#   stop-reminder.sh                            run as the Stop hook, input on stdin
#   stop-reminder.sh mark-sync DIR SESSION-ID   mark a running template sync in DIR
#   stop-reminder.sh clear-sync DIR             remove that mark
#
# Project detection — the hook fires ONLY when at least one of these exists:
#   - .claude/template-version (stamped by /new-project)
#   - features/INDEX.md (the feature index since coding-kit 2.0.0)
#   - PROGRESS.md containing a FEATURE-INDEX block (the format before 2.0.0, until the
#     project is migrated)
# In any other repository the hook stays completely silent.
#
# Open changes are tracked changes, staged changes and files git does not ignore, all
# against the last commit (before the first commit: against the empty tree). With open
# changes, in this order:
#   1. "stop_hook_active": true in the input — this stop was already blocked once by a
#      stop hook: silent, never block twice.
#   2. "background_tasks" in the input is not empty — Claude waits for its own background
#      work and is woken when it ends: silent, the next stop checks again.
#   3. The kind of the open changes:
#      sync — .claude/template-version or a file under .claude/template-base/ changed,
#             or a valid sync mark (below) exists;
#      docs — every changed path lies under features/ (a capture, a plan, a booking);
#      work — anything else.
#   4. Once per state: a stop whose fingerprint (the kind, the changed paths, the content
#      of the tracked changes and checksums of the new files) equals the one of the last
#      output is silent. When the fingerprint cannot be stored, every stop gives its
#      output.
#   5. Output: work blocks the stop with the step-done reminder; sync and docs let the
#      stop go through and show the user a note (systemMessage).
#
# Sync mark: /coding-kit:update-conventions runs mark-sync before it writes into a
# project and clear-sync at the end of its run. The mark holds the session id and the
# commit of that moment. It counts only for a stop of the same session while that commit
# is still HEAD, so a mark left behind by an aborted run never mutes the hook for good.
#
# Files, both in the git directory of the work tree (git rev-parse --absolute-git-dir),
# never in the work tree itself:
#   coding-kit-stop-hook   fingerprint of the last output
#   coding-kit-sync        sync mark, one line "SESSION-ID COMMIT" ("-" before the first
#                          commit)
#
# mark-sync prints "marked", clear-sync "cleared"; both exit 0. Exit 1 when DIR is not a
# git work tree or the mark cannot be written or removed, 2 for wrong arguments or a
# session id with anything but letters, digits, ".", "_" and "-" (an unexpanded
# ${CLAUDE_SESSION_ID} among them). As a hook the script always exits 0.
set -u

STATE_NAME=coding-kit-stop-hook
MARK_NAME=coding-kit-sync

# git_dir DIR — the absolute git directory of the work tree DIR; fails outside one.
git_dir() {
  git -C "$1" rev-parse --absolute-git-dir 2>/dev/null
}

# head_of DIR — the current commit, or "-" before the first one.
head_of() {
  git -C "$1" rev-parse --verify --quiet HEAD 2>/dev/null || echo -
}

usage() {
  printf 'usage: stop-reminder.sh [mark-sync DIR SESSION-ID | clear-sync DIR]\n' >&2
  exit 2
}

# --- commands for /coding-kit:update-conventions ----------------------------------
case ${1-} in
  mark-sync)
    [ $# -eq 3 ] || usage
    case $3 in
      '' | *[!a-zA-Z0-9._-]*)
        printf 'stop-reminder: invalid session id: %s\n' "$3" >&2
        exit 2 ;;
    esac
    if ! gd=$(git_dir "$2"); then
      printf 'stop-reminder: not a git work tree: %s\n' "$2" >&2
      exit 1
    fi
    printf '%s %s\n' "$3" "$(head_of "$2")" > "$gd/$MARK_NAME" || exit 1
    echo marked
    exit 0 ;;
  clear-sync)
    [ $# -eq 2 ] || usage
    if ! gd=$(git_dir "$2"); then
      printf 'stop-reminder: not a git work tree: %s\n' "$2" >&2
      exit 1
    fi
    rm -f "$gd/$MARK_NAME" || exit 1
    echo cleared
    exit 0 ;;
  '') ;;
  *) usage ;;
esac

# --- hook input ---------------------------------------------------------------------
# One line: the input may be pretty-printed. A field name inside a string value (e.g.
# Claude's last message) is written with \" there and never matches the patterns below.
INPUT=$(cat 2>/dev/null | tr -d '\r\n')

if printf '%s' "$INPUT" | grep -Eq '"stop_hook_active"[[:space:]]*:[[:space:]]*true'; then
  exit 0
fi
if printf '%s' "$INPUT" | grep -Eq '"background_tasks"[[:space:]]*:[[:space:]]*\[[[:space:]]*[^][:space:]]'; then
  exit 0
fi
SESSION=$(printf '%s' "$INPUT" |
  sed -n 's/.*"session_id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')

DIR="${CLAUDE_PROJECT_DIR:-$PWD}"

# --- project detection --------------------------------------------------------------
is_kit_project=false
if [ -f "$DIR/.claude/template-version" ] || [ -f "$DIR/features/INDEX.md" ]; then
  is_kit_project=true
elif [ -f "$DIR/PROGRESS.md" ] && grep -q "FEATURE-INDEX" "$DIR/PROGRESS.md" 2>/dev/null; then
  is_kit_project=true
fi
[ "$is_kit_project" = true ] || exit 0

# --- open changes -------------------------------------------------------------------
gd=$(git_dir "$DIR") || exit 0
top=$(git -C "$DIR" rev-parse --show-toplevel 2>/dev/null) || exit 0
head=$(head_of "$top")
if [ "$head" = - ]; then
  base=$(git -C "$top" hash-object -t tree --stdin < /dev/null) || exit 0
else
  base=$head
fi

# Paths relative to the top of the work tree, both sides of a rename. When git fails,
# "?" stands for an unknown change: it counts as open work.
if ! changed=$(git -C "$top" diff --name-only --no-renames "$base" 2>/dev/null &&
  git -C "$top" diff --cached --name-only --no-renames "$base" 2>/dev/null &&
  git -C "$top" ls-files --others --exclude-standard 2>/dev/null); then
  changed='?'
fi
[ -n "$changed" ] || exit 0

# --- kind -----------------------------------------------------------------------------
# mark_valid — a sync mark of this session whose commit is still HEAD.
mark_valid() {
  [ -n "$SESSION" ] && [ -f "$gd/$MARK_NAME" ] || return 1
  IFS=' ' read -r mv_session mv_head mv_rest < "$gd/$MARK_NAME" || return 1
  [ "$mv_session" = "$SESSION" ] && [ "$mv_head" = "$head" ]
}

# git puts a path with unusual characters in double quotes; its start still tells
# where it lies.
kind=docs
while IFS= read -r path; do
  [ -n "$path" ] || continue
  case $path in
    .claude/template-version | .claude/template-base/* | '".claude/template-base/'*)
      kind=sync
      break ;;
    features/* | '"features/'*) ;;
    *) kind=work ;;
  esac
done << EOF
$changed
EOF
if [ "$kind" != sync ] && mark_valid; then
  kind=sync
fi

# --- once per state ---------------------------------------------------------------
# The content of new files goes in as cksum lines (checksum, size, name): cksum goes on
# past an entry it cannot read, such as a nested repository or a dangling link, where
# git hash-object would stop and leave out every file after it.
fingerprint() {
  {
    printf '%s\n' "$kind"
    git -C "$top" status --porcelain=v1 --untracked-files=all -z
    git -C "$top" diff --binary --no-ext-diff --no-textconv --no-color "$base"
    git -C "$top" ls-files -z --others --exclude-standard |
      (cd "$top" && xargs -0 cksum --)
  } 2>/dev/null | git -C "$top" hash-object --stdin 2>/dev/null
}

state="$gd/$STATE_NAME"
fp=$(fingerprint)
if [ -n "$fp" ] && [ -f "$state" ] && [ "$(cat "$state" 2>/dev/null)" = "$fp" ]; then
  exit 0
fi
{ printf '%s\n' "$fp" > "$state"; } 2>/dev/null || true

# --- output -------------------------------------------------------------------------
# English on purpose: the output reaches arbitrary (often public/English) projects.
case $kind in
  work)
    cat << 'JSON'
{
  "decision": "block",
  "reason": "[coding-kit] Uncommitted changes in this project. If the current task is finished, run /coding-kit:step-done (checks, secrets scan, booking in the feature file, commit question). If work is still in progress, briefly tell the user this reminder was deferred and continue. Never commit without explicit user approval."
}
JSON
    ;;
  sync)
    cat << 'JSON'
{
  "systemMessage": "[coding-kit] Uncommitted changes from a template sync: /coding-kit:update-conventions asks for the commit at the end of its run."
}
JSON
    ;;
  docs)
    cat << 'JSON'
{
  "systemMessage": "[coding-kit] Only feature files changed (a capture, a plan or a booking): commit them as a docs commit or leave them; /coding-kit:step-done is not needed for them."
}
JSON
    ;;
esac
exit 0
