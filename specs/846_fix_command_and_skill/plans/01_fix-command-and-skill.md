# Implementation Plan: Task #846

- **Task**: 846 - Create a `/fix` command and the `skill-fix` skill it runs
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: None
- **Research Inputs**: specs/846_fix_command_and_skill/reports/01_fix_command_and_skill_research.md
- **Artifacts**: plans/01_fix-command-and-skill.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Add a `/fix` command and the direct-execution `skill-fix` skill it runs: gather a run's still-open
items from durable state, sort each into fix-now / task / already-covered / no-action, execute and
commit the direct fixes, file the rest through `/task`'s own creation path, and report. Three
phases, each separated by a real ordering edge: author the two new source-store files (plus the
`/fix-it` back-pointer), then register them, then redeploy and verify. Registration cannot be
verified before its referents exist (`check-extension-docs.sh` flags manifest entries pointing at
nonexistent files), and the redeploy cannot run before registration lands.

### Research Integration

The plan implements the research report's Recommendations 1-3 and Decisions (i)-(iv) as written --
read `reports/01_fix_command_and_skill_research.md` for the full procedure text, the four settled
questions, and the `tags.disposed_entry_ids` convention rather than this plan's condensed
restatement.

### Premise Re-Validation (Carried-Figure Discipline)

Checked against live state at plan time, not inherited from the dispatch prose: `commands/fix.md`
and `skills/skill-fix/` do not exist; `commands/fix-it.md` and `skills/skill-fix-it/SKILL.md` do;
`conclusion-stage.md:21` still reads "Only channel (a) executes anything" with (b)/(c) appended to
`specs/events.jsonl`; every script the procedure names exists in the source store;
`.extensions.core.source_dir` resolves inside this repository, so the task is correctly sited here.
The description's claims are unchanged.

**One correction to the research's Recommendation 3**: `commands/README.md` carries no per-command
rows, so no row is required there -- but the **extension** `README.md` does, and
`check-extension-docs.sh` fails on "commands listed in manifest but not mentioned in README.md".
That file is a required Phase 2 target the research did not name.

## Goals & Non-Goals

**Goals**: a `/fix` command and `skill-fix` skill that work from a fresh session off durable state
alone; every RULE the description lists carried explicitly in the skill body; registration complete
enough that `verify-deploy.sh` passes after the redeploy.

**Non-Goals**: running `/fix` automatically at the end of `/orchestrate`; any change to what the
conclusion stage records or to channel (a)'s own gate; editing `issue-record.sh`,
`orchestrate-conclusion-aggregate.sh`, `conclusion-promotion-candidates.sh`, or
`context/formats/issue-log.md` (sibling territory this cycle).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `index-entries.json` is in a concurrent sibling's declared `file_scope`; a whole-file jq rewrite would reflow its formatting and could stomp a sibling's `line_count` update | M | M | Declare it honestly so admission serializes rather than excludes; re-read immediately before editing; targeted `Edit` on the three `load_when.commands` arrays only, never a jq whole-file rewrite |
| `merge-sources/claudemd.md` is near its byte ceiling | M | L | Measure both at HEAD before editing; two short table rows are the whole addition |
| A gate-touching fix weakens the check to make it pass | H | L | The skill body carries the rule plus the requirement of a case showing the real defect still caught |
| `verify-touched.sh` resolves against the deployed tree, so it proves nothing about a not-yet-redeployed source-store edit | M | H | Phases 1 and 2 discharge their own suites by running the **source-store** `run-all.sh` copy directly; the deployed-vs-source drift gate is deferred by name to Phase 3 |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

### Phase 1: Author the `/fix` command and `skill-fix` skill [COMPLETED]

**Goal**: The two new source-store files exist with their full procedure and rules, and `/fix-it`
names `/fix` in its own description.

**Tasks**:
- [x] Write `commands/fix.md` as a thin delegator mirroring `commands/fix-it.md`'s shape:
      `allowed-tools: Skill`, an `argument-hint` for the optional free-text narrowing filter, and a
      description naming `/fix-it` explicitly ("disposes of a run's open issues; see `/fix-it` to
      scan source FIX:/NOTE:/TODO:/QUESTION: comment tags instead"). *(completed)*
- [x] Write `skills/skill-fix/SKILL.md` with `allowed-tools: Bash, Grep, Read, Write, Edit,
      AskUserQuestion, Agent` (the `skill-telemetry` template) and the five-step GATHER / SORT /
      FIX-VERIFY-COMMIT / CREATE / REPORT procedure exactly as the research report's Recommendation 2
      specifies it. Two points easy to get wrong: `$ARGUMENTS` narrows the gathered set by substring
      over `class`/`what_happened` and is never a separate discovery path; and CREATE computes
      `backlog_audit` via `audit-task-proposals.sh` + `backlog-prompt-filter.sh`, then enters
      `commands/task.md`'s own procedure through its pre-set-`backlog_audit` escape valve so the
      landing-target gate still runs -- never `meta-builder-agent`, whose hardcoded
      `task_type: "meta"` would mis-type every non-meta follow-up. *(completed)*
- [x] Carry all seven RULES THE SKILL MUST CARRY from the task description into the skill body,
      each as its own stated rule (they are not restated here -- read them from the task record). *(completed)*
- [x] Document the `tags.disposed_entry_ids` closing-entry convention in the skill body (append a new
      `issue-record.sh` entry with `--resolution fixed_inline` citing the original `entry_id`, and
      have GATHER filter on it so repeated runs are idempotent) -- this lives in the skill alone,
      since `issue-record.sh`, `orchestrate-conclusion-aggregate.sh` and `context/formats/issue-log.md`
      are sibling territory this cycle. *(completed)*
- [x] Add a one-line pointer to `/fix` in `commands/fix-it.md`'s own description. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/commands/fix.md agent-system/extensions/core/skills/skill-fix/SKILL.md agent-system/extensions/core/commands/fix-it.md` is the narrow covering check for this markdown-only edit set (selector run once over the whole set at plan time returns real suite basenames, not a sentinel-only output).

**Scope Hypothesis**: the skill body is expected to land at roughly 300-450 lines and the command
file under 40 -- a hypothesis, not a measurement. Confirm at HEAD; if the skill body would exceed
the H8 phase-sizing bound it is a signal the procedure is carrying content that belongs in a
referenced context file, not grounds to split this phase.

**Files to modify**:
- `agent-system/extensions/core/commands/fix.md` - new thin delegating command
- `agent-system/extensions/core/skills/skill-fix/SKILL.md` - new direct-execution skill procedure
- `agent-system/extensions/core/commands/fix-it.md` - add the back-pointer to `/fix`

**Verification**:
- Both new files exist and are non-empty; `commands/fix.md` and `commands/fix-it.md` each name the
  other.
- **True-read mechanism (pre-redeploy)**: discharge this phase's suites by running the
  **source-store** copy directly --
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <suites verify-touched.sh resolves for these paths>`
  -- because `verify-touched.sh` resolves against the deployed `.claude/` mirror first and would
  prove nothing about a source-store edit that has not yet been redeployed.
- The deployed-vs-source drift gate is **not** claimed clean here; it is deferred by name to
  Phase 3's redeploy.

---

### Phase 2: Register the command and skill [COMPLETED]

**Goal**: `/fix` and `skill-fix` are declared everywhere the command conventions and the
`check-extension-docs.sh` gate require.

**Tasks**:
- [x] Add `"fix.md"` to `manifest.json`'s `provides.commands` and `"skill-fix"` to
      `provides.skills`. *(completed)*
- [x] Add a `/fix` row to the extension `README.md`'s Command Reference table, adjacent to
      `/fix-it` and cross-referencing it, and update the two directory-tree listings in the same
      file that enumerate command files and skill directories. This file is **gate-required**:
      `check-extension-docs.sh` fails on a manifest command not mentioned in `README.md`. *(completed)*
- [x] Add a `/fix` row to `merge-sources/claudemd.md`'s Command Reference table (next to `/fix-it`,
      each naming the other) and a `skill-fix | (direct execution)` row to its Skill-to-Agent
      Mapping table. *(completed)*
- [x] Add `"/fix"` to `load_when.commands` on three existing `index-entries.json` entries:
      `formats/issue-log.md` (currently empty), `standards/interactive-selection.md`, and
      `standards/task-creation-standard.md`. Use a targeted `Edit` on each array -- never a jq
      whole-file rewrite, which reflows every unrelated record and risks stomping a concurrent
      sibling's `line_count` update to the `formats/issue-log.md` entry. *(deviation: altered — this
      edit was made but landed via sibling task 854's own commit 68bba2391 to this same
      shared-file_scope path before this task's own Phase 2 commit point; content verified
      byte-identical and correct at HEAD, so it was not re-applied)*
- [x] Touch `README.md` at or after `manifest.json` so the gate's README-older-than-manifest drift
      warning does not fire. *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/manifest.json agent-system/extensions/core/README.md agent-system/extensions/core/merge-sources/claudemd.md agent-system/extensions/core/index-entries.json` is the narrow covering check for this registration-metadata edit set (selector run once over the whole set at plan time returns real suite basenames, not a sentinel-only output).

**Scope Hypothesis**: at plan time `provides.commands` held 15 entries and `provides.skills` 13,
`merge-sources/claudemd.md` measured 17,022 B against the 19,950 B ceiling declared in
`context/config/claudemd-size-budget.json` (~2.9 KB headroom, ample for two table rows), and the
`README.md` Command Reference table sat around line 38. All four are hypotheses to re-measure at
HEAD before editing. Adding rows is a growth, not a cut, so the budget file's own `measured_bytes`
needs no re-derivation; only the ceiling must not be exceeded.

**Files to modify**:
- `agent-system/extensions/core/manifest.json` - register the command and skill
- `agent-system/extensions/core/README.md` - Command Reference row + directory-tree listings (gate-required)
- `agent-system/extensions/core/merge-sources/claudemd.md` - Command Reference + Skill-to-Agent Mapping rows
- `agent-system/extensions/core/index-entries.json` - `/fix` added to three `load_when.commands` arrays

**Verification**:
- `jq` confirms both manifest entries present; `grep` confirms the `/fix` row in `README.md` and both
  rows in `merge-sources/claudemd.md`; `jq` confirms `/fix` on exactly the three intended index
  entries and no other record's formatting changed (`git diff` hunk count).
- `merge-sources/claudemd.md` still under its declared ceiling (`wc -c`).
- **True-read mechanism (pre-redeploy)**: same as Phase 1 -- run the source-store
  `run-all.sh --only <resolved suites>` directly rather than `verify-touched.sh`'s deployed-mirror
  pass.
- The deployed-vs-source drift gate is deferred by name to Phase 3.

---

### Phase 3: Redeploy and verify [COMPLETED]

**Goal**: The deployed `.claude/` tree carries `/fix` and `skill-fix`, and the full gate battery is
green.

**Tasks**:
- [x] Redeploy via `bash .claude/scripts/deploy-headless.sh`, regenerating the whole deployed tree
      including the two coupled generated surfaces this plan's earlier phases moved inputs for:
      `.claude/CLAUDE.md` (from `merge-sources/claudemd.md`) and `.claude/context/index.json` (from
      `index-entries.json`). Both are regenerated by this step, which is why the redeploy lives in
      this same plan rather than a later reconciliation -- the drift gate is commit-blocking.
      *(completed: first run surfaced Gate 20 eager-load-over-baseline from this task's own
      claudemd.md growth; trimmed + baseline move applied; second run PASS 43/43)*
- [x] Confirm `/fix` and `skill-fix` are present in the deployed tree and that `/fix-it` still is. *(completed)*
- [x] Commit the deploy result by explicit path. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Scope Hypothesis**: `verify-deploy.sh`'s battery is assumed green at this task's starting commit
but was **not** measured at plan time (light tier). Measure it at HEAD before the redeploy; if it is
not green there, report Phase 3's result baseline-relative (per-check, against that measured
starting state) rather than as an absolute clean pass, and do not attribute a pre-existing red gate
to this task's edits.

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration claim (the deploy script regenerates the entire deployed tree)

**Verification**:
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  over this task's declared paths plus an explicit deferral of the complete gate set to the
  orchestration close -- never an independent full-battery invocation as this phase's own
  criterion. Note that `deploy-headless.sh`'s own pipeline runs the complete `verify-deploy.sh`
  battery as an unavoidable side effect of the required redeploy step itself; that is not a second
  independent sweep.
- The deployed-vs-source drift gate, deferred by name from Phases 1 and 2, is discharged here.
- Outside `/orchestrate` (a standalone run), run the complete gate set directly:
  `bash .claude/scripts/verify-deploy.sh`.

## Testing & Validation

- [ ] `/fix` run after a batch that left at least one directly fixable item and one needing research
      fixes and commits the first with its verification shown, and creates the second as a task.
- [ ] An item an open task already covers is sorted `already_covered` and produces no duplicate.
- [ ] A run with nothing open reports that and changes nothing.
- [ ] A second `/fix` run over the same evidence re-proposes nothing already disposed of (the
      `tags.disposed_entry_ids` filter).
- [ ] `verify-deploy.sh` passes after the redeploy (baseline-relative if the measured starting state
      was not green).

## Artifacts & Outputs

- `agent-system/extensions/core/commands/fix.md`
- `agent-system/extensions/core/skills/skill-fix/SKILL.md`
- Registration edits in `manifest.json`, `README.md`, `merge-sources/claudemd.md`, `index-entries.json`
- Regenerated deployed tree (`.claude/CLAUDE.md`, `.claude/context/index.json`, `.claude/commands/fix.md`,
  `.claude/skills/skill-fix/SKILL.md`)

## Rollback/Contingency

Each phase commits separately by explicit path, so reverting is per-phase; Phases 1-2 are pure
additions plus three small array edits. Phase 3's redeploy is idempotent -- re-running
`deploy-headless.sh` after a revert regenerates the tree from whatever the source store then holds.
No destructive operation is part of any phase.
