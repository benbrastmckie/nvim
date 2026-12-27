# Implementation Summary: Task #917

- **Task**: 917 - Landing verification recognizes the gitignored specs posture
- **Status**: [COMPLETED]
- **Started**: 2026-12-25T22:27:29Z
- **Completed**: 2026-12-26T01:55:00Z
- **Effort**: ~4 hours
- **Dependencies**: None (declared dependencies on 798, 877, 896, 916, 918 were serialization-only, file-territory edges; none blocked this dispatch)
- **Artifacts**: plans/01_v2-exemption-ignored-specs.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Gave `task-landing-verify.sh`'s V2 attribution check a narrow, recorded exemption for a task
whose entire deliverable lies under a wholly gitignored `specs/` tree -- a shape that could
never produce an attributed commit and so was structurally refused forever under the prior
ruling. The repository owner's 2026-12-23 decision to overturn that ruling is implemented
exactly, the standards doc is rewritten to state the exemption as the current design (with a
dated amendment note, never draft-lineage framing), and the regression suite now covers the
exempt pass, the mutation seam, and every continued-refusal shape.

## What Changed

- `agent-system/extensions/core/scripts/task-landing-verify.sh` -- added `landing_parse_meta`
  (a memoized, twice-called parse of `--modified-files-from`'s `modified_files`), a guarded
  source of `lib/specs-ignore-lib.sh`, the V2 exemption attempt (granted only when the specs
  tree is gitignored, the metadata parsed, the reported list non-empty with no dropped entry,
  and every entry under `specs/`), the `v2: {disposition, reason}` proof field, a guard on the
  `end_commit` fallback (`own[-1]` is a bad-subscript/unbound-variable error under `set -u` on
  an empty array), `pass()` printing `end=none` for an exempt task, `--print-body` naming the
  exemption instead of a blank end commit, and header amendments across the V2/V5/END
  COMMIT/IDEMPOTENCE sections.
- `agent-system/extensions/core/scripts/tests/test-task-landing-verify.sh` -- `mkrepo_ignored`
  (a wholly-ignored-specs fixture parameterized by `.gitignore`/`.git/info/exclude`), two
  positive exemption cases, a `V2-exempt` mutation seam, four continued-refusal shapes (tracked
  specs/, a reported path outside specs/, missing/unparseable/wrong-type metadata, an empty
  reported list), and idempotence/`--print-body` coverage for the exempt case. 98 pre-existing
  cases plus 26 new cases, all green.
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` -- rewrote the
  "Landing-verification consequence of the opt-in" and "Reversing the opt-in" paragraphs to
  state the exemption as the current design (no more "is not granted" / "considered and
  rejected" language), added a dated `**Amended by**` note, and added a `v2` row to the
  landing-proof field table.
- `agent-system/extensions/core/scripts/lib/specs-ignore-lib.sh` -- added
  `scripts/task-landing-verify.sh` to the header's consumer list (comment only, no function
  change).
- `agent-system/extensions/core/index-entries.json` -- regenerated `line_count` for
  `standards/orchestrator-runtime-files.md` (891 -> 903).
- `specs/917_.../records/landing-verify-timings.md` -- BEFORE/AFTER timings on a task whose V2
  commit exists (~860.6ms -> ~783.8ms, within noise), the three-task verdict-parity check, and
  the recurring-cost conclusion (only the V2-refusal path newly pays a `jq` run; the ordinary
  attributed-pass path provably never reaches the new parse function at all).
- Deployed tree regenerated (`deploy-headless.sh`); Gate 5 (deployed-vs-source content-hash
  equality) confirmed passing.

## Decisions

- Lazy, memoized metadata parse (D1/D2 of the plan) rather than hoisting the parse
  unconditionally or duplicating it: the ordinary pass path's cost is proven unchanged, not just
  measured unchanged, because the idempotence short-circuit returns before either call site that
  could invoke the new parse function.
- The exemption is attested from the dispatch's own report, never independently observed --
  explicitly recorded as a residual in both the script's header and the standards doc, with the
  two corroboration alternatives (whole-tree working-tree check, `file_scope`-based test)
  weighed and rejected for the reasons the task description gave.
- The dated amendment note cites this same document (`orchestrator-runtime-files.md`) and date,
  rather than inventing a cross-document link, since the decision this amends is owned by this
  same section.

## Plan Deviations

- Phase 3 (regression coverage) was executed immediately after Phase 1, ahead of Phase 2, since
  the plan's own dependency table ties Phase 3 only to Phase 1 and the tests were the fastest
  way to validate Phase 1's behavior directly. No ordering constraint was violated.
- Phase 1's Scope Hypothesis (70-110 changed lines) was exceeded (146 changed lines) -- driven by
  header-comment prose, not a second library or detection path; confirmed and recorded in the
  plan rather than silently absorbed.
- Phase 3's Scope Hypothesis (9-11 new cases) undercounted individual PASS assertions (26) but
  matched at the scenario level (~9 scenarios); recorded in the plan.

## Verification

- Build: N/A (shell scripts)
- Tests: `test-task-landing-verify.sh` 124 passed/0 failed; `test-specs-ignore-lib.sh`,
  `test-postflight-landing-gate.sh`, `test-orchestrate-cycle-postflight.sh`,
  `test-update-task-status.sh` all green via `run-all.sh --only` from the source store.
- Files verified: Yes
- Gate 5 (deployed-vs-source content-hash equality): PASS
- Gate 3 (doc-lint) and Gate 7 (routing-wiring lint): both carry a pre-existing FAIL confined
  entirely to the unrelated `translation` extension, already tracked by that task's own
  `close-battery-red.jsonl` (recorded 2026-12-24, still outstanding); not touched here.

## Impacts

- Any task whose entire deliverable lies under a wholly gitignored `specs/` tree -- the shape
  task 916 needed two `/please` grants and an operator override to close -- now completes with
  no grant and no override.
- `v2` is now a stable proof field consumers of the batch record's `landing_proofs` array can
  read, mirroring `v4`'s shape.
- No behavior change wherever landing can already be observed: a tracked `specs/`, or any task
  touching a path outside `specs/`, is refused identically to before.

## Follow-ups

- None.

## References

- `specs/917_landing_verification_recognizes_the_gitignored_specs_posture/plans/01_v2-exemption-ignored-specs.md`
- `specs/917_landing_verification_recognizes_the_gitignored_specs_posture/records/landing-verify-timings.md`
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md`
