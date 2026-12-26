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

- HEAD: `3827f3a84228b324c659f5fc877c1b14d34ef016` (after Phases 1-3 landed and
  `deploy-headless.sh` regenerated the deployed tree with this task's change).

| Run | Exit | Time (ms) |
|-----|------|-----------|
| 1   | 0    | 830       |
| 2   | 0    | 843       |
| 3   | 0    | 800       |
| 4   | 0    | 755       |
| 5   | 0    | 691       |

All five runs: `LANDING-VERIFIED task 916: commits=9 end=0895fce7a186 paths=12 branch=master; a
landing proof is already recorded for this end commit (no-op).` -- byte-identical to the BEFORE
section's output line.

Mean: ~783.8ms, vs. ~860.6ms BEFORE. **Delta is within noise** (the AFTER mean is lower, not
higher, by ~9%; both runs are dominated by `task-lock.sh commit-acquire`/`commit-release` and
the batch-record `jq` scans, and ordinary host-load variance across two separate invocations
easily accounts for a swing of this size in either direction). The V2 exemption's added
`landing_parse_meta` parse is never invoked on this path at all: the idempotence short-circuit
(an already-recorded proof whose `end_commit` still matches) returns `pass()` before V4 and
before V5 -- the only two call sites that can reach `landing_parse_meta` -- so an ordinary,
already-landed task's `postflight implement` cost is provably untouched by this change, not just
measured-unchanged. **The only path that newly pays a `jq` run is the V2-refusal path itself**:
a task with zero attributed commits now additionally calls `specs_tree_is_gitignored` (a `git
check-ignore`, not `jq`) and, only when that reports the tree ignored, `landing_parse_meta` (one
or two `jq` invocations). A task with an empty `own[]` was already a terminal refusal before this
change (exit 11, no further work); the exemption adds a few more fast calls to that same
already-slow, already-terminal path, never to the ordinary pass path measured above.

## Verdict parity

Re-ran `task-landing-verify.sh <N> --check --session sess_parity_917` against three real,
already-landed tasks with differing `v4` dispositions, including the one `v4.disposition ==
"exemption"` task currently recorded in this repository's batch records (no task here has ever
exercised a V2 exemption -- this repository's own `specs/` tree is tracked, not gitignored -- so
Phase 3's dedicated fixtures are the only V2-exemption coverage; this parity check instead
confirms the ordinary and V4-exemption paths are unchanged for real history):

| Task | `v4.disposition` (recorded) | `--check` exit | end commit / paths (live vs. recorded) |
|------|------------------------------|-----------------|------------------------------------------|
| 764  | `blob_equality`              | 0 (no-op)        | end `54cbbd2ffef9` / 4 paths -- matches recorded proof exactly |
| 586  | `exemption` (V4)              | 0 (no-op)        | end `8f8ea7b0e44a` / 5 paths -- matches recorded proof exactly |
| 916  | `blob_equality`               | 0 (no-op)        | end `0895fce7a186` / 12 paths -- matches recorded proof exactly |

Each task's live `commits=` count in the pass line (15/17/9) is one or two higher than its
recorded proof's `commits` array length (13/16/8). This is unrelated to this task's change: a
byte-for-byte `diff` of the `own[]`-building loop (the git-log scan and subject-regex match)
between the pre-change script and the post-change script shows the two are IDENTICAL -- every
line this task's edit added or changed lies strictly inside the `if [ "${#own[@]}" -eq 0 ]`
branch, which a task with real attributed commits never enters. The drift is simply later
state-only commits (matching the task's own subject convention, touching only the state
territory) that landed on the branch after each proof was originally recorded -- the same,
already-tested idempotence behavior ("a re-run after a later state-only attributed commit
passes") that predates this task entirely. `end_commit`, `paths`, exit status, and disposition
-- the actual verdict -- are unchanged in all three cases. Wherever landing can be observed, the
check is exactly as strict as before this change.
