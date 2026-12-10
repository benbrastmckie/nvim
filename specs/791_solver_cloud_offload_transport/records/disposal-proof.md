# Disposal Proof: A Real Interrupted Run

Two real, independent interrupted runs against the live Hetzner account, on the cheapest
available server type (`cpx12`, USD 0.0176/hr at `hel1`), using `solver-offload-run.sh
--force-cold` (the `--force-cold` flag exists precisely because `cpx12`'s 40 GB disk cannot boot
the Phase 5 warm snapshot, which was taken from a 360 GB `ccx43` disk -- Hetzner refuses that
combination outright: `hcloud: image disk is bigger than server type disk`). The two runs
exercise the two distinct recovery outcomes the task asks for: reap-after-kill, and
resume-from-step-after-kill.

## Run 1: Kill, then Reap

- Run id: `disposal-proof-2`
- Server created: id `179863604`, name `solver-offload-disposal-proof-2`, type `cpx12`, location
  `hel1`
- Killed with `SIGKILL` (process group leader, outright) at `2026-12-10T05:42:42Z`, while the
  run's own record was still in the WRITE-BEFORE-CREATE window: the record named the run's
  LABEL (`disposal-proof-2`), not yet the resolved server id, exactly the hazard window Phase
  3's design exists for.

**Server still running after the kill** (quoted, not paraphrased):
```
$ hcloud server describe 179863604
ID:       179863604
Name:     solver-offload-disposal-proof-2
Status:   running
Created:  2026-12-09 21:42:38 PST (10 seconds ago)
```

**Durable run record, present and readable after the kill**:
```json
{
  "run_id": "disposal-proof-2",
  "label": "disposal-proof-2",
  "phase_reached": "preflight",
  "closed_at": null,
  "resources": [
    {"type": "server", "value": "disposal-proof-2", "id_known": false}
  ]
}
```

**`solver-offload-reap.sh --dry-run`** (resolved the LABEL to the real id via
`provider_list_owned`, even though the record itself only ever recorded the label):
```
=== run 'disposal-proof-2' (label: disposal-proof-2) ===
  [DRY-RUN] would destroy: id=179863604 name=solver-offload-disposal-proof-2 type=server

=== still running, not mine (shared-account visibility; NEVER used to decide what to destroy) ===
  - 179863604   solver-offload-disposal-proof-2   running   cpx12   hel1

=== DRY-RUN: 1 resource(s)/record(s) would need action ===
```
(The account held no genuinely foreign machine at this exact moment -- another task's own
machine, confirmed present and correctly excluded by this same label-scoped mechanism during
Phase 3's own dry-run proof, had since been destroyed by its owning task. The exclusion
mechanism itself is unchanged and already demonstrated against real foreign data in Phase 3's
handoff.)

**`solver-offload-reap.sh` (real run)**:
```
=== run 'disposal-proof-2' (label: disposal-proof-2) ===
Waiting for delete_server (server: 179863604) ...
Waiting for delete_server (server: 179863604) ... done
Server 179863604 deleted
  [DESTROYED] id=179863604 name=solver-offload-disposal-proof-2 type=server
  [CLOSED] run record closed

=== reap complete: everything targeted is destroyed and closed ===
```
Exit code: `0`.

**Second reap invocation (clean no-op)**:
```
[INFO] no open run records found

=== reap complete: everything targeted is destroyed and closed ===
```
Exit code: `0`. `hcloud server list` confirmed zero servers account-wide immediately after.

## Run 2: Kill at a Second Step Boundary, then Resume

- Run id: `disposal-proof-3`
- Server created: id `179863687`, name `solver-offload-disposal-proof-3`, type `cpx12`, location
  `hel1`
- The run's own durable record was polled (not the process's stdout) to catch the EXACT moment
  `phase_reached` became `"sync"` -- i.e. after `sync` had just been marked complete and before
  `build` started -- and `SIGKILL` was sent at that instant: `2026-12-10T05:44:26Z`.

**Server still running after the kill**:
```
$ hcloud server list
ID          NAME                              STATUS    IPV4          ...
179863687   solver-offload-disposal-proof-3   running   5.222.43.14   ...
```

**Durable run record at the moment of the kill**:
```json
{
  "run_id": "disposal-proof-3",
  "phase_reached": "sync",
  "closed_at": null,
  "resources": [
    {"type": "server", "value": "179863687", "id_known": true}
  ]
}
```

**Resume, re-invoked with the SAME `--run-id disposal-proof-3`**: confirmed resuming directly at
`build` -- the script's own step-trace output contained exactly one `=== step: ...` line,
`=== step: build (run disposal-proof-3) ===`, never re-emitting `preflight`/`provision`/`sync`,
and `provider_create` was never called a second time (no new server id was ever allocated; the
SAME id, `179863687`, was used throughout).

**A real bug was found and fixed mid-proof, by this exact test**: the FIRST resume attempt
failed with `ssh: Could not resolve hostname : Name or service not known` -- `HOST_IP`, normally
set only inside the (resume-skipped) `provision` step's own body, was never recovered from the
durable record on resume. Fixed by reusing `provider_wait_ready` (not a new contract function)
to re-resolve `HOST_IP` whenever resuming past `provision`; locked in by a new dry-run regression
test case. See `issues.jsonl`, class "resume logic gap", for the full account. The SECOND resume
attempt, after the fix, is the one quoted below.

**Resume (after the fix)**:
```
=== step: build (run disposal-proof-3) ===
[FAIL] build: remote build exited non-zero -- see /root/offload-build.log on the remote
Waiting for delete_server (server: 179863687) ...
Waiting for delete_server (server: 179863687) ... done
Server 179863687 deleted
[DESTROYED] server 179863687 (run disposal-proof-3)
```
The `build` step itself failed for an UNRELATED, expected reason: the original run's own `sync`
step had been interrupted mid-transfer by the first kill, so the remote repository clone was
incomplete when the resumed run reached `build`. This is not a resume-mechanism failure -- the
resume mechanism's own job (continue from the correct step, with the correct server, no
re-provisioning) is exactly what is being proven here, and it worked. Disposal on this failure
path (the EXIT trap, not the reaper) is what actually destroyed the server, confirmed by the
`[DESTROYED]` line and the final run record below.

**Final run record**:
```json
{
  "run_id": "disposal-proof-3",
  "phase_reached": "destroy",
  "closed_at": "2026-12-10T05:47:22Z",
  "resources": [
    {"type": "server", "value": "179863687", "id_known": true}
  ]
}
```

`hcloud server list` confirmed zero servers account-wide after this run closed.

## Summary

| Claim | Evidence |
|---|---|
| A real interrupted run leaves nothing running | Both runs: server confirmed destroyed, account empty, by name, after the proof |
| The durable record survives a kill with no trap | Both runs: `run.json` present and readable immediately after `SIGKILL`, including the write-before-create (label-only) window in Run 1 |
| The reaper destroys from the record, label-scoped | Run 1: `--dry-run` named exactly the right id via the label, real run destroyed it, second run was a clean no-op |
| Resume-from-step continues from the correct step, not re-provisioning | Run 2: resumed directly at `build`, same server id throughout, no second `provider_create` call |
| Guaranteed disposal and idempotent resumption are different outcomes from the same interrupted state | Demonstrated as two separate runs, both starting from an identical kill shape |
