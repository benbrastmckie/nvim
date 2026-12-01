# Research Report: Task #664

**Task**: 664 - Add a /tmp sweep pass to /refresh for dead scratchpad sessions and agent-test litter
**Started**: 2026-12-01T23:20:00Z
**Completed**: 2026-12-01T23:50:00Z
**Effort**: ~2-3 hours implementation (estimate for planning)
**Dependencies**: None declared. Shared file territory (not a dependency edge, by the user's
  explicit choice) with open task 586 (`suite_gate_cost_standing_consumer`, status `[PARTIAL]`)
  over `agent-system/extensions/core/scripts/claude-refresh.sh` and its test file -- see
  Findings below; this overlap is live, not merely theoretical, because 586 phase 1 has already
  landed code in that file.
**Sources/Inputs**: Codebase (claude-refresh.sh, skill-refresh/SKILL.md, commands/refresh.md,
  systemd/claude-refresh.service, task-lock.sh, reap-session-runtime-files.sh,
  test-claude-refresh-matcher.sh), live `/tmp` and `/tmp/claude-$UID` filesystem state on this
  machine, `git log`, `specs/state.json`, closed precedent tasks 159/160/161/174
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The dispatch's own premise is stale and must be corrected before planning.** The claim
  "/refresh has eleven documented passes and none of them touches /tmp at all" was already false
  three days before this task's description was written: task 586 phase 1 (commit `0d2c14f8e`,
  2026-11-17) added a sixth internal pass to `claude-refresh.sh`, `run_tmp_fixture_pass`, which
  already sweeps the `tmp.*` glob directly under `/tmp` (one of the five litter patterns this
  task names) with its own `TMP_FIXTURE_REAP_MIN` (default 1440 min / 24h) threshold and a
  live-process-reference safety check via `/proc/*/cwd` and `/proc/*/fd`. `/refresh` already
  reaches `/tmp`, just not for the scratchpad-session dirs, and not for four of the five named
  litter patterns.
- **That existing pass is itself undocumented** in both `commands/refresh.md`'s and
  `skills/skill-refresh/SKILL.md`'s Pass Inventory tables, and in
  `systemd/claude-refresh.service`'s "New-passes ruling" comment (all three still assert "five
  passes" / "five pass functions"), even though `claude-refresh.sh --help`'s own `print_help()`
  was correctly updated to say "six passes." This is pre-existing documentation debt left by
  task 586, not caused by this task -- but it directly bears on how this task's required table
  edits should be structured (see Decisions and Risks below).
- **A session-identity mechanism exists and is load-bearing**: `$CLAUDE_CODE_SESSION_ID`, set in
  the environment of every Bash tool call made from inside a Claude Code session, holds exactly
  the session-UUID directory name that forms the invoking session's own scratchpad/session
  directory under `/tmp/claude-$UID/<project-slug>/<session-uuid>/`. Verified live against this
  very dispatch. This is distinct from, and must not be confused with, this agent-system's own
  `sess_{timestamp}_{random}` session-id scheme (e.g. `sess_1796167067_871ce4_664`), which never
  appears in this directory structure.
- **One of the five named litter patterns (`tmp.*`) is already safely covered** by the existing
  `run_tmp_fixture_pass`. The new agent-test-litter sweep's pattern allow-list should exclude
  `tmp.*` to avoid a second, shorter-threshold, live-reference-unaware pass racing (and
  potentially pre-empting) the existing, safety-checked one.
- **Recommended approach**: implement two new sweeps -- a scratchpad-session-dir sweep keyed on
  recursive newest-content-mtime with explicit `$CLAUDE_CODE_SESSION_ID` self-exclusion, and a
  narrow pattern-allow-listed litter sweep over the four genuinely-uncovered patterns
  (`skill-task-data.*.json`, `sf1-*-test-*`, `verify-touched-timings.*`, `lb-*`). Both can follow
  the batching techniques (`find -printf` + `du --files0-from=-`) `run_tmp_fixture_pass` already
  demonstrates working at this corpus's scale.
- **Placement is a genuinely open, evenly-balanced decision** (see Decisions). This report
  recommends `/refresh`-only skill Steps backed by new standalone script(s) -- mirroring
  `task-lock.sh reap` / `reap-session-runtime-files.sh` -- over extending `claude-refresh.sh`,
  primarily because it fully satisfies the task's own DONE WHEN criteria (which do not require
  hourly-timer reach) while eliminating the file-territory conflict with task 586 outright,
  rather than merely scheduling around it.

## Context & Scope

Researched: the current `/refresh` pass architecture (`claude-refresh.sh` internal passes vs.
`skill-refresh/SKILL.md` Steps), the live `/tmp` and `/tmp/claude-$UID` directory structures on
this machine, the mechanism for identifying the invoking Claude Code session, the safety/batching
techniques already proven in this codebase for large `/tmp` corpora, and the shared-territory
overlap with task 586. Out of scope for this report: writing any code or plan content; those are
the plan phase's job per this dispatch's contract.

## Findings

### Codebase Patterns

**Current pass architecture.** `claude-refresh.sh`'s `main()` (lines 2599-2700) runs six
internal passes unconditionally, in fixed order: `run_claude_pass`, `run_lean_pass`,
`run_build_waiter_pass`, `run_zombie_pass`, `run_mcp_fanout_pass`, `run_tmp_fixture_pass`. All six
are reached by `claude-refresh.timer`'s hourly `ExecStart=... claude-refresh.sh --dry-run`
(report-only, since `--dry-run` is always passed). Five more sweeps exist only as
`skill-refresh/SKILL.md` Steps invoked on explicit `/refresh`: orphaned postflight markers
(inline bash in Step 3, no dedicated script or test file), stale task locks (`task-lock.sh
reap`, Step 4), stale session-scoped orchestration files (`reap-session-runtime-files.sh`, Step
4.5), stale session registry entries (`task-lock.sh session-reap`, Step 4.6), and stale
`.backup` files (inline bash, Step 5). None of these five is reached by the hourly timer, because
the timer's unit invokes `claude-refresh.sh` directly and never `skill-refresh`.

**`run_tmp_fixture_pass` (lines 2340-2597) is the closest structural precedent** for both new
sweeps this task needs:
- Single frozen `find -printf` snapshot (`%U|%T@|%p`) rather than per-entry `stat`/`du` forks --
  the exact fix for the "`du -s` on a glob of 68k entries fails silently" hazard this task's
  dispatch already names. One batched `du --files0-from=-` sizes every surviving candidate.
  Measured in that task's own commit history: an unbatched per-entry-fork version cost ~44s
  against a 1,733-entry real backlog; the batched version brought it to ~3s.
- `-T@` (epoch mtime) and plain integer-second age-threshold comparison throughout, never
  `-mtime`/day-granularity -- consistent with this task's own "`find -mtime +1` truncates to
  whole days" hazard note.
- Ownership check via the already-existing `is_owned_by_current_uid` predicate (reused, not
  reimplemented).
- A live-process-reference exclusion (`take_tmp_fixture_live_refs`/
  `tmp_fixture_is_live_referenced`): one frozen pass over every process's `/proc/*/cwd` and every
  `/proc/*/fd/*` symlink, resolved in a single batched `readlink -f <many args>` call (avoiding
  ~23s of per-symlink forking measured during that pass's own development), producing a
  deduplicated set of live-referenced paths under `$TMP_FIXTURE_ROOT`; a candidate is excluded if
  it equals or is a descendant of any live-referenced path.
- FORCE-gated three-mode contract (report under no-flag/`--dry-run`, act only under `--force`),
  the same contract `run_claude_pass`/`run_lean_pass` use, chosen because removal is
  irrecoverable (recorded explicitly in that task's own Decisions).
- Default threshold `TMP_FIXTURE_REAP_MIN=1440` (24h), documented in `print_help()`.

**Test harness precedent** (`test-claude-refresh-matcher.sh`, block `(l)`, ~line 2559 onward):
synthetic `TMP_FIXTURE_ROOT` (never real `/tmp`) and synthetic `PROC_ROOT` built with real
`mktemp -d` fixtures, nine assertions covering each candidacy gate independently (ownership, no
live cwd/fd reference, age threshold) and FORCE-gated removal mechanics including the
non-writable-content leak mechanism. This is the pattern any new pass's own test block should
follow if placed in `claude-refresh.sh`; `task-lock.sh`/`reap-session-runtime-files.sh` have
their own separate, independently-run test files if placed as standalone scripts instead.

**Documentation-sync gap, pre-existing (not introduced by this task).** Confirmed by direct
grep: zero occurrences of `tmp_fixture`/`TMP_FIXTURE`/"leaked test-fixture"/"leaked fixture" in
`commands/refresh.md`, `skills/skill-refresh/SKILL.md`, or `systemd/claude-refresh.service`.
`commands/refresh.md`'s and `SKILL.md`'s Pass Inventory tables both still list only rows 1-5 (the
original five internal passes) and both still say "Only rows 1-5 ... are reached by that
cadence" / "Only `claude-refresh.sh`'s five internal passes (rows 1-5)". `claude-refresh.service`'s
header comment still says "main() calls exactly five pass functions." Only `print_help()` inside
`claude-refresh.sh` itself was updated ("Runs six passes every invocation ..."). This means the
*current* row-for-row agreement between `refresh.md` and `SKILL.md` is accurate only insofar as
both tables are equally (and identically) stale -- they agree with each other, but neither agrees
with the live script.

**Live `/tmp/claude-$UID` directory structure** (verified on this machine, UID 1000):
```
/tmp/claude-$UID/
  <project-slug>/            # slugified absolute cwd path, e.g. "-home-benjamin--config-nvim"
                              # -- always starts with "-" because it is an absolute path with
                              # "/" replaced by "-"
    <session-uuid>/          # e.g. "4da705d0-1318-48c4-a8ae-e158d9d177d8" -- the Claude Code
                              # CLI session identifier, a bare UUID
      scratchpad/             # per-session scratch files
      started                 # a small marker directory (not a plain file)
      tasks/                  # background-task output files (*.output), written continuously
                              # while a backgrounded command runs
  bash-edit-diff/             # UNRELATED Claude Code feature, also nests UUID-like dirs at
                              # depth 2 -- NOT a session dir, must not be matched
  negmod/, loose files, ...   # unrelated ad hoc scratch content directly at depth 1
```
**Critical correctness detail**: a naive "every depth-2 directory under `/tmp/claude-$UID`" rule
would wrongly treat `bash-edit-diff`'s own depth-2 children as session dirs. The project-slug
dirs are reliably distinguishable because they are produced by slugifying an absolute path (so
they always start with `-`), and genuine session dirs additionally contain a `scratchpad`
subdirectory as a structural fingerprint. Both checks (name shape at depth 1, `scratchpad`
presence at depth 2) should be required together, not either alone.

**The staleness-key hazard this task names is real and independently reproduced here.** On a
live session directory inspected during this research, the directory's own mtime
(`1796167031`) was *older* than the mtime of a file written into its `tasks/` subdirectory
moments later (`1796167299`) -- i.e. the session dir's own mtime does not track writes to its
descendants at all (a directory's mtime updates only on direct-child add/remove, never on a
grandchild's content write). The only correct staleness key is a recursive `find -printf '%T@'`
over the whole session dir, taking the maximum.

**Session-identity mechanism (verified live).** `$CLAUDE_CODE_SESSION_ID`, present in the
environment of any Bash tool call from inside a Claude Code session, equals exactly the
session-UUID directory name:
```
CLAUDE_CODE_SESSION_ID=4da705d0-1318-48c4-a8ae-e158d9d177d8
CLAUDE_CODE_CHILD_NOTES_DIR=/tmp/claude-1000/-home-benjamin--config-nvim/4da705d0-.../started
```
When `/refresh` (or a new standalone script) runs under the hourly systemd timer, this variable
is simply unset -- there is no invoking session to protect, and the exclusion logic should treat
an empty/unset value as "nothing to exclude," not as an error. This identifier is **not** the
same namespace as this agent-system's own `sess_{timestamp}_{random}` session id (used for git
commits and task tracking); the latter never appears anywhere in this directory structure, so
implementation must read `$CLAUDE_CODE_SESSION_ID`, never the dispatch's own `session_id` field.

**Pattern-by-pattern check against the five named litter globs** (measured live, counts will
differ from the task description's 2026-11-20 figures -- the description itself warns these
figures were not re-verified, and indeed the corpus has grown, consistent with its own
"regenerates within days" claim):
| Pattern | Already covered? | Shape | Notes |
|---|---|---|---|
| `tmp.*` | **Yes** -- `run_tmp_fixture_pass` | files/dirs | Live-reference-checked, 24h default threshold. Should be excluded from the new litter sweep's allow-list. |
| `skill-task-data.*.json` | No | files | Plain JSON files, e.g. `skill-task-data.1000259.70.json`. |
| `sf1-*-test-*` "and siblings" | No | dirs | The bare `sf1-` namespace is far wider than the literal `sf1-*-test-*` shape: live counts show 20+ distinct `sf1-<word>-...` sub-prefixes (`sf1-plugin`, `sf1-ext`, `sf1-shadow`, `sf1-ready`, `sf1-rb`, `sf1-bridge`, etc.), most without `-test-` in the name at all, all apparently belonging to an unrelated project's (Sapience `sf1-engine`) test-harness temp-dir convention. "And siblings" is under-specified by the dispatch; see Risks. |
| `verify-touched-timings.*` | No | files (some zero-length) | e.g. `verify-touched-timings.CdWxfF`, `...owed-fallback` suffix variant observed. |
| `lb-*` | No | dirs | e.g. `lb-u316r3xm`. |

**Env-var naming precedent** is a single, consistent convention across every existing reap pass:
`<DOMAIN>_REAP_MIN="${<DOMAIN>_REAP_MIN:-<default>}"`, documented in the owning script's
`--help`/header with its derivation stated inline (`BUILD_WAITER_REAP_MIN`=60,
`BUILD_WAITER_CEILING_MIN`=240, `TASK_LOCK_REAP_MIN`=120, `ORCHESTRATOR_SESSION_REAP_MIN`=240,
`SESSION_REGISTRY_REAP_MIN`=240, `TMP_FIXTURE_REAP_MIN`=1440). The two new sweeps should mint
their own names in this same shape (e.g. `SCRATCHPAD_SESSION_REAP_MIN`,
`TMP_LITTER_REAP_MIN`/`AGENT_TEST_LITTER_REAP_MIN`) -- final names are a plan-time choice, but
must not collide with or be confused with `TMP_FIXTURE_REAP_MIN`, which governs a different,
already-existing pass.

### External Resources

Not applicable -- this is a pure codebase-internal, machine-local task (no external library,
framework, or published API involved). No web research was performed; all findings above come
from direct codebase and live-filesystem inspection, matching the Search Priority order (local
codebase first) this agent's own decision tree specifies.

## Recommendations

1. **Placement: `/refresh`-only skill Step(s) backed by new standalone script(s)**, mirroring
   `task-lock.sh reap` / `reap-session-runtime-files.sh`, rather than extending
   `claude-refresh.sh`. Reasoning, weighed against the alternative:
   - The task's own DONE WHEN criteria do not require hourly-timer reach -- only that `/refresh`
     (explicit invocation) reaches `/tmp`. The stated problem ("none of \[/refresh's] passes
     touches /tmp at all") is about the explicit-invocation surface, which this placement fully
     closes.
   - It eliminates the file-territory conflict with open task 586 outright (no edits to
     `claude-refresh.sh` or its test file at all), rather than merely scheduling around it as the
     dispatch's Shared-territory note anticipates. A batch orchestration involving both tasks no
     longer needs serialization.
   - It matches the row 6-11 precedent exactly (`/refresh`-only, not hourly-reached, each with
     its own standalone script and test file) -- an established, already-doubly-precedented
     shape (`task-lock.sh`, `reap-session-runtime-files.sh`), not a novel one.
   - `claude-refresh.sh` is already 2704 lines and growing from two directions (586's own
     continuing work plus this task); keeping new, structurally different domains (session
     directories vs. per-process references) out of it limits that file's growth and the
     concurrent-edit risk surface.
   - Counter-consideration, named rather than dismissed: `run_tmp_fixture_pass` is the single
     closest structural precedent for the litter sweep specifically (same domain: flat `/tmp`
     glob matching, same `is_owned_by_current_uid` reuse, same batching techniques), and placing
     inside `claude-refresh.sh` would make both new sweeps hourly-visible in the systemd journal,
     which has real value given the measured same-day regrowth rate. A **split placement**
     (litter sweep inside `claude-refresh.sh` as a close sibling of `run_tmp_fixture_pass`;
     scratchpad sweep as a skill Step, closer in shape to the session-registry sweep) is a
     defensible middle option worth the plan's explicit consideration, though it complicates the
     Pass Inventory tables by splitting one task's rows across two different gate/cadence
     treatments.
2. **Exclude `tmp.*` from the new litter sweep's pattern allow-list.** It is already covered by
   `run_tmp_fixture_pass` with a live-reference safety check the new sweep does not need to
   duplicate; including it in both passes risks the new sweep's (necessarily shorter) threshold
   reaping a `tmp.*` entry that the existing pass would have protected via its `/proc` cwd/fd
   check.
3. **Resolve "`sf1-*-test-*` and siblings" to an explicit, literal list before implementation.**
   The bare `sf1-` namespace spans 20+ unrelated sub-prefixes from another project's test
   harness; matching it broadly risks catching a live working directory that merely starts with
   `sf1-` for non-test reasons. Recommend enumerating the literal sibling prefixes the user
   intends (if known) rather than widening the glob, consistent with the dispatch's own
   "pattern-allow-listed, never wildcard-matched" instruction.
4. **Consider reusing (or re-deriving a scoped copy of) the live-process-reference-check
   technique for the scratchpad sweep**, not just the explicit self-exclusion the task mandates.
   The task requires only `$CLAUDE_CODE_SESSION_ID` self-exclusion plus the age threshold; a
   stronger (optional) protection would exclude *any* session dir still referenced by a live
   process's cwd/fd (e.g. a long-idle-but-still-open interactive session other than the invoking
   one), the same recall-for-safety trade `take_tmp_fixture_live_refs` already makes for `tmp.*`.
   This is a genuine cost/complexity tradeoff for the plan to weigh, not a requirement.
5. **When editing the Pass Inventory tables, also decide whether to backfill the pre-existing,
   undocumented `run_tmp_fixture_pass` row.** The tables' own prose claims to be "the single
   canonical list of every pass `/refresh` runs" -- a claim already false today regardless of
   this task. Since this task already touches both table files for its own rows, backfilling the
   missing row at the same time is a small, low-risk addition that restores the tables'
   completeness claim; leaving it undocumented is also defensible (it is task 586's own debt, not
   this task's), but should be an explicit plan decision either way, not a silent omission.

## Decisions

- **Research does not commit to a placement** -- the dispatch explicitly reserves that decision
  for the plan phase. This report's recommendation (skill Steps + standalone script(s)) is
  advisory, with the counter-case and a split-placement alternative both stated above for the
  plan to weigh and commit to with its own reasoning.
- Confirmed the staleness key must be computed recursively (max `find -printf '%T@'` over the
  whole session dir), never the session dir's own `stat` mtime -- re-derived independently
  against live data, not merely taken on the dispatch's word.
- Confirmed `$CLAUDE_CODE_SESSION_ID` (not this agent-system's own `session_id`) is the correct
  exclusion key, verified against this dispatch's own live environment.

## Risks & Mitigations

- **Risk**: implementing the litter sweep's `sf1-*-test-*` pattern as a bare, broad glob could
  catch a live, non-litter directory from the same namespace (e.g. an active `sf1-ready-mcp-*`
  working directory observed live with no `-test-` substring at all).
  **Mitigation**: resolve the exact literal pattern set at plan time (Recommendation 3); default
  to the narrowest named shape if the user does not supply an explicit sibling list.
- **Risk**: a litter-sweep threshold short enough to be useful ("worthless within hours") could
  reap a directory still in use by a slow-running test process, since this sweep (unlike
  `run_tmp_fixture_pass`) is not required to carry a live-reference check.
  **Mitigation**: set the default threshold generously relative to any observed test-suite
  runtime (the live corpus's oldest surviving entries were on the order of hours to ~1 day old,
  not minutes), and/or adopt Recommendation 4's reuse suggestion.
- **Risk**: a currently-idle-but-resumable interactive session (user stepped away without
  closing it) has its scratchpad dir reaped once past the age threshold, since only the
  *invoking* session is explicitly protected by id -- every other concurrently-active session
  relies on the age threshold alone, the same accepted trade every other age-threshold-only pass
  in this codebase already makes.
  **Mitigation**: set the default threshold conservatively relative to the measured backlog (the
  dispatch's own incident data: "619 session dirs idle >=48h"), and document the trade explicitly
  per the task's own documentation-coupling requirement.
- **Risk**: choosing the `claude-refresh.sh` placement creates real, live (not merely
  theoretical) file-territory contention with task 586, which has already landed one commit in
  that exact file and may land more before this task implements.
  **Mitigation**: the recommended skill-Step placement avoids this entirely; if the plan chooses
  the script placement anyway, re-read `claude-refresh.sh` immediately before editing (per this
  dispatch's own Territory concurrency guidance) and serialize against 586 in any batch
  orchestration, as the dispatch's Shared-territory note already anticipates.

## Context Extension Recommendations

None required for this meta task beyond what the task's own documentation-coupling requirement
already mandates (updating `commands/refresh.md` and `skills/skill-refresh/SKILL.md`). No
existing `.claude/context/` pattern file documents `/tmp`/scratchpad housekeeping specifically
(`context/index.json` has no `core-agent-system` topic matching "refresh"/"tmp"/"scratch"); a
future `context/patterns/tmp-sweep.md` consolidating the reap-threshold-derivation convention
across `claude-refresh.sh` and the `specs/` sweeps would be a reasonable, separate, non-blocking
follow-up, not required by this task's DONE WHEN.

## Appendix

- Search queries / commands used: `git log --oneline -- claude-refresh.sh`, `git log -1 --format
  ... 0d2c14f8e`, `find /tmp/claude-$(id -u) -maxdepth N`, `find /tmp -maxdepth 1 -name
  <pattern>`, `grep -rn "tmp_fixture\|TMP_FIXTURE\|Leaked Test-Fixture" commands/refresh.md
  skills/skill-refresh/SKILL.md systemd/claude-refresh.service`, `jq -r '.entries[] | select(...)
  | .topics[]?' .claude/context/index.json`.
- Key files read in full or in relevant part: `agent-system/extensions/core/scripts/claude-refresh.sh`
  (predicates, `run_tmp_fixture_pass`, `main()`, `print_help()`),
  `agent-system/extensions/core/commands/refresh.md`,
  `agent-system/extensions/core/skills/skill-refresh/SKILL.md`,
  `agent-system/extensions/core/systemd/claude-refresh.service`,
  `agent-system/extensions/core/scripts/tests/test-claude-refresh-matcher.sh` (test harness
  shape only), `specs/586_suite_gate_cost_standing_consumer/summaries/*.md`,
  `specs/state.json` (task 586 entry).
- Live machine state measured 2026-12-01 (this research pass), distinct from and more recent
  than the task description's 2026-11-20 measurement; absolute counts will continue to drift and
  should not be treated as a fixed target by the plan or implementation.
