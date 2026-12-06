#!/usr/bin/env bash
# task-ref-ok:begin test fixture: every "task N" string below is a synthetic project_number
# literal (10, 11, 20, 21, 30-38, 40, 41, 50, 60, 61, 70) fed to the lint under test as fake
# fixture data, or that lint's own echoed output text quoting one back -- never a citation of a
# real task in this system's own backlog. Category-6 analog (test fixtures for the thing under
# test need concrete digits; a placeholder would not match the lint's own numeric parsing and
# would silently disable the assertion).
#
# test-lint-roadmap-batch-proposals.sh - Fixture suite for
# scripts/lint/lint-roadmap-batch-proposals.sh, which reads the authored roadmap entries in
# specs/state.json: one firing and one clean fixture per kept finding ((a), (c), (f)), the
# rejected dependent-only finding's absence, the absence of any terminal-member finding (owned
# by validate-state.sh Check 13), a clean store, the flat-shape fallback, a closed milestone
# being skipped, the removed --roadmap flag, and the advisory exit-code contract.
#
# Structural model: test-lint-json-channel-discipline.sh's common_test_resolve_subject call
# (mode=deploy-tree-first) and WORKDIR-fixture conventions. Class B strict mode (`set -uo
# pipefail`, no `-e`): this suite accumulates a PASSED/FAILED counter across many independent
# cases and must keep going past an individual case's failure to report everything that's wrong.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

LINT_SCRIPT="$(common_test_resolve_subject "lint-roadmap-batch-proposals.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lint/lint-roadmap-batch-proposals.sh" \
  "$SCRIPT_DIR/../lint/lint-roadmap-batch-proposals.sh")" || exit 2
common_test_declare_subject "$LINT_SCRIPT"

PASSED=0
FAILED=0

common_test_workdir_init

run_lint() {
  # Usage: run_lint <state_path> [extra args...]
  # --full is included by default: every existing case below exercises a single finding class's
  # own emission logic and predates the touched-milestone scope / remedy-bearing class filter,
  # so --full disables both of that filter's predicates and reproduces the pre-change
  # unconditional whole-state, all-classes scan byte-for-byte. The dedicated scope/filter cases
  # further down call run_lint_scoped instead, which omits --full.
  local stdout_file stderr_file state="$1"
  shift
  stdout_file="$(mktemp)"; stderr_file="$(mktemp)"
  bash "$LINT_SCRIPT" --verbose --full --state "$state" "$@" >"$stdout_file" 2>"$stderr_file"
  LAST_EXIT=$?
  LAST_STDOUT="$(cat "$stdout_file")"
  LAST_STDERR="$(cat "$stderr_file")"
  rm -f "$stdout_file" "$stderr_file"
}

run_lint_scoped() {
  # Usage: run_lint_scoped <state_path> [extra args...] -- no --full, so the default scope
  # (nothing touched) and any --touched-milestones argument actually take effect.
  local stdout_file stderr_file state="$1"
  shift
  stdout_file="$(mktemp)"; stderr_file="$(mktemp)"
  bash "$LINT_SCRIPT" --verbose --state "$state" "$@" >"$stdout_file" 2>"$stderr_file"
  LAST_EXIT=$?
  LAST_STDOUT="$(cat "$stdout_file")"
  LAST_STDERR="$(cat "$stderr_file")"
  rm -f "$stdout_file" "$stderr_file"
}

# write_state <path> <active_projects_json> <roadmap_milestones_json> [extra top-level jq]
write_state() {
  jq -n --argjson ap "$2" --argjson ms "$3" \
    '{active_projects: $ap, roadmap_milestones: $ms}'" ${4:-}" > "$1"
}
# one_ms <id> <batches_json> -- one active milestone
one_ms() {
  printf '[{"id":"%s","title":"T","aim":"A","progress":{"status":"active"},"batches":%s}]' "$1" "$2"
}

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Finding (a): the real observed failure -- two tasks sharing files under one component's
# certificate/ directory, one omitted from the batch.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Finding (a): real observed failure (shared certificate/ territory, one omitted)"
write_state "$WORKDIR/a-fire.json" '[
  {"project_number":10,"status":"not_started","file_scope":["components/framed_channel/certificate/a.txt","components/framed_channel/certificate/b.txt","components/framed_channel/certificate/c.txt"]},
  {"project_number":11,"status":"not_started","dependencies":[10],"file_scope":["components/framed_channel/certificate/b.txt"]}
]' "$(one_ms M1 '[{"task_ids":[10],"description":"d"}]')"
run_lint "$WORKDIR/a-fire.json"
if [ "$LAST_EXIT" -eq 0 ] && [ "$(echo "$LAST_STDOUT" | grep -c 'FINDING (a)')" -eq 1 ] \
   && echo "$LAST_STDOUT" | grep -q '^\[milestone M1 batch 1\] FINDING (a): task 11 ' \
   && echo "$LAST_STDOUT" | grep -q 'in-batch task 10' \
   && echo "$LAST_STDOUT" | grep -q 'certificate/b.txt'; then
  common_test_pass "finding (a): one finding, labelled [milestone M1 batch 1], naming both tasks and the shared path"
else
  common_test_fail "finding (a): expected exactly one labelled FINDING (a) naming tasks 10/11 and certificate/b.txt" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

# Clean: an omitted DEPENDENT with no territory overlap produces NO finding -- the rejected
# dependent-only finding stays absent.
common_test_info "Finding (a) clean: omitted dependent with no territory overlap"
write_state "$WORKDIR/a-clean.json" '[
  {"project_number":20,"status":"not_started","file_scope":["scripts/foo.sh"]},
  {"project_number":21,"status":"not_started","dependencies":[20],"file_scope":["scripts/bar.sh"]}
]' "$(one_ms M1 '[{"task_ids":[20],"description":"d"}]')"
run_lint "$WORKDIR/a-clean.json"
if [ "$LAST_EXIT" -eq 0 ] && [ "$(echo "$LAST_STDOUT" | grep -c 'FINDING')" -eq 0 ]; then
  common_test_pass "finding (a) clean: a dependency edge alone is never a finding"
else
  common_test_fail "finding (a) clean: expected zero findings" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Finding (c): a nine-member batch exceeds MAX_TASKS=8; no trimmed batch is proposed. An
# eight-member batch is clean.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Finding (c): nine-member batch exceeds MAX_TASKS=8, no trimmed batch proposed"
nine_tasks="$(jq -n -c '[range(30; 39) | {project_number: ., status: "not_started"}]')"
write_state "$WORKDIR/c-fire.json" "$nine_tasks" \
  "$(one_ms M2 '[{"task_ids":[30],"description":"small"},{"task_ids":[30,31,32,33,34,35,36,37,38],"description":"too big"}]')"
run_lint "$WORKDIR/c-fire.json"
if [ "$LAST_EXIT" -eq 0 ] \
   && echo "$LAST_STDOUT" | grep -q '^\[milestone M2 batch 2\] FINDING (c): batch has 9 tasks, exceeds MAX_TASKS=8' \
   && ! echo "$LAST_STDOUT" | grep -q '/orchestrate '; then
  common_test_pass "finding (c): labelled [milestone M2 batch 2], and no /orchestrate line is proposed"
else
  common_test_fail "finding (c): expected a labelled FINDING (c) and no proposed /orchestrate line" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi
write_state "$WORKDIR/c-clean.json" "$nine_tasks" \
  "$(one_ms M2 '[{"task_ids":[30,31,32,33,34,35,36,37],"description":"exactly eight"}]')"
run_lint "$WORKDIR/c-clean.json"
if [ "$LAST_EXIT" -eq 0 ] && [ "$(echo "$LAST_STDOUT" | grep -c 'FINDING (c)')" -eq 0 ]; then
  common_test_pass "finding (c) clean: an eight-member batch is within the cap"
else
  common_test_fail "finding (c) clean: expected no FINDING (c)" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# No terminal-member finding: a completed member and an unresolvable member are validate-state.sh
# Check 13's to report, never this lint's.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "No terminal-member finding: completed and unresolvable members are not reported here"
write_state "$WORKDIR/no-d.json" '[
  {"project_number":40,"status":"completed"},
  {"project_number":41,"status":"abandoned"}
]' "$(one_ms M1 '[{"task_ids":[40,41,99999],"description":"d"}]')"
run_lint "$WORKDIR/no-d.json"
if [ "$LAST_EXIT" -eq 0 ] && [ "$(echo "$LAST_STDOUT" | grep -c 'FINDING')" -eq 0 ] \
   && ! echo "$LAST_STDOUT" | grep -qi 'terminal\|does not exist'; then
  common_test_pass "terminal and unresolvable members produce no finding from this lint"
else
  common_test_fail "expected zero findings for terminal/unresolvable members" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Finding (f): an unresolvable path cited in a bounded roadmap string field, labelled with the
# field's state path; scoped to those fields only.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Finding (f): unresolvable citation in bounded roadmap fields"
jq -n '{
  active_projects: [{project_number: 50, status: "not_started",
    roadmap_annotation: "see `specs/999998_no_such_dir/reports/annot.md`",
    description: "not a roadmap field: `specs/999998_no_such_dir/reports/ignored.md`"}],
  primary_goals: ["goal citing `specs/999998_no_such_dir/goal.md`"],
  roadmap_milestones: [{id: "M1", title: "T", aim: "aim citing `specs/999998_no_such_dir/aim.md`",
    gate: "gate citing `specs/999998_no_such_dir/gate.md`",
    progress: {status: "active", note: "note citing `specs/999998_no_such_dir/note.md`"},
    batches: [{task_ids: [50], description: "batch citing `specs/999998_no_such_dir/batch.md`",
               rationale: "unbounded, not scanned: `specs/999998_no_such_dir/rationale.md`"}]}],
  roadmap_context: {overview: ["o `specs/999998_no_such_dir/overview.md`"],
    rules: ["r `specs/999998_no_such_dir/rules.md`"],
    conventions: ["c `specs/999998_no_such_dir/conventions.md`"]}
}' > "$WORKDIR/f-fire.json"
run_lint "$WORKDIR/f-fire.json"
f_ok=true
for want in \
  '\[primary_goals\[0\]\] FINDING (f): cited path does not resolve: `specs/999998_no_such_dir/goal.md`' \
  '\[roadmap_milestones\[0\]\.aim\] FINDING (f): .*aim.md' \
  '\[roadmap_milestones\[0\]\.gate\] FINDING (f): .*gate.md' \
  '\[roadmap_milestones\[0\]\.progress\.note\] FINDING (f): .*note.md' \
  '\[roadmap_milestones\[0\]\.batches\[0\]\.description\] FINDING (f): .*batch.md' \
  '\[roadmap_context\.overview\[0\]\] FINDING (f): .*overview.md' \
  '\[roadmap_context\.rules\[0\]\] FINDING (f): .*rules.md' \
  '\[roadmap_context\.conventions\[0\]\] FINDING (f): .*conventions.md' \
  '\[active_projects\[project_number=50\]\.roadmap_annotation\] FINDING (f): .*annot.md'; do
  echo "$LAST_STDOUT" | grep -q "^$want" || { f_ok=false; common_test_info "missing: $want"; }
done
if [ "$LAST_EXIT" -eq 0 ] && $f_ok && [ "$(echo "$LAST_STDOUT" | grep -c 'FINDING (f)')" -eq 9 ]; then
  common_test_pass "finding (f): each of the nine bounded fields is scanned and labelled with its state path"
else
  common_test_fail "finding (f): expected exactly nine labelled FINDING (f) lines" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi
if ! echo "$LAST_STDOUT" | grep -q 'ignored.md\|rationale.md'; then
  common_test_pass "finding (f): fields outside the bounded roadmap set (task description, batch rationale) are not scanned"
else
  common_test_fail "finding (f): a field outside the bounded roadmap set was scanned" "stdout=$LAST_STDOUT"
fi

common_test_info "Finding (f) clean: bare basename, cross-repo path, placeholder, shell command"
write_state "$WORKDIR/f-clean.json" '[{"project_number":60,"status":"not_started"}]' \
  "$(one_ms M1 '[{"task_ids":[60],"description":"`ci.yml` `~/Projects/other/file.md` `/abs/path.md` `specs/{NNN}_x/a.md` `rm a/b`"}]')"
run_lint "$WORKDIR/f-clean.json"
if [ "$LAST_EXIT" -eq 0 ] && [ "$(echo "$LAST_STDOUT" | grep -c 'FINDING (f)')" -eq 0 ] \
   && echo "$LAST_STDERR" | grep -q 'skipped 1 bare-basename candidate(s) and 2 cross-repository candidate(s)'; then
  common_test_pass "finding (f) clean: both false-positive classes are skipped and counted, never reported"
else
  common_test_fail "finding (f) clean: expected zero FINDING (f) lines and the skip counts" "exit=$LAST_EXIT stdout=$LAST_STDOUT stderr=$LAST_STDERR"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Clean store, empty store, flat fallback, closed milestone.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Clean store: no findings, scan line reports the milestone shape"
write_state "$WORKDIR/clean.json" '[
  {"project_number":60,"status":"not_started","file_scope":["a/one.sh"]},
  {"project_number":61,"status":"not_started","file_scope":["a/two.sh"]}
]' "$(one_ms M1 '[{"task_ids":[60],"description":"one"},{"task_ids":[61],"description":"two"}]')"
run_lint "$WORKDIR/clean.json"
if [ "$LAST_EXIT" -eq 0 ] && echo "$LAST_STDOUT" | grep -qx 'Scan complete. shape=milestones batches=2 findings=0 scope=full classes=all'; then
  common_test_pass "clean store: 'Scan complete. shape=milestones batches=2 findings=0 scope=full classes=all'"
else
  common_test_fail "clean store: expected a zero-finding scan line" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

echo '{"active_projects": []}' > "$WORKDIR/empty.json"
run_lint "$WORKDIR/empty.json"
if [ "$LAST_EXIT" -eq 0 ] && echo "$LAST_STDOUT" | grep -qx 'Scan complete. shape=none batches=0 findings=0 scope=full classes=all'; then
  common_test_pass "empty store: completes with shape=none, zero batches, zero findings"
else
  common_test_fail "empty store: expected shape=none and zero findings" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

common_test_info "Flat fallback: a store with no roadmap_milestones key is linted from roadmap_batches"
jq -n '{active_projects: [
    {project_number: 10, status: "not_started", file_scope: ["x/shared.txt"]},
    {project_number: 11, status: "not_started", file_scope: ["x/shared.txt"]}],
  roadmap_batches: [{task_ids: [10], description: "flat"}]}' > "$WORKDIR/flat.json"
run_lint "$WORKDIR/flat.json"
if [ "$LAST_EXIT" -eq 0 ] \
   && echo "$LAST_STDOUT" | grep -q '^\[batch 1\] FINDING (a): task 11 ' \
   && echo "$LAST_STDOUT" | grep -qx 'Scan complete. shape=flat batches=1 findings=1 scope=full classes=all'; then
  common_test_pass "flat fallback: finding labelled [batch 1], scan line reports shape=flat"
else
  common_test_fail "flat fallback: expected a [batch 1] finding and shape=flat" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

common_test_info "Closed milestone: its batches are not linted"
write_state "$WORKDIR/closed.json" '[
  {"project_number":10,"status":"completed","file_scope":["x/shared.txt"]},
  {"project_number":11,"status":"not_started","file_scope":["x/shared.txt"]},
  {"project_number":70,"status":"not_started","file_scope":["y/other.txt"]}
]' '[{"id":"M0","title":"T","aim":"A","progress":{"status":"closed","closed":"2026-01-01"},"batches":[{"task_ids":[10],"description":"closed work"}]},
     {"id":"M1","title":"T","aim":"A","progress":{"status":"active"},"batches":[{"task_ids":[70],"description":"open work"}]}]'
run_lint "$WORKDIR/closed.json"
if [ "$LAST_EXIT" -eq 0 ] && echo "$LAST_STDOUT" | grep -qx 'Scan complete. shape=milestones batches=1 findings=0 scope=full classes=all'; then
  common_test_pass "closed milestone: only the open milestone's batch is scanned"
else
  common_test_fail "closed milestone: expected batches=1 findings=0" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Finding (g): zero-ready-member batch (authored-batch width work). Synthetic fixture ids 80-81.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Finding (g): zero-ready-member batch"
write_state "$WORKDIR/g-fire.json" '[
  {"project_number":80,"status":"implementing"}
]' "$(one_ms G1 '[{"task_ids":[80],"description":"d"}]')"
run_lint "$WORKDIR/g-fire.json"
if [ "$LAST_EXIT" -eq 0 ] && echo "$LAST_STDOUT" | grep -q '^\[milestone G1 batch 1\] FINDING (g):'; then
  common_test_pass "finding (g) fires: no member of the batch satisfies the readiness predicate"
else
  common_test_fail "finding (g) should fire on an all-implementing batch" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

write_state "$WORKDIR/g-clean.json" '[
  {"project_number":81,"status":"not_started"}
]' "$(one_ms G1 '[{"task_ids":[81],"description":"d"}]')"
run_lint "$WORKDIR/g-clean.json"
if [ "$LAST_EXIT" -eq 0 ] && ! echo "$LAST_STDOUT" | grep -q 'FINDING (g)'; then
  common_test_pass "finding (g) stays silent: a batch with a ready member"
else
  common_test_fail "finding (g) should stay silent when a member is ready" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Finding (h): non-dependency-closed batch. DELIBERATELY narrower than the REJECTED-BY-DESIGN
# intra-batch-edge non-finding: an edge inside the batch must stay silent even here. Synthetic
# fixture ids 82-87.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Finding (h): out-of-batch non-terminal predecessor"
write_state "$WORKDIR/h-fire.json" '[
  {"project_number":82,"status":"not_started","dependencies":[83]},
  {"project_number":83,"status":"not_started"}
]' "$(one_ms H1 '[{"task_ids":[82],"description":"d"}]')"
run_lint "$WORKDIR/h-fire.json"
if [ "$LAST_EXIT" -eq 0 ] && echo "$LAST_STDOUT" | grep -q '^\[milestone H1 batch 1\] FINDING (h):.*83'; then
  common_test_pass "finding (h) fires: an out-of-batch, non-terminal predecessor is named"
else
  common_test_fail "finding (h) should fire and name the out-of-batch predecessor" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

common_test_info "Finding (h) negative control: an intra-batch dependencies[] edge is never a finding (REJECTED-BY-DESIGN, same as finding (a)'s own non-finding)"
write_state "$WORKDIR/h-intra.json" '[
  {"project_number":84,"status":"not_started","dependencies":[85]},
  {"project_number":85,"status":"not_started"}
]' "$(one_ms H1 '[{"task_ids":[84,85],"description":"d"}]')"
run_lint "$WORKDIR/h-intra.json"
if [ "$LAST_EXIT" -eq 0 ] && ! echo "$LAST_STDOUT" | grep -q 'FINDING (h)'; then
  common_test_pass "finding (h) stays silent: an intra-batch edge is never flagged"
else
  common_test_fail "finding (h) should stay silent on an intra-batch edge" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

common_test_info "Finding (h) negative control: a predecessor already covered by a closed milestone's own batch"
write_state "$WORKDIR/h-closed.json" '[
  {"project_number":86,"status":"not_started","dependencies":[87]},
  {"project_number":87,"status":"not_started"}
]' '[{"id":"H0","title":"T","aim":"A","progress":{"status":"closed","closed":"2026-01-01"},"batches":[{"task_ids":[87],"description":"closed work"}]},
     {"id":"H1","title":"T","aim":"A","progress":{"status":"active"},"batches":[{"task_ids":[86],"description":"open work"}]}]'
run_lint "$WORKDIR/h-closed.json"
if [ "$LAST_EXIT" -eq 0 ] && ! echo "$LAST_STDOUT" | grep -q 'FINDING (h)'; then
  common_test_pass "finding (h) stays silent: predecessor is covered by a closed milestone's batch"
else
  common_test_fail "finding (h) should stay silent when the predecessor is in a closed milestone" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Finding (i): milestone ordered before a predecessor milestone (checked, never constrained).
# Synthetic fixture ids 88-89.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Finding (i): an open milestone sits before another open milestone that is a transitive predecessor of its own member"
write_state "$WORKDIR/i-fire.json" '[
  {"project_number":88,"status":"not_started","dependencies":[89]},
  {"project_number":89,"status":"not_started"}
]' '[{"id":"I1","title":"T","aim":"A","progress":{"status":"active"},"batches":[{"task_ids":[88],"description":"d"}]},
     {"id":"I2","title":"T","aim":"A","progress":{"status":"active"},"batches":[{"task_ids":[89],"description":"d"}]}]'
run_lint "$WORKDIR/i-fire.json"
if [ "$LAST_EXIT" -eq 0 ] && echo "$LAST_STDOUT" | grep -q '^\[milestone I1\] FINDING (i):.*I2'; then
  common_test_pass "finding (i) fires: I1 sits before I2, its own transitive predecessor"
else
  common_test_fail "finding (i) should fire naming I1 before I2" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

common_test_info "Finding (i) negative control: the predecessor milestone already sits first in array order"
write_state "$WORKDIR/i-clean.json" '[
  {"project_number":88,"status":"not_started","dependencies":[89]},
  {"project_number":89,"status":"not_started"}
]' '[{"id":"I2","title":"T","aim":"A","progress":{"status":"active"},"batches":[{"task_ids":[89],"description":"d"}]},
     {"id":"I1","title":"T","aim":"A","progress":{"status":"active"},"batches":[{"task_ids":[88],"description":"d"}]}]'
run_lint "$WORKDIR/i-clean.json"
if [ "$LAST_EXIT" -eq 0 ] && ! echo "$LAST_STDOUT" | grep -q 'FINDING (i)'; then
  common_test_pass "finding (i) stays silent: predecessor milestone already sits first"
else
  common_test_fail "finding (i) should stay silent when array order already matches the dependency graph" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Default scope and remedy-bearing class filter, with a --full escape. Every fire/clean case
# above already demonstrates that --full reproduces the pre-change unscoped, all-classes output
# byte-for-byte (each passes run_lint, which always supplies --full, and matches the same finding
# text and counts the pre-change scan produced). This section covers the new behavior itself:
# the no-flag default, --touched-milestones scoping, the unconditional (g)/(h) class suppression,
# and the unknown-milestone-id refusal.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Default scope: no --touched-milestones means 'no milestone touched' -- zero scoped findings, even with real territory overlaps present"
write_state "$WORKDIR/scope-fire.json" '[
  {"project_number":90,"status":"not_started","file_scope":["z/shared1.txt"]},
  {"project_number":91,"status":"not_started","file_scope":["z/shared1.txt"]},
  {"project_number":92,"status":"not_started","file_scope":["z/shared2.txt"]},
  {"project_number":93,"status":"not_started","file_scope":["z/shared2.txt"]}
]' "$(jq -n -c '[
  {id:"SC1", title:"T", aim:"A", progress:{status:"active"}, batches:[{task_ids:[90], description:"d"}]},
  {id:"SC2", title:"T", aim:"A", progress:{status:"active"}, batches:[{task_ids:[92], description:"d"}]}
]')"
run_lint_scoped "$WORKDIR/scope-fire.json"
if [ "$LAST_EXIT" -eq 0 ] && [ "$(echo "$LAST_STDOUT" | grep -c 'FINDING')" -eq 0 ] \
   && echo "$LAST_STDOUT" | grep -qx 'Scan complete. shape=milestones batches=2 findings=0 scope=none classes=remedy-bearing'; then
  common_test_pass "default scope: zero scoped findings and the scan line names scope=none"
else
  common_test_fail "default scope: expected zero findings and scope=none" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

common_test_info "--touched-milestones scoping: only the named milestone's remedy-bearing finding is emitted"
run_lint_scoped "$WORKDIR/scope-fire.json" --touched-milestones SC1
if [ "$LAST_EXIT" -eq 0 ] && [ "$(echo "$LAST_STDOUT" | grep -c 'FINDING (a)')" -eq 1 ] \
   && echo "$LAST_STDOUT" | grep -q '^\[milestone SC1 batch 1\] FINDING (a): task 91 ' \
   && ! echo "$LAST_STDOUT" | grep -q 'milestone SC2' \
   && echo "$LAST_STDOUT" | grep -qx 'Scan complete. shape=milestones batches=2 findings=1 scope=touched:SC1 classes=remedy-bearing'; then
  common_test_pass "scoped run: SC1's finding (a) is emitted, SC2's is not"
else
  common_test_fail "scoped run: expected exactly SC1's FINDING (a) and none from SC2" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

common_test_info "(g)/(h)-only fixture: suppressed by default even when its milestone IS touched; both appear under --full"
run_lint_scoped "$WORKDIR/g-fire.json" --touched-milestones G1
if [ "$LAST_EXIT" -eq 0 ] && [ "$(echo "$LAST_STDOUT" | grep -c 'FINDING')" -eq 0 ]; then
  common_test_pass "finding (g) stays suppressed by default even with its own milestone touched"
else
  common_test_fail "finding (g) should stay suppressed by default regardless of scope" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi
run_lint_scoped "$WORKDIR/g-fire.json" --full
if [ "$LAST_EXIT" -eq 0 ] && echo "$LAST_STDOUT" | grep -q '^\[milestone G1 batch 1\] FINDING (g):'; then
  common_test_pass "finding (g) reappears under --full"
else
  common_test_fail "finding (g) should reappear under --full" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi
run_lint_scoped "$WORKDIR/h-fire.json" --touched-milestones H1
if [ "$LAST_EXIT" -eq 0 ] && [ "$(echo "$LAST_STDOUT" | grep -c 'FINDING')" -eq 0 ]; then
  common_test_pass "finding (h) stays suppressed by default even with its own milestone touched"
else
  common_test_fail "finding (h) should stay suppressed by default regardless of scope" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi
run_lint_scoped "$WORKDIR/h-fire.json" --full
if [ "$LAST_EXIT" -eq 0 ] && echo "$LAST_STDOUT" | grep -q '^\[milestone H1 batch 1\] FINDING (h):.*83'; then
  common_test_pass "finding (h) reappears under --full"
else
  common_test_fail "finding (h) should reappear under --full" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

common_test_info "Unknown milestone id in --touched-milestones is refused loudly, never silently matched against nothing"
run_lint_scoped "$WORKDIR/scope-fire.json" --touched-milestones ZZZ
if [ "$LAST_EXIT" -eq 2 ] && echo "$LAST_STDERR" | grep -q 'unknown milestone id in --touched-milestones: ZZZ'; then
  common_test_pass "unknown milestone id: refused with exit 2 naming the bad id"
else
  common_test_fail "unknown milestone id: expected exit 2 naming ZZZ" "exit=$LAST_EXIT stderr=$LAST_STDERR"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Interface: the rendered file is not an input (no --roadmap flag); a missing state file is a
# usage error; the lint never needs specs/ROADMAP.md to exist.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Interface: --roadmap is not accepted; missing state is exit 2"
run_lint "$WORKDIR/clean.json" --roadmap "$WORKDIR/no-such-ROADMAP.md"
if [ "$LAST_EXIT" -eq 2 ] && echo "$LAST_STDERR" | grep -q 'unknown argument: --roadmap'; then
  common_test_pass "interface: --roadmap is rejected as an unknown argument (exit 2)"
else
  common_test_fail "interface: expected exit 2 on --roadmap" "exit=$LAST_EXIT stderr=$LAST_STDERR"
fi
run_lint "$WORKDIR/does-not-exist.json"
if [ "$LAST_EXIT" -eq 2 ] && echo "$LAST_STDERR" | grep -q 'state file not found'; then
  common_test_pass "interface: a missing state file is a usage error (exit 2)"
else
  common_test_fail "interface: expected exit 2 on a missing state file" "exit=$LAST_EXIT stderr=$LAST_STDERR"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Advisory contract: exit code is 0 even with findings present. Pinned mechanically here (every
# sibling lint exits 1 on a violation; this one never does).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Advisory contract: exit code is 0 with findings present"
run_lint "$WORKDIR/a-fire.json"
if [ "$LAST_EXIT" -eq 0 ] && [ "$(echo "$LAST_STDOUT" | grep -c 'FINDING')" -ge 1 ]; then
  common_test_pass "advisory contract: exit 0 with findings present"
else
  common_test_fail "advisory contract: expected exit 0 with at least one finding present" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Shared whole-invocation verdict preamble (Phase 6). This lint's own PROJECT_ROOT resolution
# (resolve_project_root(), walking up from SCRIPT_DIR for a `specs/` directory) is independent
# of --state, so the ordinary WORKDIR-fixture pattern above can never exercise it: SCRIPT_DIR is
# always wherever the lint script itself lives (this repository), never the scratch state file's
# directory. A dedicated scratch TREE is built here instead -- the lint script plus every
# library it sources, copied from the SOURCE STORE (never the deployed copy, for a true read),
# into a `<scratch>/.claude/scripts/lint/` + `<scratch>/.claude/scripts/lib/` layout so
# SCRIPT_DIR resolves inside the scratch and PROJECT_ROOT walks up to the scratch root itself
# (which has its own `specs/`).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
build_lint_scratch() {
  local scratch
  scratch="$(mktemp -d -p "$WORKDIR")"
  mkdir -p "$scratch/.claude/scripts/lint" "$scratch/.claude/scripts/lib" "$scratch/specs"
  cp "$SCRIPT_DIR/../lint/lint-roadmap-batch-proposals.sh" "$scratch/.claude/scripts/lint/lint-roadmap-batch-proposals.sh"
  for f in common.sh file-scope-overlap.sh roadmap-entries-lib.sh task-classification-lib.sh \
           task-readiness-lib.sh batch-admission-lib.sh runtime-file-patterns.sh; do
    [ -f "$SCRIPT_DIR/../lib/$f" ] && cp "$SCRIPT_DIR/../lib/$f" "$scratch/.claude/scripts/lib/$f"
  done
  chmod +x "$scratch/.claude/scripts/lint/lint-roadmap-batch-proposals.sh"
  echo '{"active_projects": [], "roadmap_milestones": []}' > "$scratch/specs/state.json"
  echo "$scratch"
}

run_lint_scratch() {
  # Usage: run_lint_scratch <scratch> [extra args...]
  local scratch="$1"; shift
  local stdout_file stderr_file
  stdout_file="$(mktemp)"; stderr_file="$(mktemp)"
  ( cd "$scratch" && bash "$scratch/.claude/scripts/lint/lint-roadmap-batch-proposals.sh" --verbose "$@" >"$stdout_file" 2>"$stderr_file" )
  LAST_EXIT=$?
  LAST_STDOUT="$(cat "$stdout_file")"
  LAST_STDERR="$(cat "$stderr_file")"
  rm -f "$stdout_file" "$stderr_file"
}

common_test_info "Whole-invocation verdict preamble: a refusing verdict (off the declared branch) is stated up front"
scratch="$(build_lint_scratch)"
echo '{"extensions":{},"version":1,"integration_branch":"lrbp-trunk"}' > "$scratch/.claude-extensions.json"
( cd "$scratch" && git init -q -b lrbp-trunk && git config user.email t@t.invalid && git config user.name t \
    && git add -- specs/state.json .claude-extensions.json >/dev/null 2>&1 \
    && git commit -q -m seed >/dev/null 2>&1 && git checkout -q -b lrbp-side >/dev/null 2>&1 )
run_lint_scratch "$scratch"
if [ "$LAST_EXIT" -eq 0 ] && echo "$LAST_STDOUT" | grep -qF "ADMISSION WOULD REFUSE (off_integration_branch)" \
   && echo "$LAST_STDOUT" | grep -qF "'lrbp-side'" && echo "$LAST_STDOUT" | grep -qF "'lrbp-trunk'" \
   && echo "$LAST_STDOUT" | grep -qF "Scan complete."; then
  common_test_pass "preamble: a refusing verdict is stated up front, naming both branches, and the scan still runs afterward"
else
  common_test_fail "preamble: expected the refusal preamble plus a completed scan" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

common_test_info "Whole-invocation verdict preamble: an admit-plus-warning verdict renders the warning"
scratch="$(build_lint_scratch)"
echo '{"extensions":{},"version":1,"integration_branch":"lrbp2-trunk"}' > "$scratch/.claude-extensions.json"
mkdir -p "$scratch/leftover"
echo "x" > "$scratch/leftover/dirty.txt"
( cd "$scratch" && git init -q -b lrbp2-trunk && git config user.email t@t.invalid && git config user.name t \
    && git add -- specs/state.json .claude-extensions.json leftover/dirty.txt >/dev/null 2>&1 \
    && git commit -q -m seed >/dev/null 2>&1 )
echo "changed" >> "$scratch/leftover/dirty.txt"
run_lint_scratch "$scratch"
if [ "$LAST_EXIT" -eq 0 ] && echo "$LAST_STDOUT" | grep -qF "leftover/dirty.txt" \
   && echo "$LAST_STDOUT" | grep -qi "WARNING:" && echo "$LAST_STDOUT" | grep -qF "Scan complete."; then
  common_test_pass "preamble: an admit-plus-warning verdict renders the warning, and the scan still runs"
else
  common_test_fail "preamble: expected an admit-plus-warning preamble plus a completed scan" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

common_test_info "Whole-invocation verdict preamble: a clean, declared scratch renders no preamble noise at all"
scratch="$(build_lint_scratch)"
echo '{"extensions":{},"version":1,"integration_branch":"lrbp3-trunk"}' > "$scratch/.claude-extensions.json"
( cd "$scratch" && git init -q -b lrbp3-trunk && git config user.email t@t.invalid && git config user.name t \
    && git add -- specs/state.json .claude-extensions.json >/dev/null 2>&1 \
    && git commit -q -m seed >/dev/null 2>&1 )
run_lint_scratch "$scratch"
if [ "$LAST_EXIT" -eq 0 ] && ! echo "$LAST_STDOUT" | grep -qi "WARNING:" \
   && ! echo "$LAST_STDOUT" | grep -qF "ADMISSION WOULD REFUSE" && echo "$LAST_STDOUT" | grep -qF "Scan complete."; then
  common_test_pass "preamble: a clean declared scratch renders no preamble noise"
else
  common_test_fail "preamble: expected no preamble noise for a clean declared scratch" "exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

echo ""
echo "Results: $PASSED passed, $FAILED failed"
if [ "$FAILED" -eq 0 ]; then
  exit 0
else
  exit 1
fi
# task-ref-ok:end
