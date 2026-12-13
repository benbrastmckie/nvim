# Replay Witness: ControlsReach, run t826-witness-reach-1797109054

**Recorded**: 2026-12-12T22:05Z, dispatch 6. The Authority lines, the Verdict, "Which evidence
meets the criterion" and the section after it were settled at dispatch 9 (2026-12-12T22:18Z) on
the owner's cycle-5 ruling. Nothing was measured and nothing was run for that edit; every fact
below is as dispatch 6 read it, re-checked against the files it names.

**Authority for the run**: the owner's cycle-3 answer in `.decisions.json`
(2026-12-12T20:45:50Z), one single-control witness run within the 5.00 USD standing ceiling.
That authorization is spent: exactly one run was launched on it.

**Authority for the criterion**: the owner's cycle-5 answer in `.decisions.json`
(2026-12-12T22:09:06Z): "Accept as witnessed: the gate's exit 0 and the clean pin gate from the
run's own verify step, with the PID-attributed census and the execve census in
records/replay-witness.md, satisfy the criterion; close the task with the record stating that no
verify mark exists and why; the census-scoping defect becomes a follow-up task". It names no
further run, and none was launched.

Order of events against the plan: the pre-unstage half of the plan's local pre-flight was
measured at 20:53-20:56Z; the run launched at 20:57:34Z; the plan revision that sequenced a
zero-cost local evaluation of `task808-run3c`'s payload BEFORE the rental landed at 21:00:50Z,
after launch. The pre-flight's record is `records/local-gate-preflight.md`.

## Verdict

The replay gate passed on a real control, on a real rented run, for the first time on record.
The run itself closed as FAILED at the `verify` step, on the process census, and its `steps[]`
carries no `verify` mark. The census hit is attributable to another session's Lean language
server and to nothing else. **The completion criterion is met, on the owner's acceptance of this
run as witnessed** (cycle-5 ruling, 2026-12-12T22:09:06Z): the gate's exit 0 and the clean pin
gate come from the run's own `verify` step, and the PID-attributed census and the execve census
below answer for the process census that step failed on. That is ground 2 of "Which evidence
meets the criterion", where it is set out.

The ruling accepts the evidence. It does not rewrite what the transport reported: the run record
still closes FAILED at `verify`, its `steps[]` still ends `unstage`, `destroy`, and no mark was
added to it by hand or otherwise.

**Why no `verify` mark exists, so that its absence is never read as a refused replay**: the mark
is the last statement of the `verify` arm and is written only when every check in the arm has
passed; here the replay gate and the pin gate passed, and the arm stopped at the machine-wide
`pgrep -x lean`, which matched another session's language server. A refused replay leaves a
non-zero gate exit and a `verify-gate-failure` evidence label; this run has a gate exit of 0 and
no such label in its `evidence[]`.

| Part of the `verify` step | Result | Source |
|---|---|---|
| Replay gate, `lake build --no-build -o <scratch> --package LogosAgentSystems ControlsReach` | exit 0; `ℹ [1312/1313] Replayed LogosAgentSystems.SF1.Controls.Reach`; `All targets up-to-date (1313 jobs).`; `[PASS] verify: replay gate clean` | transport output, `verify-gate.out` |
| Pin gate, `scripts/check-pins.sh` | `check-pins: every pin agrees`; `[PASS] verify: check-pins.sh clean after the local replay gate` | transport output, `verify-pins.log` |
| Corroborating build | exit 0; `Build completed successfully (1313 jobs).` | `verify-realbuild.log` |
| Process census, `pgrep -x lean` / `pgrep -x cvc5`, machine-wide | **one sample named `lean`**; `[FAIL] verify: process census observed a LOCAL SOLVER ...: lean` | transport output, `verify-census-hits` |

## The run

- Run record: `~/.local/state/solver-offload/runs/t826-witness-reach-1797109054/run.json`
- Invocation: this repository's deployed `.claude/scripts/solver-offload-run.sh` (every
  `solver-offload-*.sh` script and library byte-identical to the source store) with
  `--repo /home/benjamin/Projects/Sapience/sapience-hackathon --package LogosAgentSystems
  --target ControlsReach`. Not a dry run.
- Consuming checkout: branch `intensional`, `HEAD` `7f208c0`, working tree clean before and after.
  `lakefile.toml` carries `platformIndependent = true` on `ControlsReach` (roots and globs
  `LogosAgentSystems.SF1.Controls.Reach`).
- Shape: hetzner `ccx43`/`hel1`, booted from fingerprint-matching snapshot `467988095`
  (`fp:v1:de0d3d32b84f208fd7e0237edc07c80cc3d29be1348ffdcda81c3337193b78e0`). Server `180304252`,
  destroyed by the run; a provider query after the run closed showed 0 servers on the account.
- Steps: `opened` 20:57:34Z, `preflight` 20:57:37Z, `provision` 20:58:19Z, `sync` 20:58:35Z,
  `build` 21:46:33Z, `stage` 21:46:44Z, `return` 21:46:51Z, `unstage` 21:46:54Z, `destroy`
  21:51:24Z. No `verify`.
- Cost, as the ledger recorded it at close: **0.4431 USD** (`cost_basis` `billed-hours`, 1 billed
  hour at 0.4431/h, price read 2026-12-09, not stale). Wall 3230 s. The remote build of the
  target module took 2773 s (`Built LogosAgentSystems.SF1.Controls.Reach (2773s)`). The campaign
  check admitted the rental at 0 spent across 0 other records for this caller.
- Nothing was solved locally: see the census sections below.

## Why the gate's pass is owed to the transported artifacts

- **Control, 20:56Z, one minute before launch.** The same gate form in the same checkout exited
  3: `✖ [1312/1313] Building LogosAgentSystems.SF1.Controls.Reach`, `error: target is
  out-of-date and needs to be rebuilt`, classified `refused-replay` (the dependency closure was
  fully built; the target itself was the only failure). The locally stored trace read `depHash`
  `1d8fc34e1a2c893e`, a local build from before the flag, with three `import dynlibs` members;
  the local recompute read `2d29b0f688fbcfc6` with `import dynlibs` at `00000000000006bb`.
- **Remote key.** The remote build's own trace for the module
  (`evidence/remote-build-probe/remote-evidence/traces-by-path/lib/lean/LogosAgentSystems/SF1/Controls/Reach.trace`)
  reads `depHash` `2d29b0f688fbcfc6`, `import dynlibs` `00000000000006bb`. The two machines agree
  on the key, as the fold predicted.
- **What travelled.** The returned `outputs.jsonl` maps `2d29b0f688fbcfc6` to
  `8665757a74b7bb40.ltar` (4.7 MB) and `ef3e3ed55dcdc35c` to `56a9d343d2f93b3b.ltar`, and passed
  the content-identity guard on arrival.
- **After.** The locally stored trace reads `2d29b0f688fbcfc6`. `Reach.trace` was rewritten at
  21:50:55Z and `Reach.olean` restored at 21:50:56Z, inside the window of the verify step's
  regeneration clause: the consuming repository's `check-controls.sh --dry-run` asks
  `lake build --no-build` per control, and its log (`verify-controls-regen.log`, closed
  21:51:07.03Z) reads `check-controls:   ControlsReach: up to date`. The gate proper wrote its
  output at 21:51:07.83Z and exited 0. So the transported artifact was first accepted by that
  script's own query and then by the gate; both are `--no-build` queries, which run no job.

## The census hit, attributed

The transport's census names a process and nothing else. A sampler written for this dispatch
ran beside the transport for the whole run (1 s interval, PIDs recorded, first sighting of each
PID recorded with parent, start time, working directory and command line).

- 2684 samples, 20:57:34Z to 21:51:23Z. `cvc5` appears in none.
- From `unstage` (21:46:54Z) to the end, all 238 samples read `lean=[3656852,4171582]`.
  - `4171582`: `lean --server`, started 2026-12-12 00:41:47 local, parent `lake serve` `4171513`,
    under `lean-lsp-mcp`, under a separate Claude Code session in
    `/home/benjamin/Projects/Sapience/hackathon-frontend`.
  - `3656852`: `lean --worker ... hackathon-frontend/_mcp_serial_0.lean`, started 08:03:45 local,
    parent `4171582`.
  Both predate the run by hours and were alive before launch. They were not touched.
- Five further `lean` PIDs appear earlier, each for 1-3 samples, at 21:13:56-21:14:19Z and
  21:26:05-21:26:17Z, all with working directory `hackathon-frontend` (that session's own probe
  files). All were gone 20 minutes before `unstage`.
- Limits: the sampler is 1 s-granular like the census it stands beside, and its 21:51:09Z sample
  is missing (loop overhead). It attributes what the census saw; it cannot exclude a process
  shorter than its interval.

## An exact census of the same build, repeated at zero cost

At 21:52:55-21:53:04Z, under the same cache lock the `verify` step holds, with nothing rented:

- The gate form again: exit 0, output byte-identical to the transport's own `verify-gate.out`
  (sha256 `083b32fe43ecd2ea150e589df9b27cfa026c539a0d96a3a128a27ac91ac1393a` for both).
- The corroborating build again, under `strace -f -e trace=execve`: exit 0, `Build completed
  successfully (1313 jobs).` Every successful `execve` in its process tree: `bash` 1, `tr` 1,
  `elan` 1, `lake` 1, `git` 36. **No `lean`, no `cvc5`.**
- Two counts come out of `post/execve.log`, and they differ for a reason, not because one is
  wrong. Tallying the basename of every `execve(` line
  (`grep 'execve(' | grep -o 'execve("[^"]*"' | awk -F/ '{print $NF}' | sort | uniq -c`) gives
  436 ATTEMPTS: `git` 432, and `bash`, `tr`, `elan`, `lake` 1 each. Putting `grep -v ENOENT`
  after the first `grep` gives the 40 that SUCCEEDED: `git` 36 and the same four at 1 each. The
  other 396 are `ENOENT` PATH probes, all for `git`. `lean` and `cvc5` are in neither tally.

This is this dispatch's own measurement, not the transport's `verify` step, and it is a repeat
100 s after the run closed, not the run's own corroborating build.

## Which evidence meets the criterion

The plan admits the claim on either of two grounds. The Verdict's claim rests on the second, as
the owner accepted it. This section is that claim's ground, not a second claim.

1. **A `verify` mark from the rented run.** Not earned. The mark is written only as the last
   statement of a fully passing `verify` arm, and the census failed the arm. Nor could this run
   have earned it, whatever the replay did. In `solver-offload-run.sh` the statement
   `runstate_mark "$RUN_ID" "verify"` (line 979) sits after the census check and its `break`
   (lines 973-975), so the mark is a conjunction: the replay gate AND the pin gate AND the
   corroborating build's exit status AND a census with no hit. The census's `pgrep -x lean`
   (line 956) matches by process name across the whole machine, and PIDs `4171582` and `3656852`
   were alive from hours before launch until after the run closed. The census conjunct was
   false for the whole of this run, independent of the build it stood beside.
2. **A local gate exit 0 against a payload the record shows was built under the flag.** Met, and
   accepted by the owner as satisfying the criterion. Element by element:
   - *`lake build --no-build` exits 0 with the replay marker*: the run's own `verify` step,
     `verify-gate.out`: exit 0, `Replayed LogosAgentSystems.SF1.Controls.Reach`, `All targets
     up-to-date (1313 jobs).` The same gate form exited 3 one minute before launch.
   - *Against transported artifacts built under the flag*: the remote trace carries the flagged
     key (`2d29b0f688fbcfc6`, `import dynlibs` nil), the payload was built from `7f208c0`, where
     the flag is committed, and the gate's and the corroborating build's mappings both read
     `2d29b0f688fbcfc6` -> `8665757a74b7bb40.ltar` (the two files are byte-identical).
   - *Pin gate*: clean in the run's own `verify` step (`verify-pins.log`).
   - *No re-solve in a process census*: NOT shown by the transport's own census, which reported
     `lean`. Shown instead by the attribution of that hit to two PIDs of another session's
     language server, by `cvc5` appearing in none of 2684 samples, and by the execve census of a
     repeat of the corroborating build (40 successful execs, no `lean`, no `cvc5`).

Accepting ground 2 means accepting dispatch 6's own attribution of the census hit in place of
the transport's verdict on it, within the limits that attribution states: the sampler is
1 s-granular, and the execve census is of a repeat 100 s after the run closed, not of the run's
own corroborating build. That is the thing the ruling accepts, and it is named here rather than
folded into the word "witnessed".

Against the recorded obligations: cycle 3's ("a non-dry-run run record whose steps[] carries
verify") is not discharged as worded and is not claimed to be. Cycle 5's (the criterion "settled
on a named ground: either the owner's acceptance of the gate exit 0, clean pin gate and
attributed census of run t826-witness-reach-1797109054 as recorded in records/replay-witness.md,
or a non-dry-run run record whose steps[] carries verify") is discharged on its first
alternative.

Nothing is outstanding. No further run is authorized, and none is needed.

## The census-scoping defect, carried by its own task

Named here and fixed nowhere in this task: no script, test or document was changed for it.

- Where: `agent-system/extensions/solver/scripts/solver-offload-run.sh`, the `verify` arm's
  corroborating-build loop (lines 953-962). The loop holds the build's pid in `$_build_pid` and
  uses it for liveness only; the sample itself is a bare `pgrep -x "$_proc"` (line 956).
- Effect: on a machine with any Lean language server alive, every run fails `verify` after a
  passing gate, as this one did.
- Sibling gap in the same arm: a passing `verify` preserves none of its own outputs into the run
  record, only the mark, and the census-hit branch preserves nothing either. This run's
  `verify-*` files are in its record because dispatch 6 copied them there.
- Follow-up: task 832 (`offload_verify_census_scope_to_build_tree`), created at dispatch 9. It
  scopes the census to descendants of `$_build_pid`, adds two tests that rent nothing (a foreign
  `lean` must not register a hit; a genuine build descendant must), and preserves the gate
  output, pin log and census result on success as well.

## What the historical record does not show

Re-read from the run records, so that none of it is taken for evidence about replay later:

- `task808-run1`, `task808-run2` and `task808-run3c` each have `steps[]` ending `unstage`,
  `destroy`, and a preserved `verify-gate.out` whose last job tag is `[702/1308]`, `[701/1142]`
  and `[703/1308]` with seven `no such file or directory` lines naming `libcvc5.a`,
  `libcvc5parser.a`, `libcadical.a`, `libgmp.a`, `libgmpxx.a`, `libpicpoly.a` and
  `libpicpolyxx.a`. Their `target_repo` is `/tmp/claude-1000/s/603830884813/scratchpad/sf1-pinned`,
  which no longer exists. The gate died in the cvc5 package's own native libraries, hundreds of
  jobs short of the target: an unevaluated gate (`dependency-closure-not-built`), not a refused
  replay, and silent about the returned artifacts.
- `t39-dryrun-1797096615` carries `build`, `stage`, `return`, `unstage` and `verify` all at
  17:31:22Z. It is a `--dry-run` record and ran no gate.
- `task808-run3c`'s returned archives are byte-identical to this run's (sha256 in
  `records/local-gate-preflight.md`). The payload that could not be evaluated then is the
  payload that replayed now; what changed is the key it is filed under.

## The consuming repository's deployed transport

Read at 21:57Z: its deployed `solver-offload-remote-probe.sh` (201 lines),
`solver-offload-toolchain-lib.sh` (586 lines) and `solver-offload-run.sh` are byte-identical to
this source store's. The prior round measured 126 and 228 lines there; that tree was regenerated
at 21:15:48Z by another session. Nothing was changed there by this task. The witness run was
launched from this repository's transport either way.

## What this does not establish

- No run record carries `verify` for a real consuming-repository run. `steps[]` here ends
  `unstage`, `destroy`.
- The transport's census was not clean. On this machine it cannot be while any Lean language
  server is running: `pgrep -x lean` matches it.
- The owner's acceptance covers this run's evidence and nothing wider. It does not make the
  transport's census clean, and it is no precedent for reading a later FAILED `verify` as a
  pass: a later run on this machine fails the same way until the census is scoped (task 832).
- Nothing here bears on the soundness assertion `platformIndependent = true` makes. The gate
  passing shows the keys agree and the artifacts are accepted; it does not show a control's
  olean is independent of the solver binary that elaborated it. The pin gate narrows that to
  "the pinned binary on both sides" (clean on both: remote `pins.log`, local `verify-pins.log`).
- One control, one module. `ControlsGenerated` was not run.

## Side effects in the consuming checkout

None tracked (tree clean). Untracked or ignored: the two unstaged artifacts in the toolchain's
shared Lake cache; the restored `Reach` build products and trace under `.lake/build`; the
variants `scripts/check-controls.sh --dry-run` rewrites under the ignored `Controls/Generated/`.

## Evidence

Preserved into the run record with `runstate_preserve_evidence` after the run closed (the
transport preserves nothing on this branch; the scratch directory is volatile):

- `evidence/remote-build-probe/remote-evidence/`: written by the run. Remote build log, traces,
  `pins.log`, dynlib digests.
- `evidence/verify-step-outputs-census-hit/`: the step's own files, copied unmodified.
  `verify-gate.out`, `verify-gate-mappings.jsonl`, `verify-pins.log`, `verify-realbuild.log`,
  `verify-census-hits`, `verify-controls-regen.log`, `staging/`, and `transport.log` (the run's
  complete output; sha256 `992d7a46043ac8c44a887027a661d35dbfd0849af933887062e10df7ea13a9e4`).
- `evidence/witness-dispatch-census/`: this dispatch's own. `sampler.log`, `sampler-pids.log`,
  `pre-gate.out`, `pre-pins.log`, `post/gate.out`, `post/realbuild.out`, `post/execve.log`
  (sha256 `14084d1a54a425a1dd3a482e50ec0e87d46bf1564bce3a89f6e1c34bbe36d7f7`), and the wrapper
  that launched the run.

Those two labels were appended to the closed record's `evidence[]`; `steps[]`, `closed_at` and
the cost fields are as the run wrote them.
