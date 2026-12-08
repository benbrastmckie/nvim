# Implementation Plan: Task #788

- **Task**: 788 - lean-lsp hook matcher and header
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/788_lean_lsp_hook_matcher_and_header/reports/01_lean_lsp_hook_matcher_and_header.md
- **Artifacts**: plans/01_lean-lsp-hook-matcher-header.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Drop `"matcher": "startup"` from the lean-lsp `SessionStart` registration so the registrar fires
on every session source (`startup`, `resume`, `clear`, `compact`), mirroring the matcher-less
sapience registrar already shipped in the same `hooks.SessionStart` array; make the installer's
idempotency check matcher-aware so an already-installed machine is repaired in place rather than
reported as a no-op; and rewrite the two false statements in the hook's header so it describes
what the hook actually does. Edits land in the source store (`agent-system/extensions/lean/**`),
then a redeploy and a live-settings repair run.

### Research Integration

The report settles the DECIDE question: drop the matcher outright, rejecting the pipe-alternated
narrowing (`startup|resume|clear`) and the second-trigger-point alternative. Decisive evidence:
the sapience sibling in the same array already runs matcher-less while doing strictly more
unconditional per-event work (a cross-project reap pass), so a `compact`-triggered lean-lsp
invocation costs one idempotent no-op subprocess pair. The report also surfaces the gotcha Phase 2
fixes: `merge_session_start_entry()` keys idempotency on the command string alone and never
inspects `matcher`, so a plain rerun leaves a stale entry while printing `(no-op)`.

### Premise Re-Validation

Re-measured at plan time against live state, not inherited from the description:

- Both `~/.claude/settings.json` and `~/.dotfiles/config/claude/settings.json` hold a three-entry
  `hooks.SessionStart` array: sleep-inhibitor (no matcher), lean-lsp (`"matcher": "startup"`),
  sapience (no matcher). **Confirmed unchanged** from description and report.
- `.claude-extensions.json`'s `extensions.lean.source_dir` resolves to
  `/home/benjamin/.config/nvim/agent-system/extensions/lean` — **confirmed**, both edit targets
  exist on this filesystem.
- The hook's header lines 4 and 10-11 carry the two false statements verbatim as described.
  **Confirmed.**
- `.claude/hooks/lean-lsp-register-project.sh` and
  `.claude/scripts/install-lean-lsp-session-hook.sh` are currently **byte-identical** to their
  source-store originals (`diff -q` clean). Consequence for sequencing: Phases 1-2 necessarily
  introduce deployed-vs-source drift that only Phase 3's redeploy clears.
- The `lean4`-scoped `plan-authoring-gate-collisions.md` context entry does **not** match this
  dispatch's `task_type: meta`; zero plan-authoring gotcha files apply.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |

Phases 1 and 2 touch disjoint files and can run in parallel.

### Phase 1: Rewrite the hook header to describe actual firing behavior [COMPLETED]

**Goal**: Every sentence in `lean-lsp-register-project.sh`'s header is true of the matcher-less
registration Phase 2 installs.

**Tasks**:
- [x] Rewrite header line 4's `Fires on every session start (matcher "startup").` to state that
      the hook fires on every `SessionStart` source (`startup`, `resume`, `clear`, `compact`),
      carrying no matcher — removing the contradiction, not deleting one clause. *(completed)*
- [x] Name the sapience sibling (`sapience-mcp-register-project.sh`, same array, likewise
      matcher-less) as the precedent being matched, so a future reader diffing the two blocks
      reads the absent matcher as a decision rather than an oversight. *(completed)*
- [x] Keep the zero-manual-steps fresh-worktree sentence (lines 10-11) and make it
      unconditionally true: with no source excluded, a fresh checkout's first session registers
      regardless of how it opened. Do not delete the claim — it is the acceptance case. *(completed)*
- [x] Leave the Stable-path invariant, snapshot-trap, and Contract paragraphs untouched — all
      three remain accurate and the snapshot trap is still load-bearing. Change no executable line. *(completed: verified unchanged below set -uo pipefail)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The selector returns `test-lint-hook-registration-paths.sh` as the single
covering suite for this path, and the edit is comment-only, so that suite plus `bash -n` covers
it without a wider battery.

**Scope Hypothesis**: Exactly one file, leading comment block only. Confirm at HEAD that line 4
and lines 10-11 still read as quoted, and that post-edit `git diff` shows no change below the
`set -uo pipefail` line.

**Files to modify**:
- `agent-system/extensions/lean/hooks/lean-lsp-register-project.sh` - header comment block only

**Verification**:
- `bash -n agent-system/extensions/lean/hooks/lean-lsp-register-project.sh` exits 0.
- `bash .claude/scripts/tests/run-all.sh --only test-lint-hook-registration-paths.sh` passes.
- No line in the file claims `startup`-gated firing.
- Deployed-vs-source drift gates (`verify-deploy.sh --only-gate 3`, plus the deployed-tree mirror
  comparisons) are **deferred by name to Phase 3**, which declares `__WHOLE_TREE__` and
  redeploys. An absolute clean pass is not this phase's criterion: it necessarily creates that
  drift, the two trees having been byte-identical at the starting commit.

---

### Phase 2: Drop the matcher and make the installer's idempotency check matcher-aware [COMPLETED]

**Goal**: `install-lean-lsp-session-hook.sh` writes a matcher-less entry, repairs a stale
matcher-bearing one in place, and says nothing false in its own prose.

**Tasks**:
- [x] In `merge_session_start_entry()`, change the appended template from
      `{"matcher": "startup", "hooks": [...]}` to `{"hooks": [...]}`. *(completed)*
- [x] Make the idempotency test matcher-aware — three cases, not two: (a) no entry for this
      command, append the matcher-less template; (b) an entry already carrying **no** `matcher`
      key, true no-op, print `(no-op)`; (c) an entry that **does** carry a `matcher` key, repair
      in place by deleting that key, printing a distinct line naming the repair (not `(no-op)`,
      which would be false). *(completed: verified against three scratchpad fixtures)*
- [x] Give the repair path its own `--dry-run` branch, so a dry run on an already-installed
      machine reports the repair it would make. *(completed)*
- [x] Reword every prose string asserting matcher-gated firing: both
      `SessionStart(matcher=startup)` messages, the header's "automatic in EVERY session" framing
      where it leans on the old matcher, the idempotency-guarantee comment (which must now also
      cover the matcher repair), and the closing "at the start of every session" line. *(completed)*
- [x] Leave `remove_session_start_entry()` unchanged — it matches the same command string and
      drops the whole entry, matcher included, so `--remove` already behaves correctly. *(completed: verified unchanged)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: The selector returns `__FULL_SWEEP__` for this path — no suite maps it by
class — so the covering surface is named gate-side instead: gate 21 (hook registration path lint)
plus gate 22 (shellcheck lint) are the only checks that read this script's shape.

**Scope Hypothesis**: One file; the matcher appears at two prose sites (lines 101, 111) and one jq
template (line 108). Confirm the exact set at HEAD with
`grep -n 'matcher\|startup\|every session' agent-system/extensions/lean/scripts/install-lean-lsp-session-hook.sh`
rather than trusting these numbers, and re-grep after editing.

**Files to modify**:
- `agent-system/extensions/lean/scripts/install-lean-lsp-session-hook.sh` - matcher-less jq
  template, three-way matcher-aware idempotency branch, dry-run branch for the repair case, prose
  rewritten at the five sites above

**Verification**:
- `bash -n agent-system/extensions/lean/scripts/install-lean-lsp-session-hook.sh` exits 0.
- `bash .claude/scripts/verify-deploy.sh --only-gate 21,22 --skip-unchanged` passes.
- Branch exercise against three scratchpad fixtures (no lean-lsp entry; a matcher-less entry; a
  `"matcher": "startup"` entry), each run `--dry-run` then for real, asserting append / `(no-op)` /
  repair respectively, and a true no-op on a second real run. Never the user's live settings files
  — those are Phase 3.
- No line in the script writes a `matcher` key into an entry it creates.
- Deployed-vs-source drift gates are **deferred by name to Phase 3**, same reasoning as Phase 1;
  this phase claims no absolute clean pass on them.

---

### Phase 3: Redeploy, repair live settings, and verify acceptance [COMPLETED]

**Goal**: The corrected hook and installer are deployed, both live settings files carry a
matcher-less lean-lsp entry, and the acceptance bar is measured rather than asserted.

**Tasks**:
- [x] Snapshot both settings files' arrays to the scratchpad
      (`jq '.hooks.SessionStart' "$HOME/.claude/settings.json"` and the dotfiles equivalent) —
      these are outside the repository and `git` cannot restore them. *(completed)*
- [x] `bash .claude/scripts/deploy-headless.sh`, then confirm `diff -q` clean between both edited
      source files and their deployed mirrors. *(completed: deploy-headless.sh reported
      RESULT=landed_verify_clean; diff -q clean on both files)*
- [x] `bash .claude/scripts/install-lean-lsp-session-hook.sh --dry-run` and confirm it reports the
      matcher repair for both settings files, not `(no-op)` — the live proof that Phase 2's branch
      works on real state, and the step that would have silently done nothing before the fix.
      *(completed: both files reported the repair)*
- [x] Run the installer for real; confirm both files' lean-lsp entry has no `matcher` key while
      the sleep-inhibitor and sapience entries are untouched and in their original order.
      *(completed: both files 3 entries, original order, matcher dropped on lean-lsp only)*
- [x] Re-run once more; confirm a genuine `(no-op)` for both files. *(completed)*
- [x] Measure the acceptance proxy in a Lean project with no `~/.claude.json` entry: invoke
      `bash $HOME/.claude/hooks/lean-lsp-register-project.sh` there, confirm it registers and emits
      the restart notice, then that `verify-lean-mcp.sh` passes and a second invocation returns
      bare `{}`. If no un-registered Lean project exists, create the condition by removing one
      project's entry (snapshotting first) rather than skipping the measurement. *(completed: used
      /home/benjamin/Projects/Logos/Hardware, genuinely unregistered -- no project-deletion fixture
      needed)*
- [x] Note in the implementation record that the "fires on `clear`/`resume`" half of acceptance is
      established by the registration shape (no matcher = no source excluded) plus the live
      dry-run/real-run evidence, not by observing a `clear` event in-session — the snapshot trap
      the header documents makes same-session observation unreliable. *(completed: see this
      phase's own handoff and summary)*
- [x] Commit the two source-store edits with targeted, explicit-file-list staging. Do not stage
      `agent-system/extensions/sapience/settings-fragment.json` or any other path the dispatch's
      dirty-tree warning named. *(completed: landed per-phase in the Phase 1 and Phase 2 closing
      commits per the Commit-Per-Green-Substep Mandate, each via git-commit-phase.sh's own
      Containment Self-Check; no edit to agent-system/extensions/sapience/** staged)*

**Timing**: 0.5 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes `deploy-headless.sh`, regenerating the whole deployed tree

**Verification**:
- `diff -q` clean between both edited source files and their deployed mirrors.
- Both settings files: `jq '[.hooks.SessionStart[] | select([.hooks[].command] | any(test("lean-lsp-register-project"))) | has("matcher")]'`
  returns `[false]`.
- Both files retain exactly three entries in original order, sibling commands unchanged.
- A second installer run reports `(no-op)` for both files.
- `verify-lean-mcp.sh` passes in the previously-unregistered Lean project; the hook returns bare
  `{}` on re-invocation there.
- No surviving claim of `startup`-gated firing in either edited file.
- Scoped touched-path check:
  `bash .claude/scripts/verify-touched.sh agent-system/extensions/lean/hooks/lean-lsp-register-project.sh agent-system/extensions/lean/scripts/install-lean-lsp-session-hook.sh`
  passes. The complete gate set — including the drift gates Phases 1 and 2 deferred here by name —
  is **explicitly deferred to the orchestration close** under `/orchestrate`, not run
  independently as this phase's own criterion. A standalone, non-orchestrated run of this phase
  discharges the complete set directly instead.

## Testing & Validation

- [x] `bash -n` clean on both edited source files. *(completed)*
- [x] `test-lint-hook-registration-paths.sh` passes (Phase 1's resolved suite). *(completed)*
- [x] `verify-deploy.sh --only-gate 21,22 --skip-unchanged` passes (Phase 2's named gates). *(completed)*
- [x] All three installer branches (append / no-op / repair) demonstrated against fixtures, each
      idempotent on a second run. *(completed)*
- [x] Live `--dry-run` reports a repair, not a no-op, on the already-installed machine. *(completed)*
- [x] Both settings files' lean-lsp entry has no `matcher` key; sibling entries untouched. *(completed)*
- [x] `verify-lean-mcp.sh` passes in a Lean project that had no prior `~/.claude.json` entry. *(completed)*
- [x] Hook returns bare `{}` when the entry already matches. *(completed)*
- [x] No sentence in the hook's header is falsified by the installed registration. *(completed)*
- [x] Deployed mirrors byte-identical to source after redeploy. *(completed)*

## Rollback/Contingency

Source-store edits revert with a targeted `git checkout` of the two files from `HEAD` plus a
redeploy. The live settings files are outside `git`: restore from the Phase 3 scratchpad snapshot
with `jq`, or run `install-lean-lsp-session-hook.sh --remove` followed by a reinstall from the
reverted source — the fallback the report validated as correct, since `--remove` matches on the
command string and drops the whole entry, matcher included.
