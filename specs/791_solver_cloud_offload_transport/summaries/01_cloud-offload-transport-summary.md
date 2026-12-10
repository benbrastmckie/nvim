# Implementation Summary: Task #791

- **Task**: 791 - Heavy solving runs on a rented CPU, with the oleans landing back in the repository
- **Status**: [COMPLETED]
- **Started**: 2026-12-10T03:00:00Z
- **Completed**: 2026-12-10T07:50:00Z
- **Effort**: ~5 hours agent time, plus real rented-machine wall time across six real server
  lifecycles (one `ccx43` cold-build snapshot creation twice, one `ccx43` real control proof,
  one `ccx43` clean-checkout rehearsal, two `cpx12` disposal proofs)
- **Dependencies**: None open (790, the `solver` extension rename, is `[COMPLETED]`)
- **Artifacts**: plans/01_cloud-offload-transport.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Built the Lake-target cloud offload transport inside the `solver` extension's source store: a
provider-agnostic run script that provisions a rented machine, ships the target repository's
source to it, builds one Lake target there with the artifact cache enabled, stages and
structurally guards the root package's build outputs, brings them home, unstages them into the
local Lake cache, and destroys the machine on every exit path. Proven against the real, live
Hetzner account across ten phases: a real cold-build warm image, a real interrupted-run disposal
proof (both the reap path and the resume path), a real control built remotely and replayed
locally without re-solving, and a real clean-checkout rehearsal -- all four with the account
confirmed empty of rented resources immediately afterward.

## What Changed

- `agent-system/extensions/solver/scripts/lib/solver-offload-provider.sh` — provider-agnostic
  dispatcher asserting a 14-function adapter contract
- `agent-system/extensions/solver/scripts/lib/solver-offload-provider-hetzner.sh` — the one
  adapter naming any provider particular
- `agent-system/extensions/solver/scripts/lib/solver-offload-guard-lib.sh` — the two-sided
  root-package guard: remote-side ownership derivation from Lake's own cache bookkeeping,
  local-side content-identity verification against the remote's already-passed verdict
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` — durable,
  atomically-written, write-before-create run records
- `agent-system/extensions/solver/scripts/lib/solver-offload-toolchain-lib.sh` — resolves `lake`
  through the target repository's own pinned toolchain
- `agent-system/extensions/solver/scripts/lib/solver-offload-fingerprint-lib.sh` — a
  deterministic, static-declaration-only digest over the toolchain and native-building
  dependency pins, used to decide warm-snapshot reuse
- `agent-system/extensions/solver/scripts/solver-offload-preflight.sh` — checks every
  provisioning precondition, including (for a given `--repo`) toolchain and dependency
  resolution
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — the resumable eight-step
  transport (`preflight -> provision -> sync -> build -> stage -> return -> unstage -> destroy`)
  with guaranteed disposal on every exit path
- `agent-system/extensions/solver/scripts/solver-offload-reap.sh` — label-scoped disposal from
  the durable run record, never an unfiltered account sweep
- `agent-system/extensions/solver/scripts/solver-offload-snapshot.sh` — creates, finds, and
  (conservatively, report-only) prunes the warm dependency image
- Five `tests/test-solver-offload-*.sh` suites (54 cases total, all green) plus two fixture
  files
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` — the
  consolidated transport note
- `agent-system/extensions/solver/manifest.json`, `EXTENSION.md`, `README.md`,
  `index-entries.json`, `context/project/solver/README.md` — registration and documentation,
  reconciled

## Decisions

- **The local-side guard cannot re-derive package ownership and must not try.** Lake's own
  cache bookkeeping only answers "which package owns this hash" on the side that JUST built it
  (the remote). The local side instead verifies content identity against the remote's
  already-passed verdict via a stamped marker file, sound because `rsync --checksum` already
  guarantees transfer fidelity.
- **The fingerprint's native-building-set derivation uses a single static signal
  (`precompileModules`/`extern_lib` in a dependency's own lakefile), never an empirical
  `.so`-presence check**, because the latter is not a pure function of the repository's pinned
  state -- it depends on this machine's own incidental local build history, confirmed to produce
  two different fingerprints for the identical pinned dependency set.
- **Every ssh/scp/rsync call uses `StrictHostKeyChecking=no` + `UserKnownHostsFile=/dev/null`**,
  deliberately, for this account's small, frequently-reused IPv4 pool -- host-key pinning
  protects against nothing on a fleet where every target is a server this same run created and
  destroys within the hour.
- **Server readiness is a real authenticated SSH command, never a bare TCP connect** -- sshd can
  accept the port before cloud-init finishes provisioning the key.

## Plan Deviations

- Phase 10's two "deployed mirror" checklist items are annotated `(deviation: altered)` in the
  plan file: the `solver` extension has never been loaded/active in this repository's own
  `.claude-extensions.json`, at any point in its history, so `deploy-headless.sh` legitimately
  deploys none of its files -- confirmed not to be deployment drift (gates 5 and 13 both PASS).
  A `user_decision` is recorded on whether to load the extension; this agent did not decide that
  question unilaterally.
- Several in-flight corrections, each a genuine premise refutation found by running the real
  thing rather than a deviation from the plan's own design intent: the mappings-file schema has
  no path field (Phase 1-2); the local-side guard mechanism (redesigned in Phase 7); the
  fingerprint's native-set determinism (redesigned in Phase 8); a resume-logic gap recovering
  `HOST_IP` (Phase 6); a `provider_create` JSON-parsing near-miss that nearly leaked two real
  servers (Phase 5, caught and fixed before any further real provisioning). Full accounts in
  each phase's own handoff and in `issues.jsonl`.

## Verification

- Build: N/A (shell scripts; `bash -n` clean on every file)
- Tests: 54/54 across 5 suites (`test-solver-offload-provider-seam.sh`,
  `test-solver-offload-guard.sh`, `test-solver-offload-runstate.sh`,
  `test-solver-offload-run-dryrun.sh`, `test-solver-offload-fingerprint.sh`)
- `check-extension-docs.sh --quiet`: PASS for `solver` at every phase close
- `sync-manifest-scripts.sh --check`: PASS (provides.scripts matches disk exactly)
- `generate-context-line-counts.sh --check`: PASS (9/9 entries exact)
- `verify-deploy.sh --only-gate 3,5,13 .`: PASS, 4/4 checks, 0 failures (the plan's own absolute
  closing criterion)
- Real-infrastructure proofs: `records/disposal-proof.md`, `records/offload-proof.md`,
  `records/offload-timings.tsv`, `records/clean-checkout-rehearsal.md` -- all with quoted,
  verbatim provider output, not paraphrased
- Files verified: Yes

## Impacts

- The `solver` extension now offers a working, tested, real-proven mechanism for offloading a
  memory-heavy Lake build to a rented machine and bringing the result home without re-solving.
  No downstream consumer exists yet within this repository (the extension is not loaded here);
  the mechanism is available for any repository that loads `solver` and needs it, in particular
  the `~/Projects/Sapience/sapience-hackathon` repository this task's own research and proofs
  were grounded against.
- A real Hetzner snapshot (`467177879`, ~2.4 GB, fingerprint
  `fp:7fc83a6f71bf82438042a49e5c3b448a67b6a1788c0c4b0eba3c47d064223fcf`) persists on the live
  account after this task closes, by design (the warm image is meant to be reused by a future
  offload run, not destroyed with the task).

## Follow-ups

- Whether to load the `solver` extension into this repository (or into the target repository)
  is an open user decision -- see `.return-meta.json`'s `user_decision`.
- The cost model and estimate, implicit routing/authorization, and any change to the solving
  repository's own Lean encoding were explicitly out of this task's scope (see the plan's
  Non-Goals) and remain open for a future task if wanted.
- The accepted fingerprint gap (a dependency native-built only as a side effect of another
  package's own requirement, with no static declaration of its own, is not detected) is
  documented in `lib/solver-offload-fingerprint-lib.sh`'s own header; revisit if a future
  dependency pin change is ever suspected of silently reusing a stale snapshot.

## References

- Plan: `specs/791_solver_cloud_offload_transport/plans/01_cloud-offload-transport.md`
- Research report: `specs/791_solver_cloud_offload_transport/reports/01_cloud-offload-transport.md`
- All 10 phase handoffs and progress files under `handoffs/` and `progress/`
- `issues.jsonl` for the full real-incident log (near-misses, premise refutations, transient
  test flakes, all classified and resolved)
