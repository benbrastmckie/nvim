# Implementation Summary: Task #762

**Completed**: 2026-12-05
**Duration**: ~3 phases across two dispatches (one stall re-prompt)

## Overview

The cross-repo registry at `stdpath("data") .. "/neotex-ai/extension-repo-registry.json"` was
unusable as an enumeration source for the Sapience dashboard: it is registered-on-deploy, so it
drifted into under-coverage, non-repository entries, and out-of-root entries. Rather than filter
the stored file, this work added a second, structurally independent read path —
`M.list_tracked_repos()` — that derives membership from the filesystem on every call and never
touches the stored file at all. The deliverable is three additive changes: the function, a
fixture-pinned spec, and a written contract a consumer outside this repository can read.

## What Changed

- `lua/neotex/plugins/ai/shared/extensions/repo_registry.lua` — added
  `TRACKED_ROOT_MAX_DEPTH`, `default_tracked_roots()`, `M.is_tracked_repo`,
  `M.is_opencode_tree`, a `readdir`-based `subdirs` walker, `M.list_tracked_repos`, and a
  two-consumer header. Every pre-existing function is unchanged.
- `lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua` — added a
  `M.list_tracked_repos` describe block: Fixture A (drifted-shape membership, one assertion per
  non-member class), Fixture B (both known-bad populations), plus liveness, depth-bound,
  hidden-but-real and non-interference cases. Spec count rose from 12 to 20.
- `lua/neotex/plugins/ai/shared/README.md` — added the `### Repository Registry` contract
  subsection under the existing `## Shared Extensions System` section.

## Decisions

- **Derive, don't filter.** The enumeration is computed from the filesystem at call time rather
  than read from the stored JSON and cleaned. This makes the liveness guarantee structural: a
  path that has gone away cannot be returned, because nothing is remembered between calls. It
  also makes the write path irrelevant — no write to the stored file, including the test-fixture
  rows that motivated the work, can reach a dashboard consumer.
- **`specs/state.json` is the task-tracking predicate, not `.claude-extensions.json`.** The
  latter was evaluated and rejected: `Literature` and `protocol` are genuine task-tracked
  repositories carrying no `.claude-extensions.json`, so its presence is not implied by
  task-tracking.
- **`readdir` over `glob`.** `vim.fn.readdir` returns dotted entries, which makes the OpenCode
  exclusion an explicit, pinnable predicate rather than an accident of `glob`'s dotfile-skipping
  behavior. The hidden-but-real spec case pins exactly this.
- **`^%.opencode` as a segment prefix, not an exact match.** This covers both measured shapes: a
  nested `<repo>/.opencode/` tree and a root-level `.opencode_OLD/` tree that has no exact
  `.opencode` segment at all.
- **No cache.** The walk measures in low single-digit milliseconds, so a cache would reintroduce
  staleness for no benefit.
- **Rows are tables, not strings**, so a consumer-driven field can be added later without
  breaking callers.

## Plan Deviations

- **Phase 1, OpenCode discriminator**: the two candidate discriminators were measured to
  *disagree* on the live corpus —
  `Projects/OpenAgents/.opencode/specs/state.json` matches the segment-prefix predicate but
  carries neither `_schema_version` nor `schema_info`, unlike the other three OpenCode trees.
  Recorded as a finding per the task's own instruction; no code was added for it. The implemented
  segment predicate correctly excludes all four trees.
- **Phase 1, parent-and-child registration reclassified**: `Projects/Sapience/specs/state.json`
  was created by a concurrent process *during* planning, so the parent the research report called
  a non-repository is itself task-tracked. "Parent-and-child double registration" is therefore
  two legitimately-nesting repositories, not a defect; the predicate still correctly excludes the
  pure container `Projects/Logos`.
- **Phase 3, full gate set deferred**: not independently run, per the dispatch's Batch Gate
  Deferral directive. The scoped narrowing form was run instead; the complete set is deferred by
  name to the once-per-invocation batch close.

## Verification

All figures below were re-measured in the foreground during the final dispatch, not carried over.

- Spec: **20 success / 0 failed / 0 errors**.
- Live enumeration: **20** rows vs. `find`'s **24**; `comm` shows the difference is exactly the
  four OpenCode trees and nothing else.
- All five named non-member paths absent (source-store subdirectory, pure container, three
  out-of-root); zero `/tmp` paths; host repository present as specified.
- Per-call cost: mean **2.276 ms** over 10 calls.
- Live registry file byte-identical after the full spec run (size 2298, md5
  `f1e932ef9582de11545ebb25e38fbc2a`).
- `check-record-versioning.sh` on the README: **0 BLOCKING, 1 ADVISORY**, the advisory
  pre-existing at `HEAD`. `check-task-references.sh`: **0 occurrences**.
- `verify-deploy.sh --only-gate 4`: **PASS**.
- `verify-touched.sh` (scoped, three paths): SELECT **17/19** passed, OWED fallback **101/102**
  passed. Both failures are non-attributable to this task —
  `test-gate-cache-equivalence.sh` is flagged `(EXPECTED)` by the runner itself, and
  `test-lint-agent-contracts.sh` is sibling-caused (its corpus contains zero references to any of
  this task's touched paths; sibling 759 committed into that corpus mid-dispatch).

The per-clause "DONE WHEN" walk is recorded as a table in the plan's
`## Phase 3 Verification Record` section.

## Notes

The final dispatch was a stall re-prompt: a prior agent completed and committed Phases 1 and 2,
then died on an API error before writing wrap-up artifacts. Phases 1 and 2 were not redone.

Two process hazards were hit and are worth recording. The scoped `verify-touched.sh` run exceeds
the harness's 180-second foreground ceiling under batch contention — a sibling was running the
identical 19-suite battery concurrently, with around nine `run-all.sh` instances alive at once —
so it had to be detached and awaited with a bounded, PID-keyed waiter across several slices. One
early attempt had its log inode unlinked while still open, and its exit status (`124`, killed with
no tally) was only recoverable by reading `/proc/<pid>/fd/1`; without that, a timed-out run would
have been indistinguishable from a clean one.

## Impacts

- A dashboard consumer outside this repository can now enumerate task-tracked repositories
  without reading, trusting, or pruning the stored registry file.
- `M.list()` and `Global Update` are untouched; the stored registry's population and
  host-repo exclusion are unchanged.
- The contract in `shared/README.md` is now the reference for the returned shape, the three
  predicates, the two tuning knobs, and the liveness/staleness semantics.

## Follow-ups

- Whether OpenCode trees and nested repositories belong in a dashboard's returned set is settled
  here as "OpenCode excluded, nesting included"; a consumer wanting different membership should
  pass `opts.roots`/`opts.max_depth` rather than have the defaults changed.
- The stored registry's own drift (under-coverage, non-repository and out-of-root entries) is
  untouched by this work. It no longer blocks the dashboard, but `Global Update`'s population
  still carries it.
- The complete gate set, and the two OWED `.lua` paths, are owed to the once-per-batch close.

## References

- `specs/762_trustworthy_repo_registry_for_dashboard/plans/01_trustworthy-repo-registry.md`
- `specs/762_trustworthy_repo_registry_for_dashboard/reports/`
- `specs/762_trustworthy_repo_registry_for_dashboard/records/full-sweep-owed.jsonl`
- `specs/762_trustworthy_repo_registry_for_dashboard/handoffs/`
