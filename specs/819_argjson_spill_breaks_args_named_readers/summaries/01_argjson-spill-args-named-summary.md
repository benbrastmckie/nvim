# Implementation Summary: Task #819

- **Task**: 819 - A spilled jq binding is unreachable via $ARGS.named, silently nulling a written field
- **Status**: [COMPLETED]
- **Started**: 2026-12-13T14:35:00Z
- **Completed**: 2026-12-13T15:35:00Z
- **Effort**: ~2 hours
- **Dependencies**: None
- **Artifacts**: plans/01_argjson-spill-args-named.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`state-write.sh`'s transparent spill mechanism restored a spilled `--argjson`/`--argjson-file`
binding only as a bare `$NAME` lexical reference, never as `$ARGS.named.NAME` (which jq populates
solely from `--arg`/`--argjson`, not from an `as` binding). A filter written against
`$ARGS.named.NAME` silently received `null` for a spilled value while the write still exited 0.
Fixed by adding one additive shadow-merge clause to the existing spill-prefix block, so a spilled
binding is now reachable both ways; confirmed the fix at both the source-store suite level and
through a deployed-path smoke test.

## What Changed

- `agent-system/extensions/core/scripts/state-write.sh` — added one additive clause inside the
  existing `EFFECTIVE_FILTER` spill-prefix block (still inside the `${#SPILL_PRIVATE_NAMES[@]} -gt
  0` guard): `{named: ($ARGS.named + {NAME1: $NAME1, ...}), positional: $ARGS.positional} as $ARGS
  | `, built from `SPILL_PUBLIC_NAMES` with no second loop. Corrected the header comment to state
  that the spill's transparency covers `$ARGS.named.NAME` reads as well as bare `$NAME`, and that
  the merge is additive (pre-existing `__spill_N` keys remain visible).
- `agent-system/extensions/core/scripts/test-state-write-large-payload.sh` — added Case H: a
  >131,072-byte `--argjson-file` payload read through both `$ARGS.named.bigval` and bare `$bigval`,
  asserting both resolve non-null and byte-equal to the source payload.

No other file was edited. `meta-builder-agent.md`'s Stage 6 template needed no change — the
`$ARGS.named` reader audit (below) found no reader currently bound through a spillable path.

## Decisions

- Implemented candidate (a) from the dispatch's design question: made the spill genuinely
  transparent via an additive `$ARGS.named + {...}` shadow-merge, rather than narrowing the
  header's claim (candidate b) or converting the silent null into a loud refusal (candidate c).
- The Scope Hypothesis's contingency case (a parallel case in `test-state-write-spill-names.sh`)
  did not fire: Case H alone proved the fix red-then-green, so that suite was left unmodified.
- `$ARGS.named` reader audit (`grep -rl '\$ARGS\.named' agent-system/extensions/core`), 7 files,
  per-file verdict — none bind the field they read through a spillable path:
  - `orchestrate-cycle-plan.sh` — `--arg`-only bindings.
  - `skill-fix-it/SKILL.md` — `--arg`-only bindings.
  - `meta-builder-agent.md` (Stage 6 template) — binds `slug`/`title`/`desc`/`topic` with `--arg`
    (never spills); `route_verdict`/`route_verdict_history_entry` bound via the separate
    `--route-verdict-creation` synthesis path, not `--arg`/`--argjson`/`--argjson-file`.
  - `task.md` / `skill-spawn/SKILL.md` — `--route-verdict-creation`'s own direct
    `JQ_ARGS+=(--argjson ...)` append bypasses this spill mechanism entirely; explicitly declared
    a non-goal in the plan.
  - Three hardcoded audit-evidence-gate `--slurpfile` call sites inside `state-write.sh` itself —
    internal, not caller-facing `$ARGS.named` readers; explicitly declared a non-goal.

## Plan Deviations

- None (implementation followed plan).

## Reasoned Exclusion (carried from the plan, not a deviation)

The `context/patterns/jq-escaping-workarounds.md` documentation addition the research recommended
was excluded: editing it would move its coupled `index-entries.json` `line_count`, and that file
was already uncommitted-dirty from a foreign (concurrent-session) edit before this task began, so
staging it would pull an unrelated hunk into this task's commit. Recorded as a follow-up.

## Verification

- Build: N/A (shell scripts, no build step).
- Tests: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-state-write-large-payload.sh` from the SOURCE STORE — before the fix: 8 passed, 1 failed
  (Case H failed: `.named_check` did not match the source payload, confirming the bug red); after
  the fix: 9 passed, 0 failed (all cases including H green).
- Shellcheck (gate 22, `lint-shellcheck.sh --verbose`) over both changed files: 0 findings.
- `deploy-headless.sh`: exit 0, 43 checks, 0 failures, `RESULT=landed_verify_clean`.
- Deployed-file read-back: direct `grep` over `.claude/scripts/state-write.sh` confirms the
  "Shadow-merge:" comment and merge clause are present post-deploy.
- Deployed-path smoke test: against a disposable scratch-directory copy of `specs/state.json`
  (`--state-file`, never the live file, no real task number allocated), invoked the deployed
  `state-write.sh` with `meta-builder-agent.md`'s exact Stage 6 filter text and a 150,000-byte
  JSON-string description spilled via `--argjson-file desc <file>`. Exit 0; the written
  `description` field was confirmed non-empty and byte-equal to the payload. (Substitution note:
  the file passed to `--argjson-file` must itself be valid JSON for jq's `--slurpfile` — a raw
  unquoted string fails with "Bad JSON in --slurpfile"; the payload was wrapped with `jq -Rs .`
  first.)
- Scoped touched-path discharge (Batch Gate Deferral): `verify-touched.sh --task-dir ... ` over
  the two changed source-store paths selected 35 suites; 34 passed, 1 failed (NEW):
  `test-manifest-scripts-sync.sh`. Confirmed by direct read of its FAIL output to be caused
  solely by the pre-existing dirty `manifest.json` declaring
  `scripts/tests/test-validate-load-generator.sh` as tracked when it is actually untracked (a
  concurrent session's in-flight file, already named in this dispatch's Dirty Tree Warning) —
  unrelated to this task's edits, not fixed here, out of this task's `file_scope`. The complete
  gate set remains deferred to the orchestration's once-per-batch close.
- Every changed file confirmed a source-store path (`agent-system/extensions/core/**`); no
  `.claude/**` file was hand-authored (`.claude/` is gitignored, confirmed via `git check-ignore`).

## Impacts

- `state-write.sh` is the system's single mutex-guarded `specs/state.json` writer; this closes
  the third defect in its spill mechanism (the first two: a counter-advance bug collapsing every
  `--argjson-file` binding onto the same key; the audit-evidence gate's own internal `--slurpfile`
  calls bypassing the spill it implements for callers). All three failed open with exit 0.
- Any future caller reading a spilled binding through `$ARGS.named.NAME` now resolves correctly,
  identically to the bare `$NAME` form, with no change required to the caller's own flags.
- The merge is additive: the pre-existing `__spill_N` private keys remain visible in `$ARGS.named`
  alongside the public names — noted in the corrected header comment as an already-existing
  surface, relevant only to a future caller that iterates `$ARGS.named | keys` expecting a closed
  set.

## Follow-ups

- Document the shadow-merge mechanism in `context/patterns/jq-escaping-workarounds.md` (excluded
  here per the Reasoned Exclusion above, due to the coupled generated `index-entries.json`
  surface being pre-dirty from an unrelated concurrent edit).
- `test-manifest-scripts-sync.sh`'s failure (pre-existing, unrelated to this task) should be
  resolved by whoever owns the concurrent-session edit that left
  `agent-system/extensions/core/scripts/tests/test-validate-load-generator.sh` untracked while
  `manifest.json` already declares it.

## References

- Plan: `specs/819_argjson_spill_breaks_args_named_readers/plans/01_argjson-spill-args-named.md`
- Research: `specs/819_argjson_spill_breaks_args_named_readers/reports/01_argjson_spill_args_named.md`
- Handoffs: `specs/819_argjson_spill_breaks_args_named_readers/handoffs/phase-1-handoff-20261213T143009Z.md`,
  `specs/819_argjson_spill_breaks_args_named_readers/handoffs/phase-2-handoff-20261213T151500Z.md`
