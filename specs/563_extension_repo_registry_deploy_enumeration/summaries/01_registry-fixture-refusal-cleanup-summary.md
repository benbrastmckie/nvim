# Implementation Summary: Extension Repo Registry — Fixture Refusal and Prune Trigger

- **Task**: 563 - Extension repo registry deploy-enumeration unusability
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T21:38:48Z
- **Completed**: 2026-11-30T22:00:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_registry-fixture-refusal-prune-trigger.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The cross-repo extension registry at `~/.local/share/nvim/neotex-ai/extension-repo-registry.json`
had accumulated 26,353 rows, of which 26,338 were test-fixture residue (`/tmp`-anchored agent
scratchpad and `mktemp -d` deploy-fixture trees), making it unusable as a deploy-enumeration
source. All three plan phases landed: a write-time refusal predicate stops new fixture rows from
being registered, a relocated prune trigger self-heals whatever the predicate misses, and a
one-shot operator command cleared the existing backlog. The live registry now holds 14 reachable
real repositories.

## What Changed

- `lua/neotex/plugins/ai/shared/extensions/repo_registry.lua` — added `M.is_test_fixture(project_dir)`,
  a pure predicate matching three measured fixture-generator path-segment markers (`mktemp -d`'s
  `tmp.XXXXXXXXXX` template, an agent session's `claude-<digits>` segment, Neovim's own
  `nvim.<user>` temp directory); wired into `M.upsert()` immediately after the existing
  `M.is_host_repo` check with the identical non-fatal `return true, nil` shape. Added a
  module-local `pruned_this_session` gate so `M.list()` runs `M.prune_unreachable()` at most
  once per Neovim session and returns the pruned list as an additive second return value;
  `M.read()` and `M.prune_unreachable()`'s own bodies are unchanged (confirmed by diff). Added
  an `ONE-OFF CLEANUP` header-comment block documenting the operator command and the measured
  pre-/post-run figures.
- `lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua` — new adjacent plenary spec
  (12 cases), isolated from the operator's live registry via an `XDG_DATA_HOME` redirect +
  `package.loaded` purge + re-require per test. Covers the refusal predicate (all three patterns,
  plus false-cases), the write-path in both directions, the session-gated prune trigger
  (first-call prunes and reports, second call does not re-sweep), the `prune_unreachable()`
  regression guard, and `M.read()`'s no-stat-sweep/no-write invariant.
- `lua/neotex/plugins/ai/claude/commands/picker/init.lua` — `Global Update`'s `M.list()` call
  site now captures `rows, pruned_on_read` and merges `pruned_on_read` with the pre-existing
  `unreachable`-derived floor list into one reporting list, so every pruned path is still
  surfaced in one message in the new normal case.
- Runtime state (not a repo artifact): the live registry at
  `~/.local/share/nvim/neotex-ai/extension-repo-registry.json` was reduced from 26,353 rows to
  14 via one operator-run `prune_unreachable()` invocation, documented in the module's own header
  rather than scripted automatically.

## Decisions

- Adopted the research report's combination: write-time refusal as the primary fix (the leak was
  active, growing ~84x in three weeks) plus the prune-trigger relocation as a self-healing
  backstop for whatever the predicate's pattern list misses.
- The refusal predicate keys on fixture-generator path-segment markers, never a bare `/tmp`
  prefix test — rejected because it would refuse a legitimate `/tmp`-sited project and miss a
  fixture rooted under a redirected `TMPDIR`.
- The prune trigger moved to `M.list()` behind a once-per-session module-local boolean, not into
  `M.read()` (the hot path on every extension load) and not a persisted timestamp file.
- The one-off cleanup is a documented operator command, never a scripted auto-run, and never
  touches a committed file.

## Plan Deviations

- Phase 1: the spec's "ordinary project directory" write-path case deliberately does not nest
  under the `vim.fn.tempname()`-derived XDG_DATA_HOME, because `tempname()` itself returns a
  `nvim.<user>`-segmented path that is itself fixture-shaped under the predicate's own pattern
  (c); a separate, non-fixture-shaped path is used instead.
- Phase 2: the prune-trigger spec cases use a third, separate `temp_projects_root` base for the
  same reason; Phase 1's "ordinary project directory" case additionally needed
  `vim.fn.mkdir()` added retroactively, since Phase 2's session-gated prune made `M.list()`
  check `isdirectory()` for the first time. A fourth spec case (`M.read()`'s no-stat-sweep/
  no-write invariant) was added beyond Phase 2's own itemized task list, matching the plan's
  Testing & Validation checklist.
- No other deviations; all three phases otherwise followed the plan as written.

## Impacts

- The registry is now viable as a deploy-enumeration source for any future consumer (a
  before/after measurement, a fleet-wide sweep, a control set) — the immediate known workaround
  (the orphan-sweep plan's filesystem-enumeration fallback) remains valid but is no longer the
  only option.
- `Global Update` in the extension-management picker continues to work unchanged from the
  operator's perspective, with its pruned-repo reporting now sourced from the session-gated
  sweep rather than solely from its own floor call.
- One finding logged outside this task's scope: `test-deploy-orphans.sh` (one of Phase 2's named
  verification suites) failed on two runs during this dispatch, root-caused via `git status` to
  a concurrent sibling task's (338) in-flight uncommitted edit to
  `agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh` bleeding into that suite's
  scratch-repo clone — not a regression from this task's disjoint files, and not fixed here
  (outside this task's `.claude/**`/`agent-system/**`-excluded Non-Goals).

## Follow-ups

- None required for this task's own scope. A future differently-named fixture generator would
  still need a new pattern added to `M.is_test_fixture`, but the relocated prune trigger already
  self-heals whatever such a gap misses in the meantime.

## References

- `specs/563_extension_repo_registry_deploy_enumeration/plans/01_registry-fixture-refusal-prune-trigger.md`
- `specs/563_extension_repo_registry_deploy_enumeration/reports/01_registry-fixture-pollution-and-prune-trigger.md`
- `lua/neotex/plugins/ai/shared/extensions/repo_registry.lua`
- `lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua`
- `lua/neotex/plugins/ai/claude/commands/picker/init.lua`
