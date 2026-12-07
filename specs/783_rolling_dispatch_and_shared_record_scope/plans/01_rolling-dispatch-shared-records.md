# Implementation Plan: Faster Sequencing: Rolling Dispatch and Shared-Record Territory

- **Task**: 783 - Faster sequencing: rolling dispatch and shared-record territory
- **Status**: [IMPLEMENTING]
- **Effort**: 10 hours
- **Dependencies**: None
- **Research Inputs**: specs/783_rolling_dispatch_and_shared_record_scope/reports/01_rolling-dispatch-shared-records.md
- **Artifacts**: plans/01_rolling-dispatch-shared-records.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `3c4124e90` (every measured baseline below was taken against this commit)

## Overview

Three independent mechanisms that each remove a dispatch-time serialization that is not actually
needed: (a) a rolling drain loop in `skill-orchestrate`'s Move 2/3 so one task's postflight and
the admission of its newly-eligible dependents no longer wait on every sibling Agent call in the
cycle; (b) a declared shared-record path class whose `in_batch` `file_scope` overlap stops being
an admission blocker, letting the already-live commit-time first-claim lease do the serializing
instead; (c) an automatic `serialization` dependency edge at the existing `file_scope_collision`
defer branch, so an unordered in-batch overlap converts a recurring per-cycle defer into a
one-time durable graph edge. All work lands in the source store
(`agent-system/extensions/core/**`) and is redeployed via `deploy-headless.sh` in the final
phase. Done when all three mechanisms have passing unit fixtures, the integrated fixture batch
drains without manual intervention, `batch-orchestration-guardrails.md` documents all three, and
the redeploy is clean.

### Research Integration

The report's three central claims were each re-derived against live code at plan-authoring time
and all three hold:

- **(b) needs no commit-time work.** `scripts/lib/territory-contention-lib.sh`'s
  `build_contended_manifest()` is called from `orchestrate-cycle-plan.sh` over the full surviving
  dispatch set unconditionally, and writes a manifest row for every path declared by two or more
  co-dispatched tasks; `git-commit-scoped.sh`'s V5 gate claims each such positive pathspec
  through `task-lock.sh claim-acquire` before any `git add`, and `--task "$task_number"` is
  passed at 14 call sites in `orchestrate-cycle-postflight.sh`. The lease is live today and never
  fires for a shared-record pair only because admission never co-dispatches one.
  **`git-commit-scoped.sh` therefore needs no edit**, despite appearing in the task's declared
  `file_scope`.
- **(b)'s precedent is exact.** `orchestrate-batch-admit.sh` already reads a fixed declared list
  (`context/reference/orchestrator-critical-paths.json`, `scope_roots` + per-entry
  `{path, label}`, expanded by one `jq` pass, degrading loudly to an empty list on absence or
  unparseability) and tests it with the same overlap predicate via
  `file-scope-overlap.sh`'s `self_mod_match`. The shared-record list copies that shape exactly.
- **(c)'s hook site has both task numbers in hand.** The `file_scope_collision)` case arm in
  `orchestrate-cycle-plan.sh`'s defer loop binds `$rt` (deferred task), `$ctn`
  (`colliding_task_number`, read straight off the admit verdict row) and `$cscope`
  (`in_batch`/`cross_batch`) before writing its `defer_ledger` entry.

Two interactions the report did not identify, both load-bearing and both reflected in the phases
below:

- `build_contended_manifest()` **overwrites** the per-session manifest every cycle and `rm -f`s
  it outright when passed fewer than two task numbers. A rolling mid-cycle re-dispatch that
  rebuilds the manifest over only the newly-admitted tasks would therefore silently remove V5
  lease protection from an in-flight sibling that has not committed yet. The rebuild must run
  over the **union** of still-in-flight and newly-dispatched tasks and must never shrink below
  the in-flight set.
- `update-task-status.sh --depends-on-add` carries a **status-no-op restriction**: the
  `operation:target_status` pair must resolve to the task's own current status, with
  `preflight <N> edge_only <sid> --depends-on-add=[M]` as the dedicated vehicle for a
  `not_started` task. The report's sketched two-argument call is not the real signature; the
  auto-edge needs a status-to-pair mapping.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, so no roadmap consultation
was performed and no roadmap phases are included.

## Goals & Non-Goals

**Goals**:
- A rolling drain loop in Move 2/3: a returning dispatch's postflight runs, and newly eligible
  work is re-admitted and dispatched, without waiting on in-flight siblings.
- A declared shared-record path class that converts an `in_batch` overlap on such a path from a
  BLOCKING defer into a loud, non-blocking `admit` advisory.
- An automatic `dependency_rationale` kind `serialization` edge on an unordered `in_batch`
  `file_scope` collision, replacing today's hand-added edge.
- All three mechanisms documented in `context/patterns/batch-orchestration-guardrails.md`, with
  the admission-dimension changes recorded in `docs/architecture/batch-admit-schema.md`'s Version
  History.
- Unit fixtures per mechanism plus one integrated fixture batch; a clean redeploy.

**Non-Goals**:
- Re-designing the three-layer admission system, or re-opening the one-shared-working-tree
  decision (no per-dispatch worktrees).
- Re-deriving `orchestrator-context-budget.json`'s `eager_load.baseline_bytes` (72700 B). That
  check is already FAIL at the starting commit for reasons unrelated to this task; this task
  must not make it *newly* fail for a new reason, and does not clean it up.
- Auto-populating or inferring the shared-record list. It stays short, hand-maintained and
  reviewed, exactly as `orchestrator-critical-paths.json` is.
- Any change to `git-commit-scoped.sh` (verified unnecessary — see Research Integration).
- `--allow-scope-collision`'s existing `cross_batch`-only restriction. The shared-record class is
  a declared-path exemption, not a widening of that operator override.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Goal (a)'s backgrounded `Agent` dispatch is unavailable or silently dropped in the top-level session | H | M | Design the drain loop to **degrade at runtime, not after a one-time probe**: if the parameters are rejected or dropped, every Agent call resolves synchronously and the drain loop reduces to exactly today's barrier behavior. Fallback is the current semantics, never a broken state. Record the observed outcome in a new `context/patterns/background-agent-dispatch.md` either way. |
| Goal (a)'s DONE WHEN criterion ("one finishes early starts its dependent before the others return") is not confirmable by a shell fixture | M | H | A shell suite cannot exercise the harness's Agent tool at all. Phase 6 verifies the shell-observable half (drain-loop re-admit, manifest union rebuild) against a fixture that simulates completion order, and names the harness-capability half as requiring one real top-level `/orchestrate` run. Stated as an explicit assumption, not silently substituted. |
| `skills/skill-orchestrate/SKILL.md` is 188 B under its gate-20 per-file ceiling | H | H | Push full rolling-dispatch mechanics into `docs/architecture/orchestrate-state-machine.md` (not eager-loaded) and leave a pointer in SKILL.md, matching that file's own established pointer-dense convention. The ceiling will very likely still be crossed — see Decisions for the declared contingency. |
| A shared-record list entry that is not actually append-only-safe converts a real corruption hazard into a never-blocking admit | H | L | Keep the list short and hand-reviewed; make the advisory render loudly on every verdict it applies to (the posture `dirty_scope_advisory` already uses), so a wrong classification is visible in consolidated output even though it never blocks. |
| A pair overlapping on BOTH a shared-record path and a real path is admitted because the first-returned overlap path happened to be the shared-record one | H | M | Filter shared-record entries out of **both** scopes before the overlap comparison, so a real-path collision is found and still defers; record the shared-record overlap separately as the advisory signal. This mirrors `scopes_overlap_first_preferring_concrete`'s existing precedence reasoning for the whole-tree sentinel. |
| A mid-cycle rolling re-dispatch shrinks the contention manifest and drops V5 protection from an uncommitted in-flight sibling | H | M | Rebuild over the union of in-flight plus newly-dispatched tasks; never pass fewer task numbers than are in flight (which would trip the script's own `rm -f` branch). Fixture this directly in Phase 4. |
| Goal (c)'s auto-edge closes a dependency cycle | M | VL | Structurally impossible at this hook site: `orchestrate-batch-admit.sh`'s `comparison_set` already excludes any task connected to the candidate by a `dependencies[]` chain in **either** direction (`dep_closure` exclusion), so a collision pair is always dependency-disconnected. `--depends-on-add`'s own mandatory `validate-state.sh --deep` cycle refusal remains as a belt-and-braces backstop. |
| Goal (c) pays a `validate-state.sh --deep` subprocess every cycle the collision recurs | L | H | Pre-check `dependencies[]`/`dependency_rationale` for the edge before calling; skip the call when it is already present. |
| Concurrent sibling task 777 edits `scripts/update-task-status.sh`, whose `--depends-on-add` contract Phase 3 calls | M | M | No `Files to modify` overlap (Phase 3 calls that script, never edits it). Re-read the flag's header contract immediately before writing the Phase 3 call, per the dispatch's own concurrency note. |
| Gates 3, 5 and 13 compare the deployed tree against the source store and go red once source-store edits commit but before redeploy | M | H | Every pre-redeploy phase's criteria defer those three gates **by name** to Phase 6; none asserts an absolute clean pass on them before the redeploy runs. |

## Decisions

- **The shared-record declaration is a new sibling file, not an edit to
  `orchestrator-critical-paths.json`.** The two lists carry unrelated semantics ("never
  auto-dispatch a fix to this path alongside other work" vs. "this path's overlap is safe to
  co-dispatch"), so merging them would make one file mean two opposite things.
  `context/reference/shared-record-paths.json` adopts that file's shape verbatim
  (`$schema`, `scope_roots`, per-entry `{path, label}`) and its loud-degradation-on-absence
  posture.
- **Shared-record filtering happens before the overlap comparison, not after the hit.** Filtering
  both scopes makes "a shared-record path does not count as a collision" exactly true, while
  leaving a real-path collision in the same pair fully detectable. Branching after `$hit` on
  whether `$hit.ov_path` is shared-record was rejected: `$hit` carries one path per peer, so that
  shape would admit a pair whose real-path collision was simply not the path returned first.
- **The reserved `__WHOLE_TREE__` sentinel is never filtered.** It is not a shared record; its own
  admission dimension stays untouched.
- **Goal (a) self-probes at runtime rather than depending on a pre-committed feasibility probe.**
  The report recommended probing first and renegotiating scope on failure. Neither a plan dispatch
  nor an implement dispatch can run that probe — both are subagents, and the Agent tool's
  `run_in_background`/`name` parameters are unavailable to a subagent by the harness's own
  statement; only the top-level session `/orchestrate` runs in can. A runtime capability-degrade
  is strictly better than a one-time probe anyway: it needs no pre-confirmed capability, and its
  failure mode is today's behavior rather than a stale recorded verdict.
- **Gate 20's criteria are phrased per-check and baseline-relative**, because the gate is a
  multi-check aggregator that is **not green at the starting commit**. Measured at `3c4124e90`:
  `measure-eager-context.sh --check` PASS; `commands/orchestrate.md` 23020 B / 23500 B PASS;
  `skills/skill-orchestrate/SKILL.md` 28812 B / 29000 B PASS; eager-load total 75398 B vs.
  recorded baseline 72700 B **FAIL** — 1 of 4 checks failing. Criteria below therefore read "the
  three PASSing checks still PASS; the eager-load-total check is baseline-unchanged at FAIL",
  never "gate 20 exits 0".
- **The SKILL.md per-file ceiling is expected to be crossed, and the contingency is named rather
  than a conformance claim.** 28812 B measured against a 29000 B ceiling leaves 188 B; the Move
  2/3 rolling-dispatch wiring (new fields on the dispatch loop, a drain-loop restructure of Move
  3's entry condition, and a degrade rule) cannot land in 188 B even pointer-dense. Per this
  file's own documented convention, the contingency is: compact to the pointer-dense floor first
  (full mechanics relocated into `orchestrate-state-machine.md`), then — if still over — a
  reviewed, dated ceiling move recorded in `orchestrator-context-budget.json`'s own append-only
  derivation ledger, measured and rounded up to the next 500 B. This plan does **not** assert the
  file stays under 29000 B.
- **Per-phase verification criteria name `verify-touched.sh` scoped to that phase's own paths and
  deliberately make no suite-list claim.** The selector was run at plan time over each phase's
  declared set; the sets are large (27-29 suites for the script-touching phases, 4 for the
  docs-only phase) and several return a mixed output including `__FULL_SWEEP__` for files that do
  not yet exist. Naming the command scoped to the phase's paths is the sanctioned shape and
  carries no measurement claim to go stale.
- **Every pre-redeploy phase declares its true-read mechanism as a DIRECT source-store suite
  invocation, because `verify-touched.sh` alone cannot give a true read here.** Verified at plan
  time: `verify-touched.sh`'s per-root resolution tries `<root>/.claude/scripts/tests/run-all.sh`
  (the deployed mirror) **first** and the source-store copy only second, and each affected suite
  resolves its subject as `SRC_SCRIPTS_DIR="$SCRIPT_DIR/.."` — so a deployed-mirror run copies the
  deployed, **pre-edit** script into its fixture and passes without ever executing this task's own
  change. That is a silent, clean-exiting false green, not a loud failure. The declared mechanism
  for Phases 1-5 is therefore mechanism (ii) of the true-read obligation — invoking the source
  store's own edited copy directly, e.g.
  `bash agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh`, whose
  `SRC_SCRIPTS_DIR` then resolves to `agent-system/extensions/core/scripts`. `verify-touched.sh`
  is still named in each phase, but for what it actually covers: a broad regression sweep over the
  deployed tree's unchanged suites, never confirmation of that phase's own edit.
- **The declared `file_scope` on this task's state entry is both over- and under-inclusive**, and
  the per-phase `Files to modify` blocks below are authoritative: `git-commit-scoped.sh` is
  declared but needs no edit, while `orchestrate-cycle-plan.sh`, `file-scope-overlap.sh`,
  `territory-contention-lib.sh`, `orchestrate-state-machine.md`, `batch-admit-schema.md`,
  `orchestrator-context-budget.json`, `index-entries.json` and two new files are needed and are
  not declared. `plan-file-scope-harvest.sh` will reconcile `file_scope` from this plan at plan
  postflight.
- **Task 753's recorded `overlaps-open` verdict against `orchestrate-batch-admit.sh` is
  resolved.** Re-derived at plan time: 753 is absent from `specs/state.json`'s `active_projects`
  (archived), so no cross-task edge is owed. The concurrent siblings this dispatch actually
  carries (777, 784) share no path with any phase below.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 3 | -- |
| 2 | 2 | 1 |
| 3 | 4 | 2, 3 |
| 4 | 5 | 2, 3, 4 |
| 5 | 6 | 1, 2, 3, 4, 5 |

Phases within the same wave can execute in parallel.

### Phase 1: Shared-Record Declaration and Overlap-Library Predicate [COMPLETED]

**Goal**: Introduce the declared shared-record path list and the `jq` predicate that filters such
paths out of a scope comparison, with no admission behavior change yet.

**Tasks**:
- [x] Create `context/reference/shared-record-paths.json` with `$schema:
      "shared-record-paths-v1"`, a `scope_roots` array copied from
      `orchestrator-critical-paths.json`, and a `shared_record_paths` array of `{path, label}`
      entries. Seed it narrowly from the task's own evidence (the sf1-engine shared diagnostics
      files: a `result.json` and a `history.jsonl`-shaped append-only record), and state in the
      file's own header comment field that the list is hand-maintained and never inferred.
      *(completed: seeded with this repo's own three genuine append-only shared files --
      specs/central-errors.jsonl, specs/events.jsonl, specs/metrics.jsonl -- confirmed via
      events-append.sh/dispatch-metrics.sh as the real, concrete analogue of the sf1-engine
      result.json/history.jsonl shape)*
- [x] Add `shared_record_filter(scope; $shared)` to `scripts/lib/file-scope-overlap.sh`: returns
      `scope` with every entry matching a declared shared-record path removed, using the same
      `norm`/exact-or-directory-prefix predicate `self_mod_match` already uses, and **never**
      filtering `whole_tree_claim_sentinel`. Add a sibling `shared_record_hits(scope; $shared)`
      returning the matched entries, for the advisory payload. *(completed)*
- [x] Follow `self_mod_match`'s documented `null`-vs-`empty` return convention explicitly in the
      new defs' own header comments, naming the binding site each is intended for. *(completed:
      both new defs always return an array, never null/empty -- documented as a third, distinct
      convention from self_mod_match's own single-hit null-vs-empty choice)*
- [x] Add an `index-entries.json` entry for `reference/shared-record-paths.json`
      (`domain: core`, `subdomain: reference`, summary, keywords, `on_demand: true`), mirroring
      the existing `reference/orchestrator-critical-paths.json` entry's shape, then run
      `bash .claude/scripts/generate-context-line-counts.sh --write` to populate its `line_count`.
      *(completed: used the narrowed --only form per this batch's deferral directive)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/file-scope-overlap.sh agent-system/extensions/core/context/reference/shared-record-paths.json agent-system/extensions/core/index-entries.json` is the covering sweep; the new `jq` defs are additive and have no caller until Phase 2, so nothing outside this file set can observe them yet.

**Files to modify**:
- `agent-system/extensions/core/context/reference/shared-record-paths.json` - NEW: the declared shared-record path list
- `agent-system/extensions/core/scripts/lib/file-scope-overlap.sh` - add `shared_record_filter` and `shared_record_hits` jq defs
- `agent-system/extensions/core/index-entries.json` - new index entry for the data file, plus its regenerated `line_count` (coupled generated surface: the check that detects the drift, `check-extension-docs.sh` Rule R, is not commit-blocking in this repository — no `pre-commit` hook is installed — but the declaration is owed here regardless, and the regeneration is cheap enough to run here too)

**Verification**:
- **True-read mechanism (ii), declared**: the new defs are exercised by sourcing the **source-store** copy directly — `. agent-system/extensions/core/scripts/lib/file-scope-overlap.sh` — and running a one-line `jq` program that calls `shared_record_filter` over a fixture scope; it must exit 0, drop exactly the declared entries, and leave `__WHOLE_TREE__` present. Never source the deployed `.claude/scripts/lib/` copy for this check: before Phase 6 it is the pre-edit file.
- `jq -e '.["$schema"] and (.scope_roots | length > 0) and (.shared_record_paths | length > 0)' agent-system/extensions/core/context/reference/shared-record-paths.json` exits 0.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's three declared paths passes — covering regression in the deployed tree's unchanged suites, not this phase's own edit.
- `bash agent-system/extensions/core/scripts/validate-context-index.sh` exits 0 (the new entry's `line_count` matches).
- Gates 3, 5 and 13 (deployed-vs-source drift) are deferred by name to Phase 6; this phase asserts no result on them.

---

### Phase 2: Admission-Layer Wiring for the Shared-Record Class [COMPLETED]

**Goal**: An `in_batch` `file_scope` overlap whose only overlapping path is a declared
shared-record path is admitted with a loud advisory instead of deferred, while a pair that also
overlaps on a real path still defers exactly as today.

**Tasks**:
- [x] Load `context/reference/shared-record-paths.json` in `orchestrate-batch-admit.sh` beside
      `CRITICAL_PATHS_FILE`, expanding it through the identical `scope_roots` × entries `jq` pass
      and the identical loud-degradation-on-absence/unparseable posture (an absent or broken file
      degrades to an empty list with a named WARNING, never a silent empty). *(completed:
      deviation -- scope_roots value is `[""]`, not the 3-entry deploy-mirror list, because
      these paths are repo-root-relative singletons with no mirror duplication; the expansion
      formula treats an empty-string root as a no-op prefix rather than inserting a stray slash
      -- see this data file own header comment)*
- [x] In the collision scan, apply `shared_record_filter` to **both** `$c_scope` and
      `$other.file_scope` before `scopes_overlap_first_preferring_concrete`, and separately bind
      `shared_record_hits` over the pair so the advisory can name the shared path(s) even when no
      collision remains. *(completed: `shared_record_hits` is called on EACH side separately and
      intersected by path, not on the union of both scopes -- a union falsely reports a hit
      whenever either side alone touches a shared-record path, even with no actual overlap;
      also required wrapping `scopes_overlap_first_preferring_concrete`'s call in `[...] | first`
      since it follows the library empty-on-no-hit convention, which would otherwise short-circuit
      the whole per-peer branch to zero outputs before `shared_hits_pair` could even be computed)*
- [x] Add a `shared_record_admission_advisory` fragment (`{shared_paths, colliding_task_number,
      collision_scope, reason}`) merged into every verdict the branch returns — admit or defer
      alike — following `dirty_scope_advisory`/`whole_tree_claim`'s additive, never-silent
      convention. *(completed)*
- [x] Decide and record whether this is a schema version bump or an additive no-bump sibling. The
      added field is purely additive and changes no existing field's meaning, so the
      `dirty_scope_advisory` precedent (additive, no bump) applies; keep `$schema:
      "orchestrate-batch-admit-v7"` and record the addition as a no-bump sibling in the Version
      History. *(completed: no-bump sibling, as planned)*
- [x] Add a Version History entry to `docs/architecture/batch-admit-schema.md` documenting the
      new advisory field, the filter-before-compare semantics, and the explicit statement that a
      pair overlapping on both a shared-record and a real path still defers.
- [x] Extend `scripts/tests/test-orchestrate-batch-admit.sh` with cases for: shared-record-only
      `in_batch` overlap → `admit` carrying the advisory; shared-record **plus** real-path overlap
      → `defer` with `defer_reason: "file_scope_collision"` naming the real path; absent data
      file → named WARNING plus unchanged pre-existing behavior; unparseable data file → same;
      `__WHOLE_TREE__` unaffected by the filter. *(completed: all five cases pass, plus the full
      pre-existing 30 cases unaffected -- 35/35 total)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: the verdict object this script emits is consumed by `orchestrate-cycle-plan.sh`'s defer loop, so verification spans the changed script plus that enumerated direct dependent — `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's whole declared path set (the admission script, its own test-suite path, and the schema doc, passed together in one invocation) is the covering sweep; this line makes no suite-subset claim, which the criteria below discharge by direct source-store invocation instead.

**Scope Hypothesis**: the admission change is expected to be confined to the single
`else`-branch collision scan in `orchestrate-batch-admit.sh` (the `$overlaps` construction plus
one new `$..._frag` binding) and to require **no** change to `orchestrate-cycle-plan.sh`, because
the new verdict shape is `admit` — a decision that branch already handles. Confirm at
implementation time by grepping `orchestrate-cycle-plan.sh` for every reader of the admit verdict
row's fields and checking that none assumes the absence of an unrecognized advisory key; if any
does, that file joins this phase's `Files to modify` and the Scope Hypothesis is widened in place
with the reason recorded.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-batch-admit.sh` - load the declared list, filter both scopes before comparison, emit `shared_record_admission_advisory`
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh` - five new cases per the task list
- `agent-system/extensions/core/docs/architecture/batch-admit-schema.md` - Version History entry for the additive no-bump field

**Verification**:
- **True-read mechanism (ii), declared**: `bash agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh` passes, including all five new cases. Invoking the SOURCE-STORE suite path is load-bearing, not stylistic: that suite resolves its subject as `SRC_SCRIPTS_DIR="$SCRIPT_DIR/.."`, so the deployed-mirror invocation (`.claude/scripts/tests/...`, which is also what `run-all.sh` and `verify-touched.sh` resolve first) would copy the pre-edit script into the fixture and pass without executing this phase's change at all.
- The two decisive fixture assertions, both run through that same source-store suite invocation: a two-task fixture state file sharing only a declared shared-record path emits `"decision":"admit"` on both rows, each carrying `shared_record_admission_advisory`; a fixture pair sharing a shared-record path **and** a real path emits `"decision":"defer"` with `"defer_reason":"file_scope_collision"` and `overlapping_path` set to the real path.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's three declared paths passes — regression coverage over the deployed tree's unchanged suites, not confirmation of this phase's own edit.
- Gates 3, 5 and 13 (deployed-vs-source drift) are deferred by name to Phase 6.

---

### Phase 3: Automatic Serialization Edge on an Unordered In-Batch Overlap [COMPLETED]

**Goal**: An `in_batch` `file_scope_collision` defer adds a durable `dependencies[]` edge with
`dependency_rationale` kind `serialization`, so the pair sequences through the ordinary
dependency gate on later cycles instead of re-colliding every cycle.

**Tasks**:
- [x] At the `file_scope_collision)` case arm in `orchestrate-cycle-plan.sh`'s defer loop, guard
      on `cscope == "in_batch"` and `$ctn != null`, then pre-check `specs/state.json` for an
      existing `dependencies[]` edge between `$rt` and `$ctn` in either direction and for an
      existing `dependency_rationale[$ctn]` entry on `$rt`. Skip the call entirely when the edge
      is already present — `--depends-on-add` runs a mandatory `validate-state.sh --deep` on every
      invocation, so a redundant call is a real per-cycle cost even though the write itself is a
      no-op. *(completed)*
- [x] Build the `operation:target_status` pair from `$rt`'s **current** status, honoring
      `--depends-on-add`'s status-no-op restriction: `preflight <rt> edge_only <sid>
      --depends-on-add=[<ctn>]` when `$rt` is `not_started`, otherwise the
      operation/target_status pair that resolves to `$rt`'s own current status. Keep the mapping
      in one small helper rather than inlining it at the call site, and read
      `update-task-status.sh`'s own `--depends-on-add` header contract immediately before writing
      it (concurrent sibling 777 edits that script). *(completed: `serialization_edge_auto_status_pair()`
      helper added; re-read the current header contract before writing the call, confirmed
      `dependency_rationale[pred] = {"kind": "serialization"}` is already set automatically by
      `--depends-on-add` itself -- no edit needed to `update-task-status.sh`)*
- [x] Record the edge direction explicitly: the **deferred** task (`$rt`) depends on the peer
      that stayed admitted (`$ctn`), matching the existing deferral-direction convention. *(completed)*
- [x] Make the call non-fatal and loud: a failure logs a named WARNING and still writes the
      existing `defer_ledger` entry, never aborting the cycle. The `defer_ledger` entry is written
      unconditionally, exactly as today — the edge add is additive to it, not a replacement. *(completed)*
- [x] Emit one stderr line per added edge naming both tasks, the overlapping path, and that the
      edge is a serialization edge an operator may remove. *(completed)*
- [x] Extend `scripts/tests/test-orchestrate-cycle-plan.sh` with cases for: `in_batch` collision →
      edge added with `dependency_rationale` kind `serialization` plus the `defer_ledger` entry
      still present; repeat cycle → no second call (pre-check short-circuits) and byte-identical
      state; `cross_batch` collision → **no** edge added; `$ctn` null → no edge, no crash; a
      failing `update-task-status.sh` → WARNING plus unchanged `defer_ledger` behavior. *(completed:
      Group 48, all 15 assertions across 5 cases pass; 650/650 total in the full suite, 0
      regressions)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: the change writes `specs/state.json` through `update-task-status.sh` and alters the dependency graph the next cycle's own admission reads, so verification spans the changed script plus its enumerated direct dependents (`update-task-status.sh` as callee, `orchestrate-batch-admit.sh` as the next-cycle reader) — `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's whole declared path set (the cycle-plan script and its own test-suite path, passed together in one invocation) is the covering sweep; this line makes no suite-subset claim, which the criteria below discharge by direct source-store invocation instead.

**Scope Hypothesis**: the edge-add is expected to need **no** change to
`update-task-status.sh`, `state-write.sh`, or `validate-state.sh`, because `--depends-on-add`
already sets both `dependencies[]` and `dependency_rationale[pred] = {"kind":
"serialization"}` in one write and already preserves an existing rationale entry. Confirm at
implementation time by running the new fixture cases and asserting the written
`dependency_rationale` entry's `kind` without having edited any of those three scripts; if an
edit turns out to be required, it joins this phase's `Files to modify` and the hypothesis is
widened in place with the reason recorded. Note that concurrent sibling task 777 declares
`update-task-status.sh` and `state-write.sh` in its own `file_scope`, so an edit here would be a
genuine cross-task collision, not merely a scope widening.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - auto-edge call plus pre-check and status-pair helper at the `file_scope_collision)` case arm
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - five new cases per the task list

**Verification**:
- **True-read mechanism (ii), declared**: `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` passes, including all five new cases. The source-store suite path is load-bearing for the same `SRC_SCRIPTS_DIR="$SCRIPT_DIR/.."` reason recorded in Decisions; a deployed-mirror run would exercise the pre-edit `orchestrate-cycle-plan.sh`.
- Through that same invocation: a fixture run over an unordered in-batch overlap leaves `dependencies[]` containing the peer and `dependency_rationale[<peer>].kind == "serialization"` in the fixture state file, with the `defer_ledger` entry still present; a second identical cycle over the same fixture produces a byte-identical state file and no second `update-task-status.sh` invocation (asserted by call counting, never by output inspection).
- `bash agent-system/extensions/core/scripts/validate-state.sh --deep <fixture-state-file>` reports no cycle and no Check 14 orphaned-rationale finding. Exit status is checked, never only a stdout diff.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's two declared paths passes — regression coverage over the deployed tree's unchanged suites, not confirmation of this phase's own edit.
- Gates 3, 5 and 13 (deployed-vs-source drift) are deferred by name to Phase 6.

---

### Phase 4: Rolling Dispatch in Move 2/3 [COMPLETED]

**Goal**: A returning dispatch's postflight runs and newly eligible work is re-admitted and
dispatched without waiting on in-flight siblings, with the contention manifest kept correct
across the mid-cycle re-dispatch, degrading to today's barrier when the harness does not support
backgrounded dispatch.

**Tasks**:
- [x] Write the full rolling-dispatch mechanics as a new section in
      `docs/architecture/orchestrate-state-machine.md`: the drain-loop state (per-task agent
      name/id recorded in `mt_state_file`), the re-admit step (a second
      `orchestrate-cycle-plan.sh` call over the remaining eligible set only), the union rule for
      the contention manifest, the interaction with the existing dispatch watchdog and
      `dispatch_seq` identity, and the degrade rule. This file is not eager-loaded, so it carries
      the prose cost. *(completed: "Rolling Dispatch in Move 2/3" section added, plus a new
      dispatch_agent_names field in the mt_state_file reference section)*
- [x] In `skills/skill-orchestrate/SKILL.md` Move 2, add `run_in_background: true` and a
      deterministic `name` (derived from task number and `dispatch_seq`) to each `dispatch[]`
      row's Agent call, recording the returned name/id into `mt_state_file`. Keep the one-message
      requirement: all of the cycle's calls still go out together. *(completed; the one-message
      requirement is unchanged -- only per-row call parameters and a trailing mt_state_file
      write were added)*
- [x] In Move 3, replace "**After ALL Agent calls from Move 2 complete**" with the drain-loop
      entry condition: on each completion notification, run that one row's postflight (the
      existing per-row body is already independent and needs no change), then re-derive
      eligibility and dispatch any newly eligible task before returning to wait. Add the explicit
      degrade sentence: if the Agent call resolved synchronously (the parameters were rejected or
      dropped), the drain loop reduces to today's barrier with no further action. *(completed;
      Scope Hypothesis confirmed by diff -- only the entry-condition paragraph changed, the
      per-row bash body itself is byte-identical)*
- [x] Keep the SKILL.md addition pointer-dense — point at the new
      `orchestrate-state-machine.md` section rather than restating it — then measure
      `wc -c skills/skill-orchestrate/SKILL.md`. If over the 29000 B ceiling, compact to the
      pointer floor first; if still over, record a reviewed, dated ceiling move in
      `context/config/orchestrator-context-budget.json`'s derivation ledger for this file, with
      the measured value rounded up to the next 500 B, and update that entry's `measured_bytes`
      and `measured_at`. *(completed: first measurement 30228 B; two compaction passes (removing
      a separate agent_name variable in favor of an inline expression, tightening the Move 3
      paragraph) brought it to 29359 B, still 359 B over; executed the declared ceiling move --
      29359 B rounded up to the next 500 B = 29500 B, with measured_bytes/measured_at updated)*
- [x] Add a `build_contended_manifest` union/rebuild path in
      `scripts/lib/territory-contention-lib.sh` for the mid-cycle case: a new entry point (or an
      explicit caller contract documented in that function's header) that takes the union of
      still-in-flight and newly-dispatched task numbers, and that **never** removes the manifest
      while two or more tasks are in flight. State in the header why passing only the
      newly-admitted subset is wrong (the `< 2` branch's `rm -f` would strip an uncommitted
      in-flight sibling's V5 protection). *(completed: deviation -- implemented as a documented
      caller contract (the plan's own named alternative) rather than a new entry point, since
      `build_contended_manifest`'s existing signature already accepts an arbitrary task-number
      list; the union itself is computed by the NEW CALLER, orchestrate-cycle-plan.sh's own
      `--in-flight-tasks` flag, before this function is ever reached)*
- [x] Extend `scripts/tests/test-orchestrate-cycle-plan.sh` with a fixture for the manifest union
      rebuild: three tasks dispatched, one completes, one newly admitted, and the resulting
      manifest still names every contended path across the surviving in-flight set plus the new
      task; plus the negative case asserting the manifest is not removed when two tasks remain in
      flight. *(completed: Group 49, Cases F/G/H -- the positive union fixture, the negative
      control demonstrating the hazard without the union, and a malformed-value usage-error case;
      656/656 total in the full suite, 0 regressions)*
- [x] Record the observed harness behavior for backgrounded `Agent` dispatch in a new
      `context/patterns/background-agent-dispatch.md` — a confirmed-infeasible result is recorded
      as explicitly as a confirmed-feasible one, so the next reader need not re-derive it. Add its
      `index-entries.json` entry and regenerate `line_count`. *(completed: recorded directly from
      this very dispatch's own Agent tool schema -- no run_in_background parameter at all, and an
      explicit "not available in this context" statement for name -- confirmed-infeasible from a
      subagent's own vantage point; the top-level session's own capability remains unconfirmed by
      design, as the plan's own Decision record anticipated)*

**Timing**: 2.5 hours

**Depends on**: 2, 3

**Verification Tier**: full

**Tier Justification**: `skills/skill-orchestrate/SKILL.md` and `orchestrate-state-machine.md` are the orchestration engine's own cross-cutting surfaces — every task-type dispatch path reads them, and the contention-library change is consumed by the commit-time V5 lease in every repository this system deploys into, a blast radius no module-or-dependents build covers.

**Scope Hypothesis**: Move 3's existing per-row postflight body is expected to need **no**
internal change — only its entry condition moves — because that body already derives everything
it needs from one `dispatch[]` row plus `mt_state_file`. Confirm at implementation time by diffing
the Move 3 code block and checking that the only changed lines are the loop's entry/wait
structure; if the body itself must change, record the deviation and its reason in place. Separately,
the SKILL.md byte figure asserted in Decisions above (28812 B against a 29000 B ceiling, carried
from this plan's own plan-time `verify-deploy.sh --only-gate 20` run at `3c4124e90`) must be
re-measured before the ceiling decision is made rather than trusted.

**Commit Mode**: per-substep

**Files to modify**:
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - new rolling-dispatch section carrying the full mechanics
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - Move 2 backgrounding fields, Move 3 drain-loop entry condition and degrade rule, pointer to the new section
- `agent-system/extensions/core/scripts/lib/territory-contention-lib.sh` - mid-cycle manifest union rebuild path and its header contract
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - manifest union rebuild fixture plus the no-removal negative case
- `agent-system/extensions/core/context/patterns/background-agent-dispatch.md` - NEW: the recorded harness-capability finding
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - updated `measured_bytes`/`measured_at`, and a dated ceiling-move derivation entry if the ceiling is crossed
- `agent-system/extensions/core/index-entries.json` - index entry for the new pattern file, plus regenerated `line_count` for it and for the two edited indexed files

**Verification**:
- **True-read mechanism (ii), declared**: `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` passes, including both new manifest fixtures — the source-store suite path, for the same `SRC_SCRIPTS_DIR` reason recorded in Decisions.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's seven declared paths passes — regression coverage over the deployed tree's unchanged suites, not confirmation of this phase's own edits.
- `bash .claude/scripts/verify-deploy.sh --only-gate 20 --skip-unchanged .` reports: `measure-eager-context.sh --check` PASS, `commands/orchestrate.md` within ceiling PASS, `skills/skill-orchestrate/SKILL.md` within ceiling PASS, and the eager-load-total check **baseline-unchanged at FAIL** (75398 B vs. recorded 72700 B at `3c4124e90`). A newly-failing per-file ceiling check is a real regression and must be resolved by the compaction-then-dated-ceiling-move sequence in the task list above; the eager-load-total check going from FAIL to FAIL is expected and is not a finding. **Re-measured at implementation time (Phase 1): this recorded baseline is stale.** A sibling task (781) moved `eager_load.baseline_bytes` to 75600 B before this dispatch began, and the live eager-load total (75545 B) is now within that moved baseline -- Gate 20 is actually FULLY GREEN (4/4 checks PASS) at this phase's own starting point, not 3/4 as recorded above. Re-confirmed again after this phase's own `skills/skill-orchestrate/SKILL.md` ceiling move (29359 B / 29500 B): all 4 checks still PASS.
- The complete gate set is **deferred to the orchestration close** (`context/contracts/batch-gate-stage.md`), not independently run in this dispatch.
- Gates 3, 5 and 13 (deployed-vs-source drift) are deferred by name to Phase 6.

---

### Phase 5: Document All Three Mechanisms [COMPLETED]

**Goal**: `context/patterns/batch-orchestration-guardrails.md` documents the shared-record class,
the auto-serialization edge, and rolling dispatch, each in the section its own kind of change
belongs to.

**Tasks**:
- [x] Add a Classification Table row for the shared-record class: ADVISORY, with the "Why" column
      stating that the overlap is on a path declared append-only-safe, that the harm of
      proceeding is addressed at commit time by the already-live V5 first-claim lease rather than
      skipped, and that the advisory renders loudly on every verdict — the same loud-but-never-blocking
      posture the `idle_overlap_advisory` and `dirty_scope_advisory` rows already carry. *(completed)*
- [x] Add a dedicated subsection for the shared-record class: what qualifies a path, why the list
      is hand-maintained and never inferred, the filter-before-compare rule and why a pair
      overlapping on both a shared-record and a real path still defers, and the loud-degradation
      posture on an absent or unparseable data file. *(completed: "Shared-Record Territory Class"
      section, plus a sibling "Rolling Dispatch (Move 2/3)" prose summary pointing at
      orchestrate-state-machine.md)*
- [x] Update the existing "Default move on an unordered overlap" and "Rendering an unordered
      territory overlap in a batch plan" guidance: the move those sections tell a human or roadmap
      author to make by hand is now mechanized at admission for the `in_batch` case. Say which
      half remains manual (`cross_batch`, and any ordering an author wants for reasons other than
      file overlap) rather than implying the whole prescription is retired. *(completed)*
- [x] Add a rolling-dispatch subsection: what the cycle barrier was, what the drain loop changes,
      the contention-manifest union rule, and the degrade-to-barrier behavior. Point at
      `orchestrate-state-machine.md`'s new section for the mechanics rather than restating them.
      *(completed)*
- [x] Regenerate `index-entries.json` `line_count` for the edited file via
      `bash .claude/scripts/generate-context-line-counts.sh --write`. *(completed: used the
      narrowed --only form per this batch's deferral directive; 0 mismatch confirmed globally)*

**Timing**: 1.5 hours

**Depends on**: 2, 3, 4

**Verification Tier**: prose

**Tier Justification**: every changed hunk lies inside markdown prose and table rows in a `context/**` guidance file with no executable or elaboration surface; `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md agent-system/extensions/core/index-entries.json` is the covering check, run together with the `prose` row's own diff read-through.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` - Classification Table row, shared-record subsection, updated unordered-overlap guidance, rolling-dispatch subsection
- `agent-system/extensions/core/index-entries.json` - regenerated `line_count` for the edited file

**Verification**:
- Diff read-through confirms every changed hunk lies inside prose or a table row.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's two declared paths passes.
- `bash agent-system/extensions/core/scripts/validate-context-index.sh` exits 0 (the edited file's `line_count` matches). Exit status is checked, never only a stdout diff.
- `bash agent-system/extensions/core/scripts/check-task-references.sh --quiet agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` exits 0 — no task-number references in a file outside `specs/**`. Separately, read the diff for record-versioning language ("v1" as a draft label, "no longer", "previously", "supersedes"): `rules/no-record-versioning-in-deliverables.md` has no mechanical enforcer today, so this one is a diff read-through, not a tool claim. Note that a schema-version token such as `orchestrate-batch-admit-v7` is a durable file-format axis and is explicitly permitted.
- Gates 3, 5 and 13 (deployed-vs-source drift) are deferred by name to Phase 6.

---

### Phase 6: Integrated Fixture Batch and Redeploy [COMPLETED]

**Goal**: The three mechanisms work together on one fixture batch, the deployed tree matches the
source store, and the drift gates deferred by every earlier phase are discharged.

**Tasks**:
- [x] Build the integrated fixture: three tasks in one batch where (i) two share only a declared
      shared-record path and both are admitted in the same cycle, (ii) a third has an unordered
      real-path overlap with one of them and is auto-edged, and (iii) completion order is
      simulated so the drain loop's re-admit runs before all dispatches have returned. Assert the
      resulting `defer_ledger`, `dependency_rationale`, and contention-manifest contents.
      *(completed: Group 50, 6 assertions; surfaced and corrected a one-line test
      misassumption -- a deferred, undispatched task contributes no row to the contention
      manifest at all, since build_contended_manifest only ever sees probed_dispatch_post_h1;
      its protection is the auto-added dependencies[] edge, not the manifest)*
- [x] Record explicitly, in the fixture's own comments and in this phase's completion notes, which
      half of DONE WHEN criterion 1 the fixture covers and which it cannot: a shell suite cannot
      exercise the harness's Agent tool, so the fixture covers the drain loop's shell-observable
      re-admit and manifest behavior, while "one finishes early starts its dependent before the
      others return" in the real harness requires one top-level `/orchestrate` run. Do not assert
      the uncovered half as verified. *(completed: recorded inline in Group 50's own header
      comment and restated here -- the harness-capability half is NOT confirmed by this or any
      shell fixture; see context/patterns/background-agent-dispatch.md for the full account)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree from the
      source store, then re-run the three drift gates every earlier phase deferred. *(completed:
      first attempt landed_verify_red -- Gate 18 (task-lookup adoption lint) caught a genuine
      hand-rolled full-record lookup in auto_serialization_edge(), introduced in Phase 3; fixed
      by routing through the canonical lookup_project() wrapper; second attempt
      landed_verify_clean, 42/42. Gates 3, 4, 5 and Gate 20 (4/4, fully green) all re-confirmed
      PASS directly against the deployed tree)*
- [x] Reconcile any remaining `index-entries.json` `line_count` drift the deploy surfaces.
      *(completed: 0 mismatch confirmed globally post-redeploy; no reconciliation needed)*

**Timing**: 1.5 hours

**Depends on**: 1, 2, 3, 4, 5

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - the integrated three-mechanism fixture
- `agent-system/extensions/core/index-entries.json` - any residual `line_count` reconciliation the deploy surfaces

**Verification**:
- The integrated fixture passes. This phase runs **at and after** the redeploy, so the deployed-tree forms are a true read here and are the correct ones to use: `bash .claude/scripts/tests/run-all.sh --only test-orchestrate-cycle-plan.sh,test-orchestrate-batch-admit.sh` passes. Running these through the deployed mirror after the redeploy is also what confirms the redeploy actually carried every earlier phase's edit — a pass here that the Phase 1-5 source-store runs already produced is the evidence that deployed and source now agree.
- `bash .claude/scripts/verify-touched.sh` over this phase's real declared paths (the test suite and `index-entries.json`) passes — this is this phase's own in-dispatch obligation under `/orchestrate`.
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,4,5 .` passes cleanly, discharging the three drift gates every earlier phase deferred to this phase. These three gates were measured **green** at the starting commit `3c4124e90`, so an absolute clean pass is the correct criterion here (not a baseline-relative one), and any failure is a real regression this task introduced.
- `bash .claude/scripts/verify-deploy.sh --only-gate 20 .` reports the three PASSing checks still PASS and the eager-load-total check baseline-unchanged at FAIL (75398 B vs. 72700 B at `3c4124e90`). **Corrected at implementation time**: this baseline citation is stale -- a sibling task moved `eager_load.baseline_bytes` to 75600 B before this dispatch began. Re-measured directly post-redeploy: Gate 20 reports all 4 checks PASS (eager-load total 75545 B within the 75600 B baseline; `commands/orchestrate.md` 23020 B within its 23500 B ceiling; `skills/skill-orchestrate/SKILL.md` 29359 B within its own Phase 4 moved ceiling of 29500 B) -- fully green, not 3-of-4.
- The **complete gate set is deferred to the orchestration close** (`context/contracts/batch-gate-stage.md`), discharged once per `/orchestrate` invocation at Move 4's batch gate stage — never independently re-run as this phase's own criterion. Under a standalone, non-orchestrated run with no Move 4 to defer to, run `bash .claude/scripts/verify-deploy.sh` directly instead.

---

## Testing & Validation

- [x] `test-orchestrate-batch-admit.sh`: five new shared-record cases pass, run from the **source-store** suite path pre-redeploy and re-confirmed through the deployed mirror in Phase 6. *(completed)*
- [x] `test-orchestrate-cycle-plan.sh`: five new auto-edge cases, two manifest-union cases, and the integrated three-mechanism fixture all pass, under the same source-store-then-deployed sequence. *(completed: 663/663 total)*
- [x] A two-task fixture sharing only a declared shared-record path is admitted in one cycle and both commits land through the V5 lease. *(completed: Group 50 (i); the shared path still appears in the commit-time contention manifest, confirming the V5 lease -- not the admission advisory -- is what actually serializes it)*
- [x] A pair sharing a shared-record path **and** a real path still defers on the real path. *(completed: test-orchestrate-batch-admit.sh SHARED-RECORD-PLUS-REAL-PATH)*
- [x] An unordered in-batch overlap is auto-edged with `dependency_rationale` kind `serialization` and drains on a later cycle with no manual edge. *(completed: Group 48 Case A, Group 50 (ii))*
- [x] A repeated collision cycle adds no second edge and leaves state byte-identical. *(completed: Group 48 Case B)*
- [x] `validate-state.sh --deep` reports no cycle and no Check 14 finding on every post-run fixture state file. *(completed)*
- [x] Gates 3, 4 and 5 pass cleanly after the Phase 6 redeploy. *(completed)*
- [x] Gate 20's three PASSing checks still PASS; its eager-load-total check is baseline-unchanged at FAIL. *(completed, corrected: this criterion's own FAIL premise was stale -- a sibling task moved eager_load.baseline_bytes before this dispatch began, so Gate 20 is fully GREEN (4/4 checks PASS) at this task's own starting point and remains fully GREEN after this phase's redeploy; re-confirmed directly, not assumed)*
- [x] The complete gate set is discharged once at the orchestration close, not per phase. *(completed: no phase in this task independently ran the full gate set)*

## Artifacts & Outputs

- `agent-system/extensions/core/context/reference/shared-record-paths.json` (new)
- `agent-system/extensions/core/context/patterns/background-agent-dispatch.md` (new)
- Edits to `orchestrate-batch-admit.sh`, `orchestrate-cycle-plan.sh`, `lib/file-scope-overlap.sh`, `lib/territory-contention-lib.sh`, `skills/skill-orchestrate/SKILL.md`
- Edits to `docs/architecture/orchestrate-state-machine.md`, `docs/architecture/batch-admit-schema.md`, `context/patterns/batch-orchestration-guardrails.md`
- Edits to `context/config/orchestrator-context-budget.json`, `index-entries.json`
- New cases in `scripts/tests/test-orchestrate-batch-admit.sh` and `scripts/tests/test-orchestrate-cycle-plan.sh`
- A regenerated deployed `.claude/**` tree (Phase 6)

## Rollback/Contingency

The three mechanisms are independent and revert independently. Each is additive and has a defined
inert state, so a partial revert leaves a working system:

- **(b)** reverts by deleting `context/reference/shared-record-paths.json`. The admission loader's
  own loud-degradation-on-absence path then restores pre-change behavior with a WARNING, with no
  code revert needed.
- **(c)** reverts by removing the auto-edge call at the `file_scope_collision)` case arm. Edges
  already written persist and are harmless — they are visible as
  `dependency_rationale` kind `serialization` and an operator can remove them with an ordinary
  state edit.
- **(a)** reverts by restoring Move 3's "After ALL Agent calls from Move 2 complete" entry
  condition and dropping the Move 2 backgrounding fields. The manifest union path is additive and
  may be left in place.

If a genuine rollback of uncommitted work is needed, follow
`context/contracts/recovery.md`'s rollback rung for the exact `git-snapshot.sh` invocation shape,
including its out-of-scope override flag for the deliberate whole-tree case. Do **not** emit a
bare reverting `git-snapshot.sh` as a routine start-of-phase precaution; use `--no-revert` for an
ordinary defensive checkpoint before the Phase 4 or Phase 6 edits.

A failed redeploy in Phase 6 is recovered by fixing forward (correct the source store and re-run
`deploy-headless.sh`), never by discarding uncommitted source-store edits to reach a green tree.
