# Implementation Plan: Task #908

- **Task**: 908 - Fail fast git credential prompt in agent shells
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/908_fail_fast_git_credential_prompt_in_agent_shells/reports/01_fail-fast-git-credential-prompt.md
- **Artifacts**: plans/01_fail-fast-git-credential-prompt.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light
- **Starting Commit**: 6c77ec42c

## Overview

Add three fail-fast git environment variables (`GIT_TERMINAL_PROMPT=0`, `GIT_ASKPASS=""`,
`GIT_SSH_COMMAND="ssh -o BatchMode=yes"`) to both of core's settings generators, so a missing
credential produces git's own immediate error instead of a silent wait behind a graphical askpass
dialog, and add one diagnostic bullet to the lean extension's build-hang guidance naming that
signature. Done when both generator files carry the three keys, the lean doc carries the bullet
with its coupled surfaces reconciled, and the propagation harness asserts the keys actually reach
a freshly-deployed `.claude/settings.json`.

### Research Integration

The report resolved all three stated verification items with primary-source evidence and corrected
the edit target: (1) a set-but-empty `GIT_ASKPASS` short-circuits both `core.askpass` and the
`SSH_ASKPASS` fallback (git's `prompt.c` tests only for NULL), so the no-op-`true` fallback is not
required; (2) the ssh guard IS warranted — `SSH_ASKPASS` currently points at the same seahorse GUI
dialog from the incident on this machine; (3) no sanctioned agent flow, the `/please`-gated push
path included, depends on an interactive git or ssh prompt.

### Premise Re-Validation

Per the dispatch's Premise Re-Validation block, the description's claims were checked against the
report and live state:

- **Corrected.** The description's claim that editing `root-files/settings.json` makes "every agent
  Bash call in every deployed repository" inherit the variables does not hold: that file is
  install-once (`loader.lua`'s `INSTALL_ONCE_ROOT_FILES`) and reaches only a never-deployed-to
  repository. Re-confirmed live this dispatch: `root-files/settings.json:198-200` carries an `env`
  block holding only `SLASH_COMMAND_TOOL_CHAR_BUDGET`, and `manifest.json`'s
  `merge_targets.settings` registers `merge-sources/settings-hooks.json` as the single
  additively-deep-merged settings source. Both files are edited here (disjoint populations); the
  merge source is the one reaching the existing fleet.
- **Confirmed unchanged.** The two prompt-behaviour claims and the no-interactive-flow claim are
  carried from the report's primary-source evidence, not re-verified here (light tier does not
  re-verify research findings).
- **Confirmed live.** `long-builds.md`'s `## Passive progress checks` section exists; the file is
  239 lines.

## Goals & Non-Goals

**Goals**:
- The three guards reach every already-deployed repository on its next resync, and a brand-new
  repository on its first deploy.
- The lean build-hang guidance names the credential-prompt signature as a sanctioned passive check.
- A regression assertion proves the keys land in a freshly-deployed settings file.

**Non-Goals**:
- Redeploying this repository. The orchestration's own Inter-Cycle Redeploy Checkpoint
  (`orchestrate-cycle-plan.sh`) performs the real `deploy-headless.sh` run; no plan phase does,
  and no phase declares `__WHOLE_TREE__`.
- Extending `AUTHORITATIVE_ROOT_FILE_KEYS` to govern `env` — rejected by research as a
  wholesale-clobber risk against a repo's other env customizations.
- Changing host-key verification behaviour. `-o BatchMode=yes` converts a prompt into a failure;
  it does not relax `StrictHostKeyChecking`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A repo deliberately wants interactive prompts | L | L | `deep_merge`'s add-only-if-absent scalar semantic already protects a repo that set these keys itself |
| `-o BatchMode=yes` fails a first-contact ssh op against a host absent from `known_hosts` | M | L | Intended fail-fast behaviour; flagged as a deliberate behaviour change, not a defect |
| Empty-string `GIT_ASKPASS` fails to survive some layer end-to-end | H | L | Phase 2 asserts the deployed value; on failure, fall back to `"true"` and re-run |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Land the three env guards and the lean diagnostic bullet [COMPLETED]

**Goal**: Both settings generators carry the three guards; the lean guidance carries the new
passive check with its in-file and generated coupled surfaces reconciled.

**Tasks**:
- [x] Add a top-level `"env"` object to `agent-system/extensions/core/merge-sources/settings-hooks.json`
      carrying `"GIT_TERMINAL_PROMPT": "0"`, `"GIT_ASKPASS": ""`, and
      `"GIT_SSH_COMMAND": "ssh -o BatchMode=yes"`. All values JSON strings, matching the
      string-typed scalar convention already in this tree. *(completed)*
- [x] Add the same three keys to `agent-system/extensions/core/root-files/settings.json`'s existing
      `env` block (alongside `SLASH_COMMAND_TOOL_CHAR_BUDGET`), so a first-ever deploy already
      carries the protection. *(completed)*
- [x] Confirm both files still parse (`jq . <file> >/dev/null`) before proceeding. *(completed)*
- [x] Add one bullet to `long-builds.md`'s `## Passive progress checks` list, phrased like its
      siblings (PID sourced from the guard's `holder_pid`, no `pgrep -f` self-match): a `git`,
      `ssh`, or `git-remote-https` **descendant** of the holder PID while accumulated CPU time is
      flat at zero is a credential prompt on a bumped private pin, to be ruled out by listing the
      PID's descendants before concluding a workspace lock. *(completed)*
- [x] Reconcile the same file's `### The liveness caveat` subsection, which currently opens
      "All four checks prove **liveness**" — a fifth bullet makes that count stale. Update the
      count or reword to a count-free phrasing. *(completed: reworded to "These checks prove",
      count-free)*
- [x] Regenerate the coupled `line_count` for this entry:
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/lean/context/project/lean4/operations/long-builds.md`
      (the `--only` form deliberately avoids reflowing every other entry in the same file).
      *(completed: 239 -> 244)*

**Timing**: 45 minutes

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's four declared paths resolves them to the enumerated dependent suites listed under
Verification below, which is what covers a settings-generator plus index-metadata edit without a
full battery.

**Scope Hypothesis**: Four files are asserted as this phase's whole set, with `long-builds.md` at
239 lines and no `README.md` row registering it (the lean README was grepped for `long-builds` and
returned nothing; its `index-entries.json` `summary` — "Detaching a long `lake build` past tool
timeouts and routing it through the shared build guard, together" — was read against the planned
addition and remains accurate, so no registration-description change is expected). Confirm at HEAD:
re-grep the lean `README.md` for a `long-builds` row and, if one exists, review and update it in
this same phase; re-check `wc -l` before and after rather than trusting 239.

**Files to modify**:
- `agent-system/extensions/core/merge-sources/settings-hooks.json` - new top-level `env` object with the three guards (the file that reaches already-deployed repos)
- `agent-system/extensions/core/root-files/settings.json` - same three keys added to its existing `env` block (first-deploy population)
- `agent-system/extensions/lean/context/project/lean4/operations/long-builds.md` - one new passive-check bullet plus the liveness-caveat count reconciliation
- `agent-system/extensions/lean/index-entries.json` - regenerated `line_count` for the edited entry
- `agent-system/extensions/lean/README.md` - contingency only: edited solely if a `long-builds` registration row is found to exist at HEAD

**Verification**:
- `jq . ` parses both settings files clean.
- The selector's measured output for this phase's declared set, run once over the whole set, is
  the sentinel alongside these real suites (the sentinel is present because the two markdown/JSON
  metadata paths map to no suite, and is deliberately not claimed as coverage):
  `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-deploy-propagation.sh`,
  `test-engine-written-state-paths-lib.sh`, `test-gate-cache-equivalence.sh`,
  `test-gate-cache-lib.sh`, `test-gate-registry-resolution.sh`,
  `test-generate-context-line-counts.sh`, `test-guard-git-push.sh`,
  `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`,
  `test-lint-hook-registration-paths.sh`, `test-manifest-scripts-sync.sh`,
  `test-notification-matcher-parity.sh`, `test-roadmap-command-registration.sh`,
  `test-sapience-mcp-registration.sh`, `test-verify-deploy-gate-selection.sh`.
- Because these are source-store edits with no redeploy yet, the real evidence is the direct
  source-store run, not the deployed mirror `verify-touched.sh` would reach first:
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <the suites above>`.
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` reports no
  wrong `line_count` for the edited entry.

---

### Phase 2: Assert the guards actually propagate to a deployed settings file [IN PROGRESS]

**Goal**: The existing scratch-tree propagation harness asserts the three env keys land in a
freshly-resynced `.claude/settings.json`, rather than the claim resting on a reading of
`deep_merge`.

**Tasks**:
- [ ] Before running anything, re-read `test-deploy-propagation.sh`'s target resolution and confirm
      it still deploys into a `mktemp` scratch repo discarded on exit. If it resolves any
      non-scratch target, STOP and report rather than running it.
- [ ] Add one assertion to `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh`
      in the shape of its existing assertions: after the real headless deploy, the scratch
      target's `.claude/settings.json` carries `env.GIT_TERMINAL_PROMPT == "0"`,
      `env.GIT_ASKPASS == ""` (an empty string, present as a key), and
      `env.GIT_SSH_COMMAND == "ssh -o BatchMode=yes"`.
- [ ] Run the source-store copy of the harness directly —
      `bash agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` — never the
      deployed `.claude/scripts/tests/` mirror, which is a pre-edit copy of this very file and
      would prove nothing about the change (this is the phase's declared true-read mechanism).
      Use the bounded-wait idiom: `timeout 540 bash ...` with the Bash tool `timeout` raised to
      600000ms, per `context/patterns/external-process-wait.md` Rule 1.
- [ ] If the empty-string `GIT_ASKPASS` assertion fails at the deployed-value layer, fall back to
      `"true"` in both Phase 1 files per the description's own stated alternative, and re-run.

**Timing**: 45 minutes

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: The harness is asserted to deploy only into a throwaway `mktemp` scratch git
repo (hence no `__WHOLE_TREE__` claim on this plan); confirm by reading its target resolution
before the first run, as the first task above requires.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` - one new assertion for the three env keys in the deployed scratch settings file

**Verification**:
- The harness exits 0 with the new assertion passing, run from the source-store copy.
- This phase's own in-dispatch obligation is the scoped touched-path check over its declared path —
  `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh`
  (measured selector output for that path: `test-consumer-freshness.sh`,
  `test-deploy-freshness.sh`, `test-deploy-orphans.sh`, `test-deploy-propagation.sh`,
  `test-run-all-shared-fixture.sh`) — plus explicit deferral of the complete gate set to the
  orchestration close (`context/contracts/batch-gate-stage.md`). This phase does not invoke an
  independent full battery.
- Deployed-vs-source freshness for `core` and `lean` is already non-green at the starting commit
  (`6c77ec42c`) per this dispatch's own deploy-freshness block, which reports `core` stale before
  any edit here; no criterion in this plan asserts a clean pass on a deployed-vs-source drift gate,
  and that gate is discharged by the orchestration's Inter-Cycle Redeploy Checkpoint, not here.

## Testing & Validation

- [ ] Both settings JSON files parse.
- [ ] `generate-context-line-counts.sh --check` clean for the edited lean entry.
- [ ] The enumerated Phase 1 suite set passes under a direct source-store `run-all.sh --only` run.
- [ ] `test-deploy-propagation.sh` passes, including the three new env-key assertions, run from the
      source-store copy.

## Artifacts & Outputs

The five edited files enumerated in the two phases' `Files to modify` blocks (plus the contingency
lean `README.md`). No new file is created by this plan.

## Rollback/Contingency

Every edit is additive and small; the ordinary path is to revert the specific hunk. If the working
tree must be reverted wholesale, take a durable checkpoint first per
`context/contracts/recovery.md`'s rollback rung (including its out-of-scope override flag), never a
bare precautionary `git-snapshot.sh`. Behavioural rollback is a key removal from
`merge-sources/settings-hooks.json`, after which already-deployed repos keep the key until it is
removed from their own `.claude/settings.json` — `deep_merge` does not self-heal a removed key, so
that cleanup is a deliberate follow-up, not automatic.
