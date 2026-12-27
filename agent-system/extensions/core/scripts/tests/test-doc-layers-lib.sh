#!/usr/bin/env bash
# test-doc-layers-lib.sh - Fixture-driven regression suite for
# scripts/lib/doc-layers-lib.sh: the documentation-layer registry resolver
# (doc_layers_resolve) and changed-path matcher (doc_layers_match).
#
# Structural model: test-dependency-liveness-lib.sh's direct-source-and-call model
# (common_test_pass/common_test_fail/common_test_info, a mktemp -d workdir with a trap EXIT
# cleanup, SOURCE-STORE-ONLY resolution via common_test_resolve_subject) -- required because
# this suite resolves its subject source-store-only (see run-all.sh's
# SOURCE_STORE_REQUIRED_BASENAMES, where this suite's own basename is registered alongside
# test-dependency-liveness-lib.sh's for the identical reason).
#
# Coverage, per the task's DONE WHEN clause:
#   1. Resolution across a fixture `extensions/` tree where some manifests declare a
#      `documentation` block and some do not, and where the fixture tree omits an extension
#      entirely -- the registry lists only the present, `documentation`-declaring manifests
#      (doc_layers_resolve's whole "a consumer repository's registry lists a layer only while
#      that extension is loaded" contract, exercised via the ROUTE_MANIFEST_ROOT override).
#   2. A manifest with no `documentation` key at all is silently skipped (zero output for that
#      manifest, not an error).
#   3. Changed-path matching (doc_layers_match) for a path matching no layer, exactly one layer,
#      and more than one layer.
#   4. Both scalar (string) and array `standard` field shapes resolve correctly (Decision 1 in
#      the plan: `standard` accepts either).
#   5. The optional `lint`/`lint_tier` pair resolves correctly when present, and is empty
#      (never misaligning the following/preceding fields) when absent.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

LIB="$(common_test_resolve_subject "doc-layers-lib.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/lib/doc-layers-lib.sh" \
  "$REPO_ROOT/agent-system/extensions/core/scripts/lib/doc-layers-lib.sh")" || exit 2
common_test_declare_subject "$LIB"
# shellcheck disable=SC1090
source "$LIB"

PASSED=0
FAILED=0

WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture: a synthetic extensions/ tree under WORKDIR, resolved via ROUTE_MANIFEST_ROOT.
#   - foo/manifest.json  -- declares two layers: a scalar-`standard` layer with no lint/lint_tier
#                            (trigger defaults to paths), and an array-`standard` layer with a
#                            lint/lint_tier pair and its own explicit trigger.
#   - bar/manifest.json  -- no `documentation` key at all (must be silently skipped).
#   - (baz is deliberately ABSENT from the fixture tree -- simulates an unloaded extension; its
#      would-be layers must never appear in the registry.)
# ═══════════════════════════════════════════════════════════════════════════════════════════════
FIXTURE_ROOT="$WORKDIR/fixture-extensions"
mkdir -p "$FIXTURE_ROOT/extensions/foo" "$FIXTURE_ROOT/extensions/bar"

cat > "$FIXTURE_ROOT/extensions/foo/manifest.json" <<'EOF'
{
  "name": "foo",
  "documentation": {
    "foo-docs": {
      "paths": ["docs/**"],
      "relative_to": "source_store",
      "standard": "context/standards/documentation-standards.md"
    },
    "foo-specs": {
      "paths": ["specs/**"],
      "relative_to": "repo",
      "standard": ["rules/no-task-references-in-deliverables.md", "rules/no-record-versioning-in-deliverables.md"],
      "lint": "check-foo.sh",
      "lint_tier": "advisory",
      "trigger": ["specs/**/*.md"]
    }
  }
}
EOF

cat > "$FIXTURE_ROOT/extensions/bar/manifest.json" <<'EOF'
{"name": "bar"}
EOF

RESOLVE_OUT="$WORKDIR/resolve.tsv"
(
  export ROUTE_MANIFEST_ROOT="$FIXTURE_ROOT"
  doc_layers_resolve
) > "$RESOLVE_OUT"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# 1. Resolution: present-with-documentation vs. present-without-documentation vs. absent.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "doc_layers_resolve(): registry entries"

resolved_count=$(wc -l < "$RESOLVE_OUT" | tr -d ' ')
if [ "$resolved_count" -eq 2 ]; then
  common_test_pass "doc_layers_resolve: exactly 2 layers resolved (foo's two, bar's zero, baz absent entirely)"
else
  common_test_fail "doc_layers_resolve: expected 2 resolved layers, got $resolved_count" "$(cat "$RESOLVE_OUT")"
fi

if grep -q $'\tfoo\tfoo-docs\t' "$RESOLVE_OUT"; then
  common_test_pass "doc_layers_resolve: foo-docs (scalar standard, no lint) is present"
else
  common_test_fail "doc_layers_resolve: expected foo-docs row, got:" "$(cat "$RESOLVE_OUT")"
fi

if grep -q $'\tfoo\tfoo-specs\t' "$RESOLVE_OUT"; then
  common_test_pass "doc_layers_resolve: foo-specs (array standard, lint pair) is present"
else
  common_test_fail "doc_layers_resolve: expected foo-specs row, got:" "$(cat "$RESOLVE_OUT")"
fi

if ! grep -q $'\tbar\t' "$RESOLVE_OUT"; then
  common_test_pass "doc_layers_resolve: bar (no documentation key) contributes zero rows"
else
  common_test_fail "doc_layers_resolve: bar should contribute no rows, got:" "$(cat "$RESOLVE_OUT")"
fi

if ! grep -q $'\tbaz\t' "$RESOLVE_OUT"; then
  common_test_pass "doc_layers_resolve: baz (absent from the fixture tree entirely -- an unloaded extension) contributes zero rows"
else
  common_test_fail "doc_layers_resolve: baz should never appear, got:" "$(cat "$RESOLVE_OUT")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# 2. Field-shape correctness: scalar vs. array `standard`; trigger-defaults-to-paths; the
#    optional lint/lint_tier pair present vs. absent (and never misaligning neighboring fields).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "doc_layers_resolve(): field shapes"

foo_docs_line="$(grep $'\tfoo\tfoo-docs\t' "$RESOLVE_OUT")"
IFS=$'\t' read -r _m _ext _layer _paths _relto _standard _trigger _lint _lint_tier <<< "$foo_docs_line"

if [ "$_standard" = "context/standards/documentation-standards.md" ]; then
  common_test_pass "foo-docs: scalar 'standard' resolves verbatim (not wrapped/altered)"
else
  common_test_fail "foo-docs: expected scalar standard, got '$_standard'"
fi

if [ "$_trigger" = "docs/**" ]; then
  common_test_pass "foo-docs: 'trigger' defaults to 'paths' when the manifest entry omits it"
else
  common_test_fail "foo-docs: expected trigger to default to 'docs/**', got '$_trigger'"
fi

if [ -z "$_lint" ] && [ -z "$_lint_tier" ]; then
  common_test_pass "foo-docs: lint/lint_tier are both empty (absent pair), with no misalignment of preceding fields"
else
  common_test_fail "foo-docs: expected both lint and lint_tier empty, got lint='$_lint' lint_tier='$_lint_tier'"
fi

foo_specs_line="$(grep $'\tfoo\tfoo-specs\t' "$RESOLVE_OUT")"
IFS=$'\t' read -r _m2 _ext2 _layer2 _paths2 _relto2 _standard2 _trigger2 _lint2 _lint_tier2 <<< "$foo_specs_line"

if [ "$_standard2" = "rules/no-task-references-in-deliverables.md,rules/no-record-versioning-in-deliverables.md" ]; then
  common_test_pass "foo-specs: array 'standard' resolves comma-joined, both elements present"
else
  common_test_fail "foo-specs: expected comma-joined array standard, got '$_standard2'"
fi

if [ "$_trigger2" = "specs/**/*.md" ]; then
  common_test_pass "foo-specs: explicit 'trigger' is honored (not overridden by 'paths')"
else
  common_test_fail "foo-specs: expected explicit trigger 'specs/**/*.md', got '$_trigger2'"
fi

if [ "$_lint2" = "check-foo.sh" ] && [ "$_lint_tier2" = "advisory" ]; then
  common_test_pass "foo-specs: lint/lint_tier pair resolves correctly when present"
else
  common_test_fail "foo-specs: expected lint='check-foo.sh' lint_tier='advisory', got lint='$_lint2' lint_tier='$_lint_tier2'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# 3. doc_layers_match(): zero-match, single-match, multi-match changed-path sets.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "doc_layers_match(): changed-path matching"

zero_match="$(doc_layers_match "README.md" < "$RESOLVE_OUT")"
if [ -z "$zero_match" ]; then
  common_test_pass "doc_layers_match: a path matching no declared trigger returns nothing"
else
  common_test_fail "doc_layers_match: expected no matches for README.md, got:" "$zero_match"
fi

single_match="$(doc_layers_match "docs/foo.md" < "$RESOLVE_OUT")"
single_match_count=$(printf '%s\n' "$single_match" | grep -c . || true)
if [ "$single_match_count" -eq 1 ] && printf '%s' "$single_match" | grep -q "foo-docs"; then
  common_test_pass "doc_layers_match: a path matching exactly one layer's trigger returns exactly that layer (foo-docs)"
else
  common_test_fail "doc_layers_match: expected exactly 1 match (foo-docs) for docs/foo.md, got:" "$single_match"
fi

multi_match="$(doc_layers_match "docs/foo.md" "specs/926/plan.md" < "$RESOLVE_OUT")"
multi_match_count=$(printf '%s\n' "$multi_match" | grep -c . || true)
if [ "$multi_match_count" -eq 2 ] && printf '%s' "$multi_match" | grep -q "foo-docs" && printf '%s' "$multi_match" | grep -q "foo-specs"; then
  common_test_pass "doc_layers_match: a changed-path SET spanning two layers' triggers returns both layers (foo-docs and foo-specs)"
else
  common_test_fail "doc_layers_match: expected 2 matches (foo-docs, foo-specs), got:" "$multi_match"
fi

non_md_specs_path="$(doc_layers_match "specs/926/notes.txt" < "$RESOLVE_OUT")"
if [ -z "$non_md_specs_path" ]; then
  common_test_pass "doc_layers_match: foo-specs' trigger is narrower than its own 'paths' (specs/**/*.md, not specs/**) -- a non-.md specs path does not match it"
else
  common_test_fail "doc_layers_match: expected specs/926/notes.txt to match nothing (foo-specs' trigger is .md-only), got:" "$non_md_specs_path"
fi

echo ""
echo "==================================================================="
echo "Results: $PASSED passed, $FAILED failed"
echo "==================================================================="

[ "$FAILED" -eq 0 ]
