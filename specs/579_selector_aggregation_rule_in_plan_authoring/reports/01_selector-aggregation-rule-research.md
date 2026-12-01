# Research Report: Task #579

**Task**: 579 - Record the selector's full-path-set aggregation rule in the Tier Justification authoring contract
**Started**: 2026-12-01T00:00:00Z
**Completed**: 2026-12-01T00:00:00Z
**Effort**: ~1 hour
**Dependencies**: 509 (completed), 564 (completed)
**Sources/Inputs**: - Direct read of the source store (`agent-system/extensions/core/**`); `specs/state.json`; the archived task-564 summary; git history
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Both of this task's dependencies (509, 564) have already landed. Task 564, in particular,
  already rewrote `context/formats/plan-format.md`'s Tier Justification section to describe the
  selector's new *compositional* union semantics (sentinel as a floor, never a ceiling) — and in
  doing so it already wrote nearly all of what asks (1) and (2) of this task's description are
  asking for.
- **Ask (1)** (state the once-over-the-whole-set invocation rule) is **already present**
  verbatim in substance at `plan-format.md`'s Verification Tiers section ("Run the selector ONCE
  over the phase's WHOLE `Files to modify` set, never once per path..."). The one literal gap is
  citation target: the ask asked to cite `shell-script-testing.md`'s canonical statement; the
  live text instead cites `scripts/lib/suite-selection-lib.sh`'s PUBLIC API header. This is the
  *correct* choice, not a shortfall — see Findings below: `shell-script-testing.md`'s parallel
  statement is now stale.
- **Ask (2)** (re-derive and name the mixed-phase consequence against the post-564 selector) is
  **already fully done**, correctly, against the *new* compositional semantics — not the old
  short-circuit semantics the task description's own citation quoted. Task 564's Phase 3 already
  added the mixed-output rule and the three (a)/(b)/(c) sub-cases to the `__FULL_SWEEP__` case
  bullet.
- **Ask (3)** (extend `agents/planner-agent.md`'s one-line tier-bullet pointer) is the **one
  genuine remaining gap**. The live pointer names the two narrowing mechanisms and the
  `__FULL_SWEEP__` honesty case, but still says nothing about the once-over-the-whole-set
  invocation shape — a reader must still infer it from `plan-format.md`.
- A new, unanticipated finding: `context/standards/shell-script-testing.md`'s own "Mapping a
  touched file to its suite" stratum-3 statement (the exact passage task 579's description
  quotes as item (1) of its "already stated canonically" evidence) was **not** touched by task
  564 and still describes the pre-564 discard/escalate behavior. It is now an inaccurate
  description of `suite_selection_select`'s live behavior. This file is outside this task's
  declared `file_scope` (`plan-format.md`, `planner-agent.md` only) and outside both 564's and
  579's own non-goal boundaries, so it should be flagged as a new, separately-scoped follow-up
  rather than fixed inside this task.
- Recommended plan shape: a small, close to single-phase change confined to
  `agents/planner-agent.md` (extend the one-line pointer), with `plan-format.md` verified
  unchanged (already compliant) rather than re-edited, plus a short recorded recommendation to
  file a follow-up task for the `shell-script-testing.md` staleness.

## Context & Scope

This is a pure-guidance, markdown-only authoring-contract task (`task_type: meta`). The source
store is the edit target (`agent-system/extensions/core/**`, resolved via
`.claude-extensions.json`'s `.extensions.core.source_dir`), never the deployed `.claude/` tree.
Declared `file_scope` (from `specs/state.json`): `context/formats/plan-format.md` and
`agents/planner-agent.md`.

The task's own description names two prerequisite dependencies — task 509
(`redeploy_phase_declaration_and_gate_criterion`) and task 564
(`fix_validateartifactsh_tier_justification_false_po`) — and explicitly warns that if 564 lands
first, ask (2) "changes substance" and must be re-derived against the changed selector rather
than implemented as literally worded. This research confirms both dependencies are now
`completed`/archived, so the research question this phase actually had to answer was: **what, if
anything, remains to do, now that 564 has landed and already touched one of this task's two
declared files?**

## Findings

### Codebase Patterns

**Dependency state** (`specs/state.json`, `specs/archive/`):
- Task 509 — `status: "completed"`.
- Task 564 — archived at `specs/archive/564_fix_validateartifactsh_tier_justification_false_po/`,
  summary confirms all five plan phases landed, including: "the authoring contract text in
  `plan-format.md` documents the mixed-set case" (task 564's own Phase 3, commit
  `256836dca task 564 phase 3: bring plan-format.md Tier Justification contract text into line`).
  Task 505 (`suite_selection_non_core_extension_paths`), the dependency behind 564 in this
  record's own stated chain, is also archived/completed.

**`plan-format.md`'s live Verification Tiers section** (read directly from the source store,
`agent-system/extensions/core/context/formats/plan-format.md`; line numbers below will drift —
re-derive before editing, per this task's own description's standing caution):

- The measurement-obligation paragraph already states: "Run the selector ONCE over the phase's
  WHOLE `Files to modify` set, never once per path with the per-path results unioned by hand
  afterward — this check itself calls `suite_selection_select` as a single multi-path invocation,
  and a per-path-composed claim can genuinely disagree with that one call even when every
  individual per-path call was itself accurate (a touched set mixing a mapped and an unmapped
  path is exactly the case where the two methods diverge; see
  `scripts/lib/suite-selection-lib.sh`'s PUBLIC API header for why)." — this is ask (1)'s
  substance, word for word in spirit, already landed.
- The `__FULL_SWEEP__` case bullet already states the post-564 mixed-output rule precisely: "The
  sentinel claim is honest only when it is the selector's ENTIRE output for the phase's touched
  paths — every one of them unmapped. The moment even one other touched path in the same phase
  DOES map to a real suite, the selector's output is a MIXED output (the sentinel alongside real
  suite basenames), and the honest claim is a suite-list claim naming the real suites, never a
  sentinel claim." It then spells out the three sub-cases — (a) every touched path under
  `specs/**`, (b) a source-store non-`specs/**` markdown edit (the `--only-gate 3,4 <repo_root>`
  form, with the `source_dir`-is-not-`TARGET` caveat spelled out), and (c) a deploy-consumer-tree
  path with no mapped suite (`--only-gate 4` alone) — this is exactly ask (2)'s requested content,
  already re-derived against the *new* compositional semantics (task 564's own citation's worked
  instance, switching to the sub-case (c) `--only-gate 4` form, is this same worked example the
  task description cites).
- This is NOT a coincidence: the task description's own dependency paragraph anticipated that if
  564 landed first, ask (2) would need re-derivation "against the changed selector" before being
  written — and 564's Phase 3 is exactly that re-derivation, done as a side effect of fixing the
  mechanical defect, before this task's own dispatch ever reached the authoring half.

**`suite_selection_select`'s live header** (`scripts/lib/suite-selection-lib.sh`, lines ~129-146)
already states, explicitly and in these words: "Call this function ONCE over the whole
touched-path set; never once per path with the per-path sentinel lines discarded and the rest
unioned by hand." — confirming the citation target `plan-format.md` currently points at is
accurate and itself already carries the invocation-shape rule ask (1) wants stated.

**`validate-artifact.sh`'s live Tier Justification check** (lines ~944-1018) confirms the checker
side of the "checker and author disagree by construction" problem this task's description names:
line 954, `mapfile -t _tj_actual < <(suite_selection_select "${_tj_touched[@]}")`, is a single
multi-path call over every harvested `Files to modify` path for the phase — exactly the
invocation shape `plan-format.md`'s prose now tells the author to reproduce by hand.

**`shell-script-testing.md`'s stratum-3 statement is stale** (`context/standards/
shell-script-testing.md`, "Mapping a touched file to its suite" subsection, point 3): the live
text — unchanged by task 564's commits (`git log` for this file shows no task-564 commit) —
still reads: "A single unmappable path among several touched paths escalates the entire
multi-path call (the aggregation rule is 'union of per-path selections, except one unmappable
path escalates everything')." This is precisely the *pre-564* short-circuit/discard behavior the
task description's own item (1) quotes as "canonical" at filing time. Task 564's actual fix made
`suite_selection_select` compositional: a mixed set now returns the sentinel *alongside* the real
suites it also resolved, never losing them ("the sentinel is a FLOOR contributed by its own
member, never a ceiling imposed on the whole set" — the library header's own words). So the
"escalates everything" framing in `shell-script-testing.md` no longer accurately describes what
the function does for a mixed touched set. (It remains accurate for `verify-deploy.sh`'s own
Gate 8 `--gate8-touched` narrowing specifically, which deliberately still falls back to a full,
unnarrowed run whenever the sentinel is present at all, mixed or not — that is a different,
narrower claim from the general selector-aggregation statement in stratum 3, and that narrower
Gate 8 claim is still correct.) This file is not in task 579's declared `file_scope`, is not named
in 564's own file list, and is not claimed by any other task whose `file_scope` includes it (a
search of `specs/state.json` for `file_scope` entries containing `shell-script-testing.md` found
only tasks 511, 523, and 605 — none of which concerns the aggregation-rule wording).

**`agents/planner-agent.md`'s live tier-bullet pointer** (source store, lines ~226-233) reads:
"For a **non-final** phase whose blast radius is actually known, the tie-break is cost-aware, not
reflexively upward: pick the cheapest tier that covers the edit, and give it a `**Tier
Justification**:` line... See `context/formats/plan-format.md`'s `## Verification Tiers` section
for the full field spec, the two narrowing mechanisms (`run-all.sh --only`, `verify-deploy.sh
--only-gate`), and the `__FULL_SWEEP__` honesty case for a pure-guidance markdown edit that maps
to no suite at all." — this is exactly the "existing one-line pointer" ask (3) describes, and it
genuinely still says nothing about the once-over-the-whole-set invocation rule; a planner reading
only this file (not `plan-format.md`) has no way to learn it. This is the one real open gap.

### External Resources

Not applicable — this is a pure internal-authoring-contract task with no external dependency or
library surface; no web research was needed or performed.

## Recommendations

- **Do not re-edit `plan-format.md`'s substantive prose for asks (1) or (2).** Both are already
  correctly stated, including already re-derived against the post-564 compositional semantics.
  A plan phase should instead *verify* (read-through, not rewrite) that this text still reads as
  described above at implementation time, since line numbers and surrounding prose can drift.
- **Do not retarget the ask-(1) citation to `shell-script-testing.md`.** The literal ask text
  requested citing that file's canonical statement instead of restating the mechanism; however,
  that statement is now stale (describes the pre-564 discard/escalate model), and citing it as
  authoritative would propagate incorrect guidance by reference. The existing citation to
  `suite-selection-lib.sh`'s PUBLIC API header already satisfies the ask's actual intent (cite an
  accurate canonical source rather than forking the wording) and is the more correct choice given
  the current state of the two candidate sources.
- **The one substantive edit this task still needs is in `agents/planner-agent.md`**: extend the
  existing one-line pointer (lines ~230-233) with a short clause carrying the full-path-set,
  run-once invocation rule, e.g. appending something to the effect of "— run the selector ONCE
  over the phase's whole declared path set, never once per path with results composed by hand"
  after the existing `__FULL_SWEEP__` honesty-case mention. Keep it to the one-sentence-pointer
  shape already used; do not fork or restate `plan-format.md`'s fuller prose here, consistent with
  this task's own ask (4) ("keep every word of the existing measurement obligation intact").
- **Flag, but do not fix, `shell-script-testing.md`'s stale stratum-3 statement as a new,
  separately-scoped follow-up.** It sits outside this task's declared `file_scope`
  (`plan-format.md`, `planner-agent.md`) and outside both this task's and task 564's own
  non-goal boundaries (564's file list did not include it; 579's description scopes itself to the
  "authoring documents" `plan-format.md` and `planner-agent.md` only). A future task should
  correct stratum 3's "escalates everything"/discarding framing to describe the compositional
  union-with-floor-sentinel behavior task 564 actually shipped, and should re-verify whether any
  other document still carries the pre-564 description before closing. No existing open task's
  `file_scope` already covers this (checked: 511, 523, 605 touch this file for unrelated reasons).
- **Plan shape**: given the above, a plan with a single non-final phase (planner-agent.md edit,
  `local` tier, selector run over that one path for the Tier Justification) followed by a final
  phase that re-verifies `plan-format.md`'s unchanged text plus runs this task's own prescribed
  VERIFY steps (gate 3,4 doc-lint/task-reference lint from the repository root, a diff read-through
  of both files for the record-versioning/task-reference rules, the self-check composing this
  plan's own Tier Justification via a single `suite_selection_select` call, and a redeploy) is
  sufficient. A two-phase plan is not mandatory — a single final phase that both makes the
  planner-agent.md edit and performs the full verification is also compliant, since the edit is
  small enough that `full`-tier verification is cheap; the planner should choose whichever shape
  keeps the Tier Justification honest and the phases minimal.

## Decisions

- Confirmed via direct source-store read (not inference from the task description alone) that
  both ask (1) and ask (2) are already satisfied by `plan-format.md`'s live text, landed as a
  side effect of task 564's Phase 3. This supersedes the literal instruction to additionally cite
  `shell-script-testing.md` for ask (1) — that citation target itself is stale, so the existing,
  accurate citation to `suite-selection-lib.sh`'s header is kept instead.
- Scoped the one remaining real edit to `agents/planner-agent.md`'s existing one-line tier-bullet
  pointer only, per ask (3), rather than any further change to `plan-format.md`.
- Scoped `shell-script-testing.md`'s staleness out of this task entirely (new follow-up, not this
  task's file_scope) rather than silently expanding this task's edit surface beyond its declared
  two files.

## Risks & Mitigations

- **Risk**: an implementer who reads only the task description's literal asks (1)-(3), without
  re-reading the live files first, could duplicate text already present in `plan-format.md` or
  fork its wording a second time (the exact hazard ask (1)'s "do NOT restate... a third time"
  clause was written to prevent). **Mitigation**: the plan should explicitly instruct a read-first
  verification step before any edit to `plan-format.md`, and should scope the actual edit to
  `planner-agent.md` only, per the Recommendations above.
- **Risk**: retargeting the ask-(1) citation to `shell-script-testing.md` as literally worded
  would silently propagate a now-inaccurate description of the selector's behavior (the
  discard/escalate framing), since that file was not part of task 564's own fix. **Mitigation**:
  documented above; the plan should keep the existing accurate citation and raise a separate
  follow-up for that file rather than touching it inside this task's declared scope.
- **Risk**: line numbers cited throughout this report (and in the task description) move as the
  source store is edited by concurrent or later tasks. **Mitigation**: every citation above is
  anchored by quoted text and file/section name, not line number alone, consistent with the task
  description's own "line numbers move; re-derive before editing" caution.

## Context Extension Recommendations

None — this is a `meta` task operating entirely on the agent system's own authoring-contract
documents; no project-context gap was identified that existing standards do not already cover.
(The `shell-script-testing.md` staleness finding above is a documentation-correctness issue to be
addressed by a future task, not a gap in `.claude/context/` coverage.)

## Appendix

- Searches/reads performed: `jq` queries against `specs/state.json` for tasks 579, 509, 564, 505,
  and for `file_scope` entries containing `shell-script-testing.md`; direct `Read`/`grep` of
  `agent-system/extensions/core/context/formats/plan-format.md` (Verification Tiers section in
  full), `agent-system/extensions/core/agents/planner-agent.md` (tier-bullet pointer),
  `agent-system/extensions/core/context/standards/shell-script-testing.md` ("Mapping a touched
  file to its suite" subsection and Gate-8 narrowing subsection), `agent-system/extensions/core/
  scripts/lib/suite-selection-lib.sh` (PUBLIC API header and Usage snippet), and
  `agent-system/extensions/core/scripts/validate-artifact.sh` (Tier Justification check,
  `_tj_touched`/`suite_selection_select` call site); `git log --oneline` for both
  `shell-script-testing.md` (confirming no task-564 commit) and `task 564` commits (confirming the
  five-phase landing and the Phase 3 `plan-format.md` commit); read of the archived
  `specs/archive/564_fix_validateartifactsh_tier_justification_false_po/summaries/01_*.md`.
- Dispatch freshness precheck: `FRESH` (`orchestrate-check-dispatch-fresh.sh`).
- `source_dir` resolution: `jq -r '.extensions.core.source_dir' .claude-extensions.json` ->
  `/home/benjamin/.config/nvim/agent-system/extensions/core`.
