# Implementation Summary: Task #908

- **Task**: 908 - Fail fast git credential prompt in agent shells
- **Status**: [COMPLETED]
- **Started**: 2026-12-21T22:00:00-08:00
- **Completed**: 2026-12-21T22:45:00-08:00
- **Effort**: 1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_fail-fast-git-credential-prompt.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added `GIT_TERMINAL_PROMPT=0`, `GIT_ASKPASS=""`, and `GIT_SSH_COMMAND="ssh -o BatchMode=yes"` to
both of core's settings generators, so any agent shell, in any deployed repository, now gets an
immediate git error on a missing credential instead of hanging behind a graphical askpass dialog.
Added one diagnostic bullet to the lean extension's build-hang guidance naming the
git/ssh-descendant-at-zero-CPU signature, and added a propagation assertion to
`test-deploy-propagation.sh` proving the three keys actually reach a freshly-deployed
`.claude/settings.json`.

## What Changed

- `agent-system/extensions/core/merge-sources/settings-hooks.json` — new top-level `env` object
  with the three guards (the file that reaches every already-deployed repository on resync).
- `agent-system/extensions/core/root-files/settings.json` — same three keys added to its existing
  `env` block (first-deploy population).
- `agent-system/extensions/lean/context/project/lean4/operations/long-builds.md` — new passive
  "descendant process check" bullet (a `git`/`ssh`/`git-remote-https` descendant of the holder PID
  at zero accumulated CPU is a credential prompt, not a lock) and a count-free reword of "The
  liveness caveat" subsection's opening sentence (was "All four checks", now "These checks" — a
  fifth bullet made the count stale).
- `agent-system/extensions/lean/index-entries.json` — regenerated `line_count` for the edited
  `long-builds.md` entry (239 -> 244).
- `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` — new "Assertion I":
  after a real headless deploy into a scratch target, asserts the deployed
  `.claude/settings.json` carries `env.GIT_TERMINAL_PROMPT == "0"`, `env.GIT_ASKPASS` present as
  an empty string, and `env.GIT_SSH_COMMAND == "ssh -o BatchMode=yes"`.

## Decisions

- Edited `merge-sources/settings-hooks.json` rather than only `root-files/settings.json`: the
  latter is install-once and never reaches an already-deployed repository (confirmed by research
  and re-confirmed live this dispatch); the merge source is what deep-merges additively into the
  existing fleet on resync.
- No `GIT_ASKPASS` fallback to a no-op `"true"` program was needed: the empty-string value
  survives end-to-end (JSON string, env-block pass-through, and git's own NULL-only check in
  `prompt.c`), confirmed by the new Assertion I passing on the first run.

## Plan Deviations

- **Phase 1 and Phase 2** both close `[COMPLETED WITH EXCLUSIONS]` rather than `[COMPLETED]`:
  `test-deploy-propagation.sh`'s overall exit (and, by extension, Phase 1's enumerated 17-suite
  `run-all.sh --only` run, which includes that same suite) cannot reach a clean exit 0 because of
  a pre-existing, unrelated regression: `deploy-headless.sh` exits 3 (`landed_verify_red`) on
  every deploy in this harness, since `verify-deploy.sh`'s gate 4 (task-reference lint) reports 3
  findings in `agent-system/extensions/core/scripts/tests/test-git-commit-phase.sh` (its own
  `--task 999` fixture literals, lines 36/72/98) that its surrounding `task-ref-ok:begin`/`:end`
  exemption block fails to cover despite the lines being well within its declared range. This was
  confirmed present at this task's own Starting Commit (`6c77ec42c`) via a detached worktree diff
  (the fixture file and the task-reference-lint library are both byte-identical since that
  commit), and traced via `git log` to `078070af8` ("task 814 phase 1: mechanize the plan linkage
  self-check in git-commit-phase.sh"), confirmed an ancestor of the starting commit. The new
  env-key assertions (Assertion I) pass cleanly against the deployed file read directly from disk,
  independent of `deploy-headless.sh`'s exit code. Full `#### Reasoned Exclusions` records are in
  the plan under both phases. Recorded via `issue-record.sh` (class: "pre-existing unrelated
  regression blocks clean suite exit", severity: costly) rather than fixed here — the fixture and
  lint library are outside this task's `file_scope` and unrelated to git-credential handling.

## Verification

- Build: N/A (no code build in this stack)
- Tests: Partial — `jq . <file>` clean on both settings files;
  `generate-context-line-counts.sh --check` clean for the edited lean entry; the enumerated
  Phase 1 suite set passed 15/17 (the one unexpected failure is the documented pre-existing
  regression above; the other is independently rostered `EXPECTED` in `known-failures.txt`); the
  new `test-deploy-propagation.sh` Assertion I sub-checks (3/3) passed when the harness was run
  directly from the source-store copy per its own true-read mechanism.
- Files verified: Yes

## Impacts

- Every already-deployed repository picks up the three guards on its next resync; a brand-new
  deploy already carries them via `root-files/settings.json`.
- Agents working `lake build`-adjacent hangs now have a documented, checkable signature
  distinguishing a credential prompt from a genuine Lake workspace lock.
- The pre-existing `test-deploy-propagation.sh`/gate-4 regression (unrelated to this task) now has
  a recorded, evidenced issue entry for a future task to pick up.

## Follow-ups

- A future task should fix `test-git-commit-phase.sh`'s `task-ref-ok` exemption block so its
  `--task 999` fixture literals (lines 36, 72, 98) are actually recognized by
  `check-task-references.sh`, clearing the pre-existing `landed_verify_red` regression this task
  worked around via documented exclusions.

## References

- specs/908_fail_fast_git_credential_prompt_in_agent_shells/reports/01_fail-fast-git-credential-prompt.md
- specs/908_fail_fast_git_credential_prompt_in_agent_shells/plans/01_fail-fast-git-credential-prompt.md
