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

A digest over the `lean-toolchain` file's content plus the pinned revision of every dependency
that builds a NATIVE artifact -- a changed Lean-only dependency's pin does not invalidate the
digest; a changed native-building dependency's pin, or the toolchain itself, does.

**The native-building set is derived from a single static signal**: a `precompileModules :=
true` / `precompileModules = true` setting, or an `extern_lib` declaration, anywhere in the
dependency's own `lakefile.lean`/`lakefile.toml` (comment-stripped, so a disabled
`-- precompileModules := true` line never counts). This is a pure function of the repository's
own pinned state -- the same `lake-manifest.json` always derives the same native-set, on any
machine, in any local build-history state, which is the property a fingerprint used to decide
snapshot reuse must have. A detector based on whether a `.so` file happens to already exist on
disk does NOT have this property: a build-order side effect (one precompiled package forcing a
dependency it imports to also be built as a shared object, even though that dependency declares
no `precompileModules`/`extern_lib` of its own) can make the SAME pinned dependency set look
native-building on one machine and not on another. The static-only check correctly captures
every dependency this transport's own research named as the native-risk set: `cvc5` (FFI/native
library), `auto` (platform-specific binary download), `smt` (`precompileModules`). The accepted
gap: a dependency native-built only as a side effect of another package's own requirement, with
no static declaration of its own, is not detected.

**Precondition on a clean checkout**: the native-set derivation reads each dependency's own
`.lake/packages/<dep>/lakefile.*`, which does not exist until dependencies are resolved.
`solver-offload-preflight.sh`'s check (h), when given `--repo`, runs `lake env printenv` --
confirmed live to clone every pinned dependency at its exact manifest revision, never an
upgrade -- satisfying this precondition without a build.

## The Run Script

Eight resumable steps, each recorded via `runstate_mark`: `preflight -> provision -> sync ->
build -> stage -> return -> unstage -> destroy`. Re-invoking with the same `--run-id` resumes at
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
still destroyed regardless of classification, only the reporting differs. The standalone
`solver-offload-reap.sh` keeps its distinct role as the OUT-OF-PROCESS recovery path for a kill
that prevents any `EXIT` trap from firing at all; it is not wired to run automatically from
either of the other two scripts.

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
  helpers) with `cost_usd`/`price_read_at`/`price_stale`/`local_load_signal`; `view` renders
  every run as one row. The machine-load signal is captured ONCE, at provision time, from
  `/proc/meminfo`'s `MemAvailable` -- a single snapshot explaining memory pressure at run start,
  never a continuous trace.
- **The estimator**: `scripts/solver-offload-estimate.sh --target <name> ...` -- prints a
  labelled RANGE, never a point figure (`ledger-spread`, `ledger-spread (same-shape, not
  same-target)`, `stated-spread`, or an explicit `cannot estimate` when no basis applies),
  flags `STALE` beside any figure derived from a stale price entry, includes the cold-start leg
  when the warm snapshot is absent or stale, always prints the snapshot-storage and egress legs
  (zero when their inputs are not given, never silently omitted), and prints a break-even
  comparison against the ledger's own locally-measured wall time for the same target -- deciding
  a verdict only when `--local-value-per-hour` is given, otherwise printing both sides and
  stating plainly that the comparison is not being decided.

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
