# recipe-check cases for tests/template-sync/run.sh — sourced after sync.sh, uses its
# fixture helpers. template-sync.sh recipe-check (F-073): the justfile of a project against
# the standard recipe set and the gates of `check` (MANIFEST § Module contract). The
# real just reports the same recipe names for every fixture, except the circle of imports,
# which it refuses; no just is needed here.

# rcp NAME PROJECT [OPTION…] — output in $TMP/NAME.tsv, stderr in NAME.err.
rcp() {
  rp_name=$1 rp_project=$2
  shift 2
  ts recipe-check "$@" "$TEMPLATE" "$TMP/$rp_project" > "$TMP/$rp_name.tsv" 2> "$TMP/$rp_name.err"
}

# rcp_project NAME MODULE — $TMP/NAME with the answers of MODULE and standard input as its
# justfile; its check lands in $TMP/NAME.tsv.
rcp_project() {
  mkdir -p "$TMP/$1/.claude"
  cat > "$TMP/$1/justfile"
  answers "$TMP/$1/.claude/template-answers" "$2" private
  rcp "$1" "$1"
}

# rcp_lines NAME COUNT — the output has exactly COUNT lines.
rcp_lines() {
  [ "$(wc -l < "$TMP/$1.tsv")" -eq "$2" ]
}

run_recipes_cases() {
  # --- the justfiles of the template fulfil their own contract ------------------------
  for rp_m in docs-only go python rust ts-node; do
    render "rr-$rp_m" "$rp_m" private
    mkdir -p "$TMP/rr-$rp_m/.claude"
    cp "$TMP/rr-$rp_m.answers" "$TMP/rr-$rp_m/.claude/template-answers"
    check "recipe-check $rp_m: runs" rcp "r-$rp_m" "rr-$rp_m"
    refute "recipe-check $rp_m: nothing missing" grep -q missing "$TMP/r-$rp_m.tsv"
    for rp_r in setup dev test lint format check build features-index bump-tools release-check; do
      check "recipe-check $rp_m: $rp_r" line_in "r-$rp_m" recipe "$rp_r" present
    done
    check "recipe-check $rp_m: the index check" line_in "r-$rp_m" gate features-index called
    check "recipe-check $rp_m: the workflow lint" line_in "r-$rp_m" gate workflow-lint called
    if [ "$rp_m" = docs-only ]; then
      check "recipe-check docs-only: no license gate asked for" rcp_lines "r-$rp_m" 12
    else
      check "recipe-check $rp_m: license-check" line_in "r-$rp_m" recipe license-check present
      check "recipe-check $rp_m: the license gate" line_in "r-$rp_m" gate license-check called
      check "recipe-check $rp_m: no other line" rcp_lines "r-$rp_m" 14
    fi
  done

  # --- an old justfile ------------------------------------------------------------------
  check "recipe-check: an old justfile, exit 0" rcp_project ro python << 'EOF'
default:
    @just --list
setup:
    uv sync
test:
    uv run pytest
lint:
    uv run ruff check
check: lint test
EOF
  for rp_r in setup test lint check; do
    check "recipe-check: old justfile has $rp_r" line_in ro recipe "$rp_r" present
  done
  for rp_r in dev format build features-index bump-tools release-check license-check; do
    check "recipe-check: old justfile lacks $rp_r" line_in ro recipe "$rp_r" missing
  done
  for rp_g in features-index workflow-lint license-check; do
    check "recipe-check: old justfile lacks the gate $rp_g" line_in ro gate "$rp_g" missing
  done
  check "recipe-check: recipes first, then gates" \
    test "$(cut -f1 "$TMP/ro.tsv" | uniq | tr '\n' ' ')" = 'recipe gate '

  # --- ways a recipe or a gate may be there ---------------------------------------------
  rcp_project ra python << 'EOF'
alias bump-tools := bump
alias license-check := licenses

bump:
    mise lock --bump

licenses:
    sh scripts/license-check.sh list

ci-index:
    sh scripts/features-index.sh check

lint what:
    sh scripts/workflow-lint.sh

check: ci-index && (lint "x")
    just license-check
EOF
  check "recipe-check: an alias is the recipe" line_in ra recipe bump-tools present
  check "recipe-check: a gate in a dependency" line_in ra gate features-index called
  check "recipe-check: a gate in a subsequent dependency with arguments" line_in ra gate workflow-lint called
  check "recipe-check: a gate through just and an alias" line_in ra gate license-check called

  rcp_project rs python << 'EOF'
lint target="a:b" cmd=`echo c:d`:
    sh scripts/workflow-lint.sh

fast:
    @-{{ just_executable() }} lint index

@index:
    sh "scripts/features-index.sh" check

license-check:
    pnpm dlx some-license-tool

test:
    echo

check: \
    fast
    just --quiet test \
      license-check
EOF
  check "recipe-check: a colon in a default or a backtick" line_in rs recipe lint present
  check "recipe-check: just_executable, a continued header, a quiet recipe" \
    line_in rs gate workflow-lint called
  check "recipe-check: a quoted script path" line_in rs gate features-index called
  check "recipe-check: several recipes in one continued call; the project's own license tool" \
    line_in rs gate license-check called

  rcp_project rd python << 'EOF'
alias idx := index

dev sep=":=":
    echo

index:
    sh scripts/features-index.sh check

wf:
    sh scripts/workflow-lint.sh

licenses:
    sh scripts/license-check.sh list

check a=": wf " b=`echo : wf `: licenses
    just idx
EOF
  check "recipe-check: := in a default is no variable" line_in rd recipe dev present
  check "recipe-check: a name in a default or a backtick is no dependency" \
    line_in rd gate workflow-lint missing
  check "recipe-check: a gate behind an alias" line_in rd gate features-index called
  check "recipe-check: the license script in a recipe of another name" \
    line_in rd gate license-check called
  check "recipe-check: which is not the recipe license-check" line_in rd recipe license-check missing

  # One recipe per system: the variants count together, whichever comes last.
  rcp_project rv python << 'EOF'
[private]
[unix]
check: wf
    echo

[windows, no-cd]
check: index
    just license-check

wf:
    sh scripts/workflow-lint.sh

index:
    sh scripts/features-index.sh check

license-check:
    echo
EOF
  check "recipe-check: a gate of the first variant" line_in rv gate workflow-lint called
  check "recipe-check: a gate in a dependency of the last variant" line_in rv gate features-index called
  check "recipe-check: a gate in the lines of the last variant" line_in rv gate license-check called
  # Without such an attribute the last recipe of a file replaces the one before.
  rcp_project ru docs-only << 'EOF'
set allow-duplicate-recipes

check:
    sh scripts/workflow-lint.sh

[unix]
set shell := ["sh", "-cu"]

[doc("made for unix alone")]
check:
    sh scripts/features-index.sh check
EOF
  check "recipe-check: the last of two recipes counts" line_in ru gate features-index called
  check "recipe-check: the replaced one does not" line_in ru gate workflow-lint missing

  # --- imports ----------------------------------------------------------------------------
  put ri/base.just 'import "deep/more.just"\ncheck:\n    sh scripts/workflow-lint.sh\ndev:\n    echo dev\n'
  put ri/deep/more.just 'import "next.just"\n'
  put ri/optional.just 'format:\n    echo\n'
  put ri/deep/next.just 'index:\n    sh scripts/features-index.sh check\nbuild:\n    echo build\n'
  put ri-abs.just 'setup:\n    echo\n'
  put ri-home/mine.just 'lint:\n    echo\n'
  put ri-home/more.just 'bump-tools:\n    echo\n'
  rp_home=$HOME
  HOME=$TMP/ri-home
  check "recipe-check: imports, one of them missing" rcp_project ri python << EOF
set allow-duplicate-recipes
import? 'nowhere.just'
import? 'optional.just'
import '$TMP/ri-abs.just'
import '~/mine.just'
import x'~/more.just'
import? x'\$RI_NOWHERE/vars.just'
import 'base.just' # shared

check: index
    echo own

mod test
EOF
  HOME=$rp_home
  check "recipe-check: a recipe of an import" line_in ri recipe dev present
  check "recipe-check: an optional import" line_in ri recipe format present
  check "recipe-check: an import with an absolute path" line_in ri recipe setup present
  check "recipe-check: an import from the home folder" line_in ri recipe lint present
  check "recipe-check: an import from the home folder, shell-expanded" line_in ri recipe bump-tools present
  check "recipe-check: an import of an import, relative to its file" line_in ri recipe build present
  check "recipe-check: a gate in an imported recipe" line_in ri gate features-index called
  check "recipe-check: the own recipe wins over the imported one" line_in ri gate workflow-lint missing
  check "recipe-check: a module is no recipe" line_in ri recipe test missing
  check "recipe-check: a note on an import with a variable" err_mentions ri '$RI_NOWHERE/vars.just'
  refute "recipe-check: no note on an optional import that is not there" err_mentions ri nowhere.just

  put rj/sub/a.just 'import "../justfile"\nimport "../sub"\nlint:\n    echo\n'
  check "recipe-check: a circle through .. and an import of a folder end" rcp_project rj docs-only << 'EOF'
import "sub/a.just"
build:
    echo
EOF
  check "recipe-check: the recipes of the circle" line_in rj recipe lint present
  check "recipe-check: the circle leaves stderr empty" test ! -s "$TMP/rj.err"

  # --- what does not count ----------------------------------------------------------------
  rcp_project rn python << 'EOF'
build := "x"
set shell := ["sh", "-c"]
set positional-arguments
# dev:
other:
    sh scripts/workflow-lint.sh

noop:
    echo

check: noop # license-check
    # sh scripts/workflow-lint.sh
    sh scripts/features-index.sh write

    echo done # just license-check
    adjust license-check
    just noop > license-check.log
    just noop | license-check

license-check:
    sh scripts/license-check.sh list
EOF
  check "recipe-check: a variable is no recipe" line_in rn recipe build missing
  check "recipe-check: a comment is no recipe" line_in rn recipe dev missing
  check "recipe-check: a commented command or another recipe is no gate" line_in rn gate workflow-lint missing
  check "recipe-check: writing the index is not checking it" line_in rn gate features-index missing
  check "recipe-check: the name in a comment, a file name or another command is no call" line_in rn gate license-check missing
  check "recipe-check: a recipe nobody calls is still there" line_in rn recipe license-check present

  rcp_project rt python << 'EOF'
license-check:
    echo

check:
    @echo "Check the licenses by hand: just license-check"
    @echo 'or run sh scripts/workflow-lint.sh'
    echo "step #1" "#2" && sh scripts/features-index.sh check
EOF
  check "recipe-check: a call in a message is no call" line_in rt gate license-check missing
  check "recipe-check: a script in a message is no gate" line_in rt gate workflow-lint missing
  check "recipe-check: a # in a string starts no comment" line_in rt gate features-index called

  rcp_project rx docs-only << 'EOF'
lint:
    sh scripts/workflow-lint.sh
EOF
  check "recipe-check: without check no gate is called" line_in rx gate workflow-lint missing

  # --- the file itself --------------------------------------------------------------------
  put rw/justfile 'check:\r\n    sh scripts/features-index.sh check\r\n\r\n    sh scripts/workflow-lint.sh\r\nbuild:\r\n    echo\r\n'
  rcp rw rw
  check "recipe-check: CRLF, a blank line inside a recipe" line_in rw gate workflow-lint called
  check "recipe-check: CRLF: the recipe after it" line_in rw recipe build present
  for rp_f in Justfile .justfile; do
    rm -rf "$TMP/rf"
    put "rf/$rp_f" 'build:\n    echo\n'
    rcp rf rf
    check "recipe-check: $rp_f is the justfile" line_in rf recipe build present
  done
  mkdir -p "$TMP/r0/justfile"
  check "recipe-check: no justfile, exit 0" rcp r0 r0
  check "recipe-check: no justfile, one line" file_is r0.tsv 'justfile\tnone\n'

  # --- nothing is executed or written -----------------------------------------------------
  put rb/justfile "stamp := \`touch $TMP/rb/EXECUTED\`\ncheck a=\`touch $TMP/rb/EXECUTED\`:\n    touch $TMP/rb/EXECUTED\n"
  tree_sum rb > "$TMP/rb.sum"
  check "recipe-check with backticks runs" rcp rb rb
  tree_sum rb > "$TMP/rb.sum2"
  check "recipe-check: nothing executed or written" cmp -s "$TMP/rb.sum" "$TMP/rb.sum2"

  # --- answers ------------------------------------------------------------------------------
  check "recipe-check: without answers a note" err_mentions rb 'no answers file'
  refute "recipe-check: without answers no license gate" grep -q license-check "$TMP/rb.tsv"
  answers "$TMP/rb.answers" go private
  check "recipe-check with --answers runs" rcp rb2 rb --answers "$TMP/rb.answers"
  check "recipe-check: the module of the stand-in counts" line_in rb2 recipe license-check missing
  check "recipe-check: with answers no note" test ! -s "$TMP/rb2.err"
  answers "$TMP/rb.bad" no-such-module private
  refute "recipe-check: an unknown module is refused" rcp rb3 rb --answers "$TMP/rb.bad"
  check "recipe-check: and named" err_mentions rb3 no-such-module
  refute "recipe-check: a missing project is refused" rcp rb4 rb-nowhere
  refute "recipe-check takes no --registry" rcp rb5 rb --registry "$TMP/rb.answers"
  refute "recipe-check needs two operands" ts recipe-check "$TEMPLATE"
}
