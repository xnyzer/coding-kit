#!/bin/sh
# Checks and sets up the protection of a GitHub repository: two rulesets without bypass
# and immutable releases. coding-kit-default-branch keeps the default branch from being
# deleted or force-pushed; coding-kit-release-tags keeps tags v* from being deleted or
# moved, while creating them stays allowed. The three parts are one package: when GitHub
# refuses to read the rulesets of the repository (a private one on GitHub Free), the
# whole protection is unavailable. The kit owns only the two rulesets of these names in
# the repository itself; every other ruleset is listed and never changed. new-project,
# go-public and update-conventions call this script, and so does the kit repo for
# itself — it is the one place that knows the target state.
#
#   sh repo-protection.sh check PROJECT   reads only
#   sh repo-protection.sh apply PROJECT   creates what is missing, restores what
#                                         differs, then reads back
#
# PROJECT is a folder of the repository; gh finds the repository from its remote. Lines,
# fields separated by tabs:
#   repo OWNER/NAME
#   ruleset NAME active | missing | differs ASPECTS
#       ASPECTS, comma-separated: target, enforcement=VALUE, bypass, conditions, rules
#   other NAME SOURCE                      a ruleset the kit does not own (SOURCE is
#                                          Repository or Organization, as GitHub says)
#   immutable-releases enabled | enforced | disabled
#       enforced: the owner of the repository enforces them
#   protection active | partial | missing | unavailable MESSAGE
#       unavailable comes right after repo, with GitHub's answer as MESSAGE
# apply prints repo, then a line per change — created NAME, updated NAME, enabled
# immutable-releases — and then the lines of check, read back after the changes.
#
# GitHub's quirks: only the rule types are compared, since GitHub's answer for a tag
# ruleset leaves out the parameter of its update rule; the immutable-releases endpoint
# answers 200 with enabled false where its documentation promises 404 — both mean
# disabled. JSON is read with `gh api --jq` (the jq built into gh, no further tool); on a
# failure gh prints "gh: MESSAGE (HTTP NNN)" on stderr, from which the status is read.
#
# Exit code: 0 when check could tell the state (unavailable included) and when apply ends
# with protection active; 1 when gh or awk fails, GitHub answers what the script does
# not expect, or apply does not end active (unavailable: nothing changed); 2 for wrong
# arguments.

set -u

usage() {
  printf 'usage: sh repo-protection.sh check|apply PROJECT\n' >&2
  exit 2
}

fail() {
  printf 'repo-protection: %s\n' "$1" >&2
  exit 1
}

[ $# -eq 2 ] || usage
mode=$1
project=$2
case $mode in
  check | apply) ;;
  *) usage ;;
esac
[ -d "$project" ] || usage

tmp=$(mktemp -d "${TMPDIR:-/tmp}/repo-protection.XXXXXX") ||
  fail "cannot create a temporary directory"
trap 'rm -rf "${tmp:?}"' EXIT

TAB=$(printf '\t')
BRANCH_RULESET=coding-kit-default-branch
TAGS_RULESET=coding-kit-release-tags

# The fields of a ruleset that check compares, as one tab-separated line: target,
# enforcement, number of bypass actors, the caller's bypass, the included and excluded
# ref patterns, the rule types (sorted) — lists comma-separated.
RULESET_FIELDS='[
  .target,
  .enforcement,
  ((.bypass_actors // []) | length),
  (.current_user_can_bypass // "unknown"),
  ((.conditions.ref_name.include // []) | join(",")),
  ((.conditions.ref_name.exclude // []) | join(",")),
  ([(.rules // [])[].type] | sort | join(","))
] | @tsv'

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

# expect NAME — the target state of the kit's ruleset NAME: $want_target, $want_include
# (its one ref pattern) and $want_rules (rule types, sorted, comma-separated).
expect() {
  case $1 in
    "$BRANCH_RULESET")
      want_target=branch
      want_include='~DEFAULT_BRANCH'
      want_rules=deletion,non_fast_forward ;;
    "$TAGS_RULESET")
      want_target=tag
      want_include='refs/tags/v*'
      want_rules=deletion,update ;;
    *)
      fail "no ruleset of the kit: $1" ;;
  esac
}

# ruleset_body NAME — the JSON of the kit's ruleset NAME in its target state.
ruleset_body() {
  expect "$1"
  rb_rules=$(printf '%s\n' "$want_rules" | tr ',' '\n' |
    awk '{ printf "%s{ \"type\": \"%s\" }", (NR > 1 ? ", " : ""), $0 }') ||
    fail "cannot build the rules of ruleset $1"
  cat << EOF
{
  "name": "$1",
  "target": "$want_target",
  "enforcement": "active",
  "bypass_actors": [],
  "conditions": { "ref_name": { "include": ["$want_include"], "exclude": [] } },
  "rules": [$rb_rules]
}
EOF
}

# compare NAME FIELDS — the aspects in which the ruleset NAME, read as FIELDS
# (RULESET_FIELDS), differs from its target state, comma-separated; empty when none.
compare() {
  expect "$1"
  printf '%s\n' "$2" | awk -F '\t' -v target="$want_target" -v pattern="$want_include" \
    -v rules="$want_rules" '
    function add(aspect) { out = out (out == "" ? "" : ",") aspect }
    {
      if ($1 != target) add("target")
      if ($2 != "active") add("enforcement=" $2)
      if ($3 != "0" || $4 != "never") add("bypass")
      if ($5 != pattern || $6 != "") add("conditions")
      if ($7 != rules) add("rules")
      print out
    }'
}

# ruleset_state NAME ID — appends the ruleset line of the kit's ruleset NAME (ID empty:
# not in the repository) to $tmp/lines and sets $rs_state.
ruleset_state() {
  if [ -z "$2" ]; then
    rs_state=missing
    printf 'ruleset\t%s\tmissing\n' "$1" >> "$tmp/lines"
    return 0
  fi
  case $2 in
    *[!0-9]*) fail "unexpected id of ruleset $1: $2" ;;
  esac
  api "repos/$repo/rulesets/$2" --jq "$RULESET_FIELDS" ||
    fail "reading ruleset $1 of $repo failed: $api_error"
  rs_aspects=$(compare "$1" "$api_out") ||
    fail "comparing ruleset $1 failed"
  if [ -z "$rs_aspects" ]; then
    rs_state=active
    printf 'ruleset\t%s\tactive\n' "$1" >> "$tmp/lines"
  else
    rs_state=differs
    printf 'ruleset\t%s\tdiffers\t%s\n' "$1" "$rs_aspects" >> "$tmp/lines"
  fi
}

# inspect — reads the protection of $repo: its lines (after repo) into $tmp/lines, the
# summary into $summary; for apply also $branch_state, $branch_id, $tags_state, $tags_id
# and $immutable.
inspect() {
  : > "$tmp/lines"
  : > "$tmp/others"
  branch_id=
  tags_id=
  if ! api --paginate "repos/$repo/rulesets" --jq '.[] | [.id, .name, .source_type] | @tsv'; then
    [ "$api_status" = 403 ] || fail "reading the rulesets of $repo failed: $api_error"
    summary=unavailable
    printf 'protection\tunavailable\t%s\n' "$api_error" >> "$tmp/lines"
    return 0
  fi
  printf '%s\n' "$api_out" > "$tmp/list"
  while IFS="$TAB" read -r in_id in_name in_source; do
    [ -n "$in_id" ] || continue
    case $in_source:$in_name in
      "Repository:$BRANCH_RULESET") branch_id=$in_id ;;
      "Repository:$TAGS_RULESET") tags_id=$in_id ;;
      *) printf 'other\t%s\t%s\n' "$in_name" "$in_source" >> "$tmp/others" ;;
    esac
  done < "$tmp/list"

  ruleset_state "$BRANCH_RULESET" "$branch_id"
  branch_state=$rs_state
  ruleset_state "$TAGS_RULESET" "$tags_id"
  tags_state=$rs_state
  cat "$tmp/others" >> "$tmp/lines"

  if api "repos/$repo/immutable-releases" --jq '[.enabled, .enforced_by_owner] | @tsv'; then
    # enabled, enforced_by_owner — any other answer is not guessed at.
    case $api_out in
      "true${TAB}true" | "false${TAB}true") immutable=enforced ;;
      "true${TAB}false") immutable=enabled ;;
      "false${TAB}false") immutable=disabled ;;
      *) fail "unexpected answer about the immutable releases of $repo: $api_out" ;;
    esac
  elif [ "$api_status" = 404 ]; then
    immutable=disabled
  else
    fail "reading the immutable releases of $repo failed: $api_error"
  fi
  printf 'immutable-releases\t%s\n' "$immutable" >> "$tmp/lines"

  case "$branch_state $tags_state $immutable" in
    'active active enabled' | 'active active enforced') summary=active ;;
    'missing missing disabled') summary=missing ;;
    *) summary=partial ;;
  esac
  printf 'protection\t%s\n' "$summary" >> "$tmp/lines"
}

# apply_ruleset NAME STATE ID — creates the kit's ruleset NAME when it is missing and puts
# it back into its target state when it differs.
apply_ruleset() {
  case $2 in
    active)
      return 0 ;;
    missing)
      ruleset_body "$1" > "$tmp/body"
      api --method POST "repos/$repo/rulesets" --input "$tmp/body" ||
        fail "creating ruleset $1 failed: $api_error"
      printf 'created\t%s\n' "$1" ;;
    differs)
      ruleset_body "$1" > "$tmp/body"
      api --method PUT "repos/$repo/rulesets/$3" --input "$tmp/body" ||
        fail "updating ruleset $1 failed: $api_error"
      printf 'updated\t%s\n' "$1" ;;
    *)
      fail "unexpected state of ruleset $1: $2" ;;
  esac
}

repo=$(cd "$project" && gh repo view --json nameWithOwner --jq .nameWithOwner 2> "$tmp/err") ||
  fail "no GitHub repository for $project: $(sed -n 1p "$tmp/err")"
# Owner and name only, one line: the name goes into every API path.
if ! printf '%s\n' "$repo" |
  awk '!/^[A-Za-z0-9._-]+\/[A-Za-z0-9._-]+$/ { bad = 1 } END { exit bad || NR != 1 }'; then
  fail "unexpected repository name: $repo"
fi
printf 'repo\t%s\n' "$repo"

inspect
if [ "$mode" = check ]; then
  cat "$tmp/lines"
  exit 0
fi

if [ "$summary" = unavailable ]; then
  cat "$tmp/lines"
  fail "the protection is unavailable for $repo; nothing changed"
fi
apply_ruleset "$BRANCH_RULESET" "$branch_state" "$branch_id"
apply_ruleset "$TAGS_RULESET" "$tags_state" "$tags_id"
if [ "$immutable" = disabled ]; then
  api --method PUT "repos/$repo/immutable-releases" ||
    fail "enabling immutable releases failed: $api_error"
  printf 'enabled\timmutable-releases\n'
fi

inspect
cat "$tmp/lines"
[ "$summary" = active ] || fail "the protection of $repo is $summary after apply"
