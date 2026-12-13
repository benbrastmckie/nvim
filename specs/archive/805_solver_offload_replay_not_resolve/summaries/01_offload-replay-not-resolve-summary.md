# Implementation Summary: Task #805

- **Task**: 805 - Make a remote solve replay locally instead of re-solving, and reconcile the preflight default shape with the authorized one
- **Status**: [COMPLETED]
- **Started**: 2026-12-11T00:48:00Z
- **Completed**: 2026-12-11T02:05:00Z
- **Effort**: ~1.3 hours
- **Dependencies**: None
- **Artifacts**: plans/01_offload-replay-not-resolve.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

All six plan phases landed. The cloud offload transport now sets the Lake artifact-cache
environment at all three staging sites, gates the replay with `lake build --no-build` inside the
unstage lock so a run that would re-solve locally fails loudly instead of paying twice, and
carries a negative control that is demonstrated live in both failure directions. Preflight
defaults its probed shape from the authorized `default_shape` and refuses rather than falling
back; an unresolvable `provider.conf` now says so on the terminal with no orphaned temp file; the
cross-machine freshness mechanism and its 2x2 are recorded; and `ceiling_usd` is restored to
`5.00` in both the source store and the redeployed tree.

## What Changed

- `agent-system/extensions/solver/scripts/lib/solver-offload-toolchain-lib.sh` — new
  `toolchain_lake_cached` wrapper: a subshell with explicit `export` of `LAKE_ARTIFACT_CACHE` and
  `LAKE_RESTORE_ARTIFACTS`, delegating to `toolchain_lake`, which is deliberately left unchanged
  so the read-only `lake cache --help` / `lake env printenv` probes are unaffected
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — `BUILD_CMD` exports both cache
  variables once at the head of the remote shell (so the `lake cache stage` after the `&&`
  inherits them); the local `cache unstage` uses the cached wrapper; a new `verify` step between
  `unstage` and `destroy` runs the `--no-build` replay gate plus a `pgrep -x` solver census on the
  real build that follows, with its own dry-run branch and `runstate_mark`; the header documents
  nine steps
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` — created: the
  negative control, 8 assertions over a synthetic `precompileModules` workspace, one scratch
  `LAKE_CACHE_DIR` per simulated machine
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` — step order
  updated for the new step, plus three assertions pinning its `STEPS` membership, its dry-run
  reachability, and the gate line it reports
- `agent-system/extensions/solver/scripts/solver-offload-preflight.sh` — sources the policy
  library; `SERVER_TYPE`/`LOCATION` default from `solver_offload_default_shape`; a policy miss
  refuses with a named diagnostic instead of falling back to a literal; explicit flags still win,
  including a half-override; the adapter diagnostic reaches the terminal with no temp-file capture
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-preflight-shape.sh` — created:
  14 assertions over the present-policy default, both override directions, three policy-miss
  shapes, the explicit-values escape hatch, and a structural no-literal check
- `agent-system/extensions/solver/scripts/lib/solver-offload-provider.sh` — four `exit 2` become
  `return 1`, with a contract note at the definition stating the return semantics, the sanctioned
  `|| exit 2` caller shape, and the failure mode an in-library exit produces
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-provider-seam.sh` — cases (a)
  and (b) assert both halves of the new contract, plus a structural check that run/reap/snapshot
  keep their `|| exit 2` arms; new case (e) asserts the terminal diagnostic, the named config
  path, and the absent temp file
- `agent-system/extensions/solver/scripts/lib/solver-offload-guard-lib.sh` — header names the
  three environment-setting sites and states explicitly that the guard's own logic needs no change;
  no logic change
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` — new
  "Cross-Machine Freshness" section: the `import dynlibs` trace structure, the three measured
  entries on the real control module, the sidecar-trust and must-exist findings, the decisive 2x2,
  the shared-cache probe hazard, every design decision, the replay gate, and the
  deployed-vs-source authorization gap
- `agent-system/extensions/solver/context/project/solver/domain/offload-policy.json` —
  `ceiling_usd` restored to `5.00`, `read_at` updated, `source` note rewritten
- `agent-system/extensions/solver/manifest.json` — the two new suites registered in
  `provides.scripts`
- `agent-system/extensions/solver/index-entries.json`,
  `agent-system/extensions/solver/README.md` — registration descriptions extended for
  cloud-offload.md, with the conclusion recorded in the README row's own column
- `agent-system/extensions/lean/context/project/lean4/patterns/dependency-tracing.md` — See Also
  pointer distinguishing build freshness from declaration dependency
- `agent-system/extensions/lean/index-entries.json` — `line_count` reconciled only; the summary
  was reviewed against the new content and deliberately left unchanged
- The deployed `.claude/` tree was regenerated by `deploy-headless.sh`

## Decisions

- `toolchain_lake_cached` uses a subshell with explicit `export` rather than a
  `VAR=value function` prefix: the prefix form's persistence across a shell FUNCTION call is
  posix-mode-dependent in bash, and the variables must reach the `elan run ... lake` child
  process's environment. Probed live: both variables visible in the child, neither leaking back.
- The remote `BUILD_CMD` uses `export ... &&` at the head of the shell rather than a
  `VAR=value elan run ...` prefix. The prefix form scoped the assignment to `lake build` alone, so
  the `lake cache stage` that actually populates the carried staging set never saw it. That
  omission was the defect.
- The replay gate is prospective (`--no-build`, before any job is dispatched); the `pgrep -x`
  census on the real build is corroboration. A sample can only report that it did not happen to
  see a solver and cannot exclude a short one. `pgrep -x` rather than `pgrep -f` because a
  full-command-line match would hit the sampler's own command line.
- The negative control's cases call the real library functions (`toolchain_lake` vs
  `toolchain_lake_cached`) rather than a bare `env` prefix, so the suite is bound to the shipped
  code. This is what made it catch both failure directions on live reverts.
- One scratch `LAKE_CACHE_DIR` per simulated machine, not one shared: a build performed with
  `LAKE_ARTIFACT_CACHE=true` writes its outputs into the content-addressed cache, and a later
  `--no-build` query against the same cache directory resolves them as up-to-date even with the
  variable unset — which made the baseline case pass vacuously.
- Preflight's policy-miss refusal covers both `server-type` and `location`, not only the former:
  an unresolved location would make check (c) probe `provider_server_types ""`, a nonsense query
  whose verdict establishes nothing.
- The provider-seam suite asserts both halves of the return contract — the direct call returns 1,
  and an entry point's `|| exit 2` arm yields 2 — plus a structural check that all three real
  entry points keep that arm, since the arm is what makes the return contract safe.

## Plan Deviations

- **Task 1.3 / 2.7** altered: `test-solver-offload-run-dryrun.sh`'s `EXPECTED_ORDER` and
  step-count labels were updated in Phase 1 rather than Phase 2, because Phase 1's own
  verification criterion asserts that suite green and the new step breaks its eight-step order
  assertion. Phase 2 still added its own membership and reachability assertions as planned.
- **Task 2.4** altered: Lake refuses `--package` without `-o`
  (`error: --package requires -o`, measured on Lake 5.0.0-src+eb6cafb / Lean 4.35.0). Phase 1's
  gate and its corroborating build both passed `--package` bare and would have exited 1 on every
  real run, reading as a refused replay rather than an invalid command line. Both now pass `-o`
  into the run's own scratch directory, never into the target repository, and case (iv) of the new
  suite pins the form. Found by Phase 2's free real-repository probe.
- **Task 2.5** altered: cost class is DERIVED from the advisory, mechanically-generated
  `tests/suite-cost-hints.txt`, not self-declared in a suite. A suite absent from that file buckets
  as `unknown` and is never folded into `free`, so a `--cost-class free` narrowed run already
  excludes it. Declared in the suite header rather than by hand-editing a generated file outside
  the phase's declared scope.
- **Task 2 Scope Hypothesis** clarified: the plan expected the Phase 1 revert to turn case (ii)
  red. Because cases (ii) and (iii) differ only in which real library function they call, the
  revert surfaces first at the staging round trip, and the rejected wider-blast-radius variant
  (variables moved into `toolchain_lake`) is what turns case (ii) red. Both directions were
  demonstrated live and both are loud, named failures.
- **Task 3.3** altered: the policy-miss refusal is two-field rather than `--server-type`-only
  (see Decisions).
- **Task 4.5** altered: cases (a)/(b) assert both halves of the contract rather than the plan's
  either/or, plus the structural entry-point-arm check.
- **Phase 4 criterion** discharged against intent: `grep -c 'exit 2'` on
  `solver-offload-provider.sh` cannot reach 0 while the contract note the same task list required
  quotes the sanctioned `|| exit 2` caller shape. There are **0 executable `exit 2` statements**
  (`grep -cE '^[[:space:]]*exit 2'` returns 0); the two remaining hits are prose, named explicitly
  in the phase notes.

## Verification

- Build: N/A (shell and markdown; the redeploy stands in)
- Tests: Passed. `test-solver-offload-replay-gate.sh` 8/8; `test-solver-offload-preflight-shape.sh`
  14/14; `test-solver-offload-provider-seam.sh` 14/14. Every per-phase suite set green:
  3/3, 3/3, 3/3, 4/4, 4/4, 3/3.
- Negative control demonstrated live in both directions on scratch library copies: withholding the
  `toolchain_lake_cached` edit turns the suite red at the staging round trip with a named cause;
  moving the variables into `toolchain_lake` turns case (ii) red.
- Free read-only real-repository probe: `lake build --no-build -o <scratch> --package
  LogosAgentSystems ControlsReach` against the 12-package tree (1313 jobs) exits 3 naming
  `LogosAgentSystems.SF1.Controls.Reach` under both environments; that repository was left
  untouched (empty `git status --porcelain` afterwards).
- With `provider.conf` moved aside, preflight exits 1 and prints its diagnostic naming the
  unresolved provider and the exact config path, leaving no
  `/tmp/solver-offload-preflight-adapter-err.*` file. The file was restored and confirmed
  byte-identical.
- Live preflight passes end to end against `ccx43`/`hel1`, exit 0, with `ccx13` appearing 0 times
  in both the output and the script.
- `deploy-headless.sh`: `RESULT=landed_verify_clean`, its own verification `43 check(s),
  0 failure(s)`.
- `verify-deploy.sh --skip-slow --only-gate 3,5,13` exits 0 with all three PASS; gate 5 clean
  **absolutely**, clearing the policy-drift finding standing at the starting commit.
- `jq -r '.ceiling_usd'` returns `5.00` on both the deployed and source-store policy copies.
- Batch Gate Deferral honoured in every phase: the scoped `verify-touched.sh` discharge was run
  per phase (3, 50, 47, 4, 29 and 3 suites selected respectively, the larger ones detached under a
  bounded `kill -0` waiter), with `0 NEW` failures throughout. The only failing suite in any run
  was `test-gate-cache-equivalence.sh`, a documented pre-existing `load-sensitive` /
  `needs-owner` row in `known-failures.txt`, unrelated to this work. The complete gate set is
  deferred to the once-per-invocation batch close.
- Files verified: Yes

## Impacts

- An offload run that returns artifacts which do not replay locally now FAILS at the transport's
  own `verify` step instead of exiting 0 and solving the same target again. This is the condition
  the standing `ceiling_usd` hold was waiting on, which is why restoring it to `5.00` is safe.
- The downstream task that would make the cloud the DEFAULT solve site is unblocked: a mandate to
  offload was harmful while an offload re-solved on arrival.
- `solver_offload_provider_load` returns rather than exits. The three `|| exit 2` arms in
  run/reap/snapshot were previously unreachable and are now live; a caller added later must supply
  its own arm.
- A passing preflight now establishes that the shape an automatic run would actually rent is
  available, and an unauthorized shape can no longer be probed silently.
- A proof author hitting an unexpected rebuild can find the dynlib-content-hash mechanism from the
  Lean side via `dependency-tracing.md`'s See Also.

## Follow-ups

- One live paid cross-machine confirmation run (a short Hetzner CCX43 rental) remains the open
  question: whether the root-package-only staging set is SUFFICIENT on the real 12-package tree
  with this fix in place. Recorded as a non-blocking `user_decision` in a prior cycle and
  deliberately excluded; the restored `5.00` ceiling is what authorizes it separately. What is
  established without it is that an insufficient fix can no longer pass silently.
- The end-to-end process-sampled proof the owner's ruling describes is produced automatically on
  the first real offload run: the census is implemented and runs on every real run.
- Making the cloud the default solve site is a separate task that depends on this one.
- `test-gate-cache-equivalence.sh` remains a `needs-owner` known failure, untouched by this work.

## References

- `specs/805_solver_offload_replay_not_resolve/plans/01_offload-replay-not-resolve.md`
- `specs/805_solver_offload_replay_not_resolve/reports/01_offload-replay-not-resolve.md`
- `specs/805_solver_offload_replay_not_resolve/progress/phase-{1..6}-progress.json`
- `specs/805_solver_offload_replay_not_resolve/handoffs/phase-{1..6}-handoff-*.md`
- `specs/805_solver_offload_replay_not_resolve/issues.jsonl`
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`
