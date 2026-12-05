# Research Report: Oversized Plan Phase-Count Advisory

**Task**: 689 - Oversized plan phase-count advisory in pre-dispatch review
**Started**: 2026-11-29T00:00:00Z
**Completed**: 2026-11-29T00:00:00Z
**Effort**: small (one new advisory class, one library sourced, one test scenario pair)
**Dependencies**: None
**Sources/Inputs**: Codebase (agent-system/extensions/core: scripts, context/patterns, docs/architecture)
**Artifacts**: - specs/689_oversized_plan_phase_count_advisory/reports/01_phase_count_advisory.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The deliverable's site (`agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh`,
  resolved via `.claude-extensions.json`'s `extensions.core.source_dir`) already has nine
  advisory/review classes (A-J; letter K is the next free one) and the exact phase-heading
  parsing and counting primitives this new class needs already exist in
  `scripts/lib/phase-heading-patterns.sh` (`PHASE_HEADING_ERE`, `has_nonconforming_phase_headings`,
  `warn_nonconforming`) and are already exercised the same way by a closely related, but
  distinct, existing mechanism: `orchestrate-cycle-plan.sh`'s `cycle_budget_advisory`.
- **The threshold does not need fresh measurement.** `docs/architecture/orchestrate-state-machine.md`'s
  "MAX_CYCLES Enforcement" section already documents a 127-task sample of every implement
  dispatch in this repository's history carrying a known plan size: 117/127 (92%) completed
  their *entire* plan in a *single* implement dispatch regardless of phase count, with observed
  single-dispatch totals running as high as 10. That is exactly the "what one implement dispatch
  can plausibly close" question this task's deliverable asks the new class to answer, so the
  cheapest, most defensible choice is to reuse that already-measured number (constant: fire when
  total phase count > 10) rather than re-deriving a fresh distribution.
- **This is not a duplicate of `cycle_budget_advisory`.** That existing mechanism is a different
  question — "will the remaining phases fit inside this run's remaining *shared cycle-budget
  pool*" — computed only for `implement`-phase candidates, only inside `orchestrate-cycle-plan.sh`
  (mid-run, cycle-by-cycle), and only once a plan already exists past admission. The new class
  answers the admission-time, budget-independent question the task's dispatch file names:
  "is this plan structurally oversized for one dispatch at all," surfaced once, before the first
  dispatch of the run, in `orchestrate-predispatch-review.sh`.
- Recommended shape: a new report-only Class K, firing on an admitted candidate's newest plan
  artifact (if any) when its conforming phase-heading count exceeds the declared constant;
  silent (not even a negative line change beyond the existing "0 findings" pattern needs
  inventing — it follows Class F/G's existing no-filter convention) when no plan exists yet, and
  gated by the same whole-file-conformance-before-filtered-count ordering obligation every other
  phase-heading consumer in this codebase already follows.

## Context & Scope

The task is SOURCE STORE work: `agent-system/extensions/core/**` is the edit target (never the
deployed `.claude/**` mirror), per `.claude-extensions.json`'s `extensions.core.source_dir` =
`/home/benjamin/.config/nvim/agent-system/extensions/core`, followed by a `deploy-headless.sh`
redeploy. This repository's deployed `.claude/` tree is currently flagged stale for the `core`
extension (see the dispatch's `<deploy-freshness-context>`), confirming the source store, not
the deployed mirror, is the only place this implementation should touch.

Scope of this research: locate the exact site pre-dispatch review already occupies, the exact
phase-heading-counting primitives already available for reuse, the exact precedent for a
heuristic/advisory threshold derived from measured data, and the test-fixture conventions the
implementation phase will need to follow for the new class and its required fixture pair
(over-threshold warns; under-threshold silent; exit code unchanged either way).

## Findings

### Codebase Patterns

**The advisory site and its lettering.** `scripts/orchestrate-predispatch-review.sh` (952
lines) already documents, in its own header, nine classes: A (dependency-edge classification), B
(metadata-null defects), C (self-modification/declaration coarseness, plus a C-admitted split),
D (missing cross-batch serializing edges, plus D-admitted), E (session-registry contention), F
(missing/null/empty `file_scope`), G (glob-shaped `file_scope` entries), H (absent-scope in-batch
defer, plus H-admitted), I (cross-session hazard on a self-modifying admit), J (dirty-worktree
admission advisory). Every class prints an explicit "0 findings" negative when empty — this
script's own stated design philosophy is "never silent," so a new Class K must follow the same
convention rather than omitting a section when nothing fires. The script runs once per invocation
before any dispatch (`commands/orchestrate.md:211`:
`bash .claude/scripts/orchestrate-predispatch-review.sh --session-id "$batch_session_id"
"${validated_tasks[@]}"`), is purely report-only on its default path (never writes to
`state.json`, never blocks, never defers — see its own header's "This is a REVIEW stage, not a
fifth admission gate" framing), and its stdout is operator-facing prose only, never machine-
parsed downstream (confirmed: no caller greps/jq's its stdout anywhere in
`commands/orchestrate.md` or `skills/skill-orchestrate/SKILL.md`).

**Phase-heading counting is already a shared library, not something to re-derive.**
`scripts/lib/phase-heading-patterns.sh` is "the single source of truth for phase-heading
parsing," exporting `PHASE_HEADING_ERE='^### Phase [0-9]+(\.[0-9]+)?:'`,
`nonconforming_phase_headings <file>`, `has_nonconforming_phase_headings <file>`, and
`warn_nonconforming <file> <label>`. Its header states a hard ordering contract that any new
consumer (the new Class K included) must honor: "any consumer that derives a selection or a
COUNT from a `PHASE_HEADING_ERE`-filtered grep MUST call `has_nonconforming_phase_headings <file>`
over the WHOLE FILE FIRST ... and take a named INCONCLUSIVE branch on a hit — never merely a
warning on the way to trusting the filtered result anyway." `orchestrate-cycle-plan.sh`'s own
`cycle_budget_advisory` block (see next finding) is the reference implementation of this ordering
and is the pattern to copy, not reinvent: it calls `has_nonconforming_phase_headings` first,
`warn_nonconforming ... || true` and `continue`s (suppress, never block) on a hit, and only then
runs `grep -cE "$PHASE_HEADING_ERE" "$plan_path"` for the count. `phase-heading-patterns.sh`
requires no special NUL-heredoc-guarded sourcing the way `lib/file-scope-overlap.sh` does (that
guard is specific to a `read -r -d ''` idiom this library does not use) — `orchestrate-cycle-plan.sh`
sources it with a plain `. "$SCRIPT_DIR/lib/phase-heading-patterns.sh"` under `set -euo pipefail`,
confirming the same plain form is safe to add to `orchestrate-predispatch-review.sh` (which
currently does **not** source this library at all — only `common.sh`, `task-lookup-lib.sh`,
`redeploy-remedy-lib.sh`, and `file-scope-overlap.sh`).

**A closely related, but distinct, existing mechanism already exists: `cycle_budget_advisory`.**
`scripts/orchestrate-cycle-plan.sh` (search anchor: "Plan-size vs. remaining-cycle-budget
ADVISORY (admission-layer, non-blocking)") already computes, for every `implement`-phase
candidate surviving its own H1 gate: the candidate's newest plan file via
`ls -1 "${adv_task_dir_abs}/plans/"*.md 2>/dev/null | sort -V | tail -1`, its total conforming
phase-heading count (`grep -cE "$PHASE_HEADING_ERE"`, after the conformance gate above, else
`continue`), its done-count (`PHASE_HEADING_DONE_ERE`), and a `remaining = total - done` figure,
which it compares against the shared batch-wide cycle-budget pool
(`BATCH_CYCLE_BUDGET - sum(cycle_counts)`) times a mode-aware multiplier `K` (`K=2` base mode,
`K=1` under `--hard`). It fires `remaining_phases > remaining_cycles * K`, attaching a
`cycle_budget_advisory` object to the dispatch row plus a paired `[orchestrate] ADVISORY:` stderr
line, and is documented (`docs/architecture/orchestrate-state-machine.md`'s "MAX_CYCLES
Enforcement" section, and `context/patterns/batch-orchestration-guardrails.md`'s Classification
Table) as ADVISORY under the repo's own two-condition Blocking-vs-Advisory test: it fails
condition 1 ("a measured heuristic estimate ... not a hard structural fact") and condition 2
("fully recoverable by the operator simply re-invoking `/orchestrate`").

**This is the key distinction the implementation phase must preserve, not collapse.**
`cycle_budget_advisory` answers "will this run's remaining shared cycle-budget pool suffice to
finish the plan," which depends on (a) only being computed for candidates that are already
`implement`-phase this cycle, (b) the batch's live `cycle_counts`/`batch_cycle_budget` state at
cycle-plan time, and (c) running inside `orchestrate-cycle-plan.sh`, which is invoked per-cycle
during the run, not once at the top of the invocation. The new deliverable (per the dispatch's
"THE GAP" and "WHY PRE-DISPATCH REVIEW IS THE SITE" sections) is explicitly earlier and
budget-independent: it fires once, at admission, in `orchestrate-predispatch-review.sh`, for
*any* admitted candidate that already has a plan artifact (regardless of whether this
invocation currently treats it as a research/plan/implement candidate), and it never consults
the cycle-budget pool at all — it is a structural statement about the plan itself ("this plan,
as filed, is bigger than one dispatch typically closes"), not a statement about whether THIS
run's remaining budget will cover it. The two signals are complementary: Class K would have
fired on the originating 7-phase plan the moment it was admitted, in the very first pre-dispatch
review of that run, days before `cycle_budget_advisory` got a chance to fire mid-run on a
nearly-exhausted budget.

**The measured threshold data already exists and is directly reusable.**
`docs/architecture/orchestrate-state-machine.md` (immediately following the `cycle_budget_advisory`
description) states: "Across a 127-task sample of every implement dispatch in this repository's
own history carrying a known plan size, 117 of 127 (92%) completed their entire plan in a single
implement dispatch regardless of phase count, with observed single-dispatch totals running as
high as 10 ... Hard mode's per-phase dispatch behavior is corroborated directly: one 20-phase
plan in that same history required 18 implement dispatches ... with every advance ... landing at
exactly +1, zero deviation, across 15 consecutive cycles." This is precisely the "observed close
rate" data the dispatch file's DELIVERABLE section asks a cheap derivation to prefer over a bare
constant: the 127-task sample already answers "what phase count does one implement dispatch
plausibly close" with the number 10 (92% of single dispatches up to and including that count
succeeded; the boundary the codebase already treats as significant for the identical reason is
exactly `remaining_cycles(5, fresh) * K(2, base) = 10`). Re-measuring this would duplicate work
already done and documented; the correct move is to point the new class's declared constant at
this same section rather than re-deriving a parallel number. The one honest caveat already
recorded in that same section — "Raw phase count alone is a weak predictor of single- vs.
multi-cycle completion ... multi-dispatch totals in the sample overlap substantially with totals
that completed in a single dispatch" — applies identically to the new class and should be stated
at its declaration site, matching the existing text's own hedge ("a heuristic signal about
likely non-completion in one invocation, never a proof of impossibility").

**No existing predispatch-review class resolves "the candidate's plan artifact" from disk; the
mechanism to do so is already proven in `cycle-plan.sh` and reusable verbatim.**
`orchestrate-predispatch-review.sh` currently reads only `specs/state.json` directly (plus one
subprocess call to `orchestrate-batch-admit.sh`); it never touches a task's `plans/` directory.
`task-lookup-lib.sh` (already sourced) exposes `task_lookup_dir <project_number> <project_name>
<repo_root>`, giving the active-or-archived directory; `cycle-plan.sh`'s own idiom —
`ls -1 "${task_dir_abs}/plans/"*.md 2>/dev/null | sort -V | tail -1`, continuing (no finding) when
empty or the resolved path is not a regular file — is the exact, already-battle-tested way to
resolve "newest plan artifact" per the dispatch's wording. (Separately, `state.json`'s own
`active_projects[].artifacts[]` array also tracks a `type: "plan"` entry per
`state-management.md`'s append-only-with-same-type-supersession rule, which keeps at most one
live plan pointer per task — either source would work, but the filesystem `ls | sort -V | tail
-1` route is the one with precedent inside this exact family of scripts and needs no new state.json
field reads.)

**Classification Table precedent for documenting the new class.**
`context/patterns/batch-orchestration-guardrails.md`'s "### Classification Table" lists every
admission/review guardrail in the codebase (including `cycle_budget_advisory`'s own row) against
the repo's two-condition Blocking-vs-Advisory test. The new class should receive its own row
there, following the `cycle_budget_advisory` row's own wording pattern (fails condition 1 in
spirit — heuristic estimate; fails condition 2 — recoverable via `/task --expand` or a fresh
`/orchestrate` invocation) rather than being left undocumented, since every other class in
`orchestrate-predispatch-review.sh` already has either a classification-table row
(`cycle_budget_advisory`) or is directly re-presenting a row that already exists
(self-modification, `file_scope` collision, absent `file_scope`, dirty-worktree intersection).

**Test-fixture precedent for the two required scenarios.**
`scripts/tests/test-orchestrate-predispatch-review.sh` follows a `setup_sandbox` /
`write_state` / `stub_admit` / `run_sut` harness that copies real collaborator scripts (and
required libraries, each gated by an explicit `require_file` check at the top of the suite) into
a synthetic `$WORKDIR/.claude/scripts/` tree so `deploy-root-guard.sh`'s parent-directory check
passes; none of its existing scenarios create an actual `plans/*.md` fixture file on disk,
because Classes A-J never need to. The new class will need to, and the exact pattern for doing so
already exists one file over, in `scripts/tests/test-orchestrate-cycle-plan.sh`'s "Group 36"
(its own `cycle_budget_advisory` test), which: writes a `state.json` candidate entry, then
`mkdir -p "$WORKDIR/specs/{N}_{slug}/plans"` and a heredoc'd `plans/01_plan.md` containing N
literal `### Phase k: Name [NOT STARTED]` headings, runs the SUT, and asserts on the resulting
JSON/text. Group 36's own fixture pair is the direct template for this task's required pair: Case
1 ("Fires — originating shape") uses an **11**-phase plan (`### Phase 1` through `### Phase 11`,
each `[NOT STARTED]`) against a fresh budget and asserts the advisory fires with
`phases_total == 11`; Case 2 ("does not fire") uses a 2-phase plan and asserts
`has("cycle_budget_advisory") == false`. The new Class K test should mirror this exactly but
against `orchestrate-predispatch-review.sh`'s own harness (`setup_sandbox`/`write_state`/
`run_sut`, no `stub_admit` needed for this class since it never touches
`orchestrate-batch-admit.sh`'s subprocess output) — one fixture plan with 11 `### Phase` headings
(warns, matching the reused threshold of 10), one with 2 (or any count ≤10) and also, per the
deliverable's explicit third fixture requirement, one scenario asserting the warning case's exit
code is unchanged (`$LAST_EXIT -eq 0` identically in both the firing and non-firing case, matching
every other class's "a report was printed" exit-0 convention documented in the script's own
header's Exit Codes section).

### External Resources

None consulted; this is a pure in-repo mechanism-design task with no external library or API
surface, and the governing design precedent (the 127-task sample, the Blocking-vs-Advisory test,
the phase-heading grammar) is already fully documented in-repo.

## Decisions

- **Reuse, do not re-derive, the threshold.** The declared constant should be set to fire when a
  plan's total conforming phase-heading count exceeds 10 (i.e. 11+), citing
  `docs/architecture/orchestrate-state-machine.md`'s "MAX_CYCLES Enforcement" section's 127-task
  sample as the rationale at the declaration site, per the dispatch's own preference for a cheap,
  already-available derivation over a freshly-measured one.
- **Count total phase headings, not remaining/undone ones.** The deliverable's own wording
  ("counts its phase headings... warns when that count exceeds a declared threshold") and the
  admission-time, pre-first-dispatch framing of "THE GAP" both point at a structural, total-count
  signal — distinct from `cycle_budget_advisory`'s remaining-phases-vs-remaining-budget
  computation, which already exists and already serves the complementary mid-run question. No
  done/undone split is needed for Class K.
- **No mode-awareness (`--hard` K-split) for this new class.** `orchestrate-predispatch-review.sh`
  is invoked once per invocation, invocation-wide, with no per-candidate `--hard` flag reaching
  it today (confirmed: no `--hard`/`hard_mode` plumbing exists in that script or in its
  `commands/orchestrate.md` call site). Threading that through would be new plumbing outside this
  task's minimal-deliverable scope; the dispatch file explicitly sanctions "a single declared
  constant" as an acceptable fallback when a cheap derived-rate split is not available, and the
  per-phase dispatch behavior under `--hard` is already covered by the pre-existing
  `cycle_budget_advisory` mechanism's own `K=1` branch once the candidate reaches implement-phase
  cycle planning.
- **Skip (no finding) when no plan artifact exists yet**, mirroring `cycle_budget_advisory`'s own
  `[ -z "$adv_plan_path" ] && continue` and Class F/G's existing "state simply has nothing to
  report" convention — never treat a research/plan-phase candidate's absent plan as a defect.

## Recommendations

- Add Class K to `agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh`:
  source `lib/phase-heading-patterns.sh` (plain `.` sourcing, matching
  `orchestrate-cycle-plan.sh`'s own precedent — no NUL-heredoc guard needed); for each candidate,
  resolve its task directory via the already-sourced `task_lookup_dir`, resolve its newest plan
  file via `ls -1 ".../plans/"*.md 2>/dev/null | sort -V | tail -1` (skip silently if absent or
  not a regular file); call `has_nonconforming_phase_headings` on that file first and take the
  same suppress-never-block branch `cycle_budget_advisory` already takes on a hit (`warn_nonconforming
  ... || true`, skip the candidate — never promote this to a blocking condition); otherwise count
  conforming headings via `grep -cE "$PHASE_HEADING_ERE"`; fire when that count exceeds the
  declared constant (10), naming the task number, the count, and that a split
  (`/task --expand`) is the sanctioned remedy — matching this script's existing message style for
  Classes C/D/H (name the hazard, name the remedy, never write anything). Print an explicit
  "0 findings" line when nothing fires, per every other class's convention.
- Declare the threshold as a single named constant near Class K's own code (e.g.
  `PHASE_COUNT_ADVISORY_THRESHOLD=10`), with a comment citing the 127-task-sample section by name
  rather than restating the number bare, so a future re-measurement has one place to update.
- Add a Classification Table row for the new class in
  `context/patterns/batch-orchestration-guardrails.md`, modeled directly on the existing
  `cycle_budget_advisory` row's wording (ADVISORY; fails condition 1 — heuristic estimate; fails
  condition 2 — recoverable via `/task --expand` or re-invoking `/orchestrate`), and update
  `orchestrate-predispatch-review.sh`'s own header class list (currently documents "TEN classes";
  Class K would make eleven) to keep the header's own count accurate.
- Add the required fixture pair (and the exit-code-unchanged assertion) to
  `scripts/tests/test-orchestrate-predispatch-review.sh`, following this suite's own
  `setup_sandbox`/`write_state`/`run_sut` harness plus `test-orchestrate-cycle-plan.sh`'s Group
  36 fixture-plan-file idiom (`mkdir -p .../plans` + heredoc'd `### Phase N: ... [NOT STARTED]`
  headings) rather than inventing a new fixture convention: one candidate with an 11-heading plan
  (warns, names the task/count/split remedy) and one with a plan at or under the threshold
  (silent, "0 findings" line present), both asserting `$LAST_EXIT -eq 0` identically.
- After the source-store edit, redeploy via
  `timeout 540 bash .claude/scripts/deploy-headless.sh` (per the dispatch's own
  `<deploy-freshness-context>` bounded-wait instruction) rather than hand-patching the deployed
  `.claude/` mirror.
- Out of scope for this task (per the dispatch's own "SEPARATE, NOT INCLUDED HERE" section, and
  reaffirmed by this research): do not divide the originating 7-phase task that motivated this
  record; that is a separate `/task --expand` operator decision.

## Risks & Mitigations

- **Risk**: counting phase headings without the whole-file conformance gate first would silently
  undercount a plan containing a non-conforming heading (invisible to the filtered grep), masking
  exactly the oversized-plan case this class exists to catch. **Mitigation**: copy
  `cycle_budget_advisory`'s own ordering — `has_nonconforming_phase_headings` before any filtered
  `grep -c`, suppress (never block) on a hit, exactly as `phase-heading-patterns.sh`'s own header
  mandates for any count-deriving consumer.
- **Risk**: conflating this new class with `cycle_budget_advisory` (e.g. trying to make Class K
  consult the cycle-budget pool, or trying to make `cycle_budget_advisory` absorb this task
  instead) would collapse two deliberately distinct signals — one admission-time and
  budget-independent, one mid-run and budget-dependent — losing exactly the "discovered only
  after the run is underway" gap this task's dispatch file identifies as the defect. **Mitigation**:
  keep Class K wholly independent of `cycle_counts`/`batch_cycle_budget`; it reads only the
  candidate's own plan file.
- **Risk**: a single, mode-unaware constant will under-warn relative to hard mode's strict 1
  phase/dispatch behavior for a plan between roughly 2 and 10 phases. **Mitigation**: explicitly
  not a mitigation this task needs to take on — `cycle_budget_advisory`'s `K=1` branch already
  covers that case once a hard-mode candidate reaches implement-phase cycle planning; Class K's
  job is the earlier, coarser, mode-agnostic signal, and the dispatch file's own DELIVERABLE
  section sanctions a single constant as acceptable. Document this residual explicitly at the
  declaration site so a future reader does not mistake the omission for an oversight.
- **Risk**: resolving "newest plan artifact" via a filesystem glob (`ls ... | sort -V | tail -1`)
  rather than `state.json`'s `artifacts[]` pointer could, in principle, diverge if a stray old
  plan file is left on disk after a supersession. **Mitigation**: this is the exact same resolution
  method `cycle_budget_advisory` already uses in production with no reported divergence; no new
  risk is introduced by reusing it verbatim, and inventing a second resolution method (reading
  `artifacts[]` instead) would be the actual novelty-risk here, not a mitigation.

## Context Extension Recommendations

- **Topic**: phase-heading-count-derived advisories as a recurring pattern (this would be the
  second such mechanism after `cycle_budget_advisory`).
- **Gap**: no single context file currently states "two independent advisories both derive a
  phase count from `PHASE_HEADING_ERE` for different purposes (budget-fit vs. structural
  oversizing) — consult both before adding a third, rather than assuming phase-count tooling
  lives in exactly one place."
- **Recommendation**: once Class K lands, add a short cross-reference note to
  `context/patterns/batch-orchestration-guardrails.md` (near the `cycle_budget_advisory` row) and/or
  `scripts/lib/phase-heading-patterns.sh`'s own header, naming both consumers by name, so a future
  third phase-count-derived mechanism finds both precedents in one place rather than rediscovering
  only whichever one a search happens to surface first.

## Appendix

- Search queries / inspection performed: `jq -r '.extensions.core.source_dir' .claude-extensions.json`;
  read of `scripts/orchestrate-predispatch-review.sh` in full (952 lines); read of
  `scripts/lib/phase-heading-patterns.sh` (grammar/exported functions section); read of
  `scripts/orchestrate-cycle-plan.sh`'s "Plan-size vs. remaining-cycle-budget ADVISORY" block in
  full; read of `docs/architecture/orchestrate-state-machine.md`'s "MAX_CYCLES Enforcement"
  section in full; read of `context/patterns/batch-orchestration-guardrails.md`'s "Blocking vs.
  Advisory: The Criterion" and "Classification Table" sections, and its "Non-Negotiables"/"Open
  Design Fork" sections for review-stage precedent; read of
  `scripts/tests/test-orchestrate-predispatch-review.sh`'s harness (`setup_sandbox`/`write_state`/
  `stub_admit`/`run_sut`) and one existing scenario (Scenario 11, Class J); read of
  `scripts/tests/test-orchestrate-cycle-plan.sh`'s "Group 36" fixture cases 1-2 in full; grep for
  `events.jsonl`/`central-errors.jsonl` "task sizing" citations (found: 2 identical
  `conclusion_proposal_recorded` events, both citing the same single originating issue-log entry
  — confirming no additional measured-rate data exists beyond the already-documented 127-task
  sample, and that re-deriving a rate from this repository's own issue log would have n=1, not a
  cheap or sound alternative to reusing the existing sample).
- References: `agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh`;
  `agent-system/extensions/core/scripts/lib/phase-heading-patterns.sh`;
  `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`;
  `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`;
  `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md`;
  `agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh`;
  `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh`;
  `agent-system/extensions/core/scripts/lib/task-lookup-lib.sh`.
