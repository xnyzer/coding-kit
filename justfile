# coding-kit — repo-level recipes
#
# `just --list` shows only the last comment line above a recipe, so that line is its
# summary and the details stand before it.

default:
    @just --list

# Install git hooks
setup:
    lefthook install

# The script tests run only when a change since the last commit touches what they test.
# Gate before every commit: repo validation, feature index, plugin script tests
check: validate features test-changed

# Everything, the script tests always — what CI runs
check-all: validate features test

# Check the feature files and the generated table in features/INDEX.md
features:
    sh plugins/coding-kit/template/core/scripts/features-index.sh check features

# Regenerate the table in features/INDEX.md from the feature files and align their H1
features-index:
    sh plugins/coding-kit/template/core/scripts/features-index.sh write features

# Repo validation: syntax, plugin and template contracts, privacy lint and blocklist
validate:
    uv run --with pyyaml python scripts/validate.py

# They run in parallel on the cores minus one (TEST_JOBS=1: one job at a time).
# Tests of the plugin scripts under dash and bash, plus mawk and gawk when installed
test:
    sh tests/template-sync/run.sh

# Which file touches which test group lives in scripts/script-tests.sh.
# Script tests of the groups a change since the last commit touches
test-changed:
    sh scripts/script-tests.sh

# For gh release create; the release flow is in CLAUDE.md.
# Print the release notes of a dated version from the CHANGELOG
[positional-arguments]
release-notes *args:
    @sh scripts/release-notes.sh "$@"

# Does the same as the release workflow; the tag goes in as an argument, not as text of
# the command.
# Publish the GitHub release of a pushed tag vX.Y.Z by hand
[positional-arguments]
publish-release tag:
    @sh scripts/publish-release.sh "$1"

# Version rule for plugin content: --staged (pre-commit) or --since <rev> (CI)
[positional-arguments]
version-rule *args:
    uv run python scripts/version-rule.py "$@"
