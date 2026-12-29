# Phase 2 Recurring Cost Measurement

## `rules/nix.md` byte delta

| | bytes |
|---|---|
| BEFORE (at HEAD, before Phase 2 edits) | 8401 |
| AFTER (with the new "Clean Tree Before a Rebuild" subsection) | 9539 |
| **Delta** | **+1138 bytes** |

Line count: 284 (plan-time baseline) -> 311 lines after the edit.

This file carries a recurring cost (EFFICIENCY CLASS c): it is auto-loaded via its `paths:
**/*.nix` frontmatter whenever a `.nix` file is touched by any agent in any consuming repository.

## `nix-preflight.sh` before/after timing

Three timed invocations each, by source-store path, run from
`/home/benjamin/.config/nvim` (no `flake.nix` present here, so the new check's `git status`
subprocess never executes in this repository — the timing reflects the cheapest case; a
flake-bearing consuming repository pays one extra `git status --porcelain` call only when both
`.git` and `flake.nix` exist):

| Run | BEFORE | AFTER |
|---|---|---|
| 1 | 5 ms | 5 ms |
| 2 | 5 ms | 5 ms |
| 3 | 6 ms | 5 ms |

No measurable timing delta in this repository (no `flake.nix`, so the new branch's `git status`
call is skipped entirely). The three pre-existing verdict lines are byte-identical before and
after (see `scripts/nix-preflight.sh`'s own `command -v nix`, `No flake.nix found`, and
`Preflight OK` lines — unmodified by this edit).

File size: 1369 bytes (before) -> 2443 bytes (after); 43 lines -> 60 lines.

## Six-condition probe (non-fatal, exit-0-in-all-six requirement)

Run against a disposable scratch git repo
(`/tmp/claude-1000/s/655207660217/scratchpad/nix-preflight-probe*`, cleaned up after the probe),
never this repository:

| Condition | New check fires? | Exit code |
|---|---|---|
| Clean tree, `.git` + `flake.nix` present | No | 0 |
| Untracked `.nix` present | Yes (`?? new-module.nix`) | 0 |
| Modified (tracked) `.nix` present | Yes (` M configuration.nix`) | 0 |
| Only `.claude-extensions.json` dirty | No (filter is `*.nix`/`flake.lock` only) | 0 |
| No `.git` | No (outer guard requires `.git`) | 0 |
| `.git` present, no `flake.nix` | No (outer guard requires `flake.nix`; pre-existing "No
  flake.nix found" NOTE still fires) | 0 |

All six conditions: `exit 0`, `warnings` never incremented by the new check, three pre-existing
verdict branches untouched.

## Phase 2 verification-tier discharge note

`verify-deploy.sh --skip-slow --only-gate 3,4` reported 1 of 3 checks failed. Breaking that down
via `check-extension-docs.sh` directly: the ONLY two findings under `[nix]` are "deployed script
content drift (deployed != extension source): scripts/nix-preflight.sh" and "deployed rule
content drift (deployed != extension source): rules/nix.md" — exactly the deployed-vs-source
drift gate the plan's own Phase 2 Verification bullet names as deferred to Phase 3's redeploy.
No other doc-lint finding exists for `[nix]`, and the task-reference lint (gate 4) passed
cleanly. `shellcheck` on `nix-preflight.sh` is clean (see Phase 2 task notes). Phase 2's own
dischargeable scope is therefore satisfied; the drift finding is deferred by name, not forgiven,
to Phase 3.
