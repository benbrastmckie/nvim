# Implementation Plan: Task #800

- **Task**: 800 - solver_offload_disposal_guard
- **Status**: [IMPLEMENTING]
- **Effort**: 5.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/800_solver_offload_disposal_guard/reports/01_disposal-guard-general-research.md
- **Artifacts**: plans/01_disposal-authority-guard.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Make the label-scoped owned-resource listing the *authority* for solver-offload teardown on every
exit path, rather than a fallback consulted only when a cached resource identifier happens to be
empty. One shared library function replaces three independently-maintained copies of the
"query by label, destroy everything found" operation (`do_destroy` in `solver-offload-run.sh`,
`cleanup_on_exit` in `solver-offload-snapshot.sh`, `reap_one_run` in `solver-offload-reap.sh`),
and a new regression suite fails if a future edit reintroduces the identifier-only decision.
Done when no exit path can conclude "there is nothing to destroy" from an empty or unparsed
identifier, a discovered-but-unrecorded resource is reported loudly before being destroyed, and
the tests pinning both properties pass. No cloud infrastructure is provisioned: every new and
extended test runs against stub adapters.

**Starting commit**: `a96614744113ae3b38b493d1706ab7240cf2b8d7` (branch `master`). Every baseline
figure below was measured at plan time against this commit.

**Source-store boundary**: this is a `meta` task whose edit target is the `solver` extension's
source store, `agent-system/extensions/solver/` (`.claude-extensions.json`'s
`.extensions.solver.source_dir`, confirmed at plan time). No phase edits the deployed
`.claude/**` mirror directly; Phase 6 regenerates it.

**Concurrency**: sibling task 802 is dispatched in this same `/orchestrate` cycle on this same
working tree with no declared `file_scope`. Before editing or committing any file, re-read it
immediately beforehand; stage only this task's own paths by explicit file list; never run
`git-snapshot.sh` in its reverting default mode. The working tree already carries foreign
modifications at plan time (`.claude-extensions.json`, `docs/MAPPINGS.md`,
`lua/neotex/plugins/editor/which-key.lua`, and `specs/**` state files) — those are not this
task's and must never be staged by it.

### Research Integration

The research report confirmed by code reading that both specific bugs the task description
narrates are **already fixed** (separated stdout/stderr capture in `provider_create`; the
empty-identifier branch actually destroying what `provider_list_owned` returns, pinned by case 7
of `test-solver-offload-run-dryrun.sh`). It located the one remaining gap precisely: in both
`do_destroy` and `cleanup_on_exit`, `provider_list_owned` is called **only** inside the
`[ -z "$SERVER_ID" ]` branch, so the common path — a known identifier — destroys that one
resource and never queries the label at all. It also identified `reap_one_run` as the
already-proven template (it never branches on a cached identifier) and the three near-duplicate
copies as the structural defect surface to collapse. This plan adopts recommendations 1, 2, 3 and
5 as written, and adopts recommendation 4's *intent* with a different matching rule — see
`## Decisions`.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and `roadmap_flag` was not set; no roadmap
consultation applies.

## Goals & Non-Goals

**Goals**:
- No solver-offload exit path may conclude "nothing was created, nothing to destroy" from an
  empty or unparseable resource identifier.
- The label-scoped `provider_list_owned` query becomes the teardown authority on every exit
  path, consulted unconditionally — not a branch reachable only on identifier failure.
- One shared implementation of that authority, called identically by all three disposal call
  sites, so a future fix to one cannot silently fail to reach the other two.
- A resource found under the run's label that the run record never anticipated is reported
  loudly and recorded durably *before* being destroyed, distinctly from the already-understood
  empty-identifier recovery case.
- A test fails if a future edit reintroduces the identifier-only decision at any of the three
  call sites — both behaviorally (the authority is queried on the known-identifier path) and
  structurally (no call site re-gates the query on identifier emptiness).

**Non-Goals**:
- Re-fixing the merged-stdout/stderr parse bug or the destroy-the-fallback-result bug. Both are
  already fixed and already pinned by passing tests; re-touching them is out of scope.
- Adding a `--dry-run` mode to `solver-offload-snapshot.sh`. Its `--create` path performs real
  `scp`/`ssh` immediately after `provider_create`, so an end-to-end dry-run harness for it would
  be a transport change, not a disposal guard — see `## Decisions` for how `cleanup_on_exit` is
  covered instead.
- Retiring `solver-offload-reap.sh` as a separate script, or wiring it to run automatically. See
  `## Decisions` for the reaper-at-exit ruling.
- Provisioning any cloud infrastructure, or any live provider API call. Every test runs against
  a stub adapter.
- Changing the provider contract's function set or any adapter's behavior.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Making the owned-listing the *sole* authority breaks the existing `provision-unreachable` case, whose stub `provider_list_owned` reports nothing for a normally-created server | H | H (confirmed by reading the stub at plan time) | The shared function destroys the **union** of the known identifier and everything the label query returns, de-duplicated — the identifier informs the destroy, never decides it alone. Phase 2 additionally raises the stub's fidelity so a created server *is* reported by `provider_list_owned`. |
| Collapsing three implementations changes exit codes or message text that existing suites assert verbatim (`destroy recovered-id-999 server`, `[DESTROYED]`, `no open run records found`, the reaper's non-zero partial-failure exit) | M | M | Preserve the existing message vocabulary inside the shared function; rewire one call site per phase and run that call site's own suite in the same phase, never after. All four solver suites are green at the starting commit (measured), so any regression is attributable. |
| One extra provider round-trip on every successful run's exit path | L | H (by design) | The reaper already pays exactly this cost per run it processes, and the transport already tolerates comparable per-step latency in `provider_wait_ready`. Accepted deliberately. |
| Leak classification mis-fires on a resumed run, reporting an anticipated resource as a leak | M | M | Classify by one-to-one consumption of the run record's own `resources[]` entries, including `id_known: false` intent entries, rather than by exact identifier alone — see `## Decisions`. A resume-plus-extra-resource case is pinned in Phase 2. |
| A leak that is successfully destroyed flips a previously-zero exit status and breaks the clean dry-run ordering case | M | M | A destroyed leak is reported loudly and recorded durably but does **not** by itself change the exit status; only an *undestroyed* resource does, which is the existing behavior. |
| New script files on disk undeclared in `manifest.json` make doc-lint's Rule Q fail, including after a mid-task abort | M | M | The `manifest.json` `provides.scripts` declaration lands in the **same phase** that creates the files (Phase 1), not deferred to the redeploy phase. |
| A sibling task's concurrent edits are swept into this task's commits | H | M | Explicit-file-list staging only; re-read before edit; never `git add -A`/`.`/directory/glob. |

## Decisions

Four design questions the task description explicitly asks to be settled as part of the work,
plus one that fell out of reading the existing stub.

**1. Union semantics, not sole-authority semantics.** The authority function destroys the union
of (a) the caller's known identifier, when non-empty, and (b) every id/type pair
`provider_list_owned` returns for the run's label, de-duplicated so a resource appearing in both
is destroyed once. A "listing is the *only* input" reading would be strictly worse: a provider
whose listing lags its own create call (and the existing stub, which models exactly that) would
then destroy *nothing* on a path that today correctly destroys one resource. The guard this task
asks for is "an empty identifier may never *conclude* there is nothing to destroy", which union
semantics satisfy without discarding information the caller already holds.

**2. The reaper's logic runs unconditionally at exit; the reaper script stays.** Adopting the
shared function at every exit path makes each in-process exit a single-run invocation of the
reaper's own authority logic, so there is no longer a weaker exit-time check beside a stronger
manual one. `solver-offload-reap.sh` keeps its distinct role as the **out-of-process** recovery
path for a kill that prevents any `EXIT` trap from firing at all — its documented reason to
exist, per the DESTROY GUARANTEE header in `solver-offload-run.sh`. It is not wired to run
automatically from any other script.

**3. A discovered leak is reported loudly, and recorded before it is destroyed.** This adopts
research recommendation 4's intent but **replaces its matching rule**. The report proposed
matching on resource *type* rather than identifier, to keep a resumed run's known resource from
being misreported; but type-matching would classify a duplicate *server* as anticipated, and a
duplicate server from a retried create is precisely the motivating case. The rule adopted
instead consumes the run record's own `resources[]` entries one-to-one:
- a returned resource whose id matches an `id_known: true` entry is **anticipated** — ordinary
  teardown, existing `[DESTROYED] ...` wording;
- a returned resource with no id match, where an unconsumed `id_known: false` **intent** entry of
  the same type remains, is the **anticipated empty-identifier recovery** — existing
  `[DESTROYED] ... (recovered via label query, run ...)` wording;
- a returned resource with no id match and no unconsumed intent entry of its type is a **genuine
  leak** — a loud, distinct `[LEAK DETECTED]` line on stderr naming the id and type and stating
  explicitly that this resource was not recorded by this run.
  Every kind is destroyed regardless of classification; only the reporting differs. Silently
  reaping a genuine leak would reproduce the original incident's outcome one step removed. The
  discovered resource is appended to the run record via the existing
  `runstate_record_resource` API *before* the destroy attempt, so a crash between report and
  destroy still leaves a durable trace for the out-of-process reaper.

**4. A destroyed leak does not change the exit status.** The resource is gone and the run's own
work may have succeeded; the loud report plus the durable record carry the signal. An
*undestroyed* resource still yields a non-zero status, unchanged from today.

**5. No new dry-run harness for `solver-offload-snapshot.sh`.** The research report left this
open for planning to settle. Settled: no. `--create` performs real `scp`/`ssh` immediately after
`provider_create`, so an end-to-end harness would require adding a dry-run transport mode — a
scope widening, not a disposal guard. `cleanup_on_exit` is covered instead by two checks that
together pin the property: the shared function's own unit suite (Phase 1), which exercises the
authority logic directly, and the structural lint (Phase 4), which asserts `cleanup_on_exit`
delegates to it unconditionally with no identifier-gated query of its own.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4, 5 | 2, 3 |
| 4 | 6 | 4, 5 |

Phases within the same wave can execute in parallel.

### Phase 1: Shared Disposal-Authority Library and Its Unit Suite [COMPLETED]

**Goal**: One library function that is the single implementation of "query the label, destroy
everything found, classify what was not anticipated", with its own stub-driven unit suite and its
manifest declaration, before any call site is rewired to it.

**Tasks**:
- [x] Create `agent-system/extensions/solver/scripts/lib/solver-offload-dispose-lib.sh` exposing
      one public function, `dispose_owned_by_label`, taking the run id, the run label, the
      caller's known identifier (possibly empty), and the reap-hint command string the existing
      `[ERROR]` messages interpolate. Its contract:
      queries `provider_list_owned "$label"` unconditionally; destroys the de-duplicated union of
      the known identifier and every returned id/type pair; classifies each returned resource per
      `## Decisions` item 3; preserves the existing message vocabulary verbatim
      (`[DESTROYED] <type> <id> (run <run_id>)`,
      `[DESTROYED] <type> <id> (recovered via label query, run <run_id>)`,
      `[ERROR] failed to destroy ... -- finish with: bash <reap hint>`) and adds
      `[LEAK DETECTED] ...` on stderr for the unanticipated case; honours a dry-run mode so the
      reaper's `--dry-run` reporting survives the rewiring; returns 0 when everything targeted is
      gone and non-zero when anything was left undestroyed. *(completed)*
- [x] Observe the library discipline the sibling libs already follow: sourced only, never
      executed; sets no shell options; never calls `exit`; internal names prefixed and local.
      *(completed)*
- [x] Add a read-only accessor to
      `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` that returns a
      run record's `resources[]` entries as id/type/id_known triples, so the dispose library
      never reaches into `run.json`'s layout itself. *(completed: added `runstate_get_resources`)*
- [x] Create `agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh`
      covering, against a stub adapter: empty identifier plus one labeled resource (destroyed,
      recovery wording); non-empty identifier plus one *additional* labeled resource (both
      destroyed, each exactly once); non-empty identifier that also appears in the listing
      (destroyed exactly once, not twice); a returned resource with no matching record entry
      (`[LEAK DETECTED]` emitted, resource still destroyed, exit status unchanged); a destroy
      failure (non-zero return, reap hint named); dry-run mode (nothing destroyed, everything
      reported). *(completed: 7 cases, all green)*
- [x] Extend `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` with
      direct coverage of the new accessor, including a record carrying both an `id_known: false`
      intent entry and an `id_known: true` entry. *(completed)*
- [x] Add both new files to `agent-system/extensions/solver/manifest.json`'s `provides.scripts`
      array, in its existing sorted order. *(completed)*
- [x] Commit each verified-green sub-step as it lands, staging by explicit file list only.
      *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts (a) that `provides.scripts` needs exactly two new
entries, and (b) that the runstate library has no existing accessor exposing `resources[]`.
Confirm both at HEAD before editing: `jq -r '.provides.scripts[]'` on the manifest, and
`grep -n '^runstate_' agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh`
(plan-time reading found `runstate_get_label` and `runstate_get_field` but no resource-list
accessor). If an adequate accessor already exists, reuse it and drop that task rather than adding
a near-duplicate.

**Tier Justification**: the `manifest.json` `provides.scripts` edit is a change to the extension
deploy-wiring declaration — the cross-cutting surface the whole manifest/deploy-parity,
script-inventory and doc-lint-equivalence machinery reads tree-wide (the selector returns 47
suites for that one path, measured at plan time), which no module-local tier covers.

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-dispose-lib.sh` - new: the single disposal-authority implementation
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` - add the `resources[]` accessor
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh` - new: unit suite for the authority function
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` - extend for the new accessor
- `agent-system/extensions/solver/manifest.json` - declare the two new files in `provides.scripts`

**Verification**:
- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh` exits 0 with
  every new case passing (direct source-store run: these edits are not yet deployed, so a
  deployed-tree runner would not read them).
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-runstate.sh,test-solver-offload-dispose.sh`
  reports 0 failed. Absolute phrasing is correct here: `test-solver-offload-runstate.sh` was
  measured green at the starting commit.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  above; the complete gate set is deferred to the orchestration close. Doc-lint (gate 3),
  manifest-parity (gate 5) and whole-tree orphan detection (gate 13) are **deferred by name to
  Phase 6**: each structurally compares the deployed tree against the source store, and this
  phase deliberately leaves the two new files undeployed. Asserting a clean pass on any of the
  three before Phase 6 runs would be false.

---

### Phase 2: Rewire `do_destroy` in `solver-offload-run.sh` [COMPLETED]

**Goal**: The run script's `EXIT`-trap disposal path queries the label unconditionally, via the
shared function, and a regression case pins the known-identifier path against reverting to an
identifier-only decision.

**Tasks**:
- [x] Re-read `agent-system/extensions/solver/scripts/solver-offload-run.sh` at HEAD (sibling
      task in flight), then source the new dispose library alongside the existing library sources.
      *(completed)*
- [x] Replace `do_destroy`'s two-branch body with one unconditional call to
      `dispose_owned_by_label`, passing `RUN_ID`, `RUN_LABEL`, `SERVER_ID` (empty or not), and the
      reap-hint string. Keep intact: the `DESTROY_ALREADY_RAN` re-entry guard, the
      already-closed-record short circuit, the `runstate_mark`/`runstate_close` bookkeeping on
      success, and the `STILL_RUNNING_MSG` assignment plus non-zero return when anything is left
      undestroyed. *(completed)*
- [x] Raise the stub adapter's fidelity in
      `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh`: on a
      normal successful create, record the created id into `STUB_OWNED_FILE` so
      `provider_list_owned` reports it, as a real provider would. Confirm cases 1, 5, 5b and 6
      stay green under the improved stub. *(completed: cases 1,5,5b,6 all still green)*
- [x] Add the regression case the task asks for: `provider_create` returns a valid, non-empty id
      **and** the stub listing reports a *second* resource under the same label. Assert both are
      destroyed, each exactly once, and that the second is reported as `[LEAK DETECTED]`. This
      case fails on the pre-Phase-2 code (where the non-empty branch never queries the label) and
      must fail again if that branch is ever restored. *(completed: case 8; confirmed to fail
      against a scratch copy of the pre-Phase-2 body -- extra resource left with 0 destroys)*
- [x] Add a resume-plus-extra-resource case: a pre-seeded run record carrying an `id_known: true`
      resource, resumed, with the listing reporting that resource *plus* one more — assert the
      recorded one is not misreported as a leak and the extra one is. *(completed: case 9)*
- [x] Commit each verified-green sub-step as it lands. *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts the rewiring touches only `do_destroy` and the script's
library-sourcing block, leaving the other seven steps untouched. Confirm by reviewing the phase's
own diff before committing: any hunk outside `do_destroy`, the `source` lines, and the test file
is out of scope for this phase.

**Tier Justification**: the edit is confined to one script plus its own suite, and the selector
over this phase's whole `Files to modify` set returns exactly
`test-solver-offload-candidate-check.sh` and `test-solver-offload-run-dryrun.sh` — both run
directly by the command in this phase's verification criteria.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - `do_destroy` delegates unconditionally to the shared function
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - stub fidelity plus two new regression cases

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-run-dryrun.sh,test-solver-offload-candidate-check.sh`
  reports 0 failed, with the two new cases present in the output. Absolute phrasing is correct:
  both suites were measured green at the starting commit.
- The new known-identifier-plus-extra-resource case is confirmed to fail against the
  pre-Phase-2 body (check out the prior revision of the script into a scratch copy, or
  temporarily restore the identifier gate, run the case, observe the failure, restore) — a test
  that cannot fail pins nothing.
- Gates 3, 5 and 13 deferred by name to Phase 6, for the reason stated in Phase 1.

---

### Phase 3: Rewire `cleanup_on_exit` and `reap_one_run` [COMPLETED]

**Goal**: The remaining two disposal call sites delegate to the same shared function, leaving one
implementation of the authority in the extension.

**Tasks**:
- [x] Re-read both scripts at HEAD, then source the dispose library in
      `agent-system/extensions/solver/scripts/solver-offload-snapshot.sh` and
      `agent-system/extensions/solver/scripts/solver-offload-reap.sh`. *(completed)*
- [x] Replace `cleanup_on_exit`'s two-branch body (inside the `create)` case) with one
      unconditional `dispose_owned_by_label` call, keeping the trailing `runstate_close` exactly
      as it is today. *(completed)*
- [x] Replace `reap_one_run`'s per-resource destroy loop with the same call, keeping intact: the
      missing-label warning and `UNDESTROYED` increment, the `=== run '<id>' (label: <label>) ===`
      banner, the "nothing found carrying this run's label" message, `--dry-run` reporting, the
      post-destroy re-query before closing the record, the `PROVIDER_ERROR`/`UNDESTROYED`
      accounting, and the unfiltered `provider_list_all` visibility report that must never feed a
      destroy decision. *(completed)*
- [x] Adjust `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` only
      where a message string it asserts on genuinely moved; prefer preserving the script's output
      over editing the assertion. *(completed: no assertion needed editing -- only the dispose-lib
      copy into the scratch STUB_SCRIPTS_DIR was added, per this file's own Scope Hypothesis)*
- [x] Commit each verified-green sub-step as it lands. *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts the reaper's existing assertions survive the rewiring
without edits, because plan-time reading found them keyed on the stub destroy log, the exit
status, and the `no open run records found` / `foreign-sf1-measure` strings rather than on the
per-resource `[DESTROYED] id=... name=... type=...` wording. Confirm by running the suite before
touching it; if an assertion does move, record which and why in the commit message.

**Tier Justification**: the edit is confined to two scripts and their shared suite; the selector
over this phase's whole `Files to modify` set returns `test-solver-offload-runstate.sh` alongside
the `__FULL_SWEEP__` sentinel (contributed by `solver-offload-snapshot.sh`, which no suite maps),
so the honest covering claim is that one real suite, run directly below, plus Phase 4's structural
lint for the snapshot path the sentinel reflects.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-snapshot.sh` - `cleanup_on_exit` delegates unconditionally to the shared function
- `agent-system/extensions/solver/scripts/solver-offload-reap.sh` - `reap_one_run` delegates to the same function
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` - adjust only assertions whose subject genuinely moved

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-runstate.sh,test-solver-offload-provider-seam.sh`
  reports 0 failed, including the reaper label-scoping, idempotence, partial-failure and
  one-record-error-does-not-abort-others cases. Absolute phrasing is correct: both suites were
  measured green at the starting commit.
- `bash -n` on both rewired scripts exits 0, and the provider-name leak lint in
  `test-solver-offload-provider-seam.sh` still passes (the dispose library must name no provider).
- Gates 3, 5 and 13 deferred by name to Phase 6, for the reason stated in Phase 1.

---

### Phase 4: Structural Anti-Regression Lint Across All Three Call Sites [COMPLETED]

**Goal**: A check that fails if any future edit reintroduces the identifier-only decision at any
disposal call site — the property the task asks to be pinned, asserted structurally rather than
only through one call site's behavior.

**Tasks**:
- [x] Add to `agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh` a
      structural lint over the three disposal call sites asserting, for each: the shared function
      is called; `provider_list_owned` is **not** called directly by that script's disposal path
      (the library owns the query); and no identifier-emptiness test gates a label query inside
      it. *(completed: S1/S2/S3 assertions, 7 checks total)*
- [x] Make each assertion name the file and the function it checks, and state in a comment what
      failure it exists to catch, so a future reader does not weaken it to make an unrelated
      refactor pass. Follow the shape the provider-name leak lint in
      `test-solver-offload-provider-seam.sh` already uses for a structural assertion in this
      extension. *(completed)*
- [x] Verify the lint actually fails against a reintroduced gate: temporarily restore the
      `[ -z "$SERVER_ID" ]` branch in a scratch copy, confirm the lint reports it, restore.
      *(completed: verified in a scratch copy outside the repo tree; both S2 and S3 correctly
      flagged the reintroduced gate)*
- [x] Commit once the lint is green on the real tree and confirmed red on the scratch copy.
      *(completed)*

**Timing**: 45 minutes

**Depends on**: 2, 3

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts there are exactly three disposal call sites
(`do_destroy`, `cleanup_on_exit`, `reap_one_run`). Confirm at HEAD with
`grep -rn 'provider_list_owned' agent-system/extensions/solver/scripts` before writing the lint;
if a fourth call site exists by then, the lint covers it too rather than being written against a
stale count of three.

**Tier Justification**: the edit is one test file, and the covering check is that file's own
direct run below; the plan-time selector returns `__FULL_SWEEP__` for this path only because the
file does not yet exist at the starting commit — it maps to itself once Phase 1 creates it, so
re-measure at HEAD before relying on the sentinel reading.

**Files to modify**:
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh` - add the structural anti-regression lint

**Verification**:
- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh` exits 0 with
  the structural cases present in the output.
- The lint was observed to FAIL against a scratch copy carrying a restored identifier gate, and
  the output names the offending file and function.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim`
  exits 0. Absolute phrasing is correct: gate 4 was measured PASS at the starting commit. Gate 3
  is deliberately not named here — it is deferred to Phase 6 with gates 5 and 13.

---

### Phase 5: Correct the Disposal Documentation and Its Registration Descriptions [COMPLETED]

**Goal**: The prose that describes disposal states the unconditional-authority behavior and the
single shared implementation, and every description that registers that note is reviewed against
its new content.

**Tasks**:
- [x] Rewrite the "Disposal" paragraph of
      `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`. Its current
      wording describes the empty-identifier fallback as the whole picture ("still found and
      destroyed via the label-scoped `provider_list_owned` query -- never merely consulted and
      left running"), which stops being the complete account once the query runs unconditionally.
      State: the label-scoped query is the authority on every exit path; the union-with-the-known-
      identifier rule; the one shared implementation behind all three call sites; the loud
      `[LEAK DETECTED]` report for an unrecorded resource; and the reaper script's remaining
      out-of-process role. This is a hand edit — the file is prose, not a generated surface.
      *(completed)*
- [x] Reach and record a conclusion on each of this note's three registration descriptions,
      having read each against the rewritten content rather than assuming stability: the
      `agent-system/extensions/solver/README.md` table row for
      `context/project/solver/domain/cloud-offload.md`, the one-line entry in
      `agent-system/extensions/solver/context/project/solver/README.md`, and the `summary` field
      of the matching entry in `agent-system/extensions/solver/index-entries.json`. All three
      currently enumerate the transport's components ("provider adapter seam, two-sided
      root-package guard, ... resumable run script, warm image, the cost model ..."), so the
      question to answer is whether the disposal authority is now a component the enumeration
      must name. Update each where the answer is yes; where it is no, say so explicitly in the
      commit message. *(completed: answer is NO for all three -- disposal/teardown was never
      named as its own enumerated component even before this change (it lived implicitly inside
      "resumable run script"), and this task changes WHO has authority over an existing teardown
      decision, not whether the transport disposes of resources at all; none of the three needed
      editing -- recorded in the closing commit message)*
- [x] Reconcile the derived `line_count` for the edited note:
      `bash .claude/scripts/generate-context-line-counts.sh --write`, then confirm the entry's
      `line_count` matches the file's actual length. This script writes to the source store and
      needs only the already-deployed `scripts/` tree, so it runs correctly before Phase 6's
      redeploy; it is not one of this task's own edited scripts, so no stale-logic read applies.
      *(completed: 187 -> 200)*
- [x] Reference no task numbers in any of these files — they are deliverables outside `specs/**`.
      Cite durable anchors (filenames, function names, section headings) instead. *(completed:
      confirmed via check-task-references.sh --quiet, 0 occurrences)*
- [x] Commit each verified-green sub-step as it lands. *(completed)*

**Timing**: 45 minutes

**Depends on**: 2, 3

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts the note's registration descriptions are exactly three
(extension README row, context README line, `index-entries.json` summary) and that its
`line_count` is 187 at the starting commit, matching the file's actual 187 lines. Confirm both at
HEAD: `grep -rn 'cloud-offload' agent-system/extensions/solver/README.md
agent-system/extensions/solver/context/project/solver/README.md` and
`jq -r '.[] | select(.path|test("cloud-offload")) | .line_count'
agent-system/extensions/solver/index-entries.json` against `wc -l` on the note itself.

**Tier Justification**: the two README files plus the index-entry registration metadata are the
extension-registration surface the README-table lint, the index-schema and line-count machinery,
and the deliverable-content lints all read tree-wide rather than per-file (the selector returns 21
suites for the README paths alone, measured at plan time) — no module-local tier covers it.

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - rewrite the Disposal paragraph
- `agent-system/extensions/solver/index-entries.json` - registration `summary` review; `line_count` reconciliation for the edited note
- `agent-system/extensions/solver/README.md` - registration-row review for the edited note
- `agent-system/extensions/solver/context/project/solver/README.md` - registration-line review for the edited note

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-lint-extension-readme-table.sh,test-check-task-references.sh,test-check-record-versioning.sh`
  reports 0 failed.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim`
  exits 0 — no task-number reference leaked into a deliverable. Absolute phrasing is correct:
  gate 4 was measured PASS at the starting commit.
- The rewritten paragraph contains no claim about disposal that the Phase 1-4 code does not
  actually implement, confirmed by reading the two side by side.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped checks above; the
  complete gate set is deferred to the orchestration close. Gates 3, 5 and 13 are deferred by
  name to Phase 6 — including the `line_count`/`summary` drift this phase's own edits introduce
  in the *deployed* mirror, which only a redeploy can clear.

---

### Phase 6: Redeploy and Close [COMPLETED]

**Goal**: The deployed `.claude/**` tree matches the edited source store, and every gate this
plan deferred is discharged.

**Tasks**:
- [x] Re-read the working tree state and confirm no foreign uncommitted modification is about to
      be swept in; stop and report if one is found that `git log` does not attribute to this task.
      *(completed: only sibling task 802's own in-flight `.opencode/extensions/z3/**` deletions
      and `.claude-extensions.json` edit were present, correctly left untouched; also found and
      landed one of this task's own orphaned edits -- a Phase 3 header-comment fix to
      `solver-offload-dispose-lib.sh` that had never been staged into that phase's commit -- via
      a scoped follow-up commit before proceeding)*
- [x] Regenerate the deployed tree: `bash .claude/scripts/deploy-headless.sh`. Confirm the two new
      files arrive at `.claude/scripts/lib/solver-offload-dispose-lib.sh` and
      `.claude/scripts/tests/test-solver-offload-dispose.sh` — their absence after a deploy means
      the Phase 1 manifest declaration did not take. *(completed: both files present post-deploy;
      first deploy attempt caught a genuine shellcheck SC2034 finding -- STILL_RUNNING_MSG
      assigned but never read after Phase 2's rewiring -- fixed by restoring a one-line echo of
      it on the disposal-failure path, then redeployed clean)*
- [x] Run the suites again from the **deployed** tree, so the property is confirmed in the tree
      that actually executes, not only in the source store. *(completed: run-all.sh --only
      test-solver-offload-dispose.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh,test-solver-offload-candidate-check.sh,test-solver-offload-provider-seam.sh
      against "Mode: deployed" -- 5/5 passed)*
- [x] Discharge the deferred gates: doc-lint (3), manifest-parity (5) and whole-tree orphan
      detection (13), each of which compares the deployed tree against the source store and was
      deliberately left red by Phases 1-5. *(completed: verify-deploy.sh --only-gate 3,5,13 ->
      PASS, 4 check(s), 0 failures)*

**Timing**: 30 minutes

**Depends on**: 4, 5

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration of the deployed `.claude/**` tree

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 /home/benjamin/.config/nvim` exits 0,
  read per gate. Absolute phrasing is correct: gates 3 and 4 were measured PASS at the starting
  commit, so a failure here is this task's own and not inherited.
- `bash .claude/scripts/tests/run-all.sh --only test-solver-offload-dispose.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh,test-solver-offload-candidate-check.sh,test-solver-offload-provider-seam.sh`
  reports 0 failed, run against the deployed tree.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  (`bash .claude/scripts/verify-touched.sh` over this task's own committed paths) plus the three
  deferred gates above; the complete gate set is deferred to the orchestration close
  (`context/contracts/batch-gate-stage.md`), never run independently here. On a standalone,
  non-orchestrated run with no such close, `bash .claude/scripts/verify-deploy.sh` runs in full
  instead.

---

## Testing & Validation

- [x] `test-solver-offload-dispose.sh` passes: every authority-logic case, every classification
      case, and the structural lint across all three call sites. *(completed: 15/15)*
- [x] `test-solver-offload-run-dryrun.sh` passes, including the pre-existing cases 1-7 and the two
      new known-identifier-plus-extra-resource cases. *(completed: 20/20)*
- [x] `test-solver-offload-runstate.sh` passes, including every reaper case and the new
      `resources[]` accessor coverage. *(completed: 16/16)*
- [x] `test-solver-offload-candidate-check.sh` and `test-solver-offload-provider-seam.sh` pass —
      in particular the provider-name leak lint, which the new library must not trip. *(completed)*
- [x] The two new regression cases and the structural lint were each observed to FAIL against a
      scratch copy carrying the identifier-only decision, not merely to pass against the fixed
      tree. *(completed: verified independently for both -- case 8's known-identifier-plus-extra
      resource against a scratch solver-offload-run.sh, and the S2/S3 structural lint checks
      against the same scratch copy)*
- [x] Gates 3, 4, 5 and 13 pass after the redeploy. *(completed)*
- [x] No live provider call and no cloud resource was created at any point: every suite ran against
      a stub adapter, confirmed by the absence of any real provider invocation in the suite output.
      *(completed: every suite's own provider adapter is a hand-written bash stub defined inline
      or in a scratch lib/ directory; no suite sources solver-offload-provider-hetzner.sh, no
      `hcloud` binary was invoked anywhere in this task's work)*

## Artifacts & Outputs

- `agent-system/extensions/solver/scripts/lib/solver-offload-dispose-lib.sh` (new)
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh` (new)
- Modified: `solver-offload-run.sh`, `solver-offload-snapshot.sh`, `solver-offload-reap.sh`,
  `lib/solver-offload-runstate-lib.sh`, `tests/test-solver-offload-run-dryrun.sh`,
  `tests/test-solver-offload-runstate.sh`, `manifest.json`,
  `context/project/solver/domain/cloud-offload.md`, `index-entries.json`, `README.md`,
  `context/project/solver/README.md` — all under `agent-system/extensions/solver/`
- Regenerated: the deployed `.claude/**` tree (Phase 6)
- `specs/800_solver_offload_disposal_guard/summaries/01_*-summary.md` at completion

## Rollback/Contingency

Every phase commits in small, verified-green sub-steps, so reverting is a matter of dropping the
offending commits rather than unwinding a working tree. If a phase must be abandoned mid-edit and
the working tree has to be taken back to a known state, take a durable checkpoint first with
`bash .claude/scripts/git-snapshot.sh 800 --no-revert` — a non-reverting checkpoint, safe under
the sibling concurrency this cycle carries. Only a genuine rollback uses the reverting default
form, per `context/contracts/recovery.md`'s rollback rung, and under concurrency it must never be
run without first confirming no sibling's uncommitted work would be discarded.

The riskiest single change is the rewiring of `reap_one_run`, because the reaper is the
out-of-process last resort: if its suite cannot be made green, revert Phase 3's reaper hunk alone
and leave `reap_one_run` on its existing implementation. The task's own guard is still delivered
by Phases 1, 2 and 4 in that case (the two in-process exit paths are the ones that leaked), and
the structural lint is narrowed to the two call sites that were rewired — recorded as a reasoned
exclusion rather than a silent descope.

If the redeploy in Phase 6 fails or produces drift that cannot be cleared, the source store is
the authority: the deployed tree can be regenerated again at any time without data loss, and no
phase before Phase 6 depends on a deployed copy of its own edits.
