#!/bin/sh
# template-sync.sh — deterministic helper behind the coding-kit template contract
# (template/MANIFEST.md). Skills call it with resolved paths; every command prints
# tab-separated lines for the skill to show.
#
#   render [--seeds] TEMPLATE ANSWERS OUT
#       Writes the pure instantiation of TEMPLATE for the project that ANSWERS describes
#       (.claude/template-answers, MANIFEST § Answers) into OUT (missing or empty).
#       Line per file: <target> <managed|seed> <core|module>. Without --seeds only the
#       managed targets; with --seeds the seed files follow as raw instantiation
#       (template:adapt spots stay with the calling skill, and so does the license text
#       when the license is neither Apache-2.0 nor the dual license). The license files
#       follow the license kind of LICENSE_SPDX (MANIFEST § Answers, § Policies), and
#       renovate.json follows the dependency update level DEPENDENCY_UPDATES (missing or
#       empty: all where HOST offers it, else none — HOST_UPDATES).
#       Refused: HOST azure with VISIBILITY public (Azure DevOps has no public projects);
#       a DEPENDENCY_UPDATES that is no level of UPDATE_LEVELS or one HOST does not offer.
#       merge, result-check, defer and snapshot then take OUT as RENDER.
#   render-global KIT ENV OUT
#       Renders the kit's global rules KIT (global/coding-kit.md of the plugin) with the
#       personal values of ENV (the personal config ~/.claude/coding-kit.env, shell
#       syntax — read, never executed; a missing file has no values) into
#       OUT/rules/coding-kit.md (OUT missing or empty), its path below the Claude config
#       folder. Lines: key <CODING_KIT_NAME> <set|empty|missing> per value the rules read,
#       then for CODING_KIT_DEFAULT_UPDATES, which the rules do not read and a skill asks
#       for while it is missing;
#       legacy CODING_KIT_GIT_NOREPLY_EMAIL CODING_KIT_EMAIL_GITHUB <rename|superseded>
#       while the old commit address is set (superseded: the new key is set too); then
#       rendered <target>. An empty or missing value drops its template:optional
#       block: reply-language without CODING_KIT_REPLY_LANGUAGE, level-NAME unless
#       CODING_KIT_EXPLAIN_LEVEL is NAME (a level without a block is refused),
#       explain-note without CODING_KIT_EXPLAIN_NOTE, explain without level and note.
#       zones then takes OUT as SEEDS and the config folder as PROJECT.
#   set-global [--rename-legacy] KIT ENV OUT [NAME=value…]
#       Writes the personal config ENV (a missing file counts as empty) with the given
#       values into OUT/coding-kit.env (OUT missing or empty; mode 600). NAME is a
#       CODING_KIT_ key the global rules read, the default host of new projects
#       (CODING_KIT_DEFAULT_HOST, one of HOSTS), their default dependency update level
#       (CODING_KIT_DEFAULT_UPDATES, one of UPDATE_LEVELS) or the commit address of a host
#       (CODING_KIT_EMAIL_<HOST>, see commit-email); its line becomes NAME="value"
#       followed by the comment of that key in KIT. The first assignment of a key (also behind
#       export) is replaced in place and later ones are dropped, a key the file lacks is
#       appended; every other line stays as it is (a missing final newline is added).
#       --rename-legacy moves the old commit address CODING_KIT_GIT_NOREPLY_EMAIL to
#       CODING_KIT_EMAIL_GITHUB (unless that key is set or given) and removes every
#       assignment of the old key; then NAME=value is optional. Lines: set <NAME>
#       <replaced|added>, dropped <NAME>, then written coding-kit.env. Refused: an
#       unknown or repeated NAME, a tab, line break or {{ in a value, a level without a
#       block in KIT.
#   status [--base DIR] [--registry FILE] [--snapshot DIR] PROJECT
#       Compares every target of the base snapshot (.claude/template-base/<target>.base)
#       with the project. Line: <target> <state> <registry> <+a -d> <deferred>, states:
#       unchanged, extends (the project only added lines), deviates (it changed or
#       deleted lines), missing, never-had (below); <deferred> is the number of hunks
#       deferred for the target (entries of <target>.deferred in the snapshot, see
#       defer), "-" without.
#       Deferred hunks are not in the base, so they never count as a deviation.
#       --base takes the bases from a rendered DIR instead (no suffix) — for a project
#       that has no snapshot yet; merge accepts it the same way. Such a base does not
#       prove that the project had a file: in a git work tree, a target the project
#       lacks whose path its git history never had is never-had instead of missing (a
#       repository without a commit never had any).
#   changed [--registry FILE] [--snapshot DIR] PROJECT
#       Like status, for the targets the working tree touches (against HEAD, plus
#       untracked files) — the backstop of /step-done. Edits below the snapshot itself
#       come out as <path> snapshot-edited - - -.
#   merge [--base DIR] [--registry FILE] [--snapshot DIR] PROJECT RENDER OUT
#       Three-way merge per target: base snapshot, project, RENDER. Results go to
#       OUT (missing or empty). Line: <target> <class> <conflicts> <registry> <deferred>
#       (<deferred> as in status: the hunks a deferral took out of the base come back as
#       template changes), classes:
#       identical, template-only, project-only, merged (a clean merge, also when its
#       result equals the template), caught-up (project and template are equal, the
#       base differs — the template has caught up), conflict, kept (keep row: conflicts
#       resolved to the project), two-way (no base), new, missing (project deleted it),
#       never-had (with --base: the project never had it, as in status; its result is
#       RENDER, as for new), removed (no longer rendered), skipped, ignored (git ignores
#       the project's copy and it differs from RENDER — likely private content; no
#       result). A list — a target whose RENDER carries the line "# template:union"
#       (MANIFEST § Policies) — keeps both sides: as two-way its result is RENDER, then,
#       after a blank line unless RENDER ends with one, every line the project has more
#       often than RENDER, in the project's order (blank lines do not count); a conflict
#       without a keep row is resolved with both sides, the project's lines first, and
#       is merged with the number of conflicts in the third field. In a git work tree,
#       a merged .gitignore that differs from the project's adds one line per file git
#       ignores today and the result would not: <path> unignored 0 <registry> - (an
#       unresolved conflict counts with the template side winning, a deleted .gitignore
#       with the template's version). A project below the top level of its work tree
#       gets a warning instead of these lines.
#   result-check PROJECT RENDER OUT TARGET
#       Checks a result OUT/TARGET — of merge, or one the skill wrote — against the
#       project's copy and RENDER/TARGET, all normalized as merge does
#       (without the standards slot). Blank lines do not count; every other line counts
#       exactly, indentation included, and as often as it stands. Per occurrence a line
#       lost <line> (the project has it more often than the result: project content
#       would be gone), declined <line> (the template has it more often: the project
#       declines it) or foreign <line> (the result has it more often than the project
#       and more often than the template — also a second copy of a line both bring,
#       such as "steps:" for another job), each in the order of its file; then total
#       <lost> <declined> <foreign>. Writes nothing.
#   hunks PROJECT OUT TARGET
#       Numbers the hunks of the diff from the project's copy of TARGET to its merge
#       result OUT/TARGET — both normalized as merge does, without the standards slot —
#       cut as git diff -U0 cuts them, whatever the git configuration. Per hunk a line
#       hunk <n> <+a -d>, then its lines in unified form with up to two lines of the
#       project around them.
#   defer [--base DIR] [--snapshot DIR] PROJECT RENDER OUT TARGET REASON N…
#       Defers the hunks N… of TARGET (numbered as hunks numbers them) with REASON, a
#       line of text. Writes only into OUT: OUT/TARGET becomes the result without those
#       hunks, OUT/.deferred/TARGET.base RENDER/TARGET without them — the base
#       snapshot --deferred sets, so the next merge offers them again — and
#       OUT/.deferred/TARGET.deferred one entry per hunk: a line "## <date> — <reason>",
#       then the hunk. A hunk with the same lines as an entry of the snapshot's
#       <target>.deferred keeps that entry's date. Line per hunk: <target> deferred <n>
#       <date>. Refused before anything is written: a TARGET without a base (two-way),
#       without a copy in the project (new) or without a result in OUT; an empty REASON
#       or one with a tab or line break; an unknown hunk number; a second defer of
#       TARGET into OUT; a hunk that cannot be taken out of the rendered version because
#       it borders a change of the project; a deferral after which the next merge would
#       not give back the result.
#   snapshot [--seeds] [--deferred OUT] [--snapshot DIR] [--defer-zone NAME REASON]…
#            PROJECT RENDER TARGET…
#       Sets the base of each TARGET to its rendered version and drops the target's
#       deferred hunks (<target>.deferred); a TARGET that RENDER lacks loses both.
#       With --deferred, a TARGET that defer prepared in OUT gets that base and its
#       <target>.deferred instead. Line: <target> <set|deferred|removed>. A TARGET that
#       is neither rendered nor has a base is refused before anything is written. With
#       --seeds the TARGETs are seed files (RENDER from render --seeds): their base is
#       <target>.seed, which only zones reads; a TARGET with a managed base is refused.
#       --defer-zone (any number of times) defers the section zone NAME, which the
#       rendered version of a TARGET has and the project's copy lacks: the base stays
#       the rendered version, and <target>.deferred-zones next to it gets an entry per
#       zone — a line "## <date> — <reason>", then "section:<name>"; a zone the file
#       already held keeps its date. zones then reports the zone deferred. Every TARGET
#       without such a zone loses that file. Line per zone: <target> deferred-zone
#       <name> <date>. Refused before anything is written: a NAME no TARGET renders as a
#       zone, a zone the project's copy holds (a marker of it stands there), a NAME
#       given twice, an empty REASON or one with a tab or line break.
#   base-from-history KIT VERSION OUT
#       Exports the template of VERSION from the git history of a coding-kit checkout
#       into OUT/template (missing or empty OUT): the newest template commit with that
#       version; a release without template changes has the template of the commit that
#       set its version. Line: <template dir> <commit>; then varies <path> for each file
#       below core/ or modules/ of the template that differs between the first commit
#       with VERSION and that commit — a project made in between had another state.
#       Refused: a KIT that is no git checkout (the message names the clone command
#       with the homepage of the plugin.json next to this script), a version that is
#       not in the history (in a shallow clone the message names git fetch --unshallow).
#   zones [--base DIR] [--registry FILE] [--snapshot DIR] [--at NAME LINE]… PROJECT SEEDS
#         OUT [NAME…]
#       Compares the marked blocks of PROJECT with SEEDS (a render with --seeds): the
#       section:NAME zones of the seed files and the fragment:NAME blocks in the
#       module:coding-standards slot. The base of a target is <target>.base of the
#       snapshot, else <target>.seed (snapshot --seeds), or DIR/<target> with --base.
#       The zones snapshot --defer-zone deferred are in <target>.deferred-zones of the
#       snapshot; with --base none are.
#       Line per block: <target> <section|fragment> <name> <state> <+a -d>, states:
#       identical, differs, override (an override line in the project's block; the count
#       is what the template changed since the base), deferred (a zone the project lacks
#       with an entry in <target>.deferred-zones — before every other state of a missing
#       zone), new (a fragment only SEEDS has, or a zone neither the project nor its
#       base has), opted-out (a zone the base has and the project lost: the user removed
#       its markers), bare (a zone the base lacks whose content stands verbatim in the
#       file outside every zone and the slot), unconfirmed (a zone the project lacks
#       while the file has no base to tell new from opted-out), removed (a zone the
#       project and its base have and SEEDS no longer has), unmarked (the file has no
#       zone markers or no slot at all), local (only the project has it, or a removed
#       zone with an override line), no-file (the project deleted the file: it has a
#       base, or the block is a fragment), new-file (a seed file the project lacks and
#       has no base for: the template added it), broken (unbalanced, nested or duplicate
#       markers), skipped (skip row). A block that neither side has gets no line.
#       OUT/<target> is the project file with every differing, new and removed block
#       applied — only the NAMEs given, if any; for a new-file it is the whole rendered
#       file; opted-out, bare, unconfirmed and deferred zones only when named, a
#       deferred one in a file without zone markers only where its content stands (like
#       an unmarked one). A differing block is replaced, a removed zone is deleted with
#       its content; a bare zone, and an opted-out or deferred one whose content still
#       stands, gets its markers around that text; a new zone goes behind the nearest
#       zone before it in the render that the file has (or that arrives with it; one
#       that --at moves takes it along), unless a heading the file has lies between
#       them; else before the first heading or zone that follows it in the render and
#       stands in the file; else to the end — headings count outside every block and
#       fenced code; a new fragment goes behind its nearest predecessor in the slot
#       (without one to the slot's start) and replaces the template's placeholder text
#       in a slot without fragments; any other text there stays. --at NAME LINE (any
#       number of times) puts the section zone NAME before line LINE of the project's
#       copy, one behind the last line meaning the end: a zone this run inserts goes
#       there instead (a bare one with its text), a zone of the file moves there — as it
#       stands, or with the content this run applies. Refused: a LINE inside a block,
#       the slot or text that gets its markers in place, or behind the end; a file with
#       broken markers, a skip row or without a copy in the project; a fragment; a NAME
#       given twice; a NAME no render or project file has as a section zone; a missing
#       zone this run does not apply; a zone this run removes. A refusal writes nothing,
#       OUT included.
#       OUT/.zones/<kind>/<name>.<project|template|base> hold the blocks for the diffs,
#       OUT/.zones/section/<name>.deferred the entry of a deferred zone.
#   compare [--answers FILE] [--registry FILE] [--run-log LOG] [--previous FILE] TEMPLATE
#           PROJECT OUT
#       The whole distance of PROJECT to the current template, whatever its history:
#       PROJECT against a fresh render of TEMPLATE for its answers, without snapshot,
#       base or merge. render --seeds, status --base, hunks, zones, lock-check, detect
#       and host do the work, each in a subshell of its own. Writes into OUT (missing or
#       empty) only when all of them worked: render/ (the render, every file with the
#       suffix .render — inside a project a CLAUDE.md, skill or rule of the template
#       would otherwise take effect when an agent reads it), findings.tsv, header.md,
#       hunks/<target>.hunks per managed target that extends or deviates (the hunks of
#       hunks from the project's copy to the render: - lines are the project's, + lines
#       the template's), zones/<kind>/<name>.<project|template> (the blocks zones writes,
#       none of a file git ignores) and contract/<command>.tsv (what lock-check,
#       recipe-check, detect and host print). A line of findings.tsv: <area> <target>
#       <part> <state> <count> <registry> <key> <checksum> <since>, areas:
#       managed — part - with the state of status --base; ignored instead of extends or
#       deviates when git ignores the project's copy (it may hold private content: no
#       hunks). Then per hunk part hunk:<n>, states extends (only the project has
#       lines), adapt (a template line holds a <!-- template:adapt: marker — a spot the
#       project concretizes) or deviates.
#       seed — part - with unchanged, differs or ignored (count: the non-blank lines
#       outside every zone and the slot, which belong to the project), missing or
#       never-had. Then per zone part section:<name> with the state of zones against an
#       empty base — a zone the project lacks is bare, unmarked or unconfirmed, as no
#       history tells new from opted-out —, adapt instead of differs when the
#       template's block holds the marker.
#       slot — per fragment of the standards slot part fragment:<name>, states as zones
#       gives them.
#       A file the project lacks gets no zone or fragment lines, only its file line.
#       legacy — part -: removed or renamed, an old target of MANIFEST § Removed and
#       renamed targets the project still has (whatever its stamp); old-format,
#       .claude/instructions.md; own, a file git lists (ignored ones left out) right in
#       a folder of a managed target that is no target, no contract file below .claude/
#       and none the template has the project put there: feature files
#       (features/F-NNN-*.md) and ADRs (docs/adr/NNNN-*.md). Own files need a work tree.
#       ignored instead of removed, renamed or old-format when git ignores the file (it
#       may hold private content).
#       contract — target -: part stamp, state current, differs (from the kit version)
#       or none; part lock-check, state no-mise-toml, else per line of lock-check part
#       lock-check:platforms (set or missing), lock-check:lockfile (missing) or
#       lock-check:tool:<name> (its state); part recipe-check, state no-justfile, else per
#       line of recipe-check part recipe-check:recipe:<name> (present or missing) or
#       recipe-check:gate:<name> (called or missing); part detect, state no-git (it needs
#       a work tree), else per line part detect:<module|fragment|tool>:<name> with its
#       state; per line of host part host (state <host>/<source>) or host:<line kind> (its
#       values, joined by /). The ci lines of lock-check, the signals, the characteristic,
#       the workspace and the slot lines of detect stand in contract/ only.
#       registry — per path of a Files row part -: deviates (one of its targets — the
#       file lines of managed, seed and legacy — is not unchanged), no-deviation (all
#       are) or no-target (none matches), registry the row's kind; per row of ## Rules
#       part rule: declines for a module:, fragment: or tool: row, else rule; then
#       unregistered per managed target without a row that deviates, is missing or,
#       ignored, lost lines — an addition needs no row.
#       <count>: "+a -d", the lines only the project has and those only the template
#       has, or "-"; <registry> as below. <key>: <area>:<target>, then #<part> unless the
#       part is -; a hunk's part there is hunk:<checksum of its changed lines>, so it
#       does not hang on the number; a key that comes again gets .2, .3 … behind it.
#       <checksum>: cksum over key, state, count, registry kind, the Files row that
#       matches the target, and the content of the finding (its hunks or changed lines,
#       its blocks, the file of a leftover git does not ignore, its row or line).
#       <since>: - for a finding that gets no entry in the report, as it has no
#       distance or another line carries it — state unchanged or identical; registry
#       deviates (the row still has its deviation); contract stamp current,
#       lock-check:platforms set, lock-check:tool:… complete or no-url, recipe-check:…
#       present or called, detect:… covered, host and host:remote; a managed file line
#       with hunks (they carry the entries); a seed file line that differs or is ignored
#       (its content outside the zones belongs to the project) —, gone instead when FILE
#       has its key (its entry is resolved). Every other finding: new without --previous;
#       with it, same (key and checksum stand in the previous report), changed (the key
#       does, with another checksum) or new. A key only FILE has gets a line of its own,
#       every field - but key and checksum, since gone. FILE is the previous
#       comparison.md: only its lines
#       <!-- finding <key> <checksum> --> count, each on a line of its own.
#       header.md is a header block (---, key: value lines, ---): date, kit-version (of
#       TEMPLATE), stamp (none without one), answers (present; derived when the project
#       has no answers file — then --answers is needed), module, fragments, host,
#       visibility (of the answers, - when empty), commit (short hash, -dirty with
#       uncommitted changes, none without a commit, - outside a work tree), run-log (the
#       name of LOG, the protocol of the run the comparison follows, - without), then
#       per group of findings — managed, hunk, seed, section, fragment, legacy,
#       contract, registry (the area for legacy, contract, registry and a file line,
#       else the kind of the part) — "<state> <n>, …" (contract by command), since
#       "<since> <n>, …" (without -) and previous (the date of FILE, unknown when it
#       names none, - without --previous). Lines: report
#       private/template-migration/comparison.md <ignored|not-ignored> (whether git
#       ignores the report there; not-ignored also outside a work tree), previous
#       <date|unknown|->, count <group> <state> <n>, since <since> <n> (without -).
#       Nothing is written into PROJECT, its git index included.
#       Refused before anything is written: no answers file and no --answers, answers
#       the render refuses, a LOG that is no log-*.md right in
#       private/template-migration/ of PROJECT, a FILE that is not there.
#   lock-check PROJECT
#       Checks the mise.lock of PROJECT against lockfile_platforms in [settings] of its
#       mise.toml and the platforms its CI installs on: runs-on of the workflows that
#       use jdx/mise-action (for ${{ matrix.KEY }} the values the file gives KEY, else
#       unknown), and the pools of an azure-pipelines.yml that runs mise
#       install (vmImage ubuntu-* or windows-* by name; a pool of own agents, any other
#       image or no pool unknown). Only the line mise none without a mise.toml (a
#       .mise.toml does not count: the contract names mise.toml). Else lines: platforms
#       <list|missing>; ci <platform|unknown> <runs-on|vmImage:IMAGE|pool:NAME|-> <file>
#       per runner, or ci none; lockfile missing. Without the setting or the lock file
#       nothing follows. Then per lock entry or configured tool: tool <name> <version>
#       <state> <missing platforms>, states complete, gaps (platforms missing, none of the
#       CI), ci-gap (a CI platform missing — the CI installs with --locked and fails),
#       no-url (a backend that records no download URL, e.g. npm or cargo — never a gap),
#       unlocked (in mise.toml, not in the lock), stale (in the lock, not in mise.toml).
#   recipe-check [--answers FILE] TEMPLATE PROJECT
#       Checks the justfile of PROJECT (under any name just accepts) against the module
#       contract (MANIFEST § Module contract). What counts is what the justfile of the
#       module of the answers has, without .claude/template-answers that of the core (note
#       on stderr). Line per recipe of the standard set and license-check: recipe <name>
#       <present|missing>; then per check its recipe check runs: gate
#       <features-index|workflow-lint|license-check> <called|missing>. Only the line
#       justfile none without a justfile. An alias is a recipe, imported files count (an
#       own recipe wins over an imported one), the recipes of a mod do not. A gate is
#       called when check reaches it: in its own lines, through a dependency or a call of
#       just, in any of its variants for single systems ([unix], [windows] …);
#       license-check also counts as the recipe of that name, whatever it runs. The files
#       are read as text, nothing in them is executed or expanded: what a script that check
#       starts runs in turn stays unseen, so does a command inside a string (sh -c "…"),
#       and an import whose path holds a variable is not followed (note on stderr).
#   detect [--changed] [--answers FILE] [--registry FILE] TEMPLATE PROJECT [SIGNAL…]
#       Matches the signals of PROJECT against the stack modules and catalog fragments
#       of TEMPLATE (MANIFEST § Detection). Without SIGNAL it reads the files git lists
#       for the project; with --changed only the signals the working tree adds against
#       HEAD; with SIGNAL arguments (type:value, a file signal names a planned path)
#       only those. Line per hit: <module|fragment> <name> <covered|declined|missing>
#       <signal (first path[ +more])>, … — modules first. A fragment is covered by its
#       marker in the slot or because the module of the answers declares it — the render
#       brings it, but only into an intact slot: when CODING-STANDARDS.md lacks one, a
#       declared fragment is missing. Without --changed and SIGNAL the first line then is
#       slot <file> <missing|broken>, broken when only one of its two markers is there or
#       they are in the wrong order; a project without the file gets neither. Without
#       .claude/template-answers the module check is skipped (note on stderr). Before
#       them, a line per module whose MODULE.md says that it does not cover a workspace
#       found here, unless the module is declined, with every place of it: workspace
#       <module> uncovered <workspace:KIND (path[, path]…)>, …. Without
#       --changed and SIGNAL, then a line per characteristic fragment of the catalog:
#       characteristic <name> <covered|declined|open> <characteristic> — covered and
#       declined as for a fragment, open otherwise. Then a line per tool the template
#       has no convention for: tool <name> <unknown|declined> <tool:name (first
#       path[ +more])>.
#   migrate [--index FILE] [--sections INTAKE,PLAN,HISTORY] PROJECT OUT
#       Moves the document model before coding-kit 2.0.0 — PROGRESS.md with its
#       FEATURE-INDEX block and PROGRESS-ARCHIVE.md of PROJECT — into one feature file per
#       F-number, OUT/features/F-NNN-<short name>.md (OUT missing or empty; MANIFEST
#       § Features), word for word. An F-number is F-NNN with an optional substep suffix of
#       lower-case letters and digits, also combined and in parts after a hyphen (F-012b,
#       F-012b1, F-012b/c, F-012c-1, F-008-2e), in a table cell also in bold, italics or as
#       code; its number is F-NNN. A heading starting with an F-number (after a status
#       bracket in front of it) is an entry of that number, a substep with a suffix;
#       without one, a heading that names a single number anywhere is its entry too
#       (listed as assigned), one that names several stays outside every entry (its
#       candidates listed). A heading deeper than its entry stays in it, whatever number
#       it names — in the archive, whose sections may change their level, except one in
#       the form of an entry (a dash or colon after the number) of another number, which
#       starts that entry; a heading that stays and would be an entry of another number at
#       the level of the entries (by its start or its only number) is listed as nested.
#       Number, title and status come from the FEATURE-INDEX (a "(→ aufgegangen in F-…)"
#       suffix: SUPERSEDED with superseded-by; a substep line only names its number); an
#       open entry gives its text to the intake section, its substeps to the plan; the
#       archive sections of a number become history entries and a Done row without an
#       archive section the history heading <F-number> — <description> (<date>). The
#       history is sorted by date — an undated entry takes the date before it —, on the
#       same date substeps by their suffix (numbers in it as numbers) and the entry of the
#       number itself last. A quote block (> lines) right below the H1 holds, word for
#       word, what the old files said about the number as a whole: its index lines with
#       those of its substeps, its Done rows, the heading of an open entry that differs
#       from the H1 or whose title is listed (it may still change), and each status
#       paragraph (from the **Status:** line to the next blank line, heading or code
#       fence), which leaves the intake; a line > parts the groups. A Done table is a
#       table of PROGRESS.md outside the F-entries under a heading with a word done, or
#       one that starts with erledigt, abgeschlossen or fertig (any case), or whose first
#       row with an F-number ends in a date; its rows with an F-number are Done rows, any
#       other table stays content. Headings inside a moved block keep their distance to
#       it.
#       Status words, in any case and with a punctuation mark after them: in-progress, in
#       progress, in arbeit (IN-PROGRESS); done, erledigt, abgeschlossen, fertig (DONE);
#       dropped, gestrichen, verworfen, abgelehnt, won't-fix, wontfix (DROPPED);
#       superseded, aufgegangen, ersetzt, merged (SUPERSEDED); planned, geplant (PLANNED);
#       backlog. They count at the start of the **Status:** line of an open entry (before
#       its first substep; the line leaves the intake), in a bracket, round or square, at
#       the start or end of an index line (it leaves the title) and in such a bracket in
#       the heading of an entry of the number, in front of the number too (not inside a
#       code fence). Any other first word of a status line, a bracket with an ambiguous
#       word (geschlossen, closed, offen, open) in any case and a bracket with a single
#       other word in capitals are listed as unknown, give no status and stay in the
#       title. Status: SUPERSEDED from the index; else the status of the entries (status
#       line, else heading bracket), else of the index — a closing one (DONE, DROPPED,
#       SUPERSEDED) stays, BACKLOG or PLANNED become IN-PROGRESS once there is history;
#       else IN-PROGRESS with history and an open entry, DONE with history alone, PLANNED
#       with substeps, BACKLOG. The title is the shortest candidate that keeps the title
#       rule of features-index.sh, else the shortest one (listed as title): the index
#       line, the heading of an open entry and of an archive section of the number itself
#       — without number, recognized status brackets and a date at the end; without any,
#       the heading of its first open entry, of its oldest archive section, the
#       description of a Done row of the number itself, else the number (listed as title
#       … none). The file name comes from the title. created and done are the earliest
#       and latest written date — the history, the Done rows also of a number with an
#       archive section, lines **<word for done>:** <date> such as **Abgeschlossen:**
#       2026-03-04 in the entries of the number; the git history of the two files fills
#       in the day a number first appeared (also when earlier) and, without a written
#       one, the day its index line got (DONE). type is always feature. --sections names
#       the three section headings (default Intake,Plan,History) in the language of the
#       living docs; --index copies a rendered features/INDEX.md to OUT with next-feature
#       set.
#       Lines: unassigned <file> <from-to> <heading|(preamble)|(done row)> follows
#       <F-entry before it in the file|-> [candidates <F-NNN,…>] (a block with content
#       outside every F-entry, e.g. an old "Schritt 1.2"; the text before the first heading
#       below the title; a Done-table row without an F-number — content as migrate-check
#       counts it; a heading that names several numbers), assigned <file> <line> <F-number>
#       <heading>, nested <file> <line> <F-number> <heading>, conflict <F-NNN> <index
#       status> <entry status>, status <F-NNN> unknown <word>, empty <F-NNN> (only index
#       lines), title <F-NNN> <none|faults: long,colon,hash,start,status>, date <F-NNN>
#       <created|done> git, missing <F-NNN>
#       <created|done|superseded-by>, feature <F-NNN> <status> <path> <sources: index,
#       index-substeps:<n>, open, archive:<n>, done-row:<n>> <origin of the status:
#       entry:<word>|index:<word>|history|substeps|default>, type feature
#       <count>, next-feature <F-NNN>; then the lines of migrate-check over the result,
#       without the ranges listed as unassigned (zone, lost, lost-lines); requirements
#       REQUIREMENTS.md (left to the skill), index features/INDEX.md. Nothing is written
#       into PROJECT.
#   migrate-check PROJECT OUT [FILE…]
#       The proof that a migration kept every line: each content line of PROJECT's
#       PROGRESS.md and PROGRESS-ARCHIVE.md must stand in OUT/features/F-*.md or a FILE
#       (a file other content moved to, e.g. the CLAUDE.md) as often as in the old files —
#       in any of those files, compared without CR, blanks at either end, one leading
#       quote marker (>) and the marker of a heading (#…). Structure is left out: blank
#       lines and rules, the first level-1 heading of each file, the marker,
#       next-feature: and features: lines of the FEATURE-INDEX block, section zones with
#       their text (a zone without its closing marker is no zone), the header row (without
#       an F-number) and separator of a table, and collection headings — headings without
#       an F-number under which only structure, rows of a Done table (see migrate) and
#       the FEATURE-INDEX block stand. Every other line is content, in a code block too.
#       Lines: zone <file> <name> <from-to> per zone left out; lost <file> <from-to>
#       <first line> per run of lost lines — structure between them does not end a run,
#       tabs become blanks, a line kept fewer times than written is lost from its later
#       occurrences on; lost-lines <count>. Exit status 1 when a line is lost. Nothing is
#       written.
#   settings CONFIG
#       Reads CONFIG/settings.json, the user settings of Claude Code (CONFIG is the
#       config folder, ~/.claude or $CLAUDE_CONFIG_DIR). Lines: file
#       <missing|valid|invalid> (invalid with a reason, then nothing else), then per
#       setting the kit sets (autoMemoryEnabled, cleanupPeriodDays) key <name> <raw
#       value|missing|duplicate>. Only the top level counts.
#   set-settings CONFIG OUT NAME=value…
#       Writes CONFIG/settings.json (a missing file counts as {}) with the given values
#       into OUT/settings.json (OUT missing or empty). An existing top-level member gets
#       the new value in place, a missing one is inserted first in the object with the
#       indentation of the members; every other byte stays. Lines: set <name>
#       <replaced|added>, then written settings.json. Refused: another NAME, a value
#       other than true/false (autoMemoryEnabled) or a positive whole number
#       (cleanupPeriodDays), a NAME given twice, a file that is no valid JSON object or
#       has the NAME twice — then nothing is written.
#   memory-dir CONFIG PROJECT
#       Finds the auto memory folder of PROJECT: autoMemoryDirectory of the local, then
#       the project, then the user settings (~/ follows HOME); else
#       $CLAUDE_CODE_PROJECT_DIR_NAME below CONFIG/projects; else the folder named after
#       the main checkout (worktrees share it; every byte that is no ASCII letter or
#       digit becomes -, the path as given and with symlinks resolved); else every
#       folder whose transcripts name that path as working directory. Line:
#       <setting|env|name|transcript|none> <present|absent> <own|shared> <memory
#       folder>; shared holds other projects too: the user setting, the env name, or a
#       folder whose transcripts name a name twin (another path the rule maps to the
#       same folder, "my app" and "my.app"); none names the folder the rule gives.
#   host [--answers FILE] PROJECT
#       Names the git host of PROJECT (MANIFEST § Hosts). Lines: host <name>
#       <answers|remote|none> — HOST of the answers, else what the remote origin
#       suggests (a supported host as itself, anything else git), else git without a
#       remote; remote <kind> <host name|->, kinds: a supported host, gitlab, forgejo,
#       other (another server, e.g. GitHub Enterprise or Azure DevOps Server), local
#       (a path or file:// URL), none; unsupported <kind> for a recognized host the kit
#       does not support yet (it runs as git); no-origin <names> when other remotes exist
#       but no origin; mismatch <HOST> <kind> when the answers name another host than
#       the remote suggests. Only the host name of a URL is printed, never a user or
#       token.
#       Refused: a HOST that is no supported host.
#   remote-check URL
#       Checks a clone URL before a project is connected to it. Lines: remote <kind>
#       <host name|-> as host names it; then credentials when the URL carries a password
#       or token (scheme://user:secret@…; nothing is contacted), else reach <state>
#       from git ls-remote: empty (no refs — the repository may be connected), refs
#       <count>, not-found (missing repository or no rights; Azure does not tell them
#       apart), host-key (ssh does not know the server's key yet), timeout (no answer
#       within 60 seconds, REMOTE_CHECK_SECONDS sets another limit), denied (key or
#       login not accepted), failed (anything else). git asks nothing: no terminal
#       prompt, and ssh in batch mode unless the user configured an ssh command. Only
#       the host name of the URL is printed, never the URL, a user, a token or git's
#       messages. Refused: an empty URL or one starting with -.
#   commit-email [--answers FILE] ENV PROJECT
#       The commit address of PROJECT: the host as host names it, then the address the
#       personal config ENV (read, never executed; a missing file has no values) holds
#       for that host — CODING_KIT_EMAIL_<HOST> in upper case, on github also the older
#       CODING_KIT_GIT_NOREPLY_EMAIL. Never the address of another host. Lines: host
#       <name> <answers|remote|none>; email <config|legacy|missing|invalid> <key>
#       <address|->, invalid for anything but a plain address (letters, digits and
#       . _ % + - around one @, a domain with a dot) — so the value is safe to quote.
#   default-host ENV
#       The host a new project starts on, read from CODING_KIT_DEFAULT_HOST in the
#       personal config ENV (read, never executed). Line: default-host <host>
#       <config|none|invalid> [value]; without the key github (none), a value that is no
#       name of HOSTS gives github with invalid and the value.
#   default-updates ENV HOST
#       The dependency update level a new project on HOST starts with (DEPENDENCY_UPDATES,
#       MANIFEST § Answers), read from CODING_KIT_DEFAULT_UPDATES in the personal config
#       ENV (read, never executed). Line: default-updates <level> <config|none|unsupported|
#       invalid> [value] — config: the value, HOST offers it; unsupported: HOST does not
#       offer the value, the level is the highest HOST offers below it; none: no key or an
#       empty one, the level is all where HOST offers it, else none; invalid: the value is
#       no level of UPDATE_LEVELS, the level is that of none. Refused: a HOST that is no
#       name of HOSTS.
#   updates [--answers FILE] PROJECT
#       The host and dependency update level of PROJECT, for scripts/dependency-updates.sh.
#       Lines: host <name> <answers|remote|none> as host names it — HOST of the answers,
#       else what the remote suggests (render takes github for answers without HOST; the
#       remote keeps a project on another server from being checked for Renovate); level
#       <level> <answers|default> — DEPENDENCY_UPDATES of the answers, default when they
#       lack it or leave it empty: all where the host offers it, else none (HOST_UPDATES).
#       Refused: a level that is no level of UPDATE_LEVELS or one this host does not
#       offer — the check render makes for its host.
#   synced-folder PATH | synced-folder --config ENV
#       Whether the folder PATH — or the projects folder CODING_KIT_PROJECTS_DIR of the
#       personal config ENV (read, never executed; a leading ~, $HOME or ${HOME} counts
#       as HOME) — lies in the folder of a sync service: OneDrive by the variables
#       OneDrive, OneDriveConsumer and OneDriveCommercial, Dropbox by $HOME/Dropbox when
#       it exists. On macOS also iCloud Drive ($HOME/Library/Mobile Documents), the
#       services in $HOME/Library/CloudStorage, and $HOME/Desktop and $HOME/Documents when
#       macOS says that the folder itself is in the cloud (isUbiquitousItem, asked through
#       osascript; without the answer true it counts as local) — by iCloud or another
#       service. Both sides are compared in one form: \ as /, a leading /x/ (Git Bash) as
#       X:/, no / at the end, a drive path in any case, on macOS every path. Line: synced
#       <onedrive|dropbox|icloud|cloudstorage|desktop-documents> <sync folder as given>,
#       local, or none (ENV without the key). Writes nothing. Refused: an empty PATH, a
#       tab or line break in it.
#   mise-check
#       Whether the tools a project pins with mise reach this shell. Terminals, VS Code
#       and Claude Code take their PATH from an interactive shell, so the activation line
#       belongs at the end of its startup file, after other tool managers such as nvm.
#       Reads the environment only: SHELL, HOME, ZDOTDIR, PATH, MISE_DATA_DIR,
#       XDG_DATA_HOME, MISE_SHELL. Lines: shell <name>; mise <found|missing>; rc
#       <file|-> <exists|missing|-> — the startup file (zsh ${ZDOTDIR:-$HOME}/.zshrc;
#       none for other shells, which file bash reads depends on the system, so only the
#       line is named); line <last|present|commented|absent|-> — a line with
#       `mise activate` in it, last when no command follows the last active one; shims
#       <dir> <on-path|off-path>; activated <yes|no> — shims on PATH, or MISE_SHELL set
#       by an activation without shims; shadowed <tool> <dir> per shim that a directory
#       before the shims on PATH also holds, the install directories of mise itself
#       aside (shims on PATH only); add <line|-> — the activation line for this shell
#       (zsh, bash, fish); then verdict — the first that fits: ok (activated, nothing
#       shadowed), commented (only commented out in rc), manual (no startup file known:
#       name the line), restart (the line is in rc but not yet active), hook (the line
#       ends rc, yet something is shadowed: restart, and if it stays, something switches
#       versions on cd), offer (offer to append the line). Writes nothing; PATH changes
#       only after the terminal or editor restarts.
#       On Windows (uname -s MINGW*, MSYS* or CYGWIN*) programs take PATH from the Windows
#       environment, not from a shell, so the shims belong at the front of the user PATH.
#       There the shell is named without .exe, the shims lie below %LOCALAPPDATA%\mise
#       unless MISE_DATA_DIR or XDG_DATA_HOME say otherwise (any form, given as a POSIX
#       path via cygpath, spelled as PATH has it — Windows ignores case), rc, line and add
#       are always -, and a line userpath <present|absent|unknown> follows shims — the user
#       PATH read through PowerShell, unknown when that fails. The verdict there, after
#       ok: offer-path (not in the user PATH, or a folder of the user PATH before the shims
#       shadows one: offer to put them first), manual (user PATH unknown, or shadowed only
#       from outside it — the system PATH and Git Bash come first), restart (in the user
#       PATH, not yet active).
#   set-mise RC OUT
#       Writes the startup file RC (a missing file counts as empty) with the activation
#       line for the shell of SHELL appended — after a blank line and a comment — into
#       OUT/<name of RC> (OUT missing or empty). Every line of RC stays; the caller copies
#       the file after approval. Line: written <name>. Refused: a shell without a known
#       activation line (see mise-check), and Windows.
#   set-mise-path
#       Windows only: puts the mise shims folder (see mise-check) first in the user PATH
#       — every other entry stays, in order and as written; an entry for the folder in
#       another spelling (%LOCALAPPDATA%\mise\shims, other case) moves to the front as
#       written; the value keeps its type (REG_EXPAND_SZ when new) — and tells
#       Windows, so programs started afterwards see it. Writes the registry itself, so
#       the caller asks first. Line: written user-path <folder as Windows writes it>.
#       Refused: not Windows, no PowerShell, the write fails.
#   tool-check TOOL...
#       Whether each TOOL runs outside any project: from a directory on PATH other than
#       those of mise — its shims stop there without a version, its install directories
#       (an activation without shims puts those of the current project first) hold
#       project versions — or with a global version in mise (`mise which` from HOME).
#       Reads PATH, HOME, MISE_DATA_DIR and XDG_DATA_HOME (on Windows LOCALAPPDATA, see
#       mise-check). Line per TOOL: tool <name> <present|missing>. Refused: a TOOL that is
#       empty or holds a slash.
#   blocklist PROJECT
#       Creates PROJECT/private/blocklist.txt, the project-private terms of the privacy
#       lint, with explaining comments only — the user adds the names; no skill asks for
#       them or reads the file. Line: created; exists when the file is there, also empty
#       or as a link — it is neither read nor changed; not-ignored when git does not
#       ignore the path (no work tree, or no rule for private/ in .gitignore) — then
#       nothing is written. The text goes to a file next to its place first and is then
#       moved there, so an interrupted write leaves no half file.
#   log-start PROJECT KIND
#       Opens the protocol of an update-conventions run:
#       PROJECT/private/template-migration/log-<date>-<from>-to-<to>.md, <from> the stamp
#       (.claude/template-version, none without one), <to> the version in the
#       plugin.json next to this script; when the name is taken, -2, -3 … follows — a
#       protocol is never overwritten. KIND names the run, comma-separated: sync,
#       migration, features, host, revise. The new file holds only its header block, the
#       skill appends the entries. Between two --- lines: started (date and time),
#       stamp-before, kit-version, kind, commit-before (short hash, none without a
#       commit), previous-log, state running; then stamp-after, check, module,
#       fragments, host and visibility as - until log-end sets them. previous-log is the
#       protocol of the folder with the latest started (in the same second X-2 after X);
#       a file without a header block does not count as a protocol. Lines: log <path
#       below PROJECT>, previous <name|-> <state|->; or not-ignored when git does not
#       ignore the path (no work tree, or no rule for private/ in .gitignore) — then
#       nothing is written. Written as blocklist writes. Refused: an unknown kind, a
#       stamp that is no version.
#   log-end [--answers FILE] [--proposals] PROJECT LOG STATE CHECK
#       Closes the protocol LOG (the path log-start printed) of a running run: state
#       STATE (complete, aborted), check CHECK (green, red, not-run — the result of
#       just check, or of the project's own checks without a justfile), stamp-after the
#       stamp now, and module, fragments, host and visibility from MODULE, FRAGMENTS, HOST
#       and VISIBILITY of the answers (- where a value is missing). Only lines of the
#       header block change; the rest of the
#       file stays byte for byte. --proposals is for a run that checked the proposals —
#       update-conventions checks them in every run: the header block of
#       private/template-migration/proposals.md gets updated (today), run
#       (<stamp-before>-to-<kit-version> of LOG, the run that checked the file last)
#       and count, the number of proposals — its level-2 headings outside fenced code
#       blocks; a file without a header block gets one in front. Lines: ended <LOG>
#       <STATE>; with --proposals then proposals <count|missing> (missing: no
#       proposals.md, nothing written). Refused before anything is written: a LOG that
#       is no log-*.md right in private/template-migration/, is missing, has no header
#       block or is no longer running; an unknown STATE or CHECK.
#
# Options name a stand-in for a file of PROJECT, so a skill can go on with files it
# prepared in a temp folder while a write below .claude/ waits for approval:
#   --answers FILE   instead of .claude/template-answers
#   --registry FILE  instead of .claude/convention-overrides.md
#   --snapshot DIR   instead of .claude/template-base (snapshot writes there)
# Options come before the operands; a command refuses one it does not take.
#
# <registry> is the kind of the matching row in the Files table of
# .claude/convention-overrides.md: skip, keep, adapt, registered (row without kind) or
# none. Table rows outside ## Files and ## Rules — the registry format before 1.1.0 —
# are not read; status, changed, merge and zones warn about them on stderr.
# Comparisons ignore CR line ends, a missing final newline and the content of the
# module:coding-standards slot (fragments are synced one by one, never with the file).
# A marker (slot, section, fragment, override) counts only on a line of its own.
#
# POSIX sh plus git, awk, sed, find, sort, tar and mktemp. No network, no writes outside
# the named directories and a private temp directory. Exit status 1 on a contract
# violation, 2 on wrong usage, 3 when PROJECT has no base snapshot (status, changed).

set -eu

TAB=$(printf '\t')
NL='
'
SNAP_DIR=.claude/template-base
REGISTRY=.claude/convention-overrides.md
ANSWERS_FILE=.claude/template-answers
# Signal types detect reads (MANIFEST § Detection); the validator compares the list
# with the MANIFEST table.
SIGNAL_TYPES='npm pypi go tool file workspace'
# The kinds of a workspace: signal, compared the same way.
WORKSPACE_KINDS='pnpm npm uv go'
# Git hosts the kit supports (MANIFEST § Hosts); the validator compares the list with the
# MANIFEST table.
HOSTS='github azure git'
# Dependency update levels of a project (MANIFEST § Answers, DEPENDENCY_UPDATES), lowest
# first; the validator compares them with the key comment of CODING_KIT_DEFAULT_UPDATES
# in the kit rules.
UPDATE_LEVELS='none alerts security all'
# The levels each host offers, HOST:LEVEL,LEVEL… (MANIFEST § Hosts); the validator
# compares them with the table. A host without an entry offers none only.
HOST_UPDATES='github:none,alerts,security,all azure:none,all git:none'
SLOT_OPEN='<!-- module:coding-standards -->'
SLOT_CLOSE='<!-- /module:coding-standards -->'
# Where update-conventions keeps its protocols and the kit proposals (log-start, log-end).
LOG_DIR=private/template-migration

# The values parse_opts and git_state set, at their defaults — before a command, and
# again in each subshell compare runs a command in.
default_opts() {
  BASE_DIR=
  ANSWERS_OPT=
  REGISTRY_OPT=
  SNAPSHOT_OPT=
  DEFERRED_OPT=
  # Lines "<name><TAB><reason>", one per --defer-zone.
  DEFER_ZONES=
  # " <name>=<line>" per --at.
  ZONE_AT=
  INDEX_OPT=
  SECTIONS_OPT=Intake,Plan,History
  RENAME_LEGACY=0
  CONFIG_OPT=
  RUN_LOG_OPT=
  PREVIOUS_OPT=
  CHANGED=0
  SEEDS=0
  PROPOSALS=0
  # Set by git_state (merge; status with --base; compare).
  GIT_STATE=none
}

die() {
  printf 'template-sync: %s\n' "$*" >&2
  exit 1
}

# The name of a section zone or fragment: lowercase letters, digits and hyphens.
check_block_name() {  # NAME
  case $1 in
    '' | *[!a-z0-9-]*) die "invalid block name '$1' — pass each name as an argument of its own" ;;
  esac
}

# The reason of a deferral: one line of text, without tabs, not blank.
check_reason() {  # REASON
  case $1 in
    *[[:cntrl:]]*) die "the reason must be one line of text, without tabs" ;;
    *[![:space:]]*) ;;
    *) die "a reason is required" ;;
  esac
}

usage() {
  cat >&2 << 'EOF'
usage: sh template-sync.sh render [--seeds] TEMPLATE ANSWERS OUT
       sh template-sync.sh render-global KIT ENV OUT
       sh template-sync.sh set-global [--rename-legacy] KIT ENV OUT [NAME=value...]
       sh template-sync.sh status [--base DIR] [--registry FILE] [--snapshot DIR] PROJECT
       sh template-sync.sh changed [--registry FILE] [--snapshot DIR] PROJECT
       sh template-sync.sh merge [--base DIR] [--registry FILE] [--snapshot DIR] PROJECT RENDER OUT
       sh template-sync.sh result-check PROJECT RENDER OUT TARGET
       sh template-sync.sh hunks PROJECT OUT TARGET
       sh template-sync.sh defer [--base DIR] [--snapshot DIR] PROJECT RENDER OUT TARGET REASON N...
       sh template-sync.sh snapshot [--seeds] [--deferred OUT] [--snapshot DIR]
                                    [--defer-zone NAME REASON]... PROJECT RENDER TARGET...
       sh template-sync.sh base-from-history KIT VERSION OUT
       sh template-sync.sh zones [--base DIR] [--registry FILE] [--snapshot DIR]
                                 [--at NAME LINE]... PROJECT SEEDS OUT [NAME...]
       sh template-sync.sh compare [--answers FILE] [--registry FILE] [--run-log LOG] [--previous FILE] TEMPLATE PROJECT OUT
       sh template-sync.sh lock-check PROJECT
       sh template-sync.sh recipe-check [--answers FILE] TEMPLATE PROJECT
       sh template-sync.sh detect [--changed] [--answers FILE] [--registry FILE] TEMPLATE PROJECT [SIGNAL...]
       sh template-sync.sh migrate [--index FILE] [--sections INTAKE,PLAN,HISTORY] PROJECT OUT
       sh template-sync.sh migrate-check PROJECT OUT [FILE...]
       sh template-sync.sh settings CONFIG
       sh template-sync.sh set-settings CONFIG OUT NAME=value...
       sh template-sync.sh memory-dir CONFIG PROJECT
       sh template-sync.sh host [--answers FILE] PROJECT
       sh template-sync.sh remote-check URL
       sh template-sync.sh commit-email [--answers FILE] ENV PROJECT
       sh template-sync.sh default-host ENV
       sh template-sync.sh default-updates ENV HOST
       sh template-sync.sh updates [--answers FILE] PROJECT
       sh template-sync.sh synced-folder PATH | --config ENV
       sh template-sync.sh mise-check
       sh template-sync.sh set-mise RC OUT
       sh template-sync.sh set-mise-path
       sh template-sync.sh tool-check TOOL...
       sh template-sync.sh blocklist PROJECT
       sh template-sync.sh log-start PROJECT KIND
       sh template-sync.sh log-end [--answers FILE] [--proposals] PROJECT LOG STATE CHECK
EOF
  exit 2
}

# Private temp directory, removed on exit.
setup_work() {
  WORK=$(mktemp -d "${TMPDIR:-/tmp}/template-sync.XXXXXX") || die "cannot create a temp directory"
  trap 'rm -rf "$WORK"' EXIT
  trap 'exit 1' HUP INT TERM
}

# OUT must be missing or an empty directory.
check_out_dir() {  # DIR
  if [ -e "$1" ]; then
    [ -d "$1" ] || die "$1 exists and is not a directory"
    [ -z "$(ls -A "$1")" ] || die "$1 is not empty"
  fi
}

# --- answers and values --------------------------------------------------------

# ANSWERS → "KEY<TAB>value" lines. Rejects input that would make rendering ambiguous.
load_answers() {
  awk '
    function fail(msg) { print "template-sync: answers line " NR ": " msg | "cat 1>&2"; bad = 1 }
    { sub(/\r$/, "") }
    /^[ \t]*$/ || /^[ \t]*#/ { next }
    {
      eq = index($0, "=")
      if (eq == 0) { fail("expected KEY=value"); next }
      key = substr($0, 1, eq - 1); val = substr($0, eq + 1)
      gsub(/^[ \t]+|[ \t]+$/, "", key); gsub(/^[ \t]+|[ \t]+$/, "", val)
      if (key !~ /^[A-Z][A-Z0-9_]*$/) { fail("invalid key \"" key "\""); next }
      if (key in seen) { fail("duplicate key " key); next }
      if (index(val, "\t") || index(val, "{{")) { fail(key " contains a tab or {{"); next }
      seen[key] = 1
      print key "\t" val
    }
    END { close("cat 1>&2"); exit bad }' "$1"
}

# Value of KEY from the values table; status 1 when the key is not set.
value_of() {
  awk -F "$TAB" -v k="$1" '
    $1 == k { print substr($0, length(k) + 2); found = 1 }
    END { exit !found }' "$WORK/values.tsv"
}

add_value() {
  printf '%s\t%s\n' "$1" "$2" >> "$WORK/values.tsv"
}

# The stack module of the answers → MODULE and its folder MODDIR; refused when the
# template has no such module.
resolve_module() {
  MODULE=$(value_of MODULE) || die "answers: MODULE is missing"
  case $MODULE in
    '' | standards | *[!a-z0-9-]*) die "answers: invalid MODULE '$MODULE'" ;;
  esac
  MODDIR=$TEMPLATE/modules/$MODULE
  [ -f "$MODDIR/MODULE.md" ] || die "module '$MODULE' not found in $TEMPLATE/modules"
}

# Comma- or space-separated list value as space-separated names (empty when unset).
list_of() {
  lo_raw=$(value_of "$1") || lo_raw=
  printf '%s' "$lo_raw" | tr ',' ' ' | tr -s ' ' | sed 's/^ //; s/ $//'
}

# Whether VALUE is exactly one word of LIST (space-separated names of a-z, 0-9 and -);
# an empty value or one with any other character — a space, say — never is.
one_of() {  # VALUE LIST
  case $1 in
    '' | *[!a-z0-9-]*) return 1 ;;
  esac
  case " $2 " in
    *" $1 "*) return 0 ;;
  esac
  return 1
}

check_names() {  # WHERE NAMES…
  cn_where=$1
  shift
  for cn_name in "$@"; do
    case $cn_name in
      *[!a-z0-9-]*) die "$cn_where: invalid name '$cn_name' (lowercase, digits, hyphens)" ;;
    esac
  done
}

# Warn about keys that are neither placeholders of this template nor structural keys —
# usually a typo that would otherwise go unnoticed.
warn_unknown_keys() {
  awk -F "$TAB" '
    NR == FNR {
      if ($0 ~ /^\|[ \t]*`[{][{][A-Z][A-Z0-9_]*[}][}]`/) {
        t = $0; sub(/^\|[ \t]*`[{][{]/, "", t); sub(/[}][}].*$/, "", t); known[t] = 1
      }
      next
    }
    !($1 in known) && $1 !~ /^(MODULE|VISIBILITY|HOST|DEPENDENCY_UPDATES|OPTIONAL|FRAGMENTS)$/ {
      print "template-sync: warning: answers key " $1 " is not used by this template" | "cat 1>&2"
    }
    END { close("cat 1>&2") }' "$TEMPLATE/MANIFEST.md" "$WORK/values.tsv"
}

# The value of placeholder NAME as the module's MODULE.md declares it
# ("`<token>` → `<value>`"); nothing if it declares none.
module_value() {  # NAME
  awk -v name="$1" '
    BEGIN { tok = "`{{" name "}}`"; arrow = "→" }
    {
      i = index($0, tok)
      if (!i) next
      rest = substr($0, i + length(tok)); sub(/^[ \t]+/, "", rest)
      if (substr(rest, 1, length(arrow)) != arrow) next
      rest = substr(rest, length(arrow) + 1)
      if (match(rest, /^[ \t]*`[^`]+`/)) {
        v = substr(rest, RSTART, RLENGTH); sub(/^[^`]*`/, "", v); sub(/`$/, "", v)
        print v
        exit
      }
    }' "$MODDIR/MODULE.md"
}

# Plugin version for TEMPLATE_VERSION: plugin.json next to the template, or the VERSION
# file that templates up to 0.16.0 carried.
template_version() {
  tv_json=$TEMPLATE/../.claude-plugin/plugin.json
  if [ -f "$tv_json" ]; then
    sed -n 's/.*"version"[ ]*:[ ]*"\([^"]*\)".*/\1/p' "$tv_json" | sed -n 1p
  elif [ -f "$TEMPLATE/VERSION" ]; then
    sed -n 1p "$TEMPLATE/VERSION"
  fi
}

# --- MANIFEST and MODULE.md tables ---------------------------------------------

# § Core-managed files →
# "source<TAB>target<TAB>kind<TAB>public-only|-<TAB>hosts|-<TAB>license kind|-<TAB>level|-",
# hosts as the policy names them: host:NAME[/NAME…], e.g. github/azure; the license kind
# as in license:KIND, e.g. dual; the dependency update level as in updates:LEVEL, e.g. all.
core_rows() {
  awk -F'|' '
    /^## / { insec = ($0 ~ /^## Core-managed files[ \t]*$/); next }
    insec && $2 ~ /`core\// {
      src = $2; tgt = $3; pol = $4
      gsub(/^[ \t`]+|[ \t`]+$/, "", src)
      gsub(/^[ \t]+|[ \t]+$/, "", tgt); gsub(/`/, "", tgt)
      if (tgt == "same path") tgt = substr(src, 6)
      gsub(/^[ \t]+|[ \t]+$/, "", pol)
      kind = pol; sub(/[^a-z-].*$/, "", kind)
      host = "-"
      if (match(pol, /host:[a-z]+(\/[a-z]+)*/)) host = substr(pol, RSTART + 5, RLENGTH - 5)
      lic = "-"
      if (match(pol, /license:[a-z]+/)) lic = substr(pol, RSTART + 8, RLENGTH - 8)
      upd = "-"
      if (match(pol, /updates:[a-z]+/)) upd = substr(pol, RSTART + 8, RLENGTH - 8)
      pub = (pol ~ /public-only/ ? "public-only" : "-")
      print src "\t" tgt "\t" kind "\t" pub "\t" host "\t" lic "\t" upd
    }' "$TEMPLATE/MANIFEST.md"
}

# § Module contract → "part<TAB>target" for every part with a target file.
part_rows() {
  awk -F'|' '
    /^## / { insec = ($0 ~ /^## Module contract[ \t]*$/); next }
    insec && /^\|/ {
      part = $2; tgt = $3
      gsub(/^[ \t]+|[ \t]+$/, "", part); gsub(/^[ \t]+|[ \t]+$/, "", tgt)
      if (part !~ /^`[^`]+`$/ || tgt !~ /^`[^`]+`$/) next
      gsub(/`/, "", part); gsub(/`/, "", tgt)
      print part "\t" tgt
    }' "$TEMPLATE/MANIFEST.md"
}

# Target of a module part per the contract; status 1 when the contract has no such row.
part_target() {
  awk -F "$TAB" -v p="$1" '$1 == p { print $2; found = 1 } END { exit !found }' "$WORK/parts.tsv"
}

# MODULE.md § File policies (files/) → "path<TAB>policy word" per listed file.
file_policies() {
  awk -F'|' '
    /^## / { insec = ($0 ~ /^## File policies/); next }
    insec && /^\|/ {
      ents = $2; pol = $3
      sub(/^[ \t]+/, "", pol); kind = pol; sub(/[^a-z].*$/, "", kind)
      while (match(ents, /`[^`]+`/)) {
        print substr(ents, RSTART + 1, RLENGTH - 2) "\t" kind
        ents = substr(ents, RSTART + RLENGTH)
      }
    }' "$MODDIR/MODULE.md"
}

# Policy of a file below files/: the row naming its full path; templates before 1.1.0
# may name a file by its bare name, which counts when it is unambiguous.
policy_of() {
  awk -F "$TAB" -v r="$1" '
    BEGIN { b = r; sub(/.*\//, "", b) }
    $1 == r { print $2; found = 1; exit }
    index($1, "/") == 0 && $1 == b { cand = $2; n++ }
    END { if (!found) { if (n == 1) print cand; else exit 1 } }' "$WORK/policies.tsv"
}

# Catalog fragments the module declares ("Standards fragments: `a`, `b` — note").
declared_fragments() {
  awk '
    /Standards fragments:/ {
      s = substr($0, index($0, "Standards fragments:") + length("Standards fragments:"))
      sub(/^[* \t]+/, "", s)
      cut = 0
      for (i = 1; i <= 2; i++) {
        dash = (i == 1) ? " — " : " – "
        j = index(s, dash)
        if (j && (!cut || j < cut)) cut = j
      }
      if (cut) s = substr(s, 1, cut - 1)
      gsub(/^[ \t]+|[ \t]+$/, "", s)
      if (s == "" || s == "(none)" || s == "none") exit
      n = split(s, parts, ",")
      for (i = 1; i <= n; i++) {
        p = parts[i]; gsub(/[ \t`]/, "", p)
        if (p != "" && p != "none") print p
      }
      exit
    }' "$MODDIR/MODULE.md"
}

# --- content transformations ----------------------------------------------------

# merge_tools, insert_below_marker and fill_slot rewrite FILE in place via $WORK/next.
rewrite() {  # FILE
  mv "$WORK/next" "$1"
}

# mise.part.toml: its [tools] entries follow the last entry of the core [tools] table.
merge_tools() {  # FILE PART
  if awk -v part="$2" '
    BEGIN {
      while ((getline l < part) > 0) {
        sub(/\r$/, "", l)
        if (l ~ /^[ \t]*\[/) { intools = (l ~ /^[ \t]*\[tools\][ \t]*$/); if (!intools) bad = 1; continue }
        if (l ~ /^[ \t]*$/) continue
        if (!intools) { bad = 1; continue }
        add[++n] = l
      }
      close(part)
    }
    { line[NR] = $0 }
    END {
      if (bad || n == 0) exit 4
      for (i = 1; i <= NR; i++) if (line[i] ~ /^[ \t]*\[tools\][ \t]*$/) { t = i; break }
      if (!t) exit 5
      h = NR + 1
      for (i = t + 1; i <= NR; i++) if (line[i] ~ /^[ \t]*\[/) { h = i; break }
      last = t
      for (i = t + 1; i < h; i++) if (line[i] !~ /^[ \t]*$/) last = i
      for (i = 1; i <= last; i++) print line[i]
      for (j = 1; j <= n; j++) print add[j]
      for (i = last + 1; i <= NR; i++) print line[i]
    }' "$1" > "$WORK/next"; then
    rewrite "$1"
  else
    die "cannot merge $2: it must hold a non-empty [tools] table only, and the target needs one"
  fi
}

# gitignore.part and the CI jobs (compose_ci_jobs): inserted directly below the marker line.
insert_below_marker() {  # FILE MARKER PART
  if awk -v m="$2" -v part="$3" '
    { print }
    !done && index($0, m) {
      while ((getline l < part) > 0) print l
      close(part)
      done = 1
    }
    END { if (!done) exit 3 }' "$1" > "$WORK/next"; then
    rewrite "$1"
  else
    die "marker '$2' not found for $3"
  fi
}

# Fragments replace the slot's placeholder text, one blank line between them.
fill_slot() {  # FILE CONTENT
  if awk -v content="$2" -v open="$SLOT_OPEN" -v shut="$SLOT_CLOSE" '
    { t = $0; gsub(/^[ \t]+|[ \t]+$/, "", t) }
    t == open {
      print
      while ((getline l < content) > 0) print l
      close(content)
      skip = 1; seen = 1
      next
    }
    t == shut { skip = 0 }
    !skip { print }
    END { if (!seen) exit 6 }' "$1" > "$WORK/next"; then
    rewrite "$1"
  else
    die "no module:coding-standards slot in $SLOT_TARGET"
  fi
}

# Last pass, SRC → DST: template:optional blocks, then literal placeholder substitution.
# A kept optional block loses its two marker lines, a dropped one goes with its content;
# an unbalanced or nested block exits 7. Leftover placeholder tokens are listed in
# $WORK/missing for the caller. TARGET is the project file SRC renders to: in TOML, JSON
# and Python the values stand in quoted strings, so they are escaped (MANIFEST
# § Placeholders). Without TARGET (a path, the global rules) they stay as they are.
finalize() {  # SRC DST [TARGET]
  case ${3:-} in
    *.toml | *.json | *.py) fz_escape=1 ;;
    *) fz_escape=0 ;;
  esac
  : > "$WORK/missing"
  awk -F "$TAB" -v keep=" $OPTIONAL " -v miss="$WORK/missing" -v escape="$fz_escape" '
    function lit(s, t, r,   o, i) {
      o = ""
      while ((i = index(s, t)) > 0) { o = o substr(s, 1, i - 1) r; s = substr(s, i + length(t)) }
      return o s
    }
    # A backslash before every backslash and double quote. Character by character: awk
    # versions differ in how they read backslashes in the replacement text of gsub.
    function escaped(s,   o, i, c) {
      o = ""
      for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (c == "\\" || c == "\"") o = o "\\"
        o = o c
      }
      return o
    }
    # Not NR == FNR: the values table may be empty (render-global without values).
    FILENAME == ARGV[1] {
      value = substr($0, length($1) + 2)
      tok["{{" $1 "}}"] = escape ? escaped(value) : value
      next
    }
    { t = $0; gsub(/^[ \t]+|[ \t]+$/, "", t) }
    # A block marker on a line of its own, as an HTML comment or, for files without
    # them (TOML), as a # comment (MANIFEST § Markers).
    t ~ /^<!--[ \t]*\/?template:optional:[a-z0-9-]+[ \t]*-->$/ ||
    t ~ /^#[ \t]*\/?template:optional:[a-z0-9-]+$/ {
      n = t; sub(/^(<!--|#)[ \t]*/, "", n); sub(/[ \t]*-->$/, "", n)
      if (substr(n, 1, 1) == "/") {
        sub(/^\/template:optional:/, "", n)
        if (n != name) exit 7
        name = ""; drop = 0
      } else {
        if (name != "") exit 7
        sub(/^template:optional:/, "", n)
        name = n; drop = !index(keep, " " name " ")
      }
      next
    }
    drop { next }
    {
      line = $0
      if (index(line, "{{")) {
        for (k in tok) if (index(line, k)) line = lit(line, k, tok[k])
        rest = line
        while (match(rest, /[{][{][A-Z][A-Z0-9_]*[}][}]/)) {
          print substr(rest, RSTART, RLENGTH) > miss
          rest = substr(rest, RSTART + RLENGTH)
        }
      }
      print line
    }
    END { if (name != "") exit 7 }' "$WORK/values.tsv" "$1" > "$2"
}

missing_tokens() {
  sort -u "$WORK/missing" | tr '\n' ' '
}

subst_path() {  # PATH
  printf '%s\n' "$1" > "$WORK/path"
  finalize "$WORK/path" "$WORK/path.out" || die "cannot substitute path $1"
  [ ! -s "$WORK/missing" ] || die "unresolved placeholder in path $1: $(missing_tokens)"
  cat "$WORK/path.out"
}

# Does SRC need the module's CodeQL language while the module declares none?
needs_absent_codeql() {  # SRC
  [ -z "$CODEQL" ] || return 1
  nc_tok='{{'
  nc_tok="${nc_tok}CODEQL_LANGUAGES}}"
  grep -F -q "$nc_tok" "$1"
}

# --- render -------------------------------------------------------------------

# Before emit changes its input, the input becomes a working copy, so the source in the
# template stays untouched.
stage_source() {
  if [ "$e_in" = "$e_src" ]; then
    e_in=$WORK/stage
    cat "$e_src" > "$e_in"
  fi
}

emit() {  # SRC TARGET POLICY ORIGIN
  e_src=$1 e_tgt=$2
  e_dst=$OUT/$e_tgt
  [ ! -e "$e_dst" ] || die "two sources render to $e_tgt"
  e_in=$e_src
  while IFS="$TAB" read -r e_part e_ptgt; do
    [ "$e_ptgt" = "$e_tgt" ] || continue
    [ -f "$MODDIR/$e_part" ] || continue
    case $e_part in
      # source swap / slot / CI jobs, see render
      justfile | CODING-STANDARDS.part.md | ci.part.yml) continue ;;
      mise.part.toml | gitignore.part) ;;
      *) die "MANIFEST § Module contract names part $e_part, which this script cannot apply" ;;
    esac
    stage_source
    case $e_part in
      mise.part.toml) merge_tools "$e_in" "$MODDIR/$e_part" ;;
      gitignore.part) insert_below_marker "$e_in" "# module:gitignore" "$MODDIR/$e_part" ;;
    esac
  done < "$WORK/parts.tsv"
  if [ "$e_tgt" = "$SLOT_TARGET" ] && [ -s "$WORK/slot" ]; then
    stage_source
    fill_slot "$e_in" "$WORK/slot"
  fi
  if [ "$e_tgt" = "$CI_TARGET" ] && [ -s "$WORK/ci-jobs" ]; then
    stage_source
    insert_below_marker "$e_in" "# module:ci-jobs" "$WORK/ci-jobs"
  fi
  e_dir=${e_dst%/*}
  [ -d "$e_dir" ] || mkdir -p "$e_dir"
  finalize "$e_in" "$e_dst" "$e_tgt" || die "unbalanced or nested template:optional block in $e_tgt"
  [ ! -s "$WORK/missing" ] || die "unresolved placeholder in $e_tgt: $(missing_tokens)"
  if [ -x "$e_src" ]; then chmod +x "$e_dst"; fi
  printf '%s\t%s\t%s\n' "$e_tgt" "$3" "$4"
}

# Joins the parts LIST names, one "key<TAB>file" per line, in their order (MANIFEST
# § Module contract, composition rules): a key that comes again is skipped, each file
# loses its CR line ends and surrounding blank lines, one blank line goes between two.
join_parts() {  # LIST
  awk -F "$TAB" '
    !($1 in seen) {
      seen[$1] = 1
      n = 0
      while ((getline l < $2) > 0) { sub(/\r$/, "", l); buf[++n] = l }
      close($2)
      s = 1; while (s <= n && buf[s] ~ /^[ \t]*$/) s++
      e = n; while (e >= s && buf[e] ~ /^[ \t]*$/) e--
      if (s > e) next
      if (printed) print ""
      for (i = s; i <= e; i++) print buf[i]
      printed = 1
    }' "$1"
}

# Slot content: module fragment, declared catalog fragments, FRAGMENTS — keyed by the
# fragment name, so a declared fragment that FRAGMENTS names again comes once.
compose_slot() {
  : > "$WORK/frags"
  if [ -f "$MODDIR/CODING-STANDARDS.part.md" ]; then
    printf '%s\t%s\n' "$MODULE" "$MODDIR/CODING-STANDARDS.part.md" >> "$WORK/frags"
  fi
  for cs_name in $(declared_fragments) $FRAGMENTS; do
    check_names "modules/$MODULE/MODULE.md Standards fragments" "$cs_name"
    cs_file=$TEMPLATE/modules/standards/$cs_name.md
    [ -f "$cs_file" ] || die "fragment '$cs_name' not found in modules/standards/"
    printf '%s\t%s\n' "$cs_name" "$cs_file" >> "$WORK/frags"
  done
  join_parts "$WORK/frags" > "$WORK/slot"
}

# CI jobs below the `# module:ci-jobs` marker (MANIFEST § Module contract, § Standards
# fragments): the module's ci.part.yml, then the CI part <name>.ci.yml next to every
# catalog fragment of the slot that has one, in slot order and keyed like the slot.
# Runs after compose_slot, whose list it reads: the module's own fragment
# (CODING-STANDARDS.part.md, no CI part next to it) first, then the catalog fragments.
compose_ci_jobs() {
  : > "$WORK/ci-parts"
  if [ -f "$MODDIR/ci.part.yml" ]; then
    printf '%s\t%s\n' "$MODULE" "$MODDIR/ci.part.yml" >> "$WORK/ci-parts"
  fi
  while IFS="$TAB" read -r cj_name cj_md; do
    cj_file=${cj_md%.md}.ci.yml
    [ -f "$cj_file" ] || continue
    printf '%s\t%s\n' "$cj_name" "$cj_file" >> "$WORK/ci-parts"
  done < "$WORK/frags"
  join_parts "$WORK/ci-parts" > "$WORK/ci-jobs"
}

# Workflow parts (MANIFEST § Standards fragments): <name>.workflow.yml next to a catalog
# fragment of the slot becomes .github/workflows/<name>.yml. Only host github runs them.
# Reads the list of compose_slot, in which a fragment may stand twice.
emit_workflows() {
  [ "$HOST" = github ] || return 0
  awk -F "$TAB" '!seen[$1]++' "$WORK/frags" > "$WORK/workflow-frags"
  while IFS="$TAB" read -r ew_name ew_md; do
    ew_file=${ew_md%.md}.workflow.yml
    [ -f "$ew_file" ] || continue
    emit "$ew_file" ".github/workflows/$ew_name.yml" managed module
  done < "$WORK/workflow-frags"
}

render() {
  seeds=$SEEDS
  [ $# -eq 3 ] || usage
  TEMPLATE=$1 ANSWERS=$2 OUT=$3
  [ -f "$TEMPLATE/MANIFEST.md" ] || die "no MANIFEST.md in $TEMPLATE"
  [ -f "$ANSWERS" ] || die "answers file not found: $ANSWERS"
  check_out_dir "$OUT"
  setup_work

  load_answers "$ANSWERS" > "$WORK/values.tsv" || die "invalid answers file: $ANSWERS"
  warn_unknown_keys

  resolve_module
  VISIBILITY=$(value_of VISIBILITY) || die "answers: VISIBILITY is missing"
  case $VISIBILITY in
    public | private) ;;
    *) die "answers: VISIBILITY must be public or private, not '$VISIBILITY'" ;;
  esac
  # A project without HOST predates it and lives on GitHub (MANIFEST § Answers).
  HOST=$(value_of HOST) || HOST=github
  check_host "$HOST"
  # Azure DevOps creates no public projects any more and cannot make one public.
  if [ "$HOST" = azure ] && [ "$VISIBILITY" = public ]; then
    die "answers: VISIBILITY must be private on HOST azure: Azure DevOps has no public projects"
  fi
  # The dependency update level (MANIFEST § Answers); missing or empty, the project
  # renders as before the key: all where its host offers it, else none.
  UPDATES=$(value_of DEPENDENCY_UPDATES) || UPDATES=
  [ -n "$UPDATES" ] || UPDATES=$(updates_default "$HOST")
  check_updates "$UPDATES" "$HOST"
  OPTIONAL=$(list_of OPTIONAL)
  FRAGMENTS=$(list_of FRAGMENTS)
  # Word splitting of the name lists is intended.
  check_names "answers OPTIONAL" $OPTIONAL
  check_names "answers FRAGMENTS" $FRAGMENTS
  # The license blocks follow LICENSE_SPDX (MANIFEST § Answers), never the answers list.
  case " $OPTIONAL " in
    *" license "* | *" license-"*)
      die "answers OPTIONAL: the license blocks are derived from LICENSE_SPDX, do not list them"
      ;;
    *" host-"*)
      die "answers OPTIONAL: the host blocks are derived from HOST, do not list them"
      ;;
    *" archives "* | *" no-archives "*)
      die "answers OPTIONAL: the archive blocks are derived from the module, do not list them"
      ;;
  esac
  # The license kind (MANIFEST § Answers): exactly these two spellings are the dual
  # license, TBD leaves it open, any other value is one license — also a missing one,
  # which the placeholder check reports where a file needs it.
  case $(value_of LICENSE_SPDX || true) in
    'MIT OR Apache-2.0' | 'Apache-2.0 OR MIT') LICENSE_KIND=dual ;;
    TBD) LICENSE_KIND=tbd ;;
    *) LICENSE_KIND=single ;;
  esac
  if [ "$LICENSE_KIND" = tbd ]; then
    OPTIONAL="$OPTIONAL license-tbd"
  else
    OPTIONAL="$OPTIONAL license license-$LICENSE_KIND"
  fi
  OPTIONAL="$OPTIONAL host-$HOST"
  # A module whose justfile has the recipe dist ships programs as archives.
  if grep -qE '^dist( |:)' "$MODDIR/justfile" 2> /dev/null; then
    OPTIONAL="$OPTIONAL archives"
  else
    OPTIONAL="$OPTIONAL no-archives"
  fi

  if ! value_of PROJECT_NAME_SNAKE > /dev/null && r_name=$(value_of PROJECT_NAME); then
    add_value PROJECT_NAME_SNAKE "$(printf '%s' "$r_name" | tr '-' '_')"
  fi
  # The Go module path: below the repository URL on GitHub, else the bare name (Azure
  # repository paths, …/_git/<repo>, make poor module paths). A host without a case here
  # leaves it unset, so go.mod reports it as unresolved.
  if ! value_of GO_MODULE > /dev/null && r_name=$(value_of PROJECT_NAME); then
    case $HOST in
      git | azure) add_value GO_MODULE "$r_name" ;;
      github)
        if r_owner=$(value_of OWNER); then add_value GO_MODULE "github.com/$r_owner/$r_name"; fi
        ;;
    esac
  fi
  CODEQL=$(module_value CODEQL_LANGUAGES)
  if [ -n "$CODEQL" ]; then add_value CODEQL_LANGUAGES "$CODEQL"; fi
  # A module with a language but without a build mode leaves the token in codeql.yml
  # unresolved, and the render stops there.
  r_mode=$(module_value CODEQL_BUILD_MODE)
  if [ -n "$r_mode" ]; then add_value CODEQL_BUILD_MODE "$r_mode"; fi
  if ! value_of TEMPLATE_VERSION > /dev/null; then
    r_version=$(template_version)
    if [ -n "$r_version" ]; then add_value TEMPLATE_VERSION "$r_version"; fi
  fi

  core_rows > "$WORK/core.tsv"
  [ -s "$WORK/core.tsv" ] || die "no rows in MANIFEST § Core-managed files"
  part_rows > "$WORK/parts.tsv"
  SLOT_TARGET=$(part_target CODING-STANDARDS.part.md) || SLOT_TARGET=
  compose_slot
  CI_TARGET=$(part_target ci.part.yml) || CI_TARGET=
  compose_ci_jobs

  mkdir -p "$OUT"

  while IFS="$TAB" read -r r_src r_tgt r_kind r_pub r_host r_lic r_upd; do
    case $r_lic in
      - | single | dual) ;;
      *) die "MANIFEST: unknown condition 'license:$r_lic' for $r_src" ;;
    esac
    if [ "$r_upd" != - ] && ! one_of "$r_upd" "$UPDATE_LEVELS"; then
      die "MANIFEST: unknown condition 'updates:$r_upd' for $r_src"
    fi
    case $r_kind in
      seed)
        [ "$seeds" -eq 1 ] || continue
        r_policy=seed
        ;;
      managed | module) r_policy=managed ;;
      *) die "MANIFEST: unknown policy '$r_kind' for $r_src" ;;
    esac
    if [ "$r_pub" = public-only ] && [ "$VISIBILITY" != public ]; then continue; fi
    if [ "$r_lic" != - ] && [ "$r_lic" != "$LICENSE_KIND" ]; then continue; fi
    if [ "$r_upd" != - ] && [ "$r_upd" != "$UPDATES" ]; then continue; fi
    if [ "$r_host" != - ]; then
      case /$r_host/ in
        */"$HOST"/*) ;;
        *) continue ;;
      esac
    fi
    r_from=$TEMPLATE/$r_src
    [ -f "$r_from" ] || die "MANIFEST lists $r_src, which is missing"
    # A module part that replaces the core file (the justfile) becomes the source.
    if [ "$r_kind" = module ] && r_part=$(basename "$r_tgt") \
      && [ "$(part_target "$r_part" 2> /dev/null || true)" = "$r_tgt" ] \
      && [ -f "$MODDIR/$r_part" ]; then
      r_from=$MODDIR/$r_part
    fi
    if needs_absent_codeql "$r_from"; then continue; fi
    emit "$r_from" "$r_tgt" "$r_policy" core
  done < "$WORK/core.tsv"

  emit_workflows

  if [ -d "$MODDIR/files" ]; then
    file_policies > "$WORK/policies.tsv"
    (cd "$MODDIR/files" && find . -type f ! -name .DS_Store) | sed 's|^\./||' | LC_ALL=C sort > "$WORK/files.lst"
    while IFS= read -r f_rel; do
      f_kind=$(policy_of "$f_rel") || die "files/$f_rel has no row in modules/$MODULE/MODULE.md § File policies"
      case $f_kind in
        managed) ;;
        seed) [ "$seeds" -eq 1 ] || continue ;;
        *) die "modules/$MODULE/MODULE.md: policy of $f_rel must start with managed or seed" ;;
      esac
      f_tgt=$(subst_path "$f_rel") || exit 1
      # The suffix keeps tools in the kit repo from reading the source as real.
      f_tgt=${f_tgt%.tmpl}
      emit "$MODDIR/files/$f_rel" "$f_tgt" "$f_kind" module
    done < "$WORK/files.lst"
  fi
}

# --- project side: normalization, registry, snapshot ----------------------------

# IN → OUT with LF line ends and a final newline; with "mask" the lines inside the
# module:coding-standards slot are dropped, the two marker lines stay. A slot that is
# never closed stays as it is.
normalize() {  # IN OUT [mask]
  awk -v mask="${3:-}" -v open="$SLOT_OPEN" -v shut="$SLOT_CLOSE" '
    { sub(/\r$/, ""); t = $0; gsub(/^[ \t]+|[ \t]+$/, "", t) }
    mask != "" && !inslot && t == open { print; inslot = 1; n = 0; next }
    inslot && t == shut { inslot = 0; print; next }
    inslot { buf[++n] = $0; next }
    { print }
    END { if (inslot) for (i = 1; i <= n; i++) print buf[i] }' "$1" > "$2"
}

# Content of the slot in IN (LF line ends) → OUT; status 1 when IN has no slot.
slot_of() {  # IN OUT
  awk -v open="$SLOT_OPEN" -v shut="$SLOT_CLOSE" '
    { sub(/\r$/, ""); t = $0; gsub(/^[ \t]+|[ \t]+$/, "", t) }
    inslot && t == shut { inslot = 0; done = 1; exit }
    inslot { print }
    !done && t == open { inslot = 1 }
    END { exit !done }' "$1" > "$2"
}

# What is wrong with the slot of FILE, for which slot_of has status 1: missing without
# either marker line, else broken.
slot_damage() {  # FILE
  awk -v open="$SLOT_OPEN" -v shut="$SLOT_CLOSE" '
    { t = $0; gsub(/^[ \t]+|[ \t\r]+$/, "", t) }
    t == open || t == shut { marker = 1 }
    END { print marker ? "broken" : "missing" }' "$1"
}

# IN with SLOT inserted below the first slot opening → OUT; status 1 when IN has none.
unmask() {  # IN SLOT OUT
  awk -v slot="$2" -v open="$SLOT_OPEN" '
    { print; t = $0; gsub(/^[ \t]+|[ \t]+$/, "", t) }
    !done && t == open {
      while ((getline l < slot) > 0) print l
      close(slot)
      done = 1
    }
    END { exit !done }' "$1" > "$3"
}

# Files table of the deviation registry → "path-or-glob<TAB>kind" lines in
# $WORK/registry.tsv. A row lists one or more paths (comma-separated, backticks allowed);
# its kind is skip, keep, adapt or empty ("registered"). Table rows outside ## Files and
# ## Rules — the registry format before coding-kit 1.1.0, or a row in the wrong place —
# are not read; a warning says so. $WORK/registry-rows.tsv gets the rows as written, for
# compare: "file<TAB>path-or-glob<TAB>kind<TAB>row" per path, "rule<TAB>rule<TAB>-<TAB>row"
# per row of ## Rules (the Rule cell without backticks; tabs in a row become blanks).
load_registry() {
  : > "$WORK/registry.tsv"
  : > "$WORK/registry-rows.tsv"
  [ -f "$REG_PATH" ] || return 0
  awk -v rows="$WORK/registry-rows.tsv" '
    function fail(msg) { print "template-sync: " FILENAME ": " msg | "cat 1>&2"; bad = 1 }
    /^#+[ \t]/ {
      insec = ($0 ~ /^## Files[ \t]*$/)
      inrules = ($0 ~ /^## Rules[ \t]*$/)
      next
    }
    !insec && !inrules && /^\|/ { outside = 1; next }
    { row = $0; sub(/\r$/, "", row); gsub(/\t/, " ", row) }
    inrules && /^\|/ {
      split(row, c, "|")
      rule = c[2]; gsub(/^[ \t]+|[ \t]+$/, "", rule); gsub(/`/, "", rule)
      if (rule == "" || rule ~ /^[:-]+$/ || tolower(rule) == "rule" || rule ~ /^_/) next
      print "rule\t" rule "\t-\t" row > rows
    }
    insec && /^\|/ {
      split($0, c, "|")
      paths = c[2]; kind = c[3]
      gsub(/^[ \t]+|[ \t]+$/, "", paths); gsub(/[ \t`]/, "", kind); kind = tolower(kind)
      if (paths == "" || paths ~ /^[:-]+$/ || tolower(paths) == "path" || paths ~ /^_/) next
      if (kind == "") kind = "registered"
      else if (kind != "skip" && kind != "keep" && kind != "adapt") {
        fail("unknown kind \"" kind "\" for " paths); next
      }
      n = split(paths, p, ",")
      for (i = 1; i <= n; i++) {
        x = p[i]; gsub(/[ \t`]/, "", x)
        if (x == "") continue
        print x "\t" kind
        print "file\t" x "\t" kind "\t" row > rows
      }
    }
    END {
      if (outside) {
        print "template-sync: " FILENAME ": table rows outside ## Files and ## Rules are" \
          " not read — an old registry format? /update-conventions (A3) transfers them" \
          | "cat 1>&2"
      }
      close("cat 1>&2")
      close(rows)
      exit bad
    }' "$REG_PATH" > "$WORK/registry.tsv" \
    || die "invalid Files table in $REG_PATH"
}

# Kind of the first registry row whose path or glob matches TARGET; "none" without one.
# Globs follow sh case patterns, so * also matches /.
kind_of() {  # TARGET
  while IFS="$TAB" read -r ko_glob ko_kind; do
    # The pattern must stay unquoted to act as a glob.
    case $1 in
      $ko_glob)
        printf '%s\n' "$ko_kind"
        return 0
        ;;
    esac
  done < "$WORK/registry.tsv"
  printf 'none\n'
}

# Targets with a base in the snapshot, sorted.
snapshot_targets() {
  (cd "$SNAP_PATH" && find . -type f -name '*.base') | sed 's|^\./||; s|\.base$||' | LC_ALL=C sort
}

# Where the base of TARGET lives: the snapshot, or $BASE_DIR when --base was given.
base_of() {  # TARGET
  if [ -n "$BASE_DIR" ]; then
    printf '%s\n' "$BASE_DIR/$1"
  else
    printf '%s\n' "$SNAP_PATH/$1.base"
  fi
}

# Targets that have a base, sorted.
base_targets() {
  if [ -n "$BASE_DIR" ]; then
    (cd "$BASE_DIR" && find . -type f) | sed 's|^\./||' | LC_ALL=C sort
  elif [ -d "$SNAP_PATH" ]; then
    snapshot_targets
  fi
}

# Leading options of COMMAND (see the header) → the values default_opts lists;
# OPTS_SHIFT counts the arguments they took.
parse_opts() {  # COMMAND ARGS…
  po_cmd=$1
  shift
  OPTS_SHIFT=0
  while [ $# -gt 0 ]; do
    case $1 in
      --seeds) po_for='render snapshot' po_n=1 ;;
      --changed) po_for=detect po_n=1 ;;
      --base) po_for='status merge zones defer' po_n=2 ;;
      --answers) po_for='detect recipe-check host updates commit-email log-end compare' po_n=2 ;;
      --registry) po_for='status changed merge zones detect compare' po_n=2 ;;
      --run-log | --previous) po_for=compare po_n=2 ;;
      --snapshot) po_for='status changed merge snapshot zones defer' po_n=2 ;;
      --deferred) po_for=snapshot po_n=2 ;;
      --defer-zone) po_for=snapshot po_n=3 ;;
      --at) po_for=zones po_n=3 ;;
      --index | --sections) po_for=migrate po_n=2 ;;
      --rename-legacy) po_for=set-global po_n=1 ;;
      --config) po_for=synced-folder po_n=2 ;;
      --proposals) po_for=log-end po_n=1 ;;
      --*)
        printf 'template-sync: unknown option %s\n' "$1" >&2
        usage
        ;;
      *) return 0 ;;
    esac
    case " $po_for " in
      *" $po_cmd "*) ;;
      *)
        printf 'template-sync: %s takes no %s\n' "${po_cmd:-this command}" "$1" >&2
        usage
        ;;
    esac
    [ $# -ge "$po_n" ] || usage
    case $1 in
      --seeds) SEEDS=1 ;;
      --changed) CHANGED=1 ;;
      --base)
        [ -d "$2" ] || die "base directory not found: $2"
        BASE_DIR=$2
        ;;
      --answers)
        [ -f "$2" ] || die "answers file not found: $2"
        ANSWERS_OPT=$2
        ;;
      --registry)
        [ -f "$2" ] || die "registry not found: $2"
        REGISTRY_OPT=$2
        ;;
      --snapshot) SNAPSHOT_OPT=$2 ;;
      --deferred)
        [ -d "$2" ] || die "merge directory not found: $2"
        DEFERRED_OPT=$2
        ;;
      --defer-zone)
        check_block_name "$2"
        check_reason "$3"
        case "$NL$DEFER_ZONES" in
          *"$NL$2$TAB"*) die "zone $2 is deferred twice" ;;
        esac
        DEFER_ZONES="$DEFER_ZONES$2$TAB$3$NL"
        ;;
      --at)
        check_block_name "$2"
        case $3 in
          '' | *[!0-9]* | 0*) die "invalid line '$3' for zone $2 — a line number from 1" ;;
        esac
        case "$ZONE_AT " in
          *" $2="*) die "zone $2 is placed twice" ;;
        esac
        ZONE_AT="$ZONE_AT $2=$3"
        ;;
      --index)
        [ -f "$2" ] || die "index file not found: $2"
        INDEX_OPT=$2
        ;;
      --sections) SECTIONS_OPT=$2 ;;
      --rename-legacy) RENAME_LEGACY=1 ;;
      --config) CONFIG_OPT=$2 ;;
      --run-log) RUN_LOG_OPT=$2 ;;
      --previous)
        [ -f "$2" ] || die "previous comparison not found: $2"
        PREVIOUS_OPT=$2
        ;;
      --proposals) PROPOSALS=1 ;;
    esac
    shift "$po_n"
    OPTS_SHIFT=$((OPTS_SHIFT + po_n))
  done
}

# Where PROJECT's answers, registry and snapshot are: their usual place, or the stand-in
# an option names.
set_paths() {  # PROJECT
  ANS_PATH=${ANSWERS_OPT:-$1/$ANSWERS_FILE}
  REG_PATH=${REGISTRY_OPT:-$1/$REGISTRY}
  SNAP_PATH=${SNAPSHOT_OPT:-$1/$SNAP_DIR}
}

require_snapshot() {  # PROJECT
  [ -d "$1" ] || die "project not found: $1"
  if [ ! -d "$SNAP_PATH" ]; then
    printf 'template-sync: no base snapshot at %s\n' "$SNAP_PATH" >&2
    exit 3
  fi
}

# Changed lines between two normalized files as "+added -deleted".
diffstat() {  # A B
  git diff --no-index --numstat -- "$1" "$2" | awk '{ a += $1; d += $2 } END { printf "+%d -%d\n", a, d }'
}

# Number of hunks deferred for TARGET — the entries of <target>.deferred in the
# snapshot — or "-" when none are.
deferred_count() {  # TARGET
  if [ -f "$SNAP_PATH/$1.deferred" ]; then
    # grep -c prints 0 and fails when nothing matches.
    grep -c '^## ' "$SNAP_PATH/$1.deferred" || :
  else
    printf '%s\n' -
  fi
}

# State of TARGET in $P against its base: unchanged, extends (lines only added),
# deviates, missing or never-had (with --base, see never_had), plus the diffstat ("-"
# when there is nothing to count) and the number of deferred hunks.
compare_line() {  # TARGET
  cl_kind=$(kind_of "$1")
  cl_deferred=$(deferred_count "$1")
  if [ ! -e "$P/$1" ]; then
    cl_state=missing
    if never_had "$1"; then cl_state=never-had; fi
    printf '%s\t%s\t%s\t-\t%s\n' "$1" "$cl_state" "$cl_kind" "$cl_deferred"
    return 0
  fi
  normalize "$(base_of "$1")" "$WORK/cl.base" mask
  normalize "$P/$1" "$WORK/cl.project" mask
  if cmp -s "$WORK/cl.base" "$WORK/cl.project"; then
    printf '%s\tunchanged\t%s\t-\t%s\n' "$1" "$cl_kind" "$cl_deferred"
    return 0
  fi
  cl_count=$(diffstat "$WORK/cl.base" "$WORK/cl.project")
  # "+3 -0" → added 3, deleted 0. A difference git cannot count (binary) adds nothing
  # and stays deviates.
  cl_added=${cl_count%% *}
  cl_added=${cl_added#+}
  cl_deleted=${cl_count##*-}
  cl_state=deviates
  if [ "$cl_deleted" -eq 0 ] && [ "$cl_added" -gt 0 ]; then cl_state=extends; fi
  printf '%s\t%s\t%s\t%s\t%s\n' "$1" "$cl_state" "$cl_kind" "$cl_count" "$cl_deferred"
}

check_target() {  # TARGET — relative, inside the project
  case $1 in
    '' | /* | .. | ../* | */.. | */../*) die "invalid target path '$1'" ;;
  esac
}

# --- status, changed -----------------------------------------------------------

status() {
  [ $# -eq 1 ] || usage
  P=$1
  set_paths "$P"
  if [ -z "$BASE_DIR" ]; then require_snapshot "$P"; fi
  [ -d "$P" ] || die "project not found: $P"
  setup_work
  load_registry
  # A rendered base tells never-had from missing by the project's git history.
  if [ -n "$BASE_DIR" ]; then git_state; fi
  base_targets > "$WORK/targets.lst"
  while IFS= read -r st_t; do
    compare_line "$st_t"
  done < "$WORK/targets.lst"
}

changed() {
  [ $# -eq 1 ] || usage
  P=$1
  set_paths "$P"
  require_snapshot "$1"
  setup_work
  load_registry
  git -C "$1" rev-parse --git-dir > /dev/null 2>&1 || die "$1 is not a git repository"
  if git -C "$1" rev-parse --verify -q HEAD > /dev/null; then
    git -C "$1" -c core.quotePath=false diff --name-only --relative HEAD -- > "$WORK/touched"
  else
    git -C "$1" -c core.quotePath=false ls-files --cached > "$WORK/touched"
  fi
  git -C "$1" -c core.quotePath=false ls-files --others --exclude-standard >> "$WORK/touched"
  LC_ALL=C sort -u "$WORK/touched" > "$WORK/touched.lst"
  while IFS= read -r ch_p; do
    case $ch_p in
      "$SNAP_DIR"/*)
        printf '%s\tsnapshot-edited\t-\t-\t-\n' "$ch_p"
        continue
        ;;
    esac
    if [ -f "$SNAP_PATH/$ch_p.base" ]; then compare_line "$ch_p"; fi
  done < "$WORK/touched.lst"
}

# --- merge ----------------------------------------------------------------------

# --diff-algorithm needs git 2.44 or later; older versions merge with the default.
merge_algorithm() {
  : > "$WORK/empty"
  if git merge-file -p --diff-algorithm=histogram "$WORK/empty" "$WORK/empty" "$WORK/empty" > /dev/null 2>&1; then
    printf '%s' '--diff-algorithm=histogram'
  fi
}

# Writes a merge result: FILE as is, or with the project's slot content put back.
finish() {  # FILE TARGET
  if [ "$MG_SLOT" = 1 ]; then
    unmask "$1" "$WORK/mg.slot" "$MG_RES" \
      || die "$2: the template dropped the module:coding-standards slot — merge it by hand"
  else
    cp "$1" "$MG_RES"
  fi
}

# Git context of $P → GIT_STATE: none (not in a git work tree), root (its top level) or
# sub (a folder below the top level).
git_state() {
  GIT_STATE=none
  if [ "$(git -C "$P" rev-parse --is-inside-work-tree 2> /dev/null)" != true ]; then
    # A .git that git cannot read is an error, never "no git": the checks would be skipped.
    [ ! -e "$P/.git" ] || die "git cannot read the repository in $P"
    return 0
  fi
  gs_prefix=$(git -C "$P" rev-parse --show-prefix) || die "git failed in $P"
  if [ -z "$gs_prefix" ]; then GIT_STATE=root; else GIT_STATE=sub; fi
}

# Succeeds when TARGET, which the project lacks, was never in its git history: with a
# rendered base (--base, a migration) the base does not prove that the project had the
# file, so a target it never had is never-had, not missing. Needs a git work tree
# (GIT_STATE); a repository without a commit never had any file.
never_had() {  # TARGET
  [ -n "$BASE_DIR" ] || return 1
  [ "$GIT_STATE" != none ] || return 1
  git -C "$P" rev-parse --verify -q HEAD > /dev/null || return 0
  nh_commit=$(git -C "$P" log -1 --format=%H -- ":(literal)$1") || die "git log failed in $P"
  [ -z "$nh_commit" ]
}

# Targets of $WORK/targets.lst whose project copy git ignores (untracked and matched by
# an exclude rule) → $WORK/ignored.lst, empty outside a git work tree.
ignored_targets() {
  : > "$WORK/ignored.lst"
  [ "$GIT_STATE" != none ] || return 0
  while IFS= read -r it_t; do
    if [ -f "$P/$it_t" ]; then printf '%s\n' "$it_t"; fi
  done < "$WORK/targets.lst" > "$WORK/present.lst"
  set +e
  git -C "$P" -c core.quotePath=false check-ignore --stdin \
    < "$WORK/present.lst" > "$WORK/ignored.lst"
  it_rc=$?
  set -e
  # check-ignore: 0 some paths ignored, 1 none, 128 an error.
  [ "$it_rc" -le 1 ] || die "git check-ignore failed in $P"
}

# Succeeds when git ignores the project's copy of TARGET and it differs from RENDER —
# the copy likely holds private content (class ignored).
ignored_deviation() {  # TARGET
  grep -Fxq -e "$1" "$WORK/ignored.lst" || return 1
  normalize "$P/$1" "$WORK/ig.ours" mask
  normalize "$RENDER/$1" "$WORK/ig.theirs" mask
  ! cmp -s "$WORK/ig.ours" "$WORK/ig.theirs"
}

# A scratch git repository DIR whose root .gitignore is GITIGNORE and whose other
# exclude sources are those of $P: nested .gitignore files, .git/info/exclude and
# core.excludesFile (global excludes apply there anyway). A nested .gitignore whose path
# git has to quote is left out — what it ignores then counts as exposed, never as safe.
exclude_repo() {  # DIR GITIGNORE
  git init -q "$1" || die "cannot create a scratch repository"
  cp "$2" "$1/.gitignore"
  git -C "$P" -c core.quotePath=false ls-files --cached --others --exclude-standard \
    -- ':(glob)**/.gitignore' > "$WORK/er.nested" || die "git ls-files failed in $P"
  while IFS= read -r er_f; do
    case $er_f in
      .gitignore | '"'*) continue ;;
    esac
    [ -f "$P/$er_f" ] || continue
    mkdir -p "$1/${er_f%/*}"
    cp "$P/$er_f" "$1/$er_f"
  done < "$WORK/er.nested"
  er_ex=$(git -C "$P" rev-parse --git-path info/exclude) || die "git failed in $P"
  case $er_ex in
    /*) ;;
    *) er_ex=$P/$er_ex ;;
  esac
  if [ -f "$er_ex" ]; then
    mkdir -p "$1/.git/info"
    cp "$er_ex" "$1/.git/info/exclude"
  fi
  set +e
  er_xf=$(git -C "$P" config --get core.excludesFile)
  er_rc=$?
  set -e
  # config --get: 1 means the key is not set.
  [ "$er_rc" -le 1 ] || die "git config failed in $P"
  if [ -n "$er_xf" ]; then git -C "$1" config core.excludesFile "$er_xf"; fi
}

# One line per file git ignores in $P today that the merged .gitignore would no longer
# ignore (class unignored): `git add -A` would pick it up once the result is taken. Only
# the change of the root .gitignore decides (exclude_repo). An unresolved conflict counts
# with the template side winning, a deleted .gitignore with the template's version that
# restoring it brings back ($GI_CLASS is the class of .gitignore in this run).
report_unignored() {
  [ "$GIT_STATE" != none ] || return 0
  if [ "$GI_CLASS" = conflict ]; then
    normalize "$P/.gitignore" "$WORK/ru.ours"
    normalize "$(base_of .gitignore)" "$WORK/ru.base"
    normalize "$RENDER/.gitignore" "$WORK/ru.theirs"
    # $ALGORITHM is empty or one word, so it stays unquoted.
    git merge-file -p --theirs $ALGORITHM "$WORK/ru.ours" "$WORK/ru.base" "$WORK/ru.theirs" \
      > "$WORK/ru.new" || die "git merge-file --theirs failed for .gitignore"
    ru_new=$WORK/ru.new
  elif [ "$GI_CLASS" = missing ]; then
    normalize "$RENDER/.gitignore" "$WORK/ru.new"
    ru_new=$WORK/ru.new
  elif [ -f "$OUT/.gitignore" ]; then
    ru_new=$OUT/.gitignore
    if [ -f "$P/.gitignore" ]; then
      normalize "$P/.gitignore" "$WORK/ru.ours"
      if cmp -s "$WORK/ru.ours" "$ru_new"; then return 0; fi
    fi
  else
    return 0
  fi
  if [ "$GIT_STATE" = sub ]; then
    printf 'template-sync: %s is below the top level of its git work tree — files the merged .gitignore would expose are not checked\n' \
      "$P" >&2
    return 0
  fi

  ru_repo=$WORK/ru.repo
  exclude_repo "$ru_repo" "$ru_new"
  git -C "$P" -c core.quotePath=false ls-files --others --ignored --exclude-standard \
    > "$WORK/ru.now" || die "git ls-files failed in $P"
  set +e
  git -C "$ru_repo" -c core.quotePath=false check-ignore --stdin \
    < "$WORK/ru.now" > "$WORK/ru.still"
  ru_rc=$?
  set -e
  [ "$ru_rc" -le 1 ] || die "git check-ignore failed in the scratch repository"
  LC_ALL=C sort -u "$WORK/ru.now" > "$WORK/ru.now.sorted"
  LC_ALL=C sort -u "$WORK/ru.still" > "$WORK/ru.still.sorted"
  LC_ALL=C comm -23 "$WORK/ru.now.sorted" "$WORK/ru.still.sorted" > "$WORK/ru.exposed"
  while IFS= read -r ru_p; do
    printf '%s\tunignored\t0\t%s\t-\n' "$ru_p" "$(kind_of "$ru_p")"
  done < "$WORK/ru.exposed"
}

# Succeeds when FILE carries the union marker on a line of its own (MANIFEST § Markers):
# the target is a list whose every line is a rule of its own, merged as a union.
is_union() {  # FILE
  grep -Eq '^[[:space:]]*#[[:space:]]*template:union[[:space:]]*$' "$1"
}

# The union of a list without a base → OUT: TEMPLATE, then — after a blank line, unless
# TEMPLATE ends with one — every line PROJECT has more often than TEMPLATE, in PROJECT's
# order. Blank lines do not count.
union_two_way() {  # PROJECT TEMPLATE OUT
  awk '
    FILENAME == ARGV[1] {
      print
      last_blank = ($0 ~ /^[ \t]*$/)
      if (!last_blank) in_template[$0]++
      template_lines++
      next
    }
    /^[ \t]*$/ { next }
    in_template[$0] > 0 { in_template[$0]--; next }
    { own[++n] = $0 }
    END {
      if (n == 0) exit
      if (template_lines > 0 && !last_blank) print ""
      for (i = 1; i <= n; i++) print own[i]
    }' "$2" "$1" > "$3"
}

merge_one() {  # TARGET
  mg_t=$1
  mg_kind=$(kind_of "$mg_t")
  mg_base=$(base_of "$mg_t")
  mg_ours=$P/$mg_t
  mg_theirs=$RENDER/$mg_t
  MG_RES=$OUT/$mg_t
  mg_n=0
  if [ "$mg_kind" = skip ]; then
    mg_class=skipped
  elif [ ! -f "$mg_theirs" ]; then
    mg_class=removed
  elif [ ! -f "$mg_ours" ]; then
    if [ -f "$mg_base" ] && never_had "$mg_t"; then
      mg_class=never-had
      mkdir -p "${MG_RES%/*}"
      normalize "$mg_theirs" "$MG_RES"
    elif [ -f "$mg_base" ]; then
      mg_class=missing
    else
      mg_class=new
      mkdir -p "${MG_RES%/*}"
      normalize "$mg_theirs" "$MG_RES"
    fi
  elif ignored_deviation "$mg_t"; then
    mg_class=ignored
  else
    mkdir -p "${MG_RES%/*}"
    MG_SLOT=0
    if slot_of "$mg_ours" "$WORK/mg.slot"; then MG_SLOT=1; fi
    normalize "$mg_ours" "$WORK/mg.ours" mask
    normalize "$mg_theirs" "$WORK/mg.theirs" mask
    if [ -f "$mg_base" ]; then normalize "$mg_base" "$WORK/mg.base" mask; fi
    if cmp -s "$WORK/mg.ours" "$WORK/mg.theirs"; then
      if [ ! -f "$mg_base" ] || cmp -s "$WORK/mg.ours" "$WORK/mg.base"; then
        mg_class=identical
      else
        mg_class=caught-up
      fi
      normalize "$mg_ours" "$MG_RES"
    elif [ ! -f "$mg_base" ]; then
      mg_class=two-way
      if is_union "$mg_theirs"; then
        union_two_way "$WORK/mg.ours" "$WORK/mg.theirs" "$WORK/mg.union"
        finish "$WORK/mg.union" "$mg_t"
      else
        finish "$WORK/mg.theirs" "$mg_t"
      fi
    elif cmp -s "$WORK/mg.ours" "$WORK/mg.base"; then
      mg_class=template-only
      finish "$WORK/mg.theirs" "$mg_t"
    elif cmp -s "$WORK/mg.theirs" "$WORK/mg.base"; then
      mg_class=project-only
      normalize "$mg_ours" "$MG_RES"
    else
      set +e
      # $ALGORITHM is empty or one word, so it stays unquoted.
      git merge-file -p --diff3 $ALGORITHM -L project -L "template base" -L "template new" \
        "$WORK/mg.ours" "$WORK/mg.base" "$WORK/mg.theirs" > "$WORK/mg.result"
      mg_n=$?
      set -e
      [ "$mg_n" -lt 128 ] || die "git merge-file failed for $mg_t"
      # A clean merge is merged even when its result equals the template: the project
      # differs from the template, so taking the result changes it (caught-up needs
      # project and template to be equal, the first case above).
      if [ "$mg_n" -eq 0 ]; then
        mg_class=merged
      elif [ "$mg_kind" = keep ]; then
        mg_class=kept
        git merge-file -p --ours $ALGORITHM "$WORK/mg.ours" "$WORK/mg.base" "$WORK/mg.theirs" \
          > "$WORK/mg.result" || die "git merge-file --ours failed for $mg_t"
      elif is_union "$mg_theirs"; then
        # A list keeps both sides of a conflict, the project's lines first; the third
        # field still counts the conflicts.
        mg_class=merged
        git merge-file -p --union $ALGORITHM "$WORK/mg.ours" "$WORK/mg.base" "$WORK/mg.theirs" \
          > "$WORK/mg.result" || die "git merge-file --union failed for $mg_t"
      else
        mg_class=conflict
      fi
      finish "$WORK/mg.result" "$mg_t"
    fi
  fi
  printf '%s\t%s\t%s\t%s\t%s\n' "$mg_t" "$mg_class" "$mg_n" "$mg_kind" "$(deferred_count "$mg_t")"
}

merge() {
  [ $# -eq 3 ] || usage
  P=$1 RENDER=$2 OUT=$3
  set_paths "$P"
  [ -d "$P" ] || die "project not found: $P"
  [ -d "$RENDER" ] || die "rendered template not found: $RENDER"
  check_out_dir "$OUT"
  setup_work
  load_registry
  ALGORITHM=$(merge_algorithm)
  git_state
  {
    base_targets
    (cd "$RENDER" && find . -type f) | sed 's|^\./||'
  } | LC_ALL=C sort -u > "$WORK/targets.lst"
  ignored_targets
  mkdir -p "$OUT"
  GI_CLASS=
  while IFS= read -r mg_target; do
    merge_one "$mg_target"
    if [ "$mg_target" = .gitignore ]; then GI_CLASS=$mg_class; fi
  done < "$WORK/targets.lst"
  report_unignored
}

# --- result-check -----------------------------------------------------------------

# A result OUT/TARGET against the project's copy and RENDER/TARGET, all three
# normalized as merge does: per occurrence the result lacks or has too many, a line
# lost (the project has it more often), declined (the template has it more often) or
# foreign (more often than in either), each in the order of its file; then the totals.
# Blank lines do not count; every other line counts exactly, indentation included.
result_check() {
  [ $# -eq 4 ] || usage
  P=$1 RENDER=$2 OUT=$3 rc_t=$4
  check_target "$rc_t"
  [ -f "$P/$rc_t" ] || die "$rc_t: the project has no copy — there is nothing to check against"
  [ -f "$RENDER/$rc_t" ] || die "$rc_t: not rendered in $RENDER"
  [ -f "$OUT/$rc_t" ] || die "$rc_t: no result in $OUT"
  setup_work
  normalize "$P/$rc_t" "$WORK/rc.project" mask
  normalize "$RENDER/$rc_t" "$WORK/rc.template" mask
  normalize "$OUT/$rc_t" "$WORK/rc.result" mask
  awk '
    /^[ \t]*$/ { next }
    FILENAME == ARGV[1] { proj[$0]++; proj_line[++np] = $0; next }
    FILENAME == ARGV[2] { tmpl[$0]++; tmpl_line[++nt] = $0; next }
    { res[$0]++; res_line[++nr] = $0 }
    END {
      for (i = 1; i <= np; i++) {
        x = proj_line[i]
        if (++seen_p[x] > res[x]) { print "lost\t" x; lost++ }
      }
      for (i = 1; i <= nt; i++) {
        x = tmpl_line[i]
        if (++seen_t[x] > res[x]) { print "declined\t" x; declined++ }
      }
      # A line both sides bring stands once; a second copy is foreign even when a second
      # block needs it (such as "steps:" for another job) — the skill names its reason.
      for (i = 1; i <= nr; i++) {
        x = res_line[i]
        most = (proj[x] > tmpl[x]) ? proj[x] : tmpl[x]
        if (++seen_r[x] > most) { print "foreign\t" x; foreign++ }
      }
      printf "total\t%d\t%d\t%d\n", lost, declined, foreign
    }' "$WORK/rc.project" "$WORK/rc.template" "$WORK/rc.result"
}

# --- hunks, defer ---------------------------------------------------------------

# Reads a diff of git diff -U0 (the file argument) into its hunks: A the first line
# in the old file, B the number of old lines (0: the hunk inserts after line A), MI and
# PL the old and new lines, HD the hunk header. Then, by mode:
#   list    — per hunk "hunk<TAB>n<TAB>+a -d", then its lines with up to two lines of
#             the old file (old) around them;
#   apply   — the old file with the hunks in keep (" 1 3 ") applied, the others left;
#   entries — the entries of the hunks in defer for <target>.deferred into out, an
#             earlier date (oldf) kept for a hunk with the same lines, today otherwise,
#             the reason from ENVIRON; a line "<target><TAB>deferred<TAB>n<TAB>date"
#             per entry to stdout.
AWK_HUNKS='
  /^@@ / {
    h++
    HD[h] = $0
    split($2, r, ",")
    A[h] = substr(r[1], 2) + 0
    B[h] = (2 in r) ? r[2] + 0 : 1
    next
  }
  h && /^-/ { MI[h, ++NM[h]] = substr($0, 2); next }
  h && /^\+/ { PL[h, ++NP[h]] = substr($0, 2); next }
  function load_old(   l) {
    while ((getline l < old) > 0) O[++n] = l
    close(old)
  }
  # The lines of hunk i as the diff writes them, old ones first.
  function body(i,   k, s) {
    s = ""
    for (k = 1; k <= NM[i]; k++) s = s "-" MI[i, k] "\n"
    for (k = 1; k <= NP[i]; k++) s = s "+" PL[i, k] "\n"
    return s
  }
  # Dates of the entries in oldf, by the lines of their hunk.
  function load_dates(   l, f, date, key, open) {
    while ((getline l < oldf) > 0) {
      if (l ~ /^## /) {
        if (open) D[key] = date
        split(l, f, " "); date = f[2]; key = ""; open = 1
      } else if (open && l ~ /^[-+]/) key = key l "\n"
    }
    if (open) D[key] = date
    close(oldf)
  }
  function list(   i, x, first, after) {
    load_old()
    for (i = 1; i <= h; i++) {
      printf "hunk\t%d\t+%d -%d\n", i, NP[i], NM[i]
      first = (B[i] == 0) ? A[i] + 1 : A[i]
      after = (B[i] == 0) ? A[i] + 1 : A[i] + B[i]
      for (x = first - 2; x < first; x++) if (x >= 1) print " " O[x]
      printf "%s", body(i)
      for (x = after; x < after + 2 && x <= n; x++) print " " O[x]
    }
  }
  function apply(   i, cur, last, k) {
    load_old()
    cur = 1
    for (i = 1; i <= h; i++) {
      last = (B[i] == 0) ? A[i] : A[i] - 1
      for (; cur <= last; cur++) print O[cur]
      if (index(keep, " " i " ")) for (k = 1; k <= NP[i]; k++) print PL[i, k]
      else for (k = 1; k <= NM[i]; k++) print MI[i, k]
      cur = (B[i] == 0) ? A[i] + 1 : A[i] + B[i]
    }
    for (; cur <= n; cur++) print O[cur]
  }
  function entries(   i, key, date) {
    load_dates()
    printf "" > out
    for (i = 1; i <= h; i++) {
      if (!index(defer, " " i " ")) continue
      key = body(i)
      date = (key in D) ? D[key] : today
      print "## " date " \342\200\224 " ENVIRON["DF_REASON"] > out
      print HD[i] > out
      printf "%s", key > out
      printf "%s\tdeferred\t%d\t%s\n", target, i, date
    }
    close(out)
  }
  END {
    if (mode == "list") list()
    else if (mode == "apply") apply()
    else entries()
  }'

# The diff OLD → NEW into OUT, cut into hunks without context as git diff -U0 cuts
# them. The options are fixed so that the user's git setup cannot change the hunks:
# colors, an external diff tool, a textconv driver from the attributes, the algorithm,
# merging close hunks — and GIT_DIFF_OPTS, which would win over -U0 with context lines.
hunk_diff() {  # OLD NEW OUT
  set +e
  GIT_DIFF_OPTS='' git diff --no-index --no-color --no-ext-diff --no-textconv -U0 \
    --inter-hunk-context=0 --diff-algorithm=myers --indent-heuristic -- "$1" "$2" > "$3"
  hd_rc=$?
  set -e
  # git diff --no-index: 0 no difference, 1 differences, anything else an error.
  [ "$hd_rc" -le 1 ] || die "git diff failed"
  # A context line would be lost when the hunks are applied — refuse instead.
  if grep -q '^ ' "$3"; then
    die "git diff wrote context lines — the hunks cannot be numbered"
  fi
}

# The hunks from the project's copy of TARGET to its merge result: $WORK/h.ours and
# $WORK/h.result (normalized, without the slot content), $WORK/h.diff; HK_COUNT is
# their number.
hunk_files() {  # TARGET
  normalize "$P/$1" "$WORK/h.ours" mask
  normalize "$OUT/$1" "$WORK/h.result" mask
  hunk_diff "$WORK/h.ours" "$WORK/h.result" "$WORK/h.diff"
  # grep -c prints 0 and fails when nothing matches.
  HK_COUNT=$(grep -c '^@@ ' "$WORK/h.diff" || :)
}

# The project's copy with the hunks in KEEP (" 1 3 ") applied → OUT.
apply_hunks() {  # KEEP OUT
  awk -v mode=apply -v keep="$1" -v old="$WORK/h.ours" "$AWK_HUNKS" "$WORK/h.diff" > "$2"
}

# The hunk numbers 1…HK_COUNT that are not in SET (" 2 "), as " 1 3 ".
hunks_except() {  # SET
  he_list=' '
  he_i=1
  while [ "$he_i" -le "$HK_COUNT" ]; do
    case $1 in
      *" $he_i "*) ;;
      *) he_list="$he_list$he_i " ;;
    esac
    he_i=$((he_i + 1))
  done
  printf '%s\n' "$he_list"
}

# The rendered version ($WORK/df.theirs) without what NEW lacks of the merge result →
# OUT. Fails when that touches a change of the project: git merge-file then conflicts.
take_out() {  # NEW OUT
  set +e
  # $ALGORITHM is empty or one word, so it stays unquoted.
  git merge-file -p $ALGORITHM "$WORK/df.theirs" "$WORK/h.result" "$1" > "$2"
  to_rc=$?
  set -e
  [ "$to_rc" -lt 128 ] || die "git merge-file failed for $df_t"
  [ "$to_rc" -eq 0 ]
}

hunks() {
  [ $# -eq 3 ] || usage
  P=$1 OUT=$2 hk_t=$3
  check_target "$hk_t"
  [ -f "$P/$hk_t" ] || die "$hk_t: the project has no copy — there are no hunks to number"
  [ -f "$OUT/$hk_t" ] || die "$hk_t: no merge result in $OUT"
  setup_work
  hunk_files "$hk_t"
  awk -v mode=list -v old="$WORK/h.ours" "$AWK_HUNKS" "$WORK/h.diff"
}

defer() {
  [ $# -ge 6 ] || usage
  P=$1 RENDER=$2 OUT=$3 df_t=$4 df_reason=$5
  shift 5
  set_paths "$P"
  check_target "$df_t"
  [ -d "$P" ] || die "project not found: $P"
  [ -f "$RENDER/$df_t" ] || die "$df_t: not rendered in $RENDER"
  [ -f "$OUT/$df_t" ] || die "$df_t: no merge result in $OUT"
  [ -f "$P/$df_t" ] || die "$df_t: the project has no copy — there is nothing to defer"
  [ -f "$(base_of "$df_t")" ] \
    || die "$df_t: no base — hunks are deferred against a base, not in a two-way merge"
  [ ! -e "$OUT/.deferred/$df_t.base" ] \
    || die "$df_t: already deferred in $OUT — merge into a fresh directory to choose again"
  check_reason "$df_reason"
  setup_work
  ALGORITHM=$(merge_algorithm)
  hunk_files "$df_t"
  df_defer=' '
  for df_n in "$@"; do
    case $df_n in
      '' | *[!0-9]* | 0*) die "invalid hunk number '$df_n'" ;;
    esac
    [ "$df_n" -le "$HK_COUNT" ] || die "$df_t has no hunk $df_n (it has $HK_COUNT)"
    case $df_defer in
      *" $df_n "*) ;;
      *) df_defer="$df_defer$df_n " ;;
    esac
  done

  # The new result is the project's copy with every other hunk applied; the new base
  # is the rendered version without the deferred hunks.
  apply_hunks "$(hunks_except "$df_defer")" "$WORK/df.new"
  normalize "$RENDER/$df_t" "$WORK/df.theirs" mask
  if ! take_out "$WORK/df.new" "$WORK/df.base"; then
    for df_n in $df_defer; do
      apply_hunks "$(hunks_except " $df_n ")" "$WORK/df.one"
      take_out "$WORK/df.one" "$WORK/df.tmp" \
        || die "$df_t: hunk $df_n borders a change of the project — defer the whole file instead"
    done
    die "$df_t: the hunks$df_defer cannot be deferred together — defer the whole file instead"
  fi
  # The promise of the deferral: merging the new result against the new base gives the
  # result back, so the next merge offers exactly the deferred hunks again.
  set +e
  git merge-file -p $ALGORITHM "$WORK/df.new" "$WORK/df.base" "$WORK/df.theirs" > "$WORK/df.check"
  df_rc=$?
  set -e
  [ "$df_rc" -lt 128 ] || die "git merge-file failed for $df_t"
  if [ "$df_rc" -ne 0 ] || ! cmp -s "$WORK/df.check" "$WORK/h.result"; then
    die "$df_t: the next merge would not give the result back — defer the whole file instead"
  fi

  # The project's slot goes back into the result, the rendered slot into the base.
  cp "$WORK/df.new" "$WORK/df.result"
  if slot_of "$P/$df_t" "$WORK/df.pslot"; then
    unmask "$WORK/df.new" "$WORK/df.pslot" "$WORK/df.result" \
      || die "$df_t: the result has no module:coding-standards slot"
  fi
  cp "$WORK/df.base" "$WORK/df.basefull"
  if slot_of "$RENDER/$df_t" "$WORK/df.tslot"; then
    unmask "$WORK/df.base" "$WORK/df.tslot" "$WORK/df.basefull" \
      || die "$df_t: the base has no module:coding-standards slot"
  fi
  DF_REASON=$df_reason awk -v mode=entries -v defer="$df_defer" -v target="$df_t" \
    -v today="$(date +%Y-%m-%d)" -v oldf="$SNAP_PATH/$df_t.deferred" \
    -v out="$WORK/df.entries" "$AWK_HUNKS" "$WORK/h.diff" > "$WORK/df.lines"

  df_dest=$OUT/.deferred/$df_t
  mkdir -p "${df_dest%/*}"
  cp "$WORK/df.basefull" "$df_dest.base"
  cp "$WORK/df.entries" "$df_dest.deferred"
  cp "$WORK/df.result" "$OUT/$df_t"
  cat "$WORK/df.lines"
}

# --- snapshot, base-from-history ------------------------------------------------

snapshot() {
  [ $# -ge 3 ] || usage
  P=$1 RENDER=$2
  shift 2
  set_paths "$P"
  [ -d "$P" ] || die "project not found: $P"
  [ -d "$RENDER" ] || die "rendered template not found: $RENDER"
  # A seed file's base keeps its own suffix, so status, merge and changed never read it.
  sn_suffix=.base
  if [ "$SEEDS" = 1 ]; then sn_suffix=.seed; fi
  if [ "$SEEDS" = 1 ] && [ -n "$DEFERRED_OPT" ]; then
    die "--deferred takes managed targets, not --seeds"
  fi
  # All targets are checked before anything is written.
  for sn_t in "$@"; do
    check_target "$sn_t"
    if [ ! -f "$RENDER/$sn_t" ] && [ ! -f "$SNAP_PATH/$sn_t$sn_suffix" ]; then
      die "unknown target '$sn_t': not rendered in $RENDER and no base — pass each target as an argument of its own"
    fi
    if [ "$SEEDS" = 1 ] && [ -f "$SNAP_PATH/$sn_t.base" ]; then
      die "'$sn_t' has a managed base — --seeds takes seed files only"
    fi
    if [ -n "$DEFERRED_OPT" ] && [ -f "$DEFERRED_OPT/.deferred/$sn_t.base" ]; then
      [ -f "$RENDER/$sn_t" ] \
        || die "'$sn_t' has a prepared base in $DEFERRED_OPT but is not rendered in $RENDER"
      [ -f "$DEFERRED_OPT/.deferred/$sn_t.deferred" ] \
        || die "'$sn_t' has a prepared base in $DEFERRED_OPT without its entries"
    fi
  done
  # A deferred zone belongs to the first TARGET whose rendered version has it, and the
  # project's copy must lack it. Lines "<target><TAB><name><TAB><reason>".
  sn_owned=
  while IFS="$TAB" read -r sn_z sn_reason; do
    [ -n "$sn_z" ] || continue
    sn_owner=
    for sn_t in "$@"; do
      if [ -f "$RENDER/$sn_t" ] && has_zone "$RENDER/$sn_t" "$sn_z"; then
        sn_owner=$sn_t
        break
      fi
    done
    [ -n "$sn_owner" ] || die "no TARGET renders a zone $sn_z — only a zone of the template can be deferred"
    if [ -f "$P/$sn_owner" ] && has_zone "$P/$sn_owner" "$sn_z"; then
      die "$sn_owner holds the zone $sn_z — only a zone the project lacks can be deferred"
    fi
    sn_owned="$sn_owned$sn_owner$TAB$sn_z$TAB$sn_reason$NL"
  done << EOF
$DEFER_ZONES
EOF
  for sn_t in "$@"; do
    sn_base=$SNAP_PATH/$sn_t$sn_suffix
    # Deferred hunks belong to a managed base; seed bases have none.
    sn_entries=$SNAP_PATH/$sn_t.deferred
    sn_prepared=${DEFERRED_OPT:+$DEFERRED_OPT/.deferred/$sn_t}
    if [ -n "$sn_prepared" ] && [ -f "$sn_prepared.base" ]; then
      mkdir -p "${sn_base%/*}"
      cp "$sn_prepared.base" "$sn_base"
      cp "$sn_prepared.deferred" "$sn_entries"
      printf '%s\tdeferred\n' "$sn_t"
    elif [ -f "$RENDER/$sn_t" ]; then
      mkdir -p "${sn_base%/*}"
      cp "$RENDER/$sn_t" "$sn_base"
      if [ "$SEEDS" = 0 ]; then rm -f "$sn_entries"; fi
      printf '%s\tset\n' "$sn_t"
    else
      rm -f "$sn_base"
      if [ "$SEEDS" = 0 ]; then rm -f "$sn_entries"; fi
      printf '%s\tremoved\n' "$sn_t"
    fi
    deferred_zones "$sn_t" "$sn_owned"
  done
}

# The zones deferred for TARGET (lines "<target><TAB><name><TAB><reason>" in OWNED) →
# <target>.deferred-zones of the snapshot: a line "## <date> — <reason>", then
# "section:<name>" per zone; a zone the file already held keeps its date. Without such a
# zone the file goes. Line per zone: <target> deferred-zone <name> <date>.
deferred_zones() {  # TARGET OWNED
  dz_file=$SNAP_PATH/$1.deferred-zones
  dz_new=
  dz_lines=
  while IFS="$TAB" read -r dz_t dz_z dz_reason; do
    [ "$dz_t" = "$1" ] || continue
    dz_date=$(zone_date "$dz_file" "$dz_z")
    [ -n "$dz_date" ] || dz_date=$(date +%Y-%m-%d)
    dz_new="$dz_new## $dz_date — $dz_reason${NL}section:$dz_z$NL"
    dz_lines="$dz_lines$1${TAB}deferred-zone$TAB$dz_z$TAB$dz_date$NL"
  done << EOF
$2
EOF
  if [ -z "$dz_new" ]; then
    rm -f "$dz_file"
    return 0
  fi
  printf '%s' "$dz_new" > "$dz_file"
  printf '%s' "$dz_lines"
}

# The date of the entry of zone NAME in a deferred-zones FILE; nothing when there is none.
zone_date() {  # FILE NAME
  [ -f "$1" ] || return 0
  awk -v z="section:$2" '/^## / { d = $2 } $0 == z { print d; exit }' "$1"
}

# Whether FILE has a marker of section zone NAME on a line of its own.
has_zone() {  # FILE NAME
  grep -q -E "^[[:space:]]*<!--[[:space:]]*/?section:$2[[:space:]]*-->[[:space:]]*\$" "$1"
}

# Version recorded at COMMIT: plugin.json from 1.0.0 on, template/VERSION before.
version_at() {  # KIT COMMIT
  va_v=$(git -C "$1" show "$2:plugins/coding-kit/.claude-plugin/plugin.json" 2> /dev/null \
    | sed -n 's/.*"version"[ ]*:[ ]*"\([^"]*\)".*/\1/p' | sed -n 1p)
  if [ -z "$va_v" ]; then
    va_v=$(git -C "$1" show "$2:plugins/coding-kit/template/VERSION" 2> /dev/null | sed -n 1p)
  fi
  printf '%s\n' "$va_v"
}

# The plugin.json next to this script — also when it was called by its bare name in its
# own folder, where $0 has no directory part.
kit_plugin_json() {
  case $0 in
    */*) printf '%s/../.claude-plugin/plugin.json\n' "${0%/*}" ;;
    *) printf '../.claude-plugin/plugin.json\n' ;;
  esac
}

# The command that clones the kit repository, with the homepage of the plugin.json next
# to this script; a placeholder when there is none.
clone_hint() {
  ch_json=$(kit_plugin_json)
  ch_url=
  if [ -f "$ch_json" ]; then
    ch_url=$(sed -n 's/.*"homepage"[ ]*:[ ]*"\([^"]*\)".*/\1/p' "$ch_json" | sed -n 1p)
  fi
  printf 'git clone %s <folder>\n' "${ch_url:-<coding-kit repository>}"
}

# Succeeds when COMMIT of KIT carries VERSION and has the template in the plugin — kit
# commits from before the template moved into the plugin carry versions of another series.
template_version_at() {  # KIT COMMIT VERSION
  git -C "$1" cat-file -e "$2:plugins/coding-kit/template/MANIFEST.md" 2> /dev/null \
    && [ "$(version_at "$1" "$2")" = "$3" ]
}

# The template of a version is its state at the newest commit that touches the template
# while carrying that version: a released version ends with that state, because the
# version rule demands a bump for any later change. Commits before it may carry the
# version with another state (the version is unreleased until its last commit; the
# history imported from project-template had no version rule) — a project made then
# had that state, so the files that differ are listed.
base_from_history() {
  [ $# -eq 3 ] || usage
  KIT=$1 WANT=$2 OUT=$3
  case $WANT in
    '' | *[!0-9.]*) die "invalid version '$WANT'" ;;
  esac
  git -C "$KIT" rev-parse --git-dir > /dev/null 2>&1 \
    || die "$KIT is not a git checkout — a base from the history needs a full clone of the coding-kit repository: $(clone_hint)"
  check_out_dir "$OUT"
  setup_work
  git -C "$KIT" log --format=%H -- plugins/coding-kit/template > "$WORK/commits"
  # The newest template commit with the version, and the oldest of the run that follows.
  bf_commit=
  bf_oldest=
  while IFS= read -r bf_c; do
    if [ "$(version_at "$KIT" "$bf_c")" = "$WANT" ]; then
      [ -n "$bf_commit" ] || bf_commit=$bf_c
      bf_oldest=$bf_c
    elif [ -n "$bf_commit" ]; then
      break
    fi
  done < "$WORK/commits"
  # The first state with the version: the parent of the oldest template commit, when the
  # version was set before it.
  bf_first=$bf_oldest
  if [ -n "$bf_oldest" ] && template_version_at "$KIT" "$bf_oldest^" "$WANT"; then
    bf_first=$bf_oldest^
  fi
  if [ -z "$bf_commit" ]; then
    # No template change in this release: the commit that set the version has its template.
    # Kit commits from before the template moved into the plugin carry none and are skipped.
    git -C "$KIT" log --format=%H -- plugins/coding-kit/.claude-plugin/plugin.json > "$WORK/bumps"
    while IFS= read -r bf_c; do
      if template_version_at "$KIT" "$bf_c" "$WANT"; then
        bf_commit=$bf_c
        break
      fi
    done < "$WORK/bumps"
  fi
  if [ -z "$bf_commit" ]; then
    if [ "$(git -C "$KIT" rev-parse --is-shallow-repository 2> /dev/null)" = true ]; then
      die "no template of version $WANT in $KIT, a shallow clone — fetch the full history: git -C $KIT fetch --unshallow"
    fi
    die "no template of version $WANT in the history of $KIT"
  fi
  mkdir -p "$WORK/x" "$OUT"
  git -C "$KIT" archive "$bf_commit" plugins/coding-kit/template | (cd "$WORK/x" && tar -xf -)
  mv "$WORK/x/plugins/coding-kit/template" "$OUT/template"
  if git -C "$KIT" cat-file -e "$bf_commit:plugins/coding-kit/.claude-plugin/plugin.json" 2> /dev/null; then
    mkdir -p "$OUT/.claude-plugin"
    git -C "$KIT" show "$bf_commit:plugins/coding-kit/.claude-plugin/plugin.json" \
      > "$OUT/.claude-plugin/plugin.json"
  fi
  printf '%s\t%s\n' "$OUT/template" "$bf_commit"
  if [ -n "$bf_first" ] && [ "$bf_first" != "$bf_commit" ]; then
    git -C "$KIT" -c core.quotePath=false diff --name-only "$bf_first" "$bf_commit" -- \
      plugins/coding-kit/template/core plugins/coding-kit/template/modules \
      > "$WORK/varies" || die "git diff failed in $KIT"
    sed "s|^plugins/coding-kit/template/|varies$TAB|" "$WORK/varies"
  fi
}

# --- zones ----------------------------------------------------------------------

# A zone marker or the slot opening on a line of its own: the files zones looks at.
ZONE_LINE_RE='^[[:space:]]*<!--[[:space:]]*(/?section:[a-z0-9][a-z0-9-]*|module:coding-standards)[[:space:]]*-->[[:space:]]*$'

# Targets of SEEDS whose rendered or project file has zone markers or the slot, sorted.
zone_targets() {
  (cd "$SEEDS" && find . -type f) | sed 's|^\./||' | LC_ALL=C sort | while IFS= read -r zt_t; do
    if grep -q -E "$ZONE_LINE_RE" "$SEEDS/$zt_t" \
      || { [ -f "$P/$zt_t" ] && grep -q -E "$ZONE_LINE_RE" "$P/$zt_t"; }; then
      printf '%s\n' "$zt_t"
    fi
  done
}

# One target: prints "target<TAB>kind<TAB>name<TAB>state<TAB>from<TAB>to" per block (from
# and to name the files whose diffstat completes the line, "-" for none), writes the
# block files below $ZDIR and, when it applies a block, $WORK/zone.out. Blocks are parsed
# per file as r (render), p (project) and b (base): a marker counts only on a line of its
# own, fragments only inside the first slot. Exit 9: broken markers in the render.
zones_one() {  # TARGET SKIP
  zo_p=
  if [ -f "$P/$1" ]; then zo_p=$P/$1; fi
  zo_b=$(base_of "$1")
  if [ ! -f "$zo_b" ]; then
    zo_b=
    # A seed file's base (snapshot --seeds); --base names its files without a suffix.
    if [ -z "$BASE_DIR" ] && [ -f "$SNAP_PATH/$1.seed" ]; then zo_b=$SNAP_PATH/$1.seed; fi
  fi
  # Zones snapshot --defer-zone deferred belong to the snapshot; a --base has none.
  zo_dz=
  if [ -z "$BASE_DIR" ] && [ -f "$SNAP_PATH/$1.deferred-zones" ]; then
    zo_dz=$SNAP_PATH/$1.deferred-zones
  fi
  awk -v target="$1" -v skip="$2" -v rf="$SEEDS/$1" -v pf="$zo_p" -v bf="$zo_b" -v dzf="$zo_dz" \
    -v zdir="$ZDIR" -v sel="$ZSEL" -v empty="$WORK/empty" -v applied="$WORK/applied" \
    -v atopt="$ZONE_AT" -v known="$WORK/known" -v placed="$WORK/placed" -v errf="$WORK/zone.err" \
    -v o="$WORK/zone.out" -v open="$SLOT_OPEN" -v shut="$SLOT_CLOSE" '
    function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    function load(f, s,   l, n) {
      n = 0
      while ((getline l < f) > 0) { sub(/\r$/, "", l); L[s, ++n] = l }
      close(f)
      N[s] = n
    }
    # Block marker → MK kind, MN name, MC closing; 0 for any other line.
    function marker(t,   m, c) {
      if (t !~ /^<!--[ \t]*\/?(section|fragment):[a-z0-9][a-z0-9-]*[ \t]*-->$/) return 0
      m = t; sub(/^<!--[ \t]*/, "", m); sub(/[ \t]*-->$/, "", m)
      MC = (substr(m, 1, 1) == "/")
      if (MC) m = substr(m, 2)
      c = index(m, ":"); MK = substr(m, 1, c - 1); MN = substr(m, c + 1)
      return 1
    }
    # A second block of the same kind and name breaks the first.
    # Whether the lines of the project from FROM to TO are blank or nothing but the
    # placeholder of the core template, one paragraph in italics.
    function only_placeholder(from, to,   x, text) {
      text = ""
      for (x = from; x <= to; x++) text = text " " L["p", x]
      gsub(/^[ \t]+|[ \t]+$/, "", text)
      return text == "" || text ~ /^_No stack module instantiated[^_]*_$/
    }
    function add(s, k, n, from, to, ov, br,   x) {
      if ((s, k, n) in ID) { BR[s, ID[s, k, n]] = 1; return }
      x = ++NB[s]
      K[s, x] = k; NM[s, x] = n; BO[s, x] = from; BC[s, x] = to; OV[s, x] = ov; BR[s, x] = br
      ID[s, k, n] = x
    }
    # Per side s: NB blocks (K kind, NM name, BO/BC marker lines, OV override, BR broken),
    # SO/SC slot lines, SB slot never closed, HS any section marker.
    function scan(s,   i, t, os, oso, ovs, of, ofo, ovf, inslot) {
      NB[s] = 0; SO[s] = 0; SC[s] = 0; SB[s] = 0; HS[s] = 0
      for (i = 1; i <= N[s]; i++) {
        t = trim(L[s, i])
        if (!SO[s] && t == open) { SO[s] = i; inslot = 1; continue }
        if (inslot && t == shut) {
          SC[s] = i; inslot = 0
          if (of != "") { add(s, "fragment", of, 0, 0, 0, 1); of = "" }
          continue
        }
        if (marker(t)) {
          if (MK == "section") {
            HS[s] = 1
            if (!MC && os == "") { os = MN; oso = i; ovs = 0 }
            else if (MC && os == MN) { add(s, "section", MN, oso, i, ovs, 0); os = "" }
            else {
              if (os != "") add(s, "section", os, 0, 0, 0, 1)
              add(s, "section", MN, 0, 0, 0, 1); os = ""
            }
          } else if (inslot) {
            if (!MC && of == "") { of = MN; ofo = i; ovf = 0 }
            else if (MC && of == MN) { add(s, "fragment", MN, ofo, i, ovf, 0); of = "" }
            else {
              if (of != "") add(s, "fragment", of, 0, 0, 0, 1)
              add(s, "fragment", MN, 0, 0, 0, 1); of = ""
            }
          }
          continue
        }
        if (t ~ /^<!--[ \t]*override:.*-->$/) {
          if (os != "") ovs = 1
          if (of != "") ovf = 1
        }
      }
      if (os != "") add(s, "section", os, 0, 0, 0, 1)
      if (of != "") add(s, "fragment", of, 0, 0, 0, 1)
      if (inslot) SB[s] = 1
    }
    function same(a, i, b, j,   n, x) {
      n = BC[a, i] - BO[a, i]
      if (n != BC[b, j] - BO[b, j]) return 0
      for (x = 1; x < n; x++) if (L[a, BO[a, i] + x] != L[b, BO[b, j] + x]) return 0
      return 1
    }
    # Content of a block (without its markers) → file F.
    function dump(s, i, f,   x) {
      printf "" > f
      for (x = BO[s, i] + 1; x < BC[s, i]; x++) print L[s, x] > f
      close(f)
    }
    # A block with its markers → the result.
    function emit(i,   x) {
      for (x = BO["r", i]; x <= BC["r", i]; x++) print L["r", x] > o
    }
    # Project block j, moved by --at, with its markers → the result: as it stands, or with
    # the content of render block REPL when this run applies the template there.
    function emit_moved(j,   x, r) {
      x = BO["p", j]
      if (!(x in REPL)) {
        for (; x <= BC["p", j]; x++) print L["p", x] > o
        return
      }
      r = REPL[x]
      print L["p", x] > o
      for (x = BO["r", r] + 1; x < BC["r", r]; x++) print L["r", x] > o
      print L["p", BC["p", j]] > o
    }
    # An entry of a placement group: a render block i, or "m" and a project block that moves.
    function put(d) {
      if (d ~ /^m/) emit_moved(substr(d, 2) + 0)
      else emit(d)
    }
    # D goes before project line l; a line behind the last means the end of the file.
    function place(d, l) {
      if (l > N["p"]) GE[++GEN] = d
      else GB[l, ++GBN[l]] = d
    }
    # The blocks placed before project line i, each followed by a blank line.
    function group(i,   m) {
      for (m = 1; m <= GBN[i]; m++) {
        if (m == 1 && i > 1 && L["p", i - 1] !~ /^[ \t]*$/) print "" > o
        put(GB[i, m]); print "" > o
      }
    }
    # The blocks placed behind project line i: fragments open the slot, a zone follows a
    # blank line.
    function after(i,   m) {
      for (m = 1; m <= GN[i]; m++) {
        if (i == SO["p"]) { emit(G[i, m]); print "" > o }
        else { print "" > o; emit(G[i, m]) }
      }
    }
    # Leaves out project lines from to e, which a removed or moved block held: blocks
    # placed before or behind one of them come here. Returns the last line left out.
    function skip_to(from, e,   x) {
      for (x = from; x <= e; x++) {
        if (x > from) group(x)
        after(x)
      }
      return e
    }
    # A Markdown heading (one to six # and a space) → the line without the spaces around
    # it; anything else → "".
    function heading(t) {
      t = trim(t)
      if (t !~ /^#+([ \t]|$)/) return ""
      match(t, /^#+/)
      return (RLENGTH <= 6) ? t : ""
    }
    # FC[s, x] for every line of side s inside a fenced code block, the fences included.
    function fences(s,   x, inf) {
      inf = 0
      for (x = 1; x <= N[s]; x++) {
        if (L[s, x] ~ /^[ \t]*(```|~~~)/) { FC[s, x] = 1; inf = !inf; continue }
        if (inf) FC[s, x] = 1
      }
    }
    # Zone y of the render as the anchor of a new zone, when the file has it intact:
    # behind it (WHERE "after") or before it — or along to the line --at moves it to.
    # Sets at and al; 1 when it anchors.
    function anchor_zone(y, where,   b) {
      if (K["r", y] != "section" || !(("p", "section", NM["r", y]) in ID)) return 0
      b = ID["p", "section", NM["r", y]]
      if (BR["p", b]) return 0
      if (NM["r", y] in AT_L) { at = "before"; al = AT_L[NM["r", y]] }
      else if (where == "after") { at = "after"; al = BC["p", b] }
      else { at = "before"; al = BO["p", b] }
      return 1
    }
    # Backward from render block i to the nearest zone or heading of the render that the
    # file has, or a zone that arrives with it: a zone anchors the new one, a heading
    # leaves at empty for the forward search.
    function seek_back(i,   x, y) {
      for (x = BO["r", i] - 1; x >= 1; x--) {
        if ((x in RH) && (RH[x] in PH)) return
        if (!(x in RCLOSE)) continue
        y = RCLOSE[x]
        x = BO["r", y]
        if (anchor_zone(y, "after")) return
        if (K["r", y] == "section" && !(("p", "section", NM["r", y]) in ID) && AP[y]) {
          at = AT[y]; al = AL[y]
          return
        }
      }
    }
    # Forward from render block i to the first heading or zone of the render that the
    # file has: the new zone goes before it.
    function seek_forward(i,   x, y) {
      for (x = BC["r", i] + 1; x <= N["r"]; x++) {
        if ((x in RH) && (RH[x] in PH)) { at = "before"; al = PH[RH[x]]; return }
        if (!(x in ROPEN)) continue
        y = ROPEN[x]
        x = BC["r", y]
        if (anchor_zone(y, "before")) return
      }
    }
    # Refuses the run for this file with MSG; zones names the file.
    function refuse(msg) {
      print msg > errf
      close(errf)
      exit 8
    }
    # First project line where the content of render block i stands verbatim outside
    # every block and the slot and outside text found before (TK); 0 when nowhere. A block
    # without a non-blank line is never searched. Found lines are taken.
    function find_text(i,   n, s, x, ok) {
      n = BC["r", i] - BO["r", i] - 1
      ok = 0
      for (x = 1; x <= n; x++) if (L["r", BO["r", i] + x] !~ /^[ \t]*$/) ok = 1
      if (!ok) return 0
      for (s = 1; s + n - 1 <= N["p"]; s++) {
        ok = 1
        for (x = 0; x < n && ok; x++)
          if ((s + x) in TK || L["p", s + x] != L["r", BO["r", i] + 1 + x]) ok = 0
        if (ok) {
          for (x = 0; x < n; x++) TK[s + x] = 1
          return s
        }
      }
      return 0
    }
    BEGIN {
      OFS = "\t"
      load(rf, "r"); scan("r")
      if (SB["r"]) exit 9
      for (i = 1; i <= NB["r"]; i++) if (BR["r", i]) exit 9
      hasp = (pf != "")
      if (hasp) {
        load(pf, "p"); scan("p")
        # Lines of blocks and the slot: text there is never taken for a missing zone.
        for (j = 1; j <= NB["p"]; j++)
          if (BO["p", j]) for (x = BO["p", j]; x <= BC["p", j]; x++) TK[x] = 1
        if (SO["p"]) for (x = SO["p"]; x <= (SC["p"] ? SC["p"] : N["p"]); x++) TK[x] = 1
      }
      # Without a base a missing zone cannot tell new from opted-out.
      hasb = (bf != "")
      if (hasb) { load(bf, "b"); scan("b") }
      # Deferred zones: name → the head line of its entry.
      if (dzf != "") {
        while ((getline dl < dzf) > 0) {
          sub(/\r$/, "", dl)
          if (dl ~ /^## /) dh = dl
          else if (dl ~ /^section:/) DZ[substr(dl, 9)] = dh
        }
        close(dzf)
      }
      # --at for a zone of this file: AT_L[name] is the project line to place it before
      # (one behind the last: the end). Checked before anything is written.
      nat = split(atopt, AA, " ")
      for (x = 1; x <= nat; x++) {
        c = index(AA[x], "="); an = substr(AA[x], 1, c - 1); aline = substr(AA[x], c + 1) + 0
        if ((("r", "fragment", an) in ID) || (("p", "fragment", an) in ID))
          refuse(an ": --at places section zones, not fragments")
        if (!((("r", "section", an) in ID) || (("p", "section", an) in ID))) continue
        print an >> known; close(known)
        if (skip == 1) refuse(an ": the file has a skip row — zones leaves it alone")
        if (!hasp) refuse(an ": the project has no copy of the file to place the zone in")
        if (SB["p"]) refuse(an ": the standards slot is never closed")
        if (aline > N["p"] + 1) refuse(an ": line " aline " is behind the end of the file")
        for (j = 1; j <= NB["p"]; j++) {
          if (BR["p", j]) refuse(an ": unbalanced, nested or duplicate markers in the file")
          if (BO["p", j] < aline && aline <= BC["p", j])
            refuse(an ": line " aline " is inside the " K["p", j] " " NM["p", j])
        }
        if (SO["p"] && SO["p"] < aline && aline <= SC["p"])
          refuse(an ": line " aline " is inside the standards slot")
        AT_L[an] = aline
      }

      for (i = 1; i <= NB["r"]; i++) {
        k = K["r", i]; n = NM["r", i]
        j = (("p", k, n) in ID) ? ID["p", k, n] : 0
        named = (sel != "" && index(sel, " " n " "))
        tf = zdir "/" k "/" n ".template"; pf2 = zdir "/" k "/" n ".project"
        from = "-"; to = "-"
        if (skip == 1) st = "skipped"
        # A missing seed file with a base was deleted; without one the template added
        # it. Fragments live in a managed file, which merge creates.
        else if (!hasp && (hasb || k == "fragment")) st = "no-file"
        else if (!hasp) { st = "new-file"; dump("r", i, tf); from = empty; to = tf }
        else if (k == "fragment" && SB["p"]) st = "broken"
        else if (k == "fragment" && !SO["p"]) { st = "unmarked"; dump("r", i, tf) }
        else if (j && BR["p", j]) st = "broken"
        else if (j && OV["p", j]) {
          st = "override"
          dump("r", i, tf); dump("p", j, pf2)
          # What the template changed since the base.
          if ((("b", k, n) in ID) && !BR["b", ID["b", k, n]]) {
            from = zdir "/" k "/" n ".base"; to = tf
            dump("b", ID["b", k, n], from)
          }
        }
        else if (j && same("r", i, "p", j)) st = "identical"
        else if (j) { st = "differs"; dump("r", i, tf); dump("p", j, pf2); from = pf2; to = tf }
        else if (k == "fragment") { st = "new"; dump("r", i, tf); from = empty; to = tf }
        # A zone deferred at the last sync comes back with its entry, before any other
        # state of a missing zone; where its text still stands, taking it only wraps it.
        else if (n in DZ) {
          st = "deferred"; dump("r", i, tf); from = empty; to = tf; TX[i] = find_text(i)
          df = zdir "/" k "/" n ".deferred"
          print DZ[n] > df; print "section:" n > df; close(df)
        }
        # A zone the base has was opted out of, also when its text stayed (TX: where it
        # stands, so taking it back only wraps it). Text of another missing zone that
        # stands unmarked is bare: wrapping it beats inserting it a second time.
        else if (hasb && (("b", k, n) in ID)) {
          st = "opted-out"; dump("r", i, tf); TX[i] = find_text(i)
        }
        else if ((TX[i] = find_text(i))) { st = "bare"; dump("r", i, tf) }
        else if (!HS["p"]) { st = "unmarked"; dump("r", i, tf) }
        else if (!hasb) { st = "unconfirmed"; dump("r", i, tf); from = empty; to = tf }
        else { st = "new"; dump("r", i, tf); from = empty; to = tf }
        # A new file comes whole from the render as soon as one of its zones is taken.
        if (st == "new-file" && (sel == "" || named)) {
          newfile = 1; napplied++
          print n >> applied
        }
        # Opted-out, unconfirmed, bare and deferred zones only when named: the user
        # decides. A file without zone markers gets a deferred zone only where its text
        # stands, like an unmarked one: anything else waits for the markers.
        if (((st == "differs" || st == "new") && (sel == "" || named)) ||
          ((st == "opted-out" || st == "unconfirmed" || st == "bare") && named) ||
          (st == "deferred" && named && (HS["p"] || TX[i]))) {
          AP[i] = 1; napplied++
          print n >> applied
        }
        print target, k, n, st, from, to
      }
      for (j = 1; j <= NB["p"]; j++) {
        k = K["p", j]; n = NM["p", j]
        if (("r", k, n) in ID) continue
        pf2 = zdir "/" k "/" n ".project"
        from = "-"; to = "-"
        if (skip == 1) st = "skipped"
        else if (BR["p", j]) st = "broken"
        # A zone the template dropped since the base; an override line keeps it local.
        else if (k == "section" && (("b", k, n) in ID) && !OV["p", j]) {
          st = "removed"; dump("p", j, pf2); from = pf2; to = empty
          if (sel == "" || index(sel, " " n " ")) {
            RM[BO["p", j]] = j; napplied++
            print n >> applied
          }
        }
        else { st = "local"; dump("p", j, pf2) }
        print target, k, n, st, from, to
      }
      close(applied)
      # A zone of the file that --at moves rewrites the file as well.
      for (an in AT_L) if (("p", "section", an) in ID) napplied++
      if (!napplied) exit 0
      if (newfile) {
        printf "" > o
        for (x = 1; x <= N["r"]; x++) print L["r", x] > o
        close(o)
        exit 0
      }

      # Differing blocks are replaced in place. A new zone goes behind the nearest zone
      # before it in the render that is in the file (or arrives with it), unless a heading
      # the file has lies between; else before the first heading or zone that follows it
      # in the render and stands in the file; else to the end. --at puts a zone before the
      # line it names, moving a zone of the file there. A new fragment goes behind its
      # nearest predecessor in the render order that is in the slot (or arrives with it),
      # without one to the start of the slot.
      # Headings: RH (render line → text) outside blocks and fenced code; PH (text → first
      # project line) outside blocks, the slot, zone text found unmarked and fenced code.
      fences("r"); fences("p")
      for (x = 1; x <= NB["r"]; x++) {
        ROPEN[BO["r", x]] = x; RCLOSE[BC["r", x]] = x
        for (y = BO["r", x]; y <= BC["r", x]; y++) RB[y] = 1
      }
      for (x = 1; x <= N["r"]; x++)
        if (!(x in RB) && !FC["r", x] && (h = heading(L["r", x])) != "") RH[x] = h
      for (x = N["p"]; x >= 1; x--)
        if (!(x in TK) && !FC["p", x] && (h = heading(L["p", x])) != "") PH[h] = x
      for (i = 1; i <= NB["r"]; i++) {
        k = K["r", i]; n = NM["r", i]
        # --at moves a zone of the file: as it stands, or with the content applied below.
        if (k == "section" && (n in AT_L) && (("p", k, n) in ID)) {
          j = ID["p", k, n]
          MV[BO["p", j]] = j; place("m" j, AT_L[n])
          print n >> placed
        }
        if (!AP[i]) continue
        if (("p", k, n) in ID) { REPL[BO["p", ID["p", k, n]]] = i; continue }
        # A zone whose text stands unmarked only gets its markers around that text: where
        # it stands, or with --at together with that text at the line given.
        if (TX[i]) {
          e = TX[i] + BC["r", i] - BO["r", i] - 2
          if (n in AT_L) {
            SK[TX[i]] = e
            AT[i] = "before"; AL[i] = AT_L[n]; place(i, AT_L[n])
            print n >> placed
            continue
          }
          for (an in AT_L)
            if (TX[i] < AT_L[an] && AT_L[an] <= e)
              refuse(an ": line " AT_L[an] " is inside the text that gets the markers of " n)
          WO[TX[i]] = i; WC[e] = i
          AT[i] = "after"; AL[i] = e
          continue
        }
        if (k == "section") {
          at = ""
          if (n in AT_L) { at = "before"; al = AT_L[n]; print n >> placed }
          else {
            seek_back(i)
            if (at == "") seek_forward(i)
          }
          if (at == "") { at = "end"; al = N["p"] }
          AT[i] = at; AL[i] = al
          if (at == "after") G[al, ++GN[al]] = i
          else if (at == "before") place(i, al)
          else GE[++GEN] = i
          continue
        }
        anchor = SO["p"]
        for (x = i - 1; x >= 1; x--) {
          if (K["r", x] != "fragment") continue
          if (("p", "fragment", NM["r", x]) in ID) {
            y = ID["p", "fragment", NM["r", x]]
            if (!BR["p", y]) { anchor = BC["p", y]; break }
          } else if (AP[x]) { anchor = ANC[x]; break }
        }
        ANC[i] = anchor
        G[anchor, ++GN[anchor]] = i
      }
      # --at moves a zone only the file has as well; one this run removes is refused.
      for (j = 1; j <= NB["p"]; j++) {
        n = NM["p", j]
        if (K["p", j] != "section" || !(n in AT_L) || (("r", "section", n) in ID)) continue
        if (BO["p", j] in RM) refuse(n ": this run removes the zone — it cannot be placed")
        MV[BO["p", j]] = j; place("m" j, AT_L[n])
        print n >> placed
      }
      close(placed)
      # A slot that holds no fragment yet: the new ones replace the text the template puts
      # there.
      placeholder = only_placeholder(SO["p"] + 1, SC["p"] - 1)
      printf "" > o
      for (i = 1; i <= N["p"]; i++) {
        group(i)
        if (placeholder && i == SO["p"] && GN[i]) {
          print L["p", i] > o
          for (m = 1; m <= GN[i]; m++) { if (m > 1) print "" > o; emit(G[i, m]) }
          i = SC["p"]
          print L["p", i] > o
          continue
        }
        # A zone that is removed or moved away, or zone text that moves with --at, leaves
        # its lines; between blank lines (or at the start) it takes one of them along.
        if ((i in RM) || (i in MV) || (i in SK)) {
          if (i in RM) e = BC["p", RM[i]]
          else if (i in MV) e = BC["p", MV[i]]
          else e = SK[i]
          if (e < N["p"] && L["p", e + 1] ~ /^[ \t]*$/ &&
            (i == 1 || L["p", i - 1] ~ /^[ \t]*$/)) e++
          i = skip_to(i, e)
          continue
        }
        if (i in REPL) {
          x = REPL[i]
          print L["p", i] > o
          for (y = BO["r", x] + 1; y < BC["r", x]; y++) print L["r", y] > o
          i = BC["p", ID["p", K["r", x], NM["r", x]]]
        }
        if (i in WO) print L["r", BO["r", WO[i]]] > o
        print L["p", i] > o
        if (i in WC) print L["r", BC["r", WC[i]]] > o
        after(i)
      }
      for (m = 1; m <= GEN; m++) {
        if (m > 1 || L["p", N["p"]] !~ /^[ \t]*$/) print "" > o
        put(GE[m])
      }
      close(o)
    }'
}

zones() {
  [ $# -ge 3 ] || usage
  P=$1 SEEDS=$2 OUT=$3
  shift 3
  set_paths "$P"
  [ -d "$P" ] || die "project not found: $P"
  [ -d "$SEEDS" ] || die "rendered template not found: $SEEDS"
  check_out_dir "$OUT"
  ZSEL=
  for zs_name in "$@"; do
    check_block_name "$zs_name"
    ZSEL="$ZSEL $zs_name"
  done
  if [ -n "$ZSEL" ]; then ZSEL="$ZSEL "; fi
  setup_work
  load_registry
  : > "$WORK/empty"
  : > "$WORK/applied"
  : > "$WORK/deferred"
  : > "$WORK/placed"
  : > "$WORK/known"
  # Everything goes to $WORK/zout first and reaches OUT only when the run succeeds: a
  # refusal leaves OUT as it was.
  ZDIR=$WORK/zout/.zones
  mkdir -p "$ZDIR/section" "$ZDIR/fragment"
  : > "$WORK/lines"
  zone_targets > "$WORK/zone-targets"
  while IFS= read -r zn_t; do
    zn_skip=0
    if [ "$(kind_of "$zn_t")" = skip ]; then zn_skip=1; fi
    rm -f "$WORK/zone.out" "$WORK/zone.err"
    zn_rc=0
    zones_one "$zn_t" "$zn_skip" > "$WORK/zone.tsv" || zn_rc=$?
    case $zn_rc in
      0) ;;
      8) die "$zn_t: $(cat "$WORK/zone.err")" ;;
      *) die "$SEEDS/$zn_t: unbalanced, nested or duplicate section or fragment markers" ;;
    esac
    if [ -f "$WORK/zone.out" ]; then
      mkdir -p "$(dirname "$WORK/zout/$zn_t")"
      mv "$WORK/zone.out" "$WORK/zout/$zn_t"
    fi
    while IFS="$TAB" read -r zn_tt zn_k zn_n zn_s zn_from zn_to; do
      zn_stat=-
      if [ "$zn_from" != - ]; then
        zn_stat=$(diffstat "$zn_from" "$zn_to")
        if [ "$zn_stat" = "+0 -0" ]; then zn_stat=-; fi
      fi
      if [ "$zn_s" = deferred ]; then printf '%s\n' "$zn_n" >> "$WORK/deferred"; fi
      printf '%s\t%s\t%s\t%s\t%s\n' "$zn_tt" "$zn_k" "$zn_n" "$zn_s" "$zn_stat" >> "$WORK/lines"
    done < "$WORK/zone.tsv"
  done < "$WORK/zone-targets"
  # Word splitting of the name list is intended.
  for zs_name in $ZSEL; do
    grep -qxF -- "$zs_name" "$WORK/applied" && continue
    # A named deferred zone stays out only in a file without zone markers.
    if grep -qxF -- "$zs_name" "$WORK/deferred"; then
      die "$zs_name: deferred in a file without zone markers and its text is not there — set the markers first, then apply it"
    fi
    die "$zs_name: no block of that name to apply (differs, new, new-file, removed, opted-out, bare, unconfirmed, deferred)"
  done
  for zs_at in $ZONE_AT; do
    zs_name=${zs_at%%=*}
    grep -qxF -- "$zs_name" "$WORK/known" \
      || die "$zs_name: no section zone of that name in the render or the project"
    grep -qxF -- "$zs_name" "$WORK/placed" \
      || die "$zs_name: --at places a zone that stands in the file or that this run applies — name it, too"
  done
  mkdir -p "$OUT"
  cp -R "$WORK/zout/." "$OUT/"
  cat "$WORK/lines"
}

# --- compare: the whole distance to the current template ---------------------------

# Runs COMMAND of this script in a subshell with the options at their defaults: what the
# command sets stays there, as if it ran as a process of its own. Never call it in a
# condition (if, &&, ||): set -e would be off inside the whole command.
run_sub() {  # COMMAND ARGS…
  (
    rs_cmd=$1
    shift
    default_opts
    parse_opts "$rs_cmd" "$@"
    shift "$OPTS_SHIFT"
    dispatch "$rs_cmd" "$@"
  )
}

# "+a -d" counted from one side → counted from the other ("+d -a"); "-" stays.
swap_count() {  # COUNT
  case $1 in
    '+'*' -'*)
      sc_a=${1%% *}
      sc_d=${1##* }
      printf '+%s -%s\n' "${sc_d#-}" "${sc_a#+}"
      ;;
    *) printf '%s\n' "$1" ;;
  esac
}

# The non-blank lines of FILE outside every section zone and the standards slot — what
# belongs to the project alone. Marker lines count with their block; a block that is
# never closed runs to the end of the file.
outside_lines() {  # FILE
  awk -v open="$SLOT_OPEN" -v shut="$SLOT_CLOSE" '
    function name(t) { sub(/^<!--[ \t]*\/?section:/, "", t); sub(/[ \t]*-->$/, "", t); return t }
    { sub(/\r$/, ""); t = $0; gsub(/^[ \t]+|[ \t]+$/, "", t) }
    zone != "" {
      if (t ~ /^<!--[ \t]*\/section:[a-z0-9][a-z0-9-]*[ \t]*-->$/ && name(t) == zone) zone = ""
      next
    }
    slot { if (t == shut) slot = 0; next }
    t == open { slot = 1; next }
    t ~ /^<!--[ \t]*section:[a-z0-9][a-z0-9-]*[ \t]*-->$/ { zone = name(t); next }
    t != "" { n++ }
    END { print n + 0 }' "$1"
}

# The hunks of TARGET as hunks lists them in FILE → a raw findings line per hunk: extends
# when only the project has lines, adapt when a template line (+) holds an adapt marker,
# else deviates; counted from the project (its lines are the - lines). The changed lines
# of hunk n, without the context around them, go to $WORK/hl/<target>.<n>: the content of
# its key and checksum.
hunk_findings() {  # FILE TARGET REGISTRY
  mkdir -p "$(dirname "$WORK/hl/$2")"
  awk -F "$TAB" -v t="$2" -v r="$3" -v tab="$TAB" -v dir="$WORK/hl" '
    function flush(   st) {
      if (n == "") return
      close(f)
      st = (plus == 0) ? "extends" : (adapt ? "adapt" : "deviates")
      print "managed" tab t tab "hunk:" n tab st tab "+" minus " -" plus tab r tab f
    }
    $1 == "hunk" && NF == 3 {
      flush()
      n = $2; plus = 0; minus = 0; adapt = 0
      f = dir "/" t "." n
      printf "" > f
      next
    }
    /^\+/ { plus++; if ($0 ~ /<!--[ \t]*template:adapt:/) adapt = 1; print > f; next }
    /^-/ { minus++; print > f }
    END { flush() }' "$1"
}

# The raw findings of the rendered targets ($WORK/targets.tsv) → stdout. Each managed
# target that extends or deviates gets its hunks in $co_out/hunks/<target>.hunks — unless
# git ignores the project's copy, which may hold private content.
compare_targets() {
  while IFS="$TAB" read -r ct_area ct_t ct_state ct_reg ct_count; do
    ct_ignored=0
    if grep -Fxq -e "$ct_t" "$WORK/ignored.lst"; then ct_ignored=1; fi
    case $ct_area:$ct_state in
      managed:extends | managed:deviates)
        if [ "$ct_ignored" = 1 ]; then
          printf '%s\t%s\t-\t%s\t%s\t%s\t-\n' managed "$ct_t" ignored "$ct_count" "$ct_reg"
          continue
        fi
        ct_hunks=$co_out/hunks/$ct_t.hunks
        printf '%s\t%s\t-\t%s\t%s\t%s\t%s\n' managed "$ct_t" "$ct_state" "$ct_count" "$ct_reg" \
          "$ct_hunks"
        mkdir -p "$(dirname "$ct_hunks")"
        run_sub hunks "$P" "$co_out/render" "$ct_t" > "$ct_hunks"
        hunk_findings "$ct_hunks" "$ct_t" "$ct_reg"
        ;;
      seed:extends | seed:deviates)
        ct_state=differs
        if [ "$ct_ignored" = 1 ]; then ct_state=ignored; fi
        ct_lines=$(outside_lines "$P/$ct_t")
        printf '%s\t%s\t-\t%s\t%s\t%s\t-\n' seed "$ct_t" "$ct_state" "$ct_lines" "$ct_reg"
        ;;
      *)
        printf '%s\t%s\t-\t%s\t%s\t%s\t-\n' "$ct_area" "$ct_t" "$ct_state" "$ct_count" "$ct_reg"
        ;;
    esac
  done < "$WORK/targets.tsv"
}

# The raw findings of the zones and fragments ($WORK/zones.tsv) → stdout, counted from
# the project; their blocks go to $co_out/zones/<kind>/ and, one after the other, into
# the content of the line — unless git ignores the file. A file the project lacks gets no
# zone lines: its file line says missing or never-had, while zones would call the file
# new from the template.
compare_zones() {
  cz_n=0
  while IFS="$TAB" read -r cz_t cz_kind cz_name cz_state cz_count; do
    [ -f "$P/$cz_t" ] || continue
    cz_area=seed
    if [ "$cz_kind" = fragment ]; then cz_area=slot; fi
    cz_reg=$(awk -F "$TAB" -v t="$cz_t" '$2 == t { print $4; exit }' "$WORK/targets.tsv")
    cz_block=$WORK/zones/.zones/$cz_kind/$cz_name
    if [ "$cz_state" = differs ] \
      && grep -q -E '<!--[[:space:]]*template:adapt:' "$cz_block.template"; then
      cz_state=adapt
    fi
    cz_content=-
    if ! grep -Fxq -e "$cz_t" "$WORK/ignored.lst"; then
      cz_n=$((cz_n + 1))
      cz_content=$WORK/content/zone.$cz_n
      : > "$cz_content"
      for cz_side in project template; do
        [ -f "$cz_block.$cz_side" ] || continue
        mkdir -p "$co_out/zones/$cz_kind"
        cp "$cz_block.$cz_side" "$co_out/zones/$cz_kind/"
        printf '%s %s\n' --- "$cz_side" >> "$cz_content"
        cat "$cz_block.$cz_side" >> "$cz_content"
      done
    fi
    printf '%s\t%s\t%s:%s\t%s\t%s\t%s\t%s\n' "$cz_area" "$cz_t" "$cz_kind" "$cz_name" "$cz_state" \
      "$(swap_count "$cz_count")" "$cz_reg" "$cz_content"
  done < "$WORK/zones.tsv"
}

# The old targets of MANIFEST § Removed and renamed targets → "old<TAB>new" per row.
removed_targets() {
  awk '
    /^## / { insec = ($0 ~ /^## Removed and renamed targets[ \t]*$/); next }
    insec && /^\|/ {
      split($0, c, "|")
      old = c[3]; new = c[4]
      gsub(/[ \t`]/, "", old); gsub(/[ \t`]/, "", new)
      if (old == "" || old ~ /^[:-]+$/ || tolower(old) == "oldtarget") next
      print old "\t" new
    }' "$TEMPLATE/MANIFEST.md"
}

# The raw finding of the leftover PATH with STATE → stdout. A copy git ignores may hold
# private content: its state becomes ignored, and nothing of it goes into the checksum.
# Otherwise the file itself is the content of the checksum, - for no file (a folder).
# When git cannot tell (a path behind a symbolic link), the comparison stops, as
# ignored_targets does, instead of counting the copy as not ignored.
legacy_line() {  # PATH STATE
  ll_state=$2
  ll_content=$P/$1
  ll_rc=1
  if [ "$GIT_STATE" != none ]; then
    set +e
    git -C "$P" check-ignore -q -- "$1"
    ll_rc=$?
    set -e
    # check-ignore: 0 ignored, 1 not ignored, 128 an error.
    [ "$ll_rc" -le 1 ] || die "git check-ignore failed in $P for $1"
  fi
  if [ "$ll_rc" -eq 0 ]; then
    ll_state=ignored
    ll_content=-
  elif [ ! -f "$P/$1" ]; then
    ll_content=-
  fi
  printf 'legacy\t%s\t-\t%s\t-\t%s\t%s\n' "$1" "$ll_state" "$(kind_of "$1")" "$ll_content"
}

# Leftovers in the project → raw findings: the old targets of MANIFEST § Removed and
# renamed targets it still has (removed, renamed), the old instructions file
# (old-format), and its own files (own): those right in a folder of a managed target, but
# not the targets, the contract files below .claude/ and the files the template has the
# project put there — feature files (features/F-NNN-*.md) and ADRs (docs/adr/NNNN-*.md).
# Own files need a git work tree: git lists them, ignored ones left out. A leftover git
# ignores is ignored (see legacy_line).
compare_legacy() {
  removed_targets > "$WORK/removed.tsv"
  while IFS="$TAB" read -r cl_old cl_new; do
    [ -e "$P/$cl_old" ] || continue
    cl_state=renamed
    if [ "$cl_new" = removed ]; then cl_state=removed; fi
    legacy_line "$cl_old" "$cl_state"
  done < "$WORK/removed.tsv"
  cl_old=.claude/instructions.md
  if [ -f "$P/$cl_old" ]; then
    legacy_line "$cl_old" old-format
  fi
  [ "$GIT_STATE" != none ] || return 0
  file_list "$P" worktree > "$WORK/project-files.lst"
  awk -v tab="$TAB" -v render="$WORK/render.tsv" -v removed="$WORK/removed.tsv" '
    BEGIN {
      while ((getline l < render) > 0) {
        split(l, f, tab)
        known[f[1]] = 1
        d = f[1]
        if (f[2] == "managed" && sub(/\/[^\/]*$/, "", d)) folder[d] = 1
      }
      while ((getline l < removed) > 0) { split(l, f, tab); known[f[1]] = 1 }
      known[".claude/template-answers"] = 1
      known[".claude/template-version"] = 1
      known[".claude/instructions.md"] = 1
    }
    {
      d = $0
      if (!sub(/\/[^\/]*$/, "", d) || !(d in folder) || ($0 in known)) next
      if ($0 ~ /^features\/F-[0-9]+-[^\/]*\.md$/ || $0 ~ /^docs\/adr\/[0-9]+-[^\/]*\.md$/) next
      print
    }' "$WORK/project-files.lst" > "$WORK/own.lst"
  while IFS= read -r cl_own; do
    legacy_line "$cl_own" own
  done < "$WORK/own.lst"
}

# The lines COMMAND wrote to $co_out/contract/COMMAND.tsv → raw findings with the part
# and state the header of this script names for them; each line's own text is the
# content of its checksum.
contract_lines() {  # COMMAND
  awk -F "$TAB" -v OFS="$TAB" -v cmd="$1" -v content="$WORK/content/$1" '
    function emit(part, state,   f) {
      f = content "." NR
      print $0 > f
      close(f)
      print "contract", "-", part, state, "-", "-", f
    }
    cmd == "lock-check" && $1 == "mise" { emit(cmd, "no-mise-toml") }
    cmd == "lock-check" && $1 == "platforms" {
      emit(cmd ":platforms", ($2 == "missing") ? "missing" : "set")
    }
    cmd == "lock-check" && $1 == "lockfile" { emit(cmd ":lockfile", $2) }
    cmd == "lock-check" && $1 == "tool" { emit(cmd ":tool:" $2, $4) }
    cmd == "recipe-check" && $1 == "justfile" { emit(cmd, "no-justfile") }
    cmd == "recipe-check" && $1 != "justfile" { emit(cmd ":" $1 ":" $2, $3) }
    # A characteristic line is a question to the project, a workspace line a limit the
    # module names itself: neither is a deviation from the template. A slot line is one,
    # but the fragments (unmarked or broken) and the hunks of the file already show it.
    # All three stay in contract/ only.
    cmd == "detect" && $1 !~ /^(characteristic|workspace|slot)$/ { emit(cmd ":" $1 ":" $2, $3) }
    cmd == "host" && $1 == "host" { emit(cmd, $2 "/" $3) }
    cmd == "host" && $1 != "host" { emit(cmd ":" $1, (NF > 2) ? $2 "/" $3 : $2) }
  ' "$co_out/contract/$1.tsv"
}

# The contract of the project → raw findings: the stamp against the kit version, then
# the lines of lock-check, recipe-check, detect and host, whose output goes to
# $co_out/contract/.
# ARGS: the registry stand-in for detect.
compare_contract() {  # ARGS…
  mkdir "$co_out/contract"
  cc_state=differs
  if [ "$co_stamp" = none ]; then
    cc_state=none
  elif [ "$co_stamp" = "$co_kit" ]; then
    cc_state=current
  fi
  printf 'stamp %s %s\n' "$co_stamp" "$co_kit" > "$WORK/content/stamp"
  printf 'contract\t-\tstamp\t%s\t-\t-\t%s\n' "$cc_state" "$WORK/content/stamp"
  run_sub lock-check "$P" > "$co_out/contract/lock-check.tsv"
  contract_lines lock-check
  run_sub recipe-check --answers "$ANS_PATH" "$TEMPLATE" "$P" > "$co_out/contract/recipe-check.tsv"
  contract_lines recipe-check
  # detect reads the files git lists: outside a work tree it cannot run.
  if [ "$GIT_STATE" != none ]; then
    run_sub detect --answers "$ANS_PATH" "$@" "$TEMPLATE" "$P" > "$co_out/contract/detect.tsv"
    contract_lines detect
  else
    printf 'contract\t-\tdetect\tno-git\t-\t-\t-\n'
  fi
  run_sub host --answers "$ANS_PATH" "$P" > "$co_out/contract/host.tsv"
  contract_lines host
}

# The registry → raw findings. Per path of a Files row: deviates when one of its targets
# — the file lines of managed, seed and legacy findings — is not unchanged, no-deviation
# when all are, no-target when none matches. Per row of ## Rules: rule, or declines for a
# module:, fragment: or tool: row. Then unregistered per managed target without a row
# that deviates, is missing or, ignored, lost lines — an addition needs no row (MANIFEST
# § Deviation registry). The row as written is the content of its checksum.
compare_registry() {
  awk -F "$TAB" -v OFS="$TAB" '
    ($1 == "managed" || $1 == "seed" || $1 == "legacy") && $3 == "-" { print $2, $4 }' \
    "$WORK/findings.raw" > "$WORK/target-states.tsv"
  cg_n=0
  while IFS="$TAB" read -r cg_type cg_name cg_kind cg_row; do
    cg_n=$((cg_n + 1))
    cg_content=$WORK/content/registry.$cg_n
    printf '%s\n' "$cg_row" > "$cg_content"
    if [ "$cg_type" = rule ]; then
      cg_state=rule
      case $cg_name in
        module:* | fragment:* | tool:*) cg_state=declines ;;
      esac
      printf 'registry\t%s\trule\t%s\t-\t-\t%s\n' "$cg_name" "$cg_state" "$cg_content"
      continue
    fi
    cg_state=no-target
    while IFS="$TAB" read -r cg_t cg_s; do
      # The pattern must stay unquoted to act as a glob.
      case $cg_t in
        $cg_name) ;;
        *) continue ;;
      esac
      if [ "$cg_s" != unchanged ]; then
        cg_state=deviates
        break
      fi
      cg_state=no-deviation
    done < "$WORK/target-states.tsv"
    printf 'registry\t%s\t-\t%s\t-\t%s\t%s\n' "$cg_name" "$cg_state" "$cg_kind" "$cg_content"
  done < "$WORK/registry-rows.tsv"
  awk -F "$TAB" -v OFS="$TAB" '
    $1 == "managed" && $3 == "-" && $6 == "none" \
      && ($4 == "deviates" || $4 == "missing" || ($4 == "ignored" && $5 !~ / -0$/)) {
      print "registry", $2, "-", "unregistered", "-", "none", "-"
    }' "$WORK/findings.raw"
}

# The Files row, as written, of the first registry path or glob that matches TARGET;
# nothing without one.
row_of() {  # TARGET
  while IFS="$TAB" read -r ro_type ro_glob ro_kind ro_row; do
    [ "$ro_type" = file ] || continue
    # The pattern must stay unquoted to act as a glob.
    case $1 in
      $ro_glob)
        printf '%s\n' "$ro_row"
        return 0
        ;;
    esac
  done < "$WORK/registry-rows.tsv"
}

# The raw findings ($WORK/findings.raw) with key and checksum (F-092 R3) → stdout. The
# key is <area>:<target>, then #<part> unless the part is -; a hunk's part is
# hunk:<checksum of its changed lines>, so the key does not hang on its number. The
# checksum covers key, state, count, registry kind, the Files row that matches the target
# and the content the raw line names. A key that comes again gets .2, .3 … behind it.
compare_keys() {
  while IFS="$TAB" read -r ck_area ck_t ck_part ck_state ck_count ck_reg ck_content; do
    ck_keypart=$ck_part
    case $ck_part in
      hunk:*) ck_keypart=hunk:$(cksum < "$ck_content" | awk '{ print $1 }') ;;
    esac
    ck_key=$ck_area:$ck_t
    if [ "$ck_keypart" != - ]; then ck_key=$ck_key#$ck_keypart; fi
    ck_row=
    case $ck_area in
      managed | seed | slot | legacy) ck_row=$(row_of "$ck_t") ;;
    esac
    ck_sum=$({
      printf '%s\t%s\t%s\t%s\t%s\n' "$ck_key" "$ck_state" "$ck_count" "$ck_reg" "$ck_row"
      if [ "$ck_content" != - ]; then cat "$ck_content"; fi
    } | cksum | awk '{ print $1 }')
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$ck_area" "$ck_t" "$ck_part" "$ck_state" \
      "$ck_count" "$ck_reg" "$ck_key" "$ck_sum"
  done < "$WORK/findings.raw" > "$WORK/findings.keyed"
  awk -F "$TAB" -v OFS="$TAB" '{ if (++seen[$7] > 1) $7 = $7 "." seen[$7]; print }' \
    "$WORK/findings.keyed"
}

# The entries of the previous report → "key<TAB>checksum" per comment line
# <!-- finding KEY CHECKSUM --> on a line of its own; the key may hold blanks, not tabs.
# An entry without that line does not count (F-092 R3).
previous_keys() {  # FILE
  awk -v tab="$TAB" '
    { sub(/\r$/, ""); t = $0; gsub(/^[ \t]+|[ \t]+$/, "", t) }
    t ~ /^<!-- finding .+ [0-9]+ -->$/ {
      t = substr(t, 14); sub(/ -->$/, "", t)
      sum = t; sub(/.* /, "", sum)
      key = t; sub(/ [0-9]+$/, "", key)
      if (index(key, tab)) next
      print key tab sum
    }' "$1"
}

# The keyed findings (FILE) with since against $WORK/previous.tsv → stdout. A finding
# that gets no entry in the report (the header of this script lists them) is -, or gone
# when the previous report has its key: its entry is resolved. Every other finding is
# same (key and checksum as before), changed (key as before, checksum not) or new. Then
# a line per key only the previous report has, with its checksum and since gone (the
# other fields -). FILE is read twice: first for the managed targets with hunks.
compare_since() {  # FILE
  awk -F "$TAB" -v OFS="$TAB" -v tab="$TAB" -v prev="$WORK/previous.tsv" '
    # Whether the finding on the current line gets an entry of its own.
    function has_entry() {
      if ($4 == "unchanged" || $4 == "identical") return 0
      if ($1 == "registry") return $4 != "deviates"
      if ($1 == "managed") return !($3 == "-" && ($2 in hunked))
      if ($1 == "seed") return !($3 == "-" && ($4 == "differs" || $4 == "ignored"))
      if ($1 != "contract") return 1
      if ($3 == "stamp") return $4 != "current"
      if ($3 == "lock-check:platforms") return $4 != "set"
      if ($3 ~ /^lock-check:tool:/) return $4 != "complete" && $4 != "no-url"
      if ($3 ~ /^recipe-check:/) return $4 == "missing"
      if ($3 ~ /^detect:/) return $4 != "covered"
      return $3 != "host" && $3 != "host:remote"
    }
    BEGIN {
      while ((getline l < prev) > 0) {
        split(l, f, tab)
        if (!(f[1] in sum)) order[++n] = f[1]
        sum[f[1]] = f[2]
      }
    }
    NR == FNR {
      if ($1 == "managed" && $3 ~ /^hunk:/) hunked[$2] = 1
      next
    }
    {
      seen[$7] = 1
      if (!has_entry()) since = ($7 in sum) ? "gone" : "-"
      else if (!($7 in sum)) since = "new"
      else since = ($8 == sum[$7]) ? "same" : "changed"
      print $0, since
    }
    END {
      for (i = 1; i <= n; i++)
        if (!(order[i] in seen)) print "-", "-", "-", "-", "-", "-", order[i], sum[order[i]], "gone"
    }' "$1" "$1"
}

# The header block of the comparison → stdout (see the header of this script).
compare_header() {
  ch_module=$(value_of MODULE)
  ch_vis=$(value_of VISIBILITY)
  ch_host=$(value_of HOST) || ch_host=github
  ch_fragments=$(value_of FRAGMENTS) || ch_fragments=
  [ -n "$ch_fragments" ] || ch_fragments=-
  printf '%s\n' --- "date: $(date +%Y-%m-%d)" "kit-version: $co_kit" "stamp: $co_stamp" \
    "answers: $co_answers" "module: $ch_module" "fragments: $ch_fragments" \
    "host: $ch_host" "visibility: $ch_vis" "commit: $co_commit" "run-log: $co_log"
  # One line per group, then one for since: "<name>: <value> <n>, <value> <n>".
  awk -F "$TAB" '
    $1 != g { if (g != "") print line; g = $1; line = g ": " $2 " " $3; next }
    { line = line ", " $2 " " $3 }
    END { if (g != "") print line }' "$WORK/counts.tsv"
  printf '%s\n' "previous: $co_previous" ---
}

compare() {
  [ $# -eq 3 ] || usage
  TEMPLATE=$1 P=$2 OUT=$3
  [ -f "$TEMPLATE/MANIFEST.md" ] || die "no MANIFEST.md in $TEMPLATE"
  [ -d "$P" ] || die "project not found: $P"
  check_out_dir "$OUT"
  set_paths "$P"
  [ -f "$ANS_PATH" ] || die "$P has no $ANSWERS_FILE —" \
    "derive the answers as /update-conventions does and pass them with --answers"
  co_answers=present
  [ -f "$P/$ANSWERS_FILE" ] || co_answers=derived
  co_log=-
  if [ -n "$RUN_LOG_OPT" ]; then
    check_log_path compare "$RUN_LOG_OPT"
    [ -f "$P/$RUN_LOG_OPT" ] || die "compare: protocol not found: $P/$RUN_LOG_OPT"
    co_log=${RUN_LOG_OPT#"$LOG_DIR"/}
  fi
  co_stamp=$(read_stamp "$P")
  co_kit=$(template_version)
  [ -n "$co_kit" ] || co_kit=-
  setup_work
  # Everything goes to $co_out first and to OUT at the end: a command that fails on the
  # way leaves nothing behind.
  co_out=$WORK/out
  mkdir "$co_out" "$WORK/nobase" "$WORK/content"
  load_registry
  # The previous report: its date (a written one only) and its entries.
  co_previous=-
  : > "$WORK/previous.tsv"
  if [ -n "$PREVIOUS_OPT" ]; then
    co_previous=unknown
    if header_end "$PREVIOUS_OPT" > /dev/null; then
      co_previous=$(header_value "$PREVIOUS_OPT" date) || co_previous=unknown
    fi
    case $co_previous in
      [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]) ;;
      *) co_previous=unknown ;;
    esac
    previous_keys "$PREVIOUS_OPT" > "$WORK/previous.tsv"
  fi
  # The registry stand-in for the commands that read the registry.
  set --
  if [ -n "$REGISTRY_OPT" ]; then set -- --registry "$REGISTRY_OPT"; fi
  run_sub render --seeds "$TEMPLATE" "$ANS_PATH" "$co_out/render" > "$WORK/render.tsv"
  run_sub status --base "$co_out/render" "$@" "$P" > "$WORK/status.tsv"
  # An empty base: without history a zone the project lacks cannot be called opted-out.
  run_sub zones --base "$WORK/nobase" "$@" "$P" "$co_out/render" "$WORK/zones" > "$WORK/zones.tsv"
  load_answers "$ANS_PATH" > "$WORK/values.tsv"

  # The copies git ignores, and the commit the comparison sees.
  git_state
  cut -f1 "$WORK/render.tsv" > "$WORK/targets.lst"
  ignored_targets
  co_commit=-
  if [ "$GIT_STATE" != none ]; then
    co_commit=$(git -C "$P" rev-parse --verify -q --short HEAD) || co_commit=none
    # Without the optional lock git status leaves the project's index as it is.
    co_dirty=$(git -C "$P" --no-optional-locks status --porcelain -- .) \
      || die "git status failed in $P"
    if [ "$co_commit" != none ] && [ -n "$co_dirty" ]; then co_commit=$co_commit-dirty; fi
  fi

  # Per target: area (managed or seed, as rendered), target, state, registry, count.
  awk -F "$TAB" -v OFS="$TAB" '
    NR == FNR { area[$1] = $2; next }
    { print area[$1], $1, $2, $3, $4 }' "$WORK/render.tsv" "$WORK/status.tsv" > "$WORK/targets.tsv"
  mkdir "$co_out/hunks"
  # Raw findings: the fields of findings.tsv up to the registry, then the file whose
  # content goes into the checksum (- for none).
  compare_targets > "$WORK/findings.raw"
  compare_zones >> "$WORK/findings.raw"
  compare_legacy >> "$WORK/findings.raw"
  compare_contract "$@" >> "$WORK/findings.raw"
  compare_registry > "$WORK/registry.raw"
  cat "$WORK/registry.raw" >> "$WORK/findings.raw"
  compare_keys > "$WORK/findings.tsv"
  compare_since "$WORK/findings.tsv" > "$co_out/findings.tsv"

  # The render is read. Every file of it gets the suffix .render: inside a project, a
  # CLAUDE.md, skill or rule of the template would take effect when an agent reads it.
  find "$co_out/render" -type f \
    -exec sh -c 'for f do mv "$f" "$f.render" || exit 1; done' sh {} + \
    || die "cannot rename the files of $co_out/render"

  # Per group in a fixed order, its states by name, then since by name (without -):
  # name<TAB>value<TAB>number. The group of a line is its area for legacy, contract and
  # registry and for a file line, else the kind of its part; a contract line counts by
  # its command. Lines only the previous comparison has count only for since.
  awk -F "$TAB" -v OFS="$TAB" '
    function head(s) { return index(s, ":") ? substr(s, 1, index(s, ":") - 1) : s }
    $9 != "-" { m[9 OFS "since" OFS $9]++ }
    $1 == "-" { next }
    {
      g = ($1 == "legacy" || $1 == "contract" || $1 == "registry" || $3 == "-") ? $1 : head($3)
      n[g OFS (($1 == "contract") ? head($3) : $4)]++
    }
    END {
      split("managed hunk seed section fragment legacy contract registry", order, " ")
      for (i = 1; i <= 8; i++) rank[order[i]] = i
      for (k in n) { split(k, f, OFS); print rank[f[1]], f[1], f[2], n[k] }
      for (k in m) print k, m[k]
    }' "$co_out/findings.tsv" | LC_ALL=C sort -t "$TAB" -k1,1n -k3,3 | cut -f2- > "$WORK/counts.tsv"
  compare_header > "$co_out/header.md"

  co_report=ignored
  git -C "$P" check-ignore -q "$LOG_DIR/comparison.md" 2> /dev/null || co_report=not-ignored
  if [ -d "$OUT" ]; then rmdir "$OUT" || die "cannot write $OUT"; fi
  mkdir -p "$(dirname "$OUT")" || die "cannot write $OUT"
  mv "$co_out" "$OUT" || die "cannot write $OUT"
  printf 'report\t%s\t%s\n' "$LOG_DIR/comparison.md" "$co_report"
  printf 'previous\t%s\n' "$co_previous"
  awk -F "$TAB" -v OFS="$TAB" '
    $1 == "since" { print; next }
    { print "count", $1, $2, $3 }' "$WORK/counts.tsv"
}

# --- render-global --------------------------------------------------------------

# Values of the personal config the global rules read, without the CODING_KIT_ prefix;
# the validator compares the list with the placeholders of the kit file.
GLOBAL_KEYS='REPLY_LANGUAGE EXPLAIN_LEVEL EXPLAIN_NOTE'
# Values of the personal config render-global only reports: the rules do not read them, a
# skill asks for them while they are missing. The validator checks their key comment.
REPORTED_KEYS='DEFAULT_UPDATES'
GLOBAL_TARGET=rules/coding-kit.md

# ENV → "NAME<TAB>value" per CODING_KIT_NAME assignment, NAME without the prefix. Reads
# the shell syntax of the personal config — NAME="value", 'value' or a bare word, also
# behind export and followed by a # comment — without executing anything: no expansion,
# only the escapes \" \\ \$ \` inside double quotes. A later assignment wins, as in the
# shell; other lines are ignored.
load_env() {  # ENV
  awk '
    function fail(msg) { print "template-sync: " FILENAME " line " FNR ": " msg | "cat 1>&2"; bad = 1 }
    { sub(/\r$/, "") }
    /^[ \t]*(#|$)/ { next }
    {
      line = $0
      sub(/^[ \t]+/, "", line)
      sub(/^export[ \t]+/, "", line)
      if (line !~ /^CODING_KIT_[A-Z0-9_]+=/) next
      eq = index(line, "=")
      name = substr(line, 12, eq - 12)
      rest = substr(line, eq + 1)
      q = substr(rest, 1, 1)
      if (q == "\"") {
        val = ""; closed = 0
        for (i = 2; i <= length(rest); i++) {
          c = substr(rest, i, 1)
          if (c == "\\" && i < length(rest) && index("\"\\$`", substr(rest, i + 1, 1))) {
            i++; val = val substr(rest, i, 1); continue
          }
          if (c == "\"") { closed = 1; break }
          val = val c
        }
        tail = substr(rest, i + 1)
      } else if (q == "\047") {
        quote_at = index(substr(rest, 2), "\047")
        closed = quote_at > 0
        val = substr(rest, 2, quote_at - 1); tail = substr(rest, quote_at + 2)
      } else {
        closed = 1
        match(rest, /^[^ \t]*/)
        val = substr(rest, 1, RLENGTH); tail = substr(rest, RLENGTH + 1)
      }
      key = "CODING_KIT_" name
      if (!closed) { fail(key ": unterminated quote"); next }
      if (tail !~ /^([ \t]+(#.*)?)?$/) { fail(key ": unexpected text after the value"); next }
      if (index(val, "\t") || index(val, "{{")) { fail(key ": value contains a tab or {{"); next }
      value[name] = val
    }
    END {
      for (n in value) print n "\t" value[n]
      close("cat 1>&2")
      exit bad
    }' "$1"
}

# The level blocks of KIT as KIT_LEVELS (" einsteiger junior …", the list of levels);
# dies on a block render-global does not know.
kit_levels() {  # KIT
  sed -n 's/^[[:space:]]*<!--[[:space:]]*template:optional:\([a-z0-9-]*\)[[:space:]]*-->[[:space:]]*$/\1/p' \
    "$1" > "$WORK/blocks"
  KIT_LEVELS=
  while IFS= read -r kl_block; do
    case $kl_block in
      reply-language | explain | explain-note) ;;
      level-?*) KIT_LEVELS="$KIT_LEVELS ${kl_block#level-}" ;;
      *) die "$1: unknown block template:optional:$kl_block" ;;
    esac
  done < "$WORK/blocks"
}

check_level() {  # LEVEL — one of KIT_LEVELS, or die
  one_of "$1" "$KIT_LEVELS" ||
    die "CODING_KIT_EXPLAIN_LEVEL: unknown level '$1' (known:$KIT_LEVELS)"
}

# The comment of KEY in the key comment of KIT (the text behind # on its KEY= line);
# status 1 when KIT has no such line.
kit_comment() {  # KIT KEY
  awk -v k="$2" '
    { sub(/\r$/, "") }
    index($0, k "=") == 1 && index($0, "#") {
      c = substr($0, index($0, "#") + 1)
      sub(/^[ \t]+/, "", c)
      print c
      found = 1
      exit
    }
    END { exit !found }' "$1"
}

# Value of NAME (without the prefix) in the parsed personal config; status 1 when unset.
env_value() {  # NAME
  awk -F "$TAB" -v k="$1" '
    $1 == k { print substr($0, length(k) + 2); found = 1 }
    END { exit !found }' "$WORK/env.tsv"
}

# State of NAME in the parsed personal config: set, empty or missing.
env_state() {  # NAME
  if es_val=$(env_value "$1"); then
    if [ -n "$es_val" ]; then printf 'set\n'; else printf 'empty\n'; fi
  else
    printf 'missing\n'
  fi
}

render_global() {
  [ $# -eq 3 ] || usage
  RG_KIT=$1 RG_ENV=$2 RG_OUT=$3
  [ -f "$RG_KIT" ] || die "kit rules not found: $RG_KIT"
  check_out_dir "$RG_OUT"
  setup_work
  : > "$WORK/env.tsv"
  if [ -f "$RG_ENV" ]; then
    load_env "$RG_ENV" > "$WORK/env.tsv" || die "invalid personal config: $RG_ENV"
  fi
  # Only values that are set go into the table finalize substitutes from; an empty one
  # drops its block instead.
  : > "$WORK/values.tsv"
  : > "$WORK/keys.tsv"
  # Word splitting of the key lists is intended.
  for rg_name in $GLOBAL_KEYS; do
    rg_state=$(env_state "$rg_name")
    if [ "$rg_state" = set ]; then add_value "$rg_name" "$(env_value "$rg_name")"; fi
    printf 'key\tCODING_KIT_%s\t%s\n' "$rg_name" "$rg_state" >> "$WORK/keys.tsv"
  done
  for rg_name in $REPORTED_KEYS; do
    printf 'key\tCODING_KIT_%s\t%s\n' "$rg_name" "$(env_state "$rg_name")" >> "$WORK/keys.tsv"
  done
  # The commit address from before the keys per host: still to rename, or superseded
  # when the new key is set as well.
  if rg_old=$(env_value "$LEGACY_EMAIL_KEY") && [ -n "$rg_old" ]; then
    rg_key=$(email_key github)
    if rg_new=$(env_value "$rg_key") && [ -n "$rg_new" ]; then
      rg_state=superseded
    else
      rg_state=rename
    fi
    printf 'legacy\tCODING_KIT_%s\tCODING_KIT_%s\t%s\n' "$LEGACY_EMAIL_KEY" "$rg_key" \
      "$rg_state" >> "$WORK/keys.tsv"
  fi
  rg_lang=$(value_of REPLY_LANGUAGE) || rg_lang=
  rg_level=$(value_of EXPLAIN_LEVEL) || rg_level=
  rg_note=$(value_of EXPLAIN_NOTE) || rg_note=
  kit_levels "$RG_KIT"
  OPTIONAL=
  if [ -n "$rg_lang" ]; then OPTIONAL="$OPTIONAL reply-language"; fi
  if [ -n "$rg_level" ]; then
    check_level "$rg_level"
    OPTIONAL="$OPTIONAL level-$rg_level"
  fi
  if [ -n "$rg_note" ]; then OPTIONAL="$OPTIONAL explain-note"; fi
  if [ -n "$rg_level$rg_note" ]; then OPTIONAL="$OPTIONAL explain"; fi
  finalize "$RG_KIT" "$WORK/global.md" || die "$RG_KIT: unbalanced or nested template:optional block"
  [ ! -s "$WORK/missing" ] || die "$RG_KIT: unresolved placeholder: $(missing_tokens)"
  mkdir -p "$RG_OUT/${GLOBAL_TARGET%/*}"
  mv "$WORK/global.md" "$RG_OUT/$GLOBAL_TARGET"
  cat "$WORK/keys.tsv"
  printf 'rendered\t%s\n' "$GLOBAL_TARGET"
}

set_global() {
  if [ "$RENAME_LEGACY" -eq 1 ]; then [ $# -ge 3 ] || usage; else [ $# -ge 4 ] || usage; fi
  SG_KIT=$1 SG_ENV=$2 SG_OUT=$3
  shift 3
  [ -f "$SG_KIT" ] || die "kit rules not found: $SG_KIT"
  check_out_dir "$SG_OUT"
  setup_work
  # --rename-legacy: the old commit address moves to the GitHub key — unless that key is
  # set already or given — and every assignment of the old key goes. The value never
  # leaves the script.
  sg_drop=
  if [ "$RENAME_LEGACY" -eq 1 ]; then
    sg_drop=$LEGACY_EMAIL_KEY
    sg_new=$(email_key github)
    : > "$WORK/env.tsv"
    if [ -f "$SG_ENV" ]; then
      load_env "$SG_ENV" > "$WORK/env.tsv" || die "invalid personal config: $SG_ENV"
    fi
    case " $* " in
      *" CODING_KIT_$sg_new="*) ;;
      *)
        if ! { sg_cur=$(env_value "$sg_new") && [ -n "$sg_cur" ]; } \
          && sg_old=$(env_value "$LEGACY_EMAIL_KEY") && [ -n "$sg_old" ]; then
          set -- "$@" "CODING_KIT_$sg_new=$sg_old"
        fi
        ;;
    esac
  fi
  kit_levels "$SG_KIT"
  # The values of the global rules, the default host and the default dependency update
  # level of new projects, then the commit address per host.
  sg_keys="$GLOBAL_KEYS DEFAULT_HOST $REPORTED_KEYS$(email_keys)"
  sg_nl='
'
  : > "$WORK/given"
  : > "$WORK/lines.given"
  for sg_arg in "$@"; do
    case $sg_arg in
      CODING_KIT_*=*) ;;
      *) die "expected CODING_KIT_NAME=value, not '$sg_arg'" ;;
    esac
    sg_key=${sg_arg%%=*}
    sg_val=${sg_arg#*=}
    sg_name=${sg_key#CODING_KIT_}
    case " $sg_keys " in
      *" $sg_name "*) ;;
      *) die "$sg_key: not a key of the personal config the kit writes" ;;
    esac
    if grep -qxF -- "$sg_name" "$WORK/given"; then die "$sg_key: given twice"; fi
    printf '%s\n' "$sg_name" >> "$WORK/given"
    case $sg_val in
      *"$TAB"* | *"$sg_nl"* | *'{{'*) die "$sg_key: value contains a tab, a line break or {{" ;;
    esac
    if [ "$sg_name" = EXPLAIN_LEVEL ] && [ -n "$sg_val" ]; then check_level "$sg_val"; fi
    if [ "$sg_name" = DEFAULT_HOST ] && [ -n "$sg_val" ] && ! one_of "$sg_val" "$HOSTS"; then
      die "$sg_key: must be one of: $HOSTS — not '$sg_val'"
    fi
    if [ "$sg_name" = DEFAULT_UPDATES ] && [ -n "$sg_val" ] \
      && ! one_of "$sg_val" "$UPDATE_LEVELS"; then
      die "$sg_key: must be one of: $UPDATE_LEVELS — not '$sg_val'"
    fi
    sg_comment=$(kit_comment "$SG_KIT" "$sg_key") || die "$SG_KIT: no key comment for $sg_key"
    # Inside double quotes the shell would expand $ and ` and read \ and " as escapes.
    sg_quoted=$(printf '%s' "$sg_val" | sed 's/[\\"$`]/\\&/g')
    printf '%s\t%s="%s"  # %s\n' "$sg_name" "$sg_key" "$sg_quoted" "$sg_comment" >> "$WORK/lines.given"
  done
  # The new lines in the order of the keys (word splitting of the list is intended).
  : > "$WORK/lines.tsv"
  for sg_name in $sg_keys; do
    awk -F "$TAB" -v k="$sg_name" '$1 == k' "$WORK/lines.given" >> "$WORK/lines.tsv"
  done
  : > "$WORK/env.in"
  if [ -f "$SG_ENV" ]; then cp "$SG_ENV" "$WORK/env.in"; fi
  : > "$WORK/status"
  # Replaces the first assignment of each given key in place and drops later ones (they
  # would win in the shell), appends the keys the file lacks behind a blank line; every
  # other line goes through unchanged. A file with CRLF line ends gets CRLF lines.
  # BINMODE=1 makes gawk on Windows (Git Bash) read the \r instead of dropping it, so it
  # sees the CRLF and keeps it on the lines it passes through; other awks ignore it.
  awk -F "$TAB" -v BINMODE=1 -v status="$WORK/status" -v drop="$sg_drop" '
    FILENAME == ARGV[1] { line[$1] = substr($0, length($1) + 2); order[++n] = $1; next }
    FNR == 1 { crlf = ($0 ~ /\r$/) }
    {
      t = $0
      sub(/\r$/, "", t)
      last = t
      lines++
      sub(/^[ \t]+/, "", t)
      sub(/^export[ \t]+/, "", t)
      if (match(t, /^CODING_KIT_[A-Z0-9_]+=/)) {
        name = substr(t, 12, RLENGTH - 12)
        if (name == drop) {
          if (!dropped) print "dropped\tCODING_KIT_" name > status
          dropped = 1
          next
        }
        if (name in line) {
          if (!(name in done)) {
            print line[name] (crlf ? "\r" : "")
            print "set\tCODING_KIT_" name "\treplaced" > status
            done[name] = 1
          }
          next
        }
      }
      print
    }
    END {
      for (i = 1; i <= n; i++) {
        name = order[i]
        if (name in done) continue
        if (!separated && lines && last != "") { print (crlf ? "\r" : ""); separated = 1 }
        print line[name] (crlf ? "\r" : "")
        print "set\tCODING_KIT_" name "\tadded" > status
      }
    }' "$WORK/lines.tsv" "$WORK/env.in" > "$WORK/coding-kit.env"
  mkdir -p "$SG_OUT"
  mv "$WORK/coding-kit.env" "$SG_OUT/coding-kit.env"
  chmod 600 "$SG_OUT/coding-kit.env"
  for sg_name in $sg_keys; do
    grep "^set${TAB}CODING_KIT_$sg_name$TAB" "$WORK/status" || true
  done
  grep "^dropped$TAB" "$WORK/status" || true
  printf 'written\tcoding-kit.env\n'
}

# --- lock-check -----------------------------------------------------------------

# Backends whose lock entries record no download URL, so `mise install --locked` needs
# none (mise documentation, mise.lock § Backend support); every other backend needs one
# per platform. A core tool is written core:<tool>.
NO_URL_BACKENDS='asdf cargo dotnet gem go npm pipx pypi spinel spm ubi core:dotnet core:rust core:swift'

# lockfile_platforms from [settings] of a mise.toml, one per line (single- or multi-line
# array); status 1 when the setting is missing.
lock_platforms() {  # MISE_TOML
  awk '
    { sub(/\r$/, "") }
    /^[ \t]*\[/ && !collecting {
      t = $0; sub(/^[ \t]*\[[ \t]*/, "", t); sub(/[ \t]*\].*$/, "", t)
      insettings = (t == "settings")
      next
    }
    insettings && !collecting && /^[ \t]*lockfile_platforms[ \t]*=/ {
      collecting = 1; found = 1
      sub(/^[^=]*=/, "")
    }
    collecting {
      line = $0; sub(/#.*/, "", line)
      while (match(line, /"[^"]*"|\047[^\047]*\047/)) {
        print substr(line, RSTART + 1, RLENGTH - 2)
        line = substr(line, RSTART + RLENGTH)
      }
      if (index($0, "]")) collecting = 0
    }
    END { exit !found }' "$1"
}

# Entries of a mise.lock → "name<TAB>version<TAB>backend<TAB> platform platform…", one
# per [[tools.NAME]] (one per version). As TOML has it, a [tools.NAME."platforms.P"]
# table belongs to the latest [[tools.NAME]] above it, wherever it stands.
lock_entries() {  # MISE_LOCK
  awk -v tab="$TAB" '
    function unq(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); gsub(/^"|"$/, "", s); return s }
    { sub(/\r$/, "") }
    /^[ \t]*\[\[[ \t]*tools\./ {
      h = $0; sub(/^[ \t]*\[\[[ \t]*tools\./, "", h); sub(/[ \t]*\]\][ \t]*$/, "", h)
      cur = ++n
      name[n] = unq(h); ver[n] = "-"; be[n] = "-"; plats[n] = ""
      latest[name[n]] = n
      next
    }
    /^[ \t]*\[/ {
      cur = 0
      h = $0; sub(/^[ \t]*\[[ \t]*tools\./, "", h)
      i = index(h, ".\"platforms.")
      if (i && (unq(substr(h, 1, i - 1)) in latest)) {
        p = substr(h, i + 12); sub(/".*$/, "", p)
        x = latest[unq(substr(h, 1, i - 1))]
        plats[x] = plats[x] " " p
      }
      next
    }
    cur && /^[ \t]*version[ \t]*=/ { v = $0; sub(/^[^=]*=/, "", v); ver[cur] = unq(v) }
    cur && /^[ \t]*backend[ \t]*=/ { v = $0; sub(/^[^=]*=/, "", v); be[cur] = unq(v) }
    END { for (x = 1; x <= n; x++) print name[x] tab ver[x] tab be[x] tab plats[x] }' "$1"
}

# The platforms the CI runs mise on: "platform<TAB>runner<TAB>file" per runner, from the
# GitHub workflows and the Azure pipeline below; "unknown" where the file does not tell.
ci_platforms() {  # PROJECT
  {
    ci_github_platforms "$1"
    ci_azure_platforms "$1"
  } | LC_ALL=C sort -u
}

# GitHub: the runs-on of each workflow that uses jdx/mise-action. For an expression such as
# ${{ matrix.os }} these are the values the file gives the key: "os: NAME", alone or as a
# list item, or "os: [NAME, NAME]". Without any the expression stays unknown.
ci_github_platforms() {  # PROJECT
  for cp_wf in "$1"/.github/workflows/*.yml "$1"/.github/workflows/*.yaml; do
    [ -f "$cp_wf" ] || continue
    grep -q 'jdx/mise-action' "$cp_wf" || continue
    awk -v wf="${cp_wf#"$1"/}" -v tab="$TAB" '
      function unquoted(s) {
        gsub(/^[ \t]+|[ \t]+$/, "", s); gsub(/^["\047]|["\047]$/, "", s)
        return s
      }
      function report(v,    p) {
        if (v == "") v = "-"
        p = "unknown"
        if (v ~ /^ubuntu-.*-arm$/) p = "linux-arm64"
        else if (v ~ /^ubuntu-[a-z0-9.]+$/) p = "linux-x64"
        else if (v == "macos-13" || v ~ /^macos-[a-z0-9.]+-(intel|large)$/) p = "macos-x64"
        else if (v ~ /^macos-[a-z0-9.-]+$/) p = "macos-arm64"
        else if (v ~ /^windows-.*-arm$/) p = "windows-arm64"
        else if (v ~ /^windows-[a-z0-9.-]+$/) p = "windows-x64"
        print p tab v tab wf
      }
      { sub(/\r$/, "") }
      match($0, /^[ \t]*(-[ \t]+)?[A-Za-z0-9_-]+:[ \t]+/) {
        key = substr($0, 1, RLENGTH); value = substr($0, RLENGTH + 1)
        gsub(/^[ \t]*(-[ \t]+)?|:[ \t]+$/, "", key); sub(/[ \t]+#.*$/, "", value)
        if (key == "runs-on") { runners[++n] = unquoted(value); next }
        if (value ~ /^\[.*\]$/) value = substr(value, 2, length(value) - 2)
        if (value != "" && value !~ /^#/) values[key] = values[key] "," value
        next
      }
      /^[ \t]*runs-on:/ { runners[++n] = "" }
      END {
        for (i = 1; i <= n; i++) {
          key = runners[i]
          if (key ~ /^[$][{][{] *matrix[.][A-Za-z0-9_-]+ *[}][}]$/) {
            gsub(/^[$][{][{] *matrix[.]| *[}][}]$/, "", key)
            count = split(substr(values[key], 2), names, ",")
            for (j = 1; j <= count; j++) report(unquoted(names[j]))
            if (count) continue
          }
          report(runners[i])
        }
      }' "$cp_wf"
  done
}

# Azure Pipelines: the pools of azure-pipelines.yml when it installs with mise. A
# Microsoft-hosted image names its platform; a pool by name runs on the organization's
# own agents, whose platform the file does not tell (unknown, like no pool at all).
ci_azure_platforms() {  # PROJECT
  for ca_file in "$1"/azure-pipelines.yml "$1"/azure-pipelines.yaml; do
    [ -f "$ca_file" ] || continue
    grep -q 'mise install' "$ca_file" || continue
    awk -v wf="${ca_file#"$1"/}" -v tab="$TAB" '
      function value(s) {
        sub(/^[ \t]*[A-Za-z]+:[ \t]*/, "", s); sub(/[ \t]+#.*$/, "", s)
        gsub(/^["\047]|["\047]$/, "", s)
        return s
      }
      function indent(s) { match(s, /[^ \t]/); return RSTART }
      { sub(/\r$/, "") }
      /^[ \t]*(#.*)?$/ { next }
      inpool && indent($0) <= pool_indent { inpool = 0 }
      inpool && /^[ \t]*vmImage:/ {
        v = value($0); p = "unknown"
        if (v ~ /^ubuntu-/) p = "linux-x64"
        else if (v ~ /^windows-/) p = "windows-x64"
        print p tab "vmImage:" v tab wf; found = 1; next
      }
      inpool && /^[ \t]*name:/ { print "unknown" tab "pool:" value($0) tab wf; found = 1; next }
      /^[ \t]*pool:[ \t]*(#.*)?$/ { inpool = 1; pool_indent = indent($0); next }
      /^[ \t]*pool:/ { print "unknown" tab "pool:" value($0) tab wf; found = 1; next }
      END { if (!found) print "unknown" tab "-" tab wf }' "$ca_file"
  done
}

lock_check() {
  [ $# -eq 1 ] || usage
  P=$1
  [ -d "$P" ] || die "project not found: $P"
  if [ ! -f "$P/mise.toml" ]; then
    printf 'mise\tnone\n'
    return 0
  fi
  setup_work
  if lock_platforms "$P/mise.toml" > "$WORK/platforms"; then
    printf 'platforms\t%s\n' "$(awk 'NR > 1 { printf "," } { printf "%s", $0 }' "$WORK/platforms")"
  else
    printf 'platforms\tmissing\n'
  fi
  ci_platforms "$P" > "$WORK/ci"
  if [ -s "$WORK/ci" ]; then
    awk -v tab="$TAB" '{ print "ci" tab $0 }' "$WORK/ci"
  else
    printf 'ci\tnone\n'
  fi
  [ -s "$WORK/platforms" ] || return 0
  if [ ! -f "$P/mise.lock" ]; then
    printf 'lockfile\tmissing\n'
    return 0
  fi
  lock_entries "$P/mise.lock" > "$WORK/entries"
  mise_signals "$P/mise.toml" mise.toml | cut -f1 | sed 's/^tool://' | LC_ALL=C sort -u > "$WORK/tools"
  awk -F "$TAB" -v OFS="$TAB" -v tab="$TAB" -v nourl=" $NO_URL_BACKENDS " \
    -v pf="$WORK/platforms" -v cf="$WORK/ci" -v tf="$WORK/tools" '
    BEGIN {
      while ((getline l < pf) > 0) plat[++np] = l
      while ((getline l < cf) > 0) { split(l, c, tab); ci[c[1]] = 1 }
      while ((getline l < tf) > 0) configured[l] = 1
    }
    {
      name = $1; ver = $2; be = $3; locked[name] = 1
      if (!(name in configured)) { print "tool", name, ver, "stale", "-"; next }
      # Without a backend field, a prefixed name is its own backend; a bare name counts
      # as one that needs URLs.
      if (be == "-" && index(name, ":")) be = name
      type = substr(be, 1, index(be, ":") - 1)
      qual = (type == "core") ? be : type
      if (type != "" && (index(nourl, " " type " ") || index(nourl, " " qual " "))) {
        print "tool", name, ver, "no-url", "-"; next
      }
      have = " " $4 " "; miss = ""; blocks = 0
      for (i = 1; i <= np; i++) {
        if (index(have, " " plat[i] " ")) continue
        miss = miss (miss == "" ? "" : ",") plat[i]
        if (plat[i] in ci) blocks = 1
      }
      if (miss == "") print "tool", name, ver, "complete", "-"
      else print "tool", name, ver, (blocks ? "ci-gap" : "gaps"), miss
    }
    END {
      for (t in configured) if (!(t in locked)) print "tool", t, "-", "unlocked", "-"
    }' "$WORK/entries" | LC_ALL=C sort -t "$TAB" -k2,2 -k3,3
}

# --- recipe-check ---------------------------------------------------------------

# The recipes every justfile has (MANIFEST § Module contract, standard recipe set); the
# validator compares the list with the MANIFEST and with every justfile of the template.
STANDARD_RECIPES='setup dev test lint format check build features-index bump-tools release-check'

# The justfile of PROJECT, under any name just accepts; status 1 without one.
justfile_of() {  # PROJECT
  for jo_file in "$1"/[jJ][uU][sS][tT][fF][iI][lL][eE] \
    "$1"/.[jJ][uU][sS][tT][fF][iI][lL][eE]; do
    if [ -f "$jo_file" ]; then
      printf '%s\n' "$jo_file"
      return 0
    fi
  done
  return 1
}

# The path of FILE without links and .. in its folder, so one file has one name.
real_path() {  # FILE
  printf '%s/%s\n' "$(cd "$(dirname "$1")" && pwd -P)" "$(basename "$1")"
}

# FILE and the files it imports → $WORK/just.files, one path per line, an importing file
# before its imports. An import that is no file is left out, as just does for import?;
# one with a variable (x'$DIR/…', which the shell of the caller would expand) gets a note.
just_files() {  # FILE
  real_path "$1" > "$WORK/just.files"
  # The loop reads the list it extends: an import may import further files. Each file
  # stands there once, so a circle ends.
  while IFS= read -r jf_file; do
    sed -n "s/^import?\{0,1\}[[:space:]]\{1,\}x\{0,1\}[\"']\([^\"']*\)[\"'].*/\1/p" "$jf_file" \
      > "$WORK/just.imports"
    while IFS= read -r jf_import; do
      case $jf_import in
        /*) ;;
        '~/'*) jf_import=${HOME:-}/${jf_import#'~/'} ;;
        *) jf_import=$(dirname "$jf_file")/$jf_import ;;
      esac
      if [ ! -f "$jf_import" ]; then
        case $jf_import in
          *'$'*) printf 'template-sync: import with a variable not followed: %s\n' "$jf_import" >&2 ;;
        esac
        continue
      fi
      jf_import=$(real_path "$jf_import")
      grep -qxF -- "$jf_import" "$WORK/just.files" \
        || printf '%s\n' "$jf_import" >> "$WORK/just.files"
    done < "$WORK/just.imports"
  done < "$WORK/just.files"
}

# What FILE offers, imports included: "recipe<TAB>name" per recipe and alias, then
# "gate<TAB>name" per gate its recipe check reaches (see recipe-check in the header).
justfile_facts() {  # FILE
  just_files "$1"
  awk -v tab="$TAB" '
    # The next line of FILE in LINE, with the lines a backslash at its end continues;
    # 0 at the end of the file.
    function next_line(file,   more) {
      if ((getline LINE < file) <= 0) return 0
      sub(/\r$/, "", LINE)
      while (LINE ~ /\\$/ && LINE !~ /^[ \t]*#/ && (getline more < file) > 0) {
        sub(/\r$/, "", more)
        sub(/\\$/, " ", LINE)
        LINE = LINE more
      }
      return 1
    }

    # LINE with its strings resolved: a single word, such as a quoted path, loses only its
    # quotes; anything else is text, not a command, and goes.
    function without_strings(line,   out, content) {
      out = ""
      while (match(line, /"[^"]*"|\047[^\047]*\047/)) {
        content = substr(line, RSTART + 1, RLENGTH - 2)
        if (content ~ /[ \t#]/) content = ""
        out = out substr(line, 1, RSTART - 1) content
        line = substr(line, RSTART + RLENGTH)
      }
      return out line
    }

    # A line of a recipe as compared: without its prefix (@ and -), strings and comments,
    # just_executable() as just.
    function command(line) {
      sub(/^[ \t]*[@-]*/, "", line)
      line = without_strings(line)
      sub(/(^|[ \t])#.*$/, "", line)
      gsub(/[{][{][ \t]*just_executable\(\)[ \t]*[}][}]/, "just", line)
      return line
    }

    # Whether ATTRIBUTES, the line above a recipe, enable it only on some systems.
    function for_some_systems(attributes) {
      gsub(/"[^"]*"|\047[^\047]*\047/, "", attributes)
      return attributes ~ /[[, ](android|dragonfly|freebsd|linux|macos|netbsd|openbsd|unix|windows)[], ]/
    }

    # Starts recipe NAME of FILE with its dependencies DEPS and returns its name, or ""
    # when another file defined it before: the importing file comes first and wins. In one
    # file the last one wins, but the variants for single systems (VARIANT) add up.
    function define(name, file, deps, variant) {
      if ((name in owner) && owner[name] != file) return ""
      if ((name in owner) && variant) {
        calls[name] = calls[name] " " deps
        return name
      }
      owner[name] = file
      calls[name] = deps
      body[name] = ""
      return name
    }

    # Reads the recipes and aliases of FILE.
    function load(file,   head, name, colon, word, variant, systems) {
      name = ""
      variant = 0
      while (next_line(file)) {
        if (LINE == "" || LINE ~ /^[ \t]/) {
          if (name != "") body[name] = body[name] command(LINE) "\n"
          continue
        }
        name = ""
        if (LINE ~ /^\[/) {
          if (for_some_systems(LINE)) variant = 1
          continue
        }
        # Neither a string nor a comment may lend the header its colon.
        head = LINE
        gsub(/"[^"]*"|\047[^\047]*\047|`[^`]*`/, "", head)
        sub(/(^|[ \t])#.*$/, "", head)
        if (head == "") continue
        # The attributes belong to this line alone.
        systems = variant
        variant = 0
        if (head ~ /^alias[ \t]/) {
          sub(/:=/, " ", head)
          split(head, word, /[ \t]+/)
          define(word[2], file, word[3], systems)
          continue
        }
        colon = index(head, ":")
        # := is a variable or a setting.
        if (!colon || substr(head, colon + 1, 1) == "=") continue
        if (match(head, /^@?[A-Za-z_][A-Za-z0-9_-]*/)) {
          name = substr(head, 1, RLENGTH)
          sub(/^@/, "", name)
          name = define(name, file, substr(head, colon + 1), systems)
        }
      }
      close(file)
    }

    # Follows NAME: collects its lines in text and goes on with its dependencies and with
    # the recipes it calls through just, up to the end of each such command.
    function follow(name,   rest, names, word, n, i) {
      if (name in reached) return
      reached[name] = 1
      text = text body[name]
      names = calls[name]
      rest = body[name]
      while (match(rest, /(^|[^A-Za-z0-9_.\/-])just[ \t][^\n;&|]*/)) {
        names = names " " substr(rest, RSTART, RLENGTH)
        rest = substr(rest, RSTART + RLENGTH)
      }
      # Whole words only: license-check.log is a file, not the recipe.
      n = split(names, word, /[ \t()&]+/)
      for (i = 1; i <= n; i++) if (word[i] in owner) follow(word[i])
    }

    { load($0) }
    END {
      for (name in owner) print "recipe" tab name
      if ("check" in owner) follow("check")
      if (text ~ /scripts\/features-index[.]sh[ \t]+check([^A-Za-z0-9_-]|$)/)
        print "gate" tab "features-index"
      if (text ~ /scripts\/workflow-lint[.]sh/) print "gate" tab "workflow-lint"
      # A project may check its licenses with a tool of its own.
      if (("license-check" in reached) || text ~ /scripts\/license-check[.]sh/)
        print "gate" tab "license-check"
    }' "$WORK/just.files"
}

# The line <KIND> <NAME> <FOUND|missing> for the project, when the template has that fact.
report_fact() {  # KIND NAME FOUND
  grep -qxF -- "$1$TAB$2" "$WORK/template.facts" || return 0
  rf_state=missing
  if grep -qxF -- "$1$TAB$2" "$WORK/project.facts"; then rf_state=$3; fi
  printf '%s\t%s\t%s\n' "$1" "$2" "$rf_state"
}

recipe_check() {
  [ $# -eq 2 ] || usage
  TEMPLATE=$1 P=$2
  set_paths "$P"
  [ -f "$TEMPLATE/MANIFEST.md" ] || die "no MANIFEST.md in $TEMPLATE"
  [ -d "$P" ] || die "project not found: $P"
  setup_work
  # The justfile a render brings: that of the module, else that of the core.
  jc_template=$TEMPLATE/core/justfile
  if [ -f "$ANS_PATH" ]; then
    load_answers "$ANS_PATH" > "$WORK/values.tsv" || die "invalid answers file: $ANS_PATH"
    resolve_module
    if [ -f "$MODDIR/justfile" ]; then jc_template=$MODDIR/justfile; fi
  else
    printf 'template-sync: no answers file %s — checked without a module\n' "$ANS_PATH" >&2
  fi
  if ! jc_project=$(justfile_of "$P"); then
    printf 'justfile\tnone\n'
    return 0
  fi
  justfile_facts "$jc_template" > "$WORK/template.facts"
  justfile_facts "$jc_project" > "$WORK/project.facts"
  for jc_name in $STANDARD_RECIPES license-check; do
    report_fact recipe "$jc_name" present
  done
  for jc_name in features-index workflow-lint license-check; do
    report_fact gate "$jc_name" called
  done
}

# --- detect ---------------------------------------------------------------------

# Normalized PyPI name (lowercase, each run of -, _ and . as one -), shared by the
# readers and the declarations.
AWK_PYPI='function pypi(s) { s = tolower(s); gsub(/[-_.]+/, "-", s); return s }'

# Signals TEMPLATE declares → "kind<TAB>name<TAB>signal": of each MODULE.md the Signals:
# line (kind module) and the Not covered: line (kind workspace), the first of each, then
# the trigger column of the fragment catalog (characteristics have none).
declared_signals() {
  for ds_doc in "$TEMPLATE"/modules/*/MODULE.md; do
    [ -f "$ds_doc" ] || continue
    ds_name=${ds_doc%/MODULE.md}
    ds_name=${ds_name##*/}
    awk -v name="$ds_name" '
      /^[*]*(Signals|Not covered):/ {
        kind = /^[*]*Signals:/ ? "module" : "workspace"
        if (seen[kind]++) next
        s = substr($0, index($0, ":") + 1)
        sub(/^[* \t]+/, "", s)
        j = index(s, " — ")
        if (!j) j = index(s, " – ")
        if (j) s = substr(s, 1, j - 1)
        gsub(/^[ \t]+|[ \t]+$/, "", s)
        if (s == "(none)" || s == "none") next
        n = split(s, parts, ",")
        for (i = 1; i <= n; i++) {
          p = parts[i]; gsub(/[ \t`]/, "", p)
          if (p != "") print kind "\t" name "\t" p
        }
      }' "$ds_doc"
  done
  awk '
    /^## / { insec = ($0 ~ /^## Catalog[ \t]*$/); next }
    insec && /^\|[ \t]*`[a-z0-9-]+`[ \t]*\|/ {
      n = split($0, c, "|")
      name = c[2]; gsub(/[ \t`]/, "", name)
      trig = c[n - 1]
      if (index(trig, "*characteristic:*")) next
      while (match(trig, /`[^`]+`/)) {
        print "fragment\t" name "\t" substr(trig, RSTART + 1, RLENGTH - 2)
        trig = substr(trig, RSTART + RLENGTH)
      }
    }' "$TEMPLATE/modules/standards/README.md"
}

# Declarations on stdin with a known type each; PyPI names normalized.
typed_declarations() {
  awk -F "$TAB" -v types=" $SIGNAL_TYPES " "$AWK_PYPI"'
    {
      t = $3; sub(/:.*/, "", t); v = substr($3, length(t) + 2)
      if (!index($3, ":") || v == "" || !index(types, " " t " ")) {
        print "template-sync: " $1 " " $2 ": invalid signal \"" $3 "\"" | "cat 1>&2"
        bad = 1
        next
      }
      if (t == "pypi") v = pypi(v)
      print $1 "\t" $2 "\t" t ":" v
    }
    END { close("cat 1>&2"); exit bad }'
}

# package.json: the names in dependencies, devDependencies, peerDependencies and
# optionalDependencies, and the key workspaces. A small tokenizer, so minified JSON reads
# as well.
npm_signals() {  # FILE REL
  awk -v rel="$2" '
    { buf = buf $0 "\n" }
    END {
      deps["dependencies"] = 1; deps["devDependencies"] = 1
      deps["peerDependencies"] = 1; deps["optionalDependencies"] = 1
      n = length(buf); d = 0; i = 1
      while (i <= n) {
        c = substr(buf, i, 1)
        if (c == "\"") {
          s = ""; i++
          while (i <= n) {
            c = substr(buf, i, 1)
            if (c == "\\") { s = s substr(buf, i, 2); i += 2; continue }
            if (c == "\"") break
            s = s c; i++
          }
          if (obj[d] && want[d]) {
            key[d] = s; want[d] = 0
            if (d == 2 && (key[1] in deps)) print "npm:" s "\t" rel
            if (d == 1 && s == "workspaces") print "workspace:npm\t" rel
          }
        } else if (c == "{") { d++; obj[d] = 1; want[d] = 1 }
        else if (c == "[") { d++; obj[d] = 0 }
        else if (c == "}" || c == "]") { if (d > 0) d-- }
        else if (c == "," && obj[d]) want[d] = 1
        i++
      }
    }' "$1"
}

# pyproject.toml: PEP 508 names in dependencies of [project], in
# [project.optional-dependencies] and [dependency-groups], and the keys of the Poetry
# dependency tables (without python). Strings inside inline tables are not names. Then the
# workspace of uv, as a table or as a key of [tool.uv].
pyproject_signals() {  # FILE REL
  awk -v rel="$2" "$AWK_PYPI"'
    function emit(spec) {
      if (match(spec, /^[ \t]*[A-Za-z0-9][A-Za-z0-9._-]*/)) {
        spec = substr(spec, RSTART, RLENGTH); gsub(/[ \t]/, "", spec)
        print "pypi:" pypi(spec) "\t" rel
      }
    }
    # Counts inline-table braces in TEXT; 1 when the array closes there.
    function closes(text,   i, ch) {
      for (i = 1; i <= length(text); i++) {
        ch = substr(text, i, 1)
        if (ch == "{") brace++
        else if (ch == "}") brace--
        else if (ch == "]" && brace <= 0) return 1
      }
      return 0
    }
    # Names in one line of an array; 1 while the array goes on. emit() runs match()
    # itself, so the position of the string is kept before.
    function collect(line,   pre, h, at, len) {
      while (match(line, /"[^"]*"|\047[^\047]*\047/)) {
        at = RSTART; len = RLENGTH
        pre = substr(line, 1, at - 1)
        if ((h = index(pre, "#"))) return !closes(substr(pre, 1, h - 1))
        if (closes(pre)) return 0
        if (brace <= 0) emit(substr(line, at + 1, len - 2))
        line = substr(line, at + len)
      }
      sub(/#.*/, "", line)
      return !closes(line)
    }
    { sub(/\r$/, "") }
    inarr { inarr = collect($0); next }
    /^[ \t]*\[/ {
      t = $0; sub(/^[ \t]*\[+[ \t]*/, "", t); sub(/[ \t]*\].*$/, "", t); gsub(/["\047 ]/, "", t)
      tbl = t
      poetry = (tbl == "tool.poetry.dependencies" || tbl == "tool.poetry.dev-dependencies" \
        || tbl ~ /^tool\.poetry\.group\.[^.]+\.dependencies$/)
      if (tbl == "tool.uv.workspace") print "workspace:uv\t" rel
      next
    }
    /^[ \t]*#/ || !/=/ { next }
    {
      k = substr($0, 1, index($0, "=") - 1); gsub(/[ \t"\047]/, "", k)
      v = substr($0, index($0, "=") + 1)
      if (tbl == "tool.uv" && k ~ /^workspace(\.|$)/) print "workspace:uv\t" rel
      if (poetry) {
        if (k != "python") print "pypi:" pypi(k) "\t" rel
        next
      }
      if ((tbl == "project" && k == "dependencies") || tbl == "project.optional-dependencies" \
        || tbl == "dependency-groups") {
        if (sub(/^[ \t]*\[/, "", v)) { brace = 0; inarr = collect(v) }
      }
    }' "$1"
}

# requirements*.txt: one requirement per line; options (-r, -e …), URLs and paths are not
# names.
requirements_signals() {  # FILE REL
  awk -v rel="$2" "$AWK_PYPI"'
    { sub(/\r$/, ""); sub(/^#.*/, ""); sub(/[ \t]#.*/, "") }
    /^[ \t]*-/ { next }
    match($0, /^[ \t]*[A-Za-z0-9][A-Za-z0-9._-]*/) {
      name = substr($0, RSTART, RLENGTH); gsub(/[ \t]/, "", name)
      if (substr($0, RSTART + RLENGTH) ~ /^[:+]/) next
      print "pypi:" pypi(name) "\t" rel
    }' "$1"
}

# go.mod: required module paths, except // indirect; a path with a major-version suffix
# also counts without it.
gomod_signals() {  # FILE REL
  awk -v rel="$2" '
    function emit(p) {
      print "go:" p "\t" rel
      if (sub(/\/v[0-9]+$/, "", p)) print "go:" p "\t" rel
    }
    { sub(/\r$/, "") }
    inreq && /^[ \t]*\)/ { inreq = 0; next }
    inreq {
      if (index($0, "// indirect")) next
      sub(/\/\/.*/, "")
      if (NF >= 2) emit($1)
      next
    }
    /^[ \t]*require[ \t]*\(/ { inreq = 1; next }
    /^[ \t]*require[ \t]/ {
      if (index($0, "// indirect")) next
      sub(/\/\/.*/, "")
      if (NF >= 3) emit($2)
    }' "$1"
}

# mise.toml: the keys of [tools] and the names of [tools.NAME] tables.
mise_signals() {  # FILE REL
  awk -v rel="$2" '
    { sub(/\r$/, "") }
    /^[ \t]*\[/ {
      t = $0; sub(/^[ \t]*\[[ \t]*/, "", t); sub(/[ \t]*\].*$/, "", t)
      intools = (t == "tools")
      if (substr(t, 1, 6) == "tools.") {
        k = substr(t, 7); gsub(/["\047]/, "", k)
        print "tool:" k "\t" rel
      }
      next
    }
    intools && /=/ && !/^[ \t]*#/ {
      k = substr($0, 1, index($0, "=") - 1)
      gsub(/^[ \t]+|[ \t]+$/, "", k); gsub(/^["\047]|["\047]$/, "", k)
      if (k != "") print "tool:" k "\t" rel
    }' "$1"
}

# pnpm-workspace.yaml: a workspace only with the top-level key packages; without it the
# file holds settings.
pnpm_workspace_signals() {  # FILE REL
  if grep -q "^[\"']*packages[\"']*[[:space:]]*:" "$1"; then
    printf 'workspace:pnpm\t%s\n' "$2"
  fi
}

# Manifest signals of FILE, read as the project path REL.
manifest_signals() {  # FILE REL
  case ${2##*/} in
    package.json) npm_signals "$1" "$2" ;;
    pyproject.toml) pyproject_signals "$1" "$2" ;;
    requirements*.txt) requirements_signals "$1" "$2" ;;
    go.mod) gomod_signals "$1" "$2" ;;
    go.work) printf 'workspace:go\t%s\n' "$2" ;;
    pnpm-workspace.yaml) pnpm_workspace_signals "$1" "$2" ;;
    mise.toml | .mise.toml) mise_signals "$1" "$2" ;;
  esac
}

# Declared file globs that match a path of LIST → "file:GLOB<TAB>path". A glob without
# / matches the file name, one with / the whole path; * and ? as in sh, also across /.
file_signals() {  # LIST
  awk -F "$TAB" -v decl="$WORK/declared.tsv" '
    function re(g,   o, i, j, c, cls) {
      o = "^"
      for (i = 1; i <= length(g); i++) {
        c = substr(g, i, 1)
        if (c == "*") o = o ".*"
        else if (c == "?") o = o "."
        else if (c == "[" && (j = index(substr(g, i + 1), "]")) > 1) {
          cls = substr(g, i + 1, j - 1)
          if (substr(cls, 1, 1) == "!") cls = "^" substr(cls, 2)
          o = o "[" cls "]"; i += j
        } else if (index("\\^$.|+(){}[]", c)) o = o "\\" c
        else o = o c
      }
      return o "$"
    }
    FILENAME == decl {
      if ($3 ~ /^file:/) {
        g = substr($3, 6)
        if (!(g in rx)) { rx[g] = re(g); whole[g] = index(g, "/") > 0 }
      }
      next
    }
    {
      b = $0; sub(/.*\//, "", b)
      for (g in rx) if ((whole[g] ? $0 : b) ~ rx[g]) print "file:" g "\t" $0
    }' "$WORK/declared.tsv" "$1"
}

# Files of PROJECT: "worktree" = tracked plus untracked and not ignored, without deleted
# ones; "head" = the files of HEAD. The snapshot never counts.
file_list() {  # PROJECT worktree|head
  if [ "$2" = head ]; then
    git -C "$1" -c core.quotePath=false ls-tree -r --name-only HEAD
  else
    git -C "$1" -c core.quotePath=false ls-files --cached --others --exclude-standard \
      | LC_ALL=C sort -u > "$WORK/fl.all"
    git -C "$1" -c core.quotePath=false ls-files --deleted | LC_ALL=C sort -u > "$WORK/fl.del"
    LC_ALL=C comm -23 "$WORK/fl.all" "$WORK/fl.del"
  fi | awk -v snap="$SNAP_DIR/" 'index($0, snap) != 1'
}

# Signals of PROJECT in MODE (worktree or head) → "signal<TAB>path": manifest entries,
# then the declared file globs that match a path.
scan_signals() {  # PROJECT MODE
  file_list "$1" "$2" > "$WORK/files.$2"
  ss_names='package\.json|pnpm-workspace\.yaml|pyproject\.toml|requirements[^/]*\.txt'
  ss_names="$ss_names|go\.mod|go\.work|\.?mise\.toml"
  grep -E "(^|/)($ss_names)\$" "$WORK/files.$2" > "$WORK/manifests.$2" || true
  while IFS= read -r ss_rel; do
    if [ "$2" = head ]; then
      git -C "$1" show "HEAD:./$ss_rel" > "$WORK/blob" 2> /dev/null || continue
      manifest_signals "$WORK/blob" "$ss_rel"
    else
      [ -f "$1/$ss_rel" ] || continue
      manifest_signals "$1/$ss_rel" "$ss_rel"
    fi
  done < "$WORK/manifests.$2"
  file_signals "$WORK/files.$2"
}

# SIGNAL arguments → "signal<TAB>given"; a file signal names a planned path and is
# matched against the declared globs like a file of the project.
given_signals() {  # SIGNAL…
  : > "$WORK/given.files"
  for gs_sig in "$@"; do
    gs_type=${gs_sig%%:*}
    gs_val=${gs_sig#*:}
    case " $SIGNAL_TYPES " in
      *" $gs_type "*) ;;
      *) die "signal '$gs_sig': type must be one of: $SIGNAL_TYPES" ;;
    esac
    [ "$gs_type" != "$gs_sig" ] && [ -n "$gs_val" ] \
      || die "signal '$gs_sig' needs a value (type:value)"
    case $gs_type in
      file) printf '%s\n' "$gs_val" >> "$WORK/given.files" ;;
      pypi) printf 'pypi:%s\tgiven\n' "$gs_val" | awk -F "$TAB" "$AWK_PYPI"'
              { sub(/^pypi:/, "", $1); print "pypi:" pypi($1) "\t" $2 }' ;;
      workspace)
        case " $WORKSPACE_KINDS " in
          *" $gs_val "*) printf '%s\tgiven\n' "$gs_sig" ;;
          *) die "signal '$gs_sig': a workspace is one of: $WORKSPACE_KINDS" ;;
        esac
        ;;
      go)
        printf '%s\tgiven\n' "$gs_sig"
        case $gs_val in
          */v[0-9] | */v[0-9][0-9]) printf 'go:%s\tgiven\n' "${gs_val%/v*}" ;;
        esac
        ;;
      *) printf '%s\tgiven\n' "$gs_sig" ;;
    esac
  done
  file_signals "$WORK/given.files"
}

# Rules rows of the registry that decline a proposal → "module:NAME", "fragment:NAME"
# or "tool:NAME".
declined_rows() {
  [ -f "$REG_PATH" ] || return 0
  awk '
    /^#+[ \t]/ { insec = ($0 ~ /^## Rules[ \t]*$/); next }
    insec && /^\|/ {
      split($0, c, "|"); r = c[2]; gsub(/[ \t`]/, "", r)
      if (r ~ /^(module|fragment):[a-z0-9][a-z0-9-]*$/ ||
          r ~ /^tool:[A-Za-z0-9][A-Za-z0-9._-]*$/) print r
    }' "$REG_PATH"
}

# Tools TEMPLATE has a convention for → "tool:NAME" lines: [tools] of the core mise.toml
# and of each module's mise.part.toml, then every declared tool: signal.
known_tools() {
  for kt_toml in "$TEMPLATE/core/mise.toml" "$TEMPLATE"/modules/*/mise.part.toml; do
    [ -f "$kt_toml" ] || continue
    mise_signals "$kt_toml" template | cut -f1
  done
  awk -F "$TAB" '$3 ~ /^tool:/ { print $3 }' "$WORK/declared.tsv"
}

# Tools of $WORK/project.lst that TEMPLATE has no convention for, with their state. A
# name with a backend prefix (npm:…, cargo:…) installs a package, not a language, and
# never counts.
report_tools() {
  known_tools > "$WORK/known"
  awk -F "$TAB" -v known="$WORK/known" -v dec="$WORK/declined" '
    FILENAME == known { k[$1] = 1; next }
    FILENAME == dec { d[$1] = 1; next }
    substr($1, 1, 5) == "tool:" {
      n = substr($1, 6)
      if (n == "" || index(n, ":") || ($1 in k)) next
      if (!(n in cnt)) { first[n] = $2; names[++nn] = n }
      cnt[n]++
    }
    END {
      for (i = 1; i <= nn; i++) {
        n = names[i]
        more = (cnt[n] > 1) ? " +" (cnt[n] - 1) : ""
        st = (("tool:" n) in d) ? "declined" : "unknown"
        print "tool\t" n "\t" st "\ttool:" n " (" first[n] more ")"
      }
    }' "$WORK/known" "$WORK/declined" "$WORK/project.lst" | LC_ALL=C sort -t "$TAB" -k2,2
}

# Characteristic fragments of the catalog — no file shows them — with their state:
# covered by the slot or the module ($WORK/covered), declined by a Rules row
# ($WORK/declined), else open; then the characteristic as the catalog words it.
report_characteristics() {
  awk -v cov="$WORK/covered" -v dec="$WORK/declined" '
    FILENAME == cov { c[$1] = 1; next }
    FILENAME == dec { d[$1] = 1; next }
    /^## / { insec = ($0 ~ /^## Catalog[ \t]*$/); next }
    insec && /^\|[ \t]*`[a-z0-9-]+`[ \t]*\|/ {
      n = split($0, cell, "|")
      trig = cell[n - 1]
      at = index(trig, "*characteristic:*")
      if (!at) next
      name = cell[2]; gsub(/[ \t`]/, "", name)
      text = substr(trig, at + length("*characteristic:*"))
      gsub(/^[ \t]+|[ \t]+$/, "", text)
      if (name in c) state = "covered"
      else if (("fragment:" name) in d) state = "declined"
      else state = "open"
      print "characteristic\t" name "\t" state "\t" text
    }' "$WORK/covered" "$WORK/declined" "$TEMPLATE/modules/standards/README.md" \
    | LC_ALL=C sort -t "$TAB" -k2,2
}

# Hits of $WORK/project.tsv against $WORK/declared.tsv with their state; MODULE empty =
# no module check. Evidence per declared signal: first path (sorted) and how many more.
# A workspace is uncovered, whether the project has the module or not: the line also
# counts for one that is proposed. It is left out when the module is declined. It names
# every path, because what the module covers depends on the place.
report_hits() {  # MODULE
  LC_ALL=C sort -u "$WORK/project.tsv" > "$WORK/project.lst"
  awk -F "$TAB" -v module="$1" -v cov="$WORK/covered" -v dec="$WORK/declined" \
    -v decl="$WORK/declared.tsv" '
    # covered by the answers (module) or the slot (fragment), else declined or missing.
    function state(kind, name) {
      if (kind == "workspace") return "uncovered"
      if ((kind == "module") ? (name == module) : (name in covered)) return "covered"
      if ((kind ":" name) in declined) return "declined"
      return "missing"
    }
    FILENAME == cov { covered[$1] = 1; next }
    FILENAME == dec { declined[$1] = 1; next }
    FILENAME == decl {
      k = $1 "\t" $2
      if (!(k in seen)) { seen[k] = 1; keys[++nk] = k }
      sigs[k, ++ns[k]] = $3
      bysig[$3] = bysig[$3] "\n" k
      next
    }
    $1 in bysig {
      m = split(substr(bysig[$1], 2), ks, "\n")
      for (i = 1; i <= m; i++) {
        e = ks[i] SUBSEP $1
        if (!(e in cnt)) first[e] = $2
        cnt[e]++
        paths[e] = paths[e] (cnt[e] > 1 ? ", " : "") $2
      }
    }
    END {
      for (x = 1; x <= nk; x++) {
        k = keys[x]; split(k, kn, "\t")
        if (kn[1] == "module" && module == "") continue
        if (kn[1] == "workspace" && (("module:" kn[2]) in declined)) continue
        ev = ""
        for (j = 1; j <= ns[k]; j++) {
          e = k SUBSEP sigs[k, j]
          if (!(e in cnt)) continue
          more = (cnt[e] > 1) ? " +" (cnt[e] - 1) : ""
          where = (kn[1] == "workspace") ? paths[e] : first[e] more
          ev = ev (ev == "" ? "" : ", ") sigs[k, j] " (" where ")"
        }
        if (ev != "") print kn[1] "\t" kn[2] "\t" state(kn[1], kn[2]) "\t" ev
      }
    }' "$WORK/covered" "$WORK/declined" "$WORK/declared.tsv" "$WORK/project.lst" \
    | LC_ALL=C sort -t "$TAB" -k1,1r -k2,2
}

detect() {
  [ $# -ge 2 ] || usage
  TEMPLATE=$1 P=$2
  shift 2
  set_paths "$P"
  [ -f "$TEMPLATE/MANIFEST.md" ] || die "no MANIFEST.md in $TEMPLATE"
  [ -d "$P" ] || die "project not found: $P"
  [ "$CHANGED" -eq 0 ] || [ $# -eq 0 ] || die "--changed reads the project, it takes no signals"
  # Only a full run reads the whole project: characteristics are listed there alone.
  dt_full=0
  if [ "$CHANGED" -eq 0 ] && [ $# -eq 0 ]; then dt_full=1; fi
  setup_work
  declared_signals | typed_declarations > "$WORK/declared.tsv" \
    || die "invalid signal declarations in $TEMPLATE"

  if [ $# -gt 0 ]; then
    given_signals "$@" > "$WORK/project.tsv"
  else
    git -C "$P" rev-parse --git-dir > /dev/null 2>&1 || die "$P is not a git repository"
    scan_signals "$P" worktree > "$WORK/project.tsv"
    if [ "$CHANGED" -eq 1 ]; then
      if git -C "$P" rev-parse --verify -q HEAD > /dev/null; then
        scan_signals "$P" head > "$WORK/head.tsv"
      else
        : > "$WORK/head.tsv"
      fi
      awk -F "$TAB" -v old="$WORK/head.tsv" 'FILENAME == old { had[$1] = 1; next } !($1 in had)' \
        "$WORK/head.tsv" "$WORK/project.tsv" > "$WORK/added.tsv"
      mv "$WORK/added.tsv" "$WORK/project.tsv"
    fi
  fi

  dt_module=
  if [ -f "$ANS_PATH" ]; then
    load_answers "$ANS_PATH" > "$WORK/values.tsv" || die "invalid answers file: $ANS_PATH"
    dt_module=$(value_of MODULE) || die "answers: MODULE is missing"
  else
    printf 'template-sync: no answers file %s — module check skipped\n' "$ANS_PATH" >&2
  fi
  part_rows > "$WORK/parts.tsv"
  : > "$WORK/covered"
  dt_slot=$(part_target CODING-STANDARDS.part.md) || dt_slot=
  # A project without the file gets it with the slot: the merge offers it.
  dt_slot_state=intact
  if [ -n "$dt_slot" ] && [ -f "$P/$dt_slot" ]; then
    if slot_of "$P/$dt_slot" "$WORK/slot"; then
      sed -n 's/^[[:space:]]*<!--[[:space:]]*fragment:\([a-z0-9-]*\)[[:space:]]*-->[[:space:]]*$/\1/p' \
        "$WORK/slot" > "$WORK/covered"
    else
      dt_slot_state=$(slot_damage "$P/$dt_slot")
    fi
  fi
  # What the module of the answers declares comes with the render, marker or not — into
  # the slot.
  case $dt_module in
    '' | standards | *[!a-z0-9-]*) ;;
    *)
      MODDIR=$TEMPLATE/modules/$dt_module
      if [ "$dt_slot_state" = intact ] && [ -f "$MODDIR/MODULE.md" ]; then
        declared_fragments >> "$WORK/covered"
      fi
      ;;
  esac
  declined_rows > "$WORK/declined"
  if [ "$dt_full" -eq 1 ] && [ "$dt_slot_state" != intact ]; then
    printf 'slot\t%s\t%s\n' "$dt_slot" "$dt_slot_state"
  fi
  report_hits "$dt_module"
  if [ "$dt_full" -eq 1 ]; then report_characteristics; fi
  report_tools
}

# --- migrate: the document model before 2.0.0 → feature files ----------------------

# awk functions migrate and migrate-check share, so both read the old files alike. The
# caller runs awk with LC_ALL=C, calls mg_reset at the start of each old file and
# mg_kind for each of its lines in file order.
AWK_MIGRATE='
# The text a line is compared by: without CR, blanks at either end, one leading quote
# marker and the marker of a heading — a moved line may stand quoted or at another level.
function mg_norm(l) {
  sub(/\r$/, "", l)
  gsub(/^[ \t]+|[ \t]+$/, "", l)
  if (sub(/^>/, "", l)) sub(/^[ \t]+/, "", l)
  if (match(l, /^#+[ \t]+/)) l = substr(l, RLENGTH + 1)
  return l
}

function mg_reset() { mg_fence = 0; mg_index = 0; mg_h1 = 0 }

# The kind of line L (CR removed) of an old file; DOC is p for PROGRESS.md, a for
# PROGRESS-ARCHIVE.md. Structure: blank (also a rule), h1 (the first level-1 heading of
# the file), imark (a marker line of the FEATURE-INDEX block), imeta (its next-feature:
# and features: lines), sep (a table separator). Content: iline (an entry of the index),
# fence (a code fence line), head (a heading), row (a table row), text. zopen and zclose
# are the markers of a section zone, its name in mg_zname: whether the zone closes, and
# so becomes structure, the caller decides. mg_idx is 1 for every line of the index
# block. Inside a code fence every line but an empty one is text.
function mg_kind(l, doc,    t) {
  t = l
  gsub(/^[ \t]+|[ \t]+$/, "", t)
  mg_idx = 0
  if (mg_index) {
    mg_idx = 1
    if (index(t, "-->")) {
      mg_index = 0
      return (t == "-->" ? "imark" : "iline")
    }
    if (t == "") return "blank"
    if (t ~ /^(next-feature|features):/) return "imeta"
    return "iline"
  }
  if (!mg_fence && doc == "p" && t ~ /^<!--[ \t]*FEATURE-INDEX/) {
    mg_idx = 1
    mg_index = !index(t, "-->")
    return "imark"
  }
  if (t ~ /^(```|~~~)/) {
    mg_fence = !mg_fence
    return "fence"
  }
  if (t == "") return "blank"
  if (mg_fence) return "text"
  if (t ~ /^(---|\*\*\*|___)$/) return "blank"
  if (t ~ /^<!--[ \t]*\/?section:[a-z0-9][a-z0-9-]*[ \t]*-->$/) {
    mg_zname = t
    sub(/^<!--[ \t]*\/?section:/, "", mg_zname)
    sub(/[ \t]*-->$/, "", mg_zname)
    return (t ~ /^<!--[ \t]*\// ? "zclose" : "zopen")
  }
  if (l ~ /^#+ /) {
    if (l ~ /^# / && !mg_h1) {
      mg_h1 = 1
      return "h1"
    }
    return "head"
  }
  if (t ~ /^\|/) return (t ~ /^\|[-: |]+\|$/ ? "sep" : "row")
  return "text"
}

BEGIN {
  # An F-number: F-NNN, then a substep suffix of lower-case letters and digits, also
  # combined and in parts after a hyphen (F-012b, F-012b1, F-012b/c, F-012c-1, F-008-2e).
  mg_idre = "F-[0-9][0-9][0-9][0-9]*([a-z][a-z0-9]*|-[a-z0-9][a-z0-9]*)*(/[a-z][a-z0-9]*)*"
  # The status words of the old files and the token each names; a status line is read
  # against them in this order.
  mg_sn = split("in progress=IN-PROGRESS|in-progress=IN-PROGRESS|in arbeit=IN-PROGRESS|" \
    "done=DONE|erledigt=DONE|abgeschlossen=DONE|fertig=DONE|" \
    "dropped=DROPPED|gestrichen=DROPPED|verworfen=DROPPED|abgelehnt=DROPPED|" \
    "won\047t-fix=DROPPED|won’t-fix=DROPPED|wontfix=DROPPED|" \
    "superseded=SUPERSEDED|aufgegangen=SUPERSEDED|ersetzt=SUPERSEDED|merged=SUPERSEDED|" \
    "planned=PLANNED|geplant=PLANNED|backlog=BACKLOG", mg_sp, "|")
  for (mg_i = 1; mg_i <= mg_sn; mg_i++) {
    split(mg_sp[mg_i], mg_pair, "=")
    mg_sword[mg_i] = mg_pair[1]
    mg_stok[mg_i] = mg_pair[2]
  }
}

# The status at the start of text S, in any case: the token of a status word there,
# followed by the end, a blank or a punctuation mark — mg_sw is the word as written; "?"
# for any other first word, which mg_sw then holds; "" for an empty S.
function mg_status_lead(s,    l, i, n) {
  mg_sw = ""
  sub(/^[ \t]+/, "", s)
  if (s == "") return ""
  l = tolower(s)
  for (i = 1; i <= mg_sn; i++) {
    n = length(mg_sword[i])
    if (substr(l, 1, n) == mg_sword[i] && substr(l, n + 1, 1) !~ /[a-z0-9]/) {
      mg_sw = substr(s, 1, n)
      return mg_stok[i]
    }
  }
  mg_sw = s
  sub(/[] \t.,;:!?)].*$/, "", mg_sw)
  return (mg_sw == "" ? "" : "?")
}

# A bracket, round or square, at the start (AT lead) or the end (AT tail) of S: 1 with
# the bracket as written in mg_braw, its content in mg_bin and S without it in mg_brest,
# those two trimmed; 0 when there is none.
function mg_bracket(s, at) {
  if (at == "lead") {
    if (!match(s, /^[[(][^][()]*[])]/)) return 0
  } else if (!match(s, /[[(][^][()]*[])]$/)) return 0
  mg_braw = substr(s, RSTART, RLENGTH)
  mg_bin = substr(s, RSTART + 1, RLENGTH - 2)
  mg_brest = substr(s, 1, RSTART - 1) substr(s, RSTART + RLENGTH)
  gsub(/^[ \t]+|[ \t]+$/, "", mg_bin)
  gsub(/^[ \t]+|[ \t]+$/, "", mg_brest)
  return 1
}

# The status the content C of a bracket names: the token when C is a status word (a
# full stop or an exclamation mark after it allowed); "?" when C is an ambiguous word
# (geschlossen, closed, offen, open) in any case or a single other word in capitals;
# else "". mg_sw holds the word.
function mg_bracket_status(c,    t) {
  t = mg_status_lead(c)
  if (t != "" && t != "?" && substr(c, length(mg_sw) + 1) ~ /^[.!]?$/) return t
  mg_sw = c
  if (tolower(c) ~ /^(geschlossen|closed|offen|open)[.!]?$/) return "?"
  return (c ~ /^[A-Z][-A-Z]*$/ ? "?" : "")
}

# The F-number a heading text T starts with, after a status bracket in front of it, or
# "". mg_hlead holds the content of that bracket, mg_hpre the bracket as written, mg_hrest
# the text after the number and its separator.
function mg_head_id(t,    id, rest) {
  mg_hlead = ""
  mg_hpre = ""
  mg_hrest = ""
  if (mg_bracket(t, "lead") && mg_bracket_status(mg_bin) != "") {
    mg_hlead = mg_bin
    mg_hpre = mg_braw
    t = mg_brest
  }
  if (!match(t, "^" mg_idre)) return ""
  id = substr(t, 1, RLENGTH)
  rest = substr(t, RLENGTH + 1)
  if (rest != "" && rest !~ /^([ :.,-]|—|–)/) return ""
  # The form of an entry heading: a dash or a colon follows the number.
  mg_hform = (rest ~ /^[ \t]*(—|–|-|:)/)
  sub(/^[ \t]+/, "", rest)
  sub(/^(—|–|-|:)[ \t]*/, "", rest)
  mg_hrest = rest
  return id
}

# The number an F-number belongs to: F-012b1 → F-012, F-008-2e → F-008.
function mg_id_base(id,    s) {
  # sub, not match: a caller may still need RSTART and RLENGTH of its own match.
  s = id
  sub(/^F-[0-9]+/, "", s)
  return substr(id, 1, length(id) - length(s))
}

# The F-numbers anywhere in T: returns how many numbers they belong to; mg_bl lists
# those (F-013,F-020), mg_id1 is the first F-number as written.
function mg_ids(t,    id, b, seen) {
  mg_bl = ""
  mg_id1 = ""
  mg_nb = 0
  while (match(t, mg_idre)) {
    id = substr(t, RSTART, RLENGTH)
    t = substr(t, RSTART + RLENGTH)
    b = mg_id_base(id)
    if (mg_id1 == "") mg_id1 = id
    if (!(b in seen)) {
      seen[b] = 1
      mg_nb++
      mg_bl = mg_bl (mg_bl == "" ? "" : ",") b
    }
  }
  return mg_nb
}

# What a heading at level LVL with text T in the old file DOC (p, a) does, inside an
# F-entry at level ELEV of number EBASE (ELEV 0 outside every entry), INHEAD 1 while only
# the file title stood before it: stay — it stays in its entry, whatever number it names,
# or a level-1 heading in the head; entry — it starts the entry of mg_hid, the F-number at
# its start (mg_how start) or the only number it names (mg_how one); other — a block
# outside every entry. In the archive, whose sections may change their level, a deeper
# heading in the form of an entry (F-057 — …) of another number starts its entry too.
# mg_hnest is the number of another entry that a heading which stays would start outside
# an entry (by its start or its only number); mg_hcand lists the numbers of a heading
# that names several.
function mg_heading(lvl, t, elev, ebase, inhead, doc,    id) {
  mg_hid = ""
  mg_how = ""
  mg_hnest = ""
  mg_hcand = ""
  id = mg_head_id(t)
  if (elev && lvl > elev) {
    if (doc == "a" && id != "" && mg_hform && mg_id_base(id) != ebase) {
      mg_hid = id
      mg_how = "start"
      return "entry"
    }
    if (id == "" && mg_ids(t) == 1) id = mg_id1
    if (id != "" && mg_id_base(id) != ebase) mg_hnest = id
    return "stay"
  }
  if (id != "") {
    mg_hid = id
    mg_how = "start"
    return "entry"
  }
  if (inhead && lvl == 1) return "stay"
  if (mg_ids(t) == 1) {
    mg_hid = mg_id1
    mg_how = "one"
    return "entry"
  }
  if (mg_nb > 1) mg_hcand = mg_bl
  return "other"
}

# The F-number in the first cell of table row L, also set in bold, italics or as code
# (| **F-012** |), or "".
function mg_row_id(l,    c) {
  if (!match(l, "^[ \t]*[|][ \t]*[*_`]*" mg_idre "[*_`]*[ \t]*[|]")) return ""
  c = substr(l, RSTART, RLENGTH)
  gsub(/[|*_` \t]/, "", c)
  return c
}

# The last cell of table row L, trimmed.
function mg_last_cell(l,    n, c) {
  sub(/[ \t]+$/, "", l)
  sub(/\|$/, "", l)
  n = split(l, c, "|")
  gsub(/^[ \t]+|[ \t]+$/, "", c[n])
  return c[n]
}

function mg_is_date(s) { return s ~ /^[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]$/ }

# Whether heading text T names finished work: a word done, or one that starts with
# erledigt, abgeschlossen or fertig, in any case. A table of PROGRESS.md outside the
# F-entries is a Done table when it stands under such a heading or its first row with an
# F-number ends in a date.
function mg_done_head(t,    w, n, i) {
  n = split(tolower(t), w, /[^a-z]+/)
  for (i = 1; i <= n; i++)
    if (w[i] == "done" || w[i] ~ /^(erledigt|abgeschlossen|fertig)/) return 1
  return 0
}
'

# The proof behind migrate-check: every content line of PROJECT's PROGRESS.md and
# PROGRESS-ARCHIVE.md must stand in the files TARGETS lists (one path per line) as often
# as there, compared by mg_norm. Left out: structure (mg_kind), the header row of a table,
# closed zones, collection headings — headings without an F-number under which only
# structure and Done-table rows stand — and the ranges SKIP lists (lines
# <file><TAB><from><TAB><to>; an empty SKIP names no file). Lines: zone <file> <name>
# <from>-<to>, lost <file> <from>-<to> <first line> per run of lost lines, lost-lines
# <count>. Exit status 1 when a line is lost.
check_lines() {  # PROJECT TARGETS SKIP
  cl_arch=/dev/null
  [ -f "$1/PROGRESS-ARCHIVE.md" ] && cl_arch=$1/PROGRESS-ARCHIVE.md
  LC_ALL=C awk -v tlist="$2" -v skipf="$3" -v progf="$1/PROGRESS.md" "$AWK_MIGRATE"'
    function content(k) { return k ~ /^(iline|fence|head|row|drow|text)$/ }

    # A line for the listing: tabs become blanks, so the columns stay apart.
    function flat(s) {
      gsub(/\t/, " ", s)
      gsub(/^ +| +$/, "", s)
      return s
    }

    function skipped(i,    k) {
      for (k = 1; k <= ns; k++)
        if (s_f[k] == F[i] && N[i] >= s_a[k] && N[i] <= s_b[k]) return 1
      return 0
    }

    # Ends the run of lost lines, if one is open.
    function report() {
      if (!r_first) return
      printf "lost\t%s\t%d-%d\t%s\n", F[r_first], N[r_first], r_to, flat(L[r_first])
      r_first = 0
    }

    BEGIN {
      while ((getline f < tlist) > 0) {
        ln = 0; fm = 0
        while ((getline l < f) > 0) {
          # The header block of a feature file is written by migrate, never moved text.
          if (++ln == 1 && l ~ /^---\r?$/) {
            fm = 1
            continue
          }
          if (fm) {
            if (l ~ /^---\r?$/) fm = 0
            continue
          }
          l = mg_norm(l)
          if (l != "") have[l]++
        }
        close(f)
      }
      close(tlist)
      if (skipf != "") {
        while ((getline l < skipf) > 0) {
          split(l, s, "\t")
          ns++
          s_f[ns] = s[1]; s_a[ns] = s[2] + 0; s_b[ns] = s[3] + 0
        }
        close(skipf)
      }
    }

    FNR == 1 {
      file = (FILENAME == progf) ? "PROGRESS.md" : "PROGRESS-ARCHIVE.md"
      doc = (file == "PROGRESS.md") ? "p" : "a"
      mg_reset()
      zs = 0; elev = 0; head = ""; inhead = 1
    }

    {
      sub(/\r$/, "")
      n++
      L[n] = $0; F[n] = file; N[n] = FNR
      k = mg_kind($0, doc)
      if (k == "zopen") {
        zs = n; zname = mg_zname; k = "text"
      } else if (k == "zclose") {
        k = "text"
        if (zs && mg_zname == zname) {
          for (i = zs; i < n; i++) K[i] = "zone"
          k = "zone"
          nz++
          z_f[nz] = file; z_n[nz] = zname; z_a[nz] = N[zs]; z_b[nz] = FNR
          zs = 0
        }
      }
      # A header row has no F-number; one that has stays content.
      if (k == "sep" && n > 1 && F[n - 1] == file && K[n - 1] == "row" && mg_row_id(L[n - 1]) == "")
        K[n - 1] = "thead"
      # The F-entries, as migrate finds them (mg_heading).
      if (k == "head" || k == "h1") {
        match($0, /^#+ /)
        lvl = RLENGTH - 1
        head = substr($0, RLENGTH + 1)
        if (mg_heading(lvl, head, elev, ebase, inhead, doc) != "stay") {
          inhead = 0
          elev = (mg_hid != "") ? lvl : 0
          ebase = mg_id_base(mg_hid)
        }
      }
      if (k == "row" || k == "sep") {
        if (!(n > 1 && F[n - 1] == file && K[n - 1] ~ /^(row|thead|sep)$/)) {
          nt++
          t_head[nt] = head; t_out[nt] = (doc == "p" && !elev); t_seen[nt] = 0; t_date[nt] = 0
        }
        T[n] = nt
        if (k == "row" && !t_seen[nt] && mg_row_id($0) != "") {
          t_seen[nt] = 1
          t_date[nt] = mg_is_date(mg_last_cell($0))
        }
      }
      K[n] = k
    }

    END {
      for (i = 1; i <= n; i++)
        if (K[i] == "row" && t_out[T[i]] && (mg_done_head(t_head[T[i]]) || t_date[T[i]])) K[i] = "drow"
      # A collection heading: no F-number, below it only structure, Done rows and the
      # lines of the FEATURE-INDEX block, which migrate never counts to a section.
      for (i = 1; i <= n; i++) {
        if (K[i] != "head" || L[i] ~ /F-[0-9][0-9][0-9]/) continue
        coll = 1
        for (j = i + 1; j <= n && F[j] == F[i] && K[j] != "head" && K[j] != "h1"; j++)
          if (content(K[j]) && K[j] != "drow" && K[j] != "iline") {
            coll = 0
            break
          }
        if (coll) K[i] = "chead"
      }
      for (z = 1; z <= nz; z++) printf "zone\t%s\t%s\t%d-%d\n", z_f[z], z_n[z], z_a[z], z_b[z]
      lost = 0
      for (i = 1; i <= n; i++) {
        if (r_first && F[i] != F[r_first]) report()
        if (!content(K[i])) continue
        l = mg_norm(L[i])
        if (l == "") continue
        if (skipped(i)) {
          report()
          continue
        }
        if (have[l] > 0) {
          have[l]--
          report()
          continue
        }
        lost++
        if (!r_first) r_first = i
        r_to = N[i]
      }
      report()
      printf "lost-lines\t%d\n", lost
      exit (lost > 0)
    }
  ' "$1/PROGRESS.md" "$cl_arch"
}

# Dates from the git history of PROJECT's PROGRESS.md and PROGRESS-ARCHIVE.md: per
# number the day of the first commit that added a line naming it ("first"), and the day
# the FEATURE-INDEX line got its (DONE) ("done"). Lines: <first|done> <F-NNN> <date>.
# Nothing when PROJECT is no git repository.
migrate_git_dates() {  # PROJECT
  git -C "$1" rev-parse --is-inside-work-tree > /dev/null 2>&1 || return 0
  git -C "$1" log --reverse --format='@@date %as' -p --no-color --no-ext-diff \
    -- PROGRESS.md PROGRESS-ARCHIVE.md 2> /dev/null | awk '
    /^@@date / { day = $2; next }
    /^\+\+\+/ || !/^\+/ { next }
    /next-feature/ { next }
    {
      line = $0
      done_line = (line ~ /^\+[ \t-]*F-[0-9][0-9][0-9][0-9]*:?[ \t]/ && index(line, "(DONE)"))
      while (match(line, /F-[0-9][0-9][0-9][0-9]*/)) {
        id = substr(line, RSTART, RLENGTH)
        line = substr(line, RSTART + RLENGTH)
        if (!(id in first)) { first[id] = day; print "first\t" id "\t" day }
        if (done_line && !(id in done)) { done[id] = day; print "done\t" id "\t" day }
        if (done_line) done_line = 0
      }
    }'
}

migrate() {  # PROJECT OUT
  [ $# -eq 2 ] || usage
  mg_p=$1 mg_out=$2
  [ -f "$mg_p/PROGRESS.md" ] || die "no PROGRESS.md in $mg_p"
  check_out_dir "$mg_out"
  case $SECTIONS_OPT in
    *,*,*) ;;
    *) die "--sections needs three names: INTAKE,PLAN,HISTORY" ;;
  esac
  setup_work
  migrate_git_dates "$mg_p" > "$WORK/gitdates"
  mg_archive=/dev/null
  [ -f "$mg_p/PROGRESS-ARCHIVE.md" ] && mg_archive=$mg_p/PROGRESS-ARCHIVE.md
  mkdir -p "$mg_out/features"
  LC_ALL=C awk -v out="$mg_out/features" -v sections="$SECTIONS_OPT" \
    -v gitf="$WORK/gitdates" -v progf="$mg_p/PROGRESS.md" -v archf="$mg_archive" "$AWK_MIGRATE"'
    function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
    function num(id) { return substr(mg_id_base(id), 3) + 0 }

    # The last YYYY-MM-DD in S, or "".
    function last_date(s,    d) {
      d = ""
      while (match(s, /[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]/)) {
        d = substr(s, RSTART, RLENGTH)
        s = substr(s, RSTART + RLENGTH)
      }
      return d
    }

    # The text of heading T without its F-number, separator and recognized status
    # brackets; a bracket with an unknown word stays.
    function title_of(t) {
      if (mg_head_id(t) != "") {
        t = mg_hrest
        if (mg_hlead != "" && mg_bracket_status(mg_hlead) == "?") t = mg_hpre " " t
      }
      t = trim(t)
      if (mg_bracket(t, "tail") && mg_bracket_status(mg_bin) ~ /^[A-Z]/) t = mg_brest
      if (mg_bracket(t, "lead") && mg_bracket_status(mg_bin) ~ /^[A-Z]/) t = mg_brest
      return t
    }

    # The status a bracket in the heading of entry block B names — in front of its
    # F-number, or at the start or the end of the rest of its text: the token, "?" for an
    # unknown word, else "". mg_sw holds the word.
    function head_status(b,    t, r) {
      t = b_head[b]
      if (mg_head_id(t) != "") {
        if (mg_hlead != "") return mg_bracket_status(mg_hlead)
        t = mg_hrest
      }
      if (mg_bracket(t, "lead") && (r = mg_bracket_status(mg_bin)) != "") return r
      if (mg_bracket(t, "tail") && (r = mg_bracket_status(mg_bin)) != "") return r
      return ""
    }

    # Remembers an unknown status word W of number ID for its feature line.
    function unknown_status(id, w) {
      unk_n[id]++
      unk_w[id, unk_n[id]] = w
    }

    function new_block(kind, level, id, text) {
      nb++
      b_doc[nb] = doc; b_kind[nb] = kind; b_level[nb] = level
      b_id[nb] = id; b_base[nb] = (id == "" ? "" : mg_id_base(id)); b_head[nb] = text
      b_from[nb] = FNR; b_to[nb] = FNR; b_n[nb] = 0
      cur = nb
      if (kind == "entry") {
        known[b_base[nb]] = 1
        if (doc == "p") { pe_n[b_base[nb]]++; pe_b[b_base[nb], pe_n[b_base[nb]]] = nb }
        else { ae_n[b_base[nb]]++; ae_b[b_base[nb], ae_n[b_base[nb]]] = nb }
      }
    }

    # Adds the current line to the current block: its heading level HL (0 for none), its
    # kind (lk, from mg_kind), whether it stands inside a code fence, and its line number.
    # A header row becomes structure when its separator follows; a line inside an open
    # zone is remembered for its closing marker.
    function add_line(hl) {
      if (lk == "sep" && b_n[cur] && b_k[cur, b_n[cur]] == "row" && mg_row_id(b_line[cur, b_n[cur]]) == "")
        b_k[cur, b_n[cur]] = "thead"
      b_n[cur]++
      b_line[cur, b_n[cur]] = $0
      b_hl[cur, b_n[cur]] = hl
      b_k[cur, b_n[cur]] = lk
      b_infence[cur, b_n[cur]] = (mg_fence && lk != "fence")
      b_ln[cur, b_n[cur]] = FNR
      b_to[cur] = FNR
      if (zs) { zl_n++; zl_b[zl_n] = cur; zl_i[zl_n] = b_n[cur] }
    }

    # A heading stays in the current block or starts an entry or another block
    # (mg_heading). A number found inside it, a number of another entry and the numbers
    # of a heading that names several are kept for the listing.
    function heading(level, text,    act) {
      act = mg_heading(level, text, (b_kind[cur] == "entry" ? b_level[cur] : 0), b_base[cur],
        b_kind[cur] == "head", doc)
      if (mg_hnest != "") note("nested", mg_hnest, text)
      if (act == "stay") {
        add_line(level)
        return
      }
      if (act == "entry") {
        if (mg_how == "one") note("assigned", mg_hid, text)
        new_block("entry", level, mg_hid, text)
        return
      }
      new_block("other", level, "", text)
      b_cand[nb] = mg_hcand
    }

    # A line for the listing about the heading on the current line: KIND, file, line, ID
    # and the heading TEXT.
    function note(kind, id, text) {
      nn++
      n_line[nn] = kind "\t" (doc == "p" ? "PROGRESS.md" : "PROGRESS-ARCHIVE.md") "\t" FNR "\t" id "\t" text
    }

    # A row of the old Done table: | F-NNNx | description | date | — the closing bar
    # may be missing; a last cell that is no date belongs to the description.
    function done_row(line,    l, n, c, i, last, id, desc, d) {
      l = trim(line)
      sub(/[|][ \t]*$/, "", l)
      n = split(l, c, "|")
      id = mg_row_id(line)
      d = trim(c[n])
      last = n - 1
      if (!mg_is_date(d)) {
        d = ""
        last = n
      }
      desc = ""
      for (i = 3; i <= last; i++) desc = desc (desc == "" ? "" : " | ") trim(c[i])
      nd++
      d_id[nd] = id; d_desc[nd] = desc; d_date[nd] = d; d_raw[nd] = trim(line)
      known[mg_id_base(id)] = 1
    }

    # The Done tables (mg_done_head) of PROGRESS.md, in file order. Their rows leave the
    # block: a row with an F-number becomes a Done row of that number, one without is
    # marked for the listing (b_nodone).
    function done_tables(    b, i, e, j) {
      for (b = 1; b <= nb; b++) {
        if (b_doc[b] != "p" || b_kind[b] == "entry") continue
        for (i = 1; i <= b_n[b]; i = e + 1) {
          e = i
          if (b_k[b, i] !~ /^(row|thead|sep)$/) continue
          while (e < b_n[b] && b_k[b, e + 1] ~ /^(row|thead|sep)$/) e++
          if (!mg_done_head(b_head[b]) && !first_row_dated(b, i, e)) continue
          for (j = i; j <= e; j++) {
            if (b_k[b, j] != "row") continue
            b_k[b, j] = "drow"
            if (mg_row_id(b_line[b, j]) != "") done_row(b_line[b, j])
            else b_nodone[b, j] = 1
          }
        }
      }
    }

    # Whether the first row with an F-number between lines FROM and TO of block B ends in
    # a date.
    function first_row_dated(b, from, to,    j) {
      for (j = from; j <= to; j++)
        if (b_k[b, j] == "row" && mg_row_id(b_line[b, j]) != "") return mg_is_date(mg_last_cell(b_line[b, j]))
      return 0
    }

    # A line of the FEATURE-INDEX block. A substep line (F-012a …) only makes its number
    # known. The index status comes from a status bracket at the end of the line, else a
    # "(→ aufgegangen in F-…)" bracket there, else a status bracket at its start; the
    # bracket leaves the title, an unknown word in capitals is kept for the listing.
    function index_line(line,    raw, id, rest, st, w, t, at) {
      line = trim(line)
      if (line ~ /^next-feature:/) {
        if (match(line, /F-[0-9][0-9][0-9][0-9]*/)) ix_next = substr(line, RSTART, RLENGTH)
        return
      }
      raw = line
      sub(/^-[ \t]*/, "", line)
      if (!match(line, "^" mg_idre ":?[ \t]+")) return
      id = substr(line, 1, RLENGTH)
      sub(/:?[ \t]+$/, "", id)
      # The line as written, for the quote block of its number.
      ix_raw_n[mg_id_base(id)]++
      ix_raw[mg_id_base(id), ix_raw_n[mg_id_base(id)]] = raw
      if (id != mg_id_base(id)) {
        known[mg_id_base(id)] = 1
        ix_subn[mg_id_base(id)]++
        return
      }
      rest = trim(substr(line, RLENGTH + 1))
      st = ""
      w = ""
      if (mg_bracket(rest, "tail")) {
        t = mg_bracket_status(mg_bin)
        if (t == "?") unknown_status(id, mg_sw)
        else if (t != "") { st = t; w = mg_sw; rest = mg_brest }
      }
      if (st == "" && match(rest, /[ \t]*\([^()]*\)$/)) {
        t = substr(rest, RSTART, RLENGTH)
        at = RSTART
        if ((t ~ /\([ \t]*→/ || tolower(t) ~ /aufgegangen|merged|superseded|ersetzt/) && t ~ /F-[0-9][0-9][0-9]/) {
          st = "SUPERSEDED"
          w = match(tolower(t), /aufgegangen|merged|superseded|ersetzt/) ? substr(t, RSTART, RLENGTH) : "→"
          ix_sup[id] = ids_in(t)
          rest = trim(substr(rest, 1, at - 1))
        }
      }
      if (st == "" && mg_bracket(rest, "lead")) {
        t = mg_bracket_status(mg_bin)
        if (t == "?") unknown_status(id, mg_sw)
        else if (t != "") { st = t; w = mg_sw; rest = mg_brest }
      }
      ix_title[id] = rest
      ix_status[id] = st
      ix_word[id] = w
      known[id] = 1
    }

    # All F-numbers in S as "F-001, F-002".
    function ids_in(s,    r, id) {
      r = ""
      while (match(s, /F-[0-9][0-9][0-9][0-9]*/)) {
        id = substr(s, RSTART, RLENGTH)
        s = substr(s, RSTART + RLENGTH)
        r = r (r == "" ? "" : ", ") id
      }
      return r
    }

    # Whether block B has a line of content — what migrate-check would miss. Structure
    # (mg_kind), header rows, closed zones and Done-table rows do not count; a heading
    # that names several F-numbers does.
    function significant(b,    i) {
      if (b_cand[b] != "") return 1
      for (i = 1; i <= b_n[b]; i++)
        if (b_k[b, i] ~ /^(fence|head|row|text)$/ && mg_norm(b_line[b, i]) != "") return 1
      return 0
    }

    # Line I of block B, a heading moved by SHIFT levels (kept between 3 and 6).
    function shifted(b, i, shift,    l, n) {
      if (!b_hl[b, i]) return b_line[b, i]
      n = b_hl[b, i] + shift
      if (n < 3) n = 3
      if (n > 6) n = 6
      l = b_line[b, i]
      sub(/^#+/, "", l)
      return substr("######", 1, n) l
    }

    function slug(t,    s) {
      s = t
      gsub(/Ä/, "Ae", s); gsub(/Ö/, "Oe", s); gsub(/Ü/, "Ue", s)
      gsub(/ä/, "ae", s); gsub(/ö/, "oe", s); gsub(/ü/, "ue", s); gsub(/ß/, "ss", s)
      s = tolower(s)
      gsub(/[^a-z0-9]+/, "-", s)
      sub(/^-+/, "", s); sub(/-+$/, "", s)
      if (length(s) > 40) {
        s = substr(s, 1, 41)
        if (s ~ /-/) sub(/-[^-]*$/, "", s)
        else s = substr(s, 1, 40)
      }
      sub(/-+$/, "", s)
      return s == "" ? "feature" : s
    }

    function emit(line) { print line > path }
    function field(key, value) { emit(key ":" (value == "" ? "" : " " value)) }

    BEGIN {
      split(sections, sec, ",")
      while ((getline line < gitf) > 0) {
        split(line, g, "\t")
        if (g[1] == "first") git_first[g[2]] = g[3]
        else git_done[g[2]] = g[3]
      }
      close(gitf)
    }

    FNR == 1 {
      doc = (FILENAME == progf) ? "p" : "a"
      mg_reset()
      zs = 0
      new_block("head", 1, "", "")
    }

    {
      sub(/\r$/, "")
      lk = mg_kind($0, doc)
      if (mg_idx) {
        # The closing line of the block carries no entry it could read.
        if (lk != "imark" && !index($0, "-->")) index_line($0)
        next
      }
      # A zone becomes structure only once its closing marker follows.
      if (lk == "zopen") {
        lk = "text"; zs = 1; zname = mg_zname; zl_n = 0
      } else if (lk == "zclose") {
        lk = "text"
        if (zs && mg_zname == zname) {
          lk = "zone"
          add_line(0)
          zs = 0
          for (k = 1; k <= zl_n; k++) b_k[zl_b[k], zl_i[k]] = "zone"
          next
        }
      }
      if (lk == "head" || lk == "h1") {
        match($0, /^#+ /)
        heading(RLENGTH - 1, substr($0, RLENGTH + 1))
        next
      }
      add_line(0)
    }

    END {
      done_tables()

      # What could not be assigned, each with the F-entry before it in its file: blocks
      # with content outside every F-entry (the text before the first heading below the
      # title as the preamble; a heading that names several numbers with them as
      # candidates) and Done-table rows without an F-number.
      for (b = 1; b <= nb; b++) {
        if (b == 1 || b_doc[b] != b_doc[b - 1]) last = "-"
        if (b_kind[b] == "entry") {
          last = b_id[b]
          continue
        }
        file = (b_doc[b] == "p" ? "PROGRESS.md" : "PROGRESS-ARCHIVE.md")
        if (significant(b))
          printf "unassigned\t%s\t%d-%d\t%s\tfollows %s%s\n", file, b_from[b], b_to[b],
            (b_kind[b] == "head" ? "(preamble)" : b_head[b]), last,
            (b_cand[b] != "" ? "\tcandidates " b_cand[b] : "")
        for (i = 1; i <= b_n[b]; i++)
          if (b_nodone[b, i])
            printf "unassigned\t%s\t%d-%d\t(done row)\tfollows %s\n", file, b_ln[b, i], b_ln[b, i], last
      }
      # Headings assigned by the only number they name, and numbers of another entry in
      # a heading that stayed in its entry.
      for (i = 1; i <= nn; i++) print n_line[i]

      # The numbers, ascending.
      n = 0
      for (id in known) { n++; ord[n] = id }
      for (i = 2; i <= n; i++) {
        v = ord[i]
        for (j = i - 1; j >= 1 && num(ord[j]) > num(v); j--) ord[j + 1] = ord[j]
        ord[j + 1] = v
      }
      highest = 0
      defaulted = 0
      for (k = 1; k <= n; k++) {
        id = ord[k]
        if (num(id) > highest) highest = num(id)
        write_feature(id)
      }
      next_num = highest + 1
      if (ix_next != "" && num(ix_next) > next_num) next_num = num(ix_next)
      printf "type\tfeature\t%d\n", defaulted
      printf "next-feature\tF-%03d\n", next_num
    }

    function write_feature(id,    k, b, i, j, e, t, st, src, e_st, e_w, nh, sources, title, created, done, f, plan_from, d, prev, x, y) {
      # The explicit status of the entries: the status line of an open entry of the number
      # itself (before its first substep), else a status bracket in the heading of such an
      # entry or of an archive section of the number. The paragraph of a status line —
      # up to the next blank line, heading or code fence — leaves the intake for the quote
      # block.
      e_st = ""
      e_w = ""
      sq_n = 0
      for (k = 1; k <= pe_n[id]; k++) {
        b = pe_b[id, k]
        if (b_id[b] != id) continue
        e = substep_at(b, id)
        for (i = 1; i < e; i++) {
          if (b_infence[b, i] || !match(b_line[b, i], /^\*\*Status:?\*\*:?[ \t]*/)) continue
          t = mg_status_lead(substr(b_line[b, i], RLENGTH + 1))
          if (t == "") continue
          if (t == "?") unknown_status(id, mg_sw)
          else if (e_st == "") { e_st = t; e_w = mg_sw }
          i = take_paragraph(b, i, e)
        }
      }
      for (k = 1; k <= pe_n[id] + ae_n[id] && e_st == ""; k++) {
        b = (k <= pe_n[id]) ? pe_b[id, k] : ae_b[id, k - pe_n[id]]
        if (b_id[b] != id) continue
        t = head_status(b)
        if (t == "?") unknown_status(id, mg_sw)
        else if (t != "") { e_st = t; e_w = mg_sw }
      }

      # History items: archive sections newest first in the file → oldest first here,
      # then Done rows without an archive section of their own.
      nh = 0
      for (k = ae_n[id]; k >= 1; k--) {
        b = ae_b[id, k]; nh++
        h_kind[nh] = "a"; h_ref[nh] = b; h_date[nh] = last_date(b_head[b]); h_rank[nh] = rank(b_id[b], id)
      }
      for (k = 1; k <= nd; k++) {
        if (mg_id_base(d_id[k]) != id || archived(d_id[k])) continue
        nh++; h_kind[nh] = "d"; h_ref[nh] = k; h_date[nh] = d_date[k]; h_rank[nh] = rank(d_id[k], id)
      }
      # Undated items take the date before them, then a stable sort by date and, on the
      # same date, by rank.
      prev = ""
      for (i = 1; i <= nh; i++) { h_key[i] = (h_date[i] != "" ? h_date[i] : prev); prev = h_key[i]; h_pos[i] = i }
      for (i = 2; i <= nh; i++) {
        x = h_pos[i]
        for (j = i - 1; j >= 1 && later(h_pos[j], x); j--) h_pos[j + 1] = h_pos[j]
        h_pos[j + 1] = x
      }

      # The written dates of the number: its history items, its Done rows also with an
      # archive section, and lines like **Abgeschlossen:** <date> in its entries.
      wd_n = 0
      for (i = 1; i <= nh; i++) if (h_date[i] != "") wd[++wd_n] = h_date[i]
      for (k = 1; k <= nd; k++)
        if (mg_id_base(d_id[k]) == id && archived(d_id[k]) && d_date[k] != "") wd[++wd_n] = d_date[k]
      for (k = 1; k <= pe_n[id] + ae_n[id]; k++) {
        b = (k <= pe_n[id]) ? pe_b[id, k] : ae_b[id, k - pe_n[id]]
        for (i = 1; i <= b_n[b]; i++)
          if (!b_infence[b, i] && (d = done_line_date(b_line[b, i])) != "") wd[++wd_n] = d
      }

      # Status, and where it comes from: SUPERSEDED from the index; else the explicit
      # status of the entries, else of the index — a closing one stays, an open one
      # becomes IN-PROGRESS once there is history; else from the history, the substeps,
      # or BACKLOG.
      st = ""
      if (ix_status[id] == "SUPERSEDED") { st = "SUPERSEDED"; src = "index:" ix_word[id] }
      else if (e_st != "") { st = e_st; src = "entry:" e_w }
      else if (ix_status[id] != "") { st = ix_status[id]; src = "index:" ix_word[id] }
      if (st ~ /^(BACKLOG|PLANNED)$/ && nh > 0) { st = "IN-PROGRESS"; src = "history" }
      if (st == "" && nh > 0) { st = (pe_n[id] ? "IN-PROGRESS" : "DONE"); src = "history" }
      if (st == "" && has_substeps(id)) { st = "PLANNED"; src = "substeps" }
      if (st == "") { st = "BACKLOG"; src = "default" }
      if (pe_n[id] && ix_status[id] != "" && ix_status[id] != st && ix_status[id] != "PLANNED")
        printf "conflict\t%s\tindex %s\tentry %s\n", id, ix_status[id], st
      for (k = 1; k <= unk_n[id]; k++) printf "status\t%s\tunknown\t%s\n", id, unk_w[id, k]
      if (st == "SUPERSEDED" && ix_sup[id] == "") printf "missing\t%s\tsuperseded-by\n", id

      sources = ""
      if (id in ix_title) sources = "index"
      if (ix_subn[id]) sources = sources (sources == "" ? "" : ",") "index-substeps:" ix_subn[id]
      if (pe_n[id]) sources = sources (sources == "" ? "" : ",") "open"
      if (ae_n[id]) sources = sources (sources == "" ? "" : ",") "archive:" ae_n[id]
      for (k = 1; k <= nh; k++) if (h_kind[k] == "d") y++
      if (y) sources = sources (sources == "" ? "" : ",") "done-row:" y
      # Only index lines: there is no text to move.
      if (sources ~ /^(index|index-substeps:[0-9]+|index,index-substeps:[0-9]+)$/) printf "empty\t%s\n", id

      title = pick_title(id)

      # Dates: the written ones, then the git history of the old files.
      created = ""
      for (i = 1; i <= wd_n; i++) if (created == "" || wd[i] < created) created = wd[i]
      if (git_first[id] != "" && (created == "" || git_first[id] < created)) {
        created = git_first[id]; printf "date\t%s\tcreated\tgit\n", id
      }
      if (created == "") printf "missing\t%s\tcreated\n", id
      done = ""
      if (st == "DONE" || st == "DROPPED" || st == "SUPERSEDED") {
        for (i = 1; i <= wd_n; i++) if (wd[i] > done) done = wd[i]
        if (done == "" && st == "DONE" && git_done[id] != "") { done = git_done[id]; printf "date\t%s\tdone\tgit\n", id }
        if (done == "" && st == "DONE") printf "missing\t%s\tdone\n", id
      }

      f = id "-" slug(title) ".md"
      path = out "/" f
      printf "feature\t%s\t%s\tfeatures/%s\t%s\t%s\n", id, st, f, sources, src
      defaulted++

      emit("---")
      emit("id: " id)
      emit("title: " title)
      emit("type: feature")
      emit("status: " st)
      emit("size:")
      field("created", created)
      field("done", done)
      emit("depends-on:")
      field("superseded-by", st == "SUPERSEDED" ? ix_sup[id] : "")
      emit("---")
      emit("")
      emit("# " id " — " title)

      # The quote block: what the old files said about the number as a whole, word for
      # word — its index lines, its Done rows, the heading of an open entry that differs
      # from the H1 or whose title is listed, the status paragraphs; a line > between the
      # groups.
      q_n = 0
      q_group = ""
      for (k = 1; k <= ix_raw_n[id]; k++) quote("index", ix_raw[id, k])
      for (k = 1; k <= nd; k++) if (mg_id_base(d_id[k]) == id) quote("done", d_raw[k])
      for (k = 1; k <= pe_n[id]; k++) {
        b = pe_b[id, k]
        # A listed title is still to be reworded: its heading must survive the new H1.
        if (b_id[b] == id && (trim(b_head[b]) != id " — " title || title_faults(title) != ""))
          quote("head", b_head[b])
      }
      for (k = 1; k <= sq_n; k++)
        for (i = 1; i <= sq_len[k]; i++) quote("status" k, sq_line[k, i])
      if (q_n) {
        emit("")
        for (k = 1; k <= q_n; k++) emit(q_line[k])
      }

      # Intake: the open entries up to their first substep
      plan_n = 0
      intake = 0
      for (k = 1; k <= pe_n[id]; k++) {
        b = pe_b[id, k]
        if (b_id[b] != id) { plan_b[++plan_n] = b; plan_at[plan_n] = 0; continue }
        plan_from = substep_at(b, id)
        span_skip(b, 1, plan_from - 1)
        if (sp_first) {
          if (!intake) { emit(""); emit("## " sec[1]); intake = 1 }
          emit("")
          for (i = sp_first; i <= sp_last; i++) if (!b_skip[b, i]) emit(shifted(b, i, 2 - b_level[b]))
        }
        if (plan_from <= b_n[b]) { plan_b[++plan_n] = b; plan_at[plan_n] = plan_from }
      }
      if (!intake && !pe_n[id] && !nh) {
        emit(""); emit("## " sec[1]); emit("")
        emit("<!-- migrated: the old FEATURE-INDEX had only index lines for the number -->")
      }

      # Plan: the substeps still open
      if (plan_n) {
        emit(""); emit("## " sec[2])
        for (k = 1; k <= plan_n; k++) {
          b = plan_b[k]
          emit("")
          if (!plan_at[k]) {
            emit(substr("######", 1, 3) " " b_head[b])
            span_skip(b, 1, b_n[b])
          } else span_skip(b, plan_at[k], b_n[b])
          if (sp_first) {
            if (!plan_at[k]) emit("")
            # A substep that stood as its own entry keeps its children one level below it.
            for (i = sp_first; i <= sp_last; i++)
              if (!b_skip[b, i]) emit(shifted(b, i, (plan_at[k] ? 2 : 3) - b_level[b]))
          }
        }
      }

      # History: oldest first
      if (nh) {
        emit(""); emit("## " sec[3])
        for (k = 1; k <= nh; k++) {
          x = h_pos[k]
          emit("")
          if (h_kind[x] == "a") {
            b = h_ref[x]
            emit("### " b_head[b])
            span_skip(b, 1, b_n[b])
            if (sp_first) { emit(""); for (i = sp_first; i <= sp_last; i++) emit(shifted(b, i, 3 - b_level[b])) }
          } else {
            # The row itself stands in the quote block.
            y = h_ref[x]
            emit("### " d_id[y] (d_desc[y] != "" ? " — " d_desc[y] : "") (d_date[y] != "" ? " (" d_date[y] ")" : ""))
          }
        }
      }
      close(path)
      for (k = 1; k <= nh; k++) delete h_kind[k]
    }

    # Like span, between FROM and TO, skipping removed status lines.
    function span_skip(b, from, to,    i, l) {
      sp_first = 0; sp_last = 0
      for (i = from; i <= to; i++) {
        l = trim(b_line[b, i])
        if (b_skip[b, i] || l == "" || l == "---") continue
        if (!sp_first) sp_first = i
        sp_last = i
      }
    }

    function archived(id,    k) {
      for (k = 1; k <= ae_n[mg_id_base(id)]; k++) if (b_id[ae_b[mg_id_base(id), k]] == id) return 1
      return 0
    }

    function has_substeps(id,    k, b) {
      for (k = 1; k <= pe_n[id]; k++) {
        b = pe_b[id, k]
        if (b_id[b] != id || substep_at(b, id) <= b_n[b]) return 1
      }
      return 0
    }

    # The first line of block B that is the heading of a substep of ID (an F-number of
    # ID with a suffix), else the line after its end. A heading of another number stays
    # where it stands.
    function substep_at(b, id,    i, s) {
      for (i = 1; i <= b_n[b]; i++) {
        if (!b_hl[b, i]) continue
        s = mg_head_id(substr(b_line[b, i], b_hl[b, i] + 2))
        if (s != "" && s != id && mg_id_base(s) == id) return i
      }
      return b_n[b] + 1
    }

    # Whether line J of block B ends a status paragraph that started before it: a blank
    # line, a heading or a code fence.
    function ends_paragraph(b, j) {
      return trim(b_line[b, j]) == "" || b_hl[b, j] || b_k[b, j] == "fence"
    }

    # Moves the status paragraph that starts at line FROM of block B — before line TO —
    # from the intake into a new group of the quote block; returns its last line.
    function take_paragraph(b, from, to,    j) {
      sq_n++
      sq_len[sq_n] = 0
      for (j = from; j < to && (j == from || !ends_paragraph(b, j)); j++) {
        b_skip[b, j] = 1
        sq_line[sq_n, ++sq_len[sq_n]] = b_line[b, j]
      }
      return j - 1
    }

    # Adds line L of group G to the quote block of the feature being written; a line >
    # parts it from the group before.
    function quote(g, l) {
      if (q_n && g != q_group) q_line[++q_n] = ">"
      sub(/[ \t]+$/, "", l)
      q_line[++q_n] = (l == "" ? ">" : "> " l)
      q_group = g
    }

    # The order of a history item with F-number HID among the items of number ID with the
    # same date: substeps by their suffix, numbers in it compared as numbers, the entry
    # of the number itself last.
    function rank(hid, id,    s, r) {
      if (hid == id) return "~"
      s = substr(hid, length(mg_id_base(hid)) + 1)
      r = ""
      while (match(s, /[0-9]+/)) {
        r = r substr(s, 1, RSTART - 1) sprintf("%06d", substr(s, RSTART, RLENGTH) + 0)
        s = substr(s, RSTART + RLENGTH)
      }
      return r s
    }

    # Whether history item A comes after item B: a later date, or the same date and a
    # higher rank.
    function later(a, b) {
      return h_key[a] > h_key[b] || (h_key[a] == h_key[b] && h_rank[a] > h_rank[b])
    }

    # The date of a line **<word for done>:** <date>, such as **Abgeschlossen:**
    # 2026-03-04 — the bold label is a word for done alone, the date comes right after
    # it —, else "". A label like **Fertig bis:** gives none.
    function done_line_date(l,    w, rest) {
      if (!match(l, /^\*\*[^*]+\*\*/)) return ""
      w = substr(l, 3, RLENGTH - 4)
      rest = substr(l, RLENGTH + 1)
      sub(/:$/, "", w)
      if (mg_status_lead(w) != "DONE" || mg_sw != w) return ""
      sub(/^:?[ \t]*/, "", rest)
      return (match(rest, /^[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]/) ? substr(rest, 1, RLENGTH) : "")
    }

    # The number of characters of S, counted as features-index.sh counts them.
    function chars(s) {
      gsub(/[\200-\277]/, "", s)
      return length(s)
    }

    # Why title T breaks the title rule of features-index.sh — long (over 70 characters),
    # colon, hash, start (a YAML indicator first), status (a status token as the last
    # word) —, comma-separated; "" when it keeps the rule.
    function title_faults(t,    r, last) {
      r = ""
      if (chars(t) > 70) r = r ",long"
      if (index(t, ":")) r = r ",colon"
      if (index(t, "#")) r = r ",hash"
      if (t ~ /^[][?,{}&*!|>%@`-]/) r = r ",start"
      last = t
      sub(/.*[ \t]/, "", last)
      sub(/^[[(]+/, "", last)
      sub(/[])]+$/, "", last)
      if (last ~ /^(BACKLOG|PLANNED|IN-PROGRESS|DONE|DROPPED|SUPERSEDED)$/) r = r ",status"
      return substr(r, 2)
    }

    # The title text of entry block B: its heading without number, status brackets and a
    # date at the end.
    function block_title(b,    t) {
      t = title_of(b_head[b])
      sub(/[ \t]*\([^()]*[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9][^()]*\)$/, "", t)
      sub(/[ \t]*(—|–|-)[ \t]*(DONE[ \t]*)?[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/, "", t)
      return t
    }

    # The title of number ID: the shortest candidate that keeps the title rule, else the
    # shortest one, listed as title <F-NNN> <faults>. Candidates: the index line, the
    # heading of an open entry and of an archive section of the number itself. Without
    # any, the first of: the heading of its first open entry, of its oldest archive
    # section (both of a substep then), the description of a Done row of the number
    # itself; without these the number, listed as title <F-NNN> none.
    function pick_title(id,    c, n, k, t, best) {
      n = 0
      if (ix_title[id] != "") c[++n] = ix_title[id]
      for (k = 1; k <= pe_n[id]; k++)
        if (b_id[pe_b[id, k]] == id) {
          if ((t = block_title(pe_b[id, k])) != "") c[++n] = t
          break
        }
      for (k = 1; k <= ae_n[id]; k++)
        if (b_id[ae_b[id, k]] == id) {
          if ((t = block_title(ae_b[id, k])) != "") c[++n] = t
          break
        }
      if (!n && pe_n[id] && (t = block_title(pe_b[id, 1])) != "") c[++n] = t
      if (!n && ae_n[id] && (t = block_title(ae_b[id, ae_n[id]])) != "") c[++n] = t
      for (k = 1; k <= nd && !n; k++) if (d_id[k] == id && d_desc[k] != "") c[++n] = d_desc[k]
      if (!n) {
        printf "title\t%s\tnone\n", id
        return id
      }
      best = ""
      for (k = 1; k <= n; k++)
        if (title_faults(c[k]) == "" && (best == "" || chars(c[k]) < chars(best))) best = c[k]
      if (best != "") return best
      for (k = 1; k <= n; k++) if (best == "" || chars(c[k]) < chars(best)) best = c[k]
      printf "title\t%s\t%s\n", id, title_faults(best)
      return best
    }
  ' "$mg_p/PROGRESS.md" "$mg_archive" > "$WORK/listing"
  cat "$WORK/listing"
  # The proof of migrate-check over what was written; the unassigned lines above
  # already name their ranges.
  awk -F "$TAB" -v OFS="$TAB" '$1 == "unassigned" { split($3, r, "-"); print $2, r[1], r[2] }' \
    "$WORK/listing" > "$WORK/skip"
  for mg_f in "$mg_out"/features/F-*.md; do
    if [ -f "$mg_f" ]; then printf '%s\n' "$mg_f"; fi
  done > "$WORK/targets"
  check_lines "$mg_p" "$WORK/targets" "$WORK/skip" || [ $? -eq 1 ] || die "the check of the result failed"
  [ -f "$mg_p/REQUIREMENTS.md" ] && printf 'requirements\tREQUIREMENTS.md\n'
  if [ -n "$INDEX_OPT" ]; then
    mg_next=$(awk -F "$TAB" '$1 == "next-feature" { print $2 }' "$WORK/listing")
    grep -q '^next-feature:' "$INDEX_OPT" || die "no next-feature line in $INDEX_OPT"
    sed "s/^next-feature:.*/next-feature: $mg_next/" "$INDEX_OPT" > "$mg_out/features/INDEX.md"
    printf 'index\tfeatures/INDEX.md\n'
  fi
  return 0
}

# --- migrate-check: the proof that a migration kept every line -------------------------

migrate_check() {  # PROJECT OUT [FILE…]
  [ $# -ge 2 ] || usage
  mc_p=$1 mc_out=$2
  shift 2
  [ -f "$mc_p/PROGRESS.md" ] || die "no PROGRESS.md in $mc_p"
  [ -d "$mc_out/features" ] || die "no features folder in $mc_out"
  for mc_f in "$@"; do
    [ -f "$mc_f" ] || die "file not found: $mc_f"
  done
  setup_work
  for mc_f in "$mc_out"/features/F-*.md "$@"; do
    if [ -f "$mc_f" ]; then printf '%s\n' "$mc_f"; fi
  done > "$WORK/targets"
  mc_rc=0
  check_lines "$mc_p" "$WORK/targets" "" || mc_rc=$?
  [ "$mc_rc" -le 1 ] || die "the check failed"
  exit "$mc_rc"
}

# --- Claude Code settings and the auto memory folder ------------------------------------

# The user settings the kit may set (update-conventions global), each with its check.
SETTINGS_KEYS='autoMemoryEnabled cleanupPeriodDays'

settings_value_ok() {  # NAME VALUE
  case $1 in
    autoMemoryEnabled)
      case $2 in true | false) return 0 ;; esac
      ;;
    cleanupPeriodDays)
      case $2 in '' | 0* | *[!0-9]*) ;; *) return 0 ;; esac
      ;;
  esac
  return 1
}

# Reads the JSON file FILE, whose top level must be an object. MODE get prints
# "file valid" and per name in KEYS "key <name> <raw value|missing|duplicate>"; MODE set
# writes FILE with the NAME=value pairs of SETS into OUT — an existing top-level member
# gets the new value in place, a missing one is inserted first in the object with the
# indentation of the members — and prints "set <name> <replaced|added>". Everything else
# stays byte for byte. An invalid file prints "file invalid <reason>" and exits 4.
json_top() {  # FILE MODE KEYS SETS OUT
  awk -v mode="$2" -v keys="$3" -v sets="$4" -v out="$5" '
    function fail(why) { if (!bad) reason = why; bad = 1; return 0 }
    function skipws() { while (p <= N && index(" \t\r\n", substr(S, p, 1))) p++ }
    function str(   c, e) {
      if (substr(S, p, 1) != "\"") return fail("string expected at " p)
      p++
      while (p <= N) {
        c = substr(S, p, 1)
        if (c == "\"") { p++; return 1 }
        if (c == "\\") {
          e = substr(S, p + 1, 1)
          if (e == "u") {
            if (substr(S, p + 2, 4) !~ /^[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]$/)
              return fail("bad \\u escape at " p)
            p += 6
            continue
          }
          if (!index("\"\\/bfnrt", e) || e == "") return fail("bad escape at " p)
          p += 2
          continue
        }
        p++
      }
      return fail("unterminated string")
    }
    function num() {
      if (!match(substr(S, p), /^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][-+]?[0-9]+)?/))
        return fail("bad value at " p)
      p += RLENGTH
      return 1
    }
    function lit() {
      if (substr(S, p, 4) == "true" || substr(S, p, 4) == "null") { p += 4; return 1 }
      if (substr(S, p, 5) == "false") { p += 5; return 1 }
      return fail("bad value at " p)
    }
    function val(   c) {
      skipws()
      c = substr(S, p, 1)
      if (c == "{") return obj(0)
      if (c == "[") return arr()
      if (c == "\"") return str()
      if (c == "-" || index("0123456789", c)) return num()
      return lit()
    }
    function arr(   c) {
      p++
      skipws()
      if (substr(S, p, 1) == "]") { p++; return 1 }
      while (1) {
        if (!val()) return 0
        skipws()
        c = substr(S, p, 1)
        if (c == ",") { p++; continue }
        if (c == "]") { p++; return 1 }
        return fail("\",\" or \"]\" expected at " p)
      }
    }
    # top = 1 for the root object: its members are recorded (KS key start, VS/VE value).
    function obj(top,   c, ks, k, vs) {
      p++
      skipws()
      if (substr(S, p, 1) == "}") { if (top) CLOSE = p; p++; return 1 }
      while (1) {
        skipws()
        ks = p
        if (!str()) return 0
        k = substr(S, ks + 1, p - ks - 2)
        skipws()
        if (substr(S, p, 1) != ":") return fail("\":\" expected at " p)
        p++
        skipws()
        vs = p
        if (!val()) return 0
        if (top) {
          if (!FIRST) FIRST = ks
          if (k in VS) DUP[k] = 1
          VS[k] = vs; VE[k] = p
        }
        skipws()
        c = substr(S, p, 1)
        if (c == ",") { p++; continue }
        if (c == "}") { if (top) CLOSE = p; p++; return 1 }
        return fail("\",\" or \"}\" expected at " p)
      }
    }
    { S = S (NR > 1 ? "\n" : "") $0 }
    END {
      OFS = "\t"
      N = length(S); p = 1
      skipws()
      if (substr(S, p, 1) != "{") fail("the top level is not an object")
      else { OPEN = p; if (obj(1)) { skipws(); if (p <= N) fail("text after the object") } }
      if (bad) { print "file", "invalid", reason; exit 4 }
      if (mode == "get") {
        print "file", "valid"
        nk = split(keys, K, " ")
        for (i = 1; i <= nk; i++) {
          k = K[i]
          if (k in DUP) print "key", k, "duplicate"
          else if (k in VS) print "key", k, substr(S, VS[k], VE[k] - VS[k])
          else print "key", k, "missing"
        }
        exit 0
      }
      ns = split(sets, A, " ")
      for (i = 1; i <= ns; i++) {
        k = substr(A[i], 1, index(A[i], "=") - 1); NV[k] = substr(A[i], index(A[i], "=") + 1)
        if (k in DUP) { print "file", "invalid", "\"" k "\" appears twice"; exit 4 }
        if (k in VS) { nr++; R[nr] = k } else { na++; ADD[na] = k }
      }
      # Replace from the back, so earlier positions stay valid.
      for (i = 1; i <= nr; i++) for (j = i + 1; j <= nr; j++)
        if (VS[R[j]] > VS[R[i]]) { t = R[i]; R[i] = R[j]; R[j] = t }
      for (i = 1; i <= nr; i++) {
        k = R[i]
        S = substr(S, 1, VS[k] - 1) NV[k] substr(S, VE[k])
      }
      if (na && !FIRST) {
        # An empty object gets the members on lines of their own.
        ins = ""
        for (i = 1; i <= na; i++) ins = ins (i > 1 ? "," : "") "\n  \"" ADD[i] "\": " NV[ADD[i]]
        S = substr(S, 1, OPEN) ins "\n" substr(S, CLOSE)
      } else if (na) {
        pre = substr(S, OPEN + 1, FIRST - OPEN - 1)
        nl = 0
        for (i = 1; i <= length(pre); i++) if (substr(pre, i, 1) == "\n") nl = i
        ins = ""
        if (nl) {
          ind = substr(pre, nl + 1)
          for (i = 1; i <= na; i++) ins = ins "\n" ind "\"" ADD[i] "\": " NV[ADD[i]] ","
          S = substr(S, 1, OPEN) ins substr(S, OPEN + 1)
        } else {
          for (i = 1; i <= na; i++) ins = ins "\"" ADD[i] "\": " NV[ADD[i]] ", "
          S = substr(S, 1, FIRST - 1) ins substr(S, FIRST)
        }
      }
      printf "%s\n", S > out
      close(out)
      for (i = 1; i <= ns; i++) {
        k = substr(A[i], 1, index(A[i], "=") - 1)
        print "set", k, ((k in VS) ? "replaced" : "added")
      }
    }' "$1"
}

settings() {
  [ $# -eq 1 ] || usage
  ST_CONFIG=$1
  [ -d "$ST_CONFIG" ] || die "config folder not found: $ST_CONFIG"
  if [ ! -f "$ST_CONFIG/settings.json" ]; then
    printf 'file\tmissing\n'
    for st_key in $SETTINGS_KEYS; do printf 'key\t%s\tmissing\n' "$st_key"; done
    return 0
  fi
  json_top "$ST_CONFIG/settings.json" get "$SETTINGS_KEYS" '' '' || [ $? -eq 4 ]
}

set_settings() {
  [ $# -ge 3 ] || usage
  SS_CONFIG=$1 SS_OUT=$2
  shift 2
  [ -d "$SS_CONFIG" ] || die "config folder not found: $SS_CONFIG"
  check_out_dir "$SS_OUT"
  setup_work
  ss_sets=
  for ss_arg in "$@"; do
    case $ss_arg in
      *=*) ;;
      *) die "expected NAME=value, not '$ss_arg'" ;;
    esac
    ss_key=${ss_arg%%=*}
    ss_val=${ss_arg#*=}
    case " $SETTINGS_KEYS " in
      *" $ss_key "*) ;;
      *) die "$ss_key: not a setting the kit sets ($SETTINGS_KEYS)" ;;
    esac
    case " $ss_sets " in
      *" $ss_key="*) die "$ss_key: given twice" ;;
    esac
    settings_value_ok "$ss_key" "$ss_val" || die "$ss_key: invalid value '$ss_val'"
    ss_sets="$ss_sets $ss_arg"
  done
  ss_src=$SS_CONFIG/settings.json
  if [ ! -f "$ss_src" ]; then
    printf '{}\n' > "$WORK/settings.json"
    ss_src=$WORK/settings.json
  fi
  mkdir -p "$SS_OUT"
  json_top "$ss_src" set '' "$ss_sets" "$SS_OUT/settings.json" > "$WORK/listing" || {
    ss_why=$(cut -f3 "$WORK/listing")
    rm -f "$SS_OUT/settings.json"
    die "$SS_CONFIG/settings.json: not valid JSON ($ss_why) — nothing written"
  }
  cat "$WORK/listing"
  printf 'written\tsettings.json\n'
}

# A path as Claude Code names its project folder: every byte that is not an ASCII
# letter or digit becomes "-".
project_dir_name() {  # PATH
  printf '%s' "$1" | LC_ALL=C sed 's/[^A-Za-z0-9]/-/g'
}

# The string value of autoMemoryDirectory in the settings FILE, "~/" expanded; empty
# when the file lacks it. A value that is no plain absolute or ~/ path is skipped with a
# note, as Claude Code does not take it either.
memory_setting() {  # FILE
  [ -f "$1" ] || return 0
  ms_out=$(json_top "$1" get autoMemoryDirectory '' '') \
    || { printf 'template-sync: %s: not valid JSON, skipped\n' "$1" >&2; return 0; }
  ms_line=$(printf '%s\n' "$ms_out" | awk -F "$TAB" '$1 == "key" { print $3 }')
  case $ms_line in
    missing | '') return 0 ;;
    '"~/'*'"' | '"/'*'"') ;;
    *)
      printf 'template-sync: %s: autoMemoryDirectory %s is no absolute or ~/ path, skipped\n' \
        "$1" "$ms_line" >&2
      return 0
      ;;
  esac
  ms_val=${ms_line#\"}
  ms_val=${ms_val%\"}
  case $ms_val in
    *\\*)
      printf 'template-sync: %s: autoMemoryDirectory with an escape, skipped\n' "$1" >&2
      return 0
      ;;
    '~/'*) ms_val=$HOME/${ms_val#'~/'} ;;
  esac
  printf '%s\n' "$ms_val"
}

memory_line() {  # STAGE SCOPE DIR
  ml_state=absent
  if [ -d "$3" ]; then ml_state=present; fi
  printf '%s\t%s\t%s\t%s\n' "$1" "$ml_state" "$2" "$3"
}

# own, or shared when a transcript in the project folder FOLDER names a name twin: a
# working directory other than PATH and PATH2 that the name rule maps to the same folder
# ("my app" and "my.app"), so Claude Code shares it between both projects. Other paths
# a transcript names (a cd during the session) say nothing about the folder.
folder_scope() {  # FOLDER PATH PATH2
  grep -oh '"cwd":"[^"]*"' "$1"/*.jsonl 2> /dev/null | sort -u |
    LC_ALL=C awk -v name="${1##*/}" -v a="$2" -v b="$3" '
      {
        c = $0
        sub(/^"cwd":"/, "", c); sub(/"$/, "", c)
        if (c == a || c == b) next
        e = c
        gsub(/[^A-Za-z0-9]/, "-", e)
        if (e == name) twin = 1
      }
      END { print (twin ? "shared" : "own") }'
}

memory_dir() {
  [ $# -eq 2 ] || usage
  MD_CONFIG=$1 MD_P=$2
  [ -d "$MD_CONFIG" ] || die "config folder not found: $MD_CONFIG"
  [ -d "$MD_P" ] || die "project not found: $MD_P"
  # 2. autoMemoryDirectory: local before project before user settings. Set by the user,
  # it holds the memory of every project.
  for md_scope in own:"$MD_P/.claude/settings.local.json" own:"$MD_P/.claude/settings.json" \
    shared:"$MD_CONFIG/settings.json"; do
    md_dir=$(memory_setting "${md_scope#*:}")
    if [ -n "$md_dir" ]; then
      memory_line setting "${md_scope%%:*}" "$md_dir"
      return 0
    fi
  done
  # A folder name of one's own for every project of this config folder.
  if [ -n "${CLAUDE_CODE_PROJECT_DIR_NAME:-}" ]; then
    memory_line env shared "$MD_CONFIG/projects/$CLAUDE_CODE_PROJECT_DIR_NAME/memory"
    return 0
  fi
  # The repository the memory belongs to: worktrees share the one of the main checkout.
  md_common=$(git -C "$MD_P" rev-parse --git-common-dir 2> /dev/null) || md_common=
  case $md_common in
    .git | */.git) md_root=$(cd "$MD_P" && cd "$md_common/.." && pwd) ;;
    '') md_root=$(cd "$MD_P" && pwd) ;;
    *) md_root=$(git -C "$MD_P" rev-parse --show-toplevel) ;;
  esac
  md_phys=$(cd "$md_root" && pwd -P)
  # 3. The folder name derived from the path, as written and with symlinks resolved.
  for md_path in "$md_root" "$md_phys"; do
    md_name=$(project_dir_name "$md_path")
    if [ -d "$MD_CONFIG/projects/$md_name" ]; then
      memory_line name "$(folder_scope "$MD_CONFIG/projects/$md_name" "$md_root" "$md_phys")" \
        "$MD_CONFIG/projects/$md_name/memory"
      return 0
    fi
  done
  # 4. A folder whose transcripts name the path as their working directory (umlauts or
  # another path form give another name); several are listed for the skill to ask.
  md_found=0
  if [ -d "$MD_CONFIG/projects" ]; then
    for md_folder in "$MD_CONFIG/projects"/*/; do
      [ -d "$md_folder" ] || continue
      for md_path in "$md_root" "$md_phys"; do
        md_hit=$(grep -lF -e "\"cwd\":\"$md_path\"" -e "\"cwd\":\"$md_path/" \
          "$md_folder"*.jsonl 2> /dev/null | head -n 1) || md_hit=
        if [ -n "$md_hit" ]; then
          memory_line transcript "$(folder_scope "${md_folder%/}" "$md_root" "$md_phys")" \
            "${md_folder%/}/memory"
          md_found=1
          break
        fi
      done
    done
  fi
  if [ "$md_found" -eq 0 ]; then
    memory_line none own "$MD_CONFIG/projects/$(project_dir_name "$md_root")/memory"
  fi
  return 0
}

# --- host: the project's git host (MANIFEST § Hosts) --------------------------------

# Refuses a HOST value that is not exactly one name of HOSTS (an empty one too).
check_host() {  # VALUE
  one_of "$1" "$HOSTS" || die "answers: HOST must be one of: $HOSTS — not '$1'"
}

# --- dependency updates: the level of a project (MANIFEST § Answers, § Hosts) -------

# The levels HOST offers (HOST_UPDATES), space-separated, lowest first.
host_updates() {  # HOST
  for hu_entry in $HOST_UPDATES; do
    case $hu_entry in
      "$1":*)
        printf '%s\n' "${hu_entry#*:}" | tr ',' ' '
        return 0
        ;;
    esac
  done
  printf 'none\n'
}

# The level without a choice: all where HOST offers it, else none.
updates_default() {  # HOST
  if one_of all "$(host_updates "$1")"; then printf 'all\n'; else printf 'none\n'; fi
}

# The highest level HOST offers that is not above LEVEL (one of UPDATE_LEVELS).
updates_cap() {  # HOST LEVEL
  uc_offered=$(host_updates "$1")
  uc_best=none
  for uc_level in $UPDATE_LEVELS; do
    if one_of "$uc_level" "$uc_offered"; then uc_best=$uc_level; fi
    [ "$uc_level" != "$2" ] || break
  done
  printf '%s\n' "$uc_best"
}

# Refuses a DEPENDENCY_UPDATES value that is no level, or one HOST does not offer.
check_updates() {  # LEVEL HOST
  one_of "$1" "$UPDATE_LEVELS" ||
    die "answers: DEPENDENCY_UPDATES must be one of: $UPDATE_LEVELS — not '$1'"
  cu_offered=$(host_updates "$2")
  one_of "$1" "$cu_offered" ||
    die "answers: DEPENDENCY_UPDATES $1 is not offered on HOST $2 (offered: $cu_offered)"
}

# The kind of server a remote URL points to, and its host name: "KIND<TAB>NAME". Kinds:
# a name of HOSTS, a recognized host the kit does not support yet (gitlab, forgejo),
# other (any other server), local (a path or file:// URL). Only the host name
# leaves this function — never the user, a password or a token a URL may carry.
remote_kind() {  # URL
  rk_url=$1
  case $rk_url in
    file://*) printf 'local\t-\n'; return 0 ;;
    *://*)
      rk_name=${rk_url#*://}
      rk_name=${rk_name%%/*}
      ;;
    *:*)
      # scp form [user@]host:path — git reads it so only when no / precedes the colon.
      rk_name=${rk_url%%:*}
      case $rk_name in
        */* | '') printf 'local\t-\n'; return 0 ;;
      esac
      ;;
    *) printf 'local\t-\n'; return 0 ;;
  esac
  rk_name=${rk_name##*@}
  rk_name=${rk_name%%:*}
  rk_name=$(printf '%s' "$rk_name" | tr 'A-Z' 'a-z')
  case $rk_name in
    # A single letter is a Windows drive (C:\repo, C:/repo), not a server.
    ? | '') printf 'local\t-\n'; return 0 ;;
    # Only a plain host name is printed: a tab or line break in it would forge a line.
    *[!a-z0-9._-]*) printf 'other\t-\n'; return 0 ;;
    github.com | ssh.github.com) rk_kind=github ;;
    dev.azure.com | ssh.dev.azure.com | *.visualstudio.com) rk_kind=azure ;;
    gitlab.com) rk_kind=gitlab ;;
    codeberg.org) rk_kind=forgejo ;;
    *) rk_kind=other ;;
  esac
  printf '%s\t%s\n' "$rk_kind" "$rk_name"
}

# The host of PROJECT, for host and commit-email (set_paths and setup_work first). Sets
# HO_HOST (HOST of the answers, empty without), HO_REMOTE ("kind<TAB>name" of origin),
# HO_KIND, HO_SUGGEST (what the remote suggests: a supported host as itself, anything
# else git) and HO_SOURCE (answers, remote or none) with HO_EFFECTIVE, the host in effect.
resolve_host() {  # PROJECT
  # HOST from the answers; a missing file or key leaves it empty. A value that is not
  # exactly one name of HOSTS — also an empty one — is refused.
  HO_HOST=
  if [ -f "$ANS_PATH" ]; then
    load_answers "$ANS_PATH" > "$WORK/values.tsv" || die "answers are invalid: $ANS_PATH"
    if HO_HOST=$(value_of HOST); then
      check_host "$HO_HOST"
    else
      HO_HOST=
    fi
  fi
  # The remote: origin only; a project that is no git repository has none.
  rh_url=$(git -C "$1" remote get-url origin 2> /dev/null) || rh_url=
  if [ -n "$rh_url" ]; then
    HO_REMOTE=$(remote_kind "$rh_url")
  else
    HO_REMOTE="none$TAB-"
  fi
  HO_KIND=${HO_REMOTE%%"$TAB"*}
  case " $HOSTS " in
    *" $HO_KIND "*) HO_SUGGEST=$HO_KIND ;;
    *) HO_SUGGEST=git ;;
  esac
  if [ -n "$HO_HOST" ]; then
    HO_EFFECTIVE=$HO_HOST HO_SOURCE=answers
  elif [ "$HO_KIND" = none ]; then
    HO_EFFECTIVE=$HO_SUGGEST HO_SOURCE=none
  else
    HO_EFFECTIVE=$HO_SUGGEST HO_SOURCE=remote
  fi
}

host() {
  [ $# -eq 1 ] || usage
  [ -d "$1" ] || die "project not found: $1"
  set_paths "$1"
  setup_work
  resolve_host "$1"
  printf 'host\t%s\t%s\n' "$HO_EFFECTIVE" "$HO_SOURCE"
  printf 'remote\t%s\n' "$HO_REMOTE"
  # A recognized host that is no supported one yet (remote_kind names the recognized).
  case $HO_KIND in
    other | local | none) ;;
    "$HO_SUGGEST") ;;
    *) printf 'unsupported\t%s\n' "$HO_KIND" ;;
  esac
  if [ "$HO_KIND" = none ]; then
    ho_others=$(git -C "$1" remote 2> /dev/null | tr '\n' ',' | sed 's/,$//') || ho_others=
    [ -z "$ho_others" ] || printf 'no-origin\t%s\n' "$ho_others"
  fi
  if [ -n "$HO_HOST" ] && [ "$HO_HOST" != "$HO_SUGGEST" ]; then
    printf 'mismatch\t%s\t%s\n' "$HO_HOST" "$HO_KIND"
  fi
  return 0
}

# --- remote-check: may a project connect to this clone URL? -------------------------

# The refs of URL (git ls-remote), asked without any prompt, and what they say: the
# repository is empty, has refs, or could not be read and why. Prints neither the URL
# nor what git or ssh wrote — only the host name (remote_kind) and the outcome.
remote_check() {
  [ $# -eq 1 ] || usage
  rc_url=$1
  case $rc_url in
    '' | -*) die "remote-check: not a clone URL" ;;
  esac
  setup_work
  printf 'remote\t%s\n' "$(remote_kind "$rc_url")"
  # A password or token in the URL (scheme://user:secret@host) would be stored in
  # .git/config and shown in git's messages: refused before any contact. A user name
  # alone (https://<org>@dev.azure.com/…, git@<host>:…) is fine.
  case $rc_url in
    *://*)
      rc_auth=${rc_url#*://}
      rc_auth=${rc_auth%%/*}
      case $rc_auth in
        *:*@*) printf 'credentials\n'; return 0 ;;
      esac
      ;;
  esac
  # No prompt may wait for an answer: no password prompt over HTTPS, and ssh fails
  # instead of asking (unknown host key, passphrase) — unless the user set up their own
  # ssh command, which stays as it is. Only the usual transports, never ext:: or fd::.
  GIT_TERMINAL_PROMPT=0
  GIT_ALLOW_PROTOCOL=ssh:https:http:git:file
  export GIT_TERMINAL_PROMPT GIT_ALLOW_PROTOCOL
  if [ -z "${GIT_SSH_COMMAND:-}" ] && [ -z "${GIT_SSH:-}" ] \
    && ! git config --get core.sshCommand > /dev/null 2>&1; then
    GIT_SSH_COMMAND='ssh -o BatchMode=yes -o ConnectTimeout=20'
    export GIT_SSH_COMMAND
  fi
  rc_limit=${REMOTE_CHECK_SECONDS:-60}
  case $rc_limit in
    '' | *[!0-9]*) die "remote-check: REMOTE_CHECK_SECONDS must be a number of seconds" ;;
  esac
  # Azure writes TF401019 at once but keeps the connection open for minutes, and git
  # waits for it: git runs in the background and is stopped at TF401019 or after
  # rc_limit seconds, whichever comes first. With SIGKILL, because on SIGTERM git still
  # waits for its ssh; ls-remote leaves nothing to clean up, and ssh ends once its input
  # is closed.
  git ls-remote "$rc_url" > "$WORK/refs" 2> "$WORK/err" < /dev/null &
  rc_pid=$!
  rc_waited=0 rc_late=0
  while kill -0 "$rc_pid" 2> /dev/null; do
    if grep -q TF401019 "$WORK/err"; then
      kill -9 "$rc_pid" 2> /dev/null || true
      break
    fi
    if [ "$rc_waited" -ge "$rc_limit" ]; then
      kill -9 "$rc_pid" 2> /dev/null || true
      rc_late=1
      break
    fi
    sleep 1
    rc_waited=$((rc_waited + 1))
  done
  if wait "$rc_pid" 2> /dev/null; then
    if [ -s "$WORK/refs" ]; then
      printf 'reach\trefs\t%s\n' "$(wc -l < "$WORK/refs" | tr -d ' ')"
    else
      printf 'reach\tempty\n'
    fi
    return 0
  fi
  # Success and refs come from the exit status and stdout alone; stderr only names the
  # kind of failure (OpenSSH writes warnings there on success too). Azure answers
  # TF401019 both for a missing repository and for missing rights.
  if grep -Eqi 'TF401019|repository not found|does not appear to be a git repository' "$WORK/err"; then
    rc_state=not-found
  elif [ "$rc_late" -eq 1 ]; then
    rc_state=timeout
  elif grep -qi 'host key verification failed' "$WORK/err"; then
    rc_state=host-key
  elif grep -qi 'timed out' "$WORK/err"; then
    rc_state=timeout
  elif grep -Eqi 'permission denied|authentication failed|terminal prompts disabled|could not read (username|password)' "$WORK/err"; then
    rc_state=denied
  else
    rc_state=failed
  fi
  printf 'reach\t%s\n' "$rc_state"
}

# --- commit-email: the commit address of a project's host ---------------------------

# The personal config key of the commit address on HOST, without the CODING_KIT_ prefix.
email_key() {  # HOST
  printf 'EMAIL_%s' "$(printf '%s' "$1" | tr 'a-z' 'A-Z')"
}

# The address keys of all hosts, in the order of HOSTS.
email_keys() {
  for ek_host in $HOSTS; do printf ' %s' "$(email_key "$ek_host")"; done
}

# --- default-host: the host a new project starts on --------------------------------

default_host() {
  [ $# -eq 1 ] || usage
  setup_work
  : > "$WORK/env.tsv"
  if [ -f "$1" ]; then
    load_env "$1" > "$WORK/env.tsv" || die "personal config is invalid: $1"
  fi
  if dh_host=$(env_value DEFAULT_HOST) && [ -n "$dh_host" ]; then
    if one_of "$dh_host" "$HOSTS"; then
      printf 'default-host\t%s\tconfig\n' "$dh_host"
    else
      printf 'default-host\tgithub\tinvalid\t%s\n' "$dh_host"
    fi
  else
    printf 'default-host\tgithub\tnone\n'
  fi
}

# --- default-updates: the dependency update level a new project starts with ---------

default_updates() {
  [ $# -eq 2 ] || usage
  du_host=$2
  one_of "$du_host" "$HOSTS" || die "HOST must be one of: $HOSTS — not '$du_host'"
  setup_work
  : > "$WORK/env.tsv"
  if [ -f "$1" ]; then
    load_env "$1" > "$WORK/env.tsv" || die "personal config is invalid: $1"
  fi
  du_default=$(updates_default "$du_host")
  if ! du_want=$(env_value DEFAULT_UPDATES) || [ -z "$du_want" ]; then
    printf 'default-updates\t%s\tnone\n' "$du_default"
  elif ! one_of "$du_want" "$UPDATE_LEVELS"; then
    printf 'default-updates\t%s\tinvalid\t%s\n' "$du_default" "$du_want"
  elif one_of "$du_want" "$(host_updates "$du_host")"; then
    printf 'default-updates\t%s\tconfig\n' "$du_want"
  else
    printf 'default-updates\t%s\tunsupported\t%s\n' "$(updates_cap "$du_host" "$du_want")" \
      "$du_want"
  fi
}

# --- updates: the host and dependency update level of a project ------------------

updates() {
  [ $# -eq 1 ] || usage
  [ -d "$1" ] || die "project not found: $1"
  set_paths "$1"
  setup_work
  resolve_host "$1"
  # resolve_host leaves the values of the answers in values.tsv when there are answers.
  if [ -f "$ANS_PATH" ] && up_level=$(value_of DEPENDENCY_UPDATES) && [ -n "$up_level" ]; then
    up_source=answers
  else
    up_level=$(updates_default "$HO_EFFECTIVE")
    up_source=default
  fi
  check_updates "$up_level" "$HO_EFFECTIVE"
  printf 'host\t%s\t%s\n' "$HO_EFFECTIVE" "$HO_SOURCE"
  printf 'level\t%s\t%s\n' "$up_level" "$up_source"
}

# --- synced-folder: does a folder lie in the folder of a sync service? -------------

# Whether this runs on macOS.
on_macos() {
  [ "$(uname -s 2> /dev/null)" = Darwin ]
}

# PATH in the form both sides of the comparison take: \ as /, a leading /x/ of Git Bash
# as X:/, no / at the end; a drive path in lower case, as Windows ignores case there, and
# with SF_FOLD=1 every path, as macOS ignores case by default.
sync_form() {  # PATH
  printf '%s\n' "$1" | awk -v fold="$SF_FOLD" '{
    gsub(/\\/, "/")
    if ($0 ~ /^\/[A-Za-z](\/|$)/) $0 = substr($0, 2, 1) ":" substr($0, 3)
    while (length($0) > 1 && $0 ~ /\/$/ && $0 !~ /^[A-Za-z]:\/$/) $0 = substr($0, 1, length($0) - 1)
    if (fold || $0 ~ /^[A-Za-z]:/) $0 = tolower($0)
    print
  }'
}

# Whether $SF_WANT is ROOT or lies below it.
sync_inside() {  # ROOT
  si_root=$(sync_form "$1")
  case $SF_WANT in
    "$si_root" | "$si_root"/*) return 0 ;;
  esac
  return 1
}

# Sets SF_HIT to "SERVICE<tab>ROOT" when $SF_WANT lies in ROOT and nothing matched before.
# An empty ROOT, or one with a tab or line break, counts as no sync folder.
sync_check() {  # SERVICE ROOT
  [ -z "$SF_HIT" ] || return 0
  case $2 in
    '' | *"$TAB"* | *'
'*) return 0 ;;
  esac
  if sync_inside "$2"; then
    SF_HIT="$1$TAB$2"
  fi
}

# Whether macOS says that the folder DIR is in the cloud: isUbiquitousItem of Foundation,
# called through osascript. It does not tell which service syncs the folder. DIR comes as
# an argument, never inside the code. Only the answer true counts, so a missing or failing
# osascript means no.
mac_in_cloud() {  # DIR
  mac_answer=$(osascript -l JavaScript -e '
    ObjC.import("Foundation");
    function run(argv) {
      const url = $.NSURL.fileURLWithPath(argv[0]);
      return String($.NSFileManager.defaultManager.isUbiquitousItemAtURL(url));
    }
  ' "$1" 2> /dev/null) || return 1
  [ "$mac_answer" = true ]
}

synced_folder() {
  if [ -n "$CONFIG_OPT" ]; then
    [ $# -eq 0 ] || usage
    setup_work
    : > "$WORK/env.tsv"
    if [ -f "$CONFIG_OPT" ]; then
      load_env "$CONFIG_OPT" > "$WORK/env.tsv" || die "personal config is invalid: $CONFIG_OPT"
    fi
    if ! sf_path=$(env_value PROJECTS_DIR) || [ -z "$sf_path" ]; then
      echo none
      return 0
    fi
  else
    [ $# -eq 1 ] && [ -n "$1" ] || usage
    sf_path=$1
  fi
  case $sf_path in
    *"$TAB"* | *'
'*) die "the path holds a tab or line break" ;;
  esac
  # A hand-written config may start with ~ or $HOME, which the shell expands there.
  sf_home=${HOME:-}
  case $sf_path in
    '~' | '$HOME' | '${HOME}') sf_path=$sf_home ;;
    '~/'*) sf_path=$sf_home/${sf_path#'~/'} ;;
    '$HOME/'*) sf_path=$sf_home/${sf_path#'$HOME/'} ;;
    '${HOME}/'*) sf_path=$sf_home/${sf_path#'${HOME}/'} ;;
  esac
  SF_FOLD=0
  if on_macos; then
    SF_FOLD=1
  fi
  SF_WANT=$(sync_form "$sf_path")
  SF_HIT=
  sync_check onedrive "${OneDrive:-}"
  sync_check onedrive "${OneDriveConsumer:-}"
  sync_check onedrive "${OneDriveCommercial:-}"
  if [ -n "$sf_home" ] && [ -d "$sf_home/Dropbox" ]; then
    sync_check dropbox "$sf_home/Dropbox"
  fi
  if [ -n "$sf_home" ] && on_macos; then
    sync_check icloud "$sf_home/Library/Mobile Documents"
    sync_check cloudstorage "$sf_home/Library/CloudStorage"
    # macOS is asked about the folder itself, as the path below it may not exist yet.
    for sf_dir in "$sf_home/Desktop" "$sf_home/Documents"; do
      if sync_inside "$sf_dir" && mac_in_cloud "$sf_dir"; then
        sync_check desktop-documents "$sf_dir"
      fi
    done
  fi
  if [ -n "$SF_HIT" ]; then
    printf 'synced\t%s\n' "$SF_HIT"
  else
    echo local
  fi
}

# Before the keys per host the personal config had one address, always GitHub's.
LEGACY_EMAIL_KEY=GIT_NOREPLY_EMAIL

commit_email() {
  [ $# -eq 2 ] || usage
  CE_ENV=$1
  [ -d "$2" ] || die "project not found: $2"
  set_paths "$2"
  setup_work
  resolve_host "$2"
  : > "$WORK/env.tsv"
  if [ -f "$CE_ENV" ]; then
    load_env "$CE_ENV" > "$WORK/env.tsv" || die "personal config is invalid: $CE_ENV"
  fi
  # Only the key of this host counts — never the address of another one.
  ce_key=$(email_key "$HO_EFFECTIVE")
  if ce_addr=$(env_value "$ce_key") && [ -n "$ce_addr" ]; then
    ce_state=config
  elif [ "$HO_EFFECTIVE" = github ] && ce_addr=$(env_value "$LEGACY_EMAIL_KEY") \
    && [ -n "$ce_addr" ]; then
    ce_state=legacy ce_key=$LEGACY_EMAIL_KEY
  else
    ce_state=missing ce_addr=-
  fi
  # Only plain addresses pass: a skill puts the value into a shell command.
  if [ "$ce_state" != missing ] && ! printf '%s\n' "$ce_addr" \
    | grep -Eqx '[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}'; then
    ce_state=invalid
  fi
  printf 'host\t%s\t%s\n' "$HO_EFFECTIVE" "$HO_SOURCE"
  printf 'email\t%s\tCODING_KIT_%s\t%s\n' "$ce_state" "$ce_key" "$ce_addr"
  return 0
}

# --- mise-check: do the mise shims reach this shell? --------------------------------

# Whether this runs on Windows: Git Bash, MSYS2 or Cygwin.
on_windows() {
  case $(uname -s 2> /dev/null) in
    MINGW* | MSYS* | CYGWIN*) return 0 ;;
  esac
  return 1
}

# Where mise keeps its data: MISE_DATA_DIR, else the XDG data folder, else the default —
# on Windows %LOCALAPPDATA%\mise. On Windows the result is a POSIX path like those on
# PATH (cygpath), whichever form the variable had.
mise_data_dir() {
  if [ -n "${MISE_DATA_DIR:-}" ]; then
    md_dir=$MISE_DATA_DIR
  elif [ -n "${XDG_DATA_HOME:-}" ]; then
    md_dir=$XDG_DATA_HOME/mise
  elif on_windows; then
    md_dir=${LOCALAPPDATA:-$HOME/AppData/Local}/mise
  else
    md_dir=$HOME/.local/share/mise
  fi
  if on_windows; then
    md_dir=$(cygpath -u "$md_dir")
  fi
  printf '%s\n' "$md_dir"
}

# The position of DIR in the colon-separated LIST (1 for the first entry), or 0. Compared
# as Windows does: without case and without a slash at the end.
win_path_index() {  # LIST DIR
  WPI_LIST=$1 WPI_DIR=$2 awk 'BEGIN {
    want = tolower(ENVIRON["WPI_DIR"])
    sub(/\/+$/, "", want)
    n = split(ENVIRON["WPI_LIST"], dirs, ":")
    for (i = 1; i <= n; i++) {
      d = tolower(dirs[i])
      sub(/\/+$/, "", d)
      if (d != "" && d == want) {
        print i
        exit
      }
    }
    print 0
  }'
}

# Where mise keeps its shims. On Windows spelled as PATH has them, when PATH holds them in
# another case or with a slash at the end — Windows does not tell those apart.
mise_shims_dir() {
  msd_dir=$(mise_data_dir)/shims
  if on_windows; then
    msd_at=$(win_path_index "$PATH" "$msd_dir")
    if [ "$msd_at" -gt 0 ]; then
      msd_dir=$(printf '%s\n' "$PATH" | cut -d : -f "$msd_at")
    fi
  fi
  printf '%s\n' "$msd_dir"
}

# The user PATH of Windows — from the registry, variables expanded — as a colon-separated
# list of POSIX paths into MU_PATH (empty when there is none). Fails when PowerShell is
# missing or cannot read it. PowerShell writes to a pipe in the OEM code page unless told
# otherwise; UTF-8 keeps folders with letters such as ü comparable.
mise_user_path() {
  mu_raw=$(powershell.exe -NoProfile -NonInteractive -Command \
    "[Console]::OutputEncoding = [Text.Encoding]::UTF8;
    [Environment]::GetEnvironmentVariable('Path', 'User')" 2> /dev/null) || return 1
  mu_raw=$(printf '%s' "$mu_raw" | tr -d '\r')
  if [ -z "$mu_raw" ]; then
    MU_PATH=
    return 0
  fi
  MU_PATH=$(cygpath -u -p "$mu_raw") || return 1
}

# The activation line in startup file FILE: last (no command follows the last active
# one), present, commented (commented-out ones only) or absent.
mise_line_state() {  # FILE
  if [ ! -f "$1" ]; then
    echo absent
    return 0
  fi
  awk '
    { t = $0; sub(/^[ \t]+/, "", t) }
    t ~ /mise[ \t]+activate/ {
      if (substr(t, 1, 1) == "#") {
        commented = 1
      } else {
        active = 1
        after = 0
      }
      next
    }
    active && t != "" && substr(t, 1, 1) != "#" { after = 1 }
    END {
      if (active) print (after ? "present" : "last")
      else if (commented) print "commented"
      else print "absent"
    }' "$1"
}

# Whether DIR is one of the install directories of mise next to SHIMS. An activation
# without shims puts those of the current project first on PATH, with pinned versions.
mise_install_dir() {  # DIR SHIMS
  case $1 in
    "${2%/shims}/installs"/*) return 0 ;;
  esac
  return 1
}

# Prints a shadowed line per shim that a directory before SHIMS on PATH also holds; the
# install directories of mise itself do not count.
mise_shadowed() {  # SHIMS
  for ms_shim in "$1"/*; do
    [ -f "$ms_shim" ] || continue
    ms_tool=${ms_shim##*/}
    ms_ifs=$IFS
    IFS=:
    set -f
    for ms_dir in $PATH; do
      [ "$ms_dir" != "$1" ] || break
      if mise_install_dir "$ms_dir" "$1"; then
        continue
      fi
      if [ -n "$ms_dir" ] && [ -f "$ms_dir/$ms_tool" ] && [ -x "$ms_dir/$ms_tool" ]; then
        printf 'shadowed\t%s\t%s\n' "$ms_tool" "$ms_dir"
        break
      fi
    done
    set +f
    IFS=$ms_ifs
  done
}

# The shell of SHELL into MS_SHELL, its startup file into MS_RC and its activation line
# into MS_ADD (empty when not known).
mise_shell_setup() {
  MS_SHELL=${SHELL:-}
  MS_SHELL=${MS_SHELL##*/}
  MS_SHELL=${MS_SHELL%.exe}
  if on_windows; then
    # Programs on Windows take PATH from the Windows environment, not from a shell; the
    # shims go into the user PATH instead (see mise-check).
    MS_RC=
    MS_ADD=
    return 0
  fi
  case $MS_SHELL in
    zsh)
      MS_RC=${ZDOTDIR:-$HOME}/.zshrc
      MS_ADD='eval "$(mise activate zsh --shims)"'
      ;;
    bash)
      # Which startup file bash reads depends on the system and how it starts (login
      # shells on macOS read ~/.bash_profile, others ~/.bashrc), so only the line is
      # named; the docs point to the end of ~/.bashrc, loaded from ~/.bash_profile.
      MS_RC=
      MS_ADD='eval "$(mise activate bash --shims)"'
      ;;
    fish)
      MS_RC=
      MS_ADD='mise activate fish --shims | source'
      ;;
    *)
      MS_RC=
      MS_ADD=
      ;;
  esac
}

# The verdict on Windows, where the shims belong at the front of the user PATH; the
# system PATH comes before it, and Git Bash puts its own folders first. USER is the
# userpath state, AT the position of the shims in the user PATH (MU_PATH), SHADOWED the
# shadowed lines.
mise_windows_verdict() {  # USER AT ACTIVE SHADOWED
  case $1 in
    absent)
      echo offer-path
      return 0
      ;;
    unknown)
      echo manual
      return 0
      ;;
  esac
  if [ "$3" = no ]; then
    echo restart
    return 0
  fi
  # Moving the shims to the front helps only against a folder of the user PATH itself;
  # the folder is the last field of a shadowed line.
  mwv_verdict=manual
  mwv_ifs=$IFS
  IFS='
'
  set -f
  for mwv_line in $4; do
    mwv_at=$(win_path_index "$MU_PATH" "${mwv_line##*"$TAB"}")
    if [ "$mwv_at" -gt 0 ] && [ "$mwv_at" -lt "$2" ]; then
      mwv_verdict=offer-path
      break
    fi
  done
  set +f
  IFS=$mwv_ifs
  echo "$mwv_verdict"
}

# The comment set-mise writes above the activation line.
MISE_COMMENT='# mise: project-pinned tools via shims, last so they come before other tool managers.'

mise_check() {
  [ $# -eq 0 ] || usage
  mise_shell_setup
  mc_shell=$MS_SHELL mc_rc=$MS_RC mc_add=$MS_ADD
  printf 'shell\t%s\n' "${mc_shell:--}"
  if command -v mise > /dev/null 2>&1; then
    printf 'mise\tfound\n'
  else
    printf 'mise\tmissing\n'
  fi
  if [ -z "$mc_rc" ]; then
    printf 'rc\t-\t-\n'
    mc_line=-
  elif [ -f "$mc_rc" ]; then
    printf 'rc\t%s\texists\n' "$mc_rc"
    mc_line=$(mise_line_state "$mc_rc")
  else
    printf 'rc\t%s\tmissing\n' "$mc_rc"
    mc_line=absent
  fi
  printf 'line\t%s\n' "$mc_line"
  mc_shims=$(mise_shims_dir)
  case ":$PATH:" in
    *":$mc_shims:"*) mc_on=on-path ;;
    *) mc_on=off-path ;;
  esac
  printf 'shims\t%s\t%s\n' "$mc_shims" "$mc_on"
  mc_windows=no
  if on_windows; then
    mc_windows=yes
    mc_user_at=0
    if mise_user_path; then
      mc_user_at=$(win_path_index "$MU_PATH" "$mc_shims")
      if [ "$mc_user_at" -gt 0 ]; then
        mc_user=present
      else
        mc_user=absent
      fi
    else
      mc_user=unknown
    fi
    printf 'userpath\t%s\n' "$mc_user"
  fi
  if [ "$mc_on" = on-path ] || [ -n "${MISE_SHELL:-}" ]; then
    mc_active=yes
  else
    mc_active=no
  fi
  printf 'activated\t%s\n' "$mc_active"
  mc_shadowed=
  if [ "$mc_on" = on-path ] && [ -d "$mc_shims" ]; then
    mc_shadowed=$(mise_shadowed "$mc_shims")
  fi
  if [ -n "$mc_shadowed" ]; then
    printf '%s\n' "$mc_shadowed"
  fi
  printf 'add\t%s\n' "${mc_add:--}"
  # The one place that decides what a caller does; installer and skill only word it.
  if [ "$mc_active" = yes ] && [ -z "$mc_shadowed" ]; then
    mc_verdict=ok
  elif [ "$mc_windows" = yes ]; then
    mc_verdict=$(mise_windows_verdict "$mc_user" "$mc_user_at" "$mc_active" "$mc_shadowed")
  elif [ "$mc_line" = commented ]; then
    mc_verdict=commented
  elif [ -z "$mc_rc" ]; then
    mc_verdict=manual
  elif [ "$mc_active" = no ] && { [ "$mc_line" = last ] || [ "$mc_line" = present ]; }; then
    mc_verdict=restart
  elif [ "$mc_line" = last ]; then
    mc_verdict=hook
  else
    mc_verdict=offer
  fi
  printf 'verdict\t%s\n' "$mc_verdict"
}

set_mise() {
  [ $# -eq 2 ] || usage
  SM_RC=$1 SM_OUT=$2
  if on_windows; then
    die "on Windows the mise shims go into the user PATH, not into a startup file"
  fi
  mise_shell_setup
  [ -n "$MS_ADD" ] || die "no activation line known for the shell '${MS_SHELL:-}'"
  check_out_dir "$SM_OUT"
  mkdir -p "$SM_OUT"
  sm_file=$SM_OUT/${SM_RC##*/}
  if [ -f "$SM_RC" ]; then
    cat "$SM_RC" > "$sm_file"
  else
    : > "$sm_file"
  fi
  # Without a final newline the comment would join the last line of the file.
  if [ -n "$(tail -c 1 "$sm_file")" ]; then
    printf '\n' >> "$sm_file"
  fi
  printf '\n%s\n%s\n' "$MISE_COMMENT" "$MS_ADD" >> "$sm_file"
  printf 'written\t%s\n' "${SM_RC##*/}"
}

# What set-mise-path runs in PowerShell. It reads the user PATH raw (variables such as
# %USERPROFILE% stay as they are) and moves the shims folder to the front: an entry for
# it that is already there — compared expanded and without case — moves as written,
# further ones go; without one the folder is added. The value is written back with its
# type (REG_EXPAND_SZ for a new one). Then it tells Windows: programs started afterwards
# get the new PATH. The folder comes in CODING_KIT_SHIMS, never inside the code.
mise_path_ps() {
  cat << 'EOF'
$ErrorActionPreference = 'Stop'
$shims = $env:CODING_KIT_SHIMS
$key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
$kind = [Microsoft.Win32.RegistryValueKind]::ExpandString
$raw = ''
if ($key.GetValueNames() -contains 'Path') {
  $kind = $key.GetValueKind('Path')
  $raw = $key.GetValue('Path', '',
    [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
}
$want = $shims.TrimEnd('\')
$first = $shims
$found = $false
$rest = @()
if ($raw -ne '') {
  foreach ($entry in $raw -split ';') {
    if ([Environment]::ExpandEnvironmentVariables($entry).TrimEnd('\') -ne $want) {
      $rest += $entry
    } elseif (-not $found) {
      # The first spelling already there moves to the front as written.
      $first = $entry
      $found = $true
    }
  }
}
$key.SetValue('Path', ((@($first) + $rest) -join ';'), $kind)
$key.Close()
Add-Type -Namespace CodingKit -Name Win32 -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode)]
public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint msg, UIntPtr wParam,
  string lParam, uint flags, uint timeout, out UIntPtr result);
'@
$result = [UIntPtr]::Zero
[void][CodingKit.Win32]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [UIntPtr]::Zero,
  'Environment', 2, 5000, [ref]$result)
EOF
}

set_mise_path() {
  [ $# -eq 0 ] || usage
  on_windows || die "set-mise-path writes the user PATH of Windows; elsewhere see set-mise"
  command -v powershell.exe > /dev/null 2>&1 || die "PowerShell not found"
  smp_dir=$(cygpath -w "$(mise_data_dir)/shims") || die "cannot name the shims folder"
  # Git Bash turns arguments that look like paths into Windows paths; the code is none.
  CODING_KIT_SHIMS=$smp_dir MSYS_NO_PATHCONV=1 MSYS2_ARG_CONVERSION_EXCLUDE='*' \
    powershell.exe -NoProfile -NonInteractive -Command "$(mise_path_ps)" > /dev/null ||
    die "could not write the user PATH"
  printf 'written\tuser-path\t%s\n' "$smp_dir"
}

# --- tool-check: does a tool run outside any project? -------------------------------

# Whether TOOL lies in a directory on PATH that is none of those of mise next to SHIMS.
tool_on_path() {  # TOOL SHIMS
  tp_found=1
  tp_ifs=$IFS
  IFS=:
  set -f
  for tp_dir in $PATH; do
    if [ -z "$tp_dir" ] || [ "$tp_dir" = "$2" ] || mise_install_dir "$tp_dir" "$2"; then
      continue
    fi
    if [ -f "$tp_dir/$1" ] && [ -x "$tp_dir/$1" ]; then
      tp_found=0
      break
    fi
  done
  set +f
  IFS=$tp_ifs
  return "$tp_found"
}

tool_check() {
  [ $# -gt 0 ] || usage
  for tc_tool in "$@"; do
    case $tc_tool in
      '' | */*) die "not a tool name: '$tc_tool'" ;;
    esac
  done
  tc_shims=$(mise_shims_dir)
  for tc_tool in "$@"; do
    if tool_on_path "$tc_tool" "$tc_shims"; then
      tc_state=present
    elif command -v mise > /dev/null 2>&1 \
      && (cd "$HOME" && mise which "$tc_tool") > /dev/null 2>&1; then
      tc_state=present
    else
      tc_state=missing
    fi
    printf 'tool\t%s\t%s\n' "$tc_tool" "$tc_state"
  done
}

# --- blocklist: the private blocklist of a project -----------------------------------

# The comments a new private/blocklist.txt starts with. Every line is a comment, so the
# privacy lint reads no term from it until the user adds one.
blocklist_text() {
  cat << 'EOF'
# Private blocklist — one term per line, matched in any case; `#` starts a comment.
# The privacy lint (scripts/privacy-lint.sh) blocks every commit whose staged files
# contain a listed term.
#
# Put here: names of companies, customers and people; internal project names; the
# private parts of git URLs (organization, group, Azure project, the name in an SSH
# alias such as github.com-<name>); your own server names.
# Not here: names the project must contain — they would block every file that names
# them, and privacy-allowlist.txt does not lift a term — and passwords or tokens: the
# lint prints a term it finds in clear text.
#
# Git ignores this file: create it on every machine you work on; CI runs without it.
# After adding terms, `sh scripts/privacy-lint.sh --all` checks every tracked file.
# More: private/README.md.
EOF
}

blocklist() {
  [ $# -eq 1 ] || usage
  bl_p=$1
  [ -d "$bl_p" ] || die "project not found: $bl_p"
  bl_file=$bl_p/private/blocklist.txt
  # A file that is there stays as it is, unread — also an empty one or a link.
  if [ -e "$bl_file" ] || [ -L "$bl_file" ]; then
    printf 'exists\n'
    return 0
  fi
  # Only where git keeps the file out of the repository. check-ignore: 0 ignored,
  # 1 not ignored, 128 no work tree or an error — both of the latter write nothing.
  if ! git -C "$bl_p" check-ignore -q private/blocklist.txt 2> /dev/null; then
    printf 'not-ignored\n'
    return 0
  fi
  mkdir -p "$bl_p/private" || die "cannot create $bl_p/private"
  bl_tmp=$(mktemp "$bl_p/private/.blocklist.XXXXXX") || die "cannot write in $bl_p/private"
  if ! blocklist_text > "$bl_tmp" || ! mv "$bl_tmp" "$bl_file"; then
    rm -f "$bl_tmp"
    die "could not write $bl_file"
  fi
  printf 'created\n'
}

# --- log-start, log-end: the protocol of an update-conventions run -----------------

# Whether VALUE can be a version in a file name: a digit first, then only letters,
# digits, dots, plus and minus signs — never a slash.
is_version() {  # VALUE
  case $1 in
    '' | [!0-9]* | *[!0-9A-Za-z.+-]*) return 1 ;;
  esac
}

# The version in the plugin.json next to this script.
kit_version() {
  kv_json=$(kit_plugin_json)
  [ -f "$kv_json" ] || die "no plugin.json next to the script: $kv_json"
  kv_v=$(sed -n 's/.*"version"[ ]*:[ ]*"\([^"]*\)".*/\1/p' "$kv_json" | sed -n 1p)
  is_version "$kv_v" || die "the plugin.json next to the script names no version: $kv_json"
  printf '%s\n' "$kv_v"
}

# The stamp of PROJECT — the first line of .claude/template-version without blanks at
# either end —, none when there is no stamp.
read_stamp() {  # PROJECT
  rs_file=$1/.claude/template-version
  rs_v=
  if [ -f "$rs_file" ]; then
    rs_v=$(sed -n 1p "$rs_file" | tr -d '\r' | sed "s/^[ $TAB]*//; s/[ $TAB]*\$//")
  fi
  [ -n "$rs_v" ] || rs_v=none
  [ "$rs_v" = none ] || is_version "$rs_v" || die "the stamp in $rs_file is no version: $rs_v"
  printf '%s\n' "$rs_v"
}

# The kinds of run log-start takes, comma-separated; refuses an unknown or empty one.
check_kinds() {  # LIST
  [ -n "$1" ] || die "log-start: no kind given (sync, migration, features, host, revise)"
  ck_rest=$1,
  while [ -n "$ck_rest" ]; do
    ck_one=${ck_rest%%,*}
    ck_rest=${ck_rest#*,}
    case $ck_one in
      sync | migration | features | host | revise) ;;
      *) die "log-start: unknown kind \"$ck_one\" (sync, migration, features, host, revise)" ;;
    esac
  done
}

# Refuses LOG unless it names a protocol right in the protocol folder: log-*.md in
# $LOG_DIR, as log-start writes it — a path with another slash could leave the folder.
check_log_path() {  # COMMAND LOG
  case $2 in
    "$LOG_DIR"/log-*.md) ;;
    *) die "$1: no protocol in $LOG_DIR: $2" ;;
  esac
  case ${2#"$LOG_DIR"/} in
    */*) die "$1: no protocol in $LOG_DIR: $2" ;;
  esac
}

# The line number of the closing --- when FILE starts with a header block: a line ---,
# then only "key: value" lines, then ---. Status 1 without one.
header_end() {  # FILE
  awk '
    { sub(/\r$/, "") }
    NR == 1 { if ($0 != "---") exit 1; next }
    $0 == "---" { print NR; found = 1; exit }
    !/^[a-z][a-z-]*: / { exit 1 }
    END { if (!found) exit 1 }' "$1"
}

# The value of KEY in the header block of FILE (checked by header_end); status 1 when
# the block has no such line.
header_value() {  # FILE KEY
  awk -v k="$2: " '
    { sub(/\r$/, "") }
    NR == 1 { next }
    $0 == "---" { exit }
    index($0, k) == 1 { v = substr($0, length(k) + 1); found = 1 }
    END { if (!found) exit 1; print v }' "$1"
}

# Writes FILE to OUT with the values of $WORK/header.tsv (key<TAB>value) in its header
# block, which ends on line END: a line of a key there gets the new value, a key the
# block lacks is added before the closing ---. Every line after END stays byte for byte.
set_header() {  # FILE END OUT
  {
    awk -F "$TAB" -v end="$2" '
      NR == FNR { val[$1] = substr($0, length($1) + 2); keys[++n] = $1; next }
      { sub(/\r$/, "") }
      FNR == end {
        for (i = 1; i <= n; i++) if (!(keys[i] in seen)) print keys[i] ": " val[keys[i]]
        print
        exit
      }
      FNR > 1 {
        key = substr($0, 1, index($0, ": ") - 1)
        if (key in val) { print key ": " val[key]; seen[key] = 1; next }
      }
      { print }' "$WORK/header.tsv" "$1" &&
      tail -n "+$(($2 + 1))" "$1"
  } > "$3"
}

# The number of proposals in FILE: its level-2 headings outside fenced code blocks. A
# fence opens with three or more backticks or tildes and closes with at least as many of
# the same character on a line of their own, so a fence of the other kind inside it —
# a code block in the body of an issue — neither closes it nor counts.
count_proposals() {  # FILE
  awk '
    function run(s, ch,   n) { n = 0; while (substr(s, n + 1, 1) == ch) n++; return n }
    {
      sub(/\r$/, "")
      c = substr($0, 1, 1)
      n = (c == "`" || c == "~") ? run($0, c) : 0
      if (open != "") {
        if (c == open && n >= len && substr($0, n + 1) ~ /^[ \t]*$/) open = ""
        next
      }
      if (n >= 3) { open = c; len = n; next }
      if (/^## /) count++
    }
    END { print count + 0 }' "$1"
}

# Writes the header block of a new protocol into a temp file next to its place, then
# moves it there — an interrupted write leaves no half file.
log_start() {
  [ $# -eq 2 ] || usage
  ls_p=$1
  ls_kind=$2
  [ -d "$ls_p" ] || die "project not found: $ls_p"
  check_kinds "$ls_kind"
  ls_stamp=$(read_stamp "$ls_p")
  ls_kit=$(kit_version)
  # One clock reading for the name and the header, so both name the same day.
  ls_now=$(date '+%Y-%m-%d %H:%M:%S')
  ls_base=log-${ls_now%% *}-$ls_stamp-to-$ls_kit
  ls_name=$ls_base.md
  ls_n=1
  while [ -e "$ls_p/$LOG_DIR/$ls_name" ] || [ -L "$ls_p/$LOG_DIR/$ls_name" ]; do
    ls_n=$((ls_n + 1))
    ls_name=$ls_base-$ls_n.md
  done
  # Only where git keeps the protocol out of the repository (see blocklist).
  if ! git -C "$ls_p" check-ignore -q "$LOG_DIR/$ls_name" 2> /dev/null; then
    printf 'not-ignored\n'
    return 0
  fi
  setup_work
  # The previous protocol: the one with the latest start. Runs that started in the same
  # second go by name without .md, so that X-2 comes after X (with .md, - sorts before .).
  for ls_f in "$ls_p/$LOG_DIR"/log-*.md; do
    [ -f "$ls_f" ] || continue
    header_end "$ls_f" > /dev/null || continue
    ls_started=$(header_value "$ls_f" started) || continue
    ls_state=$(header_value "$ls_f" state) || ls_state=-
    ls_key=${ls_f##*/}
    printf '%s\t%s\t%s\n' "$ls_started" "${ls_key%.md}" "$ls_state"
  done > "$WORK/logs.tsv"
  ls_prev=$(LC_ALL=C sort "$WORK/logs.tsv" | tail -n 1)
  if [ -n "$ls_prev" ]; then
    ls_prev_state=${ls_prev##*"$TAB"}
    ls_prev=${ls_prev#*"$TAB"}
    ls_prev=${ls_prev%"$TAB"*}.md
  else
    ls_prev=- ls_prev_state=-
  fi
  ls_commit=$(git -C "$ls_p" rev-parse --verify -q --short HEAD 2> /dev/null) || ls_commit=none
  mkdir -p "$ls_p/$LOG_DIR" || die "cannot create $ls_p/$LOG_DIR"
  ls_tmp=$(mktemp "$ls_p/$LOG_DIR/.log.XXXXXX") || die "cannot write in $ls_p/$LOG_DIR"
  if ! printf '%s\n' --- "started: $ls_now" "stamp-before: $ls_stamp" \
    "kit-version: $ls_kit" "kind: $ls_kind" "commit-before: $ls_commit" \
    "previous-log: $ls_prev" 'state: running' 'stamp-after: -' 'check: -' 'module: -' \
    'fragments: -' 'host: -' 'visibility: -' --- > "$ls_tmp" ||
    ! mv "$ls_tmp" "$ls_p/$LOG_DIR/$ls_name"; then
    rm -f "$ls_tmp"
    die "could not write $ls_p/$LOG_DIR/$ls_name"
  fi
  printf 'log\t%s/%s\n' "$LOG_DIR" "$ls_name"
  printf 'previous\t%s\t%s\n' "$ls_prev" "$ls_prev_state"
}

# Sets the header lines of a running protocol (and with --proposals those of
# proposals.md) in temp files next to them; only when both are ready, they replace the
# files.
log_end() {
  [ $# -eq 4 ] || usage
  le_p=$1
  le_log=$2
  le_state=$3
  le_check=$4
  [ -d "$le_p" ] || die "project not found: $le_p"
  check_log_path log-end "$le_log"
  case $le_state in
    complete | aborted) ;;
    *) die "log-end: unknown state \"$le_state\" (complete, aborted)" ;;
  esac
  case $le_check in
    green | red | not-run) ;;
    *) die "log-end: unknown check \"$le_check\" (green, red, not-run)" ;;
  esac
  le_file=$le_p/$le_log
  [ -f "$le_file" ] || die "log-end: protocol not found: $le_file"
  le_end=$(header_end "$le_file") || die "log-end: $le_log has no header block"
  le_was=$(header_value "$le_file" state) || le_was=-
  [ "$le_was" = running ] || die "log-end: $le_log is not running (state: $le_was)"
  set_paths "$le_p"
  setup_work
  : > "$WORK/values.tsv"
  if [ -f "$ANS_PATH" ]; then
    load_answers "$ANS_PATH" > "$WORK/values.tsv" || die "answers are invalid: $ANS_PATH"
  fi
  le_stamp=$(read_stamp "$le_p")
  {
    printf '%s\t%s\n' state "$le_state" stamp-after "$le_stamp" check "$le_check"
    for le_key in MODULE FRAGMENTS HOST VISIBILITY; do
      le_v=$(value_of "$le_key") || le_v=
      [ -n "$le_v" ] || le_v=-
      printf '%s\t%s\n' "$(printf '%s' "$le_key" | tr 'A-Z' 'a-z')" "$le_v"
    done
  } > "$WORK/header.tsv"
  le_tmp=$(mktemp "$le_p/$LOG_DIR/.log.XXXXXX") || die "cannot write in $le_p/$LOG_DIR"
  set_header "$le_file" "$le_end" "$le_tmp" || {
    rm -f "$le_tmp"
    die "could not write $le_file"
  }
  le_prop=$le_p/$LOG_DIR/proposals.md
  le_ptmp=
  le_count=missing
  if [ "$PROPOSALS" = 1 ] && [ -f "$le_prop" ]; then
    le_count=$(count_proposals "$le_prop")
    le_from=$(header_value "$le_file" stamp-before) || le_from=-
    le_to=$(header_value "$le_file" kit-version) || le_to=-
    printf '%s\t%s\n' updated "$(date +%Y-%m-%d)" run "$le_from-to-$le_to" \
      count "$le_count" > "$WORK/header.tsv"
    le_ptmp=$(mktemp "$le_p/$LOG_DIR/.proposals.XXXXXX") || {
      rm -f "$le_tmp"
      die "cannot write in $le_p/$LOG_DIR"
    }
    if le_pend=$(header_end "$le_prop"); then
      set_header "$le_prop" "$le_pend" "$le_ptmp"
    else
      { awk -F "$TAB" 'BEGIN { print "---" } { print $1 ": " $2 } END { print "---"; print "" }' \
        "$WORK/header.tsv" && cat "$le_prop"; } > "$le_ptmp"
    fi || {
      rm -f "$le_tmp" "$le_ptmp"
      die "could not write $le_prop"
    }
  fi
  mv "$le_tmp" "$le_file" || {
    rm -f "$le_tmp" "$le_ptmp"
    die "could not write $le_file"
  }
  if [ -n "$le_ptmp" ]; then
    mv "$le_ptmp" "$le_prop" || {
      rm -f "$le_ptmp"
      die "could not write $le_prop"
    }
  fi
  printf 'ended\t%s\t%s\n' "$le_log" "$le_state"
  [ "$PROPOSALS" = 0 ] || printf 'proposals\t%s\n' "$le_count"
}

# Runs COMMAND with its operands; parse_opts has taken the options.
dispatch() {  # COMMAND ARGS…
  di_cmd=$1
  shift
  case $di_cmd in
    render) render "$@" ;;
    render-global) render_global "$@" ;;
    set-global) set_global "$@" ;;
    status) status "$@" ;;
    changed) changed "$@" ;;
    merge) merge "$@" ;;
    result-check) result_check "$@" ;;
    hunks) hunks "$@" ;;
    defer) defer "$@" ;;
    snapshot) snapshot "$@" ;;
    base-from-history) base_from_history "$@" ;;
    zones) zones "$@" ;;
    compare) compare "$@" ;;
    lock-check) lock_check "$@" ;;
    recipe-check) recipe_check "$@" ;;
    detect) detect "$@" ;;
    migrate) migrate "$@" ;;
    migrate-check) migrate_check "$@" ;;
    settings) settings "$@" ;;
    set-settings) set_settings "$@" ;;
    memory-dir) memory_dir "$@" ;;
    host) host "$@" ;;
    remote-check) remote_check "$@" ;;
    commit-email) commit_email "$@" ;;
    default-host) default_host "$@" ;;
    default-updates) default_updates "$@" ;;
    updates) updates "$@" ;;
    synced-folder) synced_folder "$@" ;;
    mise-check) mise_check "$@" ;;
    set-mise-path) set_mise_path "$@" ;;
    set-mise) set_mise "$@" ;;
    tool-check) tool_check "$@" ;;
    blocklist) blocklist "$@" ;;
    log-start) log_start "$@" ;;
    log-end) log_end "$@" ;;
    *) usage ;;
  esac
}

default_opts
cmd=${1:-}
[ $# -eq 0 ] || shift
parse_opts "$cmd" "$@"
shift "$OPTS_SHIFT"
dispatch "$cmd" "$@"
