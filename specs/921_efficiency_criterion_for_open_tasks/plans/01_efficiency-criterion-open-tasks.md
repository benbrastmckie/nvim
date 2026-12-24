# Implementation Plan: Task #921

- **Task**: 921 - Efficiency criterion for open tasks
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: None
- **Research Inputs**: None (the task description is the specification)
- **Artifacts**: plans/01_efficiency-criterion-open-tasks.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Every open task gets a stated efficiency class, (a), (b) or (c), in its own description, and the
three tasks that leave an expensive branch unchosen (906, 912, 818) get it resolved there with
grounds and a named recommendation. Only descriptions change: no status moves, no task is created
or abandoned, nothing outside `specs/` is edited. Done when every open description carries an
`EFFICIENCY CLASS:` line, every class (c) task owes before-and-after timings in its own DONE
WHEN, and `validate-state.sh --deep` shows `specs/state.json` and `specs/TODO.md` in agreement.

## Decisions

- **Write path**: `state-write.sh` with the object-merge filter `skills/skill-reviser/SKILL.md`
  Stage 7 names as the sanctioned route for a dispatched agent (`description` and `last_updated`
  only), with `--regen-todo`. All targets go in ONE call fed by `--argjson-file`: one mutex
  acquire and one TODO regeneration, not one per task.
- **Draft before write**: revised descriptions are drafted into a committed record first, so the
  write is mechanical, resumable, and reversible from the record's own `old_description` values.
- **Line shape**: an own paragraph directly after the description's first paragraph, in the form
  tasks 921, 922 and 923 already use: `EFFICIENCY CLASS: (x) <class name> -- <one-line basis>.`
  A class (c) task additionally gains, in the idiom its own DONE WHEN uses (numbered item if
  numbered, sentence if prose, a closing sentence if it has none): before-and-after timings of
  the recurring path, plus a check that its verdicts are unchanged.
- **Classification rule**: class by the costliest path the deliverable lands on. (a) prose, docs,
  tests or descriptions only; (b) runs at deploy, export regeneration, once per phase commit, or
  on operator invocation; (c) a hook, guard, dispatch-path script, or any per-edit, per-Bash-call
  or per-cycle check. A task "already states a concern" only when its description names a
  runtime cost of its own deliverable; those get the class line and no second criterion.
- **818's named recommendation**: no integration unless research shows a benefit at one candidate
  site that outweighs the stated cost -- the default that follows from making cost a verdict
  factor.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Classify and Draft the Revised Descriptions [COMPLETED]

**Goal**: A committed record of every open task's class and complete revised description, plus
the pre-write baseline Phase 2 verifies against. No write to `specs/state.json`.

**Tasks**:
- [x] Enumerate the open set at HEAD: `active_projects` with a non-terminal `status`. *(completed: 24 open tasks)*
- [x] Record the pre-write baseline: exit code and FAIL/WARN counts of
  `bash .claude/scripts/validate-state.sh --deep specs/state.json`. *(completed: exit 0, 26 passed, 3 warnings, 0 failed)*
- [x] Read each open description and assign its class by the Classification rule, with a one-line
  basis naming what runs and how often. Tasks already carrying an `EFFICIENCY CLASS:` line are
  recorded as verify-only. *(completed: 5 (a), 7 (b), 12 (c))*
- [x] Draft each remaining task's `new_description`: the class line, and for class (c) the
  timings-and-verdicts item in that task's own DONE WHEN idiom. Outside the three resolutions
  below, edits are additive: no existing text is rewritten. *(deviation: altered — additions kept short to respect the 3,000-character Description Budget; two descriptions still cross it)*
- [x] Draft the 906 resolution: recommend NO-SUITE-BY-CLASS, because a Lean-gate resolver pays a
  Lake build on every Lean-touching dispatch while the class clears the same owed roster at no
  runtime cost; keep the resolver as a stated alternative, taken only if research shows per-path
  Lean verification is independently owed. First confirm by `grep` that `verify-touched.sh` is
  invoked from `orchestrate-build-dispatch.sh` and `orchestrate-batch-gate.sh`; state what is
  found if it differs. Class the task under the recommended branch; the resolver branch would be
  class (c). *(completed: invocation claim differs, stated as found)*
- [x] Draft the 912 resolution: recommend the document-font-list gate (one check per document,
  full cost only for documents containing CMEX10) over plumbing span fonts into the blocks path
  and over span-level normalization in both paths, each of which taxes every conversion. *(completed)*
- [x] Draft the 818 resolution: restate network, a secret, latency, partial failure and 282 to
  374 input tokens per call as a factor in the verdict rather than a risk to mitigate, with the
  named recommendation from Decisions. *(completed)*
- [x] Where a resolution would change a task's own `file_scope`, write the proposed change into
  that task's `new_description` for its own dispatch to make. Do not edit any `file_scope`. *(completed: 906 and 912 carry a proposed file_scope)*
- [x] Write the record: a JSON array, one object per open task, keys `project_number`,
  `project_name`, `status_before`, `class`, `basis`, `states_concern`, `verify_only`,
  `old_description`, `new_description`, plus a top-level baseline object. *(completed)*

**Timing**: 1.75 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: 24 open tasks at `fd767753c` -- the description's 21-task census plus 921,
922 and 923, which already carry an `EFFICIENCY CLASS:` line and are verify-only. The count of 6
tasks already stating a concern is the description's figure; a lexical scan found 818 and 918
naming latency, timeout or wall-clock, and 905, 679 and 888 matching only "token", possibly in
another sense. For 906, NO-SUITE-BY-CLASS data appears to live outside its one-entry `file_scope`
(`scripts/tests/suite-selection-noclass.data`, `scripts/lib/unmapped-fallback-lib.sh`), so a
proposed scope addition is expected. Confirm all three by reading each description at HEAD.

**Tier Justification**: `suite_selection_select`, run once over this phase's single declared
path, returns `__FULL_SWEEP__` as its entire output, so no suite covers it; as a non-artifact
`specs/**` file its covering check is the `jq -e` shape check below plus a diff read-through.

**Files to modify**:
- `specs/921_efficiency_criterion_for_open_tasks/records/efficiency-classification.json` - new
  record: class, basis and old/new description per open task, plus the pre-write baseline

**Verification**:
- `jq -e` over the record: one entry per open task at HEAD; every `class` is `a`, `b` or `c`;
  every non-verify-only `new_description` matches `EFFICIENCY CLASS: \((a|b|c)\)`; every class
  (c) entry's `new_description` names before-and-after timings and an unchanged-verdicts check.
- For every entry other than 906, 912 and 818, each line of `old_description` appears verbatim
  in `new_description`.
- This phase ran no `state-write.sh` call.

---

### Phase 2: Apply the Descriptions and Verify [COMPLETED]

**Goal**: The drafted descriptions are live, `specs/TODO.md` is regenerated, and all four DONE
WHEN items are shown.

**Tasks**:
- [x] Re-enumerate the open set at HEAD and compare each target's live description to the
  record's `old_description` (other sessions write `specs/state.json`). Re-draft any drifted or
  newly opened task in the record; drop any target gone terminal and name it in the summary. *(completed: no drift, none gone terminal)*
- [x] Apply every non-verify-only entry in one `state-write.sh` call: the Stage 7 object-merge
  filter generalized over the record via `--argjson-file`, guarded so an entry is written only
  where the live description still equals its `old_description`, with `--regen-todo`. *(completed: 21 entries, one call)*
- [x] Confirm each target's live description equals its `new_description`; re-run the guarded
  write for any that did not apply. *(completed: 24 of 24)*
- [x] Run the Verification checks below and record their output. *(deviation: altered — one suite timed out under load in the scoped run and was re-run alone, 748 of 748 passed)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: `--regen-todo` also re-renders `specs/ROADMAP.md`; a description-only edit
is not expected to move its content. If it does change, leave it for the orchestration's own
roadmap commit and name it in the summary rather than hand-staging it.

**Files to modify**:
- `specs/state.json` - `description` and `last_updated` of each open task being revised
- `specs/TODO.md` - generated; regenerated from `specs/state.json` by `--regen-todo`
- `specs/ROADMAP.md` - generated; contingency only, per the Scope Hypothesis above
- `specs/921_efficiency_criterion_for_open_tasks/records/efficiency-classification.json` -
  re-drafted entries, if any target drifted

**Verification**:
- Every open task's description in `specs/state.json` matches `EFFICIENCY CLASS: \((a|b|c)\)`,
  and every class (c) task's DONE WHEN names before-and-after timings (DONE WHEN 1).
- A read-through of the 906, 912 and 818 diffs shows each branch resolved with grounds and a
  named recommendation (DONE WHEN 2).
- `bash .claude/scripts/validate-state.sh --deep specs/state.json` reports no FAIL beyond the
  Phase 1 baseline; an absolute pass if that baseline was green (DONE WHEN 3).
- The write filter assigns only `description` and `last_updated`; each target's `status` equals
  its `status_before` unless a different session moved it, and `git status --short` shows no path
  outside `specs/` changed by this task (DONE WHEN 4).
- Scoped touched-path check, once at phase close:
  `bash .claude/scripts/verify-touched.sh specs/state.json specs/TODO.md`, or the form this
  dispatch's Batch Gate Deferral directive names. The selector maps these paths to 109 suites at
  `fd767753c`; run it detached under `context/patterns/bounded-build-waiter.md` if needed. The
  complete gate set is deferred to the orchestration close, not run here.

## Testing & Validation

- [x] Phase 1 record shape check passes. *(completed)*
- [x] All four DONE WHEN items shown with recorded output (Phase 2). *(completed)*

## Rollback/Contingency

Re-run the guarded `state-write.sh` call with `old_description` and `new_description` swapped.
No git reset or checkout of `specs/state.json`: other sessions write to it.
