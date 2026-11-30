# Implementation Plan: Task #743

- **Task**: 743 - Four independent, small defects from a consumer-repo batch
- **Status**: [IMPLEMENTING]
- **Effort**: 3.5 hours
- **Dependencies**: None live. The serialization edge onto 740 (shared claim on
  `agent-system/extensions/typescript/agents/typescript-implementation-agent.md`) is discharged:
  740 is `completed` as of this plan's authoring, so Phase 4 edits the post-740 file state.
- **Research Inputs**: `specs/743_four_small_defects_from_a_consumer_repo_batch/reports/01_four-small-defects-reproduction.md`
- **Artifacts**: plans/01_four-small-defect-fixes.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md,
  source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Four independent, small, mechanically-isolated defects, each already reproduced live by the
research phase: an octal-arithmetic hazard in `validate-artifact.sh`'s cross-phase ceiling check,
a `from_entries` fold order in `lib/project-number-inuse.sh` that contradicts its own header
comment, a missing `completion_data`/`completion_summary` obligation in
`typescript-implementation-agent.md`, and a meta strong-anchor literal (`specs/`) in
`lib/task-type-detect.sh` that force-routes any description mentioning a `specs/` path. The four
fixes touch four disjoint files and share no code, so they are four independent Wave-1 phases,
each landing its own regression fixture in the suite that already covers its file, closed by one
final regression phase. Definition of done: all four source-store edits landed, three new
regression fixtures green, and the three affected suites at or above their measured baselines.

### Premise Re-Validation

Every trigger-class claim in the dispatch description was re-checked against live code at the
starting commit `1f35d1bbf` before this plan was scoped. Results, stated explicitly even where
they only confirm the description:

| Description claim | Verdict against live code |
|---|---|
| `validate-artifact.sh` "about line 1001" evaluates a zero-padded sequence number in arithmetic context | **Confirmed, with the exact site corrected**: line 1001 is the `if [ -n "$_scope_hyp_block" ]` guard; the failing statement is line 1023 (`_ceiling_unit_sum[$_unit_word]=$((_prev_sum + _value))`), with a second, parallel exposure at line 1085 (`_ceiling_total=$((_ceiling_sum + _baseline))`). Both verified present verbatim at `1f35d1bbf`. |
| The token is a "zero-padded artifact sequence number" | **Corrected**: the token is a **Scope Hypothesis** numeric token (e.g. `09 added lines`), not an artifact sequence number. The mechanism (leading-zero digit string read as octal) is as described. |
| Non-fatal today; the guarded check is skipped for `08`/`09` | **Confirmed** by research's live run (error on stderr, `[PASS]`, exit 0). Scope widens slightly: every leading-zero multi-digit token is affected — `08`/`09` error loudly, `017` silently evaluates as 15. |
| `lib/task-lookup-lib.sh`'s header comment is contradicted by a `from_entries`/`add` fold | **Not reproducible in that file** — re-verified: `grep -c from_entries` on it returns `0`, and its header's active-wins claim matches its actual bash-level short-circuit. The described mechanism reproduces exactly one file over, in `lib/project-number-inuse.sh`'s `pnum_inuse_set` (active term concatenated FIRST, archive terms after, `from_entries` last-key-wins → archive wins). Re-confirmed by reading both files. Phase 2 targets `project-number-inuse.sh`. |
| `typescript-implementation-agent.md` never writes `completion_summary` | **Confirmed**: `grep -c 'completion_summary\|completion_data'` on it returns `0` at `1f35d1bbf`; its Stage 7 JSON template (lines 180-190) carries only `artifacts` and `modified_files`. |
| `lib/task-type-detect.sh`'s meta strong-anchor fires on a path mention alone | **Confirmed**: `_dtd_strong_anchor_meta` iterates twelve `grep -Fq` literals with any single hit resolving `meta` immediately; `"specs/"` is the twelfth. Re-read live. |
| The prose's `extensions/core/scripts` path mention is a second cause | **Corrected**: no strong-anchor literal or regex matches that phrase. `specs/` is the sole mechanical cause. |
| Research's three suite baselines | **Re-measured at `1f35d1bbf`, not inherited**: `test-task-type-detect.sh` 10 passed / 0 failed; `test-validate-artifact.sh` 157 passed / 0 failed; `test-validate-state.sh` 103 passed / 0 failed (this third one was not measured by the research phase and is measured here because Phase 2's fixture lands in it). All three green, so every criterion below is phrased absolutely rather than baseline-relative. |

### Research Integration

The report's four Decisions are adopted unchanged and are the reason this plan's file set differs
from the task's own declared `file_scope`: defect 2's target is `lib/project-number-inuse.sh`
(not `lib/task-lookup-lib.sh`), and defect 3's remedy is the agent contract (not
`orchestrate-cycle-postflight.sh`). The report's recommended regression fixtures are adopted; its
recommended new standalone test suite for defect 2 is not — see Decisions.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no roadmap flag is set; `specs/ROADMAP.md`
was not consulted.

## Goals & Non-Goals

**Goals**:
- Force base 10 at both `validate-artifact.sh` arithmetic sites that consume a `grep`-extracted
  digit string, so the ceiling-consistency check never silently skips a phase's contribution.
- Make `pnum_inuse_set`'s fold order produce the active-wins outcome its own header comment
  claims, and correct the one clause of that comment that describes the order.
- Give `typescript-implementation-agent.md` the same `completion_data`/`completion_summary`
  obligation `general-implementation-agent.md` already carries.
- Demote `specs/` from the meta strong-anchor tier to the weak-signal tier, so a lone `specs/`
  mention no longer force-resolves `meta`.
- Land one regression fixture per defect in the suite that already covers its file.

**Non-Goals**:
- Editing `lib/task-lookup-lib.sh`. Its header comment is accurate and its implementation
  already short-circuits active-first; there is nothing to correct there.
- Editing `orchestrate-cycle-postflight.sh` or any other postflight surface. Deriving
  `completion_summary` from the handoff is foreclosed by documented architecture (see Decisions),
  and that file is sibling task 609's declared territory this cycle.
- Regenerating the deployed `.claude/` tree. `.claude/` is a disposable deploy artifact and
  regeneration is manual-only outside the one sanctioned automated call site
  (`context/patterns/regeneration-is-manual-only.md`'s "Automated Exception" subsection: Move 1's
  inter-cycle checkpoint). None of these four files is in
  `context/reference/orchestrator-critical-paths.json`, so that checkpoint will not fire for this
  task's commits — the fixes reach the deployed tree at the next ordinary regeneration. Every
  fixture below is therefore authored to drive the SOURCE-STORE copy, so the suites stay green
  against a stale deployed tree.
- Adding a mechanical lint that enforces `completion_data` presence across every
  `*-implementation-agent.md`. Recorded as a follow-up (see Artifacts & Outputs).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A new fixture resolves the DEPLOYED (stale) script copy and fails despite a correct source-store fix | M | M | Both suites already resolve source-store-first for exactly this reason: `test-validate-artifact.sh` has an established `$VALIDATE_SRC` precedent (lines 418-420, "ahead of that check's own redeploy phase"), and `test-validate-state.sh`'s `resolve_content_gated` tries `mode=source-store` first (line 56), with `validate-state.sh` sourcing `$SCRIPT_DIR/lib/project-number-inuse.sh` as its first candidate (line 562). Each phase's tasks name the correct driver explicitly. |
| Reordering `pnum_inuse_set` changes behavior for a consumer that branches on the label | M | L | Re-verified: `pnum_next_free` uses `has()`; `state-write.sh`'s `--allocate-into` refusal and `validate-state.sh` Check 12 both test `!= null`. The label only reaches a human-readable diagnostic string. Phase 2 re-confirms this by reading both call sites before editing. |
| Demoting `specs/` reroutes a description that legitimately depended on it | L | L | No existing fixture exercises it (`grep -n 'specs/' test-task-type-detect.sh` hits only the file's own header comment). The weak-signal row still lets `specs` contribute toward `meta` at the existing threshold of 2. |
| A suite run fails because of sibling task 609's in-flight edits, not this task's | M | M | 609's declared scope includes `orchestrate-cycle-postflight.sh`, which appears in Phase 1's and Phase 2's selector output as a COVERING suite's subject. Per the dispatch's territory note, treat a failure in `test-orchestrate-cycle-postflight.sh` as possibly a sibling's in-flight edit: check `git log` and the file's own modification state before attributing it to this task, and report rather than dismiss. |
| Line numbers cited below have shifted by implementation time | L | M | Every phase's first task is a fresh re-read of its target before editing; all cited line numbers are as measured at `1f35d1bbf` and are anchors, not addresses. |

## Decisions

- **Defect 2's fix target is `lib/project-number-inuse.sh`**, per the research report's Decisions
  section, re-verified independently in Premise Re-Validation above. The description's literal
  file attribution does not survive reproduction.
- **Defect 2 resolves the contradiction in favor of the comment's stated intent** (active wins),
  not the code's current behavior: the diagnostic is more actionable when it names the live,
  currently-active bucket than a historical archive bucket, and both consumers are
  presence-only, so nothing depends on the current backwards label.
- **Defect 2's regression fixture lands in the existing `test-validate-state.sh`, not a new
  `tests/test-project-number-inuse.sh`.** A new suite file would require an
  `agent-system/extensions/core/manifest.json` `provides.scripts` entry (enforced by
  `sync-manifest-scripts.sh --check` and `check-extension-docs.sh`'s Rule Q), i.e. a coupled
  generated surface inside the same phase. `test-validate-state.sh`'s Check 12 already asserts
  the exact diagnostic string this defect corrupts (`already in use in active_projects`, its
  Fixture (b) at line 344), so the existing suite gives equal coverage at no registration cost.
- **Defect 3's remedy is "require it in the agent contract", not "derive it from the handoff".**
  `context/formats/return-metadata-file.md` states `completion_summary` lives exclusively in
  `.return-meta.json` and never in `.orchestrator-handoff.json`, and
  `docs/architecture/handoff-schema.md`'s "Outcome Channels" section makes
  `orchestrate-recover-outcome.sh` its single reader. A postflight fallback would introduce a
  second outcome channel for a deliberately single-channel field.
- **Defect 4 demotes `specs/` rather than deleting it**, adding `specs` to the existing
  weak-signal `meta` keyword row so a description pairing it with a second genuine meta signal
  still reaches `meta` at `DTD_WEAK_THRESHOLD=2`. The weak matcher uses `grep -Eq "\bKW\b"`, so
  `specs` matches both `specs/` and a bare `specs` word, and does not match `specification`.
- **Defect 1's fix covers every leading-zero token, not only `08`/`09`.** `017` currently
  evaluates silently as 15 — a quieter corruption than the loud error case — so base-10 coercion
  is applied to every operand built from an extracted digit string, not only the two values that
  throw audibly.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2, 3, 4 | -- |
| 2 | 5 | 1, 2, 3, 4 |

Phases within the same wave can execute in parallel. Phases 1-4 touch four disjoint files and
four disjoint suites, so the wave is genuinely parallel, not merely unordered.

### Phase 1: Force Base 10 in validate-artifact.sh's Ceiling Arithmetic [COMPLETED]

**Goal**: Neither arithmetic site in the cross-phase ceiling check can be derailed by a
leading-zero digit token, and a fixture locks both the loud (`09`) and the silent (`017`) cases.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/validate-artifact.sh` immediately before
  editing (sibling-concurrency rule; line numbers below are anchors measured at `1f35d1bbf`). *(completed)*
- [x] Line 1023: change `_ceiling_unit_sum[$_unit_word]=$((_prev_sum + _value))` to coerce both
  operands to base 10 — `$((10#${_prev_sum} + 10#${_value}))`. Coercing `_prev_sum` too costs
  nothing and removes the need to reason about whether a running total could ever start padded. *(completed)*
- [x] Line 1085: change `_ceiling_total=$((_ceiling_sum + _baseline))` to
  `$((10#${_ceiling_sum} + 10#${_baseline}))`. *(completed)*
- [x] Add one short comment at each site naming why: `10#` forces base 10, and without it a
  leading-zero token is read as octal — erroring for `08`/`09` and silently mis-evaluating other
  leading-zero tokens — with the error swallowed because the loop is fed by process substitution
  under `set -euo pipefail`. *(completed)*
- [x] Leave `_ceiling_value` uncoerced and say so in the comment: it is only ever compared via
  `[ "$_ceiling_total" -gt "$_ceiling_value" ]`, and `test`'s integer comparison is decimal, not
  octal. Confirm before leaving it alone: `[ 09 -gt 5 ] && echo ok`. *(completed)*
- [x] Before editing, grep for any third site this fix should also cover:
  `grep -n '\$((' agent-system/extensions/core/scripts/validate-artifact.sh`, checking each hit
  for an operand built from a `grep -oE`-extracted digit string. *(completed: confirmed only lines 1023 and 1085 build an operand from an extracted digit string)*
- [x] Add a fixture to `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh`: a
  plan fixture carrying `**Scope Hypothesis**: 09 added lines` on an otherwise-valid phase, plus
  a ceiling citation line and a conformance assertion for the same unit word (all three are
  required for the check to fire at all). Assert (a) stderr carries no
  `value too great for base`, and (b) the ceiling warning fires with the decimal-correct sum. *(completed: ceiling(i) fixture)*
- [x] Add a second assertion in the same fixture block for the silent case: a `017` token must
  contribute 17, not 15. *(completed: ceiling(j) fixture)*
- [x] Drive both assertions through `$VALIDATE_SRC`, not `$VALIDATE`, following the established
  precedent this suite already documents at lines 418-420 for a source-store-only edit — a
  `$VALIDATE`-driven assertion would test the stale deployed copy. *(completed)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: two arithmetic statements in `validate-artifact.sh` (lines 1023 and 1085)
and one new fixture block in `test-validate-artifact.sh`. Confirm at implementation time with the
`grep -n '\$(('` sweep named in the task list above — if a third operand built from an extracted
digit string turns up, fix it in this same phase rather than deferring it.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/validate-artifact.sh agent-system/extensions/core/scripts/tests/test-validate-artifact.sh`
covers this single-script edit — the selector, run once over this phase's whole Files-to-modify
set, returns `test-validate-artifact.sh`, `test-specs-artifact-corpus.sh`,
`test-gate-out-derived-staleness.sh`, `test-gate-out-repair-reporting.sh`,
`test-orchestrate-cycle-postflight.sh` and `test-run-all-selection.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/validate-artifact.sh` - base-10 coercion at both
  arithmetic sites, plus a comment at each naming the hazard and why `_ceiling_value` is exempt
- `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` - new fixture block for
  the `09` (loud) and `017` (silent) leading-zero cases, driven via `$VALIDATE_SRC`

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` reports at least
  158 PASSED and 0 FAILED (absolute: the baseline measured 157/157 at `1f35d1bbf`).
- The new fixture's own run emits no `value too great for base` on stderr.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's two paths
  reports green.

---

### Phase 2: Make pnum_inuse_set's Fold Order Match Its Documented Active-Wins Intent [IN PROGRESS]

**Goal**: A project number live in both `active_projects` and the archive is labelled
`active_projects` by `pnum_location`, matching the function's own header comment, with a fixture
covering the dual-membership case no existing fixture reaches.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/lib/project-number-inuse.sh` immediately
  before editing. *(completed)*
- [x] In `pnum_inuse_set` (the jq def at roughly lines 90-96), move the
  `[pnum_active_numbers[] | {key: tostring, value: "active_projects"}]` term from FIRST to LAST
  in the `+` chain, after all three archive terms, so the active entry is the later duplicate key
  that wins under `from_entries`'s left-to-right `add` fold. *(completed)*
- [x] Correct the one clause of the header comment's `pnum_inuse_set` bullet (roughly lines
  30-40) that describes the order: "built into the object first" becomes "built into the object
  last". Keep the rest of the sentence — the explanation that a later duplicate key silently
  overwrites an earlier one under `from_entries` — exactly as written; that half was already
  correct and is what makes the corrected order read as deliberate. *(completed)*
- [x] Re-confirm, by reading both call sites, that no consumer branches on the label value:
  `state-write.sh`'s `--allocate-into` refusal prefix (around line 585) and
  `validate-state.sh`'s Check 12 (around line 1216) each test presence only (`!= null`,
  `has()`), with the array name reaching a diagnostic string. Leave `pnum_next_free` untouched. *(completed: confirmed both are presence-only)*
- [x] Reproduce the fix directly before relying on it:
  `jq -n '[{key:"42",value:"archived_projects"},{key:"42",value:"active_projects"}] | from_entries'`
  must give `{"42":"active_projects"}`, and sourcing the edited lib against a fixture whose number
  sits in both arrays must make `pnum_location` return `"active_projects"`. *(completed: both reproductions confirmed)*
- [x] Add a Check 12 fixture to
  `agent-system/extensions/core/scripts/tests/test-validate-state.sh`: a `state.json` whose
  `next_project_number` appears in BOTH `active_projects` and the sibling archive's
  `archived_projects`, asserting the Check 12 FAIL message reads
  `already in use in active_projects` (pre-fix it reads `archived_projects`). Model it on the
  existing Fixture (b) at lines 331-344, and drive it through the suite's existing
  `C12_VALIDATOR`, which `resolve_content_gated` already resolves source-store-first (line 56) —
  that resolution is what makes the fixture see the edited lib rather than the deployed one. *(completed: Fixture (i))*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: one jq term reordered, one comment clause corrected, one new fixture block.
The cited line numbers are as measured at `1f35d1bbf`; confirm them by re-reading the def and the
header bullet before editing rather than seeking those line numbers directly.

**Tier Justification**: `local` is excluded by its own stated blind spot — this edit changes
behavior visible to other modules through an unchanged signature — and
`bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/project-number-inuse.sh agent-system/extensions/core/scripts/tests/test-validate-state.sh`
covers the changed lib plus its enumerated dependents, the selector (run once over this phase's
whole Files-to-modify set) returning seventeen suites including `test-validate-state.sh`, the four
`test-state-write-*.sh` suites, `test-orchestrate-cycle-plan.sh` and
`test-orchestrate-cycle-postflight.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/project-number-inuse.sh` - move the active term last
  in `pnum_inuse_set`'s concatenation; correct the header comment's order clause
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` - new Check 12 fixture for
  a number live in both `active_projects` and `archived_projects`

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-validate-state.sh` reports at least 104
  passed and 0 failed (absolute: the baseline measured 103/103 at `1f35d1bbf`).
- The direct `jq` and `pnum_location` reproductions named in the task list both return
  `active_projects` for a dual-membership number.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's two paths
  reports green.

---

### Phase 3: Demote `specs/` from Meta Strong Anchor to Weak Signal [COMPLETED]

**Goal**: A description whose only meta-adjacent content is a bare `specs/` path mention no
longer force-resolves `meta`, while `specs` paired with a second genuine meta signal still can.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/lib/task-type-detect.sh` immediately before
  editing. *(completed)*
- [x] Remove the `"specs/"` literal from `_dtd_strong_anchor_meta`'s fixed-string list (around
  lines 96-116), leaving the other eleven literals and both strong-anchor regexes untouched. *(completed)*
- [x] Add `specs` to the weak-signal `meta` keyword row (around line 62), giving
  `"meta|meta,agent,command,skill,hook,rule,dispatch,orchestrate,specs"`. *(completed)*
- [x] Check the comment block above `_dtd_strong_anchor_meta` for any statement of the literal
  count or an enumeration of the literals, and update it if it names either. *(completed: names neither; no edit needed, confirmed via grep -rln task-type-detect across agent-system/extensions that no other file enumerates the list)*
- [x] Add a negative-control fixture to
  `agent-system/extensions/core/scripts/tests/test-task-type-detect.sh` using the research
  phase's own reproduction description: "Fix a TypeScript null check bug in
  src/extensions/core/scripts/formatter.ts in the consumer repo. See specs/ for the related test
  fixtures." Assert it does NOT resolve `meta`. **Measure the post-fix return value and assert
  that exact value — do not predict it**: other extension keyword overrides (notably
  `typescript`) may claim this description, so run `detect_task_type` against it after the edit
  and write the measured result into the assertion. Mirror the shape of the existing
  "bare 'literature' mention no longer force-routes to meta" fixture. *(completed: measured live against REAL_EXT_ROOT -> 'typescript', not 'meta' or 'general'; written into the assertion)*
- [x] Add a positive-control fixture: a description pairing `specs/` with a second genuine meta
  keyword (e.g. `orchestrate`) still resolves `meta`, reached through the weak-signal path at
  `DTD_WEAK_THRESHOLD=2` rather than through a strong anchor. *(completed)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: one literal removed, one weak-signal keyword added, two new fixtures, and
possibly one comment line. The only executable consumer is `test-task-type-detect.sh`; the other
references (`commands/task.md`, `commands/fix-it.md`, `docs/guides/user-guide.md`,
`lint/lint-subject-resolution-declaration.sh`, `manifest.json`) were checked at plan time and
none enumerates the strong-anchor literal list, but re-confirm with
`grep -rln 'task-type-detect' agent-system/extensions/` before editing.

**Tier Justification**: `local` is excluded by its own stated blind spot — the classification
output this lib returns is visible to call sites in other files — and
`bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/task-type-detect.sh agent-system/extensions/core/scripts/tests/test-task-type-detect.sh`
covers the changed lib plus its one enumerated executable dependent, the selector (run once over
this phase's whole Files-to-modify set) returning exactly `test-task-type-detect.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/task-type-detect.sh` - drop `"specs/"` from
  `_dtd_strong_anchor_meta`; add `specs` to the weak-signal `meta` row
- `agent-system/extensions/core/scripts/tests/test-task-type-detect.sh` - negative control (bare
  `specs/` mention does not route to `meta`) and positive control (`specs/` plus a second meta
  keyword still reaches `meta`)

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-task-type-detect.sh` reports at least 12
  passed and 0 failed (absolute: the baseline measured 10/10 at `1f35d1bbf`).
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's two paths
  reports green.

---

### Phase 4: Require completion_data/completion_summary in typescript-implementation-agent.md [COMPLETED]

**Goal**: The TypeScript implementation agent's contract carries the same
`completion_data`/`completion_summary` obligation the general implementation agent does, so a
completed TypeScript task stops returning an empty `completion_summary`.

**Tasks**:
- [x] Re-read `agent-system/extensions/typescript/agents/typescript-implementation-agent.md`
  immediately before editing. Task 740, which also claimed this file, is `completed`, so the
  file is in its post-740 state and the research report's description of its content predates
  that landing. *(completed)*
- [x] Read the model text first:
  `agent-system/extensions/core/agents/general-implementation-agent.md` around line 833 ("**CRITICAL**:
  Before writing metadata, prepare the `completion_data` object") and its worked example, plus
  `agent-system/extensions/core/context/formats/return-metadata-file.md`'s
  `### completion_data (optional)` section for the normative wording that `completion_summary` is
  mandatory for every `implemented` return. *(completed)*
- [x] Add the obligation to Stage 7 ("Write Metadata File", around line 171): the
  prepare-`completion_data`-before-writing instruction, the statement that `completion_summary`
  is mandatory for an `implemented` status, and a worked example adapted to a TypeScript
  implementation's own completed work rather than copied verbatim from the general agent's
  domain. *(completed: added as a new Stage 6a, mirroring the general agent's own stage split)*
- [x] Add `completion_data.completion_summary` to the copyable JSON template at roughly lines
  180-190, so the shape an agent copies already carries the field. *(completed)*
- [x] Add a numbered MUST DO entry mirroring the existing items 6 and 7 (`modified_files`,
  `sapience_notes`), pointing at `return-metadata-file.md`'s own section rather than restating
  the full field contract. *(completed: item 8)*
- [x] Do NOT add any postflight or handoff-derived fallback — see Decisions for why that remedy
  is foreclosed. *(confirmed: diff read-through shows no postflight or handoff-derived fallback introduced)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: prose

**Commit Mode**: per-substep

**Scope Hypothesis**: one file, three insertions (Stage 7 instruction plus example, JSON template
field, MUST DO entry). Confirm with
`grep -c 'completion_summary\|completion_data' agent-system/extensions/typescript/agents/typescript-implementation-agent.md`,
which returns `0` before the edit and a non-zero count after.

**Tier Justification**: the edit is confined to markdown prose in an agent-definition file with
no compile or elaboration surface, and
`bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/typescript/agents/typescript-implementation-agent.md`
covers it via `test-lint-agent-contracts-heartbeat.sh`, the selector's entire output for this
phase's Files-to-modify set.

**Files to modify**:
- `agent-system/extensions/typescript/agents/typescript-implementation-agent.md` - Stage 7
  `completion_data`/`completion_summary` instruction and worked example, the JSON template field,
  and the matching MUST DO entry

**Verification**:
- `grep -n 'completion_summary' agent-system/extensions/typescript/agents/typescript-implementation-agent.md`
  shows the field in both the prose instruction and the JSON template.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's one path
  reports green (`test-lint-agent-contracts-heartbeat.sh` passes).
- Diff read-through confirms every changed hunk lies inside prose, and that no postflight or
  handoff-derived fallback was introduced anywhere.

---

### Phase 5: Regression Close [COMPLETED]

**Goal**: All four fixes are landed and committed, the three affected suites are confirmed at or
above their measured baselines in one pass, and the complete gate set is explicitly handed to the
orchestration close.

**Tasks**:
- [x] Confirm each of Phases 1-4 is committed: `git log --oneline` shows a commit per phase and
  `git status --short` carries no leftover edits from them. *(completed: d40c8f05b, 3f0793476, fb10f9325, 7f17ae6af; git status --short over the seven touched paths showed nothing)*
- [x] Re-run the three affected suites in one pass and record each line verbatim:
  `test-validate-artifact.sh`, `test-validate-state.sh`, `test-task-type-detect.sh`. *(completed: 163/0, 104/0, 12/0 -- all at or above baseline. test-task-type-detect.sh required CORE_TEST_SUBJECT_MODE=source-store, per the Phase 3 deviation; see that phase's handoff)*
- [x] Run `bash agent-system/extensions/core/scripts/tests/test-task-lookup-lib.sh` as an
  unaffected-neighbour control: this plan deliberately does not touch
  `lib/task-lookup-lib.sh`, and this confirms the archive-reading convention it shares with
  Phase 2's target is undisturbed (the research phase measured 13/13). *(completed: 13 passed, 0 failed -- matches baseline exactly)*
- [x] Run the scoped touched-path check over this task's whole edit set:
  `bash agent-system/extensions/core/scripts/verify-touched.sh` with all seven touched paths
  passed explicitly as arguments — never the no-argument form, whose default derivation would
  sweep in sibling task 609's concurrent edits on this shared tree. *(completed: 23 suites selected, 23 passed, 0 failed. A first run hit 1 transient FAIL caused by sibling task 609's commit 505538bf0 landing mid-run -- the dispatch's own territory-note hazard, not a regression; re-run confirmed clean. See issues.jsonl.)*
- [x] Record in this phase's verification notes that the complete gate set is DEFERRED to the
  orchestration close (`context/contracts/batch-gate-stage.md`'s once-per-invocation stage), not
  independently run here, and that this phase's own in-dispatch obligation is the scoped
  touched-path check above. *(completed: recorded here and in the implementation summary -- the complete gate set runs once for the whole /orchestrate batch at the close, not independently in this dispatch)*
- [x] Note in the implementation summary that the deployed `.claude/` tree still carries the
  pre-fix copies of these scripts and will pick the fixes up at the next ordinary regeneration;
  none of the four files is in `orchestrator-critical-paths.json`, so Move 1's inter-cycle
  redeploy checkpoint will not fire for them. *(completed: noted in the summary's Impacts section)*

**Timing**: 0.5 hours

**Depends on**: 1, 2, 3, 4

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: seven touched paths across Phases 1-4 (three source scripts, three test
suites, one agent-definition markdown file) and four suites to re-run. Confirm the touched-path
set at implementation time from the `modified_files` lists the four preceding phases actually
recorded, not from this enumeration, and pass whatever that set turns out to be to
`verify-touched.sh`.

**Files to modify**:
- None planned (verification-only phase; it lands no source edits)

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` → at least 158
  PASSED, 0 FAILED.
- `bash agent-system/extensions/core/scripts/tests/test-validate-state.sh` → at least 104
  passed, 0 failed.
- `bash agent-system/extensions/core/scripts/tests/test-task-type-detect.sh` → at least 12
  passed, 0 failed.
- `bash agent-system/extensions/core/scripts/tests/test-task-lookup-lib.sh` → 13 passed, 0
  failed (unchanged control).
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the seven touched paths>` reports
  green, with the paths passed explicitly.
- The complete gate set is explicitly deferred to the orchestration close under `/orchestrate`,
  recorded as such in this phase's notes. On a standalone, non-orchestrated run with no
  orchestration close to defer to, run `bash .claude/scripts/verify-deploy.sh` directly instead.

## Testing & Validation

- [ ] `test-validate-artifact.sh`: at least 158 PASSED, 0 FAILED (baseline 157/157 at
  `1f35d1bbf`), including the new `09` and `017` leading-zero assertions.
- [ ] `test-validate-state.sh`: at least 104 passed, 0 failed (baseline 103/103), including the
  new dual-membership Check 12 fixture asserting `active_projects`.
- [ ] `test-task-type-detect.sh`: at least 12 passed, 0 failed (baseline 10/10), including the
  bare-`specs/` negative control and the paired-signal positive control.
- [ ] `test-task-lookup-lib.sh`: 13 passed, 0 failed — unchanged control for the file this plan
  deliberately leaves alone.
- [ ] `grep` confirms `completion_summary` is present in both the prose instruction and the JSON
  template of `typescript-implementation-agent.md`.
- [ ] `verify-touched.sh` green over the seven touched paths, invoked with explicit path
  arguments.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/validate-artifact.sh` — base-10 coercion at both
  arithmetic sites
- `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` — leading-zero fixture
- `agent-system/extensions/core/scripts/lib/project-number-inuse.sh` — corrected fold order and
  header comment
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` — dual-membership Check 12
  fixture
- `agent-system/extensions/core/scripts/lib/task-type-detect.sh` — `specs/` demoted to the
  weak-signal tier
- `agent-system/extensions/core/scripts/tests/test-task-type-detect.sh` — negative and positive
  controls
- `agent-system/extensions/typescript/agents/typescript-implementation-agent.md` —
  `completion_data`/`completion_summary` obligation
- `specs/743_four_small_defects_from_a_consumer_repo_batch/summaries/01_four-small-defect-fixes-summary.md`
  — implementation summary
- **Follow-up for a separate task, deliberately out of scope here**: extend
  `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` with a presence check
  (modeled on its existing Check H for the bounded-wait bullet pair) over every
  `agent-system/extensions/*/agents/*-implementation-agent.md`, asserting each mentions
  `completion_data` and `completion_summary`. Nothing mechanically checks this today, which is
  why Phase 4's omission shipped silently.

## Rollback/Contingency

Each of Phases 1-4 is a single-file source edit plus a fixture in that file's own suite, and each
lands as its own commit, so any one phase reverts independently with
`git revert <that phase's sha>` without disturbing the other three. Nothing here regenerates the
deployed tree, writes state, or touches another task's territory, so no snapshot-then-rollback
recipe is needed: the working tree is never discarded at any point in this plan. If a phase's
suite goes red and the cause is not obvious, fix forward on the source rather than discarding
uncommitted work (`rules/error-handling.md`'s write-gating constraint), and check whether sibling
task 609's in-flight edits to `orchestrate-cycle-postflight.sh` explain a failure in that suite
before attributing it to this task.
