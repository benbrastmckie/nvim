# The Real Proof: a Control Built Remotely, Landed, and Replayed

Account state re-checked immediately before this run: zero servers, one snapshot (this task's
own, `467144359` from Phase 5, fingerprint `fp:ad2a396c4ed1a04014dae3cc37bf6ff9601291f2d3320d4d715d73cac5cb95e7`),
zero dedicated vCPU in use -- full headroom confirmed for a real `ccx43`.

Control chosen: `ControlsExpect`, the target the prior art's own offload cost exercise
(`docs/offload.md` in the target repository) used for the identical purpose -- small enough to
measure twice, real enough to exercise the full transport.

## BEFORE: a cold local build

The local repository's build artifacts for `LogosAgentSystems.SF1.Controls.Expect` were removed
(`.lake/build/lib/lean/.../Expect.*`, `.lake/build/ir/.../Expect.*`), then rebuilt:

```
$ elan run leanprover/lean4:v4.35.0 lake build ControlsExpect
✔ [2/3] Built LogosAgentSystems.SF1.Controls.Expect (513ms)
Build completed successfully (3 jobs).
```
Wall time: **1.28 s**. Lake's own verb is `Built` -- genuine elaboration, not a cache hit.

The local artifacts were removed a second time immediately afterward, so the real offload run
below starts from the same cold state.

## THE REAL RUN

`solver-offload-run.sh --repo ~/Projects/Sapience/sapience-hackathon --package
LogosAgentSystems --target ControlsExpect --server-type ccx43 --location hel1 --ssh-key hamsa
--run-id real-proof-3`, against the real account. Full step trace (quoted verbatim):

```
=== step: preflight (run real-proof-3) ===
[PASS] toolchain_assert_staging_support: resolved Lake (Lake version 5.0.0-src+eb6cafb (Lean version 4.35.0)) exposes stage and unstage
[PASS] hcloud CLI on PATH (/home/benjamin/.nix-profile/bin/hcloud)
[PASS] HCLOUD_TOKEN resolvable (secret file or environment)
[PASS] provider answers (server list)
[PASS] provider answers (location list)
=== step: provision (run real-proof-3) ===
[INFO] provision: using fingerprint-matching snapshot 467144359 (fp:ad2a396c4ed1a04014dae3cc37bf6ff9601291f2d3320d4d715d73cac5cb95e7)
=== step: sync (run real-proof-3) ===
=== step: build (run real-proof-3) ===
=== step: stage (run real-proof-3) ===
=== step: return (run real-proof-3) ===
=== step: unstage (run real-proof-3) ===
=== step: destroy (run real-proof-3) ===
Waiting for delete_server (server: 179865625) ...
Waiting for delete_server (server: 179865625) ... done
Server 179865625 deleted
[DESTROYED] server 179865625 (run real-proof-3)
```

Every one of the 8 steps completed with no `[FAIL]` line. The guard's own pass/fail is implicit
in this: the `stage` and `return` steps' command chains include `&&`-sequenced guard calls that
abort the run on a `[FAIL]` message naming which side refused -- neither fired, so both sides'
guard checks passed (the remote side's `guard_check_staging_dir`, the local side's
`guard_check_verified_marker` added this phase after a real incident -- see Key Decisions below).

This run needed TWO real prerequisite fixes, found live against this same real attempt (both
already recorded via `issue-record.sh`, classes "provider CLI particular" and "premise
refuted"): the warm snapshot's baked-in `/root/offload-repo` needed removing before a fresh
clone, and `jq` (required by the guard, never added to the Phase 5 bootstrap package list) is
now installed idempotently in the `sync` step. A third, more serious correction -- the local-side
guard mechanism itself cannot verify package ownership for brand-new content, only content
identity against the remote's already-passed verdict -- is also recorded there and in
`lib/solver-offload-guard-lib.sh`'s own header.

## Confirming the staged set contains ONLY root-package outputs

The landed staging directory, inspected directly (not merely trusted from the guard's own
verdict):

```
$ cat staging/outputs.jsonl
"2026-03-17"
["84b13a50090578c7","f1f0172143ba538c.ltar"]
```

Exactly one record. The referenced artifact, inspected for its own embedded module-path strings
(a crude but reliable `tr -c '[:print:]' '\n' | grep` extraction over the `.ltar`'s binary
content, independent of the guard's own bookkeeping-based check):

```
$ tr -c '[:print:]' '\n' < f1f0172143ba538c.ltar | grep -E '^[A-Za-z0-9_.+-]+\.[A-Za-z0-9.]+$' | sort -u
Expect.c
Expect.ilean
Expect.ir
Expect.ir.sig
Expect.olean
Expect.olean.private
Expect.olean.server
Expect.trace
```

Every embedded filename is `Expect.*` -- the control module itself. No `.so`, `.a`, `.zip`, or
any other dependency-native-artifact-shaped name anywhere in the staged set. The marker file
`outputs.jsonl.guard-verified` is present and its stamped sha256
(`35cf561153f7864b13c7e5cbf5aa705a584dffd81a300820e3e063def455e641`) matches the transferred
`outputs.jsonl`'s own current hash, confirmed independently during this inspection.

## AFTER: the local build replays, it does not re-solve

```
$ elan run leanprover/lean4:v4.35.0 lake build ControlsExpect
✔ [2/3] Unpacked LogosAgentSystems.SF1.Controls.Expect
Build completed successfully (3 jobs).
```
Wall time: **0.89 s**. Lake's own verb is `Unpacked` -- this is Lake's own terminology for
restoring from the artifact cache, not `Built`. This is the direct, qualitative proof the task
asks for: the control replayed the recorded output rather than re-solving, evidenced from the
build's own output, not inferred from timing alone. The AFTER time is also materially below the
BEFORE time (0.89 s vs 1.28 s), though for a control this small the timing delta is secondary
evidence next to the `Unpacked`-vs-`Built` distinction.

## Disposal

`provider_list_owned` (via a direct `hcloud server list`) reported zero resources account-wide
immediately after this run closed, confirming the server (`179865625`) was destroyed by the run
script's own `destroy` step with no manual intervention.

## Measured Figures

See `records/offload-timings.tsv` for the full table (control name, target, before/after wall
times, staging set size and module count, server id/type/location, total rented minutes).
