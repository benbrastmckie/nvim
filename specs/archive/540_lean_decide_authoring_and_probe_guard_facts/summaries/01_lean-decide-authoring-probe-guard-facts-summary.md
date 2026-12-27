# Implementation Summary: Task #540

- **Task**: 540 - Lean decide authoring and probe guard facts
- **Status**: [COMPLETED]
- **Started**: 2026-12-24T08:40:00Z
- **Completed**: 2026-12-24T08:58:00Z
- **Effort**: 1 hour
- **Dependencies**: None
- **Artifacts**: None (planless, creation-time `implement_direct` verdict; task description was the work list)
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Recorded four of the five described measured Lean facts as prose in the lean extension's
context (`agent-system/extensions/lean/`), plus three new plan-authoring checklist conditions,
so a future planner pins the working form instead of re-discovering the failure. The fifth
described fact rests on a script that does not exist in this repository; it was excluded rather
than written as true, after re-verifying the premise per the Carried-Figure Discipline
obligation this dispatch carries.

## What Changed

- `agent-system/extensions/lean/context/project/lean4/patterns/tactic-patterns.md` — added a
  `decide` pitfall for nested-`Finset`-quantified `Decidable` iffs (decide each side to `Bool`
  and compare, rather than asking `Decidable` to combine the `iff`), and a new `native_decide
  vs. set_option maxRecDepth` subsection stating the axiom contrast (`native_decide` introduces
  `Lean.ofReduceBool`; raising `maxRecDepth` adds no axiom) and the budget-vs-search-space
  distinction.
- `agent-system/extensions/lean/context/project/lean4/domain/lean4-syntax.md` — added a pointer
  from the existing `maxRecDepth` pitfall back to the new `tactic-patterns.md` entry, and two new
  Common Pitfalls subsections: a class at a coerced carrier not synthesizing (instance search
  runs at reducible transparency; remedy `inferInstanceAs` at every application site), and
  structural recursion over a multi-index inductive not reducing by `rfl` (goes through
  `brecOn`; remedy one `@[simp]`-tagged equation lemma per constructor; a non-recursive sibling
  over the same inductive still reduces by `rfl`).
- `agent-system/extensions/lean/context/project/lean4/patterns/plan-authoring-gate-collisions.md`
  — added three new conditions (11-13): a build-only Verification Tier's silence about marker,
  index, and linter-baseline gate families; a bundling binder's own structural marker (C34b)
  and a prose constraint's marker (C34a) being independent checks, neither implying the other;
  and `lake-build-guard.sh`'s share window being content- and scope-keyed (not a blanket replay
  window), with `--no-share` scoped to the cases the fingerprint comparison cannot itself catch.
  Written directly against the script's own current STALENESS POLICY comment block.
- `agent-system/extensions/lean/index-entries.json` — updated `line_count` and `keywords` for
  all three edited context files to match the files as landed (180, 188, 346 lines
  respectively).
- Redeployed via `deploy-headless.sh` (`RESULT=landed_verify_clean`, 43/43 checks) before any
  further edit, per this dispatch's Deploy Ordering requirement.

## Decisions

- Facts 1, 2, 4, and 5 were general Lean 4 elaboration/tactic semantics (not claims about this
  repository's own code, which contains no Lean source) and were written as given, since nothing
  in this repository could contradict or stale them.
- Fact 2 ("stated in one place, with a pointer from the other file") was sited primarily in
  `tactic-patterns.md`'s new `native_decide` subsection (a tactic-choice question), with the
  pointer placed in `lean4-syntax.md`'s existing `maxRecDepth` pitfall.
- Facts 4 and 5 were sited in `lean4-syntax.md` as instructed (elaboration behaviour, not tactic
  technique).
- Condition 13 (checklist item C) was written directly from `lake-build-guard.sh`'s own current
  STALENESS POLICY comment block (sharing conditions 1-6) rather than from the dispatch's
  secondary premise that a specific prior task changed this window — that premise was
  independently checked and found false (see Plan Deviations).

## Plan Deviations

- **Fact 3 excluded.** The dispatch described a fact about "the evidence-probe guard's printed
  total" being the sum of `WIRED` and `WIRED_REPO` arrays in a `check-evidence-probes.sh` script.
  Before writing this as a working-form fact, the premise was re-verified per the Carried-Figure
  Discipline obligation this dispatch explicitly carries (the task record's description was
  written 68 days before this run). `grep -rn WIRED agent-system/` returns zero hits anywhere in
  the source store, and a prior task's own landed commit is explicitly titled "correct the two
  citations to a non-existent evidence-probe script" — i.e. this script has already been
  confirmed, by a different task's own investigation, never to have existed in this repository.
  Writing Fact 3 as instructed would have re-introduced a disproven claim into indexed context.
  It was dropped entirely rather than reworded, and recorded as an issue (class
  `specification/stale-citation`).
- **Condition C's secondary premise corrected.** The dispatch additionally asserted this is "the
  window task 533 changes" — checked via `git log --follow` on `lake-build-guard.sh` (that task
  never touched the file) and that task's own Phase 1 commit (its one related repair item was
  found already discharged, empty diff). Condition 13 was written against the script's own
  current, directly-read behaviour instead of citing that premise — which would have been
  excluded from the deliverable text regardless, since task-number citations are prohibited in
  files outside `specs/**`.

## Verification

- Build: N/A (prose/markdown edit; no Lean build in this repository)
- Deploy: Success — `deploy-headless.sh` `RESULT=landed_verify_clean`, 43/43 checks
- Scoped suite (`verify-touched.sh`, Batch Gate Deferral directive): 102 passed, 0 failed, 8
  suites selected, 0 project gates, 3 paths recorded OWED (no suite/class mapping for the three
  markdown context files — expected; `index-entries.json`'s own line_count/keyword coverage ran
  cleanly) to the once-per-batch close, never forgiven
- Files verified: Yes — all four edits present, `index-entries.json` line_count values confirmed
  against `wc -l` and re-confirmed by `deploy-headless.sh`'s own line-count regeneration check

## Impacts

- A future Lean plan or implementation session loading `tactic-patterns.md` or
  `lean4-syntax.md` now has four working-form pitfalls pinned in advance rather than discovering
  them mid-proof.
- A future Lean plan author loading `plan-authoring-gate-collisions.md` now has three additional
  checkable trigger conditions to run through before writing a verification criterion.
- The stale `check-evidence-probes.sh` citation is not propagated further; it remains present
  (as a separate, already-identified follow-up, not this task's scope) in two files outside this
  task's edit targets and in one manifest entry.

## Follow-ups

- The three further pre-existing `check-evidence-probes.sh` citations identified by a prior
  task's own follow-up recommendation (two domain files making substantive claims, one manifest
  `external_scripts` dependency entry) remain uncorrected; they are outside this task's declared
  edit targets and were not touched here.

## References

- Dispatch: `specs/540_lean_decide_authoring_and_probe_guard_facts/.dispatch/7.md`
- Edited: `agent-system/extensions/lean/context/project/lean4/patterns/tactic-patterns.md`,
  `agent-system/extensions/lean/context/project/lean4/domain/lean4-syntax.md`,
  `agent-system/extensions/lean/context/project/lean4/patterns/plan-authoring-gate-collisions.md`,
  `agent-system/extensions/lean/index-entries.json`
