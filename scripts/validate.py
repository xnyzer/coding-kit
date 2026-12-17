#!/usr/bin/env python3
"""Repo validation: file syntax, plugin/marketplace/skill/agent contracts, privacy lint, the
bundled template (placeholder registry, paired fragment/section markers, the
standards-fragment catalog, detection signals, and the contract between skills and
MANIFEST), the kit's global rules, and the repo setting that keeps the template's
CLAUDE.md out of sessions in this repo.

Run via `just check` (uv provides PyYAML). Exits non-zero on any finding.
"""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys
import tomllib
from pathlib import Path

import yaml

REPO_ROOT = Path(__file__).resolve().parent.parent
PLUGIN_ROOT = REPO_ROOT / "plugins" / "coding-kit"
TEMPLATE_ROOT = PLUGIN_ROOT / "template"
MANIFEST_PATH = TEMPLATE_ROOT / "MANIFEST.md"
CATALOG_DIR = TEMPLATE_ROOT / "modules" / "standards"

SKIP_DIRS = {".git", "node_modules", ".venv", "private"}
SKIP_FILES = {"mise.lock"}

KNOWN_HOOK_EVENTS = {
    "PreToolUse",
    "PostToolUse",
    "UserPromptSubmit",
    "Notification",
    "Stop",
    "SubagentStop",
    "SessionStart",
    "SessionEnd",
    "PreCompact",
}

# Placeholders are UPPERCASE tokens in double braces; GitHub Actions' github.*
# expressions are lowercase and never match. The registry lives in the template
# MANIFEST (## Placeholders). Template content and Markdown docs (skills, changelog,
# progress) may use or name registered tokens; every other file ships none.
PLACEHOLDER_RE = re.compile(r"\{\{\s*([A-Z][A-Z0-9_]*)\s*\}\}")
PLACEHOLDER_SECTION_RE = re.compile(r"^## Placeholders[ \t]*$(.*?)(?=^## |\Z)", re.M | re.S)
PLACEHOLDER_ROW_RE = re.compile(r"^\|\s*`\{\{([A-Z][A-Z0-9_]*)\}\}`\s*\|", re.M)

ABS_PATH_RE = re.compile(r"/(?:Users|home)/[A-Za-z0-9_.-]+")
IPV4_RE = re.compile(r"\b(?:\d{1,3}\.){3}\d{1,3}\b")
ALLOWED_IPS = {"0.0.0.0", "127.0.0.1", "255.255.255.255"}
ALLOWED_IP_PREFIXES = ("192.0.2.", "198.51.100.", "203.0.113.")  # RFC 5737 doc ranges
# Email addresses follow the rules of the template's privacy lint
# (core/scripts/privacy-lint.sh); tests/privacy-cases.txt holds the cases both must pass.
# The pattern is the lint's: the last label is alphabetic, which keeps version pins like
# tool@1.2.3 from matching.
EMAIL_RE = re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z][A-Za-z]+")
# The same pattern where no character of an address stands right before: a search then
# tries each run of such characters once instead of at every character, which keeps it
# linear on long tokens without an @ (hashes, minified code).
EMAIL_WORD_RE = re.compile(r"(?<![A-Za-z0-9._%+-])" + EMAIL_RE.pattern)
# Letters or digits right after the host, also behind -, _ or ., continue it: an SSH
# alias such as git@github.com-<name> is another address than git@github.com.
HOST_CONTINUATION_RE = re.compile(r"(?:[-_.]*[A-Za-z0-9]+)+")
# Blanks, quotes and brackets end the word in front of an address, and so does the end of
# a line. When that word holds a URL, what stands between :// and the address (a user
# name, a password) is part of it — unless a /, ? or # of the URL stands between, which
# puts the address in the path or query. Each of these characters stops the part of a
# URL in front of an address; an address itself holds none of them.
URL_PART_STOPS = frozenset(" \t\n\"'`<>()[]{}/?#")
# Documentation values: GitHub noreply addresses and anthropic.com (the Co-Authored-By
# trailer), example.com, example.net, example.org with their subdomains and the reserved
# top-level domains — matched against the whole address, from @ or a dot on.
ALLOWED_EMAIL_RE = re.compile(
    r"@(?:users\.noreply\.github\.com|anthropic\.com)$"
    r"|[@.]example\.(?:com|net|org)$"
    r"|\.(?:example|test|invalid|localhost)$"
)
# The SSH user of the public git hosts in remote URLs (git@github.com:owner/repo.git) —
# a fixed account name, not a person's address. One entry per host template-sync.sh
# recognizes (MANIFEST § Hosts); the privacy lint holds the same list.
SSH_USERS = {
    "git@github.com",
    "git@ssh.github.com",
    "git@gitlab.com",
    "git@codeberg.org",
    "git@ssh.dev.azure.com",
}
PRIVACY_CASES = REPO_ROOT / "tests" / "privacy-cases.txt"

# Private name blocklist: gitignored, so absent in CI — the check silently skips there.
# One term per line; `#` starts a comment. The file itself is never scanned (private/ is
# in SKIP_DIRS), so listed terms never leak through validator output in CI.
BLOCKLIST_FILE = REPO_ROOT / "private" / "blocklist.txt"

# Real fragment/section markers use lowercase-kebab names; documentation placeholders
# (`fragment:NAME`, `section:<name>`) are uppercase or bracketed and never match.
PAIRED_MARKER_RE = re.compile(r"<!--\s*(/?)(fragment|section):([a-z0-9][a-z0-9-]*)\s*-->")
STANDARDS_DECL_RE = re.compile(r"Standards fragments:(.*)")
CATALOG_SECTION_RE = re.compile(r"^## Catalog[ \t]*$(.*?)(?=^## |\Z)", re.MULTILINE | re.DOTALL)
CATALOG_ROW_RE = re.compile(r"^\|\s*`([a-z0-9][a-z0-9-]*)`\s*\|", re.MULTILINE)

# Contract between the skills and the bundled template (MANIFEST.md).
MANIFEST_FORMAT_RE = re.compile(r"^`manifest-format: (\d+)`", re.MULTILINE)
SKILL_FORMAT_CLAIM_RE = re.compile(r"kann\s+Format\s+`(\d+)`")
CORE_ROW_RE = re.compile(r"^\|\s*`(core/[^`]+)`\s*\|\s*(`[^`]+`|same path)\s*\|", re.MULTILINE)
CORE_POLICY_ROW_RE = re.compile(r"^\|\s*`(core/[^`]+)`\s*\|[^|]*\|([^|]*)\|", re.MULTILINE)
# The marker of a list target (MANIFEST § Markers), on a line of its own as template-sync.sh
# reads it.
UNION_MARKER_RE = re.compile(r"^[ \t]*#[ \t]*template:union[ \t]*$", re.MULTILINE)
SEED_ROW_RE = re.compile(r"^\|\s*`(core/[^`]+)`\s*\|(.*)\|[ \t]*$", re.MULTILINE)
SECTION_NAME_RE = re.compile(r"`([a-z0-9][a-z0-9-]*)`")
# A row of the zone dependency table in MANIFEST § Seed sections: `zone` | `target`, ….
ZONE_DEP_ROW_RE = re.compile(r"^\|\s*`([a-z0-9][a-z0-9-]*)`\s*\|(.*)\|[ \t]*$", re.MULTILINE)
TARGET_NAME_RE = re.compile(r"`([^`]+)`")
OPTIONAL_USED_RE = re.compile(r"template:optional:NAME[^\n]*?\(used:([^)]*)\)")
# template:optional markers in both forms of MANIFEST § Markers: a whole marker line
# (OPTIONAL_LINE_RE below, OPTIONAL_HASH_LINE_RE), a marker with a valid name anywhere in
# a line (OPTIONAL_ANYWHERE_RE) and a line that starts like a marker, whatever its name
# (OPTIONAL_LINE_LIKE_RE).
OPTIONAL_ANYWHERE_RE = re.compile(r"(<!--|#)\s*/?template:optional:[a-z0-9][a-z0-9-]*")
OPTIONAL_LINE_LIKE_RE = re.compile(r"^\s*(<!--|#)\s*/?template:optional:")
OPTIONAL_HASH_LINE_RE = re.compile(r"^\s*#\s*(/?)template:optional:([a-z0-9][a-z0-9-]*)\s*$")
OPTIONAL_NAMED_RE = re.compile(r"template:optional:([a-z0-9][a-z0-9-]*)")
REMOVED_ROW_RE = re.compile(
    r"^\|\s*(\d+(?:\.\d+)*)\s*\|\s*`([^`]+)`\s*\|\s*(`[^`]+`|removed)\s*\|\s*([^|]*?)\s*\|",
    re.MULTILINE,
)
# Module contract rows with a target file, and the per-file policy table of a MODULE.md.
MODULE_PART_ROW_RE = re.compile(r"^\|\s*`([^`]+)`\s*\|\s*`[^`]+`\s*\|", re.MULTILINE)
FILE_POLICY_ROW_RE = re.compile(r"^\|([^|]*)\|([^|]*)\|", re.MULTILINE)
BACKTICKED_RE = re.compile(r"`([^`]+)`")
FILE_POLICY_WORDS = {"managed", "seed"}
# Detection signals (MANIFEST § Detection): the signal types and the kinds of a workspace
# come from its table; full modules declare their signals on a `Signals:` line, the
# workspaces they do not cover on a `Not covered:` line, catalog fragments theirs in the
# trigger column.
SIGNAL_TYPE_ROW_RE = re.compile(r"^\|\s*`([a-z]+):[A-Z]+`\s*\|", re.MULTILINE)
SIGNAL_RE = re.compile(r"^([a-z]+):(\S+)$")
SIGNALS_LINE_RE = re.compile(r"^\**Signals:\**(.*)$", re.MULTILINE)
NOT_COVERED_LINE_RE = re.compile(r"^\**Not covered:\**(.*)$", re.MULTILINE)
WORKSPACE_ROW_RE = re.compile(r"^\|\s*`workspace:KIND`\s*\|([^|]*)\|", re.MULTILINE)
CHARACTERISTIC_MARK = "*characteristic:*"
MODULES_README = TEMPLATE_ROOT / "modules" / "README.md"
MODULE_STATUS_ROW_RE = re.compile(r"^\|\s*`([a-z0-9][a-z0-9-]*)`\s*\|\s*([a-z]*)", re.MULTILINE)
MODULE_STATUSES = {"full", "stub"}
SCRIPT_SIGNAL_TYPES_RE = re.compile(r"^SIGNAL_TYPES='([a-z ]*)'", re.MULTILINE)
SCRIPT_WORKSPACE_KINDS_RE = re.compile(r"^WORKSPACE_KINDS='([a-z ]*)'", re.MULTILINE)
# Git hosts (MANIFEST § Hosts): one table row per host, the name backticked in the first
# column; template-sync.sh lists the same names in HOSTS.
HOST_ROW_RE = re.compile(r"^\|\s*`([a-z][a-z0-9-]*)`\s*\|", re.MULTILINE)
SCRIPT_HOSTS_RE = re.compile(r"^HOSTS='([a-z0-9 -]*)'", re.MULTILINE)
# Dependency update levels (MANIFEST § Answers DEPENDENCY_UPDATES): UPDATE_LEVELS of
# template-sync.sh, lowest first; the levels per host in HOST_UPDATES there and in the
# column of § Hosts (backticked, before the dash); the condition updates:LEVEL of the core
# table; the options in the key comment of CODING_KIT_DEFAULT_UPDATES (text, a colon, then
# "a | b | …", up to a semicolon).
SCRIPT_UPDATE_LEVELS_RE = re.compile(r"^UPDATE_LEVELS='([a-z ]*)'", re.MULTILINE)
SCRIPT_HOST_UPDATES_RE = re.compile(r"^HOST_UPDATES='([a-z0-9:, -]*)'", re.MULTILINE)
UPDATES_COLUMN = "Dependency updates"
UPDATES_CONDITION_RE = re.compile(r"\bupdates:([^\s,]*)")
UPDATE_OPTIONS_RE = re.compile(
    r"^CODING_KIT_DEFAULT_UPDATES=\S*\s+#[^:\n]*:\s*([^;\n]*)", re.MULTILINE
)
# Values render-global only reports (REPORTED_KEYS of template-sync.sh); set-global writes
# them with their key comment.
SCRIPT_REPORTED_KEYS_RE = re.compile(r"^REPORTED_KEYS='([A-Z_ ]*)'", re.MULTILINE)
# Deterministic helpers shipped with the plugin (POSIX sh, called with `sh <path>`).
PLUGIN_SCRIPTS_DIR = PLUGIN_ROOT / "scripts"
TEMPLATE_SYNC = PLUGIN_SCRIPTS_DIR / "template-sync.sh"
# The kit's global rules, rendered by `template-sync.sh render-global` into
# ~/.claude/rules/coding-kit.md. Their placeholders are the personal values GLOBAL_KEYS of
# the script reads, not the MANIFEST registry; their blocks are flat and known to the
# renderer; the level options in the key comment are the level blocks.
GLOBAL_RULES = PLUGIN_ROOT / "global" / "coding-kit.md"
GLOBAL_RULES_ID = "<!-- coding-kit:global-rules -->"
SCRIPT_GLOBAL_KEYS_RE = re.compile(r"^GLOBAL_KEYS='([A-Z_ ]*)'", re.MULTILINE)
GLOBAL_FIXED_BLOCKS = {"reply-language", "explain", "explain-note"}
OPTIONAL_LINE_RE = re.compile(r"^\s*<!--\s*(/?)template:optional:([a-z0-9][a-z0-9-]*)\s*-->\s*$")
LEVEL_OPTIONS_RE = re.compile(r"^CODING_KIT_EXPLAIN_LEVEL=\S*\s+#\s*([^;\n]*)", re.MULTILINE)
# claudeMdExcludes in the repo's .claude/settings.json: without it Claude Code loads the
# template's CLAUDE.md as soon as a file next to it is read (reason in CLAUDE.md).
REPO_SETTINGS = REPO_ROOT / ".claude" / "settings.json"
TEMPLATE_EXCLUDE = "**/plugins/coding-kit/template/**"
# Base snapshot and deviation registry (MANIFEST format 2): the tables template-sync.sh and
# the skills read, and the attribute that collapses the snapshot in diffs.
REGISTRY_TEMPLATE = TEMPLATE_ROOT / "core" / ".claude" / "convention-overrides.md"
REGISTRY_TABLES = (
    ("Files", "| Path | Kind | Reason | Since |"),
    ("Rules", "| Rule | Deviation | Reason | Since |"),
)
GITATTRIBUTES_TEMPLATE = TEMPLATE_ROOT / "core" / ".gitattributes"
SNAPSHOT_ATTRIBUTE_RE = re.compile(r"^\.claude/template-base/\*\*\s.*linguist-generated", re.M)
# `${CLAUDE_PLUGIN_ROOT}/<path>` as written in skill text (substituted at load time).
PLUGIN_ROOT_VAR = "${CLAUDE_PLUGIN_ROOT}"
PLUGIN_PATH_RE = re.compile(re.escape(PLUGIN_ROOT_VAR) + r"/([^\s`'\"),;]+)")
# Recipes every justfile a project can get must run (MANIFEST § Standard recipe set): the
# features index check and the workflow lint in `just check`, the index generator as
# `just features-index` (the pre-commit hook checks too), `just bump-tools` for the tools in
# mise.lock, and the check before a release as `just release-check`. Pairs (recipe,
# command), since one recipe may need several.
REQUIRED_RECIPES = (
    ("check", "sh scripts/features-index.sh check"),
    ("check", "sh scripts/workflow-lint.sh"),
    ("features-index", "sh scripts/features-index.sh write"),
    ("bump-tools", "mise lock --bump"),
    ("release-check", "sh scripts/release.sh check"),
)
# The names of the standard recipe set: STANDARD_RECIPES of template-sync.sh, which
# recipe-check looks for in a project, and the list in MANIFEST § Module contract.
SCRIPT_STANDARD_RECIPES_RE = re.compile(r"^STANDARD_RECIPES='([a-z -]*)'", re.MULTILINE)
MANIFEST_STANDARD_RECIPES_RE = re.compile(
    r"\*\*Standard recipe set\*\*[^:]*:\s+((?:`[a-z-]+`(?:,\s+)?)+)\."
)
# Modules with dependencies also gate their licenses (MANIFEST § Standard recipe set):
# `check` runs `just license-check`, and that recipe hands its list to the core script.
LICENSE_MODULES = ("go", "python", "rust", "ts-node")
LICENSE_RECIPES = {
    "check": "just license-check",
    "license-check": "sh scripts/license-check.sh",
}
LEFTHOOK_TEMPLATE = TEMPLATE_ROOT / "core" / "lefthook.yml"
# A recipe name with the comment lines above it; attributes such as [positional-arguments]
# may stand in between.
COMMENTED_RECIPE_RE = re.compile(
    r"((?:^#[^\n]*\n)+)(?:^\[[^\n]*\n)*^([a-z][a-z0-9-]*)(?:\s[^:\n]*)?:(?!=)", re.M
)
# The end of a sentence, also inside brackets or quotes: "… let pass.)"
SENTENCE_END_RE = re.compile(r"[.!?:][)\"'`]*$")
JUST_RECIPE_RE = re.compile(r"^([a-z][a-z0-9-]*)(?:\s[^:\n]*)?:(?!=)[^\n]*\n((?:[ \t]+\S[^\n]*\n?)*)", re.M)

MUST_BE_EXECUTABLE = ("install.sh",)

# Skill frontmatter (docs/skill-authoring.md § Frontmatter). The fields Claude Code
# documents for skills (code.claude.com/docs/en/skills.md): it ignores any other field
# without a word, so a typo would go unnoticed. Extend the set when Claude Code adds one.
SKILL_FIELDS = {
    "name", "description", "when_to_use", "argument-hint", "arguments",
    "disable-model-invocation", "user-invocable", "allowed-tools", "disallowed-tools",
    "model", "effort", "context", "agent", "background", "hooks", "paths", "shell",
    "metadata", "license", "compatibility",
}
# Required in every skill, as the literal true or false.
SKILL_FLAGS = ("disable-model-invocation", "user-invocable")
# Claude Code truncates description plus when_to_use in the skill listing above this.
SKILL_LISTING_CAP = 1536
REPO_SKILLS_DIR = REPO_ROOT / ".claude" / "skills"

# Plugin agents (docs/skill-authoring.md § Plugin-Agents). The fields Claude Code honours
# for an agent shipped in a plugin (code.claude.com/docs/en/sub-agents.md); it ignores
# permissionMode, hooks, mcpServers and initialPrompt there, so those are rejected rather
# than relied on.
AGENTS_DIR = PLUGIN_ROOT / "agents"
AGENT_FIELDS = {
    "name", "description", "tools", "disallowedTools", "model", "effort", "maxTurns",
    "skills", "memory", "background", "isolation", "color", "omitClaudeMd",
}
# The kit's agents only read. A plugin agent cannot be fenced in by a hook, so the tool
# list is the only fence; anything beyond these needs a deliberate change here.
AGENT_TOOLS = {"Read", "Grep", "Glob"}


def iter_files() -> list[Path]:
    files = []
    for path in sorted(REPO_ROOT.rglob("*")):
        if not path.is_file():
            continue
        if any(part in SKIP_DIRS for part in path.relative_to(REPO_ROOT).parts):
            continue
        if path.name in SKIP_FILES:
            continue
        files.append(path)
    return files


def display_path(path: Path) -> Path:
    """Repo-relative path for findings; absolute for paths outside the repo."""
    try:
        return path.relative_to(REPO_ROOT)
    except ValueError:
        return path


def in_template(path: Path) -> bool:
    return path.is_relative_to(TEMPLATE_ROOT)


def check_syntax(path: Path, text: str, findings: list[str]) -> None:
    rel = display_path(path)
    # A `.tmpl` source renders to the file without that suffix, e.g. Cargo.toml.tmpl. Its
    # placeholders stand in strings, so its syntax can be checked as it is.
    suffix = Path(path.name.removesuffix(".tmpl")).suffix
    if suffix == ".json":
        try:
            json.loads(text)
        except json.JSONDecodeError as exc:
            findings.append(f"{rel}: invalid JSON — {exc}")
    elif suffix in {".yml", ".yaml"}:
        try:
            list(yaml.safe_load_all(text))
        except yaml.YAMLError as exc:
            findings.append(f"{rel}: invalid YAML — {exc}")
    elif suffix == ".toml":
        try:
            tomllib.loads(text)
        except tomllib.TOMLDecodeError as exc:
            findings.append(f"{rel}: invalid TOML — {exc}")


def load_placeholder_registry(findings: list[str]) -> set[str]:
    """Registered placeholder tokens from the template MANIFEST (## Placeholders)."""
    if not TEMPLATE_ROOT.is_dir():
        return set()
    rel = display_path(MANIFEST_PATH)
    if not MANIFEST_PATH.is_file():
        findings.append(f"{rel}: missing — the placeholder registry lives there")
        return set()
    section = PLACEHOLDER_SECTION_RE.search(MANIFEST_PATH.read_text(encoding="utf-8"))
    tokens = set(PLACEHOLDER_ROW_RE.findall(section.group(1))) if section else set()
    if not tokens:
        findings.append(f"{rel}: no placeholder rows found in '## Placeholders'")
    return tokens


def check_placeholders(
    path: Path, text: str, findings: list[str], registry: set[str], global_keys: set[str]
) -> None:
    rel = display_path(path)
    if path == GLOBAL_RULES:
        for match in PLACEHOLDER_RE.finditer(text):
            if match.group(1) not in global_keys:
                findings.append(
                    f"{rel}: unknown placeholder {match.group(0)!r} — the global rules use "
                    "only the personal values in GLOBAL_KEYS of template-sync.sh"
                )
        return
    may_use_registry = in_template(path) or path.suffix == ".md"
    # Markdown docs outside the template may also name the personal values.
    known = registry if in_template(path) else registry | global_keys
    for match in PLACEHOLDER_RE.finditer(text):
        token = match.group(1)
        if not may_use_registry:
            findings.append(
                f"{rel}: stray placeholder {match.group(0)!r} — only template content and "
                "Markdown docs may use registered placeholders"
            )
        elif token not in known:
            findings.append(
                f"{rel}: unknown placeholder {{{{{token}}}}} — register it in "
                "plugins/coding-kit/template/MANIFEST.md (## Placeholders)"
            )


def check_privacy(path: Path, text: str, findings: list[str]) -> None:
    rel = display_path(path)
    for match in ABS_PATH_RE.finditer(text):
        findings.append(f"{rel}: absolute local path leaked — {match.group(0)!r}")
    for match in IPV4_RE.finditer(text):
        ip = match.group(0)
        if ip in ALLOWED_IPS or ip.startswith(ALLOWED_IP_PREFIXES):
            continue
        findings.append(f"{rel}: IP address leaked — {ip}")
    for email in email_leaks(text):
        findings.append(f"{rel}: email address leaked — {email}")


def last_url_stop(text: str, lo: int, hi: int, previous: int) -> int:
    """The index of the last URL_PART_STOPS character in TEXT[lo:hi], or PREVIOUS when
    that stretch holds none."""
    found = max(text.rfind(c, lo, hi) for c in URL_PART_STOPS)
    return found if found >= 0 else previous


def whole_address(text: str, start: int, end: int, stop: int) -> tuple[str, int]:
    """The address EMAIL_RE found from START to END in TEXT, made whole: with what
    continues its host and, at the user position of a URL, with what stands between ://
    and it. STOP is the index of the last URL_PART_STOPS character before START, -1 when
    there is none. Returns the address and the index right after it."""
    continuation = HOST_CONTINUATION_RE.match(text, end)
    if continuation:
        end = continuation.end()
    # No stop stands between STOP and START, so a :// that ends at STOP is the last one in
    # the word, and no /, ? or # follows it: what stands behind it is the user part.
    in_url = ""
    if stop >= 2 and text[stop - 2 : stop + 1] == "://":
        in_url = text[stop + 1 : start]
    return in_url + text[start:end], end


def next_email(text: str, pos: int) -> re.Match[str] | None:
    """The leftmost address from POS on, as the privacy lint finds it in the rest of a
    line: right at POS, or else where a run of address characters begins. An address that
    starts inside such a run also starts at its beginning, so none is missed."""
    return EMAIL_RE.match(text, pos) or EMAIL_WORD_RE.search(text, pos)


def email_leaks(text: str) -> list[str]:
    """Every whole email address in TEXT the privacy rules do not allow, in order.

    The last stop before an address is searched only from the end of the address before
    it: that address and the part of a URL in front of it hold no stop, so its stop still
    holds when the stretch in between has none. Searching back to the word start for each
    address instead takes quadratic time when many addresses share one word."""
    leaks = []
    pos = 0
    stop = -1
    while match := next_email(text, pos):
        stop = last_url_stop(text, pos, match.start(), stop)
        email, pos = whole_address(text, match.start(), match.end(), stop)
        lower = email.lower()
        if lower not in SSH_USERS and not ALLOWED_EMAIL_RE.search(lower):
            leaks.append(email)
    return leaks


def check_privacy_cases(findings: list[str]) -> None:
    """The validator against the cases of tests/privacy-cases.txt: each must give the
    result it names. The script tests run the same cases through the privacy lint, so
    both keep the same rules."""
    rel = display_path(PRIVACY_CASES)
    if not PRIVACY_CASES.is_file():
        findings.append(f"{rel}: missing — the shared privacy cases live there")
        return
    lines = PRIVACY_CASES.read_text(encoding="utf-8").splitlines()
    for number, line in enumerate(lines, start=1):
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        kind, _, rest = line.replace("{at}", "@").partition(" ")
        if kind == "clean" and rest:
            expected, text = [], rest
        elif kind == "find" and " " in rest:
            value, _, text = rest.partition(" ")
            expected = [value]
        else:
            findings.append(
                f"{rel}:{number}: unreadable case — use clean <text> or find <value> <text>"
            )
            continue
        found = email_leaks(text)
        if found != expected:
            findings.append(
                f"{rel}:{number}: the validator finds {found or 'nothing'}, "
                f"the case expects {expected or 'nothing'}"
            )


def load_blocklist() -> list[str]:
    if not BLOCKLIST_FILE.is_file():
        return []
    terms = []
    for line in BLOCKLIST_FILE.read_text(encoding="utf-8").splitlines():
        term = line.strip()
        if term and not term.startswith("#"):
            terms.append(term.lower())
    return terms


def check_blocklist(path: Path, text: str, findings: list[str], terms: list[str]) -> None:
    rel = display_path(path)
    lower = text.lower()
    for term in terms:
        if term in lower:
            findings.append(f"{rel}: blocklisted term leaked — {term!r}")


def check_paired_markers(path: Path, text: str, findings: list[str]) -> None:
    """Every `<!-- fragment:NAME -->` / `<!-- section:NAME -->` must stand on a line of its
    own (MANIFEST § Markers — template-sync.sh ignores it anywhere else) and be balanced
    by a matching close, in order; section names must be unique within a file."""
    rel = display_path(path)
    stacks: dict[str, list[str]] = {"fragment": [], "section": []}
    seen_sections: set[str] = set()
    for match in PAIRED_MARKER_RE.finditer(text):
        closing, kind, name = match.group(1), match.group(2), match.group(3)
        line_start = text.rfind("\n", 0, match.start()) + 1
        line_end = text.find("\n", match.end())
        line = text[line_start : line_end if line_end != -1 else len(text)]
        if line.strip() != match.group(0):
            findings.append(f"{rel}: {kind} marker '{name}' must stand on a line of its own")
            continue
        stack = stacks[kind]
        if not closing:
            if kind == "section":
                if name in seen_sections:
                    findings.append(f"{rel}: duplicate section marker '{name}'")
                seen_sections.add(name)
            stack.append(name)
        elif not stack:
            findings.append(f"{rel}: closing {kind} marker for '{name}' without a matching open")
        elif stack[-1] != name:
            findings.append(
                f"{rel}: {kind} marker mismatch — expected close for '{stack[-1]}', got '{name}'"
            )
        else:
            stack.pop()
    for kind, stack in stacks.items():
        for name in stack:
            findings.append(f"{rel}: {kind} '{name}' is opened but never closed")


def check_fragment_declarations(findings: list[str]) -> None:
    """Every fragment a `MODULE.md` declares must exist in the `modules/standards/` catalog."""
    if not CATALOG_DIR.is_dir():
        return
    catalog = {p.stem for p in CATALOG_DIR.glob("*.md") if p.name != "README.md"}
    for module_doc in sorted(TEMPLATE_ROOT.glob("modules/*/MODULE.md")):
        rel = display_path(module_doc)
        match = STANDARDS_DECL_RE.search(module_doc.read_text(encoding="utf-8"))
        if not match:
            continue
        head = re.split(r"\s[—–]\s", match.group(1).lstrip("*").strip())[0].strip()
        if head.lower() in ("", "(none)", "none"):
            continue
        for name in (n.strip().strip("`") for n in head.split(",")):
            if name and name.lower() != "none" and name not in catalog:
                findings.append(
                    f"{rel}: declares standards fragment '{name}' not found in modules/standards/"
                )


def check_fragment_files(files: dict[str, Path], findings: list[str]) -> None:
    """Each catalog file wraps its whole content in one `fragment:<file stem>` block —
    skills append the file verbatim, so text outside the wrapper would reach projects
    unmarked and could never be refreshed."""
    for name, path in files.items():
        rel = display_path(path)
        text = path.read_text(encoding="utf-8").strip()
        markers = [m for m in PAIRED_MARKER_RE.finditer(text) if m.group(2) == "fragment"]
        if not markers:
            findings.append(f"{rel}: not wrapped in a 'fragment:{name}' block")
            continue
        first, last = markers[0], markers[-1]
        if first.group(1) or first.start() != 0 or last.group(1) != "/" or last.end() != len(text):
            findings.append(f"{rel}: content outside the fragment wrapper")
        wrong = next((m.group(3) for m in (first, last) if m.group(3) != name), None)
        if wrong:
            findings.append(f"{rel}: wrapper is named '{wrong}', expected '{name}' (the file name)")
        if len(markers) > 2:
            findings.append(f"{rel}: nested fragment marker inside the wrapper")


def check_catalog_table(catalog_dir: Path, files: dict[str, Path], findings: list[str]) -> None:
    """The catalog table in README.md and the fragment files match in both directions."""
    readme = catalog_dir / "README.md"
    rel_readme = display_path(readme)
    if not readme.is_file():
        findings.append(f"{rel_readme}: catalog README is missing")
        return
    section = CATALOG_SECTION_RE.search(readme.read_text(encoding="utf-8"))
    if not section:
        findings.append(f"{rel_readme}: no '## Catalog' section")
        return
    rows = set(CATALOG_ROW_RE.findall(section.group(1)))
    for name in sorted(rows - files.keys()):
        findings.append(f"{rel_readme}: catalog row '{name}' has no file {name}.md")
    for name in sorted(files.keys() - rows):
        findings.append(f"{display_path(files[name])}: fragment has no row in the catalog table")


def check_fragment_names(catalog_dir: Path, files: dict[str, Path], findings: list[str]) -> None:
    """Module fragments are named after their module and share the `fragment:` names with
    the catalog, so a catalog fragment named like a module would collide in the slot."""
    modules = {doc.parent.name for doc in catalog_dir.parent.glob("*/MODULE.md")}
    for name in sorted(files.keys() & modules):
        findings.append(
            f"{display_path(files[name])}: catalog fragment is named like the module '{name}' "
            "(module fragments use the module name)"
        )


def check_catalog(catalog_dir: Path, findings: list[str]) -> None:
    """Standards-fragment catalog: file contract plus catalog/file consistency."""
    if not catalog_dir.is_dir():
        return
    files = {p.stem: p for p in sorted(catalog_dir.glob("*.md")) if p.name != "README.md"}
    check_fragment_files(files, findings)
    check_catalog_table(catalog_dir, files, findings)
    check_fragment_names(catalog_dir, files, findings)
    check_fragment_parts(catalog_dir, files, findings)


def check_fragment_parts(catalog_dir: Path, files: dict[str, Path], findings: list[str]) -> None:
    """A CI part `<name>.ci.yml` and a workflow part `<name>.workflow.yml` belong to the
    catalog fragment `<name>.md` next to them (MANIFEST § Standards fragments); without it
    the render never uses them."""
    for suffix, kind in ((".ci.yml", "CI part"), (".workflow.yml", "workflow part")):
        for part in sorted(catalog_dir.glob(f"*{suffix}")):
            name = part.name.removesuffix(suffix)
            if name not in files:
                findings.append(f"{display_path(part)}: {kind} without the fragment {name}.md")


def manifest_section(text: str, title: str) -> str | None:
    match = re.search(rf"^## {re.escape(title)}[ \t]*$(.*?)(?=^## |\Z)", text, re.M | re.S)
    return match.group(1) if match else None


def core_target(source: str, target: str) -> str:
    """Project path of a core-managed row (`same path` = source without `core/`)."""
    return source.removeprefix("core/") if target == "same path" else target.strip("`")


def template_files(subdir: str) -> list[Path]:
    """Files under the template subdir that git tracks or would track (respects the
    template's own .gitignore files); plain directory walk outside a git checkout."""
    root = TEMPLATE_ROOT / subdir
    result = subprocess.run(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard", "--", str(root)],
        cwd=REPO_ROOT, capture_output=True, text=True,
    )
    if result.returncode == 0:
        paths = [REPO_ROOT / p for p in result.stdout.split("\0") if p]
    else:
        paths = [p for p in root.rglob("*") if p.name != ".DS_Store"]
    return sorted(p for p in paths if p.is_file())


def check_manifest_format(text: str, skills: list[Path], findings: list[str]) -> None:
    """The format MANIFEST declares is the one the skills say they support."""
    fmt = MANIFEST_FORMAT_RE.search(text)
    claims = [
        (skill, claim.group(1))
        for skill in skills
        for claim in SKILL_FORMAT_CLAIM_RE.finditer(skill.read_text(encoding="utf-8"))
    ]
    if not fmt:
        findings.append(f"{display_path(MANIFEST_PATH)}: no '`manifest-format: N`' line")
        return
    if not claims:
        findings.append("skills: none states the manifest format it supports ('kann Format `N`')")
    for skill, claim in claims:
        if claim != fmt.group(1):
            findings.append(
                f"{display_path(skill)}: supports manifest-format {claim}, "
                f"MANIFEST has {fmt.group(1)}"
            )


def check_core_table(rows: list[tuple[str, str]], findings: list[str]) -> None:
    """Core-managed table and files under template/core/ match in both directions."""
    sources = {source for source, _ in rows}
    if not rows:
        findings.append(f"{display_path(MANIFEST_PATH)}: no rows in '## Core-managed files'")
    for source in sorted(sources):
        if not (TEMPLATE_ROOT / source).is_file():
            findings.append(
                f"{display_path(MANIFEST_PATH)}: core-managed table lists {source}, "
                "but the file is missing"
            )
    for path in template_files("core"):
        if path.relative_to(TEMPLATE_ROOT).as_posix() not in sources:
            findings.append(f"{display_path(path)}: not in the MANIFEST core-managed table")


def check_union_markers(text: str, findings: list[str]) -> None:
    """A template file carries the union marker exactly when its core row names the policy
    union; module files never carry it (MANIFEST § Policies, § Markers)."""
    section = manifest_section(text, "Core-managed files") or ""
    for source, policy in CORE_POLICY_ROW_RE.findall(section):
        path = TEMPLATE_ROOT / source
        if not path.is_file():
            continue  # reported by check_core_table
        listed = re.search(r"\bunion\b", policy) is not None
        marked = UNION_MARKER_RE.search(path.read_text(encoding="utf-8", errors="replace"))
        if listed and not marked:
            findings.append(
                f"{display_path(path)}: policy union in MANIFEST, but no '# template:union' line"
            )
        if marked and not listed:
            findings.append(
                f"{display_path(path)}: '# template:union' line, but its MANIFEST row "
                "has no policy union"
            )
    for path in template_files("modules"):
        if UNION_MARKER_RE.search(path.read_text(encoding="utf-8", errors="replace")):
            findings.append(
                f"{display_path(path)}: '# template:union' belongs only in core files "
                "with the policy union"
            )


def check_zone_dependencies(text: str, targets: set[str], findings: list[str]) -> None:
    """The dependency table of MANIFEST § Seed sections names inventory zones and
    core-managed targets only."""
    section = manifest_section(text, "Seed sections") or ""
    zones = {
        name
        for _, names in SEED_ROW_RE.findall(section)
        for name in SECTION_NAME_RE.findall(names)
    }
    where = display_path(MANIFEST_PATH)
    for zone, depends in ZONE_DEP_ROW_RE.findall(section):
        if zone not in zones:
            findings.append(f"{where}: zone dependency for '{zone}', which is no seed section")
        names = TARGET_NAME_RE.findall(depends)
        if not names:
            findings.append(f"{where}: zone dependency for '{zone}' names no target")
        for name in names:
            if name not in targets:
                findings.append(
                    f"{where}: zone '{zone}' depends on '{name}', which is no core-managed target"
                )


def check_seed_inventory(text: str, sources: set[str], findings: list[str]) -> None:
    """MANIFEST § Seed sections lists exactly the section markers in each core file."""
    inventory = {
        source: set(SECTION_NAME_RE.findall(names))
        for source, names in SEED_ROW_RE.findall(manifest_section(text, "Seed sections") or "")
    }
    for path in template_files("core"):
        content = path.read_text(encoding="utf-8", errors="replace")
        markers = {
            m.group(3)
            for m in PAIRED_MARKER_RE.finditer(content)
            if m.group(2) == "section" and not m.group(1)
        }
        listed = inventory.get(path.relative_to(TEMPLATE_ROOT).as_posix(), set())
        rel = display_path(path)
        for name in sorted(listed - markers):
            findings.append(f"{rel}: seed section '{name}' listed in MANIFEST but not marked")
        for name in sorted(markers - listed):
            findings.append(f"{rel}: section '{name}' is not in MANIFEST § Seed sections")
    for source in sorted(inventory.keys() - sources):
        findings.append(
            f"{display_path(MANIFEST_PATH)}: seed inventory lists {source}, "
            "which is not a core-managed source"
        )


def check_removed_table(text: str, targets: set[str], findings: list[str]) -> None:
    """Rows of § Removed and renamed targets agree with the current core targets."""
    rel = display_path(MANIFEST_PATH)
    section = manifest_section(text, "Removed and renamed targets") or ""
    for version, old, new, policy in REMOVED_ROW_RE.findall(section):
        if old in targets:
            findings.append(f"{rel}: '{old}' is listed as removed/renamed in {version} "
                            "but is still a core target")
        if new != "removed" and new.strip("`") not in targets:
            findings.append(f"{rel}: '{old}' renamed to {new} in {version}, "
                            "which is not a core target")
        if not policy:
            findings.append(f"{rel}: removed/renamed row for '{old}' has no policy")


def optional_markers(
    text: str, strict: bool = False
) -> tuple[list[tuple[int, bool, str]], list[int]]:
    """The template:optional markers of a text as (line number, closing, name), in both
    forms of MANIFEST § Markers, and the numbers of the stray lines: a marker that shares
    its line with other text, or a line that starts like a marker but has an invalid
    name — template-sync.sh would leave the first in the file and may misread the
    second. Strict (the global rules, whose level check in template-sync.sh reads only
    HTML markers): only the HTML form counts, and any other line that mentions
    template:optional: is stray, too."""
    markers: list[tuple[int, bool, str]] = []
    stray: list[int] = []
    for number, line in enumerate(text.splitlines(), 1):
        match = OPTIONAL_LINE_RE.match(line)
        if not match and not strict:
            match = OPTIONAL_HASH_LINE_RE.match(line)
        if match:
            markers.append((number, bool(match.group(1)), match.group(2)))
        elif (
            OPTIONAL_ANYWHERE_RE.search(line)
            or OPTIONAL_LINE_LIKE_RE.match(line)
            or (strict and "template:optional:" in line)
        ):
            stray.append(number)
    return markers, stray


def check_optional_pairs(
    path: Path, text: str, findings: list[str], strict: bool = False
) -> list[tuple[int, str]]:
    """Every template:optional marker stands alone, and the blocks are flat and closed in
    order — template-sync.sh stops on anything else. Returns (line number, name) of each
    block."""
    rel = display_path(path)
    markers, stray = optional_markers(text, strict)
    for number in stray:
        findings.append(
            f"{rel}:{number}: template:optional marker must stand on a line of its own, "
            "with a name of lowercase letters, digits and hyphens"
        )
    open_block: str | None = None
    for number, closing, name in markers:
        where = f"{rel}:{number}"
        if closing:
            if name != open_block:
                findings.append(
                    f"{where}: closing '{name}' does not match the open block {open_block!r}"
                )
            open_block = None
            continue
        if open_block:
            findings.append(
                f"{where}: block '{name}' opens inside '{open_block}' (blocks are flat)"
            )
        open_block = name
    if open_block:
        findings.append(f"{rel}: block '{open_block}' is opened but never closed")
    return [(number, name) for number, closing, name in markers if not closing]


def check_optional_blocks(text: str, skills: list[Path], findings: list[str]) -> None:
    """Optional blocks: MANIFEST § Markers ('used: …'), template content and the
    `template:optional:<name>` references in skills all name the same blocks; in the
    template the blocks are paired and flat."""
    rel = display_path(MANIFEST_PATH)
    used = OPTIONAL_USED_RE.search(text)
    if not used:
        findings.append(f"{rel}: § Markers does not list the optional blocks ('(used: …)')")
    declared = set(SECTION_NAME_RE.findall(used.group(1))) if used else set()
    present = {
        name
        for path in template_files("")
        for _, name in check_optional_pairs(
            path, path.read_text(encoding="utf-8", errors="replace"), findings
        )
    }
    for name in sorted(declared - present):
        findings.append(f"{rel}: optional block '{name}' is listed as used but not in the template")
    for name in sorted(present - declared):
        findings.append(f"{rel}: optional block '{name}' is in the template but not in § Markers")
    for skill in skills:
        for name in sorted(set(OPTIONAL_NAMED_RE.findall(skill.read_text(encoding="utf-8")))):
            if name not in present:
                findings.append(
                    f"{display_path(skill)}: names template:optional:{name}, "
                    "which the template does not have"
                )


def check_module_parts_known(text: str, findings: list[str]) -> None:
    """Every module part with a target file in § Module contract is one the renderer
    (`scripts/template-sync.sh`) can apply — a new part needs its mechanics there."""
    if not TEMPLATE_SYNC.is_file():
        findings.append(f"{display_path(TEMPLATE_SYNC)}: missing — it renders the template")
        return
    script = TEMPLATE_SYNC.read_text(encoding="utf-8")
    for part in MODULE_PART_ROW_RE.findall(manifest_section(text, "Module contract") or ""):
        if f"{part})" not in script:
            findings.append(
                f"{display_path(MANIFEST_PATH)}: module part '{part}' is not handled by "
                f"{display_path(TEMPLATE_SYNC)}"
            )


def check_module_file_policies(findings: list[str]) -> None:
    """`## File policies (files/)` in each MODULE.md lists every file under `files/` once,
    by its full path, with a policy cell starting with `managed` or `seed`."""
    for module_dir in sorted(p for p in (TEMPLATE_ROOT / "modules").iterdir() if p.is_dir()):
        files_dir = module_dir / "files"
        if not files_dir.is_dir():
            continue
        module_doc = module_dir / "MODULE.md"
        rel = display_path(module_doc)
        text = module_doc.read_text(encoding="utf-8") if module_doc.is_file() else ""
        section = re.search(r"^## File policies[^\n]*$(.*?)(?=^## |\Z)", text, re.M | re.S)
        if not section:
            findings.append(f"{rel}: no '## File policies (files/)' table, but files/ exists")
            continue
        listed: dict[str, str] = {}
        for entries, policy in FILE_POLICY_ROW_RE.findall(section.group(1)):
            names = BACKTICKED_RE.findall(entries)
            if not names:
                continue  # header or separator row
            first = re.match(r"\s*([a-z]+)", policy)
            word = first.group(1) if first else ""
            for name in names:
                if name in listed:
                    findings.append(f"{rel}: '{name}' is listed twice in § File policies")
                listed[name] = word
                if word not in FILE_POLICY_WORDS:
                    findings.append(
                        f"{rel}: policy of '{name}' must start with managed or seed, not '{word}'"
                    )
        present = {p.relative_to(files_dir).as_posix() for p in template_files(
            files_dir.relative_to(TEMPLATE_ROOT).as_posix())}
        for name in sorted(present - listed.keys()):
            findings.append(f"{rel}: files/{name} has no row (full path) in § File policies")
        for name in sorted(listed.keys() - present):
            findings.append(f"{rel}: § File policies lists '{name}', which is not under files/")


def check_signals(
    where: str, signals: list[str], types: set[str], kinds: set[str], findings: list[str]
) -> None:
    """Each signal is `type:value` with a type from MANIFEST § Detection, a workspace one
    with a kind from there, too."""
    for signal in signals:
        match = SIGNAL_RE.match(signal)
        if not match:
            findings.append(f"{where}: '{signal}' is not a typed signal (type:value)")
        elif match.group(1) not in types:
            findings.append(f"{where}: unknown signal type '{match.group(1)}' in '{signal}'")
        elif match.group(1) == "workspace" and match.group(2) not in kinds:
            findings.append(
                f"{where}: unknown workspace '{match.group(2)}', MANIFEST § Detection has "
                f"{sorted(kinds)}"
            )


def check_catalog_signals(types: set[str], kinds: set[str], findings: list[str]) -> None:
    """Every catalog row triggers by typed signals in backticks or by one characteristic —
    `detect` reads the signals, so an untyped or unquoted trigger would never match."""
    readme = CATALOG_DIR / "README.md"
    if not readme.is_file():
        return  # reported by check_catalog_table
    rel = display_path(readme)
    section = CATALOG_SECTION_RE.search(readme.read_text(encoding="utf-8"))
    for line in (section.group(1) if section else "").splitlines():
        if not CATALOG_ROW_RE.match(line):
            continue
        cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
        name, trigger = cells[0].strip("`"), cells[-1]
        where = f"{rel}: catalog row '{name}'"
        if CHARACTERISTIC_MARK in trigger:
            if BACKTICKED_RE.search(trigger):
                findings.append(f"{where}: mixes signals with a characteristic trigger")
            continue
        signals = BACKTICKED_RE.findall(trigger)
        if not signals:
            findings.append(f"{where}: no signal and no characteristic trigger")
        if BACKTICKED_RE.sub("", trigger).replace(",", "").strip():
            findings.append(f"{where}: trigger text outside backticks (signals only)")
        check_signals(where, signals, types, kinds, findings)


def line_items(match: re.Match[str] | None) -> list[str]:
    """The comma-separated items of a `Signals:` or `Not covered:` line, up to a dash."""
    head = re.split(r"\s[—–]\s", match.group(1).strip())[0].strip() if match else ""
    return [item.strip() for item in head.split(",")] if head else []


def check_quoted_signals(
    where: str, items: list[str], types: set[str], kinds: set[str], findings: list[str]
) -> None:
    """Each item is a typed signal in backticks; the script reads only those."""
    for item in items:
        if not (len(item) > 2 and item.startswith("`") and item.endswith("`")):
            findings.append(f"{where}: signal '{item}' is not in backticks")
    check_signals(where, [item.strip("`") for item in items], types, kinds, findings)


def check_module_signals(types: set[str], kinds: set[str], findings: list[str]) -> None:
    """A full module (status in modules/README.md) declares its signals on one `Signals:`
    line, `(none)` allowed, and workspaces on a `Not covered:` line, if there is one; a stub
    carries neither, so detection never proposes it. Only the first line of each counts, as
    in the script."""
    rel_readme = display_path(MODULES_README)
    if not MODULES_README.is_file():
        findings.append(f"{rel_readme}: module overview is missing")
        return
    statuses = dict(MODULE_STATUS_ROW_RE.findall(MODULES_README.read_text(encoding="utf-8")))
    for module_doc in sorted(TEMPLATE_ROOT.glob("modules/*/MODULE.md")):
        name = module_doc.parent.name
        rel = display_path(module_doc)
        status = statuses.get(name)
        if status not in MODULE_STATUSES:
            findings.append(f"{rel_readme}: module '{name}' needs a row with status full or stub")
            continue
        text = module_doc.read_text(encoding="utf-8")
        signals = SIGNALS_LINE_RE.search(text)
        not_covered = NOT_COVERED_LINE_RE.search(text)
        if status == "stub":
            if signals or not_covered:
                findings.append(f"{rel}: stub module carries a Signals: or Not covered: line")
            continue
        items = line_items(signals)
        if not items:
            findings.append(f"{rel}: full module has no Signals: line (MANIFEST § Detection)")
        elif items not in (["(none)"], ["none"]):
            check_quoted_signals(f"{rel}: Signals", items, types, kinds, findings)
        uncovered = line_items(not_covered)
        if not_covered and not uncovered:
            findings.append(f"{rel}: Not covered: line names no workspace")
        check_quoted_signals(f"{rel}: Not covered", uncovered, {"workspace"}, kinds, findings)


def check_script_signals(types: set[str], kinds: set[str], findings: list[str]) -> None:
    """`template-sync.sh detect` reads exactly the signal types and the kinds of a
    workspace the MANIFEST defines."""
    if not TEMPLATE_SYNC.is_file():
        return  # reported by check_module_parts_known
    script = TEMPLATE_SYNC.read_text(encoding="utf-8")
    for name, pattern, defined in (
        ("SIGNAL_TYPES", SCRIPT_SIGNAL_TYPES_RE, types),
        ("WORKSPACE_KINDS", SCRIPT_WORKSPACE_KINDS_RE, kinds),
    ):
        match = pattern.search(script)
        known = set(match.group(1).split()) if match else set()
        if known != defined:
            findings.append(
                f"{display_path(TEMPLATE_SYNC)}: {name} {sorted(known)} differ from "
                f"MANIFEST § Detection {sorted(defined)}"
            )


def check_detection(text: str, findings: list[str]) -> None:
    """MANIFEST § Detection defines the signal types and the kinds of a workspace; catalog,
    modules and the script use only those."""
    section = manifest_section(text, "Detection") or ""
    types = set(SIGNAL_TYPE_ROW_RE.findall(section))
    workspace_row = WORKSPACE_ROW_RE.search(section)
    kinds = set(BACKTICKED_RE.findall(workspace_row.group(1))) if workspace_row else set()
    if not types:
        findings.append(f"{display_path(MANIFEST_PATH)}: § Detection defines no signal types")
        return
    check_catalog_signals(types, kinds, findings)
    check_module_signals(types, kinds, findings)
    check_script_signals(types, kinds, findings)


def check_host_blocks(hosts: set[str], findings: list[str]) -> None:
    """Where a template text differs by host, each host has its own variant: as many
    host-NAME blocks for every host of § Hosts as for any other, none for an unknown one.
    A missing block would leave that host's projects without the text."""
    for path in template_files(""):
        markers, _ = optional_markers(path.read_text(encoding="utf-8", errors="replace"))
        names = [n[5:] for _, closing, n in markers if not closing and n.startswith("host-")]
        if not names:
            continue
        rel = display_path(path)
        for name in sorted(set(names) - hosts):
            findings.append(f"{rel}: block host-{name} names no host of MANIFEST § Hosts")
        counts = {host: names.count(host) for host in hosts}
        most = max(counts.values(), default=0)
        for host in sorted(hosts):
            if counts[host] < most:
                findings.append(
                    f"{rel}: {counts[host]} host-{host} block(s), other hosts have {most} — "
                    "every host needs its own variant"
                )


def check_hosts(text: str, findings: list[str]) -> None:
    """MANIFEST § Hosts lists the supported hosts, `git` among them; `template-sync.sh`
    knows exactly those (HOSTS); every template file with host blocks has a block for
    each of them."""
    rel = display_path(MANIFEST_PATH)
    section = manifest_section(text, "Hosts")
    if section is None:
        findings.append(f"{rel}: no '## Hosts' section")
        return
    hosts = set(HOST_ROW_RE.findall(section))
    if "git" not in hosts:
        findings.append(f"{rel}: § Hosts has no row for the base level `git`")
    check_host_blocks(hosts, findings)
    if not TEMPLATE_SYNC.is_file():
        return  # reported by check_module_parts_known
    script = TEMPLATE_SYNC.read_text(encoding="utf-8")
    match = SCRIPT_HOSTS_RE.search(script)
    script_hosts = set(match.group(1).split()) if match else set()
    if script_hosts != hosts:
        findings.append(
            f"{display_path(TEMPLATE_SYNC)}: HOSTS {sorted(script_hosts)} differ from "
            f"MANIFEST § Hosts {sorted(hosts)}"
        )
    check_updates(text, section, hosts, script, findings)
    # set-global writes the default host, the values render-global only reports and a
    # commit address per host with the comment of its key line in the kit's global rules;
    # a key without that line could not be written.
    match = SCRIPT_REPORTED_KEYS_RE.search(script)
    if not match:
        findings.append(f"{display_path(TEMPLATE_SYNC)}: REPORTED_KEYS not found")
    reported = match.group(1).split() if match else []
    if GLOBAL_RULES.is_file():
        rules = GLOBAL_RULES.read_text(encoding="utf-8")
        for key in (
            ["CODING_KIT_DEFAULT_HOST="]
            + [f"CODING_KIT_{name}=" for name in reported]
            + [f"CODING_KIT_EMAIL_{host.upper()}=" for host in sorted(hosts)]
        ):
            if not re.search(rf"^{re.escape(key)}.*#", rules, re.MULTILINE):
                findings.append(
                    f"{display_path(GLOBAL_RULES)}: no key line with a comment for {key[:-1]}"
                )


def hosts_column(section: str, column: str) -> dict[str, str] | None:
    """The cells of COLUMN in the table of § Hosts, per host; None without that column."""
    lines = [line.strip() for line in section.splitlines() if line.startswith("|")]
    if not lines:
        return None
    header = [cell.strip() for cell in lines[0].strip("|").split("|")]
    if column not in header:
        return None
    index = header.index(column)
    cells = {}
    for line in lines[1:]:
        row = [cell.strip() for cell in line.strip("|").split("|")]
        name = re.fullmatch(r"`([a-z][a-z0-9-]*)`", row[0])
        if name and index < len(row):
            cells[name.group(1)] = row[index]
    return cells


def check_updates(
    text: str, section: str, hosts: set[str], script: str, findings: list[str]
) -> None:
    """The dependency update levels agree everywhere: UPDATE_LEVELS of template-sync.sh,
    the levels § Answers names for DEPENDENCY_UPDATES, those each host offers in § Hosts
    and in HOST_UPDATES (every host offers none, all in the order of the levels), the
    conditions updates:LEVEL of the core table and the options in the key comment of
    CODING_KIT_DEFAULT_UPDATES in the kit rules."""
    rel = display_path(MANIFEST_PATH)
    script_rel = display_path(TEMPLATE_SYNC)
    match = SCRIPT_UPDATE_LEVELS_RE.search(script)
    levels = match.group(1).split() if match else []
    if not levels:
        findings.append(f"{script_rel}: UPDATE_LEVELS not found")
        return
    answers = manifest_section(text, "Answers") or ""
    row = re.search(r"^\|\s*`DEPENDENCY_UPDATES`\s*\|(.*)$", answers, re.MULTILINE)
    if not row:
        findings.append(f"{rel}: § Answers has no row for DEPENDENCY_UPDATES")
    elif BACKTICKED_RE.findall(row.group(1))[: len(levels)] != levels:
        findings.append(
            f"{rel}: the row DEPENDENCY_UPDATES of § Answers must name the levels {levels} "
            "first, in this order"
        )
    match = SCRIPT_HOST_UPDATES_RE.search(script)
    if not match:
        findings.append(f"{script_rel}: HOST_UPDATES not found")
    script_levels = {}
    for entry in match.group(1).split() if match else []:
        host, _, offered = entry.partition(":")
        script_levels[host] = offered.split(",")
    for host in sorted(set(script_levels) - hosts):
        findings.append(f"{script_rel}: HOST_UPDATES names {host}, which § Hosts lacks")
    column = hosts_column(section, UPDATES_COLUMN)
    if column is None:
        findings.append(f"{rel}: the table of § Hosts has no column '{UPDATES_COLUMN}'")
        column = {}
    for host in sorted(hosts):
        offered = BACKTICKED_RE.findall(column.get(host, "").split(" — ")[0])
        if offered != script_levels.get(host):
            findings.append(
                f"{script_rel}: HOST_UPDATES offers {script_levels.get(host)} on {host}, "
                f"MANIFEST § Hosts {offered}"
            )
        if "none" not in offered or offered != [level for level in levels if level in offered]:
            findings.append(
                f"{rel}: § Hosts, {host} must offer none and only levels of {levels}, in "
                f"this order — not {offered}"
            )
    core = manifest_section(text, "Core-managed files") or ""
    for source, policy in CORE_POLICY_ROW_RE.findall(core):
        for level in UPDATES_CONDITION_RE.findall(policy):
            if level not in levels:
                findings.append(
                    f"{rel}: {source} has the condition updates:{level} — no level of {levels}"
                )
    if GLOBAL_RULES.is_file():
        match = UPDATE_OPTIONS_RE.search(GLOBAL_RULES.read_text(encoding="utf-8"))
        options = [option.strip() for option in match.group(1).split("|")] if match else []
        if options != levels:
            findings.append(
                f"{display_path(GLOBAL_RULES)}: the key comment of CODING_KIT_DEFAULT_UPDATES "
                f"names {options}, template-sync.sh the levels {levels}"
            )


def check_snapshot_contract(text: str, findings: list[str]) -> None:
    """MANIFEST declares the base snapshot and the deviation registry; the registry template
    carries both tables with the headers the script and the skills read; the template's
    .gitattributes marks the snapshot as generated."""
    rel = display_path(MANIFEST_PATH)
    for title in ("Base snapshot", "Deviation registry"):
        if manifest_section(text, title) is None:
            findings.append(f"{rel}: no '## {title}' section")
    if REGISTRY_TEMPLATE.is_file():
        registry = REGISTRY_TEMPLATE.read_text(encoding="utf-8")
        for title, header in REGISTRY_TABLES:
            section = re.search(rf"^## {title}[ \t]*$(.*?)(?=^## |\Z)", registry, re.M | re.S)
            if not section or header not in section.group(1):
                findings.append(
                    f"{display_path(REGISTRY_TEMPLATE)}: no '## {title}' table with the "
                    f"header {header!r}"
                )
    else:
        findings.append(f"{display_path(REGISTRY_TEMPLATE)}: missing")
    attributes = (
        GITATTRIBUTES_TEMPLATE.read_text(encoding="utf-8")
        if GITATTRIBUTES_TEMPLATE.is_file()
        else ""
    )
    if not SNAPSHOT_ATTRIBUTE_RE.search(attributes):
        findings.append(
            f"{display_path(GITATTRIBUTES_TEMPLATE)}: no "
            "'.claude/template-base/** linguist-generated' line"
        )


def check_plugin_scripts(findings: list[str]) -> None:
    """Plugin scripts are executable and parse as POSIX sh."""
    for script in sorted(PLUGIN_SCRIPTS_DIR.glob("*.sh")):
        rel = display_path(script)
        if not os.access(script, os.X_OK):
            findings.append(f"{rel}: not executable (chmod +x)")
        result = subprocess.run(["sh", "-n", str(script)], capture_output=True, text=True)
        if result.returncode != 0:
            findings.append(f"{rel}: sh -n failed — {result.stderr.strip()}")


def load_global_keys(findings: list[str]) -> set[str]:
    """GLOBAL_KEYS of template-sync.sh: the personal values render-global reads."""
    if not TEMPLATE_SYNC.is_file():
        return set()  # reported by check_module_parts_known
    match = SCRIPT_GLOBAL_KEYS_RE.search(TEMPLATE_SYNC.read_text(encoding="utf-8"))
    if not match:
        findings.append(f"{display_path(TEMPLATE_SYNC)}: GLOBAL_KEYS not found")
        return set()
    return set(match.group(1).split())


def check_global_rules(findings: list[str], global_keys: set[str]) -> None:
    """The kit's global rules: the identifier on the first line, paired zone markers, flat
    template:optional blocks that render-global knows, a key comment for every value, and
    level options in that comment equal to the level blocks."""
    rel = display_path(GLOBAL_RULES)
    if not GLOBAL_RULES.is_file():
        findings.append(f"{rel}: missing")
        return
    text = GLOBAL_RULES.read_text(encoding="utf-8")
    if text.split("\n", 1)[0] != GLOBAL_RULES_ID:
        findings.append(f"{rel}: the first line must be {GLOBAL_RULES_ID}")
    check_paired_markers(GLOBAL_RULES, text, findings)
    levels: list[str] = []
    for number, name in check_optional_pairs(GLOBAL_RULES, text, findings, strict=True):
        if name.startswith("level-") and name != "level-":
            levels.append(name.removeprefix("level-"))
        elif name not in GLOBAL_FIXED_BLOCKS:
            findings.append(
                f"{rel}:{number}: unknown block '{name}' — render-global knows "
                f"{', '.join(sorted(GLOBAL_FIXED_BLOCKS))} and level-NAME"
            )
    for key in sorted(global_keys):
        if f"CODING_KIT_{key}=" not in text:
            findings.append(f"{rel}: the key comment lacks CODING_KIT_{key}")
    match = LEVEL_OPTIONS_RE.search(text)
    options = [option.strip() for option in match.group(1).split("|")] if match else []
    if options != levels:
        findings.append(
            f"{rel}: level options in the key comment {options} differ from the level "
            f"blocks {levels}"
        )
    # The README shows the same key comment to users; it must name the same levels.
    readme = REPO_ROOT / "README.md"
    if readme.is_file():
        match = LEVEL_OPTIONS_RE.search(readme.read_text(encoding="utf-8"))
        named = [option.strip() for option in match.group(1).split("|")] if match else []
        if named != levels:
            findings.append(
                f"README.md: the CODING_KIT_EXPLAIN_LEVEL line names {named}, the kit "
                f"rules have the levels {levels}"
            )


def check_template_excluded(findings: list[str]) -> None:
    """The repo's .claude/settings.json excludes the template's instruction files —
    otherwise Claude Code loads template/core/CLAUDE.md as soon as a file next to it is
    read (reason in CLAUDE.md § Strukturregeln)."""
    rel = display_path(REPO_SETTINGS)
    if not REPO_SETTINGS.is_file():
        findings.append(f"{rel}: missing — needs claudeMdExcludes with {TEMPLATE_EXCLUDE!r}")
        return
    try:
        settings = json.loads(REPO_SETTINGS.read_text(encoding="utf-8"))
    except json.JSONDecodeError:
        return  # reported by check_syntax
    excludes = settings.get("claudeMdExcludes", []) if isinstance(settings, dict) else []
    if TEMPLATE_EXCLUDE not in excludes:
        findings.append(
            f"{rel}: claudeMdExcludes lacks {TEMPLATE_EXCLUDE!r} (see CLAUDE.md § Strukturregeln)"
        )


def check_plugin_paths(skills: list[Path], findings: list[str]) -> None:
    """Every `${CLAUDE_PLUGIN_ROOT}/<path>` a skill names exists in the plugin."""
    for skill in skills:
        for match in PLUGIN_PATH_RE.finditer(skill.read_text(encoding="utf-8")):
            path = match.group(1).rstrip(".:")
            if any(ch in path for ch in "<*{"):
                continue
            if not (PLUGIN_ROOT / path).exists():
                findings.append(
                    f"{display_path(skill)}: names {PLUGIN_ROOT_VAR}/{path}, which does not exist"
                )


def check_template_contract(findings: list[str]) -> None:
    """Skills and template agree on the MANIFEST contract."""
    if not MANIFEST_PATH.is_file():
        return  # reported by load_placeholder_registry
    text = MANIFEST_PATH.read_text(encoding="utf-8")
    skills = sorted((PLUGIN_ROOT / "skills").glob("*/SKILL.md"))
    rows = CORE_ROW_RE.findall(manifest_section(text, "Core-managed files") or "")
    check_manifest_format(text, skills, findings)
    check_core_table(rows, findings)
    check_union_markers(text, findings)
    check_seed_inventory(text, {source for source, _ in rows}, findings)
    check_zone_dependencies(text, {core_target(s, t) for s, t in rows}, findings)
    check_removed_table(text, {core_target(s, t) for s, t in rows}, findings)
    check_optional_blocks(text, skills, findings)
    check_plugin_paths(skills, findings)
    check_module_parts_known(text, findings)
    check_module_file_policies(findings)
    check_snapshot_contract(text, findings)
    check_detection(text, findings)
    check_hosts(text, findings)
    check_required_recipes(load_standard_recipes(text, findings), findings)
    check_recipe_summaries(findings)


def template_justfiles() -> list[Path]:
    """The justfiles a project can get: that of the core and those of the modules."""
    return [TEMPLATE_ROOT / "core" / "justfile", *sorted(TEMPLATE_ROOT.glob("modules/*/justfile"))]


def check_recipe_summaries(findings: list[str]) -> None:
    """`just --list` shows only the last comment line above a recipe, so in a comment of
    several lines that one must not continue a sentence: it does not start in lower case,
    and the line before it is blank or ends a sentence. Holds for the justfiles of the
    template and for the kit's own."""
    for justfile in [REPO_ROOT / "justfile", *template_justfiles()]:
        text = justfile.read_text(encoding="utf-8")
        for comment, recipe in COMMENTED_RECIPE_RE.findall(text):
            *details, summary = [line.lstrip("#").strip() for line in comment.splitlines()]
            if not details:
                continue
            starts_anew = details[-1] == "" or SENTENCE_END_RE.search(details[-1])
            if summary[:1].islower() or not starts_anew:
                findings.append(
                    f"{display_path(justfile)}: the last comment line above recipe '{recipe}' "
                    f"is no summary of its own, but just --list shows only that line: '{summary}'"
                )


def load_standard_recipes(text: str, findings: list[str]) -> list[str]:
    """The names of the standard recipe set as MANIFEST § Module contract lists them;
    STANDARD_RECIPES of template-sync.sh must be the same list."""
    listed = MANIFEST_STANDARD_RECIPES_RE.search(text)
    if not listed:
        findings.append(f"{display_path(MANIFEST_PATH)}: the list of the standard recipe set not found")
        return []
    names = re.findall(r"`([a-z-]+)`", listed.group(1))
    if TEMPLATE_SYNC.is_file():  # a missing script is reported by check_module_parts_known
        match = SCRIPT_STANDARD_RECIPES_RE.search(TEMPLATE_SYNC.read_text(encoding="utf-8"))
        if not match or match.group(1).split() != names:
            findings.append(
                f"{display_path(TEMPLATE_SYNC)}: STANDARD_RECIPES is not the standard recipe "
                f"set of the MANIFEST ({' '.join(names)})"
            )
    return names


def check_required_recipes(standard: list[str], findings: list[str]) -> None:
    """The core justfile and every module justfile have the recipes named in standard and
    run the commands of REQUIRED_RECIPES in them, the modules of LICENSE_MODULES also
    those of LICENSE_RECIPES; the pre-commit hook runs the features index check."""
    for justfile in template_justfiles():
        recipes = {
            name: body for name, body in JUST_RECIPE_RE.findall(justfile.read_text(encoding="utf-8"))
        }
        for recipe in standard:
            if recipe not in recipes:
                findings.append(f"{display_path(justfile)}: no recipe '{recipe}' (standard recipe set)")
        # (recipe, command) pairs: `check` carries commands from both tables.
        required = list(REQUIRED_RECIPES)
        if justfile.parent.name in LICENSE_MODULES:
            required += LICENSE_RECIPES.items()
        for recipe, command in required:
            if command not in recipes.get(recipe, ""):
                findings.append(
                    f"{display_path(justfile)}: recipe '{recipe}' does not run '{command}'"
                )
    for module in LICENSE_MODULES:
        module_dir = TEMPLATE_ROOT / "modules" / module
        if not (module_dir / "justfile").is_file():
            findings.append(f"{display_path(module_dir)}: no justfile with the license check")
    if "sh scripts/features-index.sh check" not in LEFTHOOK_TEMPLATE.read_text(encoding="utf-8"):
        findings.append(f"{display_path(LEFTHOOK_TEMPLATE)}: no pre-commit job runs the features index check")


def parse_frontmatter(path: Path, findings: list[str]) -> dict | None:
    text = path.read_text(encoding="utf-8")
    rel = display_path(path)
    if not text.startswith("---\n"):
        findings.append(f"{rel}: missing YAML frontmatter")
        return None
    end = text.find("\n---", 4)
    if end == -1:
        findings.append(f"{rel}: unterminated YAML frontmatter")
        return None
    try:
        data = yaml.safe_load(text[4:end])
    except yaml.YAMLError as exc:
        findings.append(f"{rel}: invalid frontmatter YAML — {exc}")
        return None
    if not isinstance(data, dict):
        findings.append(f"{rel}: frontmatter is not a mapping")
        return None
    return data


def check_skill_frontmatter(skill_md: Path, fm: dict, findings: list[str]) -> None:
    """Required fields, both start flags as literal booleans, no skill nobody can start,
    only fields Claude Code knows, and a description that fits the skill listing."""
    rel = display_path(skill_md)
    for field in ("name", "description", *SKILL_FLAGS):
        if fm.get(field) in (None, ""):
            findings.append(f"{rel}: frontmatter missing '{field}'")
    text = skill_md.read_text(encoding="utf-8")
    raw = text[4 : text.find("\n---", 4)]
    for flag in SKILL_FLAGS:
        if flag in fm and not re.search(rf"^{flag}:[ \t]*(true|false)[ \t]*$", raw, re.M):
            findings.append(f"{rel}: '{flag}' must be the literal true or false")
    if fm.get("user-invocable") is False and fm.get("disable-model-invocation") is True:
        findings.append(
            f"{rel}: user-invocable false with disable-model-invocation true — "
            "nobody could start this skill"
        )
    for field in fm:
        if field not in SKILL_FIELDS:
            findings.append(
                f"{rel}: unknown frontmatter field '{field}' — Claude Code ignores it "
                "without a word (typo?)"
            )
    listing = len(str(fm.get("description") or "")) + len(str(fm.get("when_to_use") or ""))
    if listing > SKILL_LISTING_CAP:
        findings.append(
            f"{rel}: description and when_to_use have {listing} characters; Claude Code "
            f"truncates the skill listing at {SKILL_LISTING_CAP}"
        )


def check_skills_dir(skills_dir: Path, findings: list[str]) -> None:
    """One SKILL.md per directory, its name equal to the directory, valid frontmatter."""
    for skill_dir in sorted(p for p in skills_dir.iterdir() if p.is_dir()):
        skill_md = skill_dir / "SKILL.md"
        rel = display_path(skill_md)
        if not skill_md.is_file():
            findings.append(f"{rel}: missing")
            continue
        fm = parse_frontmatter(skill_md, findings)
        if fm is None:
            continue
        check_skill_frontmatter(skill_md, fm, findings)
        if fm.get("name") and fm["name"] != skill_dir.name:
            findings.append(
                f"{rel}: frontmatter name '{fm['name']}' != directory '{skill_dir.name}'"
            )


def agent_tools(value: object) -> list[str]:
    """The tool names of an agent's `tools` field — a comma list or a YAML list."""
    if isinstance(value, str):
        return [tool.strip() for tool in value.split(",") if tool.strip()]
    if isinstance(value, list):
        return [str(tool).strip() for tool in value]
    return []


def check_agents_dir(findings: list[str]) -> None:
    """Every plugin agent: name equal to the file name, a description, only fields that
    take effect in a plugin, and an explicit tool list with read-only tools."""
    if not AGENTS_DIR.is_dir():
        return
    for agent_md in sorted(AGENTS_DIR.glob("*.md")):
        rel = display_path(agent_md)
        fm = parse_frontmatter(agent_md, findings)
        if fm is None:
            continue
        for field in ("name", "description", "tools"):
            if fm.get(field) in (None, "", []):
                findings.append(f"{rel}: frontmatter missing '{field}'")
        if fm.get("name") and fm["name"] != agent_md.stem:
            findings.append(
                f"{rel}: frontmatter name '{fm['name']}' != file name '{agent_md.stem}'"
            )
        for field in fm:
            if field not in AGENT_FIELDS:
                findings.append(
                    f"{rel}: frontmatter field '{field}' has no effect in a plugin agent "
                    "(unknown, or ignored for plugin agents)"
                )
        extra = [tool for tool in agent_tools(fm.get("tools")) if tool not in AGENT_TOOLS]
        if extra:
            findings.append(
                f"{rel}: tools {', '.join(extra)} not allowed — the kit's agents only read "
                f"({', '.join(sorted(AGENT_TOOLS))})"
            )


def check_plugin_contracts(findings: list[str]) -> None:
    # marketplace.json: name/owner/plugins present, every relative source exists
    marketplace_path = REPO_ROOT / ".claude-plugin" / "marketplace.json"
    try:
        marketplace = json.loads(marketplace_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        findings.append(".claude-plugin/marketplace.json: missing or unparseable")
        return
    for field in ("name", "owner", "plugins"):
        if field not in marketplace:
            findings.append(f".claude-plugin/marketplace.json: missing field '{field}'")
    for entry in marketplace.get("plugins", []):
        for field in ("name", "description", "source"):
            if field not in entry:
                findings.append(
                    f".claude-plugin/marketplace.json: plugin entry missing '{field}'"
                )
        source = entry.get("source")
        if isinstance(source, str) and source.startswith("./"):
            if not (REPO_ROOT / source).is_dir():
                findings.append(
                    f".claude-plugin/marketplace.json: source '{source}' does not exist"
                )

    # plugin.json: name/version/description
    plugin_path = PLUGIN_ROOT / ".claude-plugin" / "plugin.json"
    try:
        plugin = json.loads(plugin_path.read_text(encoding="utf-8"))
        for field in ("name", "version", "description"):
            if field not in plugin:
                findings.append(f"{display_path(plugin_path)}: missing field '{field}'")
    except (OSError, json.JSONDecodeError):
        findings.append("plugins/coding-kit/.claude-plugin/plugin.json: missing or unparseable")

    # skills: SKILL.md per directory, frontmatter per § Frontmatter of the authoring doc —
    # the plugin's skills and the repo-local ones alike
    for skills_dir in (PLUGIN_ROOT / "skills", REPO_SKILLS_DIR):
        if skills_dir.is_dir():
            check_skills_dir(skills_dir, findings)

    # agents: frontmatter per § Plugin-Agents of the authoring doc
    check_agents_dir(findings)

    # hooks.json: known event names, referenced scripts exist and are executable
    hooks_path = PLUGIN_ROOT / "hooks" / "hooks.json"
    if hooks_path.is_file():
        rel = display_path(hooks_path)
        try:
            hooks = json.loads(hooks_path.read_text(encoding="utf-8"))
            for event in hooks.get("hooks", {}):
                if event not in KNOWN_HOOK_EVENTS:
                    findings.append(f"{rel}: unknown hook event '{event}'")
        except json.JSONDecodeError:
            pass  # already reported by check_syntax
        for script in sorted((PLUGIN_ROOT / "hooks").glob("*.sh")):
            if not os.access(script, os.X_OK):
                findings.append(f"{display_path(script)}: not executable (chmod +x)")

    for name in MUST_BE_EXECUTABLE:
        path = REPO_ROOT / name
        if path.is_file() and not os.access(path, os.X_OK):
            findings.append(f"{name}: not executable (chmod +x)")

    check_plugin_scripts(findings)


def main() -> int:
    findings: list[str] = []
    registry = load_placeholder_registry(findings)
    global_keys = load_global_keys(findings)
    blocklist = load_blocklist()
    for path in iter_files():
        try:
            text = path.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue  # binary file
        check_syntax(path, text, findings)
        check_placeholders(path, text, findings, registry, global_keys)
        check_privacy(path, text, findings)
        check_blocklist(path, text, findings, blocklist)
        # Markers are HTML comments in Markdown; a script that searches for one (e.g. the
        # template's features-index.sh) names it inside a line of code, not as a marker.
        if in_template(path) and path.suffix == ".md":
            check_paired_markers(path, text, findings)
    check_privacy_cases(findings)
    check_plugin_contracts(findings)
    check_global_rules(findings, global_keys)
    check_template_excluded(findings)
    check_template_contract(findings)
    check_fragment_declarations(findings)
    check_catalog(CATALOG_DIR, findings)

    if findings:
        print(f"validate: {len(findings)} finding(s):")
        for finding in findings:
            print(f"  - {finding}")
        return 1
    print("validate: OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
