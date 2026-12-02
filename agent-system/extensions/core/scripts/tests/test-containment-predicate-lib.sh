#!/usr/bin/env bash
# test-containment-predicate-lib.sh - Regression suite for lib/containment-predicate-lib.sh, the
# shared boundary-correct, trailing-slash-normalizing file_scope Containment predicate consumed
# by orchestrate-cycle-postflight.sh (site 1) and git-commit-scoped.sh (site 3).
#
# Structural model: test-engine-written-state-paths-lib.sh's library-direct testing style
# (source the real library directly in this shell -- not a subshell, since each case below
# rebinds the same scope-array variable and calls the exported function against it via a bash
# nameref). No jq dependency: this library is pure bash string/case-pattern matching.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error
# (library not found).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

LIB="$(common_test_resolve_subject "containment-predicate-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/containment-predicate-lib.sh" \
  "$SCRIPT_DIR/../lib/containment-predicate-lib.sh")" || exit 2
common_test_declare_subject "$LIB"

PASSED=0
FAILED=0

common_test_info "Using library: $LIB"

# shellcheck disable=SC1090
source "$LIB"

# assert_in <label> <candidate> -- SCOPE_ARR must already be set by the caller.
assert_in() {
  local label="$1" candidate="$2"
  if containment_predicate_is_contained "$candidate" SCOPE_ARR; then
    common_test_pass "$label"
  else
    common_test_fail "$label" "candidate='${candidate}' scope=(${SCOPE_ARR[*]}) expected IN, got OUT"
  fi
}

# assert_out <label> <candidate> -- SCOPE_ARR must already be set by the caller.
assert_out() {
  local label="$1" candidate="$2"
  if containment_predicate_is_contained "$candidate" SCOPE_ARR; then
    common_test_fail "$label" "candidate='${candidate}' scope=(${SCOPE_ARR[*]}) expected OUT, got IN"
  else
    common_test_pass "$label"
  fi
}

# =====================================================================
# Case (a): exact match
# =====================================================================
SCOPE_ARR=("a/b/c.sh")
assert_in "exact match: a/b/c.sh is IN its own declared entry" "a/b/c.sh"

# =====================================================================
# Case (b): a single-trailing-slash directory entry admits a child
# =====================================================================
SCOPE_ARR=("a/b/tests/")
assert_in "trailing-slash entry 'a/b/tests/' admits child 'a/b/tests/x.sh'" "a/b/tests/x.sh"

# =====================================================================
# Case (c): a double-trailing-slash directory entry admits a child (full while-loop reduction)
# =====================================================================
SCOPE_ARR=("a/b//")
assert_in "double-trailing-slash entry 'a/b//' admits child 'a/b/x.sh'" "a/b/x.sh"

# =====================================================================
# Case (d): the boundary case -- a declared entry that is a string PREFIX of a non-child
# sibling path must be OUT. This is the bare-startswith over-match site 1's jq filter used to
# admit and this library must not.
# =====================================================================
SCOPE_ARR=("a/b/scripts")
assert_out "boundary: entry 'a/b/scripts' does NOT admit sibling 'a/b/scripts-archive/x.sh'" "a/b/scripts-archive/x.sh"
assert_in "boundary control: entry 'a/b/scripts' DOES admit real child 'a/b/scripts/x.sh'" "a/b/scripts/x.sh"

# =====================================================================
# Case (e): a newly created file under a declared parent directory entry is IN
# =====================================================================
SCOPE_ARR=("a/b/")
assert_in "newly created file 'a/b/newly-created.sh' under declared parent 'a/b/' is IN" "a/b/newly-created.sh"

# =====================================================================
# Case (f): a literal "/**" deep-glob entry admits the base itself, a direct child, and every
# deeper descendant, but not an unrelated sibling whose name merely starts the same way.
# =====================================================================
SCOPE_ARR=("a/b/**")
assert_in "deep-glob entry 'a/b/**' admits its own base 'a/b'" "a/b"
assert_in "deep-glob entry 'a/b/**' admits direct child 'a/b/x.sh'" "a/b/x.sh"
assert_in "deep-glob entry 'a/b/**' admits deep descendant 'a/b/c/d/x.sh'" "a/b/c/d/x.sh"
assert_out "deep-glob entry 'a/b/**' does NOT admit sibling 'a/b-other/x.sh'" "a/b-other/x.sh"

# =====================================================================
# Case (g): the reverse, ancestor-of-entry direction -- a candidate that is an ancestor
# directory of a declared file entry is IN (adopted for parity; unreachable for a concrete-file
# candidate in real modified_files/files_touched input, but a real rule, pinned here).
# =====================================================================
SCOPE_ARR=("a/b/c.sh")
assert_in "ancestor-of-entry: candidate 'a/b' is an ancestor of declared entry 'a/b/c.sh'" "a/b"

# =====================================================================
# Case (h): a genuinely unrelated path is OUT
# =====================================================================
SCOPE_ARR=("a/b/c.sh")
assert_out "genuinely unrelated path 'x/y/z.sh' is OUT" "x/y/z.sh"

# =====================================================================
# Case (i): a sourcing-independence sanity check -- the function is callable a second time
# after the array has been reassigned to a DIFFERENT scope entirely, proving no state leaks
# between calls (the nameref rebinds fresh on every invocation rather than caching the first
# array it saw).
# =====================================================================
SCOPE_ARR=("totally/different/path.sh")
assert_out "no cross-call state leak: previous case's entry no longer admits anything here" "a/b/c.sh"
assert_in "no cross-call state leak: the newly assigned entry is admitted" "totally/different/path.sh"

echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
