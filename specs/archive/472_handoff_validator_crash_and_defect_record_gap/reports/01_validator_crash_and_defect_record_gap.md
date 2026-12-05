# Research Report: Task #472

**Task**: 472 - Stop validate-handoff.sh aborting on a string-shaped blockers array, and stop the
defect recorder refusing every consumer-repo attribution
**Started**: 2026-12-01T03:40:00Z
**Completed**: 2026-12-01T04:05:00Z
**Effort**: ~2 hours
**Dependencies**: 328, 378, 428, 435 (serializing-only, shared file territory), 556 (substantively
resolves sub-problem 1), 570 (serializing-only, unrelated concern)
**Sources/Inputs**: Codebase (agent-system/extensions/core/ and lean/ source store, deployed
`.claude/` tree), git log/show, live execution of `validate-handoff.sh` and
`system-defect-record.sh` against hand-built fixtures, `specs/state.json`/`specs/TODO.md`,
closed-task artifacts for tasks 556, 551, 337
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Both sub-problems named by this task's dispatch are **already substantively resolved** by
  prior, independently-landed work: task 556 (`validate_handoff_crash_and_blockers_shape`,
  completed 2026-11-30, a declared dependency of this task) fixed sub-problem 1's crash and
  authoring-site gap; task 551 (`orchestrate_stale_handoff_recurrence_and_missing_defect_record`,
  archived, completed 2026-11-26, *not* a declared dependency but overlapping territory) fixed
  sub-problem 2's structural refusal. Both fixes are live in the current source-store code and
  were independently re-verified in this research pass by direct execution, not by trusting the
  prior summaries.
- Re-running `validate-handoff.sh` against a fixture reproducing the exact historical incident
  (four plain-string `blockers` entries) now exits **1** with the Validation Summary reached, not
  the previously-observed abort at jq's exit 5 — empirically confirmed in this pass (see Findings).
- Re-running `system-defect-record.sh` with the exact arguments the `HANDOFF_VALIDATION_FAILED`
  postflight call site passes, from a scratch directory shaped like a consumer repo with no
  `agent-system/` tree at all, now **succeeds (exit 0) and writes a durable `specs/events.jsonl`
  row** — empirically confirmed in this pass by direct reproduction, where the task's own
  provenance section recorded exit 3 REFUSING.
- The two acceptance criteria tied to these fixes are **not yet fully met on the letter of the
  dispatch's text**, despite the underlying mechanisms working: (1) Check 7's `[FAIL]` line
  aggregates non-conforming `blockers[]` entries by kind and count, never citing the specific
  array index(es), so "names the offending index" is not literally satisfied; (2) no test in
  `test-orchestrate-cycle-postflight.sh` pins the now-working unresolvable-agent durable-recording
  behavior specifically for the `HANDOFF_VALIDATION_FAILED` defect class (the existing Case
  850/851 pair covers only `RETURN_META_SCHEMA_VIOLATION`).
- Acceptance criteria 3 (authoring-site statement) and 4 (Check 5 ruling coherence) are **fully
  met already**, with no further code change needed — only a decision to close them as
  already-settled.
- Recommended approach: a narrow plan with two small phases (index-citation in Check 7's message;
  one new `test-orchestrate-cycle-postflight.sh` case mirroring Case 850/851 for
  `HANDOFF_VALIDATION_FAILED`), closing out the acceptance criteria against already-working
  mechanisms rather than re-deriving a fix from scratch.

## Context & Scope

This task's dispatch (`.dispatch/4.md`) names two sub-problems observed together in one dispatch
in a consumer repository (BimodalLogic, task 761, 2026-11-04): (1) `validate-handoff.sh` aborting
under `set -euo pipefail` when a `blockers[]` entry is a bare string rather than the canonical
object shape, and (2) `system-defect-record.sh` structurally refusing to record a
`HANDOFF_VALIDATION_FAILED` defect from any consumer repository because its `--dispatched-agent`
resolution globs a tree (`agent-system/extensions/*/agents/`) that exists only in the source-store
repo. The dispatch explicitly instructs: do not invent a new fix pattern for sub-problem 1 — reuse
the pattern already used for `artifacts[]` (closed record `pin_handoff_artifacts_element_shape`);
and read the closed record `handoff_required_fields_and_dropped_failure`'s ruling before touching
Check 5.

The task's own `## Recorded Starting Position` section dates its description to 2026-11-04 and
explicitly instructs re-deriving any claim about external state rather than trusting the
description. This research pass follows that instruction: every claim below about current code
behavior was re-verified by reading the live source-store files and, for the two central claims,
by direct execution against fixtures — not by citing the dispatch's own narrative as current fact.

## Findings

### Codebase Patterns

**Sub-problem 1 is fixed, and the fix is task 556's, already a declared dependency.**
`agent-system/extensions/core/scripts/validate-handoff.sh`'s Check 7 (lines 330-397) now:
- type-switches each `blockers[]` entry (object / string / other) instead of blindly indexing
  `.phase`/`.target` with a swallowed exit code,
- replaces every `2>/dev/null`-masked per-entry jq probe with an explicit `if ! var=$(...)`
  failure branch that emits a named `[FAIL]` instead of propagating jq's exit code under
  `set -euo pipefail`,
- reaches the `Validation Summary` block and exits **1** (the validator's own code) for any
  non-conforming shape, never jq's exit 5.

Verified live (not merely read) by writing a fixture reproducing the exact original incident
shape — `"blockers": ["could not close goal a", "could not close goal b", "could not close goal
c", "could not close goal d"]` under `status: "partial"` — and running
`agent-system/extensions/core/scripts/validate-handoff.sh` against it directly:

```
[FAIL] 4 blocker(s) are not the canonical object shape (4 bare string(s)) -- repair to
  {"phase": ..., "target": ...} ...
========================================
Validation Summary
========================================
Passed:   11
Warnings: 1
Failed:   1
HANDOFF VALIDATION FAILED
EXIT CODE: 1
```

This directly falsifies the dispatch's own provenance claim that exit code 5 and a missing
Validation Summary are *current* behavior — they were true when the dispatch was written
(2026-11-04) and are no longer true after task 556 landed (2026-11-30). The full
`test-validate-handoff.sh` suite (19 cases, including four blockers-element-shape fixtures added
by task 556: `accept-blockers-object-shape`, `reject-blockers-string-shape`,
`reject-blockers-object-missing-target`, `reject-blockers-non-probeable-entry`) passes 19/0 in
this repo right now.

**The authoring-site gap (sub-problem 1(c)) is closed.** Both
`agent-system/extensions/core/agents/general-implementation-agent.md` (around line 1018) and
`agent-system/extensions/lean/agents/lean-implementation-agent.md` (around line 202) now carry an
identical sentence: a `blockers[]` entry "MUST use the canonical `{phase, target}` object shape
..., never a bare string: `validate-handoff.sh` fails a handoff whose entry is not that shape,"
pointing at `docs/architecture/handoff-schema.md`'s `### blockers` section. The dispatch's named
third file, `lean-implementation-hard-agent.md`, does not exist in this repo — confirmed by
`find`; per `CLAUDE.md`'s Hard Mode section, there is no separate `-hard`-suffixed agent any more
("`--hard` dispatches the SAME agent as standard mode"), so this named check-site is moot, not a
gap. `context/schemas/orchestrator-handoff-schema.json`'s `properties.blockers.description` and
`docs/architecture/handoff-schema.md`'s `### blockers` section both state the object as the only
accepted shape, naming the bare-string and `{description, resolution}` rejections explicitly —
confirmed by reading both files directly.

**The write-time-gate question has a different, more specific answer than the dispatch's
premise.** The dispatch states the write-time hook "evidently does not check element shape." That
premise does not hold up under direct reading of
`agent-system/extensions/core/hooks/validate-handoff-location.sh`: the hook's content check (added
by task 337, 2026-10-05, well before the 2026-11-04 incident) delegates its pass/fail verdict
entirely to `validate-handoff.sh`'s own exit code (`if [ "$hv_exit" -eq 0 ]`) — it never inspects
`blockers[]` itself. This means the hook would have rejected (exit 2) a string-shaped `blockers[]`
write at the time of the incident too, *if* the write had gone through the Write/Edit tool,
because even the pre-fix validator's abort (exit 5) is non-zero and would have triggered the
hook's rejection branch. Since the bad-shaped handoff demonstrably reached disk and reached
postflight intact, the write must have bypassed the hook by a different route. The hook's own
header comment documents exactly such a route as a known, deliberate limitation: it reads
`tool_input.file_path`, which only Write/Edit tool calls carry, and is "STRUCTURALLY BLIND to
handoff writes performed by Bash redirection" (e.g. `jq -n ... > "$handoff_path"` or a heredoc).
The best-supported explanation, given the evidence available in this repo, is that the original
dispatch's handoff write used such a Bash-redirect path, not that the content check is shape-blind
— but this cannot be independently confirmed against the BimodalLogic repo's own session
transcript, which is not accessible from here. This is a finding, not a definitively closed
question; it does not block the plan but should be stated as the probable (not certain)
explanation if this record is updated.

**The Check 5 (`continuation_path`/`partial`) ruling is already settled, consistently, in three
places — acceptance criterion 4 requires no code change.** `validate-handoff.sh`'s own comments at
Check 5 (lines 253-257, 293-313) state the deliberate, status-conditioned design: the WARN fires
only when `status` is `partial`/`blocked` with no continuation pointer set, and stays
non-escalating by design (verified by the test-tripwire note in the same comment block).
`docs/architecture/handoff-schema.md`'s `### continuation_path` section (lines 426-438) states the
identical ruling verbatim ("**Ruling: absence is reported only when `status` is `partial` or
`blocked`**"), explicitly citing that the ruling landed via the closed record referenced by this
task's dispatch (`handoff_required_fields_and_dropped_failure`, archived as task 337).
`context/contracts/wrap-up.md` states the matching authoring-side rule: `continuation_path`/
`continuation_context` is required only "When `status = "partial"` or `status = "blocked"`." All
three surfaces — validator, schema document, authoring instruction — already agree. This item can
be closed with a verdict of "already settled, no change needed," exactly as the dispatch's own
text anticipates for that branch of the decision ("If it was settled, record that the contract is
already coherent and close this item without a change").

**Sub-problem 2 is fixed, by task 551 — not a declared dependency of this task, but fully
overlapping territory, confirmed by live reproduction in this pass.** Task 551
(`orchestrate_stale_handoff_recurrence_and_missing_defect_record`, archived, completed 2026-11-26)
added an additive `--attributed-path-fallback PATH` flag to `system-defect-record.sh`, consulted
only after `--attributed-path` is absent and `--dispatched-agent`'s two resolution routes (direct
glob, then the extensions-manifest route) both fail — and applied it to exactly the three
`--dispatched-agent`-only call sites named by this task's dispatch:
`RETURN_META_SCHEMA_VIOLATION`, `HANDOFF_VALIDATION_FAILED`, and `RECOVERY_DECLINED` (confirmed by
grep: `--attributed-path-fallback` appears at `orchestrate-cycle-postflight.sh` lines 582, 822,
1183, each alongside a `--dispatched-agent "$agent_name"` call it was previously missing a
fallback for). The fallback resolution in `system-defect-record.sh` (lines 296-304) is a pure
string-prefix check against `agent-system/extensions/*` — it does **not** require the path to
exist on disk — so a fixed literal like `"agent-system/extensions/core/skills/skill-orchestrate/
SKILL.md"` (the value `attributed_path` already holds at line 547) resolves successfully as
Signal B attribution even when no `agent-system/` tree exists anywhere in the invoking repo. Task
551 additionally removed every `2>/dev/null` that had been masking the recorder's own `REFUSING`
reason from the operator (confirmed: no `2>/dev/null` appears on any `system-defect-record.sh`
invocation line in the current `orchestrate-cycle-postflight.sh`).

This was re-verified in this research pass by direct reproduction, not by trusting task 551's
summary: a scratch directory was built with a `.claude/scripts/` layout mirroring a deployed
consumer repo (copied scripts/libs, **no** `agent-system/` tree anywhere), and
`system-defect-record.sh` was invoked with exactly the defect class, detecting site, and
`--dispatched-agent lean-implementation-agent` arguments the `HANDOFF_VALIDATION_FAILED` call site
passes, plus the fallback it now also passes:

```
$ bash .claude/scripts/system-defect-record.sh \
    --defect-class HANDOFF_VALIDATION_FAILED \
    --detecting-site "skill-orchestrate/SKILL.md:cycle-postflight-handoff-validation" \
    --task 999999 --session sess_test_472_repro \
    --message "repro test from consumer-shaped repo with no agent-system tree" \
    --dispatched-agent lean-implementation-agent \
    --attributed-path-fallback "agent-system/extensions/core/skills/skill-orchestrate/SKILL.md"
evt_1796096870591_XAKcy7
EXIT CODE: 0
```

and `specs/events.jsonl` in that scratch directory gained exactly one new row with
`"defect_class":"HANDOFF_VALIDATION_FAILED"`, `"dispatched_agent":"lean-implementation-agent"`,
and `"attributed_source_path":"agent-system/extensions/core/skills/skill-orchestrate/SKILL.md"`.
Where the dispatch's provenance section recorded exit 3 REFUSING for this exact call shape, the
current code now exits 0 and records durably. The scratch directory was discarded after
verification; it left no trace in this repository.

### External Resources

Not applicable — this is a pure internal-codebase defect-record task with no external
documentation dependency.

## Recommendations

A short plan, not a full re-derivation, is the right next step. Two concrete, narrowly-scoped
items remain open against the dispatch's literal acceptance text; the other two are closeable
without further code change:

1. **Acceptance criterion 1 (partial — "names the offending index" not yet literal):** Check 7's
   aggregate `[FAIL]` message ("N blocker(s) are not the canonical object shape (...)") reports
   counts and kinds but never which array index(es) are non-conforming. Verified directly: a
   3-entry mixed fixture (`[{phase,target}, "bad string", {phase,target}]`) produces `[FAIL] 1
   blocker(s) are not the canonical object shape (1 bare string(s))` with no `blockers[1]`
   citation anywhere in the output. A minimal fix: emit one `log_fail "blockers[$i]: ..."` line
   per non-conforming entry inside the existing loop (mirroring the jq-probe-failure branches,
   which already do this), in addition to or instead of the current aggregate summary line. Add
   a fixture to `test-validate-handoff.sh` with a MIXED array (some conforming, some not) and
   assert the specific bad index appears in the output — the existing four fixtures are all
   uniformly-bad arrays, which cannot distinguish "names the index" from "names the count."
2. **Acceptance criterion 2 (partial — mechanism works, but untested for this defect class):**
   the `--attributed-path-fallback` mechanism is confirmed live and working for
   `HANDOFF_VALIDATION_FAILED` (reproduced above), but `test-orchestrate-cycle-postflight.sh`'s
   only unresolvable-agent durable-recording proof (Case 850/851) exercises
   `RETURN_META_SCHEMA_VIOLATION`, not `HANDOFF_VALIDATION_FAILED`. Add one case mirroring
   850/851's shape (no `stub_agent_file` call, no `.claude-extensions.json`) but driving the
   handoff-validation gate instead, asserting a durable `HANDOFF_VALIDATION_FAILED` row lands in
   `detected_defects`/`specs/events.jsonl`. This closes the acceptance criterion on its own terms
   rather than relying on cross-defect-class inference.
3. **Acceptance criterion 3 (already met):** no further change — `general-implementation-agent.md`
   and `lean-implementation-agent.md` already state the canonical shape; close with a reference
   to task 556 rather than a new edit.
4. **Acceptance criterion 4 (already met):** no further change — record the verdict that Check
   5's ruling is already settled and coherent across the validator, the schema document, and
   `wrap-up.md`, citing task 337 as the origin, per the dispatch's own "if settled, close without
   a change" branch.
5. Do not re-implement sub-problem 1 or sub-problem 2's core mechanisms — both are live, tested
   (19/19 and 389/389 respectively per task 556's and 551's own verification), and independently
   re-confirmed in this pass. A plan built from this report should scope itself to the two
   narrow items above plus the Check-5 closure note, not a restatement of already-shipped work.
6. If this record is updated, state the write-time-gate explanation (Findings, above) as the
   *probable* cause rather than a confirmed one, since the originating session's transcript in
   the consumer repo is not accessible from here to confirm the write method directly.

## Decisions

- Treated task 556 and task 551 as authoritative, already-landed fixes for sub-problems 1 and 2
  respectively, on the basis of direct re-execution against fixtures in this repo — not solely on
  the strength of their own summaries — per this task's own instruction to re-derive external-state
  claims rather than trust carried figures.
- Did not attempt to independently resolve the "why did the write-time gate not catch it"
  question beyond identifying the best-supported mechanical explanation available from this
  repo's own code and git history; flagged it as probable, not certain, rather than asserting it
  as settled fact.
- Did not propose widening the authoring-site sweep beyond the two files task 556 already touched
  (`general-implementation-agent.md`, `lean-implementation-agent.md`) — this task's own dispatch
  text names only those two (plus a now-nonexistent hard-agent file) as needing the check, and
  task 556 already recorded the ~42-file wider sweep as a deliberate, separately-scoped
  follow-up, not a defect in this task's scope.

## Risks & Mitigations

- **Risk**: a plan drafted from this report might mistakenly re-touch `validate-handoff.sh`'s
  Check 7 abort logic or `system-defect-record.sh`'s resolution precedence, which are both already
  correct and tested. **Mitigation**: scope the plan strictly to (a) per-index `[FAIL]` citation
  inside the existing loop and (b) one additional postflight test case; do not alter the
  resolution precedence order or the `set -euo pipefail` posture.
- **Risk**: closing acceptance criteria 3 and 4 "without a change" could be mistaken for skipping
  verification. **Mitigation**: the plan should still add an explicit statement (in the plan
  itself, and optionally a one-line cross-reference in `handoff-schema.md` or this task's own
  summary) naming task 556/337 as the origin of the already-satisfied state, so a future reader
  does not re-open either question.
- **Risk**: the per-index `[FAIL]` message change could regress the four existing uniformly-bad
  fixtures if the aggregate line is removed rather than supplemented. **Mitigation**: add the
  per-index lines additively (as the jq-probe-failure branches already do) rather than replacing
  the aggregate summary line, and re-run the full 19-case suite after the change.

## Context Extension Recommendations

- **Topic**: cross-task overlap discovery for records created before a since-closed dependency
  lands.
- **Gap**: this task's dispatch was authored 2026-11-04 against a since-fixed validator (task 556
  closed 2026-11-30) and a since-fixed recorder (task 551, closed 2026-11-26, not even a declared
  dependency of this task). Nothing in the current backlog-reconciliation or dependency-admission
  tooling appears to re-check a task's own premise against its *declared dependencies'* completion
  state before dispatching its research phase — this task's own dispatch still narrated the
  pre-fix behavior as current fact at research time, requiring this pass to re-derive it from
  scratch.
- **Recommendation**: no new context file is proposed here (task-type is `meta`, and this is an
  orchestration-process observation rather than a reusable domain pattern); if `/telemetry --meta`
  or a future `/roadmap` pass is looking for recurring-friction material, this is a concrete
  instance of the general "closed dependency, stale dispatch premise" class worth considering
  there.

## Appendix

- Search queries / commands used: `git log --oneline -10 -- agent-system/extensions/core/scripts/
  {validate-handoff.sh,system-defect-record.sh,orchestrate-cycle-postflight.sh}`; `grep -n
  "attributed-path-fallback\|2>/dev/null"` across `orchestrate-cycle-postflight.sh`; direct
  execution of `validate-handoff.sh` against three hand-built fixtures (uniform 4-string, mixed
  3-entry, and the suite's own 19-case run); direct execution of `system-defect-record.sh` from a
  scratch consumer-repo-shaped directory with no `agent-system/` tree.
- References: `specs/556_validate_handoff_crash_and_blockers_shape/summaries/
  01_validator_crash_and_blockers_shape-summary.md`; `specs/archive/551_orchestrate_stale_
  handoff_recurrence_and_missing_defect_record/summaries/01_handoff-staleness-and-defect-
  recording-summary.md`; `specs/archive/337_handoff_required_fields_and_dropped_failure/
  summaries/01_handoff-required-fields-trace-summary.md`; `agent-system/extensions/core/docs/
  architecture/handoff-schema.md`; `agent-system/extensions/core/context/contracts/wrap-up.md`.
