# Implementation Plan: Task #807

- **Task**: 807 - Isolate the input that makes `lake build --no-build` report a transported target out-of-date after `lake cache unstage`, on a real control whose import closure is wider than the synthetic negative control's
- **Status**: [IMPLEMENTING] (Phases 1-3 closed and committed; Phase 4 part-written and uncommitted; task held pending this revision)
- **Effort**: 14.5 hours
- **Dependencies**: None
- **Research Inputs**:
  - specs/807_offload_replay_gate_real_control_refusal/reports/01_replay_gate_real_control_refusal.md
  - /home/benjamin/Projects/Sapience/sapience-hackathon/specs/028_row_settlement_verdict_charge_freshness_questions/notes/run-20261211T195406Z-evidence/ (second, independent round trip: `outputs.jsonl`, the three `.ltar` payloads, `verify-gate-mappings.jsonl`, `verify-gate.out`, `offload-run.log`, `run.json`; read-only, that repository is not written by this task)
- **Artifacts**: plans/02_cross-machine-key-divergence.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: general
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: `e79d9b5f1` (HEAD at the end of this revision; it was `efe6c1f24` when the revision began -- a concurrent sibling dispatch advanced it mid-revision). Phases 1-3 landed at `3e135adaf`, `f6ec11640`, `2a5047605`. Phase 4 output is partly in flight and split across two states, which this plan treats as material to amend rather than as a clean slate: `cloud-offload.md` carries `+84` UNCOMMITTED lines, while its `index-entries.json` `summary`/`line_count`/`keywords` companion edit was **committed by a sibling task's own dispatch** at `ea5468810` ("task 811: land leftover implementation work"), which absorbed this task's uncommitted edit into its commit. Nothing is lost and no action is owed on that commit; it only means `git diff` no longer shows the registration edit.

## Overview

**The exclusion this task was framed around does not hold, and this revision retracts it.** The
task description asserts that the native-dynlib hazard is RULED OUT for the failing run, on the
ground that the three recorded `import dynlibs` content hashes were read off disk and found
byte-identical to the consuming machine's own `.hash` sidecars. That comparison was a LOCAL trace
read against a LOCAL sidecar. It cannot detect cross-machine divergence, which is the only kind of
divergence that matters here and the very component now implicated. The exclusion is void as an
exclusion. It is **not** replaced by the opposite overclaim: dynlibs are back in scope **by
elimination, not by measurement**, and one named co-varying candidate (`Veil:importArts`) is not
independently excluded either.

A second, independent round trip (run id `run-20261211T195406Z-1253823`, target
`ControlsGenerated`, Hetzner ccx43/hel1, 536 s wall, server destroyed) widens the picture in three
ways this plan acts on. **Evidence in this plan is identified by run id and target, never by
charge**: the aggregate spend question and any ceiling on it are the owner's call and are
deliberately absent from this document, which neither restates nor re-derives one.

1. The per-key comparison the first run could not produce now exists, and it shows a **key**
   divergence over **byte-identical outputs** — the strongest statement yet of what fails.
2. The one key that matched is the one module whose `import dynlibs` trace is the nil hash. That
   is the elimination argument, and it is the whole of it.
3. The defect is **not target-specific**. `Reach.trace` and the `Generated.*` traces carry the
   identical dynlib set and the identical `Veil:importArts` entry, so the framing of this task as
   a single-target puzzle (`ControlsReach`) is too narrow and is widened here.

What this plan therefore does: lands the one free, discriminating instrumentation (capture the
remote build's own output and the remote `.so`/trace state, which the transport currently throws
away) **before** any further paid run; extends the synthetic control toward the shape that
actually fires, which the current synthetic control demonstrably does not model; corrects the
in-flight write-up so it states the cross-machine mechanism at exactly its established strength;
and records the ranked fix shapes without adopting either, because choosing between them requires
a measurement that does not yet exist and one of them needs an owner ruling this plan must not
pre-empt.

**Plan tier**: carried forward as `phased`, unchanged. The stored `route_verdict` is `implement`,
which maps to `phased` under the same mapping a plan round uses, so the carried value and the
mapped value agree.

### Research Integration

Findings carried forward from `reports/01_replay_gate_real_control_refusal.md` (unchanged, and
still load-bearing for Phases 1-3, which are closed on them):

1. **The transport's content path is faithful.** Staged and local `.ltar` bytes agree. Whatever
   fails is a cache-key/`depHash` question, not a transport-fidelity question. **Re-confirmed
   first-hand on the second run**: `cmp` reports the returned `22bfb4dda6b439ca.ltar` (4,706,635 B)
   byte-identical to the local toolchain artifact cache's own copy of the same filename.
2. **One refusal message, several causes.** Lake's single "target is out-of-date and needs to be
   rebuilt" line does not distinguish its causes; the per-input comparison is the only way to tell
   them apart. This is why Phase 2's `toolchain_trace_input_diff` exists and stays.
3. **A target module's own recorded source hash can go stale** against byte-identical content,
   with no dependency involved — an independent cause, and the one Phase 1's case (vi) covers.

Findings from the second round trip's preserved evidence, each stated at its own established
strength (this labelling is itself a deliverable of this plan, carried into Phase 4's write-up):

4. **MEASURED — per-key divergence over byte-identical output.** Of 31 wanted artifact mappings
   in `verify-gate-mappings.jsonl`, exactly one hash matched a returned payload:

   | module | remote key | local key | payload | verdict |
   |---|---|---|---|---|
   | `Generated.SpawnStartUnlogged` | `ce4aed653d16ec2e` | `4d4c0187cd8b2ea8` | `22bfb4dda6b439ca.ltar`, 4,706,635 B | **output byte-identical on both sides; only the key differs** |
   | `Generated.SpawnStartUnloggedRefuted` | `ea97d47e5a62ff99` | `53b57c177a4052e0` | `1d1a0e302a63f49f.ltar` | never materialized locally, so reported out-of-date |
   | `Controls.Expect` | `ef3e3ed55dcdc35c` | `ef3e3ed55dcdc35c` | `56a9d343d2f93b3b.ltar`, 78,269 B | the ONLY key that matched |

   Verified first-hand against the preserved files: the mapping count, all three remote keys, the
   local key `4d4c0187cd8b2ea8` (read out of `SpawnStartUnlogged.trace`'s own `depHash`), the
   shared `.ltar` filename under two different keys, and the byte-identity of that payload.
5. **MEASURED — why `Expect` matched.** `Expect.trace`'s `libs / import dynlibs` entry is the nil
   hash `00000000000006bb`, and its `deps / imports` entry is nil too. `Expect.lean` opens
   `public meta import Lean.Elab.Command` / `Lean.Elab.GuardMsgs` and nothing else — no `Veil`, no
   native dependency. Read directly off the trace and the source file.
6. **ESTABLISHED BY ELIMINATION, NOT BY MEASUREMENT — the `depHash`/`libTrace`/dynlibs mechanism.**
   `Lake/Build/Module.lean` lines 612-613 compose a module's `depHash` as
   `addTrace depTrace; addTrace libTrace` in the `mod.platformIndependent = none` arm, and
   `lakefile.toml` declares no `platformIndependent` and no `precompile` setting anywhere, so that
   arm is in force for every `lean_lib`. `libTrace` carries `import dynlibs`, whose members are
   the three native `.so` files each machine compiles for itself, and native ELF link products are
   not byte-reproducible across differently-provisioned hosts. Both the Lake source arm and the
   absence of any `platformIndependent`/`precompile` declaration were verified first-hand; the
   non-reproducibility of the `.so` bytes across the two hosts was **not** measured.
7. **NOT INDEPENDENTLY EXCLUDED — `Veil:importArts`.** `SpawnStartUnlogged.trace` carries
   `deps / imports / Veil transitive imports (public) = 9c40767be0f2bc03` and
   `Veil:importArts = 555900cbde64a00d`. `Veil`'s exported-artifact hash is a function of oleans
   each machine built for itself, so it co-varies with dynlibs across the same two hosts, and it is
   absent from `Expect` for the same reason dynlibs is — which is precisely why `Expect`'s match
   cannot discriminate between them. The task description's other named candidate, the
   meta-imported `Expect` sibling hop, also remains live (`Expect:importArts (meta) =
   86c5f24d7f62e67c`).
8. **THE EVIDENCE GAP that keeps item 6 unproven — and precisely where it is and is not.** The
   gap is real and measured: `offload-run.log` goes from `=== step: build ===` (line 10) straight
   to `=== step: stage ===` (line 11) with nothing in between, so the remote's own `depHash`
   components and the remote `.so` digests were never recorded, and nothing in the preserved
   payload can separate item 6 from item 7. **Two distinct things must not be conflated here**,
   because conflating them points the remedy at the wrong place:

   - **The durable evidence-capture wiring is present, correct, and demonstrably working**, and
     this plan makes no fix to it. `runstate_preserve_evidence` plus its verify-refusal call site
     landed in commit `6dcd9ce74`, about six hours *after* the first failing run — which is the
     whole explanation for that run's `run.json` carrying no `evidence[]` field. The second run
     postdates that commit and its `run.json` **does** carry an `evidence[]` entry
     (`verify-gate-failure`, 3 items), which is production confirmation that the wiring fires.
     The first run's gap is historical, not a missing feature.
   - **What does not exist is any remote-side capture to hand that wiring.** This is a source
     reading, not an inference. `runstate_preserve_evidence` is called from exactly one site
     (`solver-offload-run.sh:545`) with exactly three **local** paths — the gate's captured
     output, the gate's mappings file, and the returned staging tree. `REMOTE_LOG`
     (`/root/offload-build.log`) occurs three times in the script: its assignment, the build
     redirect into it, and a failure message pointing at it on a host that is about to be
     destroyed. It is never fetched. Nothing anywhere in the extension's scripts hashes a `.so`
     (the only `sha256` uses are the root-package guard's own `outputs.jsonl` marker). So the
     second run captured exactly what the working wiring was handed, and the remote digests were
     not among them.

   **Consequence for the remedy**: Phase 6 is not a fix to broken wiring and must not be written
   as one. It extends *what the working wiring is handed*, and it carries the test coverage proving
   the remote `depHash` components and remote `.so` digests are among them. Test coverage alone
   could not have closed this, because there is no existing capture for a test to exercise.
9. **MEASURED — inputs that agree, and how that is known.** Every other input in
   `SpawnStartUnlogged.trace` agrees across the two sides: the Lean pin
   (`Lean 4.35.0, commit eb6cafb7290e8bd5f2937522d8d804f58f02bafc = 407ce514b71d5a10`), the
   source-file hash, `options / -Dweak.veil.smt.trust=false`, `isModule`, `Module.name`,
   `Package.id?`, `Module.leanArgs`, and the `extraDep` entry. **Stated precisely**: this is
   established by DERIVATION from inputs that are identical by construction — the same toolchain
   pin, the same committed source bytes (`git hash-object` equals `git rev-parse HEAD:<path>` for
   both tracked control modules and for `Expect.lean`), the same options string, the same module
   name — and NOT by reading a remote trace, because no remote trace was preserved. Item 8 is the
   reason that distinction has to be drawn.

**One figure corrected.** The headline `88` out-of-date / `30` replayed counts in
`verify-gate.out` are mostly NOT this defect, and must not be cited as its magnitude. `88 + 30 =
118`, which is exactly the number of `.lean` modules on disk under the `ControlsGenerated` glob;
the remote returned only three payloads, of which the single matching key belongs to `Expect`, a
module outside that glob. The returned remote payload therefore contributed nothing to either
count — derived first-hand. The further statement that 17 of those modules were newly written
control seeds never built on any machine, and that all 30 replays came from the pre-existing local
cache, is **carried from the dispatch brief and not re-derived here**.

### Premise Re-Validation (dispatch obligation)

Every triggering claim in the dispatch `## Description` was checked against live state at plan
time. Results, stated even where they only confirm the description unchanged:

| Claim | Verdict at plan time | How checked |
|---|---|---|
| The mismatching input and its two differing hashes | **CONFIRMED, re-derived first-hand.** `Reach.lean` reads `0fb8d22ffde46adb` in the stored `Reach.trace` and `47b7b2c1c8174ed5` in `Reach.trace.nobuild`; enclosing `depHash` is `1d8fc34e1a2c893e` vs `a1ddd00c04e0d393` | Parsed both trace files directly under `/home/benjamin/Projects/Sapience/sapience-hackathon/.lake/build/lib/lean/LogosAgentSystems/SF1/Controls/` |
| `lake build --no-build` writes a `*.trace.nobuild` the diagnostic can diff against | **CONFIRMED.** `Reach.trace.nobuild` and `Counter.trace.nobuild` both present, mtime 2026-12-11 11:48 (a `--no-build` run), alongside their stored `*.trace` | Directory listing of the control module's build directory |
| The three-site `LAKE_ARTIFACT_CACHE`/`LAKE_RESTORE_ARTIFACTS` fix is present | **CONFIRMED PRESENT** in the source store: `toolchain_lake_cached` exports both variables in a subshell; the `unstage` and `verify` steps both call it | Source read of `lib/solver-offload-toolchain-lib.sh` and `solver-offload-run.sh` |
| `run.json` for the failing run carries no `evidence[]` | **CONFIRMED, and now explained.** `.evidence` is absent and the run directory holds only `run.json`. The explanation is a date, not a wiring defect: `runstate_preserve_evidence` and its `verify` call site landed in commit `6dcd9ce74` (2026-12-11 07:38:23 -0800), *after* the failing run's record was written (2026-12-11 01:03 local) | `jq` over the run record; `git log -S runstate_preserve_evidence` |
| The failing run is not reproducible in place; the gate now exits 0 on that tree | **SUPERSEDED, in the direction research reported.** That tree's `Reach.trace` is stale against `Reach.lean`'s current bytes, so the gate refuses there again today — for the tier-3 reason, not the original one. The dispatch's own premise no longer holds, as research already stated | The hash comparison in row 1 |
| The native-dynlib hazard is ruled out for the failing run | **RETRACTED AS AN EXCLUSION.** The ground given for it — three recorded `import dynlibs` hashes matching the consuming machine's own `.hash` sidecars — is a local-trace-against-local-sidecar comparison, which is structurally incapable of detecting cross-machine divergence. The three hashes are real and still read `c8f8de6e29e5bc92` / `26547c7ed1e8e936` / `1fba1ebee78d0403` in `SpawnStartUnlogged.trace`; what they establish is local self-consistency, which was never the question. Dynlibs are back in scope **by elimination, not by measurement** (Research Integration item 6), and the co-varying `Veil:importArts` candidate is not excluded either (item 7). No opposite claim is asserted in this plan or in anything it writes |

### Premise Re-Validation (this revision)

Re-checked at revision time, against the files rather than the brief:

| Claim | Verdict | How checked |
|---|---|---|
| 31 wanted mappings; exactly one key match; one wanted `.ltar` filename under a different key | **CONFIRMED** | `grep -c '^\['` over `verify-gate-mappings.jsonl` (31); the three remote keys read out of `staging/outputs.jsonl`; `4d4c0187cd8b2ea8 -> 22bfb4dda6b439ca.ltar` and `ce4aed653d16ec2e -> 22bfb4dda6b439ca.ltar` compared by filename; `ef3e3ed55dcdc35c` present on both sides |
| The shared payload is byte-identical on both sides | **CONFIRMED** | `cmp` of the preserved `staging/22bfb4dda6b439ca.ltar` against the local toolchain cache's own `22bfb4dda6b439ca.ltar`: identical, 4,706,635 B |
| The local key for `SpawnStartUnlogged` is `4d4c0187cd8b2ea8` | **CONFIRMED** | `depHash` field of `.lake/build/lib/lean/.../Generated/SpawnStartUnlogged.trace` |
| `Expect`'s `import dynlibs` trace is the nil hash and it imports no `Veil` | **CONFIRMED** | `Expect.trace` `libs / import dynlibs = 00000000000006bb`; `Expect.lean`'s first three lines |
| `Lake/Build/Module.lean` composes `depHash` as `addTrace depTrace; addTrace libTrace` when `platformIndependent` is `none`; `some true` substitutes `nilLibTrace` | **CONFIRMED** | Direct read of lines 598-625 of that file in the v4.35.0 toolchain source |
| No `platformIndependent` and no `precompile` anywhere in the lakefile | **CONFIRMED** | `grep -n 'platformIndependent\|precompile' lakefile.toml` returns nothing; there is no `lakefile.lean` |
| The remote build step captured no output | **CONFIRMED, and the cause located** | `offload-run.log` line 10 is `=== step: build ===` and line 11 is `=== step: stage ===`; `solver-offload-run.sh:373` sends the remote build's streams to `${REMOTE_LOG}` on the remote and no path fetches it on success |
| `ControlsGenerated` is a filesystem-resolved glob over a `.gitignore`-ignored directory, and the transport ships the committed tip as a git bundle | **CONFIRMED** | `lakefile.toml:77-79` (`globs = ["LogosAgentSystems.SF1.Controls.Generated.+"]`); `.gitignore:5` is `/LogosAgentSystems/SF1/Controls/Generated`; 118 `.lean` on disk against 2 tracked; `solver-offload-run.sh:318` is `git bundle create "$BUNDLE" "$BRANCH"` |
| `scripts/gen-controls.sh` can regenerate from committed inputs | **CONFIRMED** | `scripts/gen-controls.sh`, `LogosAgentSystems/SF1/controls.tsv` and 120 files under `LogosAgentSystems/SF1/Controls/seeds/` are all tracked |
| `evidence[]` capture now fires on a verify refusal | **CONFIRMED, and this closes an open item from the first run** | `run.json` for `run-20261211T195406Z-1253823` carries one `evidence[]` entry, `verify-gate-failure`, 3 items. The first run's missing capture was explained by the wiring postdating it; the second run demonstrates the wiring works |
| 17 newly written seeds; all 30 replays from the pre-existing local cache | **CARRIED, NOT RE-DERIVED.** The derivable part is recorded instead: `88 + 30 = 118` equals the on-disk module count, and the returned payload contributed to neither count | Module count on disk; the single matching key belongs to a module outside the glob |
| Phases 1-3 are closed; "implementation stopped at phase 1" | **CORRECTED.** Phases 1, 2 AND 3 are committed (`3e135adaf`, `f6ec11640`, `2a5047605`). Phase 4 is additionally part-written: `cloud-offload.md` carries `+84` uncommitted lines, and its `index-entries.json` companion edit landed inside a sibling task's commit (`ea5468810`) rather than this task's. `progress/phase-4-progress.json` meanwhile still lists all ten of its objectives as `not_started` | `git log --oneline`; `git diff` and `git show ea5468810` over the two files; the progress file |
| The gate now exits 0 on the consuming repository's tree | **SUPERSEDED — DO NOT CARRY FORWARD.** That tree refuses again today, for the target module's own stale-trace reason, not the original one. Nothing in this plan may be phrased as if a clean exit-0 baseline exists on that tree; the positive controls this plan relies on are synthetic (Phases 1 and 7), never that tree | The hash comparison in the first Premise Re-Validation table's row 1, which research had already reported in this direction |
| The evidence-capture wiring is missing and the transport needs instrumentation built for it | **SPLIT, because the single claim is true of one half and false of the other.** The durable `runstate_preserve_evidence` wiring is present and correct and needs no fix — confirmed in production by the second run's own `evidence[]` entry. But no remote-side capture exists for it to preserve: one call site, three local paths, `REMOTE_LOG` never fetched, no `.so` hashing anywhere in the extension. Phase 6 therefore extends what that wiring is handed and tests the result, rather than fixing wiring or merely covering an absent capture | `solver-offload-run.sh:545` and its three arguments; all three `REMOTE_LOG` occurrences; `grep` for `sha256` across the extension's scripts; `run.json` for `run-20261211T195406Z-1253823` |
| Uncommitted residue includes `solver-offload-toolchain-lib.sh` mid-edit and `index-entries.json` | **CORRECTED on both.** `solver-offload-toolchain-lib.sh` is **clean**; its most recent change is Phase 2's own landed commit `f6ec11640`, so it is finished work, not mid-edit residue. `index-entries.json` is **clean** too — committed inside `ea5468810`. The genuinely dirty paths in this task's territory are `cloud-offload.md` and `plans/01_*.md`; `.claude-extensions.json` is also dirty but is a whole-file 618-line reflow unrelated to this task's content | `git status --short`; `git diff --stat` and `git log -1` per path |

### Prior Plan Reference

Supersedes `plans/01_replay-gate-non-native-closure.md`. Phases 1, 2 and 3 are carried forward
**verbatim and unmodified**, including their recorded deviations and their
"Measured at implementation time" notes — they are closed, committed work and nothing in the new
evidence disturbs them. Phase 4 is rewritten; Phase 5 is retained with a widened dependency set;
Phases 6 and 7 are new.

**Two in-flight-state hazards a resuming implementer must handle before editing anything**:

1. `progress/phase-4-progress.json` was written against the superseded plan's Phase 4 and lists
   all ten objectives as `not_started`, which is false — most of that phase's write-up is already
   in the working tree, uncommitted. The progress file is the documented primary resume point, so
   it must be **overwritten from this plan's own Phase 4 task list** at phase start, never resumed.
2. The `cloud-offload.md` and `index-entries.json` changes are genuine Phase 4 output and must be
   **amended, not discarded and not committed as they stand** — Phase 4 below names the specific
   paragraphs the new evidence requires correcting. Note that only `cloud-offload.md` is still
   uncommitted; the `index-entries.json` half is already committed (inside `ea5468810`, a sibling
   task's commit), so `git diff` alone no longer shows the full extent of Phase 4's in-flight
   output. Read the committed `summary` field, not just the diff.

**Working-tree disposition, measured rather than assumed.** The dispatch stop left less residue than
it appears to have: `cloud-offload.md` and `plans/01_*.md` are dirty in this task's territory, and
`.claude-extensions.json` is dirty as a whole-file 618-line reflow that carries none of this task's
content. `solver-offload-toolchain-lib.sh` and `index-entries.json` are
**clean** — the former's latest change is Phase 2's own landed commit `f6ec11640` (finished work,
not a mid-edit fragment), the latter's is `ea5468810`. **No phase of this plan may stage, commit or
revert any path it did not itself edit**, and none may revert the dirty `cloud-offload.md`.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and `roadmap_flag` is not set; no roadmap
consultation applies.

### Baselines

Two sets of numbers matter and they must not be conflated.

**Carried from the closed phases' own implementation-time measurements** (not re-measured at this
revision; re-measure on entering Phase 6 or 7 and record any drift rather than trusting these):

| Check | Recorded verdict | Where recorded |
|---|---|---|
| `test-solver-offload-replay-gate.sh` | 15 passed, 0 failed, after Phase 1 and Phase 2 | Phase 1's and Phase 2's own notes below |
| `test-solver-offload-runstate.sh` | 25 passed, 0 failed, after Phase 3 | Phase 3's own notes below |

**Measured at the original plan time against `14175c911de6c09dfa4d7b726d408793912f4df7`**, kept
because Phases 4 and 5 are still phrased against this 7-FAIL gate-3 baseline and the
deployed-vs-source drift deferral below depends on it:

| Check | Verdict at starting commit |
|---|---|
| `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` | **GREEN** — `Results: 8 passed, 0 failed`, exit 0 (`elan` present, `leanprover/lean4:v4.35.0` installed, so the suite's named skip does not fire) |
| `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` | **GREEN** — `Results: 16 passed, 0 failed`, exit 0 |
| `bash .claude/scripts/check-task-references.sh` (gate 4) | **GREEN** — `PASS: 0 unexempted task-reference occurrences`, exit 0 |
| `bash .claude/scripts/check-extension-docs.sh` (gate 3) | **RED — 7 FAIL items.** Six are deployed-vs-source script content drift (`scripts/lake-build-guard.sh`, `scripts/lib/solver-offload-provider-hetzner.sh`, `scripts/lib/solver-offload-provider.sh`, `scripts/lib/solver-offload-runstate-lib.sh`, `scripts/solver-offload-reap.sh`, `scripts/solver-offload-run.sh`); one is Rule R, `project/solver/domain/cloud-offload.md` `line_count` declared 332 vs actual 358 |

Gate 3's `input_corpus` in `scripts/gate-registry.data` is `@extensions,.claude` — it names both
the source store and the deployed tree, so it is a deployed-vs-source drift gate, and this plan
contains a later phase declaring `` `__WHOLE_TREE__` ``. Every pre-redeploy phase's criteria
below are therefore phrased as that phase's own dischargeable checks plus gate 3's drift
component deferred by name to Phase 5, never as an absolute clean pass. Gate 4 is green at the
starting commit, so an absolute criterion on it is correct and is used as such.

## Goals & Non-Goals

**Goals**:

- Extend `tests/test-solver-offload-replay-gate.sh` so the failure shape that actually fired on
  the real control — a Lean-only dependency one hop away, plus a sibling module meta-imported
  from inside the same root package — is reproduced synthetically, with no rented machine and no
  Lean dependency download.
- Make the `verify` step print, on refusal, the per-input hash comparison the gate has never
  printed: the specific trace input whose hash differs, with both values.
- Give the evidence-capture path (`runstate_preserve_evidence`, today carrying zero test
  coverage) a test, so the next real refusal preserves its own diagnostic payload durably.
- **Capture, on the next run that happens for any reason, the one free measurement that
  discriminates dynlibs from `Veil:importArts` outright**: the remote build step's own output, the
  remote `.so` sha256 set, and the remote `*.trace` for every staged module. This is
  instrumentation that must land **before** any further paid diagnostic run, not a run of its own.
- Extend `tests/test-solver-offload-replay-gate.sh` toward the shape that **actually fires** — a
  key divergence over byte-identical outputs, driven by a per-machine-built artifact inside
  `libTrace` — and record, as a measured finding, that the existing synthetic control (one root
  module importing one native dep) does not model it.
- Record in `cloud-offload.md` the cross-machine mechanism at exactly its established strength,
  with MEASURED / BY-ELIMINATION / NOT-EXCLUDED marked per claim; the ranked fix shapes, including
  the one parked pending an owner ruling; and the conditional, not asserted, answer to whether the
  transport can replay such a target at all.
- Converge the deployed `.claude/` tree, which is stale for the `solver` extension before this
  task begins and which is what a real run actually reads.

**Non-Goals**:

- **Adopting the component-specific fix shape.** The distinction that matters is whether a fix
  depends on *which* input is responsible. `platformIndependent = true` does: it drops `import
  dynlibs` specifically, so it is wrong if `Veil:importArts` is the responsible input, and it stays
  parked (next bullet). Pinning the built artifacts and widening the fingerprint do **not**: they
  cover the native artifacts and the non-native closure together, so they are correct whichever of
  the two co-varying candidates is responsible. That is why Phase 8 proceeds without waiting for
  the discriminating measurement while the one-line alternative does not — and why reopening it
  does not reintroduce the "fix the wrong component" hazard.
- **`platformIndependent = true` on the control libs. NOT AN AGENT'S CALL — PARKED.** It is a
  one-line change that drops `import dynlibs` from the key (`Lake/Build/Module.lean`'s
  `some true => addTrace depTrace; addTrace nilLibTrace` arm), and it would make the symptom go
  away. It also asserts that a control olean does not depend on the solver binary that elaborated
  it, which is soundness-relevant for SMT-elaborated Veil modules; `weak.veil.smt.trust = false`
  mitigates without settling it. This plan does not rule on it and must not adopt it. It is parked
  on BOTH an owner ruling AND the discriminating measurement above — either one alone is
  insufficient.
- ~~Widening the warm-snapshot fingerprint.~~ **No longer a non-goal — reopened as Phase 8, because
  the premise its decline rested on has lapsed.** The superseded plan declined this with the reason
  stated: changing what invalidates the fingerprint changes what the transport is willing to spend
  money provisioning, so it was treated as a cost-policy change outside the task's bar, with only
  the detection half (Phase 2's `verify`-boundary diagnostic) delivered. That decline was sound
  **given that the native tier was ruled out** — it left only the non-native closure to cover, and
  the non-native closure was not then the suspect surface. The exclusion is retracted, the native
  tier is back in by elimination, and the fingerprint's native-*set* derivation covers neither the
  native artifacts' cross-machine *agreement* nor the non-native closure at all. Prevention is now
  the counterpart to the detection work already done, on the same surface named by the preferred
  fix shape (transport and pin the built `.so` set through the fingerprint / warm-snapshot
  contract). It is scoped as a phase here rather than deferred to a follow-up.
- **Renting a machine.** Nothing below needs one. Phase 6 is instrumentation that rides along on
  the next run someone performs for an unrelated reason; it is explicitly not a reason to spend.
- Recovering either run's specific culprit retroactively. For the first run the remote's own trace
  was never preserved; for the second the remote build's output was never captured. Both are
  limits, recorded as limits.
- Any change to the controls' own encoding, or to the consuming repository's build state or files.
  That repository is read-only to this task.
- The unexplained remote-solve slowdown measured on the same hardware shape — its own task.
- **The `ControlsGenerated` module-set divergence. OUT OF SCOPE FOR THIS TASK, deliberately and by
  name.** A second, independent cause was measured on the same run and it is not this defect:
  `ControlsGenerated` is a filesystem-resolved Lake glob (`lakefile.toml:77-79`) over a directory
  `.gitignore:5` ignores outright, with 2 of 118 on-disk modules tracked, while the transport ships
  the committed tip as a git bundle (`solver-offload-run.sh:318`). The two sides therefore resolve
  *different module sets under one target name, by construction*, and committing a subset cannot
  make them agree. It needs no owner ruling: have the remote run `scripts/gen-controls.sh` from the
  committed seeds, since generation is deterministic and `controls.tsv` plus all 120 files under
  `Controls/seeds/` are tracked. **This is recommended as a NEW task in this repository and is not
  created by this plan.** `810_multi_target_offload_run_one_warm_machine` is adjacent but distinct —
  it is one machine serving several targets, not module-set agreement under one target. No existing
  active task covers it (checked against every entry in `specs/state.json`).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The synthetic three-package workspace does not actually reproduce the non-native refusal (Lake's artifact cache may resolve the perturbed dependency's outputs out of the cache the way it does for the native case) | H | M | Phase 1 carries an explicit non-vacuousness precondition asserting the new root trace carries the `transitive imports`/`importArts` inputs before any verdict is asserted, mirroring the existing `import dynlibs` precondition. If the cache *does* rescue the perturbed non-native sidecar under `toolchain_lake_cached`, that is itself a finding that changes the tier taxonomy, and Phase 1 records it as the assertion's measured outcome rather than forcing the expected one |
| The per-input diagnostic reads a `*.trace.nobuild` that Lake writes only under some invocation shapes, making the diagnostic silently empty on a real refusal | M | L | The file's existence under the shipped `--no-build -o ... --package` form is confirmed live at plan time (two such files present in the real control's build directory). Phase 2's helper reports an explicit, named "no recomputed trace to compare against" line rather than exiting silently when the file is absent |
| Phase 2's covering suite set includes `test-orchestrate-build-dispatch.sh`, which is inside concurrent sibling task 811's declared `file_scope` on this shared working tree | M | M | A failure in that one suite is checked against `git log` and `git status` before being treated as this task's regression, per the dispatch's concurrency note item (4). If the work is confirmed foreign, STOP and report rather than proceeding or dismissing it |
| Phase 5's redeploy regenerates the whole `.claude/` tree, carrying along an uncommitted source-store edit this task did not make (`agent-system/extensions/core/scripts/lake-build-guard.sh`, flagged by the dispatch's dirty-tree warning) | M | H | `.claude/` is a gitignored, disposable deploy artifact and redeploy is the dispatch's own named remedy, so this is acceptable rather than avoidable — but it is a real behavioural change to what the next session reads. Phase 5 re-reads `git status --short` immediately beforehand, never stages that path, and records in its own notes which foreign uncommitted edits the regeneration carried |
| Writing a verdict into a durable domain note on the strength of a measurement this plan did not make first-hand | M | M | Phase 4 marks every claim MEASURED / BY-ELIMINATION / NOT-EXCLUDED and names its provenance. The flat "no ceiling on the transport" wording already sitting uncommitted in `cloud-offload.md` is the concrete instance of this risk having already materialized once, and Phase 4 amends it rather than extending it |
| `cloud-offload.md` is a deliverable under the no-task-references and no-record-versioning rules; a diagnosis write-up naturally reaches for "the failing run" narration and task citation | L | M | Phase 4's tasks state the constraint explicitly and its criteria run gate 4 (green at the starting commit, so an absolute pass is owed) plus the record-versioning patterns check |
| The in-flight Phase 4 content is discarded (`git checkout --`) or committed unamended, instead of being amended | H | M | Named twice: in Prior Plan Reference above and as Phase 4's first task. Phase 4 opens by reading the uncommitted diff AND the already-committed registration entry, and enumerating which paragraphs it is amending, before writing anything |
| Half of Phase 4's in-flight output is already committed under a sibling task's commit, so a reader who checks only `git diff` concludes the registration edit was never made and re-does or contradicts it | M | M | Stated explicitly in the Starting commit note, the Premise Re-Validation table, Prior Plan Reference hazard 2, and Phase 4's first task, each naming `ea5468810`. No corrective action is owed on that commit itself |
| `progress/phase-4-progress.json` is resumed as the primary resume point and sends the implementer through the superseded plan's objective list | M | M | Phase 4's first task overwrites it from this plan's own task list. It is the documented primary resume point, so this is not optional hygiene |
| A fix is adopted for the wrong component — the symptom disappears on the measured target because the perturbed input happened to be the other one | H | M | Only the component-AGNOSTIC fix is adopted: Phase 8 covers the native artifacts and the non-native closure together, so it is correct whichever co-varying candidate is responsible. The component-SPECIFIC one (`platformIndependent = true`, which drops `import dynlibs` alone) stays parked on both an owner ruling and the discriminating measurement. The capture that discriminates them is Phase 6, and it is cheap and unconditional |
| Phase 8 forfeits the warm snapshot's entire saving by widening the fingerprint until it invalidates on nearly every run — the cost the original decline was right to name | M | M | Phase 8 must measure or bound the non-native closure's actual change frequency BEFORE choosing a width, carry pinning as primary if the measurement says so, and prove with a stability case that an unchanged closure leaves the fingerprint unchanged. A measured-and-declined widening is an acceptable outcome of that phase; an unmeasured one is not |
| Phase 6's capture pulls a large remote log home on every run, or leaks remote state into the ledger | L | M | The capture is bounded by construction: the remote build log, one sha256 line per `import dynlibs` member, and the staged modules' own `*.trace` files — kilobytes, not the build tree. It is routed through the existing `runstate_preserve_evidence` contract Phase 3 just covered with tests, under its own label |
| Phase 7 cannot reach the firing shape synthetically — a single machine cannot genuinely produce two differently-linked `.so` files for the same source | M | H | This is anticipated, not discovered: Phase 7's own Scope Hypothesis states that the honest outcome may be a *modelled* divergence (a deliberately altered `.so` whose consuming trace is what changes) plus a recorded statement that true cross-machine non-reproducibility is not synthesizable locally. A negative answer recorded as a negative answer is the deliverable there, not a forced green assertion |

## Decisions

- **The per-input diagnostic compares the stored `*.trace` against the `*.trace.nobuild` Lake
  itself writes, not against the staged `outputs.jsonl`.** This is what the research round
  actually did by hand to isolate the mismatching input, it needs no additional Lean invocation
  beyond what `verify` already runs, and it works for all three cause tiers — including tier 3,
  where no dependency and therefore no staged mapping entry is involved at all. An
  `outputs.jsonl`-derived comparison would have been blind to exactly the tier research
  discovered.
- **The diagnostic's logic lives in `lib/solver-offload-toolchain-lib.sh` as a named function,
  not inline in the `verify` step.** A library function is unit-testable against synthetic trace
  files, which is what lets Phase 2 assert the diagnostic's output shape without driving a full
  transport run.
- **The new assertions go into the existing `tests/test-solver-offload-replay-gate.sh` rather
  than a new suite file.** A new suite file would need registration in
  `agent-system/extensions/solver/manifest.json`, whose coupling widens the covering suite set
  for its phase from 7 suites to 52 — a real cost for no gain, since the replay-gate suite is
  already the home of both the failure-shape reproductions and the existing case (iv) pin on the
  shipped `verify` step's invocation form.
- **No fix is made to the evidence-capture wiring.** It is present and correct; its absence from
  the first run's record is explained by the wiring postdating that run by about six hours
  (commit `6dcd9ce74`). What is genuinely missing is test coverage, which Phase 3 adds. The second
  run's `run.json` carries an `evidence[]` entry, confirming the wiring works in production.
- **The claim strength of every statement is itself part of the deliverable.** Phase 4 writes
  MEASURED / ESTABLISHED BY ELIMINATION / NOT INDEPENDENTLY EXCLUDED beside each claim rather than
  presenting them in one register. This is a decision about the write-up's form, taken because the
  cost of not doing it is already recorded in this task's own history: a local-against-local hash
  comparison was written down as an exclusion, the exclusion was then relied on, and a plan was
  built on top of it.
- **Instrumentation before any further paid run, with no run of its own.** The discriminating
  measurement (remote `.so` sha256s and the remote `*.trace`) is free when it rides on a run that
  happens anyway, and costs a full provision-and-destroy cycle when it does not. So Phase 6 lands
  the capture and stops; it does not schedule a run, and no phase here authorizes one.
- **The capture site is after the build step unconditionally, not only at the verify-refusal
  site.** The refusal site (`solver-offload-run.sh:545`) is reached only when the gate refuses,
  which means a run that *passes* leaves no baseline to compare a future refusal against — and the
  remote host is still alive at both points, so there is no cost argument for the narrower site.
  A refusal-only capture would also have produced nothing on the second run had the gate passed
  for the module-set reason instead.
- **The `ControlsGenerated` glob divergence is recommended as a separate task rather than absorbed
  here.** It is a genuinely different cause with a different fix and no owner ruling needed;
  folding it in would make this task's own verdict untestable, because a target whose two sides
  resolve different module sets can never exhibit a clean replay regardless of what `depHash` does.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 [COMPLETED], 3 [COMPLETED], 6, 7 | -- |
| 2 | 2 [COMPLETED], 8 | 1 / 6, 7 |
| 3 | 4 | 1, 2, 3, 6, 7, 8 |
| 4 | 5 | 1, 2, 3, 4, 6, 7, 8 |

Phases within the same wave can execute in parallel.

**Document order is not execution order here, and the `Depends on` fields are the authority.**
Phases 1, 2 and 3 are closed. Phases 6 and 7 are new, are independent of everything, and run
first among the open phases; Phase 8 (prevention) follows them; Phase 4 (the write-up) is after all
of those because it must state what they establish; Phase 5 (redeploy) stays last. The phase numbers
of the two open phases carried over from the superseded plan are kept rather than renumbered, so
that `progress/` and `handoffs/` files already on disk keep referring to the same phase they were
written for.

### Phase 1: Extend the synthetic control to the non-native closure shape [COMPLETED]

**Goal**: Reproduce, synthetically and without renting anything, the two refusal tiers the
existing two-module control cannot reach — a Lean-only dependency one hop away whose
import-artifact hash drifts, and a root module whose own recorded source hash goes stale.

**Tasks**:

- [x] Re-read `tests/test-solver-offload-replay-gate.sh` immediately before editing (shared
      working tree, concurrent sibling dispatch this cycle). *(completed)*
- [x] Extend `build_workspace` from two synthetic packages to four surfaces: the existing `dep`
      (`precompileModules = true`), a new Lean-only dependency package declaring **no**
      `precompileModules` and no `extern_lib`, a sibling module inside the `root` package that
      `Root/Basic.lean` imports, and the existing `Root` target. Mirror the real control's shape:
      the Lean-only dependency is `public import`-ed and the sibling is meta-imported.
      *(completed: `leandep` package + `Root/Sibling.lean`, meta-imported; all four of
      `dep`/`leandep`/`root`/`Root.Sibling` now require `module` headers on both ends of every
      `public import`/`meta import`, confirmed live against Lake 4.35.0)*
- [x] Add a non-vacuousness precondition, in the same shape as the existing `import dynlibs`
      check: assert the new root trace's `inputs` carry both a
      `<lean-only-dep> transitive imports` entry and a `<sibling>:importArts` entry. Without
      them the new cases assert nothing, and the suite must say so by name rather than pass.
      *(completed)*
- [x] Add case (v): perturb the Lean-only dependency's own top-level `.olean.hash` sidecar after
      the real `stage`/`unstage` round trip, then run the shipped gate form through
      `toolchain_lake_cached`. Assert out-of-date (non-zero exit, `out-of-date` in the output,
      the root module named). This is the load-bearing new assertion: unlike the native tier, the
      cache environment is expected **not** to rescue it, which is exactly why the three-site fix
      was necessary but not sufficient on the real control.
      *(deviation: altered — measured directly that a bare `.olean.hash` sidecar tamper IS
      rescued by `toolchain_lake_cached` on this toolchain, for the non-native surface exactly as
      for the native one: `LAKE_ARTIFACT_CACHE=true` recomputes `depHash` fresh from the real
      files and finds a matching cache entry regardless of sidecar content. Implemented instead
      via the plan's own explicit contingency: `leandep` is rebuilt on the LOCAL tree with
      genuinely different real content, so the fresh recompute itself no longer matches any
      cached entry. Confirmed non-rescuable: exit 3, `out-of-date`, under the cache environment)*
- [x] Add case (vi): restore the sidecar byte-for-byte, confirm the gate flips back to exit 0 on
      the same tree (the positive control that keeps case (v) non-vacuous), then rewrite the root
      module's own recorded source-hash input in its stored `.trace` to a different value and
      assert the identical refusal signature with no dependency involved. Restore from a backup
      afterwards.
      *(deviation: altered — case (v)'s own restore reverts leandep's content and rebuilds,
      confirmed back to exit 0. For case (vi): measured directly that editing only the `depHash`
      field inside `Root/Basic.trace` by hand is ALSO rescued the same way (recompute-from-real-
      files bypasses the on-disk trace edit entirely). Implemented instead by editing
      `Root/Basic.lean`'s own real file content, confirming refusal, then reverting the file
      byte-for-byte via a backup copy and confirming the gate flips back to exit 0 on the same
      tree)*
- [x] Add an assertion that the three tiers are not distinguishable from the gate's own message:
      capture cases (i), (v) and (vi) outputs and assert all three contain the same bare
      `out-of-date` line — the measured justification for Phase 2's diagnostic existing at all.
      *(completed)*
- [x] Extend the suite's header block to describe the four surfaces, the three tiers, and why
      case (v) expects refusal *under* the cache environment. *(completed, including the
      "MEASURED CORRECTION" subsection documenting the sidecar/trace-field rescue finding above)*
- [x] Keep every lake invocation inside the suite's existing per-side `LAKE_CACHE_DIR` scratch
      isolation; never touch the real toolchain cache. *(completed)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path
set resolved exactly one suite and no sentinel, so
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-replay-gate.sh`
is the complete covering check for this edit.

**Scope Hypothesis**: this phase asserts the suite grows from its plan-time-measured baseline of
8 passing assertions (measured first-hand at `14175c911`, not carried) to roughly 13-15, and
asserts that perturbing a non-native dependency's `.olean.hash` reproduces exit 3 *under*
`toolchain_lake_cached`. Confirm both at implementation time by running the suite and reading its
own `Results:` line; if the cache environment *does* rescue the perturbed non-native sidecar, record
that measured outcome and carry the correction into Phase 4's write-up rather than forcing the
expected assertion.

**Measured at implementation time**: the suite grows to **15 passing assertions, 0 failed**
(within the predicted 13-15 range). The cache environment DOES rescue a bare `.olean.hash`
sidecar tamper for the non-native surface — the predicted contingency fired. Measured mechanism:
`toolchain_lake_cached` drives a content-addressed cache lookup keyed by a freshly recomputed
`depHash`; recomputing from the real, untampered files reproduces the original (correct) depHash
regardless of sidecar content, and that depHash already has a matching cache entry (root's own
earlier `-o outputs.jsonl` staging was measured to cover `dep`'s and `leandep`'s own artifacts
too, not only root's own). The same rescue was independently measured for a bare `.trace`
`depHash`-field edit (the literal mechanism case (vi) originally specified). Both cases were
therefore implemented via genuine content divergence instead (leandep rebuilt with different
real content for case v; `Root/Basic.lean`'s own real file content edited-then-reverted for case
vi) — carried into Phase 4's write-up per this note's own instruction. See the suite's own
"MEASURED CORRECTION" header subsection for the full account.

**Files to modify**:

- `agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` - extend the
  synthetic workspace to four surfaces; add cases (v), (vi) and the same-message assertion; update
  the header block

**Verification**:

- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` exits 0
  with a `Results: N passed, 0 failed` line, N strictly greater than the measured baseline of 8.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-replay-gate.sh`
  passes (the direct source-store run is the real evidence here, since this is a source-store edit
  that Phase 5 has not yet redeployed).
- Reverting either new case's perturbation step by hand turns that case red, demonstrating it is
  not vacuous.
- Gate 3's deployed-vs-source drift component is **deferred by name to Phase 5**; this phase does
  not assert a clean pass on it.

---

### Phase 2: Print the per-input comparison on gate refusal [COMPLETED]

**Goal**: Convert the gate's bare "target is out-of-date" refusal into a verdict that names the
specific trace input whose hash differs, with both values — the comparison the gate has never
printed and whose absence cost a multi-hour forensic reconstruction.

**Tasks**:

- [x] Re-read all three target files immediately before editing. *(completed)*
- [x] Add `toolchain_trace_input_diff <repo_dir> <module_name>` to
      `lib/solver-offload-toolchain-lib.sh`: resolve the module's dotted name to its build-directory
      path, read the stored `*.trace` and the `*.trace.nobuild` Lake's own `--no-build` run just
      wrote, and print each input key whose hash differs with both values plus the enclosing
      `depHash` pair. Print a named, explicit line when either file is absent or unparseable —
      never exit silently, and never fail the caller (the gate's verdict stands either way).
      *(completed: flattens the trace's nested `inputs` tree to a flat `{leaf-key: hash}` map via
      a jq helper, keyed by the deepest string key whose value is scalar, then diffs depHash and
      every leaf key between stored and fresh)*
- [x] Classify each differing input against the three-tier order in its output: an
      `import dynlibs` entry (tier 1, native), a `transitive imports`/`importArts` entry (tier 2,
      non-native dependency), or the module's own source-file entry (tier 3, stale root trace).
      *(completed)*
- [x] Call the new function from `solver-offload-run.sh`'s `verify` step at the refusal site,
      after the existing `grep` of the gate output and before `runstate_preserve_evidence`, so its
      output is on the captured stream the evidence capture preserves. Derive the module name from
      the gate output's own `out-of-date` line rather than assuming the target name.
      *(completed: derives the failing module name(s) from the gate's own "Some required targets
      logged failures:" bullet list via `awk`, looping `toolchain_trace_input_diff` once per
      named module)*
- [x] Extend the `verify` step's dry-run branch to announce the diagnostic the same way it
      announces the gate, so the dry-run suite keeps covering this step's control flow.
      *(completed)*
- [x] Add assertions to `tests/test-solver-offload-replay-gate.sh` driving
      `toolchain_trace_input_diff` against synthetic trace-file pairs — one differing in a native
      `import dynlibs` entry, one in a non-native `importArts` entry, one in the module's own
      source entry, one identical pair, and one with the recomputed file absent — asserting each
      output names the right input, both hashes, and the right tier. *(completed)*
- [x] Add an assertion, in the shape of the suite's existing case (iv), that the shipped `verify`
      step actually calls the diagnostic at its refusal site. *(completed)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path
set returned seven real suites and no sentinel —
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-orchestrate-build-dispatch.sh`
is the complete covering check, and the new function adds no symbol any module outside this
extension's own scripts calls.

**Scope Hypothesis**: this phase assumes `lake build --no-build -o ... --package ...` leaves a
`*.trace.nobuild` beside the stored `*.trace` for the refused module. Confirmed first-hand at
plan time against the real control's build directory (two such files present), not carried from
the research report. Confirm again at implementation time by listing that directory after the
synthetic gate run in Phase 1's workspace; if the synthetic case does not produce one, the
helper's absent-file branch is what the suite asserts instead, and the real-run path is recorded
as untested rather than claimed.

**Files to modify**:

- `agent-system/extensions/solver/scripts/lib/solver-offload-toolchain-lib.sh` - add
  `toolchain_trace_input_diff` with its three-tier classification
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - call the diagnostic at the
  `verify` step's refusal site; announce it in the dry-run branch
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` - unit
  assertions over synthetic trace pairs; a call-site pin in the shape of case (iv)

**Verification**:

- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` and
  `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` both exit 0.
- The seven-suite source-store `run-all.sh --only` run named in the Tier Justification passes.
  **Concurrency caveat**: `test-orchestrate-build-dispatch.sh` is inside sibling task 811's
  declared `file_scope` this cycle — on a failure there, check `git log` and `git status --short`
  first and STOP and report if the work is foreign, rather than treating it as this task's
  regression.
- Driving the diagnostic by hand against Phase 1's case (v) and case (vi) trees prints a differing
  input with both hashes, and names a different tier for each.
- Gate 3's deployed-vs-source drift component is **deferred by name to Phase 5**.

---

### Phase 3: Cover the evidence-capture path with a test [COMPLETED]

**Goal**: Give `runstate_preserve_evidence` test coverage, so the mechanism that makes the next
real refusal diagnosable at all cannot regress silently. It carries none today.

**Tasks**:

- [x] Re-read `tests/test-solver-offload-runstate.sh` immediately before editing. *(completed)*
- [x] Add a case asserting a happy-path capture: given a run directory and three existing paths,
      the function copies all three under `evidence/<label>/`, appends exactly one `evidence[]`
      entry carrying `label`, `path`, `items` and `at`, and leaves the rest of `run.json`
      unchanged. *(completed)*
- [x] Add a case asserting append-only behaviour across two calls with different labels: two
      entries, in call order, neither overwriting the other. *(completed)*
- [x] Add a case asserting the best-effort contract: a mix of existing and absent paths copies
      only what exists and records the real count; an all-absent call writes no `evidence[]` entry
      at all and still returns 0. *(completed)*
- [x] Add a case asserting non-fatality: a call against an unknown run id returns 0 and writes
      nothing. *(completed)*
- [x] Add a case asserting a directory argument is captured recursively, since the real call site
      passes the returned staging tree as one of its three arguments. *(completed)*
- [x] Use the suite's existing scratch-root isolation so no real run record under
      `~/.local/state/solver-offload/` is read or written. *(completed: reuses the file's own
      `XDG_STATE_HOME="${WORKDIR}/state-atomic"` override set at the top of the suite)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path
set resolved six real suites and no sentinel, so
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-runstate.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-estimate.sh,test-solver-offload-ledger.sh`
is the complete covering check for this edit.

**Scope Hypothesis**: this phase asserts the suite grows from its plan-time-measured baseline of
16 passing assertions (measured first-hand at `14175c911`, not carried) to roughly 22-24, and
asserts that `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` needs
**no** change — the function is already present and correct, and what is missing is only coverage.
That library file is declared below as a contingency path precisely because the hypothesis names
it: confirm by reading the function before writing the cases, and if any case genuinely cannot
pass without a library change, make it there (declared, therefore commit-safe) and record the
deviation rather than widening scope silently.

**Measured at implementation time**: the suite grows to **25 passing assertions, 0 failed**
(slightly above the predicted 22-24 range — nine new cases rather than six to eight, since the
happy-path case decomposes into three separate assertions). `solver-offload-runstate-lib.sh`
needed **no** change, confirming the hypothesis: `runstate_preserve_evidence` was already present
and correct. Confirmed non-vacuous directly: stubbing the function to a bare `return 0` (via a
temporary library edit, reverted immediately after, confirmed via `git diff` to leave no trace)
turned 6 of the 9 new cases red.

**Files to modify**:

- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` - five new cases
  over `runstate_preserve_evidence`
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` - contingency only;
  expected unchanged, declared so a needed correction is not dropped from the commit pathspec

**Verification**:

- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` exits 0 with
  `Results: N passed, 0 failed`, N strictly greater than the measured baseline of 16.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-runstate.sh`
  passes.
- Temporarily stubbing `runstate_preserve_evidence` to a bare `return 0` turns the new cases red,
  demonstrating they are not vacuous.
- Gate 3's deployed-vs-source drift component is **deferred by name to Phase 5**.

---

### Phase 4: Record the diagnosis at its real strength, the ranked fix shapes and the conditional ceiling answer [COMPLETED]

**Goal**: Leave `cloud-offload.md` stating what is actually known about a cross-machine replay
refusal, with each claim's strength marked, the ranked fix shapes recorded without either being
adopted, and the ceiling question answered conditionally rather than closed — so the next reader
neither re-derives the mechanism nor inherits an overclaim.

Marked `[PARTIAL]`, which is the accurate aggregate for a phase whose dispatch was stopped mid-run:
real output exists (the `cloud-offload.md` subsections and the committed registration `summary`),
and real work remains. It is deliberately **not** `[NOT STARTED]`, which would invite discarding
that output, and deliberately not `[IN PROGRESS]`, which would imply a live dispatch. Note the
disagreement a resuming implementer will see and must not resolve in the progress file's favour:
`progress/phase-4-progress.json` lists all ten of the superseded plan's objectives as
`not_started`, which the working tree contradicts.

**Tasks**:

- [x] **Before writing anything**: read `git diff` over
      `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`, and read the
      `project/solver/domain/cloud-offload.md` entry of
      `agent-system/extensions/solver/index-entries.json` **as committed** (its edit landed inside
      `ea5468810`, so no diff shows it). Enumerate in the phase's own notes which of the three
      in-flight paragraph groups (the Fingerprint "second, equally accepted gap" paragraph; the
      `### Beyond the native case` subsection; the `### The replay gate` amendment) are being kept,
      amended or replaced. Do **not** `git checkout --` the uncommitted path and do **not** commit
      it unamended. *(completed: all three in-flight groups AMENDED, none discarded or committed
      unamended. The `git diff` and the committed `index-entries.json` summary were both read before
      any edit)*
- [x] Overwrite `progress/phase-4-progress.json` from this task list. It is the documented primary
      resume point and the file on disk belongs to the superseded plan's Phase 4. *(completed)*
- [x] Re-read all three target files immediately before editing. *(completed)*
- [x] **Amend the `### Beyond the native case` subsection so it is about cross-machine divergence,
      not only single-machine drift.** *(completed: the per-key table and the "key-agreement
      failure over a faithful content transport" framing are both in place)*
- [x] **Mark every claim in the subsection with its strength.** *(completed: four claims marked
      MEASURED, one ESTABLISHED BY ELIMINATION NOT BY MEASUREMENT, one NOT INDEPENDENTLY EXCLUDED,
      in the new per-key table's three-claim list and the paragraphs around it)*
- [x] **Record the evidence gap as the reason the mechanism is unproven.** *(completed: the "The
      evidence gap" paragraph, naming the capture mechanically and naming Phase 6's build-step probe
      as what closes it)*
- [x] **Retract the flat "no ceiling on the transport" wording and replace it with a conditional
      answer.** *(completed: "The ceiling, stated conditionally rather than asserted flatly"
      paragraph; `grep -n` over the file finds no flat no-ceiling or flat dynlib-causation
      assertion)*
- [x] **Record the two fix shapes, ranked, with the second marked as parked and not an agent's
      call. State Phase 8's actual outcome.** *(completed: "The two ranked fix shapes, neither
      adopted here" paragraph states Phase 8's ACTUAL outcome — widening carried, pinning recorded
      as preferred but not implemented because it needs a real host this task has no authorization
      to rent — not the intention the plan originally expected (pinning-primary). The parked
      alternative is stated with its own soundness-relevant reasoning)*
- [x] **State the scope correction**: this is not specific to one target. *(completed: "Not
      specific to one target" paragraph, naming a second control module independently found to carry
      the identical dynlib set and `importArts` entry)*
- [x] **Name the module-set divergence as a separate, out-of-scope cause.** *(completed: "The
      module-set divergence is a separate, excluded cause" paragraph)*
- [x] Keep the verified hash basis and the two measured negatives as already written. *(completed:
      unchanged)*
- [x] Keep the worked example with both hashes as already written, and keep its stated limit.
      *(completed: unchanged)*
- [x] **Amend the Fingerprint section's uncommitted "second, equally accepted gap" paragraph.**
      *(completed, and superseded by a stronger amendment than originally scoped: because Phase 8
      widened the digest itself rather than merely addressing the gap descriptively, the paragraph
      is now "Widened to the whole dependency closure" — it states the digest's own current coverage
      directly rather than naming a gap that Phase 8's actual delivered work closed at the
      snapshot-reuse half. The native `.so` set is named explicitly ("What this does not claim"
      paragraph) alongside the non-native closure, and the disposition matches Phase 8's actual
      carried outcome, not the originally intended one)*
- [x] Point `### The replay gate` at the extended negative control's new cases and at the per-input
      diagnostic by function name. *(completed: the new paragraph names cases (vii)/(viii) and
      states, in the control's own terms, what it models and does not model)*
- [x] **Review both of this note's registration descriptions against the final content and reach a
      stated conclusion about each.** *(completed: `index-entries.json`'s `summary` field rewritten
      to name the whole-closure fingerprint, the unconditional evidence capture, the per-key
      divergence account, the conditional ceiling, the two ranked fix shapes, and the module-set
      exclusion; `README.md`'s row rewritten in step with it, with its review-conclusion column
      stating the enumeration is extended for genuinely new subjects, not a reword of an existing
      one)*
- [x] Reconcile the coupled `line_count` for this file by running
      `bash .claude/scripts/generate-context-line-counts.sh --write`. *(completed: `438` -> `573`,
      confirmed exact on a second run after the remaining edits)*
- [x] Write every one of the above with no task-number citation and no record-versioning language.
      *(completed and verified mechanically: `check-task-references.sh` and
      `check-record-versioning.sh` both report 0 unexempted occurrences against `cloud-offload.md`,
      `README.md`, and `index-entries.json`. Two phrasings that read as draft-history narration on
      first pass ("an earlier draft of this note...", "a prior exclusion... is retracted") were
      caught on review and rewritten to state the current design directly, even though neither
      would have been mechanically BLOCKED — "no longer"/"previously" without an adjacent version
      token is this repository's own ADVISORY, not BLOCKING, tier)*
- [x] **Drive-by accuracy fix, outside the task list but inside this phase's own declared file**:
      the "Run Script" section's own step list read "Eight resumable steps... destroy" with no
      `verify` step at all -- stale since Phase 2 added `verify` as a declared `STEPS` member.
      Corrected to "Nine resumable steps... verify -> destroy", and the "Run record" paragraph's
      `evidence[]` account extended to name both call sites (the pre-existing refusal-site capture
      and Phase 6's new unconditional build-step capture) instead of only the first.
- [x] **Drive-by manifest-completeness fix, discovered by this phase's own gate-3 check, not in the
      task list**: `scripts/lib/solver-offload-remote-probe.sh` (new in Phase 6) was not registered
      in the extension manifest's `provides.scripts`, which gate 3 reported as a NEW FAIL distinct
      from the deferred deployed-vs-source drift class. Fixed via the gate's own named repair
      (`sync-manifest-scripts.sh --write`) rather than deferred, since an unregistered new file is
      not a staleness question Phase 5's redeploy would resolve on its own.

**Timing**: 2 hours

**Depends on**: 1, 2, 3, 6, 7, 8

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path
set returned a mixed output — real suites alongside the sentinel for the pure-guidance markdown
file — so no sentinel claim is made and the covering check is named as the one command "narrow"
means: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md agent-system/extensions/solver/index-entries.json agent-system/extensions/solver/README.md`.

**Scope Hypothesis**: this phase asserts `cloud-offload.md` ends between roughly 480 and 520 lines
— it reads 438 in the working tree right now with the uncommitted write-up already in it, and the
amendments above add the per-key table, the claim-strength marking, the ranked fix shapes and the
conditional ceiling answer while deleting the flat no-ceiling wording. It further asserts that
**both** registration descriptions need work, but for different reasons: `index-entries.json`'s
summary is already amended and committed and needs re-review against the final text, while
`README.md`'s row is untouched and carries the pre-existing enumeration. Confirm the line delta with
`wc -l` after the edit; "no registration change required" is only recordable after reading both
descriptions against the final content, never before. The committed `line_count` reads `438` today;
re-run the generator after the edit rather than trusting it.

**Measured at implementation time**: `cloud-offload.md` ends at **573 lines** (above the
hypothesised 480-520 range — the per-key table, the four-claim strength breakdown, the evidence
gap, the conditional ceiling, the two ranked fix shapes, the module-set-divergence pointer, the
widened Fingerprint section, and the extended replay-gate paragraph together ran longer than
estimated). Both registration descriptions needed work, confirmed by reading each against the
final content rather than assumed: `index-entries.json`'s summary and `README.md`'s row were both
rewritten to name the genuinely new subjects this round of work added. `line_count` is now `573`,
confirmed exact by a second generator run.

**Files to modify**:

- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - the
  cross-machine key-divergence account with per-claim strength marking, the per-key table, the
  evidence gap, the conditional ceiling answer replacing the flat one, the ranked fix shapes with
  the parked one marked, the scope correction, the out-of-scope module-set pointer, and the
  amended Fingerprint gap paragraph
- `agent-system/extensions/solver/index-entries.json` - this note's `summary` re-reviewed against
  the final text, and its coupled `line_count`, regenerated
- `agent-system/extensions/solver/README.md` - this note's table row: the enumerating description
  and its review-conclusion column

**Verification**:

- `bash .claude/scripts/check-task-references.sh` exits 0 with `PASS: 0 unexempted
  task-reference occurrences` — an absolute criterion, correct because gate 4 is green at the
  starting commit.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-index-entries-schema.sh,test-generate-context-line-counts.sh,test-lint-extension-readme-table.sh,test-context-reachability.sh,test-check-record-versioning.sh,test-check-task-references.sh`
  passes — the direct source-store run, since these edits are not yet redeployed.
- `bash .claude/scripts/check-extension-docs.sh` no longer reports the Rule R `line_count`
  mismatch for `project/solver/domain/cloud-offload.md`, and its FAIL count is **baseline-relative**:
  no new FAIL item relative to the 7 measured at `14175c911`, with the Rule R item cleared and the
  deployed-vs-source drift items (which this task's own source edits will have increased)
  **deferred by name to Phase 5**. Read per-item, never by the script's exit code alone.
- A read-through of the written subsections confirms every number in them is either measured in
  this phase or named with the record it came from, **and** that every claim carries one of the
  three strength markers. A claim with no marker is a defect in this phase's output.
- `grep -n` over the written subsections finds no flat assertion that the transport has no ceiling
  and no flat assertion that dynlibs are the cause — the two overclaims this phase exists to avoid.

---

### Phase 5: Redeploy the converged tree and close [COMPLETED]

**Goal**: Put this task's source-store edits into force in the deployed tree a real run actually
reads, clear the deployed-vs-source drift this plan's earlier phases deferred, and close out the
task's verification.

**Tasks**:

- [x] Re-read `git status --short` and `git log --oneline -5` immediately beforehand. Record which
      uncommitted source-store edits outside this task's `file_scope` are present — at the start
      of this invocation that was `agent-system/extensions/core/scripts/lake-build-guard.sh` — and
      which of them the regeneration will therefore carry into `.claude/`. If a foreign *commit*
      or a build nobody in this task started is observed, STOP and report rather than proceeding.
      *(completed: `agent-system/extensions/core/scripts/lake-build-guard.sh` is CLEAN at this
      phase's start -- the foreign dirty edit named in the dispatch's own Dirty Tree Warning
      resolved (committed or reverted by whatever else was touching it) before this phase ran.
      `git log --oneline -5` showed only this task's own prior-phase commits; no foreign commit
      or build observed)*
- [x] Run the redeploy under a bounded wait, never the Bash tool's default timeout:
      `timeout 540 bash .claude/scripts/deploy-headless.sh`, with the tool timeout raised to
      600000ms per `context/patterns/external-process-wait.md` rule 1. *(completed: `[deploy-headless]
      Verification passed.` / `RESULT=landed_verify_clean`, 43 checks, 0 failures)*
- [x] Re-run `bash .claude/scripts/check-extension-docs.sh` and compare per-item against this
      plan's recorded 7-FAIL baseline at `14175c911`. *(completed: `PASS: all extensions OK`, 0
      FAILs -- every one of the 7 baseline FAILs is cleared: the Rule R `line_count` item by
      Phase 4's regeneration, and all 6 deployed-vs-source drift items (which had temporarily
      grown to 6 different files plus one NEW manifest-registration gap, both already resolved in
      Phase 4) by this phase's own redeploy)*
- [x] Re-run the extended suites from the **deployed** tree now that it is current, confirming the
      edits are in force where a real run reads them. *(completed: `run-all.sh --only
      test-solver-offload-replay-gate.sh,test-solver-offload-runstate.sh,test-solver-offload-run-dryrun.sh`
      -- "Mode: deployed" -- 3 passed, 0 failed)*
- [x] Record, in the phase's own verification notes, that the complete gate set is deferred to the
      orchestration close rather than independently run here. *(completed: recorded here and in
      `progress/phase-5-progress.json` -- the in-dispatch obligation was discharged via
      `verify-touched.sh` over this task's own touched paths, scoped per the dispatch's own Batch
      Gate Deferral directive; the complete gate set is deferred by name to the once-per-invocation
      orchestration close, never independently run in this dispatch)*

**Timing**: 0.5 hours

**Depends on**: 1, 2, 3, 4, 6, 7, 8

**Verification Tier**: full

**Tier Justification**: `full` is claimed on the shape of the action, not on a suite measurement:
this phase's only declared path is the reserved whole-tree sentinel, so there is no narrower path
set a selector could resolve a covering suite list from. The tier is discharged by the deployed
tree's own re-run plus the gate comparison in Verification below, and the complete gate set is
deferred by name to the orchestration close.

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; the
  reserved sentinel declares that implicit scope claim over the entire deployed tree, which no
  real path can express

**Verification**:

- `timeout 540 bash .claude/scripts/deploy-headless.sh` completes without error.
- `bash .claude/scripts/check-extension-docs.sh`: the six deployed-vs-source script-drift FAILs
  deferred from Phases 1-4 are cleared for every `solver` script, and the Rule R `line_count`
  item is cleared. Read per-item against the recorded baseline of 7 FAILs at `14175c911`; a
  residual drift FAIL for `scripts/lake-build-guard.sh` is reported with the foreign uncommitted
  edit that explains it rather than silently absorbed.
- `bash .claude/scripts/tests/run-all.sh --only test-solver-offload-replay-gate.sh,test-solver-offload-runstate.sh,test-solver-offload-run-dryrun.sh`
  passes from the deployed tree.
- **In-dispatch obligation**: `bash .claude/scripts/verify-touched.sh` over this task's own
  touched paths, which is a true read now that the redeploy has landed. The **complete gate set
  is deferred to the orchestration close** (the once-per-invocation batch gate stage), not
  independently invoked here.

---

### Phase 6: Hand the working evidence wiring the remote-side payload, and test that it arrives [COMPLETED]

**Goal**: Make the transport bring home, on every run, the three things whose absence is the only
reason the mechanism is unproven: the remote build step's own output, the remote `import dynlibs`
members' digests, and the remote `*.trace` for every module it stages. This is free when it rides
on a run that happens for another reason, and it discriminates the dynlib candidate from the
`Veil:importArts` candidate outright. **It must land before any further paid diagnostic run.**

**What this phase is not.** It is not a fix to the durable evidence-capture wiring, which is present
and correct: `runstate_preserve_evidence` and its verify-refusal call site landed in `6dcd9ce74`,
and the second run's own `run.json` carries the `evidence[]` entry that confirms it fires in
production. The first failing run's missing `evidence[]` is explained by that commit postdating it
by about six hours — historical, not a defect. What is genuinely absent is any *remote-side* payload
for that wiring to preserve: one call site at `solver-offload-run.sh:545`, three local paths,
`REMOTE_LOG` never fetched, and nothing in the extension hashing a `.so`. So this phase extends what
the working wiring is handed and then proves, by test, that the remote `depHash` components and
remote `.so` digests are among them. Test coverage alone could not have closed this, because there
was no capture for a test to exercise; and no change to `runstate_preserve_evidence` itself is
expected or wanted.

**Tasks**:

- [x] Re-read all declared target files immediately before editing (shared working tree,
      concurrent sibling dispatches on this repository). *(completed)*
- [x] After the `build` step's bounded poll completes — on success as well as on failure — fetch
      the remote build log (`${REMOTE_LOG}`, `/root/offload-build.log`) to the run's local scratch
      through the existing `_remote_copy_from` seam. Today only the failure branch so much as
      mentions it, and only in a message pointing at a file on a host that is about to be
      destroyed, which is why `offload-run.log` shows `=== step: build ===` followed immediately by
      `=== step: stage ===` with nothing between them. *(completed: the fetch is performed by the
      new standalone `lib/solver-offload-remote-probe.sh`, copied to the remote once via
      `_remote_copy_to` and run via `_remote_exec` with `${REMOTE_LOG}` as its third argument; the
      script copies the log into the evidence directory on the far side of the seam, which is then
      brought home as part of the whole evidence directory via `_remote_copy_from`)*
- [x] Add a bounded remote probe, run through the same `_remote_exec` seam, after the build and
      before `destroy`, capturing: (a) `sha256sum` of every `import dynlibs` member named in the
      staged modules' own traces — resolve the member list from the remote traces themselves rather
      than hard-coding the three current `.so` paths, so the probe does not silently go stale when
      the dependency set changes; (b) the remote `*.trace` file for every module the run stages;
      (c) the remote `lake env printenv` values for `LAKE_ARTIFACT_CACHE`, `LAKE_RESTORE_ARTIFACTS`
      and `LAKE_CACHE_DIR`. Bound the capture to these: kilobytes, never a build tree. *(completed:
      `solver-offload-remote-probe.sh` resolves the member list by scanning every captured trace's
      JSON for string values ending `.so` via `jq '.. | strings | select(endswith(".so"))'`, never a
      hard-coded path list)*
- [x] Route the captured files through `runstate_preserve_evidence` under its own label (distinct
      from `verify-gate-failure`), so they land in the run record's `evidence[]` the same way the
      gate's own refusal payload does and survive the server's destruction. Phase 3 just gave that
      function test coverage, so this reuses a covered contract rather than inventing a second one.
      *(completed: label `remote-build-probe`; `lib/solver-offload-runstate-lib.sh` itself needed no
      change, confirming the Scope Hypothesis — confirmed via `git diff`, empty)*
- [x] Make the capture **non-fatal in every branch**: a failed fetch, an unreachable host, or a
      missing remote file prints a named line and never changes the run's own outcome or the gate's
      verdict. A diagnostic that can fail a run is worse than no diagnostic. *(completed: every
      fallible step — the probe-script copy, the remote probe invocation, and the evidence-directory
      fetch — is wrapped with an explicit `[WARN]`-prefixed fallback and never sets `RUN_FAILED`;
      measured directly by hiding the probe script, case (11) below)*
- [x] Extend the dry-run branch so it announces the capture the way it announces every other remote
      operation, keeping `test-solver-offload-run-dryrun.sh`'s coverage of this step's control flow
      intact. *(completed: the capture code path is unconditional — it actually RUNS under dry-run
      against the local stand-in, same as the stage/return guard calls, rather than only printing a
      "[DRY-RUN] would run" line; the dry-run build branch additionally seeds a synthetic native
      dependency and its consuming module's own trace so the probe has real content to find)*
- [x] Add assertions to `tests/test-solver-offload-run-dryrun.sh` that the build step performs the
      log fetch and the probe through the `_remote_copy_from`/`_remote_exec` seams, and that a
      simulated failure of either leaves the run's own exit status unchanged. *(completed: cases
      (10)/(11); suite grows from 23 to 29 passing assertions)*
- [x] Add an assertion to `tests/test-solver-offload-runstate.sh` that the new evidence label
      appends its own `evidence[]` entry without disturbing a pre-existing `verify-gate-failure`
      entry — the append-only property Phase 3's cases already established, exercised for the
      second label. *(completed: case (f), naming both real labels; suite grows from 25 to 27
      passing assertions)*
- [x] **Assert the arrival of the payload, not merely the call.** Add a dry-run assertion that,
      after the build step, the run record's `evidence[]` carries the new label AND that the
      captured tree actually contains (a) a build-log file, (b) a digest line per `import dynlibs`
      member, and (c) one trace file per staged module — driven against the dry-run branch's
      synthetic remote so it needs no host. A test that only pins the call site would pass against
      a capture that silently preserves nothing, which is exactly the failure mode this phase's own
      history argues against. *(completed: cases (10b)/(10c)/(10d), confirmed against the synthetic
      native dependency the dry-run build step now seeds)*
- [x] **Assert the end-to-end discrimination property on synthetic input**: given two captured
      trace sets differing only in an `import dynlibs` member, and a second pair differing only in
      a `Veil:importArts`-shaped entry, the captured evidence is sufficient to tell which — driven
      through the existing `toolchain_trace_input_diff` Phase 2 added. This is the assertion that
      the capture is *adequate to its purpose*, not just present. *(deviation: discharged by
      existing coverage rather than a new assertion — Phase 2's own cases (a)/(b) in
      `tests/test-solver-offload-replay-gate.sh` already drive `toolchain_trace_input_diff` against
      exactly a native-dynlib-differing pair and a non-native-`importArts`-differing pair, each
      asserting the correct, distinct tier. This phase's case (10c) additionally confirms the
      captured trace content `toolchain_trace_input_diff` would read is faithfully preserved by the
      new probe, closing the gap between "the function discriminates" and "the capture preserves
      what the function needs")*
- [x] Record in the phase's own notes that this phase performs **no run** and authorizes none, and
      that the remote-side claim remains untested against a real host until one happens for an
      unrelated reason — stated as a limit, never as coverage. *(completed: recorded in
      `progress/phase-6-progress.json`'s objective 11 note, and restated here: no real host was
      contacted by this phase; the remote-side claim — that a real host's own digests and traces
      arrive home intact — remains untested against a real host until one happens for an unrelated
      reason)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path set
returns ten real suites and no sentinel —
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-estimate.sh,test-solver-offload-ledger.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh`
is the complete covering check. **Concurrency caveat, same as Phase 2's**:
`test-orchestrate-build-dispatch.sh` is inside sibling task 811's declared `file_scope` on this
shared tree — on a failure there, check `git log` and `git status --short` first and STOP and
report if the work is foreign, rather than treating it as this task's regression.

**Scope Hypothesis**: this phase asserts the capture needs **no** change to
`lib/solver-offload-runstate-lib.sh` — `runstate_preserve_evidence` already takes a label and a
variadic path list, which is exactly this call's shape — and that the whole change is confined to
the build step plus the two suites. That library file is declared below as a contingency path
precisely because the hypothesis names it: confirm by reading the function before writing the call,
and if the second label genuinely cannot be appended without a library change, make it there
(declared, therefore commit-safe) and record the deviation. It further asserts the remote traces
are readable at the staged modules' usual build-directory paths on the remote; if the remote's
build directory layout differs from the local one, record the measured layout rather than forcing
the assumed path.

**Files to modify**:

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - fetch the remote build log in
  both branches of the build step; add the bounded remote probe; route both through
  `runstate_preserve_evidence`; announce in the dry-run branch
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` - contingency only;
  expected unchanged, declared so a needed correction is not dropped from the commit pathspec
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - assertions
  over the fetch, the probe, and the non-fatality of both
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` - the
  second-label append assertion

**Verification**:

- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` and
  `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` both exit 0,
  each with strictly more passing assertions than it carried on entering this phase (re-measure on
  entry; do not trust the carried 25 for the runstate suite).
- The ten-suite source-store `run-all.sh --only` run named in the Tier Justification passes, with
  the concurrency caveat above applied to the one foreign suite.
- Simulating a failed log fetch and a failed probe under dry-run each leave the run's exit status
  unchanged — asserted, not reasoned about.
- The captured evidence tree is asserted to *contain* the build log, the per-member digest lines and
  the per-module traces, not merely to have been requested; and the discrimination assertion shows
  the captured shape distinguishes a dynlib-only difference from a `Veil:importArts`-shaped one.
- `git diff` over `lib/solver-offload-runstate-lib.sh` is empty at phase end, confirming the
  hypothesis that the working wiring needed no change — or, if it is non-empty, the deviation is
  recorded with the case that forced it.
- Gate 3's deployed-vs-source drift component is **deferred by name to Phase 5**.

---

### Phase 7: Extend the synthetic control toward the shape that actually fires [COMPLETED]

**Goal**: Reproduce synthetically, or establish and record that it cannot be reproduced
synthetically, the shape the real failure takes: a key divergence over byte-identical outputs,
driven by a `libTrace` member each machine builds for itself. Also record, as a measured finding,
what the existing control does **not** model — because the current synthetic control (one root
module importing one native dep) demonstrably does not model what fires.

**Tasks**:

- [x] Re-read `tests/test-solver-offload-replay-gate.sh` immediately before editing. *(completed)*
- [x] Add a case asserting the **contrast that carries the elimination argument**: a module whose
      `import dynlibs` trace is the nil hash replays across a staging round trip whose `libTrace`
      member has been made to differ, while a sibling module that does carry the dynlib member does
      not. This is the synthetic analogue of the one key that matched on the real run, and it is the
      assertion that makes the elimination argument testable rather than merely narrated.
      *(completed: case (vii), a new `Root/NoDeps.lean` sibling inside the `root` package with no
      imports at all; its own trace carries the measured-live NIL hash `00000000000006bb` for
      `import dynlibs`, exactly the real `Expect.trace` shape)*
- [x] Add a case asserting **key divergence over identical content**: after a real `stage` round
      trip, alter the native dependency's built `.so` in a way that changes its content hash while
      leaving every consuming module's own source and compiled outputs untouched, and assert that
      the gate refuses while the staged `.ltar` for the consuming module remains byte-identical to
      what the round trip produced. The assertion to make is the *conjunction* — refusal AND
      byte-identical payload — since either half alone is already covered. *(completed: case (viii),
      asserting the conjunction of (vii)'s refusal on `Root.Basic` AND `Root.Basic.olean`'s own
      sha256 unchanged before/after the dep divergence)*
- [x] Carry forward the lesson Phase 1 measured the hard way: a bare `.hash` sidecar tamper and a
      bare `.trace` `depHash`-field edit are both **rescued** by `toolchain_lake_cached`, because
      the cache lookup recomputes `depHash` from the real files. Any new case must therefore drive
      genuine content divergence, as Phase 1's cases (v) and (vi) ended up doing, and must say so
      in its own comment so the next author does not re-derive it. *(completed: cases (vii)/(viii)
      drive a genuine rebuild of `dep` with different real source content on the LOCAL side only,
      never a sidecar/trace-field tamper; the case's own comment states this explicitly)*
- [x] Add a non-vacuousness precondition for each new case in the shape of the existing
      `import dynlibs` check: assert the relevant trace input is present before asserting any
      verdict about it, and name it rather than passing silently when it is absent. *(completed: the
      precondition asserting `Root.NoDeps`'s trace carries the nil `import dynlibs` hash)*
- [x] **Record the negative result if it is the real one.** A single machine cannot genuinely
      produce two differently-linked `.so` files for the same source, so true cross-machine
      non-reproducibility may not be synthesizable here. If so, implement the closest faithful
      model (a deliberately altered `.so`, which reproduces the *consuming* trace's divergence even
      if not its cause) and state in the suite's header block, in one short paragraph, exactly what
      is modelled and what is not. A recorded limit is this task's deliverable too; a forced green
      assertion is not. *(completed: this IS the real negative result — a single machine cannot link
      two genuinely different `.so` files from identical source the way two hosts would, so cases
      (vii)/(viii) model the divergence via a real rebuild of `dep` with different content, and the
      header block's new paragraph states exactly this: what is modelled (a `libTrace` member
      differing, reproducing the key-divergence-over-identical-content shape) and what is not
      (linker-level cross-machine non-reproducibility itself))*
- [x] Extend the suite's header block to say, in one sentence, what the control did not model
      before this phase: a root module importing one native dep exercises the dynlib member's
      presence, not its cross-machine agreement. *(completed: the header's new "WHAT THE ORIGINAL
      TWO-SURFACE CONTROL DID NOT MODEL" paragraph)*
- [x] Keep every lake invocation inside the suite's existing per-side `LAKE_CACHE_DIR` scratch
      isolation; never touch the real toolchain cache. *(completed: cases (vii)/(viii) reuse the
      existing `lake_in` wrapper exclusively, same as every other case)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path set
resolves exactly one suite and no sentinel, so
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-replay-gate.sh`
is the complete covering check for this edit.

**Scope Hypothesis**: this phase asserts the suite grows from the 15 passing assertions Phase 2
left it at (re-measure on entry rather than trusting that figure) by roughly 3-6, and asserts that
the altered-`.so` case is **not** rescued by `toolchain_lake_cached` — unlike the sidecar tamper
Phase 1 measured, because the `.so`'s real content, which the recompute reads, is what changed.
Confirm by running the suite and reading its own `Results:` line. If the altered-`.so` case turns
out to be rescued as well, that is a finding that further narrows what any synthetic control can
model, and it is recorded as the measured outcome and carried into Phase 4's write-up rather than
forced.

**Measured at implementation time**: the suite's entry count, re-measured rather than trusted, was
**21** (not the 15 the Scope Hypothesis carried — Phase 2's own exit count was already higher than
the figure recorded in this plan). The suite grows to **26 passing assertions, 0 failed** (+5: the
nil-trace precondition, the two-half contrast, the byte-identity conjunction, and the restore).
The altered-content case is confirmed **not** rescued by `toolchain_lake_cached`, as predicted —
dep's real, rebuilt content is what the recompute reads, so the cache lookup finds no matching
entry. Reverting the perturbation (restoring `dep`'s original content and rebuilding) flips
`Root.Basic` back to up-to-date, confirming the case is not vacuous.

**Files to modify**:

- `agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` - the nil-trace
  contrast case, the key-divergence-over-identical-content case, their non-vacuousness
  preconditions, and the header-block statement of what is and is not modelled

**Verification**:

- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` exits 0
  with `Results: N passed, 0 failed`, N strictly greater than the count measured on entering this
  phase.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-replay-gate.sh`
  passes from the source store.
- Reverting each new case's perturbation step by hand turns that case red, demonstrating it is not
  vacuous.
- The suite's header block states what the control models and what it does not, in terms a reader
  can check against the cases themselves.
- Gate 3's deployed-vs-source drift component is **deferred by name to Phase 5**.

---

### Phase 8: Close the prevention half — pin the built artifacts and widen what the fingerprint covers [COMPLETED]

**Goal**: Make `depHash` agree across the two machines **by construction** rather than by
assertion, and make a divergence that still slips through invalidate the snapshot before a run is
spent rather than after. This is the prevention counterpart to Phase 2's detection diagnostic, on
the same surface: the fingerprint / warm-snapshot contract.

**Why this is in the plan rather than deferred.** The superseded plan declined exactly this as a
non-goal, and the decline was sound on its own terms at the time: it was reasoned as a cost-policy
change (what invalidates the fingerprint determines what the transport pays to provision), and with
the native tier excluded it would only have covered the non-native closure, which was not then the
suspect surface. **That premise has lapsed.** The exclusion is retracted, the native tier is back in
by elimination, and the fingerprint's native-*set* derivation
(`lib/solver-offload-fingerprint-lib.sh`'s `_fingerprint_native_set` / `fingerprint_compute`) covers
neither the native artifacts' cross-machine agreement nor the non-native closure at all. The decline
is therefore reopened rather than re-recorded.

**Why this does not wait on the discriminating measurement**, unlike `platformIndependent = true`:
pinning the built artifacts and widening the covered closure address the native `.so` set and the
non-native `importArts` closure **together**, so the work is correct whichever of the two
co-varying candidates turns out to be responsible. Only a component-specific remedy needs to know
which, and the component-specific remedy is the parked one.

**Tasks**:

- [x] Re-read all declared target files immediately before editing. *(completed)*
- [x] Establish, and record, which of the two mechanisms the transport should carry as primary:
      **pinning/transporting** the built `.so` set so both sides compute the same `libTrace` member,
      or **widening the fingerprint** so a divergence invalidates the snapshot. State the
      conclusion with its reason; they are not interchangeable, and the ordering matters because
      only the first makes a replay *succeed* — the second only stops a doomed run earlier.
      *(completed: WIDENING is carried as the mechanism actually implemented in this phase; PINNING
      is recorded as the still-preferred mechanism for making a replay succeed by construction, but
      NOT delivered here — see the deviation below for why. Recorded in
      `lib/solver-offload-fingerprint-lib.sh`'s own header under "WHAT THIS DOES NOT CLAIM")*
- [x] **Confront the cost tension the original decline named, and record the answer rather than
      routing around it.** A fingerprint widened to the full import closure may invalidate on
      almost every run, which would forfeit the warm snapshot's entire saving and leave the
      transport paying a cold dependency build each time. Measure or bound how often the
      non-native closure actually changes between runs before choosing a width, and record the
      measurement. If the honest finding is that a fully widened fingerprint is uneconomic, say so
      and carry pinning alone — that is a result, not a failure of this phase. *(completed: measured
      against the real target repository's OWN git history rather than estimated — `lake-manifest.json`
      has exactly 2 commits in its entire history there, and one of them changed a Lean-only
      dependency's pin (Veil, plus two of its own transitive Lean-only dependencies) WITHOUT
      changing any native-building dependency's pin. The non-native closure is demonstrably NOT
      static in this repository's real history, so the honest finding is the opposite of
      "uneconomic": the gap the widening closes is a real, measured one, not a hypothetical. n=2 is
      a small sample and is reported as such — not extrapolated into a frequency — but it is the
      entirety of that file's history, not a filtered subset, and it answers the actual question:
      does the non-native closure ever move independently of the native one? Yes, measured, once)*
- [x] Implement the chosen primary mechanism against the existing contract rather than beside it:
      `fingerprint_compute`'s digest inputs for the widening arm, and the snapshot
      provision/reuse path for the pinning arm. Do not introduce a second, parallel freshness
      notion the transport then has to keep consistent with this one. *(deviation: altered — only
      the widening arm is implemented, against the existing `fingerprint_compute` contract exactly
      as directed (no second freshness notion introduced; `fingerprint_matches`/`fingerprint_stamp`
      are untouched and still the sole freshness check). The pinning arm's snapshot
      provision/reuse-path change is NOT implemented: pinning the built `.so` set through the
      transport means the LOCAL side would need to consume the REMOTE's own compiled native
      bytes rather than linking its own, which is a real architecture change to the snapshot/build
      pipeline that needs a REMOTE host to provision and verify against to confirm it actually
      makes a target replay — and this task's own Non-Goals bar renting one ("Renting a machine.
      Nothing below needs one."). Implementing it UNVERIFIED against no real host would be the
      exact "forced green assertion" the plan's own Risk table warns against. Recorded as the
      still-preferred, not-yet-built mechanism rather than silently dropped)*
- [x] Keep the fingerprint's own stated purpose intact and visible: it decides snapshot reuse. If
      this phase gives it a second job, name the second job in the library's own header comment so
      the next reader is not left inferring it from the digest inputs. *(completed: the header's
      "WIDENED COVERAGE" paragraph states the fingerprint's job is unchanged — deciding snapshot
      reuse — and that widening closes a gap in THAT job, never a second job)*
- [x] Extend `tests/test-solver-offload-fingerprint.sh` with cases pinning the new behaviour:
      a divergence in a native artifact and a divergence in the non-native closure each change the
      computed fingerprint, an unchanged closure leaves it stable (so reuse is not needlessly
      forfeited), and the derivation still fails loudly rather than silently on an unresolved
      dependency tree, as its existing precondition requires. *(deviation: altered on the last
      clause — the chosen widened implementation reads `lake-manifest.json`'s own top-level pins
      directly rather than deriving a native subset first, so it needs NO dependency resolution
      (`.lake/packages/`) at all and therefore does not fail on an unresolved tree; it now computes
      successfully there instead, which is a STRICTLY MORE USEFUL property (fingerprintable
      immediately after clone) and was added as its own positive case rather than the originally
      anticipated failure case. The FAIL-CLOSED guarantee itself is preserved and tested against
      its real remaining trigger: an empty/missing dependency list. The native-divergence,
      non-native-divergence, and unchanged-closure-stays-stable cases are all present as directed —
      see cases "changing the native-building dependency's pin changes the digest" (pre-existing,
      unaffected), "changing a Lean-only dependency's pin NOW changes the digest" (flipped from its
      prior polarity), and "digest is stable across repeated calls" (pre-existing))*
- [x] Record, as this phase's own stated limit, that it cannot demonstrate a *successful* real
      cross-machine replay without a run, and that the claim it supports is therefore "the inputs
      now agree by construction" rather than "the gate passes on a real control". *(completed: the
      library header's "WHAT THIS DOES NOT CLAIM" paragraph states exactly this — widening stops a
      doomed run earlier but does not make a run succeed, and pinning (not delivered) is the
      mechanism that would; Phase 4's write-up carries this claim forward at its own strength)*

**Timing**: 3 hours

**Depends on**: 6, 7

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path set
returns seven real suites and no sentinel —
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-fingerprint.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh`
is the complete covering check. **Concurrency caveat, as in Phases 2 and 6**:
`test-orchestrate-build-dispatch.sh` is inside sibling task 811's declared `file_scope` on this
shared tree — on a failure there, check `git log` and `git status --short` first and STOP and report
if the work is foreign.

**Scope Hypothesis**: this phase asserts the change is confined to the fingerprint library, the
snapshot/provision path, and the fingerprint suite — and that `cloud-offload.md` is deliberately
**not** among its paths, because Phase 4 owns the write-up and will record this phase's outcome
there. It further asserts that a fully widened fingerprint is likely to prove too invalidation-happy
to adopt alone, so the expected outcome is pinning-primary with a bounded widening; confirm by the
measurement the second task requires, and record the opposite outcome if that is what it shows.

**Measured at implementation time — the OPPOSITE outcome from the Scope Hypothesis's expected
one, which its own closing clause anticipated and sanctioned.** The cost measurement (read against
the real target repository's own `lake-manifest.json` git history: 2 commits total, 1 of which
moved a Lean-only pin without moving any native pin) found the non-native closure demonstrably
NOT static, so widening is NOT "too invalidation-happy to adopt" on the evidence available — it is
carried as the primary (and, in this phase, the ONLY) mechanism implemented. Pinning is recorded
as the still-preferred mechanism for making a replay succeed by construction, but is explicitly
NOT implemented in this phase: it needs a real remote host to provision and verify a native-
artifact transport path against, which this task's Non-Goals bar renting. `cloud-offload.md` was,
as hypothesised, NOT touched by this phase (Phase 4 owns the write-up).

**Files to modify**:

- `agent-system/extensions/solver/scripts/lib/solver-offload-fingerprint-lib.sh` - the widened
  digest inputs and the header statement of the fingerprint's job *(modified, as planned)*
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - the pinning arm's provision/reuse
  path, if that is the chosen primary mechanism *(deviation: NOT modified — pinning is not the
  mechanism implemented in this phase; see the task-list deviation above)*
- `agent-system/extensions/solver/scripts/solver-offload-snapshot.sh` - the snapshot side of the
  same contract, kept consistent with whatever `fingerprint_compute` now covers *(deviation: NOT
  modified — it calls `fingerprint_stamp`/`fingerprint_matches` only, neither of whose own
  signatures or contracts changed; the widening is entirely internal to `fingerprint_compute`'s own
  digest inputs, so nothing downstream needed updating to stay consistent)*
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-fingerprint.sh` - the cases
  pinning the new behaviour, including the stability case that protects snapshot reuse *(modified,
  as planned, plus the deviation on the unresolved-tree case noted above)*

**Verification**:

- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-fingerprint.sh` exits 0
  with strictly more passing assertions than it carried on entering this phase (re-measure on
  entry).
- The seven-suite source-store `run-all.sh --only` run named in the Tier Justification passes, with
  the concurrency caveat applied to the one foreign suite.
- The stability case demonstrates an unchanged closure leaves the fingerprint unchanged — the
  assertion that keeps this phase from quietly destroying the warm snapshot's value.
- The cost measurement is recorded with its method, and the chosen mechanism is recorded with the
  reason, in the phase's own notes for Phase 4 to carry into the domain note.
- Gate 3's deployed-vs-source drift component is **deferred by name to Phase 5**.

## Testing & Validation

- [x] `test-solver-offload-replay-gate.sh` exits 0 with more passing assertions than the measured
      baseline of 8, and its new non-native and stale-root-trace cases each turn red when their
      perturbation step is reverted by hand. *(confirmed: 26 passing, 0 failed; Phase 1's own notes
      record the by-hand revert checks for cases (v)/(vi), and Phase 7's cases (vii)/(viii) carry
      their own restore-and-reconfirm step)*
- [x] `test-solver-offload-runstate.sh` exits 0 with more passing assertions than the measured
      baseline of 16, and its new cases turn red when `runstate_preserve_evidence` is stubbed out.
      *(confirmed: 27 passing, 0 failed; Phase 3's own notes record the stub-and-confirm-red check)*
- [x] `test-solver-offload-run-dryrun.sh` exits 0 — the `verify` step's dry-run branch still
      covers the step's control flow after the diagnostic is added to it. *(confirmed: 29 passing,
      0 failed)*
- [x] Driving `toolchain_trace_input_diff` against the synthetic trees names a differing input with
      both hashes and the correct tier, for each of the three tiers. *(confirmed: Phase 2's cases
      (a)/(b)/(c) in `test-solver-offload-replay-gate.sh`)*
- [x] The build step fetches the remote build log and runs the bounded remote probe in both
      branches, and a simulated failure of either leaves the run's exit status unchanged.
      *(confirmed: Phase 6's cases (10)/(11))*
- [x] The second evidence label appends its own `evidence[]` entry without disturbing a
      pre-existing `verify-gate-failure` entry, and the captured tree is asserted to *contain* the
      build log, the per-member digest lines and the per-module traces — arrival, not just the call.
      *(confirmed: Phase 6's runstate case (f) and dry-run cases (10b)/(10c)/(10d))*
- [x] The captured evidence shape is shown sufficient to distinguish a dynlib-only difference from
      a `Veil:importArts`-shaped one, driven through `toolchain_trace_input_diff`. *(discharged by
      Phase 2's existing cases (a)/(b), per Phase 6's own task-list annotation on this point)*
- [x] `test-solver-offload-fingerprint.sh` exits 0 with strictly more passing assertions than on
      entering Phase 8, including the stability case proving an unchanged closure does not forfeit
      snapshot reuse. *(confirmed: 12 passing, 0 failed, up from 11; "digest is stable across
      repeated calls" is the stability case)*
- [x] `git diff` over `lib/solver-offload-runstate-lib.sh` is empty at Phase 6's end, or the
      deviation is recorded with the case that forced it. *(confirmed empty)*
- [x] The replay-gate suite's new cases assert refusal AND byte-identical payload together, and the
      nil-trace contrast case passes where its dynlib-carrying sibling refuses. *(confirmed: Phase
      7's cases (vii)/(viii))*
- [x] Every claim written into `cloud-offload.md` carries one of MEASURED / ESTABLISHED BY
      ELIMINATION / NOT INDEPENDENTLY EXCLUDED, and neither the flat no-ceiling assertion nor a
      flat dynlib-causation assertion survives anywhere in the file. *(confirmed: `grep -n` over the
      final file finds neither overclaim)*
- [x] `check-task-references.sh` exits 0 absolutely (green at the starting commit). *(confirmed:
      `PASS: 0 unexempted task-reference occurrences`, repo-wide)*
- [x] `check-extension-docs.sh` read per-item against the recorded 7-FAIL baseline at
      `14175c911`: Rule R cleared, every `solver` drift item cleared after Phase 5, no new item.
      *(confirmed: `PASS: all extensions OK`, 0 FAIL after Phase 5's redeploy)*
- [x] Complete gate set discharged once at the orchestration close, not per phase. *(each phase's
      own verification deferred the deployed-vs-source drift component and the complete gate set by
      name; Phase 5's in-dispatch `verify-touched.sh` obligation ran the narrowed set this task's
      own touched paths resolve to, with `cloud-offload.md` itself correctly OWED to the once-per-
      batch close)*

**One residual this plan cannot discharge, stated rather than hidden.** The task's own DONE WHEN
asks for the mismatching input named with the two hashes that differ, the synthetic control
reproducing the failure, and either the gate passing on a real control or the ceiling written down
with the measurement that establishes it. The first is delivered for a *reproduced* refusal and the
second is delivered as far as a single machine permits, but the discriminating cross-machine
measurement — remote `.so` digests and the remote `*.trace` — cannot exist until a run happens, and
this plan deliberately does not authorize one. Phase 8 narrows the residual rather than closing it:
once the inputs agree by construction, the claim available is "the inputs now agree", never "the
gate passes on a real control", which only a real run can show. So the ceiling is written down
**conditionally**, with the named measurement that would settle it and the capture that will collect
it for free on the next run someone performs for an unrelated reason. On that basis the honest
terminal state for this task once Phases 4-8 close is a recorded partial with this residual named,
not a clean completion.

## Artifacts & Outputs

- `agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` — extended to
  four synthetic surfaces, three refusal tiers, and unit coverage of the per-input diagnostic
- `agent-system/extensions/solver/scripts/lib/solver-offload-toolchain-lib.sh` —
  `toolchain_trace_input_diff` with three-tier classification
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — the diagnostic wired into the
  `verify` step's refusal site and announced in its dry-run branch; the remote build log fetched
  and the bounded remote probe (`.so` digests, staged modules' remote traces, the three cache
  variables) captured into the run record's `evidence[]`
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` — coverage of the
  evidence-capture path, plus the second-label append assertion
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` — the build
  step's fetch and probe, the non-fatality of both, and the arrival (not merely the request) of the
  captured payload
- `agent-system/extensions/solver/scripts/lib/solver-offload-fingerprint-lib.sh`,
  `agent-system/extensions/solver/scripts/solver-offload-snapshot.sh`,
  `agent-system/extensions/solver/scripts/tests/test-solver-offload-fingerprint.sh` — the
  prevention half: the built artifacts pinned and/or the covered closure widened so `depHash`
  agrees by construction, with the invalidation-frequency cost measurement recorded and a
  stability case protecting snapshot reuse
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` — the three-tier
  diagnostic order, the verified hash basis, the worked example with both hashes, the cross-machine
  key-divergence account with per-claim strength marking, the evidence gap and what closes it, the
  conditional ceiling answer, the ranked fix shapes with the parked one marked as needing an owner
  ruling, the scope correction, and the amended Fingerprint gap paragraph naming the native `.so`
  set
- `agent-system/extensions/solver/index-entries.json`, `agent-system/extensions/solver/README.md`
  — both registration descriptions reviewed against the final content and extended
- A regenerated deployed `.claude/` tree carrying all of the above
- **A recommendation, not a created task**: a new task in this repository for the
  `ControlsGenerated` module-set divergence — have the remote generate the control modules from the
  committed seeds via `scripts/gen-controls.sh` instead of relying on a git bundle to carry a
  `.gitignore`d directory. Distinct from `810_multi_target_offload_run_one_warm_machine`, which is
  one machine serving several targets rather than module-set agreement under one target.

## Rollback/Contingency

Every edit in Phases 1-4 and 6-8 is a source-store file edit, committed per green sub-step, so the
ordinary reversion path is a targeted revert of the specific commit — no working-tree discard is
required or appropriate, and the shared tree carries a concurrent sibling dispatch and a foreign
uncommitted edit this task must not touch.

**The uncommitted `cloud-offload.md` write-up is the one piece of state a careless rollback would
destroy.** It carries real, unrecoverable-if-discarded work in the working tree. No rollback step in
this plan may run `git checkout --` or `git restore` over that path. (Its `index-entries.json`
companion is already committed inside `ea5468810` and is therefore recoverable by ordinary means.)
If a checkpoint is wanted before Phase 4 edits them, take it with
`bash .claude/scripts/git-snapshot.sh 807 --no-revert`, which is durable and does not revert.

Should a genuine rollback of uncommitted work become necessary, follow
`context/contracts/recovery.md`'s rollback rung for the exact snapshot-then-rollback invocation
shape, including its out-of-scope override flag — never a bare `git-snapshot.sh` in its default
reverting form as a precautionary checkpoint. For an ordinary defensive checkpoint before a risky
step, `bash .claude/scripts/git-snapshot.sh 807 --no-revert` is the correct call: durable, and it
does not revert the working tree.

Phase 5's redeploy is not separately revertible and does not need to be: `.claude/` is a
gitignored, disposable deploy artifact, and re-running `deploy-headless.sh` from a reverted source
store restores it.

Phase 1 did establish that the non-native perturbation is rescued under `toolchain_lake_cached`
unless genuine content divergence is driven; Phases 2-4 stood on their own terms anyway, and that
contingency is now a recorded measurement rather than an open branch.

If Phase 7 establishes that the cross-machine shape cannot be modelled synthetically at all, Phases
4, 5, 6 and 8 still stand on their own terms: the capture is what actually settles the mechanism,
the prevention work does not depend on which component is responsible, the write-up records the
limit, and a recorded limit is a result. If Phase 6's remote probe cannot read the remote traces at
their assumed paths, the log fetch alone still closes most of the evidence gap and the trace capture
is recorded as unimplemented with the measured reason — never as implemented-but-unverified.

If Phase 8's cost measurement shows a widened fingerprint invalidates on nearly every run, the
phase carries pinning alone and records the widening as measured-and-declined — which is a
different and better-grounded disposition than the decline this plan reopened, because that one
rested on a premise that has since lapsed while this one would rest on a measurement. Phase 8 is
also the one open phase whose work could be dropped without invalidating the rest: Phases 4-7 close
on their own, and a reader of the domain note would simply find the prevention half named as
unaddressed, exactly as it is named today.
