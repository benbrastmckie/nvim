# Implementation Summary: Isolate the input that makes `lake build --no-build` report a transported target out-of-date after `lake cache unstage`

- **Task**: 807 - Isolate the input that makes `lake build --no-build` report a transported target out-of-date after `lake cache unstage`
- **Status**: [COMPLETED]
- **Started**: 2026-12-11T22:00:00Z
- **Completed**: 2026-12-12T00:50:00Z
- **Effort**: ~2.5 hours (Phases 4, 6, 7, 8, 5 of an 8-phase plan; Phases 1-3 were completed and committed by earlier dispatches)
- **Dependencies**: None
- **Artifacts**: plans/02_cross-machine-key-divergence.md, reports/01_replay_gate_real_control_refusal.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Closed the remaining five phases of an eight-phase plan diagnosing why a cloud-offloaded Lake
target can report out-of-date locally after a transported, byte-identical artifact is unstaged.
Landed the remote-side evidence capture the diagnosis needed (Phase 6), extended the synthetic
negative control to reproduce the actual key-divergence-over-identical-content failure shape
(Phase 7), widened the warm-snapshot fingerprint to the whole dependency closure rather than only
the native-building subset (Phase 8), wrote up the cross-machine mechanism in
`cloud-offload.md` with every claim marked at its measured strength (Phase 4), and redeployed the
converged tree, clearing every one of the 7 FAILs recorded at the plan's own starting commit
(Phase 5).

## What Changed

- `agent-system/extensions/solver/scripts/lib/solver-offload-remote-probe.sh` — new standalone
  script run on the far side of the transport's `_remote_exec` seam: fetches the remote build
  log, reads back the three cache-env variables, copies every staged module's own `*.trace`, and
  sha256-digests every `import dynlibs` member those traces name (resolved from the traces
  themselves, never a hard-coded path list).
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — the build step now runs that
  probe unconditionally, on success as well as on failure, routing its output through
  `runstate_preserve_evidence` under a new `remote-build-probe` label.
- `agent-system/extensions/solver/scripts/lib/solver-offload-fingerprint-lib.sh` —
  `fingerprint_compute` now hashes every dependency's pin from `lake-manifest.json`, not only the
  native-building subset, so a non-native dependency's pin change correctly invalidates a stale
  warm snapshot; no longer needs `.lake/packages/` dependency resolution to run.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` — a nil-dynlib
  sibling module (`Root.NoDeps`) added to the synthetic workspace; two new cases reproduce the
  elimination-argument contrast (a dynlib-carrying module refuses under a genuine native-content
  divergence while its nil-dynlib sibling replays) and the key-divergence-over-identical-content
  conjunction (refusal plus a byte-identical compiled output). Suite grows 21 -> 26 passing
  assertions.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` — new cases
  covering the build step's evidence capture, its non-fatality, and the arrival (not merely the
  request) of the captured payload. Suite grows 23 -> 29.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` — a case pinning
  the two real production evidence labels appending independently on the same run. Suite grows
  25 -> 27.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-fingerprint.sh` — the
  Lean-only-pin-change assertion flipped to its new (widened) polarity; a clean-checkout case and
  an empty-dependency-list case replace the old unresolved-tree failure case. Suite grows 11 -> 12.
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` — the
  cross-machine key-divergence account rewritten with a per-key table and every claim marked
  MEASURED / ESTABLISHED BY ELIMINATION, NOT BY MEASUREMENT / NOT INDEPENDENTLY EXCLUDED; the
  evidence gap named mechanically; the ceiling answer stated conditionally rather than flatly; the
  two ranked fix shapes recorded with Phase 8's actual outcome; the module-set divergence named as
  a separate excluded cause; the Fingerprint section rewritten for the widened digest; the Run
  Script step list corrected (`verify` was missing); `line_count` reconciled (438 -> 573).
- `agent-system/extensions/solver/index-entries.json`, `agent-system/extensions/solver/README.md`
  — both registration descriptions reviewed against the final content and rewritten.
- `agent-system/extensions/solver/manifest.json` — `solver-offload-remote-probe.sh` registered in
  `provides.scripts` (a gap `check-extension-docs.sh` surfaced as a new FAIL, fixed via the gate's
  own named repair).

## Decisions

- The remote-side evidence capture is a standalone script copied to the remote once, mirroring
  the existing stage-step precedent, rather than an inline command string through the
  `_remote_exec` seam's quoting boundary.
- The warm-snapshot fingerprint's widening (every dependency pin) was chosen as the implemented
  mechanism over pinning/transporting the built native artifacts, on a real cost measurement
  against the target repository's own git history (2 total `lake-manifest.json` commits; 1 moved
  a Lean-only pin independent of any native pin) rather than an estimate — demonstrating the gap
  is real, not hypothetical. Pinning is recorded as the still-preferred mechanism for making a
  replay succeed by construction, but was not implemented: it needs a real remote host to
  provision and verify a native-artifact transport path against, which this task's own
  authorization does not extend to.
- The synthetic key-divergence-over-identical-content cases model the divergence via a real,
  different rebuild of the native dependency rather than a sidecar/trace-field tamper (measured in
  an earlier phase to be rescued by the cache lookup), and explicitly record the limit that a
  single machine cannot link two genuinely different native artifacts from identical source the
  way two differently-provisioned hosts would.
- Two drive-by fixes (the stale "eight steps" run-script description; the missing manifest
  registration for the new probe script) were corrected in-phase rather than deferred, since
  neither is a deployed-vs-source staleness question the redeploy phase would resolve on its own.

## Plan Deviations

- **Phase 6, task "end-to-end discrimination property"**: discharged by Phase 2's existing
  `toolchain_trace_input_diff` unit coverage (already drives a native-dynlib-differing pair and a
  non-native-`importArts`-differing pair) rather than a duplicate new assertion.
- **Phase 8, task "implement the chosen primary mechanism... for the pinning arm"**: only the
  widening arm was implemented; the pinning arm needs a real remote host this task has no
  authorization to rent, so implementing it unverified would be a forced claim the plan's own Risk
  table warns against. Recorded as the still-preferred, not-yet-built mechanism.
- **Phase 8, task "the derivation still fails loudly... on an unresolved dependency tree"**: the
  widened implementation needs no dependency resolution at all, so it now succeeds there instead
  of failing — a strictly more useful property, added as a positive case in place of the
  originally anticipated failure case.

## Impacts

- A real refused replay on this transport is now diagnosable without losing the remote-side
  evidence: the next run that happens for any reason captures the remote build log, the
  cache-env values, every staged module's trace, and the native dependencies' digests.
- A warm snapshot is no longer silently reused once ANY dependency's pin has moved, not only a
  native one — closing a measured (not hypothetical) gap in snapshot-reuse correctness.
- The negative control now covers the failure shape that actually fired on the real control
  (a key divergence over byte-identical content), closing the gap between what the synthetic
  suite modelled and what the research round measured.
- `cloud-offload.md` now states the cross-machine mechanism, the evidence gap, the ceiling, and
  the two ranked fix shapes at their real, honest strength, replacing an overclaimed "no ceiling"
  assertion that had already been relied on once.

## Follow-ups

- **Owner decision needed, not this task's call**: whether to adopt `platformIndependent = true`
  on the control libs (drops `import dynlibs` from the key, but asserts a control olean does not
  depend on the solver binary that elaborated it — soundness-relevant for SMT-elaborated modules).
  Parked pending an owner ruling and pending a discriminating measurement neither this task nor a
  future one without a real run can produce.
- **A real paid run, not authorized here**, would be needed to confirm the gate actually passes
  on a real control after Phase 8's widened fingerprint and Phase 6's capture are in force — the
  claim this work supports is "the inputs now agree by construction" (for the native pin) and "a
  stale snapshot is invalidated rather than reused" (for the whole closure), never yet "the gate
  passes on a real control."
- Recommended, not created: a new task for the `ControlsGenerated` module-set divergence (a
  different, independently-measured cause — a filesystem-resolved Lake glob over a `.gitignore`d
  directory against a transport that ships only the committed tip as a git bundle), named in
  `cloud-offload.md` and in the plan's own Goals & Non-Goals.

## References

- `specs/807_offload_replay_gate_real_control_refusal/plans/02_cross-machine-key-divergence.md`
- `specs/807_offload_replay_gate_real_control_refusal/reports/01_replay_gate_real_control_refusal.md`
- `specs/807_offload_replay_gate_real_control_refusal/progress/phase-{4,5,6,7,8}-progress.json`
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`
