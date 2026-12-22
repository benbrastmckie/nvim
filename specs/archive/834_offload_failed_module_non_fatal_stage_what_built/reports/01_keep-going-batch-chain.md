# Research Report: Make a Failed Module Non-Fatal to an Offload Run

- **Task**: 834 - Offload failed module non-fatal, stage what built
- **Started**: 2026-12-13T12:57:00Z
- **Completed**: 2026-12-13T13:40:00Z
- **Effort**: ~1 hour
- **Dependencies**: None
- **Sources/Inputs**:
  - `agent-system/extensions/solver/scripts/solver-offload-run.sh` (live read, lines 1-30,
    380-1114)
  - `agent-system/extensions/solver/scripts/lib/solver-offload-guard-lib.sh` (header)
  - `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` (grep)
  - `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` (grep,
    lines 930-1021)
  - `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` (grep, lines
    158-180)
  - `git log` on the implementation file; `specs/ROADMAP.md`, `specs/TODO.md` (task 812
    backlog-overlap sanity check)
- **Artifacts**: this report
- **Standards**: report-format.md, return-metadata-file.md, route-verdict.md,
  research-route-rubric.md
- **Landing Target**: resolved — library-module —
  `agent-system/extensions/solver/scripts/solver-offload-run.sh`

## Executive Summary

- The dispatch's own mechanism claim is confirmed exactly as stated by a live read: the batch
  build loop joins each `lake build -o outputs-<N>.jsonl ...` with `&&`
  (`solver-offload-run.sh:649`), and the single `lake cache stage` call is the last link in that
  same chain (`:660`) — one failing batch short-circuits the whole thing and `lake cache stage`
  never runs.
- **A second, independently necessary fix site exists that the dispatch description did not
  name**: even if `lake cache stage` ran despite a batch failure, the run never reaches it,
  because the OUTER `STEPS` loop (`preflight provision sync build stage return unstage verify
  destroy`, `:380`) treats a non-zero build-step sentinel as `RUN_FAILED=1; break` (`:791-792`),
  which exits the entire step loop before `stage`/`return`/`unstage`/`verify` ever run. Only
  `destroy` still fires, via the exit trap. A correct fix must change BOTH the remote shell
  chain's join semantics AND the local control-flow's break condition — fixing only the
  remote-side `&&` without also changing the local break would still discard every built module,
  because the fetch-home steps would never execute.
- The repair is coherent with the existing guard: `guard_check_staging_dir` validates per-hash
  package ownership of whatever `outputs.jsonl` contains; it imposes no completeness requirement,
  so a partial, keep-going-produced `outputs.jsonl` passes the same guard a complete one does.
- The existing `verify` step (the replay gate) already has the machinery to report a partial
  result correctly: on a non-zero gate it classifies the failure and runs a per-module diagnostic
  (`toolchain_replay_refusal_diagnostic`) naming which modules disagree — this is very likely the
  mechanism the acceptance test's "local gate still reports the other built modules Replayed"
  language is pointing at, and the research found no reason it would need to change, once the
  partial artifacts are actually allowed to reach it.
- One load-bearing implementation detail could not be confirmed by static reading alone and is
  flagged as an open question for planning: whether `lake build -o FILE ...` writes `FILE` at all
  when the build fails partway through a batch. The merge segment at `:659`
  (`head -n1 outputs-${_bi}.jsonl`, `tail -n+2 outputs-${_bi}.jsonl`) currently assumes every
  batch's output file exists; a keep-going chain must tolerate a missing or empty file for a
  failed batch, and the correct tolerance shape depends on this unconfirmed Lake behavior.
- The existing dry-run test suite (`test-solver-offload-run-dryrun.sh`, cases 18-19) exercises
  only the **assembled `BUILD_CMD` string** — dry-run mode never actually invokes `lake build` at
  all (`:676-689` fabricates synthetic staging content directly) — so no existing test exercises
  a real batch failure today, and the repair's own test strategy will necessarily be
  string-shape assertions on the new `BUILD_CMD`, consistent with how cases 19a/19b already work.

## Context & Scope

Scope is exactly the dispatch's stated mechanism: the `build` step's batch loop in
`solver-offload-run.sh`, which joins per-batch `lake build` invocations and the single `lake
cache stage` call with `&&`, so one module's failure discards every already-built module along
with the rented machine. The task explicitly excludes three other known defects in the same file
(cold-path elan bootstrap gap, `solver-offload-snapshot.sh --create` reaping its own product, the
remote `--dry-run` joined with `;` rather than `&&`) and explicitly does not bundle task 812
(`cross_task_warm_solving_queue`), which depends on this repair's economics but is not a
dependency of it.

This research reads the live source store at
`/home/benjamin/.config/nvim/agent-system/extensions/solver` (the resolved
`.extensions.solver.source_dir`), per the Task Siting rule — this task is correctly sited in this
repository.

## Findings

### Confirmed: the `&&`-chain mechanism (dispatch's own claim)

- `solver-offload-run.sh:649`: `BATCH_BUILD_SEGMENT="${BATCH_BUILD_SEGMENT}elan run $(...) lake
  build -o outputs-${BATCH_COUNT}.jsonl --package ${ROOT_PKG} ${_batch_modules_joined} && "` —
  every batch segment ends in `&& `.
- `solver-offload-run.sh:660` (batch-list branch of `BUILD_CMD`): the controls-regeneration
  clause is `;`-joined (deliberately, per its own comment, so a non-zero generator never blocks
  the build), then `${BATCH_BUILD_SEGMENT}` (the `&&`-chained batches), then
  `${MERGE_OUTPUTS_SEGMENT}` (also `&&`-joined ahead of it), then the existence-gated pin gate
  (`{ ! [ -f scripts/check-pins.sh ] || bash scripts/check-pins.sh ... ; } &&`), then finally
  `elan run $(...) lake cache stage outputs.jsonl ${REMOTE_STAGING_DIR}`. One failing batch
  short-circuits everything after it in the chain, including the merge and the stage call.
- The two constraints the dispatch calls out as must-preserve are both confirmed live:
  - `LAKE_ARTIFACT_CACHE`/`LAKE_RESTORE_ARTIFACTS` are `export`-ed at the head of `BUILD_CMD`
    (`:660-662`), not as a `VAR=value` prefix, specifically because a prefix form would scope the
    assignment to one command and never reach `lake cache stage` after the `&&` — confirmed by
    the comment at `:564-570` and the literal `BUILD_CMD` construction.
  - The pin gate (`:590-600` comment, `:660` code) is existence-gated
    (`! [ -f scripts/check-pins.sh ] || ...`) and positioned AFTER the build (because
    `.lake/packages` does not exist until the build materializes it), `&&`-joined ahead of
    staging. It is a real gate, distinct from a module build failure, and the repair must keep
    distinguishing the two — see Recommendations.

### New finding: the outer `STEPS`-loop break is an equally necessary second fix site

`STEPS=(preflight provision sync build stage return unstage verify destroy)` (`:380`) is a `for`
loop; each step's failure path sets `RUN_FAILED=1; break`. The `build` step case specifically:
after the remote sentinel is polled, `BUILD_REMOTE_FAILED=1` on any non-zero sentinel value
(`:733-738`), and at `:791-792`:

```
if [ "$BUILD_REMOTE_FAILED" -eq 1 ]; then
  RUN_FAILED=1; break
fi
```

`break` here exits the `for STEP in "${STEPS[@]}"` loop entirely — `stage` (the remote guard
check, `:797-822`), `return` (fetch the staging directory home, `:824+`), `unstage`, and `verify`
never run. Only `destroy` still executes, via the registered EXIT trap (confirmed by the comment
at the `destroy)` case, `:1101-1104`, which says the trap already covers this and the explicit
call is "for the ordinary-success path's destroy visible in the step loop's own output").

This matches the measured consequence described in the dispatch exactly: even on a hypothetical
world where the remote-side `&&`-chain were already fixed and `lake cache stage` ran despite a
failing batch, this outer `break` would still prevent the `return` step from ever copying the
staged directory home. **The dispatch's "mechanism" section, read literally, names only the
remote-side chain; the fix cannot work by touching only that chain.** Both sites must change
together: the remote shell command must distinguish "a module failed" from "the pin gate
refused" (or other catastrophic failure) and reach `lake cache stage` regardless of the former,
AND the outer bash control flow must stop treating "some modules failed but staging happened" the
same as "stop everything now" — it needs to continue through `stage`/`return`/`unstage`/`verify`
on that outcome while still recording the run as failed at the end.

### The guard step imposes no completeness requirement — partial staging is compatible

`solver-offload-guard-lib.sh`'s header (lines ~38-58) states the remote-side check
(`guard_check_mappings`/`guard_check_staging_dir`) validates, per record/hash in `outputs.jsonl`,
that the hash's package directory under `<lake_cache_dir>/outputs/` is exactly `ROOT_PKG` — it
fails closed on an unreadable file, a malformed line, or a hash owned by another package, but it
never asserts the record count is complete or matches an expected target list. A merged
`outputs.jsonl` containing only the batches that actually built therefore passes this guard on
the same terms a complete one does; the guard is not a blocker to this repair.

### The `verify` step already has per-module partial-result diagnostics

The `verify` step's non-zero-gate branch (around lines 940-995) already classifies the failure
(`toolchain_gate_failure_class`) and, for a genuine replay refusal (as opposed to an unbuilt local
dependency closure), runs `toolchain_replay_refusal_diagnostic` — a per-module, per-comparison
diagnostic reading the remote build's own captured trace (`remote-build-probe` evidence) against
the local recompute. Nothing found in this research suggests `verify` needs new logic to report
"the other built modules Replayed" per the acceptance test's language; that capability already
exists and is reached by `lake build --no-build`'s own per-module output lines
(`$GATE_OUT_FILE`), which are `cat`-ed unconditionally (`cat "$GATE_OUT_FILE" 2>/dev/null || true`,
just before the non-zero-gate branch). The repair's job is to let execution actually reach this
step with a partial staging tree, not to add new reporting inside it.

### Test-infrastructure implication: dry-run never executes a real batch failure

`test-solver-offload-run-dryrun.sh` cases 18-19 (lines 930-1021) assert properties of the
**assembled `BUILD_CMD` string** (count of `lake build` substrings, count of `lake cache stage`
substrings, presence of the merge segment) — under `DRY_RUN=1`, `solver-offload-run.sh:676-689`
never executes `BUILD_CMD` at all; it only echoes it and fabricates a synthetic staging
directory directly. This means:
- No existing test exercises a genuine batch failure or the keep-going behavior end to end.
- The planner's own test strategy for this repair will, consistent with the existing suite's own
  convention, necessarily be a string-shape assertion on the newly assembled `BUILD_CMD` (e.g.
  "no bare `&&` directly between two batch segments", "exactly one `lake cache stage` substring,
  unconditioned on batch count", "a failed-module marker/log construct present once per batch
  segment") rather than a true execution test — this is not a gap introduced by the repair, it is
  the pre-existing shape of this test file's dry-run coverage.

### Open question not resolved by static reading (flagged for planning)

Whether `lake build -o outputs-<N>.jsonl ...` writes `outputs-<N>.jsonl` at all when the build
fails partway through the batch (vs. writing nothing, or writing a file with no data lines) was
not confirmed — this research had no live Lake build to observe, only the script's static text.
The merge segment (`:659`) currently does `head -n1 "outputs-${_bi}.jsonl"` and
`tail -n +2 "outputs-${_bi}.jsonl"` unconditionally for `_bi` in `1..BATCH_COUNT`; under a
keep-going chain, a failed batch's file may not exist, forcing the merge loop to skip a missing
file and to source its one header line from the first batch that DID produce a file (never
hardcoded to batch 1, since batch 1 could itself be the one that failed). This is a concrete
implementation detail the plan phase should settle, ideally by a small isolated experiment
(a one-module batch intentionally pointed at a module that fails to build, observed locally)
rather than by assumption.

## Decisions

- Scope is confirmed as exactly the batch-build-chain mechanism the dispatch names, with one
  necessary scope addition: the outer `STEPS`-loop break condition at `solver-offload-run.sh:791`
  is in scope as a second, equally load-bearing fix site, not an optional nice-to-have. A plan
  that edits only the remote `BUILD_CMD` chain without also touching this local break would ship
  no observable improvement — the measured consequence (28 built modules discarded) would recur
  unchanged.
- The `verify` step's existing partial-result diagnostics are left alone; the repair does not
  need to add reporting logic there. This is a ground addition to the dispatch's stated plan
  shape, not a reversal of anything: the dispatch did not address `verify` at all, and this
  research found no gap in it worth closing as part of this task.

## Recommendations

- Change `BATCH_BUILD_SEGMENT`'s join from `&&` to a keep-going form that, per batch: runs
  `lake build -o outputs-${BATCH_COUNT}.jsonl ...`, captures its own exit status, and on failure
  records a marker naming the batch number and its module list (the module names are already
  available locally in `_batch_modules_joined` — embed them directly into the recorded marker
  rather than re-deriving them from the combined build log) — then always proceeds to the next
  batch via `;`, never aborting the loop itself.
- Keep `lake cache stage outputs.jsonl ${REMOTE_STAGING_DIR}` reached unconditionally after the
  batch loop and the merge, still inside the exported `LAKE_ARTIFACT_CACHE`/
  `LAKE_RESTORE_ARTIFACTS` environment, and still gated by the pin check with its existing
  semantics (a pin-gate failure stays a hard, distinct failure from "some module failed to
  build" — do not collapse the two into one signal).
- Fix the merge segment to tolerate a missing/empty `outputs-${_bi}.jsonl` for a batch that
  failed (skip it; source the single kept header line from the first batch that produced a
  non-empty file, never hardcode batch 1) — contingent on resolving the open question above
  about what Lake actually writes on a partial batch failure.
- Change the local `build`-step failure handling (`:791-792`) to distinguish "some batches
  failed but the remote sentinel indicates staging still ran" from "the remote build
  infrastructure failed outright" (pin gate refusal, unreachable host, poll-deadline timeout,
  every batch failing). On the former, do NOT `break`; continue into `stage`/`return`/`unstage`/
  `verify` so whatever built is actually fetched home, while still ending the run with
  `RUN_FAILED=1` and a message naming which modules failed by batch. On the latter, the existing
  `break` behavior is correct and should be preserved unchanged.
- Preserve the per-batch failure marker/log as run-record evidence (the same
  `runstate_preserve_evidence` mechanism the build step and verify step already use for other
  logs) so a later reader of the run record can see which modules failed without re-parsing the
  combined remote build log.
- Update `test-solver-offload-run-dryrun.sh` with new cases following the existing string-shape
  convention of cases 18-19: assert the per-batch segments are no longer joined by a bare `&&`
  that would abort the chain, assert `lake cache stage` still appears exactly once regardless of
  batch count, and assert a per-batch failure-marker construct is present once per batch segment.

## Risks & Mitigations

- **Risk**: collapsing "a module failed" and "the pin gate refused" into one failure signal would
  violate the dispatch's own explicit must-preserve constraint (the pin gate is a real gate and
  must keep gating). **Mitigation**: keep the pin gate's existing `&&`-joined, existence-gated
  position after the batch loop and merge, entirely separate from the per-batch keep-going
  marker; a pin-gate failure should still be a hard, loop-breaking failure at the outer level,
  distinct from a per-module build failure.
- **Risk**: the merge segment's unconfirmed dependency on what Lake writes on a partial batch
  failure (see Open Question above) could make the keep-going chain's merge step itself the new
  single point of failure, silently discarding good batches if a failed batch's missing output
  file is not handled defensively. **Mitigation**: resolve the open question with a small, cheap
  local experiment before or during planning, and write the merge loop defensively (existence
  check per batch file) regardless of the answer.
- **Risk**: changing the outer `STEPS`-loop break condition touches control flow shared by every
  other failure path in the `build` step (not just the batch-list branch) — a change scoped too
  broadly could accidentally let a single-invocation (non-batch) build failure also fall through
  to `stage`/`return`. **Mitigation**: scope the new "continue instead of break" branch narrowly
  to the batch-list case with a dedicated signal (e.g. a distinct sentinel value or a
  partial-failure marker file distinct from the plain non-zero exit code), leaving the
  non-batch-list build failure path's existing `break` behavior completely unchanged.

## Context Extension Recommendations

None identified — `context/project/solver/domain/cloud-offload.md` already documents the batch
mode's current (pre-repair) behavior accurately (lines 158-180); it will need a small update
once the repair lands, but that is ordinary plan/implementation-phase documentation upkeep, not a
pre-existing context gap this research surfaced.

## Appendix

- Search/grep patterns used: `grep -n "RUN_FAILED\|BATCH_COUNT\|BATCH_LIST_FILE\|runstate_mark\|STEPS=\|case \"\$STEP\"\|^STEPS" scripts/solver-offload-run.sh`; `grep -n "batch" context/project/solver/domain/cloud-offload.md`; `grep -n "batch\|BATCH" scripts/tests/test-solver-offload-run-dryrun.sh`; `grep -n "guard_check_staging_dir" scripts/lib/solver-offload-guard-lib.sh -A 40`.
- `.claude-extensions.json`'s `extensions.solver.source_dir` resolves to
  `/home/benjamin/.config/nvim/agent-system/extensions/solver`, confirming correct task siting
  per `.claude/rules/source-store-deploy-boundary.md`.
- Backlog-overlap sanity check: `specs/ROADMAP.md:185` confirms task 812
  (`cross_task_warm_solving_queue`) exists in `ready` status, consistent with the dispatch's own
  carried claim (not independently re-verified beyond this one line).
