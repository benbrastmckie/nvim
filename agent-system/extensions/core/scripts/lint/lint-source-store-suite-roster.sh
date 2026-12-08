#!/usr/bin/env bash
# lint-source-store-suite-roster.sh - Detect a test suite that resolves its subject-under-test
# via `common_test_resolve_subject` in literal "source-store" mode (no deployed/external
# fallback) without a corresponding entry in run-all.sh's `SOURCE_STORE_REQUIRED_BASENAMES`
# roster, so a future suite cannot silently reintroduce the Symptom-1 defect class: a suite that
# fails unconditionally in a deploy consumer (one whose `core` extension resolves externally via
# `.claude-extensions.json`, no local `agent-system/` tree) rather than being centrally SKIPped
# there like every other roster member.
#
# CRITICAL DISTINCTION FROM GATE 29 (lint-test-root-resolution.sh)
# ------------------------------------------------------------------
# This lint's detection model is NOT Gate 29's. Gate 29 detects an UNCONDITIONAL FIXED-DEPTH
# WALK (a `cd ../../.. && pwd`-shaped repo-root computation that is correct only at one specific
# nesting depth, and silently wrong at any other) and steers the offending suite toward adopting
# `common_test_resolve_subject` as the fix. This lint instead assumes that migration already
# happened: it detects a suite that calls `common_test_resolve_subject` with a literal
# "source-store" mode argument (one of the two single-mode, no-fallback values the function
# offers -- see lib/common.sh) whose basename is absent from run-all.sh's own roster. The two
# classes merely share a symptom (a suite that fails unconditionally in a deploy consumer);
# conflating them is a real risk this lint exists partly to prevent -- both Gate 29 and this
# lint were initially suspected, at this defect's own discovery, of covering the same suite, and
# closer measurement found Gate 29 could never have flagged it, since it already used the
# sanctioned helper correctly. A suite flagged by Gate 29 is not yet using
# `common_test_resolve_subject` at all, so this lint cannot see it either way; a suite flagged by
# THIS lint already uses the sanctioned helper, just without a roster entry.
#
# WHY THIS LINT RESOLVES DEPLOY-TREE-FIRST WHILE GATES 27 AND 29 CANNOT
# -----------------------------------------------------------------------
# Gate 27 (lint-subject-resolution-declaration.sh) hardcodes
# `CORE_TESTS="$PROJECT_ROOT/agent-system/extensions/core/scripts/tests"` and Gate 29 walks a
# fixed depth assuming the source-store nesting -- both are therefore structurally
# source-store-only and SKIP in a deploy consumer (gate-registry.data's
# `requires_source_store true`). This lint's own two inputs -- a suite file's resolution mode,
# and the roster inside run-all.sh -- both exist in a DEPLOYED tree too (run-all.sh and every
# scripts/tests/*.sh file are deployed, not source-store-exclusive artifacts), so there is no
# structural reason to gate this lint to the source store. It is deliberately built
# consumer-reachable from the start: resolving its own scan corpus and its own roster source via
# `common_test_resolve_subject`'s "deploy-tree-first" mode (deployed tree preferred, source-store
# fallback), exactly so a future suite added in EITHER repository is checked against the roster
# that actually ships there.
#
# DETECTION MODEL
# ----------------
# For every `*.sh` file in the resolved tests directory: a VIOLATION is a file containing a
# line matching `common_test_resolve_subject[[:space:]]+"[^"]*"[[:space:]]+"source-store"` (the
# same detection ERE used to build the roster in the first place -- see run-all.sh's own header
# comment) whose basename is NOT a member of the roster parsed from the resolved run-all.sh's
# `SOURCE_STORE_REQUIRED_BASENAMES` array, UNLESS it carries a Layer-2 allowlist entry below.
#
# This is a file-level substring/regex check, the same blind-spot class lint-subject-resolution-
# declaration.sh and lint-verdict-extraction-anchoring.sh already document for themselves: it
# cannot distinguish a genuine call from a heredoc-embedded literal reproducing the same text
# (this lint's own test suite is allowlisted for exactly that reason), and it does not detect the
# OTHER unconditional-resolution shapes this defect class's own live measurement found (a
# hardcoded `agent-system/extensions/...` path read directly in a suite's body, as
# test-orchestrate-build-dispatch.sh's Group 13 and test-deploy-root-guard.sh's fixture (f)/(g)
# do) -- those suites are already in the roster from that measurement, and a NEW instance of
# that different shape is not something this lint's regex can see. This lint closes the
# "common_test_resolve_subject source-store, unrostered" instance of the defect class; it is not
# a general unconditional-source-store-dependency detector.
#
# Usage: lint-source-store-suite-roster.sh [--verbose] [--quiet] [path...]
#
#   path...    Optional. Files or directories to scan. A directory is scanned non-recursively
#              for *.sh files (the tests/ directory has no subdirectories). Defaults to the
#              deploy-tree-first-resolved tests directory (see RESOLUTION below).
#   --verbose  Report every exempted file too, tagged with its allowlist reason.
#   --quiet    Suppress the progress header and the all-clear summary. Violations are still
#              printed, and the failing summary is still printed, so a failing run is never
#              silent.
#
# RESOLUTION
# ----------
# Both the scan corpus and the roster source resolve from the SAME tree, chosen once via
# `common_test_resolve_subject "run-all.sh" "deploy-tree-first" <deployed> <source-store>`: the
# deployed `<repo-root>/.claude/scripts/tests/run-all.sh` if present, else the source-store
# `<repo-root>/agent-system/extensions/core/scripts/tests/run-all.sh`. `<repo-root>` is resolved
# via `common_test_repo_root` (git-aware: `git rev-parse --show-toplevel` first, never a
# fixed-depth walk -- the exact technique Gate 29 polices the ABSENCE of). The scan corpus is
# then that resolved run-all.sh's own directory -- never a second, independently-computed path --
# so the lint cannot silently diverge from the roster it is checking against.
#
# Exit codes:
#   0 - No unexcluded violations found
#   1 - One or more unexcluded violations found (each printed as a [VIOLATION] row naming the file)
#   2 - Script error (unresolvable repo root, missing shared library, roster not found, unreadable
#       scan path)

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

VERBOSE=false
QUIET=false
SCAN_PATHS=()

for arg in "$@"; do
  case "$arg" in
    --verbose) VERBOSE=true ;;
    --quiet) QUIET=true ;;
    --) ;;
    -*)
      echo "ERROR: unrecognized flag: $arg" >&2
      exit 2
      ;;
    *) SCAN_PATHS+=("$arg") ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ ! -f "${SCRIPT_DIR}/../lib/common.sh" ]]; then
  echo "ERROR: shared library not found at ${SCRIPT_DIR}/../lib/common.sh" >&2
  exit 2
fi
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR" 3)"
if [[ -z "$REPO_ROOT" ]]; then
  echo "ERROR: could not resolve repository root from $SCRIPT_DIR" >&2
  exit 2
fi

RUN_ALL_DEPLOYED="$REPO_ROOT/.claude/scripts/tests/run-all.sh"
RUN_ALL_STORE="$REPO_ROOT/agent-system/extensions/core/scripts/tests/run-all.sh"
RUN_ALL_PATH="$(common_test_resolve_subject "run-all.sh" "deploy-tree-first" "$RUN_ALL_DEPLOYED" "$RUN_ALL_STORE")" || {
  echo "ERROR: run-all.sh not found at either:" >&2
  echo "  $RUN_ALL_DEPLOYED" >&2
  echo "  $RUN_ALL_STORE" >&2
  exit 2
}
TESTS_DIR="$(cd "$(dirname "$RUN_ALL_PATH")" && pwd)"

if [[ ${#SCAN_PATHS[@]} -eq 0 ]]; then
  SCAN_PATHS=("$TESTS_DIR")
fi

# ---------------------------------------------------------------------------
# Parse the roster: SOURCE_STORE_REQUIRED_BASENAMES=( "a.sh" "b.sh" ... ) from the resolved
# run-all.sh. Never a second, hardcoded copy of the list.
# ---------------------------------------------------------------------------
ROSTER=()
while IFS= read -r _roster_line; do
  [[ -n "$_roster_line" ]] && ROSTER+=("$_roster_line")
done < <(awk '
  /^SOURCE_STORE_REQUIRED_BASENAMES=\(/ { in_array=1; next }
  in_array && /^\)/ { in_array=0; next }
  in_array {
    line=$0
    gsub(/^[[:space:]]+/, "", line)
    gsub(/[[:space:]]+$/, "", line)
    gsub(/^"/, "", line)
    gsub(/"$/, "", line)
    if (line != "") print line
  }
' "$RUN_ALL_PATH")
unset _roster_line

if [[ ${#ROSTER[@]} -eq 0 ]]; then
  echo "ERROR: SOURCE_STORE_REQUIRED_BASENAMES array not found or empty in $RUN_ALL_PATH" >&2
  exit 2
fi

is_rostered() {
  local base="$1" n
  for n in "${ROSTER[@]}"; do
    [[ "$base" == "$n" ]] && return 0
  done
  return 1
}

# ---------------------------------------------------------------------------
# Layer 2: file-level allowlist. Every entry is "<basename>|<reason>". Seeded from this defect
# class's own live measurement in a real deploy consumer, 2026-12-08 (see run-all.sh's own
# header comment for the full per-suite citations this allowlist's reasons summarize).
# ---------------------------------------------------------------------------
EXCLUDED_BASENAMES=(
  "test-lint-source-store-suite-roster.sh|permanent: this lint's own fixture test necessarily reproduces the detected call shape in heredoc-embedded literal strings to prove the lint detects it, mirroring lint-subject-resolution-declaration.sh's own self-exemption"
  "test-common-lib.sh|permanent: this is common_test_resolve_subject's own regression suite, exercising the function directly against synthetic fixture paths as the function under test, never as a genuine subject-resolution call -- not a real instance of the defect class"
  "test-generate-context-line-counts.sh|measured PASS in a real deploy consumer, 2026-12-08"
  "test-handoff-reader-parity.sh|measured PASS in a real deploy consumer, 2026-12-08"
  "test-index-entries-schema.sh|measured PASS in a real deploy consumer, 2026-12-08"
  "test-install-uninstall-extension.sh|measured PASS in a real deploy consumer, 2026-12-08"
  "test-migrate-roadmap-next-to-state.sh|measured PASS in a real deploy consumer, 2026-12-08"
  "test-migrate-roadmap-to-milestones.sh|measured PASS in a real deploy consumer, 2026-12-08"
  "test-orchestrate-route-verdict-census.sh|measured PASS in a real deploy consumer, 2026-12-08"
  "test-reap-tmp-sweep.sh|measured PASS in a real deploy consumer, 2026-12-08"
  "test-redeploy-remedy-lib.sh|measured PASS in a real deploy consumer, 2026-12-08"
  "test-skill-base-lifecycle.sh|measured PASS in a real deploy consumer, 2026-12-08"
  "test-system-defect-record-signal-b.sh|measured PASS in a real deploy consumer, 2026-12-08"
  "test-todo-archived-projects-scan.sh|measured PASS in a real deploy consumer, 2026-12-08"
  "test-todo-move-pair-staging.sh|measured PASS in a real deploy consumer, 2026-12-08"
  "test-validate-artifact.sh|measured PASS in a real deploy consumer, 2026-12-08"
  "test-validate-handoff.sh|measured PASS in a real deploy consumer, 2026-12-08; originally flagged by research as a pattern-matching-yet-passing suite"
  "test-validate-return-meta.sh|measured PASS in a real deploy consumer, 2026-12-08"
  "test-validate-state.sh|measured PASS in a real deploy consumer, 2026-12-08"
)

is_excluded() {
  local base="$1" entry entry_base
  for entry in "${EXCLUDED_BASENAMES[@]}"; do
    entry_base="${entry%%|*}"
    [[ "$base" == "$entry_base" ]] && return 0
  done
  return 1
}

excluded_reason() {
  local base="$1" entry entry_base entry_reason
  for entry in "${EXCLUDED_BASENAMES[@]}"; do
    entry_base="${entry%%|*}"
    entry_reason="${entry#*|}"
    if [[ "$base" == "$entry_base" ]]; then
      printf '%s\n' "$entry_reason"
      return 0
    fi
  done
  printf '%s\n' "(no reason on file)"
  return 0
}

SOURCE_STORE_MODE_RE='common_test_resolve_subject[[:space:]]+"[^"]*"[[:space:]]+"source-store"'

# ---------------------------------------------------------------------------
# Collect files to scan
# ---------------------------------------------------------------------------
FILES=()
for _p in "${SCAN_PATHS[@]}"; do
  if [[ -d "$_p" ]]; then
    while IFS= read -r _f; do
      [[ -n "$_f" ]] && FILES+=("$_f")
    done < <(find "$_p" -maxdepth 1 -type f -name '*.sh' 2>/dev/null | sort)
  elif [[ -f "$_p" ]]; then
    FILES+=("$_p")
  else
    echo "ERROR: scan path not found: $_p" >&2
    exit 2
  fi
done
unset _p _f

# ---------------------------------------------------------------------------
# Main scan
# ---------------------------------------------------------------------------
VIOLATIONS=0
FILES_CHECKED=0
EXEMPTED=0

$QUIET || {
  echo "Checking source-store suite roster correspondence..."
  echo "Resolved run-all.sh: $RUN_ALL_PATH"
  echo "Scan roots: ${SCAN_PATHS[*]}"
  echo "Roster size: ${#ROSTER[@]}"
  echo ""
}

for file in "${FILES[@]}"; do
  ((FILES_CHECKED++)) || true
  base="$(basename "$file")"

  grep -qE "$SOURCE_STORE_MODE_RE" "$file" 2>/dev/null || continue

  is_rostered "$base" && continue

  if is_excluded "$base"; then
    ((EXEMPTED++)) || true
    $VERBOSE && echo -e "${YELLOW}[EXEMPT]${NC} $file: $(excluded_reason "$base")"
    continue
  fi

  echo -e "${RED}[VIOLATION]${NC} $file"
  echo "  Discovered a literal \"source-store\"-mode common_test_resolve_subject call with no"
  echo "  roster entry in SOURCE_STORE_REQUIRED_BASENAMES. Adding a suite with this resolution"
  echo "  shape must be a run-all.sh roster edit: add \"$base\" to SOURCE_STORE_REQUIRED_BASENAMES"
  echo "  (if it genuinely cannot run without a local source store), or add a Layer-2 allowlist"
  echo "  entry to this lint naming the suite's measured-PASS evidence (if it does not)."
  ((VIOLATIONS++)) || true
done

if [[ $VIOLATIONS -eq 0 ]]; then
  $QUIET || {
    echo ""
    echo "================================"
    echo "Source-Store Suite Roster Check Summary"
    echo "================================"
    echo "Files checked: $FILES_CHECKED"
    echo "Files exempted: $EXEMPTED"
    echo "Total violations: 0"
    echo -e "${GREEN}Every source-store-mode subject-resolution call has a roster or allowlist entry.${NC}"
  }
  exit 0
fi

echo ""
echo "================================"
echo "Source-Store Suite Roster Check Summary"
echo "================================"
echo "Files checked: $FILES_CHECKED"
echo "Files exempted: $EXEMPTED"
echo "Total violations: $VIOLATIONS"
echo -e "${RED}Found $VIOLATIONS unrostered source-store-mode subject-resolution site(s). See above.${NC}"
exit 1
