# Local Gate Pre-Flight: the consuming checkout before and after the witness run

**Recorded**: 2026-12-12T22:00Z, dispatch 6. Checkout:
`/home/benjamin/Projects/Sapience/sapience-hackathon`.

This phase's pre-unstage half was measured before anything was launched. Its unstage half was
not run as planned: the plan revision that introduced it (`.plan-revised.json`, `revised_at`
1797109283 = 21:01:23Z) landed three minutes after the authorized witness run had left
`preflight` (20:57:37Z), so the payload that reached this checkout first was the run's own,
built under the flag, not `task808-run3c`'s. The items that could no longer be run are closed as
reasoned exclusions in the plan.

## Pre-state, read 20:53-20:56Z

| Item | Value |
|---|---|
| `git rev-parse HEAD` | `7f208c0` (branch `intensional`) |
| `git status --porcelain` | empty |
| `platformIndependent = true` lines in `lakefile.toml` | 9 |
| `lean-toolchain` | `leanprover/lean4:v4.35.0` |
| `du -sh .lake` | 12G (read 21:57Z, after the run; not read before it) |
| Staging support | `toolchain_assert_staging_support`: PASS, Lake 5.0.0-src+eb6cafb exposes `stage` and `unstage` |
| Lean/cvc5 processes on the machine | two `lean` PIDs of another session's language server (see `replay-witness.md`); no `cvc5` |

## The gate before any unstage, 20:56Z

Command, quoted from the invocation (run through `toolchain_lake_cached`, which exports
`LAKE_ARTIFACT_CACHE=true` and `LAKE_RESTORE_ARTIFACTS=true`):

    lake build --no-build -o <scratch>/pre-gate-mappings.jsonl --package LogosAgentSystems ControlsReach

- Exit code 3.
- Output tail: `✖ [1312/1313] Building LogosAgentSystems.SF1.Controls.Reach`, `error: target is
  out-of-date and needs to be rebuilt`, `Some required targets logged failures:`,
  `- LogosAgentSystems.SF1.Controls.Reach`.
- `toolchain_gate_failure_class`: `refused-replay`. No native-library miss; the dependency
  closure is built.
- Stored trace `depHash` `1d8fc34e1a2c893e` (three `import dynlibs` members: `libsmt_Smt.so`
  `c8f8de6e29e5bc92`, `libcvc5_cvc5.so` `26547c7ed1e8e936`, `libauto_Auto.so`
  `1fba1ebee78d0403`). Local recompute (`Reach.trace.nobuild`) `2d29b0f688fbcfc6`, `import
  dynlibs` `00000000000006bb`.
- `scripts/check-pins.sh`: exit 0, `check-pins: every pin agrees`.
- Output preserved: run record `t826-witness-reach-1797109054`,
  `evidence/witness-dispatch-census/pre-gate.out` and `pre-pins.log`.

## What was unstaged instead, and the gate after it

- Unstaged at 21:46:51-21:46:54Z by the transport's own locked `unstage` step: the witness run's
  returned staging directory, `outputs.jsonl` mapping `2d29b0f688fbcfc6` and `ef3e3ed55dcdc35c`.
- The gate in the same form afterwards: exit 0 both times it was run (the transport's `verify` step at
  21:51:07Z, and a repeat by this dispatch at 21:52:55Z with byte-identical output).
  Classification: **gate exit 0, against a payload built under the flag.** No diagnostic ran,
  because there was no refusal to diagnose.

## One thing the two payloads show together

`task808-run3c`'s preserved staging directory (built 2026-12-11, before the flag) and the witness
run's (built 2026-12-12, under the flag, on a different rented machine) carry byte-identical
archives:

| Archive | sha256, both runs |
|---|---|
| `8665757a74b7bb40.ltar` (4710252 bytes) | `e1de1e083fd891731b83b443e26a1b8537b6aa6d6cab1f517a3a5fa9ee6d01cd` |
| `56a9d343d2f93b3b.ltar` (78269 bytes) | `5e9796a12a8027ccc8761b9e110ab4134c62a50697f3c303db181311727567a1` |

Only the key each `outputs.jsonl` files the first archive under differs: `f06271cf338d8065`
without the flag, `2d29b0f688fbcfc6` with it. The payload was the same both times; the key was
the whole difference.

## Go/no-go

Moot: the rental this sentence was to gate had already been launched on the owner's
authorization when the revised plan landed, and its gate passed.

## Exit state

`git status --porcelain` empty at 21:57Z, `HEAD` `7f208c0`. One new run directory exists under
`~/.local/state/solver-offload/runs/`, the authorized run's; this phase's own steps created none.
The checkout's deployed `.claude/` tree was regenerated at 21:15:48Z by another session, during
the run; it is ignored by git there and the run read nothing from it.
