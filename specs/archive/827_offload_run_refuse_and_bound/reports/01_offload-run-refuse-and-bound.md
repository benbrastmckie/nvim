# Research Report: Task #827

**Task**: 827 - Offload run refuse and bound
**Started**: 2026-12-12T08:58:36Z
**Completed**: 2026-12-12T09:40:00Z
**Effort**: medium (one file, five fixes, two with real cross-repo design tension)
**Dependencies**: Task 825 (completed)
**Sources/Inputs**:
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` (the landing file, this repository)
- `agent-system/extensions/solver/scripts/solver-offload-snapshot.sh` (cold-boot bootstrap precedent)
- `agent-system/extensions/solver/scripts/lib/solver-offload-policy-lib.sh` (existing override-via-file/env idiom)
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` (existing test shape)
- `specs/821_controls_generated_glob_set_disagreement/` report + summary (prior, completed task that added the existing `check-controls.sh --dry-run` regen clauses this task's fixes (4)/(5) touch)
- `~/Projects/Sapience/sapience-hackathon/docs/offload.md` (consuming repository, read-only; the primary measured source behind this task's own description)
- `~/Projects/Sapience/sapience-hackathon/scripts/check-controls.sh`, `scripts/check-pins.sh` (consuming repository, read-only; the exact mechanism fixes (4)/(5) must account for)
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- All five fixes are confirmed exactly where the task description says, by line number, in
  `agent-system/extensions/solver/scripts/solver-offload-run.sh`. None required inference.
- A richer primary source exists than the task description cites:
  `~/Projects/Sapience/sapience-hackathon/docs/offload.md` (read-only, consuming repo) is the
  measured ground truth this task's own description was distilled from, and it resolves two
  open questions the task description leaves implicit: a precise, measured concurrency lever
  (`LEAN_NUM_THREADS`) for fix (1), and the exact reason fix (3)'s deadline and fix (1)'s
  concurrency bound must be designed together (lowering concurrency to survive memory lengthens
  the run past the current hardcoded ceiling).
- Fix (5) as literally stated (`;` → `&&`) is in direct tension with task 821's own completed,
  tested, and documented decision to `;`-join the exact same invocation deliberately. A plan
  must not resolve this by inverting 821's decision; the grounded fix is additive (see
  Recommendations).
- Fix (1)'s "ask Lake for a bounded explicit module list per invocation" already has a named,
  specified producer in the consuming repository (`check-controls.sh --emit-batches FILE`, a
  documented JSON-Lines consumer contract) that this transport does not yet consume.
- Fix (2) and fix (3) are narrower and lower-risk than (1)/(4)/(5): a direct textual precedent
  exists in this same repository for (2), and (3) is a self-contained two-line defect (hardcoded
  deadline, missing failure flag on expiry) with no cross-repo coupling.

## Context & Scope

Researched where, exactly, each of the five described defects lives in
`solver-offload-run.sh`, what mechanism in the **consuming** repository (the external, read-only
Lean project this transport serves) each one interacts with, and what already exists — in this
repository or the consuming one — that the plan phase should reuse rather than re-derive.

**Out of scope, by territory** (see dispatch `## Territory`): `solver-offload-snapshot.sh`,
`solver-offload-reap.sh`, `lib/solver-offload-dispose-lib.sh`, `lib/solver-offload-fingerprint-lib.sh`
(task 828's concurrent scope this same cycle); `lib/solver-offload-provider-hetzner.sh`,
`solver-offload-preflight.sh` (task 829's). Read-only reference to any of these below is for
context; no edit to them is proposed.

**Deliberately out of scope, per the task description's own framing**: any change to the
consuming repository's files (`scripts/check-controls.sh`, `scripts/check-pins.sh`,
`lakefile.toml`, `docs/offload.md` — all read-only to this task); the multi-target-per-run
design (tracked separately as task 810, which depends on this task); any owner ruling on cost
policy.

## Findings

### Codebase Patterns

**Fix (1) — BUILD_CMD issues one whole-target `lake build` with no bound.**
`solver-offload-run.sh:421`:
```
BUILD_CMD="... elan run $(tr -d '[:space:]' < lean-toolchain) lake build -o outputs.jsonl --package ${ROOT_PKG} ${TARGET} && ..."
```
`${TARGET}` is a single CLI value (`--target TARGET`, line 82), passed unquoted into one `lake
build` invocation. There is no job-ceiling flag anywhere in this script, and none exists in Lake
5.0.0-src+eb6cafb (confirmed independently by the consuming repo's own measurement — see External
Resources). No batching, chunking, or concurrency-limiting mechanism exists in this file today.

**Fix (2) — cold path installs only jq and python3, never elan.**
`solver-offload-run.sh:384,390` (the `sync` step, real-mode branch):
```
_remote_exec "$HOST_IP" "command -v jq >/dev/null 2>&1 || (... apt-get install -y -qq jq ...)"
_remote_exec "$HOST_IP" "command -v python3 >/dev/null 2>&1 || (... apt-get install -y -qq python3 ...)"
```
No `elan` install anywhere in this file. The `build` step's `BUILD_CMD` (line 421) unconditionally
assumes `elan` is already on the machine: `export PATH=$HOME/.elan/bin:$PATH && ... elan run
...`. Confirmed: `grep -rn "elan-init" agent-system/extensions/solver/scripts/` finds exactly one
hit, in `solver-offload-snapshot.sh`, never in `solver-offload-run.sh`. The existing fallback is
the `[INFO]` line at `solver-offload-run.sh:344` ("no fingerprint-matching snapshot found --
using a cold image"), which proceeds into a cold path that cannot succeed once it reaches `build`.

**The reusable precedent** is `solver-offload-snapshot.sh`'s own cold-boot bootstrap, actually at
line 183-185 (not 142-147 as the task description states — a minor citation drift from the
description's `Recorded Starting Position`, worth correcting rather than re-deriving):
```
"export DEBIAN_FRONTEND=noninteractive && apt-get update -qq && apt-get install -y -qq \
  build-essential curl git ca-certificates unzip jq >/dev/null && \
  curl https://elan.lean-lang.org/elan-init.sh -sSf | sh -s -- -y --default-toolchain none >/dev/null"
```
commented "paid ONCE here (the whole point of a warm snapshot)". No shared bootstrap function or
library exists today — `grep -rn "apt-get install" agent-system/extensions/solver/scripts/`
returns exactly these two sites (`solver-offload-snapshot.sh` once, `solver-offload-run.sh`
twice, neither installing `elan`). Extracting a shared bootstrap means a new function (a natural
home: `lib/solver-offload-toolchain-lib.sh`, which already owns toolchain-resolution concerns),
not copy-pasting the snapshot script's command a second time.

**Fix (3) — build step's local poll deadline hard-coded, expiry not recorded as failure.**
`solver-offload-run.sh:455`:
```
deadline=$(( $(date +%s) + 7200 ))
```
This is the *only* occurrence of `7200` or any deadline-like literal in the file (confirmed by
grep) — no flag, no env var override exists. The poll loop (`solver-offload-run.sh:456-466`)
exits either by `break` (remote sentinel `0`, success — falls through to evidence capture, then
`runstate_mark "build"` at line 504) or by `break` with `BUILD_REMOTE_FAILED=1` (sentinel
non-zero). On deadline expiry, neither `break` fires: the `while` condition
(`[ "$(date +%s)" -lt "$deadline" ]`) simply goes false and the loop ends normally.
`BUILD_REMOTE_FAILED` stays `0`, the `if [ "$BUILD_REMOTE_FAILED" -eq 1 ]` check at line 501 does
not fire, and `runstate_mark "$RUN_ID" "build"` at line 504 marks the step as having *completed*.
The run then proceeds into `stage`/`return` against whatever partial (likely empty) remote
staging directory exists, and `do_destroy` (the `EXIT` trap) tears the machine down — confirmed
exactly as described: a build that is still running gets destroyed, recorded as if it passed.

**Fix (4)/(5) — the pin-gate/dependency-closure ordering and `;` vs `&&`.**
These two do not concern a `pin` check written inside `solver-offload-run.sh` itself (there is
none — confirmed by grep for `cvc5`/`lakefile`/`assert`, the only hits are the unrelated
`toolchain_assert_staging_support` call and the `verify` step's process census). They concern the
**existence-gated `check-controls.sh --dry-run` regeneration clause** that task 821 added to this
same file, at two sites:

- `solver-offload-run.sh:421` (remote, inside `BUILD_CMD`):
  ```
  { [ -f scripts/check-controls.sh ] && bash scripts/check-controls.sh --dry-run > /root/offload-controls-regen.log 2>&1 ; } ; \
  elan run ... lake build -o outputs.jsonl --package ${ROOT_PKG} ${TARGET} && ...
  ```
- `solver-offload-run.sh:645` (local, inside the `verify` step's `flock` subshell, before
  `toolchain_lake_cached "$REPO" build --no-build ...`):
  ```
  { [ -f "${REPO}/scripts/check-controls.sh" ] && ( cd "$REPO" && bash scripts/check-controls.sh --dry-run ) > "$LOCAL_CONTROLS_REGEN_LOG" 2>&1 ; } ;
  ```

Both are deliberately `;`-joined — task 821's own summary states this was added *on purpose*, so
"a non-zero generator exit must never block the build that follows it" (comment at
`solver-offload-run.sh:416-417`, echoed in task 821's summary Decisions). This is the behavior
fix (5) names ("joined with `;` rather than `&&`... a remote assertion records but does not
block"). See External Resources below for what, exactly, is being silenced, and why task 821's
decision was correct for the purpose it was solving and does not automatically generalize to
fix (5)'s purpose.

### External Resources

**`~/Projects/Sapience/sapience-hackathon/docs/offload.md`** (consuming repository, read-only,
readable directly from this machine) is the primary measured source. It is more precise than this
task's own description in several places worth carrying into the plan phase rather than
re-deriving:

- **Fix (1), a second, independent, already-measured lever exists: `LEAN_NUM_THREADS`.** Set on
  the `lake` process, it bounds Lake's own concurrent-job count *exactly and monotonically* —
  measured `=2` -> 2 concurrent children, `=4` -> 4, `=16` -> 16, with wall time scaling roughly
  inversely (34s/52s/92s for 8/4/2 jobs on a 32-module scratch probe). Lake's own default
  concurrency is a **fixed 8** jobs regardless of `nproc` (not nproc-scaled, contrary to what a
  16-core machine might suggest), so memory-per-job scales with the machine's RAM at a fixed job
  count, not with core count. The doc states explicitly: *"`BUILD_CMD` in
  `.claude/scripts/solver-offload-run.sh` is one hardcoded string with no environment passthrough,
  so a repository being built cannot set `LEAN_NUM_THREADS` on the remote `lake`; changing that is
  an edit to the solver extension's own source store."* — i.e. this is explicitly flagged as this
  task's job.
- **Fix (1), the batch-list mechanism the task description alludes to already has a named,
  specified producer.** `scripts/check-controls.sh --emit-batches FILE` (consuming repo) writes a
  JSON-Lines partition of `ControlsGenerated`'s 118 modules into capacity-bounded batches (118
  modules in 35 batches at the repo's current capacity, ~6s wall to compute), one object per
  batch: `{"batch":N,"total_weight":W,"modules":["Fully.Qualified.Name", ...]}`. The documented
  consumer contract: build batch 1's modules in one `lake build` invocation, then batch 2's, and
  so on, never two batches in the same build; a non-zero exit means the file must not be used (a
  hard refusal, not a warning); the file carries no per-module weight or capacity constant **by
  design**, so a consumer (this transport) needs no repository-specific memory knowledge — this
  is the literal source of the task description's own "the transport must carry no
  repository-specific memory knowledge" line. The doc is explicit that *wiring a transport to
  consume this file is a separate task, sited in the solver extension's own source store* — i.e.
  this one, or a narrower follow-up.
- **Fix (1) and fix (3) are coupled, not independent, per the same document**: *"Capping
  concurrency to survive memory lengthens the run, and the transport's build poll carries a
  hardcoded 7200s deadline that sets no failure flag on expiry... A whole-suite estimate already
  above two hours at default concurrency cannot be bought safely by lowering concurrency first.
  Both halves have to be addressed together, and the deadline half lives in the transport."* This
  is a planning constraint, not merely two separate line-item fixes: whatever concurrency bound
  (1) lands on, (3)'s deadline must be large enough to accommodate the slower, memory-safe run, or
  configurable enough that a caller can raise it per-invocation.
- **Fix (4)/(5), the exact mechanism, confirmed directly from `scripts/check-pins.sh`'s own
  header** (read directly, not inferred): `check-pins.sh` compares `lean-toolchain`,
  `lakefile.toml`'s `veil` rev, `lake-manifest.json`'s resolved revs for veil/cvc5/smt/auto, and
  the cvc5 release `` .lake/packages/cvc5/lakefile.lean `` declares, against what is actually
  materialized on disk (`.lake/packages/<pkg>/.git`'s `HEAD`, the cvc5 binary's own `--version`).
  It exits 2 on *either* a moved pin *or* an unreadable one, with no way to tell the two apart
  from its exit code alone. `check-controls.sh` calls it unconditionally
  (`bash scripts/check-pins.sh || exit 2`, after writing the `Generated/*.lean` variants but
  before any build) on both its `--dry-run` and real-run paths. The consuming repo's own
  `check-pins.sh` header states, naming this repository's file directly: *"The deployed offload
  transport (`.claude/scripts/solver-offload-run.sh`) invokes that same `--dry-run` in two places
  and `;`-joins BOTH of them to the step that follows -- the remote build and the local replay
  gate -- deliberately, so that a non-zero generator exit never gates the build. A mismatch under
  the transport is therefore RECORDED and not blocking... Closing either hop is a change to the
  solver extension's own source store, not to this repository."* `docs/offload.md` adds the
  asymmetry fix (4) is really about: on the **remote** hop, the dependency closure (`.lake/packages`)
  genuinely does not exist yet at the point `--dry-run` runs (a bare `git clone`, nothing fetched),
  so the gate "asserts nothing at all" there — not a check that failed, a check that never ran.
  On the **local** hop, the dependency closure already exists (the developer's own built tree), so
  the local pin comparison is real; it is simply swallowed by the same `;`-join. This is the
  "remote half of the assertion never fires" the task description names.

### Generated/Derived Companion Surfaces

- **`.claude/scripts/solver-offload-run.sh`** (this repository's deployed mirror) is regenerated
  wholesale from this task's landing file (`agent-system/extensions/solver/scripts/solver-offload-run.sh`)
  by `deploy-headless.sh`, per `.claude/rules/source-store-deploy-boundary.md`. The implementation
  phase must edit only the source-store file and then redeploy — never hand-patch the `.claude/`
  copy, which this task's own `deploy-freshness-context` block already flags as currently stale
  for the `core` extension (unrelated to this task's own edits, but worth a fresh
  `deploy-headless.sh` pass regardless before or after landing this task's changes).
- No other same-repository generated surface is touched. `agent-system/extensions/solver/manifest.json`'s
  `provides.scripts` array already lists `solver-offload-run.sh` and
  `tests/test-solver-offload-run-dryrun.sh` (confirmed by grep); this task edits an existing
  entry's content, not the manifest's own list, so no manifest/EXTENSION.md update is needed
  (unlike task 821's situation, which was adding net-new files).
- **Cross-repo, not a companion surface but worth naming explicitly**: `Controls/Generated/*.lean`
  in the consuming repository is itself generated (by `gen-controls.sh`/`check-controls.sh`), but
  it is owned entirely by that repository and is not edited, read, or regenerated by this task —
  this task only changes *how and when* `solver-offload-run.sh` invokes the consuming repo's own
  generator, never the generator's own output. Confirmed consistent with task 821's own
  identical finding for the same file.

## Recommendations

1. **Fix (1)**: do not choose between `LEAN_NUM_THREADS` and `--emit-batches` without deciding
   which problem is being solved — they are complementary, not substitutes. `LEAN_NUM_THREADS`
   bounds *concurrency within one `lake build`* and needs only an environment-variable addition
   to `BUILD_CMD` (cheap, no new CLI surface, works for every target including fixed ones).
   `--emit-batches` bounds *which modules are even offered to Lake at once* and needs a new
   optional input (a local JSON-Lines file path, produced by the caller — not computed by this
   repo-agnostic transport) plus a loop in the `build` step that issues one `lake build` per
   batch line, in order, refusing to proceed if the batch file's own exit-status contract says
   "stale" (per docs/offload.md: non-zero exit means "do not use this file"). The task
   description's own framing ("the bound must come from asking Lake for a bounded explicit module
   list... the transport must carry no repository-specific memory knowledge") points at the
   `--emit-batches` shape specifically, not at `LEAN_NUM_THREADS` alone; recommend implementing
   that path, and treat `LEAN_NUM_THREADS` as a candidate defense-in-depth addition to flag for
   the plan rather than assume is in scope — adding it doubles the levers to document and test for
   a problem the batch mechanism already solves for the motivating `ControlsGenerated` case. This
   needs an explicit plan decision; this report deliberately stops short of picking one, since it
   fixes behavior for every consuming repository, not only this one.
2. **Fix (1) and fix (3) must be designed in the same pass**, per docs/offload.md's own stated
   coupling — do not treat (3)'s deadline as a context-free "add a flag" fix; size or document the
   default against whatever concurrency bound (1) lands on.
3. **Fix (2)**: extract the bootstrap command `solver-offload-snapshot.sh` already has (lines
   183-185, not 142-147) into a shared function (natural home: `lib/solver-offload-toolchain-lib.sh`),
   call it from both scripts, and decide explicitly whether a cold Lean build through
   `solver-offload-run.sh` is in scope at all — the task description offers an explicit fallback
   (refuse outright when no fingerprint-matching snapshot exists, rather than falling into a cold
   path this script cannot finish) as an acceptable alternative to building the shared bootstrap.
   Either resolves the defect; building the shared bootstrap is more capable, refusing is smaller
   and safer. Recommend refusing as the default and extracting the shared bootstrap as a
   fast-follow only if a cold build through this script turns out to be needed — this task's own
   description offers that framing explicitly ("or, if a cold Lean build is out of scope for this
   script, provision must REFUSE").
4. **Fix (3)**: add a flag (`--build-deadline-seconds N`, consistent with this script's existing
   `--`-prefixed flag style) with an env-var fallback (`SOLVER_OFFLOAD_BUILD_DEADLINE_SECONDS`,
   consistent with `solver-offload-policy-lib.sh`'s `SOLVER_OFFLOAD_POLICY_FILE` precedent),
   defaulting to the current 7200. Fix the missing-failure-on-expiry bug unconditionally (it is a
   correctness defect independent of whether the deadline becomes configurable): on loop exit
   without either `break` branch having fired, set `BUILD_REMOTE_FAILED=1` and print a `[FAIL]`
   line naming the expired deadline, before the evidence-capture block runs (evidence capture
   should still run — it is unconditional by design per the existing comment at line 469-471 —
   but `RUN_FAILED` must end up `1`).
5. **Fix (4)/(5)**: do not invert task 821's `;`-join decision on the existing
   `check-controls.sh --dry-run` clauses — that decision is correct for the regeneration purpose
   and is covered by task 821's own passing test suite (35/35 cases). Instead, add a **second,
   narrower, existence-gated invocation** of `scripts/check-pins.sh` alone (not the full
   `check-controls.sh --dry-run`), `&&`-joined, positioned after the point the dependency closure
   is materialized on each side — on the remote, after the real `elan run ... lake build ...`
   call in `BUILD_CMD` (not before it, and not by reordering the existing regen clause, which must
   stay before the target build so the target resolves the correct module set — see Risks below
   for why a naive reorder would reintroduce task 821's own bug); locally, the existing clause
   already runs where the dependency closure is real (a developer's own built tree), so the
   additive fix there is narrower: add the `&&`-joined `check-pins.sh` call after the local build
   step too, or confirm whether the `verify` step's existing `--no-build` gate already implicitly
   depends on the local closure being real (it does) and decide whether a second, explicit
   `check-pins.sh` call locally is worth its own cost given the pin check is comparatively cheap
   (no network, no build).

## Decisions

- This report does not pick between `LEAN_NUM_THREADS` and `--emit-batches` for fix (1) (see
  Recommendation 1) — that choice affects every future consuming repository this repo-agnostic
  transport serves, not only the one currently measured, and belongs to the plan phase with an
  explicit rationale recorded there.
- This report recommends a REFUSE-on-cold-boot default for fix (2) over building a shared
  bootstrap, on the grounds that the task description itself names refusal as an acceptable
  alternative and it is the smaller, safer change; the plan phase may override this if a
  near-term need for a cold Lean build through `solver-offload-run.sh` is identified.
- This report recommends NOT inverting task 821's `;`-join decision for fix (5); the additive
  "second, narrower, `&&`-joined `check-pins.sh` call after the closure exists" shape is
  recommended instead, grounded directly in `scripts/check-pins.sh`'s own header, which already
  names this exact remedy for the remote hop ("sequencing the remote `--dry-run` after its own
  dependency build... is a change to the solver extension's own source store").

## Risks & Mitigations

- **Risk: reordering the existing `check-controls.sh --dry-run` clause instead of adding a second
  invocation reintroduces task 821's own fixed bug.** The regen clause's entire purpose is to
  populate `Controls/Generated/*.lean` *before* the real target build resolves its module set
  (task 821's bug was exactly a stale/empty resolution under the identical target name). Moving
  the existing clause to run *after* the target build would starve the real build of the
  regenerated modules it needs, on the remote side specifically. Mitigation: keep the existing
  clause where it is (pre-build, `;`-joined, regeneration purpose only); add the pin check as a
  separate, later, `&&`-joined step rather than moving or re-joining the existing one.
- **Risk: fix (1)'s batch-list consumption changes the `build` step's shape non-trivially** (a
  loop of N remote `lake build` calls instead of one), which has test-shape implications (the
  existing dry-run test suite exercises a single-target, single-invocation path at
  `tests/test-solver-offload-run-dryrun.sh:156`). Mitigation: design the batch path as an
  additive, optional mode (present only when a batch-list input is given), so the existing
  single-target path and its tests are unaffected when no batch file is supplied — consistent
  with this script's own existing idiom of existence/flag-gated optional behavior (e.g. the
  `check-controls.sh` existence gate, `--force-cold`).
- **Risk: a `LEAN_NUM_THREADS` export, if added, could be read as "fix (1) is done" without the
  batch-list mechanism**, leaving `ControlsGenerated`-shaped builds still exposed to the measured
  77-OOM-event failure mode at sufficiently large module counts, since concurrency alone does not
  bound how many of Lake's fixed-8-job slots a solver-backed module can occupy simultaneously at
  a given memory profile without the batch partition's calibration. Mitigation: if `LEAN_NUM_THREADS`
  is adopted, document it explicitly as a defense-in-depth concurrency cap, not a substitute for
  the batch-list mechanism's memory-aware partitioning.
- **Risk: a cold-boot refusal (fix 2) changes observable behavior for an existing caller** that
  today receives an `[INFO]` line and a (currently-broken) attempt, and would now receive a hard
  refusal instead. This is the task's own intent ("refuse rather than report"), not a regression,
  but should be called out in the plan/summary so it is not mistaken for new flakiness.

## Context Extension Recommendations

- **Topic**: cloud-offload consumer contracts for repo-agnostic transports.
- **Gap**: `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` (this
  repository's own domain doc) does not yet mention the `--emit-batches` JSON-Lines contract or
  the `LEAN_NUM_THREADS` concurrency lever, even though both are directly relevant to how any
  future consuming repository's offload run should be sized and bounded, and both are already
  fully specified in the consuming repository's own `docs/offload.md`.
- **Recommendation**: once fix (1)'s mechanism is chosen and implemented, add a short section to
  `cloud-offload.md` naming the consumer-side contract this transport now honors (the
  `--emit-batches` schema and/or the `LEAN_NUM_THREADS` passthrough), so a future consuming
  repository without this specific task's own research trail can discover how to bound its own
  memory-heavy whole-target builds without re-deriving it from this task's artifacts or from the
  consuming repository's own documentation a second time.

## Appendix

### Search queries / investigation steps
- `grep -rn "pin" agent-system/extensions/solver/scripts/*.sh agent-system/extensions/solver/scripts/lib/*.sh`
- `grep -n "DEADLINE\|TIMEOUT\|7200" solver-offload-run.sh test-solver-offload-run-dryrun.sh`
- `grep -rn "apt-get install\|elan-init" agent-system/extensions/solver/scripts/`
- Direct `Read` of `solver-offload-run.sh` (full file, 742 lines)
- Direct `Read` of `~/Projects/Sapience/sapience-hackathon/scripts/check-controls.sh` (header +
  the "pin gate" section, lines 1-90 and 610-679) and `scripts/check-pins.sh` (full file, 200
  lines) — both read directly from this machine, not inferred from citation
- `sed -n` read of `~/Projects/Sapience/sapience-hackathon/docs/offload.md` (the "A bounded
  module list" and "What bounds a rented build's concurrency" sections, plus the pin-gate
  paragraph in "The procedure")
- `jq`/`grep` cross-reference of `specs/TODO.md` and `specs/state.json` for tasks 821, 825, 810,
  828, 829 (status, dependencies, territory)

### References
- `agent-system/extensions/solver/scripts/solver-offload-run.sh:384,390,421,455-466,501-504,580-679`
- `agent-system/extensions/solver/scripts/solver-offload-snapshot.sh:183-185`
- `specs/821_controls_generated_glob_set_disagreement/reports/01_controls-generated-glob-disagreement.md`
- `specs/821_controls_generated_glob_set_disagreement/summaries/01_controls-generated-set-agreement-summary.md`
- `~/Projects/Sapience/sapience-hackathon/docs/offload.md`
- `~/Projects/Sapience/sapience-hackathon/scripts/check-controls.sh`
- `~/Projects/Sapience/sapience-hackathon/scripts/check-pins.sh`
