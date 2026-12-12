# Cloud Offload Transport

Sends a Lake target to a rented machine, builds it there, and brings the root package's build
outputs home into the local Lake cache. The unit of offload is a Lake target: cvc5 is linked
into the Lean process, so no separate solver process exists to intercept at the query level.

**Who decides to use this transport, and under what authorization**: see
`offload-authorization.md` for the standing ceiling, the per-invocation `--offload-ceiling`
override, and the authorization ladder; `no-offload-command-decision.md` for why that ladder is
reached implicitly by the agent already doing the solving rather than through a dedicated
command.

## The Adapter Seam

`lib/solver-offload-provider.sh` is the provider-agnostic dispatcher: it resolves
`SOLVER_OFFLOAD_PROVIDER` (default read from a config file), sources
`lib/solver-offload-provider-<name>.sh`, and asserts the adapter defines all fourteen contract
functions (`provider_preflight`, `provider_server_types`, `provider_locations`,
`provider_create`, `provider_create_from_snapshot`, `provider_wait_ready`,
`provider_list_owned`, `provider_destroy`, `provider_snapshot_create`, `provider_snapshot_find`,
`provider_snapshot_delete`, `provider_quota_report`, `provider_ssh_key_pubkey`,
`provider_list_all`) -- a missing function is a loud refusal naming the function and the
adapter, never a silent no-op. Exactly one file, `lib/solver-offload-provider-hetzner.sh`, is
permitted to name the provider, its CLI, or its token; a provider-name leak lint
(`tests/test-solver-offload-provider-seam.sh`) keeps this true over time. The contract grew from
eleven to fourteen functions during implementation, exactly as anticipated: a provider-agnostic
script needing a provider-specific lookup (the SSH key's public-key material; the full,
unfiltered resource inventory for shared-account visibility) gets a new contract function
rather than calling the adapter's own internal helper directly.

## The Root-Package Guard

**The mappings file has no path field.** `lake build -o <mappings> ...` records no per-output
PATH at all -- confirmed live: the real schema is a bare JSON array per line,
`[<hash>, "<cacheFile>.ltar"]`, after a schema-version string on line 1. The guard's structural
check is anchored on this hash, never on a path.

**The guard is two mechanisms, not one, because the two sides of the transport are not
symmetric.** On the REMOTE side, right after a fresh build, `$LAKE_CACHE_DIR/outputs/<pkg>/<hash>.json`
bookkeeping has just been populated for every module built -- `guard_check_mappings`/
`guard_check_staging_dir` derive package ownership from this directly: any hash not filed under
the root package's own directory is refused, naming the hash and (if found) the offending
package. On the LOCAL side, before `unstage` ever runs, this same lookup is structurally unable
to work: the local machine has, by construction, never built this run's new content, so a
bookkeeping-based check would report every legitimate new artifact as "unknown provenance" -- a
false refusal of the transport's own purpose. The local side instead verifies CONTENT IDENTITY
against the remote's already-passed verdict:
`guard_write_verified_marker` stamps a sha256 of the validated `outputs.jsonl` into the staging
directory on the remote; `guard_check_verified_marker` refuses locally unless that marker is
present and its stamped hash matches the transferred file's actual hash. This is sound because
`rsync --checksum` already guarantees transfer fidelity for every byte, including the marker.

**Fail closed on every uncertainty**: an unreadable/missing mappings file, an unparseable
record, a missing cache-bookkeeping tree, or an unknown-provenance hash. None pass by default.

## The Fingerprint

A digest over the `lean-toolchain` file's content plus the pinned revision of **every**
dependency declared in `lake-manifest.json` -- native-building or not. A changed pin for ANY
dependency, or the toolchain itself, invalidates the digest. See "Widened to the whole dependency
closure" below for the reasoning and the measurement behind covering the whole closure rather
than only the native-building subset, and for what this does and does not establish.

**The native-building set, consulted elsewhere for diagnosis but not by the digest itself, is
derived from a single static signal**: a `precompileModules := true` / `precompileModules = true`
setting, or an `extern_lib` declaration, anywhere in the dependency's own
`lakefile.lean`/`lakefile.toml` (comment-stripped, so a disabled `-- precompileModules := true`
line never counts). This is a pure function of the repository's own pinned state -- the same
`lake-manifest.json` always derives the same native-set, on any machine, in any local
build-history state. A detector based on whether a `.so` file happens to already exist on disk
does NOT have this property: a build-order side effect (one precompiled package forcing a
dependency it imports to also be built as a shared object, even though that dependency declares
no `precompileModules`/`extern_lib` of its own) can make the SAME pinned dependency set look
native-building on one machine and not on another. The static-only check correctly captures
every dependency this transport's own research named as the native-risk set: `cvc5` (FFI/native
library), `auto` (platform-specific binary download), `smt` (`precompileModules`). The accepted
gap: a dependency native-built only as a side effect of another package's own requirement, with
no static declaration of its own, is not detected.

**Widened to the whole dependency closure, not only the native-building subset.** A Lean-only dependency's own pin is now included; it was excluded under the reasoning that its
compiled output is byte-reproducible across hosts and so cannot itself be the cross-machine replay hazard. That
reasoning covers the native artifacts' own PIN changing, but not a non-native dependency's own
EXPORTED-ARTIFACT hash (`<dep>:importArts`), which is a function of OLEANS EACH MACHINE BUILT FOR
ITSELF and so co-varies with the native artifacts across the same two hosts even though the
dependency itself builds no native code (see "Beyond the native case" under Cross-Machine
Freshness). Widening the digest to every pin closes this at the fingerprint's own unchanged job
-- deciding snapshot reuse -- so a dependency-closure change of ANY kind now correctly
invalidates a stale snapshot before a cold build is spent on top of it. **Measured against the
real target repository's own git history rather than estimated**: `lake-manifest.json` has
exactly two commits in its entire history there; one of them changed a Lean-only dependency's pin
(`Veil`, the SMT-elaborated formal-methods dependency this transport's own controls are written
against, together with two of its own transitive Lean-only dependencies) without changing any
native-building dependency's pin -- precisely the gap this widening closes, demonstrated rather
than assumed uneconomic. The sample is small (two commits
total, not a filtered subset) and is reported as such rather than extrapolated into a frequency,
but it answers the question that matters: the non-native closure is not static in this
repository's real history.

**What this does not claim.** Widening the digest does not transport or pin the built native
artifacts themselves, and does not make a target's own `depHash` agree across two hosts by
construction. It stops a doomed run from being layered on top of a stale snapshot choice; it does
not make a run succeed that would otherwise fail its own replay gate. Pinning the built `.so` set
through the transport -- so both sides compute the same `libTrace` member and a replay succeeds
by construction rather than by assertion -- is the mechanism that would do that, and it is the
preferred fix shape recorded under "Beyond the native case" below; it needs a real remote host to
provision and verify a native-artifact transport path against and is not implemented here.

**Precondition, now narrower than before.** The native-set derivation above still reads each
dependency's own `.lake/packages/<dep>/lakefile.*`, which does not exist until dependencies are
resolved. The digest itself carries no such precondition: it reads only
`lake-manifest.json`'s own top-level `name`/`rev` pairs, present immediately on a fresh `git
clone` (a tracked lockfile), so it is computable on a genuinely clean, dependency-unresolved
checkout. `solver-offload-preflight.sh`'s check (h), when given `--repo`, still runs `lake env
printenv` -- confirmed live to clone every pinned dependency at its exact manifest revision, never
an upgrade -- which remains useful for the staging-subcommand assertion and for the native-set
derivation above, even though the digest itself does not need it.

**The stamp carries its own recipe version.** The widening above is not a one-time event: the
digest's own input set has already changed shape once (native-only subset -> whole dependency
closure), and every snapshot stamped under the narrower recipe became silently unmatchable the
moment it did, with nothing in the stamp itself to say why. `fingerprint_stamp`
(`lib/solver-offload-fingerprint-lib.sh`) now emits `fp:v<VERSION>:<hex>`, where `<VERSION>` is
`FINGERPRINT_RECIPE_VERSION`, bumped by exactly 1 every time `fingerprint_compute`'s own input
set changes shape again. A legacy bare `fp:<hex>` stamp (every snapshot built before this
versioning existed) parses as recipe version `unversioned`, never as a parse error. The
reuse-lookup sites that actually decide (`solver-offload-snapshot.sh --find`/`--create`) use this
to distinguish, on an exact-match miss, "the newest existing snapshot's recipe version differs
from the current one" (a rebuild is expected regardless of the repository's state) from "the
newest existing snapshot shares the current recipe version but a different hash" (the repository
itself moved) -- printed as a single, strictly non-deciding diagnostic line; it never changes
which snapshot is reused or the calling script's exit status, and stays silent when no
`fp:`-stamped snapshot exists at all.

## The Run Script

Nine resumable steps, each recorded via `runstate_mark`: `preflight -> provision -> sync ->
build -> stage -> return -> unstage -> verify -> destroy`. The `verify` step is the replay gate
(see "The replay gate" under Cross-Machine Freshness below). Re-invoking with the same `--run-id`
resumes at
the first incomplete step. `--dry-run` changes ONLY the remote-operation seam
(`_remote_exec`/`_remote_copy_to`/`_remote_copy_from`, routed to a local stand-in); it never
changes which `provider_*` functions get called, so an injected adapter failure is still
observable under dry-run.

**Transport**: `git bundle create` locally, `scp`, `git clone` on the remote -- never a plain
remote clone of the GitHub remote, since the working branch runs ahead of it. The warm
snapshot's own prior sync leaves a stale `/root/offload-repo`; the sync step removes it before
re-cloning. `jq` (required by the guard) and `unzip` (required by `cvc5`'s and `auto`'s own
download-and-extract build steps) are ensured present, idempotently, since a snapshot predating
a bootstrap fix must not need a full rebuild.

**Build**: `LAKE_ARTIFACT_CACHE=true lake build -o outputs.jsonl --package <RootPkg> <Target>`,
launched under `setsid nohup` on the remote side, polled from the local side with a bounded
waiter -- detaching on the calling side instead makes the SSH connection the build's lifeline,
and a dropped connection then takes the build down with it. `--package` is always passed
explicitly.

**Unstage**: `lake cache unstage <dir>` runs under an exclusive `flock` keyed on the resolved
toolchain's own cache directory, guarding against lean4 #16924 (non-atomic concurrent restores,
no hash check on read). `lake pack`/`lake unpack` is the stated fallback for a staging path that
cannot be used -- heavier, no per-module dedup, but moves the same outputs.

**Run record**: `lib/solver-offload-runstate-lib.sh` keeps three things on each run's own
`run.json`, and the distinction between the first two matters. `phase_reached` is
last-write-wins and answers "where did this run get to" -- all disposal and reaping need.
`steps[]` is append-only `{phase, at}` and answers "how long did each step take", which
`phase_reached` structurally cannot: it is overwritten on every mark, so a finished run would
otherwise retain exactly one timestamp and every per-step duration would be unrecoverable. A
repeated phase appends rather than replacing, so a retried step reads as the retry it was.
`evidence[]` records what `runstate_preserve_evidence` copied into the run's own durable
`evidence/<label>/` directory: a failing step's diagnostic payload is written to scratch under
`mktemp -d`, which survives the process but not a reboot, and is not where a later diagnosis
looks. Two call sites use it, each under its own label. The `verify` step calls it on refusal
(label `verify-gate-failure`) with the gate's output, its mappings file and the returned staging
tree -- the last carrying the `outputs.jsonl` whose `inputs` hash set is what names a mismatching
input. The `build` step calls it unconditionally, on success as well as on failure (label
`remote-build-probe`): the remote build's own log, the three cache-environment variables as read
back on the remote, and -- per staged module -- its own `*.trace` plus a sha256 digest of every
`import dynlibs` member that trace names (resolved from the trace itself, never a hard-coded path
list), and the machine's own CPU identity (`lscpu`, falling back to `/proc/cpuinfo`'s first
processor block plus its `flags` line, plus `nproc` and `free -h`) into `cpu-identity.txt`. This
CPU-identity capture is what lets two runs of the same declared shape ("ccx43" or similar) be
compared by the hardware the provider actually handed each run, rather than by instance-type name
alone -- the payload's only member naming anything about the physical machine underneath the
declared shape. The build-step capture exists because the refusal-only site leaves
no baseline to compare a future refusal against, and the remote host is equally reachable at both
points. Best effort by contract at every site: a copy failure never changes a step's verdict.

**Snapshot reporting, not snapshot reaping**: `solver-offload-reap.sh` destroys servers; a
snapshot is deliberately outside its remit, because a warm dependency snapshot is what makes the
next run cheap and deleting one is a decision with a real cost, never a cleanup default. This
promise is MECHANICALLY enforced, not merely a policy this script follows: `dispose_owned_by_label`
(`lib/solver-offload-dispose-lib.sh`) -- the single disposal-authority function every one of the
reaper's own per-run destroy calls routes through, see **Disposal** below -- excludes any target
of resolved type `snapshot` from the destroy set entirely, under every classification and under
dry-run alike, reporting it `[RETAINED]` instead of `[DESTROYED]`. A labeled snapshot the reaper's
per-run call surfaces can therefore never reach `provider_destroy`, structurally, regardless of
what this script does or does not do itself. What the reaper does separately owe the operator is
the figure, since a snapshot bills for storage from the moment it exists: every run of the reaper
ALSO lists each snapshot's id, size, creation time and description, in a second, independent
reporting section covering every snapshot on the account (not only this run's own labeled one),
and says plainly that reap will not remove it. That listing comes from the OPTIONAL
`provider_snapshot_list_all`, which is deliberately not one of the fourteen contract functions
above -- callers guard on `declare -F`, so an adapter that cannot enumerate snapshots stays
loadable and conformant, and the reaper reports "unreported, not absent" rather than implying
none exist. Neither section ever touches the reaper's exit code. The deliberate, single-id
deletion path for a snapshot an operator genuinely wants gone is `provider_snapshot_delete <id>`
(used by `--prune`'s printed instructions) -- the exclusion above removes snapshots only from the
automatic, label-query-driven destroy path, never from that explicit act.

**Disposal**: one shared function, `dispose_owned_by_label`
(`lib/solver-offload-dispose-lib.sh`), is the disposal AUTHORITY behind all three places this
transport tears a resource down -- `solver-offload-run.sh`'s `EXIT` trap,
`solver-offload-snapshot.sh`'s `EXIT` trap, and `solver-offload-reap.sh`'s own per-run loop.
The label-scoped `provider_list_owned` query runs UNCONDITIONALLY on every call, never gated on
whether the caller's own cached identifier is empty -- an empty or unparseable identifier (a
real failure mode: an advisory line from the provider's CLI ahead of its JSON output can
silently break `provider_create`'s id parse while the server is genuinely created) must never be
read as "nothing to destroy". The destroy target is the de-duplicated UNION of the caller's own
known identifier (when non-empty) and everything the label query returns -- the known identifier
informs the destroy, it never alone decides there is nothing to do, and the listing's own
findings are never discarded either. Each resource in that union is matched one-to-one against
the run's own recorded `resources[]` entries: a match against an already-known id is ordinary
teardown; a match against an unresolved intent entry is the understood empty-identifier recovery
case; a resource with no match at all is a genuine, unanticipated leak, reported loudly
(`[LEAK DETECTED]`, stderr) and recorded durably before the destroy attempt -- every kind is
still destroyed regardless of classification, only the reporting differs, WITH ONE TYPE-SCOPED
EXCLUSION: a target whose resolved type is `snapshot` is never passed to `provider_destroy` at
all, under any classification and under dry-run alike, reported `[RETAINED]` instead (see
**Snapshot reporting, not snapshot reaping** above) -- `id_known` bookkeeping on a snapshot's own
run-record entry still keeps its classification accurate for an operator reading that line, but
the exclusion itself is unconditional on type, not merely on classification; a caller wanting a
snapshot gone reaches for `provider_snapshot_delete <id>` instead, never this function. The
standalone `solver-offload-reap.sh` keeps its distinct role as the OUT-OF-PROCESS recovery path
for a kill that prevents any `EXIT` trap from firing at all; it is not wired to run automatically
from either of the other two scripts.

**Which runs a reap may touch**: the run-state directory is one per user, shared by every
session on the machine, so "every open record" includes records another live session is still
building under. `runstate_open` therefore stamps each record with its opener's identity
(`owner`: `SOLVER_OFFLOAD_OWNER` when set, else `CLAUDE_CODE_SESSION_ID`, else JSON `null`),
and `solver-offload-reap.sh` has three modes keyed on it:

- **No argument**: reaps only the open records whose `owner` is non-empty and equals the
  caller's own non-empty identity. An unstamped record and an identity-less caller both own
  nothing. Every other open record is listed (run id, owner or `unstamped`, `opened_at`, and the
  two reclaim routes) in a section of its own that never touches the exit code, under
  `--dry-run` or otherwise.
- **`<run_id>`**: reaps that one record, regardless of owner.
- **`--all`**: reaps every open record regardless of owner, printing each foreign record's owner
  before acting on it.

The last two are how a record whose owning session is gone gets reclaimed, and they are
unguarded on purpose. There is no staleness threshold: a healthy build leaves `run.json`
unwritten for most of an hour, so no age can tell a dead run from a live one. This is an
ownership predicate, not a lock -- nothing waits and nothing is serialized -- and it sits one
layer above disposal: it decides which RUN RECORDS a caller reaps, while which RESOURCES a run
owns is still decided by the label query alone. A resumed agent session may carry a different
session id from the one its earlier records were opened under; those records then read as not
owned, which fails safe (reported, never destroyed) and is recovered by either reclaim route.

**SSH on an ephemeral fleet**: every ssh/scp/rsync call uses `StrictHostKeyChecking=no` plus
`UserKnownHostsFile=/dev/null`, deliberately: this account's small IPv4 pool reassigns the same
address to a different server (and host key) across runs, and host-key pinning protects against
nothing here -- every target is a server this same run created and destroys within the hour.
Readiness is a real authenticated SSH command, never a bare TCP connect (sshd can accept the
port before cloud-init finishes provisioning the key).

## The Warm Image

Pays the cold dependency build once (measured: ~1000-1100 s, ~1329 Lake jobs, on a `ccx43`), and
snapshots it with the fingerprint stamped into the snapshot's own description. `provider_create`
refuses outright ("image disk is bigger than server type disk") when a server type's disk is
smaller than the snapshot's origin disk -- `solver-offload-run.sh --force-cold` skips the
snapshot-preference check entirely for a cheap-instance run that needs no pre-built dependency
tree (the disposal proof, for instance).

## Cost Model

Four pieces, read-and-annotate over this transport's existing state rather than a second
logging mechanism:

- **The price table**: `offload-pricing.json` plus its schema note
  `offload-pricing.md` -- git-tracked, public rate-card data, every figure carrying its own
  `currency`/`vat_rate`/`read_at`/`source`.
- **The cost library**: `scripts/lib/solver-offload-cost-lib.sh` -- price lookup, staleness
  check, and the billed-hour/snapshot/egress arithmetic. A lookup miss is reported as a miss,
  never resolved into a fabricated rate.
- **The ledger**: `scripts/solver-offload-ledger.sh` -- `record-cost`/`record-load` annotate an
  existing run's own `run.json` (via two additive `runstate_record_cost`/`runstate_record_load`
  helpers) with `cost_usd`/`cost_basis`/`price_read_at`/`price_stale`/`local_load_signal`; `view`
  renders every run as one row; `check-campaign` sums one caller's recorded spend against a
  cumulative ceiling (see "Cost State on Close" and "The Cumulative Ceiling" below). The
  machine-load signal is captured ONCE, at provision time, from `/proc/meminfo`'s `MemAvailable`
  -- a single snapshot explaining memory pressure at run start, never a continuous trace.
- **The estimator**: `scripts/solver-offload-estimate.sh --target <name> ...` -- prints a
  labelled RANGE, never a point figure (`ledger-spread`, `ledger-spread (same-shape, not
  same-target)`, `stated-spread`, or an explicit `cannot estimate` when no basis applies),
  flags `STALE` beside any figure derived from a stale price entry, includes the cold-start leg
  when the warm snapshot is absent or stale, always prints the snapshot-storage and egress legs
  (zero when their inputs are not given, never silently omitted), and prints a break-even
  comparison against the ledger's own locally-measured wall time for the same target -- deciding
  a verdict only when `--local-value-per-hour` is given, otherwise printing both sides and
  stating plainly that the comparison is not being decided.

### Cost State on Close

A closed run record always says what the run cost, or says that it does not know. Three record
fields carry that state: `cost_basis`, `cost_usd`, and, for an unknown, `cost_unknown_reason`.

| `cost_basis` | `cost_usd` | Meaning |
|---|---|---|
| `billed-hours` | whole billed hours, opened to closed, at the shape's hourly rate | a machine existed |
| `no-resource` | `0` | no machine ever existed for this run: a failed preflight, a create call that itself failed, a refused rental |
| `unknown` | `null` | the cost could not be determined; `cost_unknown_reason` says why |

`runstate_close` is the structural guarantee, because every closer goes through it. In the same
atomic write that sets `closed_at`, a record it is closing that carries neither a `cost_basis`
nor a numeric `cost_usd` gets `unknown` with reason `not-recorded-at-close`. It never overwrites
an existing basis or cost, and it leaves a record that was already closed exactly as it is. Each
of the four close sites -- the run script's and the snapshot script's `EXIT` traps and the
reaper's two close paths -- then calls `record-cost` best-effort, which replaces that default
with a real outcome. A missing or failing ledger call leaves the explicit unknown standing and
never changes the closer's own exit status.

"A machine existed" is decided by the record OR by the closing site's own disposal evidence,
never by the record alone. `record-cost` bills when the record holds a server entry with a
known id, or when the closer passes `--resource-destroyed` because it saw disposal destroy
something. The second arm is load-bearing: a create call that succeeds without returning a
parseable id leaves an intent-only `resources[]` entry -- disposal deliberately never resolves
it to the real id -- on a run whose machine was real, was billed, and was destroyed through the
label query. Keyed on the record alone, that run would be written down as costing nothing.

Two further reasons produce `unknown`. `price-table-miss`: a machine existed but its shape has
no price-table entry; the reason is written to the record before `record-cost` returns
non-zero, so the miss is not left on stderr alone. `server-gone-before-reap`: the reaper found
nothing for a record that names a machine. When that machine was destroyed is unknowable from
the record, and billing opened-to-reaped instead would charge a day-old orphan for a day it did
not run, so the reaper closes it as unknown and does not call `record-cost`. An operator who
knows the machine ran the whole interval resolves it with `record-cost <run_id>`.

Readers follow the same distinction. `view` shows `unknown` in the cost column with a
`COST-UNKNOWN(<reason>)` flag, and flags a zero-cost run `NO-RESOURCE`. The estimator takes a
cost sample only from a `billed-hours` record or from a record with a numeric cost and no
`cost_basis`, so an explicit zero never drags the low end of a range to nothing. A closed record
carrying neither a `cost_basis` nor a numeric cost reads as `-` in `view`, is not a cost sample,
and counts as an unknown in the cumulative check below.

### The Cumulative Ceiling

`solver-offload-ledger.sh check-campaign <run_id> <ceiling_usd>` answers one question before a
rental: would this caller's recorded spend, plus one billed hour of the run's own shape, exceed
the ceiling? The campaign is every run record whose `owner` equals the run's own `owner`, so
nothing is persisted for it and nothing waits on it. Summed over those records, excluding the
run itself and every candidate record:

- a closed `billed-hours` record, or a closed record with a numeric cost and no `cost_basis`,
  counts its `cost_usd`;
- a closed `no-resource` record counts zero;
- an OPEN record counts the billed hours elapsed since it opened, at its own shape's rate. It is
  charged, never refused on: two offloads running at once under one identity is ordinary, and
  refusing on an open sibling would serialize them.

The check refuses, naming the record, when any counted record's cost is unknown or its shape has
no price-table entry -- a sum with a hole in it is not a sum -- and refuses when the total
exceeds the ceiling. A run with no `owner` belongs to no campaign: the check says so and admits
it. Every outcome prints spent, next, and ceiling.

Both rental entry points call it before any provider create call: `solver-offload-run.sh` at the
end of its `preflight` step, and `solver-offload-snapshot.sh --create` once its `EXIT` trap is
armed. The ceiling is the policy file's `campaign_ceiling_usd`. With none readable the check is
skipped and one `[INFO]` line says so; with one readable, any failure to evaluate -- including a
missing ledger -- is a refusal, and the refused run's record closes as `no-resource`. Two
preflights that pass at the same instant can together overshoot the ceiling by one rental;
closing that would take a lock, which this transport does not have. What a refusal means for
the agent that hit it is `offload-authorization.md`'s subject, under "The Cumulative Ceiling".

### The Unit

The estimate tightens only when a load-independent unit is available. That unit is z3's
`rlimit` and cvc5's `rlimit`/`rlimit-per` where the host exposes them
(`patterns/resource-limits.md`) -- explicitly **not comparable across the two backends**, and
only loosely correlated with wall time even within one backend. It does **not** reach this
transport's own Lake-target granularity: cvc5 is linked into the Lean process (see "The unit of
offload is a Lake target" above), so no separate solver process exists to query `rlimit` from
after the fact. The only already-measured, deterministic proxy at the Lake-target granularity is
Lake's own job count (1329 jobs, reproduced exactly across two independent real cold builds of
the same dependency pins) -- stated explicitly as a **proxy, not a resource unit**. No new unit
is invented here.

## Cross-Machine Freshness: Why a Returned Solve Can Fail to Replay

A root module carried home from a rented machine is not automatically up-to-date locally, and the
reason is neither the build path nor the fidelity of the carried artifacts.

### The mechanism: a native dependency's dynlib content hash

A Lean module whose import closure crosses a `precompileModules` / `extern_lib` dependency records
an `import dynlibs` entry in its `.trace` `inputs`, carrying that shared library's **content
hash**:

```
["libs", [["import dynlibs", [[".../dep/.lake/build/lib/libdep_Dep.so", "4f7af029c97e921f"]]],
          ["package external libraries", "00000000000006bb"],
          ["module dynlibs",             "00000000000006bb"],
          ["module plugins",             "00000000000006bb"]]]
```

On the real target repository's control module
(`LogosAgentSystems/SF1/Controls/ReachEveryCommand.trace`, `depHash 9139088f476f79c2`) that input
carries exactly three entries:

| dependency library | recorded content hash |
|---|---|
| `.lake/packages/smt/.lake/build/lib/libsmt_Smt.so` | `c8f8de6e29e5bc92` |
| `.lake/packages/cvc5/.lake/build/lib/libcvc5_cvc5.so` | `26547c7ed1e8e936` |
| `.lake/packages/auto/.lake/build/lib/libauto_Auto.so` | `1fba1ebee78d0403` |

These are the same three packages the fingerprint library's native-building-set derivation names.
A control module's freshness therefore depends on the **bytes of three platform-linked shared
libraries**. An Ubuntu-built and a NixOS-built `.so` of the same pinned revision differ in bytes,
so the module is out-of-date locally however faithfully the root package itself is carried.

**Absolute build path is NOT a freshness input.** Two independent builds of the same sources at
two different absolute paths produce identical `depHash` and identical per-input hashes; the
diff between their `.trace` files is confined to the `log` array (the replayed `lean` command
line, which embeds paths) and `setup.json`'s output path. A root-package-only transplant replays
at a third, unrelated path when no native dependency is involved. The source path appears in
`inputs` as a *key*, paired with a hash that does not depend on it.

### The dynlib must be present, but its bytes are not re-read

Lake trusts the `.so.hash` sidecar rather than re-hashing the library: appending a byte to a
dependency `.so` without touching its sidecar leaves the verdict up-to-date, while the same tree
under `--rehash` ("hash all files for traces (do not trust `.hash` files)") reports out-of-date.
So on a replay the carried library is never read, let alone loaded.

It must nevertheless **exist as a file**: deleting a dependency's `.so` files while keeping
everything else reports out-of-date, naming the dependency's own `:dynlib` job. Carrying a
dependency tree with its native libraries stripped out therefore does not replay. Forging a
sidecar to make an absent or stub library look fresh would be unsound and `--rehash` would expose
it.

### The decisive 2x2

Measured on a tree built to the cross-machine failure shape -- dependency tree built
independently, root build directory wiped and then restored by a real `lake cache stage` +
`lake cache unstage`, and the dependency dynlib's `.hash` sidecar set to a different value (that
is, "the native library present locally is not the one the root was built against", which is
precisely what a NixOS/Ubuntu pair produces) -- then `lake build --no-build`:

| | `LAKE_ARTIFACT_CACHE` unset | `LAKE_ARTIFACT_CACHE=true` |
|---|---|---|
| default | **exit 3, out-of-date** | exit 0, `All targets up-to-date (11 jobs).` |
| `--old` | exit 0, `All targets up-to-date (11 jobs).` | exit 0, `All targets up-to-date (11 jobs).` |

Each knob flips the verdict on its own. `LAKE_ARTIFACT_CACHE=true` plausibly resolves the
module's outputs out of the content-addressed cache that `unstage` has just populated, instead of
recomputing the dependency-side input; `--old` is documented as "only rebuild modified modules
(ignore transitive deps)", so it plausibly drops the `import dynlibs` input from consideration.
Which mechanism each knob uses is a hypothesis; that each one flips this tree is measured.

A related property worth knowing before building a probe around this: a build performed **with**
`LAKE_ARTIFACT_CACHE=true` writes its outputs into the content-addressed cache, and a later
`--no-build` query against the **same** cache directory resolves them as up-to-date even with the
variable unset. A probe that uses one cache directory for both sides of a simulated transport
therefore measures nothing. One cache directory per side is both the correct isolation and the
faithful model.

### Decisions this settles

- **`LAKE_ARTIFACT_CACHE=true` is the instrument, at all three staging sites.** The remote
  `lake build` **and** the `lake cache stage` after it (one `export` at the head of the remote
  shell, not a `VAR=value cmd` prefix, which would scope the assignment to `lake build` alone);
  the local `lake cache unstage`; and the local replay gate with the build that follows it. The
  local sites go through `toolchain_lake_cached` in `lib/solver-offload-toolchain-lib.sh`, a named
  opt-in wrapper rather than a change to `toolchain_lake` itself, so the read-only
  `lake cache --help` and `lake env printenv` probes are unaffected.
- **`--old` is not adopted.** It flips the verdict too, but "ignore transitive deps" would also
  suppress a genuine local dependency change, and confining it to the gate alone would need the
  fingerprint as a compensating guard. The cache variable is what this transport's own
  documentation already asserts is required, so setting it is a correction rather than a new
  mechanism.
- **The staging transport is kept; no dependency tree is carried.** A `lake pack` tarball has no
  `outputs.jsonl`, so `guard_check_mappings`'s remote-side ownership derivation would have nothing
  to read and would need re-anchoring on a tarball member list -- a weaker check. The guard needs
  no change under the retained transport.
- **Carrying a dependency tree into a live `.lake` is rejected, not managed.** The rented
  machine's Ubuntu userland resolves `libc.so.6` to `/lib/x86_64-linux-gnu/libc.so.6` for both the
  Lean binary and `libcvc5_cvc5.so`; a NixOS machine resolves the same lookup through `nix-ld` to
  a `/nix/store` glibc. Neither path exists on the other machine, so unpacking the remote tree
  over a live `.lake` would place foreign-linked native libraries where a later build that
  genuinely needs cvc5 would load them. **This hazard is not disproved by the sidecar finding
  above**: on a replay the library is never read and its bytes are trusted via the sidecar, so a
  design that does carry a dependency tree faces the hazard exactly as measured. Carrying no
  dependency tree removes it rather than managing it.
- **A scratch replay root is also rejected.** It leaves the repository's own `.lake` permanently
  cold, so every ordinary local `lake build` of an offloaded target still re-solves.

### Beyond the native case: three refusal tiers, and the message that cannot tell them apart

The native dynlib mechanism above is sufficient to produce a refusal, but it is not the only
cause that does. A forensic reconstruction of a real refused replay -- a target whose import
closure crosses a Lean-only dependency one hop away, plus a sibling module inside its own root
package that it meta-imports, neither shape the native-only control below reaches -- found three
structurally distinct causes behind the identical refusal text:

1. **Tier 1, a native dependency's dynlib content hash** -- the mechanism documented above.
2. **Tier 2, a non-native dependency's own exported-artifact hash** -- a Lean-only dependency's
   `transitive imports (public)` / `:importArts` entry, or a meta-imported sibling module's
   `transitive imports (meta)` / `:importArts (meta)` entry, drifting from what the target's
   stored trace expects.
3. **Tier 3, the target module's own recorded source hash** -- no dependency involved at all: the
   target's stored trace carries a source-file hash that a fresh recompute of the identical
   on-disk bytes produces a different value for.

**Lake's own "target is out-of-date and needs to be rebuilt" message does not distinguish any of
these three.** `tests/test-solver-offload-replay-gate.sh` asserts this directly: cases (i)
(staging withheld), (v) (tier 2), and (vi) (tier 3) all produce byte-identical refusal text. A
reader facing this message alone has no way to tell a withheld-staging baseline from a non-native
dependency mismatch from the target's own stale trace -- which is why the per-input diagnostic
below exists at all.

**The verified hash basis.** Lake hashes a module's own source file fresh on every invocation
(no sidecar trust, unlike a native `.so`): `Hash.ofText str = Hash.mix Hash.nil (mk (hash
str.crlfToLf))`, with `Hash.nil = mk 1723`, reproduced independently against Lake v4.35.0's own
source and confirmed deterministic (not process-seed-randomized) across repeated runs against
both a short literal and a real, multi-kilobyte source file. Two measured negatives follow
directly: absolute build path is not a freshness input for the FULL real import closure (not
only the root-package-only case the 2x2 above already established -- confirmed against a target
whose closure includes a Lean-only dependency and a meta-imported sibling too), and mtime is
irrelevant (`touch -d 2020-01-01` and `touch -d 2030-01-01` on the same source file reproduce the
identical hash).

**Worked tier-3 example, with both hashes.** On a real refused replay, the target module's own
stored trace carried `0fb8d22ffde46adb` for its own source-file input where a fresh recompute of
byte-identical content (confirmed via `sha256sum` and `git hash-object` against the repository's
own `HEAD`) produced `47b7b2c1c8174ed5` instead, with the enclosing `depHash` reading
`1d8fc34e1a2c893e` (stored) against `a1ddd00c04e0d393` (fresh). This names the mismatching input
for a *reproduced* refusal of this shape; the original run's own specific culprit is
unrecoverable by contrast, because neither the remote's own trace nor the local pre-fix trace
that produced it survived -- a limit, stated as one, not an open question.

**Not specific to one target.** Every claim below was first measured against one control module,
but the input shape it turns on -- a dynlib-carrying native closure plus a co-varying non-native
`:importArts` entry -- is not unique to that module. A second control module, built from the same
pinned dependencies, was independently found to carry the identical dynlib set and the identical
non-native `importArts` entry. Any target whose import closure crosses the same native
dependencies is exposed the same way; this is a property of the dependency closure, not of which
module happens to be named as the offload target.

**A real cross-machine round trip's own per-key comparison, stated at the strength each row
earns.** A second, independent round trip through the deployed transport produced the
per-input comparison a single run's bare refusal message cannot: of 31 wanted artifact mappings,
exactly one key matched a returned payload.

| module | remote key | local key | payload | verdict |
|---|---|---|---|---|
| a module carrying the dynlib set | one key | a different key | one shared `.ltar` | **MEASURED -- output byte-identical on both sides; only the key differs** |
| a sibling module, same shape | one key | a different key | never materialized locally | out-of-date, no payload to compare |
| a module with NO native dependency and no `importArts` entry at all | one key | the SAME key | the shared `.ltar` | **MEASURED -- the only key that matched** |

Three claims follow, each marked at the register it earns. The distinction matters: collapsing a
by-elimination finding into a flat measurement is exactly the overclaim this account's own
strength-marking exists to prevent.

- **MEASURED.** The key divergence over byte-identical output: a direct `cmp` of the shared
  `.ltar` on both sides confirmed byte-identity, while the keys indexing into the cache differ.
  The content transport is faithful; the KEY computed from that content is not agreeing.
- **MEASURED.** Why the one match matched: the matching module's own trace carries the nil hash
  for `import dynlibs` and no non-native `importArts` entry at all -- it depends on neither a
  native artifact nor a co-varying non-native one, so it is the one input shape this mechanism
  cannot touch.
- **ESTABLISHED BY ELIMINATION, NOT BY MEASUREMENT.** That the `depHash`/`libTrace` mechanism
  documented above (a native dynlib's content hash, a per-machine-built artifact) is what is
  actually firing on a target whose closure additionally carries a non-native `importArts` entry.
  The elimination argument is exactly the contrast in the table: the one module that carries
  neither a native dynlib nor a non-native `importArts` entry is the one module that replayed.
  This is not itself a measurement of which of the two co-varying inputs is responsible.
- **NOT INDEPENDENTLY EXCLUDED.** A non-native dependency's own `:importArts` entry -- a function
  of oleans each machine built for itself, so it co-varies with the native dynlibs across the
  same two hosts, and absent from the one module that replayed for the same reason the dynlib set
  is. Confirming which of the two co-varying inputs is actually responsible would mean
  recomputing Lake's own import-artifact hash for that dependency independently of the shipped
  per-input diagnostic -- not yet done.

**The native dynlib mechanism is not excluded by a local self-consistency check.** A module's own
recorded `import dynlibs` content hashes can match the CONSUMING machine's own current `.hash`
sidecars exactly, and that comparison is nonetheless uninformative here: it is a
LOCAL-trace-against-LOCAL-sidecar check, establishing only local self-consistency, which is
structurally incapable of detecting CROSS-MACHINE divergence -- the only kind that matters for
this mechanism. The native mechanism is in scope by the elimination argument above; local
self-consistency does not bear on it either way.

**The evidence gap, named mechanically rather than left implicit.** The mechanism above is
established by elimination, not measurement, because the remote side's own build output and its
own `.so`/trace state were never captured before the remote host was destroyed: the remote
build's own output is written to a path on the remote and nothing fetches it on success, so
neither the remote's own `depHash` components nor the remote `.so` digests were ever recorded.
This is a durable-capture gap, not a durable-capture-mechanism defect -- the run-record evidence
wiring itself (`runstate_preserve_evidence`, see "Run Record" above) is present, correct, and
confirmed firing in production by a run's own `evidence[]` entry; what was missing was any
REMOTE-SIDE payload for that wiring to preserve. `solver-offload-run.sh`'s build step now fetches
the remote build log and runs a bounded remote probe -- the `import dynlibs` members' sha256
digests, resolved from the staged modules' own traces rather than a hard-coded path list, plus
every staged module's own `*.trace` -- unconditionally after the build step, routed through the
same evidence wiring under its own label. This closes the capture gap for the next run that
happens for any reason; it does not retroactively recover either prior run's own remote-side
state, which was never captured and is not recoverable now.

**The ceiling, stated conditionally rather than asserted flatly.** What is MEASURED and survives
unchanged: the content transport is faithful -- staged and local artifact bytes agree, confirmed
directly by `cmp` on the shared payload above, and independently by the synthetic replay-gate
suite's own byte-identity conjunction case. What must NOT be stated flatly: that a target whose
closure carries a per-machine-built `libTrace` member replays. The honest answer is conditional: a
target whose import closure crosses a native dependency, or a non-native dependency whose
exported-artifact hash is itself a function of per-machine-built oleans, CANNOT replay across
differently-provisioned hosts unless that member is pinned or dropped from the key; which member
is actually responsible is not yet independently measured (the evidence gap above); and the
ceiling question is therefore open, pending the capture that now rides along on the next run that
happens for any reason.

**The two ranked fix shapes, neither adopted here.** Preferred, and partially carried: **pin or
transport the built artifacts and widen what the fingerprint covers**, so `depHash` agrees by
construction rather than by assertion. The fingerprint (above, "The Fingerprint") now covers
every dependency's own pin, not only the native-building subset -- closing the snapshot-reuse half of this (a stale
snapshot whose dependency closure has moved is invalidated rather than reused) -- but the pinning half
(transporting the built `.so` set itself so both sides compute the same `libTrace` member, which
is what would make a replay SUCCEED rather than only stop a doomed run earlier) is not
implemented: it needs a real remote host to provision and verify a native-artifact transport path
against, and renting one is outside this note's own authorization. The claim the widened
fingerprint supports is therefore "a stale snapshot is invalidated rather than reused", never "the
gate passes on a real control" -- only a real run against the pinning half, not yet built, could
show that. Alternative, PARKED PENDING AN OWNER RULING -- not this note's call: dropping
`import dynlibs` from the key entirely (`platformIndependent = true` on the affected libs) would
make the symptom disappear, but it also asserts that a module built this way does not depend on
the solver binary that elaborated it, which is soundness-relevant for SMT-elaborated modules and
is not a call this note makes.

**The module-set divergence is a separate, excluded cause, named so a reader rules it out
first.** A target resolved as a filesystem glob over a `.gitignore`d directory, against a
transport that ships only the committed tip as a git bundle, has its two sides resolve DIFFERENT
module sets under one target name, by construction -- committing a subset of the generated
modules cannot make the two sides agree, and this is a different cause with a different fix
(generating the missing modules from committed seeds on the remote) that needs no owner ruling.
It is out of scope for the mechanism this section documents, and a reader should rule it out
before reaching for the per-key mechanism above at all.

### The replay gate

`solver-offload-run.sh`'s `verify` step runs `lake build --no-build -o <scratch> --package
<root_pkg> <target>` inside the same exclusive `flock` the `unstage` step uses, and fails the run
on a non-zero exit. `-o` is required, not optional: Lake refuses `--package` without it
(`error: --package requires -o`). The mappings file is written into the run's own scratch
directory, never into the target repository.

Exit 0 is the replay proof, answered before any job is dispatched. The process census that
follows on the real build -- `pgrep -x lean` and `pgrep -x cvc5`, exact-name matching rather than
`pgrep -f`, which would match the sampler's own command line -- is corroboration, not the gate: a
sample can only report that it did not happen to see a solver and cannot exclude a short one.
`tests/test-solver-offload-replay-gate.sh` is the negative control that keeps the gate honest; it
reproduces, synthetically and with no Lean dependency download, all three refusal tiers above
across a four-surface workspace (cases (i)-(iv) for tier 1, (v) for tier 2, (vi) for tier 3), plus
unit coverage of the per-input diagnostic, plus the cross-machine key-divergence shape itself:
a module carrying the dynlib member refuses under a genuine content divergence in that native
dependency while a sibling module carrying no dynlib member at all replays under the identical
divergence (the synthetic analogue of the per-key table above), and the refused module's own
compiled output is independently confirmed byte-identical before and after the divergence -- the
conjunction that makes this a key mismatch over faithful content, not a content mismatch.
**What the synthetic control does and does not model, stated once rather than left for a reader
to infer**: a single machine cannot link two genuinely different native artifacts from identical
source the way two differently-provisioned hosts would, so these cases model the DOWNSTREAM
shape (a `libTrace` member differing, producing a key mismatch over identical consuming-module
content) via a real, different rebuild of the dependency -- not the cross-machine LINKER
non-reproducibility that causes it on an actual host pair. A root module importing one native
dependency, on its own, exercises only that dynlib member's presence; it was measured not to
exercise its cross-machine AGREEMENT at all, which is what these cases add.

On a refusal, the `verify` step calls `toolchain_trace_input_diff` (in
`lib/solver-offload-toolchain-lib.sh`) against each module the gate's own "Some required targets
logged failures:" list names -- never assuming the refusal names the invocation's own target,
since a refusal can name any module in the import closure. The function diffs the stored
`<module>.trace` against the `<module>.trace.nobuild` Lake itself writes alongside it on the same
`--no-build` run, names the specific differing input with both hash values, and classifies it
into the three-tier order above. A missing or unparseable trace prints a named line and never
blocks or changes the gate's own verdict, which always stands on its own.

### Standing authorization

The standing `ceiling_usd` in `offload-policy.json` is what authorizes spend, and the deployed
`.claude/` mirror is what a dispatch actually reads at prompt-composition time. The two converge
only on a redeploy, so a ceiling edit in the source store is not in force in a repository until
`deploy-headless.sh` has run there. Treat the deployed mirror's value as the operative one when
reasoning about what an automatic run may spend.

## The Toolchain's Own Caveats

- The Lake artifact cache is documented as experimental.
- Both the remote build and the local `unstage` need `LAKE_ARTIFACT_CACHE=true`.
- A tool reading the build directory (rather than only the cache) needs
  `LAKE_RESTORE_ARTIFACTS`.
- lean4 #15958: an `extern_lib`/custom-target job's artifacts can be filed under whichever root
  fetched them first, and the dependency's own `enableArtifactCache` setting is ignored -- this
  is the upstream mechanism the guard exists for, not a platform-mismatch argument on its own.
- lean4 #16924: non-atomic concurrent restores, no hash check on read -- why `unstage` is
  serialised under `flock`.
- `lake pack`/`lake unpack`: the stated whole-`buildDir` fallback when the staging path cannot
  be used.
