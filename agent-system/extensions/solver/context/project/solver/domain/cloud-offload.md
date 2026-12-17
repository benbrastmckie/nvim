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
build -> stage -> return -> unstage -> verify -> destroy`.

**Watching the driver itself, not the remote build.** This local process is the thing actually
driving a run for its full (often multi-hour) lifetime, so a caller that backgrounds it (e.g.
`setsid nohup bash solver-offload-run.sh ... & echo $!`) and then bounded-`kill -0`-polls that
captured value is watching the WRONG process: `setsid`'s parent exits immediately right after
handing off to the real driver whenever it is not already a process-group leader at the point it
is invoked this way, so `$!` there can be a PID that is already gone while the driver is still
mid-run. The driver writes its own real PID to `runstate_driver_pid_path <run_id>`
(`$XDG_STATE_HOME/solver-offload/runs/<run_id>/driver.pid`) as soon as its run directory exists
-- read that file's content and `kill -0` it instead of trusting a backgrounding launch line's
own `$!`.

The `verify` step is the replay gate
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

**Build**: `LAKE_ARTIFACT_CACHE=true lake build -o outputs.jsonl --package <RootPkg> <targets...>`,
launched under `setsid nohup` on the remote side, polled from the local side with a bounded
waiter -- detaching on the calling side instead makes the SSH connection the build's lifeline,
and a dropped connection then takes the build down with it. `--package` is always passed
explicitly. `<targets...>` is the full, space-joined `--target` list given on the command line,
assembled once right after argument parsing -- ONE invocation naming every target, never one
invocation per target (outside `--batch-list` mode, which partitions by module, not by target --
see "Batch mode" below). The verify step (see "The replay gate" under Cross-Machine Freshness
below) re-runs the identical `--package <RootPkg> <targets...>` form locally, so the gate covers
the whole list, not any one target in isolation: a run whose returned artifacts fail to replay
for ANY target in the list fails the run exactly as a single-target run does, with no
partial-success verdict -- Lake's own exit code for the list it is given is necessarily binary,
and per-module attribution comes from the gate's own failure list, not from the target count.

**Batch mode**: `--batch-list FILE` bounds the remote build to a caller-supplied,
memory-calibrated partition of modules instead of one whole-target `lake build`
(absent means today's single-invocation behavior, unchanged). `FILE` is JSON Lines, one object
per batch, in build order: `{"batch":1,"total_weight":4,"modules":["Fully.Qualified.Name",
...]}`. This transport computes and stores none of the batching itself -- no per-module weight,
no capacity constant, no memory knowledge of any particular consuming repository -- it only
consumes an already-computed partition and refuses to use a malformed one (a hard refusal, exit
2, before any resource is created). Each batch produces its own `lake build -o
outputs-<N>.jsonl` invocation, in order, KEEP-GOING rather than all-or-nothing: a non-zero batch
records a marker line (its own batch number and module list, taken directly from the
already-resolved module list, never re-derived from the build log) to a remote failed-modules
file and the chain proceeds to the next batch regardless, instead of aborting outright. The
per-batch outputs are then merged defensively into one `outputs.jsonl` -- each `outputs-<N>.jsonl`
is existence-and-nonempty tested before being read, so a batch that produced no output is
skipped rather than aborting the merge, and the kept manifest header comes from the first batch
that did produce output, never hardcoded to batch 1 -- before the single `lake cache stage` call
that runs UNCONDITIONALLY once, after the last batch, never once per batch and never gated
on any batch having failed. The remote failed-modules file rides home as run-record evidence
beside the controls-regeneration and pin-gate logs; locally, a non-empty failed-modules file
sets `BUILD_PARTIAL_FAILED` (distinct from `BUILD_REMOTE_FAILED`, which still covers the whole
remote invocation failing or timing out outright) and the run still ends failed and names the
failed modules by batch, but without `break`ing -- it falls through into
stage/return/unstage/verify so whatever built comes home instead of being discarded with the
machine. `--batch-list` STAYS RUN-SCOPED, NOT PER-TARGET: module names are
package-global, and the batch segment of the remote build never interpolates the target list at
all -- so composing `--batch-list` with several `--target` flags still ships exactly one batched
build, while the verify step afterward covers the full target list regardless of how the remote
build was batched.

**The first-batch spend gate**: `--first-batch-predicate CMD` (requires `--batch-list`; a hard
refusal, exit 2, before any resource is created otherwise) declares a success check the CALLER
supplies, never one this transport infers -- it structurally cannot know what a given target's
success looks like, so an undeclared predicate leaves the whole batch build on today's single
dispatch, byte-for-byte unchanged. When declared, the batch segment that `--batch-list` would
otherwise send as one remote command is split into two: the first carries the exports, the `cd`,
the one truncation of the remote failed-modules file, the controls-regeneration clause, and
batches `1..--predicate-after-batch`'s own build segment (default 1), polled on its own sentinel;
the second carries the exports, the `cd`, the remaining batches' segment, the merge segment, the
pin gate and the single `lake cache stage`, polled on its own sentinel of its own. `CMD` is
evaluated on the remote host between the two dispatches, through the same `_remote_exec` seam
every other remote check uses and under the same bounded-poll/deadline idiom the build sentinel
itself uses -- never a bare synchronous call, so a predicate that is malformed, hangs, or never
returns is bounded by the build deadline rather than hanging this script's own ssh call forever.
A non-zero exit and a deadline expiry are treated identically as a refusal. On refusal: the
remaining batches are never dispatched, nothing is staged (`stage`/`return`/`unstage`/`verify`
never run), the run's own record gains `predicate_refused: true` and a `predicate_refusal: {cmd,
batch, at}` record via `runstate_record_predicate_refusal`, `solver-offload-ledger.sh view`
renders the row `PREDICATE-REFUSED` (composing with any other flag the row carries, never
replacing it), and the machine is destroyed immediately through the existing `EXIT`-trap-routed
`dispose_owned_by_label` -- the same sole disposal authority every other teardown path already
uses, with no new disposal path and no new escape flag. Destroyed rather than held: billing is
in whole hours with no partial-hour refund, the first hour is bought the instant the machine is
created, so destroying now costs nothing beyond what the predicate batch already cost, while
holding the machine idle risks crossing into a second full hour for a target this gate has just
judged broken; `record-cost --resource-destroyed` still bills the refused run `billed-hours`,
never `no-resource` -- a predicate refusal rented a real machine. Nothing is staged on refusal,
deliberately unlike a batch failure under keep-going batch mode above: there, a failed module's
absence from the output is a strict loss with nothing to gain by discarding what did build; here,
an unmet predicate signals that what the first batch built may be *present but wrong* rather than
merely absent (the measured incident motivating this gate was exactly that: every variant's
tactic sequence printed its satisfying model and then reported `unsolved goals`, so the built
artifact existed and was wrong), and importing that into the local Lake cache as if verified is a
correctness hazard the keep-going case does not carry.

The declaration surface is a run-invocation argument, following `--batch-list`'s own run-scoped
precedent, not the `ceiling_usd` standing-policy-plus-per-invocation-override shape documented in
`offload-authorization.md`: that shape fits a control with a sensible repository-wide standing
default (a cost ceiling), and a success predicate has none by its own premise above -- the
transport cannot infer it, so there is nothing to default it to.

**What this gate does and does not catch**: it catches a target that is UNIFORMLY broken in a
way the declared first batch reveals -- the only failure mode the measurement behind this gate
observed (twelve of twelve variants failing from the first batch onward). It does NOT catch a
target that fails only in a LATER batch, after the predicate has already passed the earlier ones
and the remaining batches are already provisioned and billing; and it does NOT catch a target
whose first batch is UNREPRESENTATIVE of the rest, whether more favorable or less. This gate
bounds the cost of exactly one failure mode -- a uniformly broken target caught early -- and must
never be read as bounding every way a rented solve can go wrong. Batch partitioning, machine-shape
selection, and concurrent batch execution (which could shrink the window a later-only failure
has to run up a bill) are the consuming repository's own calibration concern and are explicitly
outside this gate's scope.

**Unstage**: `lake cache unstage <dir>` runs under an exclusive `flock` keyed on the resolved
toolchain's own cache directory, guarding against lean4 #16924 (non-atomic concurrent restores,
no hash check on read). `lake pack`/`lake unpack` is the stated fallback for a staging path that
cannot be used -- heavier, no per-module dedup, but moves the same outputs.

**Run record**: `lib/solver-offload-runstate-lib.sh` keeps three things on each run's own
`run.json`, and the distinction between the first two matters. `runstate_open`'s target
positional is variadic (one or more names): `.targets` is the array-valued PRIMARY field, and
`.target` is a derived, space-joined display string retained for every reader that expects a
scalar -- a single-target call still writes a 1-element `.targets` identical to `.target`, so no
reader that has not been updated for the array ever observes a behavior change or a raw JSON
array literal where it expected a string. `solver-offload-ledger.sh`'s `--target NAME` filter
and `solver-offload-estimate.sh`'s own target match are both MEMBERSHIP against `.targets`, with
exact `.target` equality as the absent-field fallback for a pre-migration record. A billed hour
is indivisible: when the estimator's match is a run shared by more than one target, it reports
that run's FULL cost together with how many targets shared it, never a divided per-target
figure -- the ledger's own `view` table likewise shows one row per run, at one cost, regardless
of how many targets that run carried. `phase_reached` is
last-write-wins and answers "where did this run get to" -- all disposal and reaping need.
`steps[]` is append-only `{phase, at}` and answers "how long did each step take", which
`phase_reached` structurally cannot: it is overwritten on every mark, so a finished run would
otherwise retain exactly one timestamp and every per-step duration would be unrecoverable. A
repeated phase appends rather than replacing, so a retried step reads as the retry it was.
`evidence[]` records what `runstate_preserve_evidence` copied into the run's own durable
`evidence/<label>/` directory: a failing step's diagnostic payload is written to scratch under
`mktemp -d`, which survives the process but not a reboot, and is not where a later diagnosis
looks. Two call sites use it, each under its own label. The `verify` step calls it on a non-zero
gate (label `verify-gate-failure`) with the gate's output, its mappings file, the returned staging
tree -- the last carrying the `outputs.jsonl` whose `inputs` hash set is what names a mismatching
input -- and the diagnostic's own output (`verify-gate-diagnostic.out`). The `build` step calls
it unconditionally, on success as well as on failure (label `remote-build-probe`): the remote
build's own log, the three cache-environment variables as read back on the remote, every module
`*.trace` under the root package's build directory (flat under `traces/`, and path-preserving
under `traces-by-path/` so two modules sharing a basename both arrive), the native dynlib record
described under "What the remote probe captures" below, and the machine's own CPU identity
(`lscpu`, falling back to `/proc/cpuinfo`'s first processor block plus its `flags` line, plus
`nproc` and `free -h`) into `cpu-identity.txt`. `runstate_evidence_path <run_id> <label>` is the
read-only accessor for that durable directory: a later step reads an earlier step's evidence
through it rather than through its own scratch path, so a resumed invocation, whose scratch
directory is new, behaves as an uninterrupted one does. This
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
nothing here -- every rented machine, carrying one or several targets, is a server this same run
created and destroys within the hour. Readiness is a real authenticated SSH command, never a
bare TCP connect (sshd can accept the port before cloud-init finishes provisioning the key).

**Several targets, one machine**: `--target` is repeatable (`--target A --target B ...`); one
rented machine builds the whole list via a single `lake build --package <RootPkg> <targets...>`
remote invocation, never one invocation per target. This is what turns N targets' cost from N
provisions and N hourly minimums into one of each for the whole list -- a batch of small targets
pays the same one-hour minimum a single target does. A single `--target` is the 1-element case
of the same array and behaves exactly as before.

**Staging after every batch, not only at the end**: `--batch-list` mode stages each batch's own
output as it lands, not only once after the last one -- the per-batch `lake cache stage` folds
that batch's `outputs-<N>.jsonl` into a running `outputs.jsonl` manifest first (the same
header-once-then-append technique the final reconciliation merge already uses, run
incrementally), stages that running manifest, and re-stamps the verified marker immediately
after. A batch destined for a segment BEFORE a declared `--first-batch-predicate` has been
evaluated is staged nowhere -- the gate's own "nothing is staged on refusal" guarantee (see
**The first-batch spend gate** above) would otherwise be defeated by staging content the
predicate has not yet cleared. The single, unconditional final reconciliation stage after the
last batch is unchanged and still runs: incremental staging is additive, never a replacement
for it, so a run that completes normally produces the identical final staging-directory content
it always has. `guard_check_staging_dir`'s own ownership derivation needs no logic change for
a partly-filled directory: it reads whatever hashes the given manifest currently holds against
whatever cache bookkeeping currently exists, with no dependency on how many stage calls preceded
it.

**The takeover procedure**: a driver can die (killed, crashed, lost its session) at any point
after a machine exists, leaving a rented server billing with nobody polling it. Finding one:
`solver-offload-ledger.sh view` lists every run and its `phase_reached`; `solver-offload-reap.sh
--dry-run` (no run id, or `--all`) reports every open record this caller does or does not own,
each with its `owner`, `opened_at` and reclaim routes, without touching anything. Before making
any live call, the run's own record already answers two questions: a `null` `host_ip` means no
address is known yet (the record predates **Run record**'s `host_ip` field, or provisioning
never reached the point of learning one); a `null` `build_dispatched_at` means no build was ever
dispatched for this run -- not worth an SSH check at all; a non-null `build_dispatched_at`
alongside a `null` `closed_at` means a build WAS dispatched and its outcome is simply not yet
known -- the one case actually worth a live probe.

Two second-entrance commands answer that probe, and they are not interchangeable:

- **`solver-offload-run.sh --attach <run_id>`** is for continuing to drive the run to
  completion AS IF this process had never stopped: it resolves a reachable host (the record's
  own `host_ip` first, then a known server id, then the label-scoped listing -- the slowest rung,
  logged so a caller can see which one answered), waits on whichever remote sentinel this run's
  build will actually produce last (resolved from `offload-predicate.log`'s own presence on the
  remote, never hardcoded to the single-dispatch name), becomes the run's real disposal owner
  (stamping its own identity over the original, now-dead one), and falls into the unchanged
  `stage -> return -> unstage -> verify -> destroy` sequence. Pick this when the run is still
  worth finishing to a verified, replay-gate-checked completion.
- **`solver-offload-reap.sh --fetch <run_id> --package <root_pkg>`** is for bringing home
  whatever is already staged and ending the run there, without continuing to drive it: it
  reproduces the stage/transfer/local-marker-check/unstage ordering explicitly (the reaper has no
  step loop to inherit it from) and only then destroys through the same `dispose_owned_by_label`
  authority. `--package` is required -- the run record keeps no package name, only `.target`/
  `.targets` (the Lake target, not necessarily the owning package), so this is never guessed.
  Pick this when recovering what already built matters more than continuing the run, or when a
  verified completion is not needed.

Either command leaves the OTHER one unnecessary: `--attach` ends by destroying through the same
authority a `--fetch` would have used anyway, and `--fetch` never leaves a machine for a later
`--attach` to find.

**What a deadline expiry does**: `--build-deadline-seconds` (default 7200) fails the run when
the remote build is still running at expiry, and salvages whatever already staged before
destroying the machine -- the deadline-expiry arm falls through into `stage -> return ->
unstage -> verify` exactly as a partial `--batch-list` failure already does (see
**Lifetime and Disposal-Owner Specification** below for the salvage-then-destroy decision),
so whatever per-batch staging had already banked comes home before the `EXIT` trap's own
destroy runs. A genuinely non-zero remote exit (the build actually failed, not merely still
running) destroys immediately instead -- only a deadline expiry salvages.

**What a failed fetch leaves behind**: `--fetch`'s own guard check, transfer, local marker
check, and `lake cache unstage` call each destroy nothing on failure -- the run record stays
open, nothing is destroyed, and the failure is reported with the ordinary `solver-offload-reap.sh
<run_id>` command to finish with. The machine keeps billing until that command (or a later
`--fetch` retry) actually reaches a destroy.

**Destroy retry bound**: `dispose_owned_by_label`'s single `provider_destroy` call is retried a
small, bounded number of consecutive times (`SOLVER_OFFLOAD_DESTROY_RETRY_ATTEMPTS`, default 3,
with a short `SOLVER_OFFLOAD_DESTROY_RETRY_SLEEP_SECONDS` sleep between attempts, default 2) --
so a single transient provider-side failure (a DNS lookup failure was the measured case
motivating this) does not cost a machine. Each retried attempt is reported so a retried destroy
is visible; the `[ERROR] ... finish with: bash <reap_hint>` line names the same reap hint once
the bound is exhausted.

## Lifetime and Disposal-Owner Specification

A warm machine's lifetime is the lifetime of the ONE run process that created it. That process's
`EXIT` trap, routed through `dispose_owned_by_label` (the single disposal authority behind all
three existing teardown sites -- see **Disposal** above), is its sole disposal owner. No flag
pauses the run script's nine-step sequence before `destroy`: `--force-cold` skips the
snapshot-preference check (see **The Warm Image** below), never the destroy step itself, and no
run-script option grants a no-destroy or keep-warm escape of any kind.

This is a specification of what already holds, not a new behavior: "every target is a server
this same run creates and destroys within the hour" (see **Several targets, one machine**
above) remains exactly true, and `--run-id` resumption (see **The replay gate** below) is crash
recovery for an interrupted run, never a mechanism for stacking several independent runs onto
one already-warm machine. **Reviewed against the first-batch spend gate above and confirmed to
still hold**: the gate shortens the sequence to `destroy` on an unmet predicate, exactly as any
other mid-run failure already does -- it introduces no pause before `destroy` and no new
no-destroy or keep-warm path, so this specification's claim is unchanged by its existence. See
`context/project/solver/domain/warm-queue-collection-decision.md` for the decision record this
specification is drawn from, including the premise re-check, the collection-site argument, and
the serial-queue premise (the account's dedicated-vCPU ceiling leaves no room for two full-size
machines at once).

**Any future escape hatch that lets a machine outlive the process that created it MUST name a
disposal owner before it is added.** No ownership or liveness concept exists today to repurpose
for a live attach/detach lease, and a leaked dedicated instance bills hourly regardless of
whether anyone is using it. `tests/test-solver-offload-dispose.sh`'s no-rent invariant case (see
its own suite) guards this specification mechanically: it fails if a no-destroy escape is ever
added without a named disposal owner alongside it.

**`--attach` (see The Run Script's own takeover procedure above) is compatible with this
specification by construction, not an exception to it**: it is a SECOND process explicitly
becoming the run's new disposal owner -- stamping its own identity over the original, now-dead
one -- never an escape from eventual destruction. The machine's lifetime is still the lifetime
of exactly one process at a time; `--attach` changes WHICH process that is, it does not let the
machine outlive all of them. Its own `EXIT` trap still routes through `dispose_owned_by_label`
unchanged, and it introduces no flag matching the no-destroy/keep-warm identifier shape this
specification's own test guards against.

**Observability gating the lease, not building it speculatively**: `solver-offload-ledger.sh
view` reports any two OPEN (or closed-but-overlapping) run records whose `opened_at`/`closed_at`
windows overlap (see its own header for the exact report shape). No two runs on this machine
have ever overlapped as of this writing, and no `solver`/`lean4` task is active. An actual
observed overlap -- not a hypothetical one -- is the evidence that would justify building the
heavier live lease; until one is seen, the cross-task advisory (see
`context/project/solver/domain/warm-queue-collection-decision.md`) is the whole mechanism.

## The Standing Sweep

A machine can outlive the process that created it anyway -- not through an escape hatch this
transport grants, but through the ordinary ways a process dies without reaching its own `EXIT`
trap (a killed terminal, a lost SSH session, a crashed host). `solver-offload-sweep.sh` is the
disposal owner this specification's own standing requirement (see **Lifetime and
Disposal-Owner Specification** above) demands of exactly that case: a fourth teardown site,
alongside the run script, the snapshot script, and the standalone reaper, that reconciles every
open run record this operator's machine knows about against the remote machine's own state and
takes a ruled action -- never from age, since no age tells a dead run from a live one (the
reaper's own header makes this point first).

**Four ruled states, decided from the remote sentinel and the record alone:**

- **Build ended** -- `/root/offload-build.done` exists on the remote. Fetch what is staged, then
  destroy (`solver-offload-reap.sh --fetch <run_id> --package <root_package>`). A fetch failure
  notifies and leaves the record open and the machine up: the build's output is the whole of
  what the run paid for, and a later pass reclassifies the run as over-ceiling once it crosses,
  which escalates.
- **Over its ceiling** -- the sentinel is absent and the next whole billed hour would cross the
  in-force ceiling (`ceiling_usd_in_force` on the record, falling back to the policy file's
  `ceiling_usd` when that field is null). Stops the remote build, then fetches and destroys. A
  fetch failure here escalates to a plain destroy so the billing stops regardless.
- **Still building, under its ceiling** -- sentinel absent, under the ceiling. Reports and
  leaves the machine alone.
- **Address unknown or unreachable** -- the record's own `host_ip` is null, SSH fails, or
  `root_package` is absent (no fetch is possible without it). Reports by name; when the run is
  also over its ceiling, takes the plain-destroy arm, since a machine nobody can reach still
  bills.

**Host resolution is deliberately cheap**: the sweep reads `host_ip` straight off the record (no
live call at all) and never escalates a null value to a provider's label-scoped listing -- a
sweep that pays for a listing per open record on every pass is a cost of its own. The one live
call a pass makes per open record is a single remote sentinel check.

**The destroying action ships off.** `sweep_destroy_enabled` in `offload-policy.json` is the
owner's own switch -- never a CLI flag an agent can pass, and never a per-invocation override.
With it false (the shipped default) or `--report-only` given, the sweep still reads, classifies,
notifies, and reports every open run; it fetches and destroys nothing, printing the exact
command it would have run instead. Every destroy routes through `solver-offload-reap.sh`,
invoked as a separate process -- the sweep never calls a provider's own destroy entry point and
never holds a second copy of `dispose_owned_by_label`'s own dispatch logic.

**The sweep's over-ceiling stop aims at handles, never at a command line.** What it stops: the
top-level dispatch's own process group, through a deterministically-named handle it reads over
the ssh seam it already opens for its sentinel check, plus each currently active batch, through
that batch's own containment boundary (a systemd unit, or a captured process-group id) -- the
same `offload_batch_stop`/`offload_active_batch_nums` primitives the driver's own poll loop
uses, discovered per call from the remote's own state rather than carried in memory. What it
leaves running: nothing it holds a handle for. A dispatch wrapper's own command text contains
the substring `lake build` once per batch (`lake build -o outputs-<N>.jsonl ...`), which is
exactly why a command-line match is never used here -- that substring is also a substring of the
wrapper's own argv, so a pattern aimed at the build would also hit the dispatch shell driving
the whole chain, taking every batch down to stop one.

**The no-handle case: stop what is discoverable, report the rest, never fall back to a
command-line match.** A run dispatched before a host's driver started writing
`/root/offload-dispatch-<RUN_ID>.pgid` carries no dispatch-level handle -- the ordinary case for
every pre-existing run, not a transitional remnant. The sweep still stops every per-batch handle
it CAN discover (those names are deterministic from `RUN_ID` alone, so they are reachable for a
pre-handle run too), prints a named report line stating that the run carries no dispatch handle
and that the top-level wrapper is left running, and proceeds to the fetch-then-destroy sequence
regardless. The blast radius of this branch: the dispatch wrapper keeps running for the few
seconds between the stop step and the destroy -- billing is unaffected, since every branch of
the over-ceiling arm ends in a destroy attempt, so what is given up is only the quiescence the
stop was meant to buy the fetch. The blast radius of the rejected alternative -- falling back to
a command-line match when no handle is recorded -- is unbounded in what it hits: `pkill -f 'lake
build'` matches every process on the rented host whose full command line contains that
substring, including the run's own dispatch wrapper, any concurrent second dispatch on the same
host, and any unrelated process a human or another tool started there, and it cannot be narrowed
because every substring of the build command is also a substring of the wrapper's own argv.

### Stop Handle Naming Convention

Three handle names are deterministic from `RUN_ID` (plus, for a batch, its own number) alone --
never carried in the run record, because every consumer already holds `RUN_ID` and already opens
the same ssh seam these names are read over:

| Handle | Name | Consumers |
|---|---|---|
| Top-level dispatch process group | `/root/offload-dispatch-<RUN_ID>.pgid` | the driver (writes it, from inside the dispatched session, at each of its three dispatch sites); the sweep (reads it to stop the dispatch) |
| Per-batch systemd unit (primary containment path) | `solver-offload-batch-<N>-<RUN_ID>` | the driver and the sweep, both through `offload_batch_stop` |
| Per-batch process-group id (fallback containment path) | `/root/offload-batch-<N>.pgid` | the driver and the sweep, both through `offload_batch_stop` |

A future caller needing to stop or inspect a dispatch or a batch constructs the handle name from
this table rather than deriving its own scheme.

**The timer.** The sweep is not a daemon: one invocation is one pass. `scripts/
install-solver-offload-sweep-timer.sh` installs a user-level systemd timer
(`systemd/solver-offload-sweep.timer`, `OnCalendar=*:0/15`) that runs it on a schedule:

```
Install: bash install-solver-offload-sweep-timer.sh         # writes the unit files, daemon-reload
Enable:  systemctl --user enable --now solver-offload-sweep.timer
Status:  bash install-solver-offload-sweep-timer.sh --status
Remove:  bash install-solver-offload-sweep-timer.sh --uninstall
```

Installing writes the unit files and reloads the user systemd daemon; it does not enable or
start the timer, and it does not touch `sweep_destroy_enabled` either -- both are the owner's
own, separate steps, left as printed next commands rather than taken automatically.

**The accepted residual.** There is no cost backstop while the laptop is off or offline, and a
machine orphaned just as the laptop closes bills until the laptop returns -- bounded only by the
timer's own `Persistent=true`, which fires the missed pass on the next boot or resume. This is
the accepted outcome of two facts about the provider this extension rents from, not an
oversight: a rented server keeps billing for as long as the server object exists, including
while powered off, so no remote shutdown timer would save anything; and the provider's API
token carries read or read-and-write permission scoped to a whole project, with no per-server
restriction, so a deletion-capable credential placed on one rented machine could also delete a
concurrent sibling rental in the same project. Both particulars are the adapter's own; see
`lib/solver-offload-provider-hetzner.sh`.
No remote self-destroy, deadman, or shutdown mechanism is designed, described as planned, or
hooked for here.

## The Warm Image

Pays the cold dependency build once (measured: ~1000-1100 s, ~1329 Lake jobs, on a `ccx43`), and
snapshots it with the fingerprint stamped into the snapshot's own description. `provider_create`
refuses outright ("image disk is bigger than server type disk") when a server type's disk is
smaller than the snapshot's origin disk -- `solver-offload-run.sh --force-cold` skips the
snapshot-preference check entirely for a cheap-instance run that needs no pre-built dependency
tree (the disposal proof, for instance).

## Remote Memory Profile

A provisioned machine ships with no swap by default; a local development machine commonly has
swap, and may be substantially overcommitted, to page into. So a module whose elaboration demand
exceeds the shape's physical RAM can complete locally -- by paging -- while dying `exit code
137` remotely, at the identical nominal RAM figure. Sizing a build against a remote shape's
advertised memory figure alone, the way a local figure is read, silently overstates what the
remote machine can actually hold.

`solver-offload-run.sh`'s `provision` step now closes this gap: right after `HOST_IP` is
confirmed reachable, it provisions a 32 GiB swapfile on local disk, idempotently (a no-op when
active swap is already present), and asserts active swap immediately afterward -- a failed
assertion fails the run rather than proceeding into a build that may silently OOM-kill later. 32
GiB is sized from a measured shortfall: a module whose true demand exceeded 43.7 GiB died on a
swapless, 61 GiB-usable shape with 0 oom-kill events and 42-51 GB available through the prior
build step, while completing locally where swap was present to page into. 32 GiB covers that
demonstrated gap without asserting more precision than the measurement supports, and fits
comfortably within the default shape's own local disk (confirmed live via a read-only provider
server-type describe -- no machine created, nothing billed).

**The provision-and-assert decision**: swap is provisioned unconditionally and idempotently,
then asserted in the same step, rather than made a `solver-offload-preflight.sh` precondition.
`solver-offload-preflight.sh` runs before any machine exists, so it structurally cannot assert
THIS run's own swap state -- `provision` is the first and only point in the transport where a
real instance exists to assert against. A machine that still lacks active swap after a
provisioning attempt fails the run immediately, before `sync` or `build` ever runs, rather than
surfacing as an unexplained `exit code 137` an hour into a paid build.

**The thread lever**: `--lean-num-threads N` (also `SOLVER_OFFLOAD_LEAN_NUM_THREADS`) exports
`LEAN_NUM_THREADS=N` on the remote build. This is an intra-process elaboration thread-pool-size
lever affecting one `lean` process's own peak memory -- it is NOT this transport's own
concurrency control, and this transport computes no relationship between thread count and peak
memory itself. A separate claim, that the same variable also sets Lake's own build-job
concurrency, is carried from an external repository's own `docs/offload.md` and has not been
re-measured here; a controlled A/B in this repository against a narrow-fan-out project found no
change in Lake's concurrent job count when the variable was set. Absent, the flag emits no
export at all, so the assembled remote build command carries neither the flag nor the export.

**Multi-target memory, measured for a small pair, open for the wide case**: a real two-target
live run (`ControlsReachCanComplete` and `ControlsExhausted` -- the consuming repository's own
`scripts/check-controls.sh` already documents this exact pair as its cheapest together, "took
207 s and left 31.9 GiB" locally) replayed cleanly on a `ccx43`/`hel1` warm-snapshot boot: one
`lake build --package LogosAgentSystems ControlsReachCanComplete ControlsExhausted` invocation,
1314 jobs reported up-to-date, 1101 s total wall across all nine steps, one billed hour
($0.4431), and the post-build `free -h` snapshot captured as part of the existing CPU-identity
evidence showed 981 MiB used of 61 GiB and 0 B of the provisioned 31 GiB swap in use. This is a
POINT-IN-TIME snapshot taken after the build process has already exited, not a peak-during-build
trace -- this transport does not currently sample memory WHILE the remote build runs, only once,
afterward, as part of the build step's unconditional evidence capture. The verdict this
measurement supports, and only this: two small, already-known-cheap targets built together on
one rented machine show no memory pressure and need no job or module limit. It does NOT settle
the WIDE case -- many targets, or targets individually as large as the repository's longer
`ControlsReach`-family runs, sharing one `ccx43`'s 64 GB and 32 GiB of provisioned swap. A wider
measurement would need both a heavier target set (comparable in weight to a `ControlsReach`-class
single target, not this pair's deliberately cheap one) and a true peak-memory-during-build
capture (periodic `free`/`/proc/meminfo` sampling across the remote build's own duration -- the
mechanism the rest of this section now describes.

**Per-batch limits, containment, and measurement.** `--batch-list` now accepts two optional
keys per batch, `wall_limit_s` and `memory_limit_bytes`; a batch declaring neither is byte-for-
byte unchanged from before these existed. Declaring either gives that one batch its own
kernel-enforced boundary -- a transient `systemd-run` unit (`-p MemoryMax=`, `-p
RuntimeMaxSec=`) when the provisioned image supports it, confirmed once per run by a cheap,
`--collect`-ed capability probe at `provision`; a `setsid`+`timeout` process group otherwise,
with memory left unenforced on that fallback (announced by an explicit `[WARN]` naming the
batch, never assumed) since only a kernel cgroup can cap memory, never a signal. A periodic
sampler (`/proc/meminfo`'s `MemAvailable`/`SwapFree`, a cgroup's own `memory.current`/
`memory.swap.current` when one exists) runs alongside the batch at the same 10-second cadence as
the historical evidence this derivation is built from, feeding a thrashing verdict -- memory
AND swap both exhausted, sustained past 900 seconds -- that the driver checks at every point it
already waits on the remote. A fired limit or a fired thrashing verdict stops ONLY that batch
(its own unit or its own process group, never a command-line match), lets the chain continue to
the next batch, and records the stop on the run's own per-batch ledger.

**What a stopped batch MEANS.** This batch exceeded a wall-time or memory limit the caller
declared for it, or it sustained simultaneous memory and swap exhaustion past the stated
duration. It was stopped through its own containment boundary -- never the whole-run sweep
idiom described in the standing-caution note below. Whatever earlier batches already staged is
still staged and still comes home; the chain continues to the next batch exactly as a batch
that failed outright already did before any of this existed.

**What it does NOT mean.** It is not a verdict that the stopped module is unprovable, nor that
the repository is misconfigured. It is not evidence that the declared limit was the right
figure. It says nothing about which module inside a multi-module batch was responsible, because
every peak this mechanism records is a batch-wide figure, never a per-process or per-module
one. And a thrashing stop is specifically not a verdict against swap in USE: three targets in a
clean seven-target run each used 12-16 GiB of swap and finished without incident, so the
decision is made from sustained duration, never from the amount of swap a batch happens to be
holding.

**The measurement's own limits, stated plainly.** A cgroup's reported peak (`MemoryPeak`,
`MemorySwapPeak`) is a kernel-maintained high-water mark for that batch's cgroup AS A WHOLE --
precise, but attributable only to the batch, never to a single process or module inside it. The
sampler's own figure, used whenever no cgroup peak is readable, is a sampled maximum at a
10-second cadence: it can miss a shorter spike, and because it reads machine-wide
`/proc/meminfo` rather than a cgroup boundary, pressure from OUTSIDE the batch is attributed to
it on that path. Every recorded peak names its own source (`cgroup-peak` or `sampler-min`) for
exactly this reason -- a reader is never left to guess which kind of figure it is looking at.
The thrashing verdict itself decides on sustained memory-and-swap exhaustion alone: the task
description that motivated this mechanism also named a third clause, sustained low CPU, which is
recorded here as explicitly NOT decided on -- neither of the two historical runs this verdict was
derived from carries a CPU time series (one holds a single hand-read `/proc/loadavg` sample, the
other holds none at all), so a three-clause test was never checked and this section does not
claim it was.

**Still open.** How a consuming repository partitions its own batches or sizes its own modules
remains entirely that repository's own decision; this transport enforces whatever limits it is
given and measures what happens, nothing more.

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
A control module's freshness therefore depends on the **bytes of three shared libraries**. Two of
them, `libsmt_Smt.so` and `libauto_Auto.so`, are linked on each machine from that machine's own
compiled objects, and an Ubuntu-linked and a NixOS-linked copy of the same pinned revision were
measured to differ in bytes; the third, `libcvc5_cvc5.so`, is byte-identical on both (see "The
tier that fires on a real control" below). One differing member is enough: the module is
out-of-date locally however faithfully the root package itself is carried.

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

### Beyond the native case: four refusal shapes, and the message that cannot tell them apart

The native dynlib mechanism above is sufficient to produce a non-zero replay gate, but it is not
the only thing that does. Four structurally distinct shapes sit behind one exit status. Three are
refusals of a module, each turning on one input of that module's key; the fourth is not a
refusal of any transported module at all:

1. **Tier 1, a native dependency's dynlib content hash** -- the mechanism documented above.
2. **Tier 2, a non-native dependency's own exported-artifact hash** -- a Lean-only dependency's
   `transitive imports (public)` / `:importArts` entry, or a meta-imported sibling module's
   `transitive imports (meta)` / `:importArts (meta)` entry, differing from the one the stored
   key was computed against.
3. **Tier 3, the target module's own source hash** -- no dependency involved at all: the trace
   the consuming machine has stored for the module was built from different source content than
   the file on disk holds.
4. **The consumer's dependency closure was never built** -- the gate fails inside the consuming
   repository's own dependency packages (a dependency cloned but not built: its build jobs
   out-of-date, its static libraries absent) before it evaluates any module the transport
   carried. Measured on three real runs against a clone whose `cvc5` dependency's static
   libraries were absent: the gate's failure list read `cvc5/cvc5Enums`, `libcadical`,
   `libcvc5`, `libcvc5parser`, `libgmp`, `libgmpxx`, `libpicpoly`, `libpicpolyxx`, and named no
   module of the root package. Such a run says nothing about the returned artifacts.

**Lake's own "target is out-of-date and needs to be rebuilt" message does not distinguish the
three tiers.** `tests/test-solver-offload-replay-gate.sh` asserts this directly: cases (i)
(staging withheld), (v) (tier 2), and (vi) (tier 3) all produce byte-identical refusal text. A
reader facing this message alone has no way to tell a withheld-staging baseline from a non-native
dependency mismatch from the target's own stale trace -- which is why the per-input diagnostics
below exist at all. The fourth shape IS distinguishable, from the gate's own failure list:
`toolchain_gate_failure_class` reads it, and the `verify` step words its failure accordingly (a
gate that could not be evaluated, not a refused replay).

**Two comparisons, not interchangeable.** A differing input can be named by comparing two
different pairs of traces, and which pair is compared decides what the answer means:

| comparison | the two sides | what it can name | what it cannot |
|---|---|---|---|
| **local staleness** (`toolchain_trace_input_diff`) | the consuming machine's stored `<module>.trace` against its own recomputed `<module>.trace.nobuild` | what changed on this machine since its own trace was stored: a source edit (tier 3), a locally rebuilt dependency | any divergence between the two machines; and it has nothing to read for a module never built locally, the ordinary case for an offloaded target |
| **cross-machine** (`toolchain_trace_cross_machine_diff`) | the remote build's captured `<module>.trace` against the consuming machine's recompute | the input the solving machine and the consuming machine disagree on | whether the local stored trace is stale |

Reading a local-staleness line as a cross-machine cause is the error this split exists to
prevent: a stale local trace's source hash differs from a fresh recompute on one machine, with no
second machine involved.

**The verified hash basis.** Lake hashes a module's own source file fresh on every invocation
(no sidecar trust, unlike a native `.so`): `Hash.ofText str = Hash.mix Hash.nil (mk (hash
str.crlfToLf))`, with `Hash.nil = mk 1723`, reproduced independently against Lake v4.35.0's own
source and confirmed deterministic (not process-seed-randomized) across repeated runs against
both a short literal and a real, multi-kilobyte source file. Two measured negatives follow
directly: absolute build path is not a freshness input for the FULL real import closure (not
only the root-package-only case the 2x2 above already established -- confirmed against a target
whose closure includes a Lean-only dependency and a meta-imported sibling too), and mtime is
irrelevant (`touch -d 2020-01-01` and `touch -d 2030-01-01` on the same source file reproduce the
identical hash). A module's key (`depHash`) is itself a reproducible fold of its trace's `inputs`
tree: a leaf contributes its hash, a node folds its children's values from `Hash.nil` with
`lean_uint64_mix_hash`, and neither a caption nor an absolute path enters. A reimplementation of
that fold reproduces the recorded key of every real trace it was run against, remote and local,
flagged and unflagged -- which is what lets a key be predicted from an edited input tree below.

### The tier that fires on a real control

Measured directly, not by elimination: the full `inputs` tree of the trace a rented Ubuntu host
(`ccx43`) wrote for one control module, `LogosAgentSystems.SF1.Controls.Reach`, against the
consuming NixOS machine's own for the same module, read from the run record's
`remote-build-probe` evidence at no rental cost.

| input | remote | local | agrees |
|---|---|---|---|
| `Veil transitive imports (public)` | `9c40767be0f2bc03` | `9c40767be0f2bc03` | yes |
| `Veil:importArts` | `555900cbde64a00d` | `555900cbde64a00d` | yes |
| `Controls.Expect transitive imports (meta)` | `00000000000006bb` | `00000000000006bb` | yes |
| `Controls.Expect:importArts (meta)` | `86c5f24d7f62e67c` | `86c5f24d7f62e67c` | yes |
| `import dynlibs` / `libsmt_Smt.so` | `296109e3aaa73869` | `c8f8de6e29e5bc92` | **no** |
| `import dynlibs` / `libcvc5_cvc5.so` | `26547c7ed1e8e936` | `26547c7ed1e8e936` | yes |
| `import dynlibs` / `libauto_Auto.so` | `6fc04ba60366fd22` | `1fba1ebee78d0403` | **no** |
| Lean toolchain | `407ce514b71d5a10` | `407ce514b71d5a10` | yes |
| `Reach.lean` source | `47b7b2c1c8174ed5` | `47b7b2c1c8174ed5` (fresh recompute) | yes |
| key (`depHash`), no flag | `f06271cf338d8065` | differs | -- |

The local dynlib values equal the consuming machine's current `.so.hash` sidecars. Four things
follow, each a measurement:

- **Tier 1 fires, and only tier 1.** Every `importArts` and `transitive imports` entry is equal,
  so tier 2 is excluded for this control by direct observation, and the source hash is equal, so
  tier 3 is too.
- **Two of the three dynlibs differ, not all three.** `libcvc5_cvc5.so` agrees on Lake's own
  64-bit content hash and on sha256 (`9184c52a...07e9` on both machines). Its own link trace
  records a link performed under `/home/runner/work/lean-cvc5/`: both machines fetch one
  upstream-linked artifact instead of linking it. `libsmt_Smt.so` (sha256 `84b8a81d...dc13`
  remote, `87885c34...a055` local) and `libauto_Auto.so` (`65ba84ce...d4e4` remote,
  `0e2fc935...319b` local) are linked on each machine.
- **Agreement on those two hashes is exactly sufficient at the key level.** Substituting the
  remote's `libs` subtree into the local recompute folds to `f06271cf338d8065`, the remote's own
  key.
- **Why the two libraries differ is not established.** A dynlib's own `.so.trace` records its
  link inputs and its link command, so comparing the two machines' link traces separates a
  compile-level divergence from a link-level one in one step. The remote probe brings those
  link traces home (below).

`toolchain_trace_cross_machine_diff`, run on these two input trees, reproduces the table: it
names exactly `libsmt_Smt.so` and `libauto_Auto.so` with both hash pairs and does not name
`libcvc5_cvc5.so`. The two trees are embedded in the replay-gate suite as fixtures, so the
comparison stays re-derivable after the run evidence it was read from is gone.

**The worked tier-3 example is a source edit.** On a refused replay of this same control, the
local-staleness comparison reported the module's stored source hash as `0fb8d22ffde46adb` against
a fresh `47b7b2c1c8174ed5`, inside a stored key of `1d8fc34e1a2c893e`. `Hash.ofText` applied to
the two committed versions of the file reproduces both values: `0fb8d22ffde46adb` is the hash of
the file's earlier committed content, `47b7b2c1c8174ed5` of its current content. The stored
trace was built before the file changed. Comparing the working file against `HEAD` shows
identical bytes and is beside the point -- the comparison that matters is against the content
the stored trace was built from. Tier 3 is therefore a real refusal shape and a **local
staleness** shape; it is not a cross-machine cause, and the remote computes the identical source
hash (the table above).

**Not specific to one target.** The dynlib set is a property of the dependency closure, not of
which module is named as the offload target: a second control module built from the same pinned
dependencies carries the identical three `import dynlibs` members, and any target whose import
closure crosses the same native dependencies is exposed the same way.

**An earlier round trip's per-key comparison agrees with this.** Of 31 wanted artifact mappings
on a real round trip through the deployed transport, exactly one key matched a returned payload:

| module | remote key | local key | payload | verdict |
|---|---|---|---|---|
| a module carrying the dynlib set | one key | a different key | one shared `.ltar` | **MEASURED -- output byte-identical on both sides; only the key differs** |
| a sibling module, same shape | one key | a different key | never materialized locally | out-of-date, no payload to compare |
| a module with NO native dependency | one key | the SAME key | the shared `.ltar` | **MEASURED -- the only key that matched** |

The content transport is faithful -- a direct `cmp` of the shared `.ltar` confirmed byte-identity
while the keys indexing into the cache differed -- and the one module that matched is the one
whose trace carries the nil hash for `import dynlibs`. That contrast alone left two co-varying
candidates standing (the dynlib members and a dependency's `:importArts`); the direct trace
comparison above is what separates them, and it names the dynlib members.

**A local self-consistency check does not bear on this.** A module's recorded `import dynlibs`
hashes can match the consuming machine's own current `.hash` sidecars exactly. That is a
local-trace-against-local-sidecar check, establishing only local self-consistency; it is
structurally incapable of detecting a cross-machine divergence.

**The replay ceiling, stated conditionally.** The content transport is faithful. A target whose
import closure crosses a dependency whose shared library is linked separately on each machine
CANNOT replay across differently-provisioned hosts unless that member either agrees on both
sides (pinning, below) or is dropped from the key (`platformIndependent`, next).

### What the remote probe captures

Everything the comparison above needs from the solving machine is gone once that machine is
destroyed, so `solver-offload-run.sh`'s build step runs a bounded remote probe
(`lib/solver-offload-remote-probe.sh`) unconditionally after the build, on success as well as on
failure, and preserves its output under the `remote-build-probe` label. For the native set it
records, per dynlib: a sha256 digest (`so-digests.txt`), Lake's own content hash read from the
`.so.hash` sidecar (`so-lake-hashes.txt`, the value a consuming module's `import dynlibs` entry
records), and the library's own link trace (`so-traces/<package>/<lib>.so.trace`, indexed in
`so-link-traces.txt`).

The dynlib set is resolved as the **union** of two sources, neither naming a library: the
`.so` strings the captured module traces carry, and the libraries found by globbing
`<repo>/.lake/packages/*/.lake/build/lib/*.so` and `<repo>/.lake/build/lib/*.so`. The trace scan
alone is not enough: under `platformIndependent = true` a module's trace records `import dynlibs`
at the nil hash and names no member, so a capture resolved from traces alone comes back empty
for exactly the modules whose key has stopped covering the native set -- measured on a real run
under the flag, whose `so-paths.txt` and `so-digests.txt` were both zero bytes. The glob also
reaches a library no control's trace names (`libQq_Qq.so`). A dynlib with no sidecar or no link
trace is named by a `[WARN]` line inside the evidence, never dropped.

Module traces are captured twice: flat (`traces/`, basename only) and path-preserving
(`traces-by-path/lib/lean/<Module/Path>.trace`). The flat copy cannot hold two modules that share
a basename and cannot be addressed by a dotted module name; the cross-machine diagnostic reads
the path-preserving copy and uses a flat one only when that trace itself names the module.

### `platformIndependent`: the mechanism adopted for the real controls

Setting `platformIndependent = true` on a library makes Lake build each of its modules' keys
with a nil `libs` subtree in place of the real one: `Lake/Build/Module.lean`'s `some true` arm
adds `nilLibTrace` (`import dynlibs`, `package external libraries`, `module dynlibs` and
`module plugins`, each at the nil hash `00000000000006bb`) where the other two arms add the
library trace. The key then does not cover the native set at all.

**Adopted in the consuming repository.** That repository carries the flag on its control
libraries under an owner ruling recorded there. This note records the mechanism and what it
asserts; it makes no soundness ruling of its own.

**What it gives for one real control.** The remote trace in the table above, with its
`import dynlibs` entry replaced by the nil hash, folds to `2d29b0f688fbcfc6` -- exactly the key
the consuming machine's gate recomputes for `Reach` under the flag. A remote build under the
flag from the same commit therefore computes the key the consuming machine looks up. This is a
prediction from a fold that reproduces Lake's own keys, not an observation of a flagged remote
build; where the observation is read from is stated below.

**It must be set on both sides.** With the flag on the solving side only, the solving side files
its artifact under the nil-`libs` key and the consuming side looks up a key that lists members;
the replay is refused (replay-gate suite, case (xi)). The cross-machine diagnostic reports this
shape once, as a one-sided flag, instead of listing each member as absent on one side.

**The assertion, in the form the measurements support.** Lake states the contract in the option's
own documentation: "There is no check for correctness here, so a configuration can lie and Lake
will not catch it." What the flag asserts for these controls is narrower than independence from
the solver. The solver binary is the same binary on both machines -- `libcvc5_cvc5.so` matches on
sha256. What differs is `libsmt_Smt.so` and `libauto_Auto.so`: Lean-compiled tactic and
reconstruction code, linked on each machine from the same pinned sources. The flag asserts that
a control's result does not depend on **byte-level differences between two links of the same
Lean modules**.

**What stands in for the omitted inputs.** Because the key omits the native set, agreement of
that set's sources is checked separately, by the consuming repository's own pin gate
(`scripts/check-pins.sh`, existence-gated): on the remote after the build, joined so a refusal
fails the build step, and locally after the replay gate, blocking the `verify` step. Under
pinning the key covers the native set truthfully; under the flag the key omits it and the pin
gate carries that weight.

**What a control artifact carries, and why output equality is not evidence here.** A `sat trace`
command leaves nothing in the module's environment. Two builds of this one control -- from two
different versions of its source carrying different numbers of traces, on two machines with
different dynlibs -- recorded identical output hashes for every artifact (`29e03f796c82e761.olean`,
`6a54fe50fe051ad8.olean.private`, `07c28c48bea6e79f.olean.server`, `53c2cea5e31ade9f.ilean`,
`15d883017e9886b4.ir`, `1b6d60e552b6fb77.c`). A control's artifact carries no verdict, so
byte-equal output across two machines says nothing about whether the two machines reached the
same verdicts, and is not evidence for the flag's assertion or against it. The verdict lives in
two places only: the existence of a cache mapping from the key to an artifact, and the replayed
log. The local toolchain checks that its own recomputed key maps to a returned artifact; it does
not re-derive a verdict from the artifact. The key is the entire trust anchor, which is why what
the key covers matters.

**The discriminating measurement.** Per-command verdict agreement between a remote build and a
local build of the same source under the same pins, over the whole suite, the refuted variants
included (the modules whose expected outcome is a refutation). One flipped verdict falsifies the
assertion; agreement over every control, negatives included, supports it. It needs no rental of
its own: a completed remote suite run brings home the module traces whose `log` arrays carry the
verdict lines.

### Where a replay is read from

That a real control's transported artifacts replay is an observation, and it is read from a run
record, never inferred from the key-agreement prediction above. A real run appends `verify` to
its `run.json` `steps[]` only after all three of: the replay gate exited 0, the pin gate passed
(where the repository has one), and the corroborating build ran with a clean process census.
This note asserts no particular run.

Two properties of the record bound what a `verify` entry means:

- **A `--dry-run` invocation marks every step, `verify` included, without running a gate**, and
  the record carries no field saying it was a dry run. A dry-run record is recognizable by its
  `remote-build-probe` evidence, whose `so-digests.txt` names the stand-in's `libFakeDryRun.so`,
  and by `build` through `verify` sharing one timestamp. A `verify` entry is a witness only on
  the record of a real run.
- **Every outcome of the real-build/census arm preserves its evidence, under a label naming
  which outcome produced it.** A refused replay gate preserves its output, its mappings, the
  returned staging tree and the diagnostic under `verify-gate-failure`; a refused pin gate
  preserves its log under `verify-pin-gate-failure`; a corroborating build that itself fails
  preserves the gate output, gate mappings, pin log, build log and census result under
  `verify-corroborating-build-failure`; a census hit preserves the same five under
  `verify-census-hit`; and a clean pass -- gate, pin gate, and census all clear -- preserves the
  same five under `verify-pass`. Five distinct labels, so a reader of `run.json`'s `evidence[]`
  array can tell a pass from each of the four failure shapes.

### Seed-pinning: designed, verified on a synthetic pair, untaken

The alternative to dropping the native set from the key is making it agree. It is recorded here
as a design with a synthetic verification, not as something the transport does.

**What must agree.** Exactly two recomputed inputs for the real controls, both content hashes of
dependency dynlibs read from `.so.hash` sidecars. Nothing in the root package and nothing in the
Lean-only closure.

**The shape.** Both machines hold the same dynlib bytes, by linking them once and distributing
them through Lake's own artifact cache, in the direction **consuming machine to solving
machine**, **before the solving machine's cold dependency build**:

1. On the consuming machine, stage the dependency packages' job outputs
   (`lake build -o <map> --package <dep> <Lib> <Lib>:shared`, then `lake cache stage`). The
   mappings include `.o` and `.so` job outputs, not only module `.ltar` bundles.
2. On the solving machine, place them in the cache before its dependency build.
3. The solving machine's dependency jobs compute the same job keys, find the mappings, and
   unpack instead of compiling and linking.
4. Its root modules then record the consuming machine's dynlib hashes, so the returned key is
   the key the consuming machine recomputes -- with no flag, and with a key that stays a
   truthful statement of what the module was elaborated against.

**Verified on a synthetic pair.** A dependency with `precompileModules = true`, linked
differently on the two sides from identical source (the pair of replay-gate cases (ix)-(xi)).
After seeding, the solving side's build log reads `Unpacked Dep.Basic`, `Unpacked Dep`, then
builds only the root; both sides' `libdep_Dep.so` have the same sha256; the root module's key is
equal on both sides; and an ordinary stage, unstage and gate round trip exits 0 with
`All targets up-to-date`. The recipe, each side with its own `LAKE_CACHE_DIR` and the cache
environment set: on the consuming side, in the dependency's directory, `lake build Dep Dep:shared`,
`lake build -o <depmap> --package dep Dep Dep:shared`, `lake cache stage <depmap> <seed>`; on a
fresh solving side, `lake cache unstage <seed>` **run in the dependency's own directory**, then
in the root's directory `lake build -o outputs.jsonl --package root Root`; then the usual round
trip back.

**Three constraints the verification exposed.**

- *Cache scope.* `lake cache unstage` files mappings under the workspace root package's scope.
  Unstaged from the root package's directory, the seed lands under `outputs/root/`, the
  dependency's lookups under `outputs/dep/` miss, the solving side links its own library, and
  the gate refuses -- silently, with every command exiting 0. On a git dependency, running
  `unstage` in the dependency's directory has side effects of its own, so an implementation
  would more likely place `outputs/<scope>/<key>.json` and `artifacts/<hash>.<ext>` directly.
- *A saved trace is consulted before the cache.* A warm snapshot already carries its own
  dependency traces, so a seed applied to a warm machine is ignored. The seed has to precede the
  cold dependency build, which places it at snapshot creation, and the snapshot is then valid
  only for a consuming machine holding that dynlib set -- so the fingerprint recipe would have
  to cover the native digests, under a new recipe version.
- *The shared facet.* `lake build <Lib>` alone does not build the library's own shared object
  (`lib<pkg>_<Lib>.so`), and a seed staged from it lacks that file. The seed's target list must
  name `<Lib>:shared`.

**Two questions open on a real pair.** Whether the dependency `.o` and `.so` job keys agree
across the two machines -- if they do not, the seed is missed with no error, and the remote link
traces the probe captures answer it. And whether a library linked on the consuming host loads
into the solving host's Lean process: the dynamic sections are host-neutral as far as the local
files show; loading has not been tried.

**Cost.** One snapshot rebuild on a rented machine: one cold dependency build (the duration in
"The Warm Image" above), inside one billed hour at 0.4431 USD for `ccx43`/`hel1`
(`offload-pricing.json`, `read_at` 2026-12-09), plus the implementation in
`solver-offload-snapshot.sh` and the fingerprint library with a digest-equality refusal before
the solve.

**Rejected on its merits: rewriting keys on arrival.** Since a returned `.ltar` is key-free, the
consuming side could rewrite each returned mapping's key to its own recomputed key after
checking that the remote and local traces differ only in dynlib members. It rents nothing and
needs no lakefile change. It also makes the same assertion the flag makes, but inside the
transport where a reader of the consuming repository cannot see it, and it files an artifact
under a key that never described its inputs.

**The module-set divergence is a separate, excluded cause, named so a reader rules it out
first.** A target resolved as a filesystem glob over a `.gitignore`d directory, against a
transport that ships only the committed tip as a git bundle, has its two sides resolve DIFFERENT
module sets under one target name, by construction -- committing a subset of the generated
modules cannot make the two sides agree, and this is a different cause with a different fix
(generating the missing modules from committed seeds on the remote). It is out of scope for the
mechanism this section documents, and a reader should rule it out before reaching for the
per-key mechanism above at all.

### The replay gate

`solver-offload-run.sh`'s `verify` step runs `lake build --no-build -o <scratch> --package
<root_pkg> <target>` inside the same exclusive `flock` the `unstage` step uses, and fails the run
on a non-zero exit. `-o` is required, not optional: Lake refuses `--package` without it
(`error: --package requires -o`). The mappings file is written into the run's own scratch
directory, never into the target repository.

Exit 0 is the replay proof, answered before any job is dispatched. The process census that
follows on the real build is corroboration, not the gate: a sample can only report that it did
not happen to see a solver and cannot exclude a short one. Candidates come from `pgrep -x lean`
and `pgrep -x cvc5` -- exact-name matching rather than `pgrep -f`, which would match the
sampler's own command line and the build invocation itself -- but a candidate counts as a hit
only when it is a DESCENDANT of the corroborating build's own pid: `census_descendant_hits`
(`lib/solver-offload-census-lib.sh`) walks each candidate's `/proc/<pid>/stat` ppid chain up to
that pid, so a Lean language server alive elsewhere on the machine (for example under
lean-lsp-mcp in another session) is never reported as a local re-solve. A hit's pid, immediate
parent, and command line are recorded beside its name, so it is attributable from the run record
alone. The walk's one known blind spot is a descendant that re-parents to init before the walk
runs, which escapes it entirely; the cheaper mechanism that would close it is cgroup v2 (reading
the build's own scope's `cgroup.procs` once per sample, which reports membership independently of
reparenting), which this machine has but which this transport does not use -- the walk was taken
instead because it needs no change to how the corroborating build is launched, and neither `lean`
nor `cvc5` daemonizes away from a `lake build` invocation in practice.

**On a non-zero gate**, the step first classifies the gate's own failure list
(`toolchain_gate_failure_class`): a list naming no module of the repository is the fourth shape
above, reported as a gate that could not be evaluated; anything else is a refused replay. It
then calls one library entry point, `toolchain_replay_refusal_diagnostic` (in
`lib/solver-offload-toolchain-lib.sh`), under the same lock the gate held, and preserves that
output with the rest of the refusal evidence. For each module of the repository the failure list
names -- never assuming the refusal names the invocation's own target, since a refusal can name
any module in the import closure -- it prints:

- the **local staleness** comparison, where a local stored trace exists; and
- the **cross-machine** comparison of the remote build's trace, resolved from the run record's
  `remote-build-probe` evidence, against the local recompute. Path-bearing leaf keys are
  normalized first (a dynlib to its path below `.lake/packages/`, the module's own source to its
  module path), because the two machines' absolute prefixes differ and an unnormalized
  comparison reports every path-keyed input as absent on one side. Each difference is classed as
  a native dynlib content hash, a dependency's import artifacts, the module's own source (the
  two sides built different source), a one-sided `platformIndependent` flag, or unclassified;
  agreement on every input and on the key is stated explicitly.

**A module never built locally** has no trace, and Lake writes the recomputed
`<module>.trace.nobuild` only where a trace file already exists. The entry point creates an
empty placeholder `<module>.trace` for each such module, re-runs the gate form once, reads the
sidecars Lake then writes -- the full recomputed `inputs` tree and the local key, with nothing
built -- and removes every placeholder, every sidecar it caused and every directory it created,
under an exit trap. It never touches a trace that already existed. Every line is labelled by
comparison, and nothing the diagnostic does can change the gate's verdict, which always stands
on its own.

`tests/test-solver-offload-replay-gate.sh` is the negative control that keeps the gate honest.
With real `lake` and no Lean dependency download it reproduces the three refusal tiers across a
four-surface workspace (cases (i)-(iv) for tier 1's presence, (v) for tier 2, (vi) for tier 3),
and two models of a cross-machine dynlib divergence, which are not interchangeable:

- **A different rebuild** (cases (vii)/(viii)): the dependency is rebuilt on the local side from
  different source. Its `.so` and its exported `.olean` artifacts both change, so the root
  module's `import dynlibs` member and its `importArts` input move together -- tier 2 rides
  along with tier 1. A module carrying the dynlib member refuses while a sibling carrying none
  replays, and the refused module's own compiled output is byte-identical before and after.
- **A different link of the same source** (cases (ix)-(xi)): one side's dependency library alone
  carries `weakLinkArgs = ["-Wl,--build-id=..."]`. Lake excludes weak arguments from the trace,
  so the two sides differ in the linked `.so` bytes and in nothing else -- equal `importArts`,
  equal source hash, byte-identical root `.olean`, one differing dynlib input. This is the shape
  that fires on a real control, with nothing riding along. Case (ix) is the refusal, (x) the
  flag on both sides (replays, the flagged trace carrying `import dynlibs` at the nil hash), and
  (xi) the flag on the solving side only (refused), which is what shows (x) passes because of
  the consuming side's flag.

The same suite unit-tests both comparisons: local staleness against synthetic trace pairs;
cross-machine against the real control's embedded input trees, against the link-divergence pair
through the shipped probe (a never-built module, the build directory left as found), and against
two real gate failure lists that must classify differently.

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
