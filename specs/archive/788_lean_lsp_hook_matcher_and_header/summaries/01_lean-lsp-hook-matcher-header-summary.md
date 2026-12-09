# Implementation Summary: Task #788

- **Task**: 788 - lean-lsp hook matcher and header
- **Status**: [COMPLETED]
- **Started**: 2026-12-08T17:55:00Z
- **Completed**: 2026-12-08T18:46:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_lean-lsp-hook-matcher-header.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Dropped `"matcher": "startup"` from the lean-lsp `SessionStart` registration so the registrar
fires on every session source (`startup`, `resume`, `clear`, `compact`), mirroring the
matcher-less sapience registrar already in the same `hooks.SessionStart` array; made the
installer's idempotency check matcher-aware (append / true no-op / repair-in-place) so an
already-installed machine is corrected rather than silently reported as up to date; and rewrote
every prose site in both the hook and the installer that falsely asserted `startup`-gated
firing. Edits landed in the source store, were redeployed, and both live settings files
(`~/.claude/settings.json`, `~/.dotfiles/config/claude/settings.json`) were repaired and
re-verified against live state.

## What Changed

- `agent-system/extensions/lean/hooks/lean-lsp-register-project.sh` — header rewritten: line 4
  no longer claims `startup`-matcher-gated firing; names the sapience sibling as the matcher-less
  precedent being matched; strengthens the zero-manual-steps fresh-worktree sentence to be
  unconditionally true regardless of session-open source. No executable line changed.
- `agent-system/extensions/lean/scripts/install-lean-lsp-session-hook.sh` —
  `merge_session_start_entry()` now appends a matcher-less template and branches three ways
  (no entry -> append; matcher-less entry -> true no-op; matcher-bearing entry -> repair in
  place, dropping the stale key), with its own `--dry-run` reporting the repair distinctly from
  a no-op. Every prose site asserting matcher-gated firing reworded (header, idempotency
  comment, both install-time messages, closing line). `remove_session_start_entry()` left
  unchanged.
- `~/.claude/settings.json`, `~/.dotfiles/config/claude/settings.json` (outside the repository,
  not git-tracked) — the lean-lsp `SessionStart` entry in both files repaired: the stale
  `matcher` key dropped, 3 entries retained in original order, sleep-inhibitor and sapience
  siblings untouched.

## Decisions

- Verified `verify-deploy.sh --only-gate 21,22`'s PASS actually covered the new source-store
  edits (not stale deployed copies) by reading each lint script's own root-resolution code
  first — both `lint-shellcheck.sh` and `lint-hook-registration-paths.sh` scan
  `agent-system/extensions/` directly, confirming the Phase 2 gate run was a true discharge even
  before the Phase 3 redeploy.
- Exercised the three installer branches (append / no-op / repair) by extracting
  `merge_session_start_entry()`'s function body to a scratchpad file and sourcing it against
  fixture JSON files, since the installer's `LIVE_SETTINGS`/`DOTFILES_SETTINGS` paths are
  hardcoded to `$HOME` and offer no fixture override — this kept the branch exercise off live
  settings as the plan required, while still exercising the real function body.
- The acceptance proxy ("fires on `clear`/`resume`") is established by the registration shape
  (no matcher key excludes no source) plus live dry-run/real-run repair evidence, not by
  observing an actual `clear` event in this same session — the header's own documented
  session-start snapshot trap makes same-session observation unreliable.

## Plan Deviations

- None (implementation followed plan). A genuinely unregistered Lean project
  (`/home/benjamin/Projects/Logos/Hardware`) already existed, so the plan's fallback
  (manufacture the condition by deleting an existing project's registration) was not needed.

## Verification

- Build: N/A (shell scripts; `bash -n` clean on both edited files)
- Tests: Passed — `test-lint-hook-registration-paths.sh` (Phase 1), `verify-deploy.sh
  --only-gate 21,22 --skip-unchanged` (Phase 2), `verify-touched.sh --task-dir ...` over both
  touched paths (102/102 shell suites passed via the mapped suite; the installer path had no
  mapped suite/class and was recorded OWED to `records/full-sweep-owed.jsonl`, deferred to the
  once-per-batch `verify-deploy.sh` close per the dispatch's Batch Gate Deferral directive — this
  path was independently covered within this dispatch by the gate-21/22 run and the live
  acceptance measurement below).
- Files verified: Yes — `diff -q` clean between both edited source files and their deployed
  mirrors after redeploy.
- Live acceptance: `install-lean-lsp-session-hook.sh --dry-run` reported the repair (not a
  no-op) on first run against the already-installed machine; the real run repaired both settings
  files (`jq` confirms `has("matcher")` is `false` for the lean-lsp entry in both, 3 entries in
  original order); a second real run reported a genuine `(no-op)` for both.
  `verify-lean-mcp.sh` passed in `/home/benjamin/Projects/Logos/Hardware` (previously
  unregistered); the hook returned bare `{}` on re-invocation there.

## Impacts

- Every session opened via `clear`, `resume`, or `compact` inside a Lean project directory now
  gets lean-lsp registered/repaired automatically, closing the gap the research report measured
  (fallback to compiled `lake env lean` probes in sessions that never fired the `startup`-only
  registrar).
- An already-installed machine (stale `matcher`-bearing entry from before this fix) self-heals
  on the next installer run rather than being permanently stuck, since the idempotency check no
  longer mistakes a stale entry for an up-to-date one.

## Follow-ups

- None.

## References

- Plan: specs/788_lean_lsp_hook_matcher_and_header/plans/01_lean-lsp-hook-matcher-header.md
- Report: specs/788_lean_lsp_hook_matcher_and_header/reports/01_lean_lsp_hook_matcher_and_header.md
- Handoffs: specs/788_lean_lsp_hook_matcher_and_header/handoffs/phase-{1,2,3}-handoff-*.md
