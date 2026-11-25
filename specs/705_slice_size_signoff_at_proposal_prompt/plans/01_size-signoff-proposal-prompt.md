# Implementation Plan: Task #705

- **Task**: 705 - Interactive size sign-off at the proposal prompt
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: 699, 709
- **Research Inputs**: specs/705_slice_size_signoff_at_proposal_prompt/reports/01_bar-signoff-at-proposal-prompt.md
- **Artifacts**: plans/01_size-signoff-proposal-prompt.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

The size bar in `/slice` is printed and never asked about: the operator can only change it by
choosing "revise" at the proposal prompt and saying so in free text. This plan folds an explicit
`adjust bar` option into STEP 4's own `AskUserQuestion` — so the bar is judged with the per-slice
`lines / bar` column already on screen — and drops the now-contrastless `unmeasured` qualifier
from STEP 3's printed source label. The change is prose-only, confined to one source-store file,
followed by a redeploy so the deployed command the operator actually invokes carries it.

### Premise Re-Validation

Every trigger-class figure the dispatch carried was checked against live state. Results, stated
explicitly rather than assumed:

1. **Source store is the edit target** — confirmed. `.extensions.core.source_dir` in
   `.claude-extensions.json` resolves to `/home/benjamin/.config/nvim/agent-system/extensions/core`,
   and `commands/slice.md` exists there. The deployed `.claude/commands/slice.md` is a **regular
   file**, not a symlink into the source store (`ls -l` shows a 21117-byte plain file), so a
   redeploy is genuinely required for the deployed copy to carry the edit. This is confirmed, not
   assumed.
2. **STEP 3's title and printed line** — confirmed live. The heading reads
   `### STEP 3: The bar line (printed, no question)` and the print block carries
   `bar        1,500 added lines / 30 files   default, unmeasured`.
   **Correction to the description's implicit singular**: `unmeasured` occurs **twice** in the
   file, not once — once in STEP 3's narrative sentence ("printed as `default, unmeasured`") and
   once in the print block. `grep -c` returns 2, and both hits are inside STEP 3.
3. **STEP 4's three options** — confirmed: the `AskUserQuestion` options array holds exactly
   `approve`, `revise`, `cancel`. **A third enumeration surface the description does not name**:
   the printed proposal table's own footer line reads
   ` approve / revise (say what to change) / cancel`. It must be updated alongside the options
   array or the printed table and the prompt will disagree about how many choices exist.
4. **Gate numbering** — confirmed live in the source-store `verify-deploy.sh`, not trusted from
   the dispatch: gate 3 is `Doc-lint (check-extension-docs.sh --quiet)` and gate 4 is
   `Task-reference lint (check-task-references.sh --quiet)`. Matches both the dispatch and the
   research report; no renumbering has occurred.
5. **`slice_bar` absence** — confirmed live by grep over `agent-system/` and
   `.claude-extensions.json`: no occurrence anywhere. Nothing in this plan creates one.
6. **The ruling's 52-lines / 1-file figure** — confirmed present in
   `specs/decisions/slice-command-one-path-to-review.md` (the "The user approves it" paragraph),
   alongside the dated amendment withdrawing the declared `slice_bar` object and the
   75th-percentile measurement from the build. **Not re-measured here**, deliberately: the
   measurement is explicitly not built by this record, so the figure is carried as a citation to
   the ruling rather than as a live input this plan acts on.
7. **Suite baseline (45 passed, 0 failed)** — research-reported, treated here as a hypothesis to
   re-confirm in the final phase, not as a fact.

### Research Integration

The report's five recommendations are adopted in full, with two live findings added that change
the shape of the work:

- `suite_selection_select agent-system/extensions/core/commands/slice.md` returns the sentinel
  `__FULL_SWEEP__` — **no suite maps to the command file**. This is the expected result for a
  pure-guidance markdown edit and it fixes the honest `Tier Justification` shape for both prose
  phases (plan-format.md's `__FULL_SWEEP__` sub-case (b)).
- `check-task-references.sh` scans the whole repository **excluding `specs/**`**, so it sees the
  source-store edit immediately, pre-redeploy. `check-extension-docs.sh` reads
  `EXT_DIR=$REPO_ROOT/agent-system/extensions` and its content-drift checks cover `scripts/` and
  `rules/` only — **not `commands/`** — so neither gate flags a pre-redeploy command-file
  divergence, and gate 3's value for this change is regression coverage rather than direct
  confirmation of the new prose.

The report's open decision point (Recommendation 4) is **closed here, explicitly**:
`scripts/tests/test-slice-series.sh` is left untouched. `ss_check_bar()` reads only `.bar.lines`
and `.bar.files` and never inspects `.bar.source`, the suite contains no case that enumerates
`bar.source` values, and the suite has no mechanism for asserting on command-file prose at all.
There is no behavior for a new case to exercise; adding a documentation-only line would be churn.
The suite is still **re-run** as a regression check in the final phase.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was provided in this dispatch (`roadmap_path` absent, `roadmap_flag` not set),
so no roadmap review/regenerate phases are included.

## Goals & Non-Goals

**Goals**:
- Add a fourth `adjust bar` option to STEP 4's `AskUserQuestion`, between `approve` and `revise`,
  with a response handler that re-runs `check` against the candidate document under the new bar
  and returns to the top of STEP 4.
- Keep all three STEP 4 enumeration surfaces in agreement: the options array, the response-handling
  bullet list, and the printed table footer.
- Record a bar set this way as `chosen at prompt`, identical to the existing `revise` path — a
  more discoverable route to the same recorded outcome, not a new schema value.
- Drop `unmeasured` from STEP 3's printed source label, leaving `default`; STEP 3 stays a print.
- Redeploy so the deployed command carries the change, and verify.

**Non-Goals**:
- No `slice_bar` object in `.claude-extensions.json`.
- No percentile measurement, nearest-rank or otherwise.
- No forge invocation anywhere; the script contains none and that is unchanged.
- No edit to `context/standards/repo-level-declarations.md` — absent from this record's
  `file_scope` on purpose.
- No edit to `scripts/slice-series.sh` (already source-agnostic for `bar.source`).
- No edit to `scripts/tests/test-slice-series.sh` (reasoning above; it is in `file_scope` but
  needs no change).
- No edit to `index-entries.json` (in `file_scope`, but no context file is added or moved).
- The series schema's `declared` and `measured` source values stay in place — forward-compatible,
  unused, and removing them would need a suite change for no gain.
- No edit to `specs/decisions/slice-command-one-path-to-review.md`; the ruling already carries its
  own dated amendment note.
- `revise`'s free-text example list keeps its bar example; the two routes coexist.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The printed table footer is updated but the options array is not (or vice versa), leaving the prompt and the table disagreeing on the choice set | M | M | Phase 2 treats all three enumeration surfaces as one atomic edit and its Scope Hypothesis names each; verification greps all three |
| Gates 3/4 run before the redeploy, testing the pre-change deployed prose and attesting to nothing about the edit | M | M | The redeploy is sequenced before the gate run inside the final phase, and the phase additionally greps the deployed copy for the new text before running the gates |
| `verify-touched.sh` resolves `run-all.sh` from the deployed `.claude/` mirror in preference to the source store, so a pre-redeploy run silently tests stale code | M | L | The suite is invoked **directly** at `agent-system/extensions/core/scripts/tests/test-slice-series.sh`, bypassing mirror resolution entirely |
| A reader sees `adjust bar` and `revise`'s bar example as two competing, inconsistent mechanisms | L | M | The `adjust bar` bullet states explicitly that both record the identical `chosen at prompt` outcome; `revise`'s list is not narrowed |
| Record-versioning or task-number language leaks into a file landing under `agent-system/**` | M | L | Gate 4 (task-reference lint) covers the repo outside `specs/**`; Phase 2's task list forbids both and verification re-reads the diff |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel. Phases 1 and 2 edit disjoint regions of the
same file and are deliberately serialized rather than parallelized.

### Phase 1: Drop `unmeasured` from STEP 3's source label [COMPLETED]

**Goal**: STEP 3's printed bar line and its own narrative sentence both read the source label as
`default`, with no `unmeasured` qualifier anywhere, while STEP 3 remains a print and not a
question.

**Tasks**:
- [x] In `agent-system/extensions/core/commands/slice.md`, change STEP 3's narrative sentence from
      "printed as `default, unmeasured`" to "printed as `default`". *(completed)*
- [x] In the same step's print block, change
      `bar        1,500 added lines / 30 files   default, unmeasured` to
      `bar        1,500 added lines / 30 files   default` (keep the existing column alignment). *(completed)*
- [x] Leave the step's parenthetical about the schema also accepting `declared` and `measured`
      "for a future successor that populates them; this command never produces either" **exactly
      as written** — it is still accurate and it is what keeps the schema's two unused source
      values in place. *(completed)*
- [x] Leave the step heading `### STEP 3: The bar line (printed, no question)` and the closing
      `**IMMEDIATELY CONTINUE** to STEP 4` unchanged; no `AskUserQuestion` is added here. *(completed)*
- [x] Introduce no record-versioning language ("no longer", "previously", "formerly") when
      describing the label; state the current label only. *(completed)*

**Timing**: 0.3 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: `suite_selection_select` returns `__FULL_SWEEP__` for
`agent-system/extensions/core/commands/slice.md` (no suite maps to it), so the covering check is
plan-format.md sub-case (b)'s gate subset
`bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`,
run alongside the `prose` row's diff read-through.

**Scope Hypothesis**: `unmeasured` occurs exactly twice in `commands/slice.md`, both inside STEP 3
(the narrative sentence and the print block), and nowhere else. Confirm at implementation time
with `grep -n unmeasured agent-system/extensions/core/commands/slice.md` before editing (expect 2
hits, both in STEP 3) and `grep -c unmeasured ...` after (expect 0). If a third hit exists outside
STEP 3, stop and judge it on its own terms rather than editing it blind.

**Files to modify**:
- `agent-system/extensions/core/commands/slice.md` - STEP 3: drop `, unmeasured` from the
  narrative sentence and the printed example.

**Verification**:
- `grep -c unmeasured agent-system/extensions/core/commands/slice.md` returns 0.
- `grep -n "default$" ` over the STEP 3 print block shows the label is now bare `default`.
- The parenthetical naming `declared` and `measured` is still present, byte-identical.
- Diff read-through confirms every changed hunk lies inside STEP 3's prose, with no edit crossing
  into STEP 2 or STEP 4.
- Gate subset per the Tier Justification above runs clean.

---

### Phase 2: Add the `adjust bar` option and handler to STEP 4 [COMPLETED]

**Goal**: STEP 4 offers a fourth, single-purpose `adjust bar` option between `approve` and
`revise`, with a handler that loops back through `check` under the new bar; all three places that
enumerate the choice set agree; a bar set this way is recorded as `chosen at prompt`.

**Tasks**:
- [x] Insert an `adjust bar` option object into STEP 4's `AskUserQuestion` options array,
      positioned **between** `approve` and `revise`, described as setting a different lines/files
      bar and redrawing the table. *(completed)*
- [x] Add a `**"adjust bar"**` bullet to the **Response handling** list, positioned between the
      existing `"approve"` and `"revise"` bullets. It must say: ask for the new lines/files pair
      as free text; substitute `lines` and `files` into the candidate document's `bar` object with
      `source` recorded as `chosen at prompt`; re-run
      `bash .claude/scripts/slice-series.sh check` against the candidate document; return to the
      top of STEP 4. State that it writes nothing, matching `revise`. *(completed)*
- [x] State in that bullet, explicitly, that this records the **identical** `chosen at prompt`
      outcome the `revise` path already records — a more discoverable route to the same outcome,
      not a new schema value. *(completed)*
- [x] Update the printed proposal table's footer line from
      ` approve / revise (say what to change) / cancel` so it enumerates the fourth option too,
      keeping the printed table and the prompt in agreement. *(completed)*
- [x] Leave `revise`'s own free-text example list (including its `"bar 2,000 / 40"` example)
      unchanged — `revise` is not narrowed, and the two routes are not mutually exclusive. *(completed: verified unchanged by diff read-through)*
- [x] Leave the `over_bar_no_reason` paragraph's "or revise the bar" wording consistent with the
      new option if it reads as naming the only route; do not otherwise reshape that paragraph. *(completed: paragraph reads as a remedy list, not an exclusive-route claim, so left unchanged)*
- [x] Introduce no `slice_bar` key, no percentile or measurement language, no forge invocation, no
      task-number reference, and no record-versioning language. *(completed: verified via diff grep)*

**Timing**: 0.7 hours

**Depends on**: 1

**Verification Tier**: prose

**Tier Justification**: `suite_selection_select` returns `__FULL_SWEEP__` for
`agent-system/extensions/core/commands/slice.md` (no suite maps to it), so the covering check is
plan-format.md sub-case (b)'s gate subset
`bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`,
run alongside the `prose` row's diff read-through.

**Scope Hypothesis**: exactly three surfaces in `commands/slice.md` enumerate or dispatch on the
STEP 4 choice set — the printed table footer line, the `AskUserQuestion` options array, and the
**Response handling** bullet list. Confirm at implementation time with
`grep -n '"approve"\|approve /' agent-system/extensions/core/commands/slice.md` that no fourth
enumeration exists; if one does, update it in this same phase rather than deferring it.

**Files to modify**:
- `agent-system/extensions/core/commands/slice.md` - STEP 4: fourth options-array entry, new
  response-handling bullet, updated printed table footer.

**Verification**:
- `grep -n "adjust bar" agent-system/extensions/core/commands/slice.md` shows exactly the three
  expected surfaces (footer line, options array, response-handling bullet).
- The options array still parses as valid JSON when extracted, with `multiSelect: false` and four
  option objects in the order `approve`, `adjust bar`, `revise`, `cancel`.
- The `adjust bar` bullet names `check`, names `chosen at prompt`, and states that nothing is
  written.
- `grep -c "slice_bar\|percentile\|forge" agent-system/extensions/core/commands/slice.md` shows no
  new occurrence relative to the pre-change file.
- Diff read-through confirms `revise`'s example list is unchanged and every hunk lies inside
  STEP 4.
- Gate subset per the Tier Justification above runs clean.

---

### Phase 3: Redeploy and verify end to end [COMPLETED]

**Goal**: The deployed `.claude/commands/slice.md` carries both edits, the command suite is green
against the source store, and the doc/task-reference gate subset passes against a freshly
deployed tree.

**Tasks**:
- [x] Re-run the command suite directly against the source store, bypassing
      `verify-touched.sh`'s deployed-mirror resolution entirely:
      `bash agent-system/extensions/core/scripts/tests/test-slice-series.sh`. *(completed: 45 passed, 0 failed)*
- [x] Redeploy using the bounded-wait idiom (`context/patterns/external-process-wait.md` Rule 1):
      `timeout 540 bash .claude/scripts/deploy-headless.sh`, with the Bash tool timeout set to
      600000. *(completed: exit 0, RESULT=landed_verify_clean)*
- [x] Confirm the deployed copy actually carries the change — the deploy is not trusted on sight:
      `grep -c unmeasured .claude/commands/slice.md` returns 0, and
      `grep -n "adjust bar" .claude/commands/slice.md` shows the inserted option, handler, and
      footer. *(completed)*
- [x] Run the scoped touched-path check, which is this phase's own in-dispatch obligation under
      `/orchestrate`:
      `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`.
      `TARGET` must be the repository root (the directory holding `.claude-extensions.json`) and
      never `<source_dir>`, which has no `.claude/` subdirectory and would make gate 0 exit 2
      before gate selection is consulted. *(completed: both gates ran, not SKIPped, clean)*
- [x] Record in the phase's verification notes that the **complete** gate set is deferred to the
      orchestration close (`context/contracts/batch-gate-stage.md`) and was not independently run
      here. *(completed: recorded in progress/phase-3-progress.json verification_notes)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Scope Hypothesis**: the command suite's pre-change baseline is `45 passed, 0 failed`, carried
from the research phase. Confirm it at implementation time by the live run itself; a different
total with `0 failed` is acceptable and should be noted rather than treated as a regression, and
any non-zero failure count blocks the phase. Likewise, gates 3 and 4 are hypothesised to be
doc-lint and task-reference lint respectively — re-read `verify-deploy.sh`'s own gate labels in
the run output rather than trusting the numbering.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree; this
  phase claims that whole-tree regeneration explicitly so a concurrent task with otherwise
  disjoint scope is serialized against it.

**Verification**:
- `test-slice-series.sh` reports `45 passed, 0 failed`. The 45 figure is the research phase's
  hypothesis, not a fact: a different total that is still `0 failed` is acceptable and should be
  noted; any non-zero failure count blocks the phase.
- `deploy-headless.sh` exits 0 within the 540-second bound.
- The two deployed-copy greps above confirm the redeploy propagated both edits.
- `verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>` reports both gates as run (not
  SKIPped — a selection in which every gate SKIPs reaches the zero-check-under-filter condition
  and attests to nothing) and clean.
- The complete gate set is explicitly deferred to the orchestration close, per the directive
  above — this phase does not invoke the full battery itself.

## Testing & Validation

- [x] `unmeasured` appears nowhere in the source-store or deployed `commands/slice.md`. *(completed)*
- [x] STEP 3 is still a print with no `AskUserQuestion`, and still names `declared` and `measured`
      as schema-accepted values this command never produces. *(completed)*
- [x] STEP 4's options array holds four options in the order `approve`, `adjust bar`, `revise`,
      `cancel`, with `multiSelect: false`. *(completed)*
- [x] The printed table footer and the options array enumerate the same four choices. *(completed)*
- [x] The `adjust bar` handler names `check`, records `chosen at prompt`, loops to the top of
      STEP 4, and writes nothing. *(completed)*
- [x] `revise`'s free-text examples, including its bar example, are unchanged. *(completed)*
- [x] `bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` reports 0 failures. *(completed: 45 passed, 0 failed)*
- [x] `verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>` is clean post-redeploy. *(completed)*
- [x] No `slice_bar` key, no percentile measurement, and no forge invocation anywhere. *(completed)*
- [x] No task-number reference and no record-versioning language in any file landing under
      `agent-system/**`. *(completed)*

## Artifacts & Outputs

- `agent-system/extensions/core/commands/slice.md` - STEP 3 label and STEP 4 proposal prompt.
- The regenerated deployed `.claude/` tree (a disposable deploy artifact, never a hand-edit
  target), carrying the updated `commands/slice.md`.
- `specs/705_slice_size_signoff_at_proposal_prompt/summaries/01_*-summary.md` at completion.

## Rollback/Contingency

The change is a single tracked prose file plus a regenerable deploy tree, so rollback is cheap:

1. Take the sanctioned snapshot first — `bash .claude/scripts/git-snapshot.sh 705` (task number
   explicit) — which is the rollback-path invocation and the only form permitted here; an ordinary
   defensive checkpoint before risky work would use `--no-revert` instead.
2. Restore `agent-system/extensions/core/commands/slice.md` from the last commit.
3. Redeploy with the same bounded-wait idiom so the deployed tree matches the restored source.

If the redeploy itself fails mid-run, the source-store edit is already committed and the deployed
tree is regenerable: re-run `deploy-headless.sh` rather than hand-editing anything under
`.claude/**`, which the next regeneration would silently wipe.
