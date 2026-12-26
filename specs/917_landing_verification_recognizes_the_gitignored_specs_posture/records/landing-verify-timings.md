# `task-landing-verify.sh` recurring-cost timings

EFFICIENCY CLASS (c) measurement: `task-landing-verify.sh` runs on every finalizing `postflight
implement` write. This records before-and-after timings on a task whose V2 commit already exists
(the ordinary, ubiquitous path), to confirm the V2 exemption's added `jq` work does not leak
onto it, per the task's own DONE WHEN bullet.

Invocation timed: `task-landing-verify.sh 916 --check --session <SID>` (5 runs), via the
deployed copy at `.claude/scripts/task-landing-verify.sh`, wall-clock `date +%s%N` deltas.
Task 916 has a recorded landing proof and an existing attributed commit, so each run is the
idempotent no-op path -- the same path every ordinary `postflight implement` write takes once a
task has landed once.

## BEFORE (pre-change)

- HEAD: `2b880664235efbe0505c7c213e69488020ebaea2`
- Deployed script byte-identical to source-store HEAD (unmodified; this task's edits had not yet
  been deployed when this measurement was taken).

| Run | Exit | Time (ms) |
|-----|------|-----------|
| 1   | 0    | 864       |
| 2   | 0    | 860       |
| 3   | 0    | 866       |
| 4   | 0    | 865       |
| 5   | 0    | 848       |

All five runs: `LANDING-VERIFIED task 916: commits=9 end=0895fce7a186 paths=12 branch=master; a
landing proof is already recorded for this end commit (no-op).`

Mean: ~860.6ms. This cost is dominated by `task-lock.sh commit-acquire`/`commit-release` and the
batch-record `jq` scans that already ran before this task's changes; see the AFTER section below
for whether the V2 exemption's added parse call changes it.

## AFTER (post-change)

Recorded in Phase 4, once the deployed tree carries this task's change.
