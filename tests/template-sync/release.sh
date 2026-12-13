# Release check cases for tests/template-sync/run.sh — sourced, uses its helpers. They test
# the template script scripts/release.sh, then the recipe release-check of the core and of
# every module with a justfile, with stand-ins for cargo, node and uv.
#
# A case is the folder $TMP/rl/NAME: project/ is the project (the script works in the
# folder above its own), out and err are the output of the last run, calls logs the calls
# of the stand-ins. A stand-in prints the file of its own name (cargo, node or uv) and
# fails without one.

# rl_case NAME [LINE…] — a project whose CHANGELOG.md holds the lines; without lines it has
# none.
rl_case() {
  rc_dir=$TMP/rl/$1
  shift
  mkdir -p "$rc_dir/project/scripts"
  cp "$TEMPLATE/core/scripts/release.sh" "$rc_dir/project/scripts/"
  : > "$rc_dir/calls"
  [ $# -eq 0 ] || printf '%s\n' "$@" > "$rc_dir/project/CHANGELOG.md"
}

# Name and content of every file of the project.
rl_state() { (cd "$TMP/rl/$1/project" && find . -type f -exec cksum {} + | LC_ALL=C sort); }

# rl_run NAME RC ARG… — the script exits with RC and changes no file of the project.
rl_run() {
  rr_dir=$TMP/rl/$1 rr_name=$1 rr_want=$2
  shift 2
  rl_state "$rr_name" > "$rr_dir/before"
  (cd "$rr_dir/project" && $SH scripts/release.sh "$@") > "$rr_dir/out" 2> "$rr_dir/err" &&
    rr_got=0 || rr_got=$?
  rl_state "$rr_name" > "$rr_dir/after"
  [ "$rr_got" = "$rr_want" ] && cmp -s "$rr_dir/before" "$rr_dir/after"
}

rl_explains() { grep -qF -- "$2" "$TMP/rl/$1/err"; }
rl_silent() { [ ! -s "$TMP/rl/$1/out" ]; }

# rl_prints NAME LINE… — the output of the last run is exactly the lines.
rl_prints() {
  rp_name=$1
  shift
  printf '%s\n' "$@" | cmp -s - "$TMP/rl/$rp_name/out"
}

run_release_script_cases() {
  rl_case sound '# Changelog' '' '## [Unreleased]' '' '- Later.' '' \
    '## [1.12.0] - 2026-12-13' '' '- Twelve.' '' \
    '## [1.2.0] - 2026-06-01' '' '' '### Added' '' '- Two, #7.' '' '' \
    '## [1.1.0] - 2026-01-01' '' '#7 fixed.' '' \
    '[1.2.0]: https://example.com/1.2.0' '[1.1.0]: https://example.com/1.1.0'
  check "release: a dated section with content passes" rl_run sound 0 check v1.2.0
  check "release: and says so" rl_prints sound 'release: v1.2.0 passed the release check'
  check "release: the version of the project fits" rl_run sound 0 check v1.2.0 'package.json 1.2.0'
  check "release: notes of a section in the middle" rl_run sound 0 notes v1.2.0
  check "release: notes without heading and outer blank lines" \
    rl_prints sound '### Added' '' '- Two, #7.'
  check "release: 1.12.0 is another version" rl_run sound 0 notes v1.12.0
  check "release: notes of 1.12.0" rl_prints sound '- Twelve.'
  check "release: a line that starts with an issue number is content" rl_run sound 0 check v1.1.0

  # The tag: only vX.Y.Z, and never a command.
  for rl_tag in '' 1.2.0 v1.2 v1.2.0.0 v1.2.0-rc.1 v01.2.0 v1.2.x ' v1.2.0' 'v1.2.0 ' \
    '$(touch pwned)' '`touch pwned`' 'v1.2.0; touch pwned' "v1.2.0
v1.2.0"; do
    check "release: tag '$rl_tag' refused" rl_run sound 1 check "$rl_tag"
    check "release: tag '$rl_tag' explained" rl_explains sound 'must have the form vX.Y.Z'
    check "release: no notes for tag '$rl_tag'" rl_run sound 1 notes "$rl_tag"
  done
  refute "release: no tag ran as a command" test -e "$TMP/rl/sound/project/pwned"

  # The section: there, dated, with content. check and notes refuse the same.
  rl_case unsound '## [4.0.0]' '' '- No date.' '' '## [3.0.0] - soon' '' '- No date.' '' \
    '## [2.0.0] - 2026-02-01' '' '### Added' '' '## 1.2.0 - 2026-01-01' '' '- No brackets.' '' \
    '## [1.0.0] - 2026-01-01' '' '[1.0.0]: https://example.com/1.0.0'
  for rl_bad in 'v9.0.0=has no section "## [9.0.0] - YYYY-MM-DD"' \
    'v1.2.0=has no section "## [1.2.0] - YYYY-MM-DD"' \
    'v4.0.0=has no date for the version' 'v3.0.0=has no date for the version' \
    'v2.0.0=says nothing about the version: the section "## [2.0.0]" is empty' 'v1.0.0=says nothing about the version: the section "## [1.0.0]" is empty'; do
    for rl_command in check notes; do
      check "release: $rl_command refuses ${rl_bad%%=*}" rl_run unsound 1 "$rl_command" "${rl_bad%%=*}"
      check "release: $rl_command explains ${rl_bad%%=*}" rl_explains unsound "CHANGELOG.md ${rl_bad#*=}"
      check "release: $rl_command prints nothing for ${rl_bad%%=*}" rl_silent unsound
    done
  done
  rl_case bare
  check "release: without CHANGELOG.md it fails" rl_run bare 1 check v1.2.0
  check "release: and names the section it needs" \
    rl_explains bare 'CHANGELOG.md is missing; it needs a section "## [1.2.0] - YYYY-MM-DD"'
  printf '## [1.2.0] - 2026-06-01\r\n\r\n- Two.\r\n' > "$TMP/rl/bare/project/CHANGELOG.md"
  check "release: line ends of Windows are fine" rl_run bare 0 notes v1.2.0
  check "release: and do not reach the notes" rl_prints bare '- Two.'

  # Inside a code block or a comment, no line is a heading, whatever it looks like.
  rl_case blocks '```md' '## [1.3.0] - 2020-01-01' '' '- An example.' '```' '' \
    '<!--' '## [1.3.0] - 2020-01-01' '' '- Commented out.' '-->' '' \
    '## [1.3.0] - 2026-07-01' '' '````md' '```' '## Three backticks do not end four' '````  ' \
    '~~~' '```' '## Nor do other characters' '~~~~' \
    '   ```sh' '``` is no end either' '## Comment of a script' '   ```' \
    '<!-- one line -->' '<!-- two' '## lines -->' '```all``` in one line' '- Last line.' '' \
    '## [1.2.0] - 2026-06-01' '' '<!-- TODO -->' '' \
    '## [1.1.0] - 2026-05-01' '' '  <!--' 'describe the changes' '-->' '' \
    '## [1.0.0] - 2026-04-01' '' '```' 'only code' '```'
  check "release: notes with code blocks and comments" rl_run blocks 0 notes v1.3.0
  check "release: they reach the last line, unchanged" rl_prints blocks \
    '````md' '```' '## Three backticks do not end four' '````  ' \
    '~~~' '```' '## Nor do other characters' '~~~~' \
    '   ```sh' '``` is no end either' '## Comment of a script' '   ```' \
    '<!-- one line -->' '<!-- two' '## lines -->' '```all``` in one line' '- Last line.'
  for rl_tag in v1.2.0 v1.1.0; do
    check "release: only a comment in $rl_tag fails" rl_run blocks 1 check "$rl_tag"
    check "release: only a comment in $rl_tag is called empty" rl_explains blocks 'is empty'
  done
  check "release: only code is content" rl_run blocks 0 check v1.0.0
  for rl_open in '```' '<!--'; do
    rl_case open '## [1.2.0] - 2026-06-01' '' '- Two.' "$rl_open" '' '## [1.1.0] - 2026-01-01' '' '- One.'
    check "release: '$rl_open' without an end fails" rl_run open 1 check v1.2.0
    check "release: '$rl_open' without an end is explained" \
      rl_explains open 'has a code block or a comment without an end in "## [1.2.0]"'
    check "release: '$rl_open' without an end prints no notes" rl_run open 1 notes v1.2.0
    check "release: '$rl_open' without an end: nothing printed" rl_silent open
  done

  # The versions of the project: each place is compared and named, all findings at once.
  check "release: another version fails" rl_run sound 1 check v1.2.0 'package.json 1.1.0'
  check "release: the place and both versions are named" \
    rl_explains sound 'package.json has version 1.1.0, but the tag says 1.2.0'
  check "release: a place may have several words" rl_run sound 1 check v1.2.0 "Cargo.toml of a 1.2.0
Cargo.toml of b 1.3.0"
  check "release: the place that differs is named" \
    rl_explains sound 'Cargo.toml of b has version 1.3.0, but the tag says 1.2.0'
  refute "release: the one that fits is not" rl_explains sound 'Cargo.toml of a'
  check "release: an empty list fails" rl_run sound 1 check v1.2.0 ''
  check "release: and says so" rl_explains sound 'the project names no version'
  check "release: a place without a version fails" rl_run sound 1 check v1.2.0 'package.json '
  check "release: and is named" rl_explains sound 'no version found in package.json'
  check "release: section and version are both reported" rl_run unsound 1 check v9.0.0 'package.json 1.1.0'
  check "release: the missing section" rl_explains unsound 'has no section'
  check "release: and the version" rl_explains unsound 'package.json has version 1.1.0'

  for rl_usage in '' check notes 'check v1.2.0 a b' 'notes v1.2.0 a' 'publish v1.2.0'; do
    # $rl_usage unquoted: the words are the arguments.
    check "release: wrong arguments '$rl_usage'" rl_run sound 2 $rl_usage
  done
}

# The recipe release-check of MODULE as the script $TMP/rl/MODULE.sh, like just runs it.
rl_recipe() {  # MODULE
  render "rl-$1" "$1" private || return 1
  awk '/^release-check tag:$/ { f = 1; next } f && /^[^ ]/ { exit } f { sub(/^    /, ""); print }' \
    "$TMP/rl-$1/justfile" > "$TMP/rl/$1.sh"
  [ -s "$TMP/rl/$1.sh" ]
}

rl_stand_ins() {
  mkdir -p "$TMP/rl/bin"
  for rs_tool in cargo node uv; do
    cat > "$TMP/rl/bin/$rs_tool" <<EOF
#!/bin/sh
printf '%s\n' "$rs_tool \$*" >> "\$RL_CASE/calls"
cat "\$RL_CASE/$rs_tool"
EOF
    chmod +x "$TMP/rl/bin/$rs_tool"
  done
}

# rl_check NAME RC MODULE TAG — the recipe exits with RC. Without a #! line just stops a
# recipe at the first line that fails (-e); one with that line has to do so itself.
rl_check() {
  rk_flag=-e
  case $(first_line "$TMP/rl/$3.sh") in '#!'*) rk_flag= ;; esac
  # $rk_flag is empty or one word, so it stays unquoted.
  (cd "$TMP/rl/$1/project" && RL_CASE=$TMP/rl/$1 PATH=$TMP/rl/bin:$PATH \
    $SH $rk_flag "$TMP/rl/$3.sh" "$4") > "$TMP/rl/$1/out" 2> "$TMP/rl/$1/err" && rk_got=0 || rk_got=$?
  [ "$rk_got" = "$2" ]
}

rl_called() { printf '%s\n' "$2" | cmp -s - "$TMP/rl/$1/calls"; }

run_release_recipe_cases() {
  mkdir -p "$TMP/rl"
  rl_stand_ins
  for rl_module in docs-only go python rust ts-node; do
    check "release-check $rl_module: recipe found" rl_recipe "$rl_module"
    check "release-check $rl_module: the argument is no text of the script" \
      line_before "rl-$rl_module/justfile" 'release-check tag:' '[positional-arguments]'
    check "release-check $rl_module: the script comes along" has "rl-$rl_module/scripts/release.sh"
    rl_case "$rl_module" '## [1.2.0] - 2026-06-01' '' '- Two.' '' '## [1.1.0] - 2026-01-01' '' '- One.'
  done

  # A project whose version stands only in the tag.
  for rl_module in docs-only go; do
    check "release-check $rl_module: passes" rl_check "$rl_module" 0 "$rl_module" v1.2.0
    check "release-check $rl_module: a missing section fails" rl_check "$rl_module" 1 "$rl_module" v1.3.0
    check "release-check $rl_module: asks no tool for a version" test ! -s "$TMP/rl/$rl_module/calls"
  done

  # A project with its version in a file: MODULE, TOOL, its call, the place in the message.
  while IFS='|' read -r rl_module rl_tool rl_call rl_place; do
    printf '1.2.0\n' > "$TMP/rl/$rl_module/$rl_tool"
    check "release-check $rl_module: the same version passes" rl_check "$rl_module" 0 "$rl_module" v1.2.0
    check "release-check $rl_module: reads it with $rl_tool" rl_called "$rl_module" "$rl_tool $rl_call"
    check "release-check $rl_module: another version fails" rl_check "$rl_module" 1 "$rl_module" v1.1.0
    check "release-check $rl_module: and names the file" \
      rl_explains "$rl_module" "$rl_place has version 1.2.0, but the tag says 1.1.0"
    rm "$TMP/rl/$rl_module/$rl_tool"
    check "release-check $rl_module: a failed $rl_tool fails" rl_check "$rl_module" 1 "$rl_module" v1.2.0
    refute "release-check $rl_module: and never passes as a version" rl_explains "$rl_module" 'release:'
  done <<'EOF'
python|uv|version --short|pyproject.toml
ts-node|node|-p require("./package.json").version ?? ""|package.json
EOF

  # node prints an empty line when package.json has no version (?? "").
  echo > "$TMP/rl/ts-node/node"
  check "release-check ts-node: no version fails" rl_check ts-node 1 ts-node v1.2.0
  check "release-check ts-node: and says so" rl_explains ts-node 'no version found in package.json'

  # rust: cargo tree lists the packages of the project, a blank line between two.
  printf '%s\n' 'demo v1.2.0 (/work/my demo)' '' 'demo-macros v1.2.0 (proc-macro) (/work/macros)' \
    > "$TMP/rl/rust/cargo"
  check "release-check rust: one version in all packages passes" rl_check rust 0 rust v1.2.0
  check "release-check rust: asks for the packages, leaves Cargo.lock alone" rl_called rust \
    'cargo tree --workspace --locked --depth 0 --prefix none --color never --format {p}'
  printf '%s\n' 'demo v1.2.0 (/work/demo)' '' 'demo-macros v1.1.0 (proc-macro) (/work/macros)' \
    > "$TMP/rl/rust/cargo"
  check "release-check rust: packages with different versions fail" rl_check rust 1 rust v1.2.0
  check "release-check rust: the package that differs is named" rl_explains rust \
    'Cargo.toml of demo-macros has version 1.1.0, but the tag says 1.2.0'
  refute "release-check rust: the one that fits is not" rl_explains rust 'Cargo.toml of demo has'
  : > "$TMP/rl/rust/cargo"
  check "release-check rust: no packages fail" rl_check rust 1 rust v1.2.0
  rm "$TMP/rl/rust/cargo"
  check "release-check rust: a failed cargo fails" rl_check rust 1 rust v1.2.0
  check "release-check rust: and names the way out" rl_explains rust 'run: cargo update --workspace'
}

run_release_cases() {
  run_release_script_cases
  run_release_recipe_cases
}
