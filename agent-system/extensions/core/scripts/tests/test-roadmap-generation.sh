#!/usr/bin/env bash
# test-roadmap-generation.sh - Regression suite for roadmap-integration.sh (the --print/
# --regenerate/--prune generator that implements context/formats/roadmap-format.md's contract)
# and for lib/roadmap-preflight-lib.sh's classify and scaffold entry points.
#
# Structural model: test-generate-task-order.sh (mktemp -d TOP_WORKDIR with an EXIT-trap
# cleanup, pass()/fail()/info() helpers, integer PASSED/FAILED counters, per-case isolated
# scratch built via build_scratch(), a live-tree checksum guard confirming the real
# specs/ROADMAP.md and specs/state.json are never touched).
#
# RESOLUTION ORDER: the script under test, roadmap-integration.sh, is resolved
# SOURCE-STORE-FIRST (agent-system/extensions/core/scripts/roadmap-integration.sh), falling
# back to the deployed copy only if the source-store copy is absent -- this is the file this
# task edits, and the suite must be meaningful on that edit alone, before any deploy runs.
# lib/milestone-maturity-lib.sh, lib/task-readiness-lib.sh and lib/pending-decision-lib.sh --
# roadmap-integration.sh's own readiness-seam dependencies, each edited or added by the same
# work that edits the script under test -- are resolved the same way, SOURCE-STORE-FIRST.
# Leaving any of them deploy-tree-first would make this suite read a stale deployed copy and
# report a false green on an edit it is supposed to be exercising. The remaining, unchanged
# dependencies (deploy-root-guard.sh, lib/common.sh, lib/status-vocabulary.sh,
# lib/roadmap-preflight-lib.sh, lib/roadmap-entries-lib.sh, lib/task-classification-lib.sh) are
# resolved DEPLOY-TREE-FIRST, as every other suite in this directory does for an unchanged
# dependency.
#
# ISOLATION CONTRACT: every case builds a fresh scratch project root under mktemp -d with its
# own <scratch>/.claude/scripts/{roadmap-integration.sh,deploy-root-guard.sh,
# lib/{common.sh,status-vocabulary.sh,roadmap-preflight-lib.sh,roadmap-entries-lib.sh,
# milestone-maturity-lib.sh,task-classification-lib.sh,task-readiness-lib.sh,
# pending-decision-lib.sh}} and
# <scratch>/specs/
# {state.json,ROADMAP.md}, and drives roadmap-integration.sh exclusively via
# --roadmap/--state pointed at the scratch tree. The suite never reads or writes the real
# specs/state.json or specs/ROADMAP.md; a checksum guard at the end of the run confirms both
# are byte-identical to how this suite found them.
#
# Fixture entities are referred to as "item N" throughout (never "task N") purely to stay clear
# of the write-time task-reference guard's `task\s*N` pattern -- these are synthetic
# state.json/ROADMAP.md fixture rows, unrelated to this repository's own task-management
# numbering, and the rename avoids a false-positive block with no loss of fixture fidelity.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

DEPLOY_SCRIPTS_SRC="$REPO_ROOT/.claude/scripts"
SOURCE_STORE_SCRIPTS="$REPO_ROOT/agent-system/extensions/core/scripts"

# --- mode=source-store resolution for the file under test ---
RI_SRC="$(common_test_resolve_subject "roadmap-integration.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/roadmap-integration.sh" "$SOURCE_STORE_SCRIPTS/roadmap-integration.sh")" || exit 2
common_test_declare_subject "$RI_SRC"
# milestone-maturity-lib.sh is also edited by this task (it is roadmap-integration.sh's own new
# dependency), so it is resolved source-store-first alongside the file under test, not
# deploy-tree-first like the unchanged dependencies below.
MATURITY_SRC="$(common_test_resolve_subject "lib/milestone-maturity-lib.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/lib/milestone-maturity-lib.sh" "$SOURCE_STORE_SCRIPTS/lib/milestone-maturity-lib.sh")" || exit 2
common_test_declare_subject "$MATURITY_SRC"

# --- mode=deploy-tree-first resolution for unchanged dependencies ---
GUARD_SRC="$(common_test_resolve_subject "deploy-root-guard.sh" "deploy-tree-first" \
  "$DEPLOY_SCRIPTS_SRC/deploy-root-guard.sh" "$SOURCE_STORE_SCRIPTS/deploy-root-guard.sh")" || exit 2
common_test_declare_subject "$GUARD_SRC"
COMMON_SRC="$(common_test_resolve_subject "lib/common.sh" "deploy-tree-first" \
  "$DEPLOY_SCRIPTS_SRC/lib/common.sh" "$SOURCE_STORE_SCRIPTS/lib/common.sh")" || exit 2
common_test_declare_subject "$COMMON_SRC"
STATUSVOC_SRC="$(common_test_resolve_subject "lib/status-vocabulary.sh" "deploy-tree-first" \
  "$DEPLOY_SCRIPTS_SRC/lib/status-vocabulary.sh" "$SOURCE_STORE_SCRIPTS/lib/status-vocabulary.sh")" || exit 2
common_test_declare_subject "$STATUSVOC_SRC"
PREFLIGHT_SRC="$(common_test_resolve_subject "lib/roadmap-preflight-lib.sh" "deploy-tree-first" \
  "$DEPLOY_SCRIPTS_SRC/lib/roadmap-preflight-lib.sh" "$SOURCE_STORE_SCRIPTS/lib/roadmap-preflight-lib.sh")" || exit 2
common_test_declare_subject "$PREFLIGHT_SRC"
ENTRIES_SRC="$(common_test_resolve_subject "lib/roadmap-entries-lib.sh" "deploy-tree-first" \
  "$DEPLOY_SCRIPTS_SRC/lib/roadmap-entries-lib.sh" "$SOURCE_STORE_SCRIPTS/lib/roadmap-entries-lib.sh")" || exit 2
common_test_declare_subject "$ENTRIES_SRC"
CLASSIFY_SRC="$(common_test_resolve_subject "lib/task-classification-lib.sh" "deploy-tree-first" \
  "$DEPLOY_SCRIPTS_SRC/lib/task-classification-lib.sh" "$SOURCE_STORE_SCRIPTS/lib/task-classification-lib.sh")" || exit 2
common_test_declare_subject "$CLASSIFY_SRC"

# --- the readiness seam: source-store-first, like the file under test ---
READINESS_SRC="$(common_test_resolve_subject "lib/task-readiness-lib.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/lib/task-readiness-lib.sh" "$SOURCE_STORE_SCRIPTS/lib/task-readiness-lib.sh")" || exit 2
common_test_declare_subject "$READINESS_SRC"
PENDING_SRC="$(common_test_resolve_subject "lib/pending-decision-lib.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/lib/pending-decision-lib.sh" "$SOURCE_STORE_SCRIPTS/lib/pending-decision-lib.sh")" || exit 2
common_test_declare_subject "$PENDING_SRC"
# batch-admission-lib.sh (specs/931): roadmap-integration.sh now sources it directly for
# batch_admission_landing_lines, the per-line render-drop widening's declared-id resolver.
BATCH_ADMISSION_SRC="$(common_test_resolve_subject "lib/batch-admission-lib.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/lib/batch-admission-lib.sh" "$SOURCE_STORE_SCRIPTS/lib/batch-admission-lib.sh")" || exit 2
common_test_declare_subject "$BATCH_ADMISSION_SRC"

PASSED=0
FAILED=0

common_test_info "Under test (source-store-first): $RI_SRC"
common_test_info "Dependency (source-store-first): $MATURITY_SRC"
common_test_info "Dependency (deploy-first): $GUARD_SRC"
common_test_info "Dependency (deploy-first): $COMMON_SRC"
common_test_info "Dependency (deploy-first): $STATUSVOC_SRC"
common_test_info "Dependency (deploy-first): $PREFLIGHT_SRC"
common_test_info "Dependency (deploy-first): $ENTRIES_SRC"
common_test_info "Dependency (deploy-first): $CLASSIFY_SRC"
common_test_info "Dependency (source-store-first): $READINESS_SRC"
common_test_info "Dependency (source-store-first): $PENDING_SRC"

TOP_WORKDIR="$(mktemp -d)"
cleanup() { [[ -n "${TOP_WORKDIR:-}" && -d "$TOP_WORKDIR" ]] && rm -rf "$TOP_WORKDIR"; }
trap cleanup EXIT

# Live-tree isolation guard: snapshot checksums of the real specs/ artifacts now, re-checked
# after every case has run (final section below).
REAL_ROADMAP="$REPO_ROOT/specs/ROADMAP.md"
REAL_STATE="$REPO_ROOT/specs/state.json"
REAL_ROADMAP_SUM_BEFORE=""
REAL_STATE_SUM_BEFORE=""
[[ -f "$REAL_ROADMAP" ]] && REAL_ROADMAP_SUM_BEFORE="$(sha256sum "$REAL_ROADMAP" | awk '{print $1}')"
[[ -f "$REAL_STATE" ]] && REAL_STATE_SUM_BEFORE="$(sha256sum "$REAL_STATE" | awk '{print $1}')"

# ─── Harness helpers ────────────────────────────────────────────────────────────────────────

# build_scratch -- builds an isolated <scratch>/.claude/scripts/{...} tree. Echoes the scratch
# root. Does NOT write specs/state.json or specs/ROADMAP.md -- callers do that per case.
build_scratch() {
  local scratch
  scratch="$(mktemp -d -p "$TOP_WORKDIR")"
  mkdir -p "$scratch/.claude/scripts/lib" "$scratch/specs"
  cp "$RI_SRC" "$scratch/.claude/scripts/roadmap-integration.sh"
  cp "$MATURITY_SRC" "$scratch/.claude/scripts/lib/milestone-maturity-lib.sh"
  cp "$GUARD_SRC" "$scratch/.claude/scripts/deploy-root-guard.sh"
  cp "$COMMON_SRC" "$scratch/.claude/scripts/lib/common.sh"
  cp "$STATUSVOC_SRC" "$scratch/.claude/scripts/lib/status-vocabulary.sh"
  cp "$PREFLIGHT_SRC" "$scratch/.claude/scripts/lib/roadmap-preflight-lib.sh"
  cp "$ENTRIES_SRC" "$scratch/.claude/scripts/lib/roadmap-entries-lib.sh"
  cp "$CLASSIFY_SRC" "$scratch/.claude/scripts/lib/task-classification-lib.sh"
  cp "$READINESS_SRC" "$scratch/.claude/scripts/lib/task-readiness-lib.sh"
  cp "$PENDING_SRC" "$scratch/.claude/scripts/lib/pending-decision-lib.sh"
  cp "$BATCH_ADMISSION_SRC" "$scratch/.claude/scripts/lib/batch-admission-lib.sh"
  chmod +x "$scratch/.claude/scripts/roadmap-integration.sh"
  echo "$scratch"
}

# write_state_fixture SCRATCH -- a flat store with no milestone, shared by most cases below.
# Covers every status token (ready, blocked:N, blocked:N,M, IN FLIGHT, HOLD), a terminal item
# excluded entirely, an item whose only dependency is terminal (must read ready, not blocked),
# and two distinct topics. Items are numbered 1-8 purely as
# state.json project_number values -- see the file header note on "item N" terminology.
write_state_fixture() {
  local scratch="$1"
  cat >"$scratch/specs/state.json" <<'EOF'
{
  "active_topics": ["alpha"],
  "active_projects": [
    {"project_number": 1, "status": "not_started", "title": "Item one description", "topic": "alpha", "dependencies": []},
    {"project_number": 2, "status": "not_started", "title": "Item two description", "topic": "alpha", "dependencies": [1]},
    {"project_number": 3, "status": "not_started", "title": "Item three description", "topic": "alpha", "dependencies": [1, 2]},
    {"project_number": 4, "status": "implementing", "title": "Item four description", "topic": "alpha", "dependencies": []},
    {"project_number": 5, "status": "hold", "title": "Item five description", "topic": "alpha", "dependencies": [], "hold_reason": "fixture hold reason"},
    {"project_number": 6, "status": "completed", "title": "Item six description (terminal)", "topic": "alpha", "dependencies": []},
    {"project_number": 7, "status": "not_started", "title": "Item seven description", "topic": "alpha", "dependencies": [6]},
    {"project_number": 8, "status": "not_started", "title": "Item eight description", "topic": "beta-topic-undeclared", "dependencies": []}
  ]
}
EOF
}

# write_roadmap_fixture SCRATCH -- a hand-authored classic eight-header ROADMAP.md, the kind of
# file the generator must refuse to overwrite.
write_roadmap_fixture() {
  local scratch="$1"
  cat >"$scratch/specs/ROADMAP.md" <<'EOF'
# Roadmap

*Fixture preamble for test-roadmap-generation.sh.*

## Goal

Fixture goal text, authored, must survive byte-identical.

## Gate state

Fixture gate-state text, authored, must survive byte-identical.

## Next

Fixture intro prose for Next, authored.

```
/orchestrate 1   # fixture rationale for item 1
/orchestrate 6   # names only a terminal item
```

Why this order:

- Fixture rationale bullet, authored.

## Open work

**Alpha (6)**
```
1 ready               item one description   <- fixture-annotation
2 EXT-BLOCKED         item two description
4 IN FLIGHT           item four description
5 HOLD                item five description
7 ready               item seven description
3 blocked:1,2         item three description
```

**Trailer note**: this authored paragraph must survive --regenerate, exactly like the real
file's "342's hold" paragraph.

## Checks before and after every call

Fixture checks text, authored, must survive byte-identical.

## Settled decisions (do not re-litigate)

Fixture decisions text, authored, must survive byte-identical.

## Standing rules

Fixture rules text, authored, must survive byte-identical.

## Unfiled observations (none worth a task yet)

Fixture observations text, authored, must survive byte-identical.
EOF
}

# write_stage_vocabulary_fixture SCRATCH -- a hand-authored stage-layout file: a preamble, a
# fenced run-order block mixing "# Stage N" comment lines with /orchestrate lines, several
# "## Stage N" sections, and trailing free-form sections.
write_stage_vocabulary_fixture() {
  local scratch="$1"
  cat >"$scratch/specs/ROADMAP.md" <<'EOF'
# Roadmap

*Fixture preamble for stage-layout testing.*

## Run order at a glance

```bash
# Stage 1 -- first stage, fixture comment line
/orchestrate 1   # fixture rationale for item 1
# Stage 2 -- second stage, fixture comment line
/orchestrate 2,3
```

## Stage 1 -- First Stage

- [ ] Stage 1 bullet prose, authored, must survive byte-identical.

## Stage 2 -- Second Stage

- [ ] Stage 2 bullet prose, authored, must survive byte-identical.

## Not scoped as tasks

Fixture not-scoped prose, authored, must survive byte-identical.

## Maintenance

Fixture maintenance prose, authored, must survive byte-identical.

## Related

Fixture related prose, authored, must survive byte-identical.
EOF
}

# write_unknown_vocabulary_fixture -- neither the classic eight headers nor the stage structural
# predicate (no "## Stage N" header, no fenced /orchestrate block). Refused like any other hand-authored file.
write_unknown_vocabulary_fixture() {
  local scratch="$1"
  cat >"$scratch/specs/ROADMAP.md" <<'EOF'
# Roadmap

*Fixture preamble for an unrecognised-vocabulary roadmap.*

## Random Header One

Some fixture prose, unrelated to either recognised vocabulary.

## Random Header Two

More fixture prose.
EOF
}

run_ri() {
  local scratch="$1"; shift
  "$scratch/.claude/scripts/roadmap-integration.sh" \
    --roadmap "$scratch/specs/ROADMAP.md" --state "$scratch/specs/state.json" "$@"
}

# PREFLIGHT_CLI invokes the library as a run-as-script CLI (bash PREFLIGHT_CLI classify|scaffold
# PATH), the same invocation shape its Bash-only callers use -- never sourced here, so a bug in the
# BASH_SOURCE run-as-script guard would surface as a suite failure too.

preflight_classify() {
  local scratch="$1"
  bash "$scratch/.claude/scripts/lib/roadmap-preflight-lib.sh" classify "$scratch/specs/ROADMAP.md"
}

preflight_scaffold() {
  local scratch="$1"
  bash "$scratch/.claude/scripts/lib/roadmap-preflight-lib.sh" scaffold "$scratch/specs/ROADMAP.md"
}

# The fixed first line of a generated file (lib/roadmap-preflight-lib.sh owns the constant; the
# literal is repeated here so a change to it is a visible suite failure).
GENERATED_SENTINEL='<!-- generated by roadmap-integration.sh from specs/state.json; do not edit -->'

# ─── Case group 1: --print on a store with no milestone -- the four-section skeleton, the
# unscheduled line, the stderr marker ─────────────────────────────────────────────────────────
#
# With no milestone and no batch, every open item sits in no batch, so the whole open set is
# observable as the one line of numbers the last section reduces them to. The member-token
# vocabulary is NOT observable here -- a token renders only on a batch member row, which needs a
# milestone; the token cases live in the milestone case group below.

scratch1="$(build_scratch)"
write_state_fixture "$scratch1"
print_out="$(run_ri "$scratch1" --print 2>"$scratch1/stderr.txt")"
print_rc=$?

if [[ "$print_rc" -eq 0 ]]; then
  common_test_pass "--print exits 0"
else
  common_test_fail "--print exits 0 (got $print_rc)"
fi

if [[ "$(sed -n '1p' <<<"$print_out")" == "$GENERATED_SENTINEL" ]] \
    && grep -qxF '## Goals' <<<"$print_out" \
    && grep -qxF '_No goal recorded._' <<<"$print_out" \
    && grep -qxF '## Open tasks in no batch' <<<"$print_out"; then
  common_test_pass "--print renders the whole file for a store with no milestone (sentinel, Goals, no-goal note, unscheduled line)"
else
  common_test_fail "--print should render the whole file for a store with no milestone"
fi

# Every open item sits in no batch here, so the unscheduled line carries all seven ascending,
# and the terminal item 6 is absent from it.
unscheduled_line="$(grep -A2 -xF '## Open tasks in no batch' <<<"$print_out" | tail -1)"
if [[ "$unscheduled_line" == "1, 2, 3, 4, 5, 7, 8" ]]; then
  common_test_pass "unscheduled line: every open item, ascending, on ONE line of numbers"
else
  common_test_fail "unscheduled line: expected '1, 2, 3, 4, 5, 7, 8', got '$unscheduled_line'"
fi

if ! grep -qE '^6[,[:space:]]' <<<"$print_out" && ! grep -qF 'Item six' <<<"$print_out"; then
  common_test_pass "terminal exclusion: item 6 (completed) appears nowhere in the rendered file"
else
  common_test_fail "terminal exclusion: item 6 (completed) must not appear anywhere"
fi

# The retired surfaces: no table, no per-topic block, no rules/conventions/repo-context section,
# no previous-work block, no dispatch-order wave list. Each is asserted by its own literal, so a
# single reintroduced surface fails on its own line rather than hiding behind the others.
retired_fail=""
grep -qF '| Milestone |' <<<"$print_out" && retired_fail+="table "
grep -qF '**Alpha' <<<"$print_out" && retired_fail+="topic-block "
grep -qF 'Rules, conventions and repo context' <<<"$print_out" && retired_fail+="context-section "
grep -qF '## Previous work' <<<"$print_out" && retired_fail+="previous-work "
grep -qF 'Dispatch order' <<<"$print_out" && retired_fail+="dispatch-order "
grep -qF '## Open work' <<<"$print_out" && retired_fail+="open-work "
grep -qF '## Next' <<<"$print_out" && retired_fail+="next "
grep -qF 'See also:' <<<"$print_out" && retired_fail+="see-also "
if [[ -z "$retired_fail" ]]; then
  common_test_pass "no table, topic block, context section, previous-work block, dispatch-order list, or See-also link"
else
  common_test_fail "a retired surface was rendered: $retired_fail"
fi

if grep -qE '^<!-- roadmap-generation mode=print tasks=7 topics=2 runs=0 pruned=0 retained=0 -->$' "$scratch1/stderr.txt"; then
  common_test_pass "stderr marker present and correct for --print"
else
  common_test_fail "stderr marker missing or incorrect for --print ($(cat "$scratch1/stderr.txt"))"
fi

# ─── Case group 1b: failure-path diagnosability -- an injected failure (malformed --state JSON)
# must still emit the marker AND a named ERROR: line, and must exit non-zero ──────────────────

scratch1b="$(build_scratch)"
echo 'not json' >"$scratch1b/specs/state.json"
run_ri "$scratch1b" --regenerate >/dev/null 2>"$scratch1b/stderr-fail.txt"
fail_rc=$?

if [[ "$fail_rc" -ne 0 ]]; then
  common_test_pass "injected failure (malformed --state JSON): exits non-zero"
else
  common_test_fail "injected failure (malformed --state JSON): should exit non-zero (got $fail_rc)"
fi

if grep -qE '^ERROR: roadmap-integration\.sh failed \(mode=regenerate\) at line [0-9]+: exit status [0-9]+$' "$scratch1b/stderr-fail.txt"; then
  common_test_pass "injected failure: named ERROR: line present, naming the mode"
else
  common_test_fail "injected failure: expected a named ERROR: line ($(cat "$scratch1b/stderr-fail.txt"))"
fi

if grep -qE '^<!-- roadmap-generation mode=regenerate ' "$scratch1b/stderr-fail.txt"; then
  common_test_pass "injected failure: stderr marker still present (the always-present promise holds on failure)"
else
  common_test_fail "injected failure: expected the stderr marker even though the run failed ($(cat "$scratch1b/stderr-fail.txt"))"
fi

if [[ "$(grep -cE '^ERROR: roadmap-integration\.sh failed' "$scratch1b/stderr-fail.txt")" -eq 1 ]]; then
  common_test_pass "injected failure: ERROR: line is emitted exactly once"
else
  common_test_fail "injected failure: ERROR: line should be emitted exactly once ($(cat "$scratch1b/stderr-fail.txt"))"
fi

# ─── Case group 2: --regenerate -- the absent no-op, the write onto a generated file, the
# OUTCOME: line, idempotence ──────────────────────────────────────────────────────────────────

scratch2="$(build_scratch)"
write_state_fixture "$scratch2"
run_ri "$scratch2" --regenerate >/dev/null 2>"$scratch2/stderr-absent.txt"
absent_rc=$?
if [[ "$absent_rc" -eq 0 && ! -e "$scratch2/specs/ROADMAP.md" ]] \
    && ! grep -q '^OUTCOME:' "$scratch2/stderr-absent.txt" \
    && grep -qF 'supported no-op' "$scratch2/stderr-absent.txt"; then
  common_test_pass "--regenerate with no file and no milestone is a supported no-op (exit 0, no file, no OUTCOME: line)"
else
  common_test_fail "--regenerate with no file and no milestone should be a no-op (rc=$absent_rc: $(cat "$scratch2/stderr-absent.txt"))"
fi

printf '%s\n' "$GENERATED_SENTINEL" >"$scratch2/specs/ROADMAP.md"
run_ri "$scratch2" --regenerate --dry-run >"$scratch2/stdout-dry1.txt" 2>"$scratch2/stderr-dry1.txt"
if grep -qE 'OUTCOME: --regenerate --dry-run diffed .*; wrote nothing \(layout=generated, content would change\)$' "$scratch2/stderr-dry1.txt" \
    && [[ "$(cat "$scratch2/specs/ROADMAP.md")" == "$GENERATED_SENTINEL" ]] \
    && [[ -s "$scratch2/stdout-dry1.txt" ]]; then
  common_test_pass "OUTCOME: line reports a would-change --regenerate --dry-run, a diff is printed, nothing is written"
else
  common_test_fail "--regenerate --dry-run should report 'content would change' and write nothing ($(cat "$scratch2/stderr-dry1.txt"))"
fi

run_ri "$scratch2" --regenerate >/dev/null 2>"$scratch2/stderr-regen1.txt"
regen_rc=$?
if [[ "$regen_rc" -eq 0 ]] \
    && grep -qE 'OUTCOME: --regenerate rewrote .* \(layout=generated, content changed\)$' "$scratch2/stderr-regen1.txt" \
    && grep -qxF '1, 2, 3, 4, 5, 7, 8' "$scratch2/specs/ROADMAP.md"; then
  common_test_pass "OUTCOME: line reports a changed --regenerate write onto a generated file (layout=generated)"
else
  common_test_fail "--regenerate onto a generated file should rewrite it (rc=$regen_rc: $(cat "$scratch2/stderr-regen1.txt"))"
fi

outcome_line_no="$(grep -n '^OUTCOME:' "$scratch2/stderr-regen1.txt" | head -1 | cut -d: -f1)"
marker_line_no="$(grep -n '^<!-- roadmap-generation ' "$scratch2/stderr-regen1.txt" | head -1 | cut -d: -f1)"
if [[ -n "$outcome_line_no" && -n "$marker_line_no" && "$outcome_line_no" -lt "$marker_line_no" ]]; then
  common_test_pass "OUTCOME: line precedes the trap-emitted marker on stderr"
else
  common_test_fail "OUTCOME: line should precede the marker (outcome=$outcome_line_no marker=$marker_line_no)"
fi

if grep -qE '^<!-- roadmap-generation mode=regenerate tasks=7 topics=2 runs=0 pruned=0 retained=0 -->$' "$scratch2/stderr-regen1.txt"; then
  common_test_pass "stderr marker present and correct for --regenerate"
else
  common_test_fail "stderr marker missing or incorrect for --regenerate ($(cat "$scratch2/stderr-regen1.txt"))"
fi

regen_sum1="$(sha256sum "$scratch2/specs/ROADMAP.md" | awk '{print $1}')"
run_ri "$scratch2" --regenerate >/dev/null 2>"$scratch2/stderr-regen2.txt"
regen_sum2="$(sha256sum "$scratch2/specs/ROADMAP.md" | awk '{print $1}')"
if [[ "$regen_sum1" == "$regen_sum2" ]] \
    && grep -qE 'OUTCOME: --regenerate left .* unchanged \(layout=generated, no content change\)$' "$scratch2/stderr-regen2.txt"; then
  common_test_pass "OUTCOME: line reports a no-op --regenerate write (second consecutive run is byte-identical)"
else
  common_test_fail "second --regenerate should be byte-identical and report no content change ($(cat "$scratch2/stderr-regen2.txt"))"
fi

run_ri "$scratch2" --regenerate --dry-run >"$scratch2/stdout-dry2.txt" 2>"$scratch2/stderr-dry2.txt"
if grep -qE 'OUTCOME: --regenerate --dry-run diffed .*; wrote nothing \(layout=generated, no content change\)$' "$scratch2/stderr-dry2.txt" \
    && [[ ! -s "$scratch2/stdout-dry2.txt" ]]; then
  common_test_pass "OUTCOME: line reports a no-change --regenerate --dry-run with an empty diff"
else
  common_test_fail "--regenerate --dry-run on a current file should report no content change ($(cat "$scratch2/stderr-dry2.txt"))"
fi

# ─── Case group 3: --prune is a deprecated alias for --regenerate ─────────────────────────────

scratch3="$(build_scratch)"
write_state_fixture "$scratch3"
printf '%s\n' "$GENERATED_SENTINEL" >"$scratch3/specs/ROADMAP.md"
run_ri "$scratch3" --prune --dry-run >/dev/null 2>"$scratch3/stderr-prune-dry.txt"
if [[ "$(cat "$scratch3/specs/ROADMAP.md")" == "$GENERATED_SENTINEL" ]]; then
  common_test_pass "--prune --dry-run writes nothing"
else
  common_test_fail "--prune --dry-run must not write"
fi

run_ri "$scratch3" --prune >/dev/null 2>"$scratch3/stderr-prune.txt"
prune_rc=$?
if [[ "$prune_rc" -eq 0 ]]; then
  common_test_pass "--prune (deprecated alias) exits 0"
else
  common_test_fail "--prune should exit 0 (got $prune_rc: $(cat "$scratch3/stderr-prune.txt"))"
fi

if grep -qF 'NOTE: --prune is deprecated' "$scratch3/stderr-prune.txt"; then
  common_test_pass "--prune emits its named deprecation note"
else
  common_test_fail "--prune should emit its deprecation note"
fi

if cmp -s "$scratch2/specs/ROADMAP.md" "$scratch3/specs/ROADMAP.md"; then
  common_test_pass "--prune produces the same file --regenerate would"
else
  common_test_fail "--prune output differs from --regenerate output for the same state"
fi

if grep -qE '^<!-- roadmap-generation mode=regenerate tasks=7 topics=2 runs=0 pruned=0 retained=0 -->$' "$scratch3/stderr-prune.txt" \
    && grep -qE '^OUTCOME: --regenerate rewrote ' "$scratch3/stderr-prune.txt"; then
  common_test_pass "--prune's marker and OUTCOME: line both name the regenerate mode, with pruned=0"
else
  common_test_fail "--prune should report mode=regenerate in the marker and the OUTCOME: line ($(cat "$scratch3/stderr-prune.txt"))"
fi

# ─── Case group 4: the destructive-overwrite refusal -- any file whose first line is not the
# sentinel is hand-authored content, never overwritten ─────────────────────────────────────────

refusal_case() {
  local label="$1" writer="$2" expect_verdict="$3" scratch
  scratch="$(build_scratch)"
  write_state_fixture "$scratch"
  "$writer" "$scratch"
  cp "$scratch/specs/ROADMAP.md" "$scratch/before.md"

  run_ri "$scratch" --regenerate >/dev/null 2>"$scratch/stderr-regen.txt"
  local rc=$?
  if [[ "$rc" -ne 0 ]] && cmp -s "$scratch/before.md" "$scratch/specs/ROADMAP.md"; then
    common_test_pass "${label}: --regenerate exits non-zero and writes nothing"
  else
    common_test_fail "${label}: --regenerate should refuse without writing (rc=$rc)"
  fi

  if grep -qF "(verdict: ${expect_verdict})" "$scratch/stderr-regen.txt" \
      && grep -qF 'migrate-roadmap-to-milestones.sh' "$scratch/stderr-regen.txt" \
      && grep -qF 'Actual headers in this file:' "$scratch/stderr-regen.txt"; then
    common_test_pass "${label}: the refusal names the verdict, the file's headers and the migration"
  else
    common_test_fail "${label}: refusal message incomplete ($(cat "$scratch/stderr-regen.txt"))"
  fi

  if grep -qE '^<!-- roadmap-generation mode=regenerate ' "$scratch/stderr-regen.txt" \
      && ! grep -q '^OUTCOME:' "$scratch/stderr-regen.txt"; then
    common_test_pass "${label}: the refusal still emits the stderr marker and no OUTCOME: line"
  else
    common_test_fail "${label}: refusal should emit the marker and no OUTCOME: line"
  fi

  run_ri "$scratch" --prune >/dev/null 2>"$scratch/stderr-prune.txt"
  rc=$?
  if [[ "$rc" -ne 0 ]] && cmp -s "$scratch/before.md" "$scratch/specs/ROADMAP.md" \
      && grep -qF 'NOTE: --prune is deprecated' "$scratch/stderr-prune.txt" \
      && grep -qF -- '--regenerate refuses to write' "$scratch/stderr-prune.txt"; then
    common_test_pass "${label}: --prune prints its deprecation note, then the same refusal, and writes nothing"
  else
    common_test_fail "${label}: --prune should refuse like --regenerate (rc=$rc)"
  fi
}

refusal_case "classic file" write_roadmap_fixture classic
refusal_case "stage file" write_stage_vocabulary_fixture stage
refusal_case "unrecognised file" write_unknown_vocabulary_fixture unknown

# ─── Case group 5: roadmap-preflight-lib.sh -- classify and scaffold ──────────────────────────

classify_case() {
  local label="$1" writer="$2" expect="$3" scratch got
  scratch="$(build_scratch)"
  write_state_fixture "$scratch"
  [[ -n "$writer" ]] && "$writer" "$scratch"
  got="$(preflight_classify "$scratch" 2>/dev/null)"
  if [[ "$got" == "$expect" ]]; then
    common_test_pass "preflight classify: ${label} reports '${expect}'"
  else
    common_test_fail "preflight classify: ${label} should report '${expect}', got '${got}'"
  fi
}

classify_case "absent file" "" absent
classify_case "unrecognised fixture" write_unknown_vocabulary_fixture unknown
classify_case "classic fixture" write_roadmap_fixture classic
classify_case "stage fixture" write_stage_vocabulary_fixture stage

scratch_sc="$(build_scratch)"
write_state_fixture "$scratch_sc"
preflight_scaffold "$scratch_sc" >/dev/null 2>"$scratch_sc/stderr-scaffold.txt"
scaffold_rc=$?
if [[ "$scaffold_rc" -eq 0 ]] && [[ "$(cat "$scratch_sc/specs/ROADMAP.md" 2>/dev/null)" == "$GENERATED_SENTINEL" ]] \
    && [[ "$(preflight_classify "$scratch_sc")" == "generated" ]]; then
  common_test_pass "preflight scaffold: an absent path becomes a sentinel-only file that classifies 'generated'"
else
  common_test_fail "preflight scaffold: absent path should become a sentinel-only generated file (rc=$scaffold_rc)"
fi

run_ri "$scratch_sc" --regenerate >/dev/null 2>/dev/null
run_ri "$scratch_sc" --regenerate --dry-run >/dev/null 2>"$scratch_sc/stderr-idem.txt"
if grep -qE 'OUTCOME: --regenerate --dry-run diffed .*; wrote nothing \(layout=generated, no content change\)$' "$scratch_sc/stderr-idem.txt"; then
  common_test_pass "preflight scaffold-then-regenerate: idempotent (second --regenerate --dry-run reports no content change)"
else
  common_test_fail "preflight scaffold-then-regenerate: expected 'no content change' ($(cat "$scratch_sc/stderr-idem.txt"))"
fi

scaffold_refusal_case() {
  local label="$1" writer="$2" scratch rc
  scratch="$(build_scratch)"
  write_state_fixture "$scratch"
  "$writer" "$scratch"
  cp "$scratch/specs/ROADMAP.md" "$scratch/before.md"
  preflight_scaffold "$scratch" >/dev/null 2>"$scratch/stderr-scaffold.txt"
  rc=$?
  if [[ "$rc" -ne 0 ]] && cmp -s "$scratch/before.md" "$scratch/specs/ROADMAP.md" \
      && grep -qF 'migrate-roadmap-to-milestones.sh' "$scratch/stderr-scaffold.txt"; then
    common_test_pass "preflight scaffold: ${label} refuses, writes nothing and names the migration"
  else
    common_test_fail "preflight scaffold: ${label} should refuse without writing (rc=$rc)"
  fi
}

scaffold_refusal_case "a classic file" write_roadmap_fixture
scaffold_refusal_case "a stage file" write_stage_vocabulary_fixture
scaffold_refusal_case "an unrecognised file" write_unknown_vocabulary_fixture

# ─── Case group: whole-file milestone render (a store carrying roadmap_milestones) ───────────
#
# One fixture exercises every structural rule the four-section render is held to. Milestones:
#   M0  zero members, authored closed, review prepared, gate declared with no gate_evidence
#         -> completed at the top with "gate not met", absent from the body
#   M1  active, seven batches covering every runnability verdict and every member token
#   M2  planned, one runnable batch, named by NO goal -> renders under the "No goal" bullet
#   M3  every member done, review merged -> absent from the file entirely
#   M4  every member done, review prepared -> completed at the top only, absent from the body
#   M5  zero members, authored planned -> "no tasks yet", body section with no open batch
# Items: 6 is terminal in active_projects, 9 exists only in the sibling archive, 13 is open and
# sits in no batch, 10 is partial and owes an unanswered blocking decision.

write_state_fixture_milestones() {
  local scratch="$1"
  mkdir -p "$scratch/specs/archive"
  cat >"$scratch/specs/state.json" <<'EOF'
{
  "active_goal": "fallback goal text",
  "primary_goals": [
    {"title": "Ship the roadmap", "aim": "Make the generated roadmap worth reading.",
     "milestone_ids": ["M0", "M1", "M3", "M4", "NOPE"]},
    "A bare string goal"
  ],
  "roadmap_context": {
    "overview": ["A fixture repository."],
    "rules": ["Never push."],
    "conventions": ["Run the suite first."]
  },
  "roadmap_milestones": [
    {"id": "M0", "title": "Ground truth", "aim": "Measure.",
     "gate": "All suites green.",
     "progress": {"status": "closed", "closed": "2026-11-17"},
     "review": {"state": "prepared"}, "batches": []},
    {"id": "M1", "title": "Workflow", "aim": "Make the workflow run.",
     "gate": "All suites green.",
     "progress": {"status": "active", "note": "halfway"},
     "review": {"state": "in_review", "ref": "feat/m1", "request": "PR #34", "updated": "2026-11-18"},
     "batches": [
       {"task_ids": [1, 2], "description": "Foundations", "rationale": "UNRENDERED RATIONALE", "flags": "--hard"},
       {"task_ids": [6, 9], "description": "Already finished"},
       {"task_ids": [4, 5], "description": "In flight pair"},
       {"task_ids": [7], "description": "Out-of-batch dependent"},
       {"task_ids": [10], "description": "Decision owed"},
       {"task_ids": [11], "description": "Externally blocked"},
       {"task_ids": [12], "description": "Blocked member"}
     ]},
    {"id": "M2", "title": "Later", "aim": "Later work.",
     "progress": {"status": "planned"},
     "batches": [{"task_ids": [3], "description": "Solo runnable"}]},
    {"id": "M3", "title": "Merged and gone", "aim": "Should vanish entirely.",
     "progress": {"status": "active"},
     "review": {"state": "merged"},
     "batches": [{"task_ids": [6], "description": "Finished work"}]},
    {"id": "M4", "title": "Done not merged", "aim": "Completed, awaiting a slice.",
     "progress": {"status": "active"},
     "review": {"state": "prepared"},
     "batches": [{"task_ids": [9], "description": "Archived work"}]},
    {"id": "M5", "title": "Empty", "aim": "No batches yet.",
     "progress": {"status": "planned"}, "batches": []}
  ],
  "active_projects": [
    {"project_number": 1, "status": "not_started", "title": "Item one", "dependencies": [], "roadmap_annotation": "start here"},
    {"project_number": 2, "status": "not_started", "title": "Item two", "dependencies": [1]},
    {"project_number": 3, "status": "not_started", "title": "Item three", "dependencies": []},
    {"project_number": 4, "status": "implementing", "title": "Item four", "dependencies": []},
    {"project_number": 5, "status": "hold", "title": "Item five", "dependencies": []},
    {"project_number": 6, "status": "completed", "title": "Item six", "dependencies": []},
    {"project_number": 7, "status": "not_started", "title": "Item seven", "dependencies": [3]},
    {"project_number": 10, "status": "partial", "title": "Item ten", "dependencies": []},
    {"project_number": 11, "status": "not_started", "title": "Item eleven", "dependencies": [], "roadmap_ext_blocked": true},
    {"project_number": 12, "status": "blocked", "title": "Item twelve", "dependencies": []},
    {"project_number": 13, "status": "not_started", "project_name": "item_thirteen", "dependencies": []}
  ]
}
EOF
  cat >"$scratch/specs/archive/state.json" <<'EOF'
{"completed_projects": [{"project_number": 9, "title": "Archived nine"}]}
EOF
  # Item 10's unanswered blocking decision, read by lib/pending-decision-lib.sh through the task
  # directory beside the store -- the durable record a partial task waiting on the operator
  # carries. No .decisions.json answers it, so the decision is owed.
  mkdir -p "$scratch/specs/010_decision_owed"
  cat >"$scratch/specs/010_decision_owed/.return-meta.json" <<'EOF'
{
  "status": "partial",
  "user_decision": {
    "question": "Which backend should the fixture use?",
    "blocking": true
  }
}
EOF
}

# line_of FILE LITERAL -> 1-based number of the first line equal to LITERAL, or empty.
line_of() {
  grep -nxF -- "$2" "$1" | head -1 | cut -d: -f1
}

scratch_ms="$(build_scratch)"
write_state_fixture_milestones "$scratch_ms"
run_ri "$scratch_ms" --print >"$scratch_ms/print.md" 2>"$scratch_ms/stderr-print.txt"
ms_print_rc=$?

if [[ "$ms_print_rc" -eq 0 ]]; then
  common_test_pass "milestone render: --print exits 0"
else
  common_test_fail "milestone render: --print should exit 0 (got $ms_print_rc: $(cat "$scratch_ms/stderr-print.txt"))"
fi

if [[ "$(sed -n '1p' "$scratch_ms/print.md")" == "$GENERATED_SENTINEL" ]]; then
  common_test_pass "milestone render: line 1 is the generated sentinel"
else
  common_test_fail "milestone render: line 1 should be the sentinel (got '$(sed -n '1p' "$scratch_ms/print.md")')"
fi

# ── Section order and the closed section set ────────────────────────────────────────────────
ms_l_title="$(line_of "$scratch_ms/print.md" "# Roadmap")"
ms_l_goals="$(line_of "$scratch_ms/print.md" "## Goals")"
ms_l_m1="$(line_of "$scratch_ms/print.md" "## M1: Workflow")"
ms_l_m2="$(line_of "$scratch_ms/print.md" "## M2: Later")"
ms_l_unsched="$(line_of "$scratch_ms/print.md" "## Open tasks in no batch")"
if [[ -n "$ms_l_title" && -n "$ms_l_goals" && -n "$ms_l_m1" && -n "$ms_l_m2" && -n "$ms_l_unsched" \
      && "$ms_l_title" -lt "$ms_l_goals" && "$ms_l_goals" -lt "$ms_l_m1" \
      && "$ms_l_m1" -lt "$ms_l_m2" && "$ms_l_m2" -lt "$ms_l_unsched" ]]; then
  common_test_pass "milestone render: goals first, then open milestones in array order, then the unscheduled line"
else
  common_test_fail "milestone render: section order wrong (title=$ms_l_title goals=$ms_l_goals m1=$ms_l_m1 m2=$ms_l_m2 unsched=$ms_l_unsched)"
fi

ms_sections="$(grep -E '^## ' "$scratch_ms/print.md" | tr '\n' ';')"
if [[ "$ms_sections" == "## Goals;## Available now;## M1: Workflow;## M2: Later;## M5: Empty;## Open tasks in no batch;" ]]; then
  common_test_pass "milestone render: exactly the four kinds of section, and nothing else"
else
  common_test_fail "milestone render: unexpected section set ($ms_sections)"
fi

# ── Nothing else: every retired surface absent ──────────────────────────────────────────────
ms_retired=""
grep -qF '| Milestone |' "$scratch_ms/print.md" && ms_retired+="table "
grep -qF 'Rules, conventions and repo context' "$scratch_ms/print.md" && ms_retired+="context-section "
grep -qF 'A fixture repository.' "$scratch_ms/print.md" && ms_retired+="overview-item "
grep -qF 'Never push.' "$scratch_ms/print.md" && ms_retired+="rules-item "
grep -qF 'Run the suite first.' "$scratch_ms/print.md" && ms_retired+="conventions-item "
grep -qF '## Previous work' "$scratch_ms/print.md" && ms_retired+="previous-work "
grep -qF 'Dispatch order' "$scratch_ms/print.md" && ms_retired+="dispatch-order "
grep -qF 'See also:' "$scratch_ms/print.md" && ms_retired+="see-also "
grep -qF '**Review**' "$scratch_ms/print.md" && ms_retired+="review-line "
grep -qF '**Gate**' "$scratch_ms/print.md" && ms_retired+="gate-paragraph "
grep -qF '**Progress**' "$scratch_ms/print.md" && ms_retired+="progress-line "
grep -qF 'start here' "$scratch_ms/print.md" && ms_retired+="annotation "
grep -qF 'UNRENDERED RATIONALE' "$scratch_ms/print.md" && ms_retired+="rationale "
if [[ -z "$ms_retired" ]]; then
  common_test_pass "milestone render: no table, context section, previous work, dispatch order, review/gate/progress line, annotation or rationale"
else
  common_test_fail "milestone render: a retired surface was rendered: $ms_retired"
fi

# ── Goal section: one line per milestone, title + state + tasks done of total ───────────────
if grep -qxF -- '- **Ship the roadmap**: Make the generated roadmap worth reading.' "$scratch_ms/print.md" \
    && grep -qxF -- '- A bare string goal' "$scratch_ms/print.md"; then
  common_test_pass "goals: an object goal renders title and aim; a bare string goal renders as-is"
else
  common_test_fail "goals: goal bullets wrong ($(grep -E '^- ' "$scratch_ms/print.md" | tr '\n' ';'))"
fi

if grep -qxF -- '  - M1: Workflow -- active -- 2/10 tasks done' "$scratch_ms/print.md"; then
  common_test_pass "goals: an open milestone line carries title, state and tasks done of total (derived)"
else
  common_test_fail "goals: M1 line wrong ($(grep -F -- '- M1:' "$scratch_ms/print.md" | tr '\n' ';'))"
fi

if grep -qxF -- '  - NOPE: no milestone carries this id' "$scratch_ms/print.md"; then
  common_test_pass "goals: a dangling milestone_ids entry is reported, never dropped silently"
else
  common_test_fail "goals: a dangling milestone id should be reported ($(grep -F 'NOPE' "$scratch_ms/print.md" | tr '\n' ';'))"
fi

# M2 is named by no goal and must appear under the plain "No goal" bullet rather than vanish.
ms_l_nogoal="$(line_of "$scratch_ms/print.md" "- No goal")"
if [[ -n "$ms_l_nogoal" ]] \
    && grep -qxF -- '  - M2: Later -- planned -- 0/1 tasks done' "$scratch_ms/print.md" \
    && grep -qxF -- '  - M5: Empty -- planned -- no tasks yet' "$scratch_ms/print.md"; then
  common_test_pass "goals: a milestone named by no goal renders under the 'No goal' bullet, never dropped"
else
  common_test_fail "goals: expected M2 and M5 under a 'No goal' bullet (nogoal=$ms_l_nogoal)"
fi

# ── Derived completion: the completed milestone appears only at the top ─────────────────────
if grep -qxF -- '  - M4: Done not merged -- completed, ready to slice -- 1/1 tasks done' "$scratch_ms/print.md" \
    && [[ -z "$(line_of "$scratch_ms/print.md" "## M4: Done not merged")" ]]; then
  common_test_pass "completion: a milestone whose every member is done renders completed at the top ONLY, never in the body"
else
  common_test_fail "completion: M4 should be completed at the top and absent from the body ($(grep -F 'M4' "$scratch_ms/print.md" | tr '\n' ';'))"
fi

# M4's completion is derived from its members alone: its authored progress.status is "active".
if ! grep -qF -- '  - M4: Done not merged -- active' "$scratch_ms/print.md"; then
  common_test_pass "completion: the authored progress.status does not decide the completed marking (M4 is authored active)"
else
  common_test_fail "completion: M4 rendered its authored progress.status instead of the derived verdict"
fi

# M0 carries zero members: the closing convention drops a closed milestone's member ids, so the
# authored closed status is the only available evidence and the fallback applies.
if grep -qxF -- '  - M0: Ground truth -- completed, ready to slice -- gate not met' "$scratch_ms/print.md" \
    && [[ -z "$(line_of "$scratch_ms/print.md" "## M0: Ground truth")" ]]; then
  common_test_pass "completion: a zero-member milestone authored closed renders completed at the top only"
else
  common_test_fail "completion: M0 line wrong ($(grep -F 'M0' "$scratch_ms/print.md" | tr '\n' ';'))"
fi

# ── gate not met: a completed milestone declaring a gate with no executable evidence ────────
if grep -qF -- 'M0: Ground truth -- completed, ready to slice -- gate not met' "$scratch_ms/print.md" \
    && ! grep -qF -- 'M4: Done not merged -- completed, ready to slice -- 1/1 tasks done -- gate not met' "$scratch_ms/print.md"; then
  common_test_pass "gate: 'gate not met' renders beside a completed milestone declaring a gate with no evidence, and only there"
else
  common_test_fail "gate: expected 'gate not met' on M0 (gate declared) and not on M4 (no gate declared)"
fi

# A completed milestone whose declared gate carries executable gate_evidence is not reported
# unmet -- the renderer never runs a check_command, so it reports cannot-determine rather than
# a verdict it has not earned.
scratch_gate="$(build_scratch)"
write_state_fixture_milestones "$scratch_gate"
jq '(.roadmap_milestones[] | select(.id == "M0")).gate_evidence =
      [{"clause": "the suite passes", "check_command": "true"}]' \
  "$scratch_gate/specs/state.json" >"$scratch_gate/specs/state.json.new" \
  && mv "$scratch_gate/specs/state.json.new" "$scratch_gate/specs/state.json"
run_ri "$scratch_gate" --print >"$scratch_gate/print.md" 2>/dev/null
if grep -qxF -- '  - M0: Ground truth -- completed, ready to slice' "$scratch_gate/print.md" \
    && ! grep -qF 'gate not met' "$scratch_gate/print.md"; then
  common_test_pass "gate: a completed milestone whose gate carries executable evidence is not reported unmet"
else
  common_test_fail "gate: M0 with gate_evidence should drop the unmet note ($(grep -F 'M0' "$scratch_gate/print.md" | tr '\n' ';'))"
fi

# ── The merged exit: a completed milestone leaves the file once its review state is merged ──
if ! grep -qF 'M3' "$scratch_ms/print.md" && ! grep -qF 'Merged and gone' "$scratch_ms/print.md"; then
  common_test_pass "merged exit: a completed milestone with review.state merged leaves the file entirely"
else
  common_test_fail "merged exit: M3 should appear nowhere ($(grep -F -e 'M3' -e 'Merged and gone' "$scratch_ms/print.md" | tr '\n' ';'))"
fi

# The same milestone before it is merged: present at the top, marked completed. Removing the
# merged state is the only change, so this pair isolates the exit condition itself.
scratch_unmerged="$(build_scratch)"
write_state_fixture_milestones "$scratch_unmerged"
jq '(.roadmap_milestones[] | select(.id == "M3")).review.state = "approved"' \
  "$scratch_unmerged/specs/state.json" >"$scratch_unmerged/specs/state.json.new" \
  && mv "$scratch_unmerged/specs/state.json.new" "$scratch_unmerged/specs/state.json"
run_ri "$scratch_unmerged" --print >"$scratch_unmerged/print.md" 2>/dev/null
if grep -qxF -- '  - M3: Merged and gone -- completed, ready to slice -- 1/1 tasks done' "$scratch_unmerged/print.md" \
    && [[ -z "$(line_of "$scratch_unmerged/print.md" "## M3: Merged and gone")" ]]; then
  common_test_pass "merged exit: the same milestone not yet merged stays at the top, marked completed"
else
  common_test_fail "merged exit: an unmerged completed milestone should stay at the top ($(grep -F 'M3' "$scratch_unmerged/print.md" | tr '\n' ';'))"
fi

# ── specs/931: per-line render-drop widening, and the no-declaration byte-identity regression ──
# A repository declaring TWO landing_lines: a completed milestone landed on only ONE of them
# stays rendered (open half of the pair); landed on BOTH, it leaves the file -- the same
# merged-exit shape above, now keyed on landed[] coverage rather than review.state.
scratch_lines="$(build_scratch)"
write_state_fixture_milestones "$scratch_lines"
cat >"$scratch_lines/.claude-extensions.json" <<'EOF'
{"landing_lines": [{"id": "dev", "remote": "", "branch": "dev", "mode": "squash"}, {"id": "release", "remote": "", "branch": "release", "mode": "pr"}]}
EOF
jq '(.roadmap_milestones[] | select(.id == "M3")).review = {"state": "none"}
    | (.roadmap_milestones[] | select(.id == "M3")).landed = [{"line": "dev", "target": "/dev", "series": "s1", "at": "2026-12-01"}]' \
  "$scratch_lines/specs/state.json" >"$scratch_lines/specs/state.json.new" \
  && mv "$scratch_lines/specs/state.json.new" "$scratch_lines/specs/state.json"
run_ri "$scratch_lines" --print >"$scratch_lines/print.md" 2>/dev/null
if grep -qxF -- '  - M3: Merged and gone -- completed, ready to slice -- 1/1 tasks done' "$scratch_lines/print.md" \
    && [[ -z "$(line_of "$scratch_lines/print.md" "## M3: Merged and gone")" ]]; then
  common_test_pass "per-line render-drop: a milestone landed on only one of two declared lines stays at the top, marked completed"
else
  common_test_fail "per-line render-drop: M3 landed on one of two lines should stay rendered ($(grep -F 'M3' "$scratch_lines/print.md" | tr '\n' ';'))"
fi

jq '(.roadmap_milestones[] | select(.id == "M3")).landed += [{"line": "release", "target": "/release", "series": "s2", "at": "2026-12-01"}]' \
  "$scratch_lines/specs/state.json" >"$scratch_lines/specs/state.json.new" \
  && mv "$scratch_lines/specs/state.json.new" "$scratch_lines/specs/state.json"
run_ri "$scratch_lines" --print >"$scratch_lines/print.md" 2>/dev/null
if ! grep -qF 'M3' "$scratch_lines/print.md" && ! grep -qF 'Merged and gone' "$scratch_lines/print.md"; then
  common_test_pass "per-line render-drop: landed on BOTH declared lines leaves the file entirely"
else
  common_test_fail "per-line render-drop: M3 landed on both lines should appear nowhere ($(grep -F -e 'M3' -e 'Merged and gone' "$scratch_lines/print.md" | tr '\n' ';'))"
fi

# No-declaration byte-identity regression: the SAME fixture, with NO .claude-extensions.json at
# all, renders byte-identical to the pre-existing (pre-specs/931) merged-exit fixture above --
# landing_lines never declared means the per-line conjunct is omitted entirely.
scratch_nolines="$(build_scratch)"
write_state_fixture_milestones "$scratch_nolines"
run_ri "$scratch_nolines" --print >"$scratch_nolines/print.md" 2>/dev/null
if diff -q "$scratch_ms/print.md" "$scratch_nolines/print.md" >/dev/null 2>&1; then
  common_test_pass "no-declaration regression: an undeclaring repository's rendered output is byte-identical to the pre-specs/931 fixture's own rendered output"
else
  common_test_fail "no-declaration regression: expected byte-identical output with no landing_lines declared" "$(diff "$scratch_ms/print.md" "$scratch_nolines/print.md")"
fi

# done_ids: the SAME "not yet merged, every member done" shape, but with its member already
# pruned by state-write.sh's own locked transform (task_ids empty, done_ids carries the member)
# -- $members (this file's own task_ids-union-done_ids fix) must read the union, or this would
# wrongly render "no tasks yet" instead of "completed, ready to slice -- 1/1 tasks done".
scratch_doneids="$(build_scratch)"
write_state_fixture_milestones "$scratch_doneids"
jq '(.roadmap_milestones[] | select(.id == "M3")).review.state = "approved"
    | (.roadmap_milestones[] | select(.id == "M3")).batches[0].task_ids = []
    | (.roadmap_milestones[] | select(.id == "M3")).batches[0].done_ids = [6]' \
  "$scratch_doneids/specs/state.json" >"$scratch_doneids/specs/state.json.new" \
  && mv "$scratch_doneids/specs/state.json.new" "$scratch_doneids/specs/state.json"
run_ri "$scratch_doneids" --print >"$scratch_doneids/print.md" 2>/dev/null
if grep -qxF -- '  - M3: Merged and gone -- completed, ready to slice -- 1/1 tasks done' "$scratch_doneids/print.md" \
    && [[ -z "$(line_of "$scratch_doneids/print.md" "## M3: Merged and gone")" ]]; then
  common_test_pass "done_ids: a wholly-pruned milestone (task_ids empty, done_ids carries the member) still renders completed with the correct done count"
else
  common_test_fail "done_ids: expected the done_ids union to still count as 1/1 done ($(grep -F 'M3' "$scratch_doneids/print.md" | tr '\n' ';'))"
fi

# ── Body: a runnable batch prints its command; its open members render with their tokens ────
ms_batch1="$(sed -n "/^\*\*Batch 1\*\* -- Foundations/,/^\`\`\`$/p" "$scratch_ms/print.md" | tr '\n' ';')"
if grep -qxF '**Batch 1** -- Foundations' "$scratch_ms/print.md" \
    && grep -qxF '/orchestrate 1, 2 --hard' "$scratch_ms/print.md"; then
  common_test_pass "body: a runnable batch renders its description and its /orchestrate line with stored flags"
else
  common_test_fail "body: batch 1 wrong ($ms_batch1)"
fi

if grep -qE '^1 ready +Item one$' "$scratch_ms/print.md" \
    && grep -qE '^2 blocked:1 +Item two$' "$scratch_ms/print.md"; then
  common_test_pass "body: member rows carry the token derived from the shared readiness map"
else
  common_test_fail "body: member row tokens wrong ($(grep -E '^[0-9]+ ' "$scratch_ms/print.md" | tr '\n' ';'))"
fi

# An intra-batch predecessor is NOT disqualifying: item 2 depends on item 1, both inside batch 1,
# and /orchestrate dispatches dependency-aware waves within one batch.
if grep -qxF '/orchestrate 1, 2 --hard' "$scratch_ms/print.md"; then
  common_test_pass "runnability: an intra-batch predecessor does not suppress the command"
else
  common_test_fail "runnability: batch 1 should still print its command despite the intra-batch edge"
fi

# ── Body: a finished batch and every completed task are absent ──────────────────────────────
if ! grep -qF 'Already finished' "$scratch_ms/print.md" \
    && ! grep -qF 'Item six' "$scratch_ms/print.md" \
    && ! grep -qF 'Archived nine' "$scratch_ms/print.md"; then
  common_test_pass "body: a batch with no open member, and every completed task, are absent entirely"
else
  common_test_fail "body: a finished batch or a completed task was rendered ($(grep -F -e 'Already finished' -e 'Item six' -e 'Archived nine' "$scratch_ms/print.md" | tr '\n' ';'))"
fi

if ! grep -qE '^6 ' "$scratch_ms/print.md" && ! grep -qE '^9 ' "$scratch_ms/print.md"; then
  common_test_pass "body: no member row for a done member"
else
  common_test_fail "body: a done member rendered a row"
fi

# ── Body: the runnability verdict and its fixed reason ladder ───────────────────────────────
# One case per rung. Each asserts BOTH that no command is printed for that batch and that the
# reason line names the rung that fired, so a ladder reordering fails here rather than silently
# naming a less substantive reason.
check_no_command() {
  local label="$1" desc="$2" expected_reason="$3" file="$4"
  local start block
  start="$(line_of "$file" "**Batch ${desc}")"
  if [[ -z "$start" ]]; then
    common_test_fail "ladder ($label): batch '**Batch ${desc}' not found in the render"
    return
  fi
  block="$(tail -n "+$start" "$file" | sed -n '1,12p')"
  if grep -qxF "$expected_reason" <<<"$block" && ! grep -qE '^/orchestrate ' <<<"$block"; then
    common_test_pass "ladder ($label): no command, reason '$expected_reason'"
  else
    common_test_fail "ladder ($label): expected '$expected_reason' and no command, got: $(tr '\n' ';' <<<"$block")"
  fi
}

check_no_command "hold" "3** -- In flight pair" "No command: on hold -- 5 is held" "$scratch_ms/print.md"
check_no_command "out-of-batch predecessor" "4** -- Out-of-batch dependent" "No command: waiting on 3 outside this batch" "$scratch_ms/print.md"
check_no_command "decision owed" "5** -- Decision owed" "No command: a decision is owed -- 10 is partial and waiting on it" "$scratch_ms/print.md"
check_no_command "externally blocked" "6** -- Externally blocked" "No command: externally blocked -- 11" "$scratch_ms/print.md"
check_no_command "blocked" "7** -- Blocked member" "No command: blocked -- 12" "$scratch_ms/print.md"

# The hold rung outranks the in-flight rung: batch 3 holds both a held member (5) and an
# in-flight one (4), and the reason names the hold. Remove the hold and the in-flight rung fires.
scratch_ladder="$(build_scratch)"
write_state_fixture_milestones "$scratch_ladder"
jq '(.active_projects[] | select(.project_number == 5)).status = "not_started"
    | (.active_projects[] | select(.project_number == 5)).dependencies = [12]' \
  "$scratch_ladder/specs/state.json" >"$scratch_ladder/specs/state.json.new" \
  && mv "$scratch_ladder/specs/state.json.new" "$scratch_ladder/specs/state.json"
run_ri "$scratch_ladder" --print >"$scratch_ladder/print.md" 2>/dev/null
check_no_command "in flight (hold removed)" "3** -- In flight pair" "No command: in flight -- 4" "$scratch_ladder/print.md"

# A decision that HAS been answered stops owing one: the same partial member then falls through
# the ladder to the structural fallback, and its member token drops the decision note.
scratch_answered="$(build_scratch)"
write_state_fixture_milestones "$scratch_answered"
cat >"$scratch_answered/specs/010_decision_owed/.decisions.json" <<'EOF'
[
  {"question": "Which backend should the fixture use?", "answer": "the first one", "cycle": 1}
]
EOF
run_ri "$scratch_answered" --print >"$scratch_answered/print.md" 2>/dev/null
check_no_command "decision answered" "5** -- Decision owed" "No command: no open member is ready" "$scratch_answered/print.md"
if grep -qE '^10 PARTIAL \(decision owed\) ' "$scratch_ms/print.md" \
    && grep -qE '^10 PARTIAL +Item ten$' "$scratch_answered/print.md"; then
  common_test_pass "decision owed: the member token carries the note only while the decision is unanswered"
else
  common_test_fail "decision owed: token wrong (owed='$(grep -E '^10 ' "$scratch_ms/print.md")' answered='$(grep -E '^10 ' "$scratch_answered/print.md")')"
fi

# ── Body: a milestone with no open batch says so rather than rendering nothing ──────────────
ms_l_m5="$(line_of "$scratch_ms/print.md" "## M5: Empty")"
if [[ -n "$ms_l_m5" ]] && grep -qxF 'No open batch.' "$scratch_ms/print.md"; then
  common_test_pass "body: a milestone with no open batch renders one explicit line"
else
  common_test_fail "body: M5 should render a 'No open batch.' line (m5=$ms_l_m5)"
fi

# ── The aim renders once, on its own line, under the body heading ───────────────────────────
if [[ -n "$ms_l_m1" ]] \
    && [[ "$(sed -n "$((ms_l_m1 + 2))p" "$scratch_ms/print.md")" == 'Make the workflow run.' ]]; then
  common_test_pass "body: the milestone aim renders on one line under its heading"
else
  common_test_fail "body: M1's aim should be the line under its heading (got '$(sed -n "$((ms_l_m1 + 2))p" "$scratch_ms/print.md")')"
fi

# ── Anchors still derive from the stored id, so an existing link does not break on a retitle ─
if [[ -n "$ms_l_m1" && "$(sed -n "$((ms_l_m1 - 1))p" "$scratch_ms/print.md")" == '<a id="milestone-m1"></a>' ]]; then
  common_test_pass "body: the section anchor derives from the stored id"
else
  common_test_fail "body: expected the milestone-m1 anchor above its heading"
fi

# ── The unscheduled line: one line of numbers, nothing lost ─────────────────────────────────
if [[ -n "$ms_l_unsched" ]] \
    && [[ "$(sed -n "$((ms_l_unsched + 2))p" "$scratch_ms/print.md")" == '13' ]]; then
  common_test_pass "unscheduled: an open task in no batch is reduced to one line of numbers"
else
  common_test_fail "unscheduled: expected '13' on its own line (got '$(sed -n "$((ms_l_unsched + 2))p" "$scratch_ms/print.md")')"
fi

# ── A long member title is truncated so the row stays within 100 characters ─────────────────
scratch_trunc="$(build_scratch)"
write_state_fixture_milestones "$scratch_trunc"
long_title="$(printf 'w%.0s' $(seq 1 140))"
jq --arg long "$long_title" '(.active_projects[] | select(.project_number == 1)).title = $long' \
  "$scratch_trunc/specs/state.json" >"$scratch_trunc/specs/state.json.new" \
  && mv "$scratch_trunc/specs/state.json.new" "$scratch_trunc/specs/state.json"
run_ri "$scratch_trunc" --print >"$scratch_trunc/print.md" 2>/dev/null
trunc_line="$(grep -E '^1 ready' "$scratch_trunc/print.md")"
if [[ "${#trunc_line}" -eq 100 && "$trunc_line" == *... ]]; then
  common_test_pass "truncation: a long member title is cut so the row is 100 characters, ending in an ellipsis"
else
  common_test_fail "truncation: expected a 100-character row ending in '...', got ${#trunc_line} characters"
fi

# ── Byte-identity: two consecutive renders of unchanged state are identical ─────────────────
run_ri "$scratch_ms" --print >"$scratch_ms/print2.md" 2>/dev/null
if cmp -s "$scratch_ms/print.md" "$scratch_ms/print2.md"; then
  common_test_pass "determinism: two consecutive renders of unchanged state are byte-identical"
else
  common_test_fail "determinism: a second render diverged ($(diff "$scratch_ms/print.md" "$scratch_ms/print2.md" | head -5 | tr '\n' ';'))"
fi

# --regenerate writes exactly what --print emits.
printf '%s\n' "$GENERATED_SENTINEL" >"$scratch_ms/specs/ROADMAP.md"
run_ri "$scratch_ms" --regenerate >/dev/null 2>"$scratch_ms/stderr-regen.txt"
if cmp -s "$scratch_ms/specs/ROADMAP.md" "$scratch_ms/print.md"; then
  common_test_pass "determinism: --regenerate writes byte-for-byte what --print emits"
else
  common_test_fail "determinism: --regenerate and --print diverged ($(diff "$scratch_ms/specs/ROADMAP.md" "$scratch_ms/print.md" | head -5 | tr '\n' ';'))"
fi

# ── The stderr marker's field set is unchanged by the redesign ──────────────────────────────
if grep -qE '^<!-- roadmap-generation mode=print tasks=10 topics=0 runs=10 pruned=0 retained=0 -->$' "$scratch_ms/stderr-print.txt"; then
  common_test_pass "milestone render: the stderr marker keeps its six fields and real counts"
else
  common_test_fail "milestone render: marker wrong ($(cat "$scratch_ms/stderr-print.txt"))"
fi

# ─── Case group: "Available now" and the honestly ranked blockers ───────────────────────────
#
# The section sits directly under the goals and above the body. It names the batches that can
# really run, in milestone order and then by the number of runnable tasks; says so explicitly
# when nothing is runnable; and names the blockers worth clearing in either case, each ranked by
# how many open tasks clearing it would really free.

avail_l="$(line_of "$scratch_ms/print.md" "## Available now")"
if [[ -n "$avail_l" && -n "$ms_l_goals" && -n "$ms_l_m1" \
      && "$ms_l_goals" -lt "$avail_l" && "$avail_l" -lt "$ms_l_m1" ]]; then
  common_test_pass "available now: the section sits directly under the goals and above the body"
else
  common_test_fail "available now: section position wrong (goals=$ms_l_goals avail=$avail_l m1=$ms_l_m1)"
fi

# The fixture's two runnable batches are M1 batch 1 and M2 batch 1; every other batch is
# suppressed by the runnability verdict and must not appear here.
avail_block="$(sed -n "${avail_l},$((ms_l_m1 - 1))p" "$scratch_ms/print.md")"
if grep -qxF '**M1 batch 1** -- Foundations' <<<"$avail_block" \
    && grep -qxF '/orchestrate 1, 2 --hard' <<<"$avail_block" \
    && grep -qxF '**M2 batch 1** -- Solo runnable' <<<"$avail_block" \
    && grep -qxF '/orchestrate 3' <<<"$avail_block"; then
  common_test_pass "available now: each runnable batch renders with its description and its own command"
else
  common_test_fail "available now: runnable batches wrong ($(tr '\n' ';' <<<"$avail_block"))"
fi

if [[ "$(grep -cE '^\*\*M[0-9]+ batch ' <<<"$avail_block")" -eq 2 ]] \
    && ! grep -qF '** -- In flight pair' <<<"$avail_block" \
    && ! grep -qF '** -- Out-of-batch dependent' <<<"$avail_block" \
    && ! grep -qF '** -- Decision owed' <<<"$avail_block" \
    && ! grep -qF '** -- Externally blocked' <<<"$avail_block" \
    && ! grep -qF '** -- Blocked member' <<<"$avail_block"; then
  common_test_pass "available now: a batch that cannot really run never appears, whatever stops it"
else
  common_test_fail "available now: an unrunnable batch was promoted ($(tr '\n' ';' <<<"$avail_block"))"
fi

# Milestone order is the primary key: M1's batch precedes M2's even though both are runnable.
avail_order="$(grep -oE '^\*\*M[0-9]+ batch [0-9]+' <<<"$avail_block" | tr '\n' ';')"
if [[ "$avail_order" == "**M1 batch 1;**M2 batch 1;" ]]; then
  common_test_pass "available now: ordered by milestone order first"
else
  common_test_fail "available now: expected M1 then M2, got '$avail_order'"
fi

# Within one milestone, the batch with more runnable tasks leads. Two runnable batches under M2:
# one with two runnable members, one with a single member -- the two-member batch must lead even
# though it comes second in the stored array.
scratch_width="$(build_scratch)"
write_state_fixture_milestones "$scratch_width"
jq '(.roadmap_milestones[] | select(.id == "M2")).batches =
      [ {"task_ids": [3], "description": "Narrow batch"},
        {"task_ids": [14, 15], "description": "Wide batch"} ]
    | .active_projects += [
        {"project_number": 14, "status": "not_started", "title": "Item fourteen", "dependencies": []},
        {"project_number": 15, "status": "not_started", "title": "Item fifteen", "dependencies": []} ]' \
  "$scratch_width/specs/state.json" >"$scratch_width/specs/state.json.new" \
  && mv "$scratch_width/specs/state.json.new" "$scratch_width/specs/state.json"
run_ri "$scratch_width" --print >"$scratch_width/print.md" 2>/dev/null
width_order="$(grep -oE '^\*\*M2 batch [0-9]+' "$scratch_width/print.md" | head -2 | tr '\n' ';')"
if [[ "$width_order" == "**M2 batch 2;**M2 batch 1;" ]]; then
  common_test_pass "available now: within one milestone, the batch with more runnable tasks leads"
else
  common_test_fail "available now: expected the wide batch first, got '$width_order'"
fi

# ── The empty case: nothing runnable, and the blockers still named ──────────────────────────
#
# Every open task in this fixture is held, blocked or waiting, so no batch can run. Items 20 and
# 21 are held. Item 22 names 20 alone, so clearing 20 frees it. Item 23 names BOTH 20 and 21, so
# it is freed by neither -- the task behind a second hold. Item 24 names 20 but is itself held,
# so it is not freed either.
scratch_empty="$(build_scratch)"
mkdir -p "$scratch_empty/specs/archive"
cat >"$scratch_empty/specs/state.json" <<'EOF'
{
  "primary_goals": [{"title": "Stuck", "aim": "Nothing can run.", "milestone_ids": ["N1"]}],
  "roadmap_milestones": [
    {"id": "N1", "title": "Stalled", "aim": "Waiting on holds.",
     "progress": {"status": "active"},
     "batches": [
       {"task_ids": [20, 22], "description": "Behind the first hold"},
       {"task_ids": [21, 23, 24], "description": "Behind both holds"}
     ]}
  ],
  "active_projects": [
    {"project_number": 20, "status": "hold", "title": "Held twenty", "dependencies": []},
    {"project_number": 21, "status": "hold", "title": "Held twenty-one", "dependencies": []},
    {"project_number": 22, "status": "not_started", "title": "Freed by twenty", "dependencies": [20]},
    {"project_number": 23, "status": "not_started", "title": "Behind two holds", "dependencies": [20, 21]},
    {"project_number": 24, "status": "hold", "title": "Held dependent", "dependencies": [20]}
  ]
}
EOF
run_ri "$scratch_empty" --print >"$scratch_empty/print.md" 2>/dev/null

if grep -qxF 'Nothing is runnable right now.' "$scratch_empty/print.md" \
    && ! grep -qE '^/orchestrate ' "$scratch_empty/print.md"; then
  common_test_pass "available now: an empty section says so explicitly and prints no command anywhere"
else
  common_test_fail "available now: expected an explicit empty line and no command ($(grep -E '^(Nothing|/orchestrate)' "$scratch_empty/print.md" | tr '\n' ';'))"
fi

if grep -qxF '### Worth clearing' "$scratch_empty/print.md"; then
  common_test_pass "blockers: the blockers worth clearing are named when nothing is runnable"
else
  common_test_fail "blockers: expected a 'Worth clearing' list ($(cat "$scratch_empty/print.md" | tr '\n' ';'))"
fi

# Item 20 frees exactly one open task (22). Item 23 is behind a second hold and is counted for
# neither blocker; item 24 is itself held and is counted for neither.
if grep -qxF -- '- On hold: 20 (Held twenty) -- clearing it frees 1 open task' "$scratch_empty/print.md"; then
  common_test_pass "blockers: a task behind a second hold, and a dependent that is itself held, are not counted as freed"
else
  common_test_fail "blockers: expected 20 to free exactly 1 open task ($(grep -F '- On hold' "$scratch_empty/print.md" | tr '\n' ';'))"
fi

# A blocker that frees nothing on its own is reduced to one line of numbers, never a line each:
# 21 and 24 are both held and free nothing, so they appear only there. This is what keeps the
# section from growing one line per held task as holds accumulate.
if grep -qxF -- 'Blocking only themselves (2): 21, 24' "$scratch_empty/print.md" \
    && ! grep -qF -- '- On hold: 21' "$scratch_empty/print.md" \
    && ! grep -qF -- '- On hold: 24' "$scratch_empty/print.md"; then
  common_test_pass "blockers: a blocker that frees nothing is reduced to one line of numbers, never a line each"
else
  common_test_fail "blockers: expected 'Blocking only themselves (2): 21, 24' and no per-task line ($(grep -F -e '- On hold' -e 'Blocking only' "$scratch_empty/print.md" | tr '\n' ';'))"
fi

blocker_order="$(grep -oE '^- On hold: [0-9]+' "$scratch_empty/print.md" | tr '\n' ';')"
# Only 20 frees anything, so it is the only ranked line.
if [[ "$blocker_order" == "- On hold: 20;" ]]; then
  common_test_pass "blockers: only a blocker that frees something is ranked on its own line"
else
  common_test_fail "blockers: expected only 20 ranked, got '$blocker_order'"
fi

# Removing the second hold makes item 23 freed by 20 alone: the count rises from 1 to 2. This is
# the isolating mutation for the second-predecessor clause -- nothing else about the fixture
# changes.
scratch_onehold="$(build_scratch)"
cp "$scratch_empty/specs/state.json" "$scratch_onehold/specs/state.json"
mkdir -p "$scratch_onehold/specs/archive"
jq '(.active_projects[] | select(.project_number == 21)).status = "completed"' \
  "$scratch_onehold/specs/state.json" >"$scratch_onehold/specs/state.json.new" \
  && mv "$scratch_onehold/specs/state.json.new" "$scratch_onehold/specs/state.json"
run_ri "$scratch_onehold" --print >"$scratch_onehold/print.md" 2>/dev/null
if grep -qxF -- '- On hold: 20 (Held twenty) -- clearing it frees 2 open tasks' "$scratch_onehold/print.md"; then
  common_test_pass "blockers: with the second hold gone, the task behind it counts as freed (1 -> 2)"
else
  common_test_fail "blockers: expected 20 to free 2 open tasks once 21 is completed ($(grep -F '- On hold' "$scratch_onehold/print.md" | tr '\n' ';'))"
fi

# ── Blockers are named in EITHER case: a store with a runnable batch AND a hold ──────────────
if grep -qxF '### Worth clearing' "$scratch_ms/print.md" \
    && grep -qxF -- 'Blocking only themselves (3): 5, 10, 11' "$scratch_ms/print.md" \
    && grep -qF '/orchestrate 1, 2 --hard' "$scratch_ms/print.md"; then
  common_test_pass "blockers: named even when a batch IS runnable -- the section reports them in either case"
else
  common_test_fail "blockers: expected the three blockers listed alongside a runnable batch ($(grep -F -e '- On hold' -e 'Blocking only' "$scratch_ms/print.md" | tr '\n' ';'))"
fi

# With every blocker freeing nothing, the section says so in place of a ranked list rather than
# rendering an empty heading.
if grep -qxF 'Clearing any one of these frees nothing on its own.' "$scratch_ms/print.md"; then
  common_test_pass "blockers: an all-zero-score list says so explicitly instead of rendering an empty heading"
else
  common_test_fail "blockers: expected the all-zero-score line ($(sed -n '/### Worth clearing/,+4p' "$scratch_ms/print.md" | tr '\n' ';'))"
fi

# ── The three blocker kinds, each recognised ────────────────────────────────────────────────
# All three kinds are recognised. In this fixture each frees nothing, so each appears in the
# one-line remainder; a dedicated fixture below proves each kind renders its own ranked line
# when it does free something.
if grep -qxF -- 'Blocking only themselves (3): 5, 10, 11' "$scratch_ms/print.md"; then
  common_test_pass "blockers: a hold, an external block and an owed decision are each recognised as a blocker kind"
else
  common_test_fail "blockers: expected all three recognised ($(sed -n '/### Worth clearing/,+4p' "$scratch_ms/print.md" | tr '\n' ';'))"
fi

# Each kind renders its own ranked line, with its own label, when clearing it frees something.
scratch_kinds="$(build_scratch)"
write_state_fixture_milestones "$scratch_kinds"
jq '.active_projects += [
      {"project_number": 30, "status": "not_started", "title": "Freed by the hold", "dependencies": [5]},
      {"project_number": 31, "status": "not_started", "title": "Freed by the decision", "dependencies": [10]},
      {"project_number": 32, "status": "not_started", "title": "Freed by the external block", "dependencies": [11]} ]
    | (.roadmap_milestones[] | select(.id == "M2")).batches +=
      [{"task_ids": [30, 31, 32], "description": "Dependents of the three blockers"}]' \
  "$scratch_kinds/specs/state.json" >"$scratch_kinds/specs/state.json.new" \
  && mv "$scratch_kinds/specs/state.json.new" "$scratch_kinds/specs/state.json"
run_ri "$scratch_kinds" --print >"$scratch_kinds/print.md" 2>/dev/null
if grep -qxF -- '- On hold: 5 (Item five) -- clearing it frees 1 open task' "$scratch_kinds/print.md" \
    && grep -qxF -- '- Decision owed: 10 (Item ten) -- clearing it frees 1 open task' "$scratch_kinds/print.md" \
    && grep -qxF -- '- Externally blocked: 11 (Item eleven) -- clearing it frees 1 open task' "$scratch_kinds/print.md"; then
  common_test_pass "blockers: each kind renders its own labelled, ranked line when clearing it frees something"
else
  common_test_fail "blockers: expected one ranked line per kind ($(grep -E '^- (On hold|Externally blocked|Decision owed)' "$scratch_kinds/print.md" | tr '\n' ';'))"
fi

# A partial task whose decision has been answered stops being a blocker at all -- it appears
# neither as a ranked line nor in the one-line remainder.
if ! grep -qF -- '- Decision owed: 10' "$scratch_answered/print.md" \
    && ! grep -qxF -- 'Blocking only themselves (3): 5, 10, 11' "$scratch_answered/print.md"; then
  common_test_pass "blockers: an answered decision stops the task being listed as a blocker"
else
  common_test_fail "blockers: 10 should not be listed once its decision is answered ($(grep -F -e 'Decision owed' -e 'Blocking only' "$scratch_answered/print.md" | tr '\n' ';'))"
fi

# The handoff mirror is never read: the same unanswered decision recorded ONLY in
# .orchestrator-handoff.json produces no blocker, because that mirror is written by a different
# writer on a different schedule.
scratch_mirror="$(build_scratch)"
write_state_fixture_milestones "$scratch_mirror"
rm -f "$scratch_mirror/specs/010_decision_owed/.return-meta.json"
cat >"$scratch_mirror/specs/010_decision_owed/.orchestrator-handoff.json" <<'EOF'
{
  "task_number": 10,
  "status": "partial",
  "user_decision": {"question": "Which backend should the fixture use?", "blocking": true}
}
EOF
run_ri "$scratch_mirror" --print >"$scratch_mirror/print.md" 2>/dev/null
if ! grep -qF -- '- Decision owed: 10' "$scratch_mirror/print.md"; then
  common_test_pass "blockers: a decision recorded only in the handoff mirror is never read"
else
  common_test_fail "blockers: the handoff mirror must not produce a blocker"
fi

# ── Determinism: the section derives from stored state alone ────────────────────────────────
run_ri "$scratch_empty" --print >"$scratch_empty/print2.md" 2>/dev/null
if cmp -s "$scratch_empty/print.md" "$scratch_empty/print2.md"; then
  common_test_pass "available now: two consecutive renders of the blocker ranking are byte-identical"
else
  common_test_fail "available now: the blocker ranking diverged between renders"
fi

# ─── Case group: primary_goals shapes ───────────────────────────────────────────────────────
#
# A store whose goals are bare strings has no milestone link at all, so every milestone falls
# under the "No goal" bullet rather than being dropped -- the day-one state of every repository
# that has not migrated its goals to objects.

scratch_strings="$(build_scratch)"
write_state_fixture_milestones "$scratch_strings"
jq '.primary_goals = ["First string goal", "Second string goal"]' \
  "$scratch_strings/specs/state.json" >"$scratch_strings/specs/state.json.new" \
  && mv "$scratch_strings/specs/state.json.new" "$scratch_strings/specs/state.json"
run_ri "$scratch_strings" --print >"$scratch_strings/print.md" 2>/dev/null
if grep -qxF -- '- First string goal' "$scratch_strings/print.md" \
    && grep -qxF -- '- No goal' "$scratch_strings/print.md" \
    && grep -qxF -- '  - M1: Workflow -- active -- 2/10 tasks done' "$scratch_strings/print.md" \
    && grep -qxF -- '  - M0: Ground truth -- completed, ready to slice -- gate not met' "$scratch_strings/print.md"; then
  common_test_pass "goals: a store of bare-string goals renders every milestone under 'No goal', none dropped"
else
  common_test_fail "goals: bare-string store should list every milestone under 'No goal' ($(grep -E '^(- |  - )' "$scratch_strings/print.md" | tr '\n' ';'))"
fi

# A store with no primary_goals at all falls back to active_goal, exactly as before.
scratch_fallback="$(build_scratch)"
write_state_fixture_milestones "$scratch_fallback"
jq 'del(.primary_goals)' "$scratch_fallback/specs/state.json" >"$scratch_fallback/specs/state.json.new" \
  && mv "$scratch_fallback/specs/state.json.new" "$scratch_fallback/specs/state.json"
run_ri "$scratch_fallback" --print >"$scratch_fallback/print.md" 2>/dev/null
if grep -qxF -- '- fallback goal text' "$scratch_fallback/print.md"; then
  common_test_pass "goals: a store with no primary_goals falls back to active_goal"
else
  common_test_fail "goals: expected the active_goal fallback ($(grep -E '^- ' "$scratch_fallback/print.md" | tr '\n' ';'))"
fi

# A goal object whose milestone_ids is absent renders its bullet and nothing under it -- no
# empty sub-list, no placeholder.
scratch_noids="$(build_scratch)"
write_state_fixture_milestones "$scratch_noids"
jq '.primary_goals = [{"title": "No links", "aim": "This goal names no milestone."}]' \
  "$scratch_noids/specs/state.json" >"$scratch_noids/specs/state.json.new" \
  && mv "$scratch_noids/specs/state.json.new" "$scratch_noids/specs/state.json"
run_ri "$scratch_noids" --print >"$scratch_noids/print.md" 2>/dev/null
noids_next="$(line_of "$scratch_noids/print.md" "- **No links**: This goal names no milestone.")"
if [[ -n "$noids_next" ]] && [[ "$(sed -n "$((noids_next + 1))p" "$scratch_noids/print.md")" == "" ]]; then
  common_test_pass "goals: a goal object with no milestone_ids renders its bullet alone"
else
  common_test_fail "goals: expected nothing under a goal with no milestone_ids (next line '$(sed -n "$((noids_next + 1))p" "$scratch_noids/print.md")')"
fi

# ─── Live-tree isolation guard ─────────────────────────────────────────────────────────────

REAL_ROADMAP_SUM_AFTER=""
REAL_STATE_SUM_AFTER=""
[[ -f "$REAL_ROADMAP" ]] && REAL_ROADMAP_SUM_AFTER="$(sha256sum "$REAL_ROADMAP" | awk '{print $1}')"
[[ -f "$REAL_STATE" ]] && REAL_STATE_SUM_AFTER="$(sha256sum "$REAL_STATE" | awk '{print $1}')"

if [[ "$REAL_ROADMAP_SUM_BEFORE" == "$REAL_ROADMAP_SUM_AFTER" && "$REAL_STATE_SUM_BEFORE" == "$REAL_STATE_SUM_AFTER" ]]; then
  common_test_pass "live-tree isolation: real specs/ROADMAP.md and specs/state.json untouched"
else
  common_test_fail "live-tree isolation: real specs/ROADMAP.md or specs/state.json CHANGED during this suite"
fi

echo
echo "Results: $PASSED passed, $FAILED failed"
if [[ "$FAILED" -eq 0 ]]; then
  exit 0
else
  exit 1
fi
