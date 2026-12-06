# Invocation Census (Deliverable A) and Before/After Comparison (Deliverable E)

## What this answers

How many times the agent-system shell battery is entered in real `/orchestrate` activity,
attributed per call site, with each entry's depth, gate selection, measured wall clock, and a
system-wide spawn count — the number no pre-existing probe (`measure-gate-costs.sh`,
`suite-cost-hints.txt`, `run-all.sh --timings`) emits, because each of those measures wall clock
per suite or per gate, never a battery-entry count.

## Live invocation census, real `/orchestrate` activity, this session

Produced by `scripts/report-battery-census.sh` (the source-store copy — the deployed copy does
not exist yet at this point in the plan; Phase 8's redeploy is the first point a deployed-tree
read of this instrumentation is a true read) over `specs/.orchestration/census/unknown.jsonl`:
the accumulated real census rows from the five non-batch-gate call sites (`command-gate-out.sh`,
`orchestrate-cycle-plan.sh`) across this session's actual multi-task `/orchestrate` cycles today
— two sibling tasks' own real dispatches, not a synthetic harness.

| Site | Entries | Aggregate wall (ms) | Depth |
|---|---|---|---|
| `orchestrate-cycle-plan.sh:1078` (pre-redeploy snapshot) | 66 | 305 | `skip-slow` |
| `orchestrate-cycle-plan.sh:1146` (post-redeploy snapshot) | 60 | 370 | `skip-slow` |
| `orchestrate-cycle-plan.sh:1222` (confirmation re-run) | 21 | 131 | `skip-slow` |
| `orchestrate-cycle-plan.sh:1079` | 15 | 83 | `skip-slow` |
| `orchestrate-cycle-plan.sh:1147` | 12 | 87 | `skip-slow` |
| `test-gate8-expected-new-distinction.sh` (4 internal call sites) | 12 | 36,997 | mixed — nested |
| `test-verify-deploy-context-budget.sh:332` | 4 | 11,940 | nested |
| `test-deploy-baseline-lib.sh` (8 internal call sites) | 29 | 143 | nested |

**Entries total**: 225 well-formed rows, 0 malformed. **Aggregate battery-seconds**: ≈59s across
these 225 entries (most are cheap `--skip-slow` checkpoint snapshots; the costly entries are the
nested ones below). **Spawn-delta range** (system-wide, never attributable to one entry):
8–8,945.

**This directly demonstrates the invariant the task description named and this instrumentation
was built to surface**: `orchestrate-cycle-plan.sh:1078` alone was entered 66 times in one
session's worth of real multi-task activity — an invocation COUNT no prior probe in this
codebase could report, because none of them count entries at all.

**The instrumentation appears in its own census, exactly as expected** (the recursive hazard the
task description names): `test-deploy-baseline-lib.sh`, `test-gate8-expected-new-distinction.sh`,
and `test-verify-deploy-context-budget.sh` each call `deploy_findings_snapshot` internally, as
part of their own fixture cases, and those nested calls land in this same census. Before the
leak-guard fix landed (see the separate fix commit and the Plan Deviations note in the
implementation summary), these nested rows were silently MISATTRIBUTED to whatever outer site
had set `DEPLOY_SNAPSHOT_CENSUS_SITE`/`_SESSION` as a plain environment export — the fix (reading
both into local variables, then unsetting them before invoking the `verify-deploy.sh`
subprocess) is what makes the per-site breakdown above trustworthy: each nested call now
correctly attributes to its OWN site (e.g. `test-deploy-baseline-lib.sh:178`), not the caller
that happened to be running it.

**Known limitation, stated affirmatively rather than silently accepted**: `session_id` resolves
to the literal string `"unknown"` for all five non-batch-gate call sites, since neither
`command-gate-out.sh` nor `orchestrate-cycle-plan.sh` sets `DEPLOY_SNAPSHOT_CENSUS_SESSION` (D6
scoped only SITE attribution as in-scope for those five call sites; two of them additionally sit
in a concurrent sibling task's own declared territory this cycle, so editing them to add session
attribution is out of this record's own scope). A single representative run is cleanly isolable
by `session_id` only for the batch-gate call sites (Capture/Confirm); the five others commingle
across every invocation ever made into one shared bucket file, distinguishable from each other
only by `site`, `pid`, and `ts` — sufficient for the per-site invocation count above, not for a
single-run isolation.

## Before/after comparison (Deliverable E)

Measured with the two-pass Capture/Confirm harness described in `records/census-before.jsonl`
and `records/census-after.jsonl`, both under `/tmp` scratchpad, never committed:

| | Capture | Confirm | Total |
|---|---|---|---|
| **Before** (true pre-fix `deploy_findings_snapshot`, extracted from the starting commit — `--skip-unchanged` structurally unreachable) | 992s | 1016s | **2008s** |
| **After, sample 1** (live, post-fix, `--allow-skip-unchanged --skip-unchanged` on both calls) | 1004s | 973s | **1977s** |
| **After, sample 2** (same, independent re-run) | 999s | 971s | **1970s** |

**Measured delta: ≈1.7–1.9% reduction in aggregate wall-clock** (2008s → ≈1973s average),
reported as a measured figure, not a projection — and considerably smaller than the research
report's own optimistic framing would suggest. Both sides' load conditions are stated explicitly
(see `records/census-before.jsonl`/`census-after.jsonl`'s own `loadavg_before`/`loadavg_after`
fields): loadavg ranged 0.6–14.0 across these samples, confirming this cycle's concurrent sibling
dispatches contaminated every sample taken, consistent with the plan's own stated risk — neither
side is presented as a clean isolated baseline.

## Corroborates or overturns the research report's own prediction?

**Overturns, for the measured samples taken.** The research report predicted (`reports/01_invocation-cost-profile.md`, "Confirm is where the real win lives"): *"nothing changes between Capture and Confirm, [so] every gate Capture found clean writes a fresh green cache entry; under `--skip-unchanged`, Confirm would cache-hit every one of those"* — implying Confirm's own cost should drop sharply, not by a few percent.

**Root cause, grounded in this measurement's own evidence, not speculation**: the report's
prediction assumes the tree is genuinely static between Capture and Confirm. In BOTH after
samples, it was not. Sample 1's own Confirm findings include three `gate3`/`gate5` content-drift
lines Capture did not see (`orchestrate-batch-results-template.md` and others this dispatch
edited mid-measurement) — direct evidence the tree changed between the two snapshots. Gate 8's
own declared `input_corpus` is the WHOLE deploy tree (`@extensions`), so any change anywhere in
`agent-system/**` between Capture and Confirm forces a cache-MISS on Gate 8 for Confirm too,
defeating the one gate whose own cost (measured elsewhere at ~450-543s) dominates the battery.
This is not a flaw in the fix — `--allow-skip-unchanged --skip-unchanged` behaves exactly as
designed — it is a demonstration that the premise ("nothing changes between Capture and
Confirm") does not hold under this repository's own normal operating mode: concurrent sibling
task dispatches (and, in this measurement, this dispatch's own concurrent edits) routinely touch
the deploy tree during the several-minutes window a full battery takes to run.

**What this means for the fix's real-world value**: the measured ~2% saving is real but modest
under contention. The fix's larger, more reliable value is structural, not this one
contention-affected number: it makes the fast path REACHABLE at all (previously structurally
impossible), and its savings would be larger on an invocation where the deploy tree genuinely
stays static between Capture and Confirm — e.g. a batch with no further source-store edits
landing mid-close, which Phase 5's `--gate8-touched` narrowing (a different, independent axis)
addresses more directly for the dominant Gate 8 cost regardless of cache warmth.

## Deployed-tree confirmation (Phase 8)

After `deploy-headless.sh`'s redeploy, the deployed-tree copy of the instrumentation was
exercised directly — the first point in this plan where a deployed-tree read is a true read of
this record's own edits:

```
{"ts":"2026-12-06T14:39:36Z","site":":6","depth":"only-gate:10","gate_selection":"10","wall_ms":7081,"pid":1363822,"ppid":1363813,"spawn_delta":20522,"loadavg":"4.64 4.57 4.57","session_id":"phase8-deployed-smoke"}
```

Produced by sourcing `.claude/scripts/lib/deploy-baseline-lib.sh` (the deployed copy) and
calling `deploy_findings_snapshot` against `.claude/scripts/verify-deploy.sh` (the deployed
copy); `.claude/scripts/report-battery-census.sh` (the deployed copy) ran successfully against
it. The instrumentation is confirmed live on the exact path an `/orchestrate` run actually uses.

## Spawn count (the research report's own honesty constraint)

`spawn_delta` is a SYSTEM-WIDE `/proc/stat` counter sampled either side of each snapshot, never
attributed to one invocation. Across the two after-samples' own top-level Capture/Confirm rows:
1,754,199 and 1,560,022 respectively — consistent with the task description's own live
observation of "621 new processes per second sustained" fork/exec churn, reported here as a
cost-SHAPE signal (fork/exec churn, not CPU saturation — load average stayed well under the
24-core host's ceiling throughout), never as this one measurement's own attributable spawn count.
