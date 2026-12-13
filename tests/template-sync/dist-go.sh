# Archive cases of the go module for tests/template-sync/run.sh — sourced, uses its helpers
# and those of dist.sh (ds_…). The recipes dist and notices (modules/go/justfile) and the
# script behind notices (modules/go/files/scripts/notices.sh) run with stand-ins for go and
# just.
#
# A case looks like one of dist.sh. These files steer the stand-ins here:
#   programs   the import paths of the programs, what go list finds and go build makes;
#              programs-GOOS, if there, replaces it for that system, and programs-c holds
#              those that are only there with CGO_ENABLED=1
#   packages   what go list -deps prints: module and version, folder of the module, folder
#              of the package, separated by tabs
#   systems    logs the system each call was for: CALL GOOS/GOARCH cgo=CGO_ENABLED
#   goroot/    the folder of Go

dg_setup() {
  mkdir -p "$TMP/ds/bin"
  render ds-go go public FRAGMENTS=release || return 1
  ds_recipe dist && ds_recipe notices || return 1
  ds_stand_ins go just
  for du_tool in go just; do
    echo 'echo "${1:-} ${GOOS:-}/${GOARCH:-} cgo=${CGO_ENABLED:-}" >> "$DS_CASE/systems"' \
      >> "$TMP/ds/bin/$du_tool"
  done
  # go build -trimpath -o FOLDER/ ./...
  cat >> "$TMP/ds/bin/go" <<'EOF2'
programs() {
  if [ -f "$DS_CASE/programs-$GOOS" ]; then
    cat "$DS_CASE/programs-$GOOS"
  else
    cat "$DS_CASE/programs"
  fi
  if [ "$CGO_ENABLED" = 1 ] && [ -f "$DS_CASE/programs-c" ]; then cat "$DS_CASE/programs-c"; fi
}
case "$1 $2" in
  'list -f') programs ;;
  'list -deps') cat "$DS_CASE/packages" ;;
  'build -trimpath')
    programs | while read -r program; do
      name=${program##*/}
      [ "$GOOS" != windows ] || name=$name.exe
      echo "program for $GOOS/$GOARCH" > "$4$name"
      chmod 755 "$4$name"
    done ;;
  'env GOVERSION') echo go1.99.1 ;;
  'env GOROOT') echo "$DS_CASE/goroot" ;;
  *) exit 99 ;;
esac
EOF2
  # just license-check, or just notices TARGET FILE
  echo 'if [ "$1" = notices ]; then shift; $DS_SH "$DS_RECIPES/go-notices.sh" "$@"; fi' \
    >> "$TMP/ds/bin/just"
  chmod +x "$TMP/ds/bin/"*
}

# dg_case NAME — a project with one program and no dependency.
dg_case() {
  ds_case "$1"
  mkdir "$TMP/ds/$1/goroot"
  echo 'License of Go.' > "$TMP/ds/$1/goroot/LICENSE"
  echo 'example.com/demo' > "$TMP/ds/$1/programs"
}

# dg_package NAME MODULE VERSION [PACKAGE] — a package of the module in the module cache;
# PACKAGE is its folder inside of the module.
dg_package() {
  dk_root=$TMP/ds/$1/cache/$2@$3
  mkdir -p "$dk_root${4:+/$4}"
  printf '%s %s\t%s\t%s\n' "$2" "$3" "$dk_root" "$dk_root${4:+/$4}" >> "$TMP/ds/$1/packages"
}

# dg_file NAME PATH — a file in the module cache that holds its own path.
dg_file() { echo "text of $2" > "$TMP/ds/$1/cache/$2"; }

# dg_headings NAME HEADING… — the notices have exactly these headings, in this order.
dg_headings() {
  dh_case=$1
  shift
  awk 'line && /^=+$/ { print heading } { line = (prev ~ /^=+$/); heading = $0; prev = $0 }' \
    "$TMP/ds/$dh_case/project/notices.txt" > "$TMP/ds/$dh_case/headings"
  printf '%s\n' "$@" | cmp -s - "$TMP/ds/$dh_case/headings"
}

dg_notes() { grep -qxF -- "$2" "$TMP/ds/$1/project/notices.txt"; }
dg_for() { grep -qxF -- "$2" "$TMP/ds/$1/systems"; }

run_dist_go_recipe_cases() {
  check "dist go: recipes found" dg_setup
  check "dist go: this system without an argument" whole_line ds-go/justfile 'dist *systems=this_system:'
  check "dist go: it is named like in the rust module" eval \
    'test "$(grep "^this_system := " "$TEMPLATE/modules/go/justfile")" = "$(grep "^this_system := " "$TEMPLATE/modules/rust/justfile")"'
  for dg_head in 'dist *systems=this_system:' 'notices target file:'; do
    check "dist go: the arguments of ${dg_head%% *} are no text of the script" \
      line_before ds-go/justfile "$dg_head" '[positional-arguments]'
  done
  check "dist go: notices runs its script" line_after ds-go/justfile 'notices target file:' \
    '    sh scripts/notices.sh "$1" "$2"'
  mkdir "$TMP/ds-git-go"
  git -C "$TMP/ds-git-go" init -q
  cp "$TMP/ds-go/.gitignore" "$TMP/ds-git-go/"
  check "dist go: git ignores the archives" git -C "$TMP/ds-git-go" check-ignore -q dist/demo.tar.gz

  # Every system the release workflow names, in one run.
  dg_systems=$(sed -n 's/^ *systems: //p' "$TMP/ds-go/.github/workflows/release.yml" | tr '\n' ' ')
  dg_case go-all
  echo 'example.com/demo/cmd/second' >> "$TMP/ds/go-all/programs"
  # $dg_systems unquoted: one argument for each system.
  check "dist go: all systems of the workflow" ds_run go-all 0 dist $dg_systems
  check "dist go: one archive with its checksum for each" ds_archives go-all \
    demo-app-linux-arm64.tar.gz demo-app-linux-arm64.tar.gz.sha256 \
    demo-app-linux-x64.tar.gz demo-app-linux-x64.tar.gz.sha256 \
    demo-app-macos-arm64.tar.gz demo-app-macos-arm64.tar.gz.sha256 \
    demo-app-macos-x64.tar.gz demo-app-macos-x64.tar.gz.sha256 \
    demo-app-windows-x64.zip demo-app-windows-x64.zip.sha256
  while IFS='|' read -r dg_system dg_target dg_ending dg_exe; do
    check "dist go: $dg_system unpacks" ds_unpack go-all "demo-app-$dg_system.$dg_ending"
    dg_in=demo-app-$dg_system
    check "dist go: $dg_system holds both programs" ds_holds go-all "$dg_in/demo$dg_exe" \
      "$dg_in/second$dg_exe" "$dg_in/THIRD-PARTY-LICENSES.txt" "$dg_in/README.md" \
      "$dg_in/CHANGELOG.md" "$dg_in/LICENSE"
    check "dist go: $dg_system is built for $dg_target" \
      grep -qx "program for $dg_target" "$TMP/ds/go-all/x/$dg_in/demo$dg_exe"
    for dg_call in build license-check list; do
      check "dist go: $dg_system: $dg_call is for it, without C" dg_for go-all "$dg_call $dg_target cgo=0"
    done
  done <<'EOF2'
macos-arm64|darwin/arm64|tar.gz|
macos-x64|darwin/amd64|tar.gz|
linux-arm64|linux/arm64|tar.gz|
linux-x64|linux/amd64|tar.gz|
windows-x64|windows/amd64|zip|.exe
EOF2
  check "dist go: no path of this machine in a program" ds_called go-all 'go build -trimpath -o '
  check "dist go: looks for programs alone" ds_called go-all \
    'go list -f {{if eq .Name "main"}}{{if or .GoFiles .CgoFiles}}{{.ImportPath}}{{end}}{{end}} ./...'
  dg_case go-cgo
  check "dist go: a project can ask for C" eval \
    '(CGO_ENABLED=1; export CGO_ENABLED; ds_run go-cgo 0 dist linux-x64)'
  for dg_call in build license-check list; do
    check "dist go: then $dg_call is with C" dg_for go-cgo "$dg_call linux/amd64 cgo=1"
  done

  # Without C, go list says nothing about a program that consists of it.
  dg_case go-needs-c
  echo 'example.com/demo/cmd/native' > "$TMP/ds/go-needs-c/programs-c"
  check "dist go: a program that needs C fails" ds_run go-needs-c 1 dist linux-x64
  check "dist go: it is named" ds_says go-needs-c 'example.com/demo/cmd/native'
  check "dist go: so is the way out" ds_says go-needs-c 'CGO_ENABLED=1'
  check "dist go: and there is no archive" ds_no_archive go-needs-c
  : > "$TMP/ds/go-needs-c/programs"
  check "dist go: also when it is the only program" ds_run go-needs-c 1 dist linux-x64
  check "dist go: with C it is built" eval \
    '(CGO_ENABLED=1; export CGO_ENABLED; ds_run go-needs-c 0 dist linux-x64)'
  check "dist go: and packed" eval \
    'ds_unpack go-needs-c demo-app-linux-x64.tar.gz && test -x "$TMP/ds/go-needs-c/x/demo-app-linux-x64/native"'

  # A program only one system has.
  dg_case go-one-system
  : > "$TMP/ds/go-one-system/programs-darwin"
  check "dist go: a system without a program does not stop the others" \
    ds_run go-one-system 0 dist macos-arm64 linux-x64
  check "dist go: the others get their archive" ds_archives go-one-system \
    demo-app-linux-x64.tar.gz demo-app-linux-x64.tar.gz.sha256
  check "dist go: the one without is named" ds_says go-one-system 'no program for macos-arm64'
  refute "dist go: no other is" ds_says go-one-system 'no program for linux-x64'

  # An unknown system starts nothing and is never a command.
  dg_case go-unknown
  for dg_bad in '' plan9 windows/amd64 '$(touch pwned)' 'linux-x64; touch pwned' 'macos-x64 linux-x64'; do
    check "dist go: system '$dg_bad' refused" ds_run go-unknown 1 dist linux-x64 "$dg_bad"
    check "dist go: system '$dg_bad' named" ds_says go-unknown "dist: unknown system: $dg_bad"
  done
  check "dist go: nothing was started" ds_quiet go-unknown
  refute "dist go: no system ran as a command" ds_has go-unknown pwned

  # Nothing old stays beside the new archive; other files in dist/ do.
  dg_case go-old
  mkdir -p "$TMP/ds/go-old/project/dist"
  for dg_file in demo-app-linux-x64.tar.gz demo-app-linux-x64.tar.gz.sha256 demo-app-windows-x64.zip index.html; do
    echo old > "$TMP/ds/go-old/project/dist/$dg_file"
  done
  check "dist go: a second run" ds_run go-old 0 dist macos-x64
  check "dist go: removes the old archives, nothing else" ds_archives go-old \
    demo-app-macos-x64.tar.gz demo-app-macos-x64.tar.gz.sha256 index.html

  dg_case go-library
  : > "$TMP/ds/go-library/programs"
  check "dist go: a library passes" ds_run go-library 0 dist linux-x64
  check "dist go: and the reason is given" ds_says go-library 'the project has no program'
  check "dist go: a library has no archive" ds_no_archive go-library
  refute "dist go: a library is not built" ds_called go-library 'go build'

  # Go overwrites the first of two programs with the same name without a word.
  dg_case go-twice
  printf 'example.com/demo/a/tool\nexample.com/demo/b/tool\n' > "$TMP/ds/go-twice/programs"
  check "dist go: two programs with the same name fail" ds_run go-twice 1 dist linux-x64
  check "dist go: and are named" ds_says go-twice 'example.com/demo/b/tool'
  check "dist go: and there is no archive" ds_no_archive go-twice

  # Whatever fails ends the recipe without an archive.
  while IFS='|' read -r dg_name dg_text; do
    dg_case "go-fails-$dg_name"
    echo "$dg_text" > "$TMP/ds/go-fails-$dg_name/fails"
    refute "dist go: a failed $dg_name fails" ds_run "go-fails-$dg_name" 0 dist linux-x64
    check "dist go: a failed $dg_name leaves no archive" ds_no_archive "go-fails-$dg_name"
  done <<'EOF2'
programs|go list -f
build|go build
license-check|just license-check
modules|go list -deps
version|go env
EOF2
}

run_go_notices_cases() {
  dg_case go-none
  check "notices go: without a dependency" ds_run go-none 0 notices linux/amd64 notices.txt
  check "notices go: only Go itself" dg_headings go-none \
    'Standard library and runtime of Go, go1.99.1 - LICENSE'
  check "notices go: with its license" dg_notes go-none 'License of Go.'
  check "notices go: asks for module, its folder and that of the package" ds_called go-none \
    'go list -deps -f {{with .Module}}{{if not .Main}}{{.Path}} {{.Version}}{{"\t"}}{{.Dir}}{{"\t"}}{{$.Dir}}{{end}}{{end}} ./...'

  # All license and notice files of a module, each once, also those beside a package.
  dg_case go-files
  dg_package go-files example.com/b v1.0.0
  dg_package go-files example.com/a v2.1.0 one/deep
  dg_package go-files example.com/a v2.1.0 two
  for dg_name in COPYING LICENSE LICENSE.libyaml License.txt NOTICE.md PATENTS UNLICENSE \
    README.md license.go notice.go main.go my-license one/LICENSE-MIT one/copyright.txt \
    one/deep/licence one/deep/Unlicense two/NOTICE two/Copying two/patents.md two/Notice.txt; do
    dg_file go-files "example.com/a@v2.1.0/$dg_name"
  done
  mkdir "$TMP/ds/go-files/cache/example.com/a@v2.1.0/LICENSES" "$TMP/ds/go-files/cache/example.com/a@v2.1.0/three"
  dg_file go-files example.com/a@v2.1.0/three/LICENSE
  dg_file go-files example.com/b@v1.0.0/COPYRIGHT
  dg_file go-files example.com/LICENSE
  check "notices go: with two modules" ds_run go-files 0 notices linux/amd64 notices.txt
  # Sorted, because the order of the files in a folder is up to the locale of the machine.
  dg_headings go-files
  LC_ALL=C sort "$TMP/ds/go-files/headings" > "$TMP/ds/go-files/sorted"
  check "notices go: every text of the packages in the program, and no other" cmp -s - \
    "$TMP/ds/go-files/sorted" <<'EOF2'
Standard library and runtime of Go, go1.99.1 - LICENSE
example.com/a v2.1.0 - COPYING
example.com/a v2.1.0 - LICENSE
example.com/a v2.1.0 - LICENSE.libyaml
example.com/a v2.1.0 - License.txt
example.com/a v2.1.0 - NOTICE.md
example.com/a v2.1.0 - PATENTS
example.com/a v2.1.0 - UNLICENSE
example.com/a v2.1.0 - one/LICENSE-MIT
example.com/a v2.1.0 - one/copyright.txt
example.com/a v2.1.0 - one/deep/Unlicense
example.com/a v2.1.0 - one/deep/licence
example.com/a v2.1.0 - two/Copying
example.com/a v2.1.0 - two/NOTICE
example.com/a v2.1.0 - two/Notice.txt
example.com/a v2.1.0 - two/patents.md
example.com/b v1.0.0 - COPYRIGHT
EOF2
  check "notices go: the text follows its heading" dg_notes go-files \
    'text of example.com/a@v2.1.0/one/LICENSE-MIT'

  # A vendor folder: go list names no folder for the module.
  dg_case go-vendor
  mkdir -p "$TMP/ds/go-vendor/project/vendor/example.com/a/sub"
  echo 'vendored' > "$TMP/ds/go-vendor/project/vendor/example.com/a/LICENSE"
  echo 'not a module' > "$TMP/ds/go-vendor/project/vendor/example.com/LICENSE"
  printf 'example.com/a v1.0.0\t\t%s\n' "$TMP/ds/go-vendor/project/vendor/example.com/a/sub" \
    > "$TMP/ds/go-vendor/packages"
  check "notices go: with a vendor folder" ds_run go-vendor 0 notices linux/amd64 notices.txt
  check "notices go: finds the license there" dg_headings go-vendor \
    'Standard library and runtime of Go, go1.99.1 - LICENSE' 'example.com/a v1.0.0 - LICENSE'

  # Windows: paths with backslashes.
  dg_case go-backslash
  dg_package go-backslash example.com/a v1.0.0 sub
  dg_file go-backslash example.com/a@v1.0.0/LICENSE
  tr / '\\' < "$TMP/ds/go-backslash/packages" | sed 's/^example.com\\a/example.com\/a/' > "$TMP/ds/go-backslash/new"
  mv "$TMP/ds/go-backslash/new" "$TMP/ds/go-backslash/packages"
  check "notices go: paths with backslashes" ds_run go-backslash 0 notices windows/amd64 notices.txt
  check "notices go: lead to the license" dg_headings go-backslash \
    'Standard library and runtime of Go, go1.99.1 - LICENSE' 'example.com/a v1.0.0 - LICENSE'

  # A module without a text is an error, whatever its neighbours have.
  dg_case go-missing
  dg_package go-missing example.com/a v1.0.0
  dg_package go-missing example.com/a-too v1.0.0
  dg_package go-missing example.com/c v0.1.0 sub
  dg_file go-missing example.com/a@v1.0.0/LICENSE
  dg_file go-missing example.com/a-too@v1.0.0/README.md
  check "notices go: a module without a license file fails" ds_run go-missing 1 notices linux/amd64 notices.txt
  check "notices go: it is named" ds_says go-missing 'notices: no license file in example.com/a-too v1.0.0'
  check "notices go: so is the next" ds_says go-missing 'notices: no license file in example.com/c v0.1.0'
  check "notices go: the one that has one is not" test "$(grep -c 'no license file' "$TMP/ds/go-missing/out")" = 2

  for dg_usage in '' linux/amd64 'linux/amd64 a b'; do
    # $dg_usage unquoted: the words are the arguments.
    check "notices go: wrong arguments '$dg_usage'" eval '(
      cd "$TMP/ds/go-none/project" && $SH scripts/notices.sh $dg_usage > /dev/null 2>&1; [ $? = 2 ])'
  done
}

run_dist_go_cases() {
  DS_MODULE=go
  run_dist_go_recipe_cases
  run_go_notices_cases
  DS_MODULE=rust
}
