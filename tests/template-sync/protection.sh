# Repo protection cases for tests/template-sync/run.sh — sourced, uses its helpers. They
# test plugins/coding-kit/scripts/repo-protection.sh with a fake gh on PATH that answers
# from the state files in $TMP/rp-state and changes them as GitHub would:
#   repo           the repository gh repo view names (missing: no repository)
#   list           the rulesets: id, name, source type per line, tab-separated
#   list.403       present: reading the rulesets is refused as on GitHub Free
#   ruleset-ID     the compared fields of ruleset ID, as the script's --jq yields them
#   immutable      enabled and enforced_by_owner, tab-separated
#   immutable.404  present: the immutable-releases endpoint answers 404
#   immutable.stuck present: enabling immutable releases succeeds but changes nothing
#   fail           a text: a call whose arguments contain it fails with HTTP 500
#   next-id        the id of the next ruleset created
# It logs each call in $RP_LOG and appends each body it gets to $RP_STATE/bodies. The fake
# does not run the jq programs of the script — the kit repo tests those against GitHub.

RP=$ROOT/plugins/coding-kit/scripts/repo-protection.sh

RP_TAB=$(printf '\t')

# rp_fields TARGET ENFORCEMENT BYPASS-COUNT CURRENT-BYPASS INCLUDE EXCLUDE RULES — the
# compared fields of a ruleset as one tab-separated line.
rp_fields() { printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$@"; }

# The compared fields of the kit's rulesets in their target state.
RP_BRANCH_ACTIVE=$(rp_fields branch active 0 never '~DEFAULT_BRANCH' '' deletion,non_fast_forward)
RP_TAGS_ACTIVE=$(rp_fields tag active 0 never 'refs/tags/v*' '' deletion,update)

# rp_reset — a repository without rulesets and with immutable releases disabled.
rp_reset() {
  rm -rf "${TMP:?}/rp-state"
  mkdir -p "$TMP/rp-state" "$TMP/rp-project"
  printf '%s\n' owner/repo > "$TMP/rp-state/repo"
  : > "$TMP/rp-state/list"
  printf 'false\tfalse\n' > "$TMP/rp-state/immutable"
  printf '%s\n' 10 > "$TMP/rp-state/next-id"
}

# rp_ruleset ID NAME SOURCE FIELDS — a ruleset in the repository.
rp_ruleset() {
  printf '%s\t%s\t%s\n' "$1" "$2" "$3" >> "$TMP/rp-state/list"
  printf '%s\n' "$4" > "$TMP/rp-state/ruleset-$1"
}

# rp_protected — both rulesets of the kit active, immutable releases enabled.
rp_protected() {
  rp_reset
  rp_ruleset 1 coding-kit-default-branch Repository "$RP_BRANCH_ACTIVE"
  rp_ruleset 2 coding-kit-release-tags Repository "$RP_TAGS_ACTIVE"
  printf 'true\tfalse\n' > "$TMP/rp-state/immutable"
}

# rp_run NAME ARG… — runs the script; stdout in $TMP/NAME.out, stderr in $TMP/NAME.err,
# gh calls in $TMP/NAME.gh. Returns the script's exit code.
rp_run() {
  rp_name=$1
  shift
  : > "$TMP/$rp_name.gh"
  PATH=$TMP/rp-bin:$PATH RP_LOG=$TMP/$rp_name.gh RP_STATE=$TMP/rp-state \
    $SH "$RP" "$@" > "$TMP/$rp_name.out" 2> "$TMP/$rp_name.err"
}

# rp_ends NAME CODE ARG… — the script ends with CODE.
rp_ends() {
  re_name=$1 re_code=$2
  shift 2
  rp_run "$re_name" "$@"
  [ $? -eq "$re_code" ]
}

# rp_has NAME FIELD… — the output of NAME has the line of these fields, tab-separated.
rp_has() {
  rh_file=$TMP/$1.out
  rh_line=$2
  shift 2
  for rh_field in "$@"; do
    rh_line="$rh_line$RP_TAB$rh_field"
  done
  grep -qxF -- "$rh_line" "$rh_file"
}

# rp_ends_failing_awk TEXT NAME CODE ARG… — like rp_ends, but with an awk in front of
# PATH that fails whenever its arguments contain TEXT and runs the awk of this pass
# otherwise, so one awk program of the script can be made to fail. TEXT goes into a
# shell `case` pattern as it is: plain letters, digits and `=` only.
rp_ends_failing_awk() {
  ra_text=$1
  shift
  ra_real=$(command -v awk)
  mkdir -p "$TMP/rp-awk"
  {
    printf '#!/bin/sh\n'
    printf 'case "$*" in\n'
    printf '  *%s*) echo "awk: failure for the test" >&2; exit 2 ;;\n' "$ra_text"
    printf 'esac\n'
    printf 'exec "%s" "$@"\n' "$ra_real"
  } > "$TMP/rp-awk/awk"
  chmod +x "$TMP/rp-awk/awk"
  ra_path=$PATH
  PATH=$TMP/rp-awk:$PATH
  rp_ends "$@"
  ra_status=$?
  PATH=$ra_path
  return "$ra_status"
}

# rp_wrote NAME — gh got a writing call (a method other than GET) in run NAME.
rp_wrote() { grep -q -- '--method' "$TMP/$1.gh"; }

# rp_calls NAME TEXT — the number of gh calls in run NAME that contain TEXT.
rp_calls() { grep -cF -- "$2" "$TMP/$1.gh"; }

rp_fake_gh() {
  mkdir -p "$TMP/rp-bin"
  cat > "$TMP/rp-bin/gh" << 'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$RP_LOG"
st=$RP_STATE

fail_on=$(cat "$st/fail" 2> /dev/null) || fail_on=
if [ -n "$fail_on" ]; then
  case "$*" in
    *"$fail_on"*)
      echo 'gh: Server Error (HTTP 500)' >&2
      exit 1 ;;
  esac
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

method=GET endpoint= input=
while [ $# -gt 0 ]; do
  case $1 in
    --method) method=$2; shift 2 ;;
    --input) input=$2; shift 2 ;;
    --jq) shift 2 ;;
    --paginate) shift ;;
    -*) exit 3 ;;
    *) endpoint=$1; shift ;;
  esac
done

# fields — the compared fields of the ruleset in the body $input.
fields() {
  f_value() { sed -n "s/.*\"$1\": \"\([^\"]*\)\".*/\1/p" "$input" | head -n 1; }
  if grep -q '"bypass_actors": \[\]' "$input"; then
    f_count=0 f_current=never
  else
    f_count=1 f_current=always
  fi
  f_include=$(sed -n 's/.*"include": \["\([^"]*\)"\].*/\1/p' "$input")
  f_rules=$(grep -o '"type": "[a-z_]*"' "$input" | sed 's/.*: "\(.*\)"/\1/' | sort |
    paste -s -d , -)
  printf '%s\t%s\t%s\t%s\t%s\t\t%s\n' "$(f_value target)" "$(f_value enforcement)" \
    "$f_count" "$f_current" "$f_include" "$f_rules"
}

path=${endpoint#repos/owner/repo/}
case "$method $path" in
  'GET rulesets')
    if [ -f "$st/list.403" ]; then
      echo '{"message":"Upgrade to GitHub Pro or make this repository public to enable this feature.","status":"403"}'
      echo 'gh: Upgrade to GitHub Pro or make this repository public to enable this feature. (HTTP 403)' >&2
      exit 1
    fi
    cat "$st/list" ;;
  'GET rulesets/'*)
    cat "$st/ruleset-${path#rulesets/}" ;;
  'GET immutable-releases')
    if [ -f "$st/immutable.404" ]; then
      echo 'gh: Not Found (HTTP 404)' >&2
      exit 1
    fi
    cat "$st/immutable" ;;
  'POST rulesets')
    cat "$input" >> "$st/bodies"
    id=$(cat "$st/next-id")
    printf '%s\n' "$((id + 1))" > "$st/next-id"
    name=$(sed -n 's/.*"name": "\([^"]*\)".*/\1/p' "$input")
    printf '%s\t%s\tRepository\n' "$id" "$name" >> "$st/list"
    fields > "$st/ruleset-$id" ;;
  'PUT rulesets/'*)
    cat "$input" >> "$st/bodies"
    fields > "$st/ruleset-${path#rulesets/}" ;;
  'PUT immutable-releases')
    # immutable.stuck: the call succeeds, but nothing changes.
    [ -f "$st/immutable.stuck" ] && exit 0
    rm -f "$st/immutable.404"
    printf 'true\tfalse\n' > "$st/immutable" ;;
  *)
    exit 3 ;;
esac
EOF
  chmod +x "$TMP/rp-bin/gh"
}

run_protection_cases() {
  rp_fake_gh

  # check — nothing set up: both rulesets missing, immutable releases disabled.
  rp_reset
  check "protection: check succeeds without protection" rp_ends rp-none 0 check "$TMP/rp-project"
  check "protection: check names the repository" rp_has rp-none repo owner/repo
  check "protection: missing branch ruleset" rp_has rp-none ruleset coding-kit-default-branch missing
  check "protection: missing tags ruleset" rp_has rp-none ruleset coding-kit-release-tags missing
  check "protection: immutable releases disabled" rp_has rp-none immutable-releases disabled
  check "protection: summary missing" rp_has rp-none protection missing
  refute "protection: check without protection never writes" rp_wrote rp-none

  # check — everything in its target state.
  rp_protected
  check "protection: check succeeds when protected" rp_ends rp-active 0 check "$TMP/rp-project"
  check "protection: active branch ruleset" rp_has rp-active ruleset coding-kit-default-branch active
  check "protection: active tags ruleset" rp_has rp-active ruleset coding-kit-release-tags active
  check "protection: immutable releases enabled" rp_has rp-active immutable-releases enabled
  check "protection: summary active" rp_has rp-active protection active
  check "protection: lines in their order" eval '[ "$(cut -f 1 "$TMP/rp-active.out" | tr "\n" " ")" = "repo ruleset ruleset immutable-releases protection " ]'

  # check — a ruleset turned off with a bypass, one with the wrong pattern and rules.
  rp_reset
  rp_ruleset 1 coding-kit-default-branch Repository \
    "$(rp_fields branch disabled 1 always '~DEFAULT_BRANCH' '' deletion,non_fast_forward)"
  rp_ruleset 2 coding-kit-release-tags Repository \
    "$(rp_fields tag active 0 never 'refs/tags/*' '' deletion)"
  check "protection: check succeeds when rulesets differ" rp_ends rp-differs 0 check "$TMP/rp-project"
  check "protection: disabled ruleset with bypass differs" \
    rp_has rp-differs ruleset coding-kit-default-branch differs enforcement=disabled,bypass
  check "protection: wrong pattern and rules differ" \
    rp_has rp-differs ruleset coding-kit-release-tags differs conditions,rules
  check "protection: summary partial" rp_has rp-differs protection partial
  refute "protection: check of differing rulesets never writes" rp_wrote rp-differs

  # check — rulesets the kit does not own: listed, never read in detail.
  rp_protected
  rp_ruleset 3 my-own-rules Repository "$(rp_fields branch active 1 always main '' pull_request)"
  rp_ruleset 4 coding-kit-release-tags Organization "$RP_TAGS_ACTIVE"
  check "protection: check with other rulesets succeeds" rp_ends rp-others 0 check "$TMP/rp-project"
  check "protection: own ruleset of the project is listed" rp_has rp-others other my-own-rules Repository
  check "protection: organization ruleset is listed" \
    rp_has rp-others other coding-kit-release-tags Organization
  check "protection: other rulesets do not change the summary" rp_has rp-others protection active
  check "protection: other rulesets are never read" eval '[ "$(rp_calls rp-others rulesets/3)$(rp_calls rp-others rulesets/4)" = 00 ]'

  # check — the organization's rulesets do not stand in for the kit's.
  rp_reset
  rp_ruleset 4 coding-kit-release-tags Organization "$RP_TAGS_ACTIVE"
  check "protection: check with an organization ruleset only" rp_ends rp-org 0 check "$TMP/rp-project"
  check "protection: organization ruleset is not the kit's" \
    rp_has rp-org ruleset coding-kit-release-tags missing

  # check — immutable releases: 404 means disabled, enforced by the owner counts as on.
  rp_protected
  rm "$TMP/rp-state/immutable"
  : > "$TMP/rp-state/immutable.404"
  check "protection: check with 404 for immutable releases" rp_ends rp-404 0 check "$TMP/rp-project"
  check "protection: 404 means disabled" rp_has rp-404 immutable-releases disabled
  check "protection: summary partial without immutable releases" rp_has rp-404 protection partial
  rp_protected
  printf 'true\ttrue\n' > "$TMP/rp-state/immutable"
  check "protection: check with enforced immutable releases" rp_ends rp-enforced 0 check "$TMP/rp-project"
  check "protection: enforced by the owner" rp_has rp-enforced immutable-releases enforced
  check "protection: enforced counts as on" rp_has rp-enforced protection active
  rp_protected
  printf 'true\t\n' > "$TMP/rp-state/immutable"
  check "protection: unexpected answer about immutable releases ends with 1" \
    rp_ends rp-oddimm 1 check "$TMP/rp-project"
  check "protection: unexpected answer is named" err_mentions rp-oddimm "unexpected answer"
  rp_reset
  : > "$TMP/rp-state/immutable"
  check "protection: apply on an empty answer ends with 1" rp_ends rp-emptyimm 1 apply "$TMP/rp-project"
  refute "protection: apply on an empty answer writes nothing" rp_wrote rp-emptyimm

  # check — GitHub Free, private: unavailable with GitHub's message, nothing else read.
  rp_reset
  : > "$TMP/rp-state/list.403"
  check "protection: check succeeds when unavailable" rp_ends rp-403 0 check "$TMP/rp-project"
  check "protection: unavailable with GitHub's message" rp_has rp-403 protection unavailable \
    'Upgrade to GitHub Pro or make this repository public to enable this feature. (HTTP 403)'
  check "protection: unavailable right after repo" eval '[ "$(wc -l < "$TMP/rp-403.out" | tr -d " ")" = 2 ]'
  check "protection: unavailable reads nothing else" eval '[ "$(rp_calls rp-403 immutable)" = 0 ]'

  # check — failures of gh end with exit 1 and a message, without guessing.
  rp_protected
  printf '%s\n' immutable-releases > "$TMP/rp-state/fail"
  check "protection: failing gh ends with 1" rp_ends rp-fail 1 check "$TMP/rp-project"
  check "protection: failing gh is named" err_mentions rp-fail "Server Error (HTTP 500)"
  refute "protection: no summary after a failure" contains rp-fail.out protection
  rp_reset
  printf '%s\n' rulesets > "$TMP/rp-state/fail"
  check "protection: a 500 on the rulesets is no unavailable" rp_ends rp-fail-list 1 check "$TMP/rp-project"
  rp_reset
  rm "$TMP/rp-state/repo"
  check "protection: no repository ends with 1" rp_ends rp-norepo 1 check "$TMP/rp-project"
  check "protection: no repository is named" err_mentions rp-norepo "no GitHub repository"
  rp_reset
  printf '%s\n' 'owner/repo/../x' > "$TMP/rp-state/repo"
  check "protection: odd repository name ends with 1" rp_ends rp-oddrepo 1 check "$TMP/rp-project"
  check "protection: odd repository name reaches no API call" eval '[ "$(rp_calls rp-oddrepo api)" = 0 ]'
  rp_reset
  printf 'owner/repo\nother/repo\n' > "$TMP/rp-state/repo"
  check "protection: two repository lines end with 1" rp_ends rp-tworepos 1 check "$TMP/rp-project"
  check "protection: two repository lines reach no API call" eval '[ "$(rp_calls rp-tworepos api)" = 0 ]'
  rp_reset
  rp_ruleset 'x;y' coding-kit-default-branch Repository "$RP_BRANCH_ACTIVE"
  check "protection: odd ruleset id ends with 1" rp_ends rp-oddid 1 check "$TMP/rp-project"

  # Wrong arguments: exit 2, gh never called.
  rp_reset
  check "protection: no argument is a usage error" rp_ends rp-noargs 2
  check "protection: unknown mode is a usage error" rp_ends rp-mode 2 fix "$TMP/rp-project"
  check "protection: missing folder is a usage error" rp_ends rp-nodir 2 check "$TMP/rp-missing"
  check "protection: three arguments are a usage error" rp_ends rp-three 2 check "$TMP/rp-project" x
  refute "protection: a usage error never calls gh" grep -q . "$TMP/rp-mode.gh"

  # apply — from nothing: both rulesets created as the target state, immutable releases
  # enabled, read back as active.
  rp_reset
  check "protection: apply from nothing succeeds" rp_ends rp-apply 0 apply "$TMP/rp-project"
  check "protection: apply creates the branch ruleset" rp_has rp-apply created coding-kit-default-branch
  check "protection: apply creates the tags ruleset" rp_has rp-apply created coding-kit-release-tags
  check "protection: apply enables immutable releases" rp_has rp-apply enabled immutable-releases
  check "protection: apply reads back active" rp_has rp-apply protection active
  check "protection: apply reads back both rulesets" \
    rp_has rp-apply ruleset coding-kit-release-tags active
  check "protection: created rulesets have no bypass" eval '[ "$(grep -c "\"bypass_actors\": \[\]" "$TMP/rp-state/bodies")" = 2 ]'
  check "protection: created rulesets are active" eval '[ "$(grep -c "\"enforcement\": \"active\"" "$TMP/rp-state/bodies")" = 2 ]'
  check "protection: two rulesets created" eval '[ "$(rp_calls rp-apply "--method POST")" = 2 ]'

  # apply — a second run on active writes nothing.
  check "protection: second apply succeeds" rp_ends rp-again 0 apply "$TMP/rp-project"
  refute "protection: second apply writes nothing" rp_wrote rp-again
  check "protection: second apply stays active" rp_has rp-again protection active

  # apply — restores a differing ruleset in place, leaves other rulesets alone.
  rp_protected
  rp_ruleset 3 my-own-rules Repository "$(rp_fields branch active 1 always main '' pull_request)"
  rp_fields branch disabled 1 always '~DEFAULT_BRANCH' '' deletion > "$TMP/rp-state/ruleset-1"
  check "protection: apply restores a differing ruleset" rp_ends rp-restore 0 apply "$TMP/rp-project"
  check "protection: restored ruleset is named" rp_has rp-restore updated coding-kit-default-branch
  check "protection: restoring updates in place" eval '[ "$(rp_calls rp-restore "--method PUT repos/owner/repo/rulesets/1")" = 1 ]'
  refute "protection: restoring creates nothing" grep -q -- '--method POST' "$TMP/rp-restore.gh"
  check "protection: other ruleset is never touched" eval '[ "$(rp_calls rp-restore rulesets/3)" = 0 ]'
  check "protection: restored ruleset reads back active" \
    rp_has rp-restore ruleset coding-kit-default-branch active

  # apply — unavailable: nothing written, exit 1.
  rp_reset
  : > "$TMP/rp-state/list.403"
  check "protection: apply when unavailable ends with 1" rp_ends rp-apply-403 1 apply "$TMP/rp-project"
  refute "protection: apply when unavailable writes nothing" rp_wrote rp-apply-403
  check "protection: apply when unavailable says so" err_mentions rp-apply-403 "nothing changed"

  # apply — aborted after the rulesets; a new run goes on without creating them twice.
  rp_reset
  printf '%s\n' 'PUT repos/owner/repo/immutable-releases' > "$TMP/rp-state/fail"
  check "protection: aborted apply ends with 1" rp_ends rp-abort 1 apply "$TMP/rp-project"
  check "protection: aborted apply names the step" err_mentions rp-abort "enabling immutable releases failed"
  rm "$TMP/rp-state/fail"
  check "protection: apply after an abort succeeds" rp_ends rp-resume 0 apply "$TMP/rp-project"
  refute "protection: apply after an abort creates no ruleset twice" \
    grep -q -- '--method POST' "$TMP/rp-resume.gh"
  check "protection: apply after an abort enables immutable releases" \
    rp_has rp-resume enabled immutable-releases

  # apply — immutable releases enforced by the owner: no attempt to enable them.
  rp_reset
  printf 'true\ttrue\n' > "$TMP/rp-state/immutable"
  check "protection: apply with enforced immutable releases" rp_ends rp-apply-enf 0 apply "$TMP/rp-project"
  refute "protection: enforced immutable releases are left alone" \
    grep -q -- '--method PUT repos/owner/repo/immutable-releases' "$TMP/rp-apply-enf.gh"

  # apply — GitHub takes the changes, but the read-back is not active: exit 1.
  rp_reset
  : > "$TMP/rp-state/immutable.stuck"
  check "protection: apply not ending active ends with 1" rp_ends rp-stuck 1 apply "$TMP/rp-project"
  check "protection: apply not ending active reads back partial" rp_has rp-stuck protection partial
  check "protection: apply not ending active says so" err_mentions rp-stuck "partial after apply"

  # awk fails while comparing a ruleset or building one: exit 1, never active, nothing
  # written. The compare program is the one with `pattern=`, the body the one with `type`.
  rp_reset
  rp_ruleset 1 coding-kit-default-branch Repository \
    "$(rp_fields branch disabled 0 never '~DEFAULT_BRANCH' '' deletion,non_fast_forward)"
  check "protection: check ends with 1 when comparing fails" \
    rp_ends_failing_awk pattern= rp-awkcmp 1 check "$TMP/rp-project"
  check "protection: failed comparison is named" err_mentions rp-awkcmp "comparing ruleset"
  refute "protection: failed comparison reports nothing as active" contains rp-awkcmp.out active
  check "protection: apply ends with 1 when comparing fails" \
    rp_ends_failing_awk pattern= rp-awkcmp-apply 1 apply "$TMP/rp-project"
  refute "protection: apply with a failed comparison writes nothing" rp_wrote rp-awkcmp-apply
  rp_reset
  check "protection: apply ends with 1 when building a ruleset fails" \
    rp_ends_failing_awk type rp-awkbody 1 apply "$TMP/rp-project"
  check "protection: failed build is named" err_mentions rp-awkbody "cannot build the rules"
  refute "protection: apply with a failed build writes nothing" rp_wrote rp-awkbody
}
