# Implementation Plan: Task #837

- **Task**: 837 - Diagnose and contain relative-path writes that reach the primary repository's root after a mid-script cd into a scratch directory
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/837_scratch_write_isolation_relative_path_after_cd/reports/01_scratch-write-isolation-cwd-reset.md
- **Artifacts**: plans/01_scratch-write-isolation-remedy.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting Commit**: c990461c2

## Overview

The research round reproduced the mechanism and overturned the dispatch's own framing of it: the
leak is NOT a same-Bash-call `cd`-then-relative-write interaction (that shape was tested and is
safe) but a cross-Bash-tool-call working-directory reset for dispatched agent threads. The chosen
remedy is therefore the documented recipe change alone, with the guard hook explicitly rejected on
measured grounds. This plan lands four things in two phases: a durable decision record naming the
chosen option and the rejected alternatives; a new source-store pattern file carrying the
reproduced mechanism and the rule; that file's context-index registration; and a point-of-use
pointer in the one surface that already tells an implementation agent to go write to a scratch
location. A redeploy phase then propagates the source-store edits into the deployed tree and
closes the deployed-vs-source parity gate.

### Research Integration

Four findings from the research report drive this plan's shape directly:

- **The mechanism is cross-call, not same-call.** Test H1 (`cd` plus relative writes in ONE Bash
  tool call) landed every write correctly and exclusively inside the scratch repository, with no
  leak at the primary repository root. Test H2 (`cd` in one call, bare relative write in a later,
  separate call) reproduced the defect exactly: `pwd` at the start of the later call reported the
  primary repository root, and the write landed there silently. What resolves the relative path is
  the dispatched agent's own starting working directory, not any earlier call's `cd`.
- **The guard-hook shape named in the dispatch's scope item 2 targets the wrong call shape** and
  would false-positive against routine, safe usage. This plan does not build it.
- **No stateless single-command PreToolUse hook can distinguish the dangerous call from an
  ordinary, intentional relative-path write**, because in isolation they are textually identical.
  A correctly-targeted hook would need new cross-call session state, disproportionate to the
  hazard once the recipe rule closes it at zero false-positive cost.
- **The governing fact is absent from this codebase's own source store.** It is stated only in
  harness-injected per-agent boilerplate, so the new pattern file is this repository's first
  durable statement of it.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context; no roadmap consultation was
performed and no roadmap phases are included.

## Premise Re-Validation

Every line the dispatch flagged under Carried-Figure Discipline was checked against the research
report and against live state at starting commit `c990461c2`. Results, stated explicitly
including where the description is confirmed unchanged:

| Flagged claim | Verdict | Evidence |
|---------------|---------|----------|
| Source store is `agent-system/extensions/core/**`, redeploy via `deploy-headless.sh` | **Confirmed unchanged** | `.claude-extensions.json` resolves `core` to `/home/benjamin/.config/nvim/agent-system/extensions/core`; that tree exists and holds `context/patterns/`, `index-entries.json`; `.claude/scripts/deploy-headless.sh` present |
| "One multi-line Bash call did `cd "$DEMO"` and then wrote several relative paths... The identical content ALSO landed in the primary repository's own root" | **SUPERSEDED on mechanism, not on damage** | The damage account stands as the historical incident record. The *attribution* to a single same-call shape is disproved by the report's Test H1, which reproduced exactly that shape as safe. The actual mechanism is cross-call (Test H2). This plan is written against H2, never against the description's same-call framing |
| `specs/TODO.md` truncated from 4350 lines to a one-line stub | **Not re-verified, and not re-verifiable** | A historical, already-recovered incident figure. The research round did not re-derive it and neither does this plan; nothing in this plan's phases depends on it |
| "WHY THIS IS NOT ONE AGENT'S MISTAKE" — no signal in the call's output | **Confirmed** | The report's reproduction section confirms `pwd` was the only tell in H2; no error surfaced in either call |
| Scope item 1 (reproduce or declare unreproducible) | **Discharged by the research round** | Mechanism reproduced (H2) and named |
| Scope item 2's hook false-positive concern ("22 existing test scripts") | **Confirmed live at `c990461c2`** | `grep -rlE '^\s*cd ' agent-system/extensions/core/scripts/tests/*.sh \| wc -l` -> `22` |
| The cwd-reset fact is absent from this codebase | **Confirmed live at `c990461c2`** | `grep -rln "cwd reset between" agent-system/ .claude/ \| wc -l` -> `0` |

## Goals & Non-Goals

**Goals**:

- Land a durable, source-controlled statement of the reproduced mechanism (both the H1 safe case
  and the H2 hazard case) where a future reader can find it without a live agent's injected
  instructions.
- Land the rule itself: every write destined for a disjoint scratch repository uses an absolute or
  scratch-prefix-variable path, in every Bash call, regardless of any `cd`.
- Record which of the dispatch's three scope-item-2 options was chosen and why the other two were
  rejected, in a record that outlives this task directory.
- Put the rule in front of an agent at the moment it is about to write to a scratch location, not
  only in a file it would have to independently discover.
- Redeploy so the deployed `.claude/` tree carries all of the above.

**Non-Goals**:

- Building any guard hook for this hazard. Rejected on measured grounds; revisiting it is
  explicitly deferred to a future repeat incident with its own false-positive evaluation.
- Forbidding scratch repositories or end-to-end demonstration against a deployed tree. The
  demonstration the incident came from was correct and valuable.
- Adding a `suite-selection-noclass.data` or `suite-selection-map.data` row for
  `context/**` markdown paths. Both markdown paths in this plan classify OWED under the unmapped
  fallback (measured below); that is the repository's existing, correct behaviour for a
  pure-guidance markdown edit and is out of this task's scope.
- Re-deriving the historical `4350`-line `TODO.md` figure or any other already-recovered damage
  detail from the origin incident.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A future reader rediscovers the H1 same-call shape, mistakes it for the hazard, and proposes the rejected hook again | M | H | The pattern file states H1 as safe and common *in its own body*, and the decision record names the hook rejection with its measured 22-script basis — both durable, neither only in a task report |
| A documentation-only remedy has no mechanical enforcement | M | M | Point-of-use placement (Phase 1) is the available mitigation; the decision record names a repeat incident as the explicit trigger to reconsider mechanical enforcement |
| Gate 5 (manifest content-hash parity) goes red between Phase 1 and Phase 2 | L | H (expected) | Phase 1's criteria defer Gate 5 by name to Phase 2's redeploy rather than claiming a clean pass on it pre-redeploy |
| The new pattern file is unreachable and fails `test-context-reachability.sh` | M | L | Phase 1 registers it in `index-entries.json` with a non-empty `load_when`, which is reachability style 3 on its own, and additionally adds a basename reference from the point-of-use surface |
| The implementer reads the selected suite set's `RC=1` as its own regression and halts | M | M | The baseline is measured and recorded in Phase 1's criteria with the responsible suite named: `test-gate-cache-equivalence.sh` fails EXPECTED at `c990461c2` on host-load timeouts, so the criterion is `0 NEW`, not `exits 0` |
| A sibling task (838, plan phase, no declared `file_scope`) touches a file this plan also touches | M | L | Re-read every file immediately before editing; stage only this task's own hunks with an explicit file list, never a directory or glob add; report a foreign commit or modification rather than dismissing it |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

Phases within the same wave can execute in parallel.

### Phase 1: Record the remedy decision, author the pattern file, register it, and place it at the point of use [COMPLETED]

**Goal**: Land all four authored artifacts in the source store and in `specs/decisions/`, so the
mechanism, the rule, the justification, and the point-of-use pointer all exist before anything is
redeployed.

**Tasks**:

- [x] Write `specs/decisions/scratch-repository-write-isolation-remedy.md`. State the reproduced
      mechanism in one paragraph (cross-Bash-tool-call cwd reset for dispatched agent threads),
      then the three options the task's scope named and the verdict on each: documented recipe
      change **chosen**; write-time guard hook refusing a relative write in a `cd`-bearing call
      **rejected** (that exact shape reproduced safe as Test H1, and 22 of this repository's own
      test scripts under `agent-system/extensions/core/scripts/tests/` use the idiom safely —
      a measured figure, re-confirmed at starting commit `c990461c2`); **both** rejected as a
      consequence. Add the deferral condition explicitly: a repeat incident despite the
      documentation is the signal to reconsider a stateful, cross-call hook, with its own measured
      false-positive evaluation, and not a retrofit of the rejected single-command shape. Task
      numbers and version language are permitted in this file (it lives under `specs/**`). *(completed)*
- [x] Write `agent-system/extensions/core/context/patterns/scratch-repository-write-isolation.md`.
      Carry: (a) the H2 hazard case and the H1 safe case, both stated plainly enough that an agent
      recognizes its own in-progress recipe; (b) the rule — every scratch-repository write uses an
      absolute or scratch-prefix-variable destination (`"$DEMO/specs/TODO.md"`, never a bare
      `specs/TODO.md`), in every Bash call, regardless of any `cd` in that call or an earlier one;
      (c) an explicit statement that same-call `cd`-then-relative-write is safe, common, and NOT
      what the rule is about, so the rule is not over-applied; (d) the harness's own
      cwd-reset-between-bash-calls behaviour for agent threads named as the underlying cause, so a
      future reader does not chase it as a sandboxing bug; (e) a one-line condensation of the
      hook rejection pointing at the decision record by filename. **No task-number references and
      no record-versioning language anywhere in this file.** *(completed)*
- [x] Add the new pattern file's entry to `agent-system/extensions/core/index-entries.json`.
      Required keys, per `check-extension-docs.sh` Rule T: `path`, `domain` (`core`), `subdomain`
      (`patterns`), `summary`, `line_count`. Forbidden keys: `description`, `tags`. `load_when`
      keys are restricted to `agents`, `commands`, `task_types`, `always`. Mirror
      `standards/shared-worktree-discipline.md`'s own broad registration — the full
      implementation-agent roster plus `/orchestrate` — rather than a single agent, for the reason
      that entry's own summary already gives: a narrow registration reproduces the very
      discoverability gap the page closes. Append the entry; do not reformat the surrounding array. *(completed)*
- [x] Add the point-of-use pointer to
      `agent-system/extensions/core/context/standards/shared-worktree-discipline.md`. The
      `## Mutable copy` section (currently 5 lines, telling an agent to "extract it to the session
      scratchpad directory") is the moment an agent is about to write to a scratch location:
      append the rule's one-line form plus a by-filename pointer to the new pattern file there.
      Also add the pointer to the `## Detached worktree` section, which likewise directs a command
      at a path outside the shared tree. *(completed)*
- [x] Review the new pattern file's registration descriptions and reach a stated conclusion on
      each: (i) `README.md`'s own text — confirmed at authoring time to carry **no per-pattern
      row** (it says only "Patterns are documented in `context/patterns/`"), so no README change is
      owed; re-confirm this at HEAD rather than assuming it; (ii) the `summary` field of the new
      `index-entries.json` entry — written in this phase, so review it against the pattern file's
      final content before closing the phase. Separately, `shared-worktree-discipline.md`'s own
      existing `index-entries.json` `summary` is a registration description of a file whose content
      this phase changes: read it against the amended content and either leave it or amend it, and
      record which, rather than assuming it is stable. *(completed: README.md re-confirmed no row owed; new entry's summary authored fresh; shared-worktree-discipline.md's existing summary reviewed and left unchanged as still accurate)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write` so both the new entry's
      `line_count` and `shared-worktree-discipline.md`'s amended one are accurate. `line_count`
      drift is advisory (a warning with a 10%/min-10-line tolerance in `validate-context-index.sh`,
      which is not a `verify-deploy.sh` gate), so this is not commit-blocking — but the coupled
      surface is declared and regenerated in this same phase regardless, because the regeneration
      is cheap and the phase's own edits are what move the input. *(completed: 1 changed entry, shared-worktree-discipline.md 67->79 lines)*
- [x] Re-run the point-of-use survey at HEAD before closing the phase (the greps in this phase's
      Scope Hypothesis). If a second surface genuinely instructs scratch-repository construction,
      add the pointer there too. *(completed: Scope Hypothesis confirmed exactly, no second surface found)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select`, invoked ONCE over this phase's whole declared
`Files to modify` path set, returns a mixed output — 31 real suite basenames alongside the
`__FULL_SWEEP__` sentinel for the paths it does not map — so the honest covering claim names the
31 real suites (`test-check-record-versioning.sh`, `test-check-task-references.sh`,
`test-context-reachability.sh`, `test-deploy-orphans.sh`,
`test-engine-written-state-paths-lib.sh`, `test-gate3-parallel-equivalence.sh`,
`test-gate3-strict-equivalence.sh`, `test-gate-cache-equivalence.sh`,
`test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`,
`test-install-uninstall-extension.sh`, `test-lean-src-roots.sh`,
`test-lint-agent-contracts-heartbeat.sh`, `test-lint-agent-contracts.sh`,
`test-lint-dead-command-recommendations.sh`, `test-lint-extension-readme-table.sh`,
`test-manifest-scripts-sync.sh`, `test-milestone-review-handoff.sh`,
`test-orchestrate-batch-admit.sh`, `test-orchestrate-build-dispatch.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-plan-file-scope-harvest.sh`,
`test-record-version-patterns.sh`, `test-roadmap-command-registration.sh`,
`test-script-inventory.sh`, `test-skill-base-lifecycle.sh`, `test-slice-gate-forecast.sh`,
`test-slice-greenness.sh`, `test-slice-series.sh`, `test-solver-offload-provider-seam.sh`,
`test-validate-state.sh`) and does NOT reproduce the sentinel, run directly against the source
store via `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <those 31>` — the
pre-redeploy form, because `verify-touched.sh` would run the stale deployed mirror and prove
nothing about a source-store edit not yet deployed — together with
`bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4
/home/benjamin/.config/nvim`, plan-format.md's sub-case (b) invocation covering the source-store
non-`specs/**` markdown edits that the sentinel accounts for.

**Scope Hypothesis**: `context/standards/shared-worktree-discipline.md`'s `## Mutable copy`
section is the **only** existing surface in the source store that instructs an agent to write to a
scratch location, and therefore the only point-of-use pointer site needed. Basis: a targeted grep
for `scratch repositor|scratch git repo|disjoint repositor|throwaway (git )?repo|end-to-end
demonstrat` across `agent-system/extensions/core/**/*.md` returned only
`context/patterns/ci-deploy-tree-bootstrap.md` and `context/patterns/regeneration-is-manual-only.md`
(both the unrelated deploy-engine test-harness case), and a grep for `scratchpad` returned
`commands/refresh.md`, `agents/general-implementation-agent.md`,
`context/standards/shared-worktree-discipline.md` and `skills/skill-refresh/SKILL.md`, of which
only `shared-worktree-discipline.md` instructs a *write*. The implementer MUST re-run both greps
at HEAD and state the result. **Contingency**: if `agents/general-implementation-agent.md`'s own
prohibition text (its shared-worktree bullet, which today points onward to
`shared-worktree-discipline.md`) turns out to need a direct pointer rather than relying on that
one-hop chain, that file is edited too — it is declared below for exactly this case and may never
be touched.

**Files to modify**:

- `specs/decisions/scratch-repository-write-isolation-remedy.md` - NEW: the decision record naming
  the chosen option and the two rejections, with the measured basis for each
- `agent-system/extensions/core/context/patterns/scratch-repository-write-isolation.md` - NEW: the
  mechanism (H1 safe / H2 hazard), the rule, the over-application guard, the harness-cause pointer
- `agent-system/extensions/core/index-entries.json` - registration entry for the new pattern file;
  also the coupled generated surface carrying both touched files' `line_count`
- `agent-system/extensions/core/context/standards/shared-worktree-discipline.md` - point-of-use
  pointer in `## Mutable copy` and `## Detached worktree`
- `agent-system/extensions/core/README.md` - review target only (confirmed at authoring time to
  carry no per-pattern row; declared so a change is stageable if the re-confirmation at HEAD
  disagrees)
- `agent-system/extensions/core/agents/general-implementation-agent.md` - CONTINGENCY, per the
  Scope Hypothesis above; may never materialize

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-check-record-versioning.sh,test-check-task-references.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-gate3-parallel-equivalence.sh,test-gate3-strict-equivalence.sh,test-gate-cache-equivalence.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-src-roots.sh,test-lint-agent-contracts-heartbeat.sh,test-lint-agent-contracts.sh,test-lint-dead-command-recommendations.sh,test-lint-extension-readme-table.sh,test-manifest-scripts-sync.sh,test-milestone-review-handoff.sh,test-orchestrate-batch-admit.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-plan-file-scope-harvest.sh,test-record-version-patterns.sh,test-roadmap-command-registration.sh,test-script-inventory.sh,test-skill-base-lifecycle.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-solver-offload-provider-seam.sh,test-validate-state.sh`
  reports **`0 NEW`** failures. **This criterion is BASELINE-RELATIVE, not absolute, because the
  selected set is not green at the starting commit.** Measured at starting commit `c990461c2`:
  `30 passed, 1 failed (1 expected, 0 NEW), 0 skipped, 31 total`, aggregate `RC=1`. The single
  failure is `test-gate-cache-equivalence.sh`, already classified EXPECTED by the runner's own
  known-failures roster; its sub-failures are host-load timeout artifacts (`gate17 (gate17_run)
  exceeded its 40s timeout and was killed`, `cold baseline: ... got rc=124`), entirely unrelated
  to this task's paths. The implementer therefore asserts `0 NEW` and an unchanged expected-failure
  roster — **never `exits 0`, which this set cannot achieve at `c990461c2`** — and must not read
  `RC=1` as its own regression. Any failure outside `test-gate-cache-equivalence.sh`, or a rise in
  the `NEW` count above 0, IS this task's regression.
- `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4
  /home/benjamin/.config/nvim` reports PASS with 0 failures. **Measured at starting commit
  `c990461c2`: PASS, 3 checks, 0 failures** — green before this task's edits, so again an absolute
  criterion. Note the `TARGET` argument is the repository root (the directory holding
  `.claude-extensions.json`), never the resolved `source_dir`, which has no `.claude/` subdirectory
  and would make gate0 exit 2 before gate selection.
- `bash .claude/scripts/context-reachability.sh --check` reports the new pattern file as
  `reachable: true`, with `index` among its `reachable_styles`.
- **Gate 5 (manifest-driven category parity + content-hash equality) is expected RED at the close
  of this phase and is DEFERRED BY NAME to Phase 2's redeploy.** This phase edits the source store
  without redeploying, which is exactly the condition Gate 5 detects; a clean pass on it is not
  claimed here and must not be asserted as this phase's criterion. Phase 2 is where it goes green.
- Diff read-through of every changed hunk in the two markdown files and the decision record,
  confirming no task-number reference and no record-versioning language landed in either file under
  `agent-system/**` (both are permitted in the `specs/decisions/` record).

---

### Phase 2: Redeploy and close the parity gate [COMPLETED]

**Goal**: Propagate Phase 1's source-store edits into the deployed `.claude/` tree so the pattern
file, its registration, and the point-of-use pointer are live, and close the deployed-vs-source
parity gate Phase 1 deliberately left red.

**Tasks**:

- [x] Re-read each of Phase 1's landed files immediately beforehand (a sibling task is scheduled
      this same cycle on this shared working tree). *(completed: all 4 clean/committed, content confirmed matching)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree from the
      source store. *(completed: exit 0, RESULT=landed_verify_clean, internal full verify-deploy PASS 43/0)*
- [x] Confirm the deployed mirrors exist and match:
      `.claude/context/patterns/scratch-repository-write-isolation.md`,
      `.claude/context/standards/shared-worktree-discipline.md`, and the new entry's presence in
      `.claude/context/index.json`. *(completed: both files byte-identical source vs. deployed; entry present)*
- [x] Run the scoped touched-path check and record its verdict. *(completed: verify-touched.sh --task-dir over the 3 declared paths: 102 passed, 0 failed, 0 NEW, RC=0)*
- [x] Confirm Gate 5 is green, discharging the deferral Phase 1 recorded. *(completed: green at this task's own redeploy completion, per deploy-headless.sh's internal full verify-deploy PASS 43/0; see this phase's own verification notes below for the foreign-drift observation on an unrelated, out-of-scope file surfaced by a later standalone re-check)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; the
  reserved sentinel is declared so two otherwise-disjoint-scope tasks that would each regenerate
  the entire deployed tree are serialized by the batch-admission `whole_tree_claim` dimension

**Verification**:

- `bash .claude/scripts/deploy-headless.sh` exits 0.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/patterns/scratch-repository-write-isolation.md agent-system/extensions/core/index-entries.json agent-system/extensions/core/context/standards/shared-worktree-discipline.md`
  reports its narrowed pass green. This invocation is meaningful only here, after the redeploy has
  landed — the same call before Phase 2 would have run the stale deployed mirror.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 5
  /home/benjamin/.config/nvim` reports PASS, discharging the Gate 5 deferral Phase 1 recorded.
- **Deferral statement**: this phase declares `full`, and under `/orchestrate` its own in-dispatch
  obligation is the scoped touched-path check above plus an explicit deferral of the complete gate
  set to the orchestration close (the once-per-invocation batch gate stage), never an independent
  full-battery invocation as this phase's own criterion. Run standalone and outside
  `/orchestrate`, with no orchestration close to defer to, this phase instead runs
  `bash .claude/scripts/verify-deploy.sh` in full directly.

**Verification notes (foreign-drift observation)**: `deploy-headless.sh`'s own internal full
`verify-deploy.sh` run, executed immediately after this phase's redeploy, reported `PASS -- 43
check(s), 0 failure(s)` — this includes Gate 5, so Gate 5 was genuinely green at this task's own
completion point, discharging the Phase 1 deferral. A subsequent, standalone
`verify-deploy.sh --skip-slow --only-gate 5` re-check (run minutes later, for this record)
surfaced one finding — `core: Content differs from source: scripts/lib/task-reference-patterns.sh`
— on a file entirely outside this task's declared `file_scope` and never touched by this dispatch.
`git status --porcelain` confirmed it uncommitted; `specs/central-errors.jsonl` carries two
corroborating entries with `origin_repo: /home/benjamin/Projects/Sapience/sf1-engine` describing
exactly this gap (an `sf2/fixtures/state-snapshot.json` exemption), and `ps aux` showed several
large, cycling `run-all.sh` processes active in this repo at the time — concurrent, unrelated
activity contradicting this dispatch's own "no other dispatch is live" note. This is foreign
territory contention surfacing between this task's redeploy and a later re-check, not a
regression introduced by this phase; it was not touched, reverted, or papered over, and was
flagged to the team lead and recorded via `issue-record.sh`.

## Testing & Validation

- [x] The decision record names all three scope-item-2 options and gives a verdict with a measured
      basis for each, not only for the chosen one. *(verified)*
- [x] The pattern file states BOTH the H2 hazard case and the H1 safe case, so the rule cannot be
      over-applied to the safe, common idiom. *(verified)*
- [x] The pattern file names the harness's cwd-reset-between-bash-calls behaviour as the cause. *(verified)*
- [x] An agent reading `shared-worktree-discipline.md`'s `## Mutable copy` section meets the rule
      before it writes its first scratch-location command. *(verified: pointer added to both Mutable copy and Detached worktree sections)*
- [x] No task-number reference and no record-versioning language under `agent-system/**`
      (gate 4 plus diff read-through). *(verified: check-task-references.sh and check-record-versioning.sh both 0 BLOCKING on the two new/edited files)*
- [x] The new pattern file is reachable (`context-reachability.sh --check`). *(verified: reachable:true, reachable_styles includes filename/directory/index)*
- [x] Gate 5 green after redeploy. *(verified at redeploy completion via deploy-headless.sh's internal full run; see foreign-drift observation above for the later, unrelated re-check finding)*

## Artifacts & Outputs

- `specs/decisions/scratch-repository-write-isolation-remedy.md` (decision record)
- `agent-system/extensions/core/context/patterns/scratch-repository-write-isolation.md` (pattern
  file) and its deployed mirror
- An `index-entries.json` registration entry and its rendering into `.claude/context/index.json`
- An amended `## Mutable copy` / `## Detached worktree` section in
  `context/standards/shared-worktree-discipline.md` and its deployed mirror
- A completion summary at `specs/837_scratch_write_isolation_relative_path_after_cd/summaries/01_*-summary.md`

## Rollback/Contingency

Every change is additive prose plus one JSON entry; nothing executable changes. To revert, remove
the new pattern file and its `index-entries.json` entry, revert the
`shared-worktree-discipline.md` hunks, and redeploy — the deployed tree is a disposable artifact
regenerated from the source store, so no deployed-tree surgery is needed. If Phase 1's
point-of-use survey at HEAD contradicts its Scope Hypothesis and no suitable pointer site exists,
do not invent one: record the finding and return `partial` with the pattern file and decision
record landed, rather than placing the pointer somewhere an agent will not actually read it.
