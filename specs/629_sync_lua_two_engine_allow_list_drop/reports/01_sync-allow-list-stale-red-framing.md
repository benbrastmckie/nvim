# Research Report: Task #629

**Task**: 629 - sync_lua_two_engine_allow_list_drop
**Started**: 2026-11-29T15:00:00Z
**Completed**: 2026-11-29T15:44:00Z
**Effort**: Small (test-file comment correction; no production code change required)
**Dependencies**: None
**Sources/Inputs**:
  - `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` (direct read + live run)
  - `lua/neotex/plugins/ai/claude/commands/picker/operations/sync.lua` (direct read)
  - `lua/neotex/plugins/ai/claude/commands/picker/operations/sync_spec.lua` (direct read)
  - `lua/neotex/plugins/ai/shared/extensions/loader.lua` (direct read, `M.copy_category`)
  - `lua/neotex/plugins/ai/shared/extensions/manifest.lua` (`M.build_allow_list`)
  - `.claude/scripts/deploy-headless.sh` / `agent-system/extensions/core/scripts/deploy-headless.sh`
  - `agent-system/extensions/core/manifest.json` (live `provides.scripts`, 469 entries)
  - `git log`/`git show` on `sync.lua` and `test-deploy-propagation.sh`
  - `specs/vault/01-vault/archive/980_consolidate_deploy_to_single_engine/` (plan + phase-6 handoff)
  - `specs/vault/01-vault/archive/938_picker_sync_skills_allow_list_filter/` (prior allow-list fix)
  - `specs/vault/01-vault/archive/985_quarantine_dead_scripts_rules_and_machinery/` (dead-code triage)
  - Live command: `bash agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh`
  - Live `nvim --headless` repro of `sync.scan_all_artifacts("scripts")` against the real manifest
**Artifacts**: This report.
**Standards**: `report-format.md`, `artifact-formats.md`, `neovim-lua.md`
**Landing Target**: A documentation-only edit to
  `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh`'s header and
  per-assertion comments (source-store path, per `source-store-deploy-boundary.md`), correcting
  the stale "expected-red" framing to match the suite's current, verified-green behavior. No
  production Lua change is required to satisfy this task's acceptance criterion. See
  Recommendations for the one optional, separately-decidable follow-up.

## Executive Summary

- **The suite already passes 11/11, including Assertions A and B**, verified live this session
  (`bash agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` -> `Results: 11
  passed, 0 failed`). The acceptance criterion's first branch ("assertions A and B ... go green
  against the real code path") is **already true today** — nothing in the assertions themselves
  needs to change.
- **The only thing actually stale is the suite's own prose**: its header comment and the
  Assertion A/B block comments still say "Expected RED at harness authorship" and warn that "A
  green A/B at this point in the plan means the diagnosis is wrong." That warning is itself now
  wrong — it describes a state that stopped being true roughly 3.5 months before this research
  ran.
- **Root cause of the staleness, reconstructed from git history**: the harness file was
  authored in `fd89c3996` ("task 980 phase 1: scratch-tree deploy regression harness") while
  `sync.lua`'s `load_all_globally` (the buggy allow-list engine) was still the live
  `deploy-headless.sh` code path — A/B really were red then. Three commits later in the *same*
  task, `6a777a3a2` ("task 980 phase 6: consolidate entry points; retire the second engine")
  deleted `load_all_globally` outright and rewired `deploy-headless.sh` onto
  `manager.load`/`manager.resync_all` (`loader.copy_category`), which copies every
  `provides.scripts` entry (including subdirectory-nested ones) with **no allow-list
  post-filter at all**. That phase-6 commit's own handoff records "`test-deploy-propagation.sh`
  ... now pass[es] `4 passed, 0 failed`" — i.e. A/B turned green **at that commit**, not later.
  Nobody then updated the still-shipped "expected-red" prose, and it survived three further
  commits (`628`, `708`, `555`) that added more assertions without touching that framing.
- **The originally-diagnosed bug is real, but it is dead code today.** `sync.lua`'s
  `M.scan_all_artifacts` / `sync_scan` allow-list post-filter does still drop every
  subdirectory-nested entry of a flat category (empirically reproduced this session: calling
  `scan_all_artifacts` against the live core manifest returns only 116 of the 469 declared
  `provides.scripts` entries, and the task's own named canary,
  `scripts/lib/phase-heading-patterns.sh`, is one of the 353 dropped). But `scan_all_artifacts`
  has **zero production call sites** — the only caller anywhere in the repository is its own
  unit spec, `sync_spec.lua`. The function it used to feed, `M.load_all_globally`, no longer
  exists (`grep -rn "load_all_globally" --include="*.lua" .` returns nothing). So there is, in
  live reachable code today, only **one** engine (`manager.load` / `loader.copy_category`), not
  two — the "two-engine divergence" the task names was closed by elimination in task 980, not
  left open.
- **Decision**: neither of the acceptance criterion's two named branches ("fix the filter" or
  "invert the suite, manager.load is wrong") applies. The correct resolution is the one the
  acceptance text's closing clause already permits implicitly — leave A/B's assertions exactly
  as they are (they are already correct and already green) and correct only the surrounding
  prose so it stops asserting a now-false "this must be red" expectation.

## Context & Scope

This dispatch's own description instructed starting from the existing regression suite rather
than re-deriving the defect from scratch, and explicitly flagged that a green A/B result would
mean "the diagnosis is wrong — stop and re-investigate rather than proceeding." That is exactly
what happened: running the suite first, before forming any theory, immediately produced a green
A/B, which is the harness's own documented trigger for a halt-and-re-investigate. The rest of
this research is that re-investigation: tracing *why* A/B are green (not merely confirming that
they are), to determine whether the suite's assertions are wrong, the production code is
already fixed, or something more subtle is going on.

Scope was kept to: (1) the two functions named in the task description
(`sync.lua`'s `scan_all_artifacts`/`sync_scan`, and `loader.lua`'s `copy_category` as the
"manager.load" counterpart), (2) the actual `deploy-headless.sh` code path Assertions A/B drive,
and (3) the git/task history needed to explain the suite's own stale framing. No production code
was modified during this research phase; the one live reproduction
(`sync.scan_all_artifacts` called directly against the real, unmodified core manifest) is
read-only — it builds a filtered-artifacts table in memory and discards it, touching neither
`.claude/` nor `agent-system/`.

## Findings

### 1. The suite is green today, as run live this session

```
$ bash agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh
...
[PASS] Assertion A: scripts/lib/phase-heading-patterns.sh present after fresh deploy
...
[PASS] Assertion B: scripts/lib/phase-heading-patterns.sh present after resync deploy
...
Results: 11 passed, 0 failed
```
All 11 assertions (A, B, C, D, E x3, F, G x2, H) pass. The scratch-tree TARGET is a throwaway
`mktemp -d` repo; the harness exercises the real, unmodified `deploy-headless.sh`.

### 2. `deploy-headless.sh` no longer calls `sync.lua` at all

`deploy-headless.sh`'s own header and bootstrap-call comments state plainly that the "former
glob+allow-list `load_all_globally` path ... [has] been retired onto `manager.resync_all` /
`manager.load`." Its actual invocation (line ~420 of both the deployed and source-store copies)
is:
```
manager.load('core', {confirm=false, force=true, project_dir=TARGET})
  -> manager.resync_all({project_dir=TARGET})
```
Neither call touches `sync.lua`. `grep -rn "load_all_globally" --include="*.lua" .` across the
whole repository returns **no results** — the function the task description names as the buggy
engine's entry point does not exist in the current tree.

### 3. `manager.load`'s real copy path (`loader.copy_category`) has no allow-list filter and handles nested paths correctly

For the `scripts` category, `CATEGORY_DESCRIPTORS.scripts.entry_kind == "file"`
(`loader.lua`), which routes into the flat-copy branch (`loader.lua` lines ~536-566):
```lua
local source_path = source_category_dir .. "/" .. entry_name
local target_path = target_category_dir .. "/" .. entry_name
...
elseif vim.fn.filereadable(source_path) == 1 then
  ...
  local ok, skipped = copy_file(source_path, target_path, preserve, protected_paths, rel_path)
```
`entry_name` is used verbatim as a path suffix with no segment-counting or allow-list lookup —
`"lib/phase-heading-patterns.sh"` joins cleanly to the category directory and copies exactly like
a flat basename would. There is no code path in `copy_category` that drops a nested entry.
Assertion C corroborates this at full-manifest scope: "declared-vs-deployed parity (584 entries
checked, 0 missing)" — every category, not just `scripts`, round-trips completely through the
real deploy.

### 4. The originally-diagnosed bug is real, confirmed live, but is in dead code

`sync.lua`'s `sync_scan`'s allow-list post-filter (the function the task names) extracts only
the **first path segment** after `subdir` and looks that single segment up in the allow-list:
```lua
local rel_path = file_info.global_path:match("/" .. vim.pesc(subdir) .. "/(.+)$")
local top_dir = rel_path and rel_path:match("^([^/]+)")
if top_dir and allowed[top_dir] then
  admitted = true
...
```
`manifest.build_allow_list` keys the allow-list by the **full** `provides` entry string
(`allow_list.scripts["lib/phase-heading-patterns.sh"] = true`), not by its leading directory
segment. So for `rel_path = "lib/phase-heading-patterns.sh"`, `top_dir = "lib"`, and
`allowed["lib"]` is never a key — the entry is dropped. This was reproduced live this session,
read-only, against the real unmodified manifest:
```
$ nvim --headless --clean --cmd 'set rtp+=<repo>' \
    -c "lua local sync=require(...); local a=sync.scan_all_artifacts('<repo>','<scratch>',{base_dir='.claude'}); print(#a.scripts)" -c qa!
scripts_found_count=116
canary_present_in_filtered=false
```
116 of the live manifest's 469 `provides.scripts` entries survive the filter (351 entries carry
a `/` and are subdirectory-nested; 118 are flat basenames — the small discrepancy from 469-351
is accounted for by the basename-fallback branch admitting a few directly-under-`scripts`
files). The named canary is confirmed among the 353 dropped.

**However**, this function (`M.scan_all_artifacts`) has no production caller. The only
reference to it anywhere outside its own definition, this test file's comments, and archived
task artifacts is `sync_spec.lua`'s 5 `describe`/`it` cases (`grep -rn "scan_all_artifacts"` —
checked across every file type, not just `.lua`). The picker's live single-artifact sync entry
point is a *different* function, `M.update_artifact_from_global` (confirmed via
`lua/neotex/plugins/ai/claude/commands/picker/init.lua:491`, the one live call site in the
picker), which does not go through `sync_scan`'s allow-list post-filter at all.

### 5. Git history pins down exactly when and why the suite's prose went stale

```
fd89c3996  task 980 phase 1: scratch-tree deploy regression harness        (file created)
80fcbedf1  task 980 phase 6: deploy-headless.sh rewrite (bootstrap-safe default + --wipe)
6a777a3a2  task 980 phase 6: consolidate entry points; retire the second engine
...
cb49f82a6  task 628 phase 3: Regression coverage for the retraction semantics
384021d6f  task 708 phase 4: add the foreign-HOME regression assertion
e79e1b94a  task 555 phase 5: test-askuserquestion-rehome.sh and test-deploy-propagation.sh
```
The file was **authored** in task 980 phase 1 (`fd89c3996`), while `load_all_globally` was still
live — A/B really were red then, matching the header's claim at the time. The **same task's**
phase 6 (`6a777a3a2`) deleted `load_all_globally` and rewired `deploy-headless.sh` onto
`manager.load`/`resync_all`. That phase 6's own handoff
(`specs/vault/01-vault/archive/980_consolidate_deploy_to_single_engine/handoffs/phase-6-handoff-20260805T182634Z.md`)
states explicitly: *"`test-deploy-propagation.sh`'s `REPO_ROOT` fix ... Both invocation sites
now pass `4 passed, 0 failed`."* At that point the suite had exactly 4 assertions (A-D), and
**all 4 already passed** the moment the engine was retired — meaning A/B turned green at
`6a777a3a2`, roughly 3.5 months before this task's dispatch and before test-deploy-propagation.sh
had grown to its current 8-assertion, 11-check shape via tasks 628/708/555. None of those three
later commits touched the "expected RED" framing; each only added new assertions (E, then F/G,
then the `REPO_ROOT`/`MANIFEST` resolution hardening respectively) around the untouched stale
prose.

The same phase-6 handoff also records a deliberate decision **not** to delete
`scan_all_artifacts`: *"Do not delete `M.scan_all_artifacts` or its allow-list post-filter from
`sync.lua` without a separate, deliberate decision about `sync_spec.lua`'s 5 test cases — this
was explicitly deferred again this dispatch."* This task's own PROVENANCE note (a Reasoned
Exclusion from `/todo` consolidation) is consistent with that history: the function was known,
named, and deliberately left in place as dead-but-tested code twice before (task 980 phase 6,
and again at task 985's dead-machinery triage, which concluded *"nothing to quarantine ...
`sync.lua`'s own header comment states plainly ... no `sync.lua` action needed"*).

### 6. Prior allow-list fix (task 938) was correct for its own time, and the manifest's shape later invalidated its safety assumption

Task 938 (`specs/vault/01-vault/archive/938_picker_sync_skills_allow_list_filter/`) generalized
`sync_scan`'s post-filter from a `skills`-only directory-prefix special case into the current
top-path-segment extraction, after surveying every category's on-disk shape. At that time
(2026-07-28) its own survey table recorded `scripts` as **flat** — "67 entries ... none of which
appear in `provides.scripts`" with subdirectory nesting. The generalized fix was safe given that
survey. The manifest has since grown to 469 `provides.scripts` entries, 351 of them
subdirectory-nested (`lib/*.sh`, `tests/*.sh` — consistent with the later source-store
relocation work, e.g. task 863), which is exactly the shape the top-path-segment extraction
cannot match. `sync_spec.lua`'s 5 cases (confirmed by direct read) cover directory-shaped
categories (`skills`, `context`) and flat *un-nested* categories (`commands`, `agents`,
OpenCode's `agent/subagents` divergence) but no case exercises a flat category with a
subdirectory-nested `provides` entry — so this later invalidation was never caught by the
existing regression suite.

## Decisions

- **The task's framing of "two-engine allow-list drop" is confirmed real as a historical
  diagnosis and as a live property of `sync.lua`'s dead `scan_all_artifacts` function, but is
  NOT a live divergence in any production-reachable code path today.** `load_all_globally` (the
  second engine) was deleted in task 980 phase 6; the sole live deploy/sync engine is
  `manager.load` -> `loader.copy_category`, which has no allow-list post-filter and copies
  nested `provides` entries correctly for every category (Assertion C: 584/584 entries present).
- **Neither acceptance-criterion branch literally applies.** Branch 1 ("fix the filter so A/B go
  green") is moot — A/B are already green, via engine retirement, not via a filter fix. Branch 2
  ("the filter is correct and `manager.load` is wrong, invert the suite") is also wrong —
  `manager.load`'s unfiltered copy is the behavior Assertion C's full-manifest parity check
  (584/584) depends on, and inverting A/B to assert absence would make the suite fail against
  correct, intended behavior.
- **Correct resolution: update the suite's prose only.** The header comment (describing the
  defect class and the "do not re-derive" pointer) and the Assertion A/B block comments'
  "Expected RED at harness authorship" language, plus the closing summary echo block's
  "Expected-red baseline ... A green A/B at this point in the plan means the diagnosis is wrong"
  warning, should be rewritten to state: A/B assert canary-file presence on the real
  `deploy-headless.sh` path; that path has had no allow-list post-filter since task 980 phase 6
  retired `load_all_globally`; A/B have been green since that commit; the originally-diagnosed
  top-path-segment bug survives only in `sync.lua`'s dead `scan_all_artifacts` utility (zero
  production callers, tested only by `sync_spec.lua`), which these assertions do not exercise.
- **No change to the assertions' logic or to any production Lua file is required** to satisfy
  this task's acceptance criterion, since A/B already pass against the real code path.

## Recommendations

1. **(Required to close this task's acceptance criterion)** Edit
   `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` (source-store path;
   never hand-edit the deployed `.claude/` mirror per `source-store-deploy-boundary.md`) in three
   places: (a) the file header's defect-class description (lines ~2, ~24-29), (b) the Assertion
   A and Assertion B block comments (lines ~122-125, ~204-208), and (c) the closing summary echo
   block (lines ~440-444) — replacing the "expected RED" / "stop and re-investigate" framing with
   an accurate statement that A/B are green because the second engine was retired, as detailed
   in Findings 2-5 above. This is a comment-only change; no assertion logic changes.
2. **(Optional, separately decidable — do not fold into the task-629 fix above without an
   explicit decision, per the task-980 phase-6 handoff's own precedent of deferring exactly this
   choice twice already)**: `sync.lua`'s `M.scan_all_artifacts`/`sync_scan` still carries the
   top-path-segment bug for any flat category with a subdirectory-nested `provides` entry
   (reproduced live this session: `scripts` category, 353/469 entries dropped). Since the
   function is dead production code, two independent paths are available and either is
   defensible:
   - **Leave as-is**, documented as known-dead-but-tested debt (zero behavior-change risk,
     matches the twice-prior explicit deferral).
   - **Generalize the match** to try a full-relative-path lookup against the allow-list before
     falling back to the current top-dir lookup (mirrors the task-938 precedent of
     generalizing rather than special-casing), paired with one new `sync_spec.lua` case
     covering a flat category with a subdirectory-nested entry — closing the blind spot Finding
     6 identifies, so a future caller that re-wires `scan_all_artifacts` back into a live path
     does not silently reintroduce this defect.
   This report takes no position on which of the two is preferable; it is a scope decision for
   whoever plans/implements next, not a research finding.

## Risks & Mitigations

- **Risk**: a future refactor re-wires `scan_all_artifacts` (or a copy of its filter logic) back
  into a live deploy/sync path without noticing the top-path-segment bug, since
  `sync_spec.lua`'s current 5 cases do not cover the failing shape.
  **Mitigation**: Recommendation 2's optional `sync_spec.lua` case closes this blind spot
  whenever that separate decision is made; until then, this report and the issue-log entry
  recorded this session (`iss_1795967039083_6PsveN`) serve as the durable pointer.
- **Risk**: editing the suite's prose without re-running it could leave a stale claim in a
  different direction. **Mitigation**: the suite was run live this session immediately before
  writing this report (Finding 1); any plan/implementation step should re-run it once more
  immediately after the comment edit, as a sanity check that the edit introduced no accidental
  assertion-logic change.

## Context Extension Recommendations

None. This finding is specific to one test file's historical prose drift and one still-dead
utility function; it does not surface a gap in `.claude/context/project/neovim/` domain
documentation.

## Appendix

### Commands run (for reproduction)

```bash
bash agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh
# -> Results: 11 passed, 0 failed

git log --oneline --follow --diff-filter=A -- \
  agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh
git log --oneline --follow -- \
  agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh
git show -s --format="%H %ci %s" e79e1b94a 6a777a3a2

grep -rn "load_all_globally" --include="*.lua" .     # no results
grep -rn "scan_all_artifacts" --include="*.lua" .    # definition + sync_spec.lua only

nvim --headless --clean --cmd "set rtp+=$(pwd)" \
  -c "lua local sync=require('neotex.plugins.ai.claude.commands.picker.operations.sync'); \
      local a=sync.scan_all_artifacts('$(pwd)','<scratch-dir>',{base_dir='.claude'}); \
      print('scripts_found_count='..tostring(#(a.scripts or {})))" \
  -c qa!
# -> scripts_found_count=116 (of 469 declared provides.scripts entries); canary absent
```

### References

- `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` — the suite itself
- `lua/neotex/plugins/ai/claude/commands/picker/operations/sync.lua` — dead
  `M.scan_all_artifacts`/`sync_scan` allow-list post-filter (lines ~152-293 for the function,
  ~233-269 for the post-filter)
- `lua/neotex/plugins/ai/claude/commands/picker/operations/sync_spec.lua` — the function's only
  current caller
- `lua/neotex/plugins/ai/shared/extensions/loader.lua` — `M.copy_category` (lines ~432-575),
  the real, unfiltered deploy copy path
- `lua/neotex/plugins/ai/shared/extensions/manifest.lua` — `M.build_allow_list` (lines ~283-294)
- `specs/vault/01-vault/archive/980_consolidate_deploy_to_single_engine/handoffs/phase-6-handoff-20260805T182634Z.md`
- `specs/vault/01-vault/archive/938_picker_sync_skills_allow_list_filter/reports/01_skills-allow-list-post-filter-defect.md`
- `specs/vault/01-vault/archive/985_quarantine_dead_scripts_rules_and_machinery/reports/01_dead-machinery-triage.md`
