# Research Report: Task #514

**Task**: 514 - Convergence guard blind to zero-dispatch cycles
**Started**: 2026-11-27T16:30:00Z
**Completed**: 2026-11-27T17:10:00Z
**Effort**: medium
**Dependencies**: None (file-scope overlap with tasks #420 and #487 is a serialization concern,
not a dependency; the admission gate's file-scope collision deferral handles it mechanically)
**Sources/Inputs**: Codebase (agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh,
scripts/lib/file-scope-overlap.sh, scripts/tests/test-orchestrate-cycle-plan.sh), dispatch-file
addendum (issue-log correction), repository `.claude-extensions.json` source-dir resolution
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The defect is confirmed exactly as the dispatch's addendum (the corrected version) describes:
  `probed_dispatch` (built at `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh:2219-2244`
  from a read-only `task-lock.sh check` probe) is the array the "Convergence guard" block
  (`:2246-2259`) tests, but six `continue` sites further down the live per-task loop
  (`:2740`, `:2762`, `:2766`, `:2981`, `:3004`, `:3165`) can each drop a candidate from the final
  emitted `out_dispatch_rows` while it still counted as "probed", so the else-branch resets
  `.consecutive_no_dispatch_cycles` to 0 even on a cycle that dispatches nothing.
- **New finding beyond the dispatch's own enumeration**: a *seventh*, structurally identical
  blind spot exists in the H1 hard-mode per-phase-selection loop (`:2477-2609`), which narrows
  `probed_dispatch` to `probed_dispatch_post_h1` by moving every H1-refused candidate to
  `out_blocked_rows` (`:2600-2606`) — strictly *after* the guard has already read `probed_dispatch`
  at `:2247`. This path is conditional on `hard_mode=true` and an `implement`-phase candidate, but
  unlike the other six it is **not acquire-specific and fires in `--dry-run` mode too**, since
  dry-run's own `out_dispatch_rows` is built directly from `probed_dispatch_post_h1`
  (`:2708-2717`) with no further narrowing. Any remedy that compares `probed_dispatch` against a
  later-computed set must account for this path as well, not only the six acquire/build-time
  exclusions the dispatch names.
- The addendum's own correction is independently verified: the admission-time defer
  (`admit_decision[$t] = "defer"`, checked at `:2179-2182`) and the `__WHOLE_TREE__`
  file-scope-collision sentinel (which lives solely in `scripts/lib/file-scope-overlap.sh:45` and
  never appears in `orchestrate-cycle-plan.sh`) both run/resolve *before* `probed_dispatch` is
  built at `:2219`, so they correctly leave `probed_dispatch` empty and are not part of the blind
  spot — the first issue-log entry's claim that they sit downstream of the guard was wrong, and
  the correction entry's narrower account (acquire-time failure is the actual mechanism) matches
  the live script.
- The `plan_cache` write guard (`:795-799`) already makes a deliberate precedent for "does an
  aux-only composition count as a dispatch": it gates on `${#out_dispatch_rows[@]} -gt 0` alone,
  deliberately excluding `out_aux_dispatch_rows` (documented at `:768-794`, because an aux
  dispatch never runs `orchestrate-cycle-postflight.sh`, the sole `del(.plan_cache)` site). Any
  convergence-guard fix that also switches to counting `out_dispatch_rows` inherits this same
  exclusion for free and should be described as consistent with it, per the dispatch's own
  instruction.
- No existing regression coverage targets this guard at all: `scripts/tests/test-orchestrate-cycle-plan.sh`
  (6831 lines) contains zero occurrences of `convergence_guard`, `consecutive_no_dispatch`, or
  `probed_dispatch` in test logic. The suite does already build real fixture workdirs with a real,
  unmodified `task-lock.sh` (confirmed at `:51` and `:74` of the test file), so the dispatch's
  requested regression shape ("probe non-empty, emitted dispatch[] empty, counter must increment")
  is constructible today by holding a task's lock under a different session ID before invoking
  the script, without needing to fake or stub `task-lock.sh`.

## Context & Scope

This is a `meta` task whose edit target is the source store
(`agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`), never the deployed
`.claude/scripts/orchestrate-cycle-plan.sh` mirror — confirmed via `.claude-extensions.json`'s
`extensions.core.source_dir` field, which resolves to
`/home/benjamin/.config/nvim/agent-system/extensions/core`. The dispatch file states the deployed
copy is byte-identical to the source-store copy at task-creation time, which this research did
not need to re-verify since all edits in the eventual implementation phase will land in the
source store and then redeploy.

The scope of this research was to (1) verify the defect's mechanism exactly as the dispatch's
corrected addendum describes it, since the dispatch explicitly warns that recorded line numbers
"were accurate when the correction was written; re-derive rather than trust them", and (2) survey
what the fix needs to preserve (the legitimate reset path, the aux-only exclusion precedent) and
what test infrastructure already exists for a regression test.

## Findings

### Codebase Patterns

**The guard's actual predicate and placement** (current line numbers, re-derived against the
live file — do not reuse the dispatch's own numbers, which were accurate only at an earlier
commit):

- `probed_dispatch` is declared and populated at `:2219-2244`, from a loop over
  `dispatch_candidates` that calls `task-lock.sh check "$t"` (read-only) for each and appends to
  `probed_dispatch` on exit codes `0`/`2`, on exit `1` only when the lock holder is this session,
  and on any other exit (`3`, "degraded") optimistically.
- The "Convergence guard" block immediately follows at `:2246-2259`:
  ```
  if [ "${#probed_dispatch[@]}" -eq 0 ] && [ "${#eligible_tasks[@]}" -gt 0 ]; then
    new_counter=$(( $(mt_get '.consecutive_no_dispatch_cycles') + 1 ))
    ...
    if [ "$new_counter" -ge 3 ]; then
      stop_reason="convergence_guard"
      ...
    fi
  else
    mt_set '.consecutive_no_dispatch_cycles = 0'
  fi
  ```
- **Six exclusion paths** sit between this guard and the sole live-mode `out_dispatch_rows+=`
  append site at `:3232` (dry-run's own append site is `:2715`, discussed separately below since
  it is not where the acquire-time blind spot applies):
  1. `:2739-2740` — `project_name` unresolvable in state.json → `out_deferred_rows`, `continue`.
  2. `:2759-2762` — "locked by another session at acquire time" (the real, mutating
     `task-lock.sh acquire` call at `:2754`, distinct from the read-only `check` that fed
     `probed_dispatch`) → `out_deferred_rows`, `continue`.
  3. `:2763-2766` — `task-lock.sh acquire` errored (any other non-zero exit) → `out_deferred_rows`,
     `continue`.
  4. `:2978-2981` — `orchestrate-build-dispatch.sh` failed (non-zero exit) → `out_deferred_rows`,
     `continue`.
  5. `:3000-3004` — Identity-vs-state consistency assertion: the composed dispatch file's own
     `dispatch_seq` line disagrees with the seq this cycle decided → `out_deferred_rows`,
     `continue`.
  6. `:3162-3165` — identical-dispatch convergence guard (Fix 2): dispatch content hash matched
     the previous dispatch twice in a row → `out_blocked_rows`, `continue`.
  Every one of these sites is reached only via iterating `probed_dispatch_post_h1` (the loop
  header is `:2735`), which is itself derived from `probed_dispatch` — so a task excluded at any
  of these six sites was still counted into `probed_dispatch` (and, if it survived H1, into
  `probed_dispatch_post_h1`) at the time the guard ran, long before any of them fired.

- **The dominant real-world case is #2** (acquire-time lock failure), exactly as both issue-log
  entries record: the read-only `check` at `:2221` can pass (lock free, or held by this session)
  while a concurrent session's `acquire` call wins the race before this script's own `acquire` at
  `:2754` runs — a TOCTOU window inherent to splitting "probe" and "acquire" into two separate
  calls, which is itself a deliberate, documented design (the probe loop's own header comment:
  "part of the shared decision set — never `acquire` here", because `--dry-run` must never
  mutate). The gap is not a bug in the probe/acquire split itself — it is that the convergence
  guard reads the *probe* side of that split as if it were the *outcome* side.

**Seventh exclusion path (new finding, not named in the dispatch)**: the H1 hard-mode per-phase
selection block runs at `:2477-2609`, iterating `probed_dispatch` itself (not yet narrowed) to
compute `h1_blocked_reason[$t]` for implement-phase candidates under `hard_mode=true`. The actual
narrowing happens in a second pass at `:2598-2609`:
```
declare -a probed_dispatch_post_h1=()
for t in "${probed_dispatch[@]}"; do
  if [ -n "${h1_blocked_reason[$t]:-}" ]; then
    out_blocked_rows+=(...)
    continue
  fi
  probed_dispatch_post_h1+=("$t")
done
```
Every H1-refused task is moved to `out_blocked_rows`, never into `probed_dispatch_post_h1`, and
therefore never into `out_dispatch_rows` — but it was already counted into `probed_dispatch`
before the guard at `:2246` ran. If every surviving candidate this cycle happens to be
hard-mode implement candidates that H1 refuses (its own header comment names the refusal as
enforcing "exactly one blocking phase per task per cycle" — a tie-break among multiple phase
candidates, or a nonconforming-heading refusal), the guard resets the counter on a cycle that
dispatches zero tasks, by the identical mechanism the dispatch describes for the acquire-time
case. This path is narrower in applicability (hard mode + implement only) but is **not
acquire-specific**: unlike the six acquire/build-time paths, it is visible in `--dry-run` mode
too, because dry-run's `out_dispatch_rows` (`:2708-2717`) is built directly from
`probed_dispatch_post_h1`, which already has H1-refused tasks removed. This means the guard's
blind spot is not confined to the live-mode acquire window the dispatch frames it around; it
exists for any mechanism — present or future — that narrows `probed_dispatch` further down the
pipeline, and H1 is a concrete, already-shipped second instance of that pattern.

**Confirmation that the addendum's correction is accurate against the live script** (the dispatch
explicitly flags the first issue-log entry as wrong on this point, and asks it be re-verified
rather than trusted):
- The admission-time defer (self-modification tie-breaker and any other `defer` verdict) is
  checked at `:2179-2182`, inside the `dispatch_candidates` bucketing loop, which completes and
  is saved (`mt_save` at `:2216`) *before* the lock-probe loop that builds `probed_dispatch` even
  starts (`:2219`). A deferred task is `continue`d out of `dispatch_candidates` entirely, so it
  never reaches the probe loop and never inflates `probed_dispatch`. This matches the correction's
  claim exactly.
- `__WHOLE_TREE__` (the file-scope-collision ordering sentinel) is defined at
  `scripts/lib/file-scope-overlap.sh:45` (`whole_tree_claim_sentinel`) and does not appear
  anywhere in `orchestrate-cycle-plan.sh` — confirmed by a direct grep of the file. The sentinel
  reaches this script only indirectly, through whatever upstream admission computation populates
  `admit_decision`, which is already covered by the `:2179` defer check above.

**The `plan_cache` aux-exclusion precedent** the dispatch asks any fix to stay consistent with:
`:795-799`
```
if [ "$dry_run" != "true" ] && [ "$no_plan_cache" != "true" ] && \
   [ "${#out_dispatch_rows[@]}" -gt 0 ]; then
  mt_set ... '.plan_cache = {dispatch_seq_counter: ..., force_phases: $fp, plan: $plan}'
```
The guard's own header comment (`:768-794`) explains this is deliberate: an aux-only composition
(`out_aux_dispatch_rows` non-empty, `out_dispatch_rows` empty) must never write `plan_cache`,
because an aux dispatch structurally never runs `orchestrate-cycle-postflight.sh` — the sole
`del(.plan_cache)` site — so a cache entry gated only on "something was emitted this cycle" would
become permanently replayable. `out_aux_dispatch_rows` is populated earlier in the script
(`:1562`, `:1618`), from a wholly separate per-task decision pass (`:1435-1534`) that iterates
`task_args` directly and is unrelated to `eligible_tasks`/`dispatch_candidates`/`probed_dispatch`
— an aux-emitting task may or may not also be eligible for an ordinary dispatch this same cycle;
the two mechanisms are independent. **If the remedy switches the convergence guard to count
`${#out_dispatch_rows[@]}` instead of `${#probed_dispatch[@]}`, it automatically inherits the
same aux-exclusion the plan_cache guard already enforces** — an aux-only cycle would still
increment `consecutive_no_dispatch_cycles` under that predicate, which the task's own remedy
direction (b) says must be "a deliberate decision, kept consistent with" the plan_cache guard. No
code change is needed to achieve that consistency if direction (b) is chosen; it falls out of
reusing the same array.

### External Resources

Not applicable — this is a pure codebase-logic defect with no external library or documentation
dependency. No web research was performed.

## Recommendations

Both remedy directions named in the dispatch are structurally sound; a planner should pick
between them primarily on how they interact with the seventh (H1) exclusion path identified above
and with `--dry-run`:

- **Direction (b) — compare `${#out_dispatch_rows[@]}` instead of `${#probed_dispatch[@]}`,
  guard left in place at `:2246`.** This is almost certainly wrong as a literal in-place edit,
  because at `:2246` neither the acquire-time exclusions nor `out_dispatch_rows` itself exist
  yet — `out_dispatch_rows` is only ever appended to starting at `:2715` (dry-run) or `:3232`
  (live), both well after the guard's current position. Implementing (b) requires moving the
  guard's *evaluation* (not necessarily its narrative "## Convergence guard" comment block) to
  run after `emit_and_exit`'s dispatch/aux arrays are fully populated — i.e., effectively also
  doing (a). The dispatch's framing of (a) and (b) as alternatives undersells that (b) still
  requires re-siting the guard; the real choice is narrower: *what the guard compares*
  (`probed_dispatch` vs. the final `out_dispatch_rows` count) once it is moved, not *whether* to
  move it. Re-siting to immediately before `emit_and_exit "$cycle_count"` is called at end-of-script
  (after the live per-task loop concludes, and also reachable from the dry-run early-exit at
  `:2718`) would let one guard check serve both modes, provided it runs on BOTH exit paths
  (dry-run's `:2718` and the live path's natural fall-through to the script's end) rather than only
  one.
- **Direction (a) — re-site below the live per-task loop.** This is the more literal fix and
  naturally captures all six live-mode exclusions plus the H1 exclusion (H1 narrows
  `probed_dispatch` before the live loop even starts, so by the time the guard runs after the live
  loop, H1-refused tasks are already excluded by construction). It does **not**, on its own,
  change dry-run's behavior unless the guard is duplicated or shared on dry-run's own early-exit
  path — and since this research found the H1 blind spot already reproduces in dry-run today,
  the planner should treat "does the fixed guard also need to run on the dry-run exit path" as an
  in-scope question, not an afterthought. Dry-run is read-only and never persists
  `consecutive_no_dispatch_cycles` mutations in a way that matters operationally (no live loop
  ever runs under `--dry-run`), so this may be moot in practice — but it should be an explicit,
  recorded decision rather than silently inherited, consistent with the dispatch's instruction to
  decide deliberately rather than by accident.
- Either direction should preserve the legitimate reset: a cycle whose live loop actually appends
  >=1 row to `out_dispatch_rows` must still reset the counter to 0. This falls out naturally from
  either direction since the else-branch logic itself does not need to change, only what is
  tested in the `if`.
- The `stop_message` string at `:2253` should be rewritten to name the acquire-time/build-failure
  exclusions (items 1-6 above) rather than only "a tie-breaker defect ... or an unexpected
  file_scope_collision/session_active chain" — which, per the verified correction, describes a
  class that is already correctly invisible to `probed_dispatch` (because it's excluded upstream,
  at `:2179`) and therefore was never the actual cause of an unreachable `convergence_guard`
  stop_reason. If the H1 path is also folded into the same guard, the message should name it too
  (e.g., "...or every surviving candidate was an H1-refused hard-mode phase tie-break").
- Add regression coverage in `scripts/tests/test-orchestrate-cycle-plan.sh` for the shape "probe
  non-empty, emitted dispatch[] empty, counter must increment" — concretely constructible by
  pre-acquiring a candidate task's lock under a session ID other than the one the script under
  test will use (the suite's own existing pattern of calling the real `task-lock.sh` as an
  unmodified collaborator, confirmed at `:51`/`:74` of the test file, makes this straightforward:
  `task-lock.sh check` will pass if the lock is free, but acquiring it first under a foreign
  session ID forces the real `task-lock.sh acquire` call inside the script under test to fail at
  exclusion path #2). A second test case exercising the H1 path (hard mode, implement phase, a
  plan file whose next phase heading is nonconforming or disputed so H1 refuses it) would
  additionally close the gap this research newly identified, though the dispatch did not
  explicitly ask for H1 coverage — flagging it as an in-scope addition for the planner to confirm.

## Decisions

- Verified: the guard's actual predicate, placement, and the six acquire/build-time exclusion
  paths match the dispatch addendum's corrected account exactly, at current line numbers (the
  addendum's own line numbers are stale; this report's are current as of this research).
- Verified: the addendum's retraction of the first issue-log entry's claim (that the
  self-modification tie-breaker and `__WHOLE_TREE__` run downstream of the guard) is correct —
  both resolve upstream of `probed_dispatch`'s construction.
- New finding, not previously recorded: the H1 hard-mode per-phase-selection loop is a seventh,
  structurally identical exclusion path, conditional on `hard_mode=true` and an implement-phase
  candidate, and — unlike the six acquire-time paths — reproducible in `--dry-run` mode as well
  since dry-run's `out_dispatch_rows` is built directly from the post-H1 array.
- No code change was made in this research phase; this task remains `meta`/source-store-scoped
  for the eventual implementation, which must edit
  `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` and redeploy via
  `deploy-headless.sh`, never the deployed `.claude/scripts/` mirror directly.

## Risks & Mitigations

- **Risk**: fixing the guard naively by re-siting it after the live loop without also handling
  the dry-run early-exit path could leave dry-run's own (already-latent) H1 blind spot
  unaddressed. **Mitigation**: the planner should explicitly decide whether dry-run needs the same
  guard applied on its own exit path, or whether it is acceptable to leave dry-run's counter
  mutation as-is (dry-run performs no live dispatch and its counter mutation has no operational
  consequence beyond what a subsequent live cycle would reset/increment correctly from a fresh
  read).
- **Risk**: changing the predicate to `out_dispatch_rows` without consulting the `plan_cache`
  precedent could lead to an inconsistent policy on aux-only cycles (one guard treating aux as "a
  dispatch happened", the other not). **Mitigation**: already addressed above — reusing
  `out_dispatch_rows` directly, rather than a separately-computed array, makes the two guards
  consistent by construction with no extra logic.
- **Risk**: the identical-dispatch halt (exclusion path #6, `:3162-3165`) is itself a convergence
  mechanism with its own halt condition; a naive re-siting that also folds this case into the
  primary convergence guard's counter could double-count or produce a confusing joint stop reason.
  **Mitigation**: the planner should keep the two guards' stop reasons (`convergence_guard` vs.
  the identical-dispatch halt's own inline blocked-row reason) textually distinguishable, as they
  are today, rather than merging their messages.
- **Risk (process, not code)**: the issue-log citation path
  `specs/445_gate8_expected_vs_new_failure_distinction/issues.jsonl` named in the dispatch does
  not exist at that path in the current repository (checked via direct `ls`/`find`) — most likely
  because that task directory has since been archived or renumbered by a vault operation, which
  is expected/normal churn for `specs/**` paths and does not affect this report's findings, all of
  which were independently re-verified against the live script rather than taken on the issue
  log's authority alone.

## Context Extension Recommendations

none

## Appendix

- Search queries used (local only): `grep -n "Convergence guard\|probed_dispatch\|consecutive_no_dispatch_cycles\|stop_reason\|out_dispatch_rows\|probed_dispatch_post_h1"`,
  `grep -n "plan_cache\|aux-only\|aux_only"`, `grep -n "out_aux_dispatch_rows+="`,
  `grep -n "admit_decision\|defer\""`, `grep -rn "__WHOLE_TREE__"` against
  `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` and
  `agent-system/extensions/core/scripts/lib/file-scope-overlap.sh`.
- Files read in full or by targeted range: `orchestrate-cycle-plan.sh` lines 1400-1534, 1680-1842,
  2090-2270, 2420-2620, 2698-2770, 2960-3010, 3160-3170; `file-scope-overlap.sh` (grep only);
  `scripts/tests/test-orchestrate-cycle-plan.sh` (header/structure grep only, 6831 lines total).
- `.claude-extensions.json` consulted to resolve `extensions.core.source_dir` for the
  source-store/deploy-boundary rule.
