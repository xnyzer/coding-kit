#!/bin/sh
# Checks and sets up how the dependencies of a project are kept up to date: the level
# DEPENDENCY_UPDATES of its answers (template/MANIFEST.md § Answers, § Hosts) against what
# its git host does. new-project and update-conventions call it. The host and the level
# come from template-sync.sh updates, so the levels each host offers stay in one place.
#
#   sh dependency-updates.sh [--answers FILE] check PROJECT   reads only
#   sh dependency-updates.sh [--answers FILE] apply PROJECT   sets the Dependabot
#                                     settings of a GitHub repository to the level,
#                                     then reads back
#
# PROJECT is the folder of the project; --answers takes its answers from FILE instead of
# PROJECT/.claude/template-answers (a skill prepares them there until it may write below
# .claude/). Lines, fields separated by tabs:
#   host NAME SOURCE         as template-sync.sh updates names them; SOURCE answers,
#   level LEVEL SOURCE       remote or none for the host, answers or default for the level
# then on github (gh finds the repository from the remote of PROJECT):
#   repo OWNER/NAME
#   renovate dashboard NUMBER DATE [stale] | prs COUNT DATE [stale] | inactive
#       dashboard: an open issue "Dependency Dashboard" of renovate[bot], DATE its last
#       change; prs: no dashboard, but COUNT pull requests of renovate[bot] besides the
#       onboarding one, DATE the latest change; stale: more than 30 days ago. Renovate
#       runs with a dashboard, stale or not (it stays open while the app covers the
#       repository), and with pull requests that are not stale — older ones are history.
#   onboarding NUMBER | none          the open onboarding pull request (renovate/configure)
#   pending COUNT | -                 updates waiting for approval in the dashboard
#   issues on | off
#   alerts on | off | unreadable      unreadable: no admin rights, the setting is not asked
#   open-alerts COUNT | - | unreadable        -: the alerts are off
#   security-updates on | off | paused | unreadable
# on azure, with the level all (git ls-remote on origin, with the user's git credentials):
#   renovate branches COUNT | unknown no-branches | unknown no-remote | unknown unreachable
#       COUNT branches refs/heads/renovate/*; none proves nothing: updates that wait for
#       approval in the dashboard have no branch
# and last:
#   result ok | mismatch ASPECTS | unknown | skipped gh-login
#       ASPECTS, comma-separated: renovate=inactive (all, Renovate does not run);
#       renovate=active and onboarding (another level, but the Renovate app covers the
#       repository); alerts=off; security-updates=STATE — the level wants them off with
#       alerts, on with security, off with all once Renovate runs (before that they are
#       the transition, no mismatch). The settings count only where they are readable,
#       never with the level none. unknown: azure without renovate branches. skipped: gh
#       is not logged in, nothing else was asked.
# apply prints host, level and repo, a line per change — enabled alerts, enabled
# security-updates, disabled security-updates — and then the lines of check, read back.
# The level none changes nothing; whether the Renovate app covers the repository stays
# the user's choice. GitHub may take a change late: apply reads the settings up to five
# times, DEPENDENCY_UPDATES_RETRY_SECONDS (default 2) apart.
#
# GitHub's quirks: the two settings answer 404 when they are off and also without admin
# rights, so the rights come from the repository first; enabling the alerts may finish
# later (HTTP 202). JSON is read with `gh api --jq` (the jq built into gh, no further
# tool); on a failure gh prints "gh: MESSAGE (HTTP NNN)" on stderr, from which the status
# is read. git ls-remote asks nothing: no password prompt over HTTPS, ssh in batch mode
# unless the user set up an ssh command; it stops at Azure's TF401019 (no repository or
# no rights — Azure keeps the connection open) or after DEPENDENCY_UPDATES_SECONDS
# (default 60).
#
# Exit code: 0 when check could tell the state (unknown and skipped included) and when
# apply ends with the settings of the level; 1 when gh or the answers fail, GitHub
# answers what the script does not expect, or apply does not end with the settings of the
# level — also on a host other than github, without admin rights and without a gh login
# (nothing changed); 2 for wrong arguments. A git failure on azure is no error: it gives
# renovate unknown.

set -u

usage() {
  printf 'usage: sh dependency-updates.sh [--answers FILE] check|apply PROJECT\n' >&2
  exit 2
}

fail() {
  printf 'dependency-updates: %s\n' "$1" >&2
  exit 1
}

answers=
if [ "${1:-}" = --answers ]; then
  [ $# -ge 2 ] || usage
  answers=$2
  shift 2
fi
[ $# -eq 2 ] || usage
mode=$1
project=$2
case $mode in
  check | apply) ;;
  *) usage ;;
esac
[ -d "$project" ] || usage

tmp=$(mktemp -d "${TMPDIR:-/tmp}/dependency-updates.XXXXXX") ||
  fail "cannot create a temporary directory"
trap 'rm -rf "${tmp:?}"' EXIT

TAB=$(printf '\t')
here=$(cd "$(dirname "$0")" && pwd) || fail "cannot find the folder of the script"
# A dashboard or pull request last changed more than this many days ago is stale.
STALE_DAYS=30
retry_seconds=${DEPENDENCY_UPDATES_RETRY_SECONDS:-2}
git_seconds=${DEPENDENCY_UPDATES_SECONDS:-60}
case $retry_seconds$git_seconds in
  '' | *[!0-9]*) fail "DEPENDENCY_UPDATES_RETRY_SECONDS and DEPENDENCY_UPDATES_SECONDS are seconds" ;;
esac

# api ARG… — runs gh api ARG…; its output in $api_out. On a failure $api_status is the
# HTTP status gh names (empty when it names none) and $api_error its message.
api() {
  api_status=
  api_error=
  if api_out=$(gh api "$@" 2> "$tmp/err"); then
    return 0
  fi
  api_error=$(sed -n '1{s/^gh: //;p;}' "$tmp/err")
  api_status=$(sed -n 's/.*(HTTP \([0-9][0-9][0-9]\))$/\1/p' "$tmp/err" | tail -n 1)
  return 1
}

# whole VALUE WHAT — VALUE is a whole number, else the script stops.
whole() {
  case $1 in
    '' | *[!0-9]*) fail "unexpected $2 for $repo: $1" ;;
  esac
}

# day VALUE WHAT — VALUE is a date YYYY-MM-DD, else the script stops.
day() {
  case $1 in
    [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]) ;;
    *) fail "unexpected $2 for $repo: $1" ;;
  esac
}

# stale DAYS — a tab and "stale" when DAYS is more than STALE_DAYS.
stale() {
  if [ "$1" -gt "$STALE_DAYS" ]; then printf '\tstale'; fi
}

# search QUERY JQ [ARG…] — the issue search for QUERY in $repo, read through JQ, into
# $api_out; ARG… are more fields of the search.
search() {
  se_query=$1 se_jq=$2
  shift 2
  api -X GET search/issues -f "q=repo:$repo $se_query" "$@" --jq "$se_jq" ||
    fail "searching $repo failed: $api_error"
}

# age PATH — the jq for the age in whole days of the item at PATH (empty: the current
# one), never below 0: clocks differ a little.
age() {
  printf '([((now - (%s.updated_at | fromdateiso8601)) / 86400 | floor), 0] | max)' "$1"
}

# read_renovate — how Renovate shows itself in $repo: its line in $renovate_line,
# $running (yes or no), $pending and $onboarding.
read_renovate() {
  running=no
  renovate_line="renovate${TAB}inactive"
  rr_line=
  pending=-
  # Without issues no dashboard can exist. The newest one of renovate[bot] counts; an
  # issue of that title by someone else does not.
  if [ "$issues" = on ]; then
    search 'is:issue is:open in:title "Dependency Dashboard"' \
      ".items[] | [.number, .user.login, .updated_at[0:10], $(age ''),
        ((.body // \"\") | [scan(\"<!-- approve-branch=\")] | length)] | @tsv" \
      -f sort=updated -f per_page=100
    printf '%s\n' "$api_out" > "$tmp/dashboards"
    rr_line=$(awk -F '\t' '$2 == "renovate[bot]" { print; exit }' "$tmp/dashboards") ||
      fail "reading the dashboards of $repo failed"
    if [ -n "$rr_line" ]; then
      rr_number=$(printf '%s\n' "$rr_line" | cut -f 1)
      rr_date=$(printf '%s\n' "$rr_line" | cut -f 3)
      rr_days=$(printf '%s\n' "$rr_line" | cut -f 4)
      pending=$(printf '%s\n' "$rr_line" | cut -f 5)
      whole "$rr_number" "dashboard number"
      day "$rr_date" "dashboard date"
      whole "$rr_days" "dashboard age"
      whole "$pending" "number of approvals"
      running=yes
      renovate_line="renovate${TAB}dashboard${TAB}$rr_number${TAB}$rr_date$(stale "$rr_days")"
    fi
  fi
  if [ -z "$rr_line" ]; then
    search 'is:pr author:app/renovate -head:renovate/configure' \
      "[.total_count, ((.items[0].updated_at // \"\")[0:10]),
        (if .items[0] then $(age '.items[0]') else \"\" end)] | @tsv" \
      -f sort=updated -f per_page=1
    rr_count=$(printf '%s\n' "$api_out" | cut -f 1)
    whole "$rr_count" "number of pull requests"
    if [ "$rr_count" -gt 0 ]; then
      rr_date=$(printf '%s\n' "$api_out" | cut -f 2)
      rr_days=$(printf '%s\n' "$api_out" | cut -f 3)
      day "$rr_date" "pull request date"
      whole "$rr_days" "pull request age"
      # Pull requests count only while they are fresh: old ones are history.
      if [ "$rr_days" -le "$STALE_DAYS" ]; then running=yes; fi
      renovate_line="renovate${TAB}prs${TAB}$rr_count${TAB}$rr_date$(stale "$rr_days")"
    fi
  fi
  search 'is:pr is:open author:app/renovate head:renovate/configure' '.items[0].number // empty'
  onboarding=${api_out:-none}
  [ "$onboarding" = none ] || whole "$onboarding" "onboarding pull request"
}

# read_settings — the Dependabot settings of $repo: $alerts and $security, both
# unreadable without admin rights.
read_settings() {
  if [ "$admin" != true ]; then
    alerts=unreadable
    security=unreadable
    return 0
  fi
  if api "repos/$repo/vulnerability-alerts"; then
    alerts=on
  elif [ "$api_status" = 404 ]; then
    alerts=off
  else
    fail "reading the alerts of $repo failed: $api_error"
  fi
  if api "repos/$repo/automated-security-fixes" --jq '[.enabled, .paused] | @tsv'; then
    case $api_out in
      "true${TAB}false") security=on ;;
      "true${TAB}true") security=paused ;;
      "false${TAB}false" | "false${TAB}true") security=off ;;
      *) fail "unexpected answer about the security updates of $repo: $api_out" ;;
    esac
  elif [ "$api_status" = 404 ]; then
    security=off
  else
    fail "reading the security updates of $repo failed: $api_error"
  fi
}

# read_open_alerts — the number of open alerts of $repo in $open_alerts, summed over
# the pages; - while the alerts are off.
read_open_alerts() {
  if [ "$alerts" = off ]; then
    open_alerts=-
    return 0
  fi
  if api --paginate "repos/$repo/dependabot/alerts?state=open&per_page=100" --jq length; then
    open_alerts=$(printf '%s\n' "$api_out" |
      awk '/^[0-9]+$/ { n += $1; next } NF { bad = 1 } END { if (bad) exit 1; print n + 0 }') ||
      fail "unexpected answer about the open alerts of $repo"
  elif [ "$api_status" = 403 ] || [ "$api_status" = 404 ]; then
    open_alerts=unreadable
  else
    fail "reading the open alerts of $repo failed: $api_error"
  fi
}

# want_security — what the level wants of the security updates: on, off, or - (no
# matter: the level none, and all while Renovate does not run).
want_security() {
  case $level in
    alerts) printf 'off\n' ;;
    security) printf 'on\n' ;;
    all) if [ "$running" = no ]; then printf -- '-\n'; else printf 'off\n'; fi ;;
    *) printf -- '-\n' ;;
  esac
}

# settings_aspects — the readable Dependabot settings that differ from the level,
# comma-separated; empty when none does. The level none checks no setting.
settings_aspects() {
  sa_out=
  if [ "$level" != none ] && [ "$alerts" = off ]; then sa_out=alerts=off; fi
  sa_want=$(want_security)
  if [ "$security" != unreadable ] && [ "$sa_want" != - ] && [ "$security" != "$sa_want" ]; then
    sa_out="${sa_out:+$sa_out,}security-updates=$security"
  fi
  printf '%s\n' "$sa_out"
}

# aspects — everything that differs from the level, comma-separated.
aspects() {
  as_out=
  if [ "$level" = all ]; then
    [ "$running" = yes ] || as_out=renovate=inactive
  else
    [ "$running" = no ] || as_out=renovate=active
    [ "$onboarding" = none ] || as_out="${as_out:+$as_out,}onboarding"
  fi
  as_settings=$(settings_aspects)
  [ -z "$as_settings" ] || as_out="${as_out:+$as_out,}$as_settings"
  printf '%s\n' "$as_out"
}

# inspect — reads everything of $repo; its lines (after repo) into $tmp/lines; $admin.
inspect() {
  api "repos/$repo" --jq '[.permissions.admin, .has_issues] | @tsv' ||
    fail "reading $repo failed: $api_error"
  case $api_out in
    "true${TAB}true" | "true${TAB}false" | "false${TAB}true" | "false${TAB}false") ;;
    *) fail "unexpected answer about the rights on $repo: $api_out" ;;
  esac
  admin=${api_out%%"$TAB"*}
  if [ "${api_out#*"$TAB"}" = true ]; then issues=on; else issues=off; fi
  read_renovate
  read_settings
  read_open_alerts
  in_aspects=$(aspects)
  {
    printf '%s\n' "$renovate_line"
    printf 'onboarding\t%s\n' "$onboarding"
    printf 'pending\t%s\n' "$pending"
    printf 'issues\t%s\n' "$issues"
    printf 'alerts\t%s\n' "$alerts"
    printf 'open-alerts\t%s\n' "$open_alerts"
    printf 'security-updates\t%s\n' "$security"
    if [ -z "$in_aspects" ]; then
      printf 'result\tok\n'
    else
      printf 'result\tmismatch\t%s\n' "$in_aspects"
    fi
  } > "$tmp/lines"
}

# settle WHAT — reads the settings again until the alerts are on (WHAT alerts) or no
# setting differs from the level (WHAT settings), at most five times.
settle() {
  se_try=1
  while :; do
    read_settings
    case $1 in
      alerts) [ "$alerts" != on ] || return 0 ;;
      *) [ -n "$(settings_aspects)" ] || return 0 ;;
    esac
    [ "$se_try" -lt 5 ] || return 0
    se_try=$((se_try + 1))
    sleep "$retry_seconds"
  done
}

# github — check or apply on GitHub.
github() {
  if ! gh auth status --hostname github.com > /dev/null 2>&1; then
    [ "$mode" = check ] || fail "gh is not logged in (gh auth login); nothing changed"
    printf 'result\tskipped\tgh-login\n'
    return 0
  fi
  repo=$(cd "$project" && gh repo view --json nameWithOwner --jq .nameWithOwner 2> "$tmp/err") ||
    fail "no GitHub repository for $project: $(sed -n 1p "$tmp/err")"
  # Owner and name only, one line: the name goes into every API path and search.
  if ! printf '%s\n' "$repo" |
    awk '!/^[A-Za-z0-9._-]+\/[A-Za-z0-9._-]+$/ { bad = 1 } END { exit bad || NR != 1 }'; then
    fail "unexpected repository name: $repo"
  fi
  printf 'repo\t%s\n' "$repo"
  inspect
  if [ "$mode" = check ] || [ "$level" = none ]; then
    cat "$tmp/lines"
    return 0
  fi
  if [ "$admin" != true ]; then
    cat "$tmp/lines"
    fail "no admin rights on $repo: the Dependabot settings cannot be set; nothing changed"
  fi
  # The alerts first: the security updates need them.
  if [ "$alerts" != on ]; then
    api --method PUT "repos/$repo/vulnerability-alerts" ||
      fail "enabling the alerts of $repo failed: $api_error"
    printf 'enabled\talerts\n'
    settle alerts
  fi
  gh_want=$(want_security)
  if [ "$gh_want" = on ] && [ "$security" != on ]; then
    api --method PUT "repos/$repo/automated-security-fixes" ||
      fail "enabling the security updates of $repo failed: $api_error"
    printf 'enabled\tsecurity-updates\n'
  elif [ "$gh_want" = off ] && [ "$security" != off ]; then
    api --method DELETE "repos/$repo/automated-security-fixes" ||
      fail "disabling the security updates of $repo failed: $api_error"
    printf 'disabled\tsecurity-updates\n'
  fi
  settle settings
  inspect
  cat "$tmp/lines"
  gh_left=$(settings_aspects)
  [ -z "$gh_left" ] || fail "the Dependabot settings of $repo still differ after apply: $gh_left"
}

# renovate_branches — the number of branches renovate/ on origin of $project in
# $branches; status 1 when origin cannot be read.
renovate_branches() {
  (
    GIT_TERMINAL_PROMPT=0
    GIT_ALLOW_PROTOCOL=ssh:https:http:git:file
    export GIT_TERMINAL_PROMPT GIT_ALLOW_PROTOCOL
    if [ -z "${GIT_SSH_COMMAND:-}" ] && [ -z "${GIT_SSH:-}" ] \
      && ! git -C "$project" config --get core.sshCommand > /dev/null 2>&1; then
      GIT_SSH_COMMAND='ssh -o BatchMode=yes -o ConnectTimeout=20'
      export GIT_SSH_COMMAND
    fi
    exec git -C "$project" ls-remote --heads origin 'refs/heads/renovate/*'
  ) > "$tmp/refs" 2> "$tmp/git-err" < /dev/null &
  rb_pid=$!
  rb_waited=0
  # With SIGKILL, because on SIGTERM git still waits for its ssh.
  while kill -0 "$rb_pid" 2> /dev/null; do
    if grep -q TF401019 "$tmp/git-err" || [ "$rb_waited" -ge "$git_seconds" ]; then
      kill -9 "$rb_pid" 2> /dev/null || true
      break
    fi
    sleep 1
    rb_waited=$((rb_waited + 1))
  done
  wait "$rb_pid" 2> /dev/null || return 1
  branches=$(wc -l < "$tmp/refs" | tr -d ' ')
}

# azure — check on Azure DevOps: Renovate runs there when origin has its branches.
azure() {
  [ "$mode" = check ] ||
    fail "apply sets the Dependabot settings of a GitHub repository; azure has none — nothing changed"
  if [ "$level" != all ]; then
    printf 'result\tok\n'
    return 0
  fi
  if ! git -C "$project" remote get-url origin > /dev/null 2>&1; then
    printf 'renovate\tunknown\tno-remote\n'
  elif ! renovate_branches; then
    printf 'renovate\tunknown\tunreachable\n'
  elif [ "$branches" -gt 0 ]; then
    printf 'renovate\tbranches\t%s\n' "$branches"
    printf 'result\tok\n'
    return 0
  else
    printf 'renovate\tunknown\tno-branches\n'
  fi
  printf 'result\tunknown\n'
}

if [ -n "$answers" ]; then
  sh "$here/template-sync.sh" updates --answers "$answers" "$project" > "$tmp/level" 2> "$tmp/err"
else
  sh "$here/template-sync.sh" updates "$project" > "$tmp/level" 2> "$tmp/err"
fi || fail "$(sed -n '1{s/^template-sync: //;p;}' "$tmp/err")"
host=$(awk -F '\t' '$1 == "host" { print $2 }' "$tmp/level")
level=$(awk -F '\t' '$1 == "level" { print $2 }' "$tmp/level")
[ -n "$host" ] && [ -n "$level" ] || fail "template-sync.sh updates named no host or level"
cat "$tmp/level"

case $host in
  github) github ;;
  azure) azure ;;
  *)
    # Every other host offers the level none only: nothing to check or set up.
    [ "$mode" = check ] ||
      fail "apply sets the Dependabot settings of a GitHub repository; $host has none — nothing changed"
    printf 'result\tok\n' ;;
esac
