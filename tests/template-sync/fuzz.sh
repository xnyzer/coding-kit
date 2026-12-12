# Fuzz cases for tests/template-sync/run.sh — sourced, uses its helpers. The recipes fuzz,
# fuzz-check, setup, format and manifest-check of the template's rust module
# (modules/rust/justfile) run with stand-ins for cargo, mise and lefthook, in small
# projects with and without a fuzz crate.
#
# A case is the folder $TMP/fz/NAME: project/ is the project, calls logs every call of a
# stand-in, out is the output of the recipe. These files steer the stand-ins:
#   targets         what cargo fuzz list prints
#   finding-TARGET  the input that fails the run of TARGET; it is saved as an artifact
#   slow-TARGET     the same input, but it was only slow: the run of TARGET passes
#   broken-TARGET   the run of TARGET fails without a finding, like a build error
#   fails           a call of cargo whose arguments contain this text fails
#   warns           cargo prints this text to standard error for fuzz/Cargo.toml

# The body of recipe NAME as a script in $TMP/fz/NAME.sh, with the version of cargo-fuzz
# filled in like just does it.
fz_recipe() {
  awk -v name="$1" '
    index($0, name ":") == 1 || index($0, name " ") == 1 { f = 1; next }
    f && /^[^ ]/ { exit }
    f { sub(/^    /, ""); print }' "$TMP/fz-app/justfile" |
    sed "s|{{cargo_fuzz}}|$FZ_TOOL|g" > "$TMP/fz/$1.sh"
  [ -s "$TMP/fz/$1.sh" ]
}

fz_setup() {
  mkdir -p "$TMP/fz/bin"
  render fz-app rust private || return 1
  FZ_TOOL=$(sed -n 's/^cargo_fuzz := "\(.*\)"$/\1/p' "$TMP/fz-app/justfile")
  for fs_recipe in fuzz fuzz-check setup format manifest-check; do
    fz_recipe "$fs_recipe" || return 1
  done
  cat > "$TMP/fz/bin/cargo" <<'EOF'
#!/bin/sh
printf 'cargo %s [warnings=%s]\n' "$*" "${CARGO_BUILD_WARNINGS:-}" >> "$FZ_CASE/calls"
case "$*" in
  *fuzz/Cargo.toml*) if [ -f "$FZ_CASE/warns" ]; then cat "$FZ_CASE/warns" >&2; fi ;;
esac
if [ -f "$FZ_CASE/fails" ]; then
  case "$*" in *"$(cat "$FZ_CASE/fails")"*) exit 101 ;; esac
fi
EOF
  # mise exec TOOL -- cargo fuzz list | run --sanitizer none TARGET FOLDER… -- FLAG…
  cat > "$TMP/fz/bin/mise" <<'EOF'
#!/bin/sh
printf 'mise %s\n' "$*" >> "$FZ_CASE/calls"
case $6 in
  list) cat "$FZ_CASE/targets" ;;
  run)
    target=$9
    [ ! -f "$FZ_CASE/broken-$target" ] || exit 1
    # A real run builds for seconds first. Here a finding could be as old as the time
    # mark of the recipe, so it gets a later time.
    if [ -f "$FZ_CASE/slow-$target" ]; then
      cp "$FZ_CASE/slow-$target" "fuzz/artifacts/$target/slow-unit-new"
      touch -t 203001010000 "fuzz/artifacts/$target/slow-unit-new"
    fi
    if [ -f "$FZ_CASE/finding-$target" ]; then
      cp "$FZ_CASE/finding-$target" "fuzz/artifacts/$target/crash-new"
      touch -t 203001010000 "fuzz/artifacts/$target/crash-new"
      exit 77
    fi ;;
esac
EOF
  printf '#!/bin/sh\necho "lefthook $*" >> "$FZ_CASE/calls"\n' > "$TMP/fz/bin/lefthook"
  chmod +x "$TMP/fz/bin/"*
}

# fz_case NAME [TARGET…] — a project; with targets it has a fuzz crate with a lock file.
fz_case() {
  fc_dir=$TMP/fz/$1
  shift
  mkdir -p "$fc_dir/project"
  : > "$fc_dir/calls"
  : > "$fc_dir/project/Cargo.toml"
  : > "$fc_dir/project/Cargo.lock"
  [ $# -gt 0 ] || return 0
  mkdir "$fc_dir/project/fuzz"
  : > "$fc_dir/project/fuzz/Cargo.toml"
  : > "$fc_dir/project/fuzz/Cargo.lock"
  printf '%s\n' "$@" > "$fc_dir/targets"
}

# fz_run NAME RC RECIPE [ARG] — the recipe exits with RC in the project of the case. -e:
# just stops a recipe at the first line that fails.
fz_run() {
  fr_case=$TMP/fz/$1 fr_want=$2 fr_recipe=$3
  shift 3
  (cd "$fr_case/project" && FZ_CASE=$fr_case PATH=$TMP/fz/bin:$PATH \
    $SH -e "$TMP/fz/$fr_recipe.sh" "$@") > "$fr_case/out" 2>&1 && fr_got=0 || fr_got=$?
  [ "$fr_got" = "$fr_want" ]
}

fz_says() { grep -qF -- "$2" "$TMP/fz/$1/out"; }
fz_called() { grep -qF -- "$2" "$TMP/fz/$1/calls"; }
fz_quiet() { [ ! -s "$TMP/fz/$1/calls" ]; }
# The calls of the case are exactly the lines CALL…, in this order.
fz_calls() {
  fa_case=$1
  shift
  printf '%s\n' "$@" | cmp -s - "$TMP/fz/$fa_case/calls"
}

run_fuzz_cases() {
  check "fuzz: recipes found" fz_setup
  check "fuzz: cargo-fuzz has an exact version" eval \
    'printf "%s\n" "$FZ_TOOL" | grep -qE "^cargo:cargo-fuzz@[0-9]+\.[0-9]+\.[0-9]+$"'
  check "fuzz: 20 seconds without an argument" whole_line fz-app/justfile "fuzz seconds='20':"
  check "fuzz: the argument is no text of the script" \
    line_before fz-app/justfile "fuzz seconds='20':" '[positional-arguments]'
  check "fuzz: check runs fuzz-check" line_after fz-app/justfile '    just lint' '    just fuzz-check'
  refute "fuzz: the gate does not fuzz" whole_line fz-app/justfile '    just fuzz'
  refute "fuzz: no project installs cargo-fuzz" contains fz-app/mise.toml 'cargo-fuzz'

  # No fuzz crate: fuzz names the way, everything else works as before.
  fz_case none
  check "fuzz: without a fuzz crate it fails" fz_run none 1 fuzz 20
  check "fuzz: and names the command that creates one" \
    fz_says none "mise exec '$FZ_TOOL' -- cargo fuzz init --fuzzing-workspace=true --target NAME"
  check "fuzz: nothing was started" fz_quiet none
  check "fuzz-check: without a fuzz crate it passes" fz_run none 0 fuzz-check
  check "fuzz-check: nothing was started" fz_quiet none
  fz_case none-setup
  check "setup without a fuzz crate" fz_run none-setup 0 setup
  check "setup without a fuzz crate: only the project" \
    fz_calls none-setup 'cargo fetch --locked [warnings=]' 'lefthook install'
  fz_case none-format
  check "format without a fuzz crate" fz_run none-format 0 format
  check "format without a fuzz crate: only the project" fz_calls none-format 'cargo fmt [warnings=]'
  fz_case none-manifest
  check "manifest-check without a fuzz crate" fz_run none-manifest 0 manifest-check
  check "manifest-check without a fuzz crate: only the project" fz_calls none-manifest \
    'cargo fetch --locked --color never --manifest-path Cargo.toml [warnings=]'

  # The time: a whole number from 1, anything else starts nothing and runs nowhere.
  fz_case seconds parse
  for fz_bad in '' 0 007 abc -3 1.5 '5 6' '5; touch pwned' '$(touch pwned)' "5' x"; do
    check "fuzz: seconds '$fz_bad' refused" fz_run seconds 1 fuzz "$fz_bad"
    check "fuzz: seconds '$fz_bad' explained" fz_says seconds 'must be a whole number from 1'
  done
  check "fuzz: refused seconds start nothing" fz_quiet seconds
  refute "fuzz: refused seconds are never a command" test -e "$TMP/fz/seconds/project/pwned"

  # Two sound targets, one with seeds.
  fz_case sound parse read
  mkdir -p "$TMP/fz/sound/project/fuzz/seeds/parse"
  check "fuzz: sound targets pass" fz_run sound 0 fuzz 5
  check "fuzz: checks the lock file, then runs every target without a sanitizer" fz_calls sound \
    'cargo fetch --locked --manifest-path fuzz/Cargo.toml [warnings=]' \
    "mise exec $FZ_TOOL -- cargo fuzz list" \
    "mise exec $FZ_TOOL -- cargo fuzz run --sanitizer none parse fuzz/corpus/parse fuzz/seeds/parse -- -max_total_time=5 -timeout=10" \
    "mise exec $FZ_TOOL -- cargo fuzz run --sanitizer none read fuzz/corpus/read -- -max_total_time=5 -timeout=10"
  check "fuzz: the folder for new inputs is there" test -d "$TMP/fz/sound/project/fuzz/corpus/read"
  refute "fuzz: no finding reported" fz_says sound 'as Base64'

  # A finding ends the run; its input is printed, an older one is not.
  fz_case finding parse read
  printf 'FUZ' > "$TMP/fz/finding/finding-parse"
  mkdir -p "$TMP/fz/finding/project/fuzz/artifacts/parse"
  printf 'old' > "$TMP/fz/finding/project/fuzz/artifacts/parse/crash-old"
  touch -t 202001010000 "$TMP/fz/finding/project/fuzz/artifacts/parse/crash-old"
  check "fuzz: a finding fails" fz_run finding 1 fuzz 5
  check "fuzz: the saved file is named" fz_says finding 'fuzz/artifacts/parse/crash-new as Base64:'
  check "fuzz: its content is printed" grep -qx 'RlVa' "$TMP/fz/finding/out"
  refute "fuzz: an older finding is not repeated" fz_says finding 'crash-old'
  refute "fuzz: the next target does not start" fz_called finding 'none read'

  # An input that took too long but ended: the fuzzer passes, the recipe does not.
  fz_case slow parse read
  printf 'FUZ' > "$TMP/fz/slow/slow-parse"
  check "fuzz: an input that is only slow fails" fz_run slow 1 fuzz 5
  check "fuzz: the slow input is printed" grep -qx 'RlVa' "$TMP/fz/slow/out"
  refute "fuzz: after a slow input the next target does not start" fz_called slow 'none read'

  # Failures that are no findings.
  fz_case broken parse
  : > "$TMP/fz/broken/broken-parse"
  check "fuzz: a run that fails without a finding fails" fz_run broken 1 fuzz 5
  refute "fuzz: and reports no input" fz_says broken 'as Base64'
  fz_case stale parse
  echo '--locked' > "$TMP/fz/stale/fails"
  check "fuzz: a stale lock file fails" fz_run stale 101 fuzz 5
  refute "fuzz: and nothing is fuzzed" fz_called stale 'cargo fuzz run'
  fz_case empty parse
  : > "$TMP/fz/empty/targets"
  check "fuzz: a fuzz crate without a target fails" fz_run empty 1 fuzz 5
  check "fuzz: and says so" fz_says empty 'names no target'
  fz_case nolist parse
  rm "$TMP/fz/nolist/targets"
  check "fuzz: a failed list of targets fails" fz_run nolist 1 fuzz 5
  refute "fuzz: and is not taken for an empty one" fz_says nolist 'names no target'

  # The gate sees the fuzz crate.
  fz_case gate parse
  check "fuzz-check: a sound fuzz crate passes" fz_run gate 0 fuzz-check
  check "fuzz-check: format, then clippy with warnings as errors" fz_calls gate \
    'cargo fmt --check --manifest-path fuzz/Cargo.toml [warnings=]' \
    'cargo clippy --all-targets --locked --manifest-path fuzz/Cargo.toml [warnings=deny]'
  for fz_step in fmt clippy; do
    fz_case "gate-$fz_step" parse
    echo "$fz_step" > "$TMP/fz/gate-$fz_step/fails"
    check "fuzz-check: a failed $fz_step fails" fz_run "gate-$fz_step" 101 fuzz-check
  done
  fz_case gate-manifest parse
  check "manifest-check: a sound fuzz crate passes" fz_run gate-manifest 0 manifest-check
  check "manifest-check: the project's manifest, then that of the fuzz crate" fz_calls gate-manifest \
    'cargo fetch --locked --color never --manifest-path Cargo.toml [warnings=]' \
    'cargo fetch --locked --color never --manifest-path fuzz/Cargo.toml [warnings=]'
  echo 'warning: Cargo.toml: unused manifest key: bins' > "$TMP/fz/gate-manifest/warns"
  check "manifest-check: a warning about the fuzz crate fails" fz_run gate-manifest 1 manifest-check
  check "manifest-check: the warning is shown" fz_says gate-manifest 'unused manifest key: bins'

  # setup and format take the fuzz crate along.
  fz_case setup parse
  check "setup with a fuzz crate" fz_run setup 0 setup
  check "setup with a fuzz crate: its lock file stays as it is" fz_calls setup \
    'cargo fetch --locked [warnings=]' \
    'cargo fetch --locked --manifest-path fuzz/Cargo.toml [warnings=]' 'lefthook install'
  fz_case setup-new parse
  rm "$TMP/fz/setup-new/project/fuzz/Cargo.lock"
  check "setup with a new fuzz crate" fz_run setup-new 0 setup
  check "setup with a new fuzz crate: creates its lock file" \
    fz_called setup-new 'cargo fetch --manifest-path fuzz/Cargo.toml'
  # A lock file left over from another branch is no fuzz crate.
  fz_case setup-lock parse
  rm "$TMP/fz/setup-lock/project/fuzz/Cargo.toml"
  check "setup with only a lock file in fuzz/" fz_run setup-lock 0 setup
  check "setup with only a lock file in fuzz/: only the project" \
    fz_calls setup-lock 'cargo fetch --locked [warnings=]' 'lefthook install'
  fz_case format parse
  check "format with a fuzz crate" fz_run format 0 format
  check "format with a fuzz crate: both" fz_calls format 'cargo fmt [warnings=]' \
    'cargo fmt --manifest-path fuzz/Cargo.toml [warnings=]'
}
