# Implementation Plan: Extension Repo Registry — Fixture Refusal and Prune Trigger

- **Task**: 563 - Extension repo registry deploy-enumeration unusability
- **Status**: [IMPLEMENTING]
- **Effort**: 3.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/563_extension_repo_registry_deploy_enumeration/reports/01_registry-fixture-pollution-and-prune-trigger.md
- **Artifacts**: plans/01_registry-fixture-refusal-prune-trigger.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/neovim-lua.md
- **Type**: neovim
- **Lean Intent**: false

## Overview

The cross-repo extension registry (`~/.local/share/nvim/neotex-ai/extension-repo-registry.json`)
is unusable as a deploy-enumeration source because test-fixture directories are registered on
every extension load and never removed. This plan adopts the COMBINATION the research report
recommends: a write-time refusal predicate inside `repo_registry.lua` that keys on the fixture
generators' own path-segment markers (stopping the leak at the cause), plus relocation of the
already-built `M.prune_unreachable()` trigger from the interactive-picker-only click path onto a
session-gated call inside `M.list()` (self-healing whatever the predicate misses). The existing
~26K stale rows are then cleared by one documented, operator-run `prune_unreachable()`
invocation against live runtime state — never a committed edit to the registry JSON. Done when
`M.upsert()` registers nothing for a fixture-shaped path, `M.list()` prunes dead rows once per
session, both behaviors are covered by an adjacent plenary spec, and the live registry holds only
reachable real repositories.

### Premise Re-Validation (Carried-Figure Discipline)

Every carried figure the dispatch flagged was checked against live state at plan time
(2026-11-30, starting commit `19253550854a9cc40ded47f869819e29aa366343`). Results stated
explicitly, including where they only confirm:

| Carried claim (source) | Plan-time measurement | Verdict |
|---|---|---|
| 313 entries / 311 `/tmp` / 2 real (description, 2026-11-08) | 26,351 / 26,336 / 15 | **Superseded** — ~84x growth; the leak is active |
| 26,335 / 26,320 / 15 (research report, earlier this session) | 26,351 / 26,336 / 15 | **Confirmed**, +16 rows since |
| 16 repos carry `.claude-extensions.json` vs 15 registered real repos | not re-run; registry's 15 real rows re-confirmed | Confirmed as the research report explains it (registry is a subset of manifest-carrying repos) |
| `M.upsert()` at `repo_registry.lua:114`, `M.is_host_repo` at `:46`, `M.read()` at `:57`, `M.prune_unreachable()` at `:182` | all four confirmed at those exact lines | **Confirmed unchanged** |
| `pcall(repo_registry.upsert, ...)` at `shared/extensions/init.lua:736` (description) | the call is at `init.lua:1170` | **Corrected** — the research report's `:1170` is right; the description's `:736` is stale |
| prune trigger at `picker/init.lua:343` inside `if #unreachable > 0 then` | confirmed at `:343`, gate confirmed | **Confirmed unchanged** |
| 4 fixture categories, `opencode-test` a sibling of `scratchpad`; `nvim.<user>` = 9 rows | the one `opencode-test` row is NESTED INSIDE a `scratchpad` path; `nvim.<user>` = 8 rows | **Refined** — 3 categories, not 4 (see Decisions) |
| "a registry refusal must never fail an otherwise-successful extension load" | confirmed: `M.is_host_repo` early-returns `true, nil`; call site is `pcall`-wrapped with that exact comment | **Confirmed** |
| "registry file is runtime state, not source-controlled" | confirmed: `~/.local/share/nvim/neotex-ai/`, 2.4 MB, not in-repo | **Confirmed** |
| Prior-art issue entry `iss_1794210505854_rff529` | research located it under `specs/archive/369_.../issues.jsonl`; not re-verified here | Carried from research |

Additional plan-time measurements the description and report did not carry:
- `M.list()` has **exactly one caller** in the whole repo: `picker/init.lua:306`.
- **26,337** of 26,351 rows name a non-existent directory. One of them is a genuine real repo
  (`/home/benjamin/Projects/sapience-app`), which is the regression-guard datapoint for
  "`prune_unreachable()` still removes genuinely-deleted real-repo rows".
- Gate 4 (task-reference lint) is **green** at the starting commit, so this plan's absolute
  verification criteria over that gate are safe (no baseline-relative phrasing needed).
- No `verification_scope` and no coupled-generated-surface declarations exist in
  `.claude-extensions.json`; no `index.json` entry references `lua/**`. Nothing is owed under
  the coupled-generated-surface obligation.

### Research Integration

The research report's four load-bearing conclusions are adopted directly: (1) write-time refusal
is the primary fix because growth is active, not residual; (2) a bare `/tmp` prefix test is
rejected as both over- and under-broad; (3) the predicate keys on the fixture generators' own
path-segment markers rather than an env-var opt-out, because no opt-out convention exists to
extend and the polluting call sites were never located; (4) `prune_unreachable()` needs no
rework — only a trigger. The report's explicit hand-off to this phase ("weigh a last-pruned
timestamp gate against moving the trigger into `M.list()` only versus a standalone maintenance
pass") is discharged in Decisions below.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's context; no roadmap consultation was performed
and no roadmap phases are included.

## Goals & Non-Goals

**Goals**:
- `M.upsert()` registers nothing for a path bearing a known test-fixture generator marker, using
  the same early-`return true, nil` shape as the existing host-repo exclusion, so the non-fatal
  load contract at `init.lua:1170` is preserved byte-for-byte.
- A legitimate project directory — including one a user genuinely keeps under `/tmp` — still
  registers normally.
- `prune_unreachable()` fires on the enumeration path without an operator clicking
  `Global Update`, at most once per Neovim session, and without putting a stat sweep or a write
  on the hot `M.read()` path.
- `Global Update` keeps reporting what was pruned, rather than silently losing that message once
  the prune moves earlier.
- Both behaviors are covered by `repo_registry_spec.lua`, isolated from the live registry.
- The live registry is reduced to reachable real repositories by a documented one-shot command.

**Non-Goals**:
- Locating or changing the call sites that spin up `/tmp`-rooted nvim sessions. The predicate is
  deliberately self-contained so no such coordination is needed.
- Introducing a test-mode environment variable or fixture-marker file convention.
- Any edit under `.claude/**` or `agent-system/extensions/**`. This is `lua/**`-only work.
- Committing the registry JSON, or any change to its on-disk schema.
- Rewriting `prune_unreachable()` itself — it is correct; only its trigger changes.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The predicate is reactive — a future differently-named fixture generator slips through | M | M | The relocated prune trigger still cleans it up on the next session's enumeration; the predicate costs one more pattern to extend |
| A false positive silently refuses a real project (e.g. a project directory literally named `scratchpad`) | M | L | The scratchpad pattern is anchored on an ancestor `claude-<uid>` segment, measured present on all 15 observed rows, not on the bare segment name; spec asserts a legitimate `/tmp`-sited project still registers |
| Moving the prune earlier makes `Global Update`'s "N unreachable repo(s) pruned" message stop firing | L | H (certain, if unhandled) | Phase 2 threads the pruned list out of `M.list()` as a second return value and merges it into the picker's existing message; the picker's own prune call stays as a floor |
| A stat sweep + write on every `M.read()` would be a real per-call cost at 26K rows | M | — (designed out) | `M.read()` is left pure; the sweep lives in `M.list()` behind a module-local once-per-session gate |
| A spec that exercises `M.upsert` would write to the operator's live registry | H | H (certain, if unhandled) | `vim.env.XDG_DATA_HOME` redirect + `package.loaded` purge + re-require, verified at plan time to work because `stdpath("data")` reads the env at call time, not at startup |
| The one-off cleanup touches live runtime state outside version control | M | L | Specified as an operator-confirmable one-shot command with a pre-run count and a post-run count, not an automatic script |
| A concurrent sibling task edits a shared file | L | L | Sibling scopes are all `agent-system/extensions/**`; this task's scope is `lua/neotex/plugins/ai/**` — disjoint. Re-read before edit per the territory contract regardless |

## Decisions

- **Both shapes, not one.** Shape (1) write-time refusal is primary (the leak is active at ~84x
  in three weeks); shape (2) prune-trigger relocation is retained as the self-healing backstop
  for whatever the predicate's pattern list misses. The description invited a combination on its
  merits; the measured growth rate is what earns it.
- **The refusal predicate keys on generator path-segment markers, and refuses the `/tmp` prefix
  test.** Adopted from the research report's own ruling. A prefix test rejects a legitimate
  `/tmp`-sited project and misses a fixture under a redirected `TMPDIR` — a pattern this very
  repository's tooling already uses. A segment-marker test survives the redirect, because
  `$TMPDIR/claude-1000/...` still carries the `claude-1000` segment.
- **Three patterns, not four.** The research report's category table listed `opencode-test` as a
  fourth sibling category; plan-time re-classification shows its single row is
  `/tmp/claude-1000/.../scratchpad/opencode-test/e2e_project` — already inside the scratchpad
  category. Measured partition of all 26,336 `/tmp` rows: 26,313 mktemp-shaped, 15 under an
  agent `claude-<uid>` session tree, 8 under `nvim.<user>`. Sum is exact; zero unclassified.
- **The prune trigger goes into `M.list()` behind a once-per-session gate — not `M.read()`, not
  a timestamp file, not a standalone maintenance pass.** `M.read()` is the hot path (every
  `upsert`, i.e. every extension load); putting a stat sweep plus a conditional 2.4 MB write
  there is the cost the research report flagged. `M.list()` is the cold enumeration path with
  exactly one caller today and is the path any future enumeration consumer must use anyway — so
  pruning there means enumeration is never served stale rows, which is the task's actual defect.
  A persisted last-pruned timestamp was rejected as new on-disk state for a sweep that costs ~15
  `isdirectory()` calls once the cleanup has run; a module-local boolean achieves the same
  bounding with no schema change. The picker's existing prune call is kept as a floor rather than
  consolidated, per the research report's own mitigation.
- **The one-off cleanup is a documented operator command, not a scripted auto-run.** Matches the
  dispatch's scope note. Its durable home is `repo_registry.lua`'s own header comment block,
  which already carries this module's decision documentation.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |

Phases within the same wave can execute in parallel.

### Phase 1: Write-time fixture refusal in `M.upsert()` [COMPLETED]

**Goal**: A path bearing a test-fixture generator marker registers nothing, while an ordinary
project path — including a legitimate one under `/tmp` — still registers, with the existing
non-fatal load contract unchanged.

**Tasks**:
- [x] Re-read `lua/neotex/plugins/ai/shared/extensions/repo_registry.lua` immediately before
      editing (concurrent siblings are live on this tree).
- [x] Add a module-local segment-splitting helper and a public
      `M.is_test_fixture(project_dir)` predicate, placed directly after `M.is_host_repo`, built
      structurally parallel to it: pure, no I/O, returns `false` for a nil/empty argument, and
      operating on `vim.fn.resolve(project_dir)`.
- [x] Implement exactly three refusal patterns over the resolved path's `/`-split segments:
      (a) a `mktemp -d` default-template segment — `seg:match("^tmp%.%w+$")` **and**
      `#seg == 14` (the literal `tmp.` plus exactly 10 alphanumerics; the exact-length test is
      what keeps an 11-character suffix from matching a 10-character prefix);
      (b) an agent session temp tree — any segment matching `^claude%-%d+$`;
      (c) Neovim's own temp directory — any segment matching `^nvim%..+$`.
- [x] Document each pattern inline with the generator it keys on and the measured row count it
      accounts for, and state in the comment why a bare `/tmp` prefix test was rejected.
- [x] Call `M.is_test_fixture(project_dir)` from `M.upsert()` immediately after the existing
      `M.is_host_repo` check, with the identical early return: `return true, nil`, no raise, no
      change to the return arity, no `vim.notify`. A refusal must be indistinguishable from
      success at the call site.
- [x] Create `lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua`, following the
      adjacent-spec convention already established by `manifest_spec.lua`, `merge_spec.lua`, and
      `state_spec.lua` (same header comment shape, same `vim.fn.tempname()`/`mkdir`/
      `after_each(delete)` isolation idiom).
- [x] In that spec, isolate all registry I/O from the operator's live file: in `before_each`,
      save `vim.env.XDG_DATA_HOME`, point it at a fresh `vim.fn.tempname()` directory, clear
      `package.loaded["neotex.plugins.ai.shared.extensions.repo_registry"]`, and re-`require`
      the module; restore the saved value and purge again in `after_each`. (Verified at plan
      time: `vim.fn.stdpath("data")` reads `XDG_DATA_HOME` at call time, so re-requiring picks
      up the redirect even though `data_dir` is a module-load-time local.) If this isolation
      does not hold at implementation time, STOP and report rather than running a spec that can
      write to the live registry. *(confirmed: isolation held — verified by a standalone
      `XDG_DATA_HOME`/`stdpath("data")` probe at implementation time, and the live registry's
      mtime/row count were unchanged after the spec run)*
- [x] Add spec cases: `M.is_test_fixture` true for each of the three patterns, using one real
      measured path per pattern; false for an ordinary project path; false for a path under
      `/tmp` that is NOT fixture-shaped (e.g. `/tmp/my-real-project`); false for `nil` and `""`.
      *(deviation: altered — the "ordinary project path" write-path case deliberately does NOT
      nest under the `vim.fn.tempname()`-derived XDG_DATA_HOME, because `tempname()` itself
      returns a `nvim.<user>`-segmented path that is itself fixture-shaped under pattern (c); a
      separate, non-fixture-shaped `/tmp/repo-registry-spec-ordinary-...` path is used instead,
      documented in the spec file's header NOTE)*
- [x] Add spec cases on the write path: `M.upsert("<tempdir>/tmp.AbCdEfGhIj/deployed", "core")`
      returns `true, nil` and leaves the registry with zero rows; `M.upsert` on an ordinary
      temp project directory returns `true, nil` and produces exactly one row.
- [x] Run the spec green:
      `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua"`.
      *(8 Success, 0 Failed, 0 Errors)*
- [x] Confirm the live registry was not written during the spec run (compare its mtime and row
      count before and after). *(mtime 1796074070 / 2427988 bytes / 26353 rows unchanged
      before and after)*
- [x] Commit per the Commit-Per-Green-Substep Mandate, staging only this phase's two files by
      explicit path.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: The three patterns above are hypothesized to account for 26,336 of 26,336
`/tmp`-anchored rows with zero unclassified and zero false positives among the 15 real-repo rows
— measured at plan time, not assumed. The implementer confirms by re-running the classification
against the live registry before the cleanup in Phase 3 and reporting the actual partition; a
non-zero unclassified bucket means a fourth pattern is owed, and a real-repo row matching any
pattern is a blocking false positive that must be reported, not worked around.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/shared/extensions/repo_registry.lua lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua`
returns `__FULL_SWEEP__` as its entire output (run at plan time — no shell suite maps to
`lua/**`), so per the sentinel rule's deploy-consumer-tree sub-case the covering checks for this
single-module additive edit are `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim`
plus the `local` row's own single-module check, discharged here by the module's adjacent plenary
spec run named in the task list.

**Files to modify**:
- `lua/neotex/plugins/ai/shared/extensions/repo_registry.lua` - add the `M.is_test_fixture`
  predicate and its call site inside `M.upsert`; confirmed present at plan time with `M.upsert`
  at line 114 and `M.is_host_repo` at line 46. If either anchor has moved, locate it by name
  rather than line and report the drift.
- `lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua` - new file; confirmed absent
  at plan time, so this entry is a create, not a correction.

**Verification**:
- `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua"`
  reports 0 Failed and 0 Errors, with at least one passing case per refusal pattern and at least
  one passing case for a non-fixture `/tmp` path.
- `nvim --headless -c 'lua require("neotex.plugins.ai.shared.extensions.repo_registry")' -c 'qa!'`
  loads the module with no error.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim`
  PASSes (absolute phrasing is safe: gate 4 measured green at starting commit
  `19253550854a9cc40ded47f869819e29aa366343`).
- The live registry's row count and mtime are unchanged by the spec run.

**Verification notes (scoped discharge, batch gate deferral)**: `bash
.claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim` PASSed.
`bash .claude/scripts/verify-touched.sh --task-dir <task-dir> repo_registry.lua
repo_registry_spec.lua` classified both paths OWED-NOT-PAID (no shell suite maps to `lua/**`,
matching this phase's own Tier Justification) and ran the cost-class fallback battery once; the
durable record was written to this task's own `records/full-sweep-owed.jsonl`. One suite in that
run (`test-lint-state-writer-boundary.sh`) reported NEW-fail but passed 28/0 standalone moments
later — attributed to a transient collision with a concurrent sibling dispatch on this shared
tree (task 338 declares `__WHOLE_TREE__` file scope), not a regression from this phase's
disjoint edits; logged via `issue-record.sh`. The complete gate set is deferred to the
once-per-batch orchestration close, never forgiven, per the dispatch's Batch Gate Deferral
directive.

---

### Phase 2: Relocate the prune trigger to `M.list()` [COMPLETED]

**Goal**: Dead rows are pruned on the enumeration path once per Neovim session, without a stat
sweep or a write on `M.read()`, and `Global Update` still reports what was pruned.

**Tasks**:
- [x] Re-read both target files immediately before editing.
- [x] Add a module-local `pruned_this_session` boolean to `repo_registry.lua`, initialized
      `false`.
- [x] Add a module-local gate function that, on its first call only, invokes
      `M.prune_unreachable()`, sets `pruned_this_session = true`, and returns the removed list;
      on every later call returns an empty list without reading or stat-ing anything.
- [x] Call that gate at the top of `M.list()`, before row assembly, so assembled rows never
      include a just-pruned directory.
- [x] Change `M.list()` to return `rows, pruned` — a second return value, additive, so the
      single existing `local rows = repo_registry.list()` call site keeps working unchanged.
      Update the LuaDoc `@return` block to document both values.
- [x] Leave `M.read()` and `M.prune_unreachable()` themselves untouched. Confirm by diff that
      neither function body changed. *(confirmed by `git diff`: no change inside either
      function body)*
- [x] In `picker/init.lua`, change line 306's call to capture both values
      (`local rows, pruned_on_read = repo_registry.list()`) and merge `pruned_on_read` into the
      existing `unreachable`-derived message so the operator still sees every pruned path in one
      report. Keep the existing `if #unreachable > 0 then repo_registry.prune_unreachable() end`
      block as a floor — it becomes a near-always no-op, which is correct, and document that in
      the comment already sitting above it.
- [x] Verify the `Global Update` message still reads correctly when `pruned_on_read` is non-empty
      and `unreachable` is empty — the new normal case — including that the
      `#rows - #unreachable` resynced-repo arithmetic is not left double-counting. *(confirmed by
      inspection: `pruned_on_read` rows are never members of `rows` to begin with, since
      `M.list()` excludes them before returning, so the arithmetic is unaffected; `all_pruned`
      is reporting-only)*
- [x] Extend `repo_registry_spec.lua`: first `M.list()` after seeding one reachable and one
      unreachable row returns one row and names the unreachable path in its second return value;
      a second `M.list()` in the same session returns the same row and an empty second value; a
      row whose real directory was deleted mid-session is still pruned by a direct
      `M.prune_unreachable()` call (the regression guard on existing behavior). *(deviation:
      altered — these cases use a separate `temp_projects_root` base, not `temp_data_home`,
      for the same `tempname()`-is-itself-fixture-shaped reason recorded in Phase 1's deviation;
      also added a fourth case for `M.read()`'s no-stat-sweep/no-write invariant, matching
      Testing & Validation's own checklist item)*
- [x] Run the spec green and commit, staging only this phase's files by explicit path.
      *(deviation: altered — Phase 1's "ordinary project directory" case needed
      `vim.fn.mkdir(ordinary_dir, "p")` added, since it previously relied on `M.list()` never
      checking `isdirectory`; Phase 2's session-gated prune now makes that check happen on
      first `M.list()`, so the directory must actually exist. 12 Success, 0 Failed, 0 Errors
      after the fix.)*

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: `M.list()` is hypothesized to have exactly one caller in the repository —
`lua/neotex/plugins/ai/claude/commands/picker/init.lua:306` — measured at plan time via
`grep -rn "repo_registry\.list\|registry\.list()" lua/ --include=*.lua`. The implementer
re-runs that grep before changing the return arity; any additional caller must be updated in
this same phase rather than deferred.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/shared/extensions/repo_registry.lua lua/neotex/plugins/ai/claude/commands/picker/init.lua lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua`
(run at plan time) returns `test-deploy-orphans.sh`, `test-deploy-verify-overlap.sh`, and
`test-mcp-merge-target.sh`, which together with a load check of the one enumerated direct
dependent (`picker/init.lua`) covers this phase's return-arity change — the arity change is
additive and its complete call-site set is the single file named in the Scope Hypothesis.

**Files to modify**:
- `lua/neotex/plugins/ai/shared/extensions/repo_registry.lua` - add the session-gated prune plus
  a second return value on `M.list()`; confirmed present, with `M.list()` at line 160 and
  `M.prune_unreachable()` at line 182. If either anchor has moved, locate it by name and report.
- `lua/neotex/plugins/ai/claude/commands/picker/init.lua` - capture and report the pruned list;
  confirmed present, with the `M.list()` call at line 306 and the existing prune call at line
  343 inside `if #unreachable > 0 then`. If the `Global Update` block has been restructured,
  report rather than guessing at its new shape.
- `lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua` - add the prune-trigger cases;
  created in Phase 1, so it exists by the time this phase runs.

**Verification**:
- `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua"`
  reports 0 Failed and 0 Errors, including the once-per-session case and the
  `prune_unreachable()` regression guard.
- `nvim --headless -c 'lua require("neotex.plugins.ai.claude.commands.picker")' -c 'qa!'` loads
  the one enumerated direct dependent with no error.
- `git diff` over `repo_registry.lua` shows no change inside `M.read()` or
  `M.prune_unreachable()`.
- `bash .claude/scripts/verify-touched.sh` over this phase's three paths reports green for the
  three suites named in the Tier Justification.

**Verification notes (scoped discharge)**: the Tier Justification's three named suites were run
directly (not re-derived via `verify-touched.sh`, to avoid a second OWED-fallback full-battery
run after Phase 1's already-recorded one): `test-deploy-verify-overlap.sh` (9 passed, 0 failed)
and `test-mcp-merge-target.sh` (7 passed, 0 failed) both green. `test-deploy-orphans.sh` failed
(`RESULT=landed_verify_red`, gate 14 "Orchestrator runtime-file tracking policy") on two
consecutive runs; root-caused via `git status` to a concurrent sibling's in-flight uncommitted
edit (`agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh`, dirty, matching task
338's declared `__WHOLE_TREE__` file_scope from this dispatch's Territory section) bleeding into
the test's own scratch-repo clone — the live tree's own `check-runtime-file-tracking.sh` passes
cleanly when run directly. Not this phase's regression (disjoint files: `repo_registry.lua`,
`repo_registry_spec.lua`, `picker/init.lua`) and not fixed here (outside this task's Non-Goals-
excluded `.claude/**`/`agent-system/**` scope); logged via `issue-record.sh`. Phase 2's own
load-bearing checks (module load with no error for both `repo_registry` and the one direct
dependent `picker`; `repo_registry_spec.lua` 12/0/0; `git diff` confirming `M.read()` and
`M.prune_unreachable()` bodies unchanged) are independently green. The complete gate set remains
deferred to the once-per-batch orchestration close.

---

### Phase 3: Document and run the one-off live-registry cleanup [COMPLETED]

**Goal**: The documented one-shot cleanup command is recorded in the module's own header, run
once against live runtime state, and the registry is left holding only reachable real
repositories — with the complete gate set deferred to the orchestration close.

**Tasks**:
- [x] Re-read `repo_registry.lua` immediately before editing.
- [x] Add a `ONE-OFF CLEANUP` block to the module's header comment, in the same voice as the
      existing `HOST-REPO EXCLUSION` block, recording: the exact command, that it operates on
      live runtime state under `stdpath("data")` and never on a committed file, that it is run
      by an operator once rather than automatically, and that `prune_unreachable()` keys on
      `isdirectory()` only — not on `M.is_test_fixture` — which is why it clears historical
      fixture rows without the predicate needing to run retroactively.
- [x] Record the pre-run classification: total rows, `/tmp` rows, per-pattern counts, real-repo
      rows, and non-existent-directory rows. Report any unclassified bucket (see Phase 1's Scope
      Hypothesis). *(26353 total / 26338 `/tmp` [26315 + 15 + 8, exact] / 15 real-repo rows of
      which 1 non-existent / 26339 total non-existent-directory rows; zero unclassified)*
- [x] Run the cleanup once:
      `nvim --headless -c 'lua print(#require("neotex.plugins.ai.shared.extensions.repo_registry").prune_unreachable())' -c 'qa!'`
      from the host repo, and record the number it prints. *(printed 26339, matching the
      pre-run non-existent-directory count exactly)*
- [x] Record the post-run state: total rows, that zero rows remain `/tmp`-anchored, that every
      remaining row's directory exists, and that `/home/benjamin/Projects/sapience-app` — a real
      repo whose directory no longer exists — was removed, confirming the prune still reaches
      genuinely-deleted real-repo rows and not only fixtures. *(14 rows remain, zero `/tmp`-
      anchored, every row's directory exists, sapience-app absent)*
- [x] Load an extension into one real project and confirm it still registers normally (the
      predicate has not broken the ordinary path end to end). *(confirmed: rows 14 -> 15 on
      upsert into a real temp project directory, then cleaned up back to 14 via
      `prune_unreachable()` after deleting the smoke-test directory — the live registry is left
      exactly as the cleanup left it, not polluted by this verification step)*
- [x] Run `bash .claude/scripts/verify-touched.sh` over this task's own touched paths as this
      phase's scoped in-dispatch discharge, and record explicitly that the complete gate set is
      deferred to the orchestration close rather than independently run here. *(this phase's
      only touched file, `repo_registry.lua`, was already classified OWED-NOT-PAID by Phase 1's
      invocation and recorded in `records/full-sweep-owed.jsonl`; not re-run, to avoid a second
      full-battery fallback for an already-recorded path — see Verification notes below)*
- [x] Commit, staging only `repo_registry.lua` by explicit path. The registry JSON is runtime
      state and is never staged.

**Timing**: 0.75 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: The cleanup is hypothesized to remove 26,337 rows and leave 14, of which
zero are `/tmp`-anchored and all 14 name an existing directory — measured at plan time against a
live registry of 26,351 rows. The count will have drifted upward by implementation time (growth
is active until Phase 1 lands), so the implementer records the actual pre- and post-run figures
rather than asserting these; the invariants that must hold exactly are "zero `/tmp` rows remain"
and "every remaining row's directory exists", not the specific totals.

**Files to modify**:
- `lua/neotex/plugins/ai/shared/extensions/repo_registry.lua` - add the `ONE-OFF CLEANUP` header
  block; confirmed present, with the existing header decision blocks at lines 1-29.

**Verification**:
- The post-run live registry contains zero `/tmp`-anchored rows and every remaining row's
  `project_dir` satisfies `isdirectory() == 1`.
- The printed prune count matches the pre-run non-existent-directory count.
- `/home/benjamin/Projects/sapience-app` is absent from the post-run registry (regression guard:
  the prune reaches dead real-repo rows, not only fixtures).
- Loading an extension into a real project adds exactly one row for that project.
- `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua"`
  still reports 0 Failed and 0 Errors.
- Scoped in-dispatch discharge: `bash .claude/scripts/verify-touched.sh` over this task's own
  touched paths, plus `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim`
  PASSing. The complete gate set is **deferred to the orchestration close**
  (`context/contracts/batch-gate-stage.md`) and is explicitly NOT independently invoked by this
  phase.

**Verification notes (scoped discharge, batch gate deferral)**: Gate 4 PASSed again (identical
to Phase 1). This phase's only touched file is `repo_registry.lua` (header-comment addition
only), already OWED-classified by Phase 1's `verify-touched.sh` invocation and recorded in this
task's `records/full-sweep-owed.jsonl` — re-running it here would be a second full-battery
fallback for a path already on record, which the dispatch's Batch Gate Deferral directive exists
to prevent. The plenary spec remains green (12/0/0) after the cleanup, and the live registry's
mtime/size were observed unchanged by the spec run (2026-11-30 state: 14 rows, 2159 bytes). The
complete gate set remains deferred to the once-per-batch orchestration close, never forgiven.

## Testing & Validation

- [x] `M.is_test_fixture` returns true for a real measured path from each of the three patterns
      and false for an ordinary project path, a non-fixture `/tmp` path, `nil`, and `""`.
- [x] `M.upsert` on a fixture-shaped path returns `true, nil` and writes no row.
- [x] `M.upsert` on an ordinary project path still writes exactly one row.
- [x] `M.upsert`'s return arity and non-raising behavior are unchanged, so the `pcall` site at
      `shared/extensions/init.lua:1170` needs no edit. *(confirmed unchanged by diff; no edit
      made to that call site or its arity)*
- [x] First `M.list()` of a session prunes dead rows and reports them; the second does not
      re-sweep.
- [x] `M.read()` performs no stat sweep and no write (asserted by diff, and by `M.read()` on a
      registry containing dead rows leaving the file's mtime unchanged).
- [x] `M.prune_unreachable()` still removes a genuinely-deleted real-repo row.
- [x] `Global Update` reports every pruned path in the new normal case
      (`pruned_on_read` non-empty, `unreachable` empty). *(verified by code inspection, not a
      live telescope picker invocation: no plenary spec exists for `picker/init.lua`'s
      telescope-driven action closures, and this phase does not add one. The `all_pruned`
      merge is straight-line, untested-by-UI-harness logic; flagged here rather than silently
      asserted as end-to-end tested)*
- [x] The spec run never writes to `~/.local/share/nvim/neotex-ai/extension-repo-registry.json`.
- [x] Post-cleanup live registry: zero `/tmp` rows, every row's directory exists.
- [x] `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim`
      PASSes (green at starting commit `19253550854a9cc40ded47f869819e29aa366343`).

## Artifacts & Outputs

- `lua/neotex/plugins/ai/shared/extensions/repo_registry.lua` — `M.is_test_fixture` predicate,
  its `M.upsert` call site, the session-gated prune, `M.list()`'s second return value, and the
  `ONE-OFF CLEANUP` header block.
- `lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua` — new adjacent plenary spec
  covering the refusal predicate, the write path in both directions, the prune trigger's
  once-per-session gate, and the `prune_unreachable()` regression guard.
- `lua/neotex/plugins/ai/claude/commands/picker/init.lua` — `Global Update` captures and reports
  the pruned list.
- Runtime state, not an artifact: `~/.local/share/nvim/neotex-ai/extension-repo-registry.json`
  reduced to reachable real repositories by the one-off command. Never committed.
- An execution summary under `specs/563_extension_repo_registry_deploy_enumeration/summaries/`.

## Rollback/Contingency

All three phases are additive and confined to three files, each committed separately, so the
ordinary contingency is `git revert` of the specific phase commit — no working-tree discard is
needed and none should be attempted. If a genuine rollback of uncommitted work becomes necessary,
follow `context/contracts/recovery.md`'s rollback rung for the snapshot-then-rollback invocation
shape (including its out-of-scope override flag); do not emit a bare reverting
`git-snapshot.sh` as a precaution.

Per-phase contingencies:
- Phase 1 false positive (a real repo matches a pattern): drop the offending pattern, keep the
  other two, and report — a narrower predicate plus the Phase 2 backstop is strictly better than
  one that refuses real repositories.
- Phase 2 regression in `Global Update`: revert that phase's commit only. Phase 1's write-time
  refusal stands alone and still stops the leak; the registry then simply stays as stale as it
  is today, which is the current state, not a new defect.
- Phase 3 is not reversible by git — it mutates runtime state. It is also not destructive of
  anything recoverable: every row it removes names a directory that no longer exists, and any
  still-live repository re-registers automatically the next time an extension loads into it.
