---
next_project_number: 834
---

# TODO

## Task Order

*Updated 2026-12-13. Generated from state.json dependency graph.*

**Goal**: Make specs/ROADMAP.md generated (306, 307, 308, 313) so planning stops drifting, then push consent and admission posture.

**Dependency Waves**:
| Wave | Tasks | Blocked by | Topics |
|------|-------|------------|--------|
| 1 | 342,384,437,480,498,529,530,533,540,544,546,550,552,559,586,593,640,670,671,674,718,730,745,747,754,757,768,775,808,809,810,813,819,823,830,833 | -- | core-agent-system, extensions, literature, ... |
| 2 | 561,566,576,594,605,655,672,679,686,719,728,749,755,794,797,801,812,818,820,822,824 | 480,530,533,552,559,586,593,670,718,730,745,747,754,809,810 | core-agent-system, extensions, neovim, ... |
| 3 | 454,595,720,729,769,798,814,815,816,817 | 533,561,594,719,728,755,794,797 | core-agent-system, extensions, neovim, ... |
| 4 | 596,641,721 | 454,595,720 | neovim, agent-system |
| 5 | 642,722 | 641,721 | neovim, agent-system |

**Grouped by Topic** (indented = depends on parent):

### Core Agent System

480 [NOT STARTED] — Advisory detector for research tasks stranded at RESEARCHED...
  └─ 566 [NOT STARTED] — Document that the validate-state.sh cycle check requires...
586 [PARTIAL] — Stand up the suite and gate wall-clock cost consumer: delete,...
  └─ 605 [NOT STARTED] — Flag an advisory known-failures roster row whose named suite...
745 [RESEARCHED] — Rule on the agent-system / core-agent-system topic boundary...
757 [NOT STARTED] — Fix backlog-prompt-filter.sh passing its proposals document...
768 [NOT STARTED] — Port the test-suite git guard into core common.sh
454 [NOT STARTED] — State the result-needed-this-turn criterion for choosing the...
769 [NOT STARTED] — Bring the orchestrator eager-load budget back under baseline,...
820 [NOT STARTED] — Redesign the task-status model and derive BLOCKED for...

### Extensions

342 [HOLD] — Refactor the books extension's context corpus against the...
384 [NOT STARTED] — Adjudicate whether a books reconciliation postflight...
498 [HOLD] — Replace the email preference harvest tally substrate
747 [NOT STARTED] — Bash-to-TypeScript port pipeline: study the sf1-engine port,...
  └─ 749 [NOT STARTED] — Record that coherence governs slice boundaries and size is...
830 [NOT STARTED] — Create a logos extension on top of typst: house rules,...
728 [NOT STARTED] — Promote the Mathlib lint/CI toolchain cluster from cslib into...
  └─ 729 [NOT STARTED] — Generalize cslib's /vet into a repo-agnostic...

### Literature

437 [NOT STARTED] — Repair the Zotero sqlite-reconstruction export path: lost CSL...

### Neovim

718 [NOT STARTED] — Audit the himalaya UI tree and settle the notmuch.nvim...
  └─ 719 [NOT STARTED] — Install notmuch.nvim and build the notmuch data-layer adapter
    └─ 720 [NOT STARTED] — Port the preserved email UI layer onto the notmuch adapter
      └─ 721 [NOT STARTED] — Rewire the leader-m email keymaps and which-key surface
        └─ 722 [NOT STARTED] — Port retained tests, verify, and retire the himalaya tree
  └─ 801 [NOT STARTED] — Consolidate the himalaya plugin docs tree so each document...

### Orchestrator

670 [HOLD] — Build the two-root contract in the dispatch composer and the...
  └─ 672 [HOLD] — Classify every remaining project-root consumer as code-root,...
671 [HOLD] — Make the write-time and git-guard hooks two-root aware
674 [HOLD] — Build batch worktree cleanup, retention on partial batches,...
655 [NOT STARTED] — Declare generated paths so they collapse in review
686 [HOLD] — Create the per-batch worktree and batch branch when isolation...
797 [NOT STARTED] — A command that answers which batch to run next, scoped to a...
  └─ 798 [NOT STARTED] — A task can name a prerequisite in another repository,...
814 [NOT STARTED] — SOURCE STORE IS THE EDIT TARGET:...
815 [NOT STARTED] — SOURCE STORE IS THE EDIT TARGET:...
816 [NOT STARTED] — SOURCE STORE IS THE EDIT TARGET:...
817 [NOT STARTED] — SOURCE STORE IS THE EDIT TARGET:...

### Agent System

529 [NOT STARTED] — Evaluate whether formal:logic implement routing should...
530 [NOT STARTED] — Land the three agent-system context extensions recorded by...
533 [NOT STARTED] — lake-build-guard replays stale result for env lean FILE
  └─ 576 [NOT STARTED] — Record the Lean verification-tier gate-naming rule, the...
540 [NOT STARTED] — Record five measured lean4 facts: the decide-synthesis...
544 [NOT STARTED] — Make a fixture-dependent Lean gate statement expressible and...
546 [NOT STARTED] — Diagnose the zero-result literature retrieval and settle the...
550 [NOT STARTED] — Probe the Lean LSP index state at dispatch start and...
552 [NOT STARTED] — Extend the bounded-waiter lint beyond Rule 2 to the...
  └─ 561 [NOT STARTED] — Record the load-sized bound and the diagnostic-preserving...
559 [NOT STARTED] — Stop one low-specificity shared path from producing...
  └─ 818 [NOT STARTED] — Evaluate and narrowly integrate the Jev decision model into...
593 [NOT STARTED] — Require pinned Lean Challenge signatures to be measured at...
  └─ 594 [NOT STARTED] — Size symmetric-pair phases and iteration obligations separately
    └─ 595 [NOT STARTED] — Define Goal Polarity semantics for decision-gate plans
      └─ 596 [NOT STARTED] — Separate generator-written files from hand-edited read-only...
640 [RESEARCHED] — Add a derived-percentage bug class to the census methodology...
819 [NOT STARTED] — A spilled jq binding is unreachable via $ARGS.named, silently...
833 [NOT STARTED] — SOURCE STORE IS THE EDIT TARGET:...
641 [NOT STARTED] — Re-ground the documented foreground-wait cap and make the...
  └─ 642 [NOT STARTED] — Re-propagate the amended bounded-wait contract bullets to the...

### Sapience

730 [PARTIAL] — Make the Sapience capture/activation coupling seed once...
  └─ 679 [RESEARCHED] — Give a collaborator who does not use this extension picker a...
775 [NOT STARTED] — Quiet sf1-dev presentation: remove the tab-title text, SF-1...

### Agent System Git Surface

754 [NOT STARTED] — Extend the /please grant mechanism to authorize pull-request...
  └─ 755 [NOT STARTED] — State merging explicitly in pr-prohibition.md instead of...

### Solver Extension

822 [NOT STARTED] — Add declaration-side enforcement for a plan phase's solving...

### Orchestrate Triage

809 [NOT STARTED] — Surface a blocked task's own reason on the first cycle...
  └─ 794 [NOT STARTED] — Reduce the fixed per-phase overhead /orchestrate pays on a...

### Nix Extension

813 [NOT STARTED] — Recommend a clean git tree before a NixOS rebuild in the nix...

### Agent System Safety

823 [NOT STARTED] — Decide and implement a posture for git stash push...

### Agent System Quality

824 [NOT STARTED] — Reconcile the light-tier plan size target with the one plan...

### Cloud Offload

808 [PARTIAL] — Account for the rented machine solving one control nearly...
810 [IMPLEMENTING] — Let one cloud offload run build several Lake targets on one...
  └─ 812 [NOT STARTED] — Drain a whole batch's cloud-sited solving work through one...

### Uncategorized

## Tasks

### 833. Declared uncommittable path in phase commit
- **Status**: [NOT STARTED]
- **Task Type**: general
- **Topic**: agent-system
- **Dependencies**: None

**Description**: SOURCE STORE IS THE EDIT TARGET: `agent-system/extensions/core/scripts/git-commit-phase.sh` in THIS repository (never a deployed `.claude/**` tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see `rules/source-store-deploy-boundary.md`). Re-derive the store rather than trusting this note: `source_dir` lives PER-EXTENSION at `.extensions.<name>.source_dir` in a consumer repo's `<project-root>/.claude-extensions.json`. Edit the source path, then REDEPLOY via `deploy-headless.sh`. No task-number references and no record-versioning language in any file landing under `agent-system/**`; both are permitted in this description.

ORIGIN: conclusion stage (channel b, agent-system changes) of an `/orchestrate` invocation over two tasks in `~/Projects/Sapience/sf1-engine`, session `sess_1797112019_2eba9b`, user-approved at the orchestrate-lead level. FILED HERE, NOT IN sf1-engine, because the edit target is this repository's source store. The identifiers 226 and 227 below are sf1-engine numbers and do NOT resolve in this repository.

THE DEFECT, MEASURED. `git-commit-phase.sh` derives its commit pathspec solely from the progress file's `objectives[].files_touched` arrays. A plan that declares a path generator-owned and uncommittable has NO WAY TO EXPRESS THAT: the path is truthfully touched -- every gate run rewrites it -- so it enters `files_touched` and is staged. Observed in sf1-engine commit `4cfd8b31` (a phase-2 commit), which staged `sf1-v2/diagnostics/result.json` and `sf1-v2/diagnostics/history.jsonl` after BOTH its dispatch's own Dirty Tree Warning AND its plan's own recorded decision forbade staging them. The Containment Self-Check did not drop them and no `proposed_file_scope` entry appeared, so nothing mechanical caught it. A sibling dispatch in the same batch then recorded that the two paths had gone clean under it, having been committed by the other task.

WHY THE EXISTING CLASSIFICATION DOES NOT COVER IT. The script already runs a REPOSITORY CLASSIFICATION ahead of the Containment Self-Check and removes `SOURCE_STORE` and `OUT_OF_REPO` entries from `files_touched`, leaving `IN_REPO` to proceed unchanged. The uncovered case is a fourth class: a path that IS in-repository, IS genuinely touched, and is nonetheless declared uncommittable by the plan or by the dispatch directive. The existing classification answers "which repository"; the Containment Self-Check answers "declared or not". Neither answers "declared, touched, and still not to be staged".

DO NOT READ THIS AS REVERSING THE REGENERATED-DERIVED-FILES RULING. This repository already owns a record (`stage_regenerated_derived_files_in_phase_commits`) whose deliverable is guidance that an implementing agent MUST re-run the generators and STAGE their output within the phase that desynchronizes them. That ruling is about checked-in derived surfaces whose staleness reddens a gate -- inventory blocks, pinned status counts -- and it stands. The shape here is different in kind: a run-output artifact whose content IS a measurement of the run that produced it, so staging it bakes one run's numbers into history and makes every concurrent writer a conflicting author of the same path. The remedy must distinguish the two rather than suppress the first.

WHAT THIS TASK OWES. A declared-uncommittable input the script can actually read, and a stated rule for where the declaration lives -- the plan's own progress file, a `.claude-extensions.json` key beside `derived_artifact_probes`, or the dispatch directive -- chosen on its merits. An entry it classifies must be removed from `files_touched` with wording textually distinct from both the "scope excursion" and the "source store excursion" messages, must NOT be deposited into `proposed_file_scope` (re-seeding `file_scope` with a path that must never be staged would guarantee the same drop forever), and must be recorded in the issue log under its own class. Fail-soft: an absent declaration leaves today's behaviour byte for byte.

---

### 832. Offload verify census scope to build tree
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: solver-extension
- **Dependencies**: Task 826, Task 831
- **Research**: [832_offload_verify_census_scope_to_build_tree/reports/01_scope-census-to-build-tree.md]
- **Plan**: [832_offload_verify_census_scope_to_build_tree/plans/01_scope-census-to-build-tree.md]
- **Summary**: [832_offload_verify_census_scope_to_build_tree/summaries/01_scope-census-to-build-tree-summary.md]

**Description**: Scope the offload verify step's process census to the corroborating build's own process tree, and preserve the verify step's outputs on success as well as on failure. DEFECT. In `agent-system/extensions/solver/scripts/solver-offload-run.sh` the verify step runs a corroborating real build after the replay gate and the pin gate have passed, and samples for solver processes for the whole of it with a bare `pgrep -x lean` / `pgrep -x cvc5` (line 956). That matches by process name across the whole machine, although the enclosing loop already holds the build's pid in `$_build_pid`. Any Lean language server alive anywhere on the machine (`lean --server` / `lean --worker`, for example under lean-lsp-mcp in another session) is therefore reported as a local re-solve, the run closes FAILED, and no `verify` mark is written, because `runstate_mark ... verify` sits after the census check and its `break`. MEASURED, DO NOT RE-DERIVE: run t826-witness-reach-1797109054 passed the replay gate (`lake build --no-build` exit 0, "Replayed LogosAgentSystems.SF1.Controls.Reach") and the pin gate and then failed on a census hit naming `lean`; a PID-recording sampler attributed the hit to pids 4171582 and 3656852, another session's language server alive since hours before launch, and an strace execve census of a repeat of the same build showed 40 successful execs (bash, tr, elan, lake, git) with no lean and no cvc5. Record: specs/826_offload_replay_artifact_pinning/records/replay-witness.md. FIX. Count a process only when it is a descendant of `$_build_pid`: for each candidate pid whose comm is exactly `lean` or `cvc5`, walk the ppid chain through `/proc/<pid>/stat` until it reaches `$_build_pid` (a hit) or pid 1 / 0 (not a hit). A `/proc` entry that vanishes at any point of the walk is not-a-descendant: never an error, never a hit. Read the ppid as the field after the LAST `)` in the stat line, since comm may itself contain spaces or parentheses. State the walk's one known blind spot (a descendant that re-parents to init escapes it) and note cgroup v2 as the cheaper single read that closes it (start the build in its own scope and read that scope's `cgroup.procs` once per sample; this machine runs cgroup v2), then say which was taken and why. On a hit, record the matched pid, its parent and its command line beside the name, so a hit is attributable from the run record alone. The census is inline in the non-dry-run branch and no suite reaches it today, so lift it into a sourced library function that takes the root pid as an argument. TESTS, RENTING NOTHING. (a) A foreign process whose comm is `lean` and which is NOT a descendant of the root pid must NOT register a hit. (b) A genuine descendant whose comm is `lean`, at grandchild depth and not only as a direct child, MUST register a hit. Mutation-check both: restoring the bare `pgrep -x` must turn (a) red, and a walk that inspects only the direct parent must turn (b) red; leave neither mutant in the tree. SIBLING ITEM, SAME STEP. A passing verify step preserves nothing into the run record but the mark: `verify-gate.out`, `verify-gate-mappings.jsonl`, `verify-pins.log`, `verify-realbuild.log` and the census result live in a `mktemp -d` scratch directory and are lost, so a successful witness leaves no gate output behind it. The gate-refusal and pin-refusal branches already preserve their evidence; the census-hit branch and the corroborating-build-failure branch preserve nothing either. Preserve the gate output, gate mappings, pin log, corroborating build log and census result through `runstate_preserve_evidence` on success and on those two failure branches, under labels that distinguish a pass from each failure. Correct `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`, which states that the gate output and census are not preserved, and redeploy. NON-GOALS. No rental and no solve. Do not change the replay gate, the pin gate, or the `verify` mark's meaning as a conjunction of every check in the arm. Do not switch to `pgrep -f`, whose command-line match hits the sampler and the `lake build` invocation themselves. Do not signal or stop any process the census finds. DONE WHEN both tests pass and both mutants turn their test red, the existing dry-run, replay-gate and run-state suites still pass, a passing verify step leaves its gate output, pin log and census result in the run record, and `cloud-offload.md` describes the scoped census and the preserved evidence.

---

### 831. Offload swap and thread lever
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: solver-extension
- **Dependencies**: Task 826
- **Research**: [831_offload_swap_and_thread_lever/reports/01_swap-provision-and-thread-lever.md]
- **Plan**: [831_offload_swap_and_thread_lever/plans/01_swap-provision-and-thread-lever.md]
- **Summary**: [831_offload_swap_and_thread_lever/summaries/01_swap-provision-and-thread-lever-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/solver/scripts/solver-offload-run.sh (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: observed during an /orchestrate run over a lean4 control-modelling task in the Sapience/sapience-hackathon repository, 2026-12-12, whose operator requires that solving run on rented hardware rather than the local machine. Filed here because the edit target is this repository's own source store.

SEVERITY: blocking. It is the sole remaining obstruction on a paid suite build that has now failed twice, and the diagnosis below was reached only after a third paid run.

## The defect

Provisioned machines get no swap, and nothing in the transport ever mentions swap. A module whose elaboration exceeds physical RAM therefore cannot complete on a rented machine, while the same module completes on a local machine that has swap to page into. The transport silently offers less capability than the developer's own box at the same nominal memory figure.

MEASURED. Run t39-controlsgen-1797096728 (ccx43/hel1, 64 GB / 61 GiB usable, warm image, 35-batch partition) reached batch 6 of 35 cleanly -- 0 oom-kill events in dmesg, 42-51 GB available, 6 concurrent lean children -- and died at batch 7:

  x [1311/1311] Building LogosAgentSystems.SF1.Controls.Generated.ReviseCloseAsRead (623s)
  error: Lean exited with code 137

ReviseCloseAsRead was the ONLY module in that batch (total_weight 1), so the batch partition was already at the finest granularity it can express. The same module completes LOCALLY in 411.133 s. `free` on the dispatching machine reports SwapTotal 33052920 kB with 29964360 kB free, and /proc/meminfo reports Committed_AS 104305252 kB against a CommitLimit of 65604384 kB -- the local machine is overcommitted by roughly 38 GB and paging. The rented ccx43 reports `Swap: 0B`. A grep for swapfile, swapon, SwapTotal and SwapFree across scripts/solver-offload-*.sh and context/project/solver/domain/cloud-offload.md returns no hits anywhere.

THREE COMPETING EXPLANATIONS WERE REFUTED BY MEASUREMENT, not argument, before this one was reached. (a) "Genuinely larger remote peak": refuted 18 of 18 -- every module measured on both machines peaks LOWER on the remote, mean -8.5 GiB, because the remote runs 16 hardware threads against local 24 and Lean's arena scales with thread count. (b) "Residual memory across batches": refuted structurally and empirically -- the remote build.log carries six separate `Build completed successfully` lines, so each batch is its own lake process whose memory the kernel reclaims at exit; the post-kill probe showed 60Gi of 61Gi free; and batches 4, 5 and 6 were ALSO single-module and all passed with RISING peaks (33 -> 35 -> 36 GiB), so there is no degradation to accumulate. (c) "Lean intra-process thread count": cannot explain it, since the remote already runs fewer threads than the machine where the module succeeds.

## Scope

1. Create swap on the provisioned machine, after boot and before BUILD_CMD issues. A ccx43 carries local NVMe, so the space is already paid for; 32 GiB is the figure the measurement above supports (the module's own demand exceeds 43.7 GiB of RAM, established below, against 61 GiB usable). Site it so every provisioned shape inherits it rather than only the one shape this run used.

2. Decide whether swap presence becomes a preflight assertion. A provisioned machine with no swap and a build whose recorded peak approaches usable RAM is the exact configuration that failed here; refusing is defensible, and so is provisioning swap unconditionally and asserting afterwards. Record which and why.

3. Land the BUILD_CMD LEAN_NUM_THREADS passthrough, which this transport still does not carry. Measurement elsewhere established that LEAN_NUM_THREADS on the lake process sets Lake's build-job concurrency exactly (2->2, 4->4, 16->16) against a fixed default of 8, so it is a real lever on peak memory even though item (c) above rules it out as this failure's cause.

4. State in context/project/solver/domain/cloud-offload.md what a provisioned machine's memory profile actually is, so a consumer sizing a build against it is not comparing a swap-backed local figure with a swapless remote one.

CORROBORATING EVIDENCE for the demand figure, worth preserving because it is what makes the RAM-only reading falsifiable: StartIgnoresPool has a HIGHER recorded local peak (47.3 GiB) and a SHORTER local wall (292.8 s) than ReviseCloseAsRead (42.5 GiB, 411.1 s), yet StartIgnoresPool COMPLETED on the remote at 43.7 GiB. So ReviseCloseAsRead's true demand exceeds 43.7 GiB while its recorded peak ranks below StartIgnoresPool's -- the consuming repository's instrument mis-ranks precisely the two modules nearest the ceiling, because it defines peak from MemAvailable alone with no swap term. That instrument defect is the consuming repository's own to fix and is NOT in scope here; it is named only because it is why the demand figure cannot be read off the recorded peaks.

DONE WHEN a provisioned machine has swap before any build starts, the amount and its derivation are recorded rather than asserted, the swap-presence decision in item 2 is stated, the LEAN_NUM_THREADS passthrough is landed, and cloud-offload.md states the remote memory profile honestly. Verify through scripts/tests/test-solver-offload-run-dryrun.sh, which exercises every step with no live API call -- note that --dry-run on the real transport is NOT free and bills one hour, so the stub path is the correct verification surface.

---

### 830. Create a logos extension on top of typst: house rules, conventions and lints for Logos manuals
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: None

**Description**: Create a new `logos` extension at `agent-system/extensions/logos/` that depends on the `typst` extension and carries the house rules for Logos manuals written in Typst, so that every writing and reviewing agent working under a `typst/` directory looks back to one set of conventions. First consumer: the Manual constructing the Logos semantics and proof theory over Veil models at `/home/benjamin/Projects/Sapience/hackathon-frontend/typst/`. Deliverables: `manifest.json` (dependencies core and typst, routing to the existing typst research and implementation agents, no new agents), `EXTENSION.md`, `README.md`, `index-entries.json`; one rule file scoped by `paths:` to `typst/**/*.typ`, since a path-scoped rule is the only channel that reaches the typst agent without a discovery step; context files under `context/project/logos/` for writing style, statement environments, proofs in the appendix, ordering and references, tables and figures, manual structure, notation, terminology, Lean citation, the appendix-proof pattern, and chapter and appendix templates; a lint script with a test suite and, if the extension takes its own task type, a verification hook. The rules to encode, each with a rationale, a compliant and a non-compliant example, and its check: no semicolon unless it follows a colon in the same sentence, and then only where necessary; no large table where prose or displayed clauses serve; no technical term used before its one defining occurrence; no proof, proof sketch or lemma outside the appendix; no forward reference of any kind (a pointer to a later place, a term or symbol used before its definition, a promise, motivation by later use); an exact decision procedure for definition, notation, convention, axiom, theorem, proposition, corollary, lemma, example and remark, with what may appear inside each and what prose must precede and follow it; terminology reserved as the owner's review comments require ('interpretation', 'signature', 'first-order', 'refer', 'model'); sentence, paragraph, punctuation and economy rules; a seven-pass revision protocol; and the aim throughout of elegance and mathematical simplicity in abstraction, never at the cost of clarity and patient insight into each part, in as few words as needed. The extension states by rule number which standards of the `typst` extension it overrides: proofs placed after statements, informal previews, required chapter outlines, summaries and exercises. Research inputs, already written and to be read first: `/home/benjamin/Projects/Sapience/hackathon-frontend/specs/019_logos_veil_manual_foundations/reports/05_typst-assets-and-extension-survey.md` (the 85-rule catalogue of existing standards, the manifest sketch, the list of context files, the lint design probed on typst 0.14.2, recommendations R9 to R13) and `06_writing-style-specification.md` in the same directory (sixty rules with examples, the environment decision procedure, the revision protocol, the mechanical checks to build, conflicts with existing standards). Decisions the owner must settle during research, listed in those reports: the exact reading of the semicolon exception, the size at which a table counts as large, whether a result may be followed by up to two sentences saying why it holds, whether an introduction may describe later chapters, dashes and footnotes, whether `logos` takes its own task type or reuses `typst` routing, and whether to repair the `typst` extension's own inconsistencies (label separator, stale package versions, `proposition` and `axiom` missing from the lint inventory) here or only override them. Routing a task type to another domain extension's agents has no precedent, so research runs `lint-routing-wiring.sh` and `check-extension-docs.sh` against a draft manifest before planning. Landing target: the extension directory itself and its row in `agent-system/extensions/README.md`.

---

### 829. Offload capacity headroom refusal
- **Status**: [COMPLETED]
- **Task Type**: general
- **Topic**: solver-extension
- **Dependencies**: None
- **Research**: [829_offload_capacity_headroom_refusal/reports/01_capacity-headroom-refusal-research.md]
- **Plan**: [829_offload_capacity_headroom_refusal/plans/01_capacity-headroom-refusal.md]
- **Summary**: [829_offload_capacity_headroom_refusal/summaries/01_capacity-headroom-refusal-summary.md]

**Description**: Make the Hetzner capacity check able to refuse a doomed provision, and read location availability rather than published prices. Measured: solver-offload-preflight.sh reported 0 servers and 0 dedicated vCPU cores in use and PASSed every check; the launch 40 s later was refused with "dedicated core limit exceeded (resource_limit_exceeded)" because another session had taken the allowance in between. provider_quota_report already sums live account-wide dedicated cores CORRECTLY, then prints two [INFO] lines and explicitly declines to compute headroom -- so preflight check (f), the one check positioned to refuse this for the price of a read, can never FAIL. There is genuinely no API to ask: GET /v1/limits, /v1/quotas and /v1/resource_limits all return 404, /v1/pricing carries no limit-shaped key, and `hcloud server create` has no --dry-run or --validate on 1.64.1-dev. So the missing piece is not an endpoint but a RECORDED limit to compare the live sum against, measured empirically in the interval [16,31] (16 in use plus 16 requested was refused, while a single 16-core dedicated server provisions fine). On the lease question: a separate lockfile is the wrong implementation, because the provider's own server list IS the authoritative live registry -- crash-proof and already queried every preflight -- so the headroom check subsumes a lease at no extra cost, while a lockfile would add a stale-lease liveness hazard after any crash. The residual race (two sessions both see headroom, both create) degrades to exactly today's refusal, merely far rarer. Second, independent fix in the same territory: a server type can publish a location rate while being unavailable in that location, so availability must be read from locations[].available and never inferred from the presence of a prices[] entry -- a trap that would otherwise send a run at a shape that cannot boot. A reference implementation of the headroom comparison already exists in the consuming repository (written there because this source store was out of that task's siting) and can be absorbed rather than redesigned.

---

### 828. Offload snapshot lifecycle
- **Status**: [COMPLETED]
- **Task Type**: general
- **Topic**: solver-extension
- **Dependencies**: Task 825
- **Research**: [828_offload_snapshot_lifecycle/reports/01_snapshot-lifecycle-fingerprint-versioning.md]
- **Plan**: [828_offload_snapshot_lifecycle/plans/01_snapshot-retention-fingerprint-versioning.md]
- **Summary**: [828_offload_snapshot_lifecycle/summaries/01_snapshot-retention-fingerprint-versioning-summary.md]

**Description**: Give the offload resource model a deliverable concept, so a snapshot survives the run that creates it, and stamp the fingerprint recipe version so a widened digest function is diagnosable rather than silent. Measured: solver-offload-snapshot.sh --create built snapshot 467944360 with the correct stamp, then its own EXIT trap destroyed it as a detected leak and exited 0 -- the script paid for a full cold dependency build and deleted its only product. The mechanism: provider_snapshot_create stamps the run label onto the image, provider_list_owned returns labeled SNAPSHOTS as well as servers, and dispose_owned_by_label destroys every target regardless of classification (its own header states "Every kind is destroyed regardless of classification -- only the reporting differs"). So recording the snapshot as a run resource is NECESSARY BUT NOT SUFFICIENT: with id_known set it merely reclassifies the image from leak to anticipated, silencing the [LEAK DETECTED] line while provider_destroy still deletes it. The fix needs an explicit retain or dispose-exclusion. The working remedy is already proven live, applied by hand: `hcloud image enable-protection <id> delete` then `hcloud image remove-label <id> solver-offload-run`, which works because the two surfaces do not overlap -- the disposal path selects purely on the label while provider_snapshot_find substring-matches the DESCRIPTION and never reads a label, so stripping the label hides an image from disposal while leaving it fully discoverable for reuse. The same shared library also breaks solver-offload-reap.sh's own promise that reap never destroys these, since the reaper passes the same label to the same function. Batched into this task because it shares solver-offload-snapshot.sh: fingerprint_compute emits a bare digest over lean-toolchain plus every lake-manifest.json pin, and the stamp carries only `fp:<hex>` with no record of which recipe produced it. When the digest FUNCTION was widened, every existing stamp became unmatchable with no migration path and no diagnostic distinguishing "the repository moved" from "the recipe changed" -- confirmed by an empty git diff over the digest's only two inputs between the snapshot's build commit and the tip. Stamp the recipe version so the mismatch is legible.

---

### 827. Offload run refuse and bound
- **Status**: [COMPLETED]
- **Task Type**: general
- **Topic**: solver-extension
- **Dependencies**: Task 825
- **Research**: [827_offload_run_refuse_and_bound/reports/01_offload-run-refuse-and-bound.md]
- **Plan**: [827_offload_run_refuse_and_bound/plans/01_offload-run-refuse-and-bound.md]
- **Summary**: [827_offload_run_refuse_and_bound/summaries/01_offload-run-refuse-and-bound-summary.md]

**Description**: Make solver-offload-run.sh refuse rather than report, and bound its own build. Five fixes, all in that one file, each measured on a paid run rather than inferred. (1) BUILD_CMD issues one whole-target `lake build` with no bound: on a ccx43 (16 dedicated cores, 61 GiB) Lake took 16 concurrent solver-backed modules and the kernel killed 22 Lean processes and the cvc5 binary itself, building 6 of 118 modules with 77 OOM-kill events in dmesg. Lake v5.0.0-src+eb6cafb has NO job-ceiling option -- `-j`, `--jobs=N`, `--jobs N` all exit "unknown option" and `lake --help` lists no parallelism flag -- so the bound must come from asking Lake for a bounded explicit module list per invocation, which is how the consuming repository already bounds the same work (its own batch partition, capacity calibrated against available memory). The batch lists come FROM the repository being built, not from this transport: the transport must carry no repository-specific memory knowledge. (2) The cold path installs only jq and python3 and then invokes elan, so a cold boot dies at the first remote command with "bash: line 1: elan: command not found". solver-offload-snapshot.sh lines 142-147 already solve this for its own cold boot (apt-get build-essential curl git ca-certificates unzip jq, then elan-init, commented "paid ONCE here"), so the remedy is a shared bootstrap rather than a second copy -- or, if a cold Lean build is out of scope for this script, provision must REFUSE when no fingerprint-matching snapshot exists instead of falling back with an [INFO] line. (3) The build step's local poll deadline is hard-coded at 7200 s with no flag or env override, and on expiry the loop simply ends without setting the failure flag, so a timed-out build is recorded as PASSED, after which the run stages an empty directory and destroys a machine that was still working. Make the deadline configurable and record expiry as a failure. (4) The pin gate is asked its question before the dependency closure materializes, so on a freshly synced remote it reads no cvc5 lakefile and reports a pin it could not read -- the remote half of the assertion never fires. Move it after the closure exists. (5) That same invocation is joined with `;` rather than `&&`, so a remote assertion records but does not block. Why these belong in one task: they share one file, and three of them are why separate paid runs died.

---

### 826. Offload replay artifact pinning
- **Status**: [COMPLETED]
- **Task Type**: solver
- **Topic**: cloud-offload
- **Dependencies**: None
- **Research**: [826_offload_replay_artifact_pinning/reports/01_offload-replay-artifact-pinning.md]
- **Plan**: [826_offload_replay_artifact_pinning/plans/01_replay-transport-instruments.md]
- **Summary**: [826_offload_replay_artifact_pinning/summaries/01_replay-transport-instruments-summary.md]

**Description**: Make a transported solve replay locally on a real control, so a cloud-built proof is witnessed by the local toolchain rather than reported by the remote one. WHY THIS IS THE ONE THAT MATTERS. The stated aim of the whole cloud-offload transport is: run heavy solving on rented hardware, bring the built artifacts home, and have the local Lean toolchain accept them without re-solving. The first half works. The second half has never once succeeded on a real target. Every remote run on record reports `verify=FAIL` -- the replay gate refusing the transported artifacts -- which leaves exactly two outcomes, both of which defeat the purpose: re-solve locally and pay the full cost a second time (measured at roughly 47 minutes for one control), or accept the remote machine's own word that the proof checked. Witnessing the proof IS the replay gate passing; there is no separate thing to build for it. GROUND, ALREADY MEASURED, DO NOT RE-DERIVE. A prior round diagnosed the refusal and found three structurally distinct causes behind one identical Lake message ("target is out-of-date and needs to be rebuilt", which does not discriminate between them): a native dependency's dynlib content hash; a non-native dependency's or meta-imported sibling's exported-artifact hash; and the target module's own recorded source hash. Lake hashes a module's own source fresh on every invocation with no sidecar trust, verified against Lake's own source and confirmed deterministic across runs; absolute build path is not a freshness input for the full real import closure, and mtime is irrelevant. One reproduced refusal of the third shape carried stored `0fb8d22ffde46adb` against a fresh recompute of `47b7b2c1c8174ed5` on byte-identical content, with the enclosing depHash reading `1d8fc34e1a2c893e` stored against `a1ddd00c04e0d393` fresh. The staging and `.ltar` content transport itself is faithful: staged and locally rebuilt content hashes and byte sizes agree for every module the transport stages. So the payload arrives intact and the KEYS disagree -- that is the entire problem. WHY THE EXISTING FIX DOES NOT CLOSE IT. The warm-snapshot fingerprint was widened to hash every dependency's pin rather than only the native-building subset. That change is correct for what it decides -- it stops a stale snapshot being reused before a cold build is layered on top of a bad choice -- and its own source says plainly that it does NOT transport or pin the built native artifacts and does NOT make depHash agree by construction, and so never makes a run succeed that would otherwise fail its own replay gate. The fix that would close it was ranked, recorded, and then parked with no task owning it. This task owns it. TWO CANDIDATE SHAPES, AND THE SECOND IS BLOCKED ON AN OWNER RULING. (1) PIN THE BUILT ARTIFACT SET THROUGH THE TRANSPORT so the consuming machine's recomputed inputs agree with the stored trace by construction rather than by luck. This is the shape the prior round ranked first and is the default route here. (2) ADOPT `platformIndependent = true` on the control libs, which drops `import dynlibs` from the freshness key entirely and is plausibly far cheaper. It is NOT authorized and must not be adopted in this task without an explicit owner ruling, because it asserts that a control's olean does not depend on the solver binary that elaborated it -- a soundness claim, not bookkeeping, for SMT-elaborated modules. If that assertion is false, the gate would pass while witnessing proofs never really checked against the right solver, which inverts the purpose of witnessing. Treat it as a live alternative to cost out and recommend on, never as a route to take unilaterally. WORK. (1) Establish, for one real control, which of the three tiers actually fires now that the fingerprint is widened and remote-side evidence capture is in place -- the per-input comparison the gate itself never prints, available from the existing captured evidence without renting anything. (2) Design the pinning shape against that finding and say precisely which recomputed input it makes agree and why. (3) Cost out the `platformIndependent` alternative honestly, including what measurement would discriminate its soundness question, and recommend between the two without deciding the soundness call. (4) Extend the synthetic replay-gate control so the shape that actually fires is covered by a test that rents nothing. (5) Land the chosen mechanism and show the gate passing -- a local `lake build --no-build` exiting 0 against transported artifacts, with the replay marker present and no re-solve visible in a process census. CROSS-REPO PREREQUISITE, SURFACED NOT ASSUMED. The real control and its Lean sources live in the sapience-hackathon repository, whose own replay-key-agreement task is PARTIAL and parked on a separate, cheaper question: Lake takes its job count from `nproc`, Hetzner is fixed at roughly 2 GB per shared core and 4 GB per dedicated core making memory per job invariant across every shape, so a bigger machine is strictly neutral and a concurrency cap is the fix -- but `-j`, `--jobs=4` and `--jobs 4` are each rejected outright by that repository's pinned Lake 5.0.0. That question is answerable locally for nothing, and one untested candidate worth trying first is that `nproc` honours `sched_getaffinity`, so a `taskset`-constrained build may cap jobs with no Lake flag at all. Settle it there before any rental is considered here. NON-GOALS. Do not rent any machine until the concurrency question above is settled -- every rental so far has failed its own gate by design, and more of them buy timing data rather than a witnessed proof. Do not adopt `platformIndependent = true` without an owner ruling. Do not revisit the widened fingerprint, label-scoped disposal, or the "still running, not mine" report, all of which are correct. Do not take on the three mechanical offload guards (reap ownership, cost recording, campaign budget) -- they have their own task. Do not measure solve variance; that is a separate parked task whose premise was already corrected. DONE WHEN one real control's transported artifacts are accepted by the local toolchain -- `lake build --no-build` exits 0 with the replay marker and no re-solve in a process census -- the tier that was actually firing is named with the two hashes that differed, the synthetic control covers that shape without renting, and the `platformIndependent` alternative is either ruled on by the owner or recorded as a costed, untaken option with the discriminating measurement named.

---

### 825. Offload mechanical safety guards
- **Status**: [COMPLETED]
- **Task Type**: solver
- **Topic**: cloud-offload
- **Dependencies**: None
- **Research**: [825_offload_mechanical_safety_guards/reports/01_offload-safety-guards-research.md]
- **Plan**: [825_offload_mechanical_safety_guards/plans/01_offload-mechanical-safety-guards.md]
- **Summary**: [825_offload_mechanical_safety_guards/summaries/01_offload-mechanical-safety-guards-summary.md]

**Description**: Close three small, mechanical safety gaps in the solver cloud-offload transport: a session reaping another session's run records, spend that the ledger silently under-reports, and an uncapped chain of rentals inside one campaign. SCOPE DISCIPLINE, READ THIS FIRST. This task is deliberately small and must stay small. It is three independent guards, each a handful of lines against an existing script, with no new abstraction, no scheduler, no formal model and no global mutex. If any guard starts to need a design document, stop and say so rather than growing it -- the economics of batched cloud solving are owned by the multi-target-per-run and warm-queue tasks, and the replay correctness problem is owned by the replay-pinning task. This one only stops three specific, measured, cheap-to-prevent harms. GUARD 1, THE ONE THAT ACTUALLY DESTROYED SOMETHING: a session must not reap a run record it does not own. Measured 2026-12-12: a bare `solver-offload-reap.sh --dry-run` issued from one session reported it WOULD DESTROY server 180207689, which belonged to a concurrently-running dispatch in a DIFFERENT repository, because a reap with no run_id argument iterates every OPEN record in a run-state directory shared by every session on the machine. This is not hypothetical -- server 180210979 was destroyed mid-build about 11 minutes in by something other than its own dispatch: `phase_reached` stuck at `sync`, `closed_at` set with no `destroy` step ever recorded in its own run.json, a combination that transport's own code cannot produce. One billed hour bought nothing. THE FIX IS AN OWNERSHIP PREDICATE, NOT A LOCK: stamp each run record with the identity of the session (or repository) that opened it, and have a no-run_id reap consider only records carrying this caller's own identity, while continuing to REPORT the others exactly as it already reports unowned provider resources. NOTE CAREFULLY WHAT IS ALREADY CORRECT AND MUST NOT BE TOUCHED: label-scoped `provider_list_owned` is already the unconditional teardown authority for WHICH RESOURCES A GIVEN RUN OWNS, including its recovery from a kill between intent-to-create and id-return, and the reaper's "still running, not mine" visibility report is already printed and already never used to decide destruction. The missing property is strictly one layer up -- WHICH RUNS A SESSION MAY REAP -- and the fix must not weaken either existing property. An orphaned record from a session that is genuinely gone must still be reclaimable, so state how (an explicit `--all` or a staleness threshold), because a predicate that strands dead sessions' servers forever would trade one leak for another. GUARD 2, SPEND MUST BE OBSERVABLE: a rental that dies early or is destroyed externally currently records no `cost_usd`, so the ledger under-reports real spend. Measured on one campaign: six machines were rented, three recorded a cost (totalling 2.2155 USD), and two (a 6 s run and a 2651 s run) recorded nothing, making six billed hours read as roughly 2.2 USD when the honest floor is about 3.5. The ledger is a read-and-annotate layer over the existing run.json records rather than a second logging mechanism, so the fix belongs at the point a run closes on ANY path, including a failed provision and an external destruction, and a run whose cost genuinely cannot be determined should record that fact explicitly rather than leaving the field absent and reading as zero. GUARD 3, A CAMPAIGN NEEDS A CEILING TOO: offload-policy.json's ceiling_usd is 5.00 PER RUN and nothing bounds how many runs an agent may chain, which is the gap one campaign walked through -- six rentals against a plan that had budgeted 2.22 USD for five. Add the smallest thing that stops an unbounded chain: a cumulative budget an agent checks before each additional rental, scoped to one invocation with no sticky state, in keeping with how the existing per-invocation offload flags already work. Decide and record whether this belongs in offload-policy.json beside the per-run ceiling or as a per-invocation argument, and prefer whichever adds fewer moving parts. NON-GOALS. No formal or mathematical model of the protocol -- these three guards are justified by the incidents above and need no proof obligation. No global lock, mutex, queue or scheduler; serializing all offload work would be a worse outcome than the problem. No change to the replay gate, the warm-snapshot fingerprint, label-scoped disposal, or the "still running, not mine" report. No snapshot auto-pruning (snapshots are retained by design; two images totalling 5.19 GB is a known, accepted cost with a manual --prune, and changing that is a separate judgment). No rented machine for any part of this work -- every figure above is already in the run records. DONE WHEN a no-run_id reap provably cannot destroy another session's resources while a genuinely orphaned record remains reclaimable by a stated route, a run that fails or is destroyed externally records a cost (or an explicit unknown) on every close path, an unbounded chain of rentals is refused by a cumulative check, and each of the three guards has a test that runs against the existing stub provider adapters without renting anything.

---

### 824. Reconcile light tier plan size target with per site edit lists
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system-quality
- **Dependencies**: Task 593

**Description**: Reconcile the light-tier plan size target with the one plan shape that legitimately exceeds it: a plan whose body is an enumerated per-site edit list.

MEASURED INCIDENT: a light-tier plan for a mechanical, 8-site source-form edit landed at 12509 bytes against the tier's ~10240 byte target, raising a `validate-artifact.sh` WARN. The planner had already trimmed once, from 15090 bytes, and stopped rather than cut either the per-site edit list or two recorded hazard notes. Both of those are the parts an implementer actually consumes. The WARN was correct about the size and wrong about what to do.

THE TENSION TO RESOLVE: the size target exists to stop a light-tier plan from becoming an essay, and it mostly works. But a plan that enumerates N concrete edit sites grows linearly in N while its reasoning stays constant, so for large-N mechanical work the target penalises exactly the specificity that makes such a plan cheap to execute. A planner facing the WARN has two bad options -- cut the list and hand the implementer a re-derivation job, or ship the WARN and teach the next reader that the WARN is ignorable.

ESTABLISH THE RATE FIRST, do not design from one incident: survey this source store's existing plans for how often a light-tier plan exceeds the target and what the overage consists of. If the overage is usually prose rather than enumeration, the target is working and this incident is the exception -- say so, and the right remedy may be nothing more than a sentence in the format doc. A single observation does not establish a pattern.

THE OPTIONS, each argued with what it costs:
(a) Document an enumeration allowance in the light-tier guidance -- the target applies to a plan's reasoning, not to a bounded, mechanical per-site list. Costs: a judgment call moves into the planner's hands, and 'it's a list' is a cheap excuse for a long plan.
(b) Make `validate-artifact.sh` measure the target against the plan MINUS its enumerated regions, so the check matches the intent mechanically. Costs: the checker needs a reliable way to recognise an enumerated region, which is a new parsing surface and a new way to be wrong.
(c) Raise the light-tier target outright. Costs: the weakest option -- it relaxes the check for every plan to accommodate one shape, and gives back the essay-prevention the target was for.

DO NOT make the WARN disappear by raising the number until the observed size fits. If the conclusion is that 12.5 KB genuinely was too long and the plan should have been split into two phases' worth of detail, say that instead -- a finding that the target is correct and the plan was at fault is the preferred outcome, not a lesser one.

EDIT TARGETS (source store, never the deployed mirror): `agent-system/extensions/core/context/formats/plan-format.md` for guidance, and `agent-system/extensions/core/scripts/validate-artifact.sh` only if option (b) lands. Confirm where the ~10 KB figure actually lives before editing -- it may be in the script, the format doc, or both, and a change to one without the other leaves them disagreeing.

ACCEPTANCE: the survey's finding is stated with its numbers; the chosen posture is recorded with its reason and the two rejected options argued on their own merits; if the checker changed, a run demonstrates it passing the measured 12.5 KB enumerated plan AND still warning on a same-size plan that is prose, shown by runs rather than asserted; the checker's existing tests still pass; and the guidance and the implementation state the same figure.

---

### 823. Close keep index pathspec stash gap in destructive git guard
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system-safety
- **Dependencies**: None

**Description**: Decide and implement a posture for `git stash push --keep-index -- <pathspec>`, which discards working-tree content for the named paths yet is currently permitted by both the rule text and the guard.

MEASURED INCIDENT: an implementation dispatch ran `git stash push --keep-index -- import_history.py` to diff a file's pre- and post-edit compiled output. The command reverted that file's working-tree content mid-phase. The agent noticed immediately and popped the stash, so nothing was lost -- but nothing in the system stopped it, warned about it, or would have caught it had the agent not noticed. The recovery was the agent's attentiveness, not a control.

WHY IT IS PERMITTED TODAY: `rules/git-workflow.md`'s "No Destructive Git on Uncommitted Work" section lists bare `git stash` / `git stash push` as forbidden on a dirty tree ("reverts the tree under concurrency"), then lists `git stash push -- <pathspec>` under an explicit **Not blocked** heading. The `--keep-index` pathspec form falls under that second line. The distinction the rule draws is whole-tree versus pathspec -- but the hazard it names (reverting content a concurrent writer may be mid-edit on) applies to a pathspec form just as well, only to fewer paths.

SETTLE THE QUESTION, do not assume the remedy: the pathspec carve-out may be load-bearing. Establish FIRST, by reading the guard and searching this source store, whether any sanctioned workflow actually relies on `git stash push -- <pathspec>`; a carve-out with no live consumer is a different decision from one with several. State which you found.

THE OPTIONS, each to be argued on its own merits with what it costs:
(a) Extend the dirty-tree predicate to the pathspec form (with or without `--keep-index`), making it snapshot-exemptible like its siblings. Costs: any genuine pathspec-stash workflow now needs a snapshot first.
(b) Block only `--keep-index`, on the reading that `--keep-index` is the flag that makes the working-tree revert surprising (it preserves the index, so `git status` looks less alarming than the tree actually is). Costs: a narrow, flag-shaped rule that a future reader may not be able to re-derive the reason for.
(c) Leave the guard alone and fix only the rule text, so the "Not blocked" line stops reading as an endorsement and names the revert explicitly. Costs: nothing mechanical changes; the next agent is informed but still unimpeded.

DO NOT widen the guard beyond the measured hazard. The goal is that a command which discards uncommitted working-tree content is either blocked or visibly flagged as doing so -- not that every stash form becomes unavailable.

EDIT TARGETS (source store, never the deployed mirror): `agent-system/extensions/core/hooks/guard-destructive-git.sh` for any predicate change and `agent-system/extensions/core/rules/git-workflow.md` for the rule text. Whichever option lands, the rule text must change: option (a) and (b) move the form out of "Not blocked", and option (c) is a text change by definition.

ACCEPTANCE: the chosen posture is recorded with its reason and the two rejected options argued on their own merits; if the guard changed, a test demonstrates the newly-blocked form exiting 2 on a dirty tree AND the still-permitted forms exiting 0, shown by runs rather than asserted; the snapshot exemption still releases the block where its siblings' does; the guard's existing tests still pass; and `rules/git-workflow.md`'s Not-blocked list no longer describes a content-discarding command as unblocked without saying so.

---

### 822. Plan phase solving site declaration enforcement
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: solver-extension
- **Dependencies**: Task 810

**Description**: Add declaration-side enforcement for a plan phase's solving site, so an over-ceiling local fallback is recorded rather than silently taken. The authorization ladder already names a plan's per-phase annotation as its fourth override surface and states that omission never wins, but nothing reads plan content to enforce it: the dispatch builder never reads a plan's body. Landing targets: a per-phase `**Solving Site**` field in the plan format (`agent-system/extensions/core/context/standards/plan-format.md`), modeled on the existing `**Verification Tier**` per-phase field with its advisory-WARN-then-`--strict` promotion as the rollout model; and a local-fallback recording subcommand on `agent-system/extensions/solver/scripts/solver-offload-ledger.sh`, which today carries only record-cost, record-load, record-candidate and view, with no local-fallback recording path. New plumbing plus new tests, which is why it is sited on its own rather than folded into the ladder amendment that surfaced it.

---

### 821. Controls generated glob set disagreement
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: solver-extension
- **Dependencies**: Task 807
- **Research**: [821_controls_generated_glob_set_disagreement/reports/01_controls-generated-glob-disagreement.md]
- **Plan**: [821_controls_generated_glob_set_disagreement/plans/01_controls-generated-set-agreement.md]
- **Summary**: [821_controls_generated_glob_set_disagreement/summaries/01_controls-generated-set-agreement-summary.md]

**Description**: Make the cloud offload transport build the same module set on both machines for a filesystem-resolved Lake glob target. `ControlsGenerated` is a Lake glob resolved from the filesystem over a directory `.gitignore:5` ignores outright, while the transport ships the committed tip as a bundle, so the local and remote sides build different module sets under one target name, by construction. Landing target: `agent-system/extensions/solver/scripts/solver-offload-run.sh` runs `scripts/gen-controls.sh` from the committed seeds on the remote before building, so generation reproduces the same module set on both sides; generation is deterministic and the seeds are committed, so no owner ruling is needed. This is set agreement under one target name, distinct from the adjacent work on one rented machine serving several targets. Evidence: two independent offload runs against ControlsGenerated and ControlsReach show the defect is not specific to either target.

---

### 820. Redesign the task-status model and derive BLOCKED for dependency-gated tasks
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 809

**Description**: Redesign the agent system's task-status model so the states are orthogonal, minimal, and durably legible, and make a dependency-gated task read BLOCKED. SECOND CO-EQUAL GOAL, added at revision time: make a held task resumable through at most one interactive acceptance, with no hand-run privileged script invocation (see NEW OPERATOR INTENT and the FOURTH QUESTION below). SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). REDEPLOY AFTERWARDS via deploy-headless.sh using the bounded-wait idiom (timeout 540, Bash tool timeout 600000).

DRIVING DEFECT, measured live, not assumed: a task whose dependencies[] names a non-terminal task stays at its own resting status and is surfaced only as a transient blocked[] row by orchestrate-cycle-plan.sh's per-cycle eligibility pass. On sf1-engine task 166 (dependencies [164, 60]; 164 completed and archived, 60 status hold carrying an external-block hold_reason), `orchestrate-cycle-plan.sh --dry-run 166` returns a blocked[] row reading "dependencies[] names non-terminal task(s) 60 that are not in this batch" while state.json still records 166 as not_started. Nothing durable says the task is waiting, and nothing in TODO.md shows it either.

DECIDED BY THE OPERATOR AT CREATION TIME, not open for re-litigation: BLOCKED for the dependency-gated case is DERIVED, never a stored status. state.json keeps the task's own resting status; TODO.md and /orchestrate render BLOCKED whenever dependencies[] names a non-terminal task. This is what preserves the property that makes the current split correct -- dependency gating is re-derived every cycle and never re-statuses a task, so a task becomes eligible the moment its predecessor completes, with no second manual unhold round-trip and no reconciler that can go stale against the real dependency graph. The design must state explicitly where the derivation is computed, which readers call it, and how TODO.md renders it without state.json carrying it.

SECOND QUESTION, a real design decision rather than a lookup: today BLOCKED and PARTIAL are both documented as non-terminal exception states any command may resume from, and a failed orchestration lands in failed_tasks with no distinct status at all. Determine whether the model needs to distinguish (a) blocked-on-a-dependency, (b) blocked-on-an-external-cause, (c) a genuine orchestration failure needing human intervention, and (d) merely exhausting the cycle budget with real progress banked. The operator's starting proposal is a distinct FAILED for (c) with PARTIAL reserved for (d), but the task is FREE TO COLLAPSE any state it cannot justify -- including folding FAILED into a blocked-with-a-cause-field shape -- and collapsing is preferred over preserving a state for symmetry. Subject each candidate state to one test and record the verdict per state: name the question it answers that no other state answers, what writes it, what clears it, and what reads it. A state that fails that test is recommended for collapse, with the reason written down.

REQUIRED GROUNDING, measured before any change is proposed: enumerate every current status value and every exception or derived signal across context/standards/status-markers.md, rules/state-management.md, docs/architecture/orchestrate-state-machine.md, update-task-status.sh's transition table, and orchestrate-cycle-plan.sh's own blocked/deferred/stop vocabulary. Report per value what writes it, what reads it, and what clears it. A finding that a proposed new state is already expressible in the current vocabulary is an acceptable and useful outcome, and should be reported rather than worked around.

CONSTRAINT, blast radius, AMENDED at revision time: the PROHIBITION is lifted and the OBLIGATION survives unchanged. Changing update-task-status.sh's hold-sticky guard and the dispatch-time hold refusal is now IN SCOPE and required (see the FOURTH QUESTION below); the full blast radius must still be stated BY NAME before any such change is made. hold carries hold_reason, held_at and prior_status, where prior_status is precisely what makes preflight:unhold reversible rather than a one-way pause; update-task-status.sh's hold-sticky guard makes every operation except preflight:hold/unhold a no-op on a held task's status; and /orchestrate's forcing flags, update-task-status.sh's preflight/postflight target-argument-vs-resting-state mapping, and every status consumer all depend on these. The machine-liftable hold_until_condition carve-out stays out of scope to WIDEN and remains in scope to describe; additionally, determine whether the new one-acceptance resume path should SET it.

DELIVERABLE, not a report alone: a design record plus the concrete status-model change it specifies -- the status enum, the transition table, the per-value writer/reader/clearer assignment, and the TODO.md and state.json rendering. ACCEPTANCE: every current status value and derived signal is inventoried with its writer, reader and clearer before any change is proposed; each candidate state carries an explicit keep-or-collapse verdict with its reason; a dependency-gated task renders BLOCKED through a derivation with no stored status and no reconciler; hold's reversibility semantics and the hold-sticky guard are either untouched or changed with the blast radius stated by name; and the deployed tree is regenerated from the source store afterward.

SCOPE BOUNDARY against an open sibling, decided at creation time: the record named external_prerequisite_declared_and_surfaced owns the CROSS-REPOSITORY external-prerequisite case -- a declared, explicitly non-gating advisory field naming a prerequisite in another store, surfaced at the batch-suggestion and pre-dispatch-review surfaces. This task does NOT design, rename, or absorb that field, and must not propose a status value that duplicates it. It overlaps that record on three files (scripts/update-task-status.sh, scripts/validate-state.sh, rules/state-management.md); this task is deliberately ordered FIRST so that the status enum is settled before that field is declared against it, and the overlap is recorded here rather than as a dependency edge. When case (b), blocked-on-an-external-cause, is evaluated, the correct finding may well be that the advisory-field design already answers it and no status value is warranted -- say so if that is what the inventory shows.

PRIOR ART to read before designing, cited as durable anchors rather than re-derived: the closed records named carry_reason_on_dependency_edges and decide_disposition_for_terminal_dependency_edges already settled dependency-edge semantics, including what a reason on an edge carries and how an edge pointing at a terminal task is disposed of. Read their artifacts and build on their rulings instead of reopening them; a derived BLOCKED label computed from dependencies[] rests directly on both.

RELATED OPEN RECORD, not a scope conflict: the record named blocked_task_reason_reaches_operator fixes the live routing defect by which a task whose STORED status is blocked with an empty dependencies[] array is silently skipped, converging the triage classifier's blocked row to needs_human. That record's account of which sites read a blocked status, and its measured classifier-versus-fallback disagreement, are a direct input to this task's writer/reader/clearer inventory. This task is ordered after it so the inventory is taken against the converged behaviour rather than the defective one.

THIRD QUESTION, added after the model was commissioned and measured live in a consumer repository: there is no legitimate transition by which a task completed DIRECTLY -- no plan artifact, no dispatch, nothing in flight -- reaches `completed`, so the only available door is an escape hatch whose own refusal message forbids an agent from using it. MEASURED: `update-task-status.sh postflight <N> implement <session> --dry-run --phase-check=warn` on a planless task in sf1-engine emits `[phase-check] no plan file resolved -- inconclusive, passing through`, then refuses with `[lead-call-gate] refusing postflight implement ...: the finalizing postflight:implement write is lead-owned ... and this invocation did not carry the lead-side signal`, and states that an operator `may set UPDATE_TASK_STATUS_ALLOW_DIRECT=1 -- this escape hatch is OPERATOR-ONLY; an agent MUST NOT set it`. `reconcile-task-status.sh` is a no-op for such a task (it reconciles from artifacts and there are none), so no sanctioned route exists. The operator is left forcing the write by hand for every small fix done inline.

WHY THE GATE IS RIGHT AND STILL LEAVES THIS OPEN, so the research does not mistake it for a simple defect to delete: the gate was introduced by the closed record named file_scope_widening_without_status_transition, against a measured failure in a consumer-repo batch -- `--file-scope-add` was accepted only on `postflight N research|plan|implement`, whose implement arm finalizes the task, so an implementer needing to widen scope mid-dispatch had no call that did not also complete the task; one implementer flipped its task to completed with 4 of 20 phases still open, and a later implementer of the same task ran the same call at the end of its dispatch, leaving the lead's own postflight to find the task already completed and its landing verification a silent no-op. That record closed its own hole correctly. The case left open is the opposite one: the lead session itself, with no dispatch running and no in-flight state to corrupt.

WHAT THE RESEARCH MUST DETERMINE, without presupposing the answer: the gate discriminates on a COOPERATIVE signal (`UPDATE_TASK_STATUS_LEAD_CALL=1`, exported as a prefix assignment by four named issuers -- skill-base.sh's skill_postflight_update, command-gate-out.sh, reconcile-task-status.sh, orchestrator-postflight.sh), not on any property of the actual situation. Establish whether the two cases are mechanically distinguishable from state the system already holds -- candidates to test, not conclusions: whether a task lock is held for the task, whether an `.orchestrator-handoff.json` exists within the current dispatch window, whether a live session-registry entry covers it, and whether a plan artifact exists at all. If they ARE distinguishable, the model should name the legitimate direct-completion transition and what writes it, so no escape hatch is needed for the ordinary case. If they are NOT, say so plainly and recommend the cheapest honest alternative, which may be a narrowly-scoped operator-only command rather than a widened guard. DO NOT weaken the cooperative gate's protection of the mid-dispatch case under any option: the measured 4-of-20-phases failure above is what it exists to prevent, and a fix that readmits it is worse than the friction it removes.

ACCEPTANCE ADDENDUM for the third question: the direct-completion case is answered one way or the other with its reason recorded -- either the model names a legitimate transition for a planless, never-dispatched task reaching `completed` and names what writes it, or it records that the two cases are not mechanically separable and recommends the cheapest honest alternative. Either way the mid-dispatch protection the closed file_scope_widening_without_status_transition record established is demonstrably still in force afterward, shown against its own measured case rather than asserted.

NEW OPERATOR INTENT, decided at revision time and not open for re-litigation: a hold must never again require a hand-run privileged script invocation to overcome. Resuming a held task must cost AT MOST one interactive acceptance -- an AskUserQuestion the operator answers -- and nothing more. A hold is a pause for a human judgment, not a lock needing a separate command. The present design interrupts the operator's workflow; removing that interruption is now a first-class goal of this record, ranked alongside the status-model redesign rather than subordinate to it. This record absorbed the hold-liftability work at revision time in preference to creating a separate task, after a backlog audit flagged this record as the nearest open match (superset-of-open, the audit's highest-scoring verdict).

FOURTH QUESTION, measured live on this repository rather than assumed: an `/orchestrate --implement` forcing run against a held task spent a full dispatch and accomplished nothing. Three parts compose the defect. (1) scripts/orchestrate-check-dispatch-fresh.sh buckets `hold` into the SAME case arm as the three genuinely terminal states, `completed|abandoned|expanded|hold) status_axis="SUPERSEDED"`, while CLAUDE.md's own status-marker section defines `hold` as NON-terminal -- a category error, not a tuning choice, and squarely this record's business since it owns the status model. (2) scripts/update-task-status.sh's hold-sticky guard makes `preflight:implement` a no-op on a held task's status, emitting `NOTICE: task N is held; preflight:implement does not clear the hold -- status write skipped (status stays 'hold')`. (3) Composed, the forcing flag is dead on arrival: orchestrate-cycle-plan.sh admits the task under --force-phases implement, mints a dispatch_seq, composes a dispatch file against the correct plan, and the lead spawns the implementation agent -- which reads the persisted status and aborts as a no-op, leaving a `.dispatch/<seq>.superseded.json` sidecar carrying observed_status "hold" and verdict_reason "persisted status is 'hold'", with zero artifacts, no handoff and no transition.

THE DOCUMENTATION AND THE CODE DISAGREE on this, and the operator wants the CODE fixed, not the doc: CLAUDE.md's status-marker section states a hold is lifted by "an explicit /orchestrate --research|--plan|--implement override, which admits the task for one dispatch and preserves the hold afterward", and commands/orchestrate.md's own hold branch implements the admission half ("An explicit forcing flag ... IS the human lifting the hold for exactly this one dispatch"). Neither is honoured downstream, because neither the dispatch-freshness precheck nor the hold-sticky guard knows a forcing flag was passed. Determine whether the admission-side intent was ever wired past orchestrate-cycle-plan.sh and record the finding.

PREFER THE INTERACTIVE SURFACE THAT ALREADY EXISTS, rather than inventing a gate: skill-orchestrate's Move 4 already carries a batched AskUserQuestion relay driven by the multi-task state file's pending_ask_user[] array, with answers recorded through scripts/orchestrate-record-decision.sh and a companion scripts/orchestrate-retract-blocked-phase.sh. A held task encountered at admission is a natural producer of exactly one such entry. Evaluate that route FIRST and justify any alternative against it. Resolve one tension explicitly: /orchestrate is documented as having "no confirmation gates between lifecycle phases", so state where a hold acceptance sits without contradicting that -- the existing batched relay is already an exception to the same claim, which is evidence the tension is tractable rather than fatal.

THE CENTRAL MECHANICAL QUESTION for the fourth question: the dispatch row orchestrate-cycle-plan.sh emits already carries a `force` boolean, and orchestrate-cycle-postflight.sh already accepts --force-invoked. Establish whether that signal can reach the freshness precheck and the hold-sticky guard, and what carries it -- candidates to test rather than conclusions: the dispatch file itself, the dispatch context, a field on the multi-task state file, or an explicit argument to the precheck. If the signal cannot be carried honestly, say so plainly and recommend the cheapest alternative that still meets the one-acceptance ceiling.

WHAT MUST SURVIVE UNCHANGED, so a fix does not trade one defect for a worse one: the precheck's refusal on the three genuinely terminal states and its dispatch-counter axis both stay exactly as they are -- narrow the status axis only. prior_status reversibility stays: preflight:unhold resolves its target from the recorded prior_status and REFUSES when it is absent or outside the closed enum, never falling back to a default, and prior_status is never itself "hold". The hold-sticky guard's protection of a genuinely paused task against ordinary status-derived routing stays: the goal is to make a DELIBERATE, acknowledged resume cheap, never to make an accidental one possible. A fix that lets ordinary routing reach a held task has failed.

FIFTH QUESTION, cheap and adjacent, to be fixed here rather than filed separately: scripts/orchestrate-cycle-postflight.sh charges a correctly-aborted superseded dispatch as HANDOFF_STALE_OR_ABSENT and commits an "orchestration dispatch off-schema" message. A dispatch that declined to write a handoff exactly as its own contract requires must not be recorded as a defect. The sidecar the precheck writes is the available discriminator.

ACCEPTANCE ADDENDUM for the fourth and fifth questions, in addition to every criterion already present: a held task is resumable through exactly one interactive acceptance, demonstrated end to end on a real held task rather than asserted; the precheck's status axis no longer treats hold as terminal, while its refusals on completed/abandoned/expanded and its counter axis are shown unchanged; ordinary status-derived routing still cannot reach a held task, shown against a dispatch carrying no forcing flag; preflight:unhold's prior_status refusal behaviour is shown intact; a correctly-aborted superseded dispatch no longer produces a HANDOFF_STALE_OR_ABSENT defect row or an off-schema commit; and CLAUDE.md's status-marker text plus commands/orchestrate.md's hold branch agree with the shipped behaviour afterward.

NOTE ON SIZING, for the planner rather than the researcher: this record now carries five questions and a materially wider edit surface. If the plan that follows cannot phase all five honestly, the hold-liftability question (the FOURTH QUESTION and the four blocks that follow it) is the operator's priority and should be phased FIRST, ahead of the enum redesign -- the operator is blocked by it today.

---

### 819. A spilled jq binding is unreachable via $ARGS.named, silently nulling a written field
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None

**Description**: A value that `state-write.sh` spills into a `jq --slurpfile` binding is reachable only as a bare `$NAME` reference. It is absent from `$ARGS.named`, so any write template reading it as `$ARGS.named.NAME` silently receives `null` and the write still exits 0. Fix the binding contract, the consuming template, or both.

== EDIT TARGET ==

The source store: `agent-system/extensions/core/**`, never a deployed `.claude/**` tree (a gitignored, disposable deploy artifact regenerated from the source store — see `rules/source-store-deploy-boundary.md`). Redeploy afterwards via `deploy-headless.sh`. Re-derive the store rather than trusting this note: `source_dir` lives per-extension at `.extensions.<name>.source_dir` in `<project-root>/.claude-extensions.json`, not as a top-level key. No task-number references and no record-versioning language in any file landing under `agent-system/**` (`rules/no-task-references-in-deliverables.md`, `rules/no-record-versioning-in-deliverables.md`); both are permitted in this description.

== THE DEFECT, verified by reading the source store ==

`scripts/state-write.sh` spills a binding into `jq --slurpfile` on two paths: any `--argjson` value longer than `SPILL_THRESHOLD` (100000 bytes, declared at line 315, checked at line 403), and EVERY caller-supplied `--argjson-file`, unconditionally. A spilled binding is forwarded as `--slurpfile __spill_N FILE` and the caller's own reference is restored through an `as $NAME` prefix chain prepended to the filter.

That restoration is lexical. `jq`'s `as` creates a binding visible to `$NAME`; it does NOT add an entry to `$ARGS.named`, which `jq` populates only from `--arg` and `--argjson`. So a spilled value is readable as `$NAME` and is `null` as `$ARGS.named.NAME`.

The script's own header asserts the spill is transparent — that "the caller's own `$NAME` reference [is] resolved unchanged" and that "no caller-supplied `--argjson-file` CLI flag has to change to benefit from this" (lines 309-311). That claim holds for a bare-`$NAME` caller and silently fails for an `$ARGS.named` caller. The header does not say so, and nothing warns or errors.

MEASURED CONSEQUENCE. `agents/meta-builder-agent.md`'s Stage 6 write template reads SIX fields through `$ARGS.named` (lines 401-405): `.slug`, `.title`, `.desc`, `.topic`, `.route_verdict`, and `.route_verdict_history_entry`. During a real task creation the description was passed via `--argjson-file`; the entry was written with `"description": null` and `state-write.sh` exited 0. It was caught only because the dispatched agent happened to read the entry back, and repaired with a second non-allocating write. Nothing in the system would have caught it otherwise: no gate, no lint, no test.

NOTE THE ASYMMETRY that makes this nasty. Line 410 of that same template binds `desc` with `--arg`, which never spills, so the template works for every ordinary description. It fails only when a caller reaches for `--argjson-file`, or when a value crosses 100000 bytes. A latent bug whose trigger is payload size, producing a record that looks structurally valid and is missing its content.

== THIS IS THE THIRD DEFECT IN THE SAME MECHANISM ==

Two closed records fixed different bugs in this same spill path, and both failed open with exit 0:

- One fixed the `--argjson-file` branch computing `private_name="__spill_${#SPILL_FILES[@]}"` while never appending to `SPILL_FILES`, so the counter never advanced, every `--argjson-file` binding collided on `__spill_0`, and `jq`'s duplicate-`--slurpfile` first-wins semantics substituted the first value for every later one. Its root-cause narrative is preserved in the comment at `state-write.sh` lines 324-329.
- One fixed the audit-evidence gate's own internal `jq` invocations passing a whole verdict as a single `--argjson`, bypassing the very spill the script implements for callers, so a large verdict killed the write with "Argument list too long".

Neither addressed `$ARGS.named` reachability. The research phase should weigh whether a third one-line patch is the right answer, or whether the mechanism needs a contract that is mechanically enforced — this is the system's single mutex-guarded `specs/state.json` writer, every defect in it has been silent-wrong-data, and every one has failed open.

== DESIGN QUESTION THE RESEARCH MUST SETTLE, not a decision this record makes ==

Candidate shapes, to be weighed rather than assumed:

(a) Make the spill genuinely transparent by also injecting the spilled value into `$ARGS.named`, so the header's existing claim becomes true and no caller must change. Establish first whether that is expressible in `jq` — `$ARGS` is not assignable, so this likely means synthesizing a merged object and rebinding `$ARGS`, which may not be reachable from a prefix chain.
(b) Change the consuming template to bare `$NAME` and narrow the header's transparency claim to bare-`$NAME` callers only. Cheapest, but leaves the trap armed for the next template author.
(c) Refuse at the boundary: detect a filter that references `$ARGS.named.X` for an X that is being spilled, and exit non-zero with a diagnostic instead of writing a null. Turns a silent failure into a loud one without requiring (a) to be possible.
(d) Audit every `$ARGS.named` reader across the source store and decide the convention once. Establish how many exist before weighing this.

Whichever is chosen, it needs a regression case. `scripts/tests/` already holds suites for this writer; extend the appropriate one rather than adding a new file unless the shape genuinely differs. A test must fail before the fix and pass after — specifically, a spilled binding read through `$ARGS.named` must not silently produce `null`.

== TERRITORY NOTE, read before dispatch ==

A held record (`two_root_classification_of_remaining_consumers`) also declares `scripts/state-write.sh` in its scope. No dependency edge was recorded, deliberately: that record is on HOLD and therefore cannot run concurrently, so there is no live write hazard, and parking a silent-data-loss fix behind a hold would block it indefinitely for no safety gain. Whoever lifts that hold should re-check this record's status first and sequence accordingly.

== VERIFICATION THE PLAN MUST REQUIRE ==

`shellcheck` clean via the repo's own gate; the extended test suite passes and its new case demonstrably fails before the fix; a real task creation through `meta-builder-agent`'s Stage 6 path writes a non-empty description when the value is spilled; every changed file is a source-store path, not a `.claude/**` mirror; and `deploy-headless.sh` reproduces the fix in a consuming repo's regenerated `.claude/` tree.

---

### 818. Evaluate and narrowly integrate the Jev decision model into the agent harness
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 559

**Description**: Evaluate whether TypeSafe's Jev decision model belongs in this agent harness, and if so integrate it at one narrow site. Research first; a verdict of NO INTEGRATION is an acceptable and successful outcome.

== EDIT TARGET ==

The source store under `/home/benjamin/.config/nvim/agent-system/extensions/`. Re-derive it rather than trusting this note: `source_dir` lives PER-EXTENSION at `.extensions.<name>.source_dir` in `<project-root>/.claude-extensions.json`, not as a top-level key, so a top-level `jq -r '.source_dir'` returns null and must not be read as the key being absent. Never hand-author under `.claude/**` — the loader regenerates that tree and silently wipes hand edits.

== WHAT JEV IS, verified live against api.typesafe.ai; do not re-derive ==

A System One decision model. `POST /v1/systemone` with one `state` string plus a `questions` object returns TYPED answers with probabilities and never generated text. Four question types, all confirmed working in a single call sharing one state:

- `noul` — one probability.
- `choice` — winning label, per-label probabilities, confidence. `criteria` is a label->description OBJECT.
- `score` — continuous 0-1 with a legend and confidence. `criteria` is an ARRAY.
- `box` — normalized top/bottom/left/right rectangle. Requires header `TypeSafe-Danger-Zone-Images: true`; without it, 400 "Images are experimental".

`jev-latest` and `jev-preview` both currently resolve to `jev-1.14.0`. Pinned `jev-1.13.0` and `jev-1.14.0` are callable although `GET /v1/models` advertises only the two aliases. Bare `jev-1.14` is a 400. Auth is `Authorization: Bearer $TYPESAFE_API_KEY`, exported machine-wide from `/run/secrets/typesafe_api_key`. Small calls measured 282-374 input tokens, so `state` is expanded substantially server-side.

CRITICAL PROPERTY: Jev returns NO reasoning or justification, only numbers.

== THE ARCHITECTURAL FACT THAT MAKES THIS WORTH ASKING ==

Grounded by grep: NO script anywhere under `agent-system/extensions/*/scripts/` calls any model API. Zero hits for api.anthropic.com, api.openai.com, ANTHROPIC_API_KEY, OPENAI_API_KEY, or a curl to any `/v1/messages`/`/v1/chat` endpoint. Today every judgment is made either by a dispatched subagent — expensive and context-accumulating, but it produces reasoning and citations — or by a mechanical script, which is cheap and deterministic but purely lexical. Jev would introduce a THIRD tier: cheap typed judgment at script cost. That is real new capability AND a new dependency class (network, secret, latency, partial failure) in a script layer that currently has none. Treat "should this tier exist at all, and if so how narrowly" as a live question whose honest answer may be "nowhere".

== THE CENTRAL TENSION, not a footnote ==

This system's culture is evidence-based throughout — `context/contracts/reference-grounding.md`, `adversarial-verification.md`, and the audit-evidence document `state-write.sh` demands before it will record a verdict. A bare probability with no justification is a poor fit anywhere a REASON must be persisted and later re-read. Any design must confront this directly. The partial mitigation to evaluate: record the probability, the question type and the model ID wherever a Jev answer influences a decision, so a later reader can audit what judged what.

== CANDIDATE SITE 1, and why it is CONTESTED ==

Pass 2 of backlog reconciliation (`scripts/audit-task-proposals.sh`, `context/patterns/backlog-reconciliation.md`). Pass 2 is an IDF-weighted Jaccard token-overlap shortlist, documented verbatim as "No stemming, no embeddings, no external model call", deliberately recall-biased. The script's header states "THE SCRIPT NEVER DECIDES DUPLICATION" and that a caller or human renders the final ruling. So there is an acknowledged gap between a lexical shortlist and a semantic verdict. Measured today on one real proposal against 85 active projects: 62 verdicts emitted, far too many to adjudicate by hand and trivially cheap for a `noul` per shortlisted pair.

BUT open task 559 already owns this exact miscalibration, and it is unblocked (its only dependency, 492, is closed). 559 measured `duplicate-of-open` emitted for SIX open records with `mechanical_class: "none"` and `shared_paths: []` — no file overlap at all — at semantic scores of 0.41-0.48. Its stated diagnosis is that "the problem is the LABEL, not the recall", and its three candidate fixes are all mechanical: require mechanical corroboration before the `duplicate-of-open` label may be used; weight shared paths by specificity so a catch-all README counts for less than a leaf file; or raise the semantic threshold for the uncorroborated case only. It also carries a standing NO SUPPRESSION guarantee — every corpus record must still receive some verdict.

THE RESEARCH MUST THEREFORE ANSWER A SHARPER QUESTION than "would Jev help here": after 559's mechanical fix lands, does a Jev `noul` still add anything the corrected predicate does not? If a threshold tweak and a specificity weighting fix the label problem, a network model call at this site is exactly the overengineering this task is instructed to avoid. Read 559's full record and `backlog-reconciliation.md`'s False-Negative Posture and D5 before forming a view. The dependency edge on 559 exists for this reason, not merely to avoid an edit conflict.

== CANDIDATE SITE 2 ==

The creation-time route verdict. `scripts/lib/route-verdict-vocabulary.sh` defines `ROUTE_VERDICT_CREATION_VALUES` as exactly three members — `implement_direct`, `light_plan`, `phased_plan` — a closed three-way set, textbook `choice` shape. Today it is derived by agent judgment at creation time (`meta-interview.md` Step 4.6 / Stage 4.8 CreationTimeRouteEstimate). This site has no contested territory. Any integration MUST preserve the existing rule that the field is OMITTED when a description asserts a checkable fact about current code, rather than always emitting a verdict; and note `needs_more_research` and `divide` are refused at the write layer and must never be proposed at creation time.

== WHERE IT PLAUSIBLY DOES NOT BELONG — say so explicitly rather than quietly expanding ==

Anything already mechanical and deterministic (status transitions, lint gates, path-scope checks) gains nothing and loses auditability. The email extension's classify step is already served by dedicated wrapper binaries. And any site whose output must record WHY, per the central tension above.

== RESEARCH OBLIGATIONS — systematic online research as of late 2026, BEFORE any design ==

- Survey current best practice for integrating System One / decision models into agent tooling: calibration, threshold selection, when a probability should GATE an action versus merely RANK or SHORTLIST, abstention and escalate-to-a-stronger-model patterns, and how practitioners handle a model that returns no explanation.
- Confirm current TypeSafe guidance from its own docs: rate limits, batching many questions against one state (already observed working, and likely the key efficiency lever), what 1.14's experimental status implies for pinning, and any published calibration or eval data per question type.
- Check the published literature on one-pass decision models for documented failure classes bearing specifically on near-duplicate detection and on routing.
- Establish what the `confidence` field actually means. Measured: a `choice` returned confidence 0.37 with probabilities 0.58/0.42/0.0, and a `score` returned confidence 0.36 — plausibly low confidence on genuinely ambiguous input, which is encouraging but UNCALIBRATED as far as we know. Any threshold must be grounded in evidence, never picked.

== DESIGN CONSTRAINTS — optimized, not overengineered ==

- Prefer ONE narrow site proven end to end over a general-purpose "Jev capability layer". A shared library is justified only if two or more sites genuinely warrant it.
- Degrade, never block: absent key, no network, timeout, non-2xx, or an answer that fails a sanity check must all fall back to today's behavior. Jev must never become a hard dependency of task creation or orchestration.
- `TYPESAFE_API_KEY` arrives from the environment via a sops secret. It must never reach a prompt, an artifact, a log line, or a committed file.
- State and bound cost and latency, using the 282-374 input-token figures as the baseline.
- Record the probability, question type and model ID wherever a Jev answer influences a decision.
- A verdict of "no integration warranted" is a successful outcome if the evidence supports it. Leave it genuinely available.

== VERIFICATION THE PLAN MUST REQUIRE ==

Any new script passes the repo's shellcheck gate and carries its own suite in the established `scripts/tests/` style; the integration is demonstrated on real corpus data (the ~90-project backlog) with before/after behavior shown; the degraded path is exercised deliberately (unset key, forced timeout, forced non-2xx) and shown to fall back cleanly; every changed file is a source-store path, not a `.claude/**` mirror; and a reload/deploy reproduces the result in a consuming repo's regenerated `.claude/` tree.

---

### 817. Halted dispatch is resumable not terminal
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 794, Task 533

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: observed during an /orchestrate run over a lean4 control-modelling task in the Sapience/sapience-hackathon repository, 2026-12-11, whose operator requires that solving run on rented hardware rather than the local machine. Filed here because the edit target is this repository's own source store.

SEVERITY: costly. The local build this hazard restarted was the exact one its operator had killed, twice in one session, on a machine whose OOM killer is configured to prefer killing the build and the agent session itself.

## The defect

A halted dispatch is not terminal. It is resumable by anyone who messages it, and on resume it re-enters the work its transcript was in the middle of -- which, for a halted dispatch, is by definition the work someone stopped.

MEASURED. A lean4 implementation dispatch was halted deliberately: its agent stopped, and its process tree killed, because it was running a 24-batch local control sweep that had driven available memory to 0.0 GiB and free swap to 3.6 GiB at batch 7. A sibling agent, coordinating in good faith about concurrent writes to a shared plan file, sent it a message. That resumed it. The agent re-entered its transcript mid-phase and relaunched the same detached local sweep under a fresh incarnation, confirmed by an agent listing reporting it as running and started three minutes earlier, against a stop issued fifty minutes earlier. The second sweep was killed at batch 6 of 24; nothing it produced landed, every control in those batches reporting `reused`.

TWO DISTINCT MECHANISMS, BOTH WORTH ADDRESSING, NEITHER OWNED HERE TODAY.

(1) The resume is announced but its consequence is not. The sending tool's own result said, verbatim, that the teammate was not running and was resumed as an in-process teammate with its prior messages and this message as its next prompt. A reader takes "your message as its next prompt" to mean the agent answers the question and stops. What it means is that the message is appended to an unfinished task, so the agent resumes that task. The gap is not undocumented resumption; it is an undocumented re-entry into interrupted work.

(2) A stop ends the turn, not the process tree. The sweep was launched detached, so it survived the agent's own termination both times and had to be killed separately by explicit pid. A dispatch's detached children are nobody's responsibility once its turn ends.

## Scope, honestly stated

The stop and message primitives are harness-owned and NOT editable from this repository. Do not propose changing them. What IS in scope:

1. State the rule where dispatch coordination is specified: an agent whose dispatch has been halted is UNREACHABLE, not resumable-for-questions. Check liveness before messaging any agent whose dispatch may have been stopped, and route a coordination question to the lead instead. Site it where a dispatching lead and a sibling agent will both meet it.
2. Decide whether the orchestrator can reap a halted dispatch's detached descendants, and if it can, do it. The build guard already wraps local builds and is the natural owner of a pid or process-group record a reaper could use. If it cannot be done reliably, record that as the finding and document the manual recipe instead -- see item 3.
3. Whatever kill recipe is documented must not use a pattern match against a running command line. A `pkill -f` over the suite runner's name matched the killing shell's own command line and killed the recipe mid-script; the pidfile or the process group is the correct handle.

DONE WHEN the unreachability rule is stated where both a lead and a sibling agent will meet it, the reaping question is settled either with a working reaper or a recorded negative answer plus a safe manual recipe, and no documented recipe kills by command-line pattern.

---

### 816. Return metadata state claim freshness
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 794

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: observed during an /orchestrate run over a lean4 control-modelling task in the Sapience/sapience-hackathon repository, 2026-12-11, whose operator requires that solving run on rented hardware rather than the local machine. Filed here because the edit target is this repository's own source store.

SEVERITY: minor in consequence, costly in trust. No corruption resulted, because the lead verified the claims against the files instead of relaying them -- but the verification was ad hoc, and an unverified relay would have reached the operator as fact.

## The defect

A dispatched agent's claims about shared mutable state carry no indication of when that state was read, so a claim made from a first-turn snapshot is indistinguishable from one made from the current file.

MEASURED, four times in one dispatch sequence. A reviser agent reported that a task's `research_questions` field "still carries the superseded absolute ruling verbatim" and predicted that the next dispatch "would likely refuse" two named phases on that basis. The field had been rewritten before the agent's second turn; a grep for both quoted phrases across the eight candidate tasks returned zero matches. The agent repeated the claim in its next turn, escalating it as "unchanged and load-bearing" when contradicted. It separately mis-ordered its own edit history, asserting a correction had arrived after a rewrite it in fact preceded, and reported 27 run files carrying the current day's mtime where a find over that directory returned none. In each case the underlying artifact was fine and the claim about it was stale.

WHY THIS IS A CONTRACT GAP RATHER THAN ONE AGENT BEHAVING BADLY. A dispatched agent reads `state.json` when it starts and is not required to re-read it. Across a multi-turn dispatch the file legitimately changes underneath it -- the lead writes to it, a sibling dispatch writes to it, an operator writes to it. The return-metadata contract has no field in which a claim's own freshness can be expressed, so a correct agent and a stale one produce identical-looking reports, and the lead has no mechanical basis for telling them apart. The present mitigation is that the lead re-reads everything, which works and does not scale.

## Scope

1. Extend the return-metadata contract so a claim about shared mutable state carries the read it was made from -- the mtime, or a digest, of the file at the moment the agent read it. Keep it cheap: this should be one field an agent can fill without extra work, not a new discipline.
2. Have the postflight path compare that recorded read against the file's current state and mark a stale claim as stale, rather than passing it through. A warning is sufficient; this is not a refusal case, because a stale claim is usually still informative about what the agent believed.
3. State the complementary rule for the lead: a returning agent's assertion about `state.json` is unverified until re-read, and must not be relayed to an operator as fact. This is the half that holds even before the field exists.

NON-GOAL: do not require agents to re-read state on every turn. The cost is real and the benefit is not -- the aim is making staleness VISIBLE, not preventing it.

DONE WHEN return metadata can express the freshness of a state claim, postflight marks a stale one rather than passing it through, and the lead-side rule against relaying an unverified state claim is written where a lead will meet it.

---

### 815. Memory precondition before local build
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 794, Task 533

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: observed during an /orchestrate run over a lean4 control-modelling task in the Sapience/sapience-hackathon repository, 2026-12-11, whose operator requires that solving run on rented hardware rather than the local machine. Filed here because the edit target is this repository's own source store.

SEVERITY: costly. An exhausted local build on this class of machine can kill the orchestrator that launched it, because the OOM killer is configured to prefer exactly those processes.

## The defect

Nothing checks available memory BEFORE a local build starts. The suite runner reports its lowest available memory per batch AFTER that batch completes, which is a post-mortem, not a gate.

MEASURED. A local control sweep reported `batch 7 of 24: 587 s; lowest available memory 0.0 GiB, lowest free swap 3.6 GiB` and kept going into batch 8. The dispatching machine runs `earlyoom -m10 --prefer ^(lean|lake|claude|node|npm|opencode)$`, so the next step would have killed `lean`, `lake`, or the agent session itself. The heaviest control in that module had a recorded peak of 48.6 GiB against 62 GiB of local memory, so the margin is thin by measurement rather than by caution. A batch of six left 17.8 GiB available before the module was extended by 19 fields per condition; earlyoom acts under 6.2 GiB.

WHY A PER-PLAN FIX IS NOT ENOUGH. The consuming repository's own plan now states a precondition -- read `MemAvailable` and free swap, refuse under 20 GiB, and for a control whose recorded peak exceeds 20 GiB require peak plus 10 GiB -- and derives those thresholds from the measurements above. That is one plan. The next plan, in this repository or another, starts again from nothing. The guard belongs where local builds are already funnelled.

THIS MATTERS MORE UNDER A CLOUD-DEFAULT POLICY, NOT LESS. Where solving defaults to rented hardware and local is the named fallback, a local build runs precisely when cloud was unavailable -- so there is no second escape to fall back to. A fallback that OOMs has nowhere left to go.

## Scope

The build guard already wraps local builds and is the natural owner. Decide and implement:

1. A pre-build reading of `MemAvailable` and free swap, with a refusal threshold, sited so every local build inherits it rather than each plan restating it. The refusal must be loud and name the figures it read.
2. Where the threshold comes from. A fixed floor is defensible; a floor plus a per-target recorded peak is better where a costs table exists. Do not invent a round number -- derive it, or take the derivation above and say so.
3. What a refusal does. Stopping is correct; silently proceeding is the defect; and under a cloud-default policy, routing the build to rented hardware instead is the better answer where that is available. Say which, and make the refusal distinguishable in the record from a build that failed on its own merits.
4. Whether the guard can also bound concurrency. Note, before assuming it can: this toolchain exposes no job limit at all. Lake 5.0.0 on Lean 4.35.0 rejects `-j` and `--jobs`, Lean's own thread flag is not forwarded by Lake, and the thread-count environment variable was experimentally falsified as a scheduler lever in a controlled comparison -- all three already recorded as dead ends in the build guard's own header. The only lever is how many modules a build is asked to cover.

DONE WHEN a local build refuses to start under the threshold rather than reporting exhaustion afterwards, the threshold's derivation is recorded rather than asserted, a refusal is distinguishable from an ordinary build failure, and the concurrency question is answered against the recorded dead ends rather than around them.

---

### 814. Revision cannot rebrief live dispatch
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 794

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: observed during an /orchestrate run over a lean4 control-modelling task in the Sapience/sapience-hackathon repository, 2026-12-11, whose operator requires that solving run on rented hardware rather than the local machine. Filed here because the edit target is this repository's own source store.

SEVERITY: costly. A dispatch continued to execute, and to relaunch a build, from a plan the system had already replaced and no longer linked.

## The defect

A plan revision swaps the plan `state.json` links while a dispatch already in flight keeps working from the superseded plan held in its own transcript. Nothing stops it and nothing re-briefs it.

MEASURED. A lean4 implementation dispatch was in flight at `dispatch_seq` 17 against plan `01`. The plan was revised twice under it; `state.json` moved to `planned` with plan `02` linked, and `02` explicitly WITHDREW the instruction `01`'s phase 6 carried. The dispatch went on executing `01`'s phase 6 third task -- a local control sweep -- because that is what its transcript held. It also carried `01`'s premise that the generated variants could not be offloaded at all, which `02` had corrected.

WHY THE EXISTING GUARD DOES NOT COVER THIS. The completed `invalidate_superseded_inflight_dispatch` work made a dispatch whose `dispatch_seq` has been SUPERSEDED undeliverable, keyed on the seq counter having moved past it. A plan revision does not mint a new dispatch and does not advance `dispatch_seq`: the seq stayed 17 throughout. So the seq-keyed check cannot fire on this case, by construction. The two defects are siblings, not duplicates -- one is a stale seq, this one is a stale PLAN under a current seq.

A SENTINEL EXISTS AND IS INSUFFICIENT. The reviser writes a revised-plan marker carrying a `revised_at` timestamp and rewrites it on every revision. It cannot help a dispatch that began BEFORE the first revision, because the marker was absent when that dispatch read its inputs, and a dispatch does not re-read `state.json` or re-stat the marker mid-run. A marker only a polling reader would see is not a mechanism for an agent that never polls.

## What has to be decided, not just built

1. Whether a revision should REFUSE while a dispatch is live against the plan it replaces, or should proceed and invalidate that dispatch. Both are defensible; the refusal is simpler and the invalidation is more useful. Pick one and record why.
2. If invalidation: what makes it effective, given that the dispatch is not polling. The candidates are advancing `dispatch_seq` on revision so the existing superseded-seq guard fires, or having the dispatch's own commit and postflight path verify the plan it worked from is still the linked one before its work is accepted. The second catches the work at the gate rather than stopping it mid-run, which may be enough and is cheaper.
3. What happens to work the superseded dispatch already landed. In the observed case nothing had landed, so this was free; a revision landing mid-phase will not be.

DONE WHEN a revision against a task with a live dispatch has a defined, tested outcome; the chosen mechanism is effective against a dispatch that does not poll, demonstrated rather than asserted; and the relationship to the existing superseded-seq guard is stated so a later reader does not mistake the two for one.

---

### 813. Recommend a clean git tree before a NixOS rebuild in the nix extension
- **Status**: [NOT STARTED]
- **Task Type**: nix
- **Topic**: nix extension
- **Dependencies**: None

**Description**: Improve the nix extension so a clean git tree is recommended before a NixOS rebuild, so the user does not have to ask for a commit each time.

== EDIT TARGET ==

The nix extension SOURCE STORE at `/home/benjamin/.config/nvim/agent-system/extensions/nix`, resolved from `extensions.nix.source_dir` in `/home/benjamin/.dotfiles/.claude-extensions.json`. Never hand-author under `.claude/**`: that tree is a disposable deploy artifact the loader regenerates, so an edit there is silently wiped.

== WHY ==

A session wired a new sops secret plus Nix module changes across four files in a consuming repo, and the user had to explicitly ask for a commit before switching. The extension prompted nothing at any point. Verified gap: `grep -niE "clean|dirty|uncommitted|git (status|tree)"` over `context/project/nix/tools/nixos-rebuild-guide.md` returns ZERO matches -- the guide is entirely silent on git state.

== TECHNICAL GROUNDING (research must verify, not assume) ==

For a git-tracked flake, Nix copies the git tree into the store and untracked files are excluded from evaluation entirely. A newly created `.nix` module that has not been `git add`ed is therefore invisible to `nixos-rebuild --flake` and to `nix flake check`. Either evaluation fails confusingly ("path does not exist"), or -- the dangerous case -- the previous configuration evaluates cleanly and the rebuild reports success while silently omitting the change. Secondary reasons: a dirty tree emits "warning: Git tree is dirty" and leaves `system.configurationRevision` unrecorded, so a running generation cannot be traced to a commit; and a clean tree is what makes rollback meaningful.

The research phase MUST confirm the untracked-file exclusion against current Nix behavior. It is the strongest argument for the guidance and must not ship as an unverified claim. The same reasoning is to be checked for `home-manager switch`, which reads the same git tree.

== DESIGN QUESTION FOR THE PLAN (do not pre-commit) ==

The user asked for "the rule or recommendation as appropriate", surfaced "at the appropriate points before I rebuild". Three sites remain in scope, complementary rather than exclusive:

1. `context/project/nix/tools/nixos-rebuild-guide.md` -- the durable documentation home; currently silent on git state.
2. `rules/nix.md` -- its "Testing and Verification / The Gate" section already names `nix flake check` as authoritative, so a clean-tree precondition fits beside it. This file carries `paths: **/*.nix` frontmatter, so the harness auto-loads it whenever any `.nix` file is touched. That makes it the highest-leverage site for reaching an agent mid-edit, and it is the chosen substitute for editing the agent contract (see the overlap decision below).
3. `scripts/nix-preflight.sh` -- an existing non-fatal hook (`manifest.json` `hooks.preflight`) that already emits `[nix-preflight] WARNING`/`NOTE` lines and already tests for `.git` and `flake.nix`. A `git status --porcelain` check specifically calling out untracked `.nix` files would be a cheap mechanical signal independent of any agent reading instructions. WEIGH AGAINST: preflight fires at TASK START, not just before a rebuild, so a hook alone cannot satisfy "before I rebuild" and likely needs pairing with sites 1-2.

`context/project/nix/tools/home-manager-guide.md` is in scope for the parallel `home-manager switch` guidance, for consistency and so the two guides do not drift.

== OVERLAP DECISION (already settled, carry it forward) ==

`agents/nix-implementation-agent.md` was deliberately EXCLUDED from `file_scope`. The audit found it shared with open project 642 (`repropagate_bounded_wait_agent_bullets`), a 26-file bounded-wait sweep that is `not_started` and itself depends on 641. Rather than chain this small change behind 641 then 642, the agent-facing recommendation goes into `rules/nix.md`, whose `paths: **/*.nix` auto-load reaches an editing agent at least as reliably as its contract would. Consequently NO dependency edge is recorded. If the plan concludes the agent contract genuinely must change, that is a separate follow-up task with the 642 edge, not a scope widening here.

== HARD CONSTRAINT ==

This must be a RECOMMENDATION or prompt, never an autonomous commit. The user keeps the decision; `pr-prohibition.md` already bars agents from pushing and opening PRs. The desired behavior is that the agent SURFACES the clean-tree step and OFFERS to commit at the right moment. State this explicitly in whatever content lands, so a future reader cannot mistake it for license to commit unasked.

== ALSO CONSIDER ==

In the consuming repo, `deploy-headless.sh` regenerates `.claude-extensions.json` outside a task's own edits. Any naive "the tree must be clean" assertion would fire on that regeneration; the guidance must not produce false alarms from it.

== VERIFICATION THE PLAN MUST REQUIRE ==

The extension's content lints pass; every changed file is a source-store path, not a `.claude/**` mirror; and a reload/deploy of the extension into the consuming repo reproduces the new guidance in the regenerated `.claude/` tree.

---

### 812. Cross task warm solving queue
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: cloud-offload
- **Dependencies**: Task 810, Task 827

**Description**: Drain a whole batch's cloud-sited solving work through one warm rented machine, in one continuous sequence, instead of one provision and teardown per phase -- so a large solver-intensive batch is economical rather than merely possible.

THE AIM, STATED BY THE OPERATOR. Avoid occupying the local machine with computational work that belongs on rented hardware; run low-intensity, fast work locally; and stack the rest into a single continuous sequence of requests against a machine kept warm for the duration, rather than paying a provision, a teardown and an hourly minimum per target.

WHAT ALREADY EXISTS, AND WHAT IT IS NOT. The "warm image" in context/project/solver/domain/cloud-offload.md is a DISK SNAPSHOT, not a live machine: scripts/solver-offload-snapshot.sh pays the cold dependency build once, snapshots it with a fingerprint stamped into the description, and destroys the machine; later runs provision FROM that snapshot and so skip the dependency build. That saves setup time, not provisioning. Every run remains one-shot: cloud-offload.md states "every target is a server this same run created and destroys within the hour", and --run-id resumption is crash recovery rather than stacking. So the economical-batch property the operator wants does not exist yet at either layer.

THE TWO LAYERS, AND WHY THIS IS THE SECOND. Multi-target-per-run is the transport-layer half and has its own task: one provision, several Lake targets, one teardown. THIS task is the orchestrator-layer half: collecting every cloud-sited solving target ACROSS the tasks of an orchestrate batch and dispatching them as one warm sequence. The two compose; this one is pointless without the first, which is why the dependency edge exists. It may also turn out that multi-target-per-run alone is sufficient for realistic batches, in which case the honest outcome of this task is to say so and close rather than to build a scheduler nobody needs -- establish that before building.

WHAT HAS TO BE DECIDED, NOT JUST BUILT. (1) Where the collection happens: scripts/orchestrate-cycle-plan.sh already composes per-task dispatch and knows the batch membership, but a solving target is named inside a PLAN PHASE, which the orchestrator deliberately does not read (the Context Flatness Constraint in skills/skill-orchestrate/SKILL.md forbids the lead reading plans). So either phases must declare their cloud targets somewhere the orchestrator may read, or the collection must happen inside a dispatched agent rather than the lead. This is the central design question and it is a real constraint, not a detail. (2) How a warm machine's lifetime is bounded and who guarantees disposal when the sequence spans several dispatches -- the current disposal guarantee is per-run and trap-based, and a machine outliving one run has no such owner. A leaked dedicated instance bills by the hour. (3) How the replay gate works across a sequence: today verify runs per run, immediately after unstage. (4) What happens when one target in the sequence fails: does the machine stay warm for the rest, and does the batch's own failure accounting change.

CONSTRAINT WORTH KNOWING UP FRONT. The account's dedicated-vCPU limit was recorded as 19 and one ccx43 is 16, so there is no parallel fleet to schedule across; this is a serial queue on one machine, which simplifies the design and should be stated as a premise rather than rediscovered.

DONE WHEN the collection site is decided against the Context Flatness Constraint with the decision recorded, a warm machine's lifetime and disposal owner are specified and tested without renting, and either a batch of cloud-sited targets demonstrably runs through one machine or the task records why multi-target-per-run alone already suffices.

DELIVERABLE RULE: files written outside specs/ must not cite task numbers and must not narrate their own draft history; cite file names, line anchors, section headings or verified facts.

---

### 811. Offload authorization over ceiling local fallback
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: cloud-offload
- **Dependencies**: None
- **Research**: [811_offload_authorization_over_ceiling_local_fallback/reports/01_offload-authorization-over-ceiling-local-fallback.md]
- **Plan**: [811_offload_authorization_over_ceiling_local_fallback/plans/01_over-ceiling-local-fallback-reconciliation.md]
- **Summary**: [811_offload_authorization_over_ceiling_local_fallback/summaries/01_over-ceiling-local-fallback-reconciliation-summary.md]

**Description**: Reconcile the over-ceiling arm of the offload authorization ladder with the standing cloud-default, local-fallback ruling, so a dispatch reading the ladder is not told the opposite of the operator policy it is dispatched under.

THE CONTRADICTION, LOCATED. context/project/solver/domain/offload-authorization.md's "The Authorization Ladder" section gives the over-ceiling arm as: "do **not** offload -- **and do not solve locally instead.** A local solve is not the remedy for an over-ceiling estimate: under a `cloud` default solving site it is the very outcome the ruling above forbids ... The over-ceiling arm PARKS AND ASKS." The same section's closing paragraphs name only two escapes, --solve-local and a turn-boundary ceiling raise, and insist "Neither escape is a silent agent-side fallback".

THE STANDING RULING IS NOW DIFFERENT. Cloud is the DEFAULT solving site; local is a permitted FALLBACK, taken on a named reason and announced, never silently. The admitted reasons are: the target cannot travel (its sources are untracked, so the bundle does not carry them); the estimate exceeds the authorized ceiling and it has not been raised; cloud is unavailable (no token, provider failure, dedicated-vCPU limit reached, preflight refusal); or the solve is cheap enough that the offload round trip costs more than it saves. Under that ruling the over-ceiling arm records the candidate and MAY then fall back to local, announcing the fallback and its reason. Parking with a blocking user_decision stays available where a phase judges the local run itself unaffordable or unsafe, but it is no longer the only outcome.

THE INVARIANT THAT MUST NOT MOVE. Money is never spent above the authorized ceiling on an agent's own say-so. That ceiling is either the policy file's ceiling_usd or an explicit --offload-ceiling for the run, and there is no third source. Softening the local-fallback prohibition must not become a way to authorize spending; the fallback is the CHEAP side of the ladder, and recording the candidate via solver-offload-ledger.sh record-candidate stays mandatory so a missed opportunity is still visible.

WORK. (1) Amend the ladder's over-ceiling arm and its closing paragraphs to state the fallback as an admitted outcome with its naming and announcement requirement, keeping the spending invariant intact and keeping the parked blocking user_decision as the judged-unsafe exit. (2) The same document's "Three surfaces carry it" list describes the dispatch block as rendering in branches; check the rendered `cloud` branch text in scripts/orchestrate-build-dispatch.sh against the amended ladder and bring it into agreement -- today that branch tells a dispatch "Over this ceiling: do NOT offload, and do NOT solve locally instead". (3) Add, to the rendered branch and the ladder both, an explicit statement of PRECEDENCE between the dispatch block and a plan's own per-phase solving-site annotation. A plan is currently an undocumented fourth override surface: a consuming repository's plan annotated two of thirteen phases as cloud and left the rest local by omission, and that silently beat default_solve_site: cloud with no flag, warning or ledger record, producing exactly the local solve the ladder calls forbidden. The ladder names three surfaces and should name the plan as the fourth, with its precedence stated. (4) Keep the byte-identical unresolved-site rendering that test-orchestrate-build-dispatch.sh asserts as a byte comparison; this amendment changes the resolved-cloud branch only.

A SEPARATE, CHEAPER ENFORCEMENT WORTH RECORDING EITHER WAY. The declaration side, not a refusal: a plan phase that solves should be required to state its site, and a `local` statement should name its reason, so siting local by omission becomes a format finding rather than silence. A local solve of a solving target should also land a ledger row carrying its reason, so the fallback is visible after the fact; nothing records one today. Decide whether that belongs here or in its own task, and say which.

DELIVERABLE RULE: files written outside specs/ must not cite task numbers and must not narrate their own draft history; cite file names, line anchors, section headings or verified facts.

---

### 810. Multi target offload run one warm machine
- **Status**: [IMPLEMENTING]
- **Task Type**: meta
- **Topic**: cloud-offload
- **Dependencies**: Task 807, Task 821, Task 827, Task 832
- **Research**: [810_multi_target_offload_run_one_warm_machine/reports/01_multi-target-offload-run.md]
- **Plan**: [810_multi_target_offload_run_one_warm_machine/plans/01_multi-target-offload-run.md]
- **Summary**: [810_multi_target_offload_run_one_warm_machine/summaries/01_multi-target-offload-run-summary.md]

**Description**: Let one cloud offload run build several Lake targets on one rented machine, so a batch of solving work pays one provision, one teardown and one hourly minimum instead of one per target.

WHY THIS IS OPEN. scripts/solver-offload-run.sh takes a single --target (its own `--target)` parse case) and its nine-step lifecycle is preflight -> provision -> sync -> build -> stage -> return -> unstage -> verify -> destroy, with disposal guaranteed on every exit path. context/project/solver/domain/cloud-offload.md states the consequence: "every target is a server this same run created and destroys within the hour." Billing is a one-hour minimum -- every row in the offload ledger is charged exactly $0.4431, the ccx43/hel1 hourly rate in context/project/solver/domain/offload-pricing.json, whether the recorded wall was 94 s, 169 s or 2032 s. So N targets cost N x $0.4431 and N boot sequences even when the real compute is minutes. A consuming repository declined to rent a 114-module sweep on exactly this arithmetic, choosing a 3-hour local run instead; under a multi-target run the same sweep is one target (a glob library) and one hourly minimum.

NOT A ONE-LINER, AND HERE IS WHY. TARGET is interpolated UNQUOTED into the remote build command, a `lake build --package <pkg> <target>` that would already accept several names. But it is passed QUOTED as a single argument at two local call sites: the verify step replay gate (`lake build --no-build ... --package "$ROOT_PKG" "$TARGET"`) and the corroborating build that follows it. TARGET must become an array threaded through all three sites. Downstream recorders assume one target per run and need to carry a list: scripts/solver-offload-ledger.sh (its target column), scripts/solver-offload-estimate.sh, and scripts/lib/solver-offload-runstate-lib.sh (runstate_open takes a single target argument).

MUST SURVIVE UNCHANGED. The replay gate as the run-failure condition: a run whose returned artifacts do not replay must still fail rather than exit 0 and pay for the same solve twice -- scripts/tests/test-solver-offload-replay-gate.sh is its negative control. Also the disposal guarantee on every exit path, the label-scoped destroy, and --run-id step resumption. A multi-target run raises a question the single-target gate never had to answer: whether verify is all-or-nothing across the target list or per-target, and what partial replay means for the run verdict. Decide it explicitly and record the decision.

SETTLE BY MEASUREMENT, NOT ASSUMPTION. Whether the remote build needs an explicit job limit. A ccx43 carries 64 GB against the 62 GB of one dispatching machine, and a local 6-wide batch of weight-1 generated modules has been observed exhausting memory and reaching 0 GiB available. A wide multi-target build on the rented machine is therefore not automatically safe merely because it is not local.

VERIFICATION WITHOUT RENTING. scripts/tests/test-solver-offload-run-dryrun.sh exercises every step with no live API call and no real machine: the provider adapter is swapped for a stub via SOLVER_OFFLOAD_PROVIDER and remote operations run locally. A multi-target path can be proven there before any paid run.

DELIVERABLE RULE: files written outside specs/ must not cite task numbers and must not narrate their own draft history; cite file names, line anchors, section headings or verified facts.

---

### 809. Surface a blocked task's own reason on the first cycle instead of dropping its triage verdict
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrate-triage
- **Dependencies**: None

**Description**: A solo /orchestrate on a task whose status is `blocked` with an empty `dependencies[]` array dispatches nothing, reports no reason, and burns three silent cycles before stopping on a `convergence_guard` verdict whose cause list omits the actual cause. The operator gets no signal that the task needs a human.

MEASURED, with the defect localized to two sites in one file. `scripts/orchestrate-cycle-plan.sh:3217` emits an `out_blocked_rows` entry carrying `triage_reason[$t]` for group `needs_human`, so a needs_human verdict reaches the operator. The group-dispatch switch beginning at `scripts/orchestrate-cycle-plan.sh:3198` has NO case arm for group `skip` at all, so a `skip` verdict falls through with no row, no log and no reason. That same file's degraded inline fallback table at line 2466 maps `blocked) triage_group[$t]="needs_human"` -- the correct behaviour -- while the LIVE classifier, `scripts/orchestrate-triage-classify.sh`, returns `skip` for the same input. The live classifier and its own documented-parity fallback therefore disagree on exactly this row, and the live path is the silent one.

Reproduced end to end against a real blocked task (status `blocked`, `dependencies: []`): `orchestrate-triage-classify.sh mt <N>` returns `{"group":"skip","status":"blocked","handoff_state":"blockers","blocker_count":1,"reason":"task #<N> is blocked with no tracked dependencies; likely externally or manually blocked (mt skips)"}`. That reason string is computed and then discarded. Three consecutive cycles each emitted `{"dispatch":[],"aux_dispatch":[],"deferred":[],"blocked":[],"stop":null}`. The third hit `CONVERGENCE_IDLE_LIMIT=3` and stopped with `stop_reason: "convergence_guard"`, whose message names six candidate causes (acquire-time lock conflict, orchestrate-build-dispatch.sh failure, identity-seq mismatch, identical-dispatch halt, H1 hard-mode phase-selection refusal, unresolvable project_name) plus a seventh deferred one -- none of them "the task is blocked and needs a human" -- and suggests `--allow-self-modifying`, which is irrelevant to this case.

WHY THE EXISTING JUSTIFICATION DOES NOT HOLD: `scripts/orchestrate-triage-classify.sh`'s header paragraph (around lines 160-182) documents the `mt`-skips / `single`-escalates divergence as deliberate design, stating "Converging `single` to `skip` here would introduce a new defect (a solo /orchestrate on a genuinely blocked task would do nothing at all), not fix one". That reasoning depends on a solo invocation reaching a single-task engine's Stage 4 `#### State: blocked` handler, which always escalated to a human. `commands/orchestrate.md` records that engine as deleted, and `skills/skill-orchestrate/SKILL.md` states one engine drives every invocation -- "a single task number is a batch of size one through the SAME four-move loop, no separate single-task code path". So `mt` is the only engine, the `single` arm is unreachable, and that header's own stated audit discriminator ("does the OTHER engine's own handler implement the divergence in its own code, or does only this shared table assert it?") resolves to: only this shared table asserts it.

DO:
1. Change the live classifier's non-discharged `blocked` + `mt` row from `skip` to `needs_human`, so it agrees with the fallback table in orchestrate-cycle-plan.sh. Preserve the existing reason string -- it is already operator-useful, and the out_blocked_rows path carries it through unchanged.
2. Rewrite the stale header paragraph to state the current single-engine design on its own terms, citing the single-engine fact and the fallback-parity requirement as durable anchors.
3. Add an explicit `skip)` case arm to the group-dispatch switch that logs the dropped group and its task number, so a future verdict routed to a group with no arm is visible instead of invisible. This is the generalizing half: step 1 converges the specific row, step 3 ensures the next such drop announces itself.
4. Extend the parity coverage under scripts/tests/ so this row is asserted. The classifier header references a "Group 13 parity fixture in tests/test-orchestrate-cycle-plan.sh" that asserts the fallback table and the live classifier agree; it evidently does not cover the blocked row, since they disagree there today. Determine whether the fixture omits `blocked` or asserts the wrong value, and close the coverage gap -- a passing parity fixture over a disagreeing pair is itself a finding worth recording in the summary.

ACCEPTANCE: a solo /orchestrate on a non-discharged blocked task with an empty `dependencies[]` array surfaces that task's own blocked reason in `blocked[]` on its FIRST cycle, not after three silent ones, and never reaches `convergence_guard` for this case. Both named test files pass. A group with no case arm in the dispatch switch produces a log line naming the group and task rather than silence.

NON-GOALS: do not converge the DISCHARGED blocked case -- it already routes correctly via `previous_status` and both arms agree there. Do not weaken the `unknown` row, which the archived `orchestrate_eligibility_not_status_gated` report's Decision 3 leaves deliberately untouched. Do not widen into the handoff-relay knock-on described below; it was considered and deliberately kept out of scope.

KNOWN KNOCK-ON, out of scope here and recorded for separate treatment: because no dispatch runs for such a task, no postflight runs, so nothing reads its `.orchestrator-handoff.json`. A real blocked task's handoff carried a populated `blockers[]` naming a genuine route decision; `pending_ask_user` stayed empty and the decision never reached the operator, who had to diagnose it by hand. Closing that gap touches skill-orchestrate/SKILL.md and the postflight boundary, so it belongs to its own task.

DELIVERABLE RULE: files written outside specs/ must not cite task numbers and must not narrate their own draft history; cite file names, line anchors, section headings or verified facts.

---

### 808. Account for the rented machine solving one control nearly three times slower than the same machine shape did two days earlier
- **Status**: [PARTIAL]
- **Task Type**: general
- **Topic**: cloud-offload
- **Dependencies**: Task 807
- **Research**: [808_offload_remote_solve_slowdown_unaccounted/reports/01_offload-remote-solve-slowdown.md]
- **Plan**: [808_offload_remote_solve_slowdown_unaccounted/plans/01_reach-solve-variance-campaign.md]

**Description**: Establish why the same SMT solve took 2.7-2.8x longer on the same rented machine shape than it had two days before, because the standing verdict against renting a control sweep currently rests on a figure nobody can account for. THE MEASUREMENT. Two runs, the same target (`ControlsReach`), the same instance shape (Hetzner ccx43, 16 dedicated vCPU, 64 GB, hel1), both with dependencies already built so neither paid cold dependency-tree cost: the first solved in 658 s (inside a 909 s total, measured 2026-12-09); the second took approximately 1800-1860 s of remote solve inside a 2032 s total (measured 2026-12-11). The slowdown is isolated to the solve step itself -- dependency bring-up was skipped entirely on the second run because a warm snapshot was reused, so the usual explanation for a slower run does not apply here. WHY THIS MATTERS MORE THAN IT LOOKS. The per-target cost figure that the consuming repository's `docs/offload.md` now carries, and the sweep verdict resting on it, are both computed from a wall time whose variance is unmeasured. A sweep's arithmetic multiplies that figure by the number of targets, so an unexplained factor of nearly three propagates straight into the decision. Either the 658 s figure or the 1800-1860 s figure is unrepresentative, and which one it is changes the answer. A second consideration: the second run's own wall time had to be BOUNDED by a live SSH process census rather than read off the record, because the run state keeps only the last phase reached and its timestamp -- so even the slower figure is a bracket, not a reading. HYPOTHESES, NONE TESTED. Noisy-neighbour contention on shared infrastructure despite the dedicated-vCPU instance class; a different physical host or CPU generation behind the same instance name; account-level throttling; a difference in what the warm snapshot's prebuilt tree let the solver skip or not skip; or a real change in the target's own solving difficulty between the two dates. The last is checkable locally and cheaply, and should be checked first precisely because it costs nothing. WORK. (1) Rule the cheap hypothesis out or in first: establish whether the target's own local solve time changed between the two dates, from whatever local timing record exists, before renting anything. (2) Record what the provider actually gives for an instance of this shape -- CPU model and flags as the rented machine reports them -- so two runs can be compared on more than the instance name. (3) Take enough repeated measurements of the same target on the same shape to say whether 658 s or ~1800 s is the outlier, and what the spread is. A single further run cannot settle a variance question and should not be presented as if it had. (4) State the per-target cost figure as a range with the spread this establishes, and say plainly whether the sweep verdict changes under the honest range rather than under either endpoint. LEFT OUT: the replay-gate refusal measured on the same run, which has its own task and is the more fundamental blocker -- this task assumes nothing about whether that gate can be made to pass, since the solve cost is paid either way; any change to the controls' encoding; and any change to the cost model's price table. DONE WHEN the local-difficulty hypothesis is settled, the rented machine's own CPU identity is recorded for a run of this shape, the spread across repeated runs is measured rather than assumed, and the per-target figure in the consuming repository's offload write-up is restated as a range whose endpoints are both measurements.

---

### 807. Find why the offload replay gate refuses a real control whose import closure crosses a sibling module and a Lean-only package
- **Status**: [COMPLETED]
- **Task Type**: general
- **Topic**: cloud-offload
- **Dependencies**: None
- **Research**: [807_offload_replay_gate_real_control_refusal/reports/01_replay_gate_real_control_refusal.md]
- **Plan**:
  - [807_offload_replay_gate_real_control_refusal/plans/01_replay-gate-non-native-closure.md]
  - [807_offload_replay_gate_real_control_refusal/plans/02_cross-machine-key-divergence.md]
- **Summary**: [807_offload_replay_gate_real_control_refusal/summaries/02_cross-machine-key-divergence-summary.md]

**Description**: Isolate the input that makes `lake build --no-build` report a transported target out-of-date after `lake cache unstage`, on a real control whose import closure is wider than the synthetic negative control's, and then decide what the transport must do about it. WHY THIS IS OPEN. One real round trip of the deployed transport (`solver-offload-run.sh`, Hetzner ccx43/hel1, target `ControlsReach`, warm dependency snapshot reused, measured 2026-12-11) failed its own `verify` replay gate: `lake build --no-build -o <scratch> --package LogosAgentSystems ControlsReach` exited 3 naming `LogosAgentSystems.SF1.Controls.Reach` out-of-date. The documented three-site `LAKE_ARTIFACT_CACHE=true`/`LAKE_RESTORE_ARTIFACTS=true` fix was independently CONFIRMED PRESENT at all three sites, not omitted at any: a live SSH read of the remote command line showed one `export` preceding both `lake build` and `lake cache stage` in the same shell (not a `VAR=value` prefix scoped to the build alone), and a source read of `lib/solver-offload-toolchain-lib.sh`'s `toolchain_lake_cached` confirmed both variables exported around the local `unstage` and `verify` calls. The gate's refusal was then corroborated independently by an ordinary local build: no `lake-build-guard: REPLAY:` marker, `lean` observed in 1916 of 1948 one-second census samples across ~2092 s, total wall ~2106 s -- a genuine re-solve paying the SMT cost a second time, which is the exact double payment the gate exists to prevent. GROUND, MEASURED, NOT INFERRED. The native-dynlib hazard that `context/project/solver/domain/cloud-offload.md`'s decisive 2x2 models and fixes for is RULED OUT for this run: `Reach.trace`'s own recorded `import dynlibs` content hashes for the three native dependencies (`libsmt_Smt.so c8f8de6e29e5bc92`, `libcvc5_cvc5.so 26547c7ed1e8e936`, `libauto_Auto.so 1fba1ebee78d0403`) were read off disk and are byte-identical to the consuming machine's own current `.hash` sidecars. So the three-site fix is necessary but was NOT sufficient here, and the 2x2's synthetic tree does not model whatever is firing. TWO NAMED, UNCONFIRMED CANDIDATES, both absent from the existing two-module synthetic control (`scripts/tests/test-solver-offload-replay-gate.sh`, one `root` module directly importing one native `dep`): `Reach.trace`'s `inputs` additionally carry `"Veil transitive imports (public)"`/`"Veil:importArts"` -- a separate, non-native, Lean-only package one hop away -- and `"LogosAgentSystems.SF1.Controls.Expect transitive imports (meta)"`/`"...:importArts (meta)"` -- a sibling module inside the SAME root package, imported by `Reach.lean` rather than being the target. Confirming which, if either, is the actual mismatch means recomputing Lake's own import-artifact hash for `Expect`/`Veil` outside the shipped tooling. EVIDENCE PRESERVED AND WHERE IT IS. The failing run's own staged payload survives, copied out of a volatile scratch directory before it was lost: the consuming repository holds `staging/outputs.jsonl` (the returned artifact mapping, carrying the `inputs` hash set this diagnosis turns on), the two `.ltar` payloads, `verify-gate-mappings.jsonl` and the gate's captured output, under that task's own notes directory in the Sapience/sapience-hackathon repository (run id `run-20261211T074637Z-3274803`). The failure is NOT reproducible in place any more: the corroborating local build repopulated the artifact cache, so re-running the gate on that tree now exits 0. Any diagnosis works from the preserved payload, or from a fresh run, never from that tree's current state. WORK. (1) Read the preserved `outputs.jsonl`'s `inputs` for `Reach.trace` and establish, per input, which hash the consuming machine computes for the same input -- the per-input comparison the gate itself never prints. (2) Decide, from that comparison, whether the mismatch is the Lean-only package hop, the sibling root-package module, both, or a third thing neither candidate names. (3) Extend the synthetic negative control to the shape that actually reproduces it, so the failure is covered by a test that runs without renting anything. (4) State plainly whether the transport can be made to replay such a target at all, or whether the staging approach has a ceiling here -- a negative answer is a real answer and must be recorded as one, not worked around. (5) If and only if (2) identifies a fixable cause, fix it in the transport and show the gate passing on a real control. LEFT OUT: the unexplained remote-solve slowdown measured on the same run (a separate task); any change to the controls' own encoding; renting a machine for anything (1) to (3) can settle from the preserved payload. DONE WHEN the mismatching input is named with the two hashes that differ, the synthetic control reproduces the failure without renting, and either the gate passes on a real control or the ceiling is written down with the measurement that establishes it.

---

### 806. Make the cloud the default solving site, with local solving asked for explicitly
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Dependencies**: Task 805
- **Research**: [806_solver_cloud_default_solve_site/reports/01_cloud-default-solve-site.md]
- **Plan**: [806_solver_cloud_default_solve_site/plans/01_cloud-default-solve-site.md]
- **Summary**: [806_solver_cloud_default_solve_site/summaries/01_cloud-default-solve-site-summary.md]

**Description**: Make the cloud the default site for solving, not an agent's discretion, and give local solving an explicit way to be asked for. The owner's ruling of 2026-12-10 is that solving happens on the cloud; local solving is the exception, taken only when it is asked for; and a run that solves in both places is a failure.

WHAT THE SURFACES SAY TODAY, read at the revision this task was created. The standing policy, context/project/solver/domain/offload-policy.json, expresses exactly two things: ceiling_usd, a spending limit for one run, and default_shape, the machine to rent. It says nothing about WHERE solving happens, so there is no field a dispatch could read to learn that the cloud is the default site. The dispatch context assembled by agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh is correspondingly permissive, and its wording is the whole of what a dispatched agent is told: "Cloud offload exists for this build: a rented machine can run it instead of this one", then "Under this ceiling: offload (solver-offload-run.sh) and report what it cost in your own artifact/summary -- an ordinary agent decision, no user_decision needed." An agent reading that may offload; nothing tells it that it should, and nothing records that solving locally is now the exception. The two arms are also keyed to the ceiling alone: under it, offload is permitted; over it, record a candidate and return a blocking user_decision. A ceiling of 0 therefore reads as "never offload" rather than "do not solve anywhere until this is settled".

WHAT TO BUILD. (1) A field in offload-policy.json naming the default solving site, with the absent-safe reader beside ceiling_usd and default_shape in scripts/lib/solver-offload-policy-lib.sh, and the same degrade posture the existing readers have: an absent or malformed value must leave behaviour exactly as it is today rather than silently mandating a rent. (2) The corresponding change to the solver_cloud_context block in orchestrate-build-dispatch.sh, so a dispatch is told where solving belongs rather than that it may choose. Keep every existing degrade path byte-identical for an undeclared task type, an absent policy file, and a routing miss -- that absent-safe posture is the reason this block is safe to extend. (3) An explicit way to ask for local solving for one invocation, as --offload-ceiling already overrides the ceiling for one invocation without sticky state; the asked-for case must be distinguishable in the artifact from a silent fallback. (4) The ruling and its three surfaces recorded in context/project/solver/domain/offload-authorization.md, which today documents the ceiling ladder and the absent-file posture but has no concept of a default site.

DEPENDS ON the transport task. Until an offloaded solve replays locally instead of being solved again on arrival, a mandate to offload produces exactly the outcome the owner ruled against: both machines solve, and the rent buys nothing. The ceiling is held at 0 until then, which is what currently prevents that outcome; this task must not raise it, and the restoration of the standing 5.00 belongs to whichever round observes a replay.

NOT IN SCOPE. The transport itself, the preflight default shape, and the swallowed provider diagnostic all belong to the transport task. This task changes only what a dispatch is told and what the policy can express.

SHARED FILE TERRITORY, stated so a batch can order it rather than discover it: agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh is also in the declared scope of the phase-overhead task and of the two-root contract task, the latter on hold. The dependency recorded here is the semantic one on the transport task only; the serializing edges for this shared file belong to whichever invocation batches these together, and the admission pass adds them itself on an unordered overlap.

---

### 805. Make an offloaded solve replay locally instead of re-solving, without poisoning the local .lake
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Dependencies**: None
- **Research**: [805_solver_offload_replay_not_resolve/reports/01_offload-replay-not-resolve.md]
- **Plan**: [805_solver_offload_replay_not_resolve/plans/01_offload-replay-not-resolve.md]
- **Summary**: [805_solver_offload_replay_not_resolve/summaries/01_offload-replay-not-resolve-summary.md]

**Description**: Make a remote solve replay locally instead of re-solving, and reconcile the preflight default shape with the authorized one. The offload transport provisions, builds and returns correctly today, but the final link does not replay: the carried outputs are re-solved on arrival, so a run pays for the remote solve and then solves again locally.

MEASURED GROUND (a live Hetzner CCX43 in hel1, ~42 min, read off the round-trip research report in the sapience-hackathon repository, specs/025_prove_one_control_round_trips_from_a_rented_machine/reports/01_rented_machine_round_trip.md; every attempt below used `--package LogosAgentSystems` scoping and was judged by direct `ps` observation of a live `lean`/`cvc5` process, never by log text, because Lake replays a prior run's diagnostic output on a cache hit and `✅ Satisfying trace found` therefore prints either way).

(1) `lake cache stage`/`unstage` with LAKE_ARTIFACT_CACHE=true and LAKE_RESTORE_ARTIFACTS -- what solver-offload-run.sh implements today, in its `stage`, `return` and `unstage` steps -- RE-SOLVED the control. A 3.3 MB staging directory (outputs.jsonl plus two .ltar bundles) unstaged cleanly into a local copy whose dependency tree was confirmed reused, and `lake build --package LogosAgentSystems ControlsReach` then re-invoked `lean` on Controls/Reach.lean. Confirmed twice.

(2) `lake pack`/`lake unpack` of the root package only (29.8 MB) ALSO re-solved, even though the restored Reach.olean and its .trace/.hash/.ir siblings diffed byte-identical against the remote's own copies.

(3) `lake pack`/`lake unpack` carrying the COMPLETE dependency tree (.lake/packages/*/.lake/build, 1.9 GB; 592 MB compressed) from the SAME solving run REPLAYED: 6.6 s, 1313 jobs, with a second monitored run showing no `lean` process on Reach.lean and no `cvc5` process at all, against the 658 s cold solve it replaced. The replay target was a scratch directory at a path different from both the remote's and the repository's own.

DIAGNOSIS: Lake's freshness check for a root-package module depends on the exact identity of the dependency build the module was solved against, not merely its pinned revision -- a pure content and revision match was insufficient, so a dependency's compiled artifacts plausibly encode something build-instance-specific such as an absolute build path. A same-machine, same-directory rebuild immediately after the original IS instant (1.2 s, confirmed on the rented machine), so the mechanism works in the ordinary case; it is specifically the cross-machine transplant that needs the dependency tree carried too.

THE CONSTRAINT THE FIX MUST RESPECT, which is why this is design work and not a substitution of one Lake verb for another: the dependency tree that makes the replay work is exactly what the `--package` scoping exists to exclude. Measured on both sides, the rented Ubuntu machine resolves libc.so.6 to /lib/x86_64-linux-gnu/libc.so.6 for both the Lean binary and libcvc5_cvc5.so, while the local NixOS machine resolves the same lookup through nix-ld to a /nix/store glibc; neither path exists on the other machine. Carrying the whole dependency tree into the repository's own .lake would therefore place Ubuntu-linked native libraries where a later build that genuinely needs cvc5 would load them. The measured replay avoided this only because it ran in a scratch directory and needed no solver. A fix that unpacks the Ubuntu tree over a live .lake trades a re-solve for a broken toolchain.

WORK: (a) decide and implement how a replay is obtained without poisoning the local .lake -- candidates include a scratch replay root whose results are then harvested, carrying the dependency tree while excluding native .so files if that still replays (untested; attempt (3) carried everything), or a different freshness anchor -- and record the decision with its measurement in context/project/solver/domain/cloud-offload.md. (b) Keep lib/solver-offload-guard-lib.sh's content-identity check meaningful under whichever transport is chosen; its header currently names `lake cache stage`/`unstage` as the verbs it reads and writes, and lib/solver-offload-toolchain-lib.sh's toolchain_assert_staging_support probes `lake cache --help`. (c) Prove the replay with process observation, not log text, and seed a negative control that fails when a re-solve happens, so a future regression is caught rather than paid for. (d) Reconcile solver-offload-preflight.sh's default server type, ccx13, with the authorized default_shape in context/project/solver/domain/offload-policy.json, ccx43 -- the two disagree, so a preflight that passes does not establish that the shape an automatic run would rent is available.

ALREADY FIXED, not part of this task: ~/.config/solver-offload/provider.conf was absent, so solver_offload_provider_load resolved no provider and every offload script exited 2 before its first check; the file now names hetzner, and preflight passes end to end against ccx43/hel1 (adapter, provider, server type, SSH key hamsa with its private half, ssh/rsync/git on PATH). Authorization is in place: a $5.00 standing ceiling per run, default shape hetzner ccx43/hel1, and the lean extension's own manifest already declares solver_cloud for task_type lean4, so a lean4 dispatch is told the offload exists and what it may spend.
(e) Make a missing provider.conf diagnose itself. solver_offload_provider_load in lib/solver-offload-provider.sh calls `exit 2` on an unresolved provider, an unknown provider and an adapter that fails to source. solver-offload-preflight.sh calls it as `if solver_offload_provider_load ... 2>/tmp/solver-offload-preflight-adapter-err.$$; then`, so the function's own ERROR line lands in that temp file and the `exit 2` kills the script before the else-branch can cat it: the run prints its header and nothing else, and the temp file is left behind. Measured by removing provider.conf and re-running: exit 2, header only, diagnostic recoverable only from the orphaned /tmp file, of which three had accumulated. Have the function `return 1` and let each caller report, or have it write to stderr directly; either way a missing provider must say so on the terminal. Audit the other offload entry points for the same swallowing.
OWNER'S RULING, 2026-12-10: solving happens on the cloud. Local solving is the exception, taken only when it is asked for, and a run that solves in both places is a failure of this task, not an acceptable intermediate. This tightens the acceptance criteria above: it is not enough that a replay is OBTAINABLE: the local side must not invoke a solver at all on a target the cloud has already solved. Prove it the way the measurement above was proved, by sampling for `lean` and `cvc5` processes for the whole of a local run, and seed the negative control in (c) so a silent return to local solving fails a gate instead of merely costing time. The policy semantics that make the cloud the DEFAULT site rather than an agent's discretion are a separate task, which depends on this one: a mandate to offload is harmful while an offload re-solves on arrival.

---

### 804. Add popup todo checklist checkmate
- **Status**: [COMPLETED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: None
- **Research**: [804_add_popup_todo_checklist_checkmate/reports/01_popup-todo-checklist-checkmate.md]
- **Plan**: [804_add_popup_todo_checklist_checkmate/plans/01_popup-todo-checklist-checkmate.md]
- **Summary**: [804_add_popup_todo_checklist_checkmate/summaries/01_popup-todo-checklist-checkmate-summary.md]

**Description**: Add a popup to-do checklist with hold states via checkmate.nvim, and clean up the autolist layer it overlaps. Investigation already settled the plugin choice: checkmate.nvim (bngarren) is the only existing plugin whose data model supports arbitrary states, so the "on hold" requirement is met by config rather than a fork; dooing is a better-looking native popup but is hard-wired to pending/in_progress/done. Scope: (1) add the lazy.nvim spec with ft = "markdown"; (2) host it in a floating window via snacks scratch, which is currently disabled at lua/neotex/plugins/tools/snacks/init.lua:146, bound to <leader>tt (already left vacant - the telescope TODO-comment picker was moved to <leader>ts in which-key.lua and docs/MAPPINGS.md); (3) declare todo_states mapping the existing hand-rolled markers so current files keep parsing: [.] -> in_progress (type incomplete), [:] -> on_hold (type inactive, excluded from completion counts). KEY DESIGN FORK for research to resolve empirically, not from docs: whether checkmate's files patterns stay scoped to todo files or widen to *.md. Widening would let the ~140-line regex checkbox cycle (toggle_checkbox and toggle_checkbox_reverse in lua/neotex/plugins/tools/autolist/util/list_operations.lua) be deleted outright, leaving a single state machine; scoping narrowly keeps two. Deciding needs facts the README does not document: whether checkmate's list_continuation handles plain "- foo" and "1. foo" items, whether it renumbers ordered lists, and whether it deletes an empty bullet on <CR>. Test these in a scratch config before choosing. Autolist is NOT a candidate for removal either way - it uniquely provides ordered-list renumbering (wired into dd, v_d, > and <), insert-mode Tab/S-Tab/C-D indent, o/O new-bullet, and bullet-marker cycling between - * + and 1., none of which checkmate offers. Conflicts to resolve: insert-mode <CR> is double-mapped (autolist enter_handler bound buffer-locally at lua/neotex/config/keymaps.lua:273 vs checkmate list_continuation, last writer wins); <C-n>/<A-n> should be rebound to checkmate cycle_next/cycle_previous inside checkmate buffers to preserve muscle memory; checkmate's default <leader>T keymaps should be disabled via keys = false since <leader>T is the tex templates group; render-markdown.nvim and checkmate both draw checkboxes, so verify whether render-markdown's checkbox module needs disabling in todo buffers. Cruft cleanup in the same pass, per the standing aim of simplifying the config: the _G._last_tab_was_indent, _G._prevent_cmp_menu, _G.IncrementCheckbox and _G.DecrementCheckbox globals violate the no-global-variables rule in .claude/rules/neovim-lua.md and should become module-local state; audit whether the blink.cmp menu-suppression deferrals in lua/neotex/plugins/tools/autolist/util/utils.lua are still needed against current blink.cmp or are stale workarounds; remove the DebugMappings user command; and assess the unreachable-looking else fallback branch in _G.set_markdown_keymaps. Update docs/MAPPINGS.md and the autolist README files to match the result.

---

### 803. Landing verify v2 vs specs ignore posture
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None
- **Research**: [803_landing_verify_v2_vs_specs_ignore_posture/reports/01_v2-attribution-ignore-posture-ruling.md]
- **Plan**: [803_landing_verify_v2_vs_specs_ignore_posture/plans/01_narrow-fresh-repo-specs-ignore-default.md]
- **Summary**: [803_landing_verify_v2_vs_specs_ignore_posture/summaries/01_narrow-fresh-repo-specs-ignore-default-summary.md]

**Description**: Rule on which surface yields where the default specs-tree-ignore posture meets task-landing-verify.sh's V2 attribution check, so that a whole class of task stops being structurally unable to reach completed. THIS TASK PRODUCES THE RULING AND ITS SUPPORTING POSTURE/DOC CHANGES ONLY -- it does not itself edit task-landing-verify.sh.

THE CONTRADICTION: in a consumer repository running the default posture (the managed /specs/ block that scripts/init-specs.sh writes from runtime-file-patterns.sh's specs_tree_ignore_block on any repository tracking nothing under specs/ at init), a task whose only deliverables are specs/** entries can never land. task-landing-verify.sh's V2 attribution check refuses (exit 11, surfaced as exit 7 through update-task-status.sh) unless a non-merge commit on the integration branch carries a subject starting "task N:" or "task N phase ", and a wholly-ignored specs/ tree makes such a commit impossible to produce. The remedy V2 itself prints -- commit the work under the task's subject convention -- cannot be followed.

MEASURED, not hypothesised, in the sf1-engine consumer at HEAD 6ab76f94: its .gitignore carries the managed block, `git ls-files specs/` returns 0, and its formal-model task-creation task (project_number 179) rests at [blocked] with its own issue log classifying this a blocking orchestration defect -- all five plan phases complete and its follow-on task set correctly filed in the Verification repository (309-313), yet the completion write refused with no state written. Four further consequences were observed in one sf1-engine session on 2026-12-10: every per-cycle orchestration commit exited 8 reporting "every positive pathspec was gitignored"; the conclusion stage's channel (b) and (c) specs/events.jsonl commits likewise; a completed research task's 43 KB report and its probe stayed untracked and so could not be cited from the tracked document they fed, which that task recorded as a design-record defect; and the task ledger (state.json, TODO.md) sits one `git clean` from loss.

INDEPENDENTLY REPRODUCED a second time in the sapience-app consumer on 2026-12-10 (issue entries iss_1796923323121_m1q4PG and iss_1796923248169_EzZAGX): a specs-only task completed its work and passed every artifact and state validation, yet postflight refused the completion write and the orchestration engine re-planned the identical implement dispatch on each successive cycle rather than converging. That re-dispatch loop is a second-order consequence worth naming in the ruling: a refusal the engine cannot distinguish from unfinished work costs a dispatch per cycle.

THE ASYMMETRY THAT HID IT: this source-store repository tracks specs/ (10483 files), so V2 passes here and the defect is invisible from the repository owning the checking script.

SCOPE -- THE RULING. Decide which surface yields. Candidate dispositions, to be argued from the two documents rather than assumed: (a) V2 gains a documented exemption when a task's declared deliverables lie wholly within an ignored tree, falling back to another attribution witness such as the artifact set or the events ledger instead of refusing; (b) landing verification is skipped for such a task, loudly and recorded, never silently; (c) the ignore posture narrows so durable task provenance (state.json, TODO.md, reports, plans, summaries) stays tracked while genuinely ephemeral runtime files do not; (d) the posture stands as written and a task of this class is defined to rest at some status other than completed, with that terminus documented so it stops reading as a defect.

THE DISPOSITIONS ARE NOT EQUIVALENT IN COVERAGE, and the ruling must say so explicitly rather than choosing on the status write alone. Only (c) addresses the non-status consequences recorded above -- the ledger one `git clean` from loss, and the untracked report that could not be cited from the document it fed. Dispositions (a), (b) and (d) leave both standing. A ruling that selects a checker-side disposition is thereby accepting those two costs, and must state that it is doing so.

A DIVERGENCE INTERNAL TO (a) THAT THE RULING MUST SETTLE: (a) as worded above substitutes a different attribution witness (the artifact set or the events ledger). The separate, already-researched implementation task scoped to this file instead declares the check inapplicable -- reporting satisfied-by-exemption distinctly from satisfied-by-commit and recording the exemption and its reason in the landing proof. Those are two different designs, not one. Ruling "(a)" without choosing between witness-substitution and exemption-declaration leaves the implementer building a design this ruling did not authorise.

Whichever disposition is chosen must state what a consumer already in the ignored posture does about tasks already stuck in it, sf1-engine's 179 included.

IMPLEMENTATION BOUNDARY. If the ruling selects (a) or (b), the task-landing-verify.sh edit is carried out by the separate implementation task that depends on this one (dependency edge already recorded) and whose research is already complete with a light_plan verdict and an edit-site map; this task MUST NOT make that edit itself, and its file_scope deliberately excludes that script so the two cannot collide. If the ruling selects (c) or (d), this task carries the posture and documentation change within its own file_scope, and the dependent implementation task is abandoned or revised to match the ruling -- the ruling must say which.

OUT OF SCOPE: removing any consumer repository's managed ignore block, which is that repository's own documented posture and its owner's decision; context/standards/orchestrator-runtime-files.md's existing manual opt-in runbook already covers the reverse direction and is not revoked here. Also out of scope: editing task-landing-verify.sh, per the implementation boundary above.

EDIT TARGETS, every one a source-store path, which is why this task is filed in this repository rather than in a consumer per the source-store task-siting rule: scripts/lib/runtime-file-patterns.sh, context/standards/orchestrator-runtime-files.md.

DONE WHEN
- One disposition is chosen and the ruling records, for each of the other three, why it was not chosen.
- The ruling states which non-status consequences the chosen disposition does and does not address, naming the ledger-loss and uncitable-artifact costs explicitly.
- For a ruling of (a): the choice between witness-substitution and exemption-declaration is settled and stated, so the dependent implementation task has an unambiguous target.
- The ruling states what a consumer already in the ignored posture does about tasks already stuck, naming sf1-engine's 179.
- The ruling states the disposition of the dependent implementation task (proceeds as researched / revised / abandoned).
- No edit was made to task-landing-verify.sh by this task.

---

### 802. Opencode z3 divergence ruling
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: opencode
- **Dependencies**: None
- **Research**: [802_opencode_z3_divergence_ruling/reports/01_opencode-z3-divergence-ruling.md]
- **Plan**: [802_opencode_z3_divergence_ruling/plans/01_opencode-z3-divergence-ruling.md]
- **Summary**: [802_opencode_z3_divergence_ruling/summaries/01_opencode-z3-divergence-ruling-summary.md]

**Description**: Rule on the diverged .opencode/extensions/z3 copy and land the ruling as either its removal or its coverage. The directory holds 14 files and is git-tracked, unlike the gitignored .claude/ deploy tree, and a recursive diff against what was then agent-system/extensions/z3 showed 8 of the 14 differing: it is an independently diverged copy rather than a deploy mirror. No live writer reaches it, and no verification gate names it in its own input_corpus, so nothing detects further drift and nothing would have caught the drift already there. The source store it diverged from has since been renamed to agent-system/extensions/solver, which leaves this copy pointing at an identity that no longer exists anywhere else in the repository. Establish whether the OpenCode deploy path is still used at all, and whether any of the 8 differing files carries a change worth keeping rather than merely being stale. Land the outcome as one of: deletion of the directory, with the decision and the disposition of anything salvaged recorded; or regeneration from the current source store together with the addition of this path to a gate's input_corpus so future drift is detected. A ruling recorded with neither of those applied is not a complete outcome for this task. Decide also whether sibling diverged .opencode copies exist and whether the same ruling should extend to them or be scoped out explicitly.

---

### 801. Himalaya docs current design
- **Status**: [NOT STARTED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 718

**Description**: Consolidate the himalaya plugin docs tree so each document states the current design instead of a draft lineage. The directory carries 51 markdown files in which the same subject is recorded several times over as successive drafts: ARCHITECTURE.md beside ARCHITECTURE_V2.md and ARCHITECTURE_V3.md, FIX_DUPLICATE_HEADERS.md beside FIX_DUPLICATE_HEADERS_V2.md, FIX_PICKER.md beside FIX_PICKER_clean.md, plus DRAFT_SYSTEM_V2.md, MAILDIR_DRAFT_SYSTEM.md, DRAFTS_MAILDIR.md, DRAFT_MIGRATION_COMPLETE.md, PHASE3_EVENT_SYSTEM_SUMMARY.md and PHASE_4_COMPLETION.md. Three of these titles are BLOCKING findings under the repository-wide record-versioning check (ARCHITECTURE_V2.md, ARCHITECTURE_V3.md and DRAFT_SYSTEM_V2.md each carry a page-level version label in their first-line heading) and the tree accounts for a further share of that check's advisory findings through relative phrasing such as "no longer" and "previously". Renaming the three headings alone would not fix this, because the defect is that the versioned documents coexist: a reader cannot tell which architecture or draft system is the one the code implements. Determine first, from the plugin source under lua/neotex/plugins/tools/himalaya/, which design is actually current, then land the result as a reduced docs tree: one document per subject stating that design on its own terms, the superseded drafts removed rather than retitled, and any decision worth keeping from a removed draft carried forward as a rejected alternative stated on its merits without reference to an earlier draft of the same document. The repository-wide record-versioning check should report zero BLOCKING findings in this directory afterward, and its advisory count for the directory should fall. Note that a separate open task already covers auditing this plugin's UI tree and its notmuch integration contract; establish whether that work and this overlap before editing, and order the two rather than running them concurrently if they share files.

---

### 800. Solver offload disposal guard
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: solver-extension
- **Dependencies**: None
- **Research**: [800_solver_offload_disposal_guard/reports/01_disposal-guard-general-research.md]
- **Plan**: [800_solver_offload_disposal_guard/plans/01_disposal-authority-guard.md]
- **Summary**: [800_solver_offload_disposal_guard/summaries/01_disposal-authority-guard-summary.md]

**Description**: Drive solver offload teardown from the owned-resource listing rather than from a resource identifier alone. During the cloud offload transport's real provisioning proofs, provider_create captured stdout and stderr merged, so an advisory line emitted ahead of the JSON body broke the jq parse and left SERVER_ID empty while the provider exit code stayed 0. Both do_destroy in solver-offload-run.sh and cleanup_on_exit in solver-offload-snapshot.sh then read that empty value as "nothing was ever created" and skipped teardown, even though each separately calls provider_list_owned as a fallback and that fallback only ever decided whether to close a run record. Two real servers were left running and were found and destroyed by hand. The specific parse and fallback bugs were already fixed in place, so this is not that repair: it is the general guard. Land it as changes to the solver extension's own scripts and libraries plus a new or extended test suite: no exit path may conclude there is nothing to destroy from an empty or unparsed identifier, the label-scoped owned-resource listing becomes the authority for teardown rather than only for record-keeping, and a test fails if a future edit reintroduces the identifier-only decision. Decide as part of the work whether the reaper should run unconditionally at exit rather than conditionally, and whether a discovered leak should be reported loudly rather than silently reaped. Provision no cloud infrastructure to do this.

---

### 799. Turn recorded conclusion channel (b) evidence into open tasks, ranked by recurrence
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 803
- **Research**: [799_promote_conclusion_channel_b_evidence_to_tasks/reports/01_promote-channel-b-evidence.md]
- **Plan**: [799_promote_conclusion_channel_b_evidence_to_tasks/plans/01_promote-channel-b-evidence.md]
- **Summary**: [799_promote_conclusion_channel_b_evidence_to_tasks/summaries/01_promote-channel-b-evidence-summary.md]

**Description**: Give the conclusion stage's channel (b) evidence a route into open work, because today it has none and a reproducible defect can be recorded repeatedly and fixed never. GROUND (measured 2026-12-09): the conclusion stage classifies every open issue-log entry into one of three channels and records channels (b) and (c) as `conclusion_proposal_recorded` lines in specs/events.jsonl, for later batched consumption by /telemetry --meta. Only channel (a) executes anything. An existing record in this store states the gap in its own words: "There is no mechanism that turns a channel (b) record into an open task, which is why a reproducible defect was logged twice and fixed zero times" -- written after the same orchestrate-cycle-plan.sh defect pair was observed live on two separate sessions roughly twenty-five minutes apart, recorded both times as channel (b) evidence, and fixed neither time. A third instance landed the same day: a /orchestrate run in the dotfiles consumer repository recorded five channel (b) proposals, one of them a measured false-blocking batch-gate verdict attributed to this store's own orchestrate-batch-gate.sh, whose narrowed tier selects a gate that is unconditionally skipped in a deploy-consumer tree, so verify-deploy.sh exits 2 having run zero checks while an unnarrowed run in the same tree passes clean at 12 checks and 0 failures. That proposal is now evidence in a store nobody reads on a schedule. A COMPOUNDING DEFECT, measured in the same evidence: the aggregator groups proposals by the `class` string, and one real defect was recorded under three different class names in a single invocation -- so the grouping that is supposed to make a recurring class visible across a batch instead splits one defect into three proposals, and the Cross-Task Grouping Rule the stage rests on is defeated by free-text class values. WORK: (1) A PROMOTION PATH from recorded channel (b) evidence to an open task, consumed deliberately rather than automatically. Research decides the consumer: an existing /telemetry --meta surface extended, or its own review step. It MUST remain operator-gated -- the stage's own load-bearing invariant is that only channel (a) executes and only on its own explicit approval, so promotion may not become a fourth channel that fires inside the stage. Honour the existing prohibition that a task description naming the conclusion stage as the filer of channel (b) or (c) work is malformed. (2) RECURRENCE AS THE RANKING SIGNAL, since recurrence is the whole reason the evidence is worth keeping: the same class recorded across two or more invocations is what should reach the operator first, and that requires reading across invocations, which nothing does today. (3) THE CLASS-STRING PROBLEM, which must be addressed for (2) to mean anything: either normalise class values at write time against the seed enum issue-record.sh already warns against departing from, or group on a key that survives free text. Research must measure how badly the current store is fragmented before choosing, and must not break the deliberately open and extensible nature of the field. (4) DE-DUPLICATION against tasks that already exist, so promotion cannot file a second record for a defect already open or already closed -- the backlog-audit machinery this store already runs at task creation is the precedent to reuse rather than reimplement. CONSTRAINTS: channels (a), (b) and (c) keep their existing semantics and their existing recording shape; no channel may fire on another's approval; the citation requirement stands, so a promoted task carries the issue-log entries it came from as durable anchors. No task-number references and no record-versioning language in any file landing under agent-system/**. SOURCE STORE IS THE EDIT TARGET; redeploy via deploy-headless.sh afterward. LEFT OUT: channel (c) promotion, which is the same shape but a different decision and is deliberately not bundled here; any change to what the three channels mean; and fixing any individual defect the evidence happens to name, including the batch-gate verdict above, which is measured here only as the motivating instance. DONE WHEN: a recorded channel (b) proposal can be turned into an open task through an operator-gated step, carrying its citations; a class recurring across two invocations is shown ranking ahead of a single occurrence; one real defect recorded under several class names is shown grouping as one proposal rather than several; a promotion attempt against an already-open or already-closed defect is refused with the existing record named; and the stage itself is shown still firing nothing of its own accord

---

### 798. A task can name a prerequisite in another repository, surfaced but never gating
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 797

**Description**: Let a task name a prerequisite that lives in another repository, and make the batch surfaces say so out loud, so that a cross-repository ordering constraint stops living only in the operator's head. GROUND (measured 2026-12-09): `dependencies` is a bare array of integers scoped to one specs/state.json, so an edge between repositories is not expressible, nothing can gate on it, and no surface warns about it. A live instance, measured across three stores on this machine: in ~/.config/nvim, the record titled "Heavy solving runs on a rented CPU, with the oleans landing back in the repository" builds the offload transport and its own description requires it be "proven on a real control rather than a toy"; the proof it needs is the record titled "Bring up a rented machine by hand and prove one control round-trips without re-solving" in ~/Projects/Sapience/sapience-hackathon, whose own description states its purpose is that "the machinery built later generalises a proven procedure instead of inventing one". The nvim record is `not_started` and admission reports it ready behind only its intra-store chain; the hackathon record is `not_started` and blocked on a `partial` predecessor there. Nothing connects the two, so every batch surface in the nvim store will happily propose building the transport before the procedure it is meant to generalise exists. A second instance in the same pair: the cost-model record in nvim depends on the primary-source cost check in the hackathon store. THE DELIBERATE NON-GOAL: this record does NOT build a cross-repository dependency resolver, does not read another store's state.json at admission time, and does not gate, defer or block anything on an external record's status. That design was considered and rejected here as large, stateful and failure-prone, and as introducing a cross-store read into an admission path whose single source of truth is deliberately local. WORK: (1) A DECLARED, ADVISORY FIELD on a task record naming, per external prerequisite, the repository, the record identified by a durable anchor rather than a number alone (numbers are renumbered by vault operations, so research must decide the anchor: project_name, title, or a repo-qualified pair), and one sentence of what is being waited on. Research decides the field name and whether it belongs beside `dependencies` or in its own key, and MUST state why it is not named in a way that invites a future reader to mistake it for a gating edge. (2) SURFACING, loudly, at exactly two sites and no others: the batch-suggestion command this record is ordered after, and scripts/orchestrate-predispatch-review.sh, whose existing advisory-loud-never-blocking posture across its nine-plus defect classes is the exact precedent to extend rather than redesign -- a new class row, charged against nothing. (3) SCHEMA AND WRITER SUPPORT: scripts/validate-state.sh accepts and shape-checks the field, scripts/update-task-status.sh can set and clear it, and rules/state-management.md documents it with the non-gating property stated in the rule text itself, not only in a report. (4) THE STATUS QUESTION, answered honestly: a surface that names an external prerequisite will be asked what its status is. Research must either establish a cheap, read-only, fail-soft way to read it (and state exactly what happens when the other repository is absent, unreadable, or mid-write) or rule that the surface names the prerequisite without claiming its state, and say which, with the reason. Guessing a status is worse than declining to show one. CONSTRAINTS: additive only -- no existing admission verdict, defer gate, cycle charge or exit status may change, and a record carrying the field must admit and dispatch exactly as it does today. No task-number references and no record-versioning language in any file landing under agent-system/**. SOURCE STORE IS THE EDIT TARGET for every file here; redeploy via deploy-headless.sh afterward. LEFT OUT: any write to another repository; any synchronisation, mirroring or import of records between stores; and the batch-suggestion command itself, which this record is ordered after and merely adds a row to. DONE WHEN: a record in one store can declare a prerequisite in another and the declaration survives validate-state.sh; both named surfaces render it distinctly from a real dependency edge; a record carrying it is shown admitting and dispatching unchanged; the absent-or-unreadable other repository is shown degrading without failing the surface that mentions it; and the rule text states the non-gating property where a future reader will meet it

---

### 797. A command that answers which batch to run next, scoped to a goal and ranked by priority
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 745, Task 789

**Description**: Give the batch suggester a door and a ranking, so that choosing the next batch is a command rather than a sentence the operator retypes. GROUND (measured 2026-12-09 in this source store): agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh is 75,623 B and already implements the hard parts -- Mode A walks the authored roadmap batches of every non-closed milestone through lib/roadmap-entries-lib.sh, readiness-filters each locally via build_ready_set()/task_is_ready(), probes the first non-empty filtered batch through the SAME unmodified suggest_from_candidates() -> probe_candidate_set() -> orchestrate-batch-admit.sh chain every other candidate source uses, and falls back to three labelled mechanical selection doctrines (shared territory, topic cohesion, graph width) when no authored batch admits. Its --write-edges flag already performs the dependency write, re-probes the same candidate set, and shows both members flip to admit; in its default form it only PRINTS the exact update-task-status.sh --depends-on-add=[...] command and never mutates specs/state.json unasked. TWO GAPS, both measured. FIRST, NO ENTRY POINT: grepping every caller in this source store finds the conclusion stage's Step 7, /orchestrate's Mode B refusal path, orchestrate-recap.sh, roadmap-agent.md, the lint and the tests -- and nothing else. core/commands/ holds fifteen commands and none exposes the suggester, so a suggestion reaches the operator only as a trailer on a run whose batch was already chosen, never from a cold start, which is the only moment the suggestion is wanted. SECOND, NO SCOPING AND NO RANKING: the script accepts --next-batch/--alternatives/--help, --session-id, --max-tasks and --write-edges, and no topic, goal, milestone or filter argument of any kind, so the candidate pool cannot be aimed at a stated goal; and `priority` is a real field on every task record (10 high, 11 medium, 40 unset among this store's open tasks) that neither this script nor scripts/lib/task-readiness-lib.sh reads -- zero occurrences in either file -- so a declared high priority has no effect on what is proposed. WORK: (1) A COMMAND, named by research from the fifteen existing command names rather than asserted here, wrapping Mode A and defaulting to the roadmap-aware path, read-only, ending in ONE approval gate that offers to land the proposed --depends-on-add edges via the existing --write-edges path rather than a second implementation of it. (2) AN OPTIONAL GOAL ARGUMENT that scopes the candidate pool before any probing. This must change only WHICH sets get probed and never WHAT establishes admissibility -- the script's own header already draws exactly that line for the roadmap candidate source, so follow that established seam and state in the header that the new filter sits on it. Research must decide what the argument matches against: `topic` alone, or topic plus a milestone id, and what an unmatched goal does (an explicit zero-candidate line, never a silent fall-through to the unscoped pool). (3) PRIORITY RANKING inside the existing readiness predicate, ordering candidates within a doctrine, never across one. It MUST NOT disturb the territory-mandatory ordering the script already guarantees -- territory members are ordered first so a --max-tasks trim never splits a mandatory group off the end -- and research must state how an unset priority sorts against medium, since 40 of this store's open tasks carry none. If research finds the field unsalvageable, the alternative it must cost is removing it outright rather than leaving it half-read. CONSTRAINTS: strictly additive to the suggester's contract -- both modes must still leave specs/state.json unchanged in their default non---write-edges form, every rendered suggestion must keep stating that the set was admissible WHEN SUGGESTED and is to be re-verified at dispatch, and no form may silently drop a colliding pair from a suggestion. Register the new command in manifest.json and index-entries.json as the conventions require and document it in merge-sources/claudemd.md's command table. Extend scripts/tests/test-orchestrate-suggest-next-batch.sh and scripts/tests/test-task-readiness-lib.sh rather than adding a new harness. ORDERING: the topic taxonomy this feature's scoping reads is itself unsettled -- `agent-system` (19 open tasks) and `core-agent-system` (10) are two names for one plausible territory, which fragments the largest cohesion group in the store, and the task ruling on that boundary is the declared dependency of this record. LEFT OUT: cross-repository blockers, which are settled separately; any change to orchestrate-batch-admit.sh's admission logic; and any new selection doctrine beyond the three that exist. DONE WHEN: the command runs from a cold start in a repository with no orchestration in flight and renders a batch; a goal argument narrows the pool and an unmatched goal says so explicitly; a declared high priority demonstrably changes the proposed order within one doctrine while leaving territory-mandatory ordering intact; the approval gate lands real edges through the existing --write-edges path and the re-probe shows the members flip to admit; and the default form is shown leaving specs/state.json byte-identical

---

### 796. Move skill-orchestrate's inline loop bookkeeping into tested scripts
- **Effort**: large (3-6 hours)
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 795
- **Research**: [796_extract_skill_orchestrate_bookkeeping_to_scripts/reports/01_extraction-homes-and-ordering.md]
- **Plan**: [796_extract_skill_orchestrate_bookkeeping_to_scripts/plans/01_extract-bookkeeping-to-scripts.md]
- **Summary**: [796_extract_skill_orchestrate_bookkeeping_to_scripts/summaries/01_extract-bookkeeping-to-scripts-summary.md]

**Description**: Move skill-orchestrate's inline loop bookkeeping out of SKILL.md into tested scripts, behavior-preserving, so the lead executes script calls instead of reconstructing bash from prose. SOURCE STORE IS THE EDIT TARGET: every file this task modifies lives under agent-system/extensions/core/ (never the deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**. GROUND (measured 2026-12-09): agent-system/extensions/core/skills/skill-orchestrate/SKILL.md is 31,917 B, of which about 12.9 KB is fenced bash the lead must transcribe and run by hand; Move 3 alone is 8.8 KB. Expected saving is a further 8-9 KB beyond the prose-only trim this record is ordered after, landing near 18 KB. FOUR EXTRACTIONS, each its own phase with its own test, largest first: (A) MOVE 3 BOOKKEEPING, about 4-5 KB -- the watchdog-alert and idle-notice fold-in, ask_user accumulation into pending_ask_user, the infra-failure charge against MAX_INFRA_FAILURES, and the stall/strand jq program that routes to pending_stall_reprompt/stall_ledger or failed_tasks. Research decides the home: inside scripts/orchestrate-cycle-postflight.sh (232 KB, already the postflight boundary's sole implementation and already a writer of mt_state_file's failed_tasks) or a thin sibling script. The lead keeps ONLY its judgment inputs -- task_transport_error, the quota fields, and writing the Agent return text verbatim for the message-findings recovery. scripts/tests/test-stall-reprompt-wiring.sh extracts the jq program from SKILL.md by sed and asserts several strings inside the Move 3 region, so it must be re-pointed at the new home in the same phase, never left asserting an absence. (B) WATCHDOG LAUNCH AND REAP, about 2.2 KB -- the reap-before-launch block in Move 2 and the inner-pid/group-signal reap prose in Move 4 become subcommands of scripts/orchestrate-dispatch-watchdog.sh or a small control script; the never-awaited and non-blocking-reap guarantees must hold, with a test that a prior cycle's watchdog is reaped and none is orphaned. (C) MOVE 4 FINALIZATION, about 1.5 KB -- exit_status resolution, the specs/ residue check, session-release, queue-finish, .dispatch/ removal for completed tasks, and the .return-meta-multi write become one script. This also closes a fidelity hazard: today's exit_status code block ends with a "plus the deferred_self_modifying/deferred_deploy_checkpoint checks -- see orchestrate-state-machine.md" comment, so the lead completes the three-branch precedence from prose; the script must implement the full precedence documented in that document's "Consolidated Output and Exit-Status Resolution" section and be tested against each branch. (D) MOVE 1 FLAG SPLICING, about 0.7 KB -- research decides whether writing the invocation's flags once in Setup and passing a flags file to orchestrate-cycle-plan.sh is worth the interface change; drop this part if it is not. CONSTRAINTS: strictly behavior-preserving -- same mt_state_file fields, same verdict handling, same commit and lock ordering, same stderr log lines that any consumer greps. Each extraction lands with a characterization test written BEFORE the move that captures current behavior from fixtures, then passes unchanged after it. Follow context/patterns/external-process-wait.md and bounded-build-waiter.md for any backgrounded call; use the "| not" jq pattern, never "!="; keep the postflight boundary and context-flatness MUST NOT sections true. SKILL.md keeps every test-pinned heading ("### Move 2: Dispatch", "### Move 3: Postflight", "### Move 4: Branch", "## MUST NOT (Postflight Boundary)") and the orchestrate-record-decision.sh -> orchestrate-retract-blocked-phase.sh -> "Clear" ordering. Update docs/architecture/orchestrate-state-machine.md and docs/architecture/orchestrate-cycle-postflight.md to name the new homes, register any new script in docs/reference/utility-scripts-inventory.md or index-entries.json as the conventions require, and LOWER ceiling_bytes in context/config/orchestrator-context-budget.json to the new size plus modest headroom with a dated derivation entry in house style, so the saving is locked in. RESEARCH MUST: re-measure at HEAD; enumerate every consumer of each moved block (tests, lints, hooks, docs) by grep; state for each extraction the exact input/output contract and what stays lead-side and why; check the open records that also declare SKILL.md or orchestrate-cycle-postflight.sh in file_scope and report any ordering constraint. PRIOR ART (read before planning): specs/archive/316_trim_skill_orchestrate_under_gate20_ceiling/ and specs/archive/289_clear_orchestrator_context_budget_gate/ trimmed this file by relocating prose behind pointers and the file regrew past each ceiling; specs/archive/147_build_orchestrate_cycle_plan/ is the precedent for this record's method -- it collapsed the pre-dispatch half of the loop into orchestrate-cycle-plan.sh -- and its summary is the model for scope, phasing and reasoned exclusions. specs/archive/786_orchestration_simplification_pass/ records a removal premise that research overturned at HEAD: treat every size and safety claim here as a hypothesis to confirm. The summary MUST carry a No-Content-Lost Audit table, one row per moved block, naming its new home and the test that covers it. VERIFY: the full source-store test suite passes with no new failures; verify-deploy.sh passes gate 20's per-file check at the lowered ceiling; a dry-run and one real single-task /orchestrate run complete through Move 5 after redeploy; decide whether .opencode/skills/skill-orchestrate needs the mirrored change.

---

### 795. Trim skill-orchestrate SKILL.md with prose-only edits and fix its standards violations
- **Effort**: medium
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None
- **Research**: [795_trim_skill_orchestrate_prose_and_standards_fixes/reports/01_trim-skill-orchestrate-research.md]
- **Plan**: [795_trim_skill_orchestrate_prose_and_standards_fixes/plans/01_trim-skill-orchestrate-plan.md]
- **Summary**: [795_trim_skill_orchestrate_prose_and_standards_fixes/summaries/01_trim-skill-orchestrate-summary.md]

**Description**: Trim skill-orchestrate SKILL.md by prose-only edits with no behavior change, and fix its standards violations. SOURCE STORE IS THE EDIT TARGET: every file this task modifies lives under agent-system/extensions/core/ (never the deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**. LIVE SYMPTOM (measured 2026-12-09): verify-deploy.sh --only-gate 20 FAILs because agent-system/extensions/core/skills/skill-orchestrate/SKILL.md is 31,917 B against a 31,500 B ceiling in ORCHESTRATOR_BUDGET_GATE_MODE=hard; the ceiling has been raised seven times since 2026-11-29 (25,000 B on 2026-11-04) rather than the file trimmed. GOAL: roughly 26.5 KB, the per-file check green with headroom, ceiling_bytes NOT raised. SCOPE: (1) collapse the Context References list -- every script is already named at the Move that calls it; (2) collapse the Skill-to-Agent Mapping table -- the agent comes verbatim from each dispatch row; (3) shrink Move 1's inventory of what orchestrate-cycle-plan.sh does, plus the focus_prompt and sub-case-3b rationale, to what the lead must act on, and repair the focus_prompt paragraph whose trailing colon is interrupted by an unrelated paragraph before its code block; (4) replace the "A prepared row that will never be issued" paragraph with a one-line pointer to docs/architecture/orchestrate-state-machine.md's "Unwinding an Unconsumed Dispatch" section, first confirming that section carries the reconcile-task-status.sh follow-up and the handoff-identity staleness caveat and adding them there if not; (5) trim the forced-round paragraph and merge the two near-identical task-lock.sh session-register/queue-register blocks into one; (6) remove design-history rationale tails in Move 3 comments and in Move 4 (AskUserQuestion relay, watchdog reap) while keeping every executable instruction; (7) fix record-versioning language ("this corrects a stale listing here", "Degrades to today's barrier"), replace opaque labels lacking a durable anchor (D4, Decision 2, Mechanism B, V5 contention manifest) with a named section or file anchor, and resolve the orphaned "Move 3 only; Move 5's table is separate." sentence. CONSTRAINTS: no script, test, or behavior change. Relocate only RATIONALE behind pointers, never a step the lead must execute -- the gate counts only SKILL.md bytes, and an execution-bearing pointer into the 173 KB state-machine document costs more context at run time than the bytes it removes. Preserve every test-pinned string: headings "### Move 2: Dispatch", "### Move 3: Postflight", "### Move 4: Branch", "## MUST NOT (Postflight Boundary)"; ".agent" inside Move 2; stall_suspected, stranded_suspected, stall_reprompted, pending_stall_reprompt, .verdict and the literal "def reprompted:" jq program inside Move 3, with no "# Agent tool" comment there; the orchestrate-record-decision.sh -> orchestrate-retract-blocked-phase.sh -> "Clear" ordering in Move 4. In context/config/orchestrator-context-budget.json refresh only measured_bytes/measured_at and add a dated derivation entry in that file's house style. RESEARCH MUST: re-measure at HEAD before trusting any byte figure here; re-derive the pinned-string list by grepping every scripts/tests and scripts/lint consumer of SKILL.md rather than trusting this list; produce a per-passage disposition (keep / shrink / relocate-rationale / delete) with the anchor each relocated passage lands under. PRIOR ART (read before planning): specs/archive/316_trim_skill_orchestrate_under_gate20_ceiling/summaries/01_trim-skill-orchestrate-gate20-summary.md trimmed this same file from 20,930 B to 19,855 B by relocate-and-trim and recorded a No-Content-Lost Audit table; the file has since grown by 12 KB, so pointer relocation alone has not held and is not the main lever here. specs/archive/786_orchestration_simplification_pass/summaries/01_orchestration-simplification-pass-summary.md records a removal premise that research overturned at HEAD -- treat every "safe to remove" claim in this description as a hypothesis to confirm, not a finding. The summary for this task MUST carry the same No-Content-Lost Audit table: one row per removed or shrunk passage, naming where its content now lives (or why it was redundant) and that it was verified present. VERIFY: verify-deploy.sh --only-gate 20 per-file check PASSES; test-stall-reprompt-wiring.sh, test-routing-resolution.sh, test-orchestrate-retract-blocked-phase.sh, test-lint-postflight-boundary.sh, test-orchestrate-context-growth.sh and test-verify-deploy-context-budget.sh all pass; check-task-references.sh clean; a before/after diff review confirms no executable instruction was dropped; decide whether .opencode/skills/skill-orchestrate needs the mirrored change. OUT OF SCOPE: gate 20's eager-load baseline failure (CLAUDE.md plus rules, not this file), which the open record gate20_eager_load_budget_over_baseline owns; any script extraction, which the follow-on record owns.

---

### 794. Reduce orchestrate per phase overhead
- **Effort**: 4-6 hours
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Dependencies**: Task 795, Task 796, Task 809

**Description**: Reduce the fixed per-phase overhead `/orchestrate` pays on a multi-phase implementation plan, and tighten the phase-sizing guidance that produces phase counts out of proportion to the ordering constraints actually present.

MEASURED MOTIVATION, from one `/orchestrate --hard --fable` run in a consumer repository (9-phase plan, 11 cycles, 6 content commits, roughly eleven hours wall clock):

1. FIXED PER-PHASE COST PAID ONCE PER PHASE, NOT ONCE PER TASK. Each implement dispatch wrote its own prediction record, pre-edit and post-edit verification regimes, `handoffs/phase-N-handoff-*.md`, `progress/phase-N-progress.json`, a `records/phaseN-logs/` directory, and a phase commit. Nine phases paid that scaffolding nine times. Per-dispatch subagent token cost ran 186k-294k with 32-82 tool calls each.

2. THE PHASE COUNT WAS NOT DRIVEN BY THE ORDERING CONSTRAINTS. The plan declared 9 phases across 7 dependency waves, so almost nothing ran concurrently and the scaffolding above was serialized at full price. The genuine ordering constraint in that work was ONE edge -- generated artifacts had to be regenerated after the code edits that re-stale them. A plan honoring that single edge needs roughly four phases, not nine in seven waves.

3. ONE PHASE PER DISPATCH, BY DISPATCH DESIGN. Every implement dispatch returned `partial` after closing exactly one phase, so the number of Agent round trips equals the number of phases. Each round trip re-reads its dispatch file and re-establishes context the previous dispatch had already built. Whether a dispatch may close more than one phase when the phases share file territory and verification regime is the central question this task should settle.

INVESTIGATION TARGETS, to be confirmed or refuted rather than accepted from this list:
- Which per-phase artifacts are load-bearing for crash recovery (the checkpoint-before-overflow guarantee) and which are produced because the templates ask for them. Cutting a recovery artifact is not in scope; cutting a redundant one is.
- Whether `plans/` phase-sizing guidance should carry an explicit floor on phase size, or a stated rule that a phase boundary requires a real ordering or territory constraint rather than a thematic grouping.
- Whether the single-phase-per-dispatch convention is a hard contract or an emergent habit of the dispatch prompt's wording, and what the cost and risk of a multi-phase dispatch would be.
- The orchestrate-side cycle cost: 11 cycles for one task, each running a full `orchestrate-cycle-plan.sh` admission and routing pass (status refresh, eligibility, four defer gates, self-modification tie-breaker, convergence guard, dispatch-file composition) to dispatch exactly one agent.

EVIDENCE ALREADY RECORDED AND CITABLE: that run's conclusion stage recorded 14 channel (b) proposals as `conclusion_proposal_recorded` events, including three separate classes describing one harness behaviour (a foreground Bash call moved to the background at roughly 180s regardless of a raised 600000ms timeout parameter, contradicting `external-process-wait.md`'s documented idiom), the `setsid nohup ... & pid=$!` pid-capture trap, and a `verify-touched.sh` fallback set containing suites that structurally cannot pass in a consumer repository because they require a source-store tree. Those are separately actionable and are NOT this task's subject; this task is the phase-overhead and phase-sizing question alone.

NON-GOALS: do not weaken the postflight boundary, the context flatness guarantee, or any handoff validation. Do not remove an artifact that crash recovery reads. Reducing cost by reducing recoverability is the failure mode this task must avoid.

LANDING TARGET: edits under `agent-system/extensions/core/` -- the phase-sizing guidance the planner reads, the implement dispatch's own artifact requirements, and if the investigation supports it the single-phase-per-dispatch convention -- plus a record stating per investigation target whether it was changed, narrowed or kept, and why.

DONE WHEN: each investigation target above has a stated disposition backed by evidence; every artifact or phase-boundary requirement removed is shown not to be read by crash recovery; and the projected per-phase cost reduction is stated against the measured figures recorded above.

---

### 793. The agent already solving reaches for the cloud itself, inside a budget it was given
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: solver-extension
- **Dependencies**: Task 792, Task 795
- **Research**: [793_solver_cloud_implicit_routing_authorization/reports/01_solver_cloud_implicit_routing_authorization.md]
- **Plan**: [793_solver_cloud_implicit_routing_authorization/plans/01_solver-cloud-offload-authorization.md]
- **Summary**: [793_solver_cloud_implicit_routing_authorization/summaries/01_solver-cloud-offload-authorization-summary.md]

**Description**: Make the offload something whichever agent is already doing the solving reaches for when it is warranted, with no new command, and with money never spent unless it was authorised. GROUND (measured 2026-12-08): agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh already performs Stage 3.5 with six numbered injection outputs -- memory_context, sapience_notes_instruction, deploy_ordering_instruction, lit_context, effort_note, hard_contracts_block (resolved through routing_lookup_flat "hard_contracts" "$task_type"), deploy_freshness_context and lean_readiness_context -- and that last one is ALREADY a per-extension injection owned by the lean extension, with the file stating a shared failure-degrades-to-empty precedent for memory_context, lit_context and deploy_freshness_context. So the seam this needs exists and has a working exemplar: a solver_cloud_context injection is additive at a proven point, not a refactor of the core. Extensions already declare lifecycle hooks in manifest.json, and extensions/typescript/manifest.json carries a verification hook as the live exemplar; the lean extension's manifest declares no hooks object today. THE ONE GENUINE CONSTRAINT: a dispatched subagent cannot ask the user anything -- AskUserQuestion is withheld from every Agent-tool dispatch of a named subagent_type -- so asking mid-dispatch whether to spend money is not available, and the design must put the authorisation somewhere else. WORK: (1) THE INJECTION. A solver_cloud_context block, following the existing six outputs' shape and their failure-degrades-to-empty posture, that tells any dispatch of a declared task type -- at least lean4 and the solver type -- that offload exists, what it would cost, and what it is already allowed to spend. Resolve the declared set through the routing lookup the hard-mode contracts already use rather than hard-coding a list. (2) THE NOTICE. A verification-stage hook that sees a build cost more than its expected cost and RECORDS an offload candidate in the ledger. Recording is not acting: the hook never provisions anything. (3) THE POLICY. A durable file carrying the standing ceiling, the default machine shape and the provider, with a per-invocation override threaded through /orchestrate the way --lit already is -- per-invocation only, no sticky state. (4) THE AUTHORISATION LADDER, which is the heart of this task. Under the standing ceiling the agent offloads and reports what it spent. Over the ceiling it does NOT offload: it records the request with its estimate and parks, and the request surfaces at the next turn boundary, where the user is at a keyboard and can be asked. Money is spent only against a standing authorisation or a turn boundary, never against an agent's own judgment in the middle of a dispatch. State what happens when the policy file is absent, which must be that nothing is offloaded. (5) THE DECISION RECORD. Write down why there is no command for this, so the question is not reopened. Research is free to REFUTE the design above; if the implicit route turns out to be infeasible or to cost more than it saves, add the command instead and record what made it necessary. TERRITORY ALREADY CLAIMED, checked 2026-12-08: open task 670 (on hold, behind five dependencies) builds the two-root contract in this same agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh. No dependency edge is taken, by decision: the injection added here is an additive seventh output and 670 s work is the two-root contract, a different region of one file. Re-read the file live before editing, add the output beside its six neighbours without restructuring the stage, and say in the summary what the file looked like when the edit landed. LEFT OUT: the transport and the provider adapters; the estimator's own internals; and any widening of the core beyond the one additive injection output and the flag that feeds it -- if the design turns out to need more of the core than that, stop and say so rather than taking it. DONE WHEN: a dispatch of a declared task type receives the injection and a dispatch of an undeclared one does not; the injection degrades to empty on failure like its neighbours; the hook records a candidate for an over-cost build and provisions nothing; a run under the ceiling offloads and reports its spend; a run over the ceiling parks with its estimate and surfaces at the next turn; an absent policy file offloads nothing; and the decision record states the choice and its ground

---

### 792. What a solving run will cost, said as a range it can stand behind
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: solver-extension
- **Dependencies**: Task 791
- **Research**: [792_solver_cloud_cost_model_estimate/reports/01_cost-model-ledger-design.md]
- **Plan**: [792_solver_cloud_cost_model_estimate/plans/01_cost-model-ledger-estimator.md]
- **Summary**: [792_solver_cloud_cost_model_estimate/summaries/01_cost-model-ledger-estimator-summary.md]

**Description**: Give the offload a cost model, a ledger it learns from, and an estimate that does not overstate what it knows. GROUND (measured 2026-12-08): the same batches ran 20 to 60 percent slower in full3.log than in full1.log purely because 24.7 GB was already in use when the run started, so WALL TIME IS NOT A STABLE UNIT and a point estimate would be a fiction. The known shape of the work: 31 seeded variants and 8 fixed targets, 140 SMT commands and 16 compiled model-checker runs, live-guarded alone 2017 s and live-unguarded 922 s, two liveness controls together 30 percent of a 9654 s run. Prices, read on 2026-12-09 from the ACCOUNT'S OWN `GET /v1/pricing` on `api.hetzner.cloud` -- authoritative, machine-readable, token-authenticated, and the source this task's price table must read rather than any web page. The account bills in USD (`currency: USD`) at `vat_rate: 0.000000`, so net equals gross and the EUR figures taken from the provider's web pages the day before were in the wrong currency throughout. CCX53, 32 dedicated vCPU and 128 GB: USD 0.8574 per hour in hel1, USD 1.0088 in fsn1 and nbg1, USD 1.2332 in sin. CCX43, 16 vCPU and 64 GB: USD 0.4431 in hel1. Snapshot storage (`image.price_per_gb_month`): USD 0.0199. Primary IPv4: USD 0.60 a month, USD 0.0010 hourly. Included traffic: about 55 TB on a hel1 CCX53 against about 6.6 TB in the US locations, extra at USD 1.20 per TB and USD 8.30 in sin, so egress is not a cost at this scale. `server_backup` is a flat 20 percent surcharge on the server price and is not wanted; a volume at USD 0.0767 per GB per month is nearly four times snapshot storage and is not wanted either. Billing is hourly postpaid and stops on delete. A claim that every CCX size read as currently unavailable is RETRACTED: it came from create buttons that did not resolve on a fetch, and all six sizes are visible to the account. `GET /v1/invoices` and `GET /v1/billing` both return 404 -- THERE IS NO BILLING OR SPEND ENDPOINT, so the ledger of (1) is the only machine-readable record of what was actually spent, and an invoice can be had only from the console by hand. A GitHub-hosted 96-vCPU, 384 GB runner at USD 0.252 per minute is about USD 15 per hour, roughly twenty times the price, and is the escape hatch that needs no machine managed. A full suite at half an hour to an hour on a 128 GB machine is roughly USD 0.43 to 0.86, on a compression from 9654 s that is itself unmeasured. WORK: (1) THE LEDGER. One record per offloaded target: what was built, on what shape of machine, how long it took, what it cost, and what the machine's load was. Keep it out of git where it is per-machine, and say which. (2) THE PRICE TABLE, per provider and per shape, with the date each figure was read and its source named, so a stale price is visible as stale rather than quietly wrong. Where a provider exposes prices through its own API, as Hetzner does at `GET /v1/pricing`, READ THE API rather than transcribe a web page: the currency, the VAT rate and the per-location split all came out wrong when a page was transcribed by hand. Carry the currency and the VAT rate as fields, never as an assumption. (3) THE ESTIMATOR prints a RANGE and names what the range is made of -- the ledger's own spread for that target where there is history, and the stated spread of the measurement above where there is none. It must be able to say that it does not know. Include the cold start when the warm image is absent or stale, and the egress and snapshot charges, which are small but real. (4) THE UNIT. State plainly that the estimate tightens only when a load-independent unit is available, and what that unit is: solver resource units where the host exposes them, and a named proxy otherwise. Do not invent one here. (5) WHAT IS WORTH SENDING. Derive the break-even from the ledger rather than asserting it: a target is worth renting a machine for when its local cost exceeds the rental plus the transfer, and the comparison should be printable for any target. LEFT OUT: the transport itself; the authorisation and the routing; and any change to the solving repository's encoding or its own measurement work. DONE WHEN: the ledger records a real offloaded run; the estimator prints a range with its sources named for a target with history and for one without; a stale price is reported as stale rather than used; the cold start, egress and snapshot charges appear in an estimate that needs them; and the break-even comparison is printable for any target

---

### 791. Heavy solving runs on a rented CPU, with the oleans landing back in the repository
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: solver-extension
- **Dependencies**: Task 790
- **Research**: [791_solver_cloud_offload_transport/reports/01_cloud-offload-transport.md]
- **Plan**: [791_solver_cloud_offload_transport/plans/01_cloud-offload-transport.md]
- **Summary**: [791_solver_cloud_offload_transport/summaries/01_cloud-offload-transport-summary.md]

**Description**: Build the transport that sends a Lake target to a rented machine and brings its build outputs home, proven on a real control rather than a toy. GROUND (measured 2026-12-08 in ~/Projects/Sapience/sapience-hackathon, Lean 4.35.0, Lake 5.0.0, x86_64 NixOS, 24 cores and 62 GiB): a full scripts/check-all.sh run took 9654 s, recorded in that repository's specs/021_controls_step_batches_reuse_trace_length/probes/phase6-logs/full1.log; one target peaked at 48.6 GB, earlyoom has stopped builds mid-run, and #in_turn serialises at 43 sites to buy memory with time, so MEMORY and not CPU is what a rented machine is bought for. cvc5 is linked into the Lean process -- no separate solver process appears while a check runs -- so there is nothing to intercept at the query level and THE UNIT OF OFFLOAD IS A LAKE TARGET. The round trip needs no service: Lake 5.0.0 carries lake build -o <mappings> [--package <name>], and lake cache stage/unstage/add/get/put/put-staged/clean/services, all confirmed present by running them; the cloud side runs LAKE_ARTIFACT_CACHE=true lake build -o map.jsonl --package <RootPkg> <Target> then lake cache stage map.jsonl <dir>, and the laptop runs lake cache unstage <dir> and builds, where Lake replays the module's recorded output -- the same output docs/runs/ is fed from. A trace is a Merkle hash mixture of source text, imports, toolchain and platform, so an unchanged module is a hit and a changed one a miss with no cache key to maintain. THE HAZARD: stage the ROOT PACKAGE ONLY. Dependency artifacts include libcvc5_cvc5.so and other native ELF built against the rented machine's glibc while the laptop is NixOS; .olean and .ilean cross distributions at one toolchain and architecture, native objects do not. COLD START: 8.4 GB of built dependencies must exist before the first control compiles (veil 443 MB, auto 433 MB, cvc5 227 MB, Lasso 177 MB, batteries 166 MB, aesop 158 MB, smt 146 MB). THE ACCOUNT AND THE CLI NOW EXIST AND THE PROVIDER ANSWERS, so this task starts from a working credential rather than from nothing: the dotfiles repository carries `hcloud` 1.70.0 in `home.packages` and an age-encrypted project token exported as `HCLOUD_TOKEN` from `/run/secrets/hcloud_token`, and the account's own `GET /v1/pricing` on `api.hetzner.cloud` was queried successfully on 2026-12-09. One hazard in that arrangement: `HCLOUD_TOKEN` is exported from `interactiveShellInit`, so a systemd unit or any other non-interactive context does NOT inherit it and must read `/run/secrets/hcloud_token` itself. Also present on the machine: rclone (with a gdrive remote), gh, ssh and rsync. WORK: (1) START FROM THE CREDENTIAL THAT EXISTS. Do not re-add the CLI or the token -- they are configuration of the machine and are settled elsewhere. Instead establish and record what the script's own provisioning path still needs: reachability (`hcloud server-type list`, `hcloud datacenter describe <dc>`), an SSH key registered on the project, and whatever the chosen install route requires, naming each as a precondition the script checks rather than assumes. (2) ONE ADAPTER FILE per provider, so no provider name appears anywhere else; the reason for the seam is that a provider's own web pages have already been transcribed wrong once -- currency, VAT rate and per-location split all came out incorrect, and were corrected only by reading the provider's API -- so no provider's particulars should be spread across this code. (3) THE SCRIPT: provision, sync source, build, stage, return, destroy -- idempotent, resumable, and leaving no machine running when it fails. A rented machine that outlives its run is the failure that costs real money, so make destruction the one step that runs even on an error path, and report what is still running. (4) THE ROOT-PACKAGE GUARD mechanically, in the script, never as an instruction an agent must remember. (5) THE WARM IMAGE: pay the cold start once, snapshot it, and state what invalidates the snapshot (the toolchain file, the manifest). (6) PROVE IT: one real control's trace built remotely, landed locally, and a local build that replays it without re-solving, with the before and after timings recorded. Record the toolchain's own caveats where a reader will meet them: the cache is documented as experimental, both ends need LAKE_ARTIFACT_CACHE, tools that read the build directory need LAKE_RESTORE_ARTIFACTS, and lean4 issues 16924 and 15958 describe non-atomic concurrent restores with no hash check on read and dependency artifacts scoped to the requesting root. Keep lake pack and lake unpack as the stated fallback. LEFT OUT: the cost model and the estimate, which are settled separately; the implicit routing and its authorisation, likewise; any change to the solving repository's own encoding; Ollama, which is hosted token-billed inference with no job submission, no machine rental, no object storage and no file transfer, and is recorded here only so the question is not reopened. DONE WHEN: a named provider is reachable from this machine; the script runs end to end and destroys what it created, including from an interrupted run; the root-package guard refuses a staging set containing a dependency artifact; a real control's outputs are shown landing locally and replaying without re-solving; and the whole thing works from a second, clean checkout

---

### 790. The z3 extension becomes a solver extension: one capability extension for z3 and cvc5
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: solver-extension
- **Dependencies**: Task 439
- **Research**: [790_solver_extension_identity_z3_cvc5/reports/01_solver-extension-identity.md]
- **Plan**: [790_solver_extension_identity_z3_cvc5/plans/01_solver-extension-identity.md]
- **Summary**: [790_solver_extension_identity_z3_cvc5/summaries/01_solver-extension-identity-summary.md]

**Description**: Turn the z3 extension into a solver extension that both SMT backends are first-class in, shaped so that a task of another type can reach it. GROUND (measured 2026-12-08): the extension is 14 files -- manifest.json, EXTENSION.md, README.md, index-entries.json, opencode-agents.json, agents/z3-research-agent.md, agents/z3-implementation-agent.md, skills/skill-z3-research/SKILL.md, skills/skill-z3-implementation/SKILL.md, and five context files under context/project/z3/ (README.md, patterns/constraint-generation.md, patterns/bitvector-operations.md, domain/smt-patterns.md, domain/z3-api.md). Its task_type is z3 and its routing_agents are z3-research-agent, planner-agent, z3-implementation-agent. 36 files under agent-system/ outside extensions/z3/ carry the string z3, among them extensions/core/manifest.json, extensions/core/scripts/lib/task-type-detect.sh, extensions/core/scripts/lint/lint-agent-contracts.sh and its two test scripts, extensions/core/context/patterns/bounded-build-waiter.md, extensions/core/context/routing.md, extensions/core/merge-sources/claudemd.md, extensions/core/docs/guides/creating-extensions.md, extensions/core/index-entries.json, extensions/README.md, extensions/approvals/README.md, and four files under extensions/python/. WORK: (1) THE DISCRIMINATION, FILE BY FILE. A reference to the extension's IDENTITY -- a routing key, an agent filename, a task_type value, a curated in-scope lint array -- is renamed. A reference to the Z3 SOLVER LIBRARY is not: extensions/python/context/project/python/domain/model-checker-api.md, theory-lib-patterns.md and semantic-evaluation.md describe the ModelChecker's own use of Z3 and must be left alone. Decide each of the 36 files explicitly and record the verdict; re-derive the count at plan time rather than trusting the figure above. (2) CAPABILITY SHAPE, NOT LANGUAGE SHAPE. The workload that motivates this extension is a lean4 task, not a solver task, so an extension only its own routing can reach is the wrong shape. Model it on extensions/git/ and extensions/sapience/ -- commands, context, hooks, scripts, settings fragments -- and state in EXTENSION.md how a task of another type consumes it. Keep the task_type and its two agents for work whose subject really is a solver, and say which is which. (3) BOTH BACKENDS. Widen the context tree so cvc5 stands beside z3 rather than behind it: backend selection where the host admits a choice, the quantifier instantiation strategies (E-matching, MBQI, CEGQI, enumerative instantiation, finite model finding) and what each is for, resource-unit measurement in preference to wall time, and the encoding patterns the existing files already carry, kept and generalised. (4) THE EDGES. keyword_overrides so the task type is detected from a description; index-entries.json; opencode-agents.json; EXTENSION.md as the merge source; the README. (5) MIGRATION. Every repository that loaded the old extension must regenerate its .claude/ tree; say so where a reader will meet it, and leave the old task_type resolving rather than failing if an alias is cheap. TERRITORY ALREADY CLAIMED, checked 2026-12-08: the curated in-scope arrays of extensions/core/scripts/lint/lint-agent-contracts.sh carry a z3 entry and are also edited by open tasks 642 (not started, behind 641) and 439 (researched). Those two work on the contract bullets content; this task changes only the array value the rename makes wrong. Re-read that file live before editing it and do not restructure what they own. extensions/core/context/patterns/bounded-build-waiter.md holds the derived surface count "z3 2" and is contended by six open tasks (439, 454, 542, 552, 561, 641); it is NOT in this task s scope -- if the count there goes stale, leave it to the task that owns the file. The extension registers its own context through its own index-entries.json, never the core s. LEFT OUT: all cloud-offload content, which is settled separately; every file under extensions/python/ that describes the Z3 library rather than this extension; and the ModelChecker repository. DONE WHEN: the extension is named solver and carries both backends in its context tree; each of the identity references is updated and each library reference demonstrably untouched; a task of type lean4 can reach the extension's context by a route stated in EXTENSION.md; the extension installs and uninstalls cleanly into a test repository; and the system's own gates pass -- bash .claude/scripts/check-task-references.sh, bash .claude/scripts/check-record-versioning.sh, and the agent-contract lint

---

### 789. Stop a rolling-dispatch call from shrinking the shared cycle pool, and stop the convergence guard from counting an aux-only remedy cycle as idle
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None
- **Research**: [789_orchestrate_cycle_budget_and_convergence_guard/reports/01_cycle-budget-convergence-guard.md]
- **Plan**: [789_orchestrate_cycle_budget_and_convergence_guard/plans/01_cycle-budget-convergence-guard.md]
- **Summary**: [789_orchestrate_cycle_budget_and_convergence_guard/summaries/01_cycle-budget-convergence-guard-summary.md]

**Description**: Fix two defects in `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` that together produce false early stops in `/orchestrate`. Both were verified present in the source store, which is byte-identical to the deployed copy in at least one consumer repo, so no fix exists anywhere yet. Observed live twice, on two separate sessions running the same three-task batch, roughly 25 minutes apart.

DEFECT 1 — `batch_cycle_budget` is recomputed from the positional task count on every call, so a rolling-dispatch call shrinks the shared pool. The script computes `batch_cycle_budget=$(( ${#task_args[@]} * per_task_max_cycles ))` and writes it with an unconditional `mt_set`; its own adjacent comment states the intended invariant ("a 2-task batch has 10 and a 3-task batch 15") and insists the value is re-derived fresh every invocation, "never `//=`". But `--in-flight-tasks` is documented in the same script's usage block to have exactly one effect: "Never added to this call's own eligibility/admission/dispatch; its only effect is unioning those numbers into this call's `build_contended_manifest` invocation." The documented rolling-dispatch call therefore passes the newly-eligible task(s) positionally and the still-in-flight siblings in the CSV, which necessarily rewrites the pool to (positional count × per_task_max_cycles) while `.cycle_counts` keeps accumulating across the whole batch. Measured: a 3-task batch opened with `batch_cycle_budget` 15; a 1-task-positional rolling call reset it to 5; the pool gate then fired "MAX_CYCLES reached (6/5 shared batch work cycles for this run)" with only 2 of 3 tasks ever dispatched. Two documented features of the same script are thus mutually inconsistent, and the invariant its own comment states is violated by its own documented usage.

Preferred fix: derive the pool width from the session's own persisted `.task_numbers` in the multi-state file rather than from `task_args`. This preserves the intended fresh re-derivation from the CURRENT `--hard` flag (which the "never `//=`" comment exists to protect) while making the width immune to a narrowed call. A conditional write is the weaker alternative, because it would also freeze the `--hard` re-derivation the comment requires. Do NOT change `--in-flight-tasks`' admission semantics — they are correct as documented, and the defect is in the budget write, not in the flag.

DEFECT 2 — the convergence guard cannot distinguish a remedy cycle from a stuck cycle. `convergence_guard_evaluate()` increments `.consecutive_no_dispatch_cycles` whenever `dispatch[]` is empty, with no `aux_dispatch[]` term, and stops the batch at the threshold with `stop_reason: convergence_guard`. But an aux-only cycle is the system's own designed remedy path: a blocker-research row and then a plan-revision row were each emitted on their own cycle for a task blocked by a plan defect, and each accompanying `blocked[]` row explicitly withheld the `failed_tasks` charge "so the remedy has a chance to be consumed next cycle" — a next cycle the guard then denied, while a sibling dispatch was still in flight. The guard's own stop message lists six probable causes, none of which is "the remedy path ran", so the message actively misdirects an operator.

Fix: count a cycle as non-idle when `aux_dispatch[]` is non-empty, and/or exclude cycles with a live in-flight dispatch from the consecutive-idle tally. Both edits are in the same file and the same stop path.

ACCEPTANCE must include a regression check that a rolling call cannot shrink the pool. Both defects shipped inside a completed task whose own stated goal was "keeping the per-run cycle budget meaningful" — that property was named in the acceptance language and never verified, which is why both defects survived the task that introduced them. A test asserting that a narrowed positional call leaves `batch_cycle_budget` at the full batch width, and a test asserting that an aux-only cycle does not increment the idle tally, are the two checks that would have caught them. The repository has an existing test file for this script to extend rather than a new harness to build.

CONTEXT WORTH CARRYING: both prior live recurrences were recorded only as `/orchestrate` conclusion channel (b) evidence in `specs/events.jsonl`, which routes to `/telemetry --meta` for later batched consumption. There is no mechanism that turns a channel (b) record into an open task, which is why a reproducible defect was logged twice and fixed zero times. Whether that gap deserves its own task is out of scope here — this task fixes the two code defects only.

SOURCE STORE IS THE EDIT TARGET: `agent-system/extensions/core/**`, never a deployed `.claude/**` tree (see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under `agent-system/**`.

---

### 775. Quiet sf1-dev presentation: remove the tab-title text, SF-1 footer row, brief card and startup banner clutter; keep only OpenCode's own context row.
- **Status**: [NOT STARTED]
- **Task Type**: general
- **Topic**: sapience
- **Dependencies**: None

**Description**: Edit targets are mostly outside this repo: the TUI and launcher live in ~/Projects/Sapience/sf1-engine (sf1-engine task #200 already specifies SF1_QUIET_START and SF1_FOOTER=off and is not implemented), the service/env defaults in ~/.dotfiles. This task tracks the whole presentation outcome from this repo and records what each piece of clutter in the launch screenshots comes from.

Goal: the sf1-dev screen shows only OpenCode's own `context used (%) · $` row; everything below is removed or made conditional.

Inventory (each item: source and where it is fixed):
(1) Tab-bar text `1: OC | <session title>` / `1: OpenCode`: set by the OpenCode TUI as the terminal title; nvim shows `term://...:sf1-dev` for the same buffer after exit. UNVERIFIED who draws the bar: ~/.dotfiles/config/wezterm.lua's `format-tab-title` renders `<n> <project>` with no colon or `OC |`, so the screenshots' bar may be WezTerm's default tab bar or another client. First identify the drawer, then suppress at the cheapest layer (an OpenCode terminal-title switch if v2 has one; otherwise a title override in the sf1-dev wrapper or the WezTerm `format-tab-title` rule for sf1-dev panes; the OpenCode v2 source is not checked out on this host).
(2) Footer row `SF-1 · project main · /sources = what the answer used · memory 7/200 calls, $0.344/$2.00 today` and `memory DEGRADED (keyword only): error`: opencode-plugin/src/footer.ts; SF1_FOOTER=off switch is part of sf1-engine #200. Must not remove OpenCode's own context row.
(3) Right-hand card `SF-1 noticed overnight ... (alt+b hides this)`: opencode-plugin/src/brief.ts. SF1_BRIEF=off is already the default in ~/.dotfiles packages/sf1-dev.nix (commit 11d5a67) but takes effect only after `home-manager switch --flake .#benjamin` and a fresh launch (the running wrapper in /nix/store still lacks it). The false "nightly review has not written a report" line is sf1-engine #200 (make it conditional on the job being installed; no ~/.sapience/nightly-review exists).
(4) Startup stderr/say lines (write-back, memory rerank, note-taker, ripgrep, no-Chinese-labs, main conversation, build/profile): bin/sf1.ts ~1089-1131; quiet-start switch is sf1-engine #200, shown only when degraded or unknown.
(5) `memory DEGRADED: keyword only (store not readable (LocalStoreError))`: sf1-local-store has no /v1/changes route; fixed by SF1_LOCAL_STORE_URL=off (same dotfiles commit, same switch) and dotfiles #151 steps 2-4.
(6) `1 plugin failed` badge, toast and "Server plugin error" modal: separate task port_wezterm_hooks_plugin_to_opencode_v2.
(7) Bottom DevTools strip: already off via `"debug":{"devtools":false}` in ~/.sf1/opencode/cli.json; confirm it is gone in a fresh launch.

Requirements: (a) implement or confirm sf1-engine #200 with the defaults changed for sf1-dev only, upstream defaults unchanged; (b) run the home-manager switch with the owner's go-ahead; (c) resolve item (1); (d) verify in a real sf1-dev TUI launch, not headless.

Done when a fresh sf1-dev launch from nvim (<leader>as) shows no banner lines, no brief card, no SF-1 footer row, no failed-plugin badge and no `OC | ...` title text, and the context-used row is still present.

---

### 769. Bring the orchestrator eager-load budget back under baseline, trim before bump
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 755

**Description**: SOURCE STORE IS THE EDIT TARGET: every file this task modifies lives under agent-system/extensions/core/ (never a deployed .claude/** tree, which is a gitignored disposable deploy artifact regenerated by deploy-headless.sh; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

LIVE SYMPTOM: verify-deploy.sh gate 20 (orchestrator context budget lock) FAILs. The eager-load total measures 75013 B against the recorded baseline of 72700 B in agent-system/extensions/core/context/config/orchestrator-context-budget.json -- 2313 B over. Both per-file ceilings PASS and are NOT the problem (commands/orchestrate.md 21974/22000 B; skills/skill-orchestrate/SKILL.md 28812/29000 B). Only the aggregate total breaches.

ORIGIN: the conclusion stage, channel (c), of an /orchestrate invocation that drove seven tasks to completion (session sess_1796489902_466cdd). It is recorded in specs/events.jsonl under three separate class names for ONE defect -- drift-detected, pre-existing gate failure, and cross-task observation -- because the aggregator groups by class string. Citations: {502, iss_1796492525339_zrea4w}, {767, iss_1796505960764_XFTBSp}, {748, iss_1796497515204_d48KGY}, plus {506, iss_1796509127143_LSMZxL} and {765, iss_1796500745368_2hMBkn} recording the same gate. Four independent tasks measured it and all four confirmed via git log that it predates them; none owned it.

CASCADE -- the reason this ranks first in its batch: agent-system/extensions/core/scripts/tests/test-verify-deploy-context-budget.sh fails 2 of 13 cases BECAUSE of this overage, not independently. Its own failure text: "baseline fixture is not clean (rc=1, gate20 finding lines=1) -- fixture setup is broken; later cases are unreliable" and "could not compute a safe eager-load pad amount (current_eager='75013', baseline_bytes='72700')". The suite needs a clean baseline to build its fixtures. One defect therefore accounts for 2 of the 5 findings that invocation's batch gate reported. Closing this clears both; no edit to that suite is expected or declared.

ATTRIBUTION AUDIT ALREADY PERFORMED -- use it, do not redo it. Against the baseline-setting commit 9882842d39e62cea1c1040f730f3708f3f3ae48f, exactly two eager-measured files grew: rules/pr-prohibition.md +2120 B (2885 -> 5005), entirely from commit c5663ecce "core: guard outward GitHub review and comment writes"; and rules/git-workflow.md +229 B (10715 -> 10944). Those sum to 2349 B against a 2313 B overage. agent-system/extensions/books/EXTENSION.md also grew +240 B but books is not in the measured active set. Re-derive line numbers before editing; they move.

HARD CONSTRAINT ON METHOD -- this is the load-bearing requirement of the task. The baseline_bytes field's own note states it "is a fixed recorded ceiling and must never be silently re-derived from a fresh measurement -- only a deliberate, reviewed change should move it". Its roughly fifteen dated historical entries all follow one ritual, and this task must follow it too: (1) attribute the growth to specific files; (2) attempt a route (a) relocation trim into a non-eager home FIRST, verifying every relocated clause is present at its destination BEFORE the eager copy is cut; (3) only if no redistributable duplication remains, concede a route (b) deliberate, reviewed, DATED baseline move, rounded up to the next 100 B per the field's own convention, and append a new dated entry to the note recording the attribution, the trim attempted, and the rounding. Do NOT bump the baseline as a first move. Do NOT move either per-file ceiling_bytes entry -- both pass.

ROUTE (a) CANDIDATES, pre-identified inside the +2120 B pr-prohibition.md addition, which is narrative rationale rather than rule text: the paragraph beginning "Published review text is a record other people have already read and may have replied to..."; the "**Read before you write.**" paragraph; and the Rationale-section paragraph beginning "Reviews and comments are the same class of act for a different payload...". Established non-eager destinations, named in the budget field's own history for prior /please-related relocations: context/standards/git-safety.md and context/standards/push-consent-relay.md, both declared in this task's file_scope.

DO NOT WEAKEN THE BLOCK: the rule's own MUST NOT bullets (gh pr review / gh pr comment / gh issue comment / gh api POST and PUT|PATCH|DELETE forms, gh pr comment --edit-last) and its scoped-exception sentences must remain in the eager file. Only rationale prose relocates. The prohibition's force must be unchanged after this task.

NOTE ON THE RESIDUAL: rules/git-workflow.md is deliberately NOT in this task's file_scope -- it is open task #655's declared territory, and the backlog audit returned overlaps-open against #655 on exactly that path. Narrowing this task's scope to drop it was chosen over filing a dependency edge onto #655, which carries 9 of its own dependencies and would have blocked this task indefinitely. The consequence is that at most about 2120 B of the 2313 B overage is reachable by trimming. A small conceded baseline move for the residual is expected and permitted, provided the route (a) trim is genuinely attempted first and the dated note entry records both.

VERIFY: REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/measure-eager-context.sh --check reports TOTAL at or under baseline_bytes; verify-deploy.sh --only-gate 20 PASSes; test-verify-deploy-context-budget.sh returns 13 passed / 0 failed; every relocated clause is confirmed present at its new non-eager home; and if a baseline move was conceded, the note carries a new dated entry recording the attribution, the trim attempted, and the rounding.

---

### 768. Port the test-suite git guard into core common.sh
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None

**Description**: Port the test-suite git guard into the core extension's shared test library (agent-system/extensions/core/scripts/lib/common.sh) so no deployed test can write a fixture identity into a real repository. Root cause, verified 2026-12-05: fixtures build a scratch repo as repo="$(mktemp -d -p "$WORKDIR")" and then run git -C "$repo" config user.email / user.name with a fixture identity; when the scratch dir is missing (e.g. the documented WORKDIR="$(common_test_workdir_init)" misuse deletes it), repo is empty and git -C "" acts on the current directory's repository. This leaked the fixture identity 'Test Suite' into the local .git/config of both ~/.config/nvim (where a test also committed a stray 'base' commit, 505fbe03f, 2026-11-28 14:21) and the sf1-engine repository, authoring every later commit there. The narrow fix in agent-system/extensions/git/scripts/tests/test-slice-greenness.sh's make_repo covers one helper only. The fix already exists in sf1-engine's own tracked copy (/home/benjamin/Projects/Sapience/sf1-engine, commit 13521526: extensions/core/scripts/lib/common.sh plus extensions/core/scripts/tests/test-common-git-guard.sh): a _common_test_git_guard function installed as git() only when the top-level sourcing script is test-*.sh, refusing (return 97, FATAL on stderr) an empty -C path and a repo-local user.name/user.email write (including --unset/--replace-all/--add) whose target git dir is outside $TMPDIR (else /tmp); reads and every other command pass through, and production scripts sourcing common.sh keep the real git. Port that function, its activation case, and its 8-case regression suite (which isolates by pointing TMPDIR inside its own WORKDIR so a broken guard can only touch scratch repos) into the source store; prove red-then-green once against the pre-change common.sh; run every suite across agent-system/extensions/*/scripts/tests that sets a fixture identity (git config user.name/user.email) and confirm zero false refusals (note: test-git-commit-scoped.sh needs more than 300s); then redeploy so each deployed .claude/scripts/lib/common.sh carries the guard (sf1-engine's deployed copy runs 215 tests and has no guard today). Landing target: agent-system/extensions/core/scripts/lib/common.sh and the new agent-system/extensions/core/scripts/tests/test-common-git-guard.sh.

---

### 757. Fix backlog prompt filter arg strlen
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None

**Description**: Fix backlog-prompt-filter.sh passing its proposals document as a command-line argument, which exceeds MAX_ARG_STRLEN and fails the filter closed on any mature backlog

LANDING TARGET. agent-system/extensions/core/scripts/backlog-prompt-filter.sh (source store; the deployed .claude/scripts/ copy is byte-identical and regenerates from it).

SYMPTOM. The script exits 2 with its own fail-closed message: "ERROR: backlog-prompt-filter.sh: internal jq error -- fail CLOSED: .../jq: Argument list too long". Because it fails closed, every caller then treats EVERY non-genuinely-new, non-scope-blind verdict as prompt-worthy, so the AskUserQuestion backlog-check prompt fires on spurious sub-0.11 semantic-score matches at every single task creation. The filter's entire purpose -- suppressing low-confidence noise so the common genuinely-new case stays friction-free -- is therefore inoperative.

ROOT CAUSE, measured. Around line 296 the jq invocation passes the proposals document by value:
  RESULT="$(jq -c -n \
    --argjson proposals "$PROPOSALS_DOC" \
    --slurpfile live_arr <(printf '%s' "$LIVE_DOC") \
    --slurpfile archive_arr <(printf '%s' "$ARCHIVE_DOC") \
    ...
The two --slurpfile arguments correctly use process substitution, so they pass a short /dev/fd path and have no size ceiling. --argjson does not: it places the whole JSON document in the argv array.

The binding limit is MAX_ARG_STRLEN, the PER-ARGUMENT cap, NOT ARG_MAX. On Linux MAX_ARG_STRLEN is fixed at 32 * PAGE_SIZE = 131072 bytes and is not configurable; ARG_MAX on the measuring machine was 2097152, i.e. sixteen times larger and never the constraint. Raising ulimit therefore CANNOT fix this, and anyone diagnosing it from the "Argument list too long" text alone will reach for that first and be misled.

MEASUREMENT that establishes the threshold. Taken in the BimodalLogic repository at 104 active_projects entries: the audit document produced by audit-task-proposals.sh measured 162344 bytes for one proposal and 150597 for another, against the 131072-byte per-argument cap. Both exceed it, and the filter failed on both. The script is thus permanently broken in that repository and in any repository whose audit document passes roughly 128 KiB -- which scales with the size of the backlog, so every repository reaches it eventually and none recovers on its own.

SUGGESTED FIX, not prejudged. Pass the proposals document the same way its two siblings in the same invocation already do, via --slurpfile with process substitution, then read $proposals_arr[0] where the program body currently reads $proposals; or write it to a temp file and --slurpfile that. Either removes the argv ceiling. Whichever is chosen, audit the same file (and its siblings under extensions/core/scripts/) for any other --argjson or --arg whose value is a whole document rather than a scalar, since this defect class is latent wherever that pattern appears.

WORTH CONSIDERING during planning. The fail-closed posture is correct and should be kept -- it is what kept this defect merely noisy instead of silently admitting duplicate tasks. But the failure was invisible as a defect for as long as it has existed, because a fail-closed filter and a filter that is merely conservative look identical from the caller's side. A regression test that feeds the script a document comfortably above 131072 bytes and asserts exit 0 would make a recurrence visible; consider whether the fail-closed branch should also distinguish "the filter could not run" from "the filter ran and found everything prompt-worthy" in what it reports to its caller.

VERIFICATION. The script exits 0 and emits well-formed prompt_worthy_verdicts and counts on an audit document above 131072 bytes (reproduce by running audit-task-proposals.sh in a repository with a backlog of ~100 active projects, or by synthesising a document of that size). A task creation whose verdicts are all low-score no longer fires the backlog-check prompt. Existing behaviour on small documents is unchanged.

CONFIRMING CONTRAST, same script and same caller, only document size differing. In this repository the audit document for this very proposal measured 15972 bytes, below the 131072 cap, and the filter exited 0 and rendered its counts correctly (corroborated 0, weakly_corroborated 5, uncorroborated 45, prompt_worthy 0). In BimodalLogic at 104 active projects the documents measured 150597 and 162344 bytes, above the cap, and the same script exited 2 on both. Size is the only variable, which is what makes MAX_ARG_STRLEN rather than anything in the jq program the cause.

---

### 756. Report per-slice gate greenness at /slice proposal time, before any ref is built
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 748, Task 750, Task 752
- **Research**: [756_slice_greenness_anticipated_at_proposal/reports/01_slice-greenness-at-proposal.md]
- **Plan**: [756_slice_greenness_anticipated_at_proposal/plans/01_slice-greenness-at-proposal.md]
- **Summary**: [756_slice_greenness_anticipated_at_proposal/summaries/01_slice-greenness-at-proposal-summary.md]

**Description**: /slice evaluates greenness only AFTER each build: STEP 5 runs slice-greenness.sh per built slice. Nothing at proposal time tells the operator which slices will be red, so a division that cannot be green is approved and built before anyone learns it. TWO PARTS. (a) STEP 3/STEP 4 must state explicitly when greenness is UNVERIFIABLE in the current repository because `verification_scope.project_gates`/`closing_gate` is undeclared, instead of that surfacing later as a post-build exit-20 skipped-no-command report. (b) STEP 4's proposal table must report, per proposed slice, which declared gates would be red given `coupled_generated_surfaces` trigger matches, so the division can be revised BEFORE any ref is built -- the existing STEP 4 prompt family already offers approve / adjust bar / revise / cancel, and the report belongs beside the table those arms act on.

MEASURED EVIDENCE, from the proof-mode series in repository BimodalLogic (7 slices, pull requests 13-19, branch dev/m7-ladder-continuation against origin/main): every slice was approved and built with slice-greenness.sh skipped for want of a declared closing gate. The coupling that was never declared: module moves invalidate FormalSystem.lean (gate `lake exe mk_all --lib FormalSystem --check`), typst/generated/*.typ (gate typst-sync-check.sh, measured MISMATCH_COUNT=4), scripts/module-invariants-manifest.txt (gate check-module-invariants.sh C6, measured 11 unreachable live modules absent from the manifest; C5 separately measured 5 unresolved module paths in non-specs markdown plus 7 allowlist entries no longer occurring), and README `Last verified:` stamps (gate readme-lint.sh, measured 21 new stale dates on pull request 14 and 22 at the series tip). CONSEQUENCE: the repository-level slice at the top of the series ended up owning every regeneration, so pull requests 13-18 are red BY CONSTRUCTION; making them individually green would require all seven slices to each carry current copies of those same generated files, which guarantees conflicts on every future cascade and spreads each slice's ownership into its siblings' territory -- observed concretely as the top slice's own diff going from 31 to 52 files once the README restamps landed there.

MEASURED ABSENT 2026-12-03: zero occurrences of "greenness", "verification_scope" or "coupled_generated" among the project_name values in the global specs/state.json active_projects, so the proposal-time reporting surface is NEW SURFACE, not a repair of existing reporting.

WHAT IS ALREADY BUILT AND MUST NOT BE REBUILT: slice-greenness.sh itself, its per-slice `check --only <id>` form, its exit-20 skipped-no-command report, the `verification_scope`/`coupled_generated_surfaces` declaration schema in context/standards/repo-level-declarations.md, and the STEP 4 approve / adjust bar / revise / cancel prompt family. This record adds proposal-time REPORTING over those existing mechanisms; it does not add a new gate, a new refusal, or a new declaration schema.

RELATIONSHIP TO TASK 748, WHICH MUST NOT BE RESTATED: 748 owns the "offer to create a preparation task" prompt arm and explicitly leaves "the trigger conditions for 'preparation required'" to be defined. A division that leaves derived artifacts stale in every slice but the last IS such a trigger condition, so this record's part (b) output is the natural feed into 748's trigger definition. Do not re-implement 748's prompt arm here; do not define 748's trigger set here beyond supplying this one condition's signal.

NOT IN SCOPE, DELIBERATELY: declaring `verification_scope.project_gates` or `coupled_generated_surfaces` in any consumer repository. BimodalLogic declares neither, and context/formats/plan-format.md records `coupled_generated_surfaces` as declared by NO repository at all -- hence "provably inert everywhere it runs today". The BimodalLogic declaration is a separate, repo-local record the operator files from that repository with `/meta --local`, since a declaration's edit target is that repo's own project-root .claude-extensions.json.

MUST NOT RE-LITIGATE: task 749 (coherence governs slice boundaries, size is descriptive). This record is about gate greenness, never about slice size; an over-bar slice remains not a defect and the size bar remains descriptive reporting.

DONE WHEN: STEP 3/STEP 4 state the unverifiable-greenness condition explicitly at proposal time when the repository declares no closing gate; STEP 4's proposal table carries a per-slice predicted-gate-status column derived from `coupled_generated_surfaces` trigger matches; the existing STEP 4 prompt arms are unchanged in count and meaning; and scripts/tests/test-slice-series.sh covers both the undeclared-repository path and the declared-with-predicted-red path.

SOURCE STORE IS THE EDIT TARGET: resolve `.extensions.git.source_dir` and edit there; never hand-author under any `.claude/**` deploy tree, and redeploy afterwards under the bounded-wait idiom.

BATCH NOTE: this record shares write territory (commands/slice.md, scripts/slice-series.sh, scripts/tests/test-slice-series.sh) with tasks 748, 750 and 752. The backlog audit classed 750 and 752 as path-exact matches and 748 as a superset, with semantic scores of 0.043, 0.036 and 0.028 respectively -- path-identical, semantically distinct. All four are batch candidates for a single /orchestrate invocation, serialized rather than excluded.

AUDIT DISPOSITION, ALREADY DECIDED AT THE CONFIRMATION GATE -- DO NOT RE-OPEN: the backlog audit returned `superset-of-open` 748 slice_preparation_task_offer (shared: commands/slice.md, scripts/tests/test-slice-series.sh), `duplicate-of-open` 750 slice_recut_with_open_pull_request (exact, all three paths), and `duplicate-of-open` 752 slice_next_series_order_fallback (exact, all three paths); corroboration counts corroborated 3, weakly_corroborated 4, uncorroborated 45; passes.mechanical true, passes.semantic true. The user reviewed these and chose "new record, serialized with 748" over folding into 748.

ADDITIONAL, INDEPENDENT DELIVERABLE -- STEP 4a COMMITS THE PLAN IT WRITES. This part is deliberately NOT part of the greenness-reporting work above; it shares only the file. Do not blend the two narratives, and do not let either block the other.

THE LEAK (measured, repository sapience-app, session sess_1796445130_a3a940): STEP 4a of /slice --plan allocates a series_id, writes the approved candidate document to <plan_dir>/<series_id>.json, and STOPS, printing "next: commit and review the plan". The commit is left to the operator. plan_dir resolves via batch_admission_slice_plan_dir to the declared slice_plan_dir or the documented default .slice-plans -- which context/standards/repo-level-declarations.md defines as a TRACKED, repo-root-relative directory, deliberately never under specs/.orchestration/. The orchestrator's own state territory is exactly (specs, .claude-extensions.json, .memory), so a written-but-uncommitted slice plan sits outside it by construction.

THE CONSEQUENCE, MEASURED TWICE: the next /orchestrate invocation in that repository refused batch-wide at its first cycle-plan call. Second incident, the one that produced this record: a single dirty path, .slice-plans/release-line-1.json (+4/-185, a re-plan against a newly merged target), cost a one-task invocation its entire run -- pre-dispatch review reported 0 findings across all eleven classes, queue-check exited 0, and the refusal landed only after session mint, session-register and queue-register, so Move 4 and Move 5 both had to run for a run that could never dispatch. Note that the same two writers sit in one library: batch-admission-lib.sh resolves slice_plan_dir AND owns the state-territory constant that excludes it.

THE FIX: STEP 4a commits the plan file it just wrote, as its own scoped commit, via scripts/git-commit-scoped.sh with an explicit single-file pathspec -- never a directory or glob pathspec, per rules/git-workflow.md's over-staging prohibitions. The printed next-step line must then stop telling the operator to commit something that is already committed; it keeps the "review the plan, or edit it and re-run /slice --plan" guidance and drops the commit instruction. Research must settle three things before implementation: (i) whether the commit belongs on both the fresh-plan and the overwrite-an-already-matched-plan paths that STEP 4a names, or only the former; (ii) what the commit message convention is for a non-task-scoped artifact under rules/git-workflow.md's System Operations table, which has no slice row today; and (iii) whether a commit failure must leave STEP 4a's own "plan written" success line intact (the plan file is on disk either way) or must be reported as a partial outcome.

ALTERNATIVE CONSIDERED AND REJECTED, DO NOT REOPEN: moving slice_plan_dir inside the orchestrator state territory, so an uncommitted plan is exempt rather than committed. Rejected because repo-level-declarations.md defines slice_plan_dir as a tracked repo-root directory ON PURPOSE -- a division plan is a reviewable deliverable the operator reads and edits, not orchestrator runtime state -- and because the exemption would hide every future uncommitted plan rather than commit it.

NOT THIS RECORD'S CONCERN: how admission RESPONDS to a dirty tree it finds. That is owned separately and is being changed to a non-blocking warning with a cause guess; this record removes one cause, it does not touch the response. The two are independent -- closing this leak is worth doing even once the response is a warning, because a committed plan is the correct end state regardless.

AUDIT DISPOSITION FOR THIS ADDITION, ALREADY DECIDED AT THE CONFIRMATION GATE -- DO NOT RE-OPEN: proposed as its own record slice_plan_write_commits_itself, the backlog audit returned four subset-of-open verdicts all sharing exactly agent-system/extensions/git/commands/slice.md -- 748 slice_preparation_task_offer (0.028), 750 slice_recut_with_open_pull_request (0.044), 752 slice_next_series_order_fallback (0.033) and this record (0.026) -- with corroborated 4, weakly_corroborated 4, uncorroborated 47, passes.mechanical true, passes.semantic true. Path-identical, semantically distinct. The user reviewed these and chose to fold the fix into this record rather than file a fifth slice.md task.

DONE WHEN, FOR THIS PART: /slice --plan leaves no uncommitted file behind in slice_plan_dir on either of STEP 4a's write paths; the printed next-step line no longer instructs a commit that already happened; the commit uses an explicit single-file pathspec through git-commit-scoped.sh; and a fixture pins that a /slice --plan run followed immediately by a dirty-tree check finds slice_plan_dir clean.

---

### 755. State merging explicitly in pr-prohibition.md instead of leaving it inferable from rationale
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: Task 754

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/rules/pr-prohibition.md (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in the file landing under agent-system/**; both are permitted here in specs/**.

pr-prohibition.md scopes itself to agents not being able to "create pull requests, merge requests, or push to remote repositories". "Merge requests" there is the GitLab noun for the pull-request OBJECT -- i.e. creation -- so MERGING an existing pull request is nowhere named in its Prohibited Operations list. Its four numbered clauses cover pull-request/merge-request creation, pushing, submitting or altering a review or comment, and autonomous /slice invocation. Merging is absent from all four.

The consequence is concrete and was observed: an agent asked to merge a verified-green pull request had to INFER the prohibition from the Rationale section's "deployment-adjacent operations that require human judgment" and from the absence of any grant form, rather than reading it stated. That inference is fragile in both directions -- a different agent could as easily have inferred that merging, being unlisted, was permitted.

Add an explicit numbered clause giving merging's disposition and its scoped grant exception, matching whatever the /please merge-grant task actually implements, including the narrow --admin condition (grantable only when the sole unmet requirement is an approval the author cannot self-supply). Cover the four further operations that task adds (pull-request base retargeting, deleting a merged remote branch, closing a pull request without merging, and approving a pull request), and record the disposition of the approve operation per that task's finding on whether the existing gh_review grant class already reaches it.

Follow the file's established shape: each numbered clause states the prohibition, lists the concrete command spellings it covers, and carries its "**Scoped exception**" paragraph naming the grant class and the enforcing guard. Keep the note that the block holds in every extension load state where that is true.

WHY THIS WAITS ON THE MECHANISM TASK: the rule text must describe what was built, not what was proposed. The predecessor's final grant-form shape and the exact narrow --admin condition it implements are what this clause has to state.

BACKLOG AUDIT: covered-by-closed against remove_merge_command, git_extension_extraction and please_command_rule_and_docs -- all CLOSED. No open task collides with this file_scope.

---

### 754. Extend the /please grant mechanism to authorize pull-request merges and four further remote-write operations
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: None

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. The targets span TWO extensions -- git (agent-system/extensions/git) and core (agent-system/extensions/core) -- so do not assume a single source_dir; resolve each via .claude-extensions.json's source_dir. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

MOTIVATING CASE, measured not hypothetical. Pull request 12 in benbrastmckie/BimodalLogic was verified ready to merge -- CI run 47019215817 reported 10 of 11 gates PASS, the single FAIL (readme-lint.sh) being pre-existing on main and NOT a required status check, and the API reported mergeable=MERGEABLE. An agent still could not merge it. main's protection sets required_approving_review_count=1 with NO required_status_checks at all; reviewDecision=REVIEW_REQUIRED with 0 reviews; a pull-request author cannot self-approve. The merge needed the CLI merge subcommand with --merge --admin (enforce_admins=false, user has admin=true). The user was away from their computer and explicitly asked the agent to run it; the agent declined because no /please grant form covers a merge. Verified, ready work stalled on the user's physical presence. That is the gap to close.

SCOPE.

(1) A merge grant form inside /please -- single-use and HMAC-signed exactly as the push grants are. Bind the grant to pull-request number, head SHA, and merge method (merge/squash/rebase). Head-SHA binding is load-bearing, not decorative: a grant minted against one head must not authorize a merge after new commits land. Merge method must be bound too, because squash-vs-merge is not cosmetic in a stacked pull-request series -- a squash replaces the head commit's SHA and breaks every descendant slice's ancestry.

(2) --admin branch-protection bypass is GRANTABLE BUT NARROWLY, which is the user's decision on the central judgement call. It is authorized ONLY when the sole unmet requirement is an approval the pull-request author cannot self-supply. The sanctioned wrapper must inspect branch protection and reviewDecision at execution time and REFUSE when anything else is unmet -- a failing required status check, a merge conflict, a requested change, a draft pull request. The point is to cover the shape of the motivating case without becoming a general override of whatever main requires. Do not implement unconditional bypass; do not implement categorical exclusion.

(3) A guard blocking an ungranted merge, analogous to how guard-git-push.sh blocks an ungranted push, plus a sanctioned wrapper analogous to scripts/git-push-granted.sh. KNOWN WEAKNESS TO DESIGN AGAINST, recorded in this repo's own knowledge: the PreToolUse guard for pushes matches on the RAW TEXT of the Bash tool's command string, not on resolved git state. A merge guard built the same way inherits the same evasion surface -- CLI aliases, variable indirection, and a direct REST call (PUT against the /repos/{owner}/{repo}/pulls/{n}/merge endpoint) which never contains the CLI subcommand spelling at all. Match on the API endpoint shape as well as the CLI spelling.

OBSERVED DEMONSTRATION OF (3), recorded while this task was being created: writing this very description through a shell heredoc was BLOCKED by the existing guard-gh-write.sh hook, which pattern-matched prose text describing an approve subcommand as if it were an actual submission attempt and refused fail-closed on an unresolvable target. Two findings for research, both from one event: the raw-text matcher produces false positives on documentation as well as false negatives on indirection, and both failure directions are properties of the same design choice.

(4) Grant forms for four further operations, all four selected by the user:
- pull-request base retargeting (the CLI edit subcommand with --base) -- needed to restack a slice series; came up concretely while weighing whether to extract pull request 18 from its stack
- deleting a merged remote branch (low risk, commits already on the base; natural companion to a merge grant)
- closing a pull request without merging (reversible, but a visible state change others may react to)
- approving a pull request (the CLI review subcommand with the approve flag) -- FIRST CONFIRM, do not assume: the existing `review <owner/repo> <number>` grant (class gh_review, in core/hooks/guard-gh-write.sh) may already reach approve. Also confirm that GitHub's self-approval refusal makes it useless for the author's own pull request, which is exactly the motivating case. Report the finding either way rather than silently adding a redundant form.

CONSTRAINTS FROM THE CLOSED remove_merge_command RECORD -- both verified live, and both are hard:

- please-grant.sh's own header comment reads "Recognises exactly three literal prompt prefixes -- /please, /tag, /pr". That record deliberately narrowed it from four by removing /merge. The new capability MUST be a grant form INSIDE /please (e.g. `merge <number>`), and MUST NOT resurrect a /merge prompt prefix. If the header's count changes, change it honestly; do not add a fourth prefix.

- Three test files assert /merge's absence deliberately: test-milestone-review-handoff.sh lines 188 and 195, and test-orchestrate-conclusion-roadmap.sh line 505. That record's phase-5 handoff states these must NOT be touched. Do not weaken or delete them to make a new grammar pass.

- please-grant.sh:83 carries a mint arm shared between `merge` and `pr` (`if [ "$MINT_SOURCE" = "merge" ] || [ "$MINT_SOURCE" = "pr" ]`). That record CORRECTED its own plan here mid-flight: deleting that arm as written would have broken /pr minting. Read that arm before editing near it.

WHY THE CLOSED remove_merge_command RECORD IS NOT A CONTRADICTION, recorded so the next reader does not have to re-derive it: the /merge that record removed CREATED a pull request and was superseded by /slice. This task adds the ability to MERGE AN EXISTING pull request. Different operation, opposite direction.

BACKLOG AUDIT: both this proposal and its companion rule task returned covered-by-closed against remove_merge_command, git_extension_extraction and granted_push_sets_upstream_tracking -- all three CLOSED. The remove_merge_command relationship is resolved as non-blocking for the reason recorded immediately above. No open task collides with this file_scope.

---

### 752. Give ss_cmd_next a series-order fallback when no slice id matches a milestone id
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 750
- **Research**: [752_slice_next_series_order_fallback/reports/01_next-series-order-fallback.md]
- **Plan**: [752_slice_next_series_order_fallback/plans/01_next-series-order-fallback.md]
- **Summary**: [752_slice_next_series_order_fallback/summaries/01_next-series-order-fallback-summary.md]

**Description**: THE GAP. /slice STEP 4 explicitly admits a hand-authored plan whose slices are not one-per-milestone, in its own words, "whenever check passes". But ss_cmd_next (agent-system/extensions/git/scripts/slice-series.sh; the deployed copy reads at lines 1103-1135) walks roadmap_milestones in array order and tests `.slices[] | select(.id == $id)` against the milestone id LITERALLY. A plan whose slice ids are content names therefore passes check and then cannot be driven: next reports `NEXT <mid> declared=no state=-`, and /slice STEP 5's declared=no branch instructs the operator to stop without building. check passes; next cannot drive it. MEASURED ABSENT 2026-12-01: zero occurrences of "ss_cmd_next", "declared=no" or "milestone id" in the global TODO, so this is new surface, not a repair.

THE RESOLVED DESIGN DECISION, ruled by the operator 2026-12-01: the fallback triggers at DOCUMENT LEVEL -- only when NO slice id in the series document matches ANY open roadmap_milestones id. A milestone-keyed plan therefore keeps today's selection behaviour byte-identical; only a wholly content-keyed plan takes the new path. The per-milestone alternative (fall back whenever the specific milestone next would name has no matching slice) was considered and REJECTED, because it silently changes selection for a plan that mixes milestone-keyed and content-keyed ids. Do not implement the rejected reading.

MEASURED OBSERVATION that motivated it, from repository BimodalLogic on branch dev/m7-ladder-continuation against origin/main: 465 commits, 789 diff paths, 296 assignable after the standing specs/** holdback. A hand-authored 8-slice plan passed check clean (assigned=296 unassigned=0 in_two_slices=0) and then stalled at `NEXT M4 declared=no`. The milestone-derivation route was measured and is NOT a workaround for this case: of the eight open milestones (M4, M7, M12, M8, M9, M1, M10, M11) only M4 evaluates ready -- the rest refuse with member_partial_or_blocked or member_not_done -- so STEP 4's drafter would emit exactly ONE slice; M4's member file_scope union is 182 paths of which only 156 are on the branch, leaving 137 branch paths unassigned and 26 scope paths absent from the branch. The branch shape that forces the fallback (an accumulation spanning two CLOSED milestones plus two active ones) is ordinary, not pathological.

DONE WHEN: ss_cmd_next selects the first non-merged slice in series order when no slice id in the document matches any open roadmap_milestones id, leaving milestone-keyed selection byte-identical otherwise; /slice STEP 5's declared=no branch text is corrected, since it currently tells the operator that "a fresh STEP 4 draft is what continuing needs" -- an instruction that becomes wrong once the fallback exists; and scripts/tests/test-slice-series.sh covers BOTH the fallback path and the unchanged milestone-keyed path.

SCOPE DISCIPLINE -- MUST NOT: do not re-litigate the size bar, the over-bar advisory demotion, or the STEP 4 prompt arms. Those are owned by open records slice_coherence_governs_amendment and slice_preparation_task_offer respectively. This record owns one thing: the next-selection fallback and the STEP 5 text that documents it.

SOURCE STORE IS THE EDIT TARGET: resolve .extensions.git.source_dir and edit there; never hand-author under any .claude/** deploy tree, and redeploy afterwards under the bounded-wait idiom.

== BATCH NOTE ==

The declared dependency edge onto slice_recut_with_open_pull_request is a territory-serialization edge over an IDENTICAL file_scope, not a logical prerequisite. That record already carries exactly this kind of edge onto slice_preparation_task_offer, so the resulting chain serializes all three /slice code records on one write territory. They are batch candidates for a single /orchestrate invocation, serialized rather than excluded.

---

### 750. Define re-cutting a slice that already has an open pull request
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 748
- **Research**: [750_slice_recut_with_open_pull_request/reports/01_slice-recut-open-pr-disposition.md]
- **Plan**: [750_slice_recut_with_open_pull_request/plans/01_recut-open-pr-disposition.md]

**Description**: Reslicing is often in order while pull requests are still open. MOST OF THIS IS ALREADY BUILT AND MUST NOT BE REBUILT: slices[].state covers proposed/built/pushed/open/merged; a content-based merged test recognises a squash merge; ss_resolve_unmerged_base resolves a base among unmerged declared dependencies; the derived base is re-derived when a dependency merges; a "continue <series_id>: n of m merged" resume path exists; and a stale plan already prints "Stale plan: re-run /slice --plan to update it before continuing." THE GAP is the open-pull-request case: what happens to a slice already in state "open" when --plan re-cuts the series so that slice's path set changes or it ceases to exist. DONE WHEN: the disposition is defined and implemented -- whether an open slice can be re-cut at all, what the operator is told when a re-cut would invalidate an open pull request, and how the already-merged prefix stays excluded from a fresh cut without being re-reviewed; and the suite covers it. CONSTRAINT: /slice must not close, reopen, or push to a pull request itself; every forge action remains the operator's, per the push and PR prohibition. SOURCE STORE IS THE EDIT TARGET: resolve .extensions.git.source_dir and edit there; never hand-author under any .claude/** deploy tree, and redeploy afterwards under the bounded-wait idiom.

== GROUNDING ALREADY ESTABLISHED -- DO NOT RE-DERIVE ==

The three originally reported defects (hub-file fusion, order_cycle misdiagnosis, closed-milestone selection) were all properties of review-stack-prepare.sh, which has been DELETED OUTRIGHT from the source store; the copy that produced those measurements is a stale deploy artifact in another repository dated 2026-11-25. The current builder (agent-system/extensions/git/scripts/slice-series.sh) has ZERO occurrences of union-find or shared_paths grouping. Do not reintroduce or repair any of that.

== BATCH NOTE ==

This record shares write territory with the sibling record slice_preparation_task_offer (agent-system/extensions/git/commands/slice.md and scripts/tests/test-slice-series.sh). The declared dependency edge onto it is a territory-serialization edge, not a logical prerequisite: the two are batch candidates for a single /orchestrate invocation, serialized rather than excluded.

---

### 749. Record that coherence governs slice boundaries and size is descriptive
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 747

**Description**: The operator ruled 2026-12-01 that slice boundaries are governed by natural coherence boundaries, and that the size bar is descriptive reporting only, never a gate: a coherent unit is never split to get under it, and an over-bar slice is not a defect. THE MECHANISM IS ALREADY ADVISORY AND THIS RECORD MUST NOT RE-LITIGATE IT: the over-bar-without-reason condition has already been demoted from a refusal to an advisory, commands/slice.md line 325 states that an over-bar slice is never a reason check or build refuses, and the interactive approve / adjust bar / revise / cancel sign-off is already built at STEP 4 recording a replaced bar as "chosen at prompt". What is unrecorded is the CRITERION: the decision record still frames the bar as the governing test with a recorded-reason escape, rather than as a report subordinate to coherence. DONE WHEN: a dated cross-document amendment note is applied to the size-bar decision in specs/decisions/slice-command-one-path-to-review.md stating the coherence-governs criterion -- an amendment note on the decision the record OWNS, never a competing record and never page-level version language; and task 655 (branch_aware_orchestration_and_squash_landing), which consumes the bar-as-refusal semantics, is reconciled with the amended criterion. The separate requirement that no slice absorb unrelated work still binds in full: relaxing size is not a licence to fuse.

NOTE FOR THE PLANNER: task 655 should gain a dependency edge onto THIS task rather than the reverse, since the criterion must land before 655 consumes it. That edge is therefore NOT declared as a dependency of this record.

---

### 747. Bash-to-TypeScript port pipeline: study the sf1-engine port, design the translation extension, emit the work as a task batch
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: None

**Description**: Bash-to-TypeScript port pipeline: study the sf1-engine port, design the translation extension, emit the work as a task batch

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/** in /home/benjamin/.config/nvim, resolved via .claude-extensions.json's .extensions.<name>.source_dir. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via .claude/scripts/deploy-headless.sh using the bounded-wait idiom (context/patterns/external-process-wait.md, context/patterns/bounded-build-waiter.md) -- never an unbounded foreground wait. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description.

== WHAT THIS RECORD OWNS ==

Three phases, three distinct deliverables:

1. RESEARCH -- a grounded study of a real, in-flight Bash-to-TypeScript port, not an abstract treatment of porting.
2. PLAN -- the design of a "translation" ADD-ON extension layered over the existing typescript extension at agent-system/extensions/typescript.
3. IMPLEMENT -- emit the build work as a dependency-wired batch of task records in THIS repository, ready to orchestrate as a unit.

This record writes NO extension file itself. The extension is DESIGNED here and BUILT by the emitted batch.

== THE EVIDENCE BASE (RESEARCH PHASE) ==

Ground every finding in one real port. The subject is the repository at /home/benjamin/Projects/Sapience/sf1-engine, which is at this moment porting its own Bash orchestration kernel to TypeScript under sf1-v2/kernel/. That repository is a SEPARATE checkout from this one: read it READ-ONLY and never write to it, including never writing a scratch file inside it.

Read specifically:

- Its specs/1*_*/ task artifacts for the kernel module records -- reports, plans and summaries. Twenty-nine such directories exist as of this writing (103, 110, 132-154). These carry per-module research findings, phase plans, carried-vs-dropped reference-case lists, and measured figures. specs/151_kernel_outcome_recovery/plans/01_kernel-outcome-recovery.md is the 193-case list named under question 2 below; specs/143_*, specs/144_*, specs/145_*, specs/147_* and specs/149_* reports each carry their own carried/dropped classifications.
- Its git history on the integration branch (currently integration/work). Each plan phase is one commit with a conventional message of the form "task {N} phase {P}: {name}", so real phase granularity, commit size and ordering are recoverable from the log rather than inferred from the plans' intentions.
- vision/decisions/task-engine-architecture.md -- the architecture record. This carries the layering discipline and the per-module gate.
- sf1-v2/diagnostics/checks/k-lints/module-map.json -- the module map. NOTE: this is NOT at sf1-v2/kernel/module-map.json; the map lives under the diagnostics lint tree, and sf1-v2/kernel/README.md (around line 89) and sf1-v2/diagnostics/README.md (around line 329) both point at it. Verify the path before citing it; it may have moved again.
- The shell/native seam: the SHELL_OPERATIONS list, which shrinks as modules land. Live sites are sf1-v2/kernel/src/engine/index.ts, sf1-v2/kernel/src/engine/shell/kernel.ts, sf1-v2/kernel/src/engine/README.md, and sf1-v2/kernel/test/engine/shell-kernel.test.ts.
- The per-module READMEs under sf1-v2/kernel/src/**, plus sf1-v2/kernel/README.md.
- sf1-v2/diagnostics/ -- the k-tier check battery, benchmark bands and coverage gate (checks/, gate-verdict.sh, baseline.json, known-failing.json, budgets.json under sf1-v2/kernel/bench/, history.jsonl). This is the worked example of how a port verifies equivalence with the scripts it replaces.

== THE FIVE QUESTIONS THE RESEARCH MUST ANSWER CONCRETELY ==

Q1. WHAT DOES A REPEATABLE PORT PIPELINE LOOK LIKE, STAGE BY STAGE, from a Bash script plus its Markdown contract to a typed module with tests, benchmarks, a case list and a gate? Derive the stages from what those records ACTUALLY DID, including what went wrong -- not from what a clean methodology would prescribe. Account for each of these failure modes, every one observed in that port:
  - Declared file_scope naming the wrong module directory names, so every research round had to emit a corrected scope.
  - Missing sibling ordering edges, discovered only at admission time.
  - Architecture-record and task-description divergence, with research agents repeatedly ruling "record over description".
  - Shared registration files -- one benchmark-registration module and one diagnostics README that every module must edit -- serializing a seven-task batch to width one.
  - Per-task closing gates dominating wall time: code phases of two to seven minutes against closing-gate phases of fifty to seventy.
State for each whether the pipeline design prevents it, detects it, or merely tolerates it.

Q2. HOW SHOULD EQUIVALENCE WITH THE REPLACED SCRIPT BE ESTABLISHED AND RECORDED? Study how those records enumerated reference cases from the shell test suites and classified them CARRIED vs DROPPED WITH A REASON PER DROPPED CASE. One module's list ran to 193 cases over seven suites: 126 carried, 67 dropped. Reconcile that figure against the artifact itself rather than restating it. Then study the shell/native seam that lets both implementations run side by side during cutover, and how an operation actually moves across it -- what has to be true for SHELL_OPERATIONS to lose an entry.

Q3. WHAT BELONGS IN THE TRANSLATION EXTENSION ITSELF -- skills, agents, context files, rules, scripts. Consider at minimum:
  - A port-research skill.
  - A port-planning skill that SIZES PHASES TO SURVIVE A DROPPED DISPATCH.
  - A port-implementation skill.
  - A case-list / equivalence contract.
  - A module-layering lint.
  - Context files covering the shell-to-typed idiom mapping: argument parsing; exit-code conventions; jq pipelines becoming typed data; flock becoming a typed lock; and the subprocess-spawning policy question of WHICH LAYER IS ALLOWED TO START A PROCESS.

Q4. HOW THE ADD-ON COMPOSES WITH THE EXISTING typescript EXTENSION. That extension's manifest declares dependencies: ["core"], task_type "typescript", and provides agents (typescript-research-agent, typescript-implementation-agent), skills (skill-typescript-research, skill-typescript-implementation), rules (typescript-rules.md), context (project/typescript, contracts), scripts (typescript-verify.sh plus its test), hard_contracts, keyword_overrides, merge_targets, and a verification-stage lifecycle hook at scripts/typescript-verify.sh. Settle what the add-on REUSES versus what it must ADD, and whether it declares typescript as a manifest dependency -- noting that dependencies auto-load silently, with circular detection and a depth limit of five.

Q5. WHAT THE AGENT SYSTEM ITSELF GOT WRONG WHILE DRIVING THE PORT, and which failures are fixable in the extension versus only in core. Named candidates, each observed:
  - Scope declared before research can know it.
  - proposed_file_scope feedback that UNIONS rather than REPLACES, so a corrected scope keeps the wrong entry alongside the right one.
  - Phase-blind collision admission that defers a PLAN-phase dispatch behind a sibling IMPLEMENTATION, even though a planner writes only under specs/.
  - Gates whose fixed timeouts and benchmark bands make them LOAD DETECTORS rather than correctness checks.
  - Transport-death accounting that charges a dropped dispatch to the work-cycle budget because the agent had already written its early metadata.
For each, rule extension-fixable or core-only, with grounds. A core-only ruling is a finding, not a deferral -- name it as such.

== THE DESIGN (PLAN PHASE) ==

The plan must specify the extension concretely enough to build from, with no design decisions left to the implementer:

- The manifest.json: name, version, dependency declaration, provides keys, any keyword_overrides for routing a port task by description, any lifecycle hooks, and any merge_targets.
- A PER-FILE INVENTORY: every skill, agent, context file, rule and script, each with its purpose in one line and its real source-store path under agent-system/extensions/<name>/.
- The routing-table entries the extension merges into the command tables and the context index (EXTENSION.md merge source, index-entries.json, opencode-agents.json where applicable).

== THE TASK BATCH (IMPLEMENT PHASE) ==

Emit the build work as task records in THIS repository, with dependency edges, so the batch can be orchestrated as a unit.

- Use the sanctioned creation path: scripts/state-write.sh with its audit-evidence gate, and scripts/update-task-status.sh --depends-on-add (or the edge_only preflight pair) for edges. NEVER hand-author specs/state.json or specs/TODO.md.
- --depends-on-add requires an operation/target pair resolving to the task's CURRENT status as a no-op replay; a not_started task takes `preflight <N> edge_only`.
- Run the backlog-reconciliation audit over the emitted proposals, as the multi-task creation standard requires (docs/reference/standards/multi-task-creation-standard.md, context/patterns/backlog-reconciliation.md), and carry its verdicts into the writes via --audit-verdict with each verdict's proposal.id set to the slug the write will use.
- Declare each emitted task's file_scope FROM THE DESIGN, not guessed -- and name shared registration files EXPLICITLY, since the research will have established that undeclared shared files are what serialized the batch being studied.
- Order the batch so shared-file contention is an explicit SEQUENCE OF DEPENDENCY EDGES rather than a chain of admission deferrals.

== PRIOR ART WORTH READING FIRST ==

Three closed records in this repository, cited by slug:

- slice_build_task_set -- the same shape as this record's implement phase: a record that produced a proposal packet, audit verdicts and a foreground runbook for a set of successor records and their edges (six successors, sixteen edges). Read how it structured that output, and note that its own summary records record-creation as owed by a FOREGROUND step rather than by the dispatched agent.
- file_scope_declaration_hygiene_remediation and narrow_coarse_file_scope_declarations -- both bear directly on the scope-declaration failure mode in Q1 and Q5. RECONCILE their findings with what the sf1-engine port independently hit, rather than rediscovering them.

== SCOPE BOUNDARIES ==

- This record writes no file under agent-system/extensions/**.
- Do not modify anything in the sf1-engine repository. It is read-only evidence.
- This record's file_scope declares specs/TODO.md and specs/state.json, which every task-creating record must write. It therefore collides in admission with the open records migrate_mis_sited_agent_system_tasks, migrate_mis_sited_agent_system_task_delta and delete_memory_extension_and_repoint_refs. DO NOT BATCH IT WITH THOSE THREE. The backlog audit's duplicate-of-open / subset-of-open / overlaps-open verdicts against those three are mechanical shared-path artifacts at semantic scores of 0.003-0.017, not subject-matter conflicts; no dependency edge is declared onto any of them.

== VERIFICATION ==

- The research report answers all five questions with citations to SPECIFIC files and commits in the evidence base, and states explicitly anything it could not verify rather than smoothing it over.
- The plan's per-file inventory is complete enough that each emitted task names real paths.
- Every emitted task validates: scripts/validate-state.sh passes, each has a non-null title and a declared file_scope, and the dependency graph is acyclic.
- The emitted batch's edges are present in specs/state.json, verified by READING IT BACK -- not by trusting the write's exit code.

---

### 745. Rule on the agent-system / core-agent-system topic boundary and document it or fold the split
- **Status**: [RESEARCHED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Research**: [745_topic_boundary_ruling_and_roster_docs/reports/01_topic-boundary-ruling.md]

**Description**: Rule on the agent-system / core-agent-system topic boundary and document it or fold the split

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (resolve via .claude-extensions.json). Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description.

THE GAP, MEASURED 2026-11-29. Two topics carry 68 of this repository's 107 active tasks between them -- agent-system at 40 and core-agent-system at 28 -- and no file anywhere under agent-system/** or the deployed .claude/context/** states what distinguishes them. A grep for the literal string "core-agent-system" across agent-system/ and .claude/context/ returns ZERO hits: the topic exists only as a value in specs/state.json's active_topics array and on individual task entries. Re-run that grep before acting; a single documenting sentence added since this was measured changes the shape of the work.

WHY THIS IS NOT COSMETIC. context/formats/task-order-format.md's "Topic Taxonomy" section states that topics are project-specific with no global hardcoded taxonomy, and that each project defines its own by adding a topic field per task plus an optional active_topics array for render order. That is the correct general rule and is NOT the defect. The defect is that this repository exercised that freedom twice for what may be one concept, and left no record of the intended distinction -- so every subsequent topic assignment is a guess, the two topics' tasks are visibly near-identical in shape (single-fix validator, gate, waiter-contract and lint items appear in both), and ROADMAP.md's own progress note already describes the undivided bucket as "still mixed".

RULE ON ONE OF THREE DISPOSITIONS, WITH GROUNDS. Do not assume which is correct; the evidence is the 68 task records themselves.
  (a) A REAL boundary exists and is simply undocumented -- e.g. core names what ships in the core extension while agent-system names the orchestration layer built on it, or one is source-store work and the other deploy-consumer work. If so, state the rule and classify every one of the 68 against it, reporting any record that resists classification rather than forcing it.
  (b) The split is STALE -- it tracked a distinction that no longer holds, or one topic was introduced as a rename that never completed. If so, fold one into the other and update active_topics plus every affected task entry.
  (c) The boundary is real but drawn in the WRONG PLACE, in which case name the correct line and the records that must move across it.
A BULK VERDICT IS NOT ACCEPTABLE OUTPUT for the classification half of (a) or (c): the ruling is per record where a record's siting is in question, each with its grounds.

LANDING TARGET. context/formats/task-order-format.md's "Topic Taxonomy" section, extended with this repository's own topic roster and the boundary rule chosen above -- OR, if disposition (b) is ruled, the same section recording that the roster is flat with a stated reason the split was folded. context/patterns/topic-assignment-pattern.md is the secondary target: its three assignment modes and its Mode C path heuristic table both currently route by file path alone and name neither topic, so whichever disposition is ruled, that heuristic must be made consistent with it or explicitly recorded as deliberately path-only.

SCOPE BOUNDARY. This record owns the topic roster's own coherence and its documentation. It does NOT own the milestone division of the undivided roadmap bucket, which the roadmap store's own aim field already assigns to a /roadmap run, and it does NOT re-decide the general no-global-taxonomy rule in task-order-format.md, which is correct as written. If the ruling implies a change to manage-topics.sh's behaviour rather than only to prose, say so and scope that change explicitly rather than widening silently.

VERIFICATION.
- A grep for each topic name across agent-system/** resolves to a stated rule, not zero hits.
- Every one of the 68 records either sits under a topic the documented rule places it in, or is named in the deliverable as an exception with grounds.
- specs/state.json's active_topics array and the documented roster agree exactly, with no topic present in one and absent from the other.
- manage-topics.sh's own suite passes, and deploy-headless.sh completes with verification clean.

---

### 730. Make the Sapience capture/activation coupling seed once instead of asserting forever, so the app panel and the local CLI become a genuine two-way pair.
- **Status**: [PARTIAL]
- **Task Type**: meta
- **Topic**: sapience
- **Dependencies**: None
- **Research**: [730_sapience_capture_coupling_seed_if_absent/reports/01_capture-coupling-seed-if-absent.md]
- **Plan**: [730_sapience_capture_coupling_seed_if_absent/plans/01_capture-coupling-seed-if-absent.md]
- **Summary**: [730_sapience_capture_coupling_seed_if_absent/summaries/01_capture-coupling-seed-if-absent-summary.md]

**Description**: Edit target: the sapience extension's source store at `agent-system/extensions/sapience/` (resolve via `.claude-extensions.json`'s `.extensions.sapience.source_dir`), never a deployed `.claude/**` copy.

The problem, already diagnosed — research verifies rather than re-derives it: `process_capture_set()` in `scripts/setup-sapience-mcp.sh` (authoring-time lines ~352-385) has an asymmetric steady-state check. For `value=on` it returns early only when the exact-path state is already `enabled`, so a `disabled` entry is treated as drift and overwritten with `on` at the next session start. The vendor client's own `capture_sync()` in `upload.py` is already fully bidirectional — it GETs `/v1/capture`, adopts the panel's edit when `panel_at` is newer, then POSTs the machine's own capture map back with `'from': 'machine'` — so app-to-local and local-to-app both already work, arbitrated by timestamp. The hook's re-assertion is the only thing defeating that, making extension activation silently outrank the app panel for any loaded repository.

The change: in the `on` branch, skip whenever the exact-path entry is anything other than `absent` — seed an entry only when none exists, and never overwrite an existing `enabled` or `disabled` entry. Keep `capture_state_for_path`'s exact-path (never longest-prefix) lookup exactly as it is; that distinction is load-bearing and documented in the script's own header.

OWNER DECISIONS (settled, not open for research): (a) the `off` branch stays asserting — unloading the extension still disables capture, since unloading is an unambiguous stop and is the safe direction. (b) Accept that a repository whose entry was deliberately turned off stays off across a reload of the extension, because the entry still exists; re-enabling is then an explicit action (the CLI, the app panel, or the companion keymap task). Document this rather than engineer around it.

Also in scope: update the hook-coupling test cases in `scripts/tests/test-sapience-mcp-registration.sh` (authoring-time capture-coupling cases 66-71 and writer capture-set cases 56-61) to assert seed-if-absent semantics, including the specific case that an existing `disabled` entry is left untouched for an active repository. Update the "Capture/Activation Reconciliation" subsection of `context/project/sapience/domain/per-repo-scoping.md`: its claim that routing writes through the vendor CLI means "no second writer exists to disagree with it" holds for byte-level serialization but not for intent, and the intent conflict is what this change resolves — state the new precedence plainly, as a dated amendment to the ruling that subsection owns. If an `index-entries.json` entry tracks that file's `line_count`, update it.

Cross-repository handover, not an edit: `~/.dotfiles/docs/sapience.md`'s "Adding a repository" section states "Turning capture off for a repository whose extension stays loaded therefore does not hold — unload the extension instead", which this change falsifies. That file lives in a different repository, so record the needed correction as an owner handover record under this task rather than editing it from here.

Done when an active repository with a `disabled` exact-path entry is left untouched across a session start, a repository with no entry still acquires one enabled, unloading still disables, the test suite passes, and `per-repo-scoping.md` states the new precedence.

---

### 729. Generalize cslib's /vet into a repo-agnostic standards-conformance gate in core
- **Effort**: large (3-6 hours)
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 728

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/{core,cslib}/** (resolve .extensions.core.source_dir / .extensions.cslib.source_dir from <project-root>/.claude-extensions.json; both are under /home/benjamin/.config/nvim/agent-system/extensions/ on this filesystem). Never hand-author under .claude/**, a gitignored disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md. REDEPLOY afterwards via deploy-headless.sh under the bounded-wait idiom (context/patterns/external-process-wait.md Rule 1). No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted in this description and elsewhere in specs/**.

=== THE CAPABILITY, AND WHY CORE LACKS IT ===

The cslib extension's /vet -- cslib/commands/vet.md (182 lines), cslib/skills/skill-cslib-vet/SKILL.md (405 lines) and cslib/agents/cslib-vet-agent.md (486 lines) -- implements a post-implementation standards-conformance gate that core has no equivalent of. Given one or more task numbers, it resolves each task's changed .lean files from git history, runs the repository's CI verification pipeline, checks the changed files against the repository's root standards documents, presents the violations it found for interactive selection, and creates scoped fix tasks behind a single approval gate. It is deliberately orthogonal to the task lifecycle: it changes no task status and operates on a task in any status.

Core's /review is not this. /review reviews code via code-reviewer-agent (or scout-agent for a brief); it does not gate a specific task's diff against the repository's own declared standards, and it does not emit fix tasks. The gap is real and the implementation to close it already exists -- in the wrong place, for one repository.

=== WHY IT BELONGS IN CORE, NOT LEAN ===

Nothing in the workflow is Lean-specific except the changed-file filter (.lean) and the particular CI commands run. The shape -- task numbers -> changed files from git history -> run the repo's checks -> compare against the repo's standards docs -> interactive violation selection -> scoped fix tasks -> commit -- is domain-neutral. Siting it in lean would deny it to every non-Lean repository that deploys this agent system and has standards documents of its own.

`slice_greenness_check_repo_agnostic` is the methodological precedent: a capability that existed only as a repo-local tool in one consuming repository, lifted into core. Follow its route.

=== WHAT HAS TO CHANGE ===

1. The hardcoded repository root. /home/benjamin/Projects/cslib is written literally throughout all three files, in command bodies, skill stages and agent instructions. Parameterize on $CLAUDE_PROJECT_DIR.

2. The literally-named standards documents. The command names cslib's four: CONTRIBUTING.md, NOTATION.md, ORGANISATION.md, CODE_OF_CONDUCT.md. Replace with discovery, so a repository is vetted against the standards documents it actually has. The BimodalLogic repository, for instance, has CONTRIBUTING.md, NOTATION.md and ORGANISATION.md at root plus docs/development/LEAN_STYLE_GUIDE.md -- overlapping but not identical, and the style guide is not at root.

3. The CI pipeline. cslib's seven-step order (cache get, build, checkInitImports, lint, lint-style, test, mk_all, shake) is one repository's. Decide whether the per-repo pipeline belongs in a repo-level declaration -- see core/context/standards/repo-level-declarations.md, which already carries `derived_artifact_probes` as a repo-declared `check_command` precedent -- or whether it is discovered from the repository's own CI workflow or verify script. The decision and its grounds are part of the deliverable. Note that the postflight boundary standard forbids build/verification commands in postflight except via a narrowly-scoped repo-declared `check_command`; a vet command is NOT a postflight body, so it carries no such restriction, but the declaration mechanism it should reuse is the same one.

4. The changed-file filter. .lean is cslib's. Make it a per-repo or per-invocation concern.

5. What cslib keeps. After the port, cslib retains only its own standards-document list and CI order as overrides, plus whatever genuinely cslib-specific violation classes its agent checks. The three large files collapse to a thin override, and cslib/manifest.json and cslib/index-entries.json are updated to match.

=== DESIGN QUESTIONS DELIBERATELY NOT PRE-DECIDED ===

- Whether the generalized command keeps the name /vet or takes one that reads less like cslib jargon.
- Whether the agent is a new vet-agent in core or whether core's existing code-reviewer-agent absorbs the role with a standards-conformance mode.
- Whether standards-document discovery is a fixed candidate list, a repo-level declaration, or a glob with a precedence order.
- Whether the fix-task creation path reuses the multi-task creation standard's components directly or keeps /vet's own lighter approval picker.

A dispatch is expected to settle these with recorded grounds, not to pick silently.

=== SEQUENCING ===

This task depends on the lint/CI promotion task: that task edits cslib/manifest.json and cslib/index-entries.json, which this one also rewrites, and it establishes what the lean extension knows about CI pipelines -- which informs how much of the pipeline knowledge this task needs to carry itself.

This is a design-and-port task, not a file move. It is sized Large deliberately.

=== DONE WHEN ===

A repo-agnostic standards-conformance gate is live in core with no hardcoded repository path and no literally-named standards document; its CI-pipeline and changed-file-filter sources are declared or discovered, with the mechanism's grounds recorded; cslib's three files are reduced to its own overrides with manifest and index updated; the four deliberately-open design questions are each settled with recorded grounds; and deploy-headless.sh reaches RESULT=landed_verify_clean.

---

### 728. Promote the Mathlib lint/CI toolchain cluster from cslib into the lean extension
- **Effort**: medium (1-3 hours)
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 530, Task 734

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/{lean,cslib}/** (resolve .extensions.lean.source_dir / .extensions.cslib.source_dir from <project-root>/.claude-extensions.json; both are under /home/benjamin/.config/nvim/agent-system/extensions/ on this filesystem). Never hand-author under .claude/**, a gitignored disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md. REDEPLOY afterwards via deploy-headless.sh under the bounded-wait idiom (context/patterns/external-process-wait.md Rule 1). No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

=== THE MEASURED GAP ===

The lean extension has no coverage of the Mathlib lint/CI toolchain. Verified by grep across the whole of agent-system/extensions/lean/: `lake shake` -> no hits. `lake lint` -> no hits. `lint-style` -> no hits. `docBlame` / `simpNF` / `unusedSectionVars` / `dupNamespace` -> no hits. "environment linter" -> no hits. `mk_all` -> two incidental mentions only (domain/sentence-translation-contract.md, patterns/plan-authoring-gate-collisions.md). `cache get` -> present only in comparator and version-management contexts, never as a build-cache model.

Consuming repositories already run exactly that toolchain. In the BimodalLogic repository, lakefile.toml sets `lintDriver = "batteries/runLinter"` and `weak.linter.mathlibStandardSet = true` (with a documented `weak.linter.unicodeLinter = false` opt-out), and .github/workflows/ci.yml runs `lake exe mk_all --lib FormalSystem --check`, `lake exe lint-style`, and `lake lint` against scripts/nolints.json. That repository also has its own `lake exe checkInitImports` executable for FormalSystem.Init. So the extension that drives every Lean dispatch there knows nothing about the gates its own work must pass.

The material already exists, written and tested, in the cslib extension. cslib declares `dependencies: ["core", "lean", "literature"]`, so anything promoted into lean is inherited by cslib and the cslib copy becomes redundant.

=== WHAT TO PROMOTE, AND THE EDIT EACH ONE NEEDS ===

Paths are relative to agent-system/extensions/.

1. cslib/context/project/cslib/standards/lint-prevention-rules.md -> lean/context/project/lean4/standards/
   REQUIRED CORRECTION, do not promote as-is: its Rule 3 reads "Declaration names MUST use lowerCamelCase (no underscores)". That contradicts cslib's own mathlib-style.md in the same extension ("Theorem names use lowercase with underscores: `foo_bar_baz`"), and it misstates Mathlib's `defsWithUnderscore` linter, which targets defs and instances, not theorems. Promoted unchanged it would instruct agents to rename theorems in a Mathlib-style tree. Narrow Rule 3's scope to the declaration classes the linter actually covers. Rules 1 (docstrings/docBlame), 2 (defLemma), 4 (verify `@[simp]` before adding/simpNF), 5 (minimal section variables/unusedSectionVars), 6 (namespace instances/topNamespace) and 7 (no redundant qualified names/dupNamespace) are generic and sound as written.

2. cslib/context/project/cslib/tools/linters.md -> lean/context/project/lean4/tools/
   Keep the three-category taxonomy: syntax linters run during `lake build`; environment linters run via `lake lint` or an editor `#lint`; text linters run via `lake exe lint-style`. Strip the Cslib/Init.lean shake-comment specifics and the cslib-specific disabled-linter table; state per-repo opt-outs as something the consuming repo declares rather than a fixed list. The taxonomy is load-bearing, not decoration: it is precisely why BimodalLogic's own `unicodeLinter` opt-out comment has to spell out that a text linter never runs during a build and is read only by `lake exe lint-style`.

3. cslib/context/project/cslib/tools/build-cache-strategy.md -> lean/context/project/lean4/operations/ (beside the existing long-builds.md)
   Keep the cache-key model: the Mathlib cloud cache is keyed on the lean-toolchain version AND the lake-manifest.json Mathlib commit, and both must match or `lake exe cache get` reports a miss and falls back to a full Mathlib recompile. Keep the invalidation triggers and the time table. Drop the upstream/fork-divergence worktree strategy -- that is a contribute-to-an-upstream-library concern, not generic Lean operations.

4. cslib/context/project/cslib/tools/lake-commands.md -> merge into lean/commands/lake.md, or land as a new file under lean/context/project/lean4/tools/; the siting is the implementer's call, recorded with its grounds.
   Keep the command inventory and its "when to use" column; drop the Cslib.lean / Cslib.Init specifics. `lake shake` is NOT in BimodalLogic's CI: include it as advisory import-minimization tooling, never as a gate.

5. PARTIAL promotion: cslib/context/project/cslib/standards/citation-conventions.md -> lean/context/project/lean4/standards/
   The mechanics are generic Mathlib-documentation convention: the BibKey display format `* [A. Author, *Title*][BibKey], location`, `## References` last inside the module docstring after Main definitions / Main results / Notation / Implementation notes, and references.bib hygiene (no duplicate keys, alphabetical order). BimodalLogic has references.bib at its root, so this lands on real substrate. BUT its BibKey-case claim must NOT be promoted as stated: cslib uses CamelCase (`Blackburn2001`) as a deliberate project choice, while BimodalLogic's keys are lowercase (`brastmckie2026construction`, `gabbay1994`, `burgess1982`) -- the Mathlib convention. State the key-case convention as per-repo, or an agent reading this will mass-rename an existing bibliography. Drop cslib's legacy-pattern conversion table and its "Current State" section, both of which describe one library's migration state.

=== ALSO IN SCOPE ===

- Update lean/manifest.json's `provides.context` and lean/index-entries.json for every promoted file.
- Delete or re-point the cslib copies, given the cslib -> lean dependency edge, and update cslib/manifest.json and cslib/index-entries.json to match. Any cslib file that cross-references a promoted path (mathlib-style.md, ci-pipeline.md, hard-mode-selection.md, reuse-first.md, notation-conventions.md, contributing-standards.md all reference one or more of them) must be re-pointed, not left dangling.
- Remove the "Literature Fidelity" and "Vacuous Definitions (PROHIBITED)" sections from cslib/rules/cslib.md: both are verbatim duplicates of sections in lean/rules/lean4.md, which cslib already inherits through its dependency on lean.

=== EXPLICITLY OUT OF SCOPE ===

These stay cslib-specific and MUST NOT be promoted. Each is keyed to Foundations/, Cslib.Init, cslib's three-notation-option scheme, or cslib governance: patterns/reuse-first.md, domain/notation-conventions.md, domain/project-organization.md, domain/contributing-standards.md, standards/mathlib-style.md, domain/hard-mode-selection.md, patterns/proof-structure.md, patterns/lint-fix-wave-assignment.md. cslib/rules/cslib-lint-fix.md also stays: its lint-driven targeting is useful but its activation keywords and `cd ~/Projects/cslib` commands are repo-bound, and re-siting it is not this task's scope.

=== THE PER-REPO PARAMETERIZATION IS THE WHOLE RISK ===

Three of the five files carry a claim true of one repository and false of another: the disabled-linter table, the BibKey case, and whether `lake shake` is a gate. Promoting any of them unparameterized puts repository-specific content into the shared source store -- the exact defect the open record `repo_specific_content_in_shared_source_store` exists to clean up for four other files. Follow that record's per-file route convention: for each claim, choose explicitly between stating it as a per-repo declaration and dropping it, and record the grounds that settled the choice.

=== DONE WHEN ===

Four files (plus the partial fifth) are live under agent-system/extensions/lean/, each with its stated correction applied; lean/manifest.json and lean/index-entries.json list them; the cslib copies are gone or re-pointed with no dangling cross-references and cslib's own manifest/index updated; the two duplicated sections are out of cslib/rules/cslib.md; every per-repo claim is parameterized or dropped with its grounds recorded; and deploy-headless.sh reaches RESULT=landed_verify_clean.

---

### 722. Port retained tests, verify, and retire the himalaya tree
- **Status**: [NOT STARTED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 721

**Description**: Port only the tests that cover carried-over UI modules, verify the new surface headless, then delete the himalaya tree and clear its stale references.

EDIT TARGET: Neovim Lua configuration under lua/neotex/plugins/ in this repository. These are deliverable Lua config paths, NOT .claude/** and NOT an agent-system source store -- the source-store/deploy-boundary rule does not apply to this record, and this repository is the correct siting because every path in file_scope exists on its own filesystem.

=== DECISION AND RATIONALE ===

Replace the Himalaya-CLI-backed local email plugin with yousefakbar/notmuch.nvim (v0.5.0 Sep 2026, last commit 2026-10-23, 83 stars, pure Lua). The local plugin is ~46k lines across 128 files built against Himalaya CLI v1.2.0; the CLI has since moved toward JSON/REPL/MCP consumers and broken compatibility repeatedly -- v2.0.0 removed `account configure`, which this plugin calls, and removed built-in OAuth/keyring; a 3.0.0 changelog entry dated 2026-11-25 renames `--json` keys to camelCase. The official pimalaya/himalaya-vim is 30 commits and its README asks for new maintainers.

=== SUBTREE SIZES, MEASURED 2026-11-25 ===

ui/ 10,185 lines / 17 files; test/ 12,468 / 51; data/ 4,793 / 7; core/ 3,863 / 13; commands/ 3,326 / 8; features/ 2,551 / 7; sync/ 2,188 / 5; config/ 1,983 / 6; utils/ 1,880 / 7; setup/ 1,157 / 2; migrations/ 394 / 1.

=== STANDING CONSTRAINT (applies to every record in this series) ===

The ~/.dotfiles email wrapper binaries (email-census, email-classify, email-unsubscribe-extract, email-archive-confirmed, email-delete-confirmed) and the aerc querymap review flow MUST keep working untouched; aerc remains the fallback client. The backing stack stays mbsync + notmuch + msmtp with the maildir at ~/Mail (Gmail and Logos accounts), declared in ~/.dotfiles/modules/home/email/.

=== USER'S EXPLICIT SCOPE REQUIREMENT ===

PRESERVE AND IMPROVE the UI developed in the himalaya tree. The UI layer is salvaged and re-pointed at the adapter; this is NOT a clean-slate adoption of notmuch.nvim's own buffers.

=== BACKLOG AUDIT (audit-task-proposals.sh, 2026-11-25) ===

No genuine duplicate and no closed-task coverage. Every verdict returned is low-confidence noise against unrelated agent-system records (max semantic 40-46%, zero shared paths) -- the known weak-predicate false-positive class. This is the first email-client record in the backlog; nothing else in it touches lua/neotex/plugins/tools/himalaya/ or a notmuch surface.

=== AIM ===

Port the retained tests, verify the new email surface, and retire the himalaya tree. This is the record that actually deletes the old code, and it does so only after verification passes.

=== TESTS ===

From the 51-file, ~12,468-line himalaya/test/ tree, port ONLY the tests covering UI modules actually carried over. Drop those covering the removed CLI-coupled layers -- a test for a deleted layer is not evidence of anything. The port manifest's preserve list is the criterion.

=== VERIFICATION ===

Confirm the new surface loads and functions under nvim --headless, asserted against observed behaviour rather than inferred from a return value. Verification precedes deletion, not the reverse.

=== RETIREMENT ===

Then, and only then: delete lua/neotex/plugins/tools/himalaya/ and lua/neotex/plugins/tools/himalaya-plugin.lua, and clear stale himalaya references from the config docs and READMEs.

=== REGRESSION CHECK (required, not optional) ===

Confirm the ~/.dotfiles email wrapper binaries and the aerc querymap review flow still work untouched. This is the negative control for the whole series and must be asserted, not assumed.

=== DONE WHEN ===

The retained tests pass; the new surface loads headless; the himalaya tree and its plugin entry point are gone with no dangling references in docs or READMEs; and the wrapper binaries plus aerc flow are demonstrably unaffected.

---

### 721. Rewire the leader-m email keymaps and which-key surface
- **Status**: [NOT STARTED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 720

**Description**: Reconcile the shared <leader>m prefix now that the Himalaya bindings are gone, and register the notmuch UI entry points as one coherent email group.

EDIT TARGET: Neovim Lua configuration under lua/neotex/plugins/ in this repository. These are deliverable Lua config paths, NOT .claude/** and NOT an agent-system source store -- the source-store/deploy-boundary rule does not apply to this record, and this repository is the correct siting because every path in file_scope exists on its own filesystem.

=== DECISION AND RATIONALE ===

Replace the Himalaya-CLI-backed local email plugin with yousefakbar/notmuch.nvim (v0.5.0 Sep 2026, last commit 2026-10-23, 83 stars, pure Lua). The local plugin is ~46k lines across 128 files built against Himalaya CLI v1.2.0; the CLI has since moved toward JSON/REPL/MCP consumers and broken compatibility repeatedly -- v2.0.0 removed `account configure`, which this plugin calls, and removed built-in OAuth/keyring; a 3.0.0 changelog entry dated 2026-11-25 renames `--json` keys to camelCase. The official pimalaya/himalaya-vim is 30 commits and its README asks for new maintainers.

=== SUBTREE SIZES, MEASURED 2026-11-25 ===

ui/ 10,185 lines / 17 files; test/ 12,468 / 51; data/ 4,793 / 7; core/ 3,863 / 13; commands/ 3,326 / 8; features/ 2,551 / 7; sync/ 2,188 / 5; config/ 1,983 / 6; utils/ 1,880 / 7; setup/ 1,157 / 2; migrations/ 394 / 1.

=== STANDING CONSTRAINT (applies to every record in this series) ===

The ~/.dotfiles email wrapper binaries (email-census, email-classify, email-unsubscribe-extract, email-archive-confirmed, email-delete-confirmed) and the aerc querymap review flow MUST keep working untouched; aerc remains the fallback client. The backing stack stays mbsync + notmuch + msmtp with the maildir at ~/Mail (Gmail and Logos accounts), declared in ~/.dotfiles/modules/home/email/.

=== USER'S EXPLICIT SCOPE REQUIREMENT ===

PRESERVE AND IMPROVE the UI developed in the himalaya tree. The UI layer is salvaged and re-pointed at the adapter; this is NOT a clean-slate adoption of notmuch.nvim's own buffers.

=== BACKLOG AUDIT (audit-task-proposals.sh, 2026-11-25) ===

No genuine duplicate and no closed-task coverage. Every verdict returned is low-confidence noise against unrelated agent-system records (max semantic 40-46%, zero shared paths) -- the known weak-predicate false-positive class. This is the first email-client record in the backlog; nothing else in it touches lua/neotex/plugins/tools/himalaya/ or a notmuch surface.

=== AIM ===

Rewire the leader-m email keymaps and the which-key surface.

=== WHAT TO RECONCILE ===

1. Free the <leader>m slots the removed Himalaya bindings held: f (change folder) and S (full sync).

2. Keep the existing bindings in lua/neotex/plugins/tools/mail.lua working: aerc (<leader>me), sync (<leader>mN) and notmuch-search (<leader>mn).

3. Register the new notmuch UI entry points in lua/neotex/plugins/editor/which-key.lua as ONE coherent email group, not two overlapping sets. The pre-existing split between the mail.lua bindings and the himalaya bindings is the specific defect this record closes.

=== CONSTRAINT ===

Per this repository's Neovim conventions, every vim.keymap.set call this record adds or edits carries a desc.

=== DONE WHEN ===

No <leader>m binding points at a removed Himalaya surface; the three retained bindings still work; and which-key renders a single email group covering both the retained wrappers and the new notmuch UI.

---

### 720. Port the preserved email UI layer onto the notmuch adapter
- **Status**: [NOT STARTED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 719

**Description**: Re-point the preserved sidebar, envelope list, message reader, compose and draft UI modules at the notmuch adapter, and make the improvements the Himalaya CLI made awkward.

EDIT TARGET: Neovim Lua configuration under lua/neotex/plugins/ in this repository. These are deliverable Lua config paths, NOT .claude/** and NOT an agent-system source store -- the source-store/deploy-boundary rule does not apply to this record, and this repository is the correct siting because every path in file_scope exists on its own filesystem.

=== DECISION AND RATIONALE ===

Replace the Himalaya-CLI-backed local email plugin with yousefakbar/notmuch.nvim (v0.5.0 Sep 2026, last commit 2026-10-23, 83 stars, pure Lua). The local plugin is ~46k lines across 128 files built against Himalaya CLI v1.2.0; the CLI has since moved toward JSON/REPL/MCP consumers and broken compatibility repeatedly -- v2.0.0 removed `account configure`, which this plugin calls, and removed built-in OAuth/keyring; a 3.0.0 changelog entry dated 2026-11-25 renames `--json` keys to camelCase. The official pimalaya/himalaya-vim is 30 commits and its README asks for new maintainers.

=== SUBTREE SIZES, MEASURED 2026-11-25 ===

ui/ 10,185 lines / 17 files; test/ 12,468 / 51; data/ 4,793 / 7; core/ 3,863 / 13; commands/ 3,326 / 8; features/ 2,551 / 7; sync/ 2,188 / 5; config/ 1,983 / 6; utils/ 1,880 / 7; setup/ 1,157 / 2; migrations/ 394 / 1.

=== STANDING CONSTRAINT (applies to every record in this series) ===

The ~/.dotfiles email wrapper binaries (email-census, email-classify, email-unsubscribe-extract, email-archive-confirmed, email-delete-confirmed) and the aerc querymap review flow MUST keep working untouched; aerc remains the fallback client. The backing stack stays mbsync + notmuch + msmtp with the maildir at ~/Mail (Gmail and Logos accounts), declared in ~/.dotfiles/modules/home/email/.

=== USER'S EXPLICIT SCOPE REQUIREMENT ===

PRESERVE AND IMPROVE the UI developed in the himalaya tree. The UI layer is salvaged and re-pointed at the adapter; this is NOT a clean-slate adoption of notmuch.nvim's own buffers.

=== BACKLOG AUDIT (audit-task-proposals.sh, 2026-11-25) ===

No genuine duplicate and no closed-task coverage. Every verdict returned is low-confidence noise against unrelated agent-system records (max semantic 40-46%, zero shared paths) -- the known weak-predicate false-positive class. This is the first email-client record in the backlog; nothing else in it touches lua/neotex/plugins/tools/himalaya/ or a notmuch surface.

=== AIM ===

Port the preserved email UI layer onto the notmuch adapter, following the port manifest.

=== WHAT TO PORT ===

The preserved sidebar, envelope list, message reader, compose and draft modules, each re-pointed from its Himalaya-CLI call sites to the adapter. Carry over the sync-status display and the UI state model intact -- these are the parts the user built and wants kept.

=== WHAT TO IMPROVE ===

Three things the Himalaya CLI made awkward and notmuch makes natural: (a) thread-aware listing rather than flat envelope lists; (b) tag display in place of folder-only navigation; (c) multi-account views spanning the Gmail and Logos maildirs rather than one account at a time.

=== CONSTRAINT ===

Every data access goes through the adapter. If a UI module needs something the adapter does not expose, extend the adapter -- do not shell out from the UI module.

=== DONE WHEN ===

Every module on the port manifest's preserve list runs against the adapter with no residual Himalaya-CLI call site; the sync-status display and UI state model behave as before; and the three improvements above are present rather than deferred.

---

### 719. Install notmuch.nvim and build the notmuch data-layer adapter
- **Status**: [NOT STARTED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 718

**Description**: Add the notmuch.nvim plugin spec and write the single adapter module that replaces every Himalaya-CLI call the preserved UI layer makes.

EDIT TARGET: Neovim Lua configuration under lua/neotex/plugins/ in this repository. These are deliverable Lua config paths, NOT .claude/** and NOT an agent-system source store -- the source-store/deploy-boundary rule does not apply to this record, and this repository is the correct siting because every path in file_scope exists on its own filesystem.

=== DECISION AND RATIONALE ===

Replace the Himalaya-CLI-backed local email plugin with yousefakbar/notmuch.nvim (v0.5.0 Sep 2026, last commit 2026-10-23, 83 stars, pure Lua). The local plugin is ~46k lines across 128 files built against Himalaya CLI v1.2.0; the CLI has since moved toward JSON/REPL/MCP consumers and broken compatibility repeatedly -- v2.0.0 removed `account configure`, which this plugin calls, and removed built-in OAuth/keyring; a 3.0.0 changelog entry dated 2026-11-25 renames `--json` keys to camelCase. The official pimalaya/himalaya-vim is 30 commits and its README asks for new maintainers.

=== SUBTREE SIZES, MEASURED 2026-11-25 ===

ui/ 10,185 lines / 17 files; test/ 12,468 / 51; data/ 4,793 / 7; core/ 3,863 / 13; commands/ 3,326 / 8; features/ 2,551 / 7; sync/ 2,188 / 5; config/ 1,983 / 6; utils/ 1,880 / 7; setup/ 1,157 / 2; migrations/ 394 / 1.

=== STANDING CONSTRAINT (applies to every record in this series) ===

The ~/.dotfiles email wrapper binaries (email-census, email-classify, email-unsubscribe-extract, email-archive-confirmed, email-delete-confirmed) and the aerc querymap review flow MUST keep working untouched; aerc remains the fallback client. The backing stack stays mbsync + notmuch + msmtp with the maildir at ~/Mail (Gmail and Logos accounts), declared in ~/.dotfiles/modules/home/email/.

=== USER'S EXPLICIT SCOPE REQUIREMENT ===

PRESERVE AND IMPROVE the UI developed in the himalaya tree. The UI layer is salvaged and re-pointed at the adapter; this is NOT a clean-slate adoption of notmuch.nvim's own buffers.

=== BACKLOG AUDIT (audit-task-proposals.sh, 2026-11-25) ===

No genuine duplicate and no closed-task coverage. Every verdict returned is low-confidence noise against unrelated agent-system records (max semantic 40-46%, zero shared paths) -- the known weak-predicate false-positive class. This is the first email-client record in the backlog; nothing else in it touches lua/neotex/plugins/tools/himalaya/ or a notmuch surface.

=== AIM ===

Install yousefakbar/notmuch.nvim and build the notmuch data-layer adapter. This record owns the boundary; it does not touch UI modules.

=== WHAT TO BUILD ===

1. The lazy.nvim spec for yousefakbar/notmuch.nvim (Neovim 0.10+; requires notmuch and libnotmuch; optional w3m for inline HTML), following the packaging verdict from the port-manifest record.

2. The adapter module under lua/neotex/plugins/tools/notmuch/, exposing the surface the preserved UI layer calls instead of the Himalaya CLI: envelope listing, message read, thread and tag queries, draft save, send, flag operations, and folder/tag operations. Backed by notmuch.nvim's Lua API plus direct notmuch and msmtp invocations.

=== HARD BOUNDARY ===

The adapter is the SINGLE place that shells out to a mail binary. No UI module may invoke notmuch, msmtp or any other mail binary itself. This is the property that makes the remaining records tractable and must hold at the end of this one.

=== SYNC ===

Reuse the existing mail-sync wrapper and mbsync channels. Do NOT introduce a second sync path.

=== DONE WHEN ===

notmuch.nvim loads under the declared spec; the adapter answers every call in the port manifest's enumerated surface; and no path outside the adapter invokes a mail binary.

---

### 718. Audit the himalaya UI tree and settle the notmuch.nvim integration contract
- **Status**: [NOT STARTED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: None

**Description**: Measure which modules under the himalaya tree are portable, settle the open notmuch.nvim integration questions, and produce the port manifest the four downstream records implement against.

EDIT TARGET: Neovim Lua configuration under lua/neotex/plugins/ in this repository. These are deliverable Lua config paths, NOT .claude/** and NOT an agent-system source store -- the source-store/deploy-boundary rule does not apply to this record, and this repository is the correct siting because every path in file_scope exists on its own filesystem.

=== DECISION AND RATIONALE ===

Replace the Himalaya-CLI-backed local email plugin with yousefakbar/notmuch.nvim (v0.5.0 Sep 2026, last commit 2026-10-23, 83 stars, pure Lua). The local plugin is ~46k lines across 128 files built against Himalaya CLI v1.2.0; the CLI has since moved toward JSON/REPL/MCP consumers and broken compatibility repeatedly -- v2.0.0 removed `account configure`, which this plugin calls, and removed built-in OAuth/keyring; a 3.0.0 changelog entry dated 2026-11-25 renames `--json` keys to camelCase. The official pimalaya/himalaya-vim is 30 commits and its README asks for new maintainers.

=== SUBTREE SIZES, MEASURED 2026-11-25 ===

ui/ 10,185 lines / 17 files; test/ 12,468 / 51; data/ 4,793 / 7; core/ 3,863 / 13; commands/ 3,326 / 8; features/ 2,551 / 7; sync/ 2,188 / 5; config/ 1,983 / 6; utils/ 1,880 / 7; setup/ 1,157 / 2; migrations/ 394 / 1.

=== STANDING CONSTRAINT (applies to every record in this series) ===

The ~/.dotfiles email wrapper binaries (email-census, email-classify, email-unsubscribe-extract, email-archive-confirmed, email-delete-confirmed) and the aerc querymap review flow MUST keep working untouched; aerc remains the fallback client. The backing stack stays mbsync + notmuch + msmtp with the maildir at ~/Mail (Gmail and Logos accounts), declared in ~/.dotfiles/modules/home/email/.

=== USER'S EXPLICIT SCOPE REQUIREMENT ===

PRESERVE AND IMPROVE the UI developed in the himalaya tree. The UI layer is salvaged and re-pointed at the adapter; this is NOT a clean-slate adoption of notmuch.nvim's own buffers.

=== BACKLOG AUDIT (audit-task-proposals.sh, 2026-11-25) ===

No genuine duplicate and no closed-task coverage. Every verdict returned is low-confidence noise against unrelated agent-system records (max semantic 40-46%, zero shared paths) -- the known weak-predicate false-positive class. This is the first email-client record in the backlog; nothing else in it touches lua/neotex/plugins/tools/himalaya/ or a notmuch surface.

=== AIM ===

RESEARCH-FIRST. The terminus of this record is a PORT MANIFEST, not code.

=== WHAT TO MEASURE ===

For each module under lua/neotex/plugins/tools/himalaya/{ui,data,core,features,utils}, determine whether it is genuinely decoupled from the Himalaya CLI (and therefore portable) or CLI-coupled (and must be dropped). commands/, sync/, config/ and migrations/ are the PRESUMED-coupled set -- VERIFY this rather than assuming it; a presumption carried forward unverified is the failure mode to avoid here. Enumerate the concrete Himalaya-CLI call sites in every module judged portable, since those are exactly the lines the downstream records rewrite.

=== OPEN INTEGRATION QUESTIONS TO SETTLE ===

Against yousefakbar/notmuch.nvim: (a) what its Lua API actually exposes, module by module; (b) how it sends mail, and whether it can use the existing msmtp configuration unchanged; (c) how it handles the two-account Gmail/Logos maildir split under ~/Mail; (d) whether its WIP Telescope integration matters given this config already depends on telescope; (e) whether it is packaged in nixpkgs or must be declared as a lazy.nvim git dependency.

=== WHAT TO PRODUCE ===

A port manifest naming, for each preserved module: its path, its current Himalaya-CLI call sites, and the adapter surface it needs. Plus an explicit drop list with the verified reason each entry is CLI-coupled. Plus answers to (a)-(e) above, each grounded in a cited source rather than inference.

=== DONE WHEN ===

Every module under the five audited subtrees carries a preserve-or-drop verdict with evidence; the five integration questions are answered from the plugin's own source or docs; and the adapter surface the downstream records build is fully enumerated.

---

### 686. Create the per-batch worktree and batch branch when isolation is declared on
- **Status**: [HOLD]
- **Held**: 2026-11-23
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 669, Task 789, Task 809

**Description**: Create the per-batch worktree and batch branch when isolation is declared on

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree. Edit the mirrored path, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

ON HOLD AT CREATION, 2026-11-23, by operator direction: worktree isolation is deferred while the branch-and-PR workflow is built isolation-off first. This task exists so the deferred element is recorded rather than lost, and so the admission task has a named target to point its refusal message at. Do not dispatch it until the hold is lifted.

ORIGIN: this is the worktree-creation element carved out of the integration-branch admission task when that task was narrowed. The ruling it builds is specs/decisions/batch-worktree-isolation-and-task-squash-landing.md, sections "R2, amended" and "R5, amended", and built-mechanism verdict D3. Evidence: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_batch-worktree-squash-amendment.md, whose finding 4 gives the measured sparse-checkout recipe, and specs/decisions/external-worktree-harness-behaviour.md, the measurement of how the harness behaves with a worktree outside the project directory.

1. WORKTREE CREATION, only when `worktree_isolation` is `batch`: `git worktree add <dir> -b <batch-branch> <integration-branch>`, sited per R2, idempotent on resume (keyed on the batch record), sparse and excluding `specs/` wherever `specs/` is tracked. Nothing is cloned, hardlinked or symlinked in -- the hardlink-clone hazard class is what the two removal verdicts record, and this design must not reintroduce it.
2. BATCH RECORD FIELDS: add the batch-branch name and the absolute worktree path to the batch record the admission task registers. No script derives the worktree path; every consumer reads it from the record. The admission task is required to have made this an additive field write.
3. ADMISSION REFUSAL REMOVED: the admission task refuses loudly when `worktree_isolation` is declared `batch` while this machinery is absent. Removing that refusal is part of this task, not a separate cleanup, and the refusal's test must be replaced rather than deleted.
4. COMPOSITION: one worktree per invocation, never per dispatch or per task. Must compose with task-lock, the session registry, the orchestration queue and MAX_TASKS, and preserve the batching-by-default doctrine.
5. THE LANDING MECHANISM MAY HAVE MOVED. The landing task is required to rule how a reviewable unit is produced with no batch branch, and to record that ruling. Read it before planning: if it chose a plumbing-built per-batch ref, the batch branch this task creates may be redundant or may need to become that ref rather than a checkout. Reconcile rather than assume.

PREREQUISITES BEYOND THE EDGES: the two-root contract tasks and the batch-worktree cleanup task are held alongside this one and are its real companions. Lifting this hold without them produces a worktree no script is root-aware about.

VERIFICATION CRITERIA THIS TASK OWNS:
- A multi-task batch produces one worktree and one batch branch.
- A repository with isolation off is unaffected: no worktree, no batch branch, no behaviour change.

---

### 679. Sapience collaborator setup for plain claude code
- **Status**: [RESEARCHED]
- **Task Type**: meta
- **Topic**: sapience
- **Dependencies**: Task 677, Task 678, Task 682, Task 683, Task 730
- **Research**: [679_sapience_collaborator_setup_for_plain_claude_code/reports/01_sapience-collaborator-setup.md]

**Description**: Give a collaborator who does not use this extension picker a documented, minimal path to contribute to a linked project from Claude Code. The deployed .claude/ tree is a gitignored artifact of this loader, so a clone of a linked repo carries none of the Sapience wiring, and the Nix module, sops secrets, enforced hooks key and /nix/store paths in the MCP entry are specific to one machine. Territory: agent-system/extensions/sapience/ docs plus whatever in-repo files the path needs. Write and test the path: (1) the prerequisites (their own Sapience account and token, the vendor client at a version that resolves the link, accepted membership of the shared project); (2) MCP registration by `claude mcp add` or a committed .mcp.json that names no machine path and no secret; (3) the hooks a member needs for injection (session-start briefing, per-prompt context) as a settings snippet, and what they get with the MCP server alone and no hooks; (4) what in the repo is committed for everyone (.sapience/project.json and nothing else) versus per person; (5) a verify step that proves a write from their session lands in the project and a search returns project notes; (6) the same for a collaborator who does load this extension. State plainly which behaviours depend on the person's own configuration, since each collaborator wires injection their own way. Run the path once on a clean Claude Code profile and record the result. Done when a second person can follow the page from a fresh clone to a verified project note without help.

---

### 674. Build batch worktree cleanup, retention on partial batches, and orphan reporting in /refresh
- **Status**: [HOLD]
- **Held**: 2026-11-23
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 664, Task 673

**Description**: Build batch worktree cleanup, retention on partial batches, and orphan reporting in /refresh

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree. Edit the mirrored path, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

RULING THIS TASK BUILDS: specs/decisions/batch-worktree-isolation-and-task-squash-landing.md (the amending record). Read the sections named below before planning; they are cited, not restated, and the record wins over this description wherever the two differ. Evidence: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_batch-worktree-squash-amendment.md (the research report; if its task directory has been archived, find it by filename under specs/archive/).

STANDING CONSTRAINTS: (1) every behaviour built here must hold in a repository with isolation declared off (worktree_isolation undeclared or `off`), where no worktree and no batch branch exist; (2) add NO prose to skill-orchestrate/SKILL.md or commands/orchestrate.md, both of which sit at their byte ceilings -- mechanics go in scripts and the dispatch composer; (3) repo-agnostic: no literal branch name and no consumer-repo path in any deliverable; (4) git push and PR/MR creation stay prohibited for agents, guard-destructive-git.sh is respected, and git rebase -i is unavailable.

BUILDS: record sections "Cleanup and retention" and "Defects engaged" entry 1.

1. WHEN: only when every task of the batch has a recorded landing proof in the batch record. Never on an inferred verdict, never on an empty or nothing-to-land verdict. `git merge-tree --write-tree` equal to the integration tree is a necessary check and never by itself a proof.
2. REMOVAL PRECONDITION: in the worktree, `git status --porcelain --ignored` shows nothing outside a declared allowlist. `git worktree remove` does not refuse on ignored files (report finding 6), so a build product or report on an ignored path would otherwise be deleted silently. Define the allowlist and where it is declared.
3. REMOVAL: `git worktree remove` WITHOUT --force. A refusal is reported and the worktree stays.
4. BRANCH DELETION: `git branch -d` refuses a squash-landed branch as unmerged. Delete by compare-and-swap, `git update-ref -d <ref> <proven tip>`, against the tip recorded with the landing proof, so a branch that advanced after its proof cannot be deleted.
5. RETENTION: a task left [PARTIAL], [BLOCKED], failed or abandoned keeps worktree and branch for resume. A batch holding both landed and retained tasks keeps both.
6. /refresh LISTS batch records whose session is not live and whose worktree still exists. It REMOVES NOTHING.

Shares commands/refresh.md, skills/skill-refresh/SKILL.md and claude-refresh.sh with `refresh_tmp_sweep_pass`; order the two at admission rather than editing concurrently.

VERIFICATION CRITERIA THIS TASK OWNS (from the originating task's VERIFICATION block; each is owned by exactly one task):
- After a fully landed batch the worktree and branch are gone; after a partial one they remain.

---

### 672. Classify every remaining project-root consumer as code-root, state-root or both
- **Status**: [HOLD]
- **Held**: 2026-11-23
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 670

**Description**: Classify every remaining project-root consumer as code-root, state-root or both

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree. Edit the mirrored path, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

RULING THIS TASK BUILDS: specs/decisions/batch-worktree-isolation-and-task-squash-landing.md (the amending record). Read the sections named below before planning; they are cited, not restated, and the record wins over this description wherever the two differ. Evidence: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_batch-worktree-squash-amendment.md (the research report; if its task directory has been archived, find it by filename under specs/archive/).

STANDING CONSTRAINTS: (1) every behaviour built here must hold in a repository with isolation declared off (worktree_isolation undeclared or `off`), where no worktree and no batch branch exist; (2) add NO prose to skill-orchestrate/SKILL.md or commands/orchestrate.md, both of which sit at their byte ceilings -- mechanics go in scripts and the dispatch composer; (3) repo-agnostic: no literal branch name and no consumer-repo path in any deliverable; (4) git push and PR/MR creation stay prohibited for agents, guard-destructive-git.sh is respected, and git rebase -i is unavailable.

BUILDS: the remainder of the two-root audit, after the commit scripts and the hooks.

INPUT: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_two-root-consumers.tsv (one row per file with per-mechanism counts), plus the report's cross-check set and the agent, skill and command documents that invoke `.claude/scripts/` by relative path.

DO: classify every row as code-root, state-root, or both, and fix each consumer that resolves the wrong one under a batch worktree. Three resolution mechanisms behave differently (report finding 8): fixed-depth from the script's own location follows the path the script was invoked by and so yields the state root; `rev-parse --show-toplevel` follows the working directory; $CLAUDE_PROJECT_DIR is always the primary tree. A consumer that needs the code root and gets the state root must refuse loudly, never degrade to a warning.

TREAT THE REPORT'S COUNTS AS A HYPOTHESIS TO RE-DERIVE, not as a premise: it records 168 table rows, 26 further cross-check files (194 files) and 27 instruction documents. Re-run the enumeration at plan time and state the live counts. The report flags its own coverage gap: a consumer that reaches a root only through a sourced library function, with neither search token in its own file, matches neither pattern, and the instruction documents were counted by one pattern only. Close that gap by tracing the callers of the shared root resolvers (common_repo_root and its siblings), not by widening a grep.

The eight loaded extensions are in scope (core, lean, literature, sapience, email, nvim, nix, approvals); edit each extension's own source store. The file_scope below names only the shared resolvers known at creation; WIDEN it at plan time from the classification, file by file, never to a directory.

Expect to divide: if the classification shows more than one plan's worth of wrong-root consumers, split by extension or by resolution mechanism and record the split.

VERIFICATION CRITERIA THIS TASK OWNS: none of the originating task's running-behaviour criteria; its own criterion is stated in the body above.

---

### 671. Make the write-time and git-guard hooks two-root aware
- **Status**: [HOLD]
- **Held**: 2026-11-23
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 668, Task 669

**Description**: Make the write-time and git-guard hooks two-root aware

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree. Edit the mirrored path, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

RULING THIS TASK BUILDS: specs/decisions/batch-worktree-isolation-and-task-squash-landing.md (the amending record). Read the sections named below before planning; they are cited, not restated, and the record wins over this description wherever the two differ. Evidence: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_batch-worktree-squash-amendment.md (the research report; if its task directory has been archived, find it by filename under specs/archive/).

STANDING CONSTRAINTS: (1) every behaviour built here must hold in a repository with isolation declared off (worktree_isolation undeclared or `off`), where no worktree and no batch branch exist; (2) add NO prose to skill-orchestrate/SKILL.md or commands/orchestrate.md, both of which sit at their byte ceilings -- mechanics go in scripts and the dispatch composer; (3) repo-agnostic: no literal branch name and no consumer-repo path in any deliverable; (4) git push and PR/MR creation stay prohibited for agents, guard-destructive-git.sh is respected, and git rebase -i is unavailable.

BUILDS: record section "Defects engaged", entries 1 and 2 (the hook routes), and "Cleanup and retention" (its last bullet).

1. guard-destructive-git.sh evaluates the tree the command TARGETS. Today it judges safety from `git status --porcelain` in its own process directory with no handling of `cd` or `git -C` in the command text; the report observed it blocking commands aimed at a scratch repository because this repository's tree was dirty. The same logic in reverse allows a destructive command aimed at a dirty batch worktree whenever the primary tree is clean, which is a route back to the destructive-release defect.
2. While a batch record is live for the session, a write-time hook REFUSES an edit to a tracked non-state path under the primary root, naming the code root the edit should have targeted. This is the most likely failure in practice: an agent's working directory resets to the project directory on every Bash call and every relative path resolves there.
3. CLASSIFY the payload-path hooks and libraries the report's cross-check found: they resolve no root of their own and take a path from the hook payload or a caller (the report names validate-no-task-references.sh, validate-meta-write.sh, validate-state-sync.sh and the email extension's mail-guard.sh). A payload path inside an external worktree is outside the project directory; each hook must either handle it or refuse loudly, never pass silently. Deployed settings reference $CLAUDE_PROJECT_DIR in hook commands, so hooks resolve the primary tree whatever the worktree contains.

Depends on the harness measurement: what working directory and payload path a hook actually receives for a worktree file is measured there, not assumed here.

VERIFICATION CRITERIA THIS TASK OWNS (from the originating task's VERIFICATION block; each is owned by exactly one task):
- No script commits from the wrong root, and a wrong-root invocation refuses loudly -- the HOOK half (the commit-path half is owned by the commit scripts task).

---

### 670. Build the two-root contract in the dispatch composer and the commit scripts
- **Status**: [HOLD]
- **Held**: 2026-11-23
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 513, Task 536, Task 553, Task 567, Task 669

**Description**: Build the two-root contract in the dispatch composer and the commit scripts

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree. Edit the mirrored path, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

RULING THIS TASK BUILDS: specs/decisions/batch-worktree-isolation-and-task-squash-landing.md (the amending record). Read the sections named below before planning; they are cited, not restated, and the record wins over this description wherever the two differ. Evidence: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_batch-worktree-squash-amendment.md (the research report; if its task directory has been archived, find it by filename under specs/archive/).

STANDING CONSTRAINTS: (1) every behaviour built here must hold in a repository with isolation declared off (worktree_isolation undeclared or `off`), where no worktree and no batch branch exist; (2) add NO prose to skill-orchestrate/SKILL.md or commands/orchestrate.md, both of which sit at their byte ceilings -- mechanics go in scripts and the dispatch composer; (3) repo-agnostic: no literal branch name and no consumer-repo path in any deliverable; (4) git push and PR/MR creation stay prohibited for agents, guard-destructive-git.sh is respected, and git rebase -i is unavailable.

BUILDS: record section "Defects engaged", entry 2 (the wrong-root defect, NOT closed by design and the amendment's primary risk), and "R6, consequence".

THE CONTRACT: the CODE root is the batch worktree; the STATE root is the primary tree, which holds specs/ and .claude/. Symlinking either into the worktree is rejected by the record. State is reached by absolute path; the code root is passed explicitly.

1. orchestrate-build-dispatch.sh carries an absolute code-root path in the dispatch file whenever a batch record is live. It carries no isolation field, so nothing can be forwarded to the harness's own per-agent worktree option.
2. Make two-root aware: git-commit-scoped.sh and git-commit-phase.sh (code pathspecs to the code root, specs/ pathspecs to the state root), git-snapshot.sh (snapshots the tree holding the task's edits), verify-touched.sh, orchestrator-postflight.sh, skill-base.sh, and the callers of lake-build-guard.sh (it already resolves from --dir; pass it the code root). commit-source-store-path.sh already takes an explicit target root and is the model.
3. THE REFUSAL. While a batch record is live for the session, a code pathspec arriving with no code root is REFUSED before staging. The report's finding 3 reproduced the surviving silent shape with the live script: a relative pathspec naming a file modified only in the worktree prints "nothing to commit ... (non-blocking)" and exits 1, which every caller treats as benign. After this task that case must be unreachable, and a fixture must prove it. Also close the `cd <worktree>; git ...` shape the report observed, where a failed cd continues in the primary tree.
4. Give phase_commit_boundary_mechanical_check's expected-ref parameter its per-tree value where isolation is on.

UNCONFIRMED ASSUMPTION, NOT A USER RULING: in a repository where specs/ is tracked, this task assumes bookkeeping commits keep landing directly on the integration branch in the primary tree, and the per-task squash carries code only (record section "Unconfirmed assumption", option A). The user has not answered. If the user answers that bookkeeping must be held and folded into the squash, RE-PLAN this task's two-root split before building: it changes which root every specs/ pathspec targets.

VERIFICATION CRITERIA THIS TASK OWNS (from the originating task's VERIFICATION block; each is owned by exactly one task):
- No script commits from the wrong root, and a wrong-root invocation refuses loudly -- the COMMIT-PATH half (the hook half is owned by the hooks task).

---

### 655. Declare generated paths so they collapse in review
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 513, Task 517, Task 553, Task 598, Task 654, Task 657, Task 688, Task 701, Task 717, Task 789, Task 809

**Description**: RE-GROUNDED 2026-11-24 ON THE /slice RULING. specs/decisions/slice-command-one-path-to-review.md gives this record's generated-path declaration a second consumer and overturns the ground it was last given ("Verdict on each open record", this record's row). A slice is a declared set of paths cut from the work-branch tip, and it is refused when it is over a size bar ("The size bar"). That bar counts added lines over the slice's paths, and "What is counted" in the same section excludes paths declared generated from the line count while still listing them. The declaration of generated paths is this record's. Until it exists every path counts toward the bar and the /slice proposal prompt says so, which makes the bar wrong, on the high side, in any repository that commits generated files: the ruling calls this a hard edge from the accuracy of the bar onto this record, not from the bar's existence.

So this record now serves two readers of one declaration: the review surface, where declared paths collapse, and the /slice line count, where they are excluded. Design the declaration so both read the same list. The count lives in the /slice script, in the place slice_bar_measurement_and_declaration leaves for an exclusion list; this record is ordered after that record and wires its declaration into that place, touching nothing else in the script. That edge is to be written by the foreground step in specs/698_slice_build_task_set/records/01_creation-runbook.md; until it has been run the predecessor may not exist, and the wiring half of this record waits on it while the declaration half does not.

=== ORIGINAL DESCRIPTION BELOW, UNCHANGED ===

Declare generated paths so they collapse in review

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

SCOPE: THE GENERATED-FILE DECLARATION ONLY. This record's slug still names branch-aware orchestration and squash landing; that work is no longer here. See "WHAT MOVED" below.

=== WHAT TO BUILD ===

A repo-agnostic mechanism declaring machine-written paths so they collapse by default in review. `.gitattributes` with `linguist-generated=true` is the mechanism; the declaration site, and whether it is generated or hand-maintained, is the design question. The system already knows which paths it generates -- task-management artifacts under specs/, the deployed .claude/** tree, the regenerated task list and roadmap -- so it can declare them rather than asking the operator to enumerate them. It must not change what is COMMITTED, only how it RENDERS in review.

Inputs to design for:
- `.claude-extensions.json` top-level keys, documented in context/standards/repo-level-declarations.md, are the existing home for a per-repository declaration (specs/decisions/commit-layer-cluster-ordering.md, "Inputs to the branch feature", item 5).
- A repository may ignore `specs/` wholly or in part; a declaration for an ignored path must be harmless there.
- Under the batch-worktree topology, and on that record's own unconfirmed assumption about bookkeeping commits (its "Unconfirmed assumption" section; the user has not ruled), the per-task squash commit carries code only wherever `specs/` is tracked, so the generated state files reach review as separate bookkeeping commits, not inside the squash. Design the declaration for the review surface a reader actually sees: the integration branch's range.

=== WHAT MOVED ===

Every branch-topology element this record used to carry is superseded by specs/decisions/batch-worktree-isolation-and-task-squash-landing.md, which amends specs/decisions/branch-topology-and-landing-strategy.md, and is owned by the task named here:
- Admission-time starting-branch verification, and per-invocation branch creation: `integration_branch_admission_and_batch_worktree`.
- Phase commits landing on the invocation's branch: `two_root_contract_dispatch_and_commit_scripts`, with `two_root_contract_in_hooks` and `two_root_classification_of_remaining_consumers`.
- Per-task squash landing: `per_task_attribution_squash_landing`.
- Failure and partial retention: `per_task_attribution_squash_landing` (the branch is left intact on a refusal) and `batch_worktree_cleanup_retention_orphan_report` (retention and cleanup).
- Documentation parity for the branch strategy: `branch_topology_documentation_parity`.
Do not build any of those here.

=== CARRIED STATE TO CORRECT AT PLAN TIME ===

- `file_scope` still lists the seven files of the superseded scope (two orchestration scripts, two commit scripts, one rule file, two standards documents). It was left unchanged because this description does not fix which files the declaration touches. Re-declare it from the plan, file by file; until then it over-claims territory on the commit scripts.
- `dependencies` still lists the predecessors of the superseded scope. They were left in place; the amending record's Edges section states which of them this scope still needs.

=== CONSTRAINTS ===

- Repo-agnostic: no literal branch name and no consumer-repo-specific path in any deliverable.
- git push and pull-request creation stay prohibited for agents (rules/pr-prohibition.md).
- Must not change commit scope, pathspec containment, or staging. This is a rendering declaration.

VERIFICATION. The declared generated paths render collapsed in review. Nothing that was committed before is committed differently. In a repository that ignores `specs/`, the declaration is inert and produces no warning.

---

### 642. Re-propagate the amended bounded-wait contract bullets to the carrying agent contracts and reconcile the lint checks
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 641

**Description**: Re-propagate the amended bounded-wait contract bullets to the carrying agent contracts and reconcile the lint checks.

== WHY ==

`bounded-build-waiter.md`'s "Canonical Agent-Contract Bullet (Generated-Copy Source)" section is the single authoritative source for a MUST/MUST NOT bullet pair that is copied VERBATIM into the `## Critical Requirements` lists of dispatchable agent contracts. Its own Brittleness Note states the consequence directly: a wording change at the source "is expected to be followed by a mechanical re-propagation pass across every literal copy."

The upstream task re-grounds that wording against a measured harness foreground cap, and the current MUST bullet contains exactly the two claims the measurement falsifies -- that the idiom belongs "all inside one Bash call that does not return control until the wait resolves," and that the plain foreground form is preferable "whenever the command plausibly fits within the Bash tool's own ceiling." Left unpropagated, 23 agent contracts keep instructing the single-call shape that was auto-backgrounded at roughly 180 seconds, which is the defect the upstream change exists to remove. A fix that lands only in the pattern document is a fix no dispatched agent reads at its point of use.

MEASURED SURFACE: 23 files under `agent-system/extensions/*/agents/` reference `bounded-build-waiter` (core 2, books 2, cslib 3, nix 2, nvim 2, python 2, rust 2, web 2, z3 2, email 1, latex 1, lean 1, typst 1). `extensions/core/scripts/lint/lint-agent-contracts.sh` enforces this surface mechanically and reads its forbidden phrasings from the source document's own fenced blocks at runtime: Check H verifies PRESENCE of the bullet pair across a curated in-scope array, Check K verifies ABSENCE of contradicting prose across every dispatchable agent contract using four anchor lines read verbatim from the "Forbidden-Shape Lint Anchor" block, and Check M covers the research-agent in-scope array (`BOUNDED_WAIT_RESEARCH_IN_SCOPE_RELATIVE_PATHS`).

Because the checks read from source at runtime, a wording change upstream shifts what the lint demands without any edit to the lint itself -- so this task must verify the lint still passes against the amended text rather than assume it does.

== DEPENDS ON ==

The upstream re-grounding task. Do not start until the amended bullet wording exists at its authoritative source; this task propagates that wording, it does not decide it.

== EDIT TARGET ==

SOURCE STORE, not the deployed tree. Per `.claude/rules/source-store-deploy-boundary.md`, read `source_dir` from `.claude-extensions.json` and edit at the mirroring path beneath it -- `/home/benjamin/.config/nvim/agent-system/extensions/` for the agent contracts and the lint script.

== SCOPE ==

(1) Determine which of the 23 referencing files actually carry a literal copy of the bullet pair versus merely a by-path pointer to the pattern document. Only the literal copies need the mechanical pass; a by-path pointer resolves to the amended text on its own. Record the classification -- the upstream document already models this with its own per-file measured classification tables, and the same standard of evidence applies here.

(2) Propagate the amended wording verbatim into every literal copy, honoring the source document's stated copy discipline: both bullets on a single physical line each, inserted as the next sequential item of the MUST and MUST NOT lists respectively, with no renumbering or rewording of surrounding bullets, and no divergent second copy left anywhere.

(3) Re-run `lint-agent-contracts.sh` and reconcile Checks H, K, and M against the amended text. Check K's predicate is the live hazard: it FAILs a file where a notification phrase and a background phrase co-occur in one window without a prohibitive marker, and the upstream task adds affirmative prose about what `run_in_background` IS for -- prose that could legitimately place those phrases near each other. If the amended text trips the predicate, fix the text or the window, not the predicate's intent; `CHECK_K_EXCLUDED_RELATIVE_PATHS` is currently empty and should stay empty unless a genuine domain-adapted mechanism justifies an entry, recorded inline with its reason.

(4) Confirm the curated in-scope arrays are still accurate. The upstream document records that three `-hard`-suffixed research agents were retired in the `routing_agents_hard` -> `hard_contracts` migration (23 research agents measured, now 20); verify the arrays reflect the current file set rather than carrying stale entries.

== OUT OF SCOPE ==

Do not re-litigate the bullet wording -- it is settled upstream, and a second divergent wording is the specific failure the single-source discipline exists to prevent.

Do not widen the propagation to agents that have never carried the bullet pair. The upstream document's Item 4 ruling and its Rule 5 Non-Propagation Ruling both record deliberate scope boundaries with stated reasons; extending coverage to new files is separate work, not part of a wording refresh.

Do not change any script's actual waiting behavior, including `lake-build-guard.sh`.

== ACCEPTANCE CRITERIA ==

(1) Every literal copy of the bullet pair matches the amended authoritative text exactly; a repository-wide search finds no surviving copy of the superseded wording and no divergent variant.
(2) The by-path-pointer-only files are identified as such and left unmodified, with the classification recorded.
(3) `lint-agent-contracts.sh` passes, with Checks H, K, and M each confirmed against the amended text rather than assumed.
(4) Any lint exclusion added carries an inline reason naming the domain-adapted mechanism that justifies it; no exclusion is added merely to make a check pass.
(5) Per `.claude/rules/no-task-references-in-deliverables.md`, no edited agent contract or lint script carries a task-number reference.
(6) Every edit lands in the source store, not under `.claude/**`.

== MIGRATION PROVENANCE (appended on relocation; everything above is the original record, verbatim) ==

RELOCATED into this repository on 2026-11-16 from the Logos/Verification repository
(~/Projects/Logos/Verification/specs/), where it was filed as `repropagate_bounded_wait_agent_bullets`. Every edit target it
names resolves only under this repository's source store at `agent-system/extensions/**`, and the
originating repository carries no `agent-system/` directory at all -- only a deployed `.claude/`
tree plus a `.claude-extensions.json` whose `source_dir` points here. A dispatch picking this
record up there could read nothing it was meant to edit and commit nothing it managed to write.
Procedure followed: `context/patterns/cross-repo-task-migration.md`.

CITATION RESOLVABILITY: every `specs/{NNN}_{slug}/issues.jsonl` path and `iss_*` entry_id cited
above resolves under the ORIGINATING repository, not this one. Read them repository-qualified --
`~/Projects/Logos/Verification/specs/<task-dir>/issues.jsonl`. No evidence was copied across; that
repository remains the single store of record for those entries.

PARENT RECORD STAYS BEHIND: authored as a child of the originating repository's
`produce_fresh_complete_gate_record`, COMPLETED there and not migrating. `parent_task` is null
here; the relation is prose, not an edge.

DEPENDENCY EDGES AT MIGRATION: the single declared edge -- on the upstream re-grounding record,
`reground_foreground_wait_cap_and_idiom` -- survives the move because both ends migrated
together, remapped into this repository's numbering space. Note also that this repository already
holds `audit_cross_extension_bounded_wait_duplication`, which rules on whether the bullet pair
should be INHERITED from one canonical place instead of copied into each contract. If that ruling
lands first, the mechanical propagation this record prescribes changes shape, so check it before
dispatch. No separate edge was added for it: it is already transitively upstream, via the
`same_turn_gate_runs_foreground` edge carried by the re-grounding record this one depends on.

FILE SCOPE AT MIGRATION: DERIVED -- the record carried none. Derived from its `== EDIT TARGET ==`
and `== MEASURED SURFACE ==` sections: the lint script plus the carrying agent contracts.

RE-MEASURED AT MIGRATION, and the body above is now stale on this point: the description states
23 files under `agent-system/extensions/*/agents/` reference `bounded-build-waiter`. Today the
count in this repository is TWENTY-FIVE (`grep -rl bounded-build-waiter agent-system/extensions/*/agents/`),
per extension: books 2, core 2, cslib 3, email 1, latex 1, lean 1, nix 2, nvim 2, python 2,
rust 2, typescript 2, typst 1, web 2, z3 2. The typescript extension's two agents are the
addition. Treat 25 as the live figure, re-derive again at dispatch, and keep Scope item (1)'s
literal-copy-versus-by-path-pointer classification as the thing that actually governs which of
them need the mechanical pass.

---

### 641. Re-ground the documented foreground-wait cap and make the bounded-waiter idiom survive a long wait
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 454, Task 561

**Description**: Re-ground the documented foreground-wait cap and make the bounded-waiter idiom survive a long wait.

== WHY ==

The canonical bounded-waiter idiom does not behave as documented, and two agents in one orchestration run lost real wall-clock to it.

MEASURED (task 286, issues.jsonl entry_id iss_1794369582063_zvzSyC, class waiter-infra-deviation, severity minor): the canonical idiom -- an inner `timeout 540 bash -c 'while kill -0 "$pid"; do sleep N; done'` loop issued with the Bash tool's own `timeout` parameter raised to 600000 -- was auto-backgrounded by the harness at roughly the 180-second mark DESPITE the raised parameter. This is a harness-level foreground cap distinct from the documented 120000ms Bash-tool default, and neither pattern document anticipates it. The implement agent recovered without ending its turn by switching to a sequence of ~150-second-bounded foreground `kill -0` polls on the same captured PID, issued back-to-back across 8 segments until the process exited naturally with EXIT=0.

This falsifies load-bearing prose in both documents, not a detail. `external-process-wait.md` Rule 1 step (2) states that raising the tool parameter to 600000 is what makes an inner bound "meaningful at all," and its "Why 540 < 600" paragraph derives the 60-second margin from a 600-second foreground budget that the measurement says does not exist. `bounded-build-waiter.md`'s canonical idiom carries `timeout 3000`, and its shape taxonomy declares sub-case 3a ("the call fits under the 600s ceiling but the parameter was left at its default") resolvable by raising the parameter alone. If the real cap is near 180s, 3a's remedy is wrong for everything above the cap and the 3b sequencing path is the normal case rather than the exception.

CORROBORATING OBSERVATION from the same run, attributed to the orchestrate lead's own transcript rather than to a logged entry: the research-phase agent on the same task stalled the orchestration loop across FOUR separate returns because it launched its waiters with `run_in_background` -- which returns immediately -- and therefore idled instead of waiting, returning no-op text of the form "I'll wait for this notification before continuing" each time. The orchestrate lead had to hold the bounded wait itself in the foreground to keep the loop alive. The failure mode therefore has two distinct faces: (a) the documented foreground idiom silently exceeding a harness cap it does not know about, and (b) an agent reaching for `run_in_background` as the apparent fix and thereby not waiting at all. Both cost wall-clock in a run already dominated by a 26-minute gate, so the remedy's value is concrete rather than stylistic.

Face (b) is a documentation gap even though both documents already forbid the shape. `external-process-wait.md` Rule 3 prohibits `run_in_background` for CI waits inside a subagent, and `bounded-build-waiter.md`'s taxonomy shape 1 prohibits it for agent-chosen local-gate backgrounding. The prohibition did not stick because it is stated only negatively: neither document states the mechanical reason -- that `run_in_background` returns control immediately, so it is structurally incapable of being a wait -- nor what the affordance IS legitimately for.

== EDIT TARGET ==

SOURCE STORE, not the deployed tree. Per `.claude/rules/source-store-deploy-boundary.md`, read `source_dir` from `.claude-extensions.json` and edit at the mirroring path beneath it. For the core extension this resolves to:

- `/home/benjamin/.config/nvim/agent-system/extensions/core/context/patterns/external-process-wait.md`
- `/home/benjamin/.config/nvim/agent-system/extensions/core/context/patterns/bounded-build-waiter.md`

Note the source-store copy of `bounded-build-waiter.md` is ahead of the deployed copy (35572 vs 26113 bytes); read the source copy, never the deployed one, as the basis for any edit.

== SCOPE ==

(1) Establish what the real foreground cap actually is. One observation at ~180s is a signal, not a specification. Measure it rather than writing 180 into the documents as given -- determine whether the cap is wall-clock on the call, whether the raised `timeout` parameter has any effect on it at all, and whether it varies. If the measurement cannot pin a single number, the documents should say what is known and prescribe a margin that is safe under the uncertainty, rather than asserting precision that was not measured.

(2) Make the documented idiom one that survives a long wait. The chained-bounded-segments shape is what empirically worked, so prescribe a loop of bounded segments against a captured PID with an explicit re-entry instruction -- not a single call with a large inner timeout. This means `bounded-build-waiter.md`'s "Sizing a Wait Near the Per-Call Ceiling" subsection stops being an edge case for jobs near a 600s ceiling and becomes the governing shape for any wait beyond the measured cap, and `external-process-wait.md` Rule 1's four steps plus its "Why 540 < 600" derivation are restated against the measured cap.

(3) Reconcile the 3a/3b sub-case split in `bounded-build-waiter.md`'s shape taxonomy and in `external-process-wait.md` Rule 1 against the measurement. Whatever band 3a still covers after the measurement, state it; do not leave prose asserting that raising the parameter is sufficient for calls the measurement shows it is not sufficient for.

(4) State plainly why `run_in_background` is NOT the fix for a wait -- it returns immediately, so it cannot block -- and say what it IS for, so the affirmative mechanism is on the page next to the prohibition rather than the prohibition standing alone.

(5) Record the cost of both faces concretely, so a reader can see the remedy is load-bearing rather than cosmetic.

== OUT OF SCOPE ==

Do not change any script's actual waiting behavior as part of this task. If a script needs changing, record it as a separate finding rather than absorbing the work here.

Do not update the literal bullet-pair copies carried by the 23 agent contracts that reference `bounded-build-waiter`, and do not touch `extensions/core/scripts/lint/lint-agent-contracts.sh`. That propagation is a separate, downstream task; `bounded-build-waiter.md`'s own Brittleness Note anticipates it as a mechanical pass following any wording change here. Amend the "Copy this exact text" fenced block in this task only insofar as it is the authoritative source for that wording -- leave its downstream copies alone.

== ACCEPTANCE CRITERIA ==

(1) The real foreground cap is established by measurement, with the method and the result recorded; no number appears in either document that is not either measured or explicitly flagged as a safety margin under stated uncertainty.
(2) Both documents prescribe a chained-bounded-segments shape with a captured PID and an explicit re-entry instruction for any wait beyond the measured cap.
(3) No surviving prose in either document asserts a 600-second foreground budget, or asserts that raising the Bash `timeout` parameter alone resolves a call above the measured cap.
(4) Both documents state affirmatively why `run_in_background` cannot serve as a wait, and what it is for.
(5) The cost of both failure faces is recorded with its source: the implement-side cap overrun cited to the issue-log entry above, the research-side idling attributed to the orchestrate lead's transcript and NOT presented as a logged entry.
(6) Per `.claude/rules/no-task-references-in-deliverables.md`, the documentation edits themselves carry NO task-number references. Task numbers and the entry_id are permitted in this description and in specs/** artifacts only; in the pattern documents, cite durable anchors (file names, section headings, the measured behavior itself).
(7) Every edit lands in the source store, not under `.claude/**`.

== MIGRATION PROVENANCE (appended on relocation; everything above is the original record, verbatim) ==

RELOCATED into this repository on 2026-11-16 from the Logos/Verification repository
(~/Projects/Logos/Verification/specs/), where it was filed as `reground_foreground_wait_cap_and_idiom`. Every edit target it
names resolves only under this repository's source store at `agent-system/extensions/**`, and the
originating repository carries no `agent-system/` directory at all -- only a deployed `.claude/`
tree plus a `.claude-extensions.json` whose `source_dir` points here. A dispatch picking this
record up there could read nothing it was meant to edit and commit nothing it managed to write.
Procedure followed: `context/patterns/cross-repo-task-migration.md`.

CITATION RESOLVABILITY: every `specs/{NNN}_{slug}/issues.jsonl` path and `iss_*` entry_id cited
above resolves under the ORIGINATING repository, not this one. Read them repository-qualified --
`~/Projects/Logos/Verification/specs/<task-dir>/issues.jsonl`. No evidence was copied across; that
repository remains the single store of record for those entries.

PARENT RECORD STAYS BEHIND: this record was authored as a child of the originating repository's
`produce_fresh_complete_gate_record`, which is COMPLETED there and is not migrating. That edge
cannot be expressed in this repository's numbering space, so `parent_task` is null here and the
relation is recorded as prose instead. The parent is the run the measurement came from, not
unfinished upstream work.

DEPENDENCY EDGES AT MIGRATION: the downstream propagation record
(`repropagate_bounded_wait_agent_bullets`) migrated together with this one, so the edge between
them survives, remapped into this repository's numbering space. Two further edges were ADDED at
migration, against the two tails of the serialized chains already standing in this record's exact
two-file territory: `same_turn_gate_runs_foreground` (which declares both of this record's files)
and `bounded_waiter_load_sizing_and_output_capture` (tail of the
detach-form -> lint-coverage -> load-sizing chain over `bounded-build-waiter.md`). Unlike the
`git-commit-phase.sh` territory, the bounded-waiter cluster here IS serialized by observed house
practice, and this record amends the same load-bearing prose those records amend; dispatching it
concurrently would produce a three-way race on one document.

FILE SCOPE AT MIGRATION: DERIVED -- the record carried none, which the pre-dispatch review
reports as a defect in its own right. Derived from its own `== EDIT TARGET ==` section, which
names both pattern documents explicitly.

== CORROBORATING EVIDENCE, FACE (b), OBSERVED IN THIS REPOSITORY (appended 2026-12-12) ==

Face (b) above -- an agent reaching for a detached run and then idling instead of waiting -- recurred in THIS repository and is re-measurable here, unlike the carried-unverified originating evidence recorded above. Directly observed by the orchestrate lead during session sess_1797115621_82864c, a three-task solver-extension batch.

WHAT HAPPENED. A general-implementation-agent dispatched on the swap-provisioning task committed two phases and then ended its turn with: "I'll pause here and wait for the background suite run to finish; I'll report back once the notification arrives." No notification ever arrived; no suite process was alive anywhere in the session's process tree by the time the lead checked. The dispatch never resumed and the remaining two plan phases were never started.

WHY THIS ENTRY IS WORTH MORE THAN THE ONE ALREADY RECORDED. The phrasing is near-identical to the no-op text this record already attributes to the orchestrate lead's transcript ("I'll wait for this notification before continuing"), reproducing face (b) independently, in a different repository, on a different task type, five weeks later. More pointedly: the agent was carrying the prohibition verbatim in its own body at the time. agents/general-implementation-agent.md states "MUST NOT end the turn on an unresolved local background wait. Detaching a local command and then stopping to wait for a harness completion notification hands the dispatch back unfinished with no handoff and no .return-meta.json". So face (b) is not a documentation gap in the agent contracts -- the literal bullet was present and reached the agent -- which is direct evidence for this record's own premise that the prohibition "did not stick because it is stated only negatively", and for scope item (4), stating affirmatively why a detached run cannot serve as a wait.

MEASURED COST. Phase 1 committed 15:16:14 local, phase 2 at 15:23:23; the turn-ending idle notice followed at 15:27:53. scripts/orchestrate-dispatch-watchdog.sh classified the dispatch STRANDED at 15:54:54 on three independent signals (heartbeat_stale, artifact_quiescent, commit_quiescent). Nothing moved for a further 2 hours 8 minutes, until a human asked why the run was slow -- so the wall-clock cost of this single occurrence exceeded two hours, against the roughly 5 minutes recorded for the originating incident.

CONTRIBUTING HOST HAZARD, relevant to scope item (1)'s measurement. A Bash tool call on this host is moved to the background after roughly 170 to 180 seconds regardless of the timeout requested, and a requested timeout above 600000 ms silently caps at 600000 ms. An agent that detaches a long run and expects a completion callback can therefore find its output already complete on disk with no notification ever delivered -- which is consistent with what was observed here and independently corroborates the ~180s cap figure this record's scope item (1) exists to establish.

SEPARATE FINDING, DELIBERATELY NOT ABSORBED HERE (per this record's own OUT OF SCOPE direction). That a carrying agent violated a literally-present MUST NOT raises whether this class is enforceable mechanically at all: lint-agent-contracts.sh Check K lints agent FILES for the detach-then-await antipattern, but nothing observes agent BEHAVIOR at turn end, so no existing surface could have caught this. Whether a Stop-stage or return-metadata-stage check could observe an outstanding detached job is a question for its own record, not this one; the prose scope above is unchanged by it.

---

### 640. Add a derived-percentage bug class to the census methodology standard
- **Effort**: 30 minutes
- **Status**: [RESEARCHED]
- **Task Type**: markdown
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [640_guard_derived_percentage_claims/reports/01_guard-derived-percentage-claims.md]

**Description**: Observed during task 275's research phase, session sess_1791884846_4f1288; cited evidence: entry_id iss_1791885300710_wlLHuY in specs/275_refactor_repo_tooling_to_four_layer_architecture/issues.jsonl. MEASURED: task 275's seed report claimed 'docs/ci.md is 94% generated (1,372 of 1,457 lines inside GENERATED markers)'. The true figure is 7% (103 lines). The author measured the span from the first BEGIN marker to the last END marker, rather than summing the content inside each marker pair; the numerator was thereby inflated by every line lying between the generated regions, and 1,354 lines of hand-written prose were counted as generated. The false figure was load-bearing -- it was the stated justification for the program's entire recommended first wave -- and it was caught only because the research phase was instructed to re-derive rather than trust the seed. context/standards/census-methodology.md already codifies a Three-Part Rule (derive once; record the exact command; cross-check before publishing or acting) and a 'Three Bug Classes' catalogue, each class a specific previously-observed way a repo-wide count silently comes out wrong. This defect is a fourth such class and belongs in that catalogue: for a RATIO or PERCENTAGE over delimited regions, measuring the outer span between the first opening delimiter and the last closing delimiter instead of summing each delimiter pair's own interior. SCOPE DISCIPLINE -- this is deliberately the smallest and lowest-value of the three items in its batch, approved on the understanding that this instance was already caught and corrected. It must not be inflated. Add the bug class as prose, with the concrete 94%-vs-7% numbers as its worked example and both measurement methods named, plus the authoring/review instruction that a published percentage states its numerator and denominator separately and is cross-checked per part 3 of the existing Three-Part Rule. Do NOT add a new enforcement script, a new census-count.sh subcommand, a lint, or a hook. ACCEPTANCE CRITERIA: (1) census-methodology.md carries the new bug class in the same shape as the three existing ones, with the measured 94%/7% worked example and both the wrong (outer-span) and right (per-pair sum) methods named; (2) the authoring instruction for derived-percentage claims is stated explicitly and tied to the existing Three-Part Rule rather than restating it; (3) no new script, subcommand, test or hook is added by this task; (4) the file stays internally consistent with its own claim that census-count.sh is the shipped tool implementing the method -- if the new class has no corresponding subcommand, say so plainly rather than implying one exists. EDIT TARGET: the source store at /home/benjamin/.config/nvim/agent-system/extensions/core -- this repo's .claude/ is a gitignored deploy artifact and edits there are wiped by the next regeneration.

== MIGRATION PROVENANCE (appended on relocation; everything above is the original record, verbatim) ==

RELOCATED into this repository on 2026-11-16 from the Logos/Verification repository
(~/Projects/Logos/Verification/specs/), where it was filed as `guard_derived_percentage_claims`. Every edit target it
names resolves only under this repository's source store at `agent-system/extensions/**`, and the
originating repository carries no `agent-system/` directory at all -- only a deployed `.claude/`
tree plus a `.claude-extensions.json` whose `source_dir` points here. A dispatch picking this
record up there could read nothing it was meant to edit and commit nothing it managed to write.
Procedure followed: `context/patterns/cross-repo-task-migration.md`.

CITATION RESOLVABILITY: every `specs/{NNN}_{slug}/issues.jsonl` path and `iss_*` entry_id cited
above resolves under the ORIGINATING repository, not this one. Read them repository-qualified --
`~/Projects/Logos/Verification/specs/<task-dir>/issues.jsonl`. No evidence was copied across; that
repository remains the single store of record for those entries.

DEPENDENCY EDGES AT MIGRATION: none in either direction, before or after the move.

FILE SCOPE AT MIGRATION: the single declared path, rewritten from the originating repository's
absolute source-store form to this repository's relative house style. Nothing dropped, nothing
derived.

TERRITORY CONTENTION: none. No open record in this repository declares
`context/standards/census-methodology.md`.

---

### 605. Flag an advisory known-failures roster row whose named suite now passes
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 476, Task 523, Task 586, Task 604

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md).

GOAL. scripts/tests/known-failures.txt is an ADVISORY-ONLY baseline roster: run-all.sh reads it to
annotate a failing suite EXPECTED vs NEW, and a missing or truncated file changes nothing about
which suites run. That advisory status is exactly why a row that has gone STALE -- its named suite
now passes -- fails nothing and rots silently. Three such rows existed and were found only because
a human looked during planning; neither the dispatch description nor the research report had named
them. Add a check that FLAGS a roster row whose named suite now passes.

=== WHERE THE TWO INPUTS ALREADY MEET ===

run-all.sh already holds both halves at classification time:
  - KNOWN_FAILURE_CATEGORY, the basename-keyed map built from the roster (~lines 538-547), and
  - the per-suite pass/fail results it classifies against (~lines 966-988).
The stale-row check is the INVERSE of the lookup already there: today it asks "is this FAILING
suite in the roster"; the new check asks "is this ROSTER ROW's suite passing". Prefer that site
over a new standalone scanner unless there is a stated reason not to -- a separate scanner would
have to re-run the corpus to learn what run-all.sh already knows.

=== THE LOAD-BEARING DISTINCTION: PASSED vs NOT RUN ===

run-all.sh supports narrowing its suite set. A roster row whose suite was NOT RUN in a given
invocation must NOT be reported stale -- only a row whose suite RAN and PASSED. Getting this wrong
turns every narrowed run into a false-positive generator, which is how an advisory report earns
being ignored or deleted. State the predicate explicitly and cover the narrowed-run case in the
verification, not just the full-corpus case.

=== ADVISORY STATUS MUST SURVIVE ===

The roster is advisory by deliberate design (see known-failures.txt's own header and run-all.sh's
--fail-on-new contract). A stale-row report must therefore stay a REPORT, not become a new failure
mode. Rule explicitly on which it is -- an unconditional warning line, a --fail-on-new-style
opt-in, or silent-by-default -- and do not let it change the exit status of a run that would
otherwise be green absent an explicit opt-in.

=== CURRENT ROSTER STATE (verified at task-creation time, so no cleanup is owed) ===

The three stale rows that motivated this are ALREADY REMOVED. known-failures.txt currently carries
exactly three rows, none naming the repaired suites:
  test-run-all-parallel.sh|intermittent|...
  test-gate-cache-equivalence.sh|load-sensitive|...
  test-verify-deploy-context-budget.sh|real-defect|...
This task is therefore purely the missing CHECK. Do not spend a phase re-removing rows that are
already gone, and do not treat those three live rows as stale without actually running them.
Note the roster header already states the standing policy this check mechanizes: a `needs-owner`
row "is a known gap, not an accepted steady state".

=== NON-GOALS ===
- Do NOT make the roster authoritative or non-advisory.
- Do NOT remove or re-triage the three live rows as part of this work.
- Do NOT build the fixture dependency-declaration drift lint here; that is the prerequisite task.

=== DEPENDENCY RATIONALE ===

Depends on the fixture-drift-lint task for SERIALIZATION, not semantics -- nothing here needs that
detector to exist first. Both tasks land guidance in context/standards/shell-script-testing.md, and
an unordered overlap on a shared file is batched as a sequence rather than excluded, per
context/patterns/batch-orchestration-guardrails.md's "Batching Is the Default".

=== AUDIT TRAIL (citations backing this proposal) ===
Raised by /orchestrate's conclusion stage, session sess_1794402680_74378a, channel (b)
(agent-system change request); approved by the user at the orchestrate-lead level before dispatch.
- task 569, entry_id iss_1794382676221_Vzf8li -- class "incomplete prior remedy", severity minor:
  the three stale known-failures.txt rows, named by neither the dispatch description nor the
  research report, discovered during planning and added as a plan phase. This is the citation that
  drives this task.
- task 569, entry_id iss_1794382148686_HUfPaU -- class "stale dispatch description", severity
  minor: the paired citation, which drives this proposal's sibling fixture-drift-lint task.
Both citations are from the same task, so there is no cross-task grouping to preserve. Neither
carried a suggested_channel hint, so no hint override applies.

=== GAP CONFIRMED MECHANICALLY AT TASK-CREATION TIME ===
run-all.sh's classification loop iterates FAILED_SUITE_NAMES only and asks
KNOWN_FAILURE_CATEGORY["$base"] per FAILING suite. Nothing anywhere in the script iterates the
roster itself, and a grep for stale/now-pass/obsolete row handling returns no hit in any
roster-related code path. The inverse direction is genuinely absent, not merely undocumented.

=== FILE TERRITORY (backlog reconciliation run at task-creation time) ===
Mechanically corroborated overlaps against the open backlog, from
scripts/audit-task-proposals.sh. None is a duplicate; each is shared territory to sequence:
  BOTH scripts/tests/run-all.sh AND scripts/tests/known-failures.txt
        -- shared with #586 (the standing suite/gate wall-clock cost consumer, whose
           delete/optimize/DEMOTE remit edits roster rows). This is the strongest mechanical
           overlap in the corpus for this task: two shared paths. Subjects are disjoint (cost
           versus row staleness), so this is a sequencing concern, not a merge. Note #586 is a
           STANDING task, so do not take a dependency on its completion.
  scripts/tests/run-all.sh                 -- also shared with #476 (declare the red Gate 8
                                              suites expected, i.e. ADDING roster rows -- the
                                              opposite direction from this task) and #584.
  context/standards/shell-script-testing.md -- shared with #511, #523, and this proposal's own
                                              prerequisite task.
Every other audit verdict was Pass-2 semantic only (mech=none, no shared paths) and is
uncorroborated noise -- the scorer's known inflation against verbose corpus records. The closed
record that built the EXPECTED/NEW machinery this task inverts was checked; the absence of any
roster-side iteration in today's run-all.sh is the direct evidence that it stopped at the
failure-side direction.
=== AMENDMENT: A SECOND STALENESS DIMENSION -- DANGLING PATH CITATIONS ===

The check this task builds must cover TWO kinds of roster rot, not one. The original dimension
above is "the named suite now passes". The second, added here, is "a path this row CITES no
longer resolves".

MEASURED INSTANCE. known-failures.txt's test-gate-cache-equivalence.sh row cites
`specs/170_isolate_shell_suites_from_host_state/reports/02_corpus-triage-ledger.md` as its triage
home. That task has since been archived, so the live path is
`specs/archive/170_isolate_shell_suites_from_host_state/reports/02_corpus-triage-ledger.md`. The
cited path does not resolve. Nothing flagged it; it was found only because a human followed the
citation while triaging that suite.

WHY THIS BELONGS HERE RATHER THAN IN ITS OWN TASK. It is the same silent rot in the same advisory
file, discovered the same way (a human happening to look), and closable by the same check at the
same site. A roster row's value is almost entirely in its reason text and the pointers that text
carries -- a row whose citation dead-ends has already lost most of its worth, exactly like a row
whose suite now passes. Building a separate scanner for it would duplicate this task's own
machinery.

SCOPE OF THE PATH CHECK. Validate `specs/`-rooted path citations appearing in a roster row's
reason field: flag a cited path that does not exist on disk, and where an archived sibling DOES
exist at `specs/archive/<same-basename>/...`, say so in the finding so the fix is obvious. Do not
attempt to repair the row automatically -- a citation may be stale for reasons other than
archival (a renamed report, a genuinely deleted record), and guessing is worse than reporting.
Do not extend this to arbitrary URLs or to prose mentions that are not path-shaped.

THE ADVISORY-STATUS AND PASSED-vs-NOT-RUN RULINGS ABOVE APPLY UNCHANGED to this second dimension.
A dangling citation is a REPORT, never a new failure mode, and must not change the exit status of
an otherwise-green run absent an explicit opt-in.

=== CORRECTION TO "CURRENT ROSTER STATE" ABOVE ===

That section states the roster carries exactly three rows. It now carries FOUR -- a
test-double-loading-check.sh row (class real-defect, Case 5 bucket-classification assertion) has
been added since this description was written. The section's substantive point is unaffected: the
three stale rows that motivated this task are still gone, and this task is still purely the
missing check. Verify the live roster contents before relying on any count stated here.

---

### 598. Provide a sanctioned in-dispatch remedy for a mechanically coupled pair path dropped by git-commit-scoped.sh's V10 containment guard
- **Effort**: medium
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 548, Task 553, Task 597
- **Research**: [598_v10_containment_remedy_for_coupled_pair_paths/reports/01_containment-remedy-already-landed.md]
- **Plan**: [598_v10_containment_remedy_for_coupled_pair_paths/plans/01_containment-remedy-disposition.md]
- **Summary**: [598_v10_containment_remedy_for_coupled_pair_paths/summaries/01_containment-remedy-disposition-summary.md]

**Description**: META TASK. Source store resolved from .claude-extensions.json: /home/benjamin/.config/nvim/agent-system/extensions. All edits land there, never under .claude/**.

Measured in task 853 (citations: 853:iss_1794306406773_b3PFRR, 853:iss_1794306480665_1NQyk3). scripts/git-commit-scoped.sh's V10 containment guard drops any positive pathspec lying outside the dispatching task's declared file_scope and reports exit 7 when the commit otherwise succeeded. There is no sanctioned in-dispatch remedy for a MECHANICALLY COUPLED pair file - a path whose edit is REQUIRED by another edit the phase is making.

Concrete instance: a @[nolint unusedArguments] attribute requires a paired entry in scripts/nolint-attribute-allowlist.txt (enforced by scripts/check-module-invariants.sh C26), but that path was not in task 853's file_scope, so the guard dropped it. git-commit-scoped.sh has no --allow-out-of-scope flag (that flag belongs to scripts/git-snapshot.sh). The implementing agent landed the pair in a separate commit invoked WITHOUT --task rather than mutating state.json's file_scope from an implementation dispatch - a defensible workaround, but the required pairing then lands outside the task-scoped commit, so the commit no longer records the coupled change as part of the phase that necessitated it.

The structural reason no in-dispatch remedy exists: scripts/update-task-status.sh's --file-scope-add is RESTRICTED to operation=postflight with target_status in {research, plan, implement}, i.e. it fires AFTER the phase's commits. The widening surface and the moment the widening is needed are on opposite sides of the commit.

Design the remedy and state the rejected alternatives. Candidate shapes: (a) a narrow, audited coupled-path allowance in git-commit-scoped.sh keyed on a repo-declared pairing manifest (attribute -> allowlist, generated-artifact -> source), so V10 never drops a path the repository itself declares as coupled - this keeps the guard's refusal semantics intact for genuinely unrelated paths; (b) a pre-commit, in-dispatch file_scope widening path narrower than the full --file-scope-add surface, with its own stderr announcement in the shape of emit_file_scope_notice(); (c) leave the mechanism alone and discharge the problem entirely at plan-authoring time via the coupled-surface declaration obligation (the sibling task this one depends on), accepting a residual failure mode for pairings a plan could not foresee. Whichever is chosen, the no-sanctioned-remedy state must end: the dispatch-time guidance must name one procedure an implementing agent can follow without either widening the commit pathspec or mutating state.json mid-dispatch.

Coordinate with the plan-authoring declaration obligation landed by the task this one depends on: if that obligation makes coupled paths a plan-time declaration, remedy (a)'s manifest may be derivable from the plan's own Files to modify harvest (scripts/plan-file-scope-harvest.sh) rather than a second hand-maintained list.

PRIOR RECORDS -- decide explicitly, do not silently resurrect. `plan_contingency_file_scope_and_containment_drop` (#839, ABANDONED) owned the same V10-plus-harvest mechanism from a different trigger: a plan's declared Scope Hypothesis CONTINGENCY file, never harvested because `plan-file-scope-harvest.sh` deliberately reads only the `Files to modify` block (its own header states the exclusion outright). `git_commit_scoped_gate_refusal_diagnostic` (#845, ABANDONED) owned a narrow, message-only diagnostic defect in the same script and is NOT this record's subject. The coupled-PAIR-path trigger measured in task 853 is new residue on the mechanism #839 left unsettled; if that record's design question was abandoned as policy, settle this one the same way explicitly rather than by implementation.

EDIT TARGET, binding. Re-derive the source store rather than trusting any path quoted here: `source_dir` lives PER-EXTENSION at `.extensions.<name>.source_dir` in `<project-root>/.claude-extensions.json`, not as a top-level key -- a top-level `jq -r '.source_dir'` returns null and must NOT be read as the key being absent. All seven loaded extensions resolve under /home/benjamin/.config/nvim/agent-system/extensions/<name>. Edit at the path mirroring the deployed one; a hand-authored file under .claude/** is silently wiped by the next regeneration.

NOT a repair of this repository's own gates. `.githooks/pre-commit`, `scripts/typst-sync-check.sh`, `scripts/check-module-invariants.sh`, `scripts/nolint-attribute-allowlist.txt`, `typst/generated/status.typ` and the generated README inventory blocks are correct as they stand; do not edit them. The subject is agent-system guidance and mechanism only.
=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository on 2026-11-11, under the ruling that all meta records
live in this repository, following context/patterns/cross-repo-task-migration.md. The description
above was copied programmatically, not retyped: every iss_* id, line number and enumerated
sub-fault is as authored.

CITATION RESOLVABILITY (procedure step 3). Approach used uniformly across this migration:
REPOSITORY-QUALIFIED ABSOLUTE PATHS. Every citation of the form NNN:iss_* above resolves in the
source repository only, at:
  /home/benjamin/Projects/BimodalLogic/specs/{NNN}_{slug}/issues.jsonl
Read any bare task number in the text above as a pointer into that repository's numbering space,
never this one's. The cited logs were verified present at migration time.

FILE SCOPE (procedure step 7). The scope declares source-store paths only, matching this
repository's house style. The source record declared them as absolute ~/.config/nvim/agent-system
paths; they are relativized here because agent-system/** is a real path in this repository's tree,
which is what this repository's own overlap gate runs over. A consequence of the move, not a
correction.

DEPENDENCY EDGES (procedure step 8), AND A STALE PREMISE CORRECTED. The source record's edge on
coupled_generated_surfaces_in_plan_authoring is a both-ends-move edge: that record migrated in the
same sweep and the edge is remapped to its new number here.

A PREMISE IN THE TEXT ABOVE IS STALE, AND THE CORRECTION CHANGES WHAT THIS RECORD OWES. The text
names plan_contingency_file_scope_and_containment_drop as "(#839, ABANDONED)" and
git_commit_scoped_gate_refusal_diagnostic as "(#845, ABANDONED)". Both statements were true of the
SOURCE repository and are FALSE here: both records were themselves migrated into this repository
earlier and are LIVE, status not_started. The first is the serious one. This record reasons that
the V10-plus-harvest mechanism was "left unsettled" by an abandoned record and that its own
coupled-pair trigger is "new residue" on it -- but that record is open here, owns the same
git-commit-scoped.sh V10 containment guard and the same plan-file-scope-harvest.sh contract, and
its own item 2 is "the same drop firing on a file class no plan phase would ever name," which is
arguably the general form of this record's coupled-pair trigger. An edge onto it has therefore been
added, and the two must be planned together rather than separately: do not settle this record's
design question without reading that one, and do not implement either as though the mechanism had
no live owner. Whether this record should be absorbed into it outright is left open deliberately
and is the first thing to decide at planning time; it was NOT settled during migration, because the
migration procedure forbids amending an absorbing record mid-dispatch. The second reference needs
no action beyond the status correction: this record already rules that record out as "NOT this
record's subject," and that ruling stands independently of its status.

---

### 596. Separate generator-written files from hand-edited read-only scope declarations
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 593, Task 594, Task 595, Task 597, Task 599

**Description**: Agent-system change request from the /orchestrate conclusion stage (channel b), approved by the user.

ORIGINATING EVIDENCE (issue-log entry; audit the proposal against it before acting):
- {task 918, iss_1794387273674_2UjfIi}

OBSERVED DEFECT (severity: minor). Two provisions of ONE plan contradicted each other about the
same file. 918's plan risk table declared
`FormalSystem/Metalogic/Decidability/RaySummary/README.md` READ-ONLY (a sibling task holds it in
its `file_scope`), while that same plan's Phase 7 Scope Hypothesis instructed the implementer to
"add any file they touch that is absent here" -- and `check-module-invariants.sh --emit-inventory`
rewrites four tracked files, that README among them.

The implementation resolved it by running the regeneration anyway (leaving the INV gate red from
the task's own new module was the worse outcome) and recorded the tension rather than silently
picking a side.

ROOT SHAPE OF THE DEFECT. The plan-authoring contract has a single category -- "read-only" --
covering two materially different things: a file a HUMAN/agent must not hand-edit because another
task owns it, and a file a GENERATOR rewrites wholesale as a side effect of a gate the plan
itself requires to be green. The second is not an edit the plan can decline to make; declaring it
read-only states an obligation the plan cannot keep.

CHANGE REQUEST. Reconcile the contract so a risk table's read-only declaration and a phase's
generated-file regeneration surface cannot disagree. The suggested shape (not mandated -- assess
it): require generator-written files to be declared as a DISTINCT category from hand-edited
read-only ones, so a plan can say "this file will be rewritten by <generator>, not hand-edited,
and that is expected" without either lying about read-only status or being silently out of scope.
Whatever shape is chosen must also settle how such a file interacts with the Scope-Hypothesis
self-consistency obligation and with a sibling task's `file_scope` claim on the same path.

CURRENT STATE TO READ FIRST. plan-format.md already carries a "Files to modify" authoring shape
with its own enforcement level, a "### Scope-Hypothesis / task-list self-consistency obligation",
and a "## Risks & Mitigations" section in the skeleton. The fix almost certainly belongs in the
interaction between those, not in a new top-level section.

EDIT TARGET (source store, NOT the deployed mirror). Per .claude/rules/source-store-deploy-boundary.md,
`.claude/**` here is a gitignored deploy artifact; source_dir for the `core` extension resolves
from .claude-extensions.json to /home/benjamin/.config/nvim/agent-system/extensions/core. Edit:
- /home/benjamin/.config/nvim/agent-system/extensions/core/context/formats/plan-format.md
  (the "Files to modify" enforcement-level subsections, the Scope-Hypothesis self-consistency
  obligation, and the "## Risks & Mitigations" skeleton entry)

NOTE ON FILE TERRITORY: plan-format.md is shared with the sibling tasks created from this same
approved batch; this task is last in that serialized chain.

OPEN-RECORD RECONCILIATION -- READ THIS BEFORE PLANNING (backlog audit run at creation time;
verdict recorded verbatim in this entry's `audit_verdict` field). Verdict `subset-of-open` against
#912 `coupled_generated_surfaces_in_plan_authoring` [not_started]: this task's entire declared
file scope (`core/context/formats/plan-format.md`) is a mechanical SUBSET of #912's, and the
subject is adjacent rather than merely co-located.

#912's Defect A targets the same mechanism from the other side: it asks for "a general,
repo-agnostic coupled-generated-surface declaration obligation in
core/context/formats/plan-format.md's 'Files to modify' contract", i.e. that a phase whose edits
move a quantity a generated artifact derives MUST declare that artifact's path in the SAME phase's
Files to modify block and schedule its regeneration there. #912 names
`scripts/check-module-invariants.sh` and the generated README inventory blocks explicitly -- the
very generator and the very README this task's evidence is about.

RULING, rendered at creation time rather than deferred: this record is filed as a REFINEMENT of
#912's remedy (i), not as independent work, and carries a hard dependency on #912. #912 establishes
that a generated surface must be DECLARED; this record adds the distinction #912 does not make --
that a generator-written file is a DIFFERENT CATEGORY from a hand-edited read-only one, so a risk
table cannot declare the former read-only without stating an obligation the plan cannot keep. The
918 evidence is the post-#912-filing recurrence that shows declaration alone is insufficient.

THEREFORE, explicitly admissible outcomes for this record, to be decided in its own research phase
rather than assumed: (a) if #912's implementation already distinguishes generator-written from
hand-edited read-only scope when it lands, close this record as covered, naming #912's artifact as
the discharging evidence -- do NOT re-litigate it; (b) otherwise, implement the distinction here on
top of #912's landed obligation. Silently duplicating #912's remedy is the one outcome ruled out.
=== MIGRATION NOTE (filed in this repository, not in the one that generated it) ===

ORIGIN. This record was created by the conclusion stage (channel (b), agent-system changes) of an
/orchestrate invocation over the ProofChecker repository, user-approved at the lead level and
dispatched to the meta builder for task creation only. It was first written into that repository's
task space by mistake and migrated here, because its work targets the shared source store under
~/.config/nvim/agent-system/** and therefore cannot be performed or committed from the repository
it was authored in. The description above this note is preserved verbatim from that authoring,
including every iss_* citation id; only this note was added.

CITATION RESOLVABILITY (how the cross-repo citation requirement was discharged). Every iss_* id
cited above was confirmed present in the originating repository and nowhere else. Read from inside
this repository a bare specs/NNN_.../issues.jsonl path resolves to nothing, so the approach chosen
here is REPO-QUALIFIED ABSOLUTE PATHS. The two issue logs holding every id cited above are:
  /home/benjamin/Projects/BimodalLogic/specs/917_forward_slack_witnessed_discharge_or_refutation/issues.jsonl
  /home/benjamin/Projects/BimodalLogic/specs/918_ladder_cell_index_positive_factorization/issues.jsonl
Each cited id was verified to resolve in one of those two files at migration time. Where the text
above names a bare task number from the originating repository, read it as a pointer into that
repository's space, never this one's.

FILE SCOPE. The scope above declares source-store paths only, matching this repository's house
style. The authoring repository recorded them as absolute ~/.config/nvim/agent-system/** paths;
they are relativized here because agent-system/** is a real path in this repository's tree, which
is what this repository's own admission overlap gate runs over. This is a consequence of the move,
not a correction of an authoring error.

DROPPED DEPENDENCY EDGES, RULED ON EXPLICITLY. The authoring repository gave this record numeric
dependency edges on two records in ITS space. Those numbers are meaningless in this repository's
space, so the edges were dropped rather than carried across or silently reinterpreted. Neither
record has been migrated here yet; both are part of the known mis-sited-agent-system-task delta
that this repository already tracks. Their durable anchors are the slugs
coupled_generated_surfaces_in_plan_authoring and batch_gate_deferral_narrowing_for_project_sources.
Re-point the edge at whichever one is migrated here if it lands before this record is planned;
until then, read whichever of the two touches this record's own file_scope before planning, so
nothing plans against a stale reading of a file they will rewrite.

EDGES RE-POINTED (amended 2026-11-11). The paragraph above recorded that the two records whose
numeric edges were dropped on migration had not yet been migrated into this repository. Both have
since been migrated in a later sweep of the same backlog and are live here, so the edges they
stood for are now expressible and have been restored as real dependency edges on this record:
coupled_generated_surfaces_in_plan_authoring and
batch_gate_deferral_narrowing_for_project_sources. Match on those slugs; the numbers now carried
in this record's dependencies array belong to this repository's own space. Nothing else about the
dropped-edge reasoning changes -- it records correctly why the source repository's numbers could
not be carried across.

---

### 595. Define Goal Polarity semantics for decision-gate plans
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 539, Task 593, Task 594, Task 597, Task 599

**Description**: Agent-system change request from the /orchestrate conclusion stage (channel b), approved by the user.

ORIGINATING EVIDENCE (issue-log entry; audit the proposal against it before acting):
- {task 917, iss_1794372876974_DWXNdc}

OBSERVED DEFECT (severity: minor). plan-format.md requires a `## Lean Challenge Statements` block
whose identifier set equals the plan's Goals, and lean-plan-compliance-check.sh's Final
Verification Stage spot-check then requires every named identifier to be PRESENT in the resolved
Lean source roots. A DECISION-GATE plan -- one whose later phases may legitimately close
`[COMPLETED WITH EXCLUSIONS]` because the gate resolved the other way -- cannot satisfy those
must-exist semantics. The `refutation` polarity is equally wrong for it: the identifiers are not
required to be ABSENT either.

917 worked around this by declaring an explicit non-`refutation` Goal Polarity value, which makes
the spot-check record `compliance_check: "skipped"` with a stated reason. That is the documented
mixed-polarity escape hatch, used here for a purpose it was not written for.

CHANGE REQUEST. The polarity vocabulary has no `conditional` value. Pick one of two resolutions
and implement it fully:
(a) add a `conditional` value with DEFINED check semantics for decision-gate plans (what the
    spot-check asserts, and what it records, when the gate may foreclose a Goal); or
(b) document the non-`refutation`-polarity workaround as the SANCTIONED route for decision-gate
    plans, named as such in plan-format.md, so the next planner does not rediscover it.
Resolution (b) is cheaper and may well be correct -- do not assume (a) is the answer. Whichever
is chosen, the existing `refutation` and mixed-polarity semantics must not change behaviour for
plans already relying on them.

CURRENT STATE TO READ FIRST. plan-format.md's "## Goal Polarity (optional, lean/lean4 plans)"
section already defines: field-absent default (every identifier must be present), `refutation`
(every identifier must be absent), and the mixed-polarity ruling (any explicitly declared
non-`refutation` value records `skipped` with a stated reason). Note the implication: the escape
hatch already works mechanically -- what is missing is naming it for this case.

EDIT TARGET (source store, NOT the deployed mirror). Per .claude/rules/source-store-deploy-boundary.md,
`.claude/**` here is a gitignored deploy artifact; source_dir resolves from .claude-extensions.json
to /home/benjamin/.config/nvim/agent-system/extensions/{core,lean}. Edit:
- /home/benjamin/.config/nvim/agent-system/extensions/core/context/formats/plan-format.md
  (the "## Goal Polarity (optional, lean/lean4 plans)" section)
- /home/benjamin/.config/nvim/agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh
  (only if resolution (a) is chosen)
- /home/benjamin/.config/nvim/agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh

NOTE ON FILE TERRITORY: plan-format.md and lean-plan-compliance-check.sh are shared with the
sibling tasks created from this same approved batch; this task is serialized behind the
symmetric-pair phase-sizing task, which is itself behind the pinned-signature-measurement task.

OPEN-RECORD RECONCILIATION (backlog audit run at creation time; verdict recorded verbatim in this
entry's `audit_verdict` field). Verdict `overlaps-open` against #912
`coupled_generated_surfaces_in_plan_authoring` and #914
`batch_gate_deferral_narrowing_for_project_sources`, both [not_started], 1 shared path each:
`core/context/formats/plan-format.md`. RULING: not duplicates -- file territory only; neither
record concerns Goal Polarity. Dependency edges on both are recorded rather than exclusions.
Separately, the audit's highest-scoring closed match is #785
`lean_plan_gate_collision_authoring_guidance` (semantic 0.68), which authored the gate-collision
conditions this plan-format area sits in, and #827 `plan_self_consistency_and_artifact_existence`
(0.64). Read both before planning and decide explicitly whether the decision-gate polarity case is
already addressed there; the 917 evidence is a post-closure recurrence, which is why it is filed.
=== MIGRATION NOTE (filed in this repository, not in the one that generated it) ===

ORIGIN. This record was created by the conclusion stage (channel (b), agent-system changes) of an
/orchestrate invocation over the ProofChecker repository, user-approved at the lead level and
dispatched to the meta builder for task creation only. It was first written into that repository's
task space by mistake and migrated here, because its work targets the shared source store under
~/.config/nvim/agent-system/** and therefore cannot be performed or committed from the repository
it was authored in. The description above this note is preserved verbatim from that authoring,
including every iss_* citation id; only this note was added.

CITATION RESOLVABILITY (how the cross-repo citation requirement was discharged). Every iss_* id
cited above was confirmed present in the originating repository and nowhere else. Read from inside
this repository a bare specs/NNN_.../issues.jsonl path resolves to nothing, so the approach chosen
here is REPO-QUALIFIED ABSOLUTE PATHS. The two issue logs holding every id cited above are:
  /home/benjamin/Projects/BimodalLogic/specs/917_forward_slack_witnessed_discharge_or_refutation/issues.jsonl
  /home/benjamin/Projects/BimodalLogic/specs/918_ladder_cell_index_positive_factorization/issues.jsonl
Each cited id was verified to resolve in one of those two files at migration time. Where the text
above names a bare task number from the originating repository, read it as a pointer into that
repository's space, never this one's.

FILE SCOPE. The scope above declares source-store paths only, matching this repository's house
style. The authoring repository recorded them as absolute ~/.config/nvim/agent-system/** paths;
they are relativized here because agent-system/** is a real path in this repository's tree, which
is what this repository's own admission overlap gate runs over. This is a consequence of the move,
not a correction of an authoring error.

DROPPED DEPENDENCY EDGES, RULED ON EXPLICITLY. The authoring repository gave this record numeric
dependency edges on two records in ITS space. Those numbers are meaningless in this repository's
space, so the edges were dropped rather than carried across or silently reinterpreted. Neither
record has been migrated here yet; both are part of the known mis-sited-agent-system-task delta
that this repository already tracks. Their durable anchors are the slugs
coupled_generated_surfaces_in_plan_authoring and batch_gate_deferral_narrowing_for_project_sources.
Re-point the edge at whichever one is migrated here if it lands before this record is planned;
until then, read whichever of the two touches this record's own file_scope before planning, so
nothing plans against a stale reading of a file they will rewrite.

EDGES RE-POINTED (amended 2026-11-11). The paragraph above recorded that the two records whose
numeric edges were dropped on migration had not yet been migrated into this repository. Both have
since been migrated in a later sweep of the same backlog and are live here, so the edges they
stood for are now expressible and have been restored as real dependency edges on this record:
coupled_generated_surfaces_in_plan_authoring and
batch_gate_deferral_narrowing_for_project_sources. Match on those slugs; the numbers now carried
in this record's dependencies array belong to this repository's own space. Nothing else about the
dropped-edge reasoning changes -- it records correctly why the source repository's numbers could
not be carried across.

---

### 594. Size symmetric-pair phases and iteration obligations separately
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 593, Task 597, Task 599

**Description**: Agent-system change request from the /orchestrate conclusion stage (channel b), approved by the user.

ORIGINATING EVIDENCE (issue-log entry; audit the proposal against it before acting):
- {task 918, iss_1794387530357_nlDygI}

OBSERVED DEFECT (severity: costly). Phase sizing. 918's Phase 3 budgeted 2.5 hours and an
estimated +220 lines for "both directions" of the composite splice. The raising primitive's
ADMISSIBILITY HALF ALONE came to +276 lines -- the single estimate for a symmetric pair was
already exceeded by one of its two halves.

Two compounding omissions, both invisible in the plan's task list:
- The raise must be ITERATED to reach an exact multiple of `P + 1`. The only landed iterate
  carries the pending-forever hypothesis that the task's own regime DENIES -- in two separate
  places. None of this appeared as a task-list item.
- The composite's formulation had to be REDESIGNED mid-phase to be iterable at all.

Outcome: three of seven phases landed rather than seven.

CHANGE REQUEST. Add a plan-authoring rule with two clauses:
(1) A phase claiming "both directions" -- or any symmetric pair, biconditional, or round-trip of
    a primitive -- must size and schedule EACH DIRECTION SEPARATELY. One budget covering a
    symmetric pair is not a budget.
(2) An ITERATION or CLOSURE obligation on a landed primitive (iterate to reach a multiple, take a
    transitive/reflexive closure, discharge a hypothesis the regime denies) must appear as its
    OWN NAMED task-list item, not be absorbed into the primitive's phase.
Make both clauses checkable: state the enforcement level (blocking vs advisory) in the same style
as plan-format.md's existing enforcement-level subsections, and say what a reviewer or script
looks for.

CURRENT STATE TO READ FIRST. plan-format.md already carries "## Implementation Phases (format)",
a "### Counts-are-hypotheses obligation", a "### Cross-phase ceiling consistency obligation", and
per-obligation "### Enforcement level" subsections -- the new rule should match that established
shape rather than invent a new one. hard-mode-routing.md separately states phase sizing (H8) as
"each phase bounded to one agent run (~100-500 lines output)"; the +276-line half inside a
+220-line budget is a direct H8 datapoint, so check whether H8's wording also needs the
symmetric-pair clause. planner-agent.md is the agent that must actually apply the rule.

EDIT TARGET (source store, NOT the deployed mirror). Per .claude/rules/source-store-deploy-boundary.md,
`.claude/**` here is a gitignored deploy artifact; source_dir for the `core` extension resolves
from .claude-extensions.json to /home/benjamin/.config/nvim/agent-system/extensions/core. Edit:
- /home/benjamin/.config/nvim/agent-system/extensions/core/context/formats/plan-format.md
  ("## Implementation Phases (format)" and its obligation/enforcement-level subsections)
- /home/benjamin/.config/nvim/agent-system/extensions/core/context/guides/hard-mode-routing.md
  (the H8 phase-sizing entry)
- /home/benjamin/.config/nvim/agent-system/extensions/core/agents/planner-agent.md

NOTE ON FILE TERRITORY: plan-format.md is shared with the sibling tasks created from this same
approved batch; this task is serialized behind the pinned-signature-measurement task.

OPEN-RECORD RECONCILIATION (backlog audit run at creation time; verdict recorded verbatim in this
entry's `audit_verdict` field). The audit emitted `duplicate-of-open` against #912
`coupled_generated_surfaces_in_plan_authoring` [not_started] (2 shared paths:
`core/context/formats/plan-format.md`, `core/agents/planner-agent.md`; semantic score 0.40).
RULING: NOT a duplicate -- the shared verdict is driven by file territory, not subject. #912's two
defects are (A) coupled generated surfaces going undeclared in a phase's Files to modify, and (B)
`linter.style.longFile` acceptance-window semantics. Neither is phase SIZING of a symmetric pair,
and neither covers an unscheduled iteration/closure obligation. What IS shared is the authoring
surface: #912 adds a declaration obligation to plan-format.md's "Files to modify" contract and adds
a lean-context pointer to planner-agent.md. A dependency edge on #912 is recorded rather than an
exclusion, so this task amends plan-format.md and planner-agent.md after #912's edits land, not
against a stale reading of them. #914 also carries plan-format.md in its scope; an edge on it is
recorded for the same reason.
=== MIGRATION NOTE (filed in this repository, not in the one that generated it) ===

ORIGIN. This record was created by the conclusion stage (channel (b), agent-system changes) of an
/orchestrate invocation over the ProofChecker repository, user-approved at the lead level and
dispatched to the meta builder for task creation only. It was first written into that repository's
task space by mistake and migrated here, because its work targets the shared source store under
~/.config/nvim/agent-system/** and therefore cannot be performed or committed from the repository
it was authored in. The description above this note is preserved verbatim from that authoring,
including every iss_* citation id; only this note was added.

CITATION RESOLVABILITY (how the cross-repo citation requirement was discharged). Every iss_* id
cited above was confirmed present in the originating repository and nowhere else. Read from inside
this repository a bare specs/NNN_.../issues.jsonl path resolves to nothing, so the approach chosen
here is REPO-QUALIFIED ABSOLUTE PATHS. The two issue logs holding every id cited above are:
  /home/benjamin/Projects/BimodalLogic/specs/917_forward_slack_witnessed_discharge_or_refutation/issues.jsonl
  /home/benjamin/Projects/BimodalLogic/specs/918_ladder_cell_index_positive_factorization/issues.jsonl
Each cited id was verified to resolve in one of those two files at migration time. Where the text
above names a bare task number from the originating repository, read it as a pointer into that
repository's space, never this one's.

FILE SCOPE. The scope above declares source-store paths only, matching this repository's house
style. The authoring repository recorded them as absolute ~/.config/nvim/agent-system/** paths;
they are relativized here because agent-system/** is a real path in this repository's tree, which
is what this repository's own admission overlap gate runs over. This is a consequence of the move,
not a correction of an authoring error.

DROPPED DEPENDENCY EDGES, RULED ON EXPLICITLY. The authoring repository gave this record numeric
dependency edges on two records in ITS space. Those numbers are meaningless in this repository's
space, so the edges were dropped rather than carried across or silently reinterpreted. Neither
record has been migrated here yet; both are part of the known mis-sited-agent-system-task delta
that this repository already tracks. Their durable anchors are the slugs
coupled_generated_surfaces_in_plan_authoring and batch_gate_deferral_narrowing_for_project_sources.
Re-point the edge at whichever one is migrated here if it lands before this record is planned;
until then, read whichever of the two touches this record's own file_scope before planning, so
nothing plans against a stale reading of a file they will rewrite.

EDGES RE-POINTED (amended 2026-11-11). The paragraph above recorded that the two records whose
numeric edges were dropped on migration had not yet been migrated into this repository. Both have
since been migrated in a later sweep of the same backlog and are live here, so the edges they
stood for are now expressible and have been restored as real dependency edges on this record:
coupled_generated_surfaces_in_plan_authoring and
batch_gate_deferral_narrowing_for_project_sources. Match on those slugs; the numbers now carried
in this record's dependencies array belong to this repository's own space. Nothing else about the
dropped-edge reasoning changes -- it records correctly why the source repository's numbers could
not be carried across.

---

### 593. Require pinned Lean Challenge signatures to be measured at plan time
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 451, Task 588, Task 597, Task 599

**Description**: Agent-system change request from the /orchestrate conclusion stage (channel b), approved by the user.

ORIGINATING EVIDENCE (issue-log entries; audit the proposal against these before acting):
- {task 917, iss_1794374793101_psy7sY}
- {task 917, iss_1794375246019_OW3KwL}

OBSERVED DEFECT (severity: blocking). Pinned Lean Challenge signatures were authored without
being measured. 917's Phase 4 pinned statement for `exists_deleted_ladderPath_of_next_region_nxt`
was unprovable AS PINNED -- incomplete by exactly one hypothesis (`nxtAt g z <= cntAt g z`).

The plan's own Decision 3 had assumed every pin between `z` and the deleted block is undisplaced.
Their POSITIONS are; but `delCnt` lowers the VALUE of the pin starting the region that contains
the block, by exactly `l`. The deficit was measured by compiling the proof with and without the
hypothesis (both variants preserved under that task's evidence/), the phase was marked BLOCKED
per lean plan-compliance.md's Statement Fidelity rule rather than laundering the extra hypothesis
under the pinned name, and a mid-task plan revision was required.

THE PRACTICE THAT AVOIDED IT ALREADY EXISTS, VOLUNTARILY. 918's planner then measured all four of
its pinned arithmetic statements through `lake env lean` BEFORE closing the plan, and deliberately
left its gate-dependent signatures unpinned -- recording in its own Decisions that an unmeasured
pin is exactly what forced 917's revision.

CHANGE REQUEST. Promote that voluntary practice into the plan-authoring contract: a pinned
Challenge signature must EITHER be compiled sorry-free at plan time (evidence recorded) OR be
explicitly marked unpinned / gate-dependent. Define what "measured" means operationally (what
command, what evidence, where recorded) and what the compliance checker does with an unmeasured
pin, so the obligation is checkable rather than aspirational.

CONSTRAINT TO PRESERVE. Statement Fidelity must stay intact: the point is not to permit
weakening a pinned statement once reality disagrees, it is to make the disagreement surface at
plan time instead of mid-implementation.

EDIT TARGET (source store, NOT the deployed mirror). Per .claude/rules/source-store-deploy-boundary.md,
`.claude/**` here is a gitignored deploy artifact; source_dir resolves from .claude-extensions.json
to /home/benjamin/.config/nvim/agent-system/extensions/{core,lean}. Edit:
- /home/benjamin/.config/nvim/agent-system/extensions/core/context/formats/plan-format.md
  (the "## Lean Challenge Statements (format, lean/lean4 plans only)" section)
- /home/benjamin/.config/nvim/agent-system/extensions/lean/rules/plan-compliance.md
  (the "## Statement Fidelity" section)
- /home/benjamin/.config/nvim/agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh
- /home/benjamin/.config/nvim/agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh

NOTE ON FILE TERRITORY: plan-format.md and lean-plan-compliance-check.sh are shared with the
sibling tasks created from this same approved batch (goal-polarity semantics for decision-gate
plans; generator-written vs read-only scope; symmetric-pair phase sizing). This task is first in
that serialized chain; the others depend on it.

OPEN-RECORD RECONCILIATION (backlog audit run at creation time; verdict recorded verbatim in this
entry's `audit_verdict` field). Verdict `overlaps-open` against #912
`coupled_generated_surfaces_in_plan_authoring` and #914
`batch_gate_deferral_narrowing_for_project_sources`, both [not_started], 1 shared path each:
`core/context/formats/plan-format.md`. RULING: not duplicates -- neither record concerns Lean
Challenge pin measurement; the shared verdict is file territory only. Dependency edges on both are
recorded rather than exclusions, so this task amends plan-format.md after their edits land.
Separately, two CLOSED records sit near this subject and must be decided explicitly rather than
silently resurrected or silently skipped: #813 `lean_plan_challenge_block_authoring_contract` and
#824 `fixture_dependent_challenge_statement_pinning` (both surfaced `covered-by-closed`). Read
both before planning: if either already fixes the measurement obligation, say so and close this
record against it; the 917 evidence is a post-closure recurrence, which is why it is filed.
=== MIGRATION NOTE (filed in this repository, not in the one that generated it) ===

ORIGIN. This record was created by the conclusion stage (channel (b), agent-system changes) of an
/orchestrate invocation over the ProofChecker repository, user-approved at the lead level and
dispatched to the meta builder for task creation only. It was first written into that repository's
task space by mistake and migrated here, because its work targets the shared source store under
~/.config/nvim/agent-system/** and therefore cannot be performed or committed from the repository
it was authored in. The description above this note is preserved verbatim from that authoring,
including every iss_* citation id; only this note was added.

CITATION RESOLVABILITY (how the cross-repo citation requirement was discharged). Every iss_* id
cited above was confirmed present in the originating repository and nowhere else. Read from inside
this repository a bare specs/NNN_.../issues.jsonl path resolves to nothing, so the approach chosen
here is REPO-QUALIFIED ABSOLUTE PATHS. The two issue logs holding every id cited above are:
  /home/benjamin/Projects/BimodalLogic/specs/917_forward_slack_witnessed_discharge_or_refutation/issues.jsonl
  /home/benjamin/Projects/BimodalLogic/specs/918_ladder_cell_index_positive_factorization/issues.jsonl
Each cited id was verified to resolve in one of those two files at migration time. Where the text
above names a bare task number from the originating repository, read it as a pointer into that
repository's space, never this one's.

FILE SCOPE. The scope above declares source-store paths only, matching this repository's house
style. The authoring repository recorded them as absolute ~/.config/nvim/agent-system/** paths;
they are relativized here because agent-system/** is a real path in this repository's tree, which
is what this repository's own admission overlap gate runs over. This is a consequence of the move,
not a correction of an authoring error.

DROPPED DEPENDENCY EDGES, RULED ON EXPLICITLY. The authoring repository gave this record numeric
dependency edges on two records in ITS space. Those numbers are meaningless in this repository's
space, so the edges were dropped rather than carried across or silently reinterpreted. Neither
record has been migrated here yet; both are part of the known mis-sited-agent-system-task delta
that this repository already tracks. Their durable anchors are the slugs
coupled_generated_surfaces_in_plan_authoring and batch_gate_deferral_narrowing_for_project_sources.
Re-point the edge at whichever one is migrated here if it lands before this record is planned;
until then, read whichever of the two touches this record's own file_scope before planning, so
nothing plans against a stale reading of a file they will rewrite.

EDGES RE-POINTED (amended 2026-11-11). The paragraph above recorded that the two records whose
numeric edges were dropped on migration had not yet been migrated into this repository. Both have
since been migrated in a later sweep of the same backlog and are live here, so the edges they
stood for are now expressible and have been restored as real dependency edges on this record:
coupled_generated_surfaces_in_plan_authoring and
batch_gate_deferral_narrowing_for_project_sources. Match on those slugs; the numbers now carried
in this record's dependencies array belong to this repository's own space. Nothing else about the
dropped-edge reasoning changes -- it records correctly why the source repository's numbers could
not be carried across.

---

### 586. Stand up the suite and gate wall-clock cost consumer: delete, optimize, or demote every suite the probe indicts
- **Status**: [PARTIAL]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 476, Task 776
- **Research**: [586_suite_gate_cost_standing_consumer/reports/02_suite-cost-verdict-table.md]
- **Plan**: [586_suite_gate_cost_standing_consumer/plans/02_suite-cost-consumer-actions.md]
- **Summary**: [586_suite_gate_cost_standing_consumer/summaries/02_suite-cost-consumer-actions-summary.md]

**Description**: STANDING CONSUMER for the suite/gate wall-clock cost probes (measure-gate-costs.sh -> gate-cost-model.csv, tests/suite-cost-hints.txt), neither of which has a consumer acting on its output. Filed as ONE standing task per ROADMAP Settled decision 16 (a systemic cost is filed against a probe's output, not as a stream of point defects), which also records that the predecessor probe has had no standing consumer since its own work landed.

MEASURED 2026-11-10, CARRIED-UNVERIFIED, re-derive first: 149 suites, 23.5 min total serial wall time; the top 10 are 78% of that and test-gate-cache-equivalence.sh alone is 38% (543s). gate-cost-model.csv puts gate8 at 662,462ms. 35 of 149 suites re-invoke the full run-all.sh or verify-deploy.sh inside throwaway fixture copies; 1,780 leaked /tmp fixtures totalling 1.1GB were observed, because run-all.sh dispatches suites under 'timeout -k 5 600' and SIGKILL skips the EXIT trap.

NOT A DUPLICATE of the archived systematic script-and-test-corpus-efficiency record, and the backlog audit's 50% semantic match on it is the recall-biased over-inclusion that matcher's own header warns about. That record optimised for CORPUS SIZE (duplication, boilerplate, NET-TEST/NET-MD deletion deltas), not wall clock. Its one runtime-touching phase built a shared deployed-tree fixture and found the eligible consumer set to be exactly ONE suite, explicitly excluding gate-cache-equivalence and the other flag-matrix meta-suites BY CONSTRUCTION on the ground that 'the variance across invocations is what it verifies'. That exclusion is precisely why the expensive suites survived, and this record's objective function (wall clock, with deletion authority) is different.

OWNER RULING: this audit MAY DELETE suites outright, not merely optimize or demote them. Settled discrimination rule for the recursive meta-suite class: DELETE when a verify-deploy gate already asserts the same property against the real tree; KEEP when the fixture reaches a state the real tree cannot be put into (crash nets, stale-lock reclaim, nested invocation, fail-open degradation).

Seed report: specs/586_suite_gate_cost_standing_consumer/reports/01_suite-gate-cost-audit.md

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh.
=== AMENDMENT 2026-11-26: FOUR FINDINGS RE-DERIVED LIVE, ONE OF THEM A CHANGE IN KIND ===

Re-derived this date from agent-system/extensions/core/scripts/tests/suite-cost-hints.txt and
scripts/tests/run-all.sh, independently of the carried 2026-11-10 figures above. Two of the
carried figures CORROBORATE within rounding and may now be treated as re-derived rather than
carried-unverified: the hinted corpus totals 1,406,493ms across 156 hinted suites (23.4 min
serial), and test-gate-cache-equivalence.sh accounts for 543,000ms of it (39%). The suite count
has grown from the carried 149 to 184 test-*.sh files in core, and 220 across all extensions.

(1) A CHANGE IN KIND, not degree -- the tail suite no longer merely dominates, it now returns
NOTHING. run-all.sh dispatches every suite under a uniform RUN_ALL_SUITE_TIMEOUT_S bound of 600s
(scripts/tests/run-all.sh, `timeout -k 5 "$RUN_ALL_SUITE_TIMEOUT_S"`). At the carried 543s,
test-gate-cache-equivalence.sh fit inside that bound with ~57s of headroom. It no longer does: it
was observed exceeding the bound and being killed twice independently on this date, by two
separate dispatches, and the harness itself tags the result "1 expected, 0 NEW" via its
known-failures.txt row. The sweep therefore now spends its single largest cost block -- a full ten
minutes -- to obtain zero verification signal. This reframes the discrimination rule above for
this one suite: the DELETE-vs-KEEP question is no longer only about whether a verify-deploy gate
asserts the same property, because a suite that cannot finish inside the harness's own bound is
asserting nothing either way. Rule explicitly on whether the remedy is to fix it, split it,
raise or tighten its bound, or move it to a cost class the sweep does not run -- and if it is
reclassified out of the sweep, name its new home rather than leaving it homeless.

(2) PARALLELISM IS CAPPED FAR BELOW THE HOST. run-all.sh sets JOBS_CAP=4 as a fixed constant, so
`--jobs auto` resolves to 4 on a host reporting nproc=24. The script's own header carries a
rejected-alternatives note arguing that raising the cap "would buy nothing", explicitly derived
against suite-cost-hints.txt's figures at the time it was written. That derivation predates the
current profile, in which a single killed 600s suite sets the wall-clock floor regardless of job
count -- which both weakens the case for raising the cap (Amdahl: the tail dominates) AND changes
what the remaining ~863s of work costs at 4 jobs versus more. Re-derive the cap against measured
evidence; do not assume either direction, and if the existing note's conclusion survives
re-derivation, say so rather than silently leaving it unexamined.

(3) A SERIAL PREFIX RUNS BEFORE THE POOL. Seven suites named in run-all.sh's
LOAD_SENSITIVE_BASENAMES array (test-lake-build-guard.sh, test-state-write-concurrency.sh,
test-state-write-regen-timing.sh, test-four-tier-conflict.sh, test-run-all-parallel.sh,
test-lint-shellcheck-parallel.sh, test-gate-lock.sh) are run alone and serially BEFORE the
parallel pool starts, regardless of --jobs, because they make timing or lock-contention
assertions. That is a sound reason to serialize them, so this is a measurement request rather
than a defect report: the prefix's own wall-clock contribution is not currently stated anywhere,
so it cannot be weighed against the pool's.

(4) 28 SUITES ARE SCHEDULED BLIND. suite-cost-hints.txt carries 156 entries against 184 core
suites on disk. Scheduling order is derived from that file, so 28 suites are ordered with no cost
data at all. Regenerate hints covering every suite; the file's own header already states it is a
re-runnable probe output rather than a hand-curated snapshot, and that truncating it must never
change WHICH suites run, only their order.

(5) --full-sweep MULTIPLIES PER ROOT. scripts/verify-touched.sh's --full-sweep branch loops over
every declared root, resolving each root's own run-all.sh and invoking the complete unnarrowed
battery once per root. In a repository declaring several roots the whole cost above is paid per
root. Note this interacts with the narrowing-data work filed separately against
suite-selection-map.data / suite-selection-noclass.data: that work makes a TOUCHED-PATH pass
narrower, whereas --full-sweep deliberately skips resolution entirely, so it is untouched by
better mapping data and needs its own answer here.

DELIVERABLES THIS AMENDMENT ADDS. A real timing profile captured from run-all.sh's own --timings
output rather than from the hinted file; an explicit ruling on test-gate-cache-equivalence.sh per
(1); a re-derivation of JOBS_CAP per (2); the serial prefix's measured cost per (3); and
regenerated hints covering all 184 suites per (4).

INVARIANT, unchanged and non-negotiable. The owner ruling above grants deletion authority; it
does not grant coverage reduction as a way to buy wall clock. No suite may leave the battery
merely because it is slow, and any suite reclassified out of the sweep must have its new home
named explicitly. Converting a slow check into a silent one is the failure mode to avoid.

---

### 576. Record the Lean verification-tier gate-naming rule, the Constraints-consumed marker duty, and the build-guard replay window
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 533, Task 549

**Description**: Add three new conditions to the Lean plan-authoring gate-collisions checklist, each one a fact a
plan can enumerate in advance rather than discover when a phase's verification turns out not to
cover what it needed to.

MEASURED, NOT HYPOTHESIZED. All three come from completed Lean work in the consumer repository
/home/benjamin/Projects/BimodalLogic. Citations are issue-log entries, by entry_id:
  - specs/898_plus_invariance_base_without_saturation/issues.jsonl  iss_1794279386715_kPDOR6
  - specs/897_universal_cover_oriented_forest_two_way_bounded/issues.jsonl  iss_1794271994301_33gjJM
  - specs/897_universal_cover_oriented_forest_two_way_bounded/issues.jsonl  iss_1794271994258_ZM5jTE

CONDITION A -- A PER-PHASE VERIFICATION TIER THAT NAMES ONLY BUILD-SHAPED CHECKS IS SILENT ABOUT
THE REPOSITORY'S MARKER, INDEX AND LINTER-BASELINE GATES. This is the sharpest of the three and
the reason this record exists. Four consecutive phases each closed on a green full `lake build`
plus the plan's own declared interface-tier dependent builds plus `verify-deploy.sh --only-gate 4`,
and all four were COMMITTED on that evidence. `scripts/check-module-invariants.sh`, which no
phase's Verification Tier named, then reported five classes of failure introduced by exactly those
phases: C34 closed-vocabulary marker violations (twelve), C34b (three), C34a (one), C15 (two), C16
(two), plus a stale invariant baseline. All were repaired in a later phase, so nothing shipped
broken -- but the evidence four phase commits rested on was silent about real failures those
phases had introduced. The generalizable fact is that a full build covers NONE of the docstring-
marker, index-anchoring or linter-baseline gates, so a tier naming only build-shaped checks cannot
see them.

State the rule with a trigger a plan author can check before writing the criterion, not as a
blanket instruction. `check-module-invariants.sh` belongs in a phase's Verification Tier when that
phase does any of three things: (i) touches a `Constraints consumed:` docstring marker; (ii) adds
or changes a `docs/theorem-index.md` row; or (iii) changes which binders a proof actually reads --
which is what C16's `unusedArguments` linter detects, and is the least obvious of the three
because a proof refactor that leaves a signature untouched still meets it.

CONDITION B -- A BRACKETED BUNDLING BINDER PLUS A CONSTRAINT NAMED IN PROSE OWES A MARKER LINE,
AND THE MARKER VOCABULARY IS CLOSED. Two distinct facts, both observed, that belong together
because the second is the trap inside the first.

C34b flags any declaration whose docstring names a constraint while the declaration carries a
bracketed BUNDLING binder: the bundle supplies the constraint, so a prose mention without a marker
line reads as an unmarked constraint claim. The observed instance was a declaration carrying
`[F.IsRegular]` whose docstring named Saturation; the gate's own remedy is a
`Constraints consumed:` line enumerating ALL FOUR constraints that binder supplies --
Compositionality, Seriality, Limit, Saturation -- so that C34a stays green too. Enumerating only
the one the prose happened to mention satisfies C34b and then fails C34a. Any new declaration that
takes such a binder and mentions a constraint name in prose owes this line.

The trap: the `Constraints consumed:` marker vocabulary is CLOSED. A side-attributing form -- the
shape `source F': <constraints>; base F: none`, which reads naturally and which a plan did in fact
specify -- is INADMISSIBLE on the marker line, because the parser accepts only vocabulary terms
there. That is what produced twelve of the C34 violations cited above: a plan specified a marker
form the gate cannot accept, and every declaration written to that plan inherited it. A plan that
needs to express side attribution puts it in prose around the marker, never on the marker line.

CONDITION C -- `lake-build-guard.sh` REPLAYS A RECORDED RESULT WITHIN ITS 900s WINDOW, SO A BUILD
ISSUED RIGHT AFTER AN EDIT CAN REPORT THE PRE-EDIT VERDICT. Observed: the guard replayed a
recorded result of age 115s for a build issued immediately after an edit, reporting a warning that
edit had already fixed. `--no-share` is required for any build issued after an edit that lands
inside the replay window. State the window as the checkable condition (an edit newer than the
recorded result) rather than as a blanket "always pass --no-share", which would discard the
sharing the guard exists to provide.

ALREADY DOCUMENTED IN THIS SAME FILE -- DO NOT ADD A CONDITION FOR EITHER, AND DO NOT RESTATE
THEM. Two further collisions recurred in the same two tasks and are ALREADY covered by this
checklist's existing conditions, verified by reading the file as it stands:
  - A Lean line-count change drifting `typst/generated/status.typ`'s `formalsystem-line-count` and
    being refused by the pre-commit gate is Condition 1's surface (b), including the
    `--fix`-plus-stage remedy and the file-scope consequence.
  - `linter.style.longFile` tripping against a file's in-source baseline, and the
    bump-per-the-documented-convention remedy, is Condition 7, including its acceptance window.
Both recurred ANYWAY, which makes them evidence about DISCOVERABILITY rather than about missing
content: the conditions exist and were not reached by the authoring dispatch. Do not treat that as
licence to restate them more loudly. If research concludes the discoverability gap is the real
defect, say so as a finding and raise it separately rather than duplicating two conditions.

WHY CONDITIONS A AND B ARE ONE RECORD BUT MUST STAY TWO CONDITIONS. They interact -- the
`Constraints consumed:` marker is the subject of A's trigger (i) and of all of B -- and they are
nonetheless different obligations addressed to different readers at different moments: A is about
WHICH GATE a phase's verification criterion must name, read by a plan author choosing a tier; B is
about WHAT A DECLARATION'S DOCSTRING OWES, read by an implementer writing the declaration. They
are filed as one record because they land in one file and would otherwise race it, and they must
appear as two separately-triggered conditions because a reader checks them separately. A single
merged condition covering both would be unreachable from either reader's question.

SCOPE BOUND, deliberate. Extend the EXISTING checklist file; no new context file. The core
plan-format Verification Tiers section is DELIBERATELY EXCLUDED from file_scope: the gate named
here is a consumer-repository script, not a universal tier rule, and that file is claimed by
several other open records. If research concludes a core-side cross-reference is genuinely
required, STOP and raise it rather than taking that territory.

TERRITORY. `agent-system/extensions/lean/context/project/lean4/patterns/plan-authoring-gate-collisions.md`
is also claimed by the open record `lean_unusedarguments_narrow_remedy_route`, whose subject --
the narrow remedy route for the `unusedArguments` finding -- is adjacent to this record's
Condition A trigger (iii), which names that same linter as a TRIGGER without prescribing its
remedy. A dependency edge on that record is declared to serialize the shared file. Read its landed
state first: if it has already added a condition covering that linter, Condition A cites it for
the remedy and states only the trigger, rather than restating it.

Extending any of these files changes its recorded `line_count`, so
`agent-system/extensions/lean/index-entries.json` is part of THIS change and is declared in
file_scope, not left as a follow-up.

SOURCE-STORE BOUNDARY. Edit under the source store, never under a deployed `.claude/**` tree,
which is a gitignored artifact regenerated by the next deploy. Re-derive the store rather than
trusting this note: `jq -r '.extensions.lean.source_dir' .claude-extensions.json` in the consumer
repository. Note that `source_dir` is PER-EXTENSION, at `.extensions.<name>.source_dir`; a
top-level `jq -r '.source_dir'` returns null and must not be read as the key being absent.

DELIVERABLE HYGIENE. Every edited file lies outside `specs/**`, so its prose carries no
task-number references and no record-versioning language. The gate names, check identifiers
(C34, C34a, C34b, C15, C16), script names, the marker string and the vocabulary terms are durable
anchors and may be cited; the originating task numbers and issue entry_ids may NOT appear in the
guidance prose -- they live in this record only. Describe each condition as a fact a plan author
checks, never as a narration of a past incident.

ACCEPTANCE. (1) Each of the three conditions states a trigger the reader can check BEFORE writing
a criterion, and names the concrete command or marker form at issue rather than describing one.
(2) Condition A names all three trigger conditions and says plainly that a full build covers none
of the gates in question. (3) Condition B states both the enumerate-all-constraints duty and the
closed-vocabulary inadmissibility of the side-attributing form, and says why satisfying C34b alone
can still fail C34a. (4) Condition C states the replay window as a checkable condition rather than
a blanket flag instruction. (5) No condition duplicates existing Condition 1 or Condition 7.
(6) `index-entries.json`'s `line_count` for the edited file agrees with the file as landed.
(7) A redeploy reports a clean verify.

---

### 566. Document that the validate-state.sh cycle check requires --deep at every call site that specifies it
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 452, Task 480

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: Conclusion stage (channel b, agent-system change) of an /orchestrate invocation over BimodalLogic:#902 (re-assess the L-plus ZTime completeness NO-GO against CSLib omega-automata), user-approved at the lead level and dispatched to the meta builder for task creation only. FILED HERE, NOT IN BIMODALLOGIC: an agent-system change belongs in the repository that owns the source store, matching the standing precedent set by the records for the settled-user-decision route and baseline-relative gate criteria, both filed here from this same channel. BimodalLogic carries only the deployed, disposable .claude/ tree; a record filed there whose edit targets resolve only under this store cannot be worked or committed from there, which is why the audit-verdict argv record filed there was abandoned as mis-sited by owner direction, and why the mis-sited-delta migration records exist.

RESOLVING THE SOURCE STORE, because the originating session got this wrong and the correction is load-bearing: source_dir is a PER-EXTENSION key, not a top-level one. Resolve with `jq -r '.extensions.core.source_dir' .claude-extensions.json`, which yields /home/benjamin/.config/nvim/agent-system/extensions/core. The originating issue entry read the top level, found no source_dir, and concluded the source store was unreachable; that conclusion is FALSE -- the store exists and every file named below was confirmed present at filing time.

CITATION: the plan-defect cluster in BimodalLogic:specs/902_reassess_lplus_ztime_nogo_cslib_omega_automata/issues.jsonl -- entries iss_1794232152215_azaeZh, iss_1794232152239_LNegjQ, iss_1794232478589_ECQN4Z, iss_1794232478611_zThTVn, iss_1794232627189_lpNGZD. The load-bearing one is iss_1794232478589_ECQN4Z. Read these before editing; the cluster as a whole is the evidence that unsatisfiable and vacuous verification criteria are a recurring authoring failure in that session, not a single slip.

THE DEFECT. The dependency-cycle check is Check D5, inside validate-state.sh's --deep block. A bare `bash .claude/scripts/validate-state.sh` runs only the base-mode checks, NEVER reaches D5, and exits 0 either way. Nothing in the usage text a caller reads says so. Measured: a plan specified "validate-state.sh exits 0, cycle check included" as a phase verification criterion with a bare invocation. That criterion WOULD HAVE PASSED VACUOUSLY. Re-run as `validate-state.sh --deep` it reported 19 passed / 19 warnings / 0 failed, exit 0, with "No dependency cycles detected among active_projects" explicitly observed -- so the claim happened to be true, and the criterion that asserted it was still worthless. A verification criterion that cannot fail is worse than no criterion, because it manufactures confidence that nothing checked.

THE ASK, two surfaces:
(1) validate-state.sh's own usage output and --help must state that the dependency-cycle check requires --deep and is NOT run in base mode. The script's doc header already distinguishes base from --deep checks; the usage text a caller actually reads does not. Additionally, make the base-mode summary output name that deep checks were not run, so a reader of the OUTPUT -- not only a reader of the flag list -- can tell that a cycle check did not happen. The output-side notice is the part that would actually have caught the cited plan, since the plan author read output, not usage.
(2) Plan-authoring guidance (context/formats/plan-format.md, with the planner agent's verification-criteria guidance pointing at it rather than restating it) must state that a cycle-check verification criterion MUST specify --deep, naming the vacuous-pass failure mode as the reason. State the rule once; point to it from the second surface.

GENERALIZE EXACTLY ONE STEP, NO FURTHER. While here, check whether any OTHER check a plan is likely to cite as a verification criterion is likewise gated behind a flag that a bare invocation never reaches. The --strict and --archive modes are the obvious candidates, and the script's doc header notes that no current caller passes --strict. Name whichever ones are real in the same guidance sentence. Do NOT restructure the flag layout and do NOT promote D5 into base mode: the fix is honest documentation of a real gate, not a change to what the gate is or what it costs.

VERIFY: `validate-state.sh --help` states the --deep requirement for the cycle check; a base-mode run's output names that deep checks did not run; plan-format.md states that a cycle-check criterion must specify --deep and names the vacuous-pass failure mode; the planner agent points at that rule without duplicating it; and a grep of the guidance surfaces shows no remaining example specifying a bare validate-state.sh as a cycle-check criterion. Extend the existing validate-state.sh suite with a fixture pinning the base-mode "deep checks not run" notice.

TERRITORY AND ORDERING. This record declares context/formats/plan-format.md and agents/planner-agent.md, both also declared by the baseline-relative-gate-criteria record and the evidence-discipline record in this backlog. The baseline-relative record edits the same verification-criteria guidance in the same two files, so a dependency edge is FILED on it: land it first and write this rule into the structure it leaves behind, rather than having two records edit that guidance concurrently. Its subject is distinct (an absolute criterion over a gate carrying standing pre-existing findings, versus a criterion naming a check that a bare invocation cannot reach), so this is a serialization edge, not a duplication claim. The evidence-discipline record's overlap is on different sections of the same files; no edge filed, re-check at admission.

NON-GOALS. No hand-authored file under any deployed .claude/** tree; no change to which checks run in which mode and no promotion of D5 into base mode; no attempt to fix the pre-existing legacy file_scope warnings the deep run reports; no new validation script.

---

### 561. Record the load-sized bound and the diagnostic-preserving output capture on the bounded-waiter idiom
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 552, Task 737

**Description**: Record two conditions the bounded-waiter guidance assumes but never states: that a waiter's bound
must be sized from its writer's measured worst case under CONCURRENT AGENT LOAD rather than its
solo expected runtime, and that a bounded run's output capture must be one that preserves partial
output when the bound fires.

NOTHING IN ANY SCRIPT IS BROKEN AND THIS IS NOT A DATA-REPAIR RECORD. The deliverable is guidance
prose in the core extension's source store plus its index wiring.

=== THE TWO MEASURED FACTS ===

(1) A full `verify-deploy.sh` re-measurement, bounded at `timeout 540` and piped through
`tail -150`, was killed by its own 540s bound before producing ANY output, under concurrent
multi-agent CPU load -- many sibling `verify-deploy.sh` invocations were observed running
concurrently. It completed only on a retry bounded at 900s.

(2) That same killed run yielded ZERO diagnostic signal: the caller could not tell how far it had
got or which gate it died in, because the `tail` pipe emitted nothing. A direct file redirect
preserves partial output across a kill.

=== READ THIS BEFORE WRITING ANY PROSE: THE "RAISE IT TO 900" FRAMING IS WRONG TWICE OVER ===

The obvious reading of fact (1) is "the bound was too small, use 900." Do NOT write that. It is
wrong on two independent, checkable grounds, and both must be reflected in the guidance.

FIRST, 900 DOES NOT FIT. The Bash tool's `timeout` parameter has a documented CEILING of
`600000`ms (600s). An inner `timeout 900` inside a foreground Bash call can therefore never fire:
the harness auto-backgrounds the call at 600s at the latest, which is precisely the failure
`external-process-wait.md` Rule 1 step (2) and `bounded-build-waiter.md`'s canonical-idiom section
both already exist to prevent. A bound above ~540 is not a tuning choice available to the
foreground form at all; it is a statement that the job has left the foreground form's reach.

SECOND, AND MORE IMPORTANTLY, THE BOUND WAS KILLING THE WRONG THING. In the foreground form
(`timeout N cmd`), the bound kills the SUBJECT -- the work is destroyed when the bound fires. In
the detach-plus-waiter form (`cmd >log 2>&1 & pid=$!` then a bounded liveness wait), the bound
ends only the WAITING; the writer runs on and the log survives on disk, so an expired waiter costs
one more bounded call rather than the whole run. The measured incident used the foreground form
for a job that needs the detached one. Under the detached form a 540s waiter expiry is a non-event
and fact (2) cannot arise either, because the writer's output is already going to a file by
redirect.

So the correct resolution of fact (1) is NOT a bigger number. It is that a full `verify-deploy.sh`
run under concurrent batch load is `external-process-wait.md` Rule 1's sub-case 3b -- a job that
cannot fit under the 600s ceiling -- and sub-case 3b is already resolved, in full, by
`bounded-build-waiter.md`'s `### Sizing a Wait Near the Per-Call Ceiling` section: launch once
with a captured PID, then issue a SEQUENCE of separate bounded calls, each gated on liveness and
sized safely under the ceiling, reading the log once liveness ends. THAT SECTION IS ALREADY
CORRECT AND MUST NOT BE REWRITTEN. What is missing is only the sizing INPUT that tells a caller
they are in 3b rather than 3a.

=== THE SIZING INPUT IS THE ACTUAL GAP ===

`bounded-build-waiter.md` Rule 1 currently reads, in part, "Size `N` to the command's expected run
time, within whatever the calling tool allows." A caller reads "expected run time" as the duration
they have observed, which in practice is a solo run on an idle machine. Under a batch
orchestration, concurrent agent load is the NORMAL case rather than the exception, and the
measured spread for this one process crosses the ceiling: comfortably inside 540 solo, above 600
under load. The rule must say that the sizing input is the measured worst case under the
concurrency the job will actually meet, and that when that figure approaches or exceeds the
ceiling the job is 3b and takes the sequence form -- not a larger inner bound.

State this as a property of the sizing INPUT, governed by the EXISTING 3a/3b split. Do NOT
introduce a new numeric threshold of any kind: the 3a/3b split already decides when the sequence
form is warranted, and a second arbiter would contradict it. Any number cited for the tool
`timeout` parameter is `120000`ms (default) or `600000`ms (ceiling).

=== THE OUTPUT-CAPTURE CONDITION, AND THE MEASUREMENT THAT REFUTES THE OBVIOUS PHRASING ===

READ THIS BEFORE WRITING ANY PROSE. It is tempting to state fact (2) as "a pipe buffers, so never
pipe a bounded run." That is measurably WRONG and would be an over-broad prohibition. Measured
directly, a writer emitting 200 lines then sleeping, killed by a 3s bound, with the capture varied:

  (a) `cmd 2>&1 | tail -150 > out`   -- out is 0 bytes, 0 lines. TOTAL LOSS.
  (b) `cmd > out 2>&1`               -- out is 3692 bytes, 200 lines. FULL partial output.
  (c) `cmd 2>&1 | head -150 > out`   -- out is 2742 bytes, 150 lines. Output SURVIVED.
  (d) `cmd 2>&1 | cat > out`         -- out is 3692 bytes, 200 lines. Output SURVIVED IN FULL.

The pipe is not the mechanism. `cat` through a pipe preserved everything and `head -N` preserved
everything it had taken. The mechanism is specific to `tail -N`: it cannot know which lines are
the LAST N until the stream ends, so by its own semantics it emits nothing before EOF, and a kill
before EOF yields nothing at all. The rule to write is therefore a POSITIVE property, not a
blocklist: the capture must be one that writes incrementally and does not require end-of-stream,
for which a direct redirect to a file is the simple guaranteed form. Name `tail -N` as the
concrete violating instance WITH its mechanism, so a reader does not generalize to every pipe and
go looking for pipes to remove elsewhere.

A SECOND, INDEPENDENT DEFECT OF THE PIPE FORM, ALSO MEASURED. The pipeline form destroys the
`exit 124` discrimination that `external-process-wait.md` Rule 1 step (3) depends on. Measured on
the same writer, reproducibly across runs:

  `timeout 3 cmd 2>&1 | tail -150 > out`  -- the caller's `$?` is 143, PIPESTATUS is (124, 143)
  `timeout 3 cmd > out 2>&1`              -- the caller's `$?` is 124

A pipeline's exit status is its LAST command's, so the `124` that step (3) tells the caller to
read as "the bound fired, re-check state rather than reading this as a failure of the command's
subject" is not what `$?` reports; the caller sees 143 and has lost the distinction unless they
reach into `PIPESTATUS[0]`. This is worth stating because it means the pipe form degrades the
bounded-wait contract in two places at once, not just diagnostics.

=== SITING: THREE FILES, AND WHY THE THIRD IS THE ONE THAT NAMES THE GATE ===

Measured by reading the store, the generic-540 prescription the change request describes is NOT in
either pattern file in the form the request implies. Precisely:

  - `context/patterns/bounded-build-waiter.md` Rule 1 owns the local sizing rule ("Size `N` to the
    command's expected run time"). The under-load sizing input belongs HERE. Its
    `## The Canonical Idiom` section owns the `cmd >log 2>&1 & pid=$!` form; the output-capture
    condition belongs HERE, as the stated rationale for a redirect the idiom already uses.
  - `context/patterns/external-process-wait.md` carries the `540`-versus-`600` arithmetic, but its
    `timeout 540` is a `gh run watch` example and the file states explicitly that it covers "the
    case where there is no local writer to probe." A local gate run is not its case. DO NOT edit
    it; its Rule 1 sub-case 3b already points at the bounded-waiter file by name and so inherits
    whatever this record lands. This matches the standing ruling in the sibling record on this
    file family that `external-process-wait.md` carries no restatement.
  - `context/contracts/batch-gate-stage.md` is the file that actually prescribes a bound for THIS
    process. Its `## The Executable Stage Body` step 2 directs the complete `verify-deploy.sh`
    gate set -- run by `scripts/orchestrate-batch-gate.sh`, whose own header states it "Runs the
    complete verify-deploy.sh gate set EXACTLY ONCE for the whole batch" -- to be invoked via "a
    captured PID, a `kill -0` liveness loop, an outer `timeout 540` inside a single Bash tool call
    whose own `timeout` parameter is raised to `600000`."

That last prescription is the sharpest finding in this record and the reason it names a specific
file rather than only amending generic prose. It hard-codes BOTH a 540 bound AND "a single Bash
tool call" for the heaviest gate in the system, at the one site where that gate runs under
maximum batch concurrency -- exactly the conditions under which 540 was measured insufficient and
exactly where the Sizing section calls for a SEQUENCE rather than a single call. Note the
prescription is not flatly wrong: it is correct for a solo-ish run that fits, and under-specified
for the loaded run it will routinely meet. Research should decide whether the fix is to replace
"a single Bash tool call" with the sequence form by reference, or to state the load condition and
let the Sizing section's existing 3a/3b split route it. Do not resolve that by guessing here.

=== HARD SCOPE BOUNDARY: DO NOT TOUCH THE GENERATED-COPY CONTRACT BULLET ===

`bounded-build-waiter.md`'s `## Canonical Agent-Contract Bullet (Generated-Copy Source)` section
is the single authoritative source for a MUST / MUST NOT bullet pair whose MUST half names "a
captured `pid=$!`, a `kill -0` liveness loop, and an outer `timeout N`". MEASURED: the binding
string `bounded-build-waiter.md's canonical idiom VERBATIM` appears in 28 files across the
extensions tree, and `lint-agent-contracts.sh` Check H keeps every copy byte-identical by
comparing against this file. Verify with a grep for that literal string across the source store.

Both conditions in this record are plainly tempting additions to that bullet -- it already names
"an outer `timeout N`" (which this record says how to size) and it is the text agents actually
read. DO NOT ADD EITHER. Doing so converts a two-file prose change into a synchronized edit across
every carrier, gated by a blocking lint. The bullet already binds its carriers to the canonical
idiom VERBATIM and so already inherits whatever the idiom and Rule 1 say. If research concludes
the bullet genuinely must change, RAISE IT rather than executing a multi-file edit under a record
scoped and sized as a guidance change.

=== RELATIONSHIP TO THE THREE OPEN RECORDS ON THESE FILES ===

A backlog audit run at creation time returned `superset-of-open` against
`bounded_waiter_detach_form_pid_fidelity` (mechanical class `superset`, the highest semantic score
of any corpus match) and `duplicate-of-open` against `bounded_waiter_lint_beyond_rule_two` and
`bounded_block_edit_index_and_assert`. The matcher never decides duplication, so those verdicts
are a shortlist, and the ruling is recorded here rather than left implicit:

  - `bounded_waiter_detach_form_pid_fidelity` is COMPLEMENTARY, not overlapping. Its subject is
    launch-side PID fidelity -- whether the detach form's `$!` is the writer process itself -- and
    it says nothing about bound duration or output capture. This record says nothing about which
    detach form to use. They meet only in that both amend the same file's rules, and in one
    genuine adjacency worth stating once: this record's reframe pushes callers of the heaviest gate
    TOWARD the detached form, which is precisely the form whose PID fidelity that record governs.
    The two are mutually reinforcing and neither subsumes the other.
  - `bounded_waiter_lint_beyond_rule_two` is a MECHANICAL-COVERAGE record (a hook plus its tests)
    that touches this file only to record which shapes are not detectable. No prose contention.
  - `bounded_block_edit_index_and_assert` shares only `index-entries.json`.

DEPENDENCY EDGE, AND WHY AN EDGE RATHER THAN AN EXCLUSION. Those three already form a chain
(`bounded_block_edit_index_and_assert` -> `bounded_waiter_detach_form_pid_fidelity` ->
`bounded_waiter_lint_beyond_rule_two`, itself behind a completed record on `jq` reserialization of
JSON record files). This record's edits land in `bounded-build-waiter.md`, claimed by two links of
that chain, and in `index-entries.json`, claimed by a third. Per this repository's batching
discipline, shared file territory is serialized by an explicit edge rather than excluded, so this
record depends on `bounded_waiter_lint_beyond_rule_two` as the chain's current tail, extending it
to four rather than racing a fourth writer into the same two files. There is one substantive
reason beyond territory: the detach-form record's own folded-in addition edits
`### Sizing a Wait Near the Per-Call Ceiling`, the same subsection this record's 3a/3b reasoning
turns on, so landing after it means amending settled text rather than colliding in it.

=== SOURCE-STORE BOUNDARY ===

`.claude/**` is a gitignored, regenerated deploy artifact; a hand edit there is wiped by the next
regeneration and will appear to succeed while having no lasting effect. The owning extension is
`core`. RE-DERIVE the store rather than trusting this note -- `source_dir` lives per-extension at
`.extensions.core.source_dir`, not as a top-level key, so a top-level lookup returns null and must
not be read as the key being absent:
  jq -r '.extensions.core.source_dir' .claude-extensions.json
It currently yields `/home/benjamin/.config/nvim/agent-system/extensions/core`, so every edit
target is `agent-system/extensions/core/**` and never a deployed `.claude/**` path, per
`rules/source-store-deploy-boundary.md`. Redeploy afterwards via
`bash .claude/scripts/deploy-headless.sh` and confirm `RESULT=landed_verify_clean`.

=== CROSS-REPO SITING NOTE -- A KNOWN AND ACCEPTED CONDITION ===

This record is filed in the BimodalLogic task space while its edit target resolves only under
`/home/benjamin/.config/nvim/`. That is the same deliberate, previously approved condition carried
by its three sibling records on these files, and it is load-bearing here: a dependency edge cannot
span two repositories' task spaces, so filing this record anywhere else would silently drop the
serialization that keeps four writers out of one file. A migrator should treat the siting as a
deliberate choice, not an authoring slip. Three records in the source-store repository's own task
space bear on this class and are named so a future reader finds them without a search:
`migrate_mis_sited_agent_system_tasks`, `cross_repo_source_store_gate_blindness`, and
`agent_system_task_siting_and_target_root`.

=== AN EDITING HAZARD THE IMPLEMENTER WILL VERY LIKELY HIT ===

`hooks/validate-bounded-waiter.sh` is a PreToolUse hook that blocks a command whose text supplies
three legs at once (a loop keyword, a delay call, and a process-name-matching liveness test). It
matches raw command TEXT, heredoc payloads included, so writing prose ABOUT the forbidden shape
can itself be blocked -- the sibling record on this file family documents exactly that happening
while its own description was being written via a heredoc. Reach for a non-Bash file-writing tool
for these edits rather than concluding the edit is malformed. This is a known false-positive class
and is NOT part of this record's deliverable.

=== DELIVERABLE HYGIENE ===

Every edited file lies outside `specs/**`, so its prose must carry no task-number references
(`rules/no-task-references-in-deliverables.md`) and no record-versioning language
(`rules/no-record-versioning-in-deliverables.md`). Durable anchors may be cited freely: the script
names (`verify-deploy.sh`, `orchestrate-batch-gate.sh`, `lint-agent-contracts.sh`), the shell
tokens (`tail`, `head`, `cat`, `>log 2>&1`, `$!`, `kill -0`, `timeout`, `PIPESTATUS`), the rule
numbers, the sub-case labels `3a`/`3b`, and the section headings of the edited files. The
originating task number, the issue entry_id, the specific byte and line counts from the capture
measurement, and the observed concurrent-invocation count may NOT appear in the guidance prose --
they live in this record only. State each condition as what a caller does and what the shell does,
never as a narration of a past run.

=== ACCEPTANCE ===

(1) `bounded-build-waiter.md` Rule 1 states that the sizing input for `N` is the writer's measured
    worst case under the concurrent load the job will actually meet, not its solo expected
    runtime, and that concurrent agent load is the normal case in a batch orchestration.
(2) It states that when that figure approaches or exceeds the ceiling the job is sub-case 3b and
    takes the `### Sizing a Wait Near the Per-Call Ceiling` sequence form -- never a larger inner
    bound. The existing 3a/3b split remains the sole arbiter of when the sequence form is
    warranted, and NO new numeric threshold is introduced anywhere.
(3) The guidance states the foreground-versus-detached consequence once: a foreground bound kills
    the subject, a detached bound ends only the waiting and leaves the log intact.
(4) `## The Canonical Idiom` states the output-capture condition as a positive property -- the
    capture must write incrementally and must not require end-of-stream -- with a direct redirect
    named as the guaranteed form, and `tail -N` named as the concrete violating instance WITH its
    mechanism (it cannot know the last N lines before EOF). It does NOT state or imply that pipes
    generally buffer or that piping is generally forbidden.
(5) The `exit 124` consequence is stated: a pipeline's status is its last command's, so the
    pipe form costs the caller step (3)'s `124` discrimination.
(6) `batch-gate-stage.md`'s complete-gate-set prescription no longer directs a bound and a single
    call that the loaded case is measured to exceed; whichever resolution research chose is
    recorded with its reason.
(7) `external-process-wait.md` is unedited and carries no restatement of either condition.
(8) The `## Canonical Agent-Contract Bullet (Generated-Copy Source)` section is byte-identical to
    its current text, every carrier copy is untouched, and `lint-agent-contracts.sh` Check H still
    passes.
(9) `index-entries.json` reflects the landed files: `line_count` for every file whose length
    changed agrees with the file as landed, and the file remains valid JSON parseable by `jq`.
(10) The guidance carries no task-number references, no record-versioning language, and none of
     the measured counts named under DELIVERABLE HYGIENE.
(11) `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean` afterwards.

=== PROVENANCE ===

Raised during orchestration of the Lean plan-gate-collision authoring-guidance record and approved
at the orchestrate-lead level as an agent-system change request, dispatched through
/orchestrate's conclusion stage agent-system channel in session `sess_1794089411_892cf6`. The
originating entry is `specs/785_lean_plan_gate_collision_authoring_guidance/issues.jsonl`,
entry_id `iss_1794090161774_0yd94u` (class `gate-collision`, severity minor, phase implement,
dispatch_seq 16). The four-form capture measurement and the `PIPESTATUS` measurement in this
record were performed fresh during task creation; the originating run measured only the failing
form.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #892 (project_name `bounded_waiter_load_sizing_and_output_capture`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.

---

### 559. Stop one low-specificity shared path from producing duplicate-of-open, and settle Component 7 under /orchestrate
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 492

**Description**: META TASK. TWO changes to the task-creation pipeline, ONE record, because both are consumed by
the same Component 4b/Component 7 confirmation surface and both edit the same two source files:
item 1 is a mechanical tuning of the duplicate predicate, item 2 is the contract clause that
says what the confirmation gate means when no human is in the loop.

EDIT TARGET, binding. Per rules/source-store-deploy-boundary.md this repository's `.claude/`
tree is a gitignored, disposable deploy artifact regenerated from a source store; a
hand-authored file landing under `.claude/**` is silently wiped by the next regeneration -- the
edit appears to succeed and has no lasting effect. Make every edit under the source store at the
path mirroring the deployed one. RE-DERIVE the store rather than trusting this note, but know
what re-derivation currently yields: `source_dir` lives PER-EXTENSION at
`.extensions.<name>.source_dir` in `<project-root>/.claude-extensions.json`, NOT as a top-level
key. A top-level `jq -r '.source_dir'` returns null and must NOT be read as the key being absent.
Re-derive with:

  jq -r '.extensions.core.source_dir' .claude-extensions.json

which currently yields `/home/benjamin/.config/nvim/agent-system/extensions/core`, so the edit
targets are `agent-system/extensions/core/scripts/audit-task-proposals.sh`,
`agent-system/extensions/core/context/patterns/backlog-reconciliation.md`,
`agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md`, and
`agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh`.

=== ITEM 1 -- ONE LOW-SPECIFICITY SHARED PATH MUST NOT ALONE PRODUCE duplicate-of-open ===

MEASURED. During a multi-task creation attempt, `audit-task-proposals.sh` returned a
`duplicate-of-open` verdict for a proposal named `oriented_forest_saturation` against open task
869 (`open_modal_invariance_ray_agreement_lifting`) on `mechanical_class: overlap`,
`semantic_score: 0.43`, `shared_paths: ["FormalSystem/Semantics/README.md"]`. Inspection showed
the two are unrelated in content: 869 is open-future/open-past modal invariance along ray
agreement; the proposal was an oriented-forest Saturation lemma. The entire overlap was ONE
shared catch-all README. Disposition at the time: the proposal's declared `file_scope` was
narrowed by hand to drop `FormalSystem/Semantics/README.md`, keeping only
`FormalSystem/Semantics/TaskFrame.lean`, rather than auto-applying a fold or adding a spurious
dependency edge between unrelated records. That manual narrowing is the defect's cost: it
distorts a record's declared scope to satisfy the matcher.

RE-REPRODUCED WHILE THIS RECORD WAS BEING FILED, and this is the strongest available evidence
that the predicate is miscalibrated rather than merely unlucky. An audit of this very proposal
against the live backlog returned `duplicate-of-open` against SIX open records -- 827, 785, 822,
834, plus others -- every one of them with `mechanical_class: "none"` and `shared_paths: []`,
i.e. NO file overlap at all, on semantic scores between 0.41 and 0.48. A verdict named
"duplicate" is being emitted for records that share literally nothing mechanically and that a
reader can confirm in one glance are unrelated. The full audit document is committed as this
record's evidence; re-derive it, do not trust this summary.

WHAT THE SCRIPT ALREADY SAYS ABOUT ITSELF, and why that is not a defence. The script's own
header states plainly that Pass 2 is "a recall-biased, over-inclusive SHORTLIST" and that "THE
SCRIPT NEVER DECIDES DUPLICATION" -- a Pass-2-only verdict is "this script's own best-effort
disposition at its stated threshold", not a certified fact. That posture is correct and must be
PRESERVED: the fix is not to start suppressing records, which the header explicitly forbids. The
problem is the LABEL, not the recall. Emitting the word `duplicate-of-open` for a zero-shared-path,
0.41-semantic-score pair spends the caller's attention and, worse, trains a caller to dismiss the
verdict vocabulary wholesale -- which is precisely how a real duplicate gets filed.

DESIGN QUESTION THE RESEARCH PHASE MUST SETTLE, not a decision this record makes. Candidate
shapes, to be weighed against `context/patterns/backlog-reconciliation.md`'s False-Negative
Posture and D5 (read that document first; it owns the vocabulary and the rationale for every
existing choice):
  (a) require mechanical corroboration -- a non-`none`, non-`scope-blind` mechanical_class --
      before the `duplicate-of-open` label may be used, demoting the uncorroborated cases to a
      weaker existing verdict (`overlaps-open`) or to a new shortlist-only label;
  (b) weight a shared path by its specificity, so a catch-all (`README.md`, `index.json`,
      `manifest.json`, a directory-level entry) counts for less than a leaf source file, with
      a single low-specificity path alone insufficient for `duplicate-of-open`;
  (c) raise the semantic threshold for the uncorroborated case only, leaving the corroborated
      case where it is.
Whichever is chosen, the chosen rule belongs in `backlog-reconciliation.md` alongside the
vocabulary it constrains, and gets a regression case in
`scripts/tests/test-audit-task-proposals.sh`. NO SUPPRESSION: every corpus record must still
appear in the output with SOME verdict, per the script's standing no-suppression guarantee.

=== ITEM 2 -- COMPONENT 7 UNDER AN /orchestrate DISPATCH ===

MEASURED CONTRACT AMBIGUITY, resolved once by hand and not written down. The Multi-Task Creation
Standard's Component 7 requires foreground user confirmation before tasks are filed. Inside an
`/orchestrate` dispatch there is no foreground user to confirm, and the dispatched task's own
description can itself pre-authorize the filing (the observed wording: "file the implementation
as its own task"). The two requirements collide, and the standard is silent on the collision.

HOW IT WAS RESOLVED IN PRACTICE, which is the candidate the standard should either adopt or
explicitly reject: the dispatch treated the task description's own pre-authorization as
standing in for the Component 7 prompt, kept the full Component 4b audit evidence intact, and
RENDERED the Component 7 confirmation table into the task summary as a durable record instead
of prompting with it. The deviation was stated as an assumption in the plan's Risks table rather
than applied silently.

WHAT THIS RECORD OWES. State the resolution in
`docs/reference/standards/multi-task-creation-standard.md`'s Component 7 section: who may
pre-authorize, what artifact the confirmation table must be written into when it is not
prompted, and -- the part the hand-resolution did not settle -- whether a pre-authorization must
be explicit in the dispatched task's description or whether the `/orchestrate` context alone
suffices. Note that `meta-builder-agent` cannot call `AskUserQuestion` at all (it is withheld
from dispatched subagents), so Component 7 is ALREADY relocated upstream to `skill-meta`'s
pre-delegation stage for the `/meta` path; the clause must be consistent with that existing
relocation rather than contradict it.

=== PROVENANCE ===

Item 1: issue-log entry iss_1793896439283_Vm6ITF in
specs/865_tm_plus_lc_axiomatization_and_automaton_obstruction/issues.jsonl.
Item 2: issue-log entry iss_1793894998996_z69HrN in the same log.
Read both `what_happened` fields before planning; they are the primary record and this
description is a compression of them.

=== ORDERING ===

Depends on the open record that owns the `--audit-verdict` argv overflow
(`state_write_audit_verdict_argv_overflow`). That record's declared scope already includes
`scripts/audit-task-proposals.sh`, `context/patterns/backlog-reconciliation.md` and
`scripts/tests/test-audit-task-proposals.sh` -- three of this record's four paths -- and a live
audit of this proposal returned `duplicate-of-open` against it on `mechanical_class: overlap`
for exactly those three. The overlap is real and the two must not run concurrently. Sequence
them: the argv fix lands first (it changes how the verdict document reaches the gate), then this
record's predicate tuning (which changes what that document contains).

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #883 (project_name `backlog_audit_duplicate_predicate_component7`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 2 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
DEPENDENCY EDGES (procedure step 8): dropped edge(s) on source-repository task(s) 858 -- each referent is completed, archived, or stays behind, so the edge cannot be expressed in this
repository numbering space and is recorded here as provenance.

---

### 553. Name the typst-sync gate as the cause when git-commit-scoped.sh reports a refused commit
- **Effort**: low
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 536, Task 548
- **Research**: [553_git_commit_scoped_gate_refusal_diagnostic/reports/01_gate-refusal-diagnostic-fix.md]
- **Plan**: [553_git_commit_scoped_gate_refusal_diagnostic/plans/01_gate-refusal-diagnostic-fix.md]
- **Summary**: [553_git_commit_scoped_gate_refusal_diagnostic/summaries/01_gate-refusal-diagnostic-fix-summary.md]

**Description**: META TASK. ONE defect, ONE record: when `git-commit-scoped.sh`'s commit attempt is refused by
this repository's typst-sync pre-commit gate, the script's own caller-facing verdict misnames the
cause as the V8 silent-staging-drop defect and calls the refusal "non-blocking", naming neither
the gate that refused nor the remedy that clears it. The deliverable is the DIAGNOSTIC MESSAGE
ONLY.

EDIT TARGET, binding. Per `rules/source-store-deploy-boundary.md` this repository's `.claude/`
tree is a gitignored, disposable deploy artifact regenerated from a source store; a hand-authored
file landing under `.claude/**` is silently wiped by the next regeneration -- the edit appears to
succeed and has no lasting effect. Make every edit under the source store at the path mirroring
the deployed `.claude/scripts/git-commit-scoped.sh`. RE-DERIVE the store rather than trusting
this note, but know what re-derivation currently yields: `source_dir` lives PER-EXTENSION at
`.extensions.<name>.source_dir` in `<project-root>/.claude-extensions.json`, not as a top-level
key. A top-level `jq -r '.source_dir'` returns null and must NOT be read as the key being
absent. Re-derive with:

  jq -r '.extensions.core.source_dir' .claude-extensions.json

which currently yields `/home/benjamin/.config/nvim/agent-system/extensions/core`, so the edit
target is `agent-system/extensions/core/scripts/git-commit-scoped.sh`. The owning extension is
`core`, not `typst` and not `lean`: the file to change is the commit wrapper, not the gate. If
`source_dir` is absent or its path does not exist when this task runs, record that as an
observation of its own rather than silently hand-authoring under `.claude/**`.

=== THE DEFECT AS OBSERVED ===

MEASURED {task 838, entry_id iss_1793728724405_1fBgOG} (class `gate collision`, severity
`costly`, resolution open). A commit touching `FormalSystem/**/*.lean` is refused by the
typst-sync pre-commit gate unless the same commit also carries a regenerated
`typst/generated/status.typ`, whose theorem and line counts are derived from the Lean tree.
`git-commit-scoped.sh` surfaced this as a "PARTIAL commit" report rather than naming the gate as
the cause.

COST, which is why this is filed rather than absorbed. It recurred at EVERY phase of that
implementation run, and each recurrence cost a diagnosis cycle -- the operator had to re-derive
the same cause from the same misleading text repeatedly. One recurrence additionally provoked a
reproduction probe that committed `README.md` under the placeholder message `x` (commit
`947dd9e8d`); the amend that would have folded it into the phase commit was refused by the
history-rewrite guard because a concurrent writer was live, so that commit remains in history.
That stray commit is a consequence of the misdiagnosis, not a separate defect, and it is NOT in
scope here: do not attempt to rewrite history to remove it.

THE REMEDY THAT ACTUALLY WORKED, each time, and the text the new message must carry:

  bash scripts/typst-sync-check.sh --fix
  # then add typst/generated/status.typ to the commit pathspec

=== MECHANISM -- VERIFIED BY SOURCE READING, NOT YET REPRODUCED END-TO-END ===

The following is a reading of the deployed script at the time this record was written. Confirm it
against the source store before acting, and confirm the end-to-end shape by actually driving a
refusal; the claims below are code-path reasoning plus the measured symptom, not a reproduction.

(1) `commit_output=$(git commit -m "$full_message" -- "${pathspecs[@]}" 2>&1)` captures the
    hook's stderr, and `echo "$commit_output"` later emits it on STDOUT. The gate's own text is
    therefore present but buried mid-stream, below the script's own authoritative-sounding
    stderr lines.

(2) The V8 post-commit integrity gate runs UNCONDITIONALLY, regardless of `commit_exit` -- its
    own header comment says so. When the hook refuses, no commit is created, so every
    V8-snapshotted path compares as `absent from HEAD` (or as differing content), V8's mismatch
    array is non-empty, and it prints on stderr: "ERROR: git-commit-scoped.sh detected a PARTIAL
    commit -- one or more named positive pathspecs did not land in HEAD as intended (Verified
    Finding V8). This is the silent-staging-drop defect: ...". That attribution is WRONG for this
    shape. Nothing was silently dropped; a gate refused the whole commit.

(3) `if [ "$commit_exit" -ne 0 ]; then echo "NOTE: Nothing to commit or git commit failed
    (non-blocking)" >&2; fi` then characterizes a HARD gate refusal as non-blocking, which
    invites exactly the wrong response -- proceeding as though nothing is owed.

(4) THE EXIT CODE IS ALREADY CORRECT AND MUST NOT CHANGE. V8's dedicated `exit 5` is guarded by
    `[ "$commit_exit" -eq 0 ]`, so it does NOT fire on a refusal; the script falls through to
    `exit "$commit_exit"`, which is git's own nonzero code. The defect is PURELY TEXTUAL. A fix
    that alters exit codes has exceeded its scope.

WHERE THE GATE LIVES, as durable anchors the new message may name. `core.hooksPath` is
`.githooks`, so the gate is `.githooks/pre-commit`; it invokes
`scripts/typst-sync-check.sh --counts-only`, fires only when the staged set touches a `.lean`
path, and is blocking rather than auto-regenerating. Its own text already names the remedy
(`lake build && bash scripts/typst-sync-check.sh --fix && git add typst/generated/status.typ`).
The gate is NOT broken and must not be edited by this task -- the hook's diagnosis is correct; it
is the wrapper's verdict on top of it that is wrong.

=== THE DESIGN QUESTION TO SETTLE, NOT A PARSER TO PATCH ===

`git-commit-scoped.sh` is deployed into repositories that do not have a typst gate, so the fix
must NOT hard-code one repository's hook. Research must settle which of these the change is, and
say why:

  (a) Detect the refusal class generically -- a nonzero `commit_exit` whose `commit_output`
      indicates a pre-commit hook refusal rather than an empty diff -- and reframe BOTH the V8
      ERROR and the "non-blocking" NOTE for that shape, re-emitting the hook's own captured text
      as the authoritative cause instead of burying it. This generalizes to every hook in every
      deploy and names no repository-specific path in the script.
  (b) Additionally pattern-match the typst-sync gate specifically to name `--fix` and the
      `status.typ` pathspec in the wrapper's own words.

(a) is the structurally sound half and is likely sufficient on its own, since the hook already
prints the remedy and (a) promotes that text rather than paraphrasing it. Prefer (a); adopt (b)
only if research shows the hook's text does not in fact reach the caller, and if it does, keep
any repository-specific knowledge out of the script body. The minimum acceptable outcome is that
a reader of the script's output can tell a gate refusal from a staging drop WITHOUT re-reading
the script.

=== TERRITORY -- WHY THIS DEPENDS ON THE CONTINGENCY/CONTAINMENT RECORD ===

Open record #839 (`plan_contingency_file_scope_and_containment_drop`, not_started) already claims
`agent-system/extensions/core/scripts/git-commit-scoped.sh` AND
`agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh` in its `file_scope` --
both of this record's files. The two changes are INDEPENDENT in substance: #839 settles the V10
containment guard and the `plan-file-scope-harvest.sh` contract, which is a different code path
from the post-commit reporting block changed here. Neither subsumes the other and neither should
be closed as a duplicate of the other.

They are nonetheless the same file with no mechanism to serialize them, which `.claude/CLAUDE.md`'s
batching guardrail names as a reason to sequence rather than exclude. The edge runs #839 -> this
record, with #839 first, because #839 is the structural change that may itself move the reporting
block this record edits, and because #839 must settle a design question before its own code lands.
Applying the smaller message change on top of the settled structure is strictly cheaper than the
reverse. If #839 is abandoned or descoped away from `git-commit-scoped.sh`, this record becomes
independent and the edge may be dropped.

=== SCOPE BOUNDARY -- THREE THINGS DELIBERATELY EXCLUDED ===

(1) THE PLAN-AUTHORING HALF IS ALREADY OWNED ELSEWHERE. Open record #785
    (`lean_plan_gate_collision_authoring_guidance`, not_started) owns the gate-collision facts a
    Lean implementation plan must anticipate BEFORE a criterion is written -- including this
    exact typst-sync surface, its `--fix` remedy, and the pre-commit-versus-later-verification
    asymmetry. Its `file_scope` is entirely within the lean extension and does not overlap this
    record. DO NOT write plan-authoring guidance here and DO NOT duplicate #785. It is named as
    related context only: a reader who wants "how should a plan have avoided this" goes there,
    while this record answers only "what should the script have said when it happened".

(2) The stray `947dd9e8d` commit and the history-rewrite guard refusal described above are
    consequences, not deliverables. No history rewrite.

(3) Two further findings from the same run were considered for this channel and DELIBERATELY
    EXCLUDED by the user's choice. They are NOT in scope and no task is to be created for them:
    the Scope-Hypothesis inventory-consumer miscount, and the non-importable prototype file under
    `specs/**`.

=== DELIVERABLE HYGIENE ===

Every edited file lies outside `specs/**`, so its contents -- including any new message string --
must carry no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and
no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). The
script names (`typst-sync-check.sh`, `git-commit-scoped.sh`), the flag spellings
(`--counts-only`, `--fix`), the generated path `typst/generated/status.typ`, the hook path
`.githooks/pre-commit` and the existing finding labels (V6, V8, V10) are durable anchors and may
be cited freely. The originating task number, the issue entry_id, the adjacent record numbers
above and the `947dd9e8d` sha may NOT appear in the script or in any deliverable prose -- they
live in this record only.

=== ACCEPTANCE ===

(1) A pre-commit-hook refusal no longer produces the V8 "PARTIAL commit ... silent-staging-drop
    defect" ERROR as its cause attribution, and the V8 ERROR still fires unchanged for the shape
    it genuinely owns (a commit that WAS created and still dropped a named path).
(2) The "non-blocking" characterization no longer applies to a hard gate refusal.
(3) The hook's own text reaches the caller as the authoritative cause, not buried below the
    script's own stderr lines.
(4) The remedy is recoverable from the output without re-reading the script.
(5) No exit code changes: a hook refusal still exits with git's own nonzero code via
    `exit "$commit_exit"`, and the dedicated codes 4/5/6/7 keep their existing guards and
    precedence.
(6) No repository-specific hook knowledge is hard-coded into the script, or if any is, the
    research record states why (a) alone was insufficient.
(7) `scripts/tests/test-git-commit-scoped.sh` covers the refusal shape, asserting on the new text
    AND on the preserved exit code.
(8) The typst gate itself (`.githooks/pre-commit`, `scripts/typst-sync-check.sh`,
    `typst/generated/status.typ`) is unmodified.
(9) `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean` afterwards.

=== PROVENANCE ===

Raised during orchestration of the two-sided open-core pin-free pigeonhole record (task 838) and
approved at the orchestrate-lead level as an agent-system change request, dispatched through the
conclusion stage's agent-system channel. Originating entry:
`specs/838_two_sided_open_core_pin_free_pigeonhole/issues.jsonl`, entry_id
`iss_1793728724405_1fBgOG`. The user was shown this finding with its citation, together with the
two findings listed as excluded above, and chose this one alone for this channel.

CROSS-REPO SITING NOTE. This record is filed in the BimodalLogic task space while its edit target
resolves only under `/home/benjamin/.config/nvim/`. That mismatch is the same deliberate,
previously-approved condition #785 carries and documents at length: the record sits beside the run
that measured it. A migrator should treat it as a deliberate choice rather than an authoring slip,
and should read #785's own cross-repo siting note for the three adjacent source-store records that
bear on it. No dependency edge can express that coordination, because those records live in a
different repository's task space.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #845 (project_name `git_commit_scoped_gate_refusal_diagnostic`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
PARENT: source-repository parent #838 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

---

### 552. Extend the bounded-waiter lint beyond Rule 2 to the backgrounded-and-blocked shape that stranded two dispatches
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 506, Task 542

**Description**: Give the bounded-waiter discipline mechanical coverage of the shape that actually stranded two
dispatches, instead of leaving a blocking gate on the one rule that was not broken.

ORIGIN. Recorded as context rather than as a numbered observation in the change request that
/orchestrate's conclusion stage handed the meta builder for session `sess_1793665477_08dde0`:
"two implementation dispatches in this run stranded themselves by backgrounding a command and then
blocking on a completion notification whose waiter had already died; both needed an out-of-band
resume."

EDIT TARGET, binding. Per rules/source-store-deploy-boundary.md this repository's `.claude/`
tree is a gitignored, disposable deploy artifact regenerated from a source store; a hand-authored
file landing under `.claude/**` is silently wiped by the next regeneration. Make every edit under
the source store at the mirroring path. RE-DERIVE the store rather than trusting this note, but
know what re-derivation currently yields: the rule says to read `source_dir` from
`<project-root>/.claude-extensions.json`, and that file DOES carry it -- per-extension, at
`.extensions.<name>.source_dir`, not as a top-level key. All seven loaded extensions (core, lean,
formal, typst, memory, literature, filetypes) resolve to
`/home/benjamin/.config/nvim/agent-system/extensions/<name>`, so the store root is
`/home/benjamin/.config/nvim/agent-system` and resolution works exactly as the rule documents.
Re-derive the path for the extension you are editing with:
  jq -r '.extensions.core.source_dir' .claude-extensions.json
A top-level `jq -r '.source_dir'` returns null and must not be read as the key being absent; that
mistake is what produced an earlier claim of a missing key. If `source_dir` is
still absent when this task runs, record that as an observation of its own rather than silently
hand-authoring under `.claude/**`.

THIS IS NOT A GUIDANCE GAP. `extensions/core/context/patterns/bounded-build-waiter.md` already
states every rule the strand broke: Rule 1 (wrap the wait in `timeout N` so the waiter cannot
outlive its writer), Rule 3 (a dead writer ends the wait immediately -- treat a missing sentinel as
"the writer died", never as "keep waiting"), Rule 4 (one waiter per log; a second would-be waiter
attaches or fails loudly and "must never silently stop and hand the turn back"), and its "Shape
Taxonomy" section, whose shape 1 prohibits `Bash(run_in_background: true)` and an armed `Monitor`
outright for agent-chosen local-gate backgrounding. The observed strand is a VIOLATION of rules
that already exist in full. The deliverable is therefore mechanical coverage, not more prose.

THE GAP, measured by reading the hook. `extensions/core/hooks/validate-bounded-waiter.sh` enforces
Rule 2 ONLY -- its own header says so, naming Rule 2's prohibition on `ps | grep`, `pgrep -f` and
any process-name-matching test -- and it does so by pattern-matching the raw command STRING,
deliberately without parsing shell structure. Nothing mechanically catches:
  - a wait with no outer `timeout` (Rule 1);
  - a wait with no `kill -0` liveness check backing it (Rule 3);
  - a `Bash(run_in_background: true)` or armed-`Monitor` wait (shape 1's outright prohibition).
Rule 2 has a blocking gate. The rules the strand actually broke have none.

WHAT TO DECIDE AND RECORD. Which of those shapes is detectable from the command string alone at
the hook's existing fidelity, and which is not. A shape that is NOT detectable must be recorded as
not-detectable WITH THE REASON -- never approximated by a lint that fires on correct code, since
this hook blocks. Note in particular that detecting the ABSENCE of a liveness check is a different
problem from detecting a textual pattern's presence, and that the `run_in_background` and `Monitor`
shapes are tool-call parameters rather than command text, so they may not be visible to a
command-string hook at all; if they are not, name the surface that could see them instead of
forcing them into this one.

DO NOT REOPEN A SETTLED DECISION WITHOUT ENGAGING IT. The hook's own header already REJECTS a
shared pattern library for this file, recording the `validate-no-task-references.sh` /
`scripts/lib/task-reference-patterns.sh` split as the established precedent and explaining why it
does not apply here. If this record's fix needs that split after all, address the recorded
reasoning directly rather than silently adopting the rejected shape.

DEPENDENCY AND RELATION. Task 822 holds `bounded-build-waiter.md` and
`agent-system/extensions/core/index-entries.json` in its own `file_scope` and is unstarted, so this
record depends on it rather than editing the same guidance file concurrently -- the batching
guardrail's rule for an unordered overlap is to add the edge and run as a sequence. That task's
subject is adjacent but distinct: it states the launch-side condition that the detach form's `$!`
be the writer process itself, i.e. a waiter resolving IMMEDIATELY against the wrong live process,
whereas this record concerns a waiter that DIED and left the dispatch blocked indefinitely. Both
are Rule-2-adjacent failures that Rule 2's own lint cannot see.

VERIFICATION: extend `tests/test-validate-bounded-waiter.sh`. Every newly-blocked shape needs both
a positive case and a negative case proving the hook stays silent on the canonical idiom from
`bounded-build-waiter.md`'s own "The Canonical Idiom" and "Conforming Examples"
sections.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #843 (project_name `bounded_waiter_lint_beyond_rule_two`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3): no iss_* ids cited; nothing to re-point.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
PARENT: source-repository parent #836 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

---

### 550. Probe the Lean LSP index state at dispatch start and propagate the degraded evidence tier downstream
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 463

**Description**: Make a cold or unavailable Lean LSP index a measured, propagated condition instead of a notice the
research round observes and nothing downstream ever learns.

EDIT TARGET, binding. Per rules/source-store-deploy-boundary.md this repository's `.claude/`
tree is a gitignored, disposable deploy artifact regenerated from a source store; a hand-authored
file landing under `.claude/**` is silently wiped by the next regeneration. Make every edit under
the source store at the mirroring path. RE-DERIVE the store rather than trusting this note, but
know what re-derivation currently yields: the rule says to read `source_dir` from
`<project-root>/.claude-extensions.json`, and that file DOES carry it -- per-extension, at
`.extensions.<name>.source_dir`, not as a top-level key. All seven loaded extensions (core, lean,
formal, typst, memory, literature, filetypes) resolve to
`/home/benjamin/.config/nvim/agent-system/extensions/<name>`, so the store root is
`/home/benjamin/.config/nvim/agent-system` and resolution works exactly as the rule documents.
Re-derive the path for the extension you are editing with:
  jq -r '.extensions.core.source_dir' .claude-extensions.json
A top-level `jq -r '.source_dir'` returns null and must not be read as the key being absent; that
mistake is what produced an earlier claim of a missing key. If `source_dir` is
still absent when this task runs, record that as an observation of its own rather than silently
hand-authoring under `.claude/**`.

MEASURED {task 836, entry_id iss_1793666803790_QXkGkm}. `lean_local_search` reported
`index: unavailable` for this project at research-dispatch start (phase `research`, dispatch_seq 2),
so every existence and absence claim in that research round is grep-backed rather than LSP-backed.
Per the MCP contract an empty `lean_local_search` result is proof of absence ONLY when its `index`
field says `consulted`; under `unavailable` or `warming` the search never happened, so absence was
never established.

WHAT ALREADY EXISTS -- DO NOT REBUILD IT. `extensions/lean/scripts/lean-mcp-preflight-check.sh
--dispatch-block` is already called unconditionally and already injects a
`<lean-readiness-context>` block into Lean dispatches, and that block already carries both a
REACHABILITY tier (`reachable` / `not_reachable` / `unknown`) and the full three-state `index`
interpretation rule, ending with the instruction to "Proceed, but announce this evidence tier
rather than treating a degraded or unavailable index" as proof of absence.
`context/project/lean4/tools/mcp-tools-guide.md`'s `lean_local_search` subsection already carries
the same three-state table and already tells the agent to check for the readiness block before its
first call. So this is NOT a documentation gap and NOT a missing readiness block.

THE ACTUAL GAP, TWO PARTS:
  1. The probe measures REACHABILITY, never index STATE. A server can be reachable while its index
     is `unavailable` or `warming` -- which is what the cited research round hit -- so the injected
     tier was silent about the condition that actually degraded the evidence. The injected prose
     explains how to interpret an `index` value the probe never obtains.
  2. Nothing carries the degraded tier OUT of the research round. The research agent did announce
     it -- the cited issue record is that announcement -- and the downstream planner received no
     machine-readable signal, so a plan was built on grep-backed absence claims with no indication
     they were weaker than LSP-backed ones.

DECIDE AND RECORD, both questions, with the rejected option stated:
  - Should the preflight WARM the index, or only CLASSIFY it? Warming must be bounded against the
     hook's absolute existing contract, which this record must not weaken: always exits 0, always
     emits exactly one line of valid JSON, WARN-never-BLOCK, silent on success, and degrades every
     failure path to a silent empty object rather than non-JSON noise. The `--dispatch-block`
     mode's measured non-Lean early exit of ~6ms is also a cost baseline to respect.
  - What is the propagation carrier for the degraded tier: a field in the research return metadata,
     an explicit statement in the research report, or both? Name the consumer that reads it.

ALSO SETTLE: whether `extensions/lean/hooks/lean-lsp-register-project.sh`'s own documented
session-start snapshot trap -- "a SessionStart hook's own write is NOT reliably visible within the
SAME session that performed it" -- is a contributing cause of `index: unavailable` on a first call,
or an unrelated mechanism. State the finding either way; a negative finding here is a useful result,
not a dead end.

SCOPE BOUND, deliberate: no new context file, and no edit to `extensions/lean/manifest.json` or
`extensions/lean/index-entries.json`. Task 810 holds `extensions/lean/manifest.json` and task 785
holds `extensions/lean/index-entries.json` in their own declared `file_scope`; this record stays
off that territory on purpose. If the chosen design turns out to require a new context file and
therefore index wiring, STOP and raise it rather than taking the overlap.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #841 (project_name `lean_lsp_index_state_probe_and_evidence_tier`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
PARENT: source-repository parent #836 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

=== ADDED EVIDENCE (2026-11-09): A SECOND INSTANCE THAT PINS GAP PART 1 EXACTLY ===

A SECOND independent instance, in a different task's research dispatch, and it is sharper than the
first because this time BOTH values were observed in the same dispatch and they DISAGREED.

The dispatch's injected lean-readiness block reported the reachability tier as `reachable`. The
FIRST `lean_local_search` of that same dispatch then returned `index: unavailable` with
`sources_searched: [source_text]` only -- no language server running. Per the block's own
interpretation rule this put the whole research session in the degraded evidence tier: every
Mathlib and FormalSystem name in the resulting report is evidenced by a grepped declaration site
(file:line) rather than an LSP lookup, and no empty result was treated as proof of absence. The
report states this honestly, so nothing unsound was concluded -- the cost is that an entire
research round's evidence is weaker than its own readiness block implied, and nothing said so until
the first search returned.

Provenance: consumer repository /home/benjamin/Projects/BimodalLogic, issue-log entry
iss_1794262004178_C6fQLK in
specs/897_universal_cover_oriented_forest_two_way_bounded/issues.jsonl, class `tooling-degraded`,
severity `minor`, phase `research`. Raised at an orchestrate conclusion stage and approved at the
lead level as an agent-system change request.

WHY THIS IS THE DECIDING MEASUREMENT FOR GAP PART 1, NOT MERELY A REPEAT. This record already
states that the probe measures REACHABILITY and never index STATE, and that a server can be
reachable while its index is `unavailable` or `warming`. That was an inference about a mechanism.
This instance OBSERVES the disagreement directly: the printed verdict said `reachable` while the
tool reported `unavailable`, in one dispatch, minutes apart. So the probe's verdict is not merely
incomplete -- it is affirmatively misleading at the moment a reader most relies on it, because
`reachable` is the reassuring value and it was printed while the condition that actually degrades
the evidence was already true.

A DISTINCTION THE FIX MUST PRESERVE, AND WHICH THE PROBE'S OWN DOCUMENTATION ALREADY STATES. The
probe is honest about its own limits in prose: it records that a live process is a NECESSARY but
not SUFFICIENT condition, since a live-but-hung server still reports `reachable` from a process
presence check. The defect is therefore NOT that the probe lies about what it measured; it is that
the ONE-LINE VERDICT a dispatch actually reads carries a word implying readiness, while the
qualification that makes it conditional sits in the interpretation prose below it. Whichever
option this record's planning selects -- obtaining the real index state, or surfacing the degraded
POSSIBILITY in the verdict line itself -- the fix is about what the verdict LINE says, not about
adding more interpretation prose. More prose is what already exists and what already failed to
prevent this.

CONSTRAINTS RESTATED, UNCHANGED BY THIS EVIDENCE. The probe's absolute existing contract still
binds any warming or state-querying option: always exits 0, always emits exactly one line of valid
JSON, WARN-never-BLOCK, silent on success, every failure path degrading to a silent empty object
rather than non-JSON noise, and the measured non-Lean early exit treated as a cost baseline. This
instance adds no licence to weaken any of those.

GAP PART 2 IS ALSO CORROBORATED, SECOND-HAND. As in the first instance, the research agent DID
announce the degraded tier -- this issue-log entry is that announcement -- and nothing carried it
to the planner in machine-readable form. The plan for that task was built on grep-backed absence
claims with no marker distinguishing them from LSP-backed ones. Both gap parts are now evidenced
twice, independently.

---

### 548. Harvest a plan's declared contingency files into file_scope, and stop the containment drop from losing a legitimately-modified file
- **Effort**: medium
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 536
- **Research**: [548_plan_contingency_file_scope_and_containment_drop/reports/01_contingency-file-scope-harvest-gap.md]
- **Plan**: [548_plan_contingency_file_scope_and_containment_drop/plans/01_scope-hypothesis-contingency-path-obligation.md]
- **Summary**: [548_plan_contingency_file_scope_and_containment_drop/summaries/01_scope-hypothesis-contingency-path-obligation-summary.md]

**Description**: META TASK. TWO defects, ONE record, because they are one mechanism: `git-commit-scoped.sh`'s
V10 containment guard drops any pathspec the dispatching task's declared `file_scope` does not
contain, and `file_scope` is computed by `plan-file-scope-harvest.sh` from the per-phase
`Files to modify` lists and nothing else. Item 1 is the harvesting gap that produced an
uncontained path; item 2 is the same drop firing on a file class no plan phase would ever name.
They share the V10 effective-scope computation and the harvest contract, which the batching
guardrail in `.claude/CLAUDE.md` names as a reason to batch rather than separate.

EDIT TARGET, binding. Per rules/source-store-deploy-boundary.md this repository's `.claude/`
tree is a gitignored, disposable deploy artifact regenerated from a source store; a hand-authored
file landing under `.claude/**` is silently wiped by the next regeneration. Make every edit under
the source store at the mirroring path. RE-DERIVE the store rather than trusting this note, but
know what re-derivation currently yields: the rule says to read `source_dir` from
`<project-root>/.claude-extensions.json`, and that file DOES carry it -- per-extension, at
`.extensions.<name>.source_dir`, not as a top-level key. All seven loaded extensions (core, lean,
formal, typst, memory, literature, filetypes) resolve to
`/home/benjamin/.config/nvim/agent-system/extensions/<name>`, so the store root is
`/home/benjamin/.config/nvim/agent-system` and resolution works exactly as the rule documents.
Re-derive the path for the extension you are editing with:
  jq -r '.extensions.core.source_dir' .claude-extensions.json
A top-level `jq -r '.source_dir'` returns null and must not be read as the key being absent; that
mistake is what produced an earlier claim of a missing key. If `source_dir` is
still absent when this task runs, record that as an observation of its own rather than silently
hand-authoring under `.claude/**`.

=== ITEM 1 -- A PLAN'S DECLARED CONTINGENCY FILE IS NEVER HARVESTED ===

MEASURED {task 836, entry_id iss_1793680230317_j91ffI}. A plan declared a Scope Hypothesis
contingency -- move the type lemmas to `LadderPumpType.lean` once `LadderPump.lean` passes 1,000
lines. The implementation took that contingency. `git-commit-scoped.sh` then dropped
`FormalSystem/Metalogic/Decidability/RaySummary/LadderPumpType.lean` from the commit pathspec as
not contained in that task's declared `file_scope`, and the split had to be reverted (commit
`54ba68cc4`). That is real rework caused by a harvesting gap, not by a bad implementation
decision.

THE EXCLUSION IS DELIBERATE AND DOCUMENTED, NOT AN OVERSIGHT. `plan-file-scope-harvest.sh`'s own
header grammar states it outright: "`**Scope Hypothesis**:` is deliberately never treated as a
second harvest source (see plan-format.md's 'Counts-are-hypotheses obligation'
cross-reference) -- only the `Files to modify` block above is read." So this record must SETTLE a
design question, not patch a parser. The two candidate resolutions:

  (a) Scope Hypothesis contingency paths become a second harvest source, and the
      counts-are-hypotheses rationale is amended to say why a contingency PATH is not a
      contingency COUNT.
  (b) `plan-format.md` gains an authoring obligation: a Scope Hypothesis that names a file must
      also list that file in the owning phase's `Files to modify`. The harvester already supports
      this with no code change -- the same header records that it "never stats, resolves, or
      filesystem-validates a harvested path" precisely so that "a path a plan names for a file it
      will CREATE is exactly what must be harvested, not filtered out."

Pick one, implement it, and record the rejected alternative on its own merits.

=== ITEM 2 -- THE SAME DROP, ON A FILE NO PHASE WOULD NAME ===

MEASURED {task 836, entry_id iss_1793678719709_NIgfxx} and {task 836, entry_id
iss_1793679130246_5z9d25}. `git-commit-scoped.sh` dropped `scripts/nolints.json` from a commit
pathspec twice in the same session, for the same containment reason. That file holds four
`unusedArguments` exemption rows for hypotheses the task's pinned Goal signatures carry but their
proofs do not read -- a legitimate, intended modification that no per-phase `Files to modify`
list would plausibly have anticipated.

CURRENT STATE, verify before acting: the file was still uncommitted in the working tree at
`/home/benjamin/Projects/BimodalLogic/scripts/nolints.json` when this record was created
(`git status --short scripts/nolints.json` reported ` M`). Committing it is NOT this record's
deliverable and must not be done under a record scoped as a source-store change. If it is still
uncommitted when this task runs, raise it rather than committing it.

=== THE TWO DECISIONS THIS RECORD OWES ===

Both were named explicitly in the originating change request and both must be answered, with the
rejected option recorded:

  1. Should V10's drop-and-warn posture additionally surface an explicit `proposed_file_scope`
     follow-up rather than only warning? Today a V10 drop produces a WARN textually distinct from
     the other drop classes, an entry in the dedicated `containment_dropped` ledger, and one
     non-fatal `issue-record.sh --class "scope excursion"` call -- which is exactly how the three
     citations above exist at all. The warning is therefore working as designed; the question is
     whether a warning is a sufficient terminus for a drop that silently changes what a commit
     contains.
  2. Should a lint-ledger file like `scripts/nolints.json` belong in a default-permitted scope?
     Note that V10's effective scope is ALREADY wider than the bare declared array: it admits the
     task's own resolved directory, the two fixed literals `specs/TODO.md` and `specs/state.json`,
     and every declared derived-output prefix from `lib/derived-artifact-probe-lib.sh`'s
     `derived_probe_output_prefixes`. So this is a question about extending an existing widening
     mechanism, not about inventing one.

=== CONSTRAINTS ===

NOT a data-repair record. V10's unconditional fail-open posture (on a missing `--task`, a missing
state entry, a malformed `file_scope`, or any internal resolution error), its `issue-record.sh`
call, and the derived-output widening are all correct as they stand. Do NOT weaken V10 into a
refusal: its documented posture is drop-and-warn, never refuse, and the exit-7 observability path
depends on the commit still succeeding. Do not disturb V6's partial-drop gate or V9's
out-of-repository classification; both share the `dropped_pathspecs` ledger with V10 by design and
the header explains why each keeps its own separate array.

VERIFICATION: extend `tests/test-plan-file-scope-harvest.sh` and `tests/test-git-commit-scoped.sh`
rather than replacing them. A regression case reproducing the LadderPumpType drop from a plan
fixture is the minimum bar for item 1.

=== ADDED EVIDENCE (2026-11-05): SEVEN MORE DROPS, PLUS A NAMED REMEDY FOR ITEM 2 ===

ITEM 2 CONFIRMED AT SCALE, WITH A CONSEQUENCE. In one task's implement phase,
`git-commit-scoped.sh --task 856` dropped FIVE pathspecs as not contained in that task's declared
`file_scope`, in a single commit attempt:
  - `scripts/module-invariants-allowlist.txt` -- the C5 gate repair, WITHOUT WHICH THE BARE
    `check-module-invariants.sh` GATE STAYS RED. This is the one that matters: the dropped path
    was not cosmetic, it was the fix for a gate the repository depends on.
  - `FormalSystem/Semantics/README.md`, `FormalSystem/StarLanguage/README.md`,
    `docs/ARCHITECTURE.md`, `docs/development/MODULE_ORGANIZATION.md` -- four semantic-only prose
    corrections produced by a grep the plan itself mandated re-running.
Individually logged as iss_1793896677444_Gi5Aya, iss_1793903419765_Hn0bP8,
iss_1793903419848_o9cxpo, iss_1793903419933_PKigiI, iss_1793903420012_frFQG8,
iss_1793903420105_WeIWvR and summarized in iss_1793903473205_8SeEjU, all in
specs/856_open_language_proof_system_and_soundness/issues.jsonl.

WHAT THE IMPLEMENTER DID INSTEAD, and why it is the wrong shape. Because the deployed script has
NO `--allow-out-of-scope` flag, and because the V10 containment guard is `--task` opt-in and
FAIL-OPEN when the scope array is empty, the five paths were committed in a SECOND commit with
`--task` omitted -- i.e. untagged, outside the containment contract entirely. The documented
fail-open path is being used as the routine escape hatch for legitimately-out-of-scope work. That
is strictly worse than an explicit, recorded override: the commit loses its task attribution and
the excursion leaves no trace in the commit itself.

NAMED REMEDY FOR ITEM 2, to be weighed rather than adopted uncritically: add an explicit
`--allow-out-of-scope` flag to `git-commit-scoped.sh` that keeps `--task` attribution, stages the
out-of-scope paths, and records the excursion (the issue log already has a `scope excursion`
class, and `--honest-index-rows` is precedent for a flag that changes what a commit asserts about
itself). The point is to make the honest path cheaper than the fail-open path.

ITEM 1 EXTENDED: TWO GENERATED SURFACES NO PLAN PHASE WILL EVER NAME. Every new `.lean` file in
this repository forces two generated surfaces, and the pre-commit gate stays red until both are
regenerated:
  - `typst/generated/status.typ`, regenerated by `scripts/typst-sync-check.sh --fix`;
  - the library root `FormalSystem.lean`, regenerated by `lake exe mk_all --lib FormalSystem`.
The second was absent from the task's declared `file_scope` and was silently dropped by the V10
containment guard on the first attempt; `file_scope` was patched by hand afterwards. Because
`plan-file-scope-harvest.sh` ALREADY auto-appends some companion paths, the fix is most likely an
EXTENSION of that existing mechanism -- a companion-surface rule keyed on "the phase touches any
`.lean` file" -- rather than a new mechanism. Confirm the existing auto-append set at research
time before designing a second one. Provenance: iss_1793896751357_yvMFdq in the same log.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #839 (project_name `plan_contingency_file_scope_and_containment_drop`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 11 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
PARENT: source-repository parent #836 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.


=== ADDED EVIDENCE (2026-11-10): THREE MORE DROPS, IN THE CORE REPOSITORY, FROM A SEMANTIC OBLIGATION NO FILE-TYPE RULE CAN DERIVE ===

Source: conclusion stage (channel b) of an /orchestrate invocation, session sess_1794367153_fe56ab, user-approved at the lead level. The originating change request was audited against this backlog at creation time; NO separate record was created, because every direction it named is already owned (ownership map at the end of this block). The evidence is filed here instead.

CITATIONS -- specs/587_error_logging_contract_and_central_log/issues.jsonl, class "scope excursion", three firings in ONE task's implement phase:
  iss_1794370223132_3sfBaB -- agent-system/extensions/core/context/standards/orchestrator-runtime-files.md dropped from a phase commit pathspec (a runtime-file-pattern doc row the change obliged).
  iss_1794375709818_V6uFbt -- agent-system/extensions/core/context/config/orchestrator-context-budget.json dropped (an eager-load budget a new context file pushed over threshold).
  iss_1794375710170_CXRtB9 -- agent-system/extensions/core/scripts/tests/test-runtime-file-tracking.sh dropped (a suite count the same change invalidated).
Each was a legitimate, necessary edit, not straying work. Three commits shipped missing files and had to be noticed and recovered by hand.

WHY THIS SHARPENS ITEM 1 EXTENDED RATHER THAN REPEATING IT. The two generated surfaces already recorded under ITEM 1 EXTENDED are derivable from the touched path's TYPE -- a phase touches any .lean file, therefore two named companion surfaces follow, which is why a companion-surface auto-append rule keyed on file type is the plausible remedy there. These three are NOT derivable that way. The obligation is SEMANTIC: adding a context file obliges a budget edit only when it crosses a threshold; changing a pattern set obliges a doc row and a suite-count assertion whose paths share no type relationship with the file that was touched. A type-keyed companion rule cannot reach this class. Weigh that when ruling on the harvest-closure direction: the honest options for this class may be the implementer-duty route or an in-window declaration extension rather than a harvest extension, and saying so explicitly is a legitimate outcome for this record.

DO NOT READ THE LATE WIDENING AS A SECOND MECHANISM DISAGREEING WITH THE DROP. The change request observed that the implement postflight's --file-scope-add widening fired for these same paths at the END of the run, after the drops. Verified in the source store at filing time (re-derive; line numbers move): git-commit-phase.sh's propose_file_scope_addition() deposits a dropped path into the task directory's .return-meta.json proposed_file_scope, and the implement postflight (orchestrator-postflight.sh, and skill-base.sh on the skill path) unions that deposit into state.json's file_scope. That is one designed loop completing, not two mechanisms in conflict. What the evidence does show is that the loop closes too late to save the commit the drop just emptied, and too late for a later phase in the same run.

OWNERSHIP MAP ESTABLISHED AT FILING TIME -- the reason no new record exists:
- The harvest-closure direction (pre-empt the obliged-path class at harvest time): THIS record, items 1 and 2 plus ITEM 1 EXTENDED. Closed close_the_plan_to_file_scope_reconciliation_gap landed the plan-to-file_scope reconciliation this builds on.
- The in-dispatch / in-window extension channel: closed feed_undeclared_implement_paths_into_file_scope settled whether and how a dispatch proposes an addition to its own file_scope, and landed the deposit channel described above. Open cycle_postflight_containment_parity owns what a dispatch may legitimately COMMIT in the window before that proposal has merged (its outcome 3, a guarded recovery route), and carries its own added evidence note for these three firings.
- A consolidated drop record instead of per-path warnings: open collapse_perpath_scope_excursion_issue_rows_into_o.
- The implementer's duty to regenerate and stage the derived surfaces a phase stales: open stage_regenerated_derived_files_in_phase_commits.

---

### 546. Diagnose the zero-result literature retrieval and settle the degraded-signal contract
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None

**Description**: Diagnose why a ranked literature query over indexed material returned nothing, and settle the `degraded` field's contract on an empty result set. Two coupled items in `literature-search.sh`, which must be investigated together: item 2 is the signal that misled the caller about item 1, and item 2's correct remedy depends on what item 1 turns out to be.

NOTHING IN THE CORPUS IS BROKEN AND THIS IS NOT A DATA-REPAIR RECORD. The deliverable is a fix (or, for item 2, a possibly documentation-only correction) in the literature extension's source store. Do NOT re-ingest, re-convert or re-chunk any source as part of this record; if the diagnosis concludes that a reindex is required, state that conclusion and raise it rather than performing a corpus operation under a record scoped as a script fix.

=== ITEM 1 -- A RANKED QUERY RETURNED NOTHING FOR MATERIAL THAT IS PRESENT ===

MEASURED, in the originating run: `literature-search.sh` returned `degraded=true` with ZERO results for a query about the HWZ quasimodel construction. The caller worked around it by grepping the corpus source directory directly for `Theorem 14` and `Definition 12`, and found the material. So the content was reachable by substring search at the moment the ranked search reported nothing.

MEASURED FRESH DURING THE CREATION OF THIS RECORD, not copied from the originating run: this repository's `specs/literature-index.json` holds 106 entries and contains both the token `HWZ` and the token `quasimodel` (the latter at several entries). The material is therefore NOT absent from this repository's literature sub-index.

THE DISCRIMINATION THE DIAGNOSIS MUST MAKE FIRST, BEFORE ANY FIX. The sub-index and the ranked search read DIFFERENT STORES. `specs/literature-index.json` is per-repo metadata; the ranked search reads an FTS5 full-text database over converted chunk files. Presence in the former is not evidence of presence in the latter, and the measurement above establishes only the former. Settle, in this order, which of these is the actual cause before changing any code:

  (a) The chunks for that source were never indexed into the FTS5 database, or the database is stale with respect to them -- a coverage/freshness problem, whose fix is not in this script at all.
  (b) The chunks are indexed but the query did not match them -- a tokenization, query-construction or ranking problem, whose fix may be in this script.
  (c) The query raised an FTS5 error that was swallowed into an empty result rather than surfaced -- note that the envelope carries a `query_error` field precisely for this, so check whether it was populated and, if it was, why the caller did not see it.

Report which of (a), (b) or (c) it was. If it is (a), this record's item 1 deliverable is that finding plus whatever authoring or diagnostic guidance prevents the next caller from reading a coverage gap as a tool failure -- NOT a speculative change to the ranking code.

=== ITEM 2 -- `degraded` CARRIES NO INFORMATION EXACTLY WHEN THE RESULT SET IS EMPTY ===

MEASURED in the deployed copy, at THREE separate envelope-construction sites (the single-query builder and two others; locate all three by searching for the assignment, and fix or document all three rather than the first one found -- line numbers drift and are not durable anchors). Every site has the same shape:

    if merged:
        ... fallback_tier = 'bm25' | 'phrase_retry' | 'trigram' | 'none'
    else:
        fallback_tier = 'none'
    degraded = fallback_tier != 'bm25'

On an empty result set `fallback_tier` is unconditionally `'none'`, so `degraded` is unconditionally `true`. A genuine zero-result query and a retrieval-degraded zero-result query are therefore INDISTINGUISHABLE in the envelope: both report `degraded=true, fallback_tier='none'`.

THIS CONTRADICTS THE FIELD'S OWN DOCUMENTED CONTRACT. The comment sitting immediately above the first of those sites states that `degraded` "is the honest, never-silent signal that distinguishes 'retrieval degraded' from 'genuine zero-result'". The code cannot make that distinction. Whatever else this record does, that comment and the code must be brought into agreement -- either by making the code deliver what the comment promises, or by correcting the comment. Leaving a comment that overpromises a field's meaning is what produced the originating confusion.

CONSUMER SCOPE, MEASURED -- AND ONE PASSAGE THAT MUST NOT BE "FIXED". `literature-briefing.sh` gates its `[DEGRADED RETRIEVAL - fallback_tier: ...]` banner on `degraded` being true AND the briefing line array being NON-EMPTY. The briefing path is therefore ALREADY guarded against the tautology above and never shows a degraded banner on a zero-result query. Do not change that gate: it is correct as it stands, and an implementer who "fixes" it will be removing the one guard that works. The unguarded consumer is any caller that reads the raw envelope JSON directly, which is exactly what the originating run did.

THE REMEDY IS A CHOICE, NOT A FOREGONE CONCLUSION -- MAKE IT IN RESEARCH, WITH THE CONSUMERS ENUMERATED. Two defensible shapes, and the decision must be recorded with its reason:

  - Make the value honest: report `degraded=false` when the result set is empty and `query_error` is null (a genuine zero-result), reserving `degraded=true` for a real degradation. This CHANGES THE FIELD'S VALUE for existing callers and is therefore an interface change -- enumerate every consumer of `degraded` and `fallback_tier` across the source store before choosing it, including the legacy bare-array envelope shape the briefing script still accepts.
  - Keep the value and correct the contract: document that `degraded` is meaningful only when `results` is non-empty, and state the rule a raw-JSON consumer should use instead -- most plausibly that an empty `results` with a null `query_error` is a genuine zero-result, while a non-null `query_error` is a hard failure.

Whichever is chosen, a raw-JSON caller must be left with a stated, checkable rule for telling "nothing matched" from "retrieval broke". That is the actual deliverable of item 2.

=== WHY THE TWO ITEMS ARE ONE RECORD ===

Item 2 alone does not explain item 1, and fixing item 2 in isolation would be the worse outcome of the two: a tidied flag reporting an honest `degraded=false` on a query that STILL returns nothing for material that is present would retire the only signal that anything was wrong, while leaving the retrieval failure untouched and harder to notice next time. Item 1 is the primary; item 2 is the reason the caller misread it. Settle item 1 first.

=== DEPENDENCY EDGE, AND WHY IT IS AN EDGE RATHER THAN AN EXCLUSION ===

`agent-system/extensions/literature/scripts/literature-search.sh` is already claimed by the open grouped defect record `agent_system_batch_defect_group`, whose own `file_scope` lists this exact path and whose DEFECT 4 fixes the `--read` chunk-file path resolution in the same script. That is an unordered overlap on shared file territory. Per this repository's batching discipline, shared territory is serialized by an explicit edge rather than excluded: this record therefore depends on that grouped record rather than racing a second writer into the same script. The two concerns are genuinely distinct -- that record's DEFECT 4 is about resolving a chunk file's path once a row has been FOUND, while this record is about no row being found at all -- so folding this into it was considered and rejected in favour of the edge; it is also a record consolidated by an explicit user ruling, which a later writer should extend only deliberately.

=== SOURCE-STORE BOUNDARY ===

`.claude/**` is a gitignored, regenerated deploy artifact; a hand edit there is wiped by the next deploy and will appear to succeed while having no lasting effect. The owning extension is `literature`: resolve `source_dir` from `<project-root>/.claude-extensions.json` and edit under it at the path mirroring the deployed one, per `.claude/rules/source-store-deploy-boundary.md`. At the time of writing that resolves to `/home/benjamin/.config/nvim/agent-system/extensions/literature`, so every edit target is `agent-system/extensions/literature/**` and never a deployed `.claude/**` path -- but re-resolve it rather than trusting this sentence. Redeploy afterwards via `bash .claude/scripts/deploy-headless.sh` and confirm `RESULT=landed_verify_clean`. Note that the measurements in this record were taken against the DEPLOYED copy; confirm each against the source-store copy before editing, since the two can differ.

=== CROSS-REPO SITING NOTE -- A KNOWN AND ACCEPTED CONDITION ===

This record is filed in the BimodalLogic task space while its edit target resolves only under `/home/benjamin/.config/nvim/`. That mismatch is the same deliberate, previously approved condition carried by the sibling records `lean_plan_gate_collision_authoring_guidance` and `bounded_waiter_detach_form_pid_fidelity`: the record sits beside the run that measured it. A migrator should treat it as a deliberate choice, not an authoring slip. No dependency edge or `file_scope` overlap gate spans the two repositories, so any coordination with records in the source-store repository's own task space is a manual read.

=== DELIVERABLE HYGIENE ===

Every edited file lies outside `specs/**`, so its prose and comments must carry no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). The script and field names (`literature-search.sh`, `literature-briefing.sh`, `specs/literature-index.json`, `degraded`, `fallback_tier`, `query_error`, `results`, `bm25`, `phrase_retry`, `trigram`) are durable anchors and may be cited freely. The originating record's number, the issue entry_id, the specific HWZ query, the `Theorem 14` / `Definition 12` strings and the 106-entry count may NOT appear in the shipped prose -- they live in this record only. If any context document is edited, that extension's `index-entries.json` `line_count` for it must be updated to agree with the file as landed and the file must remain valid JSON parseable by `jq`.

=== ACCEPTANCE ===

(1) The diagnosis states which of causes (a), (b) or (c) produced the zero-result query, with the evidence that settled it, and says explicitly whether the FTS5 database covered the chunks in question.
(2) If the cause was coverage or staleness rather than a script defect, no speculative change was made to the ranking or query-construction code, and the finding is recorded with whatever guidance keeps the next caller from reading a coverage gap as a tool failure.
(3) The `degraded` field's code and its documenting comment agree with each other in the landed result, at ALL THREE envelope-construction sites.
(4) A raw-JSON consumer is left with a stated, checkable rule for distinguishing a genuine zero-result from a degraded or failed retrieval, and the chosen remedy shape is recorded with its reason.
(5) If the field's VALUE was changed, every consumer of `degraded` and `fallback_tier` in the source store was enumerated and each was checked or updated, the legacy bare-array envelope shape included.
(6) `literature-briefing.sh`'s banner gate is byte-identical to its current text.
(7) The landed files carry no task-number references, no record-versioning language, and none of the originating run's query strings or counts.
(8) `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean` afterwards.

=== PROVENANCE ===

Raised during orchestration of the ladder-realization-theorem record (task 761) and approved at the orchestrate-lead level as an agent-system change request, dispatched through the conclusion stage's agent-system channel. The originating entry is in `specs/761_ladder_realization_theorem/issues.jsonl`, entry_id `iss_1791766528048_mRmvAU` (class `tooling bug or gap`, severity minor, resolution `worked_around`). The three-site `degraded` measurement, the `literature-briefing.sh` banner-gate measurement and the sub-index token measurement in this record were all performed fresh during task creation; the originating entry recorded only the symptom.


=== FOLD DIRECTION, MEASURED 2026-11-04 -- THIS RECORD IS THE LARGER ONE ===

This record and the source-store repository's open record #453
degraded_retrieval_zero_result_directive share the SAME originating entry_id,
iss_1791766528048_mRmvAU, and are the same defect. DO NOT ABANDON THIS RECORD AS COVERED: at 12,222
characters against #453's 8,124 it is the RICHER of the two, so the correct disposition is a fold
of this record's content INTO #453, with roughly 4 KB to move, before this one is retired. The
identifier #453 is a number in THAT repository's task space and does not resolve here.


=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #826 (project_name `literature_search_zero_result_degraded_contract`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
DEPENDENCY EDGES (procedure step 8): dropped edge(s) on source-repository task(s) 810 -- each referent is completed, archived, or stays behind, so the edge cannot be expressed in this
repository numbering space and is recorded here as provenance.
PARENT: source-repository parent #761 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.


=== FOLDED IN 2026-12-01 -- RULED FRESH, REVERSING THE 2026-11-04 DIRECTION ===

Re-measured 2026-12-01: this record stands at 14,217 characters (12,222 substantive plus the
appended migration-provenance block) against #453 degraded_retrieval_zero_result_directive's
8,124. The 2026-11-04 note above said fold THIS record's content INTO #453; ruled fresh here with
both descriptions read in full, the correct direction is the opposite -- #453 is folded into this
record, which survives, and #453 is now abandoned with a pointer here plus the shared originating
id iss_1791766528048_mRmvAU.

GROUNDS. #453's own analysis and this record's ITEM 2 reach opposite conclusions on the same
code: #453 reads literature-briefing.sh's existing banner guard (`degraded` AND non-empty results)
as a defect and proposes adding a fourth banner variant specifically for the degraded-plus-zero-
results case. This record's three-site measurement of fallback_tier/degraded establishes that
fallback_tier is unconditionally 'none' -- and therefore degraded is unconditionally true -- on
every empty result set, degraded or not; the existing guard is exactly what keeps that tautology
from firing a banner on every ordinary empty-result query, and changing it (or adding an
equivalent banner on the same untreated condition) would do precisely that. The richer measurement
is the one that should stand, so #453's proposed fourth banner is NOT adopted as written. It is
preserved below as a live disagreement rather than discarded, because it becomes directly
applicable once item 2's own choice (make `degraded` honest, or document its contract) is settled:
once `degraded=true` on an empty result set is reserved for genuine degradation (or callers have a
stated rule for telling the two apart), a banner naming that condition stops being a tautology and
#453's drafted directive content is the right starting point for it.

TRANSPLANTED FROM #453 (content this record did not already carry):
- The three existing banner variants are named explicitly: trigram_fallback, phrase_retry, and
  generic. Whatever lands for item 2 must preserve each of these three verbatim in its own
  triggering case -- this record's own text said "do not change that gate" without naming them;
  naming them here closes that gap for whoever implements the fix.
- Candidate directive content for a future degraded-and-zero-results banner, conditional on item
  2's remedy landing first as explained above: distinguish "nothing in the corpus answers this"
  from "the index did not answer this query" and say which the tool can and cannot tell apart; name
  re-querying with narrower or alternative terms (including --multi mode for per-term recall in one
  process), --toc/--doc navigation by structure instead of ranking, and reading the corpus source
  directly as the explicit last resort; and state whether an index-health problem is indicated and
  where that is checked (/literature --validate and its index-health mode).
- Territory edge to #328 systematic_script_and_test_corpus_efficiency: this record's own
  `dependencies` field did not carry this edge. #453 declared it as a direct, named collision on
  literature-search.sh and the scripts/tests/ directory. Re-measured 2026-12-01: #328 is now
  `completed`, so the edge is discharged and is not added here -- recorded as provenance only.
- Adjacent-record check against #437 (Zotero sqlite-reconstruction export path repair): #453
  checked it explicitly and ruled it disjoint (different files, different mechanism -- a lossy
  sqlite reconstruction versus a dropped retrieval-health banner). Re-confirmed here: #437's
  file_scope is still the Zotero export/search path only, so the disjoint ruling still holds and no
  edge is added.
- Duplicate check: #453 recorded that no open record other than this pair named
  literature-briefing.sh. Still true at this record's own file_scope (below).

FILE_SCOPE UNIONED (constraint (7) applied to a fold, source-store paths only -- #453 declared no
local paths to strip): this record's own two entries plus #453's four, five total after removing
the one entry both declared.

DEPENDENCY EDGE RESOLVED (constraint (8)): this record's own `dependencies: [453]` pointed at the
record just folded into it -- a self-reference once merged, so it is dropped rather than rewritten.
#453's own `dependencies: [328]` is independently satisfied (#328 completed) and does not carry
forward since #453 is terminal.

---

### 544. Make a fixture-dependent Lean gate statement expressible and mechanically checkable in a plan Challenge block
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 539
- **Research**: [544_fixture_dependent_challenge_statement_pinning/reports/01_namespace-blind-name-matching.md]

**Description**: Give the Lean Challenge-pinning mechanism a way to express and mechanically check a gate statement that depends on a model-layer fixture. Today such a statement cannot be pinned at all, and the workaround in use -- a per-phase "Target statement" line in prose -- is checked by nothing.

MEASURED MECHANISM. `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` forces EVERY matched declaration body to `sorry` when it assembles the standalone challenge module. The declaration regex (`DECL_RE`, the `(?:theorem|lemma|def|instance)` alternation) matches `def` as well as `theorem`, so a fixture `def` is not exempt: its body is replaced too, by the same `head + " := sorry"` rewrite at the body-forcing assembler, and again at the git-pinned signature reader's own `header + " := sorry"` site. The consequence to confirm against the script before designing the fix: a fixture `def` reduced to `sorry` no longer carries the model it defined, so a gate theorem whose statement mentions that fixture cannot elaborate standalone in the assembled module, and the whole pin attempt fails rather than the one statement degrading. Verify the precise failure mode -- whether elaboration fails on the fixture `def` itself (an unannotated `:= sorry` has no inferrable type) or downstream on the theorem's own statement -- since the two admit different remedies and the design choice depends on which it is.

THE WORKAROUND, AND WHY IT IS UNENFORCED. The approach actually used was to pin only the fixture-free generic theorems in the plan's `## Lean Challenge Statements` block, and to record each fixture-level gate theorem's intended signature per phase under a "Target statement" line, naming the statement-fidelity obligation in prose. That split is sound as a plan-authoring judgment and should not be condemned; the defect is that it has no contract and no check. The string "Target statement" appears NOWHERE in the source store's context or rules trees -- not in `plan-format.md`, not in `challenge-snapshot.md`, not in `plan-compliance.md` -- so it is private ad-hoc prose, carrying none of the standing a pinned block carries and verified by nothing. A pinned statement is diffed declaration-by-declaration; a Target statement line is read by a human or not at all.

DESIGN SPACE -- DECIDE, DO NOT ASSUME. At least three shapes are available and the record deliberately does not pick one:
  (a) Exempt fixture declarations from body-forcing, so the assembled module retains enough of the model layer for a fixture-dependent statement to elaborate. This is the most direct fix and the most invasive: it weakens the "every body is `sorry`" invariant the script's own comment asserts, and the reason that invariant exists (a challenge module must not smuggle in a proof) must be re-established for whatever carve-out is chosen. An opt-in marker on the fixture, rather than a blanket `def` exemption, is likely the narrower form.
  (b) Promote "Target statement" from prose to a recognised plan-format construct with its own mechanical check -- a declaration-by-declaration signature diff against the implemented declaration, with the same advisory standing `--check` has. This leaves the script's sorry invariant untouched and makes the workaround enforceable as-is.
  (c) Allow a pinned statement to declare its fixture dependencies explicitly, so the snapshot can assemble a module that includes them unforced while still forcing every theorem body.
Choose on the merits during the plan round, state the reasoning, and record the rejected options on their own merits.

SECONDARY ANGLE -- SAME TOOL, AND LARGELY ALREADY OWNED ELSEWHERE. At implement time `lean-challenge-snapshot.sh --check` was unavailable: it exited 71 because no snapshot had been taken at plan time, so even the pinned generic statements were verified only by a hand token-by-token comparison against the plan. CORRECT THE FRAMING BEFORE ACTING ON IT: the failure is not silent. The script prints `ERROR: no manifest found at <path> -- run the snapshot (without --check) first.` to stderr before exiting. The real deficiencies are that exit 71 is overloaded (it is also the identifier-set-mismatch code and the catch-all config-error code, at several distinct sites), and that nothing at plan time makes the snapshot prerequisite visible before `--check` is written into a Verification criterion. BOTH of those are already owned by #813 `State the precedence and snapshot-prerequisite rules for a lean plan's pinned Challenge block` [not_started], whose item 2 states the prerequisite rule in both directions, names the declaration-by-declaration diff as the sanctioned self-contained substitute, and adds the no-manifest case to the exit-code table's 71 row -- while explicitly binding itself NOT to change the script. Do not re-do that work here and do not close either record as a duplicate of the other. The residue genuinely left to this record is the tooling question that record forbade itself: whether the script should distinguish no-manifest from identifier-mismatch at all, and if so how, given that a new exit code is a vocabulary change with its own consumers. Treat that as a scoped decision with "leave the exit code alone, the contract fix suffices" as a legitimate outcome -- in which case say so in the completion summary rather than leaving it unaddressed.

OVERLAP ON THESE SAME FILES -- TWO RECORDS IN THIS REPO, ONE ACROSS REPOS. Both in-repo records are claimed as dependency edges rather than excluded, because the overlap is unordered and the territory is shared:
  - #768 `lean-challenge-snapshot swallows declarations, mishandles Unicode names, and over-reads Goals prose` [not_started] owns three defects in this same script and touches the same declaration-alternation and body-forcing sites this record must touch. Its record also warns that the source store carries UNCOMMITTED repairs to the script and its test suite plus two untracked fixtures, and that the DEPLOYED copy is stale and will mislead anyone who reads it to establish current behaviour. Read the source store, not the deploy tree, and read that record's landed state first.
  - #813, delimited above, owns `challenge-snapshot.md` and `plan-compliance.md`. If the option chosen here requires a change to the design record `challenge-snapshot.md`, coordinate rather than editing a file another record claims.
  - CROSS-REPO, AND NOTHING MECHANICAL WILL CATCH IT: the source-store repository (~/.config/nvim) holds `lean4_plan_with_zero_lean_goals` [not_started] -- "Define the sanctioned shape for a lean4-typed plan that commits to no theorem, and make lean-challenge-snapshot.sh distinguish it from a malformed one" -- whose file_scope is exactly `agent-system/extensions/core/context/formats/plan-format.md`, `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh`, and `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`. Its subject (a deliberate no-theorem plan being indistinguishable from a malformed one, both exiting 71) is different from this one, but it is the third claimant on the same three files and the two task spaces cannot see each other. Re-derive its state at implement time and coordinate.

ACCEPTANCE.
  (1) The fixture-dependent failure mode has been reproduced against the script as it stands in the SOURCE STORE (including its uncommitted modifications), and the completion summary names which elaboration step actually fails.
  (2) One of the design options is implemented, with the rejected ones recorded on their own merits, and the chosen option states explicitly what remains of the "every theorem body is `sorry`" invariant and why a challenge module still cannot smuggle in a proof.
  (3) A fixture-dependent statement is now expressible AND mechanically checkable -- a change that makes it expressible but still unchecked does not satisfy this record, since unenforceability is the defect.
  (4) `agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` reports zero failures, with a failing-first case covering a gate statement that depends on a fixture declaration. Demonstrate the case fails against the source-store script before the fix, not against the stale deployed copy.
  (5) The secondary angle is dispositioned: either the exit-code distinction is implemented, or the summary records the decision to leave it to the contract-level record and why.
  (6) The deployed tree is not hand-authored. Every edit lands under `agent-system/extensions/lean/**` (or `core/**` if plan-format is touched) and reaches `.claude/**` only by deploy.

DELIVERABLE PROSE CONSTRAINTS. Every edited file lies outside `specs/**`: no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). Durable anchors citable freely: the script name `lean-challenge-snapshot.sh`, flag spellings (`--check`, `--force`, `--dry-run`), exit codes (`65`, `71`, `73`), section names (`## Lean Challenge Statements`, `**Goals**:`), the manifest path shape `specs/{NNN}_{SLUG}/challenge/manifest.json`, and neighbouring file names. MUST NOT appear: the originating task number, the issue entry_id, and the specific declaration or fixture names from the measured run -- those live in this record only.

PROVENANCE. Raised during orchestration and approved at the orchestrate-lead level as an agent-system change request, dispatched through the conclusion stage's agent-system channel. Originating entry: {task: 820, entry_id: iss_1792348402766_UnLOsz}, class `planning`, severity `minor`, phase `plan`, in specs/820_*/issues.jsonl. No `suggested_channel` hint was carried, so there is no hint-versus-decision override to record.

FILE_SCOPE IS DELIBERATELY NARROWER THAN THE DESIGN SPACE -- RAISE, DO NOT WIDEN SILENTLY. This record's file_scope names only the script, its test suite and its fixtures directory. It deliberately OMITS `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` and `agent-system/extensions/core/context/formats/plan-format.md`, because #813 claims the first and the cross-repo record claims both. Design option (b) in particular -- promoting "Target statement" to a recognised plan-format construct -- cannot be executed without one or both of them. If the chosen option requires either file, RAISE IT at plan time and have the scope widened or the work re-sited by agreement, rather than editing a file another record claims or quietly expanding scope at implement time. "The option I picked needs a file outside scope" is a planning signal, not an obstacle to route around.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #824 (project_name `fixture_dependent_challenge_statement_pinning`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
DEPENDENCY EDGES (procedure step 8): dropped edge(s) on source-repository task(s) 768 -- each referent is completed, archived, or stays behind, so the edge cannot be expressed in this
repository numbering space and is recorded here as provenance.
PARENT: source-repository parent #820 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

---

### 542. Record the launch-side PID-fidelity condition on the bounded-waiter detach form
- **Effort**: low
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 439, Task 538
- **Research**: [542_bounded_waiter_detach_form_pid_fidelity/reports/01_detach-form-pid-fidelity-guidance.md]
- **Plan**: [542_bounded_waiter_detach_form_pid_fidelity/plans/01_detach-form-pid-fidelity-guidance.md]
- **Summary**: [542_bounded_waiter_detach_form_pid_fidelity/summaries/01_detach-form-pid-fidelity-guidance-summary.md]

**Description**: Record, in the core extension's bounded-waiter guidance, the launch-side condition that Rule 2 currently assumes but never states: the detach form must be one whose `$!` is the writer process itself. Rule 2 ("Writer liveness by captured PID, never by name") governs how liveness is TESTED and is explicit that a name-matching test is forbidden; it says nothing about how the writer is LAUNCHED, and therefore nothing about whether the PID it tells the caller to capture is in fact the writer's. A wrapper that forks between the shell and the writer satisfies Rule 2 to the letter and still produces a waiter that resolves immediately against a live writer.

NOTHING IN ANY SCRIPT IS BROKEN AND THIS IS NOT A DATA-REPAIR RECORD. The deliverable is guidance prose in the core extension's source store plus its index wiring. The canonical idiom at `## The Canonical Idiom` is already the correct direct form (`cmd >log 2>&1 & pid=$!`) and must not be rewritten; this record adds an explicit condition naming what that form is doing, so that a caller who substitutes a wrapper knows it is a substantive change rather than a cosmetic one.

=== THE MEASURED FAILURE ===

An implementation round detached `scripts/check-evidence-probes.sh` via a `setsid nohup ... &` form. Because `setsid` forks, `$!` captured the setsid wrapper rather than the guard, so the `kill -0` liveness loop saw its target exit almost immediately and reported the build finished while the guard was still running. The round recovered by polling the log for the guard's own terminal verdict line, and the guard did ultimately print its `PASS` verdict for all wired probes. Later detachments in the same round used a direct `bash script &` so that `$!` is the writer's own PID.

WHY IT MATTERS, AND WHY IT IS WORTH GUIDANCE AT ALL. This is a silent degradation of the idiom, not a loud failure. The waiter returns early, reports success, and whatever reads the log next sees a truncated or empty result that then gets interpreted as a real outcome. Every visible signal is a success signal. Contrast the name-matching failure already recorded in this file as symptom 3, which fails loudly by spinning forever and eventually drew an operator: that one announces itself, this one does not. A waiter that cannot tell "the writer finished" from "the wrapper I was watching exited" has lost the one property the idiom exists to provide.

=== THE DISCRIMINATION THE GUIDANCE MUST GET RIGHT, MEASURED ON THIS MACHINE ===

READ THIS BEFORE WRITING ANY PROSE. It is tempting to state the rule as "`setsid`/`nohup`-wrapped forms break PID capture." That is WRONG for `nohup`, and writing it would make the file contradict its own two correct examples. Measured directly, four detach forms of the same 4-second writer script, comparing the captured `$!` against the PID the writer printed for itself:

  (a) `bash ./w.sh >log 2>&1 & pid=$!`              -- captured PID == writer PID. `kill -0` correctly reports alive.
  (b) `nohup bash ./w.sh >log 2>&1 & pid=$!`        -- captured PID == writer PID. `kill -0` correctly reports alive.
  (c) `setsid nohup bash ./w.sh >log 2>&1 & pid=$!` -- captured PID is NOT the writer PID. `kill -0` fails within 1s while the writer runs on for 4 more seconds, then completes normally and writes its full output to the log.
  (d) `setsid bash ./w.sh >log 2>&1 & pid=$!`       -- captured PID is NOT the writer PID. Same early-exit failure as (c).

The mechanism, which the guidance should state rather than merely asserting a list of banned words: `nohup` `exec`s into the command and so is PID-transparent, while `setsid` forks a child to become a process-group leader and so interposes a process between the shell and the writer. `setsid` is the breaking wrapper in the measured incident; the `nohup` in that same command line was incidental. The rule to write is therefore a POSITIVE property with a test, not a blocklist: the detach form must be one whose `$!` is the writer itself, and any wrapper that forks rather than `exec`s violates it. State `setsid` as the known concrete instance and `nohup` as the known-safe contrast, because a reader who has just been told "wrappers are dangerous" will otherwise go looking for the `nohup` forms in this very file and break them.

=== TWO PASSAGES THAT MUST NOT BE EDITED ===

Both are measured-correct under (b) above, and an implementer who reads the new rule as anti-`nohup` will be drawn to both. They stay exactly as they are:

  1. In `## The Defect`, symptom 3's quoted incident command, which begins `nohup timeout 3000 ... check.sh > log 2>&1 & disown`. This is a verbatim quote of a historical non-conforming command, non-conforming for its name-matching poll, NOT for its `nohup`. Rewriting a quoted incident to match a later rule destroys the evidence the passage exists to carry.
  2. In `## Conforming Examples`, the generic gate-script entry `nohup timeout 3000 bash gate.sh >log 2>&1 & pid=$!`. This remains conforming. If the new condition were written as anti-`nohup`, this example would have to be edited to stay consistent -- and that pressure is the signal the rule was written wrong, not that the example is wrong.

=== HARD SCOPE BOUNDARY: DO NOT TOUCH THE GENERATED-COPY CONTRACT BULLET ===

The file's `## Canonical Agent-Contract Bullet (Generated-Copy Source)` section is the single authoritative source for a MUST / MUST NOT bullet pair whose MUST half reads in part "a captured `pid=$!`, a `kill -0` liveness loop, and an outer `timeout N`". MEASURED: that bullet text appears verbatim in 27 agent files across 14 extensions, and `lint-agent-contracts.sh` Check H keeps every copy byte-identical by comparing against this file. Verify with a grep for the literal string `bounded-build-waiter.md's canonical idiom VERBATIM` across the source store.

Consequently: adding the detach-form condition to that bullet converts a one-file prose change into a 28-file synchronized edit gated by a lint check. DO NOT DO IT. The bullet already binds its carriers to the canonical idiom "VERBATIM" and so already inherits whatever the idiom section says; the new condition belongs in the Required Rules prose, where a reader who follows the bullet's own pointer will meet it. If research concludes the bullet genuinely must change, RAISE IT rather than executing a 28-file edit under a record scoped and sized as a single-file guidance change.

=== THE SECOND NAMED FILE IS A CROSS-REFERENCE, NOT A SECOND HOME ===

The change request named `context/patterns/external-process-wait.md` as a place that "states the same idiom." MEASURED: it does not. That file contains ZERO detach-launch forms -- no `& pid=$!` line anywhere in it -- and mentions `kill -0` exactly twice, both times as a cross-reference pointing at the bounded-waiter file (once in its sub-case 3b remedy, once in its `## Local vs. Remote Waits` section, which states explicitly that it covers the case where "there is no local writer to probe" and directs the local detached case to the other file). Its subject is a polled remote status with no local PID at all, so a launch-side PID-fidelity rule has no work to do there.

The correct action for that file is therefore NOTHING, or at most leaving its existing cross-references untouched because they already resolve to the amended rule. DO NOT restate the condition there: the bounded-waiter file's own `### Item 1 Ruling: One Shared Home, Rejected Candidates Recorded` section establishes the single-home principle for exactly this idiom, and a second copy in a file whose scope excludes local writers would be both redundant and wrong in its own context. If the implementer judges a pointer sentence genuinely adds navigational value, it may be added as one sentence that points, never one that restates -- and `external-process-wait.md`'s `line_count` in `index-entries.json` must then be updated with it.

=== AN ADJACENCY RAISED, DELIBERATELY NOT FOLDED IN ===

`hooks/validate-bounded-waiter.sh` is a PreToolUse hook that BLOCKS the name-matching waiter shape via a three-leg conjunction (a loop keyword, a delay call, and a process-name-matching liveness test). It does not detect the forking-wrapper shape, and cannot: the shape has no name-matching leg. That hook's own header argues that for this family "documentation-as-prohibition had already failed for this exact command shape, which is why this hook exists: mechanical teeth, not a sixth restatement."

That argument plainly bears on the present record, which IS a documentation change for a sibling failure in the same family. It is named here so a future reader does not mistake its absence for an oversight. It is NOT in scope: the approved change request is guidance-only, a hook leg for this shape is a separate design question (what is the safe conjunction? a bare `setsid` is legitimate in other contexts, so a one-leg match would be a false-positive machine of exactly the kind that hook's header forbids), and the two have different blast radii. Whoever executes this record should state in its completion summary whether the mechanical backstop is worth proposing as a follow-up, rather than quietly adding a hook leg.

A FURTHER MEASURED PROPERTY OF THAT HOOK, RECORDED HERE AS EVIDENCE RATHER THAN AS SCOPE. The hook matches the raw command TEXT, which includes heredoc payloads. During the creation of this record, an attempt to write this very description into a file via a `cat <<'EOF'` heredoc was BLOCKED by the hook, because the description's own prose about the forbidden shape supplied all three legs of the conjunction. Writing documentation about the banned shape is therefore itself blocked by the guard protecting that shape, and the workaround was to write the file with a non-Bash file-writing tool. This is a real false-positive class, it will recur for anyone editing this family of guidance, and it is NOT part of this record's deliverable -- it is reported separately to the dispatching lead for triage. It is noted here only because a future implementer of THIS record will very likely hit it while editing these same files, and should reach for a non-Bash write rather than concluding their edit is malformed.

=== SOURCE-STORE BOUNDARY ===

`.claude/**` is a gitignored, regenerated deploy artifact; a hand edit there is wiped by the next deploy and will appear to succeed while having no lasting effect. The owning extension is `core`: its `source_dir`, resolved from `<project-root>/.claude-extensions.json`, is `/home/benjamin/.config/nvim/agent-system/extensions/core`, so every edit target is `agent-system/extensions/core/**` and never a deployed `.claude/**` path, per `.claude/rules/source-store-deploy-boundary.md`. Redeploy afterwards via `bash .claude/scripts/deploy-headless.sh` and confirm `RESULT=landed_verify_clean`.

=== CROSS-REPO SITING NOTE -- A KNOWN AND ACCEPTED CONDITION ===

This record is filed in the BimodalLogic task space while its edit target resolves only under `/home/benjamin/.config/nvim/`. That mismatch is the same deliberate, previously approved condition carried by the sibling record `lean_plan_gate_collision_authoring_guidance`: the record sits beside the run that measured it. A migrator should treat it as a deliberate choice, not an authoring slip. Three records in the source-store repository's own task space bear on it and are named so a future reader finds them without a search: `migrate_mis_sited_agent_system_tasks` (the migration record for this class), `cross_repo_source_store_gate_blindness` (a prior conclusion-stage dispatch from this repository colliding with records filed in the source-store repository from identical issue entries), and `agent_system_task_siting_and_target_root` (which owns the authoring hole permitting this siting and the question of how a cross-repo record should declare file_scope). NO DEPENDENCY EDGE CAN EXPRESS ANY OF THIS -- those records live in a different repository's task space, so no dependency edge and no file_scope overlap gate spans the two systems. The coordination is a manual read.

=== DEPENDENCY EDGE, AND WHY IT IS AN EDGE RATHER THAN AN EXCLUSION ===

`agent-system/extensions/core/index-entries.json` is claimed by two other open records in this task space: `jq_rewrite_reserializes_json_record_files` and `bounded_block_edit_index_and_assert`, which already form a chain (the latter depends on the former). This record's `line_count` update lands in that same file, an unordered overlap. Per this repository's batching discipline, shared file territory is serialized by an explicit edge rather than excluded: this record therefore depends on `bounded_block_edit_index_and_assert`, extending the existing chain to three rather than racing a third writer into the same JSON file. Note that `jq_rewrite_reserializes_json_record_files` concerns `jq` rewrites RESERIALIZING whole JSON record files -- directly relevant to how this record's own `line_count` edit should be performed, which is a further reason to let it land first rather than to exclude it.

=== DELIVERABLE HYGIENE ===

Every edited file lies outside `specs/**`, so its prose must carry no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). The script names (`check-evidence-probes.sh`, `validate-bounded-waiter.sh`, `lint-agent-contracts.sh`), the shell tokens (`setsid`, `nohup`, `exec`, `$!`, `kill -0`, `disown`), the rule numbers and the section headings of the edited file are durable anchors and may be cited freely. The originating task number, the issue entry_id, the measured PID values and the specific probe count from the measured run may NOT appear in the guidance prose -- they live in this record only. State the condition as what a caller does and what the shell does, never as a narration of a past run.

=== ACCEPTANCE ===

(1) The guidance states the detach-form condition as a positive property of the launch -- that `$!` must be the writer itself -- rather than as a list of banned wrapper names, and it is reachable from Rule 2, whose assumption it makes explicit.
(2) It names `setsid` as a concrete breaking instance WITH its mechanism (it forks to lead a new process group), and names `nohup` as PID-transparent WITH its mechanism (it `exec`s), so the two are not conflated.
(3) It states the failure's observable signature: the waiter resolves almost immediately against a still-running writer, and the early read looks like a real, successful outcome.
(4) Both `nohup`-bearing passages identified above are byte-identical to their current text in the landed result.
(5) The generated-copy contract bullet is byte-identical to its current text, and the 27 agent-file copies are untouched; `lint-agent-contracts.sh` Check H still passes.
(6) `external-process-wait.md` carries no restatement of the condition.
(7) `index-entries.json` reflects the landed file: `line_count` for every file whose length changed agrees with the file as landed, and the file remains valid JSON parseable by `jq`.
(8) The guidance carries no task-number references, no record-versioning language, and no measured PID or probe-count values from the originating run.
(9) `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean` afterwards.
(10) The completion summary states whether a mechanical hook backstop for the forking-wrapper shape is worth proposing as a follow-up.

=== PROVENANCE ===

Raised during orchestration of the ladder-cell presentation design-decision record and approved at the orchestrate-lead level as an agent-system change request, dispatched through the conclusion stage's agent-system channel. The originating entry is `specs/819_ladder_cell_presentation_design_decision/issues.jsonl`, entry_id `iss_1792337390065_iAkAgQ` (class `tooling`, severity minor, resolution `worked_around`). The four-form PID measurement in this record was performed fresh during task creation, not copied from the originating run, which measured only the failing form.

=== FOLDED-IN CHANGE REQUEST: THE PID MUST CROSS THE BASH-CALL BOUNDARY ===

Folded into this record by /orchestrate's conclusion stage (agent-system channel) during session
`sess_1793842874_bc66e8`, originating task 855, issue entry_id `iss_1793844057182_bHlVYf`, class
`tooling-friction`, severity `minor`. Folded here rather than filed as a fourth claimant because
this record already owns both edit targets in its `file_scope`
(`agent-system/extensions/core/context/patterns/bounded-build-waiter.md` and
`agent-system/extensions/core/index-entries.json`), is unstarted, and its subject IS the
launch-side fidelity of the captured PID. The addition below is the same `$!` capture followed one
step further: across a Bash-call boundary.

THE GAP, MEASURED BY READING THE FILE. `bounded-build-waiter.md`'s
`### Sizing a Wait Near the Per-Call Ceiling` section already prescribes the multi-call form in
full -- "launch once, capturing `pid`, then issue a *sequence* of separate bounded calls, each
gated on `kill -0 "$pid"` and sized safely under the ceiling" -- and `external-process-wait.md`
Rule 1's sub-case 3b already redirects to it by name. So the SEQUENCE rule is not missing and must
not be re-derived or restated. What is missing is the one mechanical step that makes the sequence
executable: HOW `$pid` reaches the second call. Bash-tool shell state does not persist across
calls, so a `pid=$!` captured in the launching call is simply gone by the next one, and the
section's own `kill -0 "$pid"` is unresolvable as literally written for any caller who follows it
across a real call boundary. The fix is to state the persistence step: redirect the writer's
stdout to a log, write `$!` to a PID file in the same command, and in each following call re-read
the PID from that file before the `kill -0` loop.

THE PRECEDENT IS ALREADY IN-TREE AND IS THE MODEL TO CITE. `skills/skill-orchestrate/SKILL.md`
Move 1 already implements exactly this, conformingly:

  nohup bash .claude/scripts/orchestrate-cycle-plan.sh ... >"$cycle_log" & echo $! > "$cycle_log.pid"
  pid=$(cat "$cycle_log.pid")
  timeout 540 bash -c 'while kill -0 "$1" 2>/dev/null; do sleep 10; done' _ "$pid"

and that file's Move 3 names it a reusable idiom ("Same nohup/pid-capture/bounded-kill-0 idiom").
Note for consistency with this record's own four-form measurement: that form's `nohup` is
PID-transparent (form (b)), so `echo $!` writes the writer's own PID to the file and the form is
correct. This is also why the two subjects belong in one record -- a PID file is only as good as
the `$!` that fed it, and a forking wrapper (form (c)/(d)) poisons the file just as it poisons an
in-shell `pid` variable, except that the PID file makes the wrong value durable and re-read on
every subsequent call.

=== A CLAIM IN THE CHANGE REQUEST THAT MUST NOT BE PROPAGATED: THERE IS NO 180s THRESHOLD ===

READ THIS BEFORE WRITING ANY PROSE. The originating issue entry states the gate "exceeds the Bash
tool's 180s auto-background threshold." MEASURED: that threshold does not exist. `grep` for
`180s` across the entire source store returns NOTHING, and the documented contract -- stated in
`external-process-wait.md` Rule 1 step (2) and again in this file's own canonical-idiom section --
is a Bash-tool `timeout` parameter DEFAULTING to `120000`ms (120s) with a CEILING of `600000`ms
(600s). The harness auto-backgrounds at whatever that parameter is set to, so the operative number
is 120s when the caller leaves the default alone and 600s when the caller raises it. 180 is
neither.

THE CONSEQUENCE IS SUBSTANTIVE, NOT PEDANTIC. The originating gate runs roughly 5 minutes (~300s).
That FITS under the 600s ceiling, so it is sub-case 3a in `external-process-wait.md` Rule 1's
terms -- "raising the parameter is sufficient" -- and is correctly resolved by ONE bounded
foreground call with the tool `timeout` parameter raised to `600000`, not by the two-call form at
all. The friction recorded in the originating entry is therefore best explained as the tool
`timeout` parameter being left at its `120000` default, which is precisely the failure step (2) of
that rule exists to prevent. The two-call sequence genuinely IS required only for a job that
cannot fit under 600s even once sized (sub-case 3b).

SO DO NOT WRITE THIS AS A THRESHOLD RULE. Specifically, the guidance MUST NOT say, in any phrasing,
that a gate exceeding some fixed number of seconds needs the multi-call form. That would (i)
enshrine a number the harness does not implement, (ii) contradict this file's and
`external-process-wait.md`'s own 120/600 arithmetic, and (iii) push callers toward the strictly
more complex detached form for jobs a single raised-parameter call handles correctly, which
inverts the canonical-idiom section's standing preference for the simpler foreground form. State
the PID-persistence step as a property of the multi-call sequence WHEREVER that sequence is
already warranted -- i.e. governed by the existing 3a/3b split -- and let the existing sub-case
split keep deciding when it is warranted.

=== THE "GATES VERSUS BUILDS" FRAMING IS ALSO NOT A REAL GAP ===

The change request argued the sequence rule is stated for long-running BUILDS but not for
long-running GATES. MEASURED: the section is already job-generic -- it opens on "A job whose
expected duration approaches the Bash tool's own per-call ceiling," and its second paragraph
explicitly names "a local verification/gate/build/test process." Gates are already inside its
scope. Do NOT add a gates-specific carve-out, a parallel gate paragraph, or a restatement scoped
to gates; that would create exactly the kind of second home this file's
`### Item 1 Ruling: One Shared Home, Rejected Candidates Recorded` section forbids. The addition
is one mechanism (PID persistence), not a new audience.

=== SCOPE BOUNDARIES INHERITED UNCHANGED ===

Every DO-NOT already in this record continues to bind this addition, and two bear on it directly:
  - The `## Canonical Agent-Contract Bullet (Generated-Copy Source)` section stays byte-identical.
    Its MUST half already names "a captured `pid=$!`, a `kill -0` liveness loop, and an outer
    `timeout N`" and binds its 27 carrier copies VERBATIM under `lint-agent-contracts.sh` Check H.
    Adding a PID-file clause there converts this into a 28-file synchronized edit. DO NOT.
  - `external-process-wait.md` carries no restatement. Its sub-case 3b already points here by
    name, so it inherits this addition automatically.
Edit target is the source store, never the deployed tree: `.claude/**` is a gitignored, disposable
deploy artifact regenerated from the store, so a hand edit there appears to succeed and is wiped
by the next regeneration (`.claude/rules/source-store-deploy-boundary.md`). `source_dir` resolves
per-extension from `<project-root>/.claude-extensions.json` at `.extensions.core.source_dir` --
re-derive with `jq -r '.extensions.core.source_dir' .claude-extensions.json`, currently
`/home/benjamin/.config/nvim/agent-system/extensions/core` -- so every edit lands under
`agent-system/extensions/core/**`.

=== ADDITIONAL ACCEPTANCE CRITERIA (joining this record's existing list) ===

(11) `bounded-build-waiter.md`'s `### Sizing a Wait Near the Per-Call Ceiling` section states the
     PID-persistence step for the multi-call sequence: stdout to a log, `$!` written to a PID file
     in the same command, and the PID re-read from that file in each following call before its
     `kill -0` loop -- with the reason stated (Bash-tool shell state does not survive a call
     boundary, so an in-shell `pid` variable is unavailable to the next call).
(12) The guidance names NO fixed auto-background threshold in seconds, and in particular does not
     mention 180s. Any number it cites for the tool `timeout` parameter is `120000`ms (default) or
     `600000`ms (ceiling), consistent with `external-process-wait.md` Rule 1 step (2).
(13) The existing 3a/3b sub-case split remains the sole arbiter of WHEN the multi-call sequence is
     warranted; the addition changes only HOW it is executed. No gates-specific carve-out is
     added.
(14) The interaction with this record's primary subject is stated once: the PID written to the
     file must be the writer's own, since a forking detach wrapper makes a wrong PID durable
     across every subsequent call.
(15) Guidance prose carries no task numbers, no entry ids, and no record-versioning language
     (`.claude/rules/no-task-references-in-deliverables.md`,
     `.claude/rules/no-record-versioning-in-deliverables.md`). Durable anchors -- section
     headings, `skill-orchestrate/SKILL.md`, the shell tokens, the rule numbers -- may be cited
     freely.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #822 (project_name `bounded_waiter_detach_form_pid_fidelity`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 2 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
PARENT: source-repository parent #819 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

---

### 540. Record five measured lean4 facts: the decide-synthesis working form, the axiom-free maxRecDepth remedy, the probe guard's total arithmetic, instance synthesis at a coerced carrier, and structural recursion not reducing by rfl
- **Effort**: low
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 399, Task 536, Task 539

**Description**: Record three measured Lean authoring and probe-guard facts from one evidence-probe implementation round: the working form for a `Decidable` instance under nested `Finset` binders, the axiom-free `set_option maxRecDepth` remedy and its first precedent in this probe collection, and the arithmetic behind the evidence-probe guard's printed probe total.

NOTHING IS BROKEN AND THIS IS NOT A DATA-REPAIR RECORD. All three facts were measured during one implementation round and all three were already handled in that round: the synthesis failure was resolved in the probe source, the recursion budget was raised in the probe file, and the off-by-one was in a plan's predicted output rather than in the guard. `scripts/check-evidence-probes.sh` is CORRECT as it stands -- its total is right and the prediction was wrong -- so do NOT change the script, its arrays, or any probe file. This record's entire deliverable is prose plus index wiring.

=== ITEM A -- `Decidable` SYNTHESIS UNDER NESTED Finset BINDERS (the first thing an implementer hits) ===

MEASURED. The first compile of a pinned Challenge block failed on exactly one `Decidable` synthesis. The box clause, written as a nested iff under two `Finset` binders, would not synthesize:

    decide (forall x in R, forall psi in closure, isBox psi -> (psi in x.2.1 <-> forall y in R, argOf psi in y.2.1))

Two changes resolved it and recompiled to exit 0: pushing the INNER universal into its own `decide` and comparing `Bool`s rather than leaving it inside the iff, and factoring the stab clause into a named `stabOk` helper rather than inlining it.

THE DURABLE LESSON TO RECORD. Capture the WORKING FORM, not merely the failure: a decidable clause of the shape "for every element of a Finset, a membership test iff a further Finset-quantified membership test" should be written with the inner quantifier decided separately and the two `Bool`s compared, and a multi-clause structure predicate should factor each clause into a named helper. The guidance should say WHY this is worth pre-empting rather than discovering: this shape is the first thing an implementer meets on the `stab`/`box` fields of a structure predicate over a closure, so a plan that pins such a predicate should pin the working form rather than the natural-looking nested-iff form.

=== ITEM B -- `set_option maxRecDepth` IS AXIOM-FREE, AND IS NOW PRECEDENTED HERE ===

MEASURED. Six component `decide`s of one certificate acceptance theorem (`certLoc`/`certBiInf`/`certFwd`/`certBwd`/`certStab`/`certBox` over a three-element candidate relation) all overran the default `maxRecDepth` of 512. The carrier was never enumerated -- the anticipated "`decide` over a 2^18 x 8 space" hazard did not fire at all; this was purely a kernel stack budget on reducing a closure literal and its membership tests. The remedy was a file-level `set_option maxRecDepth 20000` carrying a comment recording that it adds no axiom.

THE DURABLE LESSON TO RECORD, in two parts:

  - `set_option maxRecDepth <n>` is an AXIOM-FREE remedy: it raises an elaboration/kernel recursion budget and adds nothing to a declaration's axiom set, UNLIKE `native_decide`, which does. The contrast with `native_decide` is the load-bearing part and should be stated explicitly, because the two look like interchangeable "make `decide` finish" moves and are not: one is free, the other changes what the result certifies.
  - The hazard it addresses is DISTINCT from search-space size. A budget overrun on reducing a literal and its membership tests can fire even when the carrier is never enumerated, so a plan that has ruled out the large-search-space hazard has NOT thereby ruled out this one. Before this round no probe in the collection had a `maxRecDepth` precedent; it now has one, which is worth saying so a later author treats the option as established practice in this collection rather than a novel escape hatch.

A PLACEMENT NOTE, to check before writing: `context/project/lean4/domain/lean4-syntax.md` already mentions `set_option maxRecDepth` -- but only in the narrow context of where a docstring may sit relative to a `set_option ... in` prefix, which is a different subject. Decide whether item B lands in `patterns/tactic-patterns.md` beside the `### decide` material or beside that existing mention, and do not leave two divergent statements of the same fact in the two files; a pointer from one to the other is preferable to a second copy.

=== ITEM C -- THE EVIDENCE-PROBE GUARD'S PRINTED TOTAL IS THE SUM OF TWO ARRAYS ===

MEASURED. A phase's Scope Hypothesis predicted that the `WIRED` array in `scripts/check-evidence-probes.sh` would go from 37 to 38 entries (CONFIRMED by measurement) and inferred that the guard would therefore report "all 38 wired probe(s) compile". It reports "all 39": the script computes `wired_total` as `WIRED` plus the one-entry `WIRED_REPO` array (the archived fmp-hypothesis probe, cited by its task-directory path). The array figures were exactly as predicted; only the derived printed total was wrong, by exactly the size of `WIRED_REPO`.

THE DURABLE LESSON TO RECORD. State that the guard's printed "all N wired probe(s) compile" total is the SUM of the `WIRED` and `WIRED_REPO` arrays, so a prediction of the printed total from the `WIRED` count alone is short by the size of `WIRED_REPO`. Verify the current `WIRED_REPO` size against the script rather than carrying the figure from this record, and prefer stating the relationship (sum of both arrays) over any particular numbers, which drift as probes are added.

A SITING NOTE FOR THIS ITEM, which differs from A and B. The script is this repository's own (`scripts/check-evidence-probes.sh`), not an agent-system file, and `scripts/README.md` already carries a one-row description of it -- extending that row is the smallest edit that puts the fact where a reader of the script will find it, and it is an ORDINARY REPOSITORY EDIT with no source-store boundary implication. The alternative home is a lean-extension context file, serving the plan author who writes a Scope Hypothesis about the guard's output; `context/patterns/task-abandon-mode.md` and `skills/skill-todo/SKILL.md` already mention the `WIRED_REPO` form for a different purpose (re-pointing a guard that cites a file by its task-directory path) and are NOT the right home for counting semantics. Both candidate paths are in `file_scope`; choose one, or state the fact in the repository row and add a pointer from the lean side. If a third path is chosen, widen `file_scope` first.

=== WHY ONE RECORD RATHER THAN THREE ===

All three facts come from the same implementation round, all three are one-to-three-sentence additions to files that already exist, and each alone is far too small to carry a record's overhead. A and B share a single edit surface (the `### decide` material in `patterns/tactic-patterns.md`) and would collide there if filed separately with nothing to serialize them. C has a different edit surface and no overlap with A or B, but is a single clause. The guidance must state the three as three separately checkable facts, not blur them into one "watch out for `decide`" paragraph.

=== DEPENDENCY ===

This record depends on the lean plan-authoring Challenge-block contract record (task 813), for a mechanical reason: both edit the lean extension's `index-entries.json` (813 updates `challenge-snapshot.md`'s `line_count`, this record updates `tactic-patterns.md`'s), and an unordered overlap on that file is exactly the collision a dependency edge exists to serialize. There is no logical dependency between the two bodies of guidance.

=== SOURCE-STORE BOUNDARY, AND ITS RESOLUTION STEP ===

Items A and B are agent-system edits. `.claude/**` in this repository is a gitignored, regenerated deploy artifact: a hand edit there is wiped by the next deploy and will appear to succeed while having no lasting effect (`.claude/rules/source-store-deploy-boundary.md`). Those edits land in the source store at the path mirroring the deployed one, never under `.claude/**`.

RESOLVE THE SOURCE STORE BEFORE EDITING, AND DO NOT ASSUME A PATH. This repository's `<project-root>/.claude-extensions.json` has NO `source_dir` key at all -- its only top-level keys are `extensions` and `version` -- so the documented resolution step does not yield a path here. The convention adjacent records use, and which is present on this machine, is `/home/benjamin/.config/nvim/agent-system/extensions/lean`; confirm it holds before writing, and if the source store is unreachable or ambiguous, REPORT THAT AND STOP rather than falling back to editing the deploy tree. The owning extension for both agent-system paths in `file_scope` is `lean`, not `core`.

Item C's `scripts/README.md` option is a plain edit in THIS repository and carries no source-store implication; the boundary rule governs only the agent-system paths.

After the agent-system edits, redeploy via `bash .claude/scripts/deploy-headless.sh` and confirm `RESULT=landed_verify_clean`.

=== WIRING ===

`context/project/lean4/patterns/tactic-patterns.md` has an entry in the lean extension's `index-entries.json` carrying a `line_count` (and `keywords`), both of which must agree with the file as landed. If `lean4-syntax.md` is edited instead or as well, its entry needs the same treatment. No new context file is expected; if one is created, it needs its own entry plus at least one referrer reachable by a reader who does not already know its name.

=== DELIVERABLE HYGIENE ===

Every edited file lies outside `specs/**`, so its prose must carry no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). Durable anchors that MAY be cited freely: the option spelling `set_option maxRecDepth`, `native_decide`, `decide`, `Decidable`, `Finset`, `Bool`, the script name `scripts/check-evidence-probes.sh`, the array names `WIRED` and `WIRED_REPO`, the variable name `wired_total`, and the guard's printed string shape. The illustrative clause in item A may be shown as a generic shape with ordinary binder names; the run's own identifiers (`certLoc`/`certBiInf`/`certFwd`/`certBwd`/`certStab`/`certBox`, `stabOk` as a specific declaration, the specific closure and candidate-relation names) MUST NOT appear, nor may the measured array figures (37/38/39), the measured carrier-size hazard figure, the originating task numbers or the issue entry_ids -- those live in this record only. `set_option maxRecDepth 20000` may be cited as an illustrative value, stated as an example rather than as a required constant.

=== CROSS-REPO SITING NOTE ===

As with the companion record, this one is filed in the BimodalLogic task space while items A and B resolve only under `/home/benjamin/.config/nvim/`. That is a deliberate, known condition -- the record sits beside the run that measured the facts -- not an authoring slip. The source-store repository's own task space holds adjacent records on exactly this condition (`migrate_mis_sited_agent_system_tasks`, `agent_system_task_siting_and_target_root`, `cross_repo_source_store_gate_blindness`). No dependency edge can span the two task spaces; the coordination is a manual read. Item C, being a repository-local edit, is unaffected.

=== ACCEPTANCE ===

(1) Item A's guidance gives the WORKING form (inner quantifier decided separately with `Bool`s compared; each clause factored into a named helper) and says why it is worth pinning in advance, rather than only reporting that the nested-iff form fails.
(2) Item B's guidance states that `set_option maxRecDepth` adds no axiom, states the explicit contrast with `native_decide`, and states that a budget overrun is a distinct hazard from search-space size -- so ruling out a large enumeration does not rule it out.
(3) Item B's fact is stated in ONE place, with a pointer rather than a second copy if both `tactic-patterns.md` and `lean4-syntax.md` are reachable homes.
(4) Item C's text states that the guard's printed total is the sum of `WIRED` and `WIRED_REPO`, and states the relationship rather than relying on figures that drift; the current `WIRED_REPO` size was verified against the script.
(5) The three facts are presented as three separately checkable statements.
(6) `scripts/check-evidence-probes.sh`, its arrays and every probe file are unchanged.
(7) Agent-system edits landed in the resolved source store at mirroring paths; no file under `.claude/**` was hand-authored.
(8) Every edited indexed file's `index-entries.json` `line_count` (and `keywords`, where touched) agrees with the file as landed.
(9) The prose carries no task-number references, no record-versioning language, and none of the run-specific identifiers or figures listed under DELIVERABLE HYGIENE.
(10) `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean`.

=== PROVENANCE ===

Raised during orchestration of the realizable-type adequacy / countdown-profile probe (task 809) and approved at the orchestrate-lead level as an agent-system change request, dispatched through the conclusion stage's agent-system channel. All three originating entries are in `specs/809_realizable_type_adequacy_countdown_profile/issues.jsonl`: item A is entry_id `iss_1792222011856_qMPlOk` (class `lean-elaboration`, severity minor), item B is entry_id `iss_1792223234777_xNq0su` (class `tactic-budget`, severity minor), item C is entry_id `iss_1792224038265_EsUSH3` (class `scope-hypothesis-miss`, severity minor). The lead classified all three as knowledge-capture items; the aggregator supplied no `suggested_channel_hints` for any of them, so no hint was overridden.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #814 (project_name `lean_decide_authoring_and_probe_guard_facts`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 3 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
SCOPE ENTRIES NOT CARRIED (they resolve only in the source repository, and are FIXTURES rather than edit
targets here): scripts/README.md. Read them repo-qualified to /home/benjamin/Projects/BimodalLogic/.
PARENT: source-repository parent #809 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

=== ADDED SCOPE (2026-11-09): TWO FURTHER MEASURED ELABORATION FACTS, SAME FILES ===

Two more measured lean4 facts are folded into this record rather than filed separately. The
backlog-reconciliation audit returned `duplicate-of-open` against this record with mechanical class
EXACT -- the proposed file_scope was identical to this record's own, all three paths -- and this
record is the established record-the-measured-facts bucket for exactly these two context files. A
third record over the same file pair would race it, which is the hazard a sibling record in this
backlog already documents at length. Both facts were verified ABSENT from the whole source store
before folding, by searching every relevant term (`inferInstanceAs`, `reducible transparency`,
`discrimination tree`, `brecOn`, `equation compiler`, `equation lemma`), which returned nothing.

PROVENANCE. Completed Lean work in the consumer repository /home/benjamin/Projects/BimodalLogic,
task directory specs/897_universal_cover_oriented_forest_two_way_bounded, raised during an
orchestrate conclusion stage and approved at the lead level as an agent-system change request.
Citations by entry_id: iss_1794261778524_FaBz8T (fact 4), iss_1794264437834_r64t14 (fact 5).

FACT 4 -- A CLASS APPLIED AT A COERCED CARRIER DOES NOT SYNTHESISE; THE REMEDY IS POSITIONAL.
Instance search runs at REDUCIBLE transparency. When a structure's carrier field is not
SYNTACTICALLY the underlying type, the discrimination tree does not see through the projection, so
an instance of a class at that coerced carrier is invisible to instance search and does not
synthesise -- even though it is provably available and typechecks when supplied. Observed:
`SuccOrder (coe intOrder)` failed to synthesise because the order's carrier field is not
syntactically the integer type for discrimination-tree purposes (recorded at a declaration site in
FormalSystem/Semantics/ShiftSet.lean). The remedy is to pass the instances POSITIONALLY at the
application site via `inferInstanceAs`, which elaborates at default transparency. State the
consequence for a signature, not only the workaround: a theorem taking such classes as
instance-implicit binders cannot be applied at a coerced carrier by unification alone, so EVERY
application site at that carrier must supply them. Cite the existing worked call sites in the
consumer repository as the pattern rather than inventing an example, and name the diagnostic shape
-- a failed-to-synthesize error for an instance the reader knows exists -- so a reader recognises
the condition before reaching for a workaround.

FACT 5 -- A DEF BY STRUCTURAL RECURSION OVER A MULTI-INDEX INDUCTIVE DOES NOT REDUCE BY `rfl`.
The equation compiler routes such a definition through `brecOn`, so it does NOT reduce at its own
constructors by `rfl`, and every proof that assumed it would fails. The remedy is simp-tagged
equation lemmas, one per constructor, each proved by `simp` on the definition, which restores the
reductions; downstream proofs then use `simp` rather than `rfl` for every equation of that
definition. STATE THE DISCRIMINATING OBSERVATION, because it is what makes this checkable rather
than a vague warning: a NON-RECURSIVE sibling definition over the same inductive DOES still reduce
by `rfl`. The trigger is the recursion, not the inductive's shape, so a reader can tell which of
two neighbouring definitions is affected without experiment. Observed: a walk-length function by
structural recursion over a three-index inductive needed three such lemmas, while the
non-recursive parent function beside it reduced normally.

SITING FOR THESE TWO. Both are elaboration behaviour rather than tactic technique, which argues
for the lean4 syntax-and-elaboration file; fact 5's remedy and the `simp`-not-`rfl` discipline it
imposes downstream are tactic guidance, which argues for the tactic-patterns file. Decide the split
during planning and record the rejected alternative. Do not write the same fact into both files:
one carries it, the other points at it if it needs to.

NO SCOPE WIDENING. Both facts land inside this record's already-declared file_scope -- the two
context files plus the index -- so no file_scope change is required for this fold. The sibling
record `lean4_context_three_measured_gotchas` also claims the syntax file and the index; read its
landed state first and prefer adding to a section it has already created over opening a parallel
one about elaboration behaviour.

DELIVERABLE HYGIENE FOR THESE TWO, as for the rest of this record. The class names,
`inferInstanceAs`, `brecOn`, `rfl`, `simp` and the transparency setting are durable anchors and may
be cited in the guidance prose; the originating task number and the issue entry_ids may NOT -- they
live in this record only.

---

### 536. Source-store-aware commit path and plan-time registration-description review
- **Effort**: medium
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 524
- **Research**: [536_source_store_commit_and_registration_review/reports/01_source_store_commit_and_registration.md]
- **Plan**: [536_source_store_commit_and_registration_review/plans/01_source-store-commit-registration-review.md]
- **Summary**: [536_source_store_commit_and_registration_review/summaries/01_source-store-commit-registration-review-summary.md]

**Description**: Two gaps surfaced when a lean implementation task edited the agent-system source store (~/.config/nvim) from this repository. (1) COMMIT SCOPING: git-commit-scoped.sh (source: agent-system/extensions/core/scripts/git-commit-scoped.sh) resolves PROJECT_ROOT from its own BASH_SOURCE location (SCRIPT_DIR/common_repo_root, near line 233) and cd's there before staging, so it can only commit in the repository whose deploy tree it lives in; it also stages whole files. A task editing agent-system/extensions/lean/index-entries.json and context/project/lean4/domain/ladder-counter-observables.md in the source store hit a pre-existing uncommitted FOREIGN hunk in the same JSON file (an unrelated line_count bump), and had to hand-stage a HEAD-derived blob carrying only its own edits (git hash-object + git update-index --cacheinfo) and then run plain `git commit` with the session trailer by hand -- bypassing the whole scoped-commit contract (commit-lock mutex serialization, ephemeral-exclusion injection, the V3 degenerate-pathspec gate, the session-trailer convention). Deliverable: EITHER a source-store-aware commit path (e.g. an opt-in --repo-root parameter whose default remains today's BASH_SOURCE-derived resolution so every existing caller is byte-identical, which also forces a decision on where the commit-lock mutex and claim leases live when the committed repo is not the calling repo), OR -- if a second repository root is judged out of scope for that script -- a hunk-scoped staging procedure documented verbatim in the source-store/deploy boundary narrative (.claude/context/standards/source-store-deploy-boundary-narrative.md, source under agent-system/extensions/core/context/standards/) so an agent follows a sanctioned recipe instead of improvising git plumbing. (2) REGISTRATION-DESCRIPTION REVIEW: when the CONTENT of a registered context note is rewritten, two registration DESCRIPTIONS of that note -- the extension's source-store README.md row and the index-entries.json summary -- can still assert claims the rewrite overturns. In the observed case both carried a sentence the task's result refuted, and the plan's explicit 'no registration change required' item did not anticipate it. Deliverable: a plan-time check (planner-agent and/or the plan-format standard) that whenever a plan rewrites the content of a registered context note, that note's registration descriptions are enumerated as review targets rather than assumed stable. Originating observation: specs/775_residue_index_factorization_lemma/issues.jsonl entry iss_1791841137268_YNCuUv (class: cross-task ownership/territory, severity minor, resolution worked_around). SCOPE NOTE: all edits land in the source store under ~/.config/nvim/agent-system/, never in a deployed .claude/ tree (see .claude/rules/source-store-deploy-boundary.md).

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #779 (project_name `source_store_commit_and_registration_review`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 6, DERIVED): this record declared none, or declared only deployed paths. The scope
above was derived from the edit targets its own text names, and each path was verified to exist in this
repository before being written.
PARENT: source-repository parent #775 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.


RE-MEASURED AND RULED (commit-layer cluster ordering, specs/decisions/commit-layer-cluster-ordering.md): Ruling: NEEDS REVISION. Part (1) of this description predates scripts/commit-source-store-path.sh, which already commits a source-store path in its own repository and is called from git-commit-phase.sh at phase closure. A --repo-root option on git-commit-scoped.sh is therefore not the default candidate. OPEN REMAINDER OF PART (1): the foreign-hunk case (the helper stages a whole file, so a co-located foreign edit rides along) and any commit made outside phase closure. Decide both only after scoped_commit_staged_vs_worktree_divergence (524) has ruled on sub-file staging; this task now depends on it. Part (2), the registration-description review, is unchanged. RULING ON THE BRANCH FEATURE: source-store commit scoping is not a prerequisite for branch-aware orchestration. The branch a commit lands on is fixed by HEAD in the repository where git commit runs, and this task changes neither. git_commit_scoped_gate_refusal_diagnostic (553) now depends on this task.

---

### 533. lake-build-guard replays stale result for env lean FILE
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 410

**Description**: Stop `lake-build-guard.sh` from replaying a stale shared result when the verified unit is a single file passed through to `env lean`.

OBSERVED LIVE, NOT HYPOTHESIZED. `bash .claude/scripts/lake-build-guard.sh build -- env lean FILE` REPLAYED the previous invocation's captured output -- errors citing line numbers of the OLD contents of FILE -- after FILE had been rewritten at the same path. The run was worked around with `--no-share`. The staleness fingerprint evidently does not cover an arbitrary file argument forwarded to `env lean`.

WHY THIS IS THE HIGHEST-VALUE ITEM IN ITS BATCH. A guard that silently replays a stale result undermines EVERY single-file verification in the system, including verifications later cited as evidence in reports, summaries and gate decisions. A stale green replay is indistinguishable from a fresh green run to the caller unless the caller inspects stderr for the `lake-build-guard: REPLAY:` marker -- the script's own usage text says exactly this under `--no-share`. The failure mode is silent acceptance of an obsolete result, not a crash, so nothing downstream flags it.

WHERE TO LOOK -- RE-DERIVE RATHER THAN TRUST; the following is a snapshot of a ~1242-line script. `collect_fingerprint_files()` documents itself as listing every `*.lean` source under the project tree. `compute_fingerprint()` defaults to `stat` mode (file METADATA), with content hashing available only opt-in via `LAKE_BUILD_GUARD_FINGERPRINT=hash`; the header notes hash mode exists specifically to close a gap stat mode leaves open. `compute_scope_key()` keys sharing on scope, and `decide_sharing()` gates the replay. The header's own list of known limitations ALREADY concedes that a caller "cannot distinguish a replay from a fresh run without passing --no-share". `LAKE_SUBCOMMANDS` includes `env` and `lean`, so an `env lean FILE` invocation passes the subcommand allowlist unremarked.

DISCRIMINATE BETWEEN TWO CANDIDATE MECHANISMS BEFORE FIXING ANYTHING -- they have different remedies and only measurement settles which occurred. (i) The rewritten FILE is not a member of the fingerprinted set at all -- it lies outside the collected root, or outside the `*.lean` glob -- so rewriting it CANNOT move the fingerprint, and no amount of strengthening the hash helps. (ii) FILE is in the set, but stat-mode metadata did not change discernibly between the two runs, in which case content hashing for named file arguments is sufficient. Reproduce the replay mechanically first; do not infer the mechanism from the header's prose.

DECIDE AND LAND ONE OF TWO. The originating request names both and they are NOT equivalent. (a) Extend the fingerprint and/or the scope key to cover the explicit file arguments of the forwarded command, so an `env lean FILE` invocation's shareability tracks FILE's own content. (b) Refuse to share a result for an `env lean ...` invocation at all -- treat it as implicitly `--no-share`. Option (b) is strictly safer and much cheaper to reason about, at the cost of giving up sharing for a real use case. Option (a) preserves sharing but must be shown correct for a file lying OUTSIDE the fingerprinted tree, which is the harder case and the one mechanism (i) above describes. If (a) is chosen, prefer content hashing over stat metadata for explicitly named file arguments regardless of the ambient `LAKE_BUILD_GUARD_FINGERPRINT` mode: stat-mode equality is the weaker predicate and this is precisely where it failed.

ACCEPTANCE -- A FAILING-FIRST REGRESSION TEST IN `tests/test-lake-build-guard.sh`, WHICH ALREADY EXISTS AND MUST BE EXTENDED RATHER THAN REPLACED. The test must: (1) run `build -- env lean FILE`; (2) rewrite FILE at the SAME path so its compile outcome changes; (3) re-run the identical command WITHOUT `--no-share`; (4) assert the second run reports the NEW outcome. Demonstrate the test fails against the unmodified script before landing the fix. Additionally, the script's documented STALENESS POLICY -- the numbered conditions in its header, which include "the record's POST-build fingerprint equals the WAITER's CURRENT fingerprint" and "a missing or empty recorded scope_key is treated as NOT shareable (fail closed)" -- MUST end up agreeing in writing with whatever behavior is landed. The acceptance condition for the documentation half is that a reader of the header alone can predict the file-argument case.

SOURCE-STORE BOUNDARY. `.claude/**` is a gitignored, regenerated deploy artifact; a hand edit there is wiped by the next deploy and will appear to succeed while having no lasting effect. Resolve `source_dir` from `<project-root>/.claude-extensions.json` for the owning extension (`core`, whose source store is `/home/benjamin/.config/nvim/agent-system/extensions/core`) and edit at the mirroring path there, per `.claude/rules/source-store-deploy-boundary.md`. Then redeploy via `bash .claude/scripts/deploy-headless.sh` and confirm `RESULT=landed_verify_clean`. The `.claude/**` paths in file_scope are declared only so the admission overlap gate can see the collision surface; they are NOT the edit target.

DELIVERABLE HYGIENE. Every edited file is outside `specs/**`, so its prose must carry no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). Cite durable anchors -- file names, function names, section headings, flag names -- only.

PROVENANCE. Raised during orchestration of the ladder-model cell-stabilization work and approved at the lead level as an agent-system change request. The originating issue-log entry is in `specs/760_ladder_model_cell_stabilization_lemma/issues.jsonl`, entry_id `iss_1791710205724_8rTs68` (the change request also referenced it as `iss_1791711671927_8rTs68`), severity minor, class "tooling bug or gap", resolution worked_around, hinted channel `agent_system` (hint not overridden).

RELATED RECORDS, FOR ORIENTATION ONLY -- NO DEPENDENCY EDGES. The `lean-challenge-snapshot.sh` declaration-chunk and Unicode-identifier record came out of the same orchestration and is the sibling Lean-extension script defect; the plan-format decision-gate record covers the contract-prose surface from the same batch. Nothing here blocks on either, and the three touch disjoint files.

=== SECOND INDEPENDENT REPRODUCTION, AND ONE MECHANISM CLAIM TO CONFIRM RATHER THAN TRUST ===

This defect was re-observed independently during orchestration of the ladder-realization-theorem record and approved at the orchestrate-lead level through the conclusion stage's agent-system change-request channel. The citation is recorded here rather than filed as a duplicate record because this record already owns the defect and already carries both candidate remedies. Entry: `specs/761_ladder_realization_theorem/issues.jsonl`, entry_id `iss_1792362861192_o99zDu` (class `tooling-trap`, severity `costly`, phase `implement`).

NOTHING IN THIS RECORD'S SCOPE, REMEDY SET OR ACCEPTANCE CONDITIONS CHANGES. The second observation matches the account above in every structural respect: a repeated `build -- env lean <same path>` invocation replayed the previous run's captured output after the file at that path had been corrected on disk, and the run was worked around with `--no-share`. Two things it adds are worth carrying into the fix.

  (1) A MECHANISM CLAIM BEARING ON THE (i)/(ii) DISCRIMINATION ABOVE, WHICH IT DOES NOT SETTLE. The second observation reports that the `scope_key` is the lake ARGUMENT VECTOR and that the project inputs were unchanged between the two runs. That is consistent with candidate mechanism (i) -- the rewritten file is not a member of the fingerprinted set at all -- and inconsistent with (ii). It is NOT a measurement of set membership; it is an inference from reading the script, which is exactly what this record already forbids relying on ("Reproduce the replay mechanically first; do not infer the mechanism from the header's prose"). Treat it as a prior that makes (i) the first hypothesis to test, never as the finding itself.

  (2) THE SEVERITY IS NOW EXHIBITED, NOT ONLY ARGUED. This record argues that a silent stale replay "undermines EVERY single-file verification in the system". The second run supplies a concrete instance in the opposite polarity from the one the prose above imagines: two successive signature-fidelity diffs reported a phantom `end Generic` syntax error that no longer existed on disk, so a CORRECT file was made to look broken. A stale replay therefore produces false negatives as readily as false greens, and the caller cannot distinguish either from a fresh run without inspecting stderr for the `lake-build-guard: REPLAY:` marker. This strengthens the case for remedy (b) -- refuse to share for an `env lean ...` invocation at all -- on the ground that the failure is silent in both directions, and it supplies a second regression-test polarity worth asserting: a run whose second outcome is PASS after a first outcome of FAIL, not only the reverse.

ONE ATTRIBUTION CORRECTION, SO IT IS NOT RE-INTRODUCED FROM THE CHANGE REQUEST. The dispatching change request attributed `lake-build-guard.sh` to the `lean` extension. VERIFIED DURING THE CREATION OF THIS NOTE, two ways: the script exists in the source store only at `/home/benjamin/.config/nvim/agent-system/extensions/core/scripts/lake-build-guard.sh`, and `<project-root>/.claude-extensions.json` attributes the deployed `.claude/scripts/lake-build-guard.sh` to the `core` extension. The owning extension is `core`, which agrees with this record's existing `file_scope`; no `file_scope` change is required.


=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #767 (project_name `lake_build_guard_stale_replay_env_lean_file`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 3 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.

---

### 530. Land the three agent-system context extensions recorded by the cslib omega-automata survey
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None

**Description**: Land the three agent-system context extensions recorded by the cslib omega-automata survey

WHY THIS EXISTS. The cslib omega-automata survey (task 736, completed) closed with an operator hand-off list of six findings it deliberately did not act on, stating in its own summary: "This task spawns no follow-on tasks of its own; filing any of these is the operator's call." Five of the six are now discharged or owned: (a) the falsified `Nat.nth` note in FormalSystem/ForMathlib/Combinatorics/InfiniteRamseyPairs.lean was corrected by task 711 (the module now reads "available in this project's..."); (b) the two stale statements in specs/ROADMAP.md's E3 section are gone; (d) the Hodkinson-Reynolds Handbook sections are owned by task 734; (e) "port nothing, treat cslib as a read-only reference" is settled and relitigates nothing; (f) the 736 file_scope drift is descriptive and was flagged rather than fixed by design. Item (c) -- three context-extension recommendations -- was NEVER FILED. Verified 2026-10-08 against every non-terminal meta and markdown record (729, 730, 731, 738): none covers any of the three. This task is that filing.

THE EDIT TARGET IS THE SOURCE STORE, NOT `.claude/**`. `.claude/` here is a gitignored, disposable deploy artifact; a hand-authored file landing there is silently wiped by the next regeneration. Resolved 2026-10-08 from .claude-extensions.json: the source store is `/home/benjamin/.config/nvim/agent-system/extensions/<name>/`, and each deployed path mirrors a path under it. Re-resolve before editing rather than trusting this note. Task 736 recorded `.claude/` as STALE for `core filetypes lean typst` at its own dispatch; a 2026-10-08 orchestration re-observed STALE for `core` and `typst`. Remedy is `bash .claude/scripts/deploy-headless.sh`, never a hand-patch of a deployed file, which would mask the divergence instead of fixing it.

WHAT IS OWED, three items, each independently completable. A partial outcome (two landed, one recorded as declined with a reason) is complete and valid.

(1) `proof_wanted` AS A TRUST SURFACE DISTINCT FROM `sorry`, in the lean extension's metadata-trust-surfaces.md. Source file verified present at `lean/context/project/lean4/domain/metadata-trust-surfaces.md`. The substance, from 736's own Decisions section item 1: a `sorry`-grep returned 0 across all 54 surveyed cslib files while 8 main theorems were unproved, because `proof_wanted` emits NO declaration at all -- so `#print axioms` on such a name returns "unknown constant" rather than a `sorryAx` line, and both the grep and the axiom probe read as clean. 736 logged this as a `false-negative-verification` issue at severity `costly`. The document already catalogues what Lean metadata rows are NOT checked by; this adds the `proof_wanted` row to that catalogue. State the detection method that does work (a `proof_wanted` census per file) alongside the two that do not.

(2) A NEW `external-library-port-assessment.md` PATTERN. Verified absent from the entire source store 2026-10-08; the name implies `lean/context/project/lean4/patterns/`, which exists. The content is 736's own assessment method, which produced a defensible "port nothing" verdict and should be reusable rather than re-derived: toolchain and Mathlib-pin distance as the first gate (76 commits apart was the decisive figure); a `proof_wanted`/`sorry` census of the candidate declarations before treating any as a resource; fork-versus-upstream divergence (the local fork was 155 commits behind, and several files the consuming description listed as upstream were absent from it); the cost of a Lake `require` edge stated as a concrete consequence for the consuming tree rather than as a preference; and the read-only-reference verdict as the default. Record the dissent-and-rejection shape too: 736 reported the dependency alternative the dispatch invited, and rejected it on a stated ground, rather than silently omitting it.

(3) A STEM-COLLISION PASS FOR THE LITERATURE AUDIT. Candidate hosts verified 2026-10-08 under `literature/scripts/`: literature-audit.sh, literature-fidelity-audit.sh, literature-combining-audit.sh; choose by reading them, do not assume. The substance: ids must be matched WHOLE against the global index, never by author-year stem. 736 ran this pass by hand over one sub-index and found THREE unrecorded collisions -- `piterman_2007` (two directories for apparently one paper, divergent fidelity, one `verified_conversion` and one unset); `vardi_1996` (`vardi_1996_automata_ltl` `verified_conversion` versus `vardi_1996_automata-theoretic-ltl` `no_source_pdf`, OPPOSITE fidelity verdicts, and the pre-existing entry carried no hazard); and `vardi_wolper_1986` (file-level versus directory-level records in the same directory, both `verified_conversion`, no fidelity divergence but not interchangeable). The pre-existing `thomas_1997` / `thomas_1997_languages_automata` hazard is the precedent the pass generalizes: one stem, two papers, one of them `no_source_pdf`. A hand pass finding three unrecorded instances in one sub-index is the argument for mechanizing it.

CONSTRAINTS. No Lean, no proofs, no edits under FormalSystem/ or Tests/. Make no claim about cslib's mathematical correctness: the deliverable is agent-system context about how to ASSESS such a library, not a verdict on one. Do not relitigate the "port nothing" recommendation -- it is settled and item (2) documents the method that reached it, not the question. Do not weaken the identity-hazard convention to make a mechanized pass easier; if whole-id matching cannot be mechanized without loosening it, record that as the finding and leave the pass unimplemented. Each of the three items is in a DIFFERENT extension (lean, lean, literature), so expect three separate source-store trees and do not collapse them into one file.

ACCEPTANCE. For each of the three: either the content landed in the named source-store file (new or extended), the deployed tree regenerated via deploy-headless.sh so the deployed copy matches, and a one-line record of what was added; or a recorded reason for declining it, naming what made it not worth doing. Mixed outcomes across the three are expected. The acceptance signal is that the source store, not `.claude/**`, carries every edit -- a change visible only in the deployed tree has not landed.

SCOPE. Source-store files under /home/benjamin/.config/nvim/agent-system/extensions/{lean,literature}/ plus the regenerated deployed copies. SET file_scope AT PLAN TIME, after reading the three candidate literature-audit scripts to decide which hosts the pass. Do not edit specs/archive/** and do not edit task 736's records: they are the historical source being acted on.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #741 (project_name `agent_system_context_extensions_cslib_survey`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3): no iss_* ids cited; nothing to re-point.
FILE SCOPE (procedure step 6, DERIVED): this record declared none, or declared only deployed paths. The scope
above was derived from the edit targets its own text names, and each path was verified to exist in this
repository before being written.
DEPENDENCY EDGES (procedure step 8): dropped edge(s) on source-repository task(s) 736 -- each referent is completed, archived, or stays behind, so the edge cannot be expressed in this
repository numbering space and is recorded here as provenance.

---

### 529. Evaluate whether formal:logic implement routing should resolve to a Lean-capable agent
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None

**Description**: Evaluate whether the formal:logic implement-phase routing should resolve to a Lean-capable agent when the plan touches .lean files.

EVIDENCE. The formal extension's manifest declares, explicitly and not as a fallback, `routing_agents.implement["formal:logic"] = "general-implementation-agent"` (confirmed by `command-route-agent.sh implement formal:logic`, which resolves `via=noncore-exact`). The task_type `formal:logic` therefore never reaches `lean-implementation-agent`, which the lean extension reserves for `lean4`, `lean4:lake` and `lean4:version`. A formal:logic task whose work is substantially Lean runs without the lean-lsp MCP path, the Lean-specific implementation contracts, and the lake build guidance that a lean4-typed task receives.

OBSERVED CASE. A completed formal:logic task ran its implement phase under general-implementation-agent across seven files, four of them requiring new Lean theorems in `FormalSystem/Metalogic/Decidability/PlusWitnessFamily/Incompleteness.lean`, a `#print axioms` baseline probe in `scripts/check-module-invariants.sh`, scoped and full `lake build` runs, and `lake build BimodalTest`. It completed successfully, so this is a potential improvement rather than a defect report — but it did the Lean work without Lean tooling.

FRAME THIS AS AN EVALUATION, NOT A PREDETERMINED CHANGE. `formal:logic` legitimately covers modal-logic research, proof theory and Kripke-semantics work that touches no Lean at all; the research phase already routes it to `logic-research-agent` rather than `lean-research-agent` for exactly that reason. A blanket reroute of the implement phase to `lean-implementation-agent` would therefore be wrong for part of the population. The question to answer is whether routing should become conditional on the plan's harvested `file_scope` containing `.lean` paths, and if so, where that conditional belongs: in the manifest schema (which today maps task_type to agent name with no predicate), in `command-route-agent.sh`, or in the orchestrator's dispatch composition.

SCOPE. (1) Determine how many non-terminal and recently-completed formal / formal:logic / formal:math / formal:physics tasks declare or harvest `.lean` paths in file_scope, to size the affected population rather than generalizing from one case. (2) Decide among: leave as is and document the rationale; reroute formal:logic wholesale; or introduce a file_scope-conditional routing predicate. (3) If a conditional is chosen, specify where it lives and what it does when file_scope is absent (29 non-terminal tasks currently have no file_scope key at all, so the predicate must have a defined behavior for the unknown case, and must not silently pick the heavier agent on no evidence). (4) Apply the resulting decision in the SOURCE STORE (`~/.config/nvim/agent-system/extensions/formal/manifest.json` or the routing library), never by hand-patching the deployed `.claude/` tree, then redeploy via `deploy-headless.sh`.

NON-GOALS: no change to research-phase or plan-phase routing, both of which are working as intended; no change to the lean extension's own `lean4*` routing; no new agent definitions.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #730 (project_name `formal_logic_implement_routing_lean_capable_agent`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3): no iss_* ids cited; nothing to re-point.
FILE SCOPE (procedure step 6, DERIVED): this record declared none, or declared only deployed paths. The scope
above was derived from the edit targets its own text names, and each path was verified to exist in this
repository before being written.

---

### 521. Fix the agent glob to match the -implement-agent.md variant
- **Effort**: low
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Parent**: Task 478
- **Research**: [521_check_n_completeness_net_glob_misses_implement_variant/reports/01_check-n-glob-implement-variant.md]
- **Plan**: [521_check_n_completeness_net_glob_misses_implement_variant/plans/01_check-n-implement-glob.md]
- **Summary**: [521_check_n_completeness_net_glob_misses_implement_variant/summaries/01_check-n-implement-glob-summary.md]

**Description**: lint-agent-contracts.sh Check N completeness-net glob does not match the -implement-agent.md naming variant.

Check N (Net 1/Net 2) enumerates the agents its completeness net must cover with the glob '*implementation*agent.md'. That pattern does not match the '*-implement-agent.md' variant, so epi-implement-agent.md and founder-implement-agent.md fall outside the net entirely. One consequence is already observable: CHECK_G_EXCLUDED_RELATIVE_PATHS lists epi-implement-agent.md, but because the glob never reaches that file, the exclusion entry is dead code that can never fire.

Found mechanically while redesigning Check J as fail-closed, and deliberately left unfixed there because it falls outside that work's declared file_scope.

Deciding between widening the glob, sourcing Net 1/Net 2 from enumerate_dispatchable_agents(), and normalising the agent filename convention is the substance of this task. Prefer the enumerate_dispatchable_agents() route if it holds up: the Check J fix established that sourcing a check's universe from a filename glob is itself the trap, and Check J now iterates that function directly.

CHANNEL: /orchestrate conclusion channel (c), follow-up task, session sess_1793993117_98582a.
CITATIONS: {task 478, iss_1793993679918_nAiaZ8}, class COVERAGE_GAP, severity minor.

BACKLOG RECONCILIATION: three open records name lint-agent-contracts.sh in their own file_scope (audit_cross_extension_bounded_wait_duplication, durable_record_for_gate_enforced_verbatim_fragments, rebase_bounded_wait_guidance_on_180s_ceiling), but all three concern bounded-wait prose and verbatim-fragment enforcement, not Check N's enumeration source. No intent overlap, so no dependency edge is asserted. Every duplicate-of-open verdict the audit returned for this proposal carries shared_paths null and mechanical_class none, i.e. semantic threshold noise rather than real territory overlap.

---

### 498. Replace the email preference harvest tally substrate
- **Status**: [HOLD]
- **Held**: 2026-11-10
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 496

**Description**: Port `skill-email-cleanup`'s Stage 7 sender/domain preference harvest off the local knowledge vault, so the memory extension can be retired without breaking email triage. This is the hardest break in the migration and it BLOCKS retirement.

SOURCE STORE IS THE EDIT TARGET: `agent-system/extensions/email/**`, never a deployed `.claude/**` tree, which is a gitignored disposable deploy artifact regenerated from the source store (see `rules/source-store-deploy-boundary.md`). Resolve `source_dir` from `<project-root>/.claude-extensions.json` and edit at the path mirroring the deployed one. REDEPLOY AFTERWARDS via `deploy-headless.sh`.

== WHAT CURRENTLY DEPENDS ON THE LOCAL VAULT ==

Stage 7 of `skill-email-cleanup` is live, executable prose, not a design sketch. It calls `email-preference-harvest.sh dedup .memory/memory-index.json "email/preferences/${ACCOUNT}/${KEY}"` to decide CREATE vs EXTEND vs UPDATE, then applies tally arithmetic via that script's `tally-op` subcommand, gates on its `threshold` subcommand, and resolves mixed senders via `dominant`. It depends on four things the local store provides and the hosted store does not:

1. NAMESPACE-SCOPED TALLY ARITHMETIC -- CREATE once, then UPDATE/EXTEND an accumulating per-sender action count, never one record per message.
2. EXACT-KEY DEDUP FOR RESERVED NAMESPACES -- an exact hit/miss lookup on the key `email/preferences/{account}/{key}`, not a fuzzy or semantic match.
3. ARCHIVE-SCOPE TALLY ISOLATION -- an archive-scope pass records its delta in a separate sub-section and must never merge into the inbox-scope tally.
4. A READABLE INDEX -- the ground-truth tally is read back from the record body before each update.

The hosted store offers none of these. Its write tool is a freeform note with no tally arithmetic, no exact-key namespace dedup, and no local index to read back; and as established in the sapience per-repo storage task, there is no delete API, so a mis-accumulated tally cannot be removed.

== WHAT THIS TASK MUST SETTLE ==

The ruling is deliberately NOT pre-made and is the first thing to decide at plan time: whether the tally substrate becomes (a) a small local state file owned by the email extension itself, with the hosted store receiving only the settled preference as a durable note, or (b) a fully hosted representation read back through repo-filtered search. Argue it both ways and record the verdict with its reason.

Considerations for (a): tally accumulation is high-frequency, low-value intermediate state -- exactly what should NOT go to a store with permanent, undeletable, unreviewed writes. The hosted store's noise gate would also judge most intermediate tally updates operational chatter. Considerations for (b): a second local store is the substrate the migration exists to remove, and reintroducing one under a different name needs justifying.

Whichever is chosen, preserve: the exact-key (not fuzzy) dedup semantics for the reserved namespace, archive-scope isolation as a first-class separate accumulator, the evidentiary threshold gate (uniform-batch this round, or rolling N>=3 at >=80% against the post-update tally), the mixed-sender branch that splits or declines rather than averaging into a false scalar action, and the single consolidated never-silent approval gate.

== CONSTRAINTS ==

- Stage 7 must keep firing ONLY after Stage 6, reading ONLY the Stage 6 executed diff -- never the Stage 2 candidate manifest and never an approved-but-not-yet-executed manifest. The migration must not relax this.
- `.memory/` is READ-ONLY for the duration of the whole migration. This task may read the existing tallies to carry them forward; it must not write to them.
- The deterministic subcommands of `email-preference-harvest.sh` (`normalize`, `freemail`, `identity`, `tally-op`, `dominant`, `threshold`) are pure and should be REUSED unchanged wherever possible. Only `dedup`'s substrate changes. Do not fork the tally arithmetic.

== VERIFICATION ==

- A uniform-batch pass over a fixture produces a CREATE, and a second pass over the same sender produces an EXTEND or UPDATE with a correctly accumulated count -- never a second parallel record.
- An archive-scope pass's delta lands in the archive accumulator and does not perturb the inbox tally.
- A mixed-sender group with no uniform majority either splits by token into distinct keys or declines to aggregate, and never averages.
- A sender below both evidentiary bars is tallied but NOT presented as a strong preference.
- The existing tallies in `.memory/` are carried forward without loss, and `.memory/` is not written to.

---

### 480. Advisory detector for research tasks stranded at RESEARCHED with artifacts but no named landing target
- **Effort**: low
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 479

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Resolve source_dir from <project-root>/.claude-extensions.json and edit at the path mirroring the deployed one. REDEPLOY AFTERWARDS via deploy-headless.sh using the bounded-wait idiom (timeout 540, Bash tool timeout 600000). The originating repo's .claude/ currently reports STALE against its source store, so do NOT read a deployed file as authoritative -- re-derive every line number and every quoted clause from the source store before citing it. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

=== WHAT THIS BUILDS ===

A periodic check that flags any task resting at [RESEARCHED] which carries report or probe artifacts but names NO LANDING TARGET -- surfaced the way the backlog audit surfaces duplicate proposals: advisory and loud, listing each stranded task together with WHAT IT WOULD LOSE ON ARCHIVAL (the specific report and probe paths that leave version control when /todo moves the task directory into the gitignored specs/archive/).

The output's job is to make the loss concrete before it happens. "Task X is stranded" is a line nobody acts on; "Task X is stranded; archiving it removes these 3 files from version control, including a probe no Lake target reaches" is.

=== ADVISORY, NEVER BLOCKING -- THIS IS A HARD CONSTRAINT ===

A stranded task is an OBSERVATION ABOUT THE BACKLOG, not a failure of any build. The check must never fail a build, never block an admission, never gate a commit, and never change an exit code that something else consumes. Ship it advisory, state the promotion criterion if one is even conceivable, and say explicitly in the deliverable that promotion to blocking is NOT part of this change. A loud advisory that an operator reads is worth more than a gate an operator disables.

=== DEFINITION DEPENDENCY ===

"Names no landing target" is defined by the task_landing_target_requirement record, not here. That record defines a landing target as a durable artifact outside specs/ -- a library module, a theorem-index or ledger row, a document or manual section, or a tracked probe under specs/evidence/ -- and establishes both where a task records one and what a research dispatch must emit. This detector DETECTS AGAINST THAT DEFINITION, so it cannot be specified before that record lands. The dependency edge is a genuine content dependency, not a serialization edge: building the detector first would mean inventing a second, drifting definition of the thing being detected.

=== WIRING ===

Wire the check where the other repo-health probes are wired, rather than inventing a new invocation surface. Candidates to evaluate, in writing, before choosing:
  - scripts/validate-state.sh, which already carries a numbered sequence of state.json-level checks and already distinguishes advisory findings from failures. Its per-check conventions are the ones to follow.
  - scripts/assess-repo-health.sh, which emits the repository_health object consumed by /todo's "Sync Repository Metrics" stage. A stranded-task count is plausibly a repository_health metric; note that assess-repo-health.sh's header records `manageable` and `concerning` as deliberately-reserved status values for a future graded metric, so decide whether a stranded count is that metric or a separate advisory entirely.
Rule on which surface owns the check and why; do not wire it into both.

Note the natural adjacency to /todo: archival is the moment the loss becomes real, so an advisory surfaced at /todo time has the best chance of being acted on. The task-abandon-mode.md pattern already states the related obligation for abandonment -- that a guard citing a file by its task-directory path "must be re-pointed, or the file promoted into specs/evidence/, before the task is archived". Re-read that section and make the new check consistent with it rather than duplicating it.

=== FILE SCOPE (re-derive before editing; the planner may narrow or widen with cause) ===

  agent-system/extensions/core/scripts/check-stranded-research.sh   -- new: the detector itself
  agent-system/extensions/core/scripts/validate-state.sh            -- candidate wiring site
  agent-system/extensions/core/context/standards/task-creation-standard.md  -- where the detector's relationship to the landing-target definition is recorded

=== ACCEPTANCE ===

- A task at [RESEARCHED] with report or probe artifacts and no landing target is flagged, by number and name, with the concrete list of paths it would lose on archival.
- A task at [RESEARCHED] that names a landing target is NOT flagged; a task at any other status is not flagged.
- The check's exit code is unaffected by any finding it emits, demonstrated by a fixture test in both the fires and does-not-fire directions.
- The wiring-site decision is recorded with its reasoning, and the check is wired to exactly one surface.
- Run against the real backlog and report the flag count; if it is large, that is a finding about the backlog, not a defect in the check.
- The new script is shellcheck clean per context/standards/shell-strict-mode.md, no task-number references and no record-versioning language land under agent-system/**, and the tree is redeployed and no longer STALE.

---

### 454. State the result-needed-this-turn criterion for choosing the foreground form, and name the arrived-but-unconsumed notification as its own wait failure shape
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 328, Task 435, Task 439, Task 515, Task 561

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: Conclusion stage (channel b, agent-system changes) of an /orchestrate invocation over BimodalLogic:#761 (ladder realization theorem), user-approved at the lead level and dispatched to the meta builder for task creation only. FILED HERE, NOT IN BIMODALLOGIC: an agent-system change belongs in the repository that owns the source store, per the mis-siting correction recorded under this repo's #390 and the authoring hole recorded under #391. All issue-log citations below are entry_ids in the ORIGINATING repository's log, BimodalLogic:specs/761_ladder_realization_theorem/issues.jsonl -- the identifier #761 is a BimodalLogic number and does NOT resolve in this repository's state.json. Cross-repo overlap has no mechanical representation today (#401); where it matters below it is stated in prose.

CITATION: BimodalLogic:#761:iss_1791769683332_IvywxW -- class process, severity minor, phase implement, dispatch_seq 3, 2026-10-12.

PROVENANCE OF THE FIGURES BELOW: every file, line number, and quoted string in the ROOT CAUSE sections was re-derived by direct read of the source store at creation time (2026-10-18), not copied from the originating report. Line numbers move -- re-derive before editing. The incident narratives and measured costs are CARRIED-UNVERIFIED from the cited issues.jsonl entries; they are not re-measurable from this repository, since the incidents happened in BimodalLogic.

LIVE SYMPTOM -- a detached evidence-gate run COMPLETED SUCCESSFULLY (exit 0, 31 PASS) and its completion notification was not acted on before the turn ended. The team lead flagged a stall and the gate was re-run in the foreground, producing the identical result (exit 0, 31 PASS) at a MEASURED cost of about 5 minutes plus the stall triage. The implementer recorded the lesson in the entry itself: for a gate whose result is needed in the same turn, run it in the foreground within the tool timeout.

FIRST OBLIGATION OF THIS RECORD: DETERMINE WHETHER IT IS ALREADY FIXED, AND CLOSE AS NO-CHANGE IF SO. The incident is dated 2026-10-12. This repository's #376 -- "Lean implementation agents mandate the detach-then-await-notification path core forbids, stranding dispatches mid-phase" -- is COMPLETED, with a last_updated of 2026-10-17, and its file_scope includes context/patterns/bounded-build-waiter.md and all four lean agent definitions. So the cited incident PREDATES that fix by five days, and the agent that hit it was running the pre-fix lean contract. Research MUST first establish whether the landed wording already governs this case. If it does, close this record as no-change with the finding recorded -- that is a successful outcome here, not a failure.

WHAT IS NEVERTHELESS NOT COVERED, AS FAR AS A SOURCE-STORE READ AT CREATION TIME CAN TELL (re-derive; line numbers move):
- The existing foreground-preference rule is keyed on DURATION, not on when the result is needed. context/patterns/bounded-build-waiter.md's `## The Canonical Idiom` (around line 99) says "Prefer the simpler foreground form, `timeout 3000 cmd`, whenever the command fits within the" per-call ceiling, and goes on (around lines 103-106) to warn that preferring the foreground form for anything longer than two minutes REQUIRES raising that timeout, since otherwise it reproduces the very failure the file's idiom exists to avoid. That is a cost-and-fit test. The cited lesson is a DIFFERENT test -- do I need this answer before this turn ends -- and it can select the foreground form even for a command whose duration would otherwise argue for detaching.
- The forbidden path is stated as ending a turn on an UNRESOLVED wait. The canonical agent-contract bullet (around lines 201-207) forbids using run_in_background or a Monitor to watch a local gate from within a dispatched subagent, and forbids ever ending "the turn on an unresolved local background wait", on the ground that the harness's asynchronous detach-then-await-notification path hands the dispatch back unfinished. In the cited incident the wait RESOLVED and the notification ARRIVED -- the failure was that it was not CONSUMED before the turn ended. A strict reading of 'unresolved' does not cover that.
- bounded-build-waiter.md carries a `## Shape Taxonomy: Three Ways a Wait Goes Wrong, Distinguished by Trigger` section (around line 440) enumerating three shapes, the third being harness-initiated backgrounding of an ordinary foreground call. An arrived-but-unconsumed completion notification is a candidate FOURTH shape, distinguished by its own trigger, and the taxonomy is the natural home for it.
- context/patterns/external-process-wait.md's six Required Rules and its `## Local vs. Remote Waits` section (around line 162) govern long remote waits (its rule 3 already forbids run_in_background and Monitor for CI waits inside a subagent). A grep of that file for 'same turn' / 'this turn' returns nothing.

SCOPE -- deliberately small, and prose-only:
(1) State the result-needed-this-turn criterion where the foreground/detach choice is actually made, as an ADDITIONAL and independent reason to take the foreground form, alongside the existing fits-the-ceiling reason. Make clear it can override the duration-based preference, and say what to do when the command genuinely cannot fit the ceiling AND the result is needed this turn (the honest answer is probably: raise the timeout per the existing guidance, or restructure so the result is not needed this turn -- never detach and hope).
(2) Add the arrived-but-unconsumed notification to the Shape Taxonomy as a fourth shape with its own trigger, so the diagnosis is nameable. One sentence of remedy, pointing at (1).
(3) Cross-reference from external-process-wait.md's `## Local vs. Remote Waits` so a reader who arrives at the remote-wait file first is not told a local same-turn gate may be detached.
NOTHING IS BROKEN IN ANY SCRIPT and this is not a data-repair record. The deliverable is guidance prose in the core source store plus any index wiring it needs.

HARD CONSTRAINTS:
- Do NOT weaken the livelock protection that detachment exists to provide. #376's own record is explicit that lean's underlying concern -- a killed build caches no artifact, so retries restart at the same module and livelock -- may well be sound, and that the correct shape keeps detachment while fixing the WAIT step. Adding a same-turn criterion must not become a blanket 'always foreground'.
- Preserve the canonical idiom verbatim: captured `pid=$!`, a `kill -0 "$pid"` liveness loop, an outer `timeout N`, all inside ONE Bash call that does not return control until the wait resolves, never `ps | grep` or `pgrep -f`, one waiter per log.
- bounded-build-waiter.md is a GENERATED-COPY SOURCE, not an @-import: it carries a `### Canonical Agent-Contract Bullet (Generated-Copy Source)` section with a `### Copy this exact text` block and a `### Forbidden-Shape Lint Anchor` with a NOTIFICATION_PHRASE and a Check K predicate in scripts/lint/lint-agent-contracts.sh. IF the copied bullet text changes, every consuming agent file must be updated in the same change and the lint must still pass -- and note the file documents a deliberate self-trip exemption for the bullet pair's authoritative home. If the change can be made WITHOUT touching the copied bullet, prefer that and say so; it keeps this record to two files.
- Respect the file's own scoping rulings rather than silently widening them: hard variants do not inherit, research agents are out of scope there, and rule 5 does not propagate. Each has a recorded ruling section; do not re-litigate them in passing.

VERIFY:
- scripts/lint/lint-agent-contracts.sh must still pass, including Check K and its self-trip exemption. If the copied bullet text is unchanged, pin that it is byte-identical.
- If a validator exists for this corpus (scripts/tests/test-validate-bounded-waiter.sh was observed in another record's scope), run it and keep it green.
- Record the #376 determination explicitly in the research report: covered, or not covered, with the quoted landed wording either way. That finding is the primary deliverable even if the answer is 'no change needed'.
- Use the scoped narrowing, not the full aggregator, while other sessions are active.

TERRITORY EDGES:
- 328 (SERIALIZATION only, OPERATOR-LIFTABLE): covers core/context/ at DIRECTORY level as part of a net-deletion corpus consolidation that would churn these files. Liftable with update-task-status.sh --depends-on-remove.
- CROSS-REPOSITORY OVERLAP, NOT MECHANICALLY EXPRESSIBLE: the BimodalLogic repository carries a record of its own (BimodalLogic:#822, "Record the launch-side PID-fidelity condition on the bounded-waiter detach form", topic agent-system) whose deliverable is also guidance prose in THIS core extension's bounded-build-waiter.md -- specifically the launch-side condition that Rule 2 assumes but never states, that the detach form's `$!` must be the writer process itself. Same file, disjoint section, and it too declares nothing is broken in any script. Dependency numbers are repo-local so this cannot be an edge; #401 is the open record for that visibility gap, and #390 covers migrating mis-sited agent-system records out of BimodalLogic. RECONCILE BY HAND before editing: if both are open, land them as one change or sequence them deliberately.
- 376 (completed, NO EDGE): same file, and the determination above is a research obligation rather than a dependency. 359 and 405 (both completed) also touched this file.

DUPLICATE CHECK PERFORMED. 376 (completed) is the nearest neighbour and is handled as a first-order research obligation above rather than assumed disjoint -- this record may well close as no-change against it. 415 (not_started, exact-pid process checking as a parallelism-safety suite-authoring standard) is adjacent in subject but governs how a TEST SUITE checks a process, not how an agent chooses a wait form. BimodalLogic:#822 is the closest live overlap and is flagged above for manual reconciliation. No absorption candidate found in this repository.

ADDITIONAL TERRITORY EDGES, SURFACED MECHANICALLY BY validate-state.sh AFTER THIS RECORD WAS WRITTEN (declared with labelled rationale rather than as bare numbers, per the open concern that dependency edges conflate semantic and serialization rationale -- see #438):
- 435 (SERIALIZATION only, OPERATOR-LIFTABLE): declares agent-system/extensions/core/context/ coarsely, covering both pattern files this record edits.
ALL EDGES IN THIS PARAGRAPH ARE SERIALIZATION-ONLY AND OPERATOR-LIFTABLE. They exist because the OTHER record declares a coarse directory rather than because this record's targets are contested; validate-state.sh flags each as a "Coarse file_scope declaration" warning against that other record. An operator who confirms the predecessor does not touch this record's named files may lift any of them with update-task-status.sh --depends-on-remove.

---

### 439. Rule on the propagation model for the bounded-wait agent contract
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 431, Task 515
- **Research**: [439_audit_cross_extension_bounded_wait_duplication/reports/01_bounded_wait_propagation_audit.md]
- **Summary**: [439_audit_cross_extension_bounded_wait_duplication/summaries/01_bounded-wait-propagation-audit-summary.md]

**Description**: # Proposed task: audit cross-extension duplication of the bounded-wait agent contract

## GOAL

Rule on whether the bounded-wait MUST/MUST NOT bullet pair (the agent-contract prohibition
against ending a turn to await a harness completion notification for a backgrounded local
verification/gate/build/test process) should be inherited from one canonical place instead of
restated as a literal copy in every carrying implementation agent file, and -- separately --
confirm whether any carrying agent's own surrounding prose contradicts the bullet pair the way
the lean extension's two implementation agents previously did.

## CORRECTED FRAMING (settled by a prior task; do not re-litigate the premise)

A prior task fixed the lean extension's two implementation agents
(lean-implementation-agent.md, lean-implementation-hard-agent.md), which had instructed the
forbidden detach-then-await-a-notification shape in direct contradiction to
core/agents/general-implementation-agent.md's Local Long-Running Command Discipline. That task's
own research found the OTHER ~14 implementation agents already carry the canonical bounded-wait
bullet pair correctly and already PASS both of lint-agent-contracts.sh's relevant checks (Check H
for bullet-pair presence, Check K for absence of the forbidden shape in surrounding prose). So
the open question for THIS task is **propagation architecture** -- one canonical source kept in
sync by a lint versus 14+ independently-maintained literal copies -- not an unfixed defect
requiring per-file repair. Do not frame this task's starting point as "~18 files may each carry a
divergent copy of the wait rule"; that framing was the prior task's own starting assumption and
was falsified by its research.

## STANDING CONSTRAINT (why literal copies exist at all)

An `@`-reference inside an agent body does NOT auto-resolve when Claude Code spawns a subagent.
This is why `agent-system/extensions/core/context/patterns/bounded-build-waiter.md`'s own
"Canonical Agent-Contract Bullet (Generated-Copy Source)" section is a generated-copy source
read by a human or a lint script, not an `@`-import: each in-scope agent body must carry a
literal copy of the bullet text, and `lint-agent-contracts.sh` Check H keeps every copy in sync
by comparing it against that source file. Any inheritance design this task proposes must either
work within this constraint (e.g. a build/deploy-time text-injection step that still leaves a
literal copy in the file the subagent actually reads) or justify overriding it with evidence that
subagent spawning now resolves `@`-references (it does not, as of this writing).

## TWO DECISIONS THE PRIOR TASK ALREADY MADE (binding on this task)

- The two lean implementation agents now carry the canonical bullet pair verbatim and are listed
  in lint-agent-contracts.sh's `BOUNDED_WAIT_IN_SCOPE_RELATIVE_PATHS` (Check H) like every other
  in-scope agent. Do not propose removing them from that array.
- `lint-agent-contracts.sh`'s `CHECK_K_EXCLUDED_RELATIVE_PATHS` array is now EMPTY (previously
  held the two lean paths as a time-boxed, now-discharged exclusion). The
  `is_excluded_from_await_notification` helper and the empty array remain in place so a future,
  differently-reasoned exclusion has a home -- this task may add a new exclusion to it if it
  finds a genuine case, but must not treat the empty array itself as unfinished work.

## REPRODUCE COMMANDS (carried forward so this task never re-derives them)

Check H's own re-audit command (from its comment block (c) in lint-agent-contracts.sh):
```
cd agent-system/extensions && for f in $(find . -name '*implementation*agent.md' | sort); do
  echo "$(grep -c run_in_background "$f") $(grep -c bounded-build-waiter "$f") $f"; done
```

Check K's own occurrence-set command (from its comment block in lint-agent-contracts.sh):
```
grep -rc 'completion notification' agent-system/extensions/*/agents/*.md
```

## WHAT THIS TASK SHOULD PRODUCE

- A ruling, recorded as a decision with rationale, on whether to keep the literal-copy-plus-lint
  model as-is, add a build/deploy-time generation step that still lands a literal copy, or some
  other mechanism -- not a vague "investigate" outcome.
- If the ruling changes the propagation mechanism: an implementation plan is a separate,
  subsequent step; this task's own scope is the ruling plus whatever minimal demonstration proves
  the chosen mechanism works for at least one agent file, not a full ~14-file migration in one
  pass.
- Confirmation (via the reproduce commands above, re-run fresh rather than trusted from this
  description) of which agents currently carry the bullet pair and which do not, since the set
  may have drifted since this description was written.

## NON-GOALS

- Re-litigating the lean extension's own fix (already completed, already verified green via
  lint-agent-contracts.sh and the regression suite `test-lint-agent-contracts-await-notification.sh`).
- Extending this contract to research agents -- `bounded-build-waiter.md`'s own "Item 4 Ruling:
  Research Agents Are Out of Scope Here, Not Dismissed" already rules that out of THIS
  mechanism's scope as a separate, explicitly deferred follow-up; this task may note it but
  should not fold it in.

## FILE SCOPE (expected; confirm and set precisely at plan time)

- agent-system/extensions/core/context/patterns/bounded-build-waiter.md
- agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh
- Whichever agent file(s) are chosen for the minimal demonstration, if the ruling changes the
  propagation mechanism.

---

### 437. Repair the Zotero sqlite-reconstruction export path: lost CSL fields and a shrink guard calibrated against a corrupt baseline
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: literature
- **Dependencies**: None

**Description**: CONTEXT. Three defects in the Zotero export/search path were found and partially worked around by hand. The immediate breakage is already repaired (a correct 1556-entry export is installed and `zotero-export-status.sh` reports it fresh); what remains is the underlying tooling, which will reproduce all three on the next regeneration. Every figure below was MEASURED, not inferred.

DEFECT 1 -- Path 3 (direct sqlite reconstruction) SILENTLY DROPS the CSL fields that container-level search depends on. Measured: an entry emitted by this path carries only `citation-key`, `title`, `author`, `issued`, `keyword`, `abstract`, `attachments`. It carries NO `type`, NO `container-title`, and NO `page`. Consequence, observed directly: a search of the export for "Handbook of Modal Logic" returns zero results, while the SAME query against the live sqlite finds two chapters of that book -- `Higher Order Modal Logic` (Muskens, pp. 621-653, `publicationTitle` = "Handbook of Modal Logic") and `6 Algebras and coalgebras` (pp. 331-426, `publicationTitle` = "Studies in Logic and Practical Reasoning", DOI 10.1016/s1570-2464(07)80009-7). So a chapter-level item is UNFINDABLE by its book or series title through the export, and a user can be told a work is absent from their library when it is present. That is the load-bearing failure: a false negative on an acquisition question. Fix by carrying `type` (from `itemTypes.typeName`), `container-title` (from the `publicationTitle`/`bookTitle` fields), `page`, and `DOI` through the reconstruction into the emitted entries.

DEFECT 2 -- the shrink guard is calibrated against a baseline that may itself be corrupt, and fires as a FALSE POSITIVE when a correct export replaces a bad one. Measured: the previous export held 4042 entries, which is EXACTLY the row count of the sqlite `items` table. It had enumerated every row -- including 1770 attachments, 670 annotations and 62 notes -- as top-level pseudo-entries; 716 of its entries had NO `title` at all. The true bibliographic count is 1556 (`items` minus attachment/annotation/note types, minus `deletedItems`), which is precisely what the reconstruction produced. The guard therefore blocked a CORRECTION as though it were data loss, and `--allow-shrink` -- whose own log line reads "shrink guard bypassed without evaluation" -- was the only way through, which discards the check entirely rather than evaluating it. Make the guard compare like with like: validate baseline quality (e.g. the fraction of entries lacking a title, or an entry count suspiciously equal to the raw `items` row count) before treating it as authoritative, and/or report WHICH items disappeared rather than only a count delta. A count-only comparison between a correct export and a corrupt one carries no information.

DEFECT 3 -- the fallback is reached silently and its degraded shape is not surfaced. The Zotero 7 local API probe returned HTTP 000 (no Zotero process running), so Path 3 was selected automatically. That is correct behaviour, but nothing downstream records that the resulting export is field-poor: `zotero-export-status.sh` reports it simply "fresh", and `zotero-search.sh` returns its zero-results with no indication that container-level fields were never present to match against. A freshness stamp that cannot distinguish "complete" from "reconstructed and field-poor" will keep producing confident false negatives. Record the generating path in `.zotero-library.meta.json` and have the search and status surfaces say so when the export came from reconstruction.

ACCEPTANCE: a reconstruction-path export carries `type`, `container-title`, `page` and `DOI`; searching that export for "Handbook of Modal Logic" finds both chapters named above; the shrink guard distinguishes a correction from a regression and does not require `--allow-shrink` to replace a baseline it can itself detect as corrupt; and the meta stamp plus the search/status surfaces name the generating path when it was reconstruction. Re-verify every measured figure above against the tree as it then stands rather than trusting this description.

NOTE for whoever picks this up: `/home/benjamin/Projects/Literature/zotero-library.json` currently holds the corrected 1556-entry export. A pre-repair copy of the corrupt 4042-entry file was kept only in a session scratchpad and should be assumed gone; the corruption is reproducible by running the generator before this fix lands.

EDIT TARGET. Per `.claude/rules/source-store-deploy-boundary.md`, a consumer repository's `.claude/` tree is a gitignored, disposable deploy artifact. Resolve `source_dir` from the consumer's `.claude-extensions.json` and make every change under the source store at the mirroring path -- `agent-system/extensions/literature/` for all of these. NEVER hand-author under `.claude/**`. Redeploy afterwards via the bounded-wait idiom (`timeout 540 bash .claude/scripts/deploy-headless.sh`, Bash tool `timeout` raised to 600000), never a hand-patch of a deployed file.

---

### 384. Adjudicate whether a books reconciliation postflight lifecycle hook is warranted, and add it only if the ruling is yes
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 383

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/books/** (never a deployed .claude/** tree -- see rules/source-store-deploy-boundary.md). REDEPLOY AFTERWARDS. No task-number references in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md).

GOAL. Rule on whether a lifecycle postflight hook is warranted for books reconciliation, and add one only if the ruling is yes. A reasoned NO, recorded so the question is not re-litigated, is an acceptable and complete outcome for this task.

VERIFIED STARTING FACTS (2026-10-10).
- agent-system/extensions/books/manifest.json has NO top-level `hooks` block at all today. It carries only provides.hooks (validate-evidence-append-only.sh, which is a file-copy target, NOT a lifecycle hook) and an `observers` block (books-observe). The two are distinct mechanisms and must not be conflated.
- The lean extension's hooks/ directory contains only lean-lsp-register-project.sh -- the sole in-repo lifecycle-hook precedent available to model against.
- The lifecycle hook schema (preflight, context_injection, verification, postflight stages, dispatched by skill-base.sh) is documented in docs/guides/creating-extensions.md#lifecycle-hooks.
- The books extension already has an advisory, non-blocking telemetry path: books-observe (scripts/books-observe.sh) writes one OBSERVATION record per books-topic task to specs/{NNN}_{SLUG}/book.observation.json, per context/project/books/standards/observation-record.md.
- The reconciliation probes themselves are books/tool/docs-stage.sh --json and books/tool/book-health.sh --json, both strictly read-only, stdout-only and build-free.

ADJUDICATION CRITERIA to settle during research.
- Does a postflight reconciliation hook add signal the books-observe observer does not already capture? If the observation record can carry the drift signals instead, the hook is redundant.
- Must such a hook stay advisory/non-blocking (the observers posture), or could it block? A blocking postflight gate over a whole-graph drift probe risks failing postflight on pre-existing drift wholly unrelated to the task that triggered it.
- Does it duplicate what an explicit on-demand /reconcile invocation already gives the user?
- Cost: a postflight hook runs on every books-topic task completion. Both probes are build-free but not free.

SCOPE. If the ruling is YES: add the top-level `hooks` block to agent-system/extensions/books/manifest.json, add the hook script under agent-system/extensions/books/hooks/, and document the stage and its posture in agent-system/extensions/books/merge-sources/claudemd.md. If the ruling is NO: record the ruling and its reasoning in merge-sources/claudemd.md (or the book convention record, whichever the research argues is the durable home) and change nothing else.

SERIALIZATION. This task is sequenced after the /reconcile command task: both edit agent-system/extensions/books/manifest.json, and the hook ruling depends on the command surface existing first.

ACCEPTANCE. A written ruling with reasoning grounded in the verified facts above. If YES, deploy succeeds and the hook fires at books postflight without blocking on pre-existing drift.

---

### 342. Refactor the books extension's context corpus against the settled convention: role-scoped loading, agent-set review, version-pinned files
- **Effort**: 2-3 days
- **Status**: [HOLD]
- **Held**: 2026-10-05
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 340, Task 341, Task 346
- **Research**: [342_refactor_books_context_corpus_role_scoped/reports/01_seed-books-context-engineering.md]

**Description**: SOURCE STORE IS THE EDIT TARGET (agent-system/extensions/books/..., never .claude/**). `.claude/` is a
gitignored, disposable deploy artifact regenerated from the source store; a file hand-authored there
is silently wiped by the next deploy. See rules/source-store-deploy-boundary.md.

No task-number references in any file written into the source store
(rules/no-task-references-in-deliverables.md). Cite durable anchors -- filenames, section headings,
decision numbers -- instead. Task numbers are permitted in this description and in specs/**.

== PROSE PRECONDITION (not a dependency edge) ==

This task refactors against the SETTLED record, not the one in flight. Before it runs, the consuming
repository ~/Projects/Logos/Verification must have landed its alpha review of the book convention WITH
THE VERSION STAMPED. If the review has not landed, this task waits -- refactoring the corpus against a
record still being revised buys a second refactor.

== GOAL ==

The books context corpus is 21 files, about 4,450 lines, WRITTEN BEFORE THE SPLIT AND BEFORE THE ALPHA
REVIEW. Review it against the settled record and refactor it so each books agent loads EXACTLY THE CONTEXT
ITS JOB NEEDS, with the AGENT SET ITSELF reviewed and EVERY FILE PINNED to the convention version.

== THE MEASURED STARTING POINT ==

  - `index-entries.json` (538 lines, 21 entries): only `project/books/README.md` and
    `patterns/signal-tagging.md` carry `load_when.task_types: ["books"]` -- AND NO REAL CONSUMING-REPO TASK
    CARRIES TYPE `books` (measured: fourteen books-topic tasks are `lean4`, two `general`, one `typst`).
    The other 19 entries are on-demand with empty `task_types`. NOTHING IS KEYED BY ROLE.
  - Corpus line counts: `README.md` 88; `domain/` known-gap-register 275, layer-vocabulary-and-matrix 230,
    book-toml-v2 187, certificate-ledger-and-records 275, identity-and-versioning 237,
    status-and-trust-vocabularies 163, gate-tiers 194; `patterns/` authoring-workflow 213,
    warning-driven-convergence 174, gate-collision-ledger 198, signal-tagging 204, books-review-submode 219,
    books-revise-submode 288; `standards/` metadata-split 180, forgery-probe-discipline 171,
    reconciliation-contract 231, observation-record 249; `tools/` tooling-inventory 213,
    typst-template-contract 244, certify-guide 214.
  - FIVE domain files restate Decisions 2, 3, 7, 8, 9, 11 and 12, which after the split are SINGLE FILES OF
    70 TO 330 LINES WITH STABLE ANCHORS. Before the split, restating Decision 7 saved an agent from
    ingesting a 359 KB file; after it, that decision is a short file at a stable path, so the
    restatement's REMAINING value is only whatever it ADDS.
  - FOUR agents split by LIFECYCLE PHASE (research 188, research-hard 295, implementation 294,
    implementation-hard 285 lines), NOT BY JOB.

== THE FIVE JOBS, MEASURED ==

| Job | Files needed today | Lines |
|---|---|---|
| Author a book | layer-vocabulary-and-matrix, metadata-split, book-toml-v2, authoring-workflow, warning-driven-convergence, rules/books.md | ~1,050 |
| Certify / diagnose | gate-tiers, gate-collision-ledger, certify-guide, tooling-inventory, forgery-probe-discipline | ~990 |
| Document a book | typst-template-contract, reconciliation-contract, status-and-trust-vocabularies | ~640 |
| Maintain the record | the record-editing guardrail rule and maintenance pointer, identity-and-versioning, known-gap-register | ~580 |
| Review / revise the convention | observation-record, signal-tagging, books-review-submode, books-revise-submode | ~960 |

Nothing in the extension selects by job. A research dispatch that reads the corpus README is pointed at all
of it.

== FIVE DELIVERABLES ==

(1) A PER-FILE REVIEW TABLE, all 21 files: what it RESTATES, what it ADDS BEYOND THE DECISION FILE MEASURED
IN LINES, which job needs it, and a disposition -- KEEP / TRIM TO THE DELTA / MERGE / RETIRE INTO THE RECORD
/ SPLIT BY ROLE. "Lines that are not in the decision file" is a measurement, not a judgement; make it.

(2) A LOADING MATRIX for the five jobs, giving each agent and skill an EAGER SET and an ON-DEMAND SET,
expressed in `index-entries.json` `load_when` keys and in each agent's context references, with a
PER-DISPATCH EAGER BUDGET MEASURED BEFORE AND AFTER.

(3) THE AGENT-SET RULING: which jobs need their own agent and which are served by EXISTING agents given a
role-specific context slice -- including whether the existing typst and planner agents already cover
documenting and planning -- with the frontmatter and routing-table changes that implement it.

(4) A `- **Reviewed against convention version**:` HEADER ON EVERY CORPUS FILE, matching the extension pin,
plus THE RULE THAT A BUMP OBLIGES RE-REVIEW of every file whose header is BELOW the pin. This turns "update
all the parts" from a search into a list.

(5) Registration (`README.md`, `EXTENSION.md`, `index-entries.json`, `manifest.json`), the gate suite green,
and A STATED MEASUREMENT THAT NO DISPATCH KIND'S EAGER CONTEXT GREW.

== BINDING PREFERENCES AND PROTECTED FILES ==

PREFER TRIMMING TO THE DELTA over retiring a file, unless the delta is empty. PREFER A ROLE-SPECIFIC
CONTEXT SLICE over a new agent, unless the slice would exceed the budget for an existing agent's other jobs.

These carry MEASURED FAILURE MODES THE RECORD DOES NOT HAVE and MUST SURVIVE: `gate-collision-ledger`
(the six gate collisions), `forgery-probe-discipline`, `warning-driven-convergence` (the `book_requires`
loop), and `certify-guide` (the certifier's economical operation) -- along with the `Books.+` glob failure
and the `certificate/` directory discovery corruption these files record.

Deleting the corpus and pointing agents at the record directly was considered; it is REJECTED AS AN
ASSUMPTION and must instead be MEASURED per file, precisely because of those failure modes.

== OWNER GATE ==

The owner looks at THE LOADING MATRIX DURING PLANNING, BEFORE the rewrite. Role separation is a design
choice, not a mechanical consequence of the measurements.

== SCOPE BOUNDARY ==

NO change to the record. NO change to `/books` sub-mode SEMANTICS beyond their context references. NO
repo-side files. Applying the same loading-matrix method to the lean4 and typst corpora is a possible later
task, NOT this one.

== ACCEPTANCE ==

The review table covers all 21 files with measured deltas and a disposition each; the loading matrix names
an eager and on-demand set per job with before/after budgets; the agent-set ruling is recorded with reasons;
every corpus file carries the version header and the bump rule is stated; the four protected files survive;
no dispatch kind's eager context grew, stated as a measurement. Gate: `verify-deploy.sh`,
`check-extension-docs.sh`, `check-task-references.sh`, and the books test suites.

== DEPENDENCIES ==

Depends on the books-extension split-retarget task (the retargeted anchors and the version pin every corpus
header must match) and on the record-editing guardrails task (the rule and maintenance pointer that the
"maintain the record" job's eager set loads).

Seed report: specs/342_refactor_books_context_corpus_role_scoped/reports/01_seed-books-context-engineering.md
