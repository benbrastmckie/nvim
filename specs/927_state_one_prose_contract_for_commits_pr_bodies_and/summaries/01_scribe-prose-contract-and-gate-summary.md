# Implementation Summary: Task #927

- **Task**: 927 - State one prose contract for commits, PR bodies, and comments; check the message text mechanically
- **Status**: [COMPLETED]
- **Started**: 2026-12-25T00:00:00Z
- **Completed**: 2026-12-25T03:15:00Z
- **Effort**: ~3 hours
- **Dependencies**: None
- **Artifacts**: plans/01_scribe-prose-contract-and-gate.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Established `context/contracts/scribe-prose.md` as the single owner of what an agent may write
as a commit message, a PR/MR body, and a PR/review/issue comment; repointed the three existing
restatements (`rules/git-workflow.md`, `context/standards/git-workflow-narrative.md`,
`skills/skill-git-workflow/SKILL.md`) to it; and wired a new commit-message BLOCKING/ADVISORY
gate (V16) into both `scripts/git-commit-scoped.sh` and the bare-`git commit` bypass hook
(`hooks/guard-commit-citations.sh`), measured to zero false refusals against the real commit
history before shipping.

## What Changed

- `agent-system/extensions/core/context/contracts/scribe-prose.md` — new contract (210 lines):
  three subsections (commit message, PR/MR body, PR/review/issue comment), every rule tier-labelled
  BLOCKING or ADVISORY.
- `agent-system/extensions/core/index-entries.json` — new `contracts/scribe-prose.md` entry;
  `line_count` corrected twice as the contract's own text changed; the narrative entry's summary
  and `line_count` updated.
- `agent-system/extensions/core/rules/git-workflow.md`, `context/standards/git-workflow-narrative.md`,
  `skills/skill-git-workflow/SKILL.md` — message-shape tables/prose replaced with pointers to the
  contract; `git-workflow.md` keeps only what it itself owns (timing, staging scope, git safety).
- `agent-system/extensions/core/scripts/lib/scribe-prose-patterns.sh` — new shared library:
  subject-shape/length checks, the Session-trailer check (BLOCKING format-if-present, ADVISORY
  presence — see Decisions), the attribution-trailer checks (BLOCKING format-if-present, ADVISORY
  pairing), and the `scribe_validate_message` aggregator.
- `agent-system/extensions/core/scripts/tests/test-scribe-prose-patterns.sh` — new 15-case suite;
  `scripts/tests/suite-classification.data` — new row.
- `agent-system/extensions/core/manifest.json` — registered both new files in `provides.scripts`
  (a Phase 3 gap self-caught by Phase 4's own verification).
- `agent-system/extensions/core/scripts/git-commit-scoped.sh` — new V16 step (exit code 12,
  documented in the header's exit-code contract) validating `$full_message` immediately before
  the `git commit` call.
- `agent-system/extensions/core/hooks/guard-commit-citations.sh` — new scan target 3, extracting
  and validating the `-m`/`--message` text from the raw command (supporting both the plain-quoted
  and the harness's own heredoc commit-message form), independently fail-open.
- `agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh`,
  `scripts/tests/test-guard-commit-citations.sh` — new dedicated V16 cases, plus every
  pre-existing fixture message fixed to conform (88 and several literals respectively).
- Seven further test suites, none in the plan's own declared `Files to modify` list, fixed
  forward after their own runs revealed they would otherwise ship broken by this change:
  `test-orchestrate-unwind-dispatch.sh`, `test-slice-series.sh` (git extension),
  `test-git-commit-phase.sh`, `test-orchestrate-conclusion-aggregate.sh`,
  `test-orchestrate-conclusion-roadmap.sh`, `test-orchestrate-cycle-plan.sh`,
  `test-orchestrate-cycle-postflight.sh` — each either missing the new
  `scripts/lib/scribe-prose-patterns.sh` fixture dependency, carrying non-conforming literal
  `--message` fixture text, or (for two of them) a pre-existing, unrelated gap in a sibling
  task's (918's) same-day V15 addition that was blocking the same fixture regardless of V16.
- `specs/927_.../records/verify-deploy-baseline.md`,
  `specs/927_.../records/false-refusal-measurement.md` — pre-change baseline (deferred to the
  batch close per this dispatch's own Batch Gate Deferral directive, with a fast-gate addendum
  trail) and the authoritative false-refusal measurement (13,641 conforming subjects, zero
  refusals across every BLOCKING rule).

## Decisions

- BLOCKING subject shape is deliberately loose on the digit/phase grammar (task-scoped: "task",
  a digit before the first colon, non-empty text after) rather than pinned to an exact pattern —
  the real historical range (multi-task lists, ranges, OpenCode `OC_{N}` ids, phase/sub-phase
  suffixes) is wide and growing; a tighter rule would refuse real, intentional subjects.
- The Session-trailer's PRESENCE is ADVISORY, not BLOCKING, contrary to the task description's
  "mandatory Session: trailer" framing — measured at ~400 of 13,638 conforming-subject historical
  commits carrying no Session: line at all (commits made through one of the other six
  git-management surfaces, or directly by a human). Format-if-present stays BLOCKING.
- Attribution-trailer PAIRING is ADVISORY, not required — measured ~3,958 of 4,522+566
  occurrences carrying exactly one of the two (OpenCode's own `Co-Authored-By:` has no
  `Claude-Session:` at all). Each line's own shape, if present, stays BLOCKING.
- Subject-length bound: 500 characters, derived from the measured distribution (p50=54, p90=82,
  p99=112, max=412), comfortably above the real maximum rather than a conventional 50/72 rule.

## Plan Deviations

- **Task 3.1** altered: the "mandatory Session: trailer" framing was corrected to ADVISORY
  presence / BLOCKING format-if-present during Phase 1 contract authoring (see Decisions).
- **Tasks 5.2/5.4 and 6.3** (follow-up, not plan-numbered): fixed forward 7 test suites outside
  the plan's declared `Files to modify` list — 2 in Phase 5, 5 more found by a comprehensive
  repo-wide sweep in Phase 6 — all genuinely needed for the suite battery to stay green with V16
  wired in; see the phase progress files' `deviations` arrays and the issue log's recorded "win"
  entries for the full root-cause trail on each.

## Verification

- Build: N/A (meta task)
- Tests: Passed — every suite this task touched or fixed is green against both source store and
  the final redeployed tree (142, 24, 87, 748, 510, 21, 291, 107, 11, 15 cases across the various
  suites; 0 failures).
- Files verified: Yes
- Gate battery: identical to the Phase 1 pre-change baseline (`verify-deploy.sh` 3/43 FAIL,
  byte-identical gate names and findings: `translation` extension x3, `skill-typst-research`
  x1) — no new findings. Full evidence trail in `records/verify-deploy-baseline.md` (5 addenda).
- False-refusal measurement: zero refusals across every BLOCKING rule against 13,641 conforming
  historical subjects (`records/false-refusal-measurement.md`).
- Live demonstration: both the scoped primitive and the bare-`git commit` bypass hook, against
  the final deployed tree, refuse a non-conforming message with a named BLOCKING reason and
  accept a conforming one (observed directly in a scratch repo, not inferred).

## Impacts

- Every future commit (through the primitive or a bare `git commit`) is now validated for
  message shape, length, and trailer format against one named contract.
- The three surfaces that used to restate commit-message conventions now point at one place,
  closing the staleness this task's research found (the System Operations table was missing two
  live prefix families before this task).
- Seven test suites this task does not own gained the `scribe-prose-patterns.sh` fixture
  dependency (and, for two of them, the pre-existing `check-staged-citations.sh` V15 dependency
  they were already missing) — any FUTURE suite that builds its own git-commit-scoped.sh fixture
  will need the same dependency, a fact now demonstrated by this task's own experience rather
  than merely asserted.

## Follow-ups

- None required for this task's own DONE WHEN clause. Noted, not actioned (explicitly out of
  scope): the `translation` extension's incomplete manifest (missing `port-research-agent.md`/
  `port-implementation-agent.md`/`scripts/translation-verify.sh`) and `skill-typst-research/
  SKILL.md`'s missing `## MUST NOT (Postflight Boundary)` section — both pre-existing, unrelated,
  and already present in the Phase 1 baseline; see the issue log for the recorded observations.

## References

- `specs/927_state_one_prose_contract_for_commits_pr_bodies_and/plans/01_scribe-prose-contract-and-gate.md`
- `specs/927_state_one_prose_contract_for_commits_pr_bodies_and/reports/01_scribe-prose-contract-research.md`
- `specs/927_state_one_prose_contract_for_commits_pr_bodies_and/records/verify-deploy-baseline.md`
- `specs/927_state_one_prose_contract_for_commits_pr_bodies_and/records/false-refusal-measurement.md`
- `agent-system/extensions/core/context/contracts/scribe-prose.md`
