# Dependency update cases for tests/template-sync/run.sh — sourced after sync.sh, uses its
# helpers (tgit). They test plugins/coding-kit/scripts/dependency-updates.sh: on github
# with a fake gh on PATH that answers from the state files in $TMP/dx-state and changes
# them as GitHub would, on azure with a local bare repository as origin, and on git.
# State files:
#   logged-out      present: gh auth status fails
#   repo            the repository gh repo view names (missing: no repository)
#   perms           admin and has_issues of the repository, tab-separated
#   dashboard       the issues the title search finds, as the script's --jq yields them:
#                   number, author, date, age in days, approvals — one per line
#   prs             the update pull requests: count, date of the latest, its age in days
#   onboarding      the number of the open onboarding pull request (empty: none)
#   alerts          on or off
#   alerts.lag      a number: so many reads after enabling the alerts still say off
#   secfix          enabled and paused of the security updates, tab-separated (missing:
#                   404, as when Dependabot is off)
#   open-alerts     the length of each page of open alerts, one per line
#   open-alerts.403 present: reading the alerts is refused
#   refuse          a text: a writing call whose arguments contain it fails with HTTP 422
#   stuck           a text: a writing call whose arguments contain it succeeds, changes
#                   nothing
#   fail            a text: any call whose arguments contain it fails with HTTP 500
# The fake logs each call in $DX_LOG. It does not run the jq programs of the script — the
# real runs against GitHub test those.

DX=$ROOT/plugins/coding-kit/scripts/dependency-updates.sh
DX_TAB=$(printf '\t')

# dx_reset — a repository with admin rights and issues, alerts on, security updates off,
# no open alert, no trace of Renovate.
dx_reset() {
  rm -rf "${TMP:?}/dx-state"
  mkdir -p "$TMP/dx-state"
  printf '%s\n' owner/repo > "$TMP/dx-state/repo"
  printf 'true\ttrue\n' > "$TMP/dx-state/perms"
  : > "$TMP/dx-state/dashboard"
  printf '0\t\t\n' > "$TMP/dx-state/prs"
  : > "$TMP/dx-state/onboarding"
  printf '%s\n' on > "$TMP/dx-state/alerts"
  printf 'false\tfalse\n' > "$TMP/dx-state/secfix"
  printf '%s\n' 0 > "$TMP/dx-state/open-alerts"
}

# dx_project LEVEL [HOST] — the project folder $TMP/dx-project with these answers (LEVEL
# "-" leaves DEPENDENCY_UPDATES out); a fresh git repository without a remote.
dx_project() {
  rm -rf "${TMP:?}/dx-project"
  mkdir -p "$TMP/dx-project/.claude"
  git -C "$TMP/dx-project" init -q
  printf 'MODULE=docs-only\nVISIBILITY=private\nHOST=%s\n' "${2:-github}" \
    > "$TMP/dx-project/.claude/template-answers"
  if [ "$1" != - ]; then
    printf 'DEPENDENCY_UPDATES=%s\n' "$1" >> "$TMP/dx-project/.claude/template-answers"
  fi
}

# dx_state FILE CONTENT — CONTENT (printf format) into the state file FILE.
dx_state() { printf "$2" > "$TMP/dx-state/$1"; }

# dx_dashboard NUMBER AUTHOR DAYS APPROVALS — the title search finds this issue (more
# calls append more); its date is 2026-12-01.
dx_dashboard() {
  printf '%s\t%s\t2026-12-01\t%s\t%s\n' "$1" "$2" "$3" "$4" >> "$TMP/dx-state/dashboard"
}

# dx_run NAME ARG… — runs the script; stdout in $TMP/NAME.out, stderr in $TMP/NAME.err,
# gh calls in $TMP/NAME.gh. Returns the script's exit code.
dx_run() {
  dx_name=$1
  shift
  : > "$TMP/$dx_name.gh"
  PATH=$TMP/dx-bin:$PATH DX_LOG=$TMP/$dx_name.gh DX_STATE=$TMP/dx-state \
    DEPENDENCY_UPDATES_RETRY_SECONDS=0 \
    $SH "$DX" "$@" > "$TMP/$dx_name.out" 2> "$TMP/$dx_name.err"
}

# dx_ends NAME CODE ARG… — the script ends with CODE.
dx_ends() {
  de_name=$1 de_code=$2
  shift 2
  dx_run "$de_name" "$@"
  [ $? -eq "$de_code" ]
}

# dx_has NAME FIELD… — the output of NAME has the line of these fields, tab-separated.
dx_has() {
  dh_file=$TMP/$1.out
  dh_line=$2
  shift 2
  for dh_field in "$@"; do
    dh_line="$dh_line$DX_TAB$dh_field"
  done
  grep -qxF -- "$dh_line" "$dh_file"
}

# dx_kinds NAME KINDS — the first fields of the output of NAME are KINDS, space-separated.
dx_kinds() {
  [ "$(cut -f 1 "$TMP/$1.out" | tr '\n' ' ')" = "$2 " ]
}

# dx_wrote NAME — gh got a writing call (a method other than GET) in run NAME.
dx_wrote() { grep -qE -- '--method (PUT|DELETE|POST|PATCH)' "$TMP/$1.gh"; }

# dx_calls NAME TEXT — the number of gh calls in run NAME that contain TEXT.
dx_calls() { grep -cF -- "$2" "$TMP/$1.gh"; }

dx_fake_gh() {
  mkdir -p "$TMP/dx-bin"
  cat > "$TMP/dx-bin/gh" << 'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$DX_LOG"
st=$DX_STATE

args=$*
case "$args" in
  *"$(cat "$st/fail" 2> /dev/null || echo '//never//')"*)
    echo 'gh: Server Error (HTTP 500)' >&2
    exit 1 ;;
esac

if [ "$1 $2" = "auth status" ]; then
  [ ! -f "$st/logged-out" ]
  exit
fi
if [ "$1 $2" = "repo view" ]; then
  if [ ! -f "$st/repo" ]; then
    echo 'gh: no git remotes found' >&2
    exit 1
  fi
  cat "$st/repo"
  exit 0
fi
[ "$1" = api ] || exit 3
shift

method=GET endpoint= query=
while [ $# -gt 0 ]; do
  case $1 in
    --method | -X) method=$2; shift 2 ;;
    -f)
      case $2 in q=*) query=${2#q=} ;; esac
      shift 2 ;;
    --jq) shift 2 ;;
    --paginate) shift ;;
    -*) exit 3 ;;
    *) endpoint=$1; shift ;;
  esac
done

# write — a writing call: refused (HTTP 422), stuck (no change) or done (status 0 and
# the caller changes the state).
write() {
  case "$args" in
    *"$(cat "$st/refuse" 2> /dev/null || echo '//never//')"*)
      echo 'gh: Validation Failed (HTTP 422)' >&2
      exit 1 ;;
    *"$(cat "$st/stuck" 2> /dev/null || echo '//never//')"*)
      exit 0 ;;
  esac
}

case "$method $endpoint" in
  'GET repos/owner/repo')
    cat "$st/perms" ;;
  'GET search/issues')
    case $query in
      *'in:title'*) cat "$st/dashboard" ;;
      *'-head:renovate/configure'*) cat "$st/prs" ;;
      *'head:renovate/configure'*) cat "$st/onboarding" ;;
      *) exit 3 ;;
    esac ;;
  'GET repos/owner/repo/vulnerability-alerts')
    # alerts.pending: the reads left that still say off after enabling them.
    lag=$(cat "$st/alerts.pending" 2> /dev/null) || lag=0
    if [ "$lag" -gt 0 ]; then
      printf '%s\n' "$((lag - 1))" > "$st/alerts.pending"
      echo 'gh: Not Found (HTTP 404)' >&2
      exit 1
    fi
    if [ "$(cat "$st/alerts")" != on ]; then
      echo 'gh: Not Found (HTTP 404)' >&2
      exit 1
    fi ;;
  'GET repos/owner/repo/automated-security-fixes')
    if [ ! -f "$st/secfix" ]; then
      echo 'gh: Not Found (HTTP 404)' >&2
      exit 1
    fi
    cat "$st/secfix" ;;
  'GET repos/owner/repo/dependabot/alerts?state=open&per_page=100')
    if [ -f "$st/open-alerts.403" ]; then
      echo 'gh: Resource not accessible by integration (HTTP 403)' >&2
      exit 1
    fi
    cat "$st/open-alerts" ;;
  'PUT repos/owner/repo/vulnerability-alerts')
    write
    if [ -f "$st/alerts.lag" ]; then cp "$st/alerts.lag" "$st/alerts.pending"; fi
    printf '%s\n' on > "$st/alerts" ;;
  'PUT repos/owner/repo/automated-security-fixes')
    write
    printf 'true\tfalse\n' > "$st/secfix" ;;
  'DELETE repos/owner/repo/automated-security-fixes')
    write
    printf 'false\tfalse\n' > "$st/secfix" ;;
  *)
    exit 3 ;;
esac
EOF
  chmod +x "$TMP/dx-bin/gh"
}

run_updates_cases() {
  dx_fake_gh

  # --- check on github --------------------------------------------------------------
  # Renovate runs with its dashboard: level all, everything as it should be.
  dx_reset
  dx_project all
  dx_dashboard 12 'renovate[bot]' 3 2
  check "updates: check with a dashboard succeeds" dx_ends dx-dash 0 check "$TMP/dx-project"
  check "updates: host from the answers" dx_has dx-dash host github answers
  check "updates: level from the answers" dx_has dx-dash level all answers
  check "updates: the repository" dx_has dx-dash repo owner/repo
  check "updates: active through the dashboard" dx_has dx-dash renovate dashboard 12 2026-12-01
  check "updates: no onboarding" dx_has dx-dash onboarding none
  check "updates: waiting approvals" dx_has dx-dash pending 2
  check "updates: issues on" dx_has dx-dash issues on
  check "updates: alerts on" dx_has dx-dash alerts on
  check "updates: no open alert" dx_has dx-dash open-alerts 0
  check "updates: security updates off" dx_has dx-dash security-updates off
  check "updates: all with Renovate running is ok" dx_has dx-dash result ok
  check "updates: lines in their order" dx_kinds dx-dash \
    'host level repo renovate onboarding pending issues alerts open-alerts security-updates result'
  refute "updates: check never writes" dx_wrote dx-dash
  check "updates: with a dashboard no pull request search" \
    test "$(dx_calls dx-dash -head:renovate/configure)" = 0

  # A dashboard unchanged for more than 30 days is stale (EC-5); one of someone else does
  # not count, the newest one of renovate[bot] does.
  dx_reset
  dx_project all
  dx_dashboard 7 octocat 0 0
  dx_dashboard 12 'renovate[bot]' 45 0
  dx_dashboard 3 'renovate[bot]' 90 0
  check "updates: check with an old dashboard succeeds" dx_ends dx-stale 0 check "$TMP/dx-project"
  check "updates: the first dashboard of renovate[bot], stale" \
    dx_has dx-stale renovate dashboard 12 2026-12-01 stale
  dx_reset
  dx_project all
  dx_dashboard 7 octocat 0 4
  check "updates: check with a foreign dashboard succeeds" dx_ends dx-foreign 0 check "$TMP/dx-project"
  check "updates: a foreign dashboard does not count" dx_has dx-foreign renovate inactive
  check "updates: a foreign dashboard has no approvals" dx_has dx-foreign pending -

  # No dashboard, but update pull requests: active through them, nothing to approve.
  dx_reset
  dx_project all
  dx_state prs '7\t2026-12-10\t6\n'
  check "updates: check with pull requests only succeeds" dx_ends dx-prs 0 check "$TMP/dx-project"
  check "updates: active through pull requests" dx_has dx-prs renovate prs 7 2026-12-10
  check "updates: no dashboard, no approvals" dx_has dx-prs pending -
  check "updates: pull requests count as running" dx_has dx-prs result ok
  dx_state prs '7\t2026-10-01\t76\n'
  check "updates: check with old pull requests succeeds" dx_ends dx-prs-old 0 check "$TMP/dx-project"
  check "updates: old pull requests are stale" dx_has dx-prs-old renovate prs 7 2026-10-01 stale
  check "updates: old pull requests are history, Renovate does not run" \
    dx_has dx-prs-old result mismatch renovate=inactive
  dx_project alerts
  check "updates: alerts with old pull requests succeeds" dx_ends dx-prs-old2 0 check "$TMP/dx-project"
  check "updates: old pull requests are no Renovate on another level" dx_has dx-prs-old2 result ok
  dx_project all
  dx_state secfix 'true\tfalse\n'
  check "updates: apply all with old pull requests succeeds" dx_ends dx-prs-old3 0 apply "$TMP/dx-project"
  refute "updates: old pull requests keep the security updates" dx_wrote dx-prs-old3

  # Neither: a renovate.json alone is no activity; an onboarding pull request is none
  # either.
  dx_reset
  dx_project all
  dx_state onboarding '5\n'
  check "updates: check without Renovate succeeds" dx_ends dx-none 0 check "$TMP/dx-project"
  check "updates: Renovate inactive" dx_has dx-none renovate inactive
  check "updates: the onboarding pull request is named" dx_has dx-none onboarding 5
  check "updates: all without Renovate is a mismatch" dx_has dx-none result mismatch renovate=inactive

  # Another level, but the Renovate app covers the repository (EC-6).
  dx_reset
  dx_project alerts
  dx_dashboard 12 'renovate[bot]' 1 0
  check "updates: alerts with Renovate running succeeds" dx_ends dx-ec6 0 check "$TMP/dx-project"
  check "updates: Renovate running on another level" dx_has dx-ec6 result mismatch renovate=active
  dx_reset
  dx_project none
  dx_state onboarding '5\n'
  check "updates: none with an onboarding pull request succeeds" \
    dx_ends dx-ec6b 0 check "$TMP/dx-project"
  check "updates: an onboarding pull request on another level" dx_has dx-ec6b result mismatch onboarding

  # Issues off (EC-2): no dashboard can exist, so no search for it.
  dx_reset
  dx_project all
  dx_state perms 'true\tfalse\n'
  dx_state prs '2\t2026-12-10\t6\n'
  check "updates: check with issues off succeeds" dx_ends dx-noissues 0 check "$TMP/dx-project"
  check "updates: issues off" dx_has dx-noissues issues off
  check "updates: issues off, active through pull requests" dx_has dx-noissues renovate prs 2 2026-12-10
  check "updates: issues off, no dashboard search" test "$(dx_calls dx-noissues in:title)" = 0

  # No admin rights (EC-3): the settings are unreadable and never asked for; Renovate
  # and the open alerts are read all the same.
  dx_reset
  dx_project security
  dx_state perms 'false\ttrue\n'
  dx_state open-alerts '3\n'
  check "updates: check without admin rights succeeds" dx_ends dx-noadmin 0 check "$TMP/dx-project"
  check "updates: alerts unreadable" dx_has dx-noadmin alerts unreadable
  check "updates: security updates unreadable" dx_has dx-noadmin security-updates unreadable
  check "updates: the open alerts all the same" dx_has dx-noadmin open-alerts 3
  check "updates: the settings are never asked for" \
    test "$(dx_calls dx-noadmin vulnerability-alerts)$(dx_calls dx-noadmin automated-security-fixes)" = 00
  check "updates: unreadable settings are no mismatch" dx_has dx-noadmin result ok
  : > "$TMP/dx-state/open-alerts.403"
  check "updates: refused open alerts succeed" dx_ends dx-noadmin2 0 check "$TMP/dx-project"
  check "updates: refused open alerts are unreadable" dx_has dx-noadmin2 open-alerts unreadable

  # The settings against the level.
  dx_reset
  dx_project security
  dx_state alerts 'off\n'
  rm "$TMP/dx-state/secfix"
  check "updates: security with everything off succeeds" dx_ends dx-sec-off 0 check "$TMP/dx-project"
  check "updates: alerts off" dx_has dx-sec-off alerts off
  check "updates: no open alerts to count with alerts off" dx_has dx-sec-off open-alerts -
  check "updates: alerts off, the alerts are never listed" \
    test "$(dx_calls dx-sec-off dependabot/alerts)" = 0
  check "updates: a 404 means security updates off" dx_has dx-sec-off security-updates off
  check "updates: security wants both on" \
    dx_has dx-sec-off result mismatch alerts=off,security-updates=off
  dx_reset
  dx_project security
  dx_state secfix 'true\ttrue\n'
  check "updates: paused security updates succeed" dx_ends dx-paused 0 check "$TMP/dx-project"
  check "updates: security updates paused" dx_has dx-paused security-updates paused
  check "updates: paused is no security level" dx_has dx-paused result mismatch security-updates=paused
  dx_reset
  dx_project alerts
  dx_state secfix 'true\tfalse\n'
  check "updates: alerts with security updates on succeeds" dx_ends dx-alerts 0 check "$TMP/dx-project"
  check "updates: alerts wants security updates off" dx_has dx-alerts result mismatch security-updates=on
  dx_reset
  dx_project alerts
  dx_state open-alerts '100\n37\n'
  check "updates: open alerts on two pages succeed" dx_ends dx-pages 0 check "$TMP/dx-project"
  check "updates: open alerts of all pages" dx_has dx-pages open-alerts 137
  check "updates: alerts as they should be" dx_has dx-pages result ok
  # all: security updates on while Renovate does not run are the transition (EC-4), once it
  # runs they are a mismatch.
  dx_reset
  dx_project all
  dx_state secfix 'true\tfalse\n'
  check "updates: all, not running, security updates on succeeds" dx_ends dx-ec4 0 check "$TMP/dx-project"
  check "updates: the transition is no mismatch of its own" dx_has dx-ec4 result mismatch renovate=inactive
  dx_dashboard 12 'renovate[bot]' 1 0
  check "updates: all, running, security updates on succeeds" dx_ends dx-ec4b 0 check "$TMP/dx-project"
  check "updates: once Renovate runs, security updates go" dx_has dx-ec4b result mismatch security-updates=on
  # none: the settings are not checked.
  dx_reset
  dx_project none
  dx_state alerts 'off\n'
  check "updates: none succeeds" dx_ends dx-lvnone 0 check "$TMP/dx-project"
  check "updates: none checks no setting" dx_has dx-lvnone result ok
  # Without the key the level is the default of the host.
  dx_reset
  dx_project -
  dx_dashboard 12 'renovate[bot]' 1 0
  check "updates: check without the key succeeds" dx_ends dx-default 0 check "$TMP/dx-project"
  check "updates: without the key the default" dx_has dx-default level all default

  # gh not logged in (EC-1): skipped, nothing but the login asked.
  dx_reset
  dx_project all
  : > "$TMP/dx-state/logged-out"
  check "updates: logged out succeeds" dx_ends dx-login 0 check "$TMP/dx-project"
  check "updates: logged out is skipped" dx_has dx-login result skipped gh-login
  check "updates: logged out, only the login is asked" \
    test "$(grep -cv '^auth status' "$TMP/dx-login.gh")" = 0

  # Failures end with 1 and a message, without a result.
  dx_reset
  dx_project all
  printf '%s\n' automated-security-fixes > "$TMP/dx-state/fail"
  check "updates: a failing gh ends with 1" dx_ends dx-fail 1 check "$TMP/dx-project"
  check "updates: the failure is named" err_mentions dx-fail "Server Error (HTTP 500)"
  refute "updates: no result after a failure" contains dx-fail.out result
  dx_reset
  dx_project all
  printf '%s\n' 'owner/repo/../x' > "$TMP/dx-state/repo"
  check "updates: an odd repository name ends with 1" dx_ends dx-odd 1 check "$TMP/dx-project"
  check "updates: an odd repository name reaches no API call" test "$(dx_calls dx-odd api)" = 0
  dx_reset
  dx_project all
  rm "$TMP/dx-state/repo"
  check "updates: no repository ends with 1" dx_ends dx-norepo 1 check "$TMP/dx-project"
  check "updates: no repository is named" err_mentions dx-norepo "no GitHub repository"
  dx_reset
  dx_project all
  dx_state prs 'many\t\t\n'
  check "updates: an unexpected count ends with 1" dx_ends dx-oddcount 1 check "$TMP/dx-project"
  dx_reset
  dx_project all
  dx_state perms 'yes\ttrue\n'
  check "updates: unexpected rights end with 1" dx_ends dx-oddperms 1 check "$TMP/dx-project"
  dx_reset
  dx_project security azure
  check "updates: a level the host does not offer ends with 1" dx_ends dx-badlevel 1 check "$TMP/dx-project"
  check "updates: the refusal of the answers is named" err_mentions dx-badlevel "not offered on HOST azure"

  # --answers: the answers in a stand-in file (a skill prepares them in <tmp> until
  # writing below .claude/ is approved).
  dx_reset
  dx_project all
  printf 'MODULE=docs-only\nVISIBILITY=private\nHOST=github\nDEPENDENCY_UPDATES=security\n' \
    > "$TMP/dx-standin.answers"
  check "updates: check with --answers succeeds" \
    dx_ends dx-standin 0 --answers "$TMP/dx-standin.answers" check "$TMP/dx-project"
  check "updates: --answers gives the level" dx_has dx-standin level security answers
  check "updates: --answers counts against the settings" \
    dx_has dx-standin result mismatch security-updates=off
  check "updates: apply with --answers succeeds" \
    dx_ends dx-standin2 0 --answers "$TMP/dx-standin.answers" apply "$TMP/dx-project"
  check "updates: apply with --answers sets the level of the stand-in" \
    dx_has dx-standin2 enabled security-updates
  check "updates: a missing stand-in ends with 1" \
    dx_ends dx-standin3 1 --answers "$TMP/dx-no-such.answers" check "$TMP/dx-project"
  check "updates: --answers without a file is a usage error" dx_ends dx-standin4 2 --answers

  # Wrong arguments: exit 2, gh never called.
  check "updates: no argument is a usage error" dx_ends dx-noargs 2
  check "updates: an unknown mode is a usage error" dx_ends dx-mode 2 fix "$TMP/dx-project"
  check "updates: a missing folder is a usage error" dx_ends dx-nodir 2 check "$TMP/dx-missing"
  check "updates: three arguments are a usage error" dx_ends dx-three 2 check "$TMP/dx-project" x
  refute "updates: a usage error never calls gh" grep -q . "$TMP/dx-mode.gh"

  # --- apply on github --------------------------------------------------------------
  # security from nothing: alerts first, then the security updates; read back ok.
  dx_reset
  dx_project security
  dx_state alerts 'off\n'
  rm "$TMP/dx-state/secfix"
  check "updates: apply security from nothing succeeds" dx_ends dx-apply 0 apply "$TMP/dx-project"
  check "updates: apply enables the alerts" dx_has dx-apply enabled alerts
  check "updates: apply enables the security updates" dx_has dx-apply enabled security-updates
  check "updates: apply reads back ok" dx_has dx-apply result ok
  check "updates: apply lines in their order" dx_kinds dx-apply \
    'host level repo enabled enabled renovate onboarding pending issues alerts open-alerts security-updates result'
  check "updates: the alerts before the security updates" eval \
    '[ "$(grep -n -- "--method PUT" "$TMP/dx-apply.gh" | cut -d/ -f4 | tr "\n" " ")" = "vulnerability-alerts automated-security-fixes " ]'
  check "updates: a second apply succeeds" dx_ends dx-again 0 apply "$TMP/dx-project"
  refute "updates: a second apply writes nothing" dx_wrote dx-again

  # alerts: security updates go.
  dx_reset
  dx_project alerts
  dx_state secfix 'true\ttrue\n'
  check "updates: apply alerts succeeds" dx_ends dx-apply-alerts 0 apply "$TMP/dx-project"
  check "updates: apply disables paused security updates" dx_has dx-apply-alerts disabled security-updates
  check "updates: apply alerts reads back ok" dx_has dx-apply-alerts result ok

  # all: the security updates stay while Renovate does not run (EC-4), go once it runs.
  dx_reset
  dx_project all
  dx_state secfix 'true\tfalse\n'
  check "updates: apply all without Renovate succeeds" dx_ends dx-apply-all 0 apply "$TMP/dx-project"
  refute "updates: apply all without Renovate keeps the security updates" dx_wrote dx-apply-all
  check "updates: Renovate itself stays the user's step" dx_has dx-apply-all result mismatch renovate=inactive
  dx_dashboard 12 'renovate[bot]' 1 0
  check "updates: apply all with Renovate succeeds" dx_ends dx-apply-all2 0 apply "$TMP/dx-project"
  check "updates: apply all with Renovate disables the security updates" \
    dx_has dx-apply-all2 disabled security-updates
  check "updates: apply all with Renovate reads back ok" dx_has dx-apply-all2 result ok

  # none changes nothing.
  dx_reset
  dx_project none
  dx_state alerts 'off\n'
  check "updates: apply none succeeds" dx_ends dx-apply-none 0 apply "$TMP/dx-project"
  refute "updates: apply none writes nothing" dx_wrote dx-apply-none

  # GitHub takes a change late: apply waits for it. Three late reads: without waiting,
  # apply would read the alerts off once more in its final read-back.
  dx_reset
  dx_project alerts
  dx_state alerts 'off\n'
  dx_state alerts.lag '3\n'
  check "updates: apply waits for a late change" dx_ends dx-late 0 apply "$TMP/dx-project"
  check "updates: the late change reads back ok" dx_has dx-late result ok

  # GitHub refuses, or takes a change without making it: exit 1, its message.
  dx_reset
  dx_project security
  printf '%s\n' automated-security-fixes > "$TMP/dx-state/refuse"
  check "updates: a refused change ends with 1" dx_ends dx-refused 1 apply "$TMP/dx-project"
  check "updates: GitHub's message is named" err_mentions dx-refused "Validation Failed (HTTP 422)"
  dx_reset
  dx_project security
  printf '%s\n' automated-security-fixes > "$TMP/dx-state/stuck"
  check "updates: a change that does not stick ends with 1" dx_ends dx-stuck 1 apply "$TMP/dx-project"
  check "updates: the remaining difference is named" err_mentions dx-stuck "security-updates=off"

  # No admin rights: nothing changed, exit 1.
  dx_reset
  dx_project security
  dx_state perms 'false\ttrue\n'
  check "updates: apply without admin rights ends with 1" dx_ends dx-apply-noadmin 1 apply "$TMP/dx-project"
  refute "updates: apply without admin rights writes nothing" dx_wrote dx-apply-noadmin
  check "updates: apply without admin rights says so" err_mentions dx-apply-noadmin "nothing changed"

  # --- azure and git: no gh -----------------------------------------------------------
  rm -rf "$TMP/dx-origin.git"
  git init -q --bare "$TMP/dx-origin.git"
  dx_reset
  dx_project all azure
  git -C "$TMP/dx-project" remote add origin "$TMP/dx-origin.git"
  check "updates: azure without renovate branches succeeds" dx_ends dx-az0 0 check "$TMP/dx-project"
  check "updates: azure without renovate branches is unknown" \
    dx_has dx-az0 renovate unknown no-branches
  check "updates: azure unknown is no mismatch" dx_has dx-az0 result unknown
  check "updates: azure lines in their order" dx_kinds dx-az0 'host level renovate result'
  check "updates: azure never calls gh" test "$(wc -l < "$TMP/dx-az0.gh" | tr -d ' ')" = 0
  tgit "$TMP/dx-project" commit -q --allow-empty -m init
  # A branch that only has renovate/ inside its name is none of Renovate's.
  tgit "$TMP/dx-project" push -q origin HEAD:refs/heads/main \
    HEAD:refs/heads/renovate/lock-file-maintenance HEAD:refs/heads/renovate/x \
    HEAD:refs/heads/chore/renovate/preset 2> /dev/null
  check "updates: azure with renovate branches succeeds" dx_ends dx-az1 0 check "$TMP/dx-project"
  check "updates: azure active through its branches" dx_has dx-az1 renovate branches 2
  check "updates: azure with branches is ok" dx_has dx-az1 result ok
  git -C "$TMP/dx-project" remote set-url origin "$TMP/dx-no-such.git"
  check "updates: azure with an unreachable origin succeeds" dx_ends dx-az2 0 check "$TMP/dx-project"
  check "updates: azure unreachable is unknown" dx_has dx-az2 renovate unknown unreachable
  git -C "$TMP/dx-project" remote remove origin
  check "updates: azure without origin succeeds" dx_ends dx-az3 0 check "$TMP/dx-project"
  check "updates: azure without origin is unknown" dx_has dx-az3 renovate unknown no-remote
  dx_project none azure
  check "updates: azure none succeeds" dx_ends dx-az4 0 check "$TMP/dx-project"
  check "updates: azure none is the level alone" dx_kinds dx-az4 'host level result'
  check "updates: azure none is ok" dx_has dx-az4 result ok
  check "updates: apply on azure ends with 1" dx_ends dx-az5 1 apply "$TMP/dx-project"
  check "updates: apply on azure never calls gh" test "$(wc -l < "$TMP/dx-az5.gh" | tr -d ' ')" = 0

  dx_project - git
  check "updates: git succeeds" dx_ends dx-git 0 check "$TMP/dx-project"
  check "updates: git is none" dx_has dx-git level none default
  check "updates: git is the level alone" dx_kinds dx-git 'host level result'
  check "updates: git is ok" dx_has dx-git result ok
  check "updates: git never calls gh" test "$(wc -l < "$TMP/dx-git.gh" | tr -d ' ')" = 0
}
