# Implementation Plan: Task #474

- **Task**: 474 - Repair the broken relative links in agent-frontmatter-standard.md
- **Status**: [IMPLEMENTING]
- **Effort**: 1.25 hours
- **Dependencies**: 431 (satisfied -- see Ownership Resolution below)
- **Research Inputs**: None (no research artifact; Stage 1.5 assessment found the description plus direct codebase reads sufficient -- every required outcome was re-derived during planning, recorded below)
- **Artifacts**: plans/01_repair-agent-frontmatter-links.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting Commit**: ad89e46fb1330a3e7b12bd3f170f545fc7991158

## Overview

Three markdown links in the core docs standard `docs/reference/standards/agent-frontmatter-standard.md`
are written as repo-root-relative `.claude/...` paths inside markdown link syntax, so they fail to
resolve from the file's own directory. The repair rewrites each to a genuine directory-relative path
whose target was confirmed present in both the source store and the deployed tree. Phase 1 edits the
source store and re-verifies with the resolver; Phase 2 redeploys the whole tree and discharges the
deployed-vs-source drift gates that Phase 1 deliberately leaves divergent.

### Research Integration

No research artifact exists for this round. The four `--- REQUIRED OUTCOMES ---` the dispatch names
were all re-derived at plan time rather than deferred to implementation, because each was answerable
with targeted `Read`/`grep`/script invocations inside the planning budget. Findings:

**Outcome 1 -- broken-link set re-derived (the dispatch's line numbers were stale).** A resolver run
over every markdown inline link (`](...)`), resolving each from the file's own directory, reports
exactly three failures, identical in both trees:

| Link as written | Line | Resolves from file's dir? |
|---|---|---|
| `.claude/docs/guides/creating-agents.md` | 354 | no |
| `.claude/docs/templates/agent-template.md` | 355 | no |
| `.claude/context/patterns/context-discovery.md` | 356 | no |

The dispatch cited lines 352-354; the live file carries them at **354-356**, a two-line drift that
confirms the dispatch's own warning that the citation is a snapshot. The file's real path carries a
`docs/` prefix (`docs/reference/standards/...`) that the citation omitted. Source store and deployed
copy are currently byte-identical (`diff -q` clean), so the broken set is the same in both.

**Outcome 2 -- real targets confirmed, and BOTH documented traps are absent from this file.** All
three intended targets exist in both trees, and the directory-relative rewrites resolve cleanly from
`docs/reference/standards/`:

| Line | Current target | Repaired target |
|---|---|---|
| 354 | `.claude/docs/guides/creating-agents.md` | `../../guides/creating-agents.md` |
| 355 | `.claude/docs/templates/agent-template.md` | `../../templates/agent-template.md` |
| 356 | `.claude/context/patterns/context-discovery.md` | `../../../context/patterns/context-discovery.md` |

Trap (a), the `../README.md` ambiguity: this file contains **no `README` occurrence of any kind**, so
the per-occurrence verification the dispatch warns about has nothing to apply to here. Trap (b), the
deploy-only `CLAUDE.md` reference: the file's sole `CLAUDE.md` occurrence is at line 166, inside prose
(`...because \`@\`-imports do resolve automatically elsewhere (e.g. CLAUDE.md`) -- it is not markdown
link syntax and is not a link at all, so the permitted-deploy-artifact classification is likewise
not exercised. Neither trap gates this repair; both were checked rather than assumed.

**Outcome 3 -- the ownership conflict is cleared, factually.** The exclusion that blocked the earlier
audit came from record 431's declared `file_scope`, which does list
`agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md`. Record 431 is
now `[completed]` -- a terminal status -- and task 474 already carries `dependencies: [431]` in
`specs/state.json`, so the edge the dispatch asks about exists and is satisfied. A scan of every
active project's `file_scope` finds **no other open record claiming this file**: 474 itself is the
only non-terminal claimant. Decision: **edit directly under 474's own existing scope.** No new
dependency edge is needed (the edge is already present) and no hand-off to another record is
warranted (there is no open record to hand to). This was resolved against the live record set, as
outcome 3 requires, not against the 28-day-old description.

**Outcome 4 -- verification approach and measured baselines.** No persisted relative-link resolver
script exists in the repo (the audit used an ad-hoc one), so Phase 1 defines its own and the same
invocation serves as the repair's verification. Baselines measured at starting commit `ad89e46fb`:

- `verify-deploy.sh --only-gate 5,13 .` -> **PASS, 2 checks, 0 failures**. Gate 5 is declared->deployed
  parity and content-hash equality; gate 13 is the reverse deployed->declared orphan direction. These
  are the deployed-vs-source drift pair this change perturbs.
- `verify-touched.sh <the file>` -> **1 suite selected (`test-askuserquestion-rehome.sh`), 0 owed,
  0 no-suite-by-class, PASS**.

Because both are green at the starting commit, every phase criterion below is phrased **absolutely**;
no baseline-relative count or aggregator shape is required.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's context, and no `roadmap_flag` is set; no roadmap
phases are added.

## Goals & Non-Goals

**Goals**:
- Rewrite the three `.claude/...`-prefixed markdown link targets at lines 354-356 to directory-relative
  paths that resolve from the file's own directory, in the **source store only**.
- Redeploy the tree so the deployed mirror carries the repair and the drift gates return to green.
- Leave a verification record showing zero unexplained unresolved links across the whole file.

**Non-Goals**:
- Touching any other file in the core tree. 474's `file_scope` names exactly one source-store file;
  the only addition is the reserved `__WHOLE_TREE__` sentinel for the redeploy phase.
- Editing the prose `CLAUDE.md` mention at line 166, or any backticked path reference. Backticked
  refs (e.g. `` `.claude/agents/general-research-agent.md` `` at line 345) are prose illustrations in
  repo-root-relative form, not link syntax -- correct as written and out of scope.
- Converting other `.claude/...` prose paths in the file to relative form, or any other editorial
  improvement. This is a link repair.
- Narrating the change inside the file. `rules/no-record-versioning-in-deliverables.md` forbids
  "previously"/"no longer"/"used to"/"supersedes" framing in deliverables, and a link repair gives no
  reason to mention the old target at all.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Editing the deployed `.claude/**` copy instead of the source store; the edit silently vanishes at next regeneration | H | M | Phase 1 edits only under `agent-system/extensions/core/`; Phase 1's verification explicitly re-runs the resolver against the SOURCE path, and Phase 2's gate-5 pass is what proves the deployed copy matched by regeneration rather than by hand |
| Line numbers drift again between planning and implementation (a sibling, or any other writer) | M | L | Phase 1 anchors every edit on the exact link text, never on a line number; its Scope Hypothesis requires re-deriving the count before editing |
| `__WHOLE_TREE__` absent from 474's `file_scope`, so `git-commit-phase.sh`'s Containment Self-Check silently drops the redeploy's tree changes from the commit | M | M | Phase 2 runs `update-task-status.sh preflight ... --file-scope-add '__WHOLE_TREE__'` BEFORE the deploy, then commits scoped -- never a widened pathspec, never a re-run of `git-commit-phase.sh` for the dropped path |
| A concurrent sibling's in-flight edit misread as this task's own regression | M | M | Seven siblings are dispatched this cycle (588, 501, 513, 508, 631, 521, 525); none claims this file or any path this plan touches. Re-read before editing; on a foreign commit or foreign uncommitted modification, check `git log` and STOP and report rather than proceed |
| Redeploy regenerates the whole tree and perturbs a sibling's in-flight source-store edit | M | L | The deploy is source-store -> deploy-tree only; it does not write the source store. Phase 2 still runs it to `RESULT=landed_verify_clean` and treats any non-clean verify as a stop-and-report, not a retry |
| Record-versioning language creeping into the plan's own commit or the file | L | L | The repaired lines carry link text only, unchanged; `check-record-versioning.sh` is inside the Phase 2 battery |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

Phases within the same wave can execute in parallel.

### Phase 1: Repair the three link targets in the source store [COMPLETED]

**Goal**: The three `.claude/...`-prefixed markdown link targets resolve from the file's own
directory, edited in the source store, with a resolver run over the whole file showing zero
unexplained unresolved links.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md`
      immediately before editing (a sibling may have touched the tree since plan time). *(completed)*
- [x] Re-derive the broken-link set rather than trusting this plan's table: extract every markdown
      inline link target (`](...)`, excluding `http*`/`mailto:`, stripping any `#fragment`) and test
      each for existence relative to the file's own directory. Confirm the failing set is exactly the
      three links named below. If it differs, stop and reconcile before editing. *(completed: confirmed exactly the same 3 links, still at lines 354-356)*
- [x] Apply three `Edit` calls, each anchored on the full unique link text (not a line number):
      - `[Creating Agents Guide](.claude/docs/guides/creating-agents.md)`
        -> `[Creating Agents Guide](../../guides/creating-agents.md)`
      - `[Agent Template](.claude/docs/templates/agent-template.md)`
        -> `[Agent Template](../../templates/agent-template.md)`
      - `[Context Discovery Patterns](.claude/context/patterns/context-discovery.md)`
        -> `[Context Discovery Patterns](../../../context/patterns/context-discovery.md)` *(completed)*
- [x] Leave line 166's prose `CLAUDE.md` mention and every backticked path reference untouched; add
      no explanatory or historical note about the change anywhere in the file. *(completed)*
- [x] Re-run the resolver over the whole source-store file and record its output, classifying every
      remaining unresolved entry (expected: none; the two documented traps do not arise in this file). *(completed: zero unresolved)*
- [x] Confirm the edit is line-count-neutral (`wc -l` unchanged) and that the file has no `line_count`
      entry in `agent-system/extensions/core/index-entries.json` or the merged
      `.claude/context/index.json` -- both were confirmed absent at plan time, so no coupled generated
      surface needs regenerating in this phase. *(completed: 356 lines before and after, no line_count coupling)*
- [ ] Commit scoped to exactly this one source-store path.

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The specific covering check is the resolver re-run over the whole file (the
same approach that detected the three failures) plus `verify-touched.sh` scoped to this path, which
resolves 1 suite and 0 owed -- a single-file markdown link-target edit with no coupled generated
surface and no script behavior change has no blast radius beyond that path's own resolved suite.

**Scope Hypothesis**: Exactly three markdown links in this file fail to resolve from its own
directory, at lines 354-356, and all three targets exist under both trees. Measured at plan time
against commit `ad89e46fb`; the implementer confirms it by re-running the resolver before the first
`Edit`, and treats any divergence (a fourth failure, a target that has moved, a link already repaired
by another writer) as a reason to stop and reconcile rather than to proceed on this plan's table.

**Files to modify**:
- `agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md` - rewrite the
  three `.claude/...`-prefixed markdown link targets at lines 354-356 as directory-relative paths

**Verification**:
- The resolver over the whole file reports **zero** unresolved markdown link targets, with every
  remaining entry accounted for: no `README` reference exists in the file, and the sole `CLAUDE.md`
  occurrence (line 166) is prose rather than link syntax, so neither documented exclusion class is
  exercised and no deferred exclusion is carried.
- Each of the three repaired targets exists on disk relative to
  `agent-system/extensions/core/docs/reference/standards/`.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md`
  passes (1 suite selected, 0 owed, 0 failed) -- green at the starting commit, so an absolute pass is
  the criterion.
- `wc -l` on the file is unchanged from its pre-edit value.
- **Deferred by name to Phase 2**: `verify-deploy.sh` gate 5 (declared-vs-deployed parity and
  content-hash equality) and gate 13 (deployed-but-undeclared orphan detection). This phase edits the
  source store without redeploying, so it deliberately puts the source and deployed copies out of
  sync; those two gates are EXPECTED to be non-clean between the end of this phase and the redeploy in
  Phase 2, and are discharged there, not here. No absolute clean pass on either gate is claimed at
  this phase.

---

### Phase 2: Redeploy the tree and discharge the drift gates [COMPLETED]

**Goal**: The deployed tree carries the repair by regeneration, the deployed-vs-source drift gates
return to green, and the orchestration's remaining gate obligation is explicitly deferred to the
orchestration close.

**Tasks**:
- [x] Add the reserved `__WHOLE_TREE__` sentinel to 474's `file_scope` BEFORE deploying:
      `bash .claude/scripts/update-task-status.sh preflight 474 implement "$session_id" --file-scope-add '__WHOLE_TREE__'`.
      Without it, `git-commit-phase.sh`'s Containment Self-Check silently drops the regenerated tree
      from this phase's commit and deposits a `proposed_file_scope` into `.return-meta.json` instead.
      Use the sentinel, never a real wide path such as `agent-system/` (a real wide path trips
      `validate-state.sh` Check 8's coarse-declaration lint and loosens containment for every
      downstream consumer of this task's `file_scope`). *(completed)*
- [x] Redeploy with the bounded-wait idiom -- raise the Bash tool timeout to 600000 and run
      `timeout 540 bash agent-system/extensions/core/scripts/deploy-headless.sh` -- and confirm it
      reaches `RESULT=landed_verify_clean`. Any other RESULT is a stop-and-report, not a retry. *(completed: RESULT=landed_verify_clean)*
- [x] Re-run the resolver over the **deployed** copy at
      `.claude/docs/reference/standards/agent-frontmatter-standard.md` and confirm the same zero-
      unresolved result, proving the repair arrived by regeneration rather than by hand. *(completed: zero unresolved, matches source store)*
- [x] Discharge the two deferred drift gates:
      `bash agent-system/extensions/core/scripts/verify-deploy.sh --only-gate 5,13 .` *(completed: PASS, 2 checks, 0 failures)*
- [x] Run the scoped touched-path check over this phase's own declared path set in ONE invocation
      (not once per path): `bash agent-system/extensions/core/scripts/verify-touched.sh --task-dir
      /home/benjamin/.config/nvim/specs/474_repair_agent_frontmatter_standard_links --session
      "$session_id" agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md`. *(completed: PASS, 1 suite, 0 owed, 0 failed)*
- [ ] Commit scoped to this task's own hunks only -- an explicit file list, never `git add -A`, never
      a directory or glob pathspec. Seven siblings share this working tree; if a foreign commit or a
      foreign uncommitted modification appears, check `git log` to confirm it is not this task's own
      work, then STOP and report rather than proceeding.

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; the reserved
  slashless sentinel is declared so `orchestrate-batch-admit.sh`'s `whole_tree_claim` dimension can
  serialize this task against any other task that would regenerate the same deployed tree
- `agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md` - no further
  content change in this phase; carried in the declared set because the deploy republishes it

**Verification**:
- `deploy-headless.sh` reached `RESULT=landed_verify_clean`.
- `verify-deploy.sh --only-gate 5,13 .` **PASSes with 2 checks and 0 failures** -- an absolute
  criterion, valid because both gates were measured green at starting commit `ad89e46fb`. This
  discharges the drift gates Phase 1 deferred by name.
- The resolver over the deployed copy reports zero unresolved markdown link targets, matching the
  source-store result.
- The scoped `verify-touched.sh` pass over this phase's declared path set passes with 0 NEW failures
  and 0 owed.
- **Remaining gate obligation deferred to the orchestration close**: this dispatch runs under
  `/orchestrate`, so the complete gate battery is owed once per orchestration invocation and is
  discharged at the orchestration close (Move 4), not re-invoked independently as this phase's own
  criterion. The scoped touched-path check plus the two named drift gates above are this phase's own
  in-dispatch obligation.

## Testing & Validation

- [ ] Resolver over the source-store file: zero unresolved markdown link targets, every remaining
      entry classified (no `README` reference present; line 166's `CLAUDE.md` is prose, not a link).
- [ ] Resolver over the deployed copy: same zero-unresolved result, reached by regeneration.
- [ ] All three repaired targets exist on disk relative to the file's own directory.
- [ ] `verify-deploy.sh --only-gate 5,13 .`: PASS, 2 checks, 0 failures.
- [ ] `verify-touched.sh` scoped to the touched path set: 0 failed, 0 NEW, 0 owed.
- [ ] `deploy-headless.sh`: `RESULT=landed_verify_clean`.
- [ ] No record-versioning language introduced into the file (no "previously", "no longer",
      "used to", "supersedes", or any narration of the old link targets).
- [ ] File line count unchanged; no coupled generated `line_count` surface exists for this file, so
      none needed regenerating.

## Artifacts & Outputs

- `agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md` with three
  repaired directory-relative link targets (source store).
- `.claude/docs/reference/standards/agent-frontmatter-standard.md` regenerated to match (deploy tree,
  a disposable artifact -- never hand-edited).
- Two scoped commits: one for the source-store repair, one for the redeploy.
- `specs/474_repair_agent_frontmatter_standard_links/summaries/01_*-summary.md` at completion.

## Rollback/Contingency

The change is three link targets in one markdown file, so rollback is a scoped revert of the Phase 1
commit followed by a redeploy to restore parity. If an ordinary defensive checkpoint is wanted before
the redeploy, use `bash .claude/scripts/git-snapshot.sh 474 --no-revert` -- durable without reverting
the working tree. Do **not** use the default reverting form: seven sibling tasks share this working
tree this cycle and a revert would discard their in-flight work.

If the redeploy does not reach `RESULT=landed_verify_clean`, do not retry blindly and do not hand-edit
the deployed copy to force parity. Stop, report the actual RESULT and the failing gate, and leave the
source-store repair committed -- it is independently correct and the deploy is a separate, recoverable
step.

If the re-derivation in Phase 1 finds a different broken set than this plan's table (a fourth failure,
a moved target, or a link another writer has already repaired), stop and reconcile rather than
applying the three edits as written; the Scope Hypothesis exists precisely to catch that.
