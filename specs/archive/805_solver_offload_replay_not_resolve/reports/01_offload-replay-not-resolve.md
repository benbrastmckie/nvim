# Research Report: Make a remote solve replay locally instead of re-solving

**Task**: 805 - Make a remote solve replay locally instead of re-solving, and reconcile the preflight default shape with the authorized one
**Started**: 2026-12-10T23:50:00Z
**Completed**: 2026-12-11T00:35:00Z
**Effort**: medium (research only; no cloud spend, no rental)
**Dependencies**: None blocking
**Sources/Inputs**:
- Source store `agent-system/extensions/solver/` (scripts, libs, context, tests) read in full for the transport
- Deployed mirror `.claude/` compared file-by-file against the source store
- Prior-art round-trip report, located in a different repository (see Context & Scope)
- Live local measurement: Lake 5.0.0-src+eb6cafb (Lean 4.35.0) against purpose-built synthetic Lean workspaces in the session scratchpad
- Live read of `/home/benjamin/Projects/Sapience/sapience-hackathon/.lake/build/.../ReachEveryCommand.trace`
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The task's own diagnosis is refuted.** The description attributes the failed replay to a
  dependency's artifacts encoding "something build-instance-specific such as an absolute build
  path". Measured this session: two independent builds of the same sources at two different
  absolute paths produce **identical** `depHash` and identical per-input hashes in the module
  `.trace`; they differ only in the replayed diagnostic `log` text and in `setup.json`'s output
  path, neither of which is a freshness input. A full transplanted tree also replayed at a
  third, unrelated path. Absolute path is not the discriminator.
- **The real discriminator is the content hash of each native dependency's shared library.** A
  Lean module whose import closure crosses a `precompileModules`/`extern_lib` dependency records
  an `import dynlibs` entry in its `.trace` `inputs`, carrying that `.so`'s **content hash**.
  Confirmed on the real target repository: the control module's trace carries three such
  entries, for `libsmt_Smt.so`, `libcvc5_cvc5.so` and `libauto_Auto.so`. An Ubuntu-built `.so`
  and a NixOS-built `.so` of the same pinned revision have different bytes, hence different
  hashes, hence the control is out-of-date locally no matter how faithfully the root package's
  own artifacts are carried. This single mechanism explains both failed attempts in the prior
  art and makes "replay" and "the libc hazard" two faces of one fact.
- **Two independent one-line knobs each dissolve the constraint, both measured.** On a tree
  reproducing the exact failure shape (root package restored by `lake cache unstage` from a
  different build instance, dependency tree built independently, dependency dynlib hash
  deliberately mismatched): the verdict is out-of-date with no environment set, and **up-to-date
  under either `LAKE_ARTIFACT_CACHE=true` alone or `lake build --old` alone**. Full 2x2 in
  Findings. If this carries to the real repository, the 1.9 GB dependency-tree transplant — and
  with it the whole libc-poisoning constraint the task frames as unavoidable design work — is
  not needed at all.
- **The transport omits the variable its own documentation requires.** `solver-offload-run.sh`
  prefixes `LAKE_ARTIFACT_CACHE=true` onto the remote `lake build` only; the `lake cache stage`
  that follows it in the same shell runs without it, and the local `unstage` step sets neither
  it nor `LAKE_RESTORE_ARTIFACTS`. Both the guard library's header and `cloud-offload.md` state
  that the local unstage needs it.
- **`lake build --no-build` is the mechanical gate this task asks for, and it is better than
  process sampling.** Measured locally: exit 0 and `All targets up-to-date (N jobs).` when
  everything is fresh; exit **3** and `error: target is out-of-date and needs to be rebuilt`,
  naming the module, otherwise. It is a *prospective* proof (no job will run, therefore no
  `lean` and no `cvc5` can be spawned), not a retrospective sample that can miss a short solve.
  The same command, run against a tree with the transplant withheld, is the negative control.
- **The transport never asks whether the replay happened.** After `unstage`, `solver-offload-run.sh`
  destroys the server and exits. There is no post-unstage verification step of any kind. A
  `--no-build` gate would have caught this defect for free, before any money was spent.
- **Default-shape disagreement confirmed and asymmetric.** `solver-offload-preflight.sh` hardcodes
  `SERVER_TYPE="ccx13"`; `solver-offload-run.sh` hardcodes `ccx43`; the authorized
  `default_shape.server_type` is `ccx43`. Only preflight disagrees, and preflight does not source
  `solver-offload-policy-lib.sh` at all, so nothing currently makes it agree.
- **A second, consequential divergence found while reading: the deployed policy file is stale in
  a way that matters.** The source store carries `ceiling_usd: 0` with a note holding it there
  until the replay lands; the deployed `.claude/` copy still carries `5.00`. Stage 3.5's
  `solver_cloud_context` sources the **deployed** policy library, so a `lean4` dispatch in this
  repository is currently told it may spend $5.00 on a transport that re-solves on arrival.

## Context & Scope

Researched: how to make the cloud offload transport produce a genuine local replay rather than a
re-solve, without placing platform-mismatched native libraries where a later genuine build would
load them; how to prove the replay mechanically; how to keep the content-identity guard
meaningful under whichever transport is chosen; the preflight/policy default-shape
reconciliation; and the swallowed-diagnostic defect in `solver_offload_provider_load`.

**Prior-art path resolved.** The dispatch carries `[UNRESOLVED PRIOR-ART PATH: not found under
specs/ or specs/archive/]`. That is correct for *this* repository and resolvable elsewhere: the
report exists at
`/home/benjamin/Projects/Sapience/sapience-hackathon/specs/025_prove_one_control_round_trips_from_a_rented_machine/reports/01_rented_machine_round_trip.md`
(385 lines, read in full this session). Every figure this report attributes to it is marked
`CARRIED-UNVERIFIED` below, with that path as the named source: locating the source establishes
provenance, not the measurement.

**Deliberately out of scope.** No rental was made and none is needed for research: every
mechanism question that could be answered locally was answered locally, and the two questions
that genuinely require a live cross-machine transplant are named in Recommendations with the
exact command that settles each.

**Deploy staleness.** The dispatch's own context flags the deployed `solver` tree as stale. A
file-by-file comparison of source store against deployed mirror found exactly one differing
file (`context/project/solver/domain/offload-policy.json`) and no missing file. All code reading
below is against the source store, per the source-store/deploy boundary.

## Findings

### Codebase Patterns

**The transport as it stands.** `solver-offload-run.sh` runs eight resumable steps
(`preflight -> provision -> sync -> build -> stage -> return -> unstage -> destroy`). The local
side of the final link is three lines: `_remote_copy_from` into a scratch staging dir,
`guard_check_verified_marker` on it, then `lake cache unstage <dir>` under an exclusive `flock`.
Then the trap destroys the server and the script exits 0. **Nothing after `unstage` inspects the
result.** A run that re-solves and a run that replays are indistinguishable from this script's
own exit status, which is exactly the condition the task describes.

**The `LAKE_ARTIFACT_CACHE` omission is mechanical and reproducible by reading.** In
`scripts/solver-offload-run.sh`, `BUILD_CMD` is:

```
... && LAKE_ARTIFACT_CACHE=true elan run $(...) lake build -o outputs.jsonl --package P T \
    && elan run $(...) lake cache stage outputs.jsonl <staging>
```

`VAR=value cmd` scopes the assignment to `cmd` alone, so the `lake cache stage` after the `&&`
runs with `LAKE_ARTIFACT_CACHE` unset. The local `unstage` step calls
`toolchain_lake "$REPO" cache unstage "$STAGING_LOCAL"`, and `toolchain_lake` sets no
environment at all. A grep over the whole source store finds `LAKE_ARTIFACT_CACHE` in exactly
four places: the remote build command above, the snapshot script's warm-build command, the guard
library's header comment, and `cloud-offload.md`. `LAKE_RESTORE_ARTIFACTS` appears only in
prose, never in a command. Both the guard header (line 62) and `cloud-offload.md` (line 191)
assert "Both the remote build and the local `unstage` need `LAKE_ARTIFACT_CACHE=true`" — an
assertion the code does not satisfy.

**Default-shape disagreement.** `solver-offload-preflight.sh` line 54: `SERVER_TYPE="ccx13"`.
`solver-offload-run.sh` line 63: `SERVER_TYPE="ccx43"`. `offload-policy.json`
`default_shape.server_type`: `ccx43`. Preflight sources only `solver-offload-provider.sh` and
`solver-offload-toolchain-lib.sh` — never `solver-offload-policy-lib.sh` — so its default is a
literal with no path to the authorized value. `solver_offload_default_shape()` already exists and
already resolves its own path correctly from either tree (`${lib_dir}/../../context/...`, which
lands right in both the source store and `.claude/`).

**The swallowed provider diagnostic.** `solver_offload_provider_load` calls `exit 2` on all four
of its failure paths. Consequences, all mechanical:

- `solver-offload-preflight.sh:77` wraps the call in `if ... 2>/tmp/...-adapter-err.$$; then`.
  The `exit 2` terminates the whole script from inside the `if` condition, so the `else` branch
  that would `cat` the captured stderr is unreachable, and the temp file is never removed. The
  run prints its header and nothing else.
- `solver-offload-run.sh:98`, `solver-offload-reap.sh:54`, `solver-offload-snapshot.sh:69` all
  write `solver_offload_provider_load "${SCRIPT_DIR}/lib" || exit 2`. The `|| exit 2` is dead
  code today — the function never returns non-zero. Their diagnostics do reach the terminal
  (they do not redirect stderr), so preflight is the only entry point that swallows.
- Changing `exit 2` to `return 1` makes the three `|| exit 2` arms live and lets preflight's
  `else` branch work, and it has one more consequence that must be planned for:
  `scripts/tests/test-solver-offload-provider-seam.sh` asserts `code -eq 2` in two places
  (cases (a) and (b)), each invoking the function as the last command of a `bash -c`. Under
  `return 1` those subshells exit 1, so both assertions must be updated or re-pointed at a real
  entry point.

**The guard under a changed transport.** `guard_check_staging_dir` reads the fixed filename
`outputs.jsonl` inside the staging dir, and `guard_check_mappings` resolves each record's hash
against `$LAKE_CACHE_DIR/outputs/<pkg>/<hash>.json`. Both are tied to the `lake cache
stage`/`unstage` schema by name. `guard_write_verified_marker`/`guard_check_verified_marker` are
not: they stamp and check a sha256 of whatever `outputs.jsonl` the remote validated, and that
mechanism transfers unchanged to any transport that still produces a per-record manifest. A
`lake pack` tarball has no `outputs.jsonl`, so under a pack-based transport the remote-side
ownership derivation has nothing to read and would have to be re-anchored (on the tarball's
member list, which is a different check with different guarantees). This is a strong argument
for keeping the staging transport rather than switching verbs.

### Measured This Session (local, no cloud spend)

All measurements below were made with `elan run leanprover/lean4:v4.35.0 lake ...`, the exact
toolchain the target repository pins, against synthetic workspaces created for this purpose in
the session scratchpad.

**(M1) `lake build --no-build` exists and is a clean binary gate.** Present in the global option
list of Lake 5.0.0-src+eb6cafb (Lean 4.35.0): `--no-build  exit immediately if a build target is
not up-to-date`. Measured on a two-module package:

| State | stdout | exit |
|---|---|---|
| never built | `error: target is out-of-date and needs to be rebuilt` + `- Probe.Basic` | **3** |
| freshly built | `All targets up-to-date (4 jobs).` | **0** |
| source then edited | `error: target is out-of-date...` + `- Probe.Basic` | **3** |

**(M2) Independent builds are byte-identical where it counts.** A two-package workspace (`dep`
library, `root` importing it) was copied to two directories `A` and `B` and built independently.
The resulting module `.trace` files differ, but the diff is confined to the `log` array (the
replayed `lean` command line, which embeds absolute paths) and `setup.json`'s output path. Every
freshness-bearing field is identical, including `depHash` (`671080f0984a6a1a` in both), the
source-file input hash, and all three `outputs` content-addressed names. The source path appears
in `inputs` as a *key*, paired with a hash that does not depend on it.

**(M3) Root-package-only transplant replays fine when no native dependency is involved.** `B`'s
root build directory was replaced by `A`'s and `lake build --no-build Root` run in `B`: exit 0,
`All targets up-to-date (7 jobs).` A third directory `D` holding fresh sources plus `A`'s
complete build tree, at a path different from both: also exit 0. **Absolute path is not a
freshness input** — this is the measurement that refutes the task's diagnosis.

**(M4) A native dependency puts its dynlib's content hash into the consumer's trace.** With
`precompileModules = true` added to `dep` and nothing else changed, the root module's `.trace`
`inputs` gains:

```
["libs", [["import dynlibs", [[".../dep/.lake/build/lib/libdep_Dep.so", "4f7af029c97e921f"]]], ...]]
```

`depHash` was identical across the two independent builds (`3331ac93cd01595d`), and the two
builds' `.so` files were byte-identical — same machine, same compiler. Cross-machine they would
not be.

**(M5) The same structure is present on the real target repository.** Read directly from
`/home/benjamin/Projects/Sapience/sapience-hackathon/.lake/build/lib/lean/LogosAgentSystems/SF1/Controls/ReachEveryCommand.trace`
(`depHash: 9139088f476f79c2`), the `import dynlibs` input carries exactly three entries:

| dependency library | recorded content hash |
|---|---|
| `.lake/packages/smt/.lake/build/lib/libsmt_Smt.so` | `c8f8de6e29e5bc92` |
| `.lake/packages/cvc5/.lake/build/lib/libcvc5_cvc5.so` | `26547c7ed1e8e936` |
| `.lake/packages/auto/.lake/build/lib/libauto_Auto.so` | `1fba1ebee78d0403` |

These are the same three packages the fingerprint library's static native-set derivation already
names (`cvc5`, `auto`, `smt`). The freshness of a control module therefore depends on the bytes
of three platform-linked shared libraries. This is the mechanism; nothing about absolute paths
is involved.

**(M6) Lake trusts `.hash` sidecars; it does not re-read the bytes.** Appending one byte to the
dependency `.so` without touching its `.so.hash` sidecar left the verdict at exit 0. The same
tree under `--rehash` ("hash all files for traces (do not trust `.hash` files)") returned exit 3
naming `Root.Basic`. So on a replay the carried `.so` is never read, let alone loaded.

**(M7) The dynlib must nevertheless be present as a file.** Deleting the dependency's two `.so`
files (keeping everything else) returned exit 3, naming `Dep.Basic:dynlib`. **This refutes the
task's second candidate** ("carrying the dependency tree while excluding native `.so` files if
that still replays"): it does not replay. Forging a sidecar to make an absent or stub library
look fresh would be unsound and `--rehash` would expose it; it is rejected, not recommended.

**(M8) The decisive 2x2.** Tree `H` was constructed to match the cross-machine failure shape as
closely as a local probe can: dependency tree built independently (in `B`), root build directory
wiped and then restored by a real `lake cache stage` (from `A`) + `lake cache unstage`, and the
dependency dynlib's `.hash` sidecar edited to a different value — i.e. "the native library
present locally is not the one the root was built against", which is precisely what a NixOS/Ubuntu
pair produces. Then `lake build --no-build Root`:

| | `LAKE_ARTIFACT_CACHE` unset | `LAKE_ARTIFACT_CACHE=true` |
|---|---|---|
| default | **exit 3, out-of-date (`Root.Basic`)** | exit 0, `All targets up-to-date (11 jobs).` |
| `--old` | exit 0, `All targets up-to-date (11 jobs).` | exit 0, `All targets up-to-date (11 jobs).` |

Each knob flips the verdict on its own. The same 2x2 reproduced on a second tree (`G`: `A`'s
full build tree with only the dependency sidecar perturbed), confirming the result is not an
artifact of the `unstage` path. The transport sets **neither** knob on the local side.

Interpretation, stated as the hypothesis it is: `--old` is documented as "only rebuild modified
modules (ignore transitive deps)", so it plausibly drops the `import dynlibs` input from
consideration; `LAKE_ARTIFACT_CACHE=true` plausibly resolves the module's outputs out of the
content-addressed cache that `unstage` just populated instead of recomputing the dependency-side
input. Which of the two is the right instrument is a design choice (see Recommendations); that
each one works on this tree is measured, not inferred.

### External Resources

No web search was needed or performed: every question was answerable from the toolchain itself
and from the two repositories on disk. The two upstream issues the guard library already cites
(lean4 #15958 on `extern_lib` artifact attribution, lean4 #16924 on non-atomic concurrent
restores) remain the relevant upstream context and were not re-verified against the tracker this
session.

### Prior-Art Figures (carried, not re-measured)

Every figure in this subsection is `CARRIED-UNVERIFIED`, source:
`/home/benjamin/Projects/Sapience/sapience-hackathon/specs/025_prove_one_control_round_trips_from_a_rented_machine/reports/01_rented_machine_round_trip.md`.
They are reproduced because the design depends on their *shape*, not because this report
re-established them.

- `lake cache stage`/`unstage` of the root package re-solved the control; confirmed twice.
  Staging set 3.3 MB (`outputs.jsonl` + two `.ltar`).
- `lake pack`/`lake unpack` of the root package only (29.8 MB) also re-solved, despite restored
  `.olean`/`.trace`/`.hash`/`.ir` diffing byte-identical against the remote's copies.
- `lake pack`/`unpack` carrying `.lake/packages/*/.lake/build` (1.9 GB; 592 MB compressed)
  replayed: 6.6 s, 1313 jobs, no `lean` on `Reach.lean` and no `cvc5` process, against a 658 s
  cold solve. Replay path differed from both the remote's and the repository's own.
- Same-machine, same-directory rebuild immediately after the original: 1.2 s.
- libc resolution measured on both sides: `/lib/x86_64-linux-gnu/libc.so.6` on the rented
  Ubuntu 24.04 machine for both the Lean binary and `libcvc5_cvc5.so`; a `/nix/store/...glibc.../lib/libc.so.6`
  path locally via `nix-ld`.
- Snapshot image size 2.6377861 GB (not ~25 GB); server lifetime 41 min 46 s.
- Lake replays a prior run's diagnostic output on a cache hit, so `✅ Satisfying trace found`
  prints either way and log text cannot distinguish replay from re-solve.

Two of these interact with this session's own measurements in a way worth stating plainly. The
prior art's Attempt 1 command list shows `LAKE_ARTIFACT_CACHE=true` on the *remote* build line
and no environment prefix on the local `lake cache unstage staged/` / `lake build --package
LogosAgentSystems ControlsReach` lines. Under (M8) that is exactly the cell that returns
out-of-date. The prior art's own conclusion — "carry the complete dependency tree" — may
therefore be a sound fix to a mis-diagnosed cause.

### Generated/Derived Companion Surfaces

- `.claude/**` is a regenerated deploy mirror of `agent-system/extensions/<name>/**`, produced by
  `.claude/scripts/deploy-headless.sh`. Every edit to the solver transport forces a redeploy;
  the mirror is never hand-patched. Confirmed by direct comparison: the two trees currently
  differ in exactly one file (`offload-policy.json`) and the mirror is otherwise current.
- `.claude/CLAUDE.md` is generated from extension merge sources and states so in its own header.
  A new `## ` section about the replay belongs in the solver extension's merge source, not in
  the generated file. No merge-source change is required by the work as scoped.
- `.claude-extensions.json` carries per-extension `source_content_digest` / `source_git_head`,
  rewritten by the deploy. It is not hand-edited.
- `specs/TODO.md` is generated from `specs/state.json` by `generate-todo.sh`.
- No `coupled_generated_surfaces` array is declared in this repository's
  `.claude-extensions.json` (checked: the key is absent), so that advisory baseline contributes
  nothing here and the list above comes from reading the generators.
- No hand-authored region inside any of the above survives regeneration; each is wholly
  generated from its own source.

## Decisions

- **Treated the task description's diagnosis as a hypothesis and tested it rather than designing
  around it.** The description's `DIAGNOSIS` paragraph and its `THE CONSTRAINT THE FIX MUST
  RESPECT` paragraph both rest on the absolute-build-path claim. (M2)/(M3) refute it and (M4)/(M5)
  replace it. Designing around a refuted premise would have produced a scratch-replay-root
  architecture nobody needs.
- **Reproduced the mechanism synthetically rather than renting a machine.** A two-package
  workspace with `precompileModules` reproduces the one property that matters (a native
  dependency's content hash entering the consumer's trace) in seconds and at zero cost. Its limit
  is stated in Risks: it is a faithful model of the mechanism, not of the real repository's full
  state, and the final confirmation still needs one real cross-machine run.
- **Chose `lake build --no-build` over process sampling as the primary gate**, with process
  observation kept only as corroboration. The owner's ruling asks that the local side not invoke
  a solver at all; `--no-build` answers that *before* any job starts, whereas `ps` sampling can
  only report that it did not happen to see one. Sampling at 1 Hz cannot exclude a short solve;
  an exit-0 `--no-build` can.
- **Did not treat "a scratch replay root" as the leading candidate.** It remains a sound fallback
  and is written up as one, but it is second choice: it leaves the repository's own `.lake`
  permanently cold, so every ordinary local `lake build` of an offloaded target still re-solves,
  which is what the owner's ruling forbids.
- **Did not change any file.** This is a research dispatch; the only writes are this report, the
  metadata file, and the issue log.

## Recommendations

Ordered. Each names the measurement that settles it.

1. **Add a post-unstage verification step to `solver-offload-run.sh`, and make it the gate.**
   A new step after `unstage` running `toolchain_lake "$REPO" build --no-build <TARGET>`: exit 0
   is the replay proof, exit 3 is a failed run that must report the re-solve rather than exiting
   0 as it does today. This is the smallest change with the largest effect, and it is the item
   whose absence let the defect reach a paid run. It also discharges work item (c)'s "prove the
   replay" half with a deterministic check instead of a sampling one.
2. **Set the environment the transport's own documentation already requires.** Export
   `LAKE_ARTIFACT_CACHE=true` (and `LAKE_RESTORE_ARTIFACTS=true` where the build directory must
   be readable afterward) for the remote `lake cache stage`, the local `lake cache unstage`, and
   the new verification step — not as a `VAR=value cmd` prefix on one command of a chain. The
   cleanest site is `toolchain_lake` itself, or an explicit `env` wrapper at each of the three
   call sites. Measured basis: (M8)'s right-hand column.
3. **Then re-measure the root-package-only transport, before building any dependency-tree
   carrier.** One real cross-machine run with (1) and (2) in place answers whether the 3.3 MB
   staging set now replays. If it does, the entire libc-poisoning constraint the task frames as
   the hard part does not arise: nothing from the Ubuntu dependency tree is ever carried.
   This is the one question that genuinely needs a rental, and it costs one short run.
   [CORPUS-UNVERIFIED: the real `LogosAgentSystems` repository and a live remote staging set /
   whether `LAKE_ARTIFACT_CACHE=true` on the local unstage+verify is sufficient there, as it was
   on the synthetic tree in (M8)]
4. **Keep `--old` in reserve as the second instrument, not the first.** It is measured to work
   (M8, left column, bottom row) and needs nothing carried either, but it is semantically
   broader: "ignore transitive deps" suppresses a genuine local dependency change too. If it is
   adopted, scope it to the verification step alone and lean on the existing fingerprint — which
   already asserts the pinned revision of every native-building dependency — as the guard that
   makes the suppression safe. Never put `--old` on an ordinary developer build path.
5. **Seed the negative control as a real test.** Two cheap cases, both runnable without a
   rental: (i) a tree with the staging set withheld must give `--no-build` exit 3; (ii) a tree
   with the staging set applied but the required environment withheld must also give exit 3 —
   that second case is a regression test for recommendation (2) specifically, and it is the one
   that would have caught today's defect. Site them alongside the existing
   `scripts/tests/test-solver-offload-*.sh` suite, using the synthetic `precompileModules`
   workspace shape from (M4) so they need no Lean dependency download.
6. **Keep the content-identity guard exactly as it is, and keep the staging transport.**
   `guard_write_verified_marker`/`guard_check_verified_marker` are transport-independent and stay
   meaningful under (1)-(4), because none of those changes alter what is staged. The remote-side
   `guard_check_mappings` ownership derivation, by contrast, is anchored on `outputs.jsonl` and
   on `$LAKE_CACHE_DIR/outputs/<pkg>/<hash>.json`; a switch to `lake pack` would leave it with
   nothing to read. Update the guard header's and `cloud-offload.md`'s verb references only if a
   transport change actually lands. Work item (b) is then satisfied by the stronger statement
   that the guard needs no change at all.
7. **Make preflight read the authorized shape instead of a literal.** Source
   `solver-offload-policy-lib.sh` in `solver-offload-preflight.sh` and default `SERVER_TYPE` /
   `LOCATION` from `solver_offload_default_shape`. On a policy miss, do not silently fall back to
   a literal: print that no authorized shape could be read and require an explicit
   `--server-type`. An explicit flag must still override. This makes a passing preflight mean
   what the task says it does not currently mean — that the shape an automatic run would rent is
   available.
8. **Change `solver_offload_provider_load` to `return 1` and let each caller report.** Then:
   drop preflight's `/tmp/...-adapter-err.$$` capture entirely (let the function's own stderr
   reach the terminal, which removes both the swallowing and the orphaned temp files), keep the
   three `|| exit 2` arms (now live), and update
   `scripts/tests/test-solver-offload-provider-seam.sh` cases (a) and (b), which assert exit code
   2 on a direct function call. The audit asked for by work item (e) is complete and is in
   Findings: preflight is the only entry point that swallows; the other three already report.
9. **Restore `ceiling_usd` to `5.00` in the source store as the last step of the implementing
   task, and redeploy.** The source note holding it at `0` names exactly this condition. Until
   then, note that the deployed mirror still advertises `5.00` to every `lean4` dispatch through
   Stage 3.5, so the hold is not currently in effect in this repository — redeploying is what
   makes the hold real, and it should happen before, not after, the implementation work.

## Risks & Mitigations

- **Risk: the synthetic reproduction does not carry to the real repository.** A two-module
  workspace with one `precompileModules` dependency is a model, not the real 12-package tree with
  an `extern_lib` (`cvc5`) and a binary-download package (`auto`). Mitigation: recommendation (3)
  is written as a measurement, not an assumption, and is marked `CORPUS-UNVERIFIED`; nothing is
  built on the result before it is taken. The cheap intermediate is to run `--no-build` against
  the real repository's already-built controls, which costs nothing and confirms the gate's
  behaviour there before any rental.
- **Risk: `LAKE_ARTIFACT_CACHE=true` on the local side writes into a shared, toolchain-wide,
  experimental cache.** The cache is documented as experimental and lean4 #16924 records
  non-atomic concurrent restores with no hash check on read. Mitigation: the existing exclusive
  `flock` around `unstage` already serialises this, and the new verification step should run
  inside the same lock rather than after it is released.
- **Risk: `--old` silently suppresses a real staleness.** If adopted beyond the verification
  step it would let a genuinely changed local dependency go unrebuilt. Mitigation:
  recommendation (4) confines it and names the fingerprint as the compensating guard; the
  preferred path (2) does not use it at all.
- **Risk: a `--no-build` exit 0 is read as a stronger guarantee than it is.** It proves no Lake
  job will run *for the state of the tree at that moment*. Mitigation: run it as the last step,
  inside the unstage lock, and treat the exit code as the run's own verdict rather than as a
  standing property; the negative control in (5) is what keeps the gate honest over time.
- **Risk: a future change swaps the transport verbs and quietly strands the remote-side
  ownership derivation.** `guard_check_mappings` has no `outputs.jsonl` to read under
  `lake pack`. Mitigation: recommendation (6) states the dependency explicitly so a verb swap
  must confront it rather than discover it.
- **Risk: the carried Ubuntu `.so` hazard is treated as disproved.** It is not. (M6)/(M7) show
  only that on a *replay* the library is never read — it must be present, and its bytes are
  trusted via the sidecar. If any dependency tree is ever carried into a live `.lake`, the hazard
  is exactly as the prior art measured it. Mitigation: the preferred design carries no dependency
  tree at all, which removes the hazard rather than managing it.
- **Risk: the policy-ceiling hold is believed to be in force when it is not.** Mitigation: stated
  as a finding and as recommendation (9); the redeploy is the action, not a documentation edit.

## Context Extension Recommendations

- **Topic**: Lake's cross-machine freshness semantics for a module importing a precompiled
  dependency.
- **Gap**: nothing in `context/project/solver/` or `context/project/lean4/` records that a
  consumer module's `.trace` carries the *content hash* of each native dependency's dynlib as a
  freshness input, that the dynlib must be present but is not re-read without `--rehash`, or that
  `LAKE_ARTIFACT_CACHE=true` and `--old` each change the up-to-date verdict on a transplanted
  tree. The nearest existing text — `cloud-offload.md`'s "The Toolchain's Own Caveats" — names
  the two upstream issues and the two environment variables but not the mechanism, and
  `patterns/dependency-tracing.md` covers declaration dependencies, not build freshness.
- **Recommendation**: add the mechanism and the 2x2 to
  `context/project/solver/domain/cloud-offload.md` as part of work item (a)'s own
  "record the decision with its measurement" requirement — a new section, with the `.trace`
  `import dynlibs` structure quoted and the four cells named — rather than creating a new file.
  A one-line pointer from `context/project/lean4/patterns/dependency-tracing.md` would make it
  findable from the Lean side, where a proof author hitting an unexpected rebuild would look
  first.

## Appendix

### Commands run (abbreviated, in execution order)

```
bash .claude/scripts/orchestrate-check-dispatch-fresh.sh <task_dir> 1 805        # FRESH
# source-store vs deployed comparison for the solver extension
cmp -s agent-system/extensions/solver/<f> .claude/<f>   # one differing file: offload-policy.json
diff -u .claude/.../offload-policy.json agent-system/.../offload-policy.json      # ceiling 5.00 vs 0
grep -rn "LAKE_ARTIFACT_CACHE|LAKE_RESTORE_ARTIFACTS" scripts/ context/           # 7 hits, 4 files
grep -rn "solver_offload_provider_load" scripts/                                  # 4 caller sites
elan run leanprover/lean4:v4.35.0 lake --help                                     # --no-build, --old, --rehash
lake new probe lib; lake build --no-build Probe                                   # (M1) rc=3 / rc=0 / rc=3
# synthetic dep+root workspace, built independently in A and B
diff -rq A/*/.lake/build B/*/.lake/build                                          # (M2) log + setup.json only
lake build --no-build Root        # in B with A's root build; and in D at a third path  # (M3) rc=0, rc=0
# precompileModules = true added to dep, rebuilt in A and B
python3 -c "...json.load(Root/Basic.trace)..."                                    # (M4) import dynlibs + hash
python3 -c "...ReachEveryCommand.trace..."                                        # (M5) smt, cvc5, auto
printf '\0' >> dep/.../libdep_Dep.so; lake build [--rehash] --no-build Root       # (M6) rc=0 / rc=3
rm dep/.../*.so; lake build --no-build Root                                       # (M7) rc=3 Dep.Basic:dynlib
lake build -o outputs.jsonl --package root Root; lake cache stage outputs.jsonl staged/
lake cache unstage staged/   # into an independently-built tree with a perturbed dynlib sidecar
env [-u|=true] LAKE_ARTIFACT_CACHE lake build [--old] --no-build Root             # (M8) the 2x2
```

### Key measured figures (this session)

| Figure | Value |
|---|---|
| Lake version exercised | 5.0.0-src+eb6cafb (Lean 4.35.0), the repository's own pin |
| `--no-build` exit, up-to-date | 0, `All targets up-to-date (N jobs).` |
| `--no-build` exit, out-of-date | 3, `error: target is out-of-date and needs to be rebuilt` + module name |
| `depHash`, two independent builds at different paths | identical (`671080f0984a6a1a`; `3331ac93cd01595d` with precompile) |
| `import dynlibs` entries, real control module trace | 3 (`libsmt_Smt.so`, `libcvc5_cvc5.so`, `libauto_Auto.so`) |
| Dynlib bytes perturbed, sidecar untouched | up-to-date (exit 0); exit 3 under `--rehash` |
| Dynlib deleted | out-of-date (exit 3, `Dep.Basic:dynlib`) |
| Failure-shape tree, no env, default | out-of-date (exit 3) |
| Failure-shape tree, `LAKE_ARTIFACT_CACHE=true` | up-to-date (exit 0) |
| Failure-shape tree, `--old`, no env | up-to-date (exit 0) |
| `solver-offload-preflight.sh` default server type | `ccx13` |
| `solver-offload-run.sh` default server type | `ccx43` |
| `offload-policy.json` `default_shape.server_type` | `ccx43` |
| `offload-policy.json` `ceiling_usd`, source store / deployed | `0` / `5.00` |
| `solver_offload_provider_load` callers that swallow its diagnostic | 1 of 4 (preflight) |

### References

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — the eight-step transport;
  `BUILD_CMD` at line 343, the `unstage` step at lines 419-449
- `agent-system/extensions/solver/scripts/solver-offload-preflight.sh` — `SERVER_TYPE` literal at
  line 54, the swallowing `if` at lines 77-86
- `agent-system/extensions/solver/scripts/lib/solver-offload-provider.sh` — `exit 2` paths at
  lines 104, 110, 116, 130
- `agent-system/extensions/solver/scripts/lib/solver-offload-guard-lib.sh` — the two-sided guard;
  the `LAKE_ARTIFACT_CACHE` assertion at line 62
- `agent-system/extensions/solver/scripts/lib/solver-offload-policy-lib.sh` —
  `solver_offload_default_shape`, already path-correct in both trees
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` — Stage 3.5
  `solver_cloud_context`, sourcing the deployed policy library at line 692
- `/home/benjamin/Projects/Sapience/sapience-hackathon/specs/025_prove_one_control_round_trips_from_a_rented_machine/reports/01_rented_machine_round_trip.md`
  — the prior-art round trip; every figure carried from it is marked `CARRIED-UNVERIFIED` above
