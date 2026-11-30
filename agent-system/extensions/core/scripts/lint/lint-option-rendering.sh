#!/usr/bin/env bash
# lint-option-rendering.sh - Detect a source-store file re-implementing option-rendering logic
# that scripts/lib/option-render.jq (the single executable definition) and
# context/standards/interactive-selection.md's "## Option Rendering Helper" section (the textual
# convention a markdown-authored call site follows instead) already own.
#
# WHY THIS EXISTS
# ----------------
# Before this module existed, the same operator decision ("pick which of these items become
# tasks") was rendered independently at five call sites, and two of them drifted from each other
# on the truncation width alone (50 vs 60) with no mechanism catching it. A documented-convention-
# only fix for the three markdown sites was judged likely to drift again for exactly that reason
# (the 50-vs-60 split IS the evidence). This lint is the mechanical enforcement: it catches a
# drifted width literal, a bare character-slice label (the structural shape of the historical
# defect), and a lowercase severity token escaping into a rendered description, at every site in
# the scanned corpus, not just the five this authoring task touched.
#
# THREE VIOLATION CLASSES
# ------------------------
#   1. DRIFTED_WIDTH: a line mentioning truncation (the words "truncat", "label_width", or
#      "word-boundary") that also contains a bare numeric literal other than 60 (the module's own
#      `label_width` constant). The module's own defining line (`def label_width: 60;`) and any
#      line whose only number is 60 are never flagged -- only a literal OTHER than 60 appearing
#      in a truncation context is a violation.
#   2. BARE_SLICE: a Python/jq-style bracket slice (`[0:N]`, `[:N]`) applied either to a bare `.`
#      (jq slicing the whole piped value, e.g. `.[0:60]`) or to a `desc`/`description`/`label`-
#      named identifier (e.g. `description[:60]`, `label[0:50]`) -- the exact shape of the
#      historical `description[:60]` defect -- AND the same line also carries independent
#      option-context evidence (see CONTEXT_LOOSE_RE below). An ARRAY-oriented slice on an
#      unrelated identifier (e.g. `$file_list[0:3]`, `group_file_list`'s own first-three-files
#      slice, or a bare `.[0:N]` with no option-context evidence on the line) does not match this
#      pattern and is not a violation -- it is not building a truncated label at all.
#   3. LOWERCASE_SEVERITY: a line that interpolates a `severity`-named value directly into a
#      string (Python f-string `{severity}`, jq string interpolation `\(.severity)`/`\($severity)`,
#      or shell `"$severity"`) WITHOUT also routing it through `severity_label` (module) or
#      `Severity` (Title-Case, the standard's own vocabulary) on the SAME line, AND with
#      independent option-context evidence on the line -- the exact shape of the historical
#      lowercase `f"{severity} | {loc} | From: {group_label}"` defect, as distinct from an
#      unrelated `$severity`-named shell/jq variable used for a different purpose entirely (an
#      issue record, a presentation-critique rubric, a `case "$severity" in` dispatch).
#
# Classes 1 and 3 additionally require the SAME line to carry positive evidence that it is
# actually building an AskUserQuestion option (CONTEXT_STRICT_RE / CONTEXT_LOOSE_RE below) --
# measured directly against the full source store, "truncat"/severity/bracket-slice tokens recur
# throughout this codebase for reasons that have nothing to do with an option's label or
# description, and would otherwise make this regex-only lint cry wolf on code this task's own
# non-goals leave untouched.
#
# KNOWN LIMITATION (stated plainly, matching the precedent set by
# lint-subject-resolution-declaration.sh and lint-verdict-extraction-anchoring.sh)
# ------------------------------------------------------------------------------------------------
# This is a regex-only, LINE-level (not AST-level) content lint. It cannot distinguish two
# unrelated statements that each happen to trip a different class's token on the same line, and
# it cannot catch a variable-indirected construction (a slice or interpolation assembled through
# an intermediate variable before being embedded). It is a guardrail against the three known bad
# shapes recurring, not a proof that every option-rendering site in the corpus is helper-routed.
#
# SCAN CORPUS
# -----------
# Default: the SEVEN enumerated files this convention actually governs -- the module
# (scripts/lib/option-render.jq), the standard (context/standards/interactive-selection.md), and
# the five adopting sites (scripts/tier-selection.sh, skills/skill-fix-it/SKILL.md,
# context/workflows/meta-interview.md, skills/skill-spawn/SKILL.md, commands/slice.md) -- never a
# directory walk.
# Measured directly: even scoped to the `core` extension alone, a directory-walk default still
# cried wolf on unrelated same-extension code (a task-order renderer's own 65-char description
# budget, a cache-entry truncation test, an issue record's $severity field), and widened one
# notch further (the whole agent-system/extensions/ tree) it also caught a genuine but
# out-of-scope pre-existing convention violation in another extension's own option-building code
# (cslib's skill-cslib-vet) that this task's non-goals never named and never adopted the helper
# at. An enumerated default is the only shape that reaches exactly what Phases 1-5 of this
# convention's authoring record actually touched, with zero scope creep either direction. An
# explicit path argument still scans anywhere (a directory, the whole source store, a single
# file) for a deliberate future audit or adoption elsewhere -- this default is deliberately
# narrow, not a ceiling on what the lint CAN scan.
#
# Usage: lint-option-rendering.sh [--verbose] [--quiet] [path...]
#
#   path...    Optional. Files or directories to scan. Defaults to the seven enumerated files
#              above under the source store.
#   --verbose  Report every exempted file too, tagged with its allowlist reason.
#   --quiet    Suppress the progress header and the all-clear summary. Violations are still
#              printed, and the failing summary is still printed, so a failing run is never
#              silent.
#
# Exit codes:
#   0 - No unexcluded violations found
#   1 - One or more unexcluded violations found (each printed as a [VIOLATION] row)
#   2 - Script error (unresolvable project root, missing shared library, unreadable scan path)

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

VERBOSE=false
QUIET=false
SCAN_PATHS=()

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

lint_corpus_scan_parse_flags SCAN_PATHS VERBOSE QUIET -- "$@" || exit 2

# Root resolution -- same walk-up-until-source-store-found strategy as
# lint-subject-resolution-declaration.sh, since this script also runs directly from the source
# store, where a fixed-depth common_repo_root walk would land in the wrong place.
resolve_project_root() {
    local candidate
    candidate="$(common_repo_root "$SCRIPT_DIR" 3)"
    if [[ -n "$candidate" && -d "$candidate/agent-system/extensions" ]]; then
        printf '%s\n' "$candidate"
        return 0
    fi

    local dir="$SCRIPT_DIR"
    local i=0
    while [[ $i -lt 8 ]]; do
        dir="$(cd "$dir/.." 2>/dev/null && pwd)" || break
        [[ -z "$dir" || "$dir" == "/" ]] && break
        if [[ -d "$dir/agent-system/extensions" ]]; then
            printf '%s\n' "$dir"
            return 0
        fi
        i=$((i + 1))
    done

    printf '%s\n' "$candidate"
    return 0
}

PROJECT_ROOT="$(resolve_project_root)"
CORE_EXT="$PROJECT_ROOT/agent-system/extensions/core"
GIT_EXT="$PROJECT_ROOT/agent-system/extensions/git"

# The seven enumerated files this convention governs -- see "SCAN CORPUS" above for why this is a
# fixed list, never a directory walk, for the no-argument default case. commands/slice.md moved
# from core to the git extension (the user-only git surfaces extraction); this entry follows it
# there rather than tracking a stale core-rooted path.
DEFAULT_FILES=(
    "$CORE_EXT/scripts/lib/option-render.jq"
    "$CORE_EXT/context/standards/interactive-selection.md"
    "$CORE_EXT/scripts/tier-selection.sh"
    "$CORE_EXT/skills/skill-fix-it/SKILL.md"
    "$CORE_EXT/context/workflows/meta-interview.md"
    "$CORE_EXT/skills/skill-spawn/SKILL.md"
    "$GIT_EXT/commands/slice.md"
)

USING_DEFAULT=false
if [[ ${#SCAN_PATHS[@]} -eq 0 ]]; then
    USING_DEFAULT=true
    for _dflt in "${DEFAULT_FILES[@]}"; do
        if [[ ! -f "$_dflt" ]]; then
            echo "ERROR: default scan file not found: $_dflt" >&2
            echo "       Pass explicit path arguments, or run from a checkout containing the source store." >&2
            exit 2
        fi
    done
    unset _dflt
fi

# ---------------------------------------------------------------------------
# Layer 2: file-level allowlist. Every entry is "<repo-relative-path>|<one-line reason>". Empty
# at authoring time -- no site in this corpus needs an exception. A future legitimate exception
# (e.g. a fixture test whose seeded-violation strings necessarily reproduce the bad shapes to
# prove detection, matching lint-subject-resolution-declaration.sh's own self-exemption
# precedent) is added here with its own stated reason, never by weakening a detection regex.
# ---------------------------------------------------------------------------
EXCLUDED_FILES=(
    "agent-system/extensions/core/scripts/tests/test-lint-option-rendering.sh|permanent: this suite's own seeded-violation fixtures are heredoc-embedded literal strings reproducing all three bad shapes, necessarily present in its own source to prove the lint detects them"
    "agent-system/extensions/core/scripts/lint/lint-option-rendering.sh|permanent: this lint's own header comments necessarily quote the exact historical defect shapes (description[:60], {severity} interpolation) as illustrative examples of what it detects, in prose, not as a real option-rendering call site"

# --- Pre-existing, out-of-scope sites found by a deliberate whole-source-store audit (NOT this
# convention's own default scan -- see "SCAN CORPUS" above). Each is a genuine match for one of
# the three violation classes, measured directly, but none is among the five adopting sites this
# authoring task named, and none was created or touched by this task. Recorded here, visibly,
# rather than silently widening this lint's default scope or silently ignoring a real audit
# finding -- a future task adopting the convention at any of these sites removes its entry here
# in the same commit. ---
    "agent-system/extensions/core/commands/review.md|out-of-scope (pre-existing): this {severity}/{description} pair is a review-finding TASK-DESCRIPTION content template (the text written into a created task's own description field), not an AskUserQuestion option -- unrelated to this convention"
    "agent-system/extensions/cslib/skills/skill-cslib-vet/SKILL.md|out-of-scope (pre-existing): a lowercase {severity} rendered into an AskUserQuestion option label in the cslib extension, structurally the same defect class this task fixed at its five named core sites, but cslib was never named as an adopting site by this task's Goals/Files-to-modify"
    "agent-system/extensions/literature/skills/skill-cite/SKILL.md|out-of-scope (pre-existing): a drifted truncation width (50, not 60) in the literature extension's citation-review option descriptions, structurally the same defect class this task fixed at its five named core sites, but skill-cite was never named as an adopting site by this task's Goals/Files-to-modify"
    "agent-system/extensions/present/skills/skill-slide-critic/SKILL.md|out-of-scope (pre-existing): a lowercase {severity} rendered directly into a slide-critique finding-line template in the present extension, not an AskUserQuestion option at all (a report-formatting template), and never named as an adopting site by this task's Goals/Files-to-modify"
)

is_excluded_file() {
    local file="$1"
    local rel="${file#"$PROJECT_ROOT"/}"
    local entry entry_path
    for entry in "${EXCLUDED_FILES[@]}"; do
        entry_path="${entry%%|*}"
        [[ "$rel" == "$entry_path" ]] && return 0
        [[ "$file" == */"$entry_path" ]] && return 0
    done
    return 1
}

excluded_reason() {
    local file="$1"
    local rel="${file#"$PROJECT_ROOT"/}"
    local entry entry_path entry_reason
    for entry in "${EXCLUDED_FILES[@]}"; do
        entry_path="${entry%%|*}"
        entry_reason="${entry#*|}"
        if [[ "$rel" == "$entry_path" ]] || [[ "$file" == */"$entry_path" ]]; then
            printf '%s\n' "$entry_reason"
            return 0
        fi
    done
    printf '%s\n' "(no reason on file)"
    return 0
}

# ---------------------------------------------------------------------------
# Layer 1: structural detection, per line
# ---------------------------------------------------------------------------

# The module's own canonical defining line is never a violation regardless of what it contains.
MODULE_BASENAME="option-render.jq"
CANON_DEFINE_RE='^[[:space:]]*def[[:space:]]+label_width[[:space:]]*:[[:space:]]*60[[:space:]]*;'

WIDTH_CONTEXT_RE='[Tt]runcat|label_width|word-boundary'
SLICE_NAMED_RE='(desc(ription)?|label)[A-Za-z0-9_]*\[(0)?:[0-9]+\]'
SLICE_BARE_DOT_RE='(^|[^A-Za-z0-9_$.])\.\[(0)?:[0-9]+\]'
SEVERITY_INTERP_RE='\{severity\}|\$\{?severity\}?\b|\(\.severity\)|\(\$severity\)'
SEVERITY_LABEL_RE='[Ss]everity_label|Severity'

# CONTEXT_*_RE: every one of the three classes additionally requires the SAME line to carry
# positive evidence that it is actually building an AskUserQuestion option -- not merely the word
# "truncate" or a bracket slice or a $severity variable occurring anywhere for an unrelated
# reason. Measured directly against the full source store: "truncat"/severity/bracket-slice
# tokens recur throughout this codebase for reasons that have nothing to do with an option's
# label or description (a task-order renderer's own unrelated 65-char budget, a cache-entry
# truncation test, a roadmap line-length bound, an issue record's $severity field, a
# presentation-critique rubric's {severity} placeholder) -- none of those lines carry either
# context marker below, so requiring one is what keeps this lint from crying wolf on code this
# task's own non-goals leave untouched, while still catching the three historical shapes.
#
# Two DIFFERENT strictness levels, not one shared pattern:
#   CONTEXT_STRICT_RE (Class 1, width literal): requires a QUOTED JSON key ("description"/
#     "label"/"options") or explicit vocabulary (AskUserQuestion, multiSelect, render_option,
#     label_width, truncate_label, severity_label). A bare, unquoted prose use of the word
#     "description" (e.g. a code comment reading "escaped description respects the 65-char
#     budget") must NOT satisfy this -- that prose pattern is exactly what produced the
#     unrelated false positives this class's design measured.
#   CONTEXT_LOOSE_RE (Class 2 slice, Class 3 severity): additionally accepts the BARE,
#     unquoted identifiers `description`/`label`/`desc_str` -- the historical Python defect's
#     own `description[:60]` bare-slice and `desc_str = f"{severity} | ..."` interpolation used
#     unquoted identifiers, never a quoted JSON key, so Class 2/3 would miss their own namesake
#     defect under the strict form.
CONTEXT_STRICT_RE='"description"|"label"|"options"|AskUserQuestion|multiSelect|render_option|label_width|truncate_label|severity_label'
CONTEXT_LOOSE_RE='"description"|"label"|"options"|\bdescription\b|\blabel\b|desc_str|AskUserQuestion|multiSelect|render_option|severity_label'

# Echoes zero or more of: DRIFTED_WIDTH BARE_SLICE LOWERCASE_SEVERITY, one per matching LINE,
# as "CLASS:lineno:line" triples (newline-separated).
classify_file() {
    local f="$1"
    local base
    base="$(basename "$f")"
    local lineno line

    while IFS= read -r lineno_line; do
        lineno="${lineno_line%%:*}"
        line="${lineno_line#*:}"

        # Class 1: DRIFTED_WIDTH (requires CONTEXT_STRICT_RE -- see that variable's header)
        if [[ "$line" =~ $CONTEXT_STRICT_RE ]] && { [[ "$base" != "$MODULE_BASENAME" ]] || ! [[ "$line" =~ $CANON_DEFINE_RE ]]; }; then
            if [[ "$line" =~ $WIDTH_CONTEXT_RE ]]; then
                # Only a 2+-digit literal is treated as a candidate width (a real truncation
                # width is never single-digit; a stray lone digit near these context words --
                # an illustrative slice-syntax example, or an unrelated numeric suffix/index --
                # is not a width literal at all and must not be flagged).
                local nums
                nums="$(grep -oE '[0-9]{2,}' <<<"$line" || true)"
                if [[ -n "$nums" ]]; then
                    local n drifted=false
                    while IFS= read -r n; do
                        [[ "$n" != "60" ]] && drifted=true
                    done <<<"$nums"
                    $drifted && printf 'DRIFTED_WIDTH:%s:%s\n' "$lineno" "$line"
                fi
            fi
        fi

        # Class 2: BARE_SLICE (requires CONTEXT_LOOSE_RE -- see that variable's header)
        if [[ "$line" =~ $CONTEXT_LOOSE_RE ]] && { [[ "$line" =~ $SLICE_NAMED_RE ]] || [[ "$line" =~ $SLICE_BARE_DOT_RE ]]; }; then
            printf 'BARE_SLICE:%s:%s\n' "$lineno" "$line"
        fi

        # Class 3: LOWERCASE_SEVERITY (requires CONTEXT_LOOSE_RE -- see that variable's header)
        if [[ "$line" =~ $CONTEXT_LOOSE_RE ]] && [[ "$line" =~ $SEVERITY_INTERP_RE ]] && ! [[ "$line" =~ $SEVERITY_LABEL_RE ]]; then
            printf 'LOWERCASE_SEVERITY:%s:%s\n' "$lineno" "$line"
        fi
    done < <(grep -n '' "$f" 2>/dev/null || true)
}

violation_message() {
    case "$1" in
        DRIFTED_WIDTH)
            printf '%s\n' "truncation-context line carries a width literal other than the module's own label_width constant (60) -- route through scripts/lib/option-render.jq's truncate_label(width) instead of a second magic number"
            ;;
        BARE_SLICE)
            printf '%s\n' "bare character-slice label/description expression with no word-boundary check -- route through scripts/lib/option-render.jq's truncate_label(width) instead"
            ;;
        LOWERCASE_SEVERITY)
            printf '%s\n' "a severity value is interpolated directly into a string without Title-Case rendering -- route through scripts/lib/option-render.jq's severity_label instead"
            ;;
    esac
}

# ---------------------------------------------------------------------------
# Collect files to scan: the fixed enumerated list for the no-argument default case (never a
# directory walk -- see "SCAN CORPUS" above), or the shared corpus-enumeration helper (*.sh,
# *.jq, *.md under the resolved scan paths) for an explicit path/directory argument.
# ---------------------------------------------------------------------------
FILES=()
if $USING_DEFAULT; then
    FILES=("${DEFAULT_FILES[@]}")
else
    lint_corpus_scan_collect_files FILES "" '*.sh' '*.jq' '*.md' -- "${SCAN_PATHS[@]}" || exit 2
fi

# ---------------------------------------------------------------------------
# Main scan
# ---------------------------------------------------------------------------
VIOLATIONS=0
FILES_CHECKED=0
FILES_WITH_VIOLATIONS=0
EXEMPTED=0

$QUIET || {
    echo "Checking option-rendering convention compliance..."
    if $USING_DEFAULT; then
        echo "Scan roots: (default: the seven enumerated option-rendering files)"
    else
        echo "Scan roots: ${SCAN_PATHS[*]}"
    fi
    echo ""
}

for file in "${FILES[@]}"; do
    ((FILES_CHECKED++)) || true

    hits="$(classify_file "$file")"
    if [[ -z "$hits" ]]; then
        continue
    fi

    if is_excluded_file "$file"; then
        ((EXEMPTED++)) || true
        $VERBOSE && echo -e "${YELLOW}[EXEMPT]${NC} $file: $(excluded_reason "$file")"
        continue
    fi

    file_violations=0
    while IFS= read -r hit; do
        [[ -z "$hit" ]] && continue
        class="${hit%%:*}"
        rest="${hit#*:}"
        lineno="${rest%%:*}"
        content="${rest#*:}"
        echo -e "${RED}[VIOLATION]${NC} $file:$lineno: $(violation_message "$class")"
        $VERBOSE && echo "    $content"
        ((file_violations++)) || true
        ((VIOLATIONS++)) || true
    done <<<"$hits"
    [[ $file_violations -gt 0 ]] && ((FILES_WITH_VIOLATIONS++)) || true
done

if [[ $VIOLATIONS -eq 0 ]]; then
    $QUIET || {
        echo ""
        echo "================================"
        echo "Option-Rendering Convention Check Summary"
        echo "================================"
        echo "Files checked: $FILES_CHECKED"
        echo "Files exempted: $EXEMPTED"
        echo "Total violations: 0"
        echo -e "${GREEN}No drifted width literal, bare character-slice label, or lowercase severity token found.${NC}"
    }
    exit 0
fi

echo ""
echo "================================"
echo "Option-Rendering Convention Check Summary"
echo "================================"
echo "Files checked: $FILES_CHECKED"
echo "Files with violations: $FILES_WITH_VIOLATIONS"
echo "Files exempted: $EXEMPTED"
echo "Total violations: $VIOLATIONS"
echo -e "${RED}Found $VIOLATIONS option-rendering convention violation(s). See above for details.${NC}"
echo ""
echo "Fix: route the site through scripts/lib/option-render.jq (code call site) or cite"
echo "context/standards/interactive-selection.md's '## Option Rendering Helper' section"
echo "(markdown-authored call site) instead of restating a width, slice, or severity literal."
echo "Edit the source store under agent-system/extensions/ -- .claude/ is a generated artifact."
exit 1
