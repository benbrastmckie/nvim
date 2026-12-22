# Research Report: Surface a blocked task's own reason on the first cycle

**Started**: 2026-12-13
**Completed**: 2026-12-13
**Effort**: small (two code sites, two test files)
**Dependencies**: None
**Sources/Inputs**: Codebase (`orchestrate-triage-classify.sh`, `orchestrate-cycle-plan.sh`,
  `commands/orchestrate.md`, `skills/skill-orchestrate/SKILL.md`, both named test files)
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The live classifier's `blocked` + empty-`dependencies[]` + `mt` row (jq, around line 576 of
  `orchestrate-triage-classify.sh`) emits group `"skip"`; the fallback table in
  `orchestrate-cycle-plan.sh` (line 2466) emits `"needs_human"` for every `blocked` status
  unconditionally. These disagree, and the live path — which is the only path `/orchestrate`
  ever actually exercises now — is the silent one.
- The classifier's own header justification for this divergence (the `single`-engine-escalates
  / `mt`-skips rationale, written around what is now lines ~160-182) is stale: `commands/orchestrate.md`
  states the former single-task engine's own checkpoint sequence "is deleted along with the
  single-task `SKILL.md` engine it delegated to," and `skills/skill-orchestrate/SKILL.md` states
  "one engine drives every invocation ... no separate single-task code path." The header's own
  stated audit discriminator — does the OTHER engine independently implement the divergence, or
  does only this shared table assert it — now resolves to "only this shared table," since there
  is no other engine left to independently implement anything.
- The dispatch switch in `orchestrate-cycle-plan.sh` (`case "$g" in`, starting at line 3197, the
  `needs_human)` arm at 3198) has a combined catch-all arm `skip|terminal|exit_partial|""` at
  line 3252 that does a bare `continue` — no `out_blocked_rows` push, no stderr log, no reason.
  A `skip`-grouped task is thus functionally invisible today, both to the operator-facing
  `blocked[]` array and to the logs.
- Only ONE of the two mt-conditional divergent sub-rows should converge. The classifier has two
  places using `(if $engine == "mt" then "skip" else "needs_human" end)`: empty-`dependencies[]`
  (line ~576) and dependency-still-outstanding (line ~587). The empty-deps row is the one the
  task's reproduction and ACCEPTANCE criterion name, and it is also the one that is a genuine
  dead end (nothing will ever resolve it without a human). The outstanding-dependency row is
  semantically different — the task is waiting on a sibling in the SAME batch to finish, which
  can legitimately resolve on a later cycle with no human involved — and converging it would
  additionally charge `failed_tasks` (a permanent-for-the-session cost, via `mt_set`'s
  `.failed_tasks` append in the `needs_human)` dispatch arm) every cycle a perfectly healthy
  same-batch dependency chain is still in progress. That row is correctly left alone; the task's
  own NON-GOALS language ("do not widen ... it was considered and deliberately kept out of
  scope") is consistent with leaving it alone, even though it is not named verbatim.
- The "Group 13" fixture in `test-orchestrate-cycle-plan.sh` (lines 2415-2493) tests the
  degraded-classifier fallback table's `not_started`/`researching` rows only. It does not assert
  anything about the `blocked` row at all — it is a coverage OMISSION, not a fixture that asserts
  the wrong value. `test-orchestrate-triage-classify.sh` DOES test the live classifier's
  `blocked`+empty-deps+`mt` row explicitly, at line 411 (`check_fixture "mt" 127 "absent" "skip"
  ...`), and asserts exactly the value this task changes.

## Context & Scope

Scope is the two files named in the task's `file_scope` plus their two test files (confirmed
against `specs/state.json`'s entry for this task):
`agent-system/extensions/core/scripts/orchestrate-triage-classify.sh`,
`agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`,
`agent-system/extensions/core/scripts/tests/test-orchestrate-triage-classify.sh`,
`agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh`. The source store
for the `core` extension resolves at `agent-system/extensions/core` (confirmed via
`.claude-extensions.json`'s `extensions.core.source_dir`); all edits belong there, never under
the deployed `.claude/**` mirror.

## Findings

### Codebase Patterns

**Site 1 — the diverging row** (`orchestrate-triage-classify.sh`, inside the `$status ==
"blocked"` branch, non-discharged `($deps | length) == 0` arm):

```
if ($deps | length) == 0 then
  ((if $engine == "mt" then "skip" else "needs_human" end)) as $grp |
  {... group:$grp, ...
   reason:("task #" + ($c|tostring) + " is blocked with no tracked dependencies; likely externally or manually blocked (" + (if $engine == "mt" then "mt skips" else "single needs human" end) + ")")}
```

The `reason` string is already operator-useful and does not need rewording — it names the exact
condition. Only the `$grp` ternary needs to stop branching on `$engine` and become the
unconditional literal `"needs_human"`.

**Site 2 — the fallback table** (`orchestrate-cycle-plan.sh:2466`, inside the degraded-classifier
`case "$st" in` block): `blocked) triage_group[$t]="needs_human"` — already correct, unconditional,
and is the target the live classifier must be brought into agreement with. No change needed here.

**Site 3 — the dispatch switch's silent catch-all** (`orchestrate-cycle-plan.sh`, `case "$g" in`
starting at line 3197; `needs_human)` arm at 3198, pushing `out_blocked_rows` and charging
`failed_tasks` via `mt_set` at line 3217 for the non-aux-in-flight path; the combined catch-all
`skip|terminal|exit_partial|"")` at line 3252 is a bare `continue` with zero observable output).
`terminal` and `exit_partial` are legitimately silent (terminal tasks need no further action;
`exit_partial` is a reserved-but-unemitted schema value, per that arm's own comment). `skip` is
the one value in that combined arm that a live classifier row can currently reach in normal
operation (dependency-outstanding mt rows, not-found/null entries, and the final
transitional/unknown `else` arm all still legitimately emit `"skip"` even after this fix) — so
giving it a distinct, logging arm makes any of those cases (and any future one) visible in the
logs without changing the JSON schema or the set of dispatchable groups.

**Header justification is stale, and is the correct target for DO item 2** (currently around
lines 160-182 of `orchestrate-triage-classify.sh`, inside the file's top-of-file comment block —
exact line numbers will drift slightly as the paragraph is rewritten). The paragraph's own
audit discriminator ("does the OTHER engine's own handler implement the divergence in its own
code, or does only this shared table assert it?") is explicitly double-checkable against two
facts already stated elsewhere in the codebase, both durable anchors a rewritten paragraph
should cite: `commands/orchestrate.md`'s statement that the former single-task engine's
checkpoint sequence and the `SKILL.md` engine it delegated to are deleted, and
`skills/skill-orchestrate/SKILL.md`'s statement that "one engine drives every invocation ... no
separate single-task code path." The outstanding-dependency row's divergence should be
re-justified on its own (still-live) semantic grounds — a same-batch dependency still in
progress is not a dead end and should not cost a `failed_tasks` charge every cycle it remains
in progress — rather than on the now-dead single/mt distinction.

### Existing Test Coverage (the parity gap named in DO item 4)

`test-orchestrate-triage-classify.sh` already has a fixture (`project_number: 127`,
`status: "blocked"`, `previous_status: "planned"`, `dependencies: []`, declared at line 353)
exercising exactly this row, with two assertions:

- line 409: `check_fixture "single" 127 "absent" "needs_human" ...` — already correct and
  unaffected by this fix.
- line 411: `check_fixture "mt" 127 "absent" "skip" ...` — THIS is the assertion that must change
  to `"needs_human"` once the classifier converges; it is currently a passing assertion of the
  pre-fix (wrong) behavior, not a parity fixture that was skipped.

The adjacent fixture for the outstanding-dependency row (`project_number: 123`, declared with
dependency 121 not yet completed) has the mirror-image pair at lines 393/397-399
(`single -> needs_human`, `mt -> skip`) and is explicitly commented "unchanged divergent shape" —
this row is correctly out of this task's scope per the Executive Summary's third-to-last bullet,
and its own comment block (directly above, starting "— (c) dependency still outstanding...")
should stay as-is; only the empty-deps fixture's comment block ("— (e) empty dependencies[] —
must never vacuously discharge; unchanged divergent shape") needs its trailing "unchanged
divergent shape" language corrected to reflect the new converged shape.

`test-orchestrate-cycle-plan.sh`'s "Group 13" (lines 2415-2493) is the fixture the task
description's DO item 4 names by its own comment text ("the path taken ONLY when
orchestrate-triage-classify.sh itself exits non-zero"). It stubs out the real classifier script
with a 2-line fixture that always exits 3, then asserts the degraded fallback table's routing for
two fixture tasks: `1301` (`not_started`) and `1302` (`researching`), under both the default and
`--fast` effort flags. It asserts NOTHING about a `blocked`-status candidate in either variant.
This is a genuine coverage gap (the fallback table's own `blocked -> needs_human` row, which is
already correct and is the thing the live classifier is being brought into line with, has never
been exercised by this suite at all) — not a fixture that asserts the wrong value, as the task
description speculates it might be. Closing it means adding a `blocked`/empty-deps fixture task
to Group 13's `write_state` block and asserting its `out_blocked_rows`/`blocked[]` presence with
group `needs_human`, the same way the `not_started`/`researching` rows are asserted today.

Separately, no existing fixture in `test-orchestrate-cycle-plan.sh` dispatches a `blocked`,
empty-`dependencies[]` task DIRECTLY as the batch's own target task number through the live
(non-degraded) classifier and the full dispatch switch end-to-end — the only `blocked`+empty-deps
fixtures present (`project_number: 4501` across Group 45's Cases A/B/C, lines 8377-8470) are
always a PREDECESSOR of a different target task (`4502`), never the directly-dispatched task
itself, so they exercise the `has_failed_pred`/pending-predecessor code path, not the triage
switch's own `needs_human)`/`skip` arms. A genuinely end-to-end regression fixture — dispatch a
lone `blocked`+empty-deps task directly via `run_sut --session ... -- <N>`, and assert (a) a
`blocked[]` row naming the task appears on this first call (no `convergence_guard`), and (b) the
row's `reason` carries the classifier's own "likely externally or manually blocked" text — does
not exist yet and would most directly verify the task's own ACCEPTANCE clause end-to-end,
complementing (not duplicating) the Group 13 degraded-path fixture and the direct classifier
fixtures in `test-orchestrate-triage-classify.sh`.

### Mutation-check convention

`test-orchestrate-triage-classify.sh` documents (comment block at lines 420-427) a project
convention from `context/standards/shell-script-testing.md`: a fixture asserting a behavior
change should first be run and confirmed RED against the pre-fix script (e.g. `git show HEAD:`
copy) before the fix lands, with the captured RED output referenced from the phase's commit
body. The plan/implementation phase for this task should apply the same discipline to the
updated line-411 fixture (and any new Group 13 fixture) — confirm RED against the current
(pre-fix) classifier before editing the jq, then GREEN after.

### Generated/Derived Companion Surfaces

None identified. Neither touched script has a known generator-owned companion surface that
these edits would make stale; the two test files are the direct, hand-authored assertions
against this behavior, not generated/derived from the scripts they test.

## Decisions

- Converge only the empty-`dependencies[]` non-discharged `blocked` row (classifier line ~576)
  from engine-conditional to unconditional `"needs_human"`. The dependency-outstanding row
  (line ~587) stays engine-conditional — it has its own live semantic justification (a
  same-batch dependency that can still resolve without a human, and whose conversion would add a
  `failed_tasks` charge to a perfectly healthy in-progress wait) independent of the now-dead
  single/mt distinction, and the task's ACCEPTANCE/NON-GOALS language is scoped to the
  empty-dependencies reproduction, not this row.
- Preserve the existing `reason` string on the converged row verbatim — it already names the
  condition precisely and the `out_blocked_rows` path in `orchestrate-cycle-plan.sh:3217` carries
  `triage_reason[$t]` through unchanged once the row routes through the `needs_human)` arm
  instead of the silent catch-all.
- Give `skip` its own case arm (split out of the current `skip|terminal|exit_partial|""`
  catch-all) that logs the task number and group to stderr before `continue`-ing, rather than
  folding visibility into a JSON schema change (no new `blocked[]`/`excluded[]` array, no change
  to what is dispatchable) — `terminal`/`exit_partial`/`""` remain in the silent catch-all exactly
  as before, since those are the genuinely inert cases named by that arm's own existing comment.

## Recommendations

1. In `orchestrate-triage-classify.sh`'s `($deps | length) == 0` arm (inside `elif $status ==
   "blocked" then`), replace `((if $engine == "mt" then "skip" else "needs_human" end)) as $grp`
   with the unconditional literal `group:"needs_human"` (drop the `$grp` indirection for this arm
   only, since it no longer varies) and update the `reason` string's parenthetical
   `(if $engine == "mt" then "mt skips" else "single needs human" end)` similarly if it is kept —
   or simplify it to a single, engine-independent clause, since the distinction it drew no longer
   exists for this row.
2. Rewrite the header paragraph (currently sited around lines 160-182) to state the current
   single-engine design using `commands/orchestrate.md`'s deleted-engine statement and
   `skills/skill-orchestrate/SKILL.md`'s "no separate single-task code path" statement as the
   durable anchors, and to re-derive the outstanding-dependency row's continued divergence on its
   own semantic grounds (same-batch wait, not a dead end) rather than on the single/mt
   distinction this paragraph no longer gets to assume.
3. In `orchestrate-cycle-plan.sh`'s `case "$g" in` dispatch switch, split `skip)` out of the
   `skip|terminal|exit_partial|""` arm into its own case, emitting one stderr line naming the
   task number, the group, and (where available) `${triage_reason[$t]:-no reason recorded}`
   before `continue`-ing; leave `terminal|exit_partial|""` as the remaining silent catch-all.
4. In `test-orchestrate-triage-classify.sh`, change line 411's expected group from `"skip"` to
   `"needs_human"` (and update its label text, non-load-bearing but worth keeping accurate), and
   correct the trailing "unchanged divergent shape" language in the comment block immediately
   above the empty-deps fixture pair (around line 404-406) to describe the now-converged shape —
   leave the outstanding-dependency fixture pair (123/125 area) and its own comment untouched.
5. In `test-orchestrate-cycle-plan.sh`'s Group 13, add a `blocked`/empty-`dependencies[]` fixture
   task to the `write_state` block and assert its presence in `blocked[]` with the fallback
   table's `needs_human` group (both effort variants, mirroring the existing not_started/
   researching assertions), closing the coverage gap this report identifies.
6. Add one new end-to-end fixture (new test group, or appended to an existing one covering the
   live, non-degraded classifier through the full dispatch switch) in `test-orchestrate-cycle-plan.sh`
   that dispatches a `blocked`+empty-`dependencies[]` task directly as the batch target via
   `run_sut -- <N>` (not as another task's predecessor) and asserts a `blocked[]` row appears on
   the FIRST call with a reason containing the classifier's "likely externally or manually
   blocked" text — this is the most direct regression test for the task's own ACCEPTANCE clause.
7. Apply the RED-before-GREEN mutation-check convention documented in
   `context/standards/shell-script-testing.md` (and already used elsewhere in
   `test-orchestrate-triage-classify.sh`, per its own comment at lines 420-427) to the changed
   line-411 fixture and the new fixtures in recommendations 5-6: confirm each goes RED against
   the pre-fix script before editing the jq/switch, and record the RED output in the
   implementation phase's commit body.

## Risks & Mitigations

- **Risk**: converging the outstanding-dependency row too (the OTHER `$engine == "mt"` ternary in
  the same `blocked` branch) alongside the empty-deps row, on the reasoning that "parity with the
  fallback table" should apply symmetrically. **Mitigation**: the fallback table's crude
  per-status switch cannot see dependency state at all, so "parity" there is a weaker guarantee
  than the live classifier's richer dependency-aware routing already provides; converging the
  outstanding-dependency row would charge `failed_tasks` every cycle a same-batch dependency is
  merely still in progress, which is a new defect, not a fix — keep it untouched, as the task's
  own reproduction and ACCEPTANCE text scope this to the empty-dependencies case only.
- **Risk**: logging every `skip`-classified task from the new case arm could add noisy, frequent
  stderr output for the two still-legitimate skip paths (same-batch dependency wait,
  transitional/unknown status) that were previously silent. **Mitigation**: this is an
  observability improvement the task explicitly asks for ("so a future verdict routed to a group
  with no arm is visible instead of invisible"), is stderr-only (no JSON schema change, so no
  existing stdout-based test assertion is at risk), and mirrors the existing WARNING-level stderr
  pattern already used for the degraded-classifier fallback a few hundred lines earlier in the
  same file — consistent with precedent rather than introducing a new logging style.
- **Risk**: the rewritten header paragraph (Recommendation 2) could overcorrect and assert the
  outstanding-dependency divergence is ALSO now dead, mirroring the empty-deps convergence this
  task performs. **Mitigation**: state the outstanding-dependency row's justification on its own
  terms (same-batch wait with a genuine resolution path, no `failed_tasks` charge warranted) as a
  distinct paragraph from the historical single/mt framing being removed, so a future reader does
  not conflate the two rows' very different rationales.

## Context Extension Recommendations

None — this is a `meta` task scoped to two already-documented scripts and their existing test
suites; no new context-file topic was identified as missing during this research.

## Appendix

- Searches: `grep -n` over `orchestrate-triage-classify.sh` for `"skip"`, the `blocked` branch,
  and the header paragraph; `grep -n` over `orchestrate-cycle-plan.sh` for the dispatch switch,
  `out_blocked_rows`, and the fallback table; `grep -n` over both test files for `"blocked"`,
  `"Group 13"`, `"127"`/`"123"` fixture numbers, and `check_fixture` call sites.
- `commands/orchestrate.md` lines ~155-172 (single dispatch path statement) and ~338-344
  (deleted single-task engine statement); `skills/skill-orchestrate/SKILL.md` lines 1-11 (one
  engine / no separate single-task code path statement).
- `orchestrate-triage-classify.sh` lines ~1-36 (two-engine rationale header), ~140-182 (the stale
  justification paragraph), ~564-621 (the full `blocked` branch).
- `orchestrate-cycle-plan.sh` lines 2440-2468 (degraded fallback table), 3184-3257 (the
  bucketing loop and dispatch switch), 3420-3461 (`convergence_guard_evaluate`, confirming the
  `CONVERGENCE_IDLE_LIMIT=3` figure the task's reproduction cites).
- `test-orchestrate-triage-classify.sh` lines 181-230 (`check_fixture` helper), 350-411 (the
  `blocked` fixture family, including the 127/123 pair), 420-427 (mutation-check convention
  comment).
- `test-orchestrate-cycle-plan.sh` lines 2415-2498 (Group 13), 8360-8470 (Group 45, predecessor-
  not-target `blocked` fixtures).
