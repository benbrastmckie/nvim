#!/usr/bin/env bash
# lint-dead-command-recommendations.sh - Flag a dead-command recommendation: a `Next:`- or
# `Run`-prefixed line, OR any other backticked (or shell-string/comment) slash-command reference
# (optionally carrying a ` --flag`), naming a command with no definition file anywhere under
# agent-system/extensions/*/commands/*.md, or a flag that command does not accept.
#
# NOTE: described in prose above, with no backtick-quoted slash-command example, because this
# file's own comments are scanned as corpus content once *.sh is in the scanned set (see SCANNED
# FILE TYPES below), and an illustrative example reproducing the exact Next:-or-Run-prefixed
# shape this lint's own Layer 2a classifies would cause this header to flag itself on every run.
# Most of this file's other illustrative examples further down (the Layer 1/2 shape comments, the
# fixture names in the SELF-SCAN EXCLUSION paragraph below) reproduce the exact detected shapes in
# order to document this lint's own rules -- and a content lint that scans its own source as *.sh
# corpus cannot coherently hold a zero-tolerance policy against its own documentation of the thing
# it detects. Rather than degrade that documentation with a prose rewrite, or carry an exact-name
# allowlist entry per illustrative example, this file's own basename is excluded from the scanned
# corpus entirely (SELF-SCAN EXCLUSION, below) -- the same FILE-ROLE register as the TEST-HARNESS
# FILE EXCLUSION already applied to `test-*.sh`/`test_*.sh`: a test file's job is to construct the
# detected shape to exercise other scripts, never to recommend a command, and this file's job is
# to document the detected shape to explain its own rules, never to recommend a command either.
#
# WHY THIS EXISTS
# ----------------
# /implement, /research and /plan were removed from the agent system; /orchestrate is now the
# only lifecycle driver, and no other command replaced them. Despite that, source-store prose and
# embedded JSON examples kept recommending them as the actionable next step -- an agent faithfully
# rendering such a line reproduces an unrunnable recommendation. This lint is the regression guard
# against that defect class ever reappearing, for any current or future command, not just these
# three.
#
# VALID-COMMAND ENUMERATION (no hardcoded allowlist)
# ----------------------------------------------------
# The valid-command set is derived at run time by enumerating every `*/commands/*.md` file
# reachable from the resolved extensions root (and, additively, from each directory passed as an
# explicit scan-path argument -- this is what lets the fixture suite's self-updating-behavior case
# add a synthetic command to the valid set without touching this script). `README.md` is excluded
# case-insensitively: it is the one real-world non-command file living alongside actual command
# definitions. A command name is valid if and only if a `commands/<name>.md` file exists somewhere
# in that enumeration; nothing is ever hardcoded here, so adding or removing a command file
# changes this lint's verdict on the next run with no edit to this script.
#
# BUILT-IN COMMAND EXEMPTION (amends the no-hardcoded-allowlist decision above)
# ------------------------------------------------------------------------------
# A Claude Code host-provided built-in slash command can never have a `commands/<name>.md` file
# anywhere in this corpus -- it is not one of this system's own commands -- so a correct
# recommendation of one is a STRUCTURAL, PERMANENT false positive against the VALID_SET
# enumeration above, never migration debt that a corpus cleanup could retire. The FALSE-POSITIVE
# EXCLUSIONS section below already carries a small, exact-name, maintained set for exactly this
# class (`CLAUDE_CODE_BUILTINS`), but that set is consulted only by Layer 2b (the widened
# backtick/quoted-reference shape, via `is_false_positive_exclusion`); Layer 2a (the Next:-or-Run
# recommendation shape) calls straight into the shared enumeration lookup with no such
# consultation, so a built-in named in THAT shape is still unreachable by any exact-name set.
# Widening `CLAUDE_CODE_BUILTINS`'s own reach into Layer 2a was weighed and set aside in favor of
# the mechanism below: a generic, per-line, author-asserted marker that names no command anywhere
# in this script, so classify_cmd_flag's own no-hardcoded-list invariant for VALID_SET membership
# stays intact and no second maintained name-list is grown alongside the first.
#
# The marker is `builtin-cmd-ok`, checked verbatim against the candidate line's raw,
# UNNORMALIZED text (never the backtick/emphasis-stripped form Layer 2a matches its own shape
# against) inside `classify_cmd_flag`, shared by both layers, strictly after a candidate command
# name has already been extracted and strictly before the VALID_SET lookup -- so a line carrying
# the marker but no Next:-or-Run (or widened) shape at all still reports the ordinary shapeless
# reason, never this one. It is a per-site, author-asserted claim, so it carries its own trailing
# human-readable reason and is fully auditable with `grep -rn builtin-cmd-ok`. The inline form is
# the only form: this lint classifies one physical line at a time, so a block (`begin`/`end`)
# marker would have no multi-line candidate shape to ever exempt.
#
# Copy-pasteable rendered form for a markdown line (verbatim; the trailing reason after the colon
# is illustrative and should name the actual built-in on the line it marks):
#   <!-- builtin-cmd-ok: /ide is a Claude Code native command, not an agent-system command -->
#
# NET-SIZE RATIONALE (why this is a new file, not an extension of an existing lint)
# -------------------------------------------------------------------------------------
# Two candidate hosts were read in full before deciding to add a new file. lint-routing-wiring.sh
# operates purely on manifest.json `routing_agents` keys plus agent-file existence via jq; it never
# enumerates `commands/*.md` at all, and its manifest-keyed detection model is incompatible with a
# line-oriented full-corpus text scan for a recommendation SHAPE. lint-contract-compliance.sh is
# scoped specifically to hard-mode behavioral contracts, an unrelated concern. Neither is a natural
# host. The additive cost of a new file is held down by reusing lint-corpus-scan-lib.sh for the
# file-collection and flag-parsing layers rather than reimplementing either.
#
# SCOPE: THE FULL CORPUS, NOT THE EXECUTABLE-SURFACE SUBSET
# -------------------------------------------------------------
# context/patterns/adoption-lint-conventions.md scopes an adoption lint to `scripts/*.sh` plus
# `*.md` restricted to `commands/`, `skills/`, `agents/`, treating `docs/`, `context/`, `rules/` as
# out of scope "by construction". This lint is a different class: an actionable recommendation
# line IS the defect wherever it is rendered, including in `context/` and `docs/` prose and in a
# `.json` embedded example string. Only that document's dual-mode-root-resolution shape transfers
# here; its scope restriction does not. Zero-tolerance, no allowlist: this lint retires its own
# findings to zero within the same landing event, which is the decision rule's own criterion for
# skipping the allowlist convention entirely.
#
# DETECTION MODEL
# -----------------
# Two layers, applied in order, over TWO independent matched shapes (the original Next:-or-Run
# recommendation line, extended alongside -- never replaced -- by the widened backtick/shell-
# string reference shape added below):
#   Layer 1 (broad candidate scan): any line containing the literal text `Next:`, the standalone
#     word `Run`, OR a `/name` token immediately preceded by a backtick/quote/colon/paren/
#     whitespace/line-start and immediately followed (after an optional ` --flag`) by a non-word,
#     non-slash character or line-end, is a candidate -- deliberately broad; Layer 2 narrows it.
#   Layer 2a (original Next:-or-Run shape, unchanged): the candidate line is first normalized by
#     stripping backtick/asterisk/underscore markdown-emphasis characters (so `` Next: `/plan 1` ``
#     and `**Run** /plan` classify identically to the unadorned form), then tested against the
#     anchored shape `Next:` optionally followed by `Run`, directly followed by `/<name>`; or the
#     standalone word `Run` directly followed by `/<name>`. A line with no such shape falls through
#     to Layer 2b rather than being EXEMPT outright (a line can carry BOTH shapes, or the widened
#     shape alone). A line WITH the Next:-or-Run shape is classified here and Layer 2b is skipped for
#     it, to avoid double-reporting the same occurrence under both shapes.
#   Layer 2b (widened shape, new): EVERY structurally-valid `/<name>[ --flag]` span on the line is
#     extracted (a line can carry more than one) via a span regex requiring, at both ends, a
#     boundary that is NOT itself a path/word character -- this is what implements "no second
#     slash" (`` `/specs/684_foo` `` and `/v1/ingest-kos` never match at all: the character right
#     after the first segment is `/`, which the boundary class explicitly excludes, and POSIX
#     leftmost-longest matching cannot satisfy the pattern by shrinking into the all-alphanumeric
#     segment either) and "complete word" (the span must begin exactly at the boundary, never
#     mid-identifier) in one regex, with no separate path-detection step. Each extracted span is
#     then classified exactly as Layer 2a's command+flag classification already does (enumeration,
#     then FLAG-LEVEL ACCEPTANCE), after the FALSE-POSITIVE EXCLUSIONS below are checked first.
# Either layer: a line with the shape is a VIOLATION unless `<name>` is in the enumerated
# valid-command set, in which case it is EXEMPT (a real, invocable command) -- or, if a flag
# immediately follows the command name, EXEMPT only when that command accepts that flag (see
# FLAG-LEVEL ACCEPTANCE below), otherwise a VIOLATION of a different kind (command is real, flag is
# not).
#
# FALSE-POSITIVE EXCLUSIONS FOR THE WIDENED SHAPE (Layer 2b only -- Layer 2a never needed these,
# since the `Next:` keyword or the `Run` keyword is a much narrower gate than "any backticked span")
# -----------------------------------------------------------------------------------------------
# A naive "any backticked `/cmd`" widening over the full corpus measures 213 raw candidate lines
# naming an undefined command; the span boundary rule above (already baked into extraction, not a
# separate filter) narrows that to 114, with a residual, OPEN-ENDED tail generated by unbounded
# vocabularies: HTTP/REST endpoint paths, repository paths, GitHub org segments, generic doc
# placeholders. A fixed exclusion list cannot close an open-ended class, so the narrowing here is
# layered, structural-first:
#   1. Multi-segment paths and URL segments are already excluded by the span-boundary rule itself
#      (no separate step), which also requires the command name's first character to be lowercase
#      and the whole identifier to be at least 2 characters -- see WIDENED_SPAN_RE's own comment
#      for the measured false-positive classes (markdown/test self-reference, HTML closing tags,
#      sed/awk single-letter flags, filename extensions, cgroup/path segments) this closes.
#   2. An HTTP/REST endpoint reference is excluded when the line names an HTTP verb
#      (POST/GET/PUT/DELETE/PATCH) immediately before the span, contains the word `endpoint`
#      anywhere on the line, or names one of a small set of known third-party REST endpoints
#      (`KNOWN_EXTERNAL_API_ENDPOINTS`: Sapience's `/ingest-kos`, Zotero's/`translation-server`'s
#      `/search`/`/children`/`/extract` -- the dispatch's own M2/M3 evidence names these by name).
#   3. A test-harness file (basename `test-*.sh`/`test_*.sh`, this repository's own test-file
#      naming convention) is excluded from this scan entirely: its job is to construct synthetic
#      command-shaped strings to exercise OTHER scripts, never to recommend a command to an
#      operator -- see the FILES post-filter below for the measured necessity (a dozen-plus
#      distinct test files, not only this lint's own, surfaced noise from fixture content alone).
#   4. A handful of further SHAPE-based exclusions, each closing a measured false-positive class
#      rather than an individual finding: an HTML element reference (`<tag>`/`</tag>`), an anchor
#      `href`/JS-object `href:` target (a website route, not a command -- the `web` extension's
#      own domain), a directory-tree ASCII-art diagram (box-drawing characters), a `_redirects`-
#      file-style redirect rule (`/old-path  /new-path  301`), the "`` `X`/Y ``" backtick-
#      alternative prose idiom (meaning "X, or Y" -- distinguished from a genuine fully-quoted
#      reference by whether THIS span closes on its own trailing backtick), and awk/sed
#      pattern-match syntax (a bare `/pattern/ { action }` line, or an awk/grep `~ /pattern/`
#      match operator).
#   5. Four small, explicitly bounded, documented exception lists -- naming things outside this
#      system's own command surface, in the same register as this lint's own NET-SIZE RATIONALE --
#      are checked by exact name: `CLAUDE_CODE_BUILTINS` (a Claude Code CLI built-in, e.g. `/ide`,
#      `/help`), `FS_PATH_PREFIXES` (a bare top-level Unix directory name, e.g. `/tmp`, `/proc`),
#      `GENERIC_PLACEHOLDER_WORDS` (a documentation stand-in token, e.g. `/command`, `/something`,
#      or a common English function word that surfaces only via the backtick-alternative idiom
#      above -- never a real identifier anyone could invoke), and `KNOWN_EXTERNAL_API_ENDPOINTS`
#      (item 2 above).
#   6. The two Q4 negative-context rules below (keyword + absence-assertion) catch everything else
#      this phase could close soundly. An occurrence neither rule can classify is a Phase 6
#      finding to report, never an allowlist entry to add -- see that phase's own Reasoned
#      Exclusions handling.
#
# Q4 -- HISTORICAL MENTION AND ABSENCE-ASSERTION EXEMPTION (two distinct rules, Layer 2b only)
# -----------------------------------------------------------------------------------------------
# Rule 1 (keyword): a candidate line containing a moved/removed/unavailable/deprecated/historical
#   signal (`WIDENED_NEGATIVE_RE` below) is EXEMPT regardless of enumeration result -- this is what
#   keeps `context-discovery.md`'s own "/plan, /research and /implement are not themselves real
#   commands" class of self-identifying historical prose from becoming a violation.
# Rule 2 (absence assertion): a line whose surrounding construction asserts the reference's own
#   NON-existence or non-appearance -- an explicit "there is no X" / "previously named X" / "was
#   considered" sentence (covered by the same keyword set as Rule 1, deliberately unioned rather
#   than kept as a second regex), or a NEGATED MATCH ASSERTION IN A TEST, which keyword matching
#   alone cannot reach: two test files assert that a retired, no-definition-file command does NOT
#   appear in a dispatch's output, via a negated `grep -qE` match against a quoted ERE pattern
#   string -- carrying none of Rule 1's keywords, and with the retired command's name embedded
#   inside that quoted pattern string with no word-boundary context the span-extraction regex
#   would recognize as a live reference at all. In this corpus specifically, BOTH of those test
#   files are excluded from the scan outright by the TEST-HARNESS FILE EXCLUSION below (their
#   basename matches `test-*.sh`), so this particular pair of lines is moot in practice today --
#   but the keyword half of Rule 2 (`no .* line`, `never`) remains the operative mechanism for the
#   surrounding prose sentences describing the same retired command's absence in a file this scan
#   DOES reach (e.g. `context/` or `docs/` prose, not a test harness). Neither rule rewrites anything; the
#   dispatch's own instruction is explicit that the sweep must report an unclassifiable occurrence,
#   never mechanically edit it.
#
# FLAG-LEVEL ACCEPTANCE (command existence and sub-mode acceptance are different predicates)
# -------------------------------------------------------------------------------------------
# A command can exist yet not accept a flag a recommendation names (e.g. a sub-mode that moved to
# another command's citation left behind). Grepping a command file for the flag's literal text is
# not sufficient: a command file routinely MENTIONS a flag it no longer accepts, in a sentence
# documenting exactly that move/removal. The accepted-flag set is therefore derived, per command
# file, from WHERE in the file a flag token is named -- four positional conventions already used
# throughout the corpus, unioned, no new declaration block required of any command file:
#   (a) the frontmatter `argument-hint:` line -- every `--flag` token it contains;
#   (b) a numbered "Sub-Mode Dispatch" list item of the shape `N. `--flag` -> ...`;
#   (c) a bullet (optionally indented, optionally bold-wrapped) of the shape `- `--flag` ...`;
#   (d) a Markdown table row whose first cell is a backtick-wrapped flag: `| `--flag ...` | ... |`.
# (d) was added during implementation: running the harvester over all 52 non-README command files
# surfaced 13 empty sets, not the 2 (`project-overview.md`, `recap.md`) a pre-implementation
# estimate expected; 11 of the 13 were confirmed legitimately flag-less commands (every `--`
# substring found in them belongs to a shell/jq flag inside example code, or to a different
# command's own flag cited in passing -- never to a flag this command itself accepts), but
# `certify.md`'s five flags (`--no-build`, `--no-shake`, `--no-write`, `--only`, `--check`) are
# real and documented only in a flag-reference table -- a shape also used by 20 other command
# files. Adding it is a run-time positive-detection rule, not a hardcoded allowlist: nothing new
# is required of any command file, and the fourth convention is read back out of files that
# already carry it.
# Two negative-context exclusions then complete the discrimination, because position alone is not
# always sufficient:
#   - a candidate line is dropped if it (or the Error Handling block it sits inside) contains a
#     moved/removed/unavailable/deprecated signal -- see the keyword set in
#     `_cmdflag_strip_error_handling`/`cmdflag_harvest_accepted_flags` below;
#   - an entire `<error_handling>`/`## Error Handling` block is excluded outright: it routinely
#     documents both a flag's rejection AND, confusingly, restates the accepted set in the same
#     "Unknown flag: ... Available: ..." breath, and the three positional conventions above
#     already capture every legitimately accepted flag without relying on that block.
# A command NAME resolving to more than one `commands/*.md` file (e.g. `/sheet`, shipped by two
# extensions) is any-may-accept: the occurrence is EXEMPT if ANY resolving file accepts the named
# flag, because a bare-prose reference cannot know which extension's copy is meant. This is NOT
# silent: the lint's summary emits exactly one structural finding per ambiguous basename actually
# referenced during the scan, naming every resolving file, so the ambiguity is visible without
# per-occurrence severity machinery.
# This whole layer reuses the SAME run-time, no-hardcoded-allowlist property the command-name
# enumeration already has: the accepted-flag set is read back out of the command files themselves,
# so adding, removing, or repointing a sub-mode changes the verdict with no edit to this script.
#
# KNOWN LIMITATION (stated plainly rather than papered over)
# ------------------------------------------------------------
# This is a regex-only, line-oriented content lint. It cannot see a reference assembled across
# more than one physical line, built up via string concatenation/interpolation, or named only
# indirectly through a variable. A clean run means "no line carrying the literal `Next:` or `Run`
# keyword, and no other backticked or shell-string/comment slash-command reference (optionally
# carrying a ` --flag`), names an undefined command or an unaccepted flag", never "every possible
# reference in this corpus is runnable". The widened shape
# is also deliberately scoped to a SINGLE command token per span: a comma- or slash-separated list
# of alternative command names in one span (there are none in this corpus) is not specially
# parsed.
#
# SCANNED FILE TYPES: *.md, *.json, *.sh (added in the widening above). `scripts/tests/` and
# `scripts/deprecated/` are DELIBERATELY NOT excluded by directory, unlike the precedent
# `lint-task-lookup-adoption.sh` sets for its own, narrower wiring-only scan: this lint's own SCOPE
# note above already commits to the full corpus "wherever [a reference] is rendered", and
# `scripts/tests/*.sh` is exactly where the hardest Q4 Rule 2 fixture (a negated match assertion
# of a dead command's absence) actually lives in this repository today -- excluding the directory
# would make that fixture unexercisable against real content, not just synthetic fixtures.
#
# Usage: lint-dead-command-recommendations.sh [--verbose] [--quiet] [path...]
#
#   path...    Optional. Files or directories to scan. A directory is scanned for `*.md`, `*.json`
#              and `*.sh` files recursively. Defaults to the resolved project root's
#              agent-system/extensions directory (the whole source-store corpus, no per-extension
#              restriction).
#   --verbose  Report every candidate line found, including exempt ones, tagged with the reason
#              each was exempted.
#   --quiet    Suppress the progress header and the all-clear summary. Violations are still
#              printed, and the failing summary is still printed, so a failing run is never
#              silent.
#
# Exit codes:
#   0 - No unexcused violations found
#   1 - One or more unexcused violations found (each printed as file:line plus the dead command)
#   2 - Script error (unresolvable project root, missing shared library, unreadable scan path, or
#       an empty valid-command enumeration -- almost always a wrong-root symptom)

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ ! -f "${SCRIPT_DIR}/../lib/common.sh" ]]; then
    echo "ERROR: shared library not found at ${SCRIPT_DIR}/../lib/common.sh" >&2
    exit 2
fi
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"
if [[ ! -f "${SCRIPT_DIR}/../lib/lint-corpus-scan-lib.sh" ]]; then
    echo "ERROR: shared library not found at ${SCRIPT_DIR}/../lib/lint-corpus-scan-lib.sh" >&2
    exit 2
fi
# shellcheck source=../lib/lint-corpus-scan-lib.sh
source "${SCRIPT_DIR}/../lib/lint-corpus-scan-lib.sh"

VERBOSE=false
QUIET=false
SCAN_PATHS=()
lint_corpus_scan_parse_flags SCAN_PATHS VERBOSE QUIET -- "$@"

# ---------------------------------------------------------------------------
# Root resolution: dual-mode probe, copied in shape from lint-state-writer-boundary.sh /
# lint-task-lookup-adoption.sh so this script runs identically from the source-store copy
# (agent-system/extensions/core/scripts/lint/) or the deployed copy (.claude/scripts/lint/) --
# both live in the same repository, and both resolve to the same agent-system/extensions corpus.
# The acceptance test for each candidate is common_test_ext_root succeeding against it, not a
# bare `-d "$candidate/agent-system/extensions"` check -- this admits the
# .claude-extensions.json core.source_dir indirection for a repository whose source store is
# external, exactly like deploy-root-guard.sh's own widened self-correction acceptance test.
# ---------------------------------------------------------------------------
resolve_project_root() {
    local candidate
    candidate="$(common_repo_root "$SCRIPT_DIR" 3)"
    if [[ -n "$candidate" ]] && common_test_ext_root "$candidate" >/dev/null; then
        printf '%s\n' "$candidate"
        return 0
    fi

    local dir="$SCRIPT_DIR"
    local i=0
    while [[ $i -lt 8 ]]; do
        dir="$(cd "$dir/.." 2>/dev/null && pwd)" || break
        [[ -z "$dir" || "$dir" == "/" ]] && break
        if common_test_ext_root "$dir" >/dev/null; then
            printf '%s\n' "$dir"
            return 0
        fi
        i=$((i + 1))
    done

    printf '%s\n' "$candidate"
    return 0
}

PROJECT_ROOT="$(resolve_project_root)"

if [[ ${#SCAN_PATHS[@]} -eq 0 ]]; then
    # DEFAULT_SCAN: the resolved extensions root, through the SAME shared resolver (repo-root
    # source store first, then the .claude-extensions.json core.source_dir indirection) -- not a
    # bare "$PROJECT_ROOT/agent-system/extensions" path, which cannot exist at all once
    # PROJECT_ROOT itself only resolved via the indirection branch above.
    DEFAULT_SCAN="$(common_test_ext_root "$PROJECT_ROOT")"
    if [[ -z "$DEFAULT_SCAN" || ! -d "$DEFAULT_SCAN" ]]; then
        echo "ERROR: default scan root not found under $PROJECT_ROOT (tried a local" >&2
        echo "       agent-system/extensions directory, then the .claude-extensions.json" >&2
        echo "       core.source_dir indirection)" >&2
        echo "       Pass explicit path arguments, or run from a checkout containing the source store." >&2
        exit 2
    fi
    SCAN_PATHS=("$DEFAULT_SCAN")
fi

# ---------------------------------------------------------------------------
# Valid-command enumeration. No hardcoded allowlist anywhere in this file: the set is built by
# walking the filesystem. Always includes the real repository's extensions root (so a single-file
# scan-path argument, e.g. the fixture suite's negative case naming /orchestrate, still resolves
# against the real command set) and additively includes every explicit directory scan-path
# argument (so a fixture scratch tree's own commands/ directory can introduce a synthetic command
# into the valid set, proving the enumeration is derived rather than hardcoded).
# ---------------------------------------------------------------------------
shopt -s nullglob
declare -A VALID_SET=()
# CMD_FILES: name -> space-separated list of every resolving commands/*.md file. Almost always one
# file; a name appearing under more than one extension (e.g. /sheet) accumulates more than one --
# this is the structure Q2's any-may-accept flag check and ambiguity reporting read.
declare -A CMD_FILES=()

_cmdfiles_add() {
    local name="$1" f="$2"
    VALID_SET["$name"]=1
    case " ${CMD_FILES[$name]:-} " in
        *" $f "*) ;; # already recorded (e.g. the same root passed twice) -- no duplicate entry
        *) CMD_FILES["$name"]="${CMD_FILES[$name]:-}${CMD_FILES[$name]:+ }$f" ;;
    esac
}

collect_commands_from_root() {
    local root="$1"
    local f b name
    # Shape A: root/*/commands/*.md -- a multi-extension parent (the real extensions/ directory,
    # or a scratch tree mimicking its shape).
    for f in "$root"/*/commands/*.md; do
        [[ -f "$f" ]] || continue
        b="$(basename "$f")"
        [[ "${b,,}" == "readme.md" ]] && continue
        name="${b%.md}"
        _cmdfiles_add "$name" "$f"
    done
    # Shape B: root/commands/*.md -- root IS itself a single extension directory (or a scratch
    # tree built that way).
    for f in "$root"/commands/*.md; do
        [[ -f "$f" ]] || continue
        b="$(basename "$f")"
        [[ "${b,,}" == "readme.md" ]] && continue
        name="${b%.md}"
        _cmdfiles_add "$name" "$f"
    done
}

VALID_SET_ROOT="$(common_test_ext_root "$PROJECT_ROOT")"
if [[ -n "$VALID_SET_ROOT" ]]; then
    collect_commands_from_root "$VALID_SET_ROOT"
fi
if [[ ${#VALID_SET[@]} -eq 0 ]]; then
    echo "ERROR: valid-command enumeration yielded an empty set under $PROJECT_ROOT" >&2
    echo "       (tried a local agent-system/extensions directory, then the" >&2
    echo "       .claude-extensions.json core.source_dir indirection)." >&2
    echo "       This almost always means the project root resolved incorrectly. Pass explicit" >&2
    echo "       path arguments, or run from a checkout containing the agent-system/extensions source store." >&2
    exit 2
fi
for _p in "${SCAN_PATHS[@]}"; do
    [[ -d "$_p" ]] && collect_commands_from_root "$_p"
done
unset _p

# ---------------------------------------------------------------------------
# FLAG-LEVEL ACCEPTANCE: per-command-file accepted-flag harvesting. See the FLAG-LEVEL
# ACCEPTANCE header section above for the full rationale; this is the implementation.
# ---------------------------------------------------------------------------

# Negative-context signal: a candidate flag-bearing line carrying one of these (case-insensitive)
# is never harvested as accepted, wherever the three positional conventions below find it -- the
# positional restriction already keeps most moved/removed mentions out (they live in ordinary
# prose, which matches none of the three conventions), but this is the backstop for a mention that
# does land inside one of the three positional shapes.
_CMDFLAG_NEGATIVE_RE='moved|removed|no longer|not available|unavailable|deprecated|retired|previously named|was considered'

# _cmdflag_strip_error_handling: removes every <error_handling>...</error_handling> block and
# every "## Error Handling" section (through the next "## " heading or EOF) from stdin. Those
# blocks routinely document a flag's rejection in the same breath as restating the accepted set
# ("Unknown flag: {flag}. Available: --a, --b, ..."), so excluding the whole block never loses a
# legitimately accepted flag -- the three positional conventions below already capture it -- while
# reliably keeping a removed-flag mention out.
_cmdflag_strip_error_handling() {
    awk '
        /^[[:space:]]*<error_handling>/ { skip_tag = 1; next }
        /^[[:space:]]*<\/error_handling>/ { skip_tag = 0; next }
        skip_tag { next }
        /^##[[:space:]]+Error Handling/ { skip_section = 1; next }
        skip_section && /^##[[:space:]]/ { skip_section = 0 }
        skip_section { next }
        { print }
    '
}

# cmdflag_harvest_accepted_flags FILE: prints the deduplicated, one-per-line accepted-flag set for
# FILE, derived from four positional conventions (Q1), each filtered through the negative-context
# exclusion above:
#   (a) the frontmatter `argument-hint:` line;
#   (b) a numbered Sub-Mode Dispatch list item: `N. `--flag` -> ...`;
#   (c) a bullet (optionally indented -- e.g. inside `<argument_parsing><step_1>` -- and/or bold-
#       wrapped): `- `--flag` ...` or `- **`--flag`...`;
#   (d) a Markdown table row whose first cell is a backtick-wrapped flag: `| `--flag ...` | ... |`.
# (c) was widened from "column-0 only" during implementation: `email.md` documents its real
# `--logos` flag ONLY via an indented bullet inside `<argument_parsing><step_1>` (line 68) and a
# column-0 bullet wrapped in `**bold**` (line 198, `- **`--logos` is a live, accepted
# account**:`) -- neither matched the original column-0, unwrapped-backtick pattern, producing a
# false VIOLATION_FLAG against a flag the command genuinely accepts. No hardcoded flag allowlist
# anywhere: every token still comes from reading the command file itself.
cmdflag_harvest_accepted_flags() {
    local file="$1"
    local filtered
    filtered="$(_cmdflag_strip_error_handling < "$file")"
    {
        printf '%s\n' "$filtered" | grep -E '^argument-hint:'
        printf '%s\n' "$filtered" | grep -E '^[[:space:]]*[0-9]+\.[[:space:]]+`--'
        printf '%s\n' "$filtered" | grep -E '^[[:space:]]*-[[:space:]]+(\*\*)?`--'
        printf '%s\n' "$filtered" | grep -E '^\|[[:space:]]*`--'
    } | grep -viE -- "$_CMDFLAG_NEGATIVE_RE" \
      | grep -oE -- '--[A-Za-z][A-Za-z0-9-]*' \
      | sort -u
}

# Per-file accepted-flag cache (space-padded for safe substring membership tests).
declare -A ACCEPTED_FLAGS_CACHE=()

_cmdflag_accepted_for_file() {
    local file="$1"
    if [[ -z "${ACCEPTED_FLAGS_CACHE[$file]+x}" ]]; then
        local flags
        flags="$(cmdflag_harvest_accepted_flags "$file" | tr '\n' ' ')"
        ACCEPTED_FLAGS_CACHE["$file"]=" $flags"
    fi
    printf '%s' "${ACCEPTED_FLAGS_CACHE[$file]}"
}

# command_accepts_flag NAME FLAG: Q2 any-may-accept -- true if ANY commands/*.md file resolving to
# NAME accepts FLAG. A bare-prose occurrence cannot know which extension's copy is meant, so any
# resolving acceptance exempts it.
command_accepts_flag() {
    local name="$1" flag="$2"
    local f
    for f in ${CMD_FILES[$name]:-}; do
        case "$(_cmdflag_accepted_for_file "$f")" in
            *" $flag "*|*" $flag") return 0 ;;
        esac
    done
    return 1
}

# Q2 structural finding: exactly one summary-level line per ambiguous basename actually referenced
# during this scan (never per-occurrence, never for an ambiguous basename nothing referenced).
declare -A AMBIGUOUS_REPORTED=()
declare -a AMBIGUOUS_FINDINGS=()

maybe_report_ambiguous_basename() {
    local name="$1"
    [[ -n "${AMBIGUOUS_REPORTED[$name]+x}" ]] && return 0
    local files="${CMD_FILES[$name]:-}"
    local n=0 f
    for f in $files; do n=$((n + 1)); done
    [[ $n -le 1 ]] && return 0
    AMBIGUOUS_REPORTED["$name"]=1
    AMBIGUOUS_FINDINGS+=("/$name resolves to $n commands/*.md files (any-may-accept): $files")
}

# ---------------------------------------------------------------------------
# Collect files to scan: *.md and *.json under every scan path, full corpus (no commands/skills/
# agents restriction -- see SCOPE note in the header).
# ---------------------------------------------------------------------------
FILES=()
lint_corpus_scan_collect_files FILES "${DEFAULT_SCAN:-}" '*.md' '*.json' '*.sh' -- "${SCAN_PATHS[@]}" || exit 2

# TEST-HARNESS FILE EXCLUSION (post-filter, *.sh widening only): a file whose basename matches
# this repository's own test-file naming convention (`test-*.sh`/`test_*.sh`) is a test harness,
# not corpus documentation -- its job is to construct SYNTHETIC command-shaped strings to exercise
# OTHER scripts (`--arg command "SLASHtest $session_id"` (de-slashed here deliberately), a planted `/totally-fake-cmd-434` fixture,
# an asserted-absent `/merge`), never to recommend a command to an operator. Measured necessity:
# scanning `*.sh` without this exclusion surfaced dozens of violations whose sole source was test
# fixture content across more than a dozen distinct `test-*.sh` files (both under `scripts/tests/`
# and, for several, directly under `scripts/`) -- an open-ended-by-volume class exactly like the
# ones FALSE-POSITIVE EXCLUSIONS above closes structurally rather than per-item. This is a
# FILE-ROLE exclusion, recognized from the name's own convention, not a per-finding allowlist --
# the same register as excluding `commands/README.md` from the valid-command enumeration itself.
# `scripts/deprecated/` is deliberately NOT given the same treatment: Phase 4 of this landing
# fixes real stale-command residue living there, which this exclusion would make unreachable.
#
# SELF-SCAN EXCLUSION: this lint's own basename (`lint-dead-command-recommendations.sh`) is
# excluded on the same FILE-ROLE register as the test-harness exclusion directly above -- see the
# header's own rationale (this file's comments document the exact shapes it detects, which makes
# every one of its own illustrative examples a guaranteed self-finding under a zero-tolerance,
# no-allowlist policy).
_FILTERED_FILES=()
for _f in "${FILES[@]}"; do
    _fb="$(basename "$_f")"
    case "$_fb" in
        test-*.sh|test_*.sh|lint-dead-command-recommendations.sh) continue ;;
        *) _FILTERED_FILES+=("$_f") ;;
    esac
done
FILES=("${_FILTERED_FILES[@]}")
unset _f _fb _FILTERED_FILES

# ---------------------------------------------------------------------------
# Layer 1: broad candidate pattern. Next:-or-Run (original shape) OR a `/name` token bounded on both
# sides by a non-path/non-word character (backtick, quote, colon, paren, whitespace, line-start/
# end) -- deliberately broad; Layer 2 narrows it. The boundary requirement is what keeps this from
# matching every multi-segment path and URL in the corpus at the Layer 1 stage already.
# ---------------------------------------------------------------------------
CANDIDATE_PATTERN='Next:|\<Run\>|(^|[[:space:]"`'\'':(])/[A-Za-z][A-Za-z0-9_-]*([[:space:]"`'\'':).,;]|$)'

# ---------------------------------------------------------------------------
# Layer 2b support: the widened-shape span-extraction regex (bash ERE, used with [[ =~ ]] so
# BASH_REMATCH gives direct capture groups -- precise in a way chaining `grep -oE` calls is not).
# Group 2 = command name, group 4 = flag (if any). The leading alternation `(^|[^/A-Za-z0-9_.-])`
# and trailing `([^/A-Za-z0-9_-]|$)` are the SAME structural "no second slash, complete word" rule
# documented in FALSE-POSITIVE EXCLUSIONS above -- a second `/` right after the command name (or
# right after its flag) is explicitly excluded from the terminator class, so POSIX leftmost-
# longest matching cannot complete the pattern by shrinking into the alphanumeric segment either;
# the whole match attempt simply fails and the span is never even a candidate.
# Two deliberate narrowings beyond the base "no second slash" rule, both measured necessities
# (see the real-corpus measurement recorded in the plan/summary), neither a per-item allowlist:
#   - the command name's FIRST character must be lowercase (`[a-z]`, not `[A-Za-z]`): every
#     command this system has ever had, live or retired, is lowercase-kebab (`/distill`,
#     /zotero`, `/merge`, `/talk`, ...) -- an upper-case-initial match is never a real command,
#     live or dead, and this one condition alone closes an entire false-positive class this
#     lint's own header comments and test fixtures generate purely by DISCUSSING the `Run`/`Next`
#     keywords and the `/README` exclusion in prose (`` `/Run` ``, `` /README ``) once `*.sh`
#     scanning reaches this lint's own source and test file.
#   - the identifier must be at least 2 characters (`[A-Za-z0-9_-]+`, not `*`): the shortest real
#     command name in this corpus is 2 characters (`/pr`); a 1-character match is reliably a sed/
#     awk substitution flag (`s/.../.../g`) or an HTML closing-tag name (`</a>`, `</p>`), never a
#     command.
#   - "." was added to both the leading and trailing boundary EXCLUSION classes (so it can no
#     longer itself serve as a boundary): a dot immediately after the identifier, with no other
#     delimiter, is reliably a filename extension (`/README.md`, `/system.slice`) or a cgroup/
#     path segment (`/user.slice/...`), never command-reference punctuation -- genuine sentence
#     punctuation after a real reference sits after the closing backtick/quote, not touching the
#     identifier directly.
WIDENED_SPAN_RE='(^|[^/A-Za-z0-9_.-])/([a-z][A-Za-z0-9_-]+)([[:space:]]+(--[A-Za-z][A-Za-z0-9-]*))?([^/.A-Za-z0-9_-]|$)'

# Three small, explicitly bounded, documented exception lists -- see FALSE-POSITIVE EXCLUSIONS
# above. Checked by exact name; never a path-prefix or substring test.
declare -A CLAUDE_CODE_BUILTINS=(
    [help]=1 [ide]=1 [clear]=1 [compact]=1 [config]=1 [cost]=1 [doctor]=1 [exit]=1 [export]=1
    [init]=1 [login]=1 [logout]=1 [mcp]=1 [memory]=1 [model]=1 [permissions]=1 [resume]=1
    [review]=1 [status]=1 [statusline]=1 [theme]=1 [vim]=1 [todos]=1 [usage]=1 [hooks]=1
    [terminal-setup]=1 [add-dir]=1 [agents]=1 [bug]=1 [pr-comments]=1 [output-style]=1
)
declare -A FS_PATH_PREFIXES=(
    [tmp]=1 [proc]=1 [dev]=1 [sys]=1 [bin]=1 [usr]=1 [etc]=1 [var]=1 [home]=1 [root]=1 [opt]=1
    [srv]=1 [lib]=1 [lib64]=1 [boot]=1 [media]=1 [mnt]=1 [run]=1 [sbin]=1
)
# GENERIC_PLACEHOLDER_WORDS: a documentation stand-in token (`/command`, `/something`) or a
# common English function word that surfaces only via the "`X`/word" alternate-phrasing idiom
# this corpus uses in prose (e.g. "`skill_link_artifacts`/the sanctioned helper", meaning
# "...or the sanctioned helper") -- never a real identifier anyone could invoke. `Run` (exact
# case) is this lint's OWN Layer 2a trigger word: once Layer 2a's normalization strips the
# backticks from the idiom "`Next:`/`Run`" (a cross-reference to the Next:-or-Run shape itself,
# not a recommendation), the result reads exactly like a genuine `Next: /Run` candidate, and
# because both the idiom's delimiters happen to be backticks on both ends it is indistinguishable
# from a fully-quoted reference by leading/trailing boundary alone -- an exact-case placeholder
# entry is the narrowest fix, since a real future command would be named lowercase `/run`.
declare -A GENERIC_PLACEHOLDER_WORDS=(
    [command]=1 [something]=1 [cmd]=1 [foo]=1 [bar]=1 [baz]=1 [example]=1
    [the]=1 [a]=1 [an]=1 [path]=1 [Run]=1
)
# KNOWN_EXTERNAL_API_ENDPOINTS: a REST endpoint path segment this corpus names repeatedly when
# documenting a THIRD-PARTY service this system calls (Sapience's knowledge-object ingest,
# Zotero's and the `translation-server` companion's search/children/extract routes) -- never a
# slash-command of this system's own, and the dispatch's own M2/M3 evidence lists these four by
# name as a recognized HTTP-endpoint class. Bounded and exact-match, the same register as
# CLAUDE_CODE_BUILTINS/FS_PATH_PREFIXES above, and a cheaper, more reliable alternative to trying
# to recognize every surrounding verb/service-name phrasing this corpus happens to use today.
declare -A KNOWN_EXTERNAL_API_ENDPOINTS=(
    [ingest-kos]=1 [search]=1 [children]=1 [extract]=1
)

# Q4 keyword set, unioned across Rule 1 (historical mention) and Rule 2 (absence assertion) --
# see the Q4 header section above for why these are one regex rather than two, and for the
# negated-test-assertion sub-case this regex deliberately does NOT need to reach (those lines are
# never candidates in the first place -- the dead command sits inside a quoted ERE pattern string
# with no boundary context this lint recognizes as a live reference). `historical`, `superseded`
# and `since been` were added after the measured corpus showed a sentence-initial `**Historical**:`
# or `**Superseded note**:` marker introducing exactly this kind of retired-command mention; the
# match against this regex is made case-insensitive at the call site (see is_false_positive_exclusion)
# so the sentence-initial capitalized form is reached without needing a second, duplicated
# lowercase/uppercase alternation here.
WIDENED_NEGATIVE_RE='moved|removed|no longer|not available|unavailable|deprecated|retired|previously named|was considered|there is no|never |the old |does not exist|no [^.]*(line|command)\b|historical|superseded|since been'
# RATE_DENOMINATOR_RE: a currency/count rate expression ("$250K+ /year", "10 requests/month") --
# the slash reads syntactically identical to a command reference, but a digit (optionally
# followed by a unit suffix and/or `+`) immediately preceding the span, paired with a known
# rate-denominator word, is structurally never a command. Tested against the full line rather
# than the single leading/trailing boundary character, since the digit can sit several characters
# before the slash (through a unit suffix or whitespace).
RATE_DENOMINATOR_RE='[0-9][A-Za-z]*\+?[[:space:]]*/(year|month|week|day|quarter|hour)([^A-Za-z]|$)'

# is_false_positive_exclusion CMD LINE: true if CMD is categorically excluded from enumeration
# (Claude Code built-in, bare filesystem path prefix, generic placeholder) or LINE is an HTTP/REST
# endpoint reference (an HTTP verb immediately before the span, or the word `endpoint` anywhere on
# the line), an HTML element reference (`<tag>`/`</tag>`), an anchor `href=` target (a website
# route, not a command -- the `web` extension's own domain is route paths, structurally
# indistinguishable from command syntax by shape alone), a `_redirects`-file-style redirect rule
# (`/old-path  /new-path  301`), or a Q4 historical/absence-assertion line.
# is_false_positive_exclusion CMD LINE LEADING TRAILING: LEADING and TRAILING are the exact
# boundary characters WIDENED_SPAN_RE matched immediately before/after this specific span (empty
# string for a match anchored at line-start/end) -- passed through so the two shape-level rules
# below (backtick-alternative idiom, awk/sed pattern-match) can tell "this span's own delimiter"
# apart from "an unrelated adjacent token", which a plain substring test on LINE cannot.
is_false_positive_exclusion() {
    local cmd="$1" line="$2" leading="${3:-}" trailing="${4:-}"
    local http_verb_re="(POST|GET|PUT|DELETE|PATCH)[[:space:]]+/${cmd}([^/A-Za-z0-9_-]|\$)"
    local html_tag_re="</?${cmd}[[:space:]/>]"
    local redirect_re='^[[:space:]]*/[A-Za-z0-9_-]+[[:space:]]+/[A-Za-z0-9_-]+[[:space:]]+[0-9]{3}[[:space:]]*$'
    local awk_pattern_action_re='^[[:space:]]*/[^/]*/[[:space:]]*\{'
    local awk_match_op_re='~[[:space:]]*/'"$cmd"'([^/A-Za-z0-9_-]|$)'
    local html_comment_re='^[[:space:]]*<!--.*-->[[:space:]]*$'

    [[ -n "${CLAUDE_CODE_BUILTINS[$cmd]+x}" ]] && return 0
    [[ -n "${FS_PATH_PREFIXES[$cmd]+x}" ]] && return 0
    [[ -n "${GENERIC_PLACEHOLDER_WORDS[$cmd]+x}" ]] && return 0
    [[ -n "${KNOWN_EXTERNAL_API_ENDPOINTS[$cmd]+x}" ]] && return 0
    [[ "$line" =~ $http_verb_re ]] && return 0
    [[ "$line" == *endpoint* || "$line" == *Endpoint* ]] && return 0
    [[ "$line" =~ $html_tag_re ]] && return 0
    local href_re='href[:=][[:space:]]*["'\'']/'"$cmd"
    [[ "$line" =~ $href_re ]] && return 0
    # Directory-tree ASCII-art diagram (box-drawing characters: the `web` extension's own
    # `astro-framework.md` renders a file-tree with `->` route annotations, e.g.
    # "about.astro -> /about") -- a route annotation inside tree art, never a command.
    [[ "$line" == *'├'* || "$line" == *'└'* || "$line" == *'│'* ]] && return 0
    [[ "$line" =~ $redirect_re ]] && return 0
    # Backtick-alternative idiom: "`X`/Y" meaning "X, or Y" in ordinary prose (never a command
    # reference) -- distinguished from a genuine fully-quoted `` `/cmd --flag` `` reference by
    # whether THIS span closes with its OWN backtick. A genuine reference's leading backtick is
    # ITS OWN opening delimiter and its trailing boundary is ALSO a backtick (both ends quoted);
    # the idiom's leading backtick is instead the CLOSING delimiter of the immediately preceding,
    # unrelated term, and the alternative word simply trails off into plain prose (no closing
    # backtick of its own). Confirmed against the measured corpus: every occurrence of this idiom
    # (`` `skill_link_artifacts`/the sanctioned helper ``, `` `notmuch dump`/Xapian-delve-level
    # inspection ``, `` `in_degree`/wave-assignment input ``, `` `generate-todo.sh`/template
    # change ``, `` `--proposals-file`/stdin ``) has leading="\`" and a non-backtick trailing;
    # every genuine reference this phase fixes (`` `/distill --meta` ``, `` `/zotero --setup` ``)
    # closes on both ends.
    [[ "$leading" == '`' && "$trailing" != '`' ]] && return 0
    # Quote-alternative idiom: the same "X/Y" construction, but delimited by a matching pair of
    # double- or single-quotes instead of backticks (e.g. `"proof omitted"/reference note`).
    [[ ( "$leading" == '"' || "$leading" == "'" ) && "$trailing" != "$leading" ]] && return 0
    # Colon-delimited label-alternative idiom: "label1:/label2:" (e.g. "allowed-tools:/mcp-
    # servers: forbidden", "goal:/tried:/failed:") -- a sentence enumerating alternative labels,
    # never a command reference. Both boundaries must be the colon itself, not merely non-word.
    [[ "$leading" == ':' && "$trailing" == ':' ]] && return 0
    # awk/sed pattern-match syntax: a bare `/pattern/ { action }` line, or an awk/grep match
    # operator `~ /pattern/` -- the enclosing slashes are regex delimiters, never a command
    # reference, even though the no-second-slash rule alone cannot tell the two apart (the
    # pattern-action line's OWN closing slash sits well past this span's trailing boundary, which
    # the colon inside `version-ok:begin` already satisfies).
    [[ "$line" =~ $awk_pattern_action_re ]] && return 0
    [[ "$line" =~ $awk_match_op_re ]] && return 0
    # A whole-line HTML comment (`<!-- /some-marker-name -->`) is a documentation anchor/marker
    # convention, never a command reference.
    [[ "$line" =~ $html_comment_re ]] && return 0
    # Currency/count rate expression ("$250K+ /year"): see RATE_DENOMINATOR_RE's own comment.
    [[ "$line" =~ $RATE_DENOMINATOR_RE ]] && return 0
    # Q4 historical/absence-assertion check, matched case-insensitively (scoped to this one test
    # via a saved/restored shopt, never left set globally) so a sentence-initial `**Historical**:`
    # or `**Superseded note**:` marker is reached without a second, duplicated keyword list.
    local _ifpe_nocasematch_was_set=0
    shopt -q nocasematch && _ifpe_nocasematch_was_set=1
    shopt -s nocasematch
    if [[ "$line" =~ $WIDENED_NEGATIVE_RE ]]; then
        [ "$_ifpe_nocasematch_was_set" -eq 0 ] && shopt -u nocasematch
        return 0
    fi
    [ "$_ifpe_nocasematch_was_set" -eq 0 ] && shopt -u nocasematch
    return 1
}

# classify_cmd_flag CMD FLAG [TEXT]: the enumeration + flag-acceptance classification shared by
# both the Next:-or-Run shape (Layer 2a) and the widened shape (Layer 2b). TEXT, when given, is
# the raw source line the candidate was extracted from -- used only for the builtin-cmd-ok marker
# check below, tested against the UNNORMALIZED text (never the backtick/emphasis-stripped form a
# caller may have normalized for its own regex matching), so the marker survives markdown
# emphasis stripping applied upstream. Echoes "VIOLATION:<command>",
# "VIOLATION_FLAG:<command>:<flag>", "EXEMPT_FLAG:<command>:<flag>", or
# "EXEMPT: /<command> is a defined command" or "EXEMPT: <reason>".
classify_cmd_flag() {
    local cmd="$1" flag="$2" text="${3:-}"

    # BUILT-IN COMMAND EXEMPTION (see header section of the same name for the full rationale):
    # a per-line, author-asserted marker naming no command anywhere in this script. Checked here,
    # shared by both Layer 2a and Layer 2b, strictly AFTER a candidate command name has already
    # been extracted (both call sites only reach this function once their own shapeless-line
    # early return has already fired), and strictly BEFORE the VALID_SET lookup immediately
    # below, so a marked-but-shapeless line still reports the shapeless reason, never this one.
    if [[ "$text" == *builtin-cmd-ok* ]]; then
        printf 'EXEMPT: line carries builtin-cmd-ok marker\n'
        return 0
    fi

    if [[ -z "${VALID_SET[$cmd]+x}" ]]; then
        printf 'VIOLATION:%s\n' "$cmd"
        return 0
    fi

    # NOTE: called from inside a command substitution subshell at every call site -- see the
    # ambiguity-reporting note at this function's callers; never mutate global state here.
    if [[ -n "$flag" ]]; then
        if command_accepts_flag "$cmd" "$flag"; then
            printf 'EXEMPT_FLAG:%s:%s\n' "$cmd" "$flag"
            return 0
        fi
        printf 'VIOLATION_FLAG:%s:%s\n' "$cmd" "$flag"
        return 0
    fi

    printf 'EXEMPT: /%s is a defined command\n' "$cmd"
    return 0
}

# ---------------------------------------------------------------------------
# Layer 2a: Next:-or-Run shape classification of a single candidate line (unchanged shape, now
# delegating enumeration/flag classification to classify_cmd_flag).
# Echoes "VIOLATION:<command>", "VIOLATION_FLAG:<command>:<flag>", "EXEMPT_FLAG:<command>:<flag>",
# or "EXEMPT: <reason>".
#
# PERFORMANCE (justifies gate 24's gate-registry.data timeout_s=90, cost_class=moderate): this
# normalization used to fork a `printf '%s' "$text" | tr -d '`*_'` subshell per candidate line
# (verified output-identical against the bash-native parameter expansion below on a string
# carrying all three stripped characters). Measured over the full corpus (4938 candidate lines at
# the time): 32.23s at loadavg 4.76 before this change; 18.87-26.84s (across three runs, loadavg
# 4.39-6.63) after. 90s was chosen over the measured worst case for headroom on a loaded host,
# taking gate 22's 170s for a comparably-sized full-corpus lint as precedent.
# ---------------------------------------------------------------------------
classify_line() {
    local text="$1"
    local norm
    norm="${text//[\`\*_]/}"

    local cmd="" flag=""
    if [[ "$norm" =~ Next:[[:space:]]*(Run[[:space:]]+)?/([A-Za-z][A-Za-z0-9_-]*)([[:space:]]+(--[A-Za-z][A-Za-z0-9-]*))? ]]; then
        cmd="${BASH_REMATCH[2]}"
        flag="${BASH_REMATCH[4]}"
    elif [[ "$norm" =~ (^|[^A-Za-z])Run[[:space:]]+/([A-Za-z][A-Za-z0-9_-]*)([[:space:]]+(--[A-Za-z][A-Za-z0-9-]*))? ]]; then
        cmd="${BASH_REMATCH[2]}"
        flag="${BASH_REMATCH[4]}"
    fi

    if [[ -z "$cmd" ]]; then
        printf 'EXEMPT: no Next:-or-Run recommendation shape on this line\n'
        return 0
    fi

    # Layer 2a now ALSO consults the four CATEGORICAL, cmd-only false-positive exclusion sets
    # Layer 2b has always had access to (CLAUDE_CODE_BUILTINS, FS_PATH_PREFIXES,
    # GENERIC_PLACEHOLDER_WORDS, KNOWN_EXTERNAL_API_ENDPOINTS) -- deliberately NOT the full
    # is_false_positive_exclusion (which also runs WIDENED_NEGATIVE_RE and the other LINE-content
    # heuristics against the whole line): a measured regression showed WIDENED_NEGATIVE_RE's
    # own "retired" keyword matching inside a candidate's OWN FLAG NAME (e.g. "Next: /fakecmd-434
    # --retired to proceed.") would falsely exempt a genuine violation, which
    # test-lint-dead-command-recommendations.sh's case 6 fixture is specifically pinned against.
    # The categorical sets carry no such risk since they match only the extracted $cmd itself.
    if [[ -n "${CLAUDE_CODE_BUILTINS[$cmd]+x}" ]] || [[ -n "${FS_PATH_PREFIXES[$cmd]+x}" ]] ||
       [[ -n "${GENERIC_PLACEHOLDER_WORDS[$cmd]+x}" ]] || [[ -n "${KNOWN_EXTERNAL_API_ENDPOINTS[$cmd]+x}" ]]; then
        printf 'EXEMPT: /%s is a false-positive exclusion (Layer 2a)\n' "$cmd"
        return 0
    fi

    classify_cmd_flag "$cmd" "$flag" "$text"
}

# ---------------------------------------------------------------------------
# Layer 2b: widened-shape span extraction + classification for a single candidate line. Prints one
# verdict line per structurally-valid span found (possibly zero, possibly more than one), in the
# same four-prefix vocabulary as classify_line, plus "SKIP:<reason>" for a span the false-positive
# exclusions above dropped before enumeration was even consulted (never counted as a candidate).
# ---------------------------------------------------------------------------
classify_widened_spans() {
    local line="$1"
    local remaining="$line"
    local guard=0

    while [[ "$remaining" =~ $WIDENED_SPAN_RE ]] && [[ $guard -lt 50 ]]; do
        guard=$((guard + 1))
        local leading="${BASH_REMATCH[1]}"
        local cmd="${BASH_REMATCH[2]}"
        local flag="${BASH_REMATCH[4]}"
        local trailing="${BASH_REMATCH[5]}"
        local whole="${BASH_REMATCH[0]}"

        if is_false_positive_exclusion "$cmd" "$line" "$leading" "$trailing"; then
            printf 'SKIP:%s\n' "$cmd"
        else
            classify_cmd_flag "$cmd" "$flag" "$line"
        fi

        [[ -z "$whole" ]] && break
        # Advance past "whole" MINUS its own trailing boundary character, leaving that character
        # in `remaining` so a chained delimiter (e.g. the middle colon in "goal:/tried:/failed:")
        # can serve as the NEXT span's own leading character too. Consuming the full "whole"
        # (the pre-existing behavior) silently drops every item after the first in such a chain,
        # since the trailing colon of item N is also the would-be leading colon of item N+1.
        local _consumed="$whole"
        [[ -n "$trailing" ]] && _consumed="${whole:0:${#whole}-${#trailing}}"
        remaining="${remaining#*"$_consumed"}"
    done
}

# ---------------------------------------------------------------------------
# Main scan
# ---------------------------------------------------------------------------
VIOLATIONS=0
CANDIDATES=0
FILES_CHECKED=0
FILES_WITH_VIOLATIONS=0
EXEMPTED=0

$QUIET || {
    echo "Checking dead-command-recommendation compliance..."
    echo "Scan roots: ${SCAN_PATHS[*]}"
    echo "Valid commands enumerated: ${#VALID_SET[@]}"
    echo ""
}

# process_verdict FILE LINENO TEXT VERDICT: shared handling of a single classify_cmd_flag-shaped
# verdict line (VIOLATION:/VIOLATION_FLAG:/EXEMPT_FLAG:/EXEMPT:/SKIP:), called from the OUTER,
# non-subshell loop so maybe_report_ambiguous_basename's state mutation persists. Mutates the
# caller's file_violations/CANDIDATES/EXEMPTED/VIOLATIONS counters by `declare -g`-free direct
# reference (bash globals -- this function is never itself run inside a command substitution).
process_verdict() {
    local file="$1" lineno="$2" text="$3" verdict="$4"
    if [[ "$verdict" == VIOLATION:* ]]; then
        local cmd="${verdict#VIOLATION:}"
        echo -e "${RED}[VIOLATION]${NC} $file:$lineno: /$cmd has no definition file | $text"
        file_violations=$((file_violations + 1))
        VIOLATIONS=$((VIOLATIONS + 1))
    elif [[ "$verdict" == VIOLATION_FLAG:* ]]; then
        local rest="${verdict#VIOLATION_FLAG:}"
        local cmd="${rest%%:*}"
        local flag="${rest#*:}"
        maybe_report_ambiguous_basename "$cmd"
        echo -e "${RED}[VIOLATION]${NC} $file:$lineno: /$cmd does not accept $flag | $text"
        file_violations=$((file_violations + 1))
        VIOLATIONS=$((VIOLATIONS + 1))
    elif [[ "$verdict" == EXEMPT_FLAG:* ]]; then
        local rest="${verdict#EXEMPT_FLAG:}"
        local cmd="${rest%%:*}"
        local flag="${rest#*:}"
        maybe_report_ambiguous_basename "$cmd"
        EXEMPTED=$((EXEMPTED + 1))
        $VERBOSE && echo -e "${YELLOW}[EXEMPT]${NC} $file:$lineno: /$cmd accepts $flag | $text"
    elif [[ "$verdict" == SKIP:* ]]; then
        local cmd="${verdict#SKIP:}"
        $VERBOSE && echo -e "${YELLOW}[EXEMPT]${NC} $file:$lineno: /$cmd is a false-positive exclusion (built-in/path-prefix/placeholder/endpoint/historical) | $text"
    else
        EXEMPTED=$((EXEMPTED + 1))
        $VERBOSE && echo -e "${YELLOW}[EXEMPT]${NC} $file:$lineno: ${verdict#EXEMPT: } | $text"
    fi
    # Explicit return: several branches above end in `$VERBOSE && echo ...`, whose exit status
    # when $VERBOSE is false is 1 (the exempted command, not a real failure). Under `set -e`,
    # that non-zero status is normally exempt mid-list ("except the command following the final
    # && or ||" per bash(1)) -- but once this whole if/elif chain is this FUNCTION's own last
    # executed construct, its exit status becomes process_verdict's return status, and THAT is
    # no longer inside any exempted context at the bare call site below. Confirmed by direct
    # repro: a function whose last statement is `$false_var && echo` kills the script with -e
    # when called as a bare statement, even though the same line at top-level script scope does
    # not. This return makes the function's status always 0, independent of the branch taken.
    return 0
}

for file in "${FILES[@]}"; do
    ((FILES_CHECKED++)) || true

    matches=""
    matches="$(grep -nE "$CANDIDATE_PATTERN" "$file" 2>/dev/null || true)"
    [[ -z "$matches" ]] && continue

    file_violations=0
    while IFS= read -r match; do
        [[ -z "$match" ]] && continue
        lineno="${match%%:*}"
        text="${match#*:}"
        text="${text#"${text%%[![:space:]]*}"}"

        # Layer 2a first (Next:-or-Run shape, unchanged). If it matches, Layer 2b is skipped for
        # this line to avoid double-reporting the same occurrence under both shapes.
        verdict="$(classify_line "$text")"
        if [[ "$verdict" != "EXEMPT: no Next:-or-Run recommendation shape on this line" ]]; then
            ((CANDIDATES++)) || true
            process_verdict "$file" "$lineno" "$text" "$verdict"
            continue
        fi

        # Layer 2b: the widened shape. A line can carry more than one structurally-valid span.
        widened_verdicts="$(classify_widened_spans "$text")"
        if [[ -z "$widened_verdicts" ]]; then
            ((CANDIDATES++)) || true
            $VERBOSE && echo -e "${YELLOW}[EXEMPT]${NC} $file:$lineno: no Next:-or-Run or backticked/shell-string command reference on this line | $text"
            EXEMPTED=$((EXEMPTED + 1))
            continue
        fi
        while IFS= read -r wverdict; do
            [[ -z "$wverdict" ]] && continue
            ((CANDIDATES++)) || true
            process_verdict "$file" "$lineno" "$text" "$wverdict"
        done <<< "$widened_verdicts"
    done <<< "$matches"

    if [[ $file_violations -gt 0 ]]; then
        ((FILES_WITH_VIOLATIONS++)) || true
    fi
done

print_ambiguous_findings() {
    [[ ${#AMBIGUOUS_FINDINGS[@]} -eq 0 ]] && return 0
    echo ""
    echo "Structural findings (Q2 -- ambiguous basenames, any-may-accept, not violations):"
    local line
    for line in "${AMBIGUOUS_FINDINGS[@]}"; do
        echo -e "${YELLOW}[FINDING]${NC} $line"
    done
}

if [[ $VIOLATIONS -eq 0 ]]; then
    $QUIET || {
        echo ""
        echo "================================"
        echo "Dead-Command-Recommendation Check Summary"
        echo "================================"
        echo "Files checked: $FILES_CHECKED"
        echo "Candidate lines scanned: $CANDIDATES"
        echo "Candidate lines exempted: $EXEMPTED"
        echo "Total violations: 0"
        echo -e "${GREEN}No recommendation names a command with no definition file.${NC}"
        print_ambiguous_findings
    }
    exit 0
fi

echo ""
echo "================================"
echo "Dead-Command-Recommendation Check Summary"
echo "================================"
echo "Files checked: $FILES_CHECKED"
echo "Files with violations: $FILES_WITH_VIOLATIONS"
echo "Candidate lines scanned: $CANDIDATES"
echo "Candidate lines exempted: $EXEMPTED"
echo "Total violations: $VIOLATIONS"
echo -e "${RED}Found $VIOLATIONS dead-command recommendation(s). See above for details.${NC}"
print_ambiguous_findings
echo ""
echo "Fix: retarget the recommendation onto /orchestrate, the only lifecycle driver that exists."
echo "Never invent a replacement command. Edit the source store under agent-system/extensions/ --"
echo ".claude/ is a generated artifact."
echo "A command existing but rejecting a named flag is fixed by naming the command that actually"
echo "accepts it -- never by inventing a new flag on the command named."
exit 1
