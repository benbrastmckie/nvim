# Research Report: Task #410

**Task**: 410 - Close the result-sharing replay hole in `lake-build-guard.sh`: gate sharing on pre==post fingerprint
**Started**: 2026-11-30T00:00:00Z
**Completed**: 2026-11-30T00:00:00Z
**Effort**: small (single-function fix, two test cases, one header edit)
**Dependencies**: #170 (declared) — RESOLVED, see Decisions below
**Sources/Inputs**: Codebase (`agent-system/extensions/core/scripts/lake-build-guard.sh`,
`agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh`), `specs/state.json`,
`specs/archive/170_isolate_shell_suites_from_host_state/`, live test-suite execution
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The defect is confirmed exactly as the dispatch describes it: `decide_sharing()`
  (`agent-system/extensions/core/scripts/lake-build-guard.sh:603-633`) checks `state`,
  `post_fingerprint`, `scope_key`, and record age, but never reads `pre_fingerprint` —
  even though `pre_fingerprint` is already written at
  `write_inflight_record()` (line 515) and carried through unchanged by `finalize_record()`
  (line 533/540).
- The race window is concrete and traced to source: `run_as_holder()`
  (lines 874-908) computes `pre_fp` at line 876 **before** invoking the wrapped build, and
  `post_fp` at line 895 **after** it exits. An edit to a fingerprinted file made while the
  build is running lands inside that window — `post_fp` incorporates the edit, but `pre_fp`
  does not. A later waiter whose own current fingerprint also incorporates that same edit
  then satisfies condition 2 (`post_fp == waiter_fp`) and gets a replayed green result for a
  tree that was never actually built.
- The fix is a single added condition in `decide_sharing()`: require the record's own
  `pre_fingerprint` to equal its own `post_fingerprint`, failing closed (return 1) on a
  missing/empty `pre_fingerprint`. This mirrors the existing fail-closed treatment of a
  missing `scope_key` at lines 617-621, so the idiom is already established in the same
  function.
- The task's declared dependency (#170, "isolate shell suites from host state") is
  **already completed and archived** (`specs/archive/170_isolate_shell_suites_from_host_state/`,
  `.return-meta.json` status `implemented`). It deliberately left
  `test-lake-build-guard.sh` out of its own `file_scope` because the suite's memory-axis
  host-isolation (the `LAKE_BUILD_GUARD_PSI_PATH`/`LAKE_BUILD_GUARD_MEMINFO_PATH` fixture
  redirection, already present at the top of the test file) was verified closed by that task
  and needed no further edit. The serialization concern the dispatch describes is moot —
  task 170 is done, and this task is clear to edit `test-lake-build-guard.sh` without
  conflict.
- The current suite baseline, run live during this research pass, is **51 passed, 0
  failed**, matching the file's own header count (34 numbered cases + Test C/D/E + 12
  mutation checks). This is the number to diff against after the fix and new test cases
  land.

## Context & Scope

Researched the exact defect location, the data already available to fix it, the file's own
documented staleness policy (which needs a corresponding edit), the existing test harness's
fixture/concurrency idioms (to scope how the two required regression cases should be built),
and the declared dependency's actual current status. No external research was needed — this
is a self-contained internal shell-script fix with no third-party library or API surface.

## Findings

### Codebase Patterns

**The record schema already carries the needed field.**
`write_inflight_record()` (`lake-build-guard.sh:508-522`) writes `pre_fingerprint=$pre_fp`
at line 515; `finalize_record()` (529-550) re-reads it at line 533
(`pre_fp="$(get_record_field pre_fingerprint "$RESULT_PATH" || true)"`) and re-writes it
unchanged at line 540. The field survives from in-flight to complete state untouched — no
schema change is needed for the fix.

**The exact race window** (`run_as_holder()`, lines 874-908):
```
874  run_as_holder() {
875    local pre_fp scope_key
876    pre_fp="$(compute_fingerprint "$ROOT")"      # <-- pre-build snapshot
877    scope_key="$(compute_scope_key "$@")"
878    write_inflight_record "$pre_fp" "$scope_key"
...
890    run_lake_foreground "$@"                      # <-- the wrapped build runs here
891    local rc=$?
...
894    local post_fp
895    post_fp="$(compute_fingerprint "$ROOT")"      # <-- post-build snapshot
896    finalize_record "$rc" "$post_fp"
```
Any fingerprinted-file edit landing between line 876 and line 895 is captured by `post_fp`
but not `pre_fp`. That is precisely the race the dispatch's field-observed incident
describes (a docstring edit during an in-flight acceptance build).

**`decide_sharing()` as it stands** (lines 603-633) — four conditions, `pre_fingerprint`
absent:
```
603  decide_sharing() {
604    local waiter_fp="$1" waiter_scope_key="$2"
...
609    state="$(get_record_field state "$RESULT_PATH" || true)"
611    [ "$state" = "complete" ] || return 1
...
614    post_fp="$(get_record_field post_fingerprint "$RESULT_PATH" || true)"
615    [ -n "$post_fp" ] && [ "$post_fp" = "$waiter_fp" ] || return 1
...
620    record_scope_key="$(get_record_field scope_key "$RESULT_PATH" || true)"
621    [ -n "$record_scope_key" ] && [ "$record_scope_key" = "$waiter_scope_key" ] || return 1
...
630    [ "$age" -ge 0 ] && [ "$age" -lt "$max_age" ] || return 1
632    return 0
633  }
```
The scope-key block (617-621) is the exact pattern to copy for the new condition: read the
field via `get_record_field`, fail closed (`return 1`) if it is empty, otherwise compare it
to the value that must match. For the new condition the comparison is **not** against the
waiter's own value — it is a self-comparison of the record's two recorded fingerprints
(`pre_fingerprint` vs `post_fingerprint`), since the question is "did this build's own tree
move during the build," not "does this build's tree match the waiter's."

**`compute_fingerprint()`/`collect_fingerprint_files()`** (confirmed by reading both
functions in full): default mode is `stat`, hashing `find "$root" -type f -name '*.lean'
-not -path "$root/.lake/*"` plus `lakefile.lean`/`lakefile.toml`/`lake-manifest.json`/
`lean-toolchain` if present, via `stat -c '%n %s %y'` (nanosecond mtime). This means editing
any `.lean` file under the fixture root (e.g. `src/Foo.lean`, which `build_fixture()` already
creates) is sufficient to move the fingerprint for a new test case — no new fixture file type
is needed.

**The header's STALENESS POLICY block** (lines 184-237) is the authoritative policy
statement the dispatch asks to be kept in sync. It currently enumerates five conditions
(184-213); condition 2's gloss (200-202, "This is the 'result predates the waiter's own
edits' guard") is the exact overstatement the dispatch calls out — it is true only for an
edit made after the build finished, not one that raced the build itself. The new condition
belongs here as a renumbered addition, with 2's gloss corrected to scope it to "post-build"
edits only.

### Existing Test Harness Idioms (for the two required regression cases)

Read `test-lake-build-guard.sh` in full. Relevant precedents already in the suite:

- **`build_fixture()`** (lines 122-141) creates `src/Foo.lean` and `src/Bar.lean` under the
  fixture root plus a fake `bin/lake` controlled by env vars `FAKE_LAKE_OUT`, `FAKE_LAKE_ERR`,
  `FAKE_LAKE_EXIT`, `FAKE_LAKE_SLEEP`, `FAKE_LAKE_COUNTER`. `FAKE_LAKE_SLEEP=N` makes the fake
  `lake` sleep `N` seconds after printing its markers and before exiting — this is the exact
  knob needed to create a window to edit under.
- **Case 4** (lines ~265-286) is the closest existing precedent for the new race case: it
  backgrounds `run_guard ... &` with `FAKE_LAKE_SLEEP=1`, sleeps 0.3s in the test script
  itself to let the backgrounded holder acquire the lock and start sleeping, then issues a
  second concurrent `run_guard` and asserts exactly one real fake-lake invocation occurred
  (convoy-avoidance). The new case should follow the same `& ... sleep ... run_guard` shape,
  but add a mid-sleep edit to a fingerprinted source file, and change the assertion from
  "shares" to "does NOT share" (2 invocations, no `REPLAY:` marker).
- **`wait_until()`** (lines ~189-202) is the suite's bounded-poll helper (`kill -0`-style
  liveness, never an unbounded loop), already used elsewhere to wait on a backgrounded job's
  side effect rather than guessing a sleep duration.
- **Case 18** (lines ~560-574) and **Mutation D** (lines ~1204-1238) are the suite's existing
  model for "add one condition to `decide_sharing()`, then add a mutation that disables just
  that condition and shows it reintroduces sharing where it must not, while leaving an
  unrelated already-passing case's sharing intact" — directly transferable to a mutation test
  for the new pre==post condition, though the dispatch's TESTING section only requires the two
  regression cases, not a mutation (optional strengthening, not acceptance-required).
- **Case 19** (lines ~578-589, "identical-full-build sequence still shares") is the existing
  precedent for the dispatch's required inverse case ("an unraced build followed by an
  unchanged-tree waiter must STILL replay") — a second, _new_ case should assert this
  explicitly for the fixed function (not reuse case 19 verbatim, since the dispatch names it
  as a required regression case for this specific fix), but the shape (two sequential
  `run_guard` calls over an untouched fixture, assert exactly 1 real invocation, no `REPLAY:`
  needed/undesired distinction) is already proven in the suite.

### Dependency Status (Decisions-relevant finding)

`specs/state.json`'s live record for task 410 declares `"dependencies": [170]`. Task 170 does
not exist in `active_projects` or `completed_projects` — it is in
`specs/archive/170_isolate_shell_suites_from_host_state/`, whose `.return-meta.json` reports
`"status": "implemented"`. Its own reports (`01_ambient-host-state-audit.md`,
`02_corpus-triage-ledger.md`) and plan explicitly document `test-lake-build-guard.sh`'s
memory-axis isolation as "Instance A," confirmed closed (48/0 passing in isolation at the time),
and **deliberately excluded from that task's own `file_scope`** because there was no defect
left to fix there — exactly matching the dispatch's own framing ("the predecessor's own
`file_scope` understates its real footprint" — true, but the footprint it omits was already
fixed, not left open).

## Recommendations

1. **Add the sixth sharing condition to `decide_sharing()`**, placed after the existing
   `post_fingerprint` check (after line 615) since the two conditions are related (both read
   fingerprints), before the scope-key/age checks:
   ```bash
   local pre_fp
   pre_fp="$(get_record_field pre_fingerprint "$RESULT_PATH" || true)"
   [ -n "$pre_fp" ] && [ "$pre_fp" = "$post_fp" ] || return 1
   ```
   Fail closed on empty `pre_fp`, matching the `scope_key` precedent exactly (same
   `[ -n "$x" ] && [ "$x" = "$y" ] || return 1` shape, same comment style). `post_fp` is
   already in scope at that point in the function (read at line 614), so no second
   `get_record_field` call for it is needed.

2. **Update the header's STALENESS POLICY block** (lines 184-237):
   - Add a new numbered condition (renumber 4→5, 5→6, insert the new one as condition 3,
     immediately after condition 2 since it is the same fingerprint-fidelity family) stating:
     the record's own `pre_fingerprint` must equal its own `post_fingerprint` — i.e. the tree
     did not move WHILE the build that produced this record was running. A missing/empty
     `pre_fingerprint` is treated as not shareable (fail closed), same as condition 3's
     (renumbered 4's) `scope_key` treatment.
   - Correct condition 2's gloss (lines 200-202): it currently reads "This is the 'result
     predates the waiter's own edits' guard" as if it covers the whole staleness question.
     Narrow it to state it only establishes that the tree has not moved **since the build
     finished** — the new condition is what rules out a tree that moved **during** the
     build.

3. **Add exactly two cases to `test-lake-build-guard.sh`**, following this report's
   "Existing Test Harness Idioms" findings above:
   - **Race case**: background a `FAKE_LAKE_SLEEP`-equipped `run_guard` call, sleep briefly
     (case-4 precedent: ~0.3s) to let it acquire the lock and start sleeping, edit
     `src/Foo.lean` (append a line — any content change moves the nanosecond mtime
     `compute_fingerprint` stat-hashes), wait for the backgrounded job to finish (`wait` on
     its PID, per case 4's own idiom — not `wait_until` polling, since the exact PID is
     known), then issue a second equivalently-scoped `run_guard` call and assert: exit 0,
     **2** real fake-lake invocations (via `FAKE_LAKE_COUNTER`), and the second invocation's
     stderr does **not** contain `lake-build-guard: REPLAY:`.
   - **Inverse case**: an ordinary unraced `run_guard` call followed immediately by a second
     identically-scoped call with no edit in between — assert exit 0, **1** real invocation,
     and the second call's stderr **does** contain `lake-build-guard: REPLAY:`. This is
     structurally close to case 19 but should be its own numbered/named case per the
     dispatch's explicit requirement, so the fix's narrowing effect (refuses only the raced
     case) is pinned independently of case 19's continued passing.
   - Both cases need their own fresh fixture root (`build_fixture()` on a new `$WORKDIR/...`
     path), per the suite's own stated fixture-reuse hazard (header comment, lines ~18-23):
     reusing a fixture across cases risks a later case silently testing the cache instead of
     what it intends to.

4. **Redeploy after the source-store edit.** This repo's deployed `.claude/` tree is
   currently stale for the `core` extension (per this dispatch's own
   `<deploy-freshness-context>`), so the deployed mirror
   (`.claude/scripts/lake-build-guard.sh`, `.claude/scripts/tests/test-lake-build-guard.sh`)
   already needs a refresh independent of this fix; the implementation phase should run
   `bash .claude/scripts/deploy-headless.sh` (bounded-wait idiom, `timeout 540`/Bash-tool
   `timeout` raised to 600000ms) after landing the source-store edit, per the dispatch's own
   instruction and `context/patterns/external-process-wait.md` Rule 1.

## Decisions

- **Fail-closed semantics for missing/empty `pre_fingerprint`**: adopted, matching the
  existing `scope_key` precedent in the same function (lines 617-621). This also covers a
  pre-existing (hand-written or pre-this-fix) record with no `pre_fingerprint` value — such a
  record is never shared, which is the conservative, always-safe direction the header already
  commits to ("falls through to running a real build, which is always safe").
- **Placement of the new condition**: immediately after the existing `post_fingerprint`
  check, both functionally (order among the four independent `return 1` guards does not
  change behavior) and in the header's prose (inserted as the new condition 3, right after
  condition 2, since both are fingerprint-fidelity conditions and keeping them adjacent keeps
  the policy block's narrative coherent).
- **Dependency #170 is resolved**, not a live serialization constraint — confirmed by reading
  its archived `.return-meta.json` (`status: implemented`) and its own reports, which show
  `test-lake-build-guard.sh`'s host-isolation axis was verified closed and intentionally left
  out of that task's `file_scope` because no defect remained there. This task may proceed
  directly into planning/implementation without waiting on or re-opening task 170.
- **No mutation test added** for the new condition, since the dispatch's TESTING section
  names only the two regression cases (race + inverse) as required; a mutation test
  (disable the new condition, show it reintroduces the replay-hole shape while leaving an
  unrelated case green) would follow the Mutation D/L precedent exactly and is a reasonable
  optional strengthening for the implementation phase to consider, not a requirement this
  report is asserting.

## Risks & Mitigations

- **Risk**: a sleep-based race case is inherently timing-sensitive. **Mitigation**: the
  suite's own case-4 precedent already uses this exact shape (background a sleeping build,
  fixed short sleep before the second action) and passes reliably in the current 51/0
  baseline; the new case's edit-then-wait step is strictly less timing-sensitive than case 4's
  own convoy-avoidance assertion, since it waits on the backgrounded job's actual completion
  (`wait "$pid"`) rather than racing a fixed sleep against it.
- **Risk**: the new condition could over-broadly reject sharing (regressing case 19's
  "identical-full-build sequence still shares" or similar already-passing cases).
  **Mitigation**: for any unraced build, `pre_fp` and `post_fp` are computed over an
  unchanged tree and are therefore equal by construction — the new condition is a no-op
  pass-through on every currently-passing case; the dispatch's required inverse case is
  exactly the targeted regression check for this.
- **Risk**: header/code drift if the condition numbering edit is incomplete.
  **Mitigation**: the five existing conditions are a flat, numbered list (184-213) with no
  cross-references elsewhere in the repo (confirmed by grep — no other file under
  `agent-system/` or `.claude/` references `decide_sharing()` or `STALENESS POLICY` by name
  except the deployed mirror), so the renumbering is self-contained to this one header block.

## Context Extension Recommendations

None. The staleness policy is fully self-documented in the script's own header comment, which
is the dispatch's named authoritative source and the correct place for the update — no
separate `.claude/context/` file duplicates or should duplicate this policy.

## Appendix

- Search/inspection commands used: `grep -n` for `pre_fingerprint|post_fingerprint|decide_sharing|STALENESS POLICY|scope_key|REPLAY` across both the guard script and its test suite; full `Read` of `decide_sharing()`, `write_inflight_record()`, `finalize_record()`, `run_as_holder()`, `compute_fingerprint()`, `collect_fingerprint_files()`, `cmd_result()`; full read of the test suite's header, fixture builders, `run_guard()`, `wait_until()`, and case 4/18/19/Mutation D/L.
- Live verification: `bash agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` → `Passed: 51 / Failed: 0` (current baseline before this fix).
- `jq` queries against `specs/state.json` to resolve task 410's dependency (`[170]`) and confirm its absence from `active_projects`/`completed_projects`; `grep`/`find` against `specs/archive/` to locate and read task 170's archived `.return-meta.json`, plan, and both reports.
- `grep -rl` across `agent-system/` and `.claude/` for `decide_sharing`/`STALENESS POLICY` to confirm no other file references these internals outside the guard script, its test suite, and the stale deployed mirror.
