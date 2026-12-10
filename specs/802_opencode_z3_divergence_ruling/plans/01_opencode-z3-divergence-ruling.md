# Implementation Plan: Task #802

- **Task**: 802 - Rule on the diverged .opencode/extensions/z3 copy and land the ruling as either its removal or its coverage
- **Status**: [IMPLEMENTING]
- **Effort**: 1.25 hours
- **Dependencies**: None
- **Research Inputs**: specs/802_opencode_z3_divergence_ruling/reports/01_opencode-z3-divergence-ruling.md
- **Artifacts**: plans/01_opencode-z3-divergence-ruling.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Land the ruling on `.opencode/extensions/z3` as a scoped deletion of that one directory, per this
task's recorded `.decisions.json` answer. The frozen-tree policy in `.opencode/README.md` carries
a blanket "Nothing is deleted" default, so the deletion is preceded by recording a narrow,
present-tense carve-out in that same policy section: a directory under `.opencode/extensions/`
whose name corresponds to no extension directory in `agent-system/extensions/` is the one case
where removal is sanctioned. Done when the directory is gone from git, the carve-out and the
sibling scope-out are recorded in the policy, and the two dangling links into the deleted
directory are pruned.

### Research Integration

The research report settled three of this task's four forcing questions and they are not
re-opened here: the OpenCode agent-system mirror is not a live deploy target (`Status: Frozen`,
corroborated in `validate-wiring.sh`'s own skip branch); none of the differing files carries a
salvageable improvement (every difference is explained by the source store's schema evolution
past the copy's last touch); and no live writer or gate reaches the path. Its sibling census --
every one of the 14 shared-name `.opencode/extensions/` directories diverges, and
`.opencode/extensions/memory` is fully orphaned -- grounds the sibling scope-out.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context supplied to this dispatch.

## Goals & Non-Goals

**Goals**: delete `.opencode/extensions/z3` from git, reversibly via history; record the ruling,
its grounds, and the narrow deletion carve-out in `.opencode/README.md`'s frozen-status section;
prune the two dangling markdown links into the deleted directory; record the sibling scope-out
and the disposition of salvaged content (none).

**Non-Goals**: regeneration from `agent-system/extensions/solver` or adding `.opencode/` to a
gate's `input_corpus` (both reverse the frozen policy's own "not generated" default for one
directory while 13 equally-stale siblings stay uncovered); deleting, auditing, or ruling on any
sibling, including the orphaned `memory` copy; pruning the illustrative `z3` mentions elsewhere
in the frozen tree (script usage examples, routing rows, docs tables, the readme template --
tolerated drift under the policy's own "Not maintained" / "Drift-expected" defaults, not broken
links); creating the follow-up task for the remaining siblings.

## Decisions

- **The decided route discharges its recorded obligation.** The obligation on this task's
  `.decisions.json` answer is to close the forcing function without silently overriding the
  frozen-tree policy for every sibling and without starting an un-systemic regeneration
  exception. Scoped deletion plus a narrowly-conditioned carve-out written into the policy
  section itself discharges both: the override is not silent, and the blanket default stands for
  every directory whose name still corresponds to a live extension. No new `user_decision` is
  raised.
- The carve-out is a present-tense test ("a directory whose name corresponds to no extension
  directory in `agent-system/extensions/`"), checkable later without reference to what the tree
  used to hold. Two files hold real dangling links; every other `z3` mention in the frozen tree
  is illustrative prose or a routing row and is left alone.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Record the ruling and the narrow deletion carve-out [COMPLETED]

**Goal**: The frozen-status policy sanctions this one deletion and scopes siblings out, and the
two README files that link into the directory stop doing so.

**Tasks**:
- [x] Re-read both files immediately before editing (a sibling task is dispatched this same cycle). *(completed)*
- [x] In `.opencode/README.md`'s `## Status: Frozen` section, amend the "Nothing is deleted"
      bullet with the carve-out: a directory under `extensions/` whose name corresponds to no
      extension directory in `agent-system/extensions/` may be removed, because no live identity
      claims that name; every other directory stays. Record in the same place that the carve-out
      is applied to exactly one directory and that the remaining siblings are out of its scope.
      *(completed)*
- [x] Write that text in the present tense. Do NOT use "no longer", "previously", "formerly", or
      any other phrasing relative to an unstated past, and do NOT cite a task number -- cite
      `agent-system/extensions/solver` and the `## Status: Frozen` heading as the durable anchors.
      The `specs/**` exemption in both deliverable rules does not reach `.opencode/**`. *(completed)*
- [x] Remove the `| **z3** | Z3 theorem prover | [README](extensions/z3/...) |` table row from
      `.opencode/README.md`, and drop `z3` from its prose extension list and its parenthetical
      extension-context note, so the file carrying the ruling does not advertise the directory.
      *(completed: also updated the "11 language/domain-specific extensions" count to 10 for
      consistency with the removed row)*
- [x] Remove the `- [z3/](z3/README.md)` entry from `.opencode/extensions/README.md`. *(completed)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: prose

**Scope Hypothesis**: `.opencode/README.md` holds three `z3` mentions (an extension-list prose
line, an extension-table row, and a parenthetical extension-context note) and
`.opencode/extensions/README.md` holds one (a directory-list entry) -- four edit sites across two
files, the table row and the list entry being the only two that link into the directory. Confirm
with `git grep -n "z3" -- .opencode/README.md .opencode/extensions/README.md` at HEAD before
editing; if the live counts differ, edit what is actually there and note the difference.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh .opencode/README.md .opencode/extensions/README.md`
covers this phase -- one selector run over both declared paths maps them to 21 real suites (every
declared path mapped), and the edits are confined to markdown prose, a table row, and a list
entry with no executable surface.

**Files to modify**:
- `.opencode/README.md` - carve-out recorded in the frozen-status section; z3 extension-table row, prose list mention, and parenthetical note removed
- `.opencode/extensions/README.md` - z3 directory-list entry removed

**Verification**:
- `git grep -n "extensions/z3" -- .opencode/README.md .opencode/extensions/README.md` returns
  nothing.
- `bash .claude/scripts/verify-touched.sh .opencode/README.md .opencode/extensions/README.md`
  passes.
- Diff read-through confirms every changed hunk lies in markdown prose, a table row, or a list
  entry, and that no hunk introduces a task-number citation or past-relative phrasing.

---

### Phase 2: Delete `.opencode/extensions/z3` and close the ruling [COMPLETED]

**Goal**: The directory is gone from git with the ruling's grounds in the commit message, and no
dangling reference into it survives anywhere in the repository.

**Tasks**:
- [x] Confirm the tracked file set with `git ls-files .opencode/extensions/z3` immediately before
      deleting; if it is not the 14 paths declared below, delete what is actually tracked and
      record the difference. *(completed: matched the 14 declared paths exactly)*
- [x] Delete the directory with `git rm -r .opencode/extensions/z3` (this stages the removal
      directly -- do not reach for a directory-pathspec `git add` afterward). *(completed)*
- [x] Run `git grep -n "extensions/z3"` repo-wide. If it reports a dangling link outside the two
      files Phase 1 already handled, stop and report it rather than editing an undeclared path.
      *(completed: every remaining repo-wide hit is inside specs/** (archived task records,
      exempt) or a pre-existing install/uninstall-extension.sh usage-example comment naming
      `.claude/extensions/z3`, not `.opencode/`; no dangling link survives)*
- [x] Commit with `task 802: delete the diverged .opencode/extensions/z3 copy`, and state in the
      body: the directory's name corresponds to no extension directory in
      `agent-system/extensions/`; nothing in the copy was salvaged, because every difference from
      the source store is explained by the source store's own schema evolution past the copy's
      last touch; and the remaining `.opencode/extensions/` siblings are explicitly out of scope.
      *(completed)*
- [x] In the task summary artifact, record the ruling, the nothing-salvaged disposition, the
      sibling scope-out, and the research report's sibling census as the starting point for a
      separate follow-up task. *(completed)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: the directory holds exactly 14 git-tracked files, listed below, and all 14
are deleted. Confirm with `git ls-files .opencode/extensions/z3 | wc -l` at HEAD before deleting.

**Files to modify**:
- `.opencode/extensions/z3/EXTENSION.md`
- `.opencode/extensions/z3/README.md`
- `.opencode/extensions/z3/agents/z3-implementation-agent.md`
- `.opencode/extensions/z3/agents/z3-research-agent.md`
- `.opencode/extensions/z3/context/project/z3/README.md`
- `.opencode/extensions/z3/context/project/z3/domain/smt-patterns.md`
- `.opencode/extensions/z3/context/project/z3/domain/z3-api.md`
- `.opencode/extensions/z3/context/project/z3/patterns/bitvector-operations.md`
- `.opencode/extensions/z3/context/project/z3/patterns/constraint-generation.md`
- `.opencode/extensions/z3/index-entries.json`
- `.opencode/extensions/z3/manifest.json`
- `.opencode/extensions/z3/opencode-agents.json`
- `.opencode/extensions/z3/skills/skill-z3-implementation/SKILL.md`
- `.opencode/extensions/z3/skills/skill-z3-research/SKILL.md`

**Verification**:
- `git ls-files .opencode/extensions/z3` returns nothing and the directory is absent from disk.
  Confirmed clean.
- `git grep -n "extensions/z3"` reports no dangling link into the deleted directory. Confirmed:
  every remaining repo-wide hit lies under `specs/**` (archived task records, exempt) or in a
  pre-existing `install-extension.sh`/`uninstall-extension.sh` usage-example comment naming
  `.claude/extensions/z3` (a different, illustrative path, untouched by this task).
- Scoped touched-path check over this phase's own deleted paths
  (`bash .claude/scripts/verify-touched.sh --task-dir ... <the 14 paths>`), with the complete gate set
  (`bash .claude/scripts/verify-deploy.sh`) deferred by name to the orchestration close rather
  than invoked independently as this phase's own criterion. Ran per the dispatch's Batch Gate
  Deferral directive: 83 mapped suites (1 expected failure, `test-gate-cache-equivalence.sh`,
  same baseline as Phase 1) plus 102 OWED-fallback suites (0 failed) all green or baseline. One
  NEW failure, `test-verify-deploy-context-budget.sh`, surfaced -- its findings are exclusively
  gate3 deployed-vs-source drift on `agent-system/extensions/solver/**` and an
  `index-entries.json` line-count mismatch for `project/solver/domain/cloud-offload.md`, both
  inside sibling task 800's declared, concurrently uncommitted file_scope at the time of this
  run (confirmed via `git status`). No finding touches `.opencode/**` or any path this phase
  declared; recorded as a sibling in-flight artifact via `issue-record.sh`, not a regression
  from this deletion. The complete gate set stays deferred to the once-per-batch close.

## Testing & Validation

- [ ] Both phases' own **Verification** blocks pass as written.
- [ ] No edit under `.opencode/**` cites a task number or uses past-relative phrasing.
- [ ] The complete gate set is discharged once at the orchestration close.

## Artifacts & Outputs

- `.opencode/README.md` - frozen-status carve-out recorded; z3 references removed.
- `.opencode/extensions/README.md` - z3 directory-list entry removed.
- Deletion of the 14 files under `.opencode/extensions/z3`.
- `specs/802_opencode_z3_divergence_ruling/summaries/01_opencode-z3-divergence-ruling-summary.md`
  recording the ruling, the nothing-salvaged disposition, and the sibling scope-out.

## Rollback/Contingency

Both phases are single commits on tracked files, so rollback is `git revert` of the phase commit
-- no snapshot is needed and none should be taken as a precaution. The deleted content stays
retrievable from history at the deletion commit's parent. If Phase 2's repo-wide grep turns up a
dangling reference in a file neither phase declares, report it rather than widening this task's
edit set.
