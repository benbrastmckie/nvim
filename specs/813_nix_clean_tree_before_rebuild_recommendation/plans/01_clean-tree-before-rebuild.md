# Implementation Plan: Clean Git Tree Before a NixOS Rebuild

- **Task**: 813 - Make the nix extension recommend a clean git tree before a NixOS rebuild
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: None
- **Research Inputs**: None (route verdict `light_plan`; no research report was produced)
- **Artifacts**: plans/01_clean-tree-before-rebuild.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: nix
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Land a clean-git-tree recommendation at all four candidate sites in the nix extension's source
store, in dependency order: the two guides first (the documentation home and its home-manager
parallel), then the two recurring sites that reach an agent mid-work (`rules/nix.md`, auto-loaded
on any `**/*.nix` touch, and `scripts/nix-preflight.sh`, which fires at every nix dispatch), then
a redeploy that reproduces the guidance in the regenerated `.claude/` tree. The hard constraint —
the extension recommends and offers, never commits on its own — is stated verbatim in the landed
content at every site.

No research report exists (route verdict `light_plan`), so the task description's GROUNDING
claims are unverified. Phase 1 verifies them empirically before any of them is written down;
Phase 2's content is phrased against what Phase 1 establishes, not against the description. No
roadmap consultation was requested for this dispatch.

## Goals & Non-Goals

**Goals**: a verified written recommendation to commit (or at least `git add`) before
`nixos-rebuild --flake` / `home-manager switch`, at the documentation home and both recurring
sites; an explicit "the agent offers, the user decides" statement in the landed content; the
recurring cost recorded.

**Non-Goals**: `agents/nix-implementation-agent.md` (deferred behind the bounded-wait
agent-contract rewrite); any autonomous commit behavior; any consuming repository's own Nix
configuration.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A GROUNDING claim is false on current Nix | H | M | Phase 1 verifies before any content ships; Phase 2 writes only what it established |
| Hook false-alarms on `.claude-extensions.json`, which `deploy-headless.sh` regenerates | M | M | Filter scoped to `*.nix`/`flake.lock`; Phase 2 asserts a dirty `.claude-extensions.json` alone yields no finding |
| Phase 3's whole-tree regeneration collides with a sibling | H | M | `__WHOLE_TREE__` declared so admission serializes it; re-read before editing, stage own hunks only |
| `nix-preflight.sh` becomes fatal or changes a verdict | M | L | Phase 2 asserts exit 0 and byte-identical existing verdict lines |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

### Phase 1: Verify the Claims and Write the Guide Guidance [COMPLETED]

**Goal**: Establish empirically what a dirty or partly-untracked git tree actually does to
`nixos-rebuild --flake` and `home-manager switch`, then write that into the two guides.

**Tasks**:
- [x] In a scratch git repository with a minimal flake (session scratchpad), probe and record:
      (a) an imported but never-`git add`ed `.nix` module against `nix flake check` and
      `nixos-rebuild build --flake` / `nix eval`; (b) by contrast, a *tracked but modified* `.nix`
      file — the claim is specifically about untracked files and the two must not be conflated;
      (c) whether `system.configurationRevision` is left unrecorded on a dirty tree, and under
      which expression (`self.rev` vs `self.dirtyRev`). *(completed — records/01-probe-transcript.md;
      corrected the description's "confusing/silent" framing to the empirically observed loud,
      specific `exit 1` error)*
- [x] Repeat probe (a) for a standalone `home-manager switch --flake`; write down the answer
      either way, since the two guides must not drift. *(completed — identical exit 1 / error shape
      via `home-manager build --flake`)*
- [x] Add a `## Before You Rebuild: Commit or Stage First` section to
      `context/project/nix/tools/nixos-rebuild-guide.md` ahead of `## Flake Usage`, stating only
      what the probes established, the `git status --porcelain -- '*.nix'` check, and the hard
      constraint verbatim: the agent surfaces the step and offers to commit; the user decides, and
      the agent never commits on its own. *(completed)*
- [x] Add the parallel section to `context/project/nix/tools/home-manager-guide.md`, phrased from
      the home-manager probe's own result and cross-referencing the rebuild guide rather than
      duplicating its reasoning. *(completed)*
- [x] Review both guides' registration descriptions against the new content and record a stated
      conclusion on each: the `index-entries.json` `summary` for both entries, and the
      `EXTENSION.md` descriptions at its lines 29-30 (respecting its 60-line limit). Record "no
      change required" only after reading each against the new section. *(completed — index-entries.json
      summaries: no change required (already generic); EXTENSION.md lines 29-30: changed, appended
      clean-tree-check mention; see records/01-probe-transcript.md)*
- [x] Correct both `line_count` values with `generate-context-line-counts.sh --write --only
      <the two guide paths>` — the narrowed form, so no sibling's drift is swept into the commit.
      *(completed — 211→241, 245→265)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's whole declared path set
returns a mixed output whose real suites are covered by `bash
agent-system/extensions/core/scripts/tests/run-all.sh --only
test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-postflight-scribe-pass.sh,test-roadmap-command-registration.sh,test-sapience-capture.sh,test-solver-offload-provider-seam.sh`,
the direct source-store run that is real evidence for a source-store edit Phase 3 has not yet
redeployed.

**Scope Hypothesis**: Two guide sections of roughly 15-25 lines each, plus two `line_count`
corrections and at most two description edits. Confirm at HEAD by re-reading both guides before
editing (the plan-time reading was 211 and 245 lines) and by re-running the `--only` line-count
correction rather than hand-editing the numbers.

**Files to modify**:
- `agent-system/extensions/nix/context/project/nix/tools/nixos-rebuild-guide.md` - new clean-tree section
- `agent-system/extensions/nix/context/project/nix/tools/home-manager-guide.md` - parallel section
- `agent-system/extensions/nix/index-entries.json` - line_count correction for both entries, summary review
- `agent-system/extensions/nix/EXTENSION.md` - one-line description review (lines 29-30)

**Verification**:
- The probes' commands and outputs are recorded in the task's own records, and every sentence of
  the landed prose traces to one of them.
- The `run-all.sh --only` suite run named in this phase's Tier Justification passes.
- `bash $R/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 $R` passes
  (`$R` = `/home/benjamin/.config/nvim`) — doc-lint and task-reference lint over the two markdown
  edits, which no suite maps.
- `generate-context-line-counts.sh --check` reports no drift for the two nix guide entries.
- Both registration descriptions have a stated conclusion recorded.
- Any deployed-vs-source drift gate is NOT asserted clean here; it is deferred by name to
  Phase 3, which performs the redeploy.

---

### Phase 2: Land the Two Recurring Sites and Record Their Cost [COMPLETED]

**Goal**: Put the recommendation where it reaches an agent mid-work — the auto-loaded rule file
and the per-dispatch preflight hook — and record the recurring cost each adds.

**Tasks**:
- [x] Measure the BEFORE baseline at HEAD, before editing either file: `wc -c
      agent-system/extensions/nix/rules/nix.md`, plus three timed runs of
      `bash agent-system/extensions/nix/scripts/nix-preflight.sh 813 nix <task_dir> <session_id>
      research` invoked **by its source-store path**, capturing its exact verdict lines. Invoking
      the source copy directly is this phase's true-read mechanism: nothing here reads the
      not-yet-regenerated deployed `.claude/scripts/nix-preflight.sh`. *(completed — 8401 bytes,
      43 lines, ~5ms/run; see records/02-recurring-cost-measurement.md)*
- [x] Add a short subsection to `rules/nix.md`'s `## Testing and Verification`, immediately
      before `### The Gate`: the `git status --porcelain -- '*.nix'` check, why an untracked
      module is invisible to a flake rebuild (as Phase 1 established), and the hard constraint
      verbatim. Cross-reference the rebuild guide's new section by heading, never by task number.
      *(completed)*
- [x] Extend `scripts/nix-preflight.sh` with one non-fatal check: when `.git` and `flake.nix`
      both exist, run `git status --porcelain -- '*.nix' 'flake.lock'` and on any output emit a
      `[nix-preflight] NOTE:` line naming the files and recommending a commit before rebuilding.
      Keep `exit 0` unconditional, do not increment `warnings`, leave the three existing verdict
      branches untouched, and scope the filter so `.claude-extensions.json` can never trigger it.
      *(completed — six-condition probe confirms exit 0 throughout, see
      records/02-recurring-cost-measurement.md)*
- [x] Measure the AFTER figures with the identical invocation and record the delta — bytes added
      to `rules/nix.md` and the before/after timing pair — in the task's own records.
      *(completed — +1138 bytes to rules/nix.md (8401→9539); timing unchanged at ~5ms/run in this
      flake-less repo; see records/02-recurring-cost-measurement.md)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's whole declared path set
returns `__FULL_SWEEP__` as its entire output — no suite maps either file — so the covering check
is the source-store gate subset
`bash $R/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 $R`
plus a direct `shellcheck` and before/after invocation of the single edited script.

**Scope Hypothesis**: Roughly 8-14 added lines in `rules/nix.md` (plan-time baseline: 8401 bytes,
284 lines) and a single ~10-line block in `nix-preflight.sh` (plan-time baseline: 46 lines).
Confirm by re-measuring both at HEAD in this phase's first task before editing.

**Files to modify**:
- `agent-system/extensions/nix/rules/nix.md` - clean-tree subsection under Testing and Verification
- `agent-system/extensions/nix/scripts/nix-preflight.sh` - one non-fatal untracked/dirty check

**Verification**:
- `shellcheck agent-system/extensions/nix/scripts/nix-preflight.sh` is clean.
- The hook exits 0 in every probed condition: clean tree; untracked `.nix` present; modified
  `.nix` present; only `.claude-extensions.json` dirty; no `.git`; no `flake.nix`.
- The three pre-existing verdict lines are byte-identical before and after.
- The before/after timing pair and the `rules/nix.md` byte delta are recorded in the task's own
  records.
- `bash $R/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 $R`
  passes.
- Any deployed-vs-source drift gate is NOT asserted clean here either; it is deferred by name to
  Phase 3.

---

### Phase 3: Redeploy and Confirm Reproduction [COMPLETED]

**Goal**: Regenerate this repository's `.claude/` tree and confirm the guidance reaches an agent
through the deployed surfaces, discharging the drift gate Phases 1 and 2 deferred.

**Tasks**:
- [x] Re-read every file this task edited immediately beforehand, confirming no sibling dispatch
      has changed it since. *(completed — all six files' last commit is this task's own Phase 1/2
      commit; working tree clean)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` and confirm it completes. *(completed —
      43 checks passed, RESULT=landed_verify_clean)*
- [x] Confirm reproduction in the regenerated tree: the new section in both deployed guides, the
      new subsection in `.claude/rules/nix.md`, the new check in
      `.claude/scripts/nix-preflight.sh`, and the corrected `line_count` values in
      `.claude/context/index.json`. *(completed — all four confirmed present/correct)*
- [x] Re-run the original gap grep (`grep -niE "clean|dirty|uncommitted|git (status|tree)"`) over
      the two deployed guides and confirm it now matches the new content. *(completed — now
      matches the new "Before You Rebuild" sections in both deployed guides)*
- [x] Run `check-extension-docs.sh` and `generate-context-line-counts.sh --check`; confirm no
      nix-extension finding. *(completed — both report `[nix] OK` / 0 mismatch; the
      deployed-vs-source drift gate deferred by Phases 1 and 2 is now discharged)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree
- `agent-system/extensions/nix/index-entries.json` - any residual line_count correction surfaced

**Verification**:
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  `bash .claude/scripts/verify-touched.sh <every path listed in Phases 1-2 `Files to modify`,
  space-separated>`, run after the redeploy so it resolves against the regenerated mirror. The complete gate set is
  explicitly DEFERRED to the orchestration close (`context/contracts/batch-gate-stage.md`), not
  run independently here.
- The reproduction checks above all pass, including the deployed-vs-source drift gate that
  Phases 1 and 2 deferred to this phase by name.

## Decisions

- The task description's GROUNDING framed the untracked-`.nix`-file failure mode as "fails
  confusingly, or the previous configuration evaluates cleanly and the rebuild reports success
  while omitting the change." Phase 1's probes (recorded in
  `records/01-probe-transcript.md`) showed neither branch holds: both `nix flake check` and
  `nixos-rebuild build --flake` (and, confirmed separately, `home-manager build --flake`) fail
  immediately with `exit 1` and a specific, actionable error naming the untracked path and the
  `git add` fix. The landed content states this corrected, verified behavior rather than the
  original "confusing/silent" framing.
- The description's implicit pairing of "untracked" with "tracked but modified" as both risky
  was narrowed: probe (b) showed a tracked file's unstaged edits are evaluated correctly (Nix
  copies the current working-tree content of tracked files regardless of staging state). The
  landed guidance's risk claim is scoped to never-`git add`ed files specifically.
- The one claim that IS genuinely silent — `self.rev or "unknown"` degrading to the literal
  string `"unknown"` on a dirty tree, with no error — is confirmed by probe (c) and is the
  recommendation's strongest motivating case, stated as such in both guides.

## Testing & Validation

- [x] Every GROUNDING claim in landed content has a recorded probe behind it; any claim the
      probes contradict is corrected in the content and noted under `## Decisions`. *(completed)*
- [x] `nix-preflight.sh` stays non-fatal (`exit 0`) in all six probed conditions, its three
      pre-existing verdict lines are byte-identical, and a dirty `.claude-extensions.json` alone
      produces no finding. *(completed — records/02-recurring-cost-measurement.md)*
- [x] The hard constraint — recommend and offer, never commit autonomously — appears verbatim at
      all three guidance sites. *(completed — nixos-rebuild-guide.md, home-manager-guide.md,
      rules/nix.md all state "never done automatically"/"never commit on your own"/"user
      decides")*
- [x] Recurring cost recorded: `rules/nix.md` byte delta and the before/after `nix-preflight.sh`
      timing pair. *(completed — +1138 bytes; timing unchanged at ~5ms/run)*
- [x] A redeploy reproduces every edit in the regenerated `.claude/` tree, with no
      nix-extension finding from `check-extension-docs.sh` or
      `generate-context-line-counts.sh --check`. *(completed)*

## Artifacts & Outputs

- Edited: both nix guides, `rules/nix.md`, `scripts/nix-preflight.sh`, `index-entries.json`, and
  `EXTENSION.md` if the review concludes a change is warranted.
- Recorded under the task's own `records/`: the probe transcript, the `rules/nix.md` byte delta,
  and the `nix-preflight.sh` before/after timing pair.

## Rollback/Contingency

Each phase commits separately, so reverting is per-phase. If a Phase 1 probe contradicts a
GROUNDING claim badly enough that the recommendation's premise fails, stop before Phase 2, record
the finding, and return `partial` with the probe transcript rather than shipping weakened prose —
the recurring sites are only worth their cost if the claim holds. `deploy-headless.sh` is
idempotent; the source store is the truth and no source edit is lost by a failed redeploy.
