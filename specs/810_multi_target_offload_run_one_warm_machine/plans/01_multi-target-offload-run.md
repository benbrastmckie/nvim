# Implementation Plan: Task #810

- **Task**: 810 - Multi target offload run one warm machine
- **Status**: [IMPLEMENTING]
- **Effort**: 7.25 hours
- **Dependencies**: Task 807, 821, 827, 831, 832 (all landed at HEAD `0d1ee7594`)
- **Research Inputs**: specs/810_multi_target_offload_run_one_warm_machine/reports/01_multi-target-offload-run.md
- **Artifacts**: plans/01_multi-target-offload-run.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting Commit**: `0d1ee7594`

## Overview

`solver-offload-run.sh` rents one machine per target because `TARGET` is a scalar: it is
interpolated unquoted into the remote build command (where `lake build --package P A B` would
already work) but passed as one quoted argument at three local `verify`-step call sites, and
stored as one scalar string on the durable run record that two downstream recorders match by
exact equality. This plan turns that scalar into a `TARGETS` array threaded through all of it,
in dependency order: the durable run-record schema and its two readers first (so no reader ever
sees a half-migrated field), the one toolchain helper that carries a target argument second,
then the run script's own array threading, then the dry-run suite's multi-target coverage, then
the domain-note documentation, and finally a redeploy plus one bounded, paid, two-target live
run that settles the memory question by measurement rather than by assumption.

### Premise Re-Validation

The dispatch's Premise Re-Validation section extracted description line 7 ("MUST SURVIVE
UNCHANGED..."). Every claim in it was re-checked against live state at HEAD `0d1ee7594`, not
carried from the description or from the research report:

- **`tests/test-solver-offload-replay-gate.sh` is the replay gate's negative control, and is
  target-count-agnostic** -- CONFIRMED, and stronger than the research report states.
  `grep -n 'TARGET' agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh`
  returns zero hits. Its three `toolchain_gate_failure_class` invocations (lines 1124, 1125,
  1139) pass only `<repo_dir> <gate_out_file>` -- no target argument exists to break. This
  suite requires no edit under this plan and its negative-control purpose survives unchanged.
- **Disposal guarantee on every exit path** -- CONFIRMED unchanged: `trap 'do_destroy' EXIT` at
  `solver-offload-run.sh:294`, with the explicit `destroy)` case at line 1090 calling
  `do_destroy` again so the ordinary-success path's destroy is visible in step output. Nothing
  in this plan touches either.
- **Label-scoped destroy** -- CONFIRMED unchanged: `dispose_owned_by_label "$RUN_ID"
  "$RUN_LABEL" "$SERVER_ID" "server" ...` at line 271. Untouched by this plan.
- **`--run-id` step resumption** -- CONFIRMED unchanged: parse arm at line 116,
  `STEPS=(preflight provision sync build stage return unstage verify destroy)` at line 368.
  Untouched by this plan.
- **The verify all-or-nothing vs. per-target question** -- CONFIRMED still open in the code, and
  decided explicitly in this plan (Decision 5 below), as the description directs.
- **One correction to the description's own count**: the description says "two local call
  sites". `grep -n '"\$TARGET"' solver-offload-run.sh` returns FIVE lines: 127 (the required-
  argument emptiness check), 323 (the `runstate_open` call), 926 (the replay gate), 978 (the
  refusal diagnostic), and 1041 (the corroborating build). The research report's count of three
  verify-step sites is correct; the description undercounts by one.
- **One correction to the research report's own recommendation**: the report recommends
  extending BOTH `toolchain_gate_failure_class` and `toolchain_replay_refusal_diagnostic` to
  accept the target list. Re-read at
  `agent-system/extensions/solver/scripts/lib/solver-offload-toolchain-lib.sh:447`,
  `toolchain_gate_failure_class` takes exactly `<repo_dir> <gate_out_file>` and derives its
  per-module failure list from the gate's own output -- it is ALREADY target-count-agnostic and
  needs no change. Only `toolchain_replay_refusal_diagnostic` (line 494) carries a `<target>`
  positional, as its fifth argument.

### Research Integration

Findings carried into phase structure:

- The remote `BUILD_CMD` interpolation at line 650 is unquoted and already word-splits for
  several names: the whole quoting fix is local-side. Only the assembly of the string fed into
  it changes (Phase 3).
- The run-record schema change and both readers must land in ONE phase, because a
  half-migrated `.target` field would silently misreport rather than fail loudly (Phase 1).
- `test-solver-offload-run-dryrun.sh:258`'s literal grep for the single-`"$TARGET"` diagnostic
  call shape breaks mechanically the moment that call site changes, so it is fixed in the same
  phase as the call site (Phase 3), not deferred.
- `--batch-list` (task 827) and the 32 GiB swap provisioning (task 831) already bound memory for
  ONE target's module set; neither answers the multi-target concurrency question, which stays an
  explicit measure-it item (Phase 6).

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

`specs/ROADMAP.md` M27 ("One warm machine solves many targets, and a plan declares what it pays
for"), Batch 1, where this task is the head of an ordered chain (812 and 822 both blocked on
it). M27's gate reads: "One run builds multiple targets on one warm machine with cost attributed
per target". Phases 1-4 deliver the multi-target run; Phase 1's ledger/estimator work is what
"cost attributed per target" resolves to (Decision 4 below states the attribution model
explicitly, since a billed hour is indivisible and must not be silently divided). The remaining
two clauses of M27's gate belong to tasks 812 and 822, not to this task.

This plan is read-only with respect to ROADMAP.md: no roadmap phases are included
(`roadmap_flag` is absent from this dispatch).

## Goals & Non-Goals

**Goals**:

- One `solver-offload-run.sh` invocation builds several Lake targets on one rented machine, so
  N targets pay one provision, one teardown and one hourly minimum.
- The durable run record carries the full target list, and both downstream recorders (ledger,
  estimator) read it correctly rather than matching a scalar by equality.
- The replay gate stays the run-failure condition, with the multi-target semantics decided and
  recorded explicitly.
- The multi-target path is proven under `--dry-run` with no live API call, before any paid run.
- The memory-safety question is settled by one bounded, paid measurement, not by assumption.

**Non-Goals**:

- Per-target *remote build* invocations. One `lake build --package P A B ...` call is used (the
  interpolation already supports it); the `--batch-list` loop-and-merge shape is not extended to
  a per-target dimension.
- Multi-target support for `solver-offload-ledger.sh record-candidate`. Its scalar `<target>`
  argument and the one test that reads it stay as they are (see Phase 1's Scope Hypothesis).
- A cross-task warm queue (task 812) or plan-phase solving-site enforcement (task 822).
- Adding an explicit remote job limit by assumption. Phase 6 measures first; any bound is a
  follow-up justified by that measurement.
- Changing `tests/test-solver-offload-replay-gate.sh`, the disposal guarantee, the label-scoped
  destroy, or `--run-id` resumption.

## Decisions

Recorded here because the task description directs that the open questions be decided
explicitly rather than left implicit.

1. **CLI surface: repeated `--target A --target B`.** The parse arm at
   `solver-offload-run.sh:112` becomes `TARGETS+=("$2")`. Chosen over `--targets "A,B"` and over
   a pre-joined `--target "A B"`: it is backward compatible with every existing caller
   unchanged, needs no delimiter convention, and -- concretely -- the dry-run suite's
   `run_dryrun` helper already appends `"$@"` after its fixed `--target LogosAgentSystems`, so a
   second `--target B` passed as an extra argument composes with zero helper refactoring.
2. **Run-record schema: `.targets` is the array-valued primary field; `.target` is retained as a
   space-joined derived display string.** `runstate_open` becomes variadic in its seventh and
   later positionals (`shift 6; local -a targets=("$@")`). Retaining `.target` means no existing
   reader of a run record ever sees a JSON array literal where it expected a string -- the
   migration cannot silently corrupt a reader that has not been updated, which is the specific
   failure the research report flags as this change's main risk.
3. **Ledger: display reads the joined `.target`; `--target NAME` becomes match-if-member.** The
   `view` table's target column keeps reading `.target` unchanged (now a joined string).
   `--target NAME` matches if `NAME` is a member of `.targets`, falling back to exact `.target`
   equality when `.targets` is absent, so pre-migration records keep filtering correctly.
4. **Cost attribution: whole-run cost, reported with its share count. Never divided.** A billed
   hour is indivisible: `solver-offload-estimate.sh --target X` matching a multi-target run by
   membership reports that run's FULL cost together with how many targets shared it, rather than
   dividing the hour by N and presenting a fabricated per-target figure. This is what M27's
   "cost attributed per target" resolves to honestly -- the question "what did solving X cost"
   is answered "this run, shared with N-1 others, at the whole-run cost", not with an invented
   quotient.
5. **Verify stays all-or-nothing at the Lake-invocation level; partial replay is a run
   failure.** One `lake build --no-build ... --package P A B ...` call across the full target
   list, not N calls. Lake's exit code is necessarily binary for whatever set it is given, and
   its output already names which module(s) are stale -- `toolchain_gate_failure_class` derives
   that list from the gate output itself and needs no target argument at all. A run whose
   returned artifacts fail to replay for ANY target in the list FAILS, exactly as a single-target
   run does; there is no partial-success verdict. This preserves the replay gate's run-failure
   condition and keeps verify's cost profile (local-only, one invocation) unchanged.
6. **`--batch-list` stays run-scoped, not per-target.** Module names in `lake build --package P
   <modules>` are package-global, and the `--batch-list` branch at
   `solver-offload-run.sh:650-652` never interpolates `TARGET` at all. When both `--batch-list`
   and several `--target` flags are given, the remote build uses the batch segment and the
   verify step still covers the full target list.
7. **The paid measurement run is an ordinary agent decision, not a `user_decision`.** Per
   `context/project/solver/domain/offload-authorization.md`'s authorization ladder, case 1
   ("under the ceiling"): `offload-policy.json` carries `ceiling_usd: 5.00` and
   `campaign_ceiling_usd: 10.00`, and one billed hour of ccx43/hel1 is $0.4431 -- an order of
   magnitude under the per-run ceiling. The cumulative ceiling is enforced mechanically by
   `solver-offload-ledger.sh check-campaign` at the run script's own `preflight` step before any
   provider create call. No blocking ask is raised. If cloud is unavailable, the fallback is
   announced with a named admitted reason and the candidate recorded (Phase 6), never silent.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Half-migrated `.target` schema silently misreports (ledger prints a raw JSON array; estimator never matches) | H | M | Decision 2 keeps `.target` as a joined string so no un-updated reader breaks; Phase 1 lands the schema and BOTH readers in one phase with a multi-element assertion in each reader's own suite |
| `test-solver-offload-run-dryrun.sh:258`'s literal grep fails as a confusing, unrelated-looking break | M | H | Fixed in Phase 3, the same phase that changes the call site it pins |
| An unmeasured wide multi-target build exhausts memory on the rented machine | M | M | Phase 6 measures one deliberately bounded two-target run and reports peak memory; no job limit is added by assumption, and no wide run is trusted before the measurement exists |
| Cloud unavailable at Phase 6 (no token, provider failure, dedicated-vCPU limit, campaign refusal) | M | M | Phase 6's task list includes the announced-local-fallback arm with a named admitted reason plus `record-candidate`, so the phase completes honestly rather than stalling; the measurement is then recorded as owed, not as met |
| `cloud-offload.md` edits drift `index-entries.json`'s `line_count: 991`, failing doc-lint Rule R | L | H | Both Phase 5 and Phase 6 declare `index-entries.json` and run `generate-context-line-counts.sh --write --only` on the edited path in the same phase |
| Task 812 was scoped against this task's pre-implementation description | L | H | Flagged in Artifacts & Outputs as a note for whoever plans 812; not a blocker here |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |
| 3 | 4 | 3 |
| 4 | 5 | 4 |
| 5 | 6 | 5 |

Phases within the same wave can execute in parallel.

**Baseline measured at the starting commit** (`0d1ee7594`), so every criterion below is phrased
absolutely rather than baseline-relative:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-estimate.sh,test-solver-offload-ledger.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh,test-solver-offload-census.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh`
  -> **11 passed, 0 failed, 0 skipped, 11 total** (source-store mode).
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  -> **PASS, 3 checks, 0 failures**.

**Pre-redeploy evidence note applying to Phases 1-5**: every edit in those phases lands in the
source store (`agent-system/extensions/solver/`), which the `.claude/` mirror does not reflect
until Phase 6 redeploys. `verify-touched.sh` resolves its suites against the DEPLOYED mirror
first, so the real evidence for a Phase 1-5 edit is a direct source-store run,
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only SUITE[,...]` -- which the
source-store `run-all.sh` discovers correctly, including solver's own suites (its own
source-store mode, confirmed in the baseline run above).

---

### Phase 1: Multi-Target Run Record and Its Two Readers [COMPLETED]

**Goal**: The durable run record carries the full target list, and both downstream recorders
read it correctly -- landed together so no reader ever observes a half-migrated schema.

**Tasks**:

- [x] Make `runstate_open` variadic in its target positional: `shift 6; local -a targets=("$@")`
      with a refusal (return 1, loud) when the list is empty. Write BOTH `.targets` (a JSON
      array, via `jq --args` or `--jsonargs`) and `.target` (the space-joined string), per
      Decision 2. Update the function's own header comment to state both fields and which is
      primary. *(completed: used `--args`, not `--jsonargs` -- see Decisions note below)*
- [x] Update `solver-offload-ledger.sh`'s `--target NAME` filter (line 228) to match-if-member
      against `.targets`, with exact `.target` equality as the absent-field fallback, per
      Decision 3. Leave the `view` table's target column read (line 227) unchanged -- `.target`
      is still a string. *(completed)*
- [x] Update `solver-offload-estimate.sh`'s exact-match (line 190) to membership against
      `.targets`, same absent-field fallback. Where the matched run has more than one target,
      extend the "ledger-spread (exact target)" output (around line 217) to name the whole-run
      cost together with the share count, per Decision 4 -- never a divided figure. *(completed)*
- [x] Add to `tests/test-solver-offload-runstate.sh`: a `runstate_open` call with three targets
      writes `.targets` as a 3-element array and `.target` as the space-joined string; a
      single-target call still writes a 1-element `.targets` and an identical `.target`.
      *(completed: also added a no-target refusal assertion)*
- [x] Add to `tests/test-solver-offload-ledger.sh`: `view --target B` matches a record whose
      `.targets` is `["A","B"]`, and the `view` table's target column prints the joined string
      rather than a raw JSON array literal. *(completed: also asserts membership is exact, not
      substring -- `--target A` matches the multi-target record but not an unrelated
      `TargetA` record)*
- [x] Add to `tests/test-solver-offload-estimate.sh`: `--target B` matches that same
      multi-target record by membership, and its output names the share count beside the
      whole-run cost. *(completed)*

**Timing**: 1.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-runstate.sh,test-solver-offload-ledger.sh,test-solver-offload-estimate.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-run-dryrun.sh,test-orchestrate-build-dispatch.sh` -- the suite set `suite_selection_select` returned for this phase's three production paths, run against the source store because the `.claude/` mirror is not refreshed until Phase 6.

**Scope Hypothesis**: `run.json`'s `.target` field has exactly three readers in the extension --
`solver-offload-ledger.sh:227`, `solver-offload-estimate.sh:178`, and
`tests/test-solver-offload-ledger.sh:137`. The third reads a CANDIDATE record written by
`record-candidate`'s own scalar `<target>` argument, not by `runstate_open`, so it is expected to
need no change; it is declared below as a contingency review target in case the membership-filter
edit changes what that assertion observes. Confirm at implementation time with
`grep -rn '\.target\b' agent-system/extensions/solver/scripts --include='*.sh' | grep -v target_repo`
and compare against those three sites before editing.

**Files to modify**:

- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` - `runstate_open`
  becomes variadic in its target positional; writes `.targets` plus the derived `.target`
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` - `--target NAME` becomes
  match-if-member with an absent-field fallback
- `agent-system/extensions/solver/scripts/solver-offload-estimate.sh` - membership matching plus
  the share-count line on a multi-target match
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` - multi-element
  schema assertions
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-ledger.sh` - membership
  filter and joined-column assertions; also the contingency review target named in the Scope
  Hypothesis above
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-estimate.sh` - membership
  match and share-count assertions

**Verification**:

- The `run-all.sh --only` invocation named in Tier Justification above passes with zero
  failures and zero skips, with the three new assertion groups present and green.
- `jq -e '.targets | length == 3'` holds on a run record written by a three-target
  `runstate_open` call, and `jq -r '.target'` on that same record is the space-joined string.

---

### Phase 2: Variadic Target Tail on the Replay-Refusal Diagnostic [COMPLETED]

**Goal**: `toolchain_replay_refusal_diagnostic` accepts a target list in place of one target
name, backward compatibly, so a multi-target gate failure can re-run the shipped gate form over
the full list.

**Tasks**:

- [x] Change `toolchain_replay_refusal_diagnostic`'s fifth positional into a variadic tail:
      `local repo_dir="$1" gate_out="$2" remote_evidence_dir="$3" root_pkg="$4"; shift 4; local -a targets=("$@")`.
      A single-name call is a 1-element array, so every existing caller keeps working unchanged.
      *(completed)*
- [x] Thread `"${targets[@]}"` into the internal re-run of the shipped gate form (the
      placeholder-trace recompute path described in the function's own header), replacing the
      single `"$target"` argument. *(completed)*
- [x] Update the function's header comment: `<target>` becomes `<target>...`, and state that the
      per-module comparison loop is driven by the gate's own failure list rather than by the
      target list -- so the target list is used only to reproduce the gate's invocation.
      *(completed)*
- [x] Leave `toolchain_gate_failure_class` entirely untouched: it takes `<repo_dir>
      <gate_out_file>` and derives failing modules from the gate output, so it is already
      target-count-agnostic (see Premise Re-Validation above). *(completed: confirmed untouched)*
- [x] Add to `tests/test-solver-offload-replay-gate.sh` ONLY if the suite's existing
      `toolchain_replay_refusal_diagnostic` coverage would otherwise go unexercised for a
      2-element list; otherwise add the 2-element call assertion to
      `tests/test-solver-offload-run-dryrun.sh` in Phase 4 instead. Do not alter either of the
      replay-gate suite's two `$RUN_SCRIPT`-grep assertions or its three
      `toolchain_gate_failure_class` calls -- they are the negative control that must survive
      unchanged. *(completed: added here, not deferred -- solver-offload-run.sh's --dry-run
      branch only echoes the would-be command and never calls the real function, so the
      dry-run suite's own grep-only check could never have exercised a real multi-target call;
      test-solver-offload-replay-gate.sh is the only suite with direct-call coverage)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-preflight-shape.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh` -- the exact three-suite set `suite_selection_select` returned for this phase's two declared paths, run against the source store for the pre-redeploy reason stated above.

**Scope Hypothesis**: exactly one function in
`lib/solver-offload-toolchain-lib.sh` carries a target positional --
`toolchain_replay_refusal_diagnostic`, line 494, whose target is its fifth argument. Its one
production caller and the two test greps that pin that caller's argument shape all belong to
Phase 3's declared file set, not this phase's; this phase changes only the function itself.
Confirm with `grep -rn 'toolchain_replay_refusal_diagnostic' agent-system/extensions/solver/scripts`
before editing -- the replay-gate suite's own grep (around line 1012) checks only the `"$REPO"`
argument and is expected to be unaffected either way.

**Files to modify**:

- `agent-system/extensions/solver/scripts/lib/solver-offload-toolchain-lib.sh` - variadic target
  tail on `toolchain_replay_refusal_diagnostic`, threaded into its internal gate re-run, header
  updated
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` - contingency
  target named in the task list above; edited ONLY to add a 2-element diagnostic call assertion,
  never to alter an existing negative-control assertion

**Verification**:

- The `run-all.sh --only` invocation named in Tier Justification above passes with zero
  failures and zero skips.
- `test-solver-offload-replay-gate.sh` passes with its existing assertion count unreduced --
  confirming the negative control survived.
- A direct 1-argument call (`toolchain_replay_refusal_diagnostic R G E P X`) and a 2-argument
  call (`... P X Y`) both return 0 and print a failure-list classification line.

---

### Phase 3: TARGETS Array Threaded Through solver-offload-run.sh [COMPLETED]

**Goal**: `solver-offload-run.sh` accepts repeated `--target` flags and threads the resulting
array through argument validation, the remote build command's assembly, all three `verify`-step
call sites, and the `runstate_open` call.

**Tasks**:

- [x] Replace the scalar `TARGET` with `declare -a TARGETS=()`; change the parse arm at line 112
      to `--target) TARGETS+=("$2"); shift 2 ;;` (Decision 1). Update the usage text at lines
      7 and 59-61 to show `--target TARGET [--target TARGET ...]`. *(completed)*
- [x] Change the required-argument check at line 127 from `[ -z "$TARGET" ]` to
      `[ "${#TARGETS[@]}" -eq 0 ]`, keeping the error message at line 128 accurate. *(completed)*
- [x] Assemble the remote build string explicitly from the array:
      `TARGET_ARGS="$(printf '%s ' "${TARGETS[@]}")"` (or `"${TARGETS[*]}"` under an explicit
      `IFS=' '`), and substitute it for `${TARGET}` in the single-invocation `BUILD_CMD` at line
      650. The interpolation stays UNQUOTED -- it already word-splits correctly for several
      names, which is why this call site needs plumbing, not a quoting fix. *(completed)*
- [x] Pass `"${TARGETS[@]}"` to `runstate_open` at line 323 (Phase 1 made it variadic).
      *(completed)*
- [x] Change the verify step's replay gate (lines 925-926) to pass `"${TARGETS[@]}"` in place of
      `"$TARGET"`, keeping the `-o`-before-`--package` argument order the replay-gate suite
      pins. *(completed)*
- [x] Change the verify step's refusal diagnostic (line 978) to pass `"${TARGETS[@]}"` (Phase 2
      made the tail variadic). *(completed)*
- [x] Change the verify step's corroborating build (lines 1040-1041) to pass `"${TARGETS[@]}"`.
      *(completed)*
- [x] Update every display/diagnostic string that interpolates `${TARGET}` to interpolate the
      joined form instead: the dry-run echo at line 893, the two gate-failure messages at lines
      938 and 942, and the gate-clean message at line 991. Review the three explanatory comments
      at lines 80, 564 and 592 for accuracy against the array form and amend where they now
      misdescribe the code. *(completed: the live file's actual count was 8 `${TARGET}`
      interpolations, not the stated 9 -- a minor arithmetic discrepancy in the plan's own
      count, reconciled via the Scope Hypothesis's own confirm command with no site omitted;
      all 8, plus the 2 comments at the former lines 564/592, were updated)*
- [x] Update `tests/test-solver-offload-run-dryrun.sh:258`'s literal grep so it matches the new
      refusal-diagnostic call shape. This is required, not optional -- it breaks mechanically the
      moment line 978 changes. Leave line 260's `toolchain_gate_failure_class` grep alone: that
      call site is unchanged. *(completed)*
- [x] Confirm the `--batch-list` branch still assembles its own `BATCH_BUILD_SEGMENT` without
      reference to the target list (Decision 6), and that the `[WARN]` deadline-coupling notice
      at the end of the build case is unaffected. *(completed: confirmed both unaffected)*

**Timing**: 2 hours

**Depends on**: 1, 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-run-dryrun.sh,test-solver-offload-replay-gate.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-census.sh,test-solver-offload-dispose.sh,test-solver-offload-candidate-check.sh,test-orchestrate-build-dispatch.sh` -- the suite set `suite_selection_select` returned for this phase's paths, run against the source store for the pre-redeploy reason stated above.

**Scope Hypothesis**: `solver-offload-run.sh` carries five quoted `"$TARGET"` sites (lines 127,
323, 926, 978, 1041) and nine `${TARGET}` interpolations (lines 80, 564, 592, 650, 893, 938, 942,
991 -- three of which are comments). Confirm at implementation time with
`grep -n '"\$TARGET"\|\${TARGET}' agent-system/extensions/solver/scripts/solver-offload-run.sh`
and reconcile against those counts; a site this list omits is still in scope.

**Files to modify**:

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - `TARGETS` array: parse,
  validation, remote `BUILD_CMD` assembly, `runstate_open` call, three verify call sites, four
  display strings, three comments
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - line 258's
  literal grep updated to the new call shape

**Verification**:

- The `run-all.sh --only` invocation named in Tier Justification above passes with zero
  failures and zero skips -- in particular `test-solver-offload-run-dryrun.sh`'s case (4c)
  (the shipped refusal branch's three greps) and `test-solver-offload-replay-gate.sh`'s two
  `$RUN_SCRIPT` greps both still pass.
- `bash agent-system/extensions/solver/scripts/solver-offload-run.sh` with no `--target` exits 2
  with the required-argument error, and with a single `--target` behaves byte-identically in its
  step output to the pre-change script on the same `--run-id` and fixture (backward compatibility
  check).

---

### Phase 4: Multi-Target Coverage in the Dry-Run Suite [COMPLETED]

**Goal**: The multi-target path is proven end to end with no live API call and no real machine,
before any paid run.

**Tasks**:

- [x] Add a case passing two targets via repeated `--target` (e.g.
      `run_dryrun "multi-target-run" --target SecondTarget`, which composes with the existing
      helper's trailing `"$@"` unchanged) and assert the full nine-step order still runs and the
      run exits 0. *(completed: case (27))*
- [x] Assert the dry-run remote `BUILD_CMD` echo contains BOTH target names, in the order given,
      inside one `lake build -o outputs.jsonl --package LogosAgentSystems ...` invocation -- one
      invocation, not two. *(completed: case (27))*
- [x] Assert the verify step's dry-run echo (the replay-gate line) names both targets.
      *(completed: case (27))*
- [x] Assert the run record written for that run has `jq '.targets | length' == 2` and a
      space-joined `.target`. *(completed: case (28))*
- [x] Assert a three-target invocation likewise produces one remote build invocation naming all
      three, so the shape is not accidentally pair-specific. *(completed: case (29))*
- [x] Assert the single-target case is unchanged: an existing case's expected output is not
      edited to accommodate the array, confirming backward compatibility rather than asserting it
      in prose. *(completed: case (30) -- a fresh run re-asserting case (1)'s own established
      nine-step order and exit code, plus a single-target build invocation; case (1) itself was
      left untouched)*
- [x] Assert `--batch-list` composed with two `--target` flags still produces the batch segment
      for the remote build (no `${TARGET}` interpolation in that branch) while the verify echo
      still names both targets (Decision 6). *(completed: cases (31)-(32))*
- [x] If Phase 2 deferred its 2-element `toolchain_replay_refusal_diagnostic` assertion here, add
      it in this phase. *(no-op: Phase 2 did not defer -- see that phase's own checklist
      annotation)*

**Timing**: 1.25 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-run-dryrun.sh,test-solver-offload-replay-gate.sh,test-solver-offload-preflight-shape.sh` -- the exact three-suite set `suite_selection_select` returned for this phase's one path, run against the source store for the pre-redeploy reason stated above.

**Scope Hypothesis**: the suite's own `run_dryrun` and `run_dryrun_no_force_cold` helpers both
append `"$@"` after their fixed `--target LogosAgentSystems`, so a second `--target` needs no
helper refactoring. Confirm by reading the two helper definitions (around lines 146 and 165)
before adding cases; if either helper has changed shape, add a dedicated multi-target helper
rather than editing the existing two.

**Files to modify**:

- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - new
  multi-target cases per the task list above

**Verification**:

- The `run-all.sh --only` invocation named in Tier Justification above passes with zero
  failures and zero skips, and `test-solver-offload-run-dryrun.sh`'s own passed-case count is
  strictly greater than its count at the starting commit.
- No live API call and no real machine were involved: the suite's stub adapter
  (`SOLVER_OFFLOAD_PROVIDER=stubrun`) is the only provider path exercised, confirmed by the
  stub's create log containing every create the run attempted.

---

### Phase 5: Document the Multi-Target Shape and Its Cost Consequence [COMPLETED]

**Goal**: `cloud-offload.md` describes the multi-target invocation shape, the decided verify
semantics, the run-record schema, and the cost-model consequence -- replacing the passage that
states one target is one server.

**Tasks**:

- [x] Amend `context/project/solver/domain/cloud-offload.md`'s passage stating "every target is a
      server this same run created and destroys within the hour" so it describes the
      multi-target shape instead: repeated `--target`, one provision/teardown, one hourly
      minimum for the whole list. *(completed: also added a dedicated "Several targets, one
      machine" paragraph immediately after it)*
- [x] Record the verify semantics (Decision 5): one `lake build --no-build` across the full
      list, exit code necessarily binary, per-module attribution derived from the gate's own
      failure list, and partial replay treated as a run failure. *(completed: folded into the
      rewritten "Build" paragraph under "The Run Script")*
- [x] Record the run-record schema (Decision 2): `.targets` primary, `.target` the derived
      joined display string, and what each downstream reader does with them (Decisions 3 and 4,
      including the never-divided cost attribution). *(completed: folded into the rewritten
      "Run record" paragraph)*
- [x] Record the `--batch-list` interaction (Decision 6) beside the existing batch-mode passage.
      *(completed)*
- [x] State the memory question as still open at this point, naming Phase 6's measurement as
      where it is settled -- do not pre-announce a result the measurement has not produced.
      *(completed: new "Multi-target memory, an open question" paragraph under "Remote Memory
      Profile")*
- [x] Regenerate the coupled line count in the same phase:
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`.
      The declared value is `991` and matches the file exactly at the starting commit, so any
      edit here drifts it and trips doc-lint's Rule R. *(completed: ran via the DEPLOYED
      `.claude/scripts/generate-context-line-counts.sh` -- the script itself requires a deployed
      scripts/ tree to resolve its own repo root, but per its own header writes only the SOURCE
      `index-entries.json`; 991 -> 1030, narrowed to exactly this one entry, 0 other entries
      touched)*
- [x] Review this note's two registration descriptions against the rewritten content and reach a
      stated conclusion on each: `index-entries.json`'s `summary` field for
      `project/solver/domain/cloud-offload.md`, and `README.md`'s context-table row (line 75).
      Both currently enumerate the note's subjects in detail and neither mentions a multi-target
      shape, so both are expected to need a named addition -- but read each against the new
      content and record the conclusion either way rather than assuming. *(completed: both
      needed a named addition, as expected, and both now name the repeated --target CLI
      surface, the all-or-nothing multi-target replay gate, the run-scoped batch-mode
      interaction, the still-open wide-multi-target memory question, and the ledger/estimator's
      membership-matched, never-divided cost attribution; README.md's third column also carries
      a stated review-conclusion note per that table's own convention)*
- [x] Observe the deliverable rule: no task-number citations and no draft-history narration in
      any of these files. Cite file names, section headings and measured facts. *(completed:
      confirmed via check-task-references.sh and the record-versioning suite, both clean, plus a
      direct grep of this phase's own diff for the forbidden phrase list)*

**Timing**: 1 hour

**Depends on**: 4

**Verification Tier**: prose

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md agent-system/extensions/solver/index-entries.json agent-system/extensions/solver/README.md` -- the covering check for this phase's declared path set, whose selector output is mixed (real suites alongside the unmapped-path sentinel), discharged for these pre-redeploy source-store paths by the direct gate-3/4 and source-store suite runs named in Verification below.

**Scope Hypothesis**: `cloud-offload.md` is 991 lines and `index-entries.json` declares
`line_count: 991` for it, so the two agree exactly at the starting commit. Confirm with
`bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` before and
after the edit; the `--check` form is never narrowed, so a pre-existing mismatch elsewhere in the
corpus will also surface and must not be swept into this phase's commit.

**Files to modify**:

- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - multi-target
  shape, verify semantics, run-record schema, cost consequence, `--batch-list` interaction, the
  memory question named as open
- `agent-system/extensions/solver/index-entries.json` - the coupled `line_count` regenerated, and
  the `summary` field reviewed against the rewritten content
- `agent-system/extensions/solver/README.md` - the context-table row at line 75 reviewed against
  the rewritten content

**Verification**:

- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` reports no
  mismatch for `project/solver/domain/cloud-offload.md`.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  PASSES with 0 failures (baseline at the starting commit: PASS, 3 checks, 0 failures), covering
  doc-lint Rule R and the task-reference lint over the edited files.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-lint-extension-readme-table.sh,test-check-record-versioning.sh,test-check-task-references.sh`
  passes with zero failures -- the measurement-relevant members of this phase's selector output.
- The stated conclusion on each of the two registration descriptions is recorded in the phase's
  own commit message or progress notes, not left implicit.

---

### Phase 6: Redeploy, Then Settle the Memory Question by Measurement [COMPLETED]

**Goal**: The multi-target path is live in the deployed tree, and one bounded, paid, two-target
run produces the memory and wall-time measurement the task directs -- or an announced local
fallback with a named reason and a recorded candidate.

**Tasks**:

- [x] Redeploy first, so every later step in this phase reads the refreshed `.claude/` mirror
      rather than the stale one: `bash .claude/scripts/deploy-headless.sh`. This also runs the
      line-count regenerator automatically, per its own step. *(completed: 43 checks, 0
      failures)*
- [x] Confirm the deployed mirror now matches the source store for every file this plan touched
      (`diff` each pair), so no later step reads a pre-change copy. *(completed: all 10 scripts
      plus cloud-offload.md matched byte-for-byte)*
- [x] Estimate before renting: `bash .claude/scripts/solver-offload-estimate.sh --target <A>`
      for the chosen pair, and confirm the figure against `offload-policy.json`'s
      `ceiling_usd: 5.00` -- one billed hour of ccx43/hel1 is $0.4431, an ordinary agent decision
      under the authorization ladder's case 1 (Decision 7). Raise no blocking ask. *(completed:
      $0.4431-$0.8862 estimated, an order of magnitude under the $5.00 ceiling)*
- [x] Run ONE bounded live two-target run against the consuming repository
      (`/home/benjamin/Projects/Logos`, root package `LogosAgentSystems`), choosing two
      deliberately SMALL targets -- the point is the multi-target control path and the memory
      profile, not throughput. Capture the run id. *(completed, WITH A CORRECTED REPO PATH:
      `/home/benjamin/Projects/Logos` does not contain any package or directory named
      `LogosAgentSystems` -- confirmed by a zero-hit grep across the whole repository; its real
      packages are `Logos` and `sparkle`. The real consuming repository, verified three ways
      (its own `lakefile.toml` declaring `name = "LogosAgentSystems"`, every historical real-run
      record in this task's own ledger naming it as `target_repo`, and its own small `Controls*`
      targets matching the plan's description) is `/home/benjamin/Projects/Sapience/sapience-hackathon`.
      Recorded via issue-record.sh before spending anything. Ran against the corrected path,
      targets `ControlsReachCanComplete` and `ControlsExhausted` -- the consuming repository's
      own `scripts/check-controls.sh` already documents this exact pair as its cheapest built
      together. run_id `t810-multitarget-1`)*
- [x] From that run's own captured remote evidence, record the measured peak memory and swap use
      on the rented machine, and the wall time, against the 64 GB of a ccx43 plus the 32 GiB of
      swap task 831's provisioning asserts. Compare against the single-target figures already
      recorded for the same shape. *(completed, with an honest limitation stated: the post-build
      `free -h` snapshot -- 981 MiB/61 GiB used, 0 B/31 GiB swap used -- is a POINT-IN-TIME
      capture taken after the build process already exited, not a peak-during-build trace; this
      transport does not currently sample memory while the remote build runs. Total wall 1101 s
      across all nine steps. Recorded in cloud-offload.md with this limitation stated
      explicitly)*
- [x] State the verdict the measurement supports, and only that: whether a wide multi-target
      build needs an explicit job/module bound. If the two-target measurement cannot settle the
      wide case, say so explicitly and name what a wider measurement would need -- do not
      extrapolate a bound from two targets. *(completed: this pair shows no memory pressure and
      needs no limit; the WIDE case -- many targets, or targets as large as the
      `ControlsReach`-family -- is NOT settled, and would need both a heavier target set and a
      true peak-memory-during-build capture mechanism this transport does not yet have)*
- [x] Confirm the replay gate passed on the live run and that the returned artifacts replayed
      locally for BOTH targets, exercising Decision 5's all-or-nothing semantics on a real run
      rather than only under the stub. *(completed: "[PASS] verify: replay gate clean --
      'ControlsReachCanComplete ControlsExhausted' is already up-to-date locally after unstage",
      "All targets up-to-date (1314 jobs)" -- one invocation, both targets, no RUN_FAILED
      anywhere in the run's log)*
- [x] Confirm the run's own record carries both targets (`jq '.targets' `) and that
      `solver-offload-ledger.sh view` renders one row at one billed hour for both -- the cost
      arithmetic this task exists to change. *(completed: `.targets` is
      `["ControlsReachCanComplete","ControlsExhausted"]`; `ledger.sh view` shows exactly ONE row
      at `cost_usd 0.443100`; `estimate.sh --target ControlsExhausted` on the real record prints
      "$0.443100 shared with 2 targets total (whole-run cost, never divided)" -- Decision 4
      confirmed on a real run, not only the stub)*
- [ ] If cloud is unavailable (no token, provider failure, dedicated-vCPU limit, preflight or
      campaign refusal), take the announced-fallback arm instead: record the candidate with
      `bash .claude/scripts/solver-offload-ledger.sh record-candidate <target> <low> <high> <reason>`,
      name which of the four admitted reasons applies, state in this phase's notes that the
      measurement is OWED rather than met, and do not treat the dry-run suite's green as a
      resource-bound measurement. *(not applicable: cloud was available and the live run
      succeeded; this conditional arm was not taken)*
- [x] Append the measured figures (or the announced fallback and its reason) to
      `cloud-offload.md`'s memory-profile section, then regenerate the coupled line count again:
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`.
      This edit lands in the source store, after the redeploy, so the deployed mirror will show
      the drift until the next deploy -- which is expected and is not a gate failure, since Rule
      R is source-level. *(completed: 1030 -> 1042)*
- [x] Record a note for whoever plans task 812 next: its premise ("multi-target-per-run alone may
      be sufficient") should be re-checked against what this task actually shipped, not against
      this task's pre-implementation description. *(completed in the implementation summary and
      this task's own progress notes, per the deliverable rule -- never in cloud-offload.md
      itself, which is outside specs/** and must not cite a task number)*

**Timing**: 1.5 hours

**Depends on**: 5

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase's live run costs exactly one billed hour of ccx43/hel1
($0.4431) regardless of wall time, and stays an order of magnitude under `ceiling_usd: 5.00`.
Confirm with `bash .claude/scripts/solver-offload-ledger.sh view` after the run: the recorded
`cost_usd` for the run id should be `0.4431` and there should be exactly ONE row for two
targets, not two rows.

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes `deploy-headless.sh`, which regenerates the entire
  deployed `.claude/` tree
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - the measured
  memory/wall figures, or the announced fallback and its named reason, appended to the
  memory-profile section
- `agent-system/extensions/solver/index-entries.json` - the coupled `line_count` regenerated for
  that same edit

**Verification**:

- In-dispatch obligation under `/orchestrate`, per plan-format.md's Verification Tiers section:
  the scoped touched-path check
  `bash .claude/scripts/verify-touched.sh agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md agent-system/extensions/solver/index-entries.json`
  passes, AND the complete gate set is explicitly DEFERRED to the orchestration close
  (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch gate stage) rather than
  independently invoked here. Under a standalone, non-orchestrated run with no such close, run
  `bash .claude/scripts/verify-deploy.sh` directly instead.
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` reports no
  mismatch for `project/solver/domain/cloud-offload.md`.
- The live run's own exit status is 0 with the replay gate reported clean for both targets, OR
  the announced-fallback arm was taken with a named admitted reason and a recorded candidate --
  one of the two, explicitly, never silence.
- `solver-offload-ledger.sh view` shows ONE row for the two-target run.

---

## Testing & Validation

- [x] `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-runstate.sh,test-solver-offload-ledger.sh,test-solver-offload-estimate.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-replay-gate.sh,test-solver-offload-census.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-dispose.sh,test-solver-offload-candidate-check.sh,test-orchestrate-build-dispatch.sh`
      passes with 11 of 11 suites green -- the same set and verdict measured at the starting
      commit. *(completed: 11/11, re-confirmed post-redeploy)*
- [x] `test-solver-offload-replay-gate.sh` passes with no assertion removed or weakened: the
      replay gate's run-failure condition survives unchanged. *(completed: 49 passed, 0 failed,
      with one new assertion added, none removed)*
- [x] A single-`--target` invocation is behaviourally unchanged (same step order, same run-record
      shape modulo the added `.targets` array, same ledger row). *(completed: case (30) in
      test-solver-offload-run-dryrun.sh)*
- [x] A two- and a three-target dry-run each produce ONE remote `lake build` invocation naming
      every target. *(completed: cases (27) and (29); also confirmed on the real live two-target
      run)*
- [x] `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
      PASSES (baseline: PASS, 3 checks, 0 failures). *(completed: PASS, 3 checks, 0 failures,
      post-redeploy)*
- [x] One live two-target run either replays cleanly for both targets at one billed hour, or the
      announced-fallback arm is taken with a named reason and a recorded candidate.
      *(completed: replayed cleanly for both, one billed hour, $0.4431)*
- [ ] The complete gate set is discharged once at the orchestration close. *(deferred to the
      once-per-invocation batch gate stage per this dispatch's own Batch Gate Deferral
      directive -- not independently run here, per instruction)*

## Artifacts & Outputs

- `solver-offload-run.sh` accepting repeated `--target` flags, one provision/teardown per run.
- `run.json` records carrying `.targets` (array) plus `.target` (joined display string).
- `solver-offload-ledger.sh` and `solver-offload-estimate.sh` matching by membership, with
  whole-run cost reported beside a share count.
- `toolchain_replay_refusal_diagnostic` with a variadic target tail.
- New multi-target cases in `test-solver-offload-run-dryrun.sh`, and multi-element schema
  assertions in the runstate, ledger and estimate suites.
- `cloud-offload.md` describing the multi-target shape, the decided verify semantics, the
  schema, the cost consequence, and the measured memory profile.
- A note for the next planner of the cross-task warm solving queue: re-check its "may be
  unnecessary" premise against what this task shipped.

## Rollback/Contingency

Every phase is an independent source-store commit, so reverting is `git revert` of the phase
commits in reverse order followed by `bash .claude/scripts/deploy-headless.sh` to refresh the
mirror. Two properties make partial rollback safe: `--target` stays a repeated flag whose
single-use form is byte-compatible with the current CLI, and `.target` is retained on the run
record as a joined string, so a reverted reader still reads a field that exists. If Phase 6's
live run fails or cloud is unavailable, nothing is rolled back -- Phases 1-5 stand on their own
dry-run evidence, and the measurement is recorded as owed with the candidate logged, per the
authorization ladder's announced-fallback arm.
