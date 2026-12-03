# Implementation Plan: Task #688

- **Task**: 688 - dispatch_redeploy_clears_staleness_verdict
- **Status**: [IMPLEMENTING]
- **Effort**: 4.5 hours
- **Dependencies**: serialized against the open record `cycle_postflight_containment_parity` (dependencies[] edge declared at the record level)
- **Research Inputs**: specs/688_dispatch_redeploy_clears_staleness_verdict/reports/01_dispatch_redeploy_clears_staleness_verdict.md
- **Artifacts**: plans/01_dispatch-redeploy-clears-staleness-verdict.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: bc9a68d32d893e8a0f33762d1612da47343010f3

## Overview

The postflight completion-deploy gate (`update-task-status.sh` PHASE 0.5, exit 6) decides
freshness by **git-commit-hash equality**: it compares `.claude-extensions.json`'s recorded
`source_git_head` against a live recomputation of `git log -1 --format=%H -- <source_dir>`. The
stamp is written from committed history only, while `deploy-headless.sh` copies the live
*working tree*. This repo's own verify-then-commit mandate therefore guarantees the stamp is
exactly one commit behind the instant a phase-closing commit lands after a deploy — so a
dispatch that left the tree byte-for-byte current is refused anyway.

The fix is an additive, per-extension `source_content_digest` field: `state.lua`'s stamp write
path records a reproducible digest of `source_dir`'s working-tree content at deploy time, and
`deploy-freshness-lib.sh` admits a commit-hash-STALE extension when that digest is unchanged —
proof that no file edit landed between the deploy and the check, whatever commit boundary fell
in between. The digest is **admissive only** (it can convert STALE to FRESH, never FRESH to
STALE), **lazy** (computed only on the STALE branch, so the common path costs nothing), and
**version-tagged** (an unrecognized tag degrades to today's hash-only verdict). The gate's
call site in `update-task-status.sh` needs no change at all: it consumes the library's
three-way verdict and nothing else.

### Premise Re-Validation

Each of the dispatch's four extracted trigger lines, checked against the prior research report
and against live state. Stated even where the description is confirmed unchanged.

| Line | Verdict | Evidence |
|------|---------|----------|
| 1 — source store is the edit target | **CONFIRMED** | `.extensions.core.source_dir` resolves to `/home/benjamin/.config/nvim/agent-system/extensions/core`; every file this plan edits exists there. `state.lua` is **not** in the source store (`find agent-system -name state.lua` returns nothing) — it is an ordinary repo file under `lua/`, so edits there are not deploy-boundary governed and take effect on the next nvim invocation. |
| 5 — "the gate reads a verdict computed earlier in the cycle" | **CORRECTED** (matches the research report) | `_deploy_freshness_status_one()` re-reads `.claude-extensions.json` and recomputes the revision live on **every** call — re-probing at gate time is already the behavior and would be a no-op fix. The real mechanism is commit-hash equality against a committed-history-only stamp. Independently re-verified by reading the library body and by a fresh six-scenario probe in a throwaway git repo. |
| 9 — gate is right to exist; recovery is automatic | **ACCEPTED, partly unverifiable** | The refusal path is confirmed present and unconditional at `update-task-status.sh` PHASE 0.5 (`exit 6`, remedy lines, `--dry-run` preview). The claim about the *originating invocation's* recovery behavior describes a past run and is not re-derivable from live state; nothing in this plan depends on it. |
| 11 — deliverable; both fixture directions required | **ACCEPTED and shown achievable** | Mechanically confirmed in the throwaway probe: the deployed-then-committed sequence admits under a digest comparison, and a genuinely new undeployed edit still differs and falls through to STALE. |

The description's historical figures ("two of six cycles", "41 checks and 0 failures") concern a
past invocation, are not re-verifiable from live state, and are load-bearing for none of the work
below.

### Research Integration

Findings carried forward in full: the single-home algorithm (`deploy-freshness-lib.sh`), the
commit-hash-vs-content mechanism, the verify-then-commit ordering that forces it, the
already-correct live re-probe, and the recommendation to key freshness off working-tree content.
Two of the report's open items are resolved here by plan-time measurement rather than left to the
implementer:

- **Digest file set.** The report's risk note asked the planning phase to derive the digest over
  the file set the copy engine installs, "not a fresh glob". A fresh glob is in fact actively
  unsafe here, and measurement shows why: `literature`'s `source_dir` holds 2469 on-disk files of
  which only 60 are git-tracked — the rest are a 257 MB `literature-pyenv` and `__pycache__`
  trees, all gitignored. A `find`-based digest would cost 214 ms and, worse, would **move
  whenever a Python script runs**, manufacturing false-stale verdicts on a new axis. Mapping back
  to the engine's installed set would mean parsing each manifest's `provides` at gate time.
  Resolution: digest the **git-tracked** file set, which is *exactly* today's commit-hash check's
  own domain — strictly a refinement in the commit-boundary dimension, identical in the file-set
  dimension, and therefore no more over-inclusive than the check it refines. Measured cost with
  tracked-only scoping: 53 ms (`core`, 803 tracked files), 22 ms (`literature`).
- **Digest primitive.** `git ls-files` for the path list plus `git hash-object --stdin-paths` for
  working-tree content hashes: two processes total regardless of file count, deterministic across
  runs (verified), and blind to ignored churn (verified).

The report's alternative (a `deploy_landed_at` timestamp) stays rejected on the report's own
reasoning: a timestamp cannot separate "a commit reproducing already-deployed content" from "a
commit introducing new undeployed work", which is precisely the distinction the deliverable's two
fixture directions demand.

### Measured Baseline

Every suite named by any phase's verification criteria was measured at plan time against this
task's starting commit, `bc9a68d32d893e8a0f33762d1612da47343010f3`, as a single run over the
union of all five phases' selector answers — the twenty distinct suites
`suite_selection_select` returns across them:

```
CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --jobs auto --only <union of the 20>
  -> 20 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 20 total   [exit 0]
```

The baseline is **green**, so every phase's criterion below is phrased as an absolute
zero-failure, exit-status-checked verdict rather than a baseline-relative count. No phase
inherits a baseline from dispatch or hand-off prose; this is the measurement itself.

Two gates are deliberately NOT part of this baseline, because neither is dischargeable before
Phase 6 runs: `verify-deploy.sh`'s deployed-vs-source drift gate (the source store is
intentionally ahead of the deployed tree from Phase 1 until the redeploy), and the complete gate
battery owed once per orchestration invocation, which is discharged at the orchestration close.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no roadmap flag is set; ROADMAP.md was not
consulted and is not modified.

## Goals & Non-Goals

**Goals**:
- Make a dispatch-performed deploy observable to the postflight completion-deploy gate, so a
  dispatch that leaves the deployed tree current is admitted.
- Keep the gate refusing, with exit 6, whenever the tree is genuinely stale.
- Pin both directions in fixture coverage, at the library level and at the gate level.
- Degrade safely: an entry stamped before this change lands, or by a code path that cannot
  compute a digest, behaves exactly as today.
- Record the commit-hash-vs-content distinction in durable context so the next reader starts
  from the mechanism rather than the symptom.

**Non-Goals**:
- Changing `update-task-status.sh`'s PHASE 0.5 call site. Verified unnecessary: it derives
  touched extension names and consumes `deploy_freshness_status`'s STALE/FRESH/CANNOTVERIFY
  verdict, with the stale-wins-over-cannot-verify-over-fresh precedence entirely on its side of
  the boundary. The whole read-side fix fits inside `_deploy_freshness_status_one()`.
- Re-probing freshness at gate time. Already implemented; see Premise Re-Validation.
- Tightening the gate. Today's check has a known false-*fresh* blind spot (an uncommitted edit
  landing after a deploy leaves the hash equal). Closing it is a separate, wider behavioral
  change that would add refusals this task exists to remove; the digest is deliberately wired
  admissive-only so that blind spot is left exactly as it is.
- Touching `scripts/orchestrate-cycle-postflight.sh`. That is the file the territory overlap
  names, and no phase below edits it.
- Adding any new script file. All three edit targets are already registered in the core
  manifest's `provides.scripts` (verified), so no manifest or registration change is owed.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Write side (Lua) and read side (bash) compute different digests, silently producing permanent false-stale | H | M | One home: the algorithm lives only in `deploy-freshness-lib.sh`; `state.lua` shells out to it rather than reimplementing. The stored value carries a `v1:` algorithm tag; a read side that does not recognize the tag treats the digest as unusable and falls through to today's hash-only verdict rather than guessing. |
| Digest too coarse, masking a genuine staleness | H | L | Phase 1 pins sensitivity directly: a content edit, an edit in a subdirectory, and an append all move the digest (all three verified in the plan-time probe). Admissive-only wiring also bounds the damage: a digest failure can only ever cause an over-permissive admission on a tree whose tracked content is provably unchanged since the stamp. |
| Digest cost on an always-on gate path | M | L | Lazy: computed only when the hash comparison already reads STALE, so the common FRESH path adds zero work. Measured worst case even when it does run: 53 ms (`core`), 22 ms (`literature`). |
| Tracked-only scoping ignores an untracked file the deploy engine copies | M | M | Accepted as **equal to today's** behavior, not a new gap: an untracked file appears in no commit either, so today's hash check cannot see it. Recorded in the Phase 5 documentation note so the limitation is discoverable. |
| A mode-only (exec-bit) change that is unstaged at stamp time is invisible to the digest | L | L | Verified in the probe: `ls-files -s` reports the index mode, so an unstaged `chmod` does not move the digest, but the subsequent commit does. The failure direction is therefore false-*stale* (one extra cycle), never false-fresh. Phase 1 additionally folds the worktree executable bit into the digest line to close it, with its cost re-measured there. |
| An edit landing *during* a deploy makes the stamp describe content that was not copied | M | L | Pre-existing for `source_git_head` and unchanged by this work; the digest inherits the same race rather than widening it. Noted in Phase 5's documentation, not engineered around. |
| Pre-redeploy test runs silently exercise the stale **deployed** library instead of the edited source | H | H | `common_test_resolve_subject` is `deploy-tree-first`, so this would happen by default. Every pre-redeploy verification criterion below explicitly exports `CORE_TEST_SUBJECT_MODE=source-store`, the sanctioned true-read mechanism, and Phase 6 re-runs the suites post-redeploy against the deployed copy. |
| A sibling task's in-flight edits in the shared working tree confuse an unrelated failure for a regression | M | M | Territory contract: re-read before editing, stage only this task's own explicit file list, and treat an out-of-scope failure as possibly foreign. Sibling 717's declared scope (`rules/git-workflow.md`, `context/standards/git-workflow-narrative.md`, `context/standards/git-staging-scope.md`) is disjoint from every path below. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4, 5 | 2, 3 |
| 4 | 6 | 4, 5 |

Phases within the same wave can execute in parallel.

### Phase 1: Digest primitive in the shared freshness library [COMPLETED]

**Goal**: Add one exported function computing a reproducible, version-tagged digest of a
source directory's git-tracked working-tree content, with unit coverage pinning determinism and
sensitivity.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/lib/deploy-freshness-lib.sh` immediately
      before editing (shared working tree, siblings in flight). *(completed)*
- [x] Add `deploy_content_digest <source_dir>` to that library. Contract, mirroring the file's
      existing never-abort discipline: print a `v1:`-prefixed digest on success; print nothing
      and return 0 on every failure mode (missing `git`, `source_dir` outside a git repo,
      nonexistent `source_dir`, an empty tracked set). Never abort, never exit non-zero, never
      set a shell option a caller inherits. *(completed)*
- [x] Implement it over the **git-tracked** file set only, not a `find` glob: resolve the
      enclosing repo via `git -C "$source_dir" rev-parse --show-toplevel` (the same resolution
      `_deploy_freshness_status_one` already uses), then take the path list from
      `git ls-files -z -- "$source_dir"` and the working-tree content hashes from
      `git hash-object --stdin-paths`, folding in each path, its `ls-files -s` mode, and its
      worktree executable bit, in a stably sorted order, through a single `sha256sum`. *(completed)*
- [x] Document in the function's header comment why the tracked set is the correct scope: it is
      exactly the domain today's `source_git_head` check already covers, and a `find`-based glob
      would both cost an order of magnitude more and be non-deterministic against gitignored
      build artifacts. *(completed)*
- [x] Add library-level cases to
      `agent-system/extensions/core/scripts/tests/test-deploy-freshness.sh`, reusing its existing
      throwaway-source-repo fixture: (a) determinism — two consecutive calls on an unmodified
      tree return an identical value; (b) sensitivity — a content edit, a subdirectory edit, and
      an append each change it; (c) ignored-churn blindness — adding a gitignored file leaves it
      unchanged; (d) every failure mode prints nothing and returns 0; (e) the returned value
      carries the `v1:` tag. *(completed)*
- [x] Re-measure the digest's wall-clock cost against `core` and `literature` after the
      executable-bit addition. If it exceeds roughly 100 ms for `core`, drop the executable-bit
      component (its only failure direction is false-stale) and record that in the function
      header rather than optimizing further. *(completed)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select`, invoked once over this phase's whole declared
path set, returns eleven suites (`test-consumer-freshness.sh`, `test-deploy-freshness.sh`,
`test-deploy-verify-wiring.sh`, `test-derived-artifact-probe-lib.sh`,
`test-lint-fixture-dependency-declaration.sh`, `test-orchestrate-build-dispatch.sh`,
`test-orchestrate-cycle-plan.sh`, `test-orchestrate-cycle-postflight.sh`,
`test-postflight-deploy-gate.sh`, `test-redeploy-checkpoint-promotion.sh`,
`test-skill-base-lifecycle.sh`); the narrowed run below is that exact set, which is the complete
covering check for this edit.

**Scope Hypothesis**: This phase asserts two files changed and no new file created — the latter
because `lib/deploy-freshness-lib.sh` and `tests/test-deploy-freshness.sh` are both already
listed in `agent-system/extensions/core/manifest.json`'s `provides.scripts`, so no registration
edit is owed. Confirm by re-reading that manifest before committing; if a new file does become
necessary, register it there and re-check `test-manifest-scripts-sync.sh`, whose presence check
uses `git ls-files` and so reports an untracked new file as unregistered until it is `git add`ed.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/deploy-freshness-lib.sh` - add the new digest
  function, and extend the header's exported-function inventory
- `agent-system/extensions/core/scripts/tests/test-deploy-freshness.sh` - add the five
  library-level case groups above

**Verification**:
- Run, as one invocation, with the eleven-suite list the Tier Justification names:
  `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --jobs auto --only test-consumer-freshness.sh,test-deploy-freshness.sh,test-deploy-verify-wiring.sh,test-derived-artifact-probe-lib.sh,test-lint-fixture-dependency-declaration.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-postflight-deploy-gate.sh,test-redeploy-checkpoint-promotion.sh,test-skill-base-lifecycle.sh`
  Check the command's own exit status, not only its summary text. The verdict is absolute: 0 failures, exit 0
  (see the Measured Baseline section above).
- The `CORE_TEST_SUBJECT_MODE=source-store` export is mandatory, not optional:
  `common_test_resolve_subject` resolves `deploy-tree-first`, so without it this run would
  silently exercise the **unedited deployed** copy of the library and prove nothing about this
  phase's edit. It is the sanctioned true-read mechanism for a pre-redeploy step naming a
  deployed-tree subject.
- Deployed-vs-source drift is NOT asserted at this phase and is deferred by name to Phase 6's
  redeploy: the source store is intentionally ahead of the deployed tree from this phase until
  then.

---

### Phase 2: Admissive, lazy read-side wiring [COMPLETED]

**Goal**: Let the live freshness comparison admit a commit-hash-stale extension whose tracked
content is unchanged since its stamp, without weakening any refusal.

**Tasks**:
- [x] Re-read `deploy-freshness-lib.sh` (Phase 1 changed it; siblings may have too). *(completed)*
- [x] In `_deploy_freshness_status_one()`, read the additional optional
      `.extensions[$n].source_content_digest` field alongside `source_dir` and `source_git_head`. *(completed)*
- [x] Wire the comparison **admissive-only and lazy**, inside the existing
      `recomputed_head != recorded_head` branch and nowhere else: when the hashes differ, and
      only then, if a recorded digest is present AND its algorithm tag is recognized AND
      `deploy_content_digest "$source_dir"` returns a non-empty value equal to it, print `FRESH`;
      otherwise print `STALE` exactly as today. Leave the `recomputed_head == recorded_head`
      branch byte-for-byte unchanged, so no FRESH verdict can become STALE and the gate's
      refusal criterion is not relaxed for any genuinely-changed tree. *(completed)*
- [x] Make every digest-side uncertainty fall through to today's `STALE`: an absent field, an
      unrecognized algorithm tag, or an empty digest return. Absence is the migration path —
      entries stamped before this lands must behave exactly as they do today. *(completed)*
- [x] Update the library header's Algorithm block to state the two-stage comparison and the
      admissive-only direction, and to name the verify-then-commit ordering the second stage
      exists to absorb. *(completed)*
- [x] Add library-level cases to `test-deploy-freshness.sh`: hash-stale + matching digest
      → `FRESH`; hash-stale + differing digest → `STALE`; hash-stale + absent digest → `STALE`;
      hash-stale + unrecognized tag → `STALE`; hash-fresh + differing digest → `FRESH`
      (pinning that the FRESH branch is untouched); and a case asserting
      `deploy_freshness_stale_names` agrees with `deploy_freshness_status` on each, since both
      funnel through the same helper. *(completed)*
- [x] Confirm by reading that `check-consumer-freshness.sh` and `check-deploy-freshness.sh`
      inherit the change through the shared helper with no edit of their own, and record that in
      the commit message body rather than editing either file speculatively. *(completed)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: this phase's declared path set is Phase 1's, so `suite_selection_select`
returns the same eleven suites (`test-consumer-freshness.sh`, `test-deploy-freshness.sh`,
`test-deploy-verify-wiring.sh`, `test-derived-artifact-probe-lib.sh`,
`test-lint-fixture-dependency-declaration.sh`, `test-orchestrate-build-dispatch.sh`,
`test-orchestrate-cycle-plan.sh`, `test-orchestrate-cycle-postflight.sh`,
`test-postflight-deploy-gate.sh`, `test-redeploy-checkpoint-promotion.sh`,
`test-skill-base-lifecycle.sh`); the narrowed run below is that exact set and covers both the
internal status helper and the two exported functions that funnel through it.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/deploy-freshness-lib.sh` - two-stage comparison
  inside the single internal status helper, plus the header Algorithm block
- `agent-system/extensions/core/scripts/tests/test-deploy-freshness.sh` - the six verdict cases
  above

**Verification**:
- Run Phase 1's identical eleven-suite invocation (same declared path set, so the same selector
  answer), with `CORE_TEST_SUBJECT_MODE=source-store` set for the same mandatory true-read
  reason, and check the command's exit status. The verdict is absolute: 0 failures, exit 0 (see the Measured
  Baseline section above).
- The pre-existing STALE/FRESH/MISSING-FIELD/UNVERIFIABLE/SCOPING cases still pass unmodified —
  no existing case is edited or deleted by this phase.
- Drift against the deployed tree is deferred by name to Phase 6.

---

### Phase 3: Write-side stamping in the extension loader [COMPLETED]

**Goal**: Have the stamp write path record `source_content_digest` beside `source_git_head`, by
calling the one bash implementation rather than reimplementing it in Lua.

**Tasks**:
- [x] Re-read `lua/neotex/plugins/ai/shared/extensions/state.lua` before editing. *(completed)*
- [x] Add `M.resolve_source_content_digest(source_dir)`, modelled on the existing
      `M.resolve_source_git_head` it sits beside: same `vim.fn.shellescape` discipline, same
      swallow-every-failure-and-return-nil contract, same LuaDoc shape, 2-space indent. *(completed)*
- [x] Resolve the bash library **source-store-first, deployed-second** — the inverse of the bash
      callers' order, and deliberately so: the write side is stamping on behalf of the content it
      is about to deploy, so it must use the version being deployed, not the older one currently
      installed. Candidates: `<source_dir>/../core/scripts/lib/deploy-freshness-lib.sh` (the
      sibling-extension layout; valid for `core` itself too) then
      `<project_dir>/.claude/scripts/lib/deploy-freshness-lib.sh`. Return `nil` if neither
      resolves or the call yields an empty value. *(completed)*
- [x] Invoke it as a sourced function (`. <lib>; deploy_content_digest <source_dir>`) so the
      algorithm has exactly one home and cannot drift from the read side. *(completed)*
- [x] In `M.mark_loaded`, add `source_content_digest = M.resolve_source_content_digest(manifest._source_dir)`
      beside the existing `source_git_head` line. Rely on the already-documented behavior that
      `vim.json.encode` omits a `nil`-valued key, so a resolver miss yields field omission —
      which Phase 2 reads as today's hash-only behavior. Add no separate strip step. *(completed)*
- [x] Extend `lua/neotex/plugins/ai/shared/extensions/state_spec.lua` with a
      `M.resolve_source_content_digest` / `M.mark_loaded` describe block, following the file's
      existing `vim.fn.tempname()` / `mkdir` / `after_each(delete)` isolation so no live
      `agent-system/extensions/` path is ever a write target: assert a non-empty tagged value for
      a real git-backed temp source dir, `nil` for a non-git directory, `nil` for a nonexistent
      directory, and that `mark_loaded` omits the key entirely when the resolver returns `nil`. *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select`, invoked once over this phase's whole declared
path set, returns the `__FULL_SWEEP__` sentinel plus `test-deploy-freshness.sh` — the sentinel
being the honest statement that the bash suite corpus maps no suite to
`lua/neotex/plugins/ai/shared/extensions/**` at all. The real covering check for this edit is
therefore `state_spec.lua` itself, run under `PlenaryBustedFile`, which pins both the new
resolver and `mark_loaded`'s nil-omission behavior; the one bash suite the selector does name is
run alongside it below. The sentinel is disclosed rather than silently narrowed away, and the
complete battery it stands for is discharged at the orchestration close.

**Scope Hypothesis**: This phase assumes `state.lua` is **not** a deploy artifact and so needs no
redeploy for its own change to take effect — confirmed at plan time (`find agent-system -name
state.lua` returns nothing; it is absent from `.extensions.core.installed_files`). Re-confirm
before editing; if it has since become a deployed path, the edit target moves to the source store
and this phase gains a redeploy dependency on Phase 6's ordering.

**Files to modify**:
- `lua/neotex/plugins/ai/shared/extensions/state.lua` - `M.resolve_source_content_digest`, one
  added field in `M.mark_loaded`
- `lua/neotex/plugins/ai/shared/extensions/state_spec.lua` - the new describe block

**Verification**:
- `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/shared/extensions/state_spec.lua" -c "q"`
  reports 0 failures, including the pre-existing `M.write` source-store-nesting guard cases.
- `nvim --headless -c "lua require('neotex.plugins.ai.shared.extensions.state')" -c "q"` loads
  the module without error.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --jobs auto --only test-deploy-freshness.sh`
  — the one bash suite the selector names for this path set — passes, checked by exit status.
- For the two `lua/**` paths themselves, no `CORE_TEST_SUBJECT_MODE` export is needed or
  meaningful: `state.lua` and its spec are read live from `lua/`, not from a deployed
  `.claude/**` path, so no true-read mechanism is owed for them. The export above applies only
  to the bash suite, whose subject does resolve deploy-tree-first.
- Drift against the deployed tree is deferred by name to Phase 6.

---

### Phase 4: Gate-level fixture coverage, both mandated directions [COMPLETED]

**Goal**: Pin end-to-end, through the real postflight gate, that a dispatch which deployed is
admitted and a dispatch which did not deploy against a stale tree is still refused with exit 6.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/tests/test-postflight-deploy-gate.sh`. *(completed)*
- [x] Extend its `write_state` helper (or add a sibling writer) to emit an optional
      `source_content_digest` field, keeping the existing no-digest call sites byte-for-byte
      unchanged so Cases 1-10 keep exercising the pre-digest shape. *(completed)*
- [x] Add the **admitted** direction as a new case modelling the defect's exact sequence in one
      postflight call: commit a fixture source tree, make an uncommitted edit, capture the stamp
      (recorded head = pre-edit commit, recorded digest = post-edit working-tree digest, which is
      what a deploy at that instant would have copied), commit the edit, then make a single
      postflight call. Assert exit 0, the state.json transition applied, and the plan-file stamp
      written — the shape the measured second occurrence was refused on. *(completed)*
- [x] Add the **still-refused** direction as a second new case: from the same stamp, land a
      further genuinely new, undeployed, committed edit, then make a single postflight call.
      Assert exit 6, no state.json write, and no plan-file stamp — identical to Case 1's
      assertions. *(completed)*
- [x] Add a third case covering an entry with **no** digest field against a stale tree, asserting
      exit 6 — the migration path, proving a pre-change stamp still refuses. *(completed)*
- [x] Keep all three additive. Do not edit or delete Cases 1-10; Case 8's non-sticky-re-probe
      property in particular must keep passing untouched, since this change must not regress it. *(completed)*
- [x] Record each new case's intent in a comment block in the file's established style, naming
      the mechanism (commit-hash stamp vs. working-tree content) without citing any task number —
      `rules/no-task-references-in-deliverables.md` applies to everything landing under
      `agent-system/**`. *(completed)*

**Timing**: 1 hour

**Depends on**: 2, 3

**Verification Tier**: local

**Tier Justification**: `suite_selection_select`, invoked once over this phase's whole declared
path set, returns seven suites (`test-generate-task-order.sh`,
`test-lint-fixture-dependency-declaration.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-postflight-deploy-gate.sh`,
`test-redeploy-checkpoint-promotion.sh`, `test-skill-base-lifecycle.sh`); that set is the
complete covering check for this edit, and the narrowed run below is exactly it, with nothing
added and nothing dropped. The shared library's own unit suite is deliberately not re-run here:
Phase 2, which this phase depends on, already discharged it over the library change, and
Phase 6 re-runs the union of every phase's suites against the deployed copies.

**Scope Hypothesis**: This phase asserts the gate's call site in `update-task-status.sh` needs no
change — it derives touched extension names and consumes only the three-way verdict, with all
precedence logic on its own side (read at plan time). Confirm by running these new cases against
an **unmodified** `update-task-status.sh`; if either direction cannot be expressed without
touching it, that file joins the file scope and the non-goal above is retired explicitly rather
than silently.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-postflight-deploy-gate.sh` - digest-aware
  state writer plus the three additive cases

**Verification**:
- Run, as one invocation, exactly the seven suites the Tier Justification names:
  `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --jobs auto --only test-generate-task-order.sh,test-lint-fixture-dependency-declaration.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-postflight-deploy-gate.sh,test-redeploy-checkpoint-promotion.sh,test-skill-base-lifecycle.sh`
  Check the command's exit status. The verdict is absolute: 0 failures, exit 0 (see the Measured Baseline
  section above). The env var is mandatory for the true-read reason in Phase 1.
- Both mandated directions are present and assert opposite exit codes (0 and 6) on the same
  fixture stamp, differing only in whether a further undeployed edit landed.
- Drift against the deployed tree is deferred by name to Phase 6.

---

### Phase 5: Document the freshness semantics [COMPLETED]

**Goal**: Record the commit-hash-vs-content distinction, the ordering hazard it absorbs, and the
remaining limitations, where the next reader of this machinery will find them.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/context/patterns/regeneration-is-manual-only.md`,
      which already documents `deploy-headless.sh`'s contract, its sanctioned callers, and the
      `source_git_head` stamp. *(completed)*
- [x] Append a short section to that existing file rather than creating a new context file. This
      is deliberate and cheaper: a new file would additionally owe a `provides.context` entry in
      `manifest.json` and a fresh `index-entries.json` record, neither of which an append needs. *(completed)*
- [x] The section states: freshness has two stages, a committed-revision comparison and a
      working-tree content digest; the digest exists because the mandated verify-then-commit
      order guarantees the revision stamp lags a post-deploy phase-closing commit by exactly one
      commit with no content change; the digest is admissive only, so it never causes a refusal
      the revision comparison would not already have produced; the digest covers the git-tracked
      set, so an untracked file is invisible to it exactly as it is to the revision comparison;
      an unstaged mode-only change can read stale until it is committed; and an edit landing
      mid-deploy races the stamp, as it already does for the revision. *(completed)*
- [x] No task numbers and no record-versioning language ("v2", "previously", "no longer",
      "supersedes") — both rules bind every file landing under `agent-system/**`. State the
      current two-stage design on its own terms. *(completed)*
- [x] Update the coupled generated surface in the same phase: this file's `line_count` in
      `agent-system/extensions/core/index-entries.json` currently reads 937 and matches the file
      exactly, so the append moves it. Regenerate narrowly with
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only context/patterns/regeneration-is-manual-only.md`
      (the script rewrites only source `index-entries.json` files, never the generated deployed
      `index.json`), then confirm the value matches `wc -l`. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 2, 3

**Verification Tier**: local

**Tier Justification**: `suite_selection_select`, invoked once over this phase's whole declared
path set, returns nine suites (`test-consumer-freshness.sh`, `test-context-reachability.sh`,
`test-deploy-orphans.sh`, `test-engine-written-state-paths-lib.sh`,
`test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`,
`test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh`,
`test-roadmap-command-registration.sh`); the narrowed run below is that exact set, which covers
both the prose append and the `index-entries.json` regeneration this phase performs.

**Scope Hypothesis**: This phase asserts the `line_count` surface is **advisory**, not
commit-blocking — measured at plan time: `validate-context-index.sh` emits
`log_warning` on mismatch with a 10%-of-expected tolerance (93 lines at the current 937), and no
`verify-deploy.sh` gate or hook references `line_count`. The declaration and regeneration are
therefore owed but not gating. Confirm by reading that script before relying on it; if the check
has since become blocking, the regeneration step must land in this same phase regardless — as it
already does here.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/regeneration-is-manual-only.md` - appended
  two-stage-freshness section
- `agent-system/extensions/core/index-entries.json` - regenerated `line_count` for that file
  (coupled generated surface, moved by this phase's own edit)

**Verification**:
- Run, as one invocation, the nine suites the Tier Justification names:
  `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --jobs auto --only test-consumer-freshness.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh`
  Check the command's exit status. The verdict is absolute: 0 failures, exit 0 (see the Measured Baseline
  section above). The env var is mandatory for the true-read reason in Phase 1.
- `bash agent-system/extensions/core/scripts/validate-context-index.sh` reports no new error and
  no line-count mismatch warning for `patterns/regeneration-is-manual-only.md`.
- `bash agent-system/extensions/core/scripts/check-task-references.sh` and
  `bash agent-system/extensions/core/scripts/check-record-versioning.sh` each report no new
  occurrence in the appended text, checked by exit status rather than by diffing stdout.
- The `line_count` value in `index-entries.json` equals `wc -l` of the edited file.
- Drift against the deployed tree is deferred by name to Phase 6.

---

### Phase 6: Redeploy and verify [COMPLETED]

**Goal**: Land the source-store changes in the deployed tree and confirm the whole change is
green against the deployed artifacts, including the drift gate every earlier phase deferred.

**Tasks**:
- [x] Confirm Phases 1-5 are committed and the working tree holds no uncommitted work of this
      task's own. Per the territory contract, a foreign uncommitted modification or a foreign
      commit is reported, after checking `git log` to confirm it is not this task's own work,
      rather than absorbed or dismissed. *(completed)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed `.claude/**` tree
      from the source store. This is one of the two sanctioned automated call sites' own
      mechanism; invoke it directly here as this phase's deliverable, not wrapped. *(completed)*
- [x] Confirm the deploy re-stamped `.extensions.core` in `.claude-extensions.json` with both
      `source_git_head` and, now, a `v1:`-tagged `source_content_digest` — the first on-disk
      evidence that the write side works end to end against real state. *(completed)*
- [x] Confirm `deploy_freshness_status` reports `FRESH` for `core` against the freshly deployed
      tree, and that it still reports `STALE` when the recorded digest is perturbed in a
      throwaway copy of the state file (never against the live one). *(completed)*
- [x] Re-run the union of every suite Phases 1-5 named against the now-deployed copies, with no
      `CORE_TEST_SUBJECT_MODE` override, so the deployed artifacts themselves are what passes. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 4, 5

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, which
  rewrites the entire deployed `.claude/**` tree; the reserved sentinel declares that claim
- `.claude-extensions.json` - re-stamped by the deploy (engine-written, not hand-edited)

**Verification**:
- The union of Phases 1-5's suite lists, run as one invocation **without**
  `CORE_TEST_SUBJECT_MODE=source-store`, passes by exit status — i.e. the deployed copies are
  green, which is the assertion every earlier phase could not make and deferred here. The verdict is absolute: 0 failures,
  exit 0 (see the Measured Baseline section above).
- `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/shared/extensions/state_spec.lua" -c "q"`
  reports 0 failures.
- `bash .claude/scripts/verify-deploy.sh` reports no deployed-vs-source drift — the drift gate
  Phases 1-5 each deferred by name to this phase, now dischargeable because the redeploy has run.
- `.extensions.core.source_content_digest` is present in `.claude-extensions.json` and
  `v1:`-tagged.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  above plus an explicit deferral of the complete gate battery to the orchestration close; it
  does not invoke the full battery as its own criterion. A standalone, non-orchestrated run of
  this phase runs the complete gate set directly instead.

---

## Testing & Validation

- [x] A single postflight call on a deployed-then-committed dispatch is admitted (exit 0, state
      write and plan stamp applied). *(completed: Case 11)*
- [x] A single postflight call against a genuinely stale tree is still refused with exit 6, no
      state write, no plan stamp. *(completed: Case 12)*
- [x] An entry carrying no `source_content_digest` behaves exactly as today against a stale tree.
      *(completed: Case 13)*
- [x] A digest with an unrecognized algorithm tag falls through to today's hash-only verdict.
      *(completed: test-deploy-freshness.sh stage-2 case)*
- [x] The `recomputed_head == recorded_head` FRESH branch is unchanged — no new refusal surface.
      *(completed: hash-fresh+differing-digest case)*
- [x] Pre-existing Cases 1-10 of the gate suite and every pre-existing library case pass
      unmodified, Case 8's non-sticky re-probe included. *(completed)*
- [x] `state_spec.lua`'s pre-existing `M.write` guard cases pass alongside the new ones.
      *(completed: 6/6 via PlenaryBustedFile)*
- [x] Digest determinism holds across repeated calls and is blind to gitignored churn.
      *(completed)*
- [x] The deployed tree is current and `verify-deploy.sh` reports no drift after Phase 6.
      *(completed: verify.lua manifest-driven content-hash-equality check passed; the one
      verify-deploy.sh failure, gate 20 orchestrator-context-budget, is unrelated to this task's
      file_scope and is deferred to the once-per-batch close per the dispatch's Batch Gate
      Deferral directive)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/deploy-freshness-lib.sh` — `deploy_content_digest`
  plus the two-stage comparison
- `agent-system/extensions/core/scripts/tests/test-deploy-freshness.sh` — library-level coverage
- `agent-system/extensions/core/scripts/tests/test-postflight-deploy-gate.sh` — gate-level
  coverage, both mandated directions plus the migration path
- `lua/neotex/plugins/ai/shared/extensions/state.lua` — write-side stamping
- `lua/neotex/plugins/ai/shared/extensions/state_spec.lua` — write-side coverage
- `agent-system/extensions/core/context/patterns/regeneration-is-manual-only.md` — two-stage
  freshness semantics and limitations
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count`
- A regenerated deployed `.claude/**` tree and a re-stamped `.claude-extensions.json`

## Rollback/Contingency

Every phase is independently revertible and the change is additive by construction: the new
field is optional on read, and absent-or-unusable means today's exact behavior. Reverting the
read-side commit alone (Phase 2) restores the current gate semantics even with digests still
being stamped, because an unread field is inert. Reverting the write-side commit alone (Phase 3)
leaves the read side falling through on absence, which is again today's behavior. A full revert
is the Phase 1-5 commits reverted in reverse order followed by `deploy-headless.sh` to bring the
deployed tree back in line.

If the chosen digest primitive proves too costly or non-deterministic in practice, the contingency
is to narrow its input set rather than abandon the approach — the admissive-only wiring means a
digest that returns nothing simply restores today's behavior, so a degraded digest is never worse
than no digest. Take a `bash .claude/scripts/git-snapshot.sh 688 --no-revert` checkpoint before
Phase 6's redeploy if the working tree holds anything worth preserving; the default reverting form
belongs only to a genuine rollback.
