# License check cases for tests/template-sync/run.sh — sourced, uses its helpers.
# They test the template script scripts/license-check.sh against the template's
# license-policy.txt and small policies of their own. The recipes license-check and
# manifest-check of the template's rust module (modules/rust/justfile) run in a rendered
# project with a stand-in for cargo.

LC=$TEMPLATE/core/scripts/license-check.sh
LP=$TEMPLATE/core/license-policy.txt

# lc_run NAME POLICY LINE… — writes LINE… as the list $TMP/lic/NAME.tsv (a LINE is
# `package<TAB>license`), runs the script on it; output in $TMP/lic/NAME.out.
lc_run() {
  lr_name=$1 lr_policy=$2
  shift 2
  printf '%s\n' "$@" > "$TMP/lic/$lr_name.tsv"
  $SH "$LC" "$TMP/lic/$lr_name.tsv" "$lr_policy" > "$TMP/lic/$lr_name.out" 2>&1
}

# lc_says NAME TEXT — the output of NAME contains TEXT.
lc_says() { grep -qF -- "$2" "$TMP/lic/$1.out"; }

# lc_rc NAME RC POLICY LINE… — the script exits with RC.
lc_rc() {
  lx_name=$1 lx_rc=$2
  shift 2
  lc_run "$lx_name" "$@" && lx_got=0 || lx_got=$?
  [ "$lx_got" = "$lx_rc" ]
}

# lc_denies NAME POLICY PACKAGE LICENSE — the script exits with 1 (a crash would not) and
# names the package and its license.
lc_denies() {
  lc_rc "$1" 1 "$2" "$3$T$4" && lc_says "$1" "not allowed: $3 ($4)"
}

# lc_nested DEPTH NAME — NAME inside DEPTH pairs of brackets.
lc_nested() {
  awk -v depth="$1" -v name="$2" 'BEGIN {
    for (i = 0; i < depth; i++) { open = open "("; shut = shut ")" }
    print open name shut
  }'
}

T='	'

# The recipes of the rust module run with a stand-in for cargo. cargo tree with --depth 0
# prints the file own of the case, without it the file all, each line of it with the end
# mark the recipe asks for; cargo fetch prints the file fetch to standard error. A missing
# file or a file NAME.fails makes the call fail, the latter after the output. The
# arguments of every call are logged.
rust_gate_setup() {
  mkdir -p "$TMP/rg/bin"
  render rg-project rust private --seeds
  for rs_recipe in license-check manifest-check; do
    awk -v start="$rs_recipe:" '$0 == start { f = 1; next }
         f && /^[^ ]/ { exit }
         f { sub(/^    /, ""); print }' "$TMP/rg-project/justfile" > "$TMP/rg/$rs_recipe.sh"
  done
  cat > "$TMP/rg/bin/cargo" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$RG_CASE/calls"
case " $* " in
  " fetch "*) list=fetch ;;
  *" --depth 0 "*) list=own ;;
  *) list=all ;;
esac
[ -f "$RG_CASE/$list" ] || exit 101
case $list in
  fetch) cat "$RG_CASE/fetch" >&2 ;;
  *) cat "$RG_CASE/$list" ;;
esac
[ ! -f "$RG_CASE/$list.fails" ] || exit 101
EOF
  chmod +x "$TMP/rg/bin/cargo"
}

# rg_case NAME OWN ALL… — a case whose file own holds the line OWN and whose file all
# holds the lines ALL…, each with the end mark (an empty one stays empty).
rg_case() {
  mkdir -p "$TMP/rg/$1"
  printf '%s\n' "$2" > "$TMP/rg/$1/own"
  rc_name=$1
  shift 2
  for rc_line in "$@"; do
    printf '%s\n' "${rc_line:+$rc_line${T}end}"
  done > "$TMP/rg/$rc_name/all"
}

# rg_run NAME RC [RECIPE] — the recipe (license-check) exits with RC; its output is in the
# file out of the case.
rg_run() {
  (cd "$TMP/rg-project" && RG_CASE="$TMP/rg/$1" PATH="$TMP/rg/bin:$PATH" \
    $SH "$TMP/rg/${3:-license-check}.sh") > "$TMP/rg/$1/out" 2>&1 && rr_got=0 || rr_got=$?
  [ "$rr_got" = "$2" ]
}

rg_says() { grep -qF -- "$2" "$TMP/rg/$1/out"; }

run_rust_gate_cases() {
  check "rust gate: recipes found" eval 'rust_gate_setup &&
    grep -q "cargo tree" "$TMP/rg/license-check.sh" && grep -q "cargo fetch" "$TMP/rg/manifest-check.sh"'
  rg_own='demo v0.1.0 (/work/demo)'

  rg_case ok "$rg_own" "$rg_own$T" "serde v1.0.0${T}MIT OR Apache-2.0" '' "old v0.1.0${T}MIT/Apache-2.0"
  check "rust gate: allowed packages pass, the own one is left out" rg_run ok 0
  check "rust gate: the others are checked, \"/\" means OR" rg_says ok '2 package(s) checked, 0 not allowed'
  check "rust gate: the full list ends each line with the mark" eval 'grep -v -e "--depth 0" "$TMP/rg/ok/calls" | grep -qF -e "{l}${T}end"'
  for rg_arg in --workspace --locked '--edges normal,no-proc-macro' '--target all' --all-features --no-dedupe; do
    check "rust gate: the full list uses $rg_arg" eval 'grep -v -e "--depth 0" "$TMP/rg/ok/calls" | grep -qF -e "$rg_arg"'
  done

  rg_case none "$rg_own" "$rg_own${T}MIT"
  check "rust gate: no dependencies pass" rg_run none 0
  check "rust gate: no dependencies, none checked" rg_says none '0 package(s) checked'
  rg_case members "$rg_own" "$rg_own$T" '' "lib v0.1.0 (/work/lib)$T"
  printf '\n%s\n' 'lib v0.1.0 (/work/lib)' >> "$TMP/rg/members/own"
  check "rust gate: every workspace member is left out" rg_run members 0
  check "rust gate: workspace without dependencies, none checked" rg_says members '0 package(s) checked'

  rg_case outside "$rg_own" "$rg_own$T" "demo v0.1.0 (/work/demo-gpl)${T}GPL-3.0-only"
  check "rust gate: a library outside the project is a finding, even with the same name" rg_run outside 1
  check "rust gate: the library is named" rg_says outside 'not allowed: demo (GPL-3.0-only)'
  rg_case nolicense "$rg_own" "$rg_own$T" "odd v1.0.0$T"
  check "rust gate: a package without a license is a finding" rg_run nolicense 1
  check "rust gate: it is reported as such" rg_says nolicense 'not allowed: odd (no license)'
  rg_case versions "$rg_own" "$rg_own$T" "two v1.0.0${T}MIT" "two v2.0.0${T}GPL-3.0-only"
  check "rust gate: each version of a package is checked" rg_run versions 1
  check "rust gate: the version with the forbidden license is named" rg_says versions 'not allowed: two (GPL-3.0-only)'

  # A license text with tabs or line breaks must not hide a part of itself.
  rg_case tab "$rg_own" "$rg_own$T" "tab-lib v0.1.0${T}MIT${T}AND GPL-3.0-only"
  check "rust gate: a tab in a license hides nothing" rg_run tab 1
  check "rust gate: the whole license is named" rg_says tab 'not allowed: tab-lib (MIT AND GPL-3.0-only)'
  rg_case break "$rg_own" "$rg_own$T"
  printf '%s\n' "nl-lib v0.1.0${T}MIT" "AND GPL-3.0-only${T}end" >> "$TMP/rg/break/all"
  check "rust gate: a line break in a license fails" rg_run break 1
  check "rust gate: the package is named" rg_says break 'nl-lib v0.1.0'
  check "rust gate: the reason is named" rg_says break 'has a line break'
  rg_case forged "$rg_own" "$rg_own$T"
  printf '%s\n' "nl-lib v0.1.0${T}GPL-3.0-only" "fake v1.0.0${T}MIT${T}end" >> "$TMP/rg/forged/all"
  check "rust gate: a line break cannot add a package" rg_run forged 1
  check "rust gate: nothing is judged then" eval '! rg_says forged "package(s) checked"'

  rg_win='demo v0.1.0 (C:\work\demo)'
  rg_case win "$rg_win" "$rg_win$T" "serde v1.0.0${T}MIT"
  check "rust gate: the own package is left out with Windows paths" rg_run win 0
  check "rust gate: the others are checked with Windows paths" rg_says win '1 package(s) checked'
  rg_case winout "$rg_win" "$rg_win$T" "gpl-lib v0.1.0 (C:\\work\\gpl-lib)${T}GPL-3.0-only"
  check "rust gate: a library in another Windows folder is a finding" rg_run winout 1
  check "rust gate: that library is named" rg_says winout 'not allowed: gpl-lib (GPL-3.0-only)'

  for rg_list in own all; do
    rg_case "gone-$rg_list" "$rg_own" "$rg_own$T" "serde v1.0.0${T}MIT"
    rm "$TMP/rg/gone-$rg_list/$rg_list"
    check "rust gate: a failed call for $rg_list fails" rg_run "gone-$rg_list" 101
    rg_case "cut-$rg_list" "$rg_own" "$rg_own$T" "serde v1.0.0${T}MIT"
    : > "$TMP/rg/cut-$rg_list/$rg_list.fails"
    check "rust gate: a call for $rg_list that fails after its output fails" rg_run "cut-$rg_list" 101
    rg_case "empty-$rg_list" "$rg_own" "$rg_own$T" "serde v1.0.0${T}MIT"
    printf '\n\n' > "$TMP/rg/empty-$rg_list/$rg_list"
    check "rust gate: an empty list for $rg_list fails" rg_run "empty-$rg_list" 1
    check "rust gate: the empty list for $rg_list is reported" rg_says "empty-$rg_list" 'listed no packages'
  done

  # manifest-check: cargo fetch reports warnings about Cargo.toml but does not fail on them.
  mkdir -p "$TMP/rg/mf-ok" "$TMP/rg/mf-warn" "$TMP/rg/mf-fail"
  printf '%s\n' '  Downloaded warning-lib v1.0.0' > "$TMP/rg/mf-ok/fetch"
  check "rust manifest: messages without a warning pass" rg_run mf-ok 0 manifest-check
  check "rust manifest: Cargo.lock must not change" grep -qF -e '--locked' "$TMP/rg/mf-ok/calls"
  printf '%s\n' 'warning: Cargo.toml: unused manifest key: lint' > "$TMP/rg/mf-warn/fetch"
  check "rust manifest: a warning fails" rg_run mf-warn 1 manifest-check
  check "rust manifest: the warning is shown" rg_says mf-warn 'unused manifest key: lint'
  printf '%s\n' 'error: the lock file needs to be updated' > "$TMP/rg/mf-fail/fetch"
  : > "$TMP/rg/mf-fail/fetch.fails"
  check "rust manifest: a failed call fails" rg_run mf-fail 1 manifest-check
  check "rust manifest: its error is shown" rg_says mf-fail 'needs to be updated'
}

run_license_cases() {
  run_rust_gate_cases
  mkdir -p "$TMP/lic"
  printf '%s\n' '# test policy' '' 'allow MIT' 'allow Apache-2.0' 'allow BSD-3-Clause' \
    'allow Zlib' 'allow Apache Software License' \
    'except special-pkg vendored copy, reviewed by legal' > "$TMP/lic/policy.txt"
  LT=$TMP/lic/policy.txt

  check "license: allowed SPDX id passes" lc_run ok "$LT" "a${T}MIT"
  check "license: summary counts the packages" lc_says ok "1 package(s) checked, 0 not allowed"
  check "license: empty list passes" lc_run empty "$LT"
  check "license: older name passes when allowed" lc_run classic "$LT" "a${T}Apache Software License"
  refute "license: GPL fails" lc_run gpl "$LT" "g${T}GPL-3.0-or-later"
  check "license: GPL finding names package and license" lc_says gpl "not allowed: g (GPL-3.0-or-later)"
  refute "license: LGPL fails" lc_run lgpl "$LT" "l${T}LGPL-2.1"
  refute "license: Unknown fails" lc_run unknown "$LT" "u${T}Unknown"
  refute "license: empty license fails" lc_run nolic "$LT" "n${T}"
  check "license: empty license is reported as such" lc_says nolic "not allowed: n (no license)"
  refute "license: list with two findings fails" lc_run many "$LT" "x${T}GPL-2.0" "y${T}MIT" "z${T}AGPL-3.0"
  check "license: first finding is reported" lc_says many "not allowed: x (GPL-2.0)"
  check "license: second finding is reported" lc_says many "not allowed: z (AGPL-3.0)"
  check "license: summary counts all findings" lc_says many "3 package(s) checked, 2 not allowed"
  check "license: OR passes with one allowed alternative" lc_run or "$LT" "o${T}MIT OR GPL-3.0-or-later"
  check "license: bracketed OR passes" lc_run or2 "$LT" "o${T}(BSD-3-Clause OR GPL-2.0)"
  refute "license: OR without an allowed alternative fails" lc_run or3 "$LT" "o${T}GPL-2.0 OR LGPL-2.1"
  check "license: AND passes when all parts are allowed" lc_run and "$LT" "p${T}(MIT AND Zlib)"
  refute "license: AND fails on one part" lc_run and2 "$LT" "p${T}MIT AND GPL-3.0"
  check "license: semicolon list passes when all are allowed" lc_run semi "$LT" "s${T}MIT; Apache Software License"
  refute "license: semicolon list fails on one part" lc_run semi2 "$LT" "s${T}MIT; GPL"
  refute "license: WITH clause fails" lc_run with "$LT" "w${T}GPL-2.0-only WITH Classpath-exception-2.0"
  check "license: nested brackets pass with allowed parts" lc_run nest "$LT" "n${T}(MIT OR Apache-2.0) AND BSD-3-Clause"
  check "license: exception passes any license" lc_run exc "$LT" "special-pkg${T}GPL-3.0"
  check "license: exception counts as checked" lc_says exc "1 package(s) checked, 0 not allowed"
  check "license: list line with CRLF passes" lc_run crlf "$LT" "c${T}MIT$(printf '\r')"
  check "license: missing tab exits 1" lc_rc notab 1 "$LT" "no-tab-here"
  check "license: missing tab is reported" lc_says notab "has no tab"

  printf '%s\n' 'allow MIT' 'except lonely-pkg' > "$TMP/lic/noreason.txt"
  check "license: exception without reason exits 1" lc_rc noreason 1 "$TMP/lic/noreason.txt" "a${T}MIT"
  check "license: exception without reason is reported" lc_says noreason "exception without a reason: except lonely-pkg"
  printf '%s\n' 'allow MIT' 'permit Apache-2.0' > "$TMP/lic/unknown.txt"
  check "license: unknown policy line exits 1" lc_rc unknownline 1 "$TMP/lic/unknown.txt" "a${T}MIT"
  check "license: unknown policy line is reported" lc_says unknownline "unknown line: permit Apache-2.0"
  check "license: missing policy exits 2" lc_rc nopolicy 2 "$TMP/lic/missing.txt" "a${T}MIT"
  check "license: missing list exits 2" eval '$SH "$LC" "$TMP/lic/none.tsv" "$LT" > /dev/null 2>&1; [ $? = 2 ]'
  check "license: list from standard input" eval 'printf "a\tMIT\n" | $SH "$LC" - "$LT" > /dev/null'

  check "license: template policy allows MIT" lc_run tmit "$LP" "a${T}MIT"
  check "license: template policy allows MPL-2.0" lc_run tmpl "$LP" "a${T}MPL-2.0"
  check "license: template policy allows the classic MPL name" lc_run tmpl2 "$LP" "a${T}Mozilla Public License 2.0 (MPL 2.0)"
  check "license: template policy allows a semicolon list with bracketed names" lc_run tsemi "$LP" "a${T}MIT License; Mozilla Public License 2.0 (MPL 2.0)"
  refute "license: semicolon list with a bracketed copyleft name fails" lc_run tsemi2 "$LP" "a${T}MIT License; GNU Lesser General Public License v3 (LGPLv3)"
  refute "license: template policy blocks LGPL" lc_run tlgpl "$LP" "a${T}LGPL-3.0-or-later"
  refute "license: template policy blocks GPL" lc_run tgpl "$LP" "a${T}GPL-2.0-or-later"
  refute "license: template policy blocks AGPL" lc_run tagpl "$LP" "a${T}AGPL-3.0-only"
  check "license: template policy has no exceptions" eval '! grep -q "^except" "$LP"'

  # Expressions against the template policy: the expected result, then the license text.
  lc_n=0
  while IFS='|' read -r lc_want lc_text; do
    lc_n=$((lc_n + 1))
    if [ "$lc_want" = pass ]; then
      check "license: passes: $lc_text" lc_run "expr$lc_n" "$LP" "e${T}$lc_text"
    else
      check "license: is a finding: $lc_text" lc_denies "expr$lc_n" "$LP" e "$lc_text"
    fi
  done <<'EOF'
pass|(MIT OR Apache-2.0) AND Unicode-3.0
pass|Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT
pass|Apache-2.0 with LLVM-exception
pass|MIT OR Apache-2.0 OR LGPL-2.1-or-later
pass|MIT OR GPL-2.0-only WITH Classpath-exception-2.0
pass|MIT OR GPL-2.0-only with Classpath-exception-2.0
pass|MIT OR GPL-3.0-only AND LGPL-2.1-only
pass|MIT License OR Apache Software License
pass|Apache Software License AND MIT License
pass|(MIT License)
pass|((MIT))
pass|(MIT OR(Apache-2.0 AND(ISC)))
pass|MIT and ISC
pass|MIT or GPL-3.0-only
pass|(MIT or ISC) and Zlib
fail|MIT AND GPL-3.0-only
fail|GPL-3.0-only AND MIT OR LGPL-2.1-only
fail|(MIT OR Apache-2.0) AND GPL-3.0-only
fail|GPL-2.0-only WITH Classpath-exception-2.0
fail|MIT WITH LLVM-exception
fail|MIT WITH
fail|MIT OR WITH LLVM-exception
fail|MIT or with LLVM-exception
fail|MIT OR Apache-2.0 WITH
fail|MIT OR Apache-2.0 WITH LLVM-exception WITH LLVM-exception
fail|MIT OR Apache-2.0 WITH WITH LLVM-exception
fail|MIT OR (WITH)
fail|GNU General Public License v2 or later (GPLv2+)
fail|MIT And ISC
fail|MIT Or GPL-3.0-only
fail|MIT OR
fail|OR MIT
fail|AND MIT
fail|MIT OR AND ISC
fail|(MIT
fail|MIT)
fail|(MIT))
fail|()
fail|MIT (ISC)
fail|(MIT) ISC
fail|MIT Apache-2.0
EOF
  check "license: 20 levels of brackets pass" lc_run depth20 "$LP" "d${T}$(lc_nested 20 MIT)"
  check "license: 21 levels of brackets are a finding" lc_denies depth21 "$LP" d "$(lc_nested 21 MIT)"
  check "license: 5000 levels of brackets are a finding, not a crash" lc_denies depth5000 "$LP" d "$(lc_nested 5000 MIT)"
  check "license: separate brackets do not add up to levels" lc_run depthsum "$LP" \
    "d${T}$(lc_nested 15 MIT) AND $(lc_nested 15 ISC)"

  # Names that contain a lower-case operator or brackets stay whole.
  printf '%s\n' 'allow MIT' 'allow Foo and Bar License' 'allow Terms with Notice' \
    'allow Terms with Notice with Extras' 'allow Baz License (Baz 1.0)' \
    'allow Two  Spaces' > "$TMP/lic/names.txt"
  LN=$TMP/lic/names.txt
  check "license: a name with a lower-case operator passes alone" lc_run name1 "$LN" "n${T}Foo and Bar License"
  check "license: upper-case operators keep it whole" lc_run name2 "$LN" "n${T}MIT AND Foo and Bar License"
  check "license: a name with a lower-case with passes" lc_run name3 "$LN" "n${T}MIT AND Terms with Notice"
  check "license: an allowed name may contain with twice" lc_run name6 "$LN" "n${T}MIT AND Terms with Notice with Extras"
  check "license: repeated spaces in a name still match in an expression" lc_run name7 "$LN" "n${T}MIT AND Two  Spaces"
  check "license: repeated spaces count as one" lc_run name8 "$LN" "n${T}Two Spaces"
  check "license: a bracketed name may contain brackets" lc_run name4 "$LN" "n${T}(Baz License (Baz 1.0))"
  check "license: mixed operators are not split" lc_denies name5 "$LN" n "GPL-3.0-only OR MIT and MIT"
}
