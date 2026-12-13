# Archive cases for tests/template-sync/run.sh — sourced, uses its helpers. They test the
# command pack of the template script scripts/release.sh with the real tar and zip, then the
# recipes dist and notices of the rust module (modules/rust/justfile) with stand-ins for
# cargo, just, mise, rustc and rustup. The group dist-go uses the helpers for the go module.
#
# A case is the folder $TMP/ds/NAME: project/ is the project, out is the output of the last
# run, calls logs the calls of the stand-ins. These files steer the stand-ins:
#   programs   the programs cargo build makes, one name per line
#   packages   what cargo tree prints: all packages of the program
#   own        the same for the packages of the project alone
#   noted      the packages cargo-about names in its notices
#   fails      a call that contains this text fails
#   sysroot/   the folder rustc names
#   bin/       stand-ins of this case alone

# The module whose scripts and recipes a case gets.
DS_MODULE=rust

# ds_case NAME — a project with what every archive needs.
ds_case() {
  dc_dir=$TMP/ds/$1
  mkdir -p "$dc_dir/project/scripts" "$dc_dir/sysroot/share/doc/rust"
  cp "$TEMPLATE/core/scripts/release.sh" "$TEMPLATE/modules/$DS_MODULE/files/scripts/"* \
    "$dc_dir/project/scripts/"
  echo 'Read me.' > "$dc_dir/project/README.md"
  echo 'Changes.' > "$dc_dir/project/CHANGELOG.md"
  echo 'License.' > "$dc_dir/project/LICENSE"
  echo 'Library.' > "$dc_dir/sysroot/share/doc/rust/COPYRIGHT-library.html"
  printf 'allow MIT\nallow Apache-2.0 WITH LLVM-exception\nallow MIT License\n' \
    > "$dc_dir/project/license-policy.txt"
  printf 'demo\n' > "$dc_dir/programs"
  echo 'demo v1.0.0 (/work/demo)' > "$dc_dir/own"
  : > "$dc_dir/packages"
  : > "$dc_dir/noted"
  : > "$dc_dir/calls"
}

ds_says() { grep -qF -- "$2" "$TMP/ds/$1/out"; }
ds_has() { [ -e "$TMP/ds/$1/project/$2" ]; }
ds_called() { grep -qF -- "$2" "$TMP/ds/$1/calls"; }
ds_quiet() { [ ! -s "$TMP/ds/$1/calls" ]; }

# ds_tar_is_bsdtar — the tar here lists ZIP files, too.
ds_tar_is_bsdtar() { case $(tar --version) in bsdtar*) ;; *) return 1 ;; esac; }

# ds_unpack NAME ARCHIVE — its content is in the folder x of the case afterwards.
ds_unpack() {
  rm -rf "$TMP/ds/$1/x"
  mkdir "$TMP/ds/$1/x"
  if ds_tar_is_bsdtar; then
    tar -x -f "$TMP/ds/$1/project/dist/$2" -C "$TMP/ds/$1/x"
  else
    case $2 in
      *.zip) unzip -q "$TMP/ds/$1/project/dist/$2" -d "$TMP/ds/$1/x" ;;
      *) tar -x -z -f "$TMP/ds/$1/project/dist/$2" -C "$TMP/ds/$1/x" ;;
    esac
  fi
}

# ds_holds NAME PATH… — the unpacked archive holds exactly these files.
ds_holds() {
  dh_name=$1
  shift
  (cd "$TMP/ds/$dh_name/x" && find . -type f | sed 's|^\./||' | LC_ALL=C sort) \
    > "$TMP/ds/$dh_name/files"
  printf '%s\n' "$@" | LC_ALL=C sort | cmp -s - "$TMP/ds/$dh_name/files"
}

# ds_sum_fits NAME ARCHIVE — its SHA-256 file names it without a folder and fits.
ds_sum_fits() (
  cd "$TMP/ds/$1/project/dist" || exit 1
  grep -qE "^[0-9a-f]{64} [ *]$2\$" "$2.sha256" || exit 1
  if command -v sha256sum > /dev/null; then
    sha256sum -c "$2.sha256"
  else
    shasum -a 256 -c "$2.sha256"
  fi
)

# ds_header NAME ARCHIVE OFFSET LENGTH — a field in the header of the first file of a
# .tar.gz, without the zero bytes that fill it.
ds_header() {
  gzip -dc "$TMP/ds/$1/project/dist/$2" | dd bs=1 skip="$3" count="$4" 2> /dev/null | tr -d '\000 '
}

# ds_pack NAME RC ARG… — the script exits with RC.
ds_pack() {
  dp_dir=$TMP/ds/$1 dp_want=$2
  shift 2
  (cd "$dp_dir/project" && $SH scripts/release.sh pack "$@") > "$dp_dir/out" 2>&1 &&
    dp_got=0 || dp_got=$?
  [ "$dp_got" = "$dp_want" ]
}

# ds_folder NAME FOLDER — FOLDER, below the case, holds a program and its notices.
ds_folder() {
  mkdir -p "$TMP/ds/$1/$2"
  echo 'echo "I run."' > "$TMP/ds/$1/$2/demo"
  chmod 755 "$TMP/ds/$1/$2/demo"
  echo 'Notices.' > "$TMP/ds/$1/$2/THIRD-PARTY-LICENSES.txt"
}

run_dist_pack_cases() {
  ds_case tar
  ds_folder tar 'my files/demo-linux-x64'
  ds_dir=$TMP/ds/tar
  # macOS keeps attributes twice unless told not to: in the header and in a file "._NAME".
  if command -v xattr > /dev/null; then
    check "pack: attribute set" xattr -w com.example.test 1 "$ds_dir/my files/demo-linux-x64/demo"
  fi
  mkdir "$ds_dir/project/LICENSES"
  echo 'MIT.' > "$ds_dir/project/LICENSES/MIT.txt"
  echo 'Notice.' > "$ds_dir/project/NOTICE"
  echo 'allow MIT' > "$ds_dir/project/license-policy.txt"
  check "pack: a folder becomes an archive" ds_pack tar 0 "$ds_dir/my files/demo-linux-x64"
  check "pack: and the archive is named" ds_says tar 'release: dist/demo-linux-x64.tar.gz'
  check "pack: nothing else is said" test "$(wc -l < "$ds_dir/out")" -eq 1
  check "pack: the checksum fits" ds_sum_fits tar demo-linux-x64.tar.gz
  check "pack: it unpacks" ds_unpack tar demo-linux-x64.tar.gz
  check "pack: programs, notices, texts and licenses in one folder" ds_holds tar \
    demo-linux-x64/demo demo-linux-x64/THIRD-PARTY-LICENSES.txt demo-linux-x64/README.md \
    demo-linux-x64/CHANGELOG.md demo-linux-x64/LICENSE demo-linux-x64/NOTICE \
    demo-linux-x64/LICENSES/MIT.txt
  check "pack: the program can still be run" test -x "$ds_dir/x/demo-linux-x64/demo"
  # Read from the raw archive: the tar of macOS does not list what it has added.
  for ds_extra in ._demo xattr; do
    refute "pack: nothing of macOS inside ($ds_extra)" eval \
      'gzip -dc "$ds_dir/project/dist/demo-linux-x64.tar.gz" | tr "\000" "\n" | grep -qF -- "$ds_extra"'
  done
  # Fields of the tar format: numbers of user and group, names of user and group.
  check "pack: the files belong to root" eval \
    'test "$(ds_header tar demo-linux-x64.tar.gz 108 16 | tr -d 0)" = "" && test "$(ds_header tar demo-linux-x64.tar.gz 108 16)" != ""'
  check "pack: no name of a user" eval 'test -z "$(ds_header tar demo-linux-x64.tar.gz 265 64)"'

  # Windows gets a ZIP file; what an earlier run packed is gone.
  ds_case zip
  ds_folder zip demo-windows-x64
  : > "$TMP/ds/zip/demo-windows-x64/old.exe"
  check "pack: a Windows folder becomes a ZIP file" ds_pack zip 0 ../demo-windows-x64
  check "pack: the ZIP file is named" ds_says zip 'release: dist/demo-windows-x64.zip'
  check "pack: it really is one" test "$(head -c 2 "$TMP/ds/zip/project/dist/demo-windows-x64.zip")" = PK
  check "pack: the checksum of the ZIP file fits" ds_sum_fits zip demo-windows-x64.zip
  rm "$TMP/ds/zip/demo-windows-x64/old.exe"
  check "pack: a ZIP file is replaced" ds_pack zip 0 ../demo-windows-x64
  check "pack: the ZIP file unpacks" ds_unpack zip demo-windows-x64.zip
  check "pack: and holds nothing old" ds_holds zip demo-windows-x64/demo \
    demo-windows-x64/THIRD-PARTY-LICENSES.txt demo-windows-x64/README.md \
    demo-windows-x64/CHANGELOG.md demo-windows-x64/LICENSE

  ds_case name
  ds_folder name demo-windows-tool-linux-x64
  check "pack: only the end of the name is the system" ds_pack name 0 ../demo-windows-tool-linux-x64
  check "pack: so Linux gets no ZIP file" ds_has name dist/demo-windows-tool-linux-x64.tar.gz

  # In Git Bash, tar is GNU tar; the one that writes ZIP files is that of Windows.
  ds_case gitbash
  ds_folder gitbash demo-windows-x64
  mkdir -p "$TMP/ds/gitbash/bin" "$TMP/ds/gitbash/windows/System32"
  printf '#!/bin/sh\necho "tar (GNU tar) 1.35"\n' > "$TMP/ds/gitbash/bin/tar"
  printf '#!/bin/sh\nexit 1\n' > "$TMP/ds/gitbash/bin/zip"
  cat > "$TMP/ds/gitbash/windows/System32/tar.exe" <<'EXE'
#!/bin/sh
if [ "$1" = --version ]; then echo "bsdtar 3.8.1"; else echo "made by Windows" > "$4"; fi
EXE
  chmod +x "$TMP/ds/gitbash/bin/"* "$TMP/ds/gitbash/windows/System32/tar.exe"
  check "pack: in Git Bash the tar of Windows packs" eval '(
    PATH=$TMP/ds/gitbash/bin:$PATH SYSTEMROOT=$TMP/ds/gitbash/windows
    export PATH SYSTEMROOT
    ds_pack gitbash 0 ../demo-windows-x64)'
  check "pack: and its file is the archive" \
    grep -qx 'made by Windows' "$TMP/ds/gitbash/project/dist/demo-windows-x64.zip"

  # What is missing stops it before there is an archive.
  for ds_file in README.md CHANGELOG.md; do
    ds_case "no-$ds_file"
    ds_folder "no-$ds_file" demo-linux-x64
    rm "$TMP/ds/no-$ds_file/project/$ds_file"
    check "pack: without $ds_file it fails" ds_pack "no-$ds_file" 1 ../demo-linux-x64
    check "pack: and names $ds_file" ds_says "no-$ds_file" "$ds_file is missing"
    refute "pack: without $ds_file no archive" ds_has "no-$ds_file" dist/demo-linux-x64.tar.gz
  done
  ds_case no-license
  ds_folder no-license demo-linux-x64
  rm "$TMP/ds/no-license/project/LICENSE"
  check "pack: without a license file it packs" ds_pack no-license 0 ../demo-linux-x64
  check "pack: and says so" ds_says no-license 'the project has no license file'
  check "pack: a folder that is not there fails" ds_pack no-license 1 ../demo-macos-x64
  check "pack: and is named" ds_says no-license 'there is no folder ../demo-macos-x64'
  check "pack: without a folder" ds_pack no-license 2
  check "pack: with two folders" ds_pack no-license 2 ../demo-linux-x64 ../demo-linux-x64
}

# The body of recipe NAME as the script $TMP/ds/MODULE-NAME.sh, with what just would fill
# in; {{{{ is how a justfile writes {{.
ds_recipe() {
  awk -v name="$1 " '
    index($0, name) == 1 { f = 1; next }
    f && /^[^ ]/ { exit }
    f { sub(/^    /, ""); print }' "$TMP/ds-$DS_MODULE/justfile" |
    sed -e "s|{{cargo_about}}|${DS_TOOL:-}|g" -e 's/{{{{/{{/g' > "$TMP/ds/$DS_MODULE-$1.sh"
  [ -s "$TMP/ds/$DS_MODULE-$1.sh" ]
}

# ds_stand_ins TOOL… — programs in $TMP/ds/bin that log their call and fail when the file
# fails of the case says so; the caller adds what else each of them does.
ds_stand_ins() {
  for dt_tool in "$@"; do
    cat > "$TMP/ds/bin/$dt_tool" <<EOF2
#!/bin/sh
set -eu
call="$dt_tool \$*"
printf '%s\n' "\$call" >> "\$DS_CASE/calls"
if [ -f "\$DS_CASE/fails" ]; then
  case \$call in *"\$(cat "\$DS_CASE/fails")"*) exit 101 ;; esac
fi
EOF2
  done
}

ds_setup() {
  mkdir -p "$TMP/ds/bin"
  render ds-rust rust public FRAGMENTS=release || return 1
  DS_TOOL=$(sed -n 's/^cargo_about := "\(.*\)"$/\1/p' "$TMP/ds-rust/justfile")
  ds_recipe dist && ds_recipe notices || return 1
  ds_stand_ins cargo just mise rustc rustup
  # cargo build --workspace --bins --release --locked --target TARGET --target-dir FOLDER …
  cat >> "$TMP/ds/bin/cargo" <<'EOF2'
case $1 in
  tree) case "$*" in *'--depth 0'*) cat "$DS_CASE/own" ;; *) cat "$DS_CASE/packages" ;; esac ;;
  build)
    # With one of these, Cargo would not look at the flags of the recipe.
    [ -z "${RUSTFLAGS+set}${CARGO_ENCODED_RUSTFLAGS+set}" ] || exit 99
    mkdir -p "$9/$7/release/build"
    : > "$9/$7/release/demo.d"
    while read -r program; do
      case $7 in *windows*) program=$program.exe ;; esac
      echo "program for $7" > "$9/$7/release/$program"
      chmod 755 "$9/$7/release/$program"
    done < "$DS_CASE/programs" ;;
esac
EOF2
  # just notices TARGET FILE
  echo 'shift; $DS_SH "$DS_RECIPES/rust-notices.sh" "$@"' >> "$TMP/ds/bin/just"
  # mise exec TOOL -- cargo about generate … --config FILE --output-file FILE TEMPLATE
  cat >> "$TMP/ds/bin/mise" <<'EOF2'
while [ $# -gt 1 ]; do
  case $1 in
    --target) target=$2 ;;
    --config) cp "$2" "$DS_CASE/about.toml" ;;
    --output-file) { echo "notices for $target"; cat "$DS_CASE/noted"; } > "$2" ;;
  esac
  shift
done
EOF2
  echo 'echo "$DS_CASE/sysroot"' >> "$TMP/ds/bin/rustc"
  chmod +x "$TMP/ds/bin/"*
}

# ds_run NAME RC RECIPE ARG… — the recipe exits with RC in the project of the case. It is
# not started with -e: just does not either when a recipe starts with a #! line.
ds_run() {
  dr_dir=$TMP/ds/$1 dr_want=$2 dr_recipe=$3
  shift 3
  (cd "$dr_dir/project" && DS_CASE=$dr_dir DS_RECIPES=$TMP/ds DS_SH=$SH PATH=$dr_dir/bin:$TMP/ds/bin:$PATH \
    $SH "$TMP/ds/$DS_MODULE-$dr_recipe.sh" "$@") > "$dr_dir/out" 2>&1 && dr_got=0 || dr_got=$?
  [ "$dr_got" = "$dr_want" ]
}

# ds_archives NAME FILE… — dist/ of the project holds exactly these files.
ds_archives() {
  da_name=$1
  shift
  ls "$TMP/ds/$da_name/project/dist" > "$TMP/ds/$da_name/list" 2> /dev/null || return 1
  printf '%s\n' "$@" | LC_ALL=C sort | cmp -s - "$TMP/ds/$da_name/list"
}

# ds_no_archive NAME — dist/ holds no archive and no checksum.
ds_no_archive() { ! ls "$TMP/ds/$1/project/dist" 2> /dev/null | grep -qE '\.(tar\.gz|zip|sha256)$'; }

run_dist_recipe_cases() {
  check "dist: recipes found" ds_setup
  check "dist: cargo-about has an exact version" eval \
    'printf "%s\n" "$DS_TOOL" | grep -qE "^github:EmbarkStudios/cargo-about@[0-9]+\.[0-9]+\.[0-9]+$"'
  refute "dist: no project installs cargo-about" contains ds-rust/mise.toml 'cargo-about'
  check "dist: this system without an argument" whole_line ds-rust/justfile 'dist *systems=this_system:'
  for ds_head in 'dist *systems=this_system:' 'notices target file:'; do
    check "dist: the arguments of ${ds_head%% *} are no text of the script" \
      line_before ds-rust/justfile "$ds_head" '[positional-arguments]'
  done
  mkdir "$TMP/ds-git"
  git -C "$TMP/ds-git" init -q
  cp "$TMP/ds-rust/.gitignore" "$TMP/ds-git/"
  check "dist: git ignores the archives" git -C "$TMP/ds-git" check-ignore -q dist/demo.tar.gz

  # Every system the release workflow names, in one run.
  ds_systems=$(sed -n 's/^ *systems: //p' "$TMP/ds-rust/.github/workflows/release.yml" | tr '\n' ' ')
  ds_case all
  printf 'demo\nsecond\n' > "$TMP/ds/all/programs"
  # $ds_systems unquoted: one argument for each system.
  check "dist: all systems of the workflow" ds_run all 0 dist $ds_systems
  check "dist: one archive with its checksum for each" ds_archives all \
    demo-app-linux-arm64.tar.gz demo-app-linux-arm64.tar.gz.sha256 \
    demo-app-linux-x64.tar.gz demo-app-linux-x64.tar.gz.sha256 \
    demo-app-macos-arm64.tar.gz demo-app-macos-arm64.tar.gz.sha256 \
    demo-app-macos-x64.tar.gz demo-app-macos-x64.tar.gz.sha256 \
    demo-app-windows-x64.zip demo-app-windows-x64.zip.sha256
  while IFS='|' read -r ds_system ds_target ds_ending ds_exe; do
    check "dist: $ds_system unpacks" ds_unpack all "demo-app-$ds_system.$ds_ending"
    ds_in=demo-app-$ds_system
    check "dist: $ds_system holds both programs, nothing else cargo leaves there" ds_holds all \
      "$ds_in/demo$ds_exe" "$ds_in/second$ds_exe" "$ds_in/THIRD-PARTY-LICENSES.txt" \
      "$ds_in/RUST-LIBRARY-LICENSES.html" "$ds_in/README.md" "$ds_in/CHANGELOG.md" "$ds_in/LICENSE"
    check "dist: $ds_system is built for $ds_target" \
      grep -qx "program for $ds_target" "$TMP/ds/all/x/$ds_in/demo$ds_exe"
    check "dist: $ds_system has its own notices" \
      grep -qx "notices for $ds_target" "$TMP/ds/all/x/$ds_in/THIRD-PARTY-LICENSES.txt"
    check "dist: $ds_system has the notices of the Rust library" \
      grep -qx 'Library.' "$TMP/ds/all/x/$ds_in/RUST-LIBRARY-LICENSES.html"
    check "dist: $ds_system gets the Rust library first" ds_called all "rustup target add $ds_target"
    check "dist: $ds_system is built from the lock file, in a folder of its own" ds_called all \
      "cargo build --workspace --bins --release --locked --target $ds_target --target-dir target/dist "
    case $ds_system in
      linux-*) check "dist: $ds_system has the notice of musl" \
        grep -q 'Rich Felker' "$TMP/ds/all/x/$ds_in/THIRD-PARTY-LICENSES.txt" ;;
      *) refute "dist: $ds_system has no notice of musl" \
        grep -q 'musl' "$TMP/ds/all/x/$ds_in/THIRD-PARTY-LICENSES.txt" ;;
    esac
  done <<'EOF2'
macos-arm64|aarch64-apple-darwin|tar.gz|
macos-x64|x86_64-apple-darwin|tar.gz|
linux-arm64|aarch64-unknown-linux-musl|tar.gz|
linux-x64|x86_64-unknown-linux-musl|tar.gz|
windows-x64|x86_64-pc-windows-msvc|zip|.exe
EOF2
  # The home folder as TOML: Windows names it in USERPROFILE, with backslashes.
  ds_case flags
  check "dist: on Windows" eval '(
    USERPROFILE="C:\Users\J \"x\" D"; export USERPROFILE; ds_run flags 0 dist windows-x64)'
  check "dist: no user name in the paths, no library from Microsoft" ds_called flags \
    'target.x86_64-pc-windows-msvc.rustflags=["--remap-path-prefix=C:\\Users\\J \"x\" D=~", "-C", "target-feature=+crt-static"]'
  check "dist: flags of the environment do not replace them" eval '(
    RUSTFLAGS=-Copt-level=1 CARGO_ENCODED_RUSTFLAGS=-Copt-level=1
    export RUSTFLAGS CARGO_ENCODED_RUSTFLAGS
    ds_run flags 0 dist linux-x64)'
  ds_case flags-home
  check "dist: elsewhere" eval '(
    unset USERPROFILE; HOME="/work/jo doe"; export HOME; ds_run flags-home 0 dist linux-x64)'
  check "dist: no user name either" ds_called flags-home \
    'target.x86_64-unknown-linux-musl.rustflags=["--remap-path-prefix=/work/jo doe=~", "-C", "target-feature=+crt-static"]'
  check "dist: the lock file is checked first" test "$(head -n 1 "$TMP/ds/all/calls")" = 'cargo fetch --locked'

  # An unknown system starts nothing and is never a command.
  ds_case unknown
  for ds_bad in '' plan9 linux Linux-x64 '$(touch pwned)' 'linux-x64; touch pwned' 'macos-x64 linux-x64'; do
    check "dist: system '$ds_bad' refused" ds_run unknown 1 dist linux-x64 "$ds_bad"
    check "dist: system '$ds_bad' named" ds_says unknown "dist: unknown system: $ds_bad"
  done
  check "dist: and the known ones, too" ds_says unknown \
    'known are macos-arm64, macos-x64, linux-x64, linux-arm64, windows-x64'
  check "dist: nothing was started" ds_quiet unknown
  refute "dist: no system ran as a command" ds_has unknown pwned

  # Nothing old gets into an archive or beside it; other files in dist/ stay.
  ds_case old
  mkdir -p "$TMP/ds/old/project/dist" "$TMP/ds/old/project/target/dist/x86_64-apple-darwin/release"
  for ds_file in dist/demo-app-linux-x64.tar.gz dist/demo-app-linux-x64.tar.gz.sha256 \
    dist/demo-app-windows-x64.zip dist/index.html target/dist/x86_64-apple-darwin/release/renamed; do
    echo old > "$TMP/ds/old/project/$ds_file"
    chmod 755 "$TMP/ds/old/project/$ds_file"
  done
  check "dist: a second run" ds_run old 0 dist macos-x64
  check "dist: removes the old archives, nothing else" ds_archives old \
    demo-app-macos-x64.tar.gz demo-app-macos-x64.tar.gz.sha256 index.html
  check "dist: the new archive unpacks" ds_unpack old demo-app-macos-x64.tar.gz
  refute "dist: a program of an earlier build stays out" test -e "$TMP/ds/old/x/demo-app-macos-x64/renamed"

  # A library: no program, no archive, no failure.
  ds_case library
  : > "$TMP/ds/library/programs"
  check "dist: a library passes" ds_run library 0 dist linux-x64
  check "dist: and the reason is given" ds_says library 'the project has no program'
  check "dist: a library has no archive" ds_no_archive library
  refute "dist: a library needs no notices" ds_called library 'just notices'

  # Whatever fails ends the recipe without an archive.
  while IFS='|' read -r ds_name ds_text; do
    ds_case "fails-$ds_name"
    echo "$ds_text" > "$TMP/ds/fails-$ds_name/fails"
    refute "dist: a failed $ds_name fails" ds_run "fails-$ds_name" 0 dist linux-x64
    check "dist: a failed $ds_name leaves no archive" ds_no_archive "fails-$ds_name"
  done <<'EOF2'
fetch|cargo fetch
target|rustup target add
build|cargo build
list|cargo tree
about|mise exec
sysroot|rustc
EOF2
  refute "dist: a stale lock file stops it before the build" ds_called fails-fetch 'cargo build'
  ds_case no-copy
  mkdir "$TMP/ds/no-copy/bin"
  printf '#!/bin/sh\ncase $1 in target/dist/*) exit 1 ;; esac\nexec "%s" "$@"\n' "$(command -v cp)" \
    > "$TMP/ds/no-copy/bin/cp"
  chmod +x "$TMP/ds/no-copy/bin/cp"
  refute "dist: a program that cannot be copied fails" ds_run no-copy 0 dist linux-x64
  check "dist: and leaves no archive" ds_no_archive no-copy
  ds_case no-library-text
  rm "$TMP/ds/no-library-text/sysroot/share/doc/rust/COPYRIGHT-library.html"
  refute "dist: without the notices of the Rust library it fails" ds_run no-library-text 0 dist linux-x64
  check "dist: and there is no archive" ds_no_archive no-library-text
}

# ds_accepts NAME LINE… — the settings cargo-about got are the fixed ones, the licenses of
# the policy and then exactly the lines.
ds_accepts() {
  dz_name=$1
  shift
  {
    printf '%s\n' 'accepted = ["MIT", "Apache-2.0 WITH LLVM-exception", ]' \
      'ignore-build-dependencies = true' 'ignore-dev-dependencies = true' 'private = { ignore = true }'
    [ $# -eq 0 ] || printf '%s\n' "$@"
  } | cmp -s - "$TMP/ds/$dz_name/about.toml"
}

run_notices_cases() {
  ds_case plain
  printf 'demo v1.0.0 (/work/demo)\tGPL-3.0-only\ngpl-lib v1.0.0\tGPL-3.0-only\n' > "$TMP/ds/plain/packages"
  echo '- gpl-lib 1.0.0 - https://example.com/gpl-lib' > "$TMP/ds/plain/noted"
  check "notices: written" ds_run plain 0 notices x86_64-apple-darwin notices.txt
  check "notices: only names of SPDX are allowed, no package by itself" ds_accepts plain
  check "notices: to the file" ds_has plain notices.txt
  check "notices: lists what goes into the program for that system" ds_called plain \
    'cargo tree --workspace --locked --edges normal --target x86_64-apple-darwin --prefix none --no-dedupe'
  check "notices: an unclear license is an error, nothing is downloaded" ds_called plain \
    "mise exec $DS_TOOL -- cargo about generate --workspace --locked --offline --fail --target x86_64-apple-darwin "
  check "notices: in the form of the project" ds_called plain '--output-file notices.txt scripts/notices.hbs'

  # A package with an except line may have the licenses it names, in every version.
  ds_case except
  printf 'except odd-lib reviewed by hand\nexcept gone-lib not used any more\n' \
    >> "$TMP/ds/except/project/license-policy.txt"
  printf '%s\t%s\n' 'odd-lib v1.0.0' '(GPL-3.0-only OR LGPL-2.1-only) AND NCSA' \
    'odd-lib v2.0.0' 'GPL-2.0-only WITH Classpath-exception-2.0/MIT' 'odd-lib-too v1.0.0' 'GPL-3.0-only' \
    > "$TMP/ds/except/packages"
  printf '%s\n' '- odd-lib 1.0.0' '- odd-lib 2.0.0' '- odd-lib-too 1.0.0' > "$TMP/ds/except/noted"
  check "notices: with an except line" ds_run except 0 notices x86_64-apple-darwin notices.txt
  check "notices: its licenses are accepted for this package alone" ds_accepts except '[odd-lib]' \
    'accepted = ["GPL-3.0-only", "LGPL-2.1-only", "NCSA", "GPL-2.0-only WITH Classpath-exception-2.0", "MIT", ]'

  # cargo-about has no text for a name that is not from SPDX and would only warn about it.
  ds_case custom
  printf 'allow LicenseRef-house\nexcept odd-lib reviewed by hand\n' \
    >> "$TMP/ds/custom/project/license-policy.txt"
  printf 'odd-lib v1.0.0\tNCSA AND LicenseRef-odd\n' > "$TMP/ds/custom/packages"
  echo '- odd-lib 1.0.0' > "$TMP/ds/custom/noted"
  check "notices: with names outside SPDX" ds_run custom 0 notices x86_64-apple-darwin notices.txt
  check "notices: they are never accepted" ds_accepts custom '[odd-lib]' 'accepted = ["NCSA", ]'

  # Every package of the program has to be in the notices, except for those of the project.
  ds_case missing
  printf '%s\tMIT\n' 'demo v1.0.0 (/work/demo)' 'demo v1.0.0 (/work/vendor/demo)' \
    'in-lib v1.0.0' 'in-lib v2.0.0' 'macros v1.0.0 (proc-macro)' > "$TMP/ds/missing/packages"
  printf '\n' >> "$TMP/ds/missing/packages"
  printf '%s\n' '- in-lib 1.0.0' '- macros 1.0.0 - https://example.com/macros' > "$TMP/ds/missing/noted"
  check "notices: a package that is missing fails" ds_run missing 1 notices x86_64-apple-darwin notices.txt
  check "notices: a missing version is named" ds_says missing 'notices: no license text for in-lib v2.0.0'
  check "notices: so is a library with the name of the project" ds_says missing \
    'notices: no license text for demo v1.0.0 (/work/vendor/demo)'
  check "notices: nothing else is" test "$(grep -c 'no license text' "$TMP/ds/missing/out")" = 2
  check "notices: and the usual reason is given" ds_says missing 'publish = false'
  check "dist: then there is no archive" eval \
    '! ds_run missing 0 dist macos-x64 && ds_no_archive missing'

  ds_case refused
  echo 'cargo about' > "$TMP/ds/refused/fails"
  check "notices: a refused license fails" ds_run refused 1 notices x86_64-apple-darwin notices.txt
  check "notices: and the place to allow it is named" ds_says refused 'add an allow line to license-policy.txt'

  # The real policy and the real form.
  ds_case real
  cp "$TEMPLATE/core/license-policy.txt" "$TMP/ds/real/project/"
  check "notices: with the policy of the template" ds_run real 0 notices x86_64-apple-darwin notices.txt
  for ds_license in MIT Apache-2.0 'Apache-2.0 WITH LLVM-exception' MPL-2.0 Zlib; do
    check "notices: the template allows $ds_license" grep -qF "\"$ds_license\", " "$TMP/ds/real/about.toml"
  done
  refute "notices: no name of the Python tools" grep -qE 'License|libpng' "$TMP/ds/real/about.toml"
  # {{name}} would turn quotes into &quot;, {{{name}}} leaves the text as it is.
  refute "notices: the form changes no character" grep -E '(^|[^{])[{][{][^{#/]' \
    "$TEMPLATE/modules/rust/files/scripts/notices.hbs"
}

run_dist_cases() {
  run_dist_pack_cases
  run_dist_recipe_cases
  run_notices_cases
}
