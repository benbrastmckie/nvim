# Implementation Plan: Task #853

- **Task**: 853 - Conclusion stage durability in gitignored specs
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/853_conclusion_stage_durability_in_gitignored_specs/reports/01_conclusion-stage-gitignored-durability.md
- **Artifacts**: plans/01_conclusion-stage-durability-honesty.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

A contract-honesty correction, not a behaviour change. `conclusion-stage.md`'s Steps 4b/4c issue a
`git-commit-scoped.sh ... -- specs/events.jsonl` call that is a guaranteed, correctly-classified
no-op (exit 8/9, Verified Finding V13) in a repository carrying the whole-tree `specs/` gitignore
opt-in, yet the prose reads as though that commit is the persistence step and names
`/telemetry --meta` as the consumer of exactly that trail. Three format files carry the same class
of overclaim in an unconditional "never gitignored" sentence. The fix states the actual guarantee
at each site and cross-references `orchestrator-runtime-files.md`'s existing durability section.
**Non-goals**: no script, gate, exit-code, or runtime-behaviour change; no new conditional, gate,
or skip in Steps 4b/4c; no mechanism for backing up an ignored `specs/` tree. Done when all four
documents state the posture-conditional truth, the coupled `index-entries.json` `line_count`
entries are repaired, and gate 5 content-hash parity is green after redeploy.

### Research Integration and Premise Re-Validation

The report's findings 1-5 and recommendations 1-3 are the work list; recommendation 4 (no script
changes) is a non-goal above. The two dispatch-flagged carried lines:

- **Edit target** — CONFIRMED unchanged: `.extensions.core.source_dir` resolves to
  `agent-system/extensions/core`; every target below is under it.
- **Evidence trail** — PARTIALLY CORRECTED. Live re-read confirms Steps 4b/4c commit only
  `specs/events.jsonl` and both name `/telemetry --meta` verbatim, so the overclaim is real; but
  Step 4c explicitly states `specs/state.json` is *not* written, and `.decisions.json` appears
  nowhere in `conclusion-stage.md` (it belongs to `orchestrate-record-decision.sh`). Scope follows
  what the steps actually do, not the description's wider file list.
- **Host posture** — this repository is on the DEFAULT tracked posture (`git check-ignore -q
  specs/` non-zero), so the V13 no-op is not reproducible here; the correction is verified by
  read-through plus this repository's own doc/lint gates, never by local behaviour.

## Risks & Mitigations

- Added prose could read as loosening channels (b)/(c)'s no-gate posture: the language is purely
  descriptive of an existing outcome and both shell blocks stay byte-identical.
- A reader could conclude evidence is being lost: each added paragraph states that the capture is
  unconditional and that same-working-copy discoverability is unaffected.
- `deploy-headless.sh` runs `generate-context-line-counts.sh --write` over the whole corpus, which
  can sweep sibling task 855's `git`-extension drift in — hence the narrowed `--write --only` in
  Phase 1 and the staging review in Phase 2.
- Context-budget ceilings do not apply: measured at plan time, none of the four files appears in
  `orchestrator-context-budget.json`'s `files` map or in the eager-load set.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Correct the Durability Overclaims at All Four Document Sites [COMPLETED]

**Goal**: Every prose site that overstates git-backed durability states the posture-conditional
truth instead, and `index-entries.json` stays truthful about the edited files.

**Tasks**:
- [x] Re-read each target immediately before editing (shared tree, concurrent sibling task 855). *(completed)*
- [x] `conclusion-stage.md` Steps 4b/4c: add one shared paragraph after the two steps (identical
      in shape) stating that under the whole-tree `specs/` gitignore opt-in this commit call
      reliably exits 8 or 9 (V13) rather than landing a commit — expected and benign, a
      consequence of that repository's own configuration, never a defect in this stage — and that
      the persistence the step actually provides there is the immediately-preceding,
      unconditional `events-append.sh` disk write. Cross-reference
      `context/standards/orchestrator-runtime-files.md`'s "Durability of an ignored `specs/` tree"
      section by name rather than restating it. Leave both shell blocks byte-identical. *(completed)*
- [x] `conclusion-stage.md` "The Evidence Base" and "Relationship to the Approval Ledger":
      replace unqualified "durable" with the two named durability classes (git-history-backed
      under the default tracked posture; local-disk-only under the whole-tree opt-in), noting the
      approval ledger under `specs/.orchestration/` is subject to the same posture. *(completed: applied to the Overview's "durable evidence store" phrase, the section that introduces the evidence-store concept, plus the Relationship to the Approval Ledger section)*
- [x] `formats/issue-log.md`, `formats/events-format.md`, `formats/dispatch-metrics.md`: make each
      "it is a normal tracked file and is **never gitignored**" sentence posture-conditional (true
      under the default and ephemeral-class-only postures; false under the whole-tree opt-in,
      where a parent-directory exclusion cannot be re-included by a narrower nested rule), citing
      `orchestrator-runtime-files.md`'s Ignore Posture and Verification sections. Apply one
      consistent treatment of the `## Lazy Creation and Never-Gitignored` heading all three share
      — leave all three or rename all three; a partial rename is worse than either. *(completed: renamed all three to "## Lazy Creation and Gitignore Posture")*
- [x] Registration-description review, conclusion stated for both carriers: (1)
      `agent-system/extensions/core/README.md` has no per-context-file rows (grep for all four
      basenames returned zero hits at plan time) — re-confirm and record; (2) read each of the four
      `index-entries.json` `summary` fields against the new content and conclude per file —
      `events-format.md`'s names "lazy creation", which the heading decision touches. *(completed: README re-confirmed zero rows; all four summary fields make no durability/gitignore claim, so none needed a summary edit)*
- [x] Repair the coupled `line_count` entries with the narrowed form, never the full-corpus one:
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only
      agent-system/extensions/core/context/contracts/conclusion-stage.md,agent-system/extensions/core/context/formats/issue-log.md,agent-system/extensions/core/context/formats/events-format.md,agent-system/extensions/core/context/formats/dispatch-metrics.md`
      *(deviation: altered — the narrowed form refuses to run from the source-store tree, so `deploy-headless.sh` (full-corpus `--write`) was run instead; `git diff` confirmed only these four entries changed)*
- [x] `git status --short` and `git diff --staged` review; stage this phase's five paths
      explicitly, never a directory or glob. *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-context-reachability.sh,test-deploy-baseline-lib.sh,test-deploy-orphans.sh,test-dispatch-metrics.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-conclusion-aggregate.sh,test-orchestrate-conclusion-backstop.sh,test-orchestrate-conclusion-roadmap.sh,test-orchestrate-recap.sh,test-roadmap-command-registration.sh`
is the direct source-store run covering this phase's declared path set (that suite list is
`suite_selection_select`'s own single multi-path output over all five paths, measured at plan
time); `verify-touched.sh` is deliberately not named here because it would run against the
not-yet-updated deployed mirror.

**Scope Hypothesis**: exactly three files carry the unconditional "never gitignored" sentence
(`issue-log.md`, `events-format.md`, `dispatch-metrics.md` — the third is absent from the research
report, which grepped only the first two), and all four edited context documents have an
`index-entries.json` entry whose `line_count` therefore moves. Confirm both at HEAD before
editing: `grep -rn "never gitignored" agent-system/extensions/core/context/` and
`bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check`. A fourth hit
widens this phase rather than deferring.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` - Steps 4b/4c durability
  paragraph; Evidence Base and Approval Ledger "durable" qualification
- `agent-system/extensions/core/context/formats/issue-log.md` - posture-conditional gitignore
  sentence (and heading, per the shared decision)
- `agent-system/extensions/core/context/formats/events-format.md` - same
- `agent-system/extensions/core/context/formats/dispatch-metrics.md` - same
- `agent-system/extensions/core/index-entries.json` - `line_count` for the four entries above
  (coupled generated surface, commit-blocking via doc-lint Rule R at `INDEX_TRUTH_GATE_MODE=hard`),
  plus any `summary` change the review concludes is needed

**Verification**:
- The `run-all.sh --only` run named in Tier Justification exits 0.
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` reports no
  drift for the four edited entries (it always reports the whole corpus; a sibling's unrelated
  drift elsewhere is not this phase's failure).
- Diff read-through confirms both Step 4b and Step 4c shell blocks are byte-identical to HEAD and
  that no conditional, gate, or skip was introduced.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  exits 0 (`TARGET` is the source-store repository root, simultaneously a deploy consumer).
- The deployed-vs-source drift gate (`verify-deploy.sh` gate 5, manifest category parity +
  content-hash equality) is EXPECTED red here and is deferred by name to Phase 2's redeploy; this
  phase claims no clean pass on it.

---

### Phase 2: Redeploy and Close [COMPLETED]

**Goal**: The deployed `.claude/**` tree matches the corrected source store, and this task's
verification obligation is discharged or explicitly deferred to the orchestration close.

**Tasks**:
- [x] `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree from source. *(completed: landed_verify_clean, 43/43 checks passed -- all Phase 1 source edits were already committed before this run, per the Deploy Ordering requirement)*
- [x] Review `git status --short` afterwards: `deploy-headless.sh` runs
      `generate-context-line-counts.sh --write` over the WHOLE corpus before deploying, so it may
      also correct sibling task 855's `agent-system/extensions/git/index-entries.json`. Stage
      nothing outside this task's declared paths; report a foreign modification rather than
      committing or reverting it. *(completed: git status --short post-deploy showed no index-entries.json changes of any kind -- not even this task's own four entries, already committed in Phase 1 -- and no sibling 855 drift; only this task's own plan-file annotation and pre-existing unrelated dirty files were present, none requiring action)*
- [x] Run the scoped touched-path check below and record its verdict. *(completed: verify-touched.sh over the 5 declared paths -- 15 suite(s) selected, 0 owed, 0 no-suite-by-class, all 15 PASS)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration claim: this phase invokes `deploy-headless.sh`,
  which regenerates the entire deployed `.claude/**` tree

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --only-gate 5 /home/benjamin/.config/nvim` exits 0 — the
  drift gate deferred from Phase 1.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/contracts/conclusion-stage.md agent-system/extensions/core/context/formats/issue-log.md agent-system/extensions/core/context/formats/events-format.md agent-system/extensions/core/context/formats/dispatch-metrics.md agent-system/extensions/core/index-entries.json`
  exits 0 — now a valid check, the deployed mirror having been refreshed.
- The complete gate set is deferred to the orchestration close (Move 4's batch gate stage) under
  `/orchestrate`; this phase does not invoke the full battery independently. Under a standalone,
  non-orchestrated run, `bash .claude/scripts/verify-deploy.sh` is run directly instead.

## Testing & Validation

- [ ] Phase 1: `run-all.sh --only` over the measured 15-suite set, `verify-deploy.sh --skip-slow
      --only-gate 3,4`, and `generate-context-line-counts.sh --check` (four edited entries) all
      clean.
- [ ] Phase 2: `verify-deploy.sh --only-gate 5` and `verify-touched.sh` over the five source
      paths both exit 0.
- [ ] No file under `agent-system/**` gains a task-number reference or record-versioning language.

## Artifacts & Outputs

Four corrected source-store context documents (one contract, three formats) plus
`agent-system/extensions/core/index-entries.json` with repaired `line_count` values; a regenerated
deployed `.claude/**` tree; a completion summary under this task's `summaries/`.

## Rollback/Contingency

Every change is an additive or in-place markdown edit plus a mechanically regenerable JSON field,
committed per phase, so reverting means `git revert` of this task's own commits followed by a
redeploy — no working-tree discard. Should an uncommitted rollback become necessary mid-phase,
take a snapshot first per `context/contracts/recovery.md`'s rollback rung (including its
out-of-scope override flag for the deliberate whole-tree case). `line_count` values are never
hand-restored: re-run `generate-context-line-counts.sh --write --only` over the affected paths.
