# Research Report: Task #807

**Task**: 807 - Isolate the input that makes `lake build --no-build` report a transported target out-of-date after `lake cache unstage`, on a real control whose import closure is wider than the synthetic negative control's
**Started**: 2026-12-11
**Completed**: 2026-12-11
**Effort**: large (deep forensic reconstruction + two reversible live reproductions)
**Dependencies**: None
**Sources/Inputs**:
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`
- `agent-system/extensions/solver/scripts/{lib/solver-offload-toolchain-lib.sh,solver-offload-run.sh,tests/test-solver-offload-replay-gate.sh}`
- The preserved failing-run payload: `/tmp/tmp.rw8pAZUQib/solver-offload-run-20261211T074637Z-3274803/{staging/outputs.jsonl,staging/*.ltar,verify-gate-mappings.jsonl,verify-gate.out}`
- `/home/benjamin/.local/state/solver-offload/runs/{run-20261211T074637Z-3274803,snapshot-*}/run.json`
- The consuming repository, `/home/benjamin/Projects/Sapience/sapience-hackathon` (its `.lake/build` trace/ltar/hash files, `lake-manifest.json`, `lakefile.toml`, git history)
- Lake v4.35.0 source (`~/.elan/toolchains/leanprover--lean4---v4.35.0/src/lean/lake/Lake/Build/{Module,Trace}.lean`), read to ground the hash/trace mechanism rather than guess at it
- Two reversible live experiments against the real target repo (detailed below), run locally, no rented machine
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The preserved evidence (`outputs.jsonl`, `verify-gate-mappings.jsonl`, the two `.ltar` files) proves the **compiled output bytes** for both staged modules (`Expect`, `Reach`) are byte-identical between what the remote staged and what the local machine currently holds. The refusal is therefore about a **cache-key/depHash mismatch**, not a content-transport defect in the ltar/stage/unstage pipeline itself.
- `verify-gate-mappings.jsonl` (the local gate's own `-o` recompute) resolved a matching cache key for `Expect` only, never for `Reach` — confirming the divergence lives in one or more of `Reach`'s *upstream* inputs (its own source hash, `Veil`'s exported-artifact hash, or `Expect`'s meta-import hash), exactly the three candidate classes the dispatch named, plus one more:
- **Direct, reversible, local reproduction (no rented machine) of the exact failure signature**, via two independent mechanisms:
  1. Tampering the `.hash` sidecar of `Veil` (the Lean-only dependency one hop away) reproduces `lake build --no-build` exit 3, "target is out-of-date", naming `LogosAgentSystems.SF1.Controls.Reach` — byte-for-byte the same message as the preserved `verify-gate.out`.
  2. **Independently and without any tampering**, the consuming repository's *own current* `Reach.trace` is already stale relative to a fresh recompute of `Reach.lean`'s source hash — same git-HEAD-matching bytes (verified via `sha256sum` and `git hash-object`), but a different Lake-computed hash, because the content Lake actually built against at `01:01:57` differed from what the file holds now. This alone reproduces the identical exit-3 signature with **no dependency involved at all**.
- Finding 2 means the one-line "target is out-of-date" message is **not diagnostic by itself**: at least three structurally distinct causes (native-dynlib mismatch, a non-native dependency's hash mismatch, and the root module's own stale recorded source hash) produce the identical refusal text. The per-input comparison the gate never prints is therefore not optional nice-to-have — it is the only way to tell these apart.
- The original failing run's specific culprit (Veil vs. Expect vs. something else, *for that run*) cannot be recovered: the remote's own `Reach.trace` was never preserved, and the local pre-fix trace was overwritten by the corroborating rebuild. `cloud-offload.md` documents an `evidence[]`/`runstate_preserve_evidence` capture meant to save exactly this kind of payload on a verify refusal, but `run.json` for this run carries no `evidence[]` at all — that capture did not fire.
- **No ceiling on the transport.** The staging/ltar mechanism itself is faithful (bytes proven identical). The actual gap is that the warm-snapshot **fingerprint only covers native-building dependency pins** (by explicit design, per `cloud-offload.md`), while Lake's own freshness check depends on *every* transitively/meta-imported input, native or not. The gate is refusing correctly when such a drift exists; the fix is to widen what gets checked/diagnosed before and during `verify`, not to relax the gate.

## Context & Scope

Task 807 asks for a forensic diagnosis of a single failed `verify` replay-gate run (`run-20261211T074637Z-3274803`, target `ControlsReach`, in `/home/benjamin/Projects/Sapience/sapience-hackathon`), using only the evidence already preserved plus any reproduction that costs nothing to rent. The native-dynlib hazard documented in `cloud-offload.md`'s decisive 2x2 was independently ruled out by the dispatch before this report. The two live candidates the dispatch named were `Veil transitive imports (public)`/`Veil:importArts` (a Lean-only dependency package, one hop from the target) and `LogosAgentSystems.SF1.Controls.Expect transitive imports (meta)`/`Expect:importArts (meta)` (a sibling module in the same root package, meta-imported by `Reach.lean`).

Explicitly out of scope, per the dispatch: the unexplained remote-solve slowdown (a separate task), any change to the controls' own encoding, and renting a machine for anything work items (1)-(3) can settle from the preserved payload.

## Findings

### Codebase Patterns

**The preserved payload, decoded.** `outputs.jsonl` and `verify-gate-mappings.jsonl` both use the schema `cloud-offload.md` documents: a schema-version line, then `[<hash>, "<cacheFile>.ltar"]` per line. Matching the two staged hashes against the consuming repo's own `*.ltar.hash` sidecars:

| staged hash | `.ltar` filename | matches local sidecar for | ltar byte size |
|---|---|---|---|
| `ef3e3ed55dcdc35c` | `56a9d343d2f93b3b.ltar` | `Expect.ltar.hash` = `56a9d343d2f93b3b` | 78,269 B (identical) |
| `97696536f29a3b38` | `2f75ed5958017201.ltar` | `Reach.ltar.hash` = `2f75ed5958017201` | 4,709,449 B (identical) |

Both ltar *contents* are byte-identical to what the consuming machine's own rebuild later produced — confirmed both by the `.ltar.hash` sidecar match and directly, since `Reach.ltar.hash` on disk today reads `2f75ed5958017201`, the exact filename-hash the remote staged. The compiled output is not in question.

`verify-gate-mappings.jsonl` (the *local* gate's own `-o` recompute during the failing `verify` step) contains only **one** entry: `["ef3e3ed55dcdc35c","56a9d343d2f93b3b.ltar"]` — i.e. it resolved a matching cache key for `Expect`, using the *same* key the remote staged, but **never produced a matching entry for `Reach`** (the one target the gate went on to report as out-of-date). This is the per-input comparison the gate itself never prints, now made explicit: `Expect`'s own cache-key resolution agreed between remote and local; `Reach`'s did not.

**Lake's own hash/trace mechanism** (`Lake/Build/Module.lean`, `Lake/Build/Trace.lean`, Lake v4.35.0 source, read directly rather than inferred):
- A module's own Lean source file is hashed on *every* invocation (no sidecar trust, unlike native `.so` files): `Module.recFetchInput` does `IO.FS.readFile path` then `hash := .ofText contents` — a pure, line-ending-normalized content hash, fresh each time.
- `Hash.ofText str = Hash.ofHashable str.crlfToLf = Hash.mix Hash.nil (mk (hash str.crlfToLf))`, where `Hash.nil = mk 1723` and `mix h1 h2 = mk (mixHash h1.val h2.val)` (`Lake/Build/Trace.lean:100-178`). This is confirmed deterministic and *not* process-seed-randomized (directly tested via five independent `lean --run` invocations against both a short literal string and the real 40,299-byte `Reach.lean`: identical `UInt64` every time).
- `Module.computeExportInfo` (`Lake/Build/Module.lean:489-533`) mixes a module's own `olean.trace` into its `artsTrace`/`metaArtsTrace` — i.e. a dependency's exported-artifact trace is itself a function of the dependency's own recorded output hash (ultimately its `.olean.hash` sidecar under the artifact cache), not of its content re-read from disk. `fetchTransImportArts` (`Lake/Build/Module.lean:246-298`) walks this recursively to build the `deps.imports` entries (`"<dep> transitive imports (public/meta)"`, `"<dep>:importArts (meta)"`) that end up in a consuming module's own trace.
- **Absolute path is confirmed path-independent for the full real import closure, not just the synthetic native-only case.** A bind-mount of the whole consuming repository onto a different absolute path (`/tmp/.../fakepath-remote-repo`, via `unshare --mount --map-root-user` + `mount --bind` + `mount -o remount,bind,ro`) replayed `Reach` successfully (`[1312/1313] Replayed ... / All targets up-to-date (1313 jobs)`, exit 0) under `LAKE_ARTIFACT_CACHE=true`/`LAKE_RESTORE_ARTIFACTS=true`. This extends `cloud-offload.md`'s existing path-independence finding (established only for the root package with no native dependency) to the real target's actual shape (a Lean-only dependency plus a meta-imported sibling).
- **mtime is also confirmed irrelevant**: `touch -d 2020-01-01` and `touch -d 2030-01-01` on `Reach.lean` produced the identical recomputed hash both times.

### Direct Reproductions (no rented machine)

**Reproduction 1 — tamper a non-native dependency's hash sidecar.** Backed up, then overwrote, `.lake/packages/veil/.lake/build/lib/lean/Veil.olean.hash` (Veil's own top-level exported-artifact content hash, the thing `Reach.lean`'s `public import Veil` ultimately mixes into its own depHash) with a bogus value, then ran the exact invocation the shipped `verify` step uses:

```
LAKE_ARTIFACT_CACHE=true LAKE_RESTORE_ARTIFACTS=true \
  lake build --no-build -o <scratch> --package LogosAgentSystems ControlsReach
```

Result: `✖ [1312/1313] Building LogosAgentSystems.SF1.Controls.Reach` / `error: target is out-of-date and needs to be rebuilt` / `Some required targets logged failures: - LogosAgentSystems.SF1.Controls.Reach` — **character-for-character identical** to the preserved `verify-gate.out`. Immediately restored the sidecar from the backup afterward. This is structurally the same experiment as `cloud-offload.md`'s existing decisive 2x2, applied to the non-native candidate the dispatch named rather than to a native dynlib, and it is sufficient on its own to produce the observed symptom.

**Reproduction 2 — an unplanned, more significant finding.** After restoring `Veil.olean.hash` byte-for-byte (confirmed via `diff` against the backup) and re-running the clean gate, **the failure persisted**. Comparing the fresh `Reach.trace.nobuild` Lake writes on a `--no-build` dry run against the stored `Reach.trace`, every `deps.imports` entry (`Veil transitive imports (public)`, `Veil:importArts`, `Expect transitive imports (meta)`, `Expect:importArts (meta)`) was **identical** between the two — yet `depHash` still differed (`a1ddd00c04e0d393` vs. `1d8fc34e1a2c893e`). The actual differing entry was the module's own source-file input:

```
'.../Reach.lean' => 47b7b2c1c8174ed5   (fresh recompute, reproducible, matches git HEAD content)
'.../Reach.lean' => 0fb8d22ffde46adb   (stored in Reach.trace, written by the earlier corroborating rebuild)
```

`sha256sum` and `git hash-object` both confirm `Reach.lean`'s current on-disk bytes are byte-identical to the repository's committed `HEAD` — so `47b7b2c1c8174ed5` is the only hash a correct, deterministic recompute can produce for this file right now (reproduced independently via an isolated `lean --run` script computing `mixHash 1723 (hash contents.crlfToLf)` directly from Lake's own formulas, matching `47b7b2c1c8174ed5` exactly). The stored `0fb8d22ffde46adb` must therefore have been recorded against *different* bytes that existed at `01:01:57` when the corroborating rebuild ran, which have since reverted to match `HEAD` without triggering any rebuild to refresh `Reach.trace`. This is not something this dispatch's own probing caused (the only operations performed against `Reach.lean` itself were reads, a `touch` of its mtime — proven irrelevant — and `lake build --no-build`, which never writes source files); it reflects activity in the consuming repository that predates this investigation. Confirmed by `git status --short` / `git diff --stat` returning empty throughout: every file this investigation touched or observed drifting lives under the gitignored `.lake/` tree, so none of it is repository state in any tracked sense.

**Practical consequence**: the dispatch's own premise that "re-running the gate on that tree now exits 0" no longer holds at the time of this investigation — not because of anything this report did, but because the target repository's own `Reach.trace` had already drifted out of sync with `Reach.lean` by the time this investigation began. No attempt was made to force a fresh local rebuild to restore the exit-0 state: doing so would re-pay the real SMT solve cost (measured at ~2106 s wall in the original corroborating build) on a target repository this task does not own or maintain, for a side effect unrelated to the offload transport itself.

### Generated/Derived Companion Surfaces

None identified. No file in this repository is mechanically regenerated from the solver-offload scripts or from `cloud-offload.md`; the consuming repository's own `Reach.lean` is marked "Generated by `scripts/gen-controls.sh` ... do not edit", but that generator is not wired into Lake's build graph (confirmed: no reference to `gen-controls.sh` in `lakefile.toml`/`lakefile.lean`), so it is not a companion surface this transport's own edits would force stale.

## Recommendations

1. **Add a third candidate class to work item (2)'s framing, not just resolve between the two named ones.** The dispatch named two candidates (Veil's hash, Expect's meta-import hash). This investigation adds a third, independently observed one: the root module's *own* recorded source hash going stale relative to its current bytes, with no dependency involved. Any future diagnostic tooling for this gate should check all three tiers (native dynlib -> non-native dependency import hash -> the target module's own source hash) in that order, not assume the refusal is dependency-related by default.

2. **Extend `test-solver-offload-replay-gate.sh` with a non-native-dependency case**, mirroring its existing `dep`/`root` two-package harness (`agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh:132-157`) but *without* `precompileModules := true` on the new dependency, plus a third synthetic package meta-imported as a sibling (mirroring `Expect`). Reuse the exact case-(i)/(ii)/(iii) structure already there (staging withheld / staging applied with env withheld / staging applied with env set), but drive the failure in case (ii) by perturbing the new dependency's `.olean.hash` sidecar — exactly Reproduction 1 above — instead of the native `.so.hash`. This closes the gap the dispatch named: the existing control never exercises a Lean-only dependency one hop away, which is exactly the shape that failed on the real control.

3. **Give the `verify` step a per-input diagnostic on refusal**, rather than relying on Lake's bare "target is out-of-date" message. Concretely: on a non-zero exit from the replay gate, diff the failing module's `deps.imports` entries (and its own source-file entry) between the staged `outputs.jsonl`-derived expectation and a fresh `--no-build` recompute's own `*.trace.nobuild` file (as this investigation did by hand). This is cheap (no additional Lean invocation beyond what `verify` already runs) and converts a multi-hour forensic reconstruction into a few extra lines of gate output naming the actual differing input.

4. **Fix (or confirm wiring of) the `evidence[]`/`runstate_preserve_evidence` capture** `cloud-offload.md` documents as firing "with the gate's output, its mappings file and the returned staging tree" on a verify refusal. `run.json` for `run-20261211T074637Z-3274803` carries no `evidence[]` field at all; the payload this report worked from survived only because someone manually copied it out of a volatile scratch directory before the run's own teardown. Without recommendation (4), the next real-control refusal will again be unrecoverable at the per-input level once the remote server and the local rebuild both move on.

5. **Widen the warm-snapshot fingerprint, or add an independent pre-flight consistency check, to cover the full dependency closure actually imported — not just the native-building subset.** `cloud-offload.md` explicitly scopes the fingerprint to dependencies that build a native artifact (`cvc5`, `auto`, `smt`), by design. Reproduction 1 shows a Lean-only dependency (`Veil`) is just as capable of invalidating a replay. This is not a bug in the fingerprint's stated purpose (deciding snapshot reuse for native-build cost) but it leaves exactly the gap this task diagnosed: nothing currently checks, before or during `verify`, whether the *non-native* portion of the dependency closure that a target's trace actually touches is consistent between the machine that built it and the machine verifying it.

## Decisions

- Did not attempt to restore the consuming repository's `Reach.trace` to a verified exit-0 state by forcing a real local rebuild: the ~35-minute, real-SMT-cost rebuild is disproportionate to this research dispatch's scope and belongs to that repository's own maintenance, not to this transport's diagnosis.
- Did not build a new synthetic Lean toy project from scratch to mechanically extend the test file within this dispatch: the concrete two-package harness already in `test-solver-offload-replay-gate.sh` is the right scaffold to extend, and doing so is implementation work (recommendation 2 above hands it a precise, already-validated recipe) rather than research.
- Treated the "corroborating local build re-solved the SMT cost, confirming a genuine re-solve" fact from the dispatch as settled and did not re-derive it; this report's own reproductions are deliberately `--no-build`-only (never triggering an actual rebuild) to stay inside the "no renting, no gratuitous recompute" constraint.

## Risks & Mitigations

- **Risk**: a future reader treats Reproduction 1 (Veil's hash sidecar) as *proof* that Veil was the actual cause of the original run's failure. **Mitigation**: this report is explicit that Reproduction 1 establishes *sufficiency*, not *actuality* — the discriminating evidence for the original run (the remote's own `Reach.trace`, or the local pre-fix one) no longer exists (see Recommendation 4).
- **Risk**: the consuming repository's currently-stale `Reach.trace` (Finding/Reproduction 2) is mistaken for a new regression this dispatch introduced. **Mitigation**: `git status`/`git diff` were checked and are empty throughout; every artifact this investigation touched or observed drifting is gitignored build cache, and the drift in `Reach.lean`'s hash-vs-trace predates this investigation's first read of the file.
- **Risk**: Recommendation 5 (widen the fingerprint) is read as "the gate is buggy and should be relaxed." **Mitigation**: the opposite is argued throughout — the gate refused correctly in both reproductions; the fix is giving the *fingerprint/pre-flight* step enough information to predict the refusal before spending a remote run, and giving the *verify* step enough diagnostic output to name the cause when it does refuse.

## Context Extension Recommendations

- **Topic**: Lake's trace/hash model for non-native inputs (source files, Lean-only dependency `importArts`).
- **Gap**: `cloud-offload.md`'s "Cross-Machine Freshness" section documents only the native-dynlib mechanism in depth (content hash, `.hash` sidecar trust, the decisive 2x2). It does not yet document that the identical refusal signature is also produced by a non-native dependency's own hash sidecar drifting, or by a root module's own source hash going stale relative to its trace — both now directly demonstrated.
- **Recommendation**: add a short subsection to `cloud-offload.md` (or a sibling domain note) capturing the three-tier diagnostic order from Recommendation 1 above, the `Hash.ofText`/`mixHash` formula this report verified against Lake v4.35.0 source, and a pointer to Recommendation 3's per-input diff technique, so a future refusal on this transport starts from this report's reproducible recipe rather than re-deriving it from scratch.

## Appendix

**Search/verification queries and commands used** (representative, not exhaustive):
- `find` across `/tmp`, `~/.local/state/solver-offload`, and the consuming repo to locate the preserved payload and `run.json` records for the failing run and every snapshot.
- A custom `LTR4` ltar-archive parser (magic `LTR4`, NUL-terminated member name, then a zstd-framed payload per member) written to decode `Reach.ltar`'s own bundled trace entry, used to confirm the ltar format and cross-check against the simpler `.ltar.hash` sidecar comparison that ultimately carried the argument.
- `git log -p -- lake-manifest.json`, `git rev-parse HEAD` inside `.lake/packages/veil`, and the two "successful" snapshot `run.json` timestamps, used to check (and fail to confirm) a simpler "stale warm-snapshot Veil pin" hypothesis before pursuing the direct sidecar-tamper reproduction instead.
- `lean --run` scripts (`hashtest.lean` through `hashtest4.lean`, scratch directory) used to verify Lean's `Hashable String` instance is deterministic and to reproduce Lake's `Hash.ofText`/`mixHash` formula independently of Lake itself, against both a short literal and the real 40,299-byte `Reach.lean`.
- `unshare --mount --map-root-user` + `mount --bind` + `mount -o remount,bind,ro` to test absolute-path sensitivity against the real target's full import closure without copying or mutating 12 GB of build state.
- Both live-repo experiments (Veil sidecar tamper; mtime changes) were performed only against gitignored `.lake/build` content, verified via `git status --short`/`git diff --stat` returning empty before and after, and the sidecar tamper was reverted and diff-confirmed restored immediately after use.
