# Workflow lint cases for tests/template-sync/run.sh — sourced, uses its helpers (render,
# contains). They run the template script scripts/workflow-lint.sh in rendered projects
# with a stand-in for actionlint on the PATH: the kit itself has no actionlint.

# wl_run NAME [EXIT] — runs the script of the rendered project $TMP/NAME from another
# folder, with the stand-in on the PATH; the stand-in exits with EXIT (default 0). Output
# in $TMP/NAME.wl.out and .err, exit status in $TMP/NAME.wl.rc.
wl_run() {
  (
    cd "$TMP" || exit 1
    PATH=$TMP/wl-bin:$PATH WL_EXIT=${2:-0} $SH "$TMP/$1/scripts/workflow-lint.sh"
  ) > "$TMP/$1.wl.out" 2> "$TMP/$1.wl.err"
  echo $? > "$TMP/$1.wl.rc"
}

wl_rc() {  # NAME RC
  [ "$(cat "$TMP/$1.wl.rc")" = "$2" ]
}

wl_says() {  # NAME TEXT — TEXT in the output or the error output
  grep -qF -- "$2" "$TMP/$1.wl.out" "$TMP/$1.wl.err"
}

wl_silent() {  # NAME — no output at all
  [ ! -s "$TMP/$1.wl.out" ] && [ ! -s "$TMP/$1.wl.err" ]
}

run_workflow_lint_cases() {
  # The stand-in names the folder it runs in and reports a finding when told to fail.
  mkdir -p "$TMP/wl-bin"
  cat > "$TMP/wl-bin/actionlint" << 'EOF'
#!/bin/sh
echo "actionlint stand-in in $(pwd -P)"
if [ "$WL_EXIT" != 0 ]; then
  echo ".github/workflows/ci.yml:1:1: a finding [syntax-check]"
fi
exit "$WL_EXIT"
EOF
  chmod +x "$TMP/wl-bin/actionlint"

  check "workflow lint: github project renders" render wl docs-only public
  wl_run wl
  check "workflow lint: no finding: exit 0" wl_rc wl 0
  check "workflow lint: runs actionlint in the project root" \
    wl_says wl "stand-in in $(cd "$TMP/wl" && pwd -P)"
  wl_run wl 1
  check "workflow lint: a finding: exit 1" wl_rc wl 1
  check "workflow lint: the finding is passed on" wl_says wl 'a finding [syntax-check]'

  check "workflow lint: azure project renders" render wla docs-only private HOST=azure -OWNER
  refute "workflow lint: azure project has no workflows" test -e "$TMP/wla/.github/workflows"
  wl_run wla 1
  check "workflow lint: without workflows: exit 0" wl_rc wla 0
  check "workflow lint: without workflows: actionlint not run, no output" wl_silent wla

  # Without actionlint: a PATH with the system tools only. Skipped where the system
  # itself has an actionlint there.
  if ! PATH=/usr/bin:/bin command -v actionlint > /dev/null 2>&1; then
    wl_sh=$(command -v "$SH")
    (cd "$TMP" && PATH=/usr/bin:/bin "$wl_sh" "$TMP/wl/scripts/workflow-lint.sh") \
      > "$TMP/wl.wl.out" 2> "$TMP/wl.wl.err"
    echo $? > "$TMP/wl.wl.rc"
    check "workflow lint: workflows but no actionlint: exit 1" wl_rc wl 1
    check "workflow lint: says that actionlint is missing" wl_says wl 'actionlint is missing'
  fi

  # actionlint and shellcheck only for host github; the module tools stay either way.
  check "github project: mise pins actionlint" contains wl/mise.toml 'actionlint = "1"'
  check "github project: mise pins shellcheck" contains wl/mise.toml 'shellcheck = "0.11"'
  refute "azure project: no actionlint in mise" contains wla/mise.toml 'actionlint'
  refute "azure project: no shellcheck in mise" contains wla/mise.toml 'shellcheck'
  check "rust on git renders for the workflow lint" render wlr rust public HOST=git -OWNER
  refute "git project: no actionlint in mise" contains wlr/mise.toml 'actionlint'
  check "git project: the module tools stay" contains wlr/mise.toml 'cargo-deny = '
  check "rust on github renders for the workflow lint" render wlg rust public
  check "rust on github: actionlint in mise" contains wlg/mise.toml 'actionlint = "1"'
  check "rust on github: the module tools stay" contains wlg/mise.toml 'cargo-deny = '
}
