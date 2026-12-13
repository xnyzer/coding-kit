#!/bin/sh
# Release helper — says whether a version is ready to be released and prints the text of
# its release. It only reads.
#
#   sh scripts/release.sh check TAG [VERSIONS]
#   sh scripts/release.sh notes TAG
#
# TAG has the form vX.Y.Z: three numbers without leading zeros and without a suffix such
# as -rc.1.
#
#   check  CHANGELOG.md must have a section for the version, and every version in VERSIONS
#          must be that of the tag. `just release-check` fills VERSIONS: one line
#          "<place> <version>" for each place of the project that names its version. A
#          project that has none in a file (go, docs-only) leaves VERSIONS out; an empty
#          one is a finding. All findings are reported, not only the first.
#   notes  prints the section without its heading and without blank lines around it.
#
# The section of a version starts with the heading "## [X.Y.Z] - YYYY-MM-DD" and ends at
# the next heading of that level; a line inside a code block or an HTML comment is no
# heading. It needs content: headings, HTML comments and link definitions such as
# "[1.2.0]: https://…" alone are none. Other sections, "## [Unreleased]" included, do not
# matter.
#
# Exit code: 0 when all is well, 1 on a finding, 2 for wrong arguments. Messages about
# findings go to standard error.
set -eu

case ${1:-}:$# in
  check:2 | check:3 | notes:2) ;;
  *)
    echo "usage: sh scripts/release.sh check TAG [VERSIONS] | notes TAG" >&2
    exit 2 ;;
esac
command=$1
tag=$2

# One line of exactly this form; a second line in the argument is refused, too.
if ! printf '%s\n' "$tag" | awk '
  !/^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$/ { bad = 1 }
  END { exit bad || NR != 1 }'; then
  printf 'release: the tag must have the form vX.Y.Z, such as v1.2.0, not: %s\n' "$tag" >&2
  exit 1
fi
version=${tag#v}

cd "$(dirname "$0")/.."

# Prints the text of the section; without a sound section it says why and fails.
print_section() {
  if [ ! -r CHANGELOG.md ]; then
    printf 'release: CHANGELOG.md is missing; it needs a section "## [%s] - YYYY-MM-DD"\n' \
      "$version" >&2
    return 1
  fi
  awk -v version="$version" '
    function fail(message) {
      print "release: CHANGELOG.md " message | "cat 1>&2"
      failed = 1
      exit 1
    }

    # What LINE is: "text", "code" or "comment". BLOCK remembers what is still open: the
    # fence of a code block, which ends with a line of the same characters, at least as
    # many, or "<!--", which ends with the line that holds "-->".
    function kind_of(line,    fence, rest) {
      if (block == "<!--" || (block == "" && line ~ /^ ? ? ?<!--/)) {
        block = index(line, "-->") ? "" : "<!--"
        return "comment"
      }
      if (match(line, /^ ? ? ?(```+|~~~+)/)) {
        fence = substr(line, 1, RLENGTH)
        sub(/^ +/, "", fence)
        rest = substr(line, RLENGTH + 1)
        if (block == "") {
          # ```code``` within one line of text opens no block.
          if (fence ~ /^`/ && index(rest, "`")) return "text"
          block = fence
        } else if (index(fence, block) == 1 && rest ~ /^[ \t]*$/) {
          block = ""
        }
        return "code"
      }
      return block == "" ? "text" : "code"
    }

    BEGIN {
      start = "## [" version "]"
      date = "[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]"
    }

    {
      sub(/\r$/, "")
      kind = kind_of($0)
    }

    kind == "text" && /^## / {
      if (found) exit
      if (index($0, start) != 1) next
      if (substr($0, length(start) + 1) !~ ("^ - " date "[ \t]*$"))
        fail("has no date for the version, the heading must be \"" start " - YYYY-MM-DD\": " $0)
      found = 1
      next
    }

    found {
      lines[++count] = $0
      if (kind == "code") has_content = 1
      if (kind == "text" && $0 !~ /^[ \t]*$/ && $0 !~ /^#+[ \t]/ && $0 !~ /^\[[^]]*\]:/)
        has_content = 1
    }

    END {
      if (failed) exit 1
      if (!found) fail("has no section \"" start " - YYYY-MM-DD\"")
      if (block != "") fail("has a code block or a comment without an end in \"" start "\"")
      if (!has_content) fail("says nothing about the version: the section \"" start "\" is empty")
      first = 1
      while (lines[first] ~ /^[ \t]*$/) first++
      while (lines[count] ~ /^[ \t]*$/) count--
      for (i = first; i <= count; i++) print lines[i]
    }' CHANGELOG.md
}

# Every line of VERSIONS must end with the version of the tag.
check_versions() {  # VERSIONS
  printf '%s\n' "$1" | awk -v version="$version" '
    function report(message) {
      print "release: " message | "cat 1>&2"
      failed = 1
    }

    NF == 1 { report("no version found in " $1) }
    NF > 1 && $NF != version {
      place = $0
      sub(/[ \t]+[^ \t]+[ \t]*$/, "", place)
      report(place " has version " $NF ", but the tag says " version)
    }
    NF { count++ }

    END {
      if (!count) report("the project names no version")
      exit failed
    }'
}

if [ "$command" = notes ]; then
  print_section
  exit
fi

failed=no
print_section > /dev/null || failed=yes
if [ $# -eq 3 ]; then check_versions "$3" || failed=yes; fi
[ "$failed" = no ] || exit 1
printf 'release: %s passed the release check\n' "$tag"
