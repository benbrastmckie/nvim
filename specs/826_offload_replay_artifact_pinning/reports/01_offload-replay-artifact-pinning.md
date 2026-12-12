# Research Report: Task #826

- **Task**: 826 - Make a transported solve replay locally on a real control (offload replay artifact pinning)
- **Started**: 2026-12-12T18:05:31Z
- **Completed**: 2026-12-12T18:26:19Z
- **Effort**: ~25 minutes of agent time; $0.00 rented; no solve run in either place
- **Dependencies**: None declared. One live cross-repository dependency found: the consuming
  repository's task 39 (`/home/benjamin/Projects/Sapience/sapience-hackathon`), currently
  implementing and currently holding a rented machine.
- **Sources/Inputs**:
  - `~/.local/state/solver-offload/runs/task808-run{1,2,3c}/evidence/{remote-build-probe,verify-gate-failure}/`
    (remote `Reach.trace` and `Expect.trace`, `so-digests.txt`, `verify-gate.out`, staged
    `outputs.jsonl`) and `run-20261211T195406Z-1253823/evidence/verify-gate-failure/`
  - `/home/benjamin/Projects/Sapience/sapience-hackathon`: `lakefile.toml`, `docs/offload.md`,
    `.lake/build/lib/lean/LogosAgentSystems/SF1/Controls/{Reach,Expect}.trace{,.nobuild}`,
    `.lake/packages/{smt,auto,cvc5,Qq}/.lake/build/lib/*.so{,.hash,.trace,.rsp}`, git history,
    `specs/039_*/{.decisions.json,reports,notes,handoffs}`, `specs/041_*/{.decisions.json,notes,summaries}`
  - Lake v4.35.0 source shipped in the toolchain:
    `~/.elan/toolchains/leanprover--lean4---v4.35.0/src/lean/lake/Lake/Build/{Common,Module,Trace}.lean`,
    `Lake/Config/{LeanConfig,Monad,Package}.lean`, `include/lean/lean.h`
  - The toolchain-wide Lake artifact cache, `~/.elan/toolchains/leanprover--lean4---v4.35.0/lake/cache/`
  - Source store: `agent-system/extensions/solver/scripts/{solver-offload-run.sh,lib/solver-offload-toolchain-lib.sh,lib/solver-offload-remote-probe.sh,tests/test-solver-offload-replay-gate.sh}`,
    `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`
  - Prior rounds: `specs/807_offload_replay_gate_real_control_refusal/{summaries,handoffs}`,
    `specs/808_offload_remote_solve_slowdown_unaccounted/records/variance-campaign.jsonl`
  - Three scratch experiments on synthetic Lake workspaces (real `lake build` under the pinned
    toolchain, isolated `LAKE_CACHE_DIR`), recipes in the Appendix
- **Artifacts**: `specs/826_offload_replay_artifact_pinning/reports/01_offload-replay-artifact-pinning.md`
- **Standards**: status-markers.md, artifact-management.md, tasks.md, report-format.md
- **Landing Target**: a library module plus a document section, both in the solver extension's
  source store -- `agent-system/extensions/solver/scripts/` (the verify step's diagnostic, the
  remote probe, the replay-gate negative control) and
  `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` ("Cross-Machine
  Freshness").

## Executive Summary

- **The tier that fires on a real control is tier 1, and it is now measured directly rather than
  by elimination or inversion.** For `LogosAgentSystems.SF1.Controls.Reach`, the remote trace
  captured by the build probe and the locally recomputed trace agree on every input except two
  members of `libs / import dynlibs`: `libsmt_Smt.so` (`296109e3aaa73869` remote,
  `c8f8de6e29e5bc92` local) and `libauto_Auto.so` (`6fc04ba60366fd22` remote, `1fba1ebee78d0403`
  local). `libcvc5_cvc5.so`, `Veil:importArts`, both `Expect` meta-import inputs and the source
  hash all agree.
- **Four premises of the task description do not hold against live state.** The owner ruling on
  `platformIndependent` exists and the flag is committed in the consuming repository; the tier-3
  example is a source edit, not a mismatch over identical content; Lake's job count is a fixed 8,
  not `nproc`, and `taskset` does not cap it; and three of the four evidence-bearing
  `verify=FAIL` records never reached the target module at all.
- **Under the committed flag the real control's keys already agree by construction.** The
  remote `Reach` trace with the nil `libs` subtree substituted folds to `2d29b0f688fbcfc6`,
  exactly the key the local gate recomputes under the flag. What has never been observed is a
  rented run under the flag returning an artifact that replays; the consuming repository's task
  39 has that run in flight right now.
- **Artifact-set pinning is feasible without the flag, shown on a synthetic pair.** Seeding the
  consuming side's dependency outputs into the solving side's cache before its dependency build
  makes the solving side unpack instead of link, yields a byte-identical `.so`, an identical
  root-module key and a replay-gate exit 0. Two things remain unverified on the real machine
  pair, and both need either a rental or one more captured file.
- **Three transport-side defects surfaced that hold under either mechanism**: the verify step's
  per-input diagnostic compares local against local and has nothing to read for a module that
  was never built locally; the remote probe's dynlib capture goes empty under the flag; and the
  gate does not distinguish an unbuilt consumer dependency closure from a refused replay.
- **Recommendation**: take the flag as the mechanism of record for this consumer, land the
  transport-side instruments and the synthetic coverage here, witness the gate from the
  consuming repository's own run rather than a second rental, and record seed-pinning as a
  designed, synthetically verified, untaken option. This is raised as a non-blocking decision.

## Context & Scope

The task asks for five things: name the tier that fires on one real control, design the pinning
shape against it, cost out `platformIndependent`, extend the synthetic control to the shape that
fires, and land a mechanism with the gate passing. This round covers the first four at research
depth and establishes what the fifth now depends on.

Constraints honoured. No machine was rented, provisioned, reaped or touched. No solve ran
locally or remotely. Nothing in the consuming repository was modified: every read there was
read-only, and no `lake` invocation was run inside it. The synthetic experiments ran in the
session scratchpad against scratch `LAKE_CACHE_DIR` directories, so the toolchain-wide artifact
cache was neither read nor written by them.

One live rental belongs to another session and was left alone: run
`t39-controlsgen-1797096728` (owner `830343df-3703-477d-909d-f649cb59e811`, server `180281714`,
`ccx43`/`hel1`, target `ControlsGenerated`), opened 2026-12-12T17:32:08Z, last marked `sync` at
17:33:16Z and not closed when last read at 18:22Z. It is the consuming repository's task 39
relaunch. A second rental of a control from this task while it runs would be the solve-in-both-
places failure the standing policy names.

## Findings

### 1. Premise check

Each claim the description asserts about current state, checked against live state.

| # | Description's claim | Verdict | Evidence |
|---|---|---|---|
| 1 | `platformIndependent = true` is not authorized and awaits an owner ruling | **Refuted** | `sapience-hackathon/specs/039_control_artifact_replay_key_agreement/.decisions.json`, entry of 2026-12-12T00:25:29Z: "Set platformIndependent = true on the ten control lean_lib entries, relying on the existing per-run cvc5/Veil/toolchain pin gate". Committed as `72a2137` (2026-12-11 16:42:36 -0800); `lakefile.toml` at `HEAD` `7f208c0` carries the flag on nine control libraries. The ruling predates this task's description (recorded 2026-12-12T08:48:25Z) by over eight hours. |
| 2 | A tier-3 refusal carried stored `0fb8d22ffde46adb` against fresh `47b7b2c1c8174ed5` "on byte-identical content" | **Refuted as stated** | `0fb8d22ffde46adb` is `Hash.ofText` of `Reach.lean` at commit `3a09b05`; `47b7b2c1c8174ed5` is `Hash.ofText` of the same file at `9dd1254` (= `HEAD`). The stored trace (built 2026-12-11 01:01 -0800) predates `9dd1254` (11:41 -0800), which appended five traces and changed one assertion. See Finding 3. |
| 3 | The enclosing `depHash` read `1d8fc34e1a2c893e` stored against `a1ddd00c04e0d393` fresh | Stored value confirmed; fresh value not reproducible now | Local `Reach.trace` still carries `1d8fc34e1a2c893e`. The current `.trace.nobuild` reads `2d29b0f688fbcfc6`, because it was written after the flag landed. `a1ddd00c04e0d393` [CARRIED-UNVERIFIED: task description / `cloud-offload.md` "Worked tier-3 example"]. |
| 4 | The staging and `.ltar` transport is faithful; the payload arrives intact and the keys disagree | **Confirmed for `Reach`** | The staged key `f06271cf338d8065` equals the remote trace's own `depHash`; the local fold of the remote trace reproduces it. |
| 5 | Lake takes its job count from `nproc`; a `taskset`-constrained build may cap jobs | **Refuted** | `sapience-hackathon/docs/offload.md`, "What bounds a rented build's concurrency" (commit `7f208c0`): 8 concurrent `lean` children on a 24-core machine and still 8 under `taskset -c 0-3`; `LEAN_NUM_THREADS` on the `lake` process bounds the count exactly [CARRIED-UNVERIFIED: that section; not re-run here]. See Finding 10. |
| 6 | `-j`, `--jobs=4`, `--jobs 4` are each rejected by the pinned Lake | Consistent with the same section | [CARRIED-UNVERIFIED: `sapience-hackathon/docs/offload.md`, same section] |
| 7 | Every remote run on record reports `verify=FAIL` -- the replay gate refusing the transported artifacts | **Half refuted** | Four runs carry `verify-gate-failure` evidence. One (`run-20261211T195406Z-1253823`, `ControlsGenerated`) is a refused replay. Three (`task808-run1`, `-run2`, `-run3c`, `ControlsReach`) failed on an unbuilt consumer dependency closure and never evaluated the target. See Finding 4. |
| 8 | The consuming repository's replay-key task is PARTIAL and parked on the concurrency question | **Stale** | Task 39 there is `implementing` (lock holder acquired 2026-12-12T17:23:45Z, dispatch 21, holder pid alive when checked), 9 of 11 phases closed, with the rented relaunch in flight. |
| 9 | The widened fingerprint does not pin the built native artifacts | Confirmed | `lib/solver-offload-fingerprint-lib.sh` (`FINGERPRINT_RECIPE_VERSION=1`) and `cloud-offload.md`, "What this does not claim". |

### 2. The tier that fires, with the hashes that differ

The instrument is a direct comparison of two full `inputs` trees for one real control, at zero
cost: the remote `Reach.trace` the build probe brought home on `task808-run3c` (built on a
Hetzner `ccx43` from commit `d024ba0`, before the flag), against the local `Reach.trace.nobuild`
and the local `Reach.trace`. No hash inversion is involved. All three `task808` captures carry
the same remote `depHash` and outputs.

| Input | Remote (`task808-run3c`) | Local | Agrees |
|---|---|---|---|
| `Veil transitive imports (public)` | `9c40767be0f2bc03` | `9c40767be0f2bc03` | yes |
| `Veil:importArts` | `555900cbde64a00d` | `555900cbde64a00d` | yes |
| `Controls.Expect transitive imports (meta)` | `00000000000006bb` | `00000000000006bb` | yes |
| `Controls.Expect:importArts (meta)` | `86c5f24d7f62e67c` | `86c5f24d7f62e67c` | yes |
| `import dynlibs / libsmt_Smt.so` | `296109e3aaa73869` | `c8f8de6e29e5bc92` | **no** |
| `import dynlibs / libcvc5_cvc5.so` | `26547c7ed1e8e936` | `26547c7ed1e8e936` | yes |
| `import dynlibs / libauto_Auto.so` | `6fc04ba60366fd22` | `1fba1ebee78d0403` | **no** |
| Lean toolchain | `407ce514b71d5a10` | `407ce514b71d5a10` | yes |
| `Reach.lean` source | `47b7b2c1c8174ed5` | `47b7b2c1c8174ed5` (fresh recompute) | yes |
| options, `isModule`, `Module.name`, `Package.id?`, `leanArgs` | -- | -- | yes, all five |
| `depHash` | `f06271cf338d8065` | `2d29b0f688fbcfc6` under the flag | -- |

The local dynlib values are the unflagged local `Reach.trace`'s, and equal the current `.so.hash`
sidecars. Three consequences:

- **Tier 1 fires, and only tier 1.** Tier 2 is excluded by direct observation for this control:
  every `importArts` and `transitive imports` entry is equal. This closes the item
  `cloud-offload.md` records as "NOT INDEPENDENTLY EXCLUDED", and agrees with the consuming
  repository's own two-equation inversion for `ControlsGenerated` (its report names the `libs`
  subtree and refutes `Veil:importArts`).
- **Two of the three dynlibs moved, not all three.** The consuming repository's report left the
  per-library split open. `libcvc5_cvc5.so` agrees on both Lake's 64-bit hash and sha256
  (`9184c52a...07e9` locally and in all three remote `so-digests.txt` files). Its link command in
  its own `.so.trace` ran under `/home/runner/work/lean-cvc5/`, so both machines fetch one
  upstream-built artifact rather than linking it.
- **A reimplemented fold reproduces Lake's `depHash` exactly** on five of five traces tried
  (local `Reach.trace`, local `Reach.trace.nobuild`, local `Expect.trace`, remote `Reach.trace`,
  remote `Expect.trace`). Substituting the remote `libs` subtree into the local recompute yields
  `f06271cf338d8065`, the staged key: agreement on those two hashes is exactly sufficient at the
  key level.

Why the two libraries differ is not established. Locally neither embeds a host path: no
`/home/`, `/nix/store` or `/root/` string, no `RUNPATH`, and `NEEDED` entries limited to
`libc.so.6`, `libpthread.so.0`, `libdl.so.2`, `libm.so.6`; both report `Linker: LLD 23.1.0` from
the toolchain's bundled clang. Link-object order follows import order, not directory order, so
filesystem enumeration is not the cause. The remote's own `lib*.so.trace` files, which list every
link object's content hash, were never captured; they would separate a compile-level divergence
from a link-level one in one comparison.

### 3. The tier-3 example is ordinary local staleness

`Hash.ofText` was reimplemented (MurmurHash64A, seed 11, mixed into `Hash.nil = 1723`) and
checked against two files whose hashes Lake itself recorded (`Reach.lean` -> `47b7b2c1c8174ed5`,
`Expect.lean` -> `347446c76dc79afa`). Applied to `git show 3a09b05:.../Reach.lean` it returns
`0fb8d22ffde46adb`, the "stored" value of the worked example.

So the stored trace was built from the previous committed version of the file, and the fresh
recompute hashes the current one. The earlier check that found "byte-identical content" compared
the working file against `HEAD`, which is true and beside the point: the comparison that matters
is against the content the stored trace was built from. Tier 3 is real as a refusal shape and is
correctly modelled by case (vi) of the negative control. It is not a cross-machine cause, and
the remote computes the identical source hash.

### 4. Three of four evidence-bearing gate failures never reached the target

`verify-gate.out` for `task808-run1`, `-run2` and `-run3c` is the same in all three: one
`out-of-date` line, for `cvc5/cvc5Enums`, then seven `no such file or directory` errors for
`.lake/packages/cvc5/cvc5-Linux-x86_64-static/lib/lib{cadical,cvc5,cvc5parser,gmp,gmpxx,picpoly,picpolyxx}.a`.
The consuming tree for those runs was a scratch clone,
`/tmp/claude-1000/s/603830884813/scratchpad/sf1-pinned`, whose `cvc5` package is cloned and has no
`.lake/build/lib` at all. The gate stopped in the dependency closure. The gate's own mappings
file holds a single key, `Expect`'s.

`variance-campaign.jsonl` records all three as "FAIL (expected replay-gate refusal, task 807
territory)". They are a fourth shape -- the consumer's dependency closure is not built -- and
the shipped diagnostic cannot say so: `toolchain_trace_input_diff` is handed `cvc5/cvc5Enums` and
`libcadical` as if they were modules. Only `run-20261211T195406Z-1253823` (88 `out-of-date`
lines over `Controls.Generated.*`) is a refused replay in the sense the description means.

### 5. State of the flag, and what it gives for the real control

- **Mechanism, read from source.** `Lake/Build/Module.lean:606-614`: the `some true` arm adds
  `nilLibTrace` in place of the real `libs` trace. `Lake/Config/LeanConfig.lean:235-256` carries
  the docstring, including "There is no check for correctness here, so a configuration can lie
  and Lake will not catch it".
- **Key agreement for `Reach`, by the validated fold.** The remote trace with all four `libs`
  children set to `00000000000006bb` folds to `2d29b0f688fbcfc6`. The local gate, run under the
  committed flag, wrote `depHash 2d29b0f688fbcfc6` into `Reach.trace.nobuild` with
  `import dynlibs` at the nil hash. A remote build under the flag from the same commit will
  compute the same key. This is a prediction from a model that reproduced five of five real
  keys, not an observation of a flagged remote build.
- **What is still unobserved.** No rented run under the flag has completed and returned an
  artifact. The local toolchain cache holds no entry for `2d29b0f688fbcfc6`. Whether key
  agreement is sufficient for the gate to pass on a real control, and whether a replay reprints
  the module's verdict output, are both open and are the consuming repository's task 39 phases
  5 and 6.
- **The ruling's own obligation is half-discharged.** That task records that the local hop's
  pin gate asserts while the remote hop's ran before the dependency closure existed
  [CARRIED-UNVERIFIED: `sapience-hackathon/specs/039_.../handoffs/phase-5-handoff-20261212T105302Z.md`].
  The source store has since gained an `&&`-joined pin gate after the remote build (commit
  `5db085639`).

### 6. The soundness question: what the evidence can and cannot discriminate

The description frames the flag as asserting "a control's olean does not depend on the solver
binary that elaborated it". The measurements sharpen that in three ways.

- **The solver binary is the same binary on both machines.** `libcvc5_cvc5.so` matches on sha256
  across the pair. What diverges is `libsmt_Smt.so` and `libauto_Auto.so`: Lean-compiled tactic
  and reconstruction code from the same pinned sources. The assertion the flag actually needs is
  narrower than the one feared -- independence from byte-level differences between two links of
  the same Lean modules, not independence from the solver.
- **Verdict transcripts agree across the pair, on a small sample.** The remote and local `Reach`
  builds share 19 commands at unshifted line numbers (880 to 1031). All 19 report "Satisfying
  trace found". For the 18 whose source text is identical, the full replayed message -- the
  instantiation and every printed state of the model cvc5 returned -- is byte-identical between
  the NixOS build and the Ubuntu build. The 19th is the command whose assertion `9dd1254`
  changed. This is n=18 within one control, all positive verdicts.
- **Olean byte-equality is not a discriminator, and should stop being cited as one.** The remote
  `Reach` build (new source, 33 traces, remote dynlibs) and the local one (old source, 28 traces,
  local dynlibs) record identical output hashes: `29e03f796c82e761.olean`,
  `6a54fe50fe051ad8.olean.private`, `07c28c48bea6e79f.olean.server`, `53c2cea5e31ade9f.ilean`,
  `15d883017e9886b4.ir`, `1b6d60e552b6fb77.c`. A `sat trace` command leaves nothing in the
  environment: the trace names occur zero times in the local `.olean` and `.olean.private`. A
  control's artifact therefore carries no verdict at all. The verdict lives in two places only:
  the existence of a cache mapping from the key to the artifact, and the replayed log.

That last point bounds what "witnessed by the local toolchain" can mean for these controls
under either mechanism. The local toolchain checks that its own recomputed key maps to a
returned artifact; it does not re-derive a verdict from the artifact. The key is the entire
trust anchor, which is why what the key covers matters and why the two mechanisms differ: under
pinning the key covers the native set truthfully; under the flag it omits it and a separate pin
gate stands in.

**The discriminating measurement, named.** Per-command verdict agreement between a remote and a
local build of the same source under the same pins, over the whole suite and including the
seeded-failure variants (the `...Refuted` modules, where the expected outcome is a refutation).
One flipped verdict falsifies the assertion; agreement over all controls, negatives included,
supports it. The positive half is partly in hand (18 commands). The negative half is not
measured anywhere. It needs no additional rental: any completed remote suite run brings home
the traces whose `log` arrays carry it.

### 7. The pinning shape, designed against Finding 2

**What must agree.** Exactly two recomputed inputs, both content hashes of dependency dynlibs
read from `.so.hash` sidecars. Nothing in the root package and nothing in the Lean-only closure.

**The shape.** Make both machines hold the same dynlib bytes, by building them once and
distributing them through Lake's own artifact cache, in the direction consuming machine to
solving machine:

1. On the consuming machine, stage the dependency packages' job outputs
   (`lake build -o <map> --package <dep> ...` then `lake cache stage`). The mappings include
   `.o` and `.so` job outputs, not only module `.ltar` bundles.
2. On the solving machine, unstage them into the cache **before its dependency build**.
3. The solving machine's dependency jobs compute the same job keys, find the mappings, and
   unpack instead of compiling and linking.
4. Its root modules then record the consuming machine's dynlib hashes, so the returned key is
   the key the consuming machine recomputes. No flag, and the key stays a truthful statement of
   what the module was elaborated with.

**Verified on a synthetic pair (experiment E2).** A dependency with `precompileModules = true`,
linked differently on the two sides from identical source. After seeding: the solving side's
build log reads `Unpacked Dep.Basic`, `Unpacked Dep`, then builds only the root; both sides'
`libdep_Dep.so` have the same sha256; the root module's key is `c8e8f95bceec6299` on both; and a
normal stage, unstage and gate round trip exits 0 with "All targets up-to-date".

**Three constraints the experiment exposed.**

- *Scope.* `lake cache unstage` files mappings under the workspace root package's scope. Unstaged
  from the root package's directory, the seed landed under `outputs/root/`, the dependency's
  lookups under `outputs/dep/` missed, the solving side linked its own library, and the gate
  refused -- silently, with every command exiting 0. Unstaged from the dependency's own
  directory it worked. On a git dependency that invocation has side effects (Lake printed "no
  previous manifest, creating one from scratch"), so a real implementation would more likely
  place `outputs/<scope>/<key>.json` and `artifacts/<hash>.<ext>` directly; the mapping format
  observed is `{"service":null,"schemaVersion":"2026-02-25","data":"<hash>.so"}`.
- *Ordering.* `getArtifacts?` consults the saved trace before the cache
  (`Lake/Build/Common.lean:569-576`). A warm snapshot already carries its own dependency traces,
  so a seed applied to a warm machine is ignored. The seed has to precede the cold dependency
  build, which puts it in `solver-offload-snapshot.sh --create`, and the snapshot is then valid
  only for a consuming machine holding that dynlib set -- so the fingerprint recipe would need
  the native digests and a version bump.
- *Completeness.* `lake build <Lib>` alone does not build the shared library. The first attempt
  staged no `.so` for it. The seed target list must name the `:shared` facet.

**What is ready on the real consuming machine.** The toolchain cache already holds the two
mappings a seed would carry: scope `smt`, job key `27a42cad22ad8846` -> `c8f8de6e29e5bc92.so`,
and scope `auto`, job key `918c134895df9f2e` -> `1fba1ebee78d0403.so`, both artifacts present.
`libsmt_Smt.so`'s job key also covers `libQq_Qq.so` (`579b50f86058085a`), a fourth dynlib that
appears in no control's `import dynlibs` and that no probe has captured remotely.

**What is unverified on the real pair.**

- Whether the dependency `.o` and `.so` job keys agree across the two machines. If they do not,
  the seed is missed without any error. The remote `lib*.so.trace` files answer this.
- Whether a NixOS-linked `libsmt_Smt.so` loads into the Ubuntu host's Lean process. The dynamic
  sections are host-neutral as far as the local files show; loading has not been tried.

**Cost.** One snapshot rebuild on a rented machine: one cold dependency build of about
1000-1100 s [CARRIED-UNVERIFIED: `cloud-offload.md`, "The Warm Image"], inside one billed hour at
$0.4431 for `ccx43`/`hel1` (`offload-pricing.json`, `read_at` 2026-12-09), against the $5.00
standing ceiling. Implementation touches `solver-offload-snapshot.sh`,
`lib/solver-offload-fingerprint-lib.sh` and their two suites, in addition to everything in the
recommended route.

**A shape rejected on its merits: rewriting keys on arrival.** Since a returned `.ltar` is
key-free, the consuming side could rewrite each `outputs.jsonl` key to its own recomputed key
before unstaging, after checking that the remote and local traces differ only in dynlib members.
It rents nothing and needs no lakefile change. It also makes the same assertion the flag makes,
but inside the transport where a reader of the consuming repository cannot see it, and it files
an artifact under a key that never described its inputs. Not recommended.

### 8. The synthetic control can reach the real shape exactly

The negative control's header records a limit: one machine cannot link two different `.so` files
from identical source, so cases (vii) and (viii) model the divergence with a different rebuild
of the dependency. A different rebuild also changes the dependency's oleans, which is tier 2
riding along with tier 1 -- not what fired.

`weakLinkArgs` removes the limit. Lake documents weak arguments as excluded from the trace, so
`weakLinkArgs = ["-Wl,--build-id=0xdeadbeef"]` on one side's dependency library and nothing on
the other gives (experiment E1a, measured):

| | Side A | Side B |
|---|---|---|
| `Dep.Basic:importArts` | `8590349793024436` | `8590349793024436` |
| root source hash | `d0f31a74e09b67fe` | `d0f31a74e09b67fe` |
| `import dynlibs / libdep_Dep.so` | `8dc8b9760f30d4e2` | `3babfb29118d14d4` |
| `Root/Basic.olean` sha256 prefix | `94cfcfb21b38e3c3` | `94cfcfb21b38e3c3` |
| root module `depHash` | `130873e8b4170f2c` | `c8e8f95bceec6299` |

Stage on A, unstage on B, gate: exit 3. One input differs, the output is byte-identical, and the
divergence comes from the link alone. That is Finding 2's shape with nothing extra.

Two further cases ran on the same pair. With `platformIndependent = true` on the root library on
both sides (E1b), the gate exits 0 and the flagged trace reads `import dynlibs` at the nil hash.
With the flag on the solving side only (E1c), the gate exits 3. E1c is the mutant that shows E1b
passes because of the flag on the consuming side and not for some other reason.

The whole pair builds and runs in seconds, in the same cost class as the existing suite, whose
baseline measured in this round is 26 passed, 0 failed.

### 9. Three transport-side gaps that hold under either mechanism

**The per-input diagnostic compares local against local.** `toolchain_trace_input_diff` diffs
the stored `<module>.trace` against the `<module>.trace.nobuild` beside it. Both are the
consuming machine's. Two consequences:

- It cannot name a cross-machine divergence. On the one real refused replay it would report
  Finding 3's stale source hash where a stale local trace existed, which is how a local source
  edit came to be recorded as a tier of cross-machine refusal.
- For a module that was never built locally -- the ordinary case for an offloaded target -- it
  has nothing to read. `buildAction` writes the `.nobuild` sidecar only `if (<- traceFile.pathExists)`
  (`Lake/Build/Common.lean:313-318`). Measured on the synthetic pair: after a refused gate on a
  never-built root module, the build directory holds neither file.

Both are fixable with what the transport already brings home. The remote trace for every staged
module is in `evidence/remote-build-probe/remote-evidence/traces/`. And an empty placeholder
`<module>.trace` is enough to make `--no-build` write the sidecar: measured, a zero-byte
`Basic.trace` followed by the gate produced `Basic.trace.nobuild` with the full `inputs` tree
and the correct local key (`c8e8f95bceec6299`), building nothing. Remote trace against local
recompute is the comparison Finding 2 did by hand.

**The remote probe goes blind under the flag.** It resolves dynlib members by scanning staged
traces for strings ending `.so` (`lib/solver-offload-remote-probe.sh:87`). A flagged module's
trace has none: zero such strings in a flagged synthetic built trace and in the flagged real
`Reach.trace.nobuild`, against three in the unflagged remote `Reach.trace`. Every run under the
committed flag will return an empty `so-paths.txt` and `so-digests.txt` -- the capture stops
exactly when the key stops covering those files, which is when a record of them matters most.
Enumerating `<repo>/.lake/packages/*/.lake/build/lib/*.so` directly would also pick up
`libQq_Qq.so`.

**An unbuilt consumer dependency closure reads as a refused replay** (Finding 4). The gate's
failure list is the discriminator: no entry names a root-package module.

A smaller item rides along: `cache-env.txt` reads "no readable lean-toolchain or no elan" in all
three `task808` captures, so the three cache environment variables have never been captured from
a real remote.

### 10. The cross-repository prerequisite is settled

The description asks that the concurrency question be settled in the consuming repository before
any rental is considered here. It is, in `docs/offload.md` there (commit `7f208c0`,
2026-12-12 02:34 -0800): default concurrency is a fixed 8 regardless of core count, `taskset`
does not change it, `LEAN_NUM_THREADS` bounds it exactly, and memory rather than cores is what a
whole-suite build exhausts [CARRIED-UNVERIFIED: that section]. The transport's side of the
answer has landed in the source store: `--build-deadline-seconds` with expiry as failure
(`976e73667`) and `--batch-list`, a caller-supplied memory-calibrated partition built one batch
per invocation (`ee0930792`, `9192a4bf0`).

The prohibition on renting is therefore lifted as far as its stated condition goes. It does not
follow that this task should rent: the consuming repository is doing so now, on the same suite.

## Decisions

- **The tier is named from a direct trace comparison, not from the consuming repository's
  inversion.** The inversion is sound and agrees, but it is another record's result on another
  target; the comparison in Finding 2 is this round's own measurement on `Reach`.
- **Tier 3 is reclassified as a local refusal shape**, not a cross-machine cause. The synthetic
  case that models it stays; the account of what fired on the real control changes.
- **The flag is treated as ruled on and adopted**, on the owner's recorded answer. This round
  makes no soundness ruling of its own; it narrows what the assertion is and names the
  measurement that would test it.
- **Seed-pinning is the pinning shape of record**, in the consuming-to-solving direction and at
  snapshot-creation time. Carrying remote-linked libraries into the live local `.lake` stays
  rejected, as `cloud-offload.md` already has it.
- **Key rewriting on arrival is rejected** on its merits.
- **No rental from this task while the consuming repository's run is open**, and none proposed
  under the recommended route at all.
- **The scratch experiments are recorded as recipes, not as shipped tests.** Turning them into
  suite cases is implementation work with its own review.

## Recommendations

In priority order. Items 1 to 5 are the recommended route (option A of the decision raised with
this report); item 6 is the alternative.

1. **Correct the record in `cloud-offload.md`, "Cross-Machine Freshness".** State the tier that
   fires as measured (Finding 2's table), remove tier 2 from "not independently excluded" for the
   real controls, restate the tier-3 worked example as a source edit, record the flag as adopted
   in the consuming repository under an owner ruling with its narrowed assertion, drop olean
   byte-equality as supporting evidence, and add the fourth refusal shape. Owner: implementation
   phase in this task. Reconcile `index-entries.json` and `README.md` descriptions afterward.
2. **Make the verify step's diagnostic cross-machine.** On refusal, for each failing root-package
   module, diff the probe's captured remote trace against the local recompute, creating and then
   removing an empty placeholder trace where no local trace exists. Keep the existing
   local-against-local diff as a separate, differently-labelled line, since local staleness is
   still worth naming. Classify a failure list with no root-package module as "consumer
   dependency closure not built". Sites: `lib/solver-offload-toolchain-lib.sh`,
   `solver-offload-run.sh` (`verify`). Unit coverage in the replay-gate suite.
3. **Fix the probe's dynlib enumeration** so it does not depend on the staged traces naming the
   libraries, and have it also copy each dynlib's own `.so.trace`. The second half is the capture
   that answers both open questions in Finding 7 and localizes the link divergence, on the next
   run that happens for any reason. Sites: `lib/solver-offload-remote-probe.sh`,
   `tests/test-solver-offload-run-dryrun.sh`.
4. **Extend the negative control with the same-source link divergence** (E1a), the flag's
   positive case (E1b) and its one-sided mutant (E1c), and retire the header's recorded limit.
   Site: `tests/test-solver-offload-replay-gate.sh`.
5. **Witness the gate from the consuming repository's run, not a new one.** When
   `t39-controlsgen-1797096728` or its successor closes, read its run record: gate exit status,
   replay marker and process census if it passed; the new diagnostic's output if it refused.
   That is the observation the task's completion criterion asks for, on the real suite, already
   paid for. If no such run closes with a verdict, this item is a hold on that condition and not
   a reason to rent.
6. **Alternative, not recommended now: build seed-pinning** (Finding 7) into
   `solver-offload-snapshot.sh --create`, with a digest-equality refusal before the solve and a
   fingerprint recipe bump. It would let a consumer drop the flag and keep truthful keys. It
   costs one rented snapshot rebuild to verify and should wait for item 3's capture, which may
   show at no cost that the seed cannot hit.

Suggested phase order for the recommended route: item 4 first (pure test, establishes the
fixture the others use), then 2 and 3 (independent of each other), then 1, then a redeploy, with
5 as a closing phase conditional on the other repository.

## Risks & Mitigations

- **The consuming repository's run refuses despite key agreement.** Key agreement is predicted,
  not observed, and sufficiency is untested. *Mitigation*: item 2 makes a refusal name its
  differing input; without it a refusal would again produce one undiagnosable line.
- **The flag's assertion is false for some control.** *Mitigation*: outside this task's
  authority to rule on. The discriminating measurement in Finding 6 costs nothing beyond a suite
  run that is already happening; item 3 keeps the native digests on record under the flag.
- **Shared territory.** `solver-offload-run.sh`, the dry-run suite and `cloud-offload.md` were
  each edited by tasks 825, 827 and 828 today. All three are closed in `state.json`, yet agents
  for them are still listed in this session. *Mitigation*: re-read each file at phase entry and
  cite constructs, not line numbers.
- **The placeholder-trace technique leaves a zero-byte trace behind if interrupted.**
  *Mitigation*: create it under a trap that removes it, and only when no trace exists; a test
  should assert the build directory is left as found.
- **A deployed mirror lags the source store.** The consuming repository runs
  `.claude/scripts/solver-offload-run.sh`, a deploy artifact. *Mitigation*: the redeploy phase,
  and never mid-batch there.
- **Evidence under `~/.local/state/solver-offload/runs/` and scratch clones is not durable.**
  Finding 2 rests on files outside any repository. *Mitigation*: the table quotes every value,
  and the remote trace is small enough to be copied into a tracked evidence location if the
  planner wants the comparison to stay re-derivable.

## Context Extension Recommendations

- **Topic**: reading and recomputing a Lake build-trace key.
  **Gap**: nothing in `context/project/solver/` or `context/project/lean4/` records that a
  trace's `depHash` is a reproducible fold of its `inputs` tree, that captions and absolute paths
  never enter it, or that an empty placeholder trace makes `--no-build` write the recomputed
  tree for a never-built module. The consuming repository's research report recommended the
  same file independently.
  **Recommendation**: a short pattern file, `context/project/lean4/patterns/lake-trace-key-arithmetic.md`,
  with the fold rule, `Hash.ofText`, the `nilLibTrace` arm and the placeholder technique.
- **Topic**: Lake artifact-cache scoping.
  **Gap**: `cloud-offload.md` documents staging in one direction only and does not record that
  `unstage` files mappings under the workspace root package's scope, that dependency `.o` and
  `.so` jobs are cache-addressable, or that a saved trace takes precedence over a cache mapping.
  **Recommendation**: a subsection under "The Toolchain's Own Caveats".
- **Topic**: what a control artifact carries.
  **Gap**: unrecorded that a `sat trace` leaves nothing in the olean, so output equality says
  nothing about verdicts.
  **Recommendation**: one paragraph in "Cross-Machine Freshness".

## Appendix

### Reference values established in this round

| Name | Value |
|---|---|
| Remote `Reach` key (unflagged, `task808-run1/2/3c`) | `f06271cf338d8065` |
| Local `Reach` key under the committed flag (`.trace.nobuild`) | `2d29b0f688fbcfc6` |
| Remote `Reach` trace with nil `libs` substituted (fold) | `2d29b0f688fbcfc6` |
| Local `Reach` key, stale built trace | `1d8fc34e1a2c893e` |
| `Expect` key, both machines | `ef3e3ed55dcdc35c` |
| `Hash.ofText(Reach.lean @ 3a09b05)` | `0fb8d22ffde46adb` |
| `Hash.ofText(Reach.lean @ 9dd1254 = HEAD)` | `47b7b2c1c8174ed5` |
| `libsmt_Smt.so` sha256, local / remote | `87885c34...a055` / `84b8a81d...dc13` |
| `libauto_Auto.so` sha256, local / remote | `0e2fc935...319b` / `65ba84ce...d4e4` |
| `libcvc5_cvc5.so` sha256, both | `9184c52a...07e9` |
| Local dynlib job keys: `smt` / `auto` / `cvc5` | `27a42cad22ad8846` / `918c134895df9f2e` / `9c3cfb8c17a1e817` |

### The hash model

```python
M=(1<<64)-1; m=0xc6a4a7935bd1e995; r=47; NIL=1723
def mix(h,k):                       # lean_uint64_mix_hash, include/lean/lean.h:2293
    k=(k*m)&M; k^=k>>r; k^=m; h^=k; return (h*m)&M
def murmur(b,seed=11):              # MurmurHash64A
    n=len(b); h=seed^((n*m)&M)
    for i in range(0,n-(n%8),8):
        k=int.from_bytes(b[i:i+8],'little'); k=(k*m)&M; k^=k>>r; k=(k*m)&M; h^=k; h=(h*m)&M
    t=b[n-(n%8):]
    if t: h^=int.from_bytes(t,'little'); h=(h*m)&M
    h^=h>>r; h=(h*m)&M; h^=h>>r; return h
def oftext(b): return mix(NIL, murmur(b.replace(b'\r\n',b'\n')))
def node(v):                        # a leaf is its hex; a node folds its children from NIL
    if isinstance(v,str): return int(v,16)
    h=NIL
    for c in v: h=mix(h,node(c[1]))
    return h
# depHash == node(trace['inputs'])
```

### Experiment recipes

All under `elan run leanprover/lean4:v4.35.0 lake`, each side with its own `LAKE_CACHE_DIR`,
"cached" meaning `LAKE_ARTIFACT_CACHE=true LAKE_RESTORE_ARTIFACTS=true`. Workspace: package `dep`
with `[[lean_lib]] name = "Dep"`, `precompileModules = true`, modules `Dep` and `Dep.Basic` (both
`module`); package `root` requiring `dep` by path, library `Root`, module `Root.Basic` with
`public import Dep.Basic`.

- **E1a**: side B's `Dep` library adds `weakLinkArgs = ["-Wl,--build-id=0xdeadbeef"]`. Build A
  cached, B plain. On A: `build -o outputs.jsonl --package root Root`, `cache stage outputs.jsonl <dir>`.
  On B: remove `root/.lake/build`, `cache unstage <dir>`, `build --no-build -o <scratch> --package root Root`.
  Exit 3.
- **E1b**: add `platformIndependent = true` under `name = "Root"` on both sides, repeat the round
  trip. Exit 0.
- **E1c**: remove the flag from B only, repeat. Exit 3.
- **E2**: no flag. On B (cached): `build Dep Dep:shared`, then
  `build -o <depmap> --package dep Dep Dep:shared`, `cache stage <depmap> <seed>`. On a fresh A:
  `cache unstage <seed>` run **in `A/dep`**, then in `A/root` `build -o outputs.jsonl --package root Root`
  (log shows `Unpacked Dep.Basic`, `Unpacked Dep`). Then the E1a round trip. Exit 0. Running the
  seed's `unstage` in `A/root` instead reproduces the silent miss.
- **Placeholder trace**: after a refused gate on a never-built `Root.Basic`, create an empty
  `root/.lake/build/lib/lean/Root/Basic.trace` and re-run the gate; `Basic.trace.nobuild`
  appears with the full `inputs` tree.

### Commands behind the comparisons

- Flatten a trace's inputs:
  `jq -r 'def walk(p): if (.[1]|type)=="array" then (.[0] as $k | .[1][] | walk(p+[$k])) else {k:((p+[.[0]])|join(" / ")),h:.[1]} end; [.inputs[]|walk([])]|.[]|"\(.h)  \(.k)"' <trace>`
- Verdict lines: `jq -r '.log[].message' <trace>` split on `Reach.lean:<line>:<col>:`.
- Dynlib inspection: `readelf -d`, `readelf -p .comment`, `strings -a | grep -c`.
- Suite baseline: `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh`
  -> `Results: 26 passed, 0 failed`.
