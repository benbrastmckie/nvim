# Research Report: Task #747

**Task**: 747 - port_pipeline_and_translation_extension_design
**Started**: 2026-12-17T00:00:00Z
**Completed**: 2026-12-17T00:00:00Z
**Effort**: ~4h (research round)
**Dependencies**: None
**Sources/Inputs**:
- `/home/benjamin/Projects/Sapience/sf1-engine` (read-only; nothing written, no scratch file placed inside it) — `specs/archive/139-156_*` task artifacts, `vision/decisions/task-engine-architecture.md`, `sf1-v2/kernel/src/**`, `sf1-v2/diagnostics/**`, git history on `integration/work`
- This repository — `agent-system/extensions/typescript/**`, `agent-system/extensions/core/scripts/{skill-base.sh,orchestrate-cycle-postflight.sh,state-write.sh,update-task-status.sh}`, `agent-system/extensions/core/scripts/lib/{batch-admission-lib.sh,manifest-routing-lib.sh}`, `specs/archive/{698_slice_build_task_set,531_file_scope_declaration_hygiene_remediation,144_narrow_coarse_file_scope_declarations}`
- No web search: every question is answerable from the two checkouts, and no external source could ground a claim about them.

**Artifacts**:
- `specs/747_port_pipeline_and_translation_extension_design/reports/01_port-pipeline-translation-extension.md`

**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The port pipeline is a real, completed eight-item gate, not a methodology sketch.** Ruling EM5 of `vision/decisions/task-engine-architecture.md` (section 7.4) fixes what "done" means for every one of the twenty-odd module tasks, and EM6 (7.5) fixes the migration order around a single always-green acceptance path and a named reference revision (`f5c5e8fd`). Items 6 and 7 of EM5 — the carried/dropped case list, and removal of the shell-backed implementation in the same task — are what make the pipeline a pipeline rather than a rewrite.
- **The equivalence method's central device is a typed list that the compiler keeps honest.** `SHELL_OPERATIONS` was a `as const` tuple from which the shell side's surface was *derived* (`type ShellKernel = Pick<Kernel, (typeof SHELL_OPERATIONS)[number]>`). Removing a name from the list made the type stop demanding the method, and the composition took it from the native part. The list was the cutover ledger; the type-checker was its gate.
- **Four of this dispatch's premises are stale or wrong, and one is refuted outright by live code.** The seam is already closed; the 29 evidence directories are under `specs/archive/`; the shared-registration count is nine files, not two, and includes tracked gate *output*; and Q5's transport-death candidate has already been fixed in core. Details in Findings and in Decisions.
- **The add-on cannot inherit the `typescript` extension's verification hook.** `skill_get_extension_dir()` resolves exactly one extension by exact `task_type` string equality and runs exactly one hook. Dependency auto-loading copies files; it does not compose hooks. The add-on must invoke `typescript-verify.sh` from its own hook, explicitly.
- **Recommended shape**: a `translation` extension declaring `task_type: "typescript:port"`, `dependencies: ["core", "typescript"]`, three skills, two agents, one equivalence contract, one layering lint, and six idiom-mapping context files. Of Q5's five named agent-system failures, two are extension-fixable, two are core-only, and one no longer exists.

## Context & Scope

This round answers the five questions the record owns, grounded in one real port rather than in an abstract treatment. It writes no extension file and modified nothing in the sf1-engine checkout. The plan phase designs the extension from these findings; the implement phase emits the build work as task records here.

Two framing constraints shaped the work. First, the dispatch's `Recorded Starting Position` block put its description at 16 days old and required re-deriving any claim about external state before scoping on it; doing so is what surfaced the premise drift below. Second, the dispatch carried six `[UNRESOLVED PRIOR-ART PATH: not found under specs/ or specs/archive/]` markers against sf1-engine paths — all six resolve under that repository's own `specs/archive/`, so the resolver evidently checked them against *this* repository's tree.

## Findings

### Q1. The repeatable port pipeline, stage by stage

The pipeline below is read off what the records actually did. Stages 1-3 are per-record setup; 4-9 are the implement phase's phase sequence, which was near-identical across twelve module tasks.

| # | Stage | What it produces | Evidence |
|---|---|---|---|
| 1 | **Governing record first** | A layering table, a subprocess policy, a test strategy, a budget table, a gate, and a migration order — all ruled before any module task runs | `vision/decisions/task-engine-architecture.md` 5.1, 5.4 (EA8), 7.1 (EM1), 7.2 (EM2), 7.4 (EM5), 7.5 (EM6) |
| 2 | **Machine-readable layering** | `module-map.json`: layers `pure, I/O, domain, cycle, drivers`, per-module `imports` and `import_layers`, with the invariant "a module may import any module of a lower layer, and a module of its own layer only when its Imports cell names it" | `sf1-v2/diagnostics/checks/k-lints/module-map.json` (path verified; it is under the lint tree, not `sf1-v2/kernel/`) |
| 3 | **Research round reads the reference revision** | The algorithm and the behaviour cases, via `git show f5c5e8fd:<path>` — never the live tree, which the early-deletion task had already emptied | EM6; `f5c5e8fd` confirmed as `task 136 phase 6: close the proposal, confirm the record, defer the complete gate set` |
| 4 | **Pure core first** | Types, vocabularies and pure decision functions — layer 0, no I/O | e.g. `task 154 phase 1: the module's types, the verdict vocabulary and the row result`; `task 151 phase 1: result types and the pure decisions` |
| 5 | **Read, then decide, then apply** | The operation split into reading, deciding and writing phases, each separately committed | `task 154` phases 3-4 (read I/II), 5-8 (decide I-IV), 9-11 (apply I-III) |
| 6 | **End-to-end on the real-size fixture** | The operation whole, plus failure paths, on a generated real-size fixture (57 active tasks, 404 KB state file), never a copied one | EM1 Fixtures row; `task 154 phase 12`; `task 153 phase 8` |
| 7 | **Native engine operation + composition** | The module wired into `native.ts` and the entry's `composeKernel` call | `task 154 phase 14`; `src/engine/README.md`: "It adds a function giving that operation to `native.ts` and the entry adds it to the composition" |
| 8 | **The shell-backed side removed** | The entry struck from `SHELL_OPERATIONS`, its args helper and its tests deleted, in the same task | `task 151 phase 11`, `task 153 phase 14`, `task 154 phase 15` — all titled "the shell-backed side removed" (EM5 item 7) |
| 9 | **Benchmark, then docs, then the gate** | A `bench/` entry plus its `budgets.json` row; a module `README.md` with the carried/dropped case list; the full battery | `task 154` phases 16-17; `task 143` phases 10-12 |

**Per-phase wall time, derived from the commit log** (`git log --grep='^task N phase'`, consecutive-commit deltas). The conventional one-commit-per-phase message made this mechanically recoverable:

| Task | Code phases (min, each) | Docs + case list | Module gate |
|---|---|---|---|
| 143 | 1-4 (median 2) | 8 | 19 |
| 144 | 1-4 (median 3) | 8 | 18 |
| 147 | 0-4 (median 2) | 10 | 19 |
| 149 | 1-13 (median 3) | 16 | 6 |
| 151 | 0-9 (median 2) | 32 (combined) | — |
| 153 | 1-8 (median 3) | 5 | — |
| 154 | 4-34 (median 17) | 59 (combined with the gate) | — |

**The gate-dominance claim is partly confirmed and partly not.** The code side is confirmed: for six of seven tasks, code phases ran 0-13 minutes with a median of 2-3. The closing side is *not* uniformly 50-70 minutes: only task 154 reaches it (59 min), and that phase combines documentation, the case list and the gate. For 143/144/147/151 the closing pair (27, 26, 29, 32 min) still exceeds the sum of all code phases (22, 22, 19, 31 min) — the *ratio* claim holds — but for 149 (50 code vs 22 closing) and 153 (51 code vs 5) it does not. Two caveats on the method: a consecutive-commit delta charges any inter-dispatch gap to the following phase, and the final phase of a task has no successor commit, so its own duration is not measurable this way.

**Against the five named failure modes.** "Prevents" means the pipeline makes the mode impossible; "detects" means it surfaces mechanically before cost is sunk; "tolerates" means it absorbs the cost without surfacing it.

| Failure mode | Verdict | Grounds |
|---|---|---|
| **Wrong module directory names in `file_scope`** | **Detects, late.** Every research round caught it and emitted a corrected scope — but only after the round had run. | `specs/archive/154_kernel_cycle_postflight/issues.jsonl` entry 1: "Declared file_scope names src/postflight, test/postflight and bench/postflight; the architecture record (5.1, 10.2) and module-map.json name the module cycle-postflight". Section 10.2 of the record had *already* carried a correction row naming `src/cycle-plan` and `src/cycle-postflight`; the correction never reached the task record. `module-map.json` makes the check mechanical — nothing ran it. |
| **Missing sibling ordering edges** | **Detects at research, not at admission.** | `specs/archive/148_.../issues.jsonl` entry 1: declared scope "omits files the module gate must edit, several of them inside sibling task 143's declared territory ... an ordering edge against 143 is needed before implement." The edge was found by a research agent reading the gate, not by any gate. |
| **Record / description divergence** | **Prevents, by construction — and that is the design.** Each description's own last paragraph makes the architecture record govern, so research rulings were deterministic rather than judgment calls. | `143`: "the governing record ... says a module task deletes no port unit ... The record governs by the description's own last paragraph." `144`: "Resolved in the report by following the record". Both rulings were identical and reached independently. |
| **Shared registration files serializing the batch** | **Tolerates.** No mechanism named them, so admission could not order around them. | Commit-log census over `task 1[45][0-9] phase` since 2026-11-28 (below). |
| **Closing gates dominating wall time** | **Tolerates, deliberately.** EM5 makes the full battery a per-task closing item by design; no pipeline stage reduces or shares it. | Phase table above; the battery's own cost is recorded repeatedly in `issues.jsonl` at 3m52s to over 25 min per run, with re-runs. |

**The shared-file census corrects the premise.** The description names "one benchmark-registration module and one diagnostics README". The commit log shows nine files edited by 14 or more of the module tasks' phase commits:

| Edits | Path | Kind |
|---|---|---|
| 20 | `sf1-v2/kernel/src/entry/run.ts` | composition site |
| 19 | `sf1-v2/kernel/bench/budgets.json` | budget registry |
| 18 | `sf1-v2/kernel/src/engine/index.ts` | barrel export |
| 18 | `sf1-v2/kernel/bench/README.md` | benchmark registration doc |
| 18 | `sf1-v2/diagnostics/result.json` | **tracked gate output** |
| 18 | `sf1-v2/diagnostics/history.jsonl` | **tracked gate output** |
| 16 | `sf1-v2/kernel/test/gates/benchregress.test.ts` | benchmark-registration module |
| 16 | `sf1-v2/kernel/README.md` | package index |
| 15 | `sf1-v2/diagnostics/README.md` | diagnostics README |

The two gate-output files are the category the description does not name and the worst of the set: they are dirtied by *running the gate*, not by authoring work, so every task's closing phase writes them whether or not it intended to. One record states the consequence directly: "The diagnostics entry script (sf1-v2/diagnose.sh) writes tracked result.json and history.jsonl inside concurrent sibling 139's file_scope, so the plan could neither measure its baseline at plan time nor name it as a phase criterion."

**Phase sizing survived dropped dispatches, and the evidence is unambiguous.** From `metrics.jsonl` across twelve module tasks: task 154's seventeen phases took **eleven implement dispatches** (seq 26-37), ten of them returning `partial` and advancing 1-3 phases each, for 20,312 s of implement wall clock in total. Task 151 returned `partial` at 12/14 then completed on a second dispatch; task 152 `failed` at 0/0 then completed 14/14 on a retry. No work was lost in any of these, because each phase was separately committed and each dispatch resumed at the next open phase. This is the single most transferable result in the whole study.

### Q2. Establishing and recording equivalence

**The case list reconciles exactly.** The live artifact is `sf1-v2/kernel/src/outcome/README.md`, section "Cases at the reference revision". It states 193 cases over seven shell suites of `extensions/core/scripts/tests/`, 126 carried and 67 dropped, "a case being one assertion outcome of a run", against reference revision `f5c5e8fd`. Checked against the artifact itself rather than restated from the plan's summary:

| Suite | Cases | Carried | Dropped | Row counts sum? |
|---|---|---|---|---|
| `test-orchestrate-recover-outcome.sh` | 7 | 5 | 2 | yes |
| `test-orchestrate-recover-message-findings.sh` | 24 | 12 | 12 | yes (5+2+2+3 / 2+1+3+6) |
| `test-orchestrate-record-decision.sh` | 16 | 13 | 3 | yes (3+1+3+2+1+1+1+1 / 2+1) |
| `test-corroborate-phase-counts.sh` | 34 | 29 | 5 | yes (19+10 / 2+3) |
| `test-return-meta-status-vocabulary.sh` | 27 | 24 | 3 | yes (14+10 / 3) |
| `test-derived-artifact-probe-lib.sh` | 13 | 9 | 4 | yes (3+2+3+1 / 4) |
| `test-skill-base-lifecycle.sh` | 72 | 34 | 38 | yes (5+6+3+2+4+3+3+2+6 / 1+6+8+13+2+6+1+1) |
| **Total** | **193** | **126** | **67** | yes |

Every per-suite subtotal, every carried/dropped split, and every individual table row's parenthesised count reconciles. There is no arithmetic discrepancy anywhere in the artifact, and the figure quoted in the plan and summary is the artifact's own.

**The dropped-reason taxonomy is the reusable part.** Each dropped row carries a reason, and the reasons fall into seven recurring kinds — this is directly transcribable into an equivalence contract's enum:

1. **Argument grammar** — "the input is a typed value" (the function takes a value, not an `argv`).
2. **Exit codes** — a return type replaces a process status.
3. **Message strings** — "the basis and the counts are data" (structure replaces prose).
4. **Unused flags** — "the dry-run flag, which no caller passes".
5. **Layer reassignment** — the case belongs to a different module ("the cycle postflight's"; "Carried in `validate`"; "Carried in `route`"). Note these are carried, just elsewhere — the list records *where*.
6. **No owner in this module** — "the run of a probe's command, which has no owner in this module"; "the run of a stage handler". These are the subprocess-policy drops.
7. **Suite self-properties** — "a property of the suite; the kernel's tests are held to it by the `k2-nowrite` lint". A lint replaces a test.
8. **Dependency removed** — "a missing `sha256sum`; the digest comes from `node:crypto`".

Kind 5 is the one a naive contract would get wrong: a case can be carried without being carried *here*, and the list must say which module took it. Kind 7 is the one that pays: a whole class of cases retires into a lint that runs once over the tree instead of once per suite.

**The seam, and what it took for an entry to leave.** The dispatch names four live sites. **None of the four exists now.** `SHELL_OPERATIONS`, `sf1-v2/kernel/src/engine/shell/kernel.ts` and `sf1-v2/kernel/test/engine/shell-kernel.test.ts` were deleted at `c1af9dde` ("task 156 phase 3: the composition swap, the shell part deleted"). The only surviving mention is one past-tense sentence at `sf1-v2/kernel/src/engine/README.md:38`: "No operation starts a script. `SHELL_OPERATIONS` and the `shell/` directory it named, the one file of the module that started a process, are gone." The seam's full life, from `git log -S`:

| Commit | Event |
|---|---|
| `5e33c2f1` | `task 148 phase 3: the shell-backed kernel and the first native operation` — created |
| `9d309611` | `task 148 phase 15: the operations built modules already cover` |
| `421dc9b3` | `task 151 phase 11: the shell-backed side removed` — list goes to three entries |
| `818f0c04` | `task 153 phase 14: the shell-backed side removed` |
| `e32bf0de` | `task 154 phase 15: the shell-backed side removed` |
| `c1af9dde` | `task 156 phase 3: the composition swap, the shell part deleted` — list gone |

The mechanism, read off `421dc9b3`'s diff: the list was `export const SHELL_OPERATIONS = [...] as const` and the shell part's type was `Pick<Kernel, (typeof SHELL_OPERATIONS)[number]>`. Removing `recoverFindings` and `recordDecision` from the list shrank the derived type, so `shellKernel()` was no longer *allowed* to supply them, and `composeKernel(...parts)` — which "takes each operation from the last part that has it, and throws when no part has one" — necessarily took them from the native part. The same commit deleted their `args.ts` builders and their arms of `shell-kernel.test.ts`. What has to be true for an entry to leave, stated as a checklist:

1. A native function answering the operation exists in `native.ts`.
2. The entry's `composeKernel` call includes it.
3. `test/engine/kernel-contract.test.ts` holds the composed kernel and the in-memory one to the same answers.
4. The operation's reference cases are carried into the new module's own tests and listed in its README (EM5 item 6).
5. The shell arm, its argument builder and its tests are deleted in the same commit.

Steps 1-3 make the swap safe; step 5 makes it irreversible; step 4 makes it auditable. The type-checker enforces 1-2 for free, which is why the mechanism worked: an entry could not be removed optimistically.

**Side-by-side running during cutover.** The acceptance path (EM6) was the one end-to-end test kept green throughout — "research, plan and implement for one task through the replay dispatcher, from the real entry function" — first over a shell-backed `Kernel`, then progressively over native parts, with `composeKernel`'s last-part-wins rule making each swap a one-line change at the composition site. `test/engine/carried-cases.test.ts` is the generalisation: cases "carried from the deployed postflight script ... exercised here against the native postflight, which starts no script at all."

### Q3. What belongs in the translation extension

The sf1-engine study names the content; it does not name the packaging. Below, each proposed asset is tied to the evidence that motivates it.

**Skills (three).**

- *Port research.* Its distinguishing obligation over `skill-typescript-research` is reading a **reference revision** rather than the live tree (`git show <rev>:<path>`), because the early-deletion task may already have removed the source. It must also emit the reference-case census as a first-class output, not prose.
- *Port planning.* The one hard requirement the evidence establishes: **size phases to survive a dropped dispatch.** Concretely — one commit per phase; a phase that is green is committed before the next begins; no phase may depend on an uncommitted predecessor state. Task 154 is the proof: seventeen phases, eleven dispatches, ten `partial` returns, nothing lost. The planner must also place the closing trio (benchmark/registration, documentation + case list, gate) as separate phases, because they were consistently the longest and are the ones most likely to be cut short.
- *Port implementation.* Enforces the stage order of Q1 (pure core → read → decide → apply → end-to-end → native wiring → seam removal → benchmark → docs → gate) and refuses to close a module without items 6 and 7 of the gate.

**Contracts and lints (two).**

- *Case-list / equivalence contract.* The schema is the `src/outcome/README.md` table, generalised: suite, case count, carried count, dropped count, and per-row `(n)` counts that must sum to the subtotal; each dropped row carries a reason drawn from the eight-kind taxonomy above; each carried row names the test that now states it, **including when that test lives in another module**. The contract should require the arithmetic self-check, since it is cheap and the live artifact passes it exactly.
- *Module-layering lint.* `module-map.json`'s shape — ordered layer names, per-module `imports` and `import_layers`, with the lower-layer-free / same-layer-by-name rule — plus the import-direction check over it. sf1-engine's own realisation is a family: `k-lints/{import-direction,imports,child-process,no-any,cast-reason,size,comments,test-imports,no-write,test-hook}.ts`. The extension should ship the map schema and the import-direction check; the rest are generic TypeScript hygiene and belong to the `typescript` extension or to a repo's own battery.

**Context files (six), covering the shell-to-typed idiom mapping.**

| File | Content, grounded |
|---|---|
| Argument parsing | A script's `argv` grammar becomes a typed parameter. This is the single largest dropped-case class in the live list — it appears as a dropped reason in five of seven suites. The context file's job is to tell a research round that these cases are *expected* drops, so it does not try to carry them. |
| Exit-code conventions | Exit statuses become a result union. sf1-engine's: `Outcome` resolves to a value or the operation's name plus a `KernelFailure` of `exited \| timed-out \| not-started \| bad-line \| unavailable`. "A member of that union is an outcome the loop decides on; a rejected promise is a programming error." |
| `jq` pipelines becoming typed data | The replacement is not a JSON library call but a *module*: a schema layer, a model layer, and a store that owns read-modify-write. Measured payoff: whole-state update 2.1 ms median native against 46 ms for the shell dry run; full state check 20 ms budget against 363 ms for `validate-state.sh`; `generate-todo.sh` nine calls in 1,275-1,493 ms against a 10 ms render budget (EM2 table). |
| `flock` becoming a typed lock | A `lock` module at layer 1, budgeted at 1 ms uncontended against `task-lock.sh check` at 180 ms, with liveness by `/proc` and `ps` only as a platform fallback. EM1 requires the concurrency tests to run **real processes** and to carry a negative control ("with the lease removed it fails"). |
| Which layer may start a process | **This is the most valuable single file.** EA8 (5.4) is a per-program, per-module table with conditions: `git` only in `git`; a declared stage handler only in `ext`, never inside a held lease; `ps` only in `lock`, only for a foreign holder past its heartbeat bound; `python3` only in `entry`, transitional and explicitly time-boxed; and `bash`, `sh`, `jq`, `flock`, `node`, `bun` **nowhere**. It is enforced twice: by an import lint restricting `node:child_process`, and by a process census at cutover. The grounds are measured: 28 of 52 sites started bash/jq/flock/ps, and a `jq` or `bash` start costs 1.6-2.2 ms before doing any work. |
| Test-strategy translation | EM1's seven rules, chiefly: behaviour through the module's `index.ts` only; a generated real-size fixture, never a copy; no write inside the checkout; table-driven fault and kill-point matrices; and negative controls wherever a wrong check passes silently. The ground is a measured failure of the alternative: "recorded parity let two port-only defects through". |

**Scripts (two).** A case-list validator (arithmetic + reason-enum + carried-row-names-a-test), and a layering lint runner over `module-map.json`. Both are cheap pattern checks, which is what made sf1-engine's own lints affordable to run every phase.

**One asset worth copying that the question does not list: a known-failing ledger.** `sf1-v2/diagnostics/gate-verdict.sh` owns only a *comparison*: it "re-derives no count, no corpus, and no baseline arithmetic of its own, so it cannot drift from run.ts's own semantics," and exits 0 iff the run matches `known-failing.json`. It fails on a stale entry (something recorded failing that now passes) as readily as on a new failure, and on any `guard_note`. Its header states the discipline that makes it work: "A known-failing entry records committed, out-of-scope debt; appearing there never legitimizes it." This is the sanctioned answer to a battery that a single task cannot get fully green.

### Q4. How the add-on composes with the `typescript` extension

The existing extension (`agent-system/extensions/typescript/manifest.json`, 21 files) declares `dependencies: ["core"]`, `task_type: "typescript"`, two agents, two skills, one rule, context under `project/typescript` and `contracts`, two scripts, `hard_contracts`, `keyword_overrides`, three `merge_targets`, and `hooks.verification: "scripts/typescript-verify.sh"`.

**Reuse without change**: `typescript-rules.md`; the whole of `context/project/typescript/**` (style guide, tsconfig reference, module systems, path aliases, zod patterns, tsc CLI guide, package-manager detection); `typescript-adversarial-verification.md` as a `hard_contracts` entry; and `scripts/typescript-verify.sh` itself.

**Must add**: everything in Q3 — the three skills, the two port-specific agents, the equivalence contract, the layering lint and its map schema, and the six idiom-mapping context files. None of it has a counterpart in the existing extension, which is about the *language*, not about *porting into* it.

**Should it declare `typescript` as a manifest dependency? Yes — and it is not sufficient.** Dependencies auto-load silently, with circular detection and a depth limit of five, so `dependencies: ["core", "typescript"]` correctly guarantees the reused context and rule files are present. But a checked asymmetry defeats the obvious expectation:

- `scripts/lib/manifest-routing-lib.sh` resolves routing through a four-rung ladder: non-core exact `task_type` match, then **non-core compound-base match** (a `task_type` containing `:`, matched on the part before the colon), then the same two rungs against core.
- `skill-base.sh`'s `skill_get_extension_dir()` — the function that resolves which extension's lifecycle hook runs — iterates active extensions and tests `[ "$ext_task_type" = "$task_type" ]`, **exact string equality only, no compound-base fallback**, returning the *first* match. `skill_run_extension_hook()` then reads `.hooks[$h]` from that one manifest and runs that one script.

So there is no hook chaining and no dependency traversal at hook time. A `translation` extension with its own `task_type` receives its own verification hook and **never** `typescript-verify.sh`, dependency declaration notwithstanding.

**Recommended resolution**: take `task_type: "typescript:port"`. Routing then resolves exactly against the add-on's own `routing_agents` where it declares one, and falls back through the compound base to `typescript`'s entries where it does not — so the add-on need only declare the phases whose agent differs. The verification hook must be the add-on's own script, and that script must invoke `typescript-verify.sh` explicitly as its first step. The hook mechanism is non-blocking by design (a hook's exit code never aborts the caller; outcomes surface through four `SKILL_HOOK_LAST_*` globals), so an add-on hook that wraps the base one loses nothing.

Also required: `keyword_overrides` for routing a port task by description (candidate keywords — "port", "port pipeline", "bash to typescript", "transcribe", "shell to typed", "cutover", "equivalence", "case list"); `merge_targets` for all three of `EXTENSION.md`, `index-entries.json` and `opencode-agents.json`, matching the existing extension's shape.

### Q5. What the agent system got wrong, and where each is fixable

| # | Failure | Ruling | Grounds |
|---|---|---|---|
| 1 | **Scope declared before research can know it** | **Extension-fixable, partly.** | The convention already exists and already landed: `multi-task-creation-standard.md` now reads "declare only the narrowest currently-known files in `file_scope`, and never [a directory root as a stand-in]" (line 318), replacing the "bias toward over-declaring" line that `144_narrow_coarse_file_scope_declarations` identified as the generator of the problem. What the port hit was not the convention's absence but its *inapplicability*: a module task's true footprint is knowable in advance — it is the module's row in the architecture record — and nobody derived it. An extension can fix this: a port-planning skill that derives `file_scope` from `module-map.json` plus the known closing-phase files, rather than guessing. |
| 2 | **`proposed_file_scope` unions rather than replaces** | **Core-only — and it is a known, deliberate gap, not a defect.** | `144_narrow_coarse_file_scope_declarations` *designed* it additive-only and said why: "never subtractive — this preserves the 'no false negatives' constraint categorically; under-declaring a real file is strictly worse than a temporary over-declaration." Its own Risks section then flagged precisely the failure the port later hit, and deferred it: "could in principle grow `file_scope` arrays unboundedly ... is there ever a legitimate need to shrink a proposed addition — likely handled by human/plan-phase review before commit, not by the mechanism itself" — explicitly out of scope. The port's own words confirm the realisation: "file_scope still lists 19 k1b paths, and proposed_file_scope is additions-only, so the removal needs the orchestrator or the person." Verified still true: `update-task-status.sh` exposes `--file-scope-add` and no subtractive counterpart. The fix is not "make it replace" — that would reintroduce the false-negative risk the design rejected — but a *reviewed* subtractive path, which only core can add. |
| 3 | **Phase-blind collision admission** | **Core-only. Mechanically confirmed.** | `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh` contains **zero** occurrences of the string `phase`. The gate cannot be phase-aware, because it never receives the phase. A planner writes only under `specs/`, so deferring a plan dispatch behind a sibling's implementation is pure lost parallelism. No extension can reach this — admission runs before and outside any extension's surface. |
| 4 | **Gates that are load detectors, not correctness checks** | **Core-only in this repo; extension-fixable in the ported tree.** | The strongest-evidenced item. From `issues.jsonl`: `k3-coverage` "failed twice on its fixed 120 s spawn bound (the module suite took 156 s; 2,682 tests pass)" while sibling dispatches held the one-minute load at 17-46, and "the same command alone exits 0 in 31 s"; `k4-benchregress` failed "on medians of benchmarks this task did not write", and — decisively — "fails at the starting commit 4ef2d06a too on this host (one benchmark under its band at load 8.6): its 30-record bands do not hold across the load range a multi-task batch produces." A gate that fails at the *starting* commit is measuring the host, not the change. Two distinct remedies, both visible in the evidence: the `gate-verdict.sh` known-failing ledger (comparison against committed state, stale entries caught too), and a load-aware band. The first is an asset the extension can ship; the second is a property of whoever owns the gate. What is core-only is the *orchestrator's* side — nothing in this repo's dispatch machinery tells a gate what load it is running under, or declines to charge a load-induced red. |
| 5 | **Transport death charged to the work-cycle budget** | **No longer exists. Refuted by live code.** | `orchestrate-cycle-postflight.sh:1595-1601`. The exempting condition is `transport_error = true` **and** (`meta_touched = false` **or** `rd_transport_recoverable = true`), and the second arm's own notice reads: "Agent tool transport/API failure after the agent's early-metadata write landed (status=in_progress); no commit inside the dispatch window and no stranded heartbeat, so there is nothing to resume -- a fresh dispatch at the same dispatch_seq trivially re-does the lost work. **Not charged against the cycle budget.** This is unlike the other infra-exempt arm: a subagent footprint DOES exist here (the Stage 0 `.return-meta.json` write)." It sets `infra_exempt_cycle=true`. The early-metadata write alone no longer forces a charge. The residual charged case is a transport death where the agent *had already committed work* or left a stranded heartbeat — correctly charged, because there is then something to resume. |

Rulings 2, 3 and 4 are findings in their own right, as the record requires — not deferrals. Each names a specific core surface (`update-task-status.sh`'s flag set; `batch-admission-lib.sh`'s argument list; the dispatch machinery's silence about host load) that no extension can reach.

### Generated/Derived Companion Surfaces

This record writes no file under `agent-system/extensions/**`, so no generator in this repository is forced to re-run by *this* record's edits. The implement phase writes `specs/state.json`, which forces one regeneration:

| Surface | Generator | Hand-authored region? |
|---|---|---|
| `specs/TODO.md` | `scripts/generate-todo.sh` (invoked via `state-write.sh --regen-todo`) | No. Wholly generated from `state.json`; `state-management.md` forbids editing it directly for status or artifact changes. |
| `specs/ROADMAP.md` | `scripts/roadmap-integration.sh` from `roadmap_milestones`/`primary_goals`/`roadmap_context` in `state.json` | Yes, by category — the milestone *entries* are hand-authored data inside `state.json`, not derived from task rows. The implement phase must not author roadmap entries as a side effect of creating records. |

For the extension the plan designs, the plan phase itself must declare the corresponding surfaces (`.claude/CLAUDE.md` via the `claudemd` merge target, `.claude/context/index.json` via `index`, `opencode.json` via `opencode_json`), since each emitted build task will dirty them through `deploy-headless.sh`.

## Recommendations

1. **Name the extension `translation`, declare `task_type: "typescript:port"` and `dependencies: ["core", "typescript"]`.** The compound type is what buys routing fallback onto the base extension's agents for phases the add-on does not override.
2. **Give the add-on its own `hooks.verification` script whose first action is to invoke `typescript-verify.sh`.** This is not optional polish: `skill_get_extension_dir()`'s exact-match resolution means the base hook is otherwise unreachable. Verified against the live function, not assumed.
3. **Make the port-planning skill derive `file_scope` from the layering map plus a fixed closing-phase file list, and require the plan to name shared registration files explicitly.** The sf1-engine census identifies the shape of that list: a composition site, a barrel export, a budget registry, a benchmark-registration module, two or three READMEs, and — the category most easily missed — any tracked file the gate itself writes.
4. **Adopt the case-list contract verbatim from `src/outcome/README.md`'s shape, with the eight-kind dropped-reason enum and a mandatory arithmetic self-check.** Add one field the live artifact carries implicitly and a contract should carry explicitly: for a carried case, *which module* now states it, since layer reassignment is the commonest non-obvious carry.
5. **Ship a known-failing ledger and a comparison-only verdict script with the extension.** `gate-verdict.sh`'s discipline — own the comparison, re-derive nothing, fail on stale entries too — is the only mechanism in the evidence base that lets a multi-task batch make progress against a battery no single task can turn fully green.
6. **Require one commit per phase and refuse a plan whose phase cannot be committed green on its own.** Task 154's eleven dispatches over seventeen phases with no lost work is the warrant; the rule is cheap and the payoff is the whole dropped-dispatch failure class.
7. **Emit the build batch with explicit dependency edges over the shared files rather than relying on admission.** Admission is phase-blind (confirmed: zero `phase` occurrences in `batch-admission-lib.sh`), so a shared-file sequence must be a declared edge chain. For the batch this record emits, that means ordering any task that writes `.claude/CLAUDE.md`, `index.json` or `opencode.json` as a sequence.
8. **File the three core-only findings (Q5 items 2, 3, 4) as their own records rather than folding them into the extension's build batch.** They are core surfaces; an extension task that touched them would violate the add-on's own boundary.

## Decisions

- **The architecture record governs over the task description, and this round followed that precedent.** Where the dispatch's description and the live tree disagreed, the tree won. sf1-engine's own research rounds reached the same ruling independently twice (tasks 143 and 144), each citing the description's own last paragraph.
- **The seam question is answered from git history, not from live code.** The four sites the description names are gone. Answering Q2's cutover half required `git log -S'SHELL_OPERATIONS'` and the diff of `421dc9b3`. This is a change of method, not of scope.
- **The 193-case figure is reconciled, not restated.** Checked row-by-row against `sf1-v2/kernel/src/outcome/README.md`, including every parenthesised per-row count. It reconciles exactly. The plan's and summary's quotations of it are faithful.
- **The gate-dominance premise is reported as partly unconfirmed.** Code-phase figures confirm the 2-7 minute claim; the 50-70 minute closing figure reproduces for one task of seven. Stated rather than smoothed over, with the measurement method's two limitations named.
- **The shared-registration premise is corrected upward, from two files to nine**, with the two tracked gate-output files named as a category the description omits.
- **Q5 item 5 is reported as refuted, not as a finding.** The live core code implements the opposite of the claim. This is recorded as a `claim_invalidations` entry on this round's `.return-meta.json`, because it was established by reading the executing code path and its own stated disposition, not by inference.
- **No `user_decision` is set.** Every question this round faced was answerable from the two checkouts. The one genuine design choice — compound `task_type` versus a bare one — is settled above on mechanical grounds (hook resolution), not on preference.

## Risks & Mitigations

- **The sf1-engine evidence base keeps moving.** The seam closed in the sixteen days between the description's composition and this round; `specs/` entries continue to migrate into `specs/archive/`. *Mitigation*: every claim above cites a commit SHA or a path verified in this round, and the plan phase should re-verify any path it writes into an emitted task's `file_scope` rather than copying it from here.
- **Four concurrent sibling research dispatches share this cycle** (tasks 559, 878, 879, 884), all declaring paths under `agent-system/extensions/core/`. This round wrote nothing outside its own task directory, so no collision arose. *Mitigation for the implement phase*: it writes `specs/state.json` and `specs/TODO.md`, which collide with the three open records the description names (`migrate_mis_sited_agent_system_tasks`, `migrate_mis_sited_agent_system_task_delta`, `delete_memory_extension_and_repoint_refs`) — the description's instruction not to batch with those three stands, and re-reading `state.json` immediately before writing is required.
- **The `typescript:port` compound type is recommended on a read of two resolution functions, not on an executed test.** `manifest-routing-lib.sh`'s compound-base rung and `skill_get_extension_dir()`'s exact-match behaviour were read from source; no compound-type extension is currently loaded in this repository to confirm end-to-end. *Mitigation*: the plan should make the first emitted build task verify routing resolution for the new type before any other task depends on it, and the recommendation holds either way — if compound matching turned out not to work, a bare `task_type: "port"` plus explicit `routing_agents` entries for all three phases is the fallback, and recommendation 2 is unchanged.
- **Recommendation 3's shared-file list is derived from one repository's layout.** The *categories* (composition site, barrel, budget registry, registration module, READMEs, tracked gate output) should transfer; the specific paths will not. *Mitigation*: the port-planning skill should enumerate the categories and require the plan to resolve each against the target tree, rather than carrying paths.
- **The known-failing ledger can become a place to park real regressions.** sf1-engine guards this with two properties — a stale entry (recorded failing, now passing) fails the verdict, and any `guard_note` fails it — and with a header stating that an entry "never legitimizes" the debt. *Mitigation*: ship both guards with the ledger, not just the ledger.

## Context Extension Recommendations

- **Topic**: Lifecycle-hook resolution is single-extension and exact-match.
  **Gap**: nothing under `context/` states that `skill_get_extension_dir()` matches `task_type` by exact string equality while `manifest-routing-lib.sh` additionally supports compound-base fallback, nor that hooks do not chain across a dependency edge. An extension author reasonably reads `dependencies` as implying hook inheritance; it does not.
  **Recommendation**: a subsection in `docs/guides/creating-extensions.md`'s Lifecycle Hooks section, or a short `context/guides/extension-hook-resolution.md`, stating the exact-match rule, the one-hook-per-dispatch rule, and the wrap-the-base-hook pattern.

- **Topic**: `proposed_file_scope`'s additive-only contract and its known gap.
  **Gap**: the design decision and its deliberately-deferred risk live only inside an archived report (`specs/archive/144_narrow_coarse_file_scope_declarations/reports/01_narrow-coarse-file-scope.md`). A research agent that discovers a *wrong* declared path has no documented route, and the sf1-engine port rediscovered this from scratch.
  **Recommendation**: a `context/patterns/` entry recording that `file_scope` correction is additive-only by design, why, and that a subtractive correction must be escalated to the orchestrator or the person — so the next agent cites it instead of rediscovering it.

- **Topic**: Phase-blind batch admission.
  **Gap**: `context/contracts/territory.md` describes territory collisions without stating that admission never receives the phase, so a plan dispatch (which writes only under `specs/`) defers behind a sibling implementation.
  **Recommendation**: one sentence in `territory.md`'s Cross-Task Territory section naming the limitation, so plans stop assuming admission will order around it and declare edges instead.

## Appendix

**Commands run (selected, all read-only against sf1-engine):**

```
git -C <sf1> branch --show-current                       # integration/work
git -C <sf1> log --oneline -S'SHELL_OPERATIONS' --all
git -C <sf1> show 421dc9b3 -- sf1-v2/kernel/src/engine/shell/kernel.ts
git -C <sf1> log --oneline --diff-filter=D -- sf1-v2/kernel/src/engine/shell/kernel.ts
git -C <sf1> log --reverse --format='%ct%x09%s' --grep='^task 154 phase'
git -C <sf1> log --pretty=format:'' --name-only --grep='^task 1[45][0-9] phase' --since=2026-11-28 \
  | sed '/^$/d' | sort | uniq -c | sort -rn
cat <sf1>/specs/archive/1*/metrics.jsonl | jq -r '[.task,.phase,.dispatch_seq,.wall_clock_seconds,.outcome,
  .phases_completed,.phases_total]|@tsv'
cat <sf1>/specs/archive/1*/issues.jsonl | jq -r '[.class,.severity]|@tsv' | sort | uniq -c | sort -rn
grep -c phase agent-system/extensions/core/scripts/lib/batch-admission-lib.sh        # 0
grep -o '--file-scope-[a-z-]*' agent-system/extensions/core/scripts/update-task-status.sh | sort -u
```

**Key references:**

- `/home/benjamin/Projects/Sapience/sf1-engine/vision/decisions/task-engine-architecture.md` — 5.1 module map, 5.4 EA8 subprocess policy, 7.1 EM1 tests, 7.2 EM2 performance, 7.3 EM3/EM4 standard and lints, 7.4 EM5 module gate, 7.5 EM6 migration order, 10.2 corrections
- `/home/benjamin/Projects/Sapience/sf1-engine/sf1-v2/kernel/src/outcome/README.md` — the 193-case list ("Cases at the reference revision")
- `/home/benjamin/Projects/Sapience/sf1-engine/sf1-v2/kernel/src/engine/README.md` — the kernel interface, the eleven operations, the takeover procedure, line 38 on the closed seam
- `/home/benjamin/Projects/Sapience/sf1-engine/sf1-v2/diagnostics/checks/k-lints/module-map.json` — path verified this round
- `/home/benjamin/Projects/Sapience/sf1-engine/sf1-v2/diagnostics/gate-verdict.sh` — comparison-only verdict and the known-failing discipline
- `/home/benjamin/.config/nvim/agent-system/extensions/core/scripts/skill-base.sh:167-265` — `skill_get_extension_dir`, `skill_run_extension_hook`
- `/home/benjamin/.config/nvim/agent-system/extensions/core/scripts/lib/manifest-routing-lib.sh:1-140` — the four-rung routing ladder
- `/home/benjamin/.config/nvim/agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh:1570-1605` — the infra-exemption arms
- `/home/benjamin/.config/nvim/specs/archive/698_slice_build_task_set/summaries/01_slice-build-task-set-summary.md` — the proposal-packet shape for the implement phase
- `/home/benjamin/.config/nvim/specs/archive/144_narrow_coarse_file_scope_declarations/reports/01_narrow-coarse-file-scope.md` — the additive-only ruling and its deferred risk
