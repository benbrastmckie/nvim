# Implementation Summary: Task #811

- **Task**: 811 - Offload authorization over ceiling local fallback
- **Status**: [COMPLETED]
- **Started**: 2026-12-11T19:30:00Z
- **Completed**: 2026-12-11T21:00:00Z
- **Effort**: 1.6 hours
- **Dependencies**: None
- **Artifacts**: plans/01_over-ceiling-local-fallback-reconciliation.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Reconciled the cloud offload authorization ladder's over-ceiling arm with the standing
cloud-default/local-fallback ruling: the ladder previously forbade a local solve outright as a
"remedy" for an over-ceiling estimate, contradicting the operator policy that treats local as a
permitted, named, announced fallback. Amended the ladder note and its two registration
descriptions, the dispatch builder's rendered resolved-site branches, and the suite pinning that
render, then redeployed so the amended text reaches a live dispatch.

## What Changed

- `agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md` —
  rewrote the over-ceiling arm (`record-candidate` mandatory, then EITHER park with a blocking
  `user_decision` OR fall back to local on one of four admitted reasons, announced); rewrote the
  closing paragraphs to name three escapes instead of two and replace the absolute "neither
  escape is a silent agent-side fallback" claim with the narrower true one; added a fourth
  "Three/Four surfaces carry it" entry for a plan's per-phase solving-site annotation, stating
  its precedence and that no code enforces it; left the spending-invariant sentence byte-identical.
- `agent-system/extensions/solver/README.md` — rewrote the note's registration description and
  review-conclusion cell to match the amended content (four surfaces, the candidate-record-then-
  park-or-fall-back shape) instead of the retired forbidding language.
- `agent-system/extensions/solver/index-entries.json` — rewrote the note's `summary` to match,
  and updated `line_count` from 129 to 153.
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` — rewrote the resolved-
  `cloud` arm's over-ceiling render line to match the amended ladder, and added the precedence
  sentence (a plan may override the resolved site for itself alone, by explicit statement only)
  to both the resolved-`cloud` and resolved-`local` arms. The unresolved arm and the
  `--solve-local` arm are untouched.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` — replaced
  Group 31 Case 5's retired-wording assertion with assertions pinning the admitted-reason
  phrase, the announcement requirement, the retained `record-candidate` call, and the precedence
  sentence; added a new Case 5b covering the resolved-`local` arm's precedence sentence. Case 6's
  byte-identity fixture is untouched.

## Decisions

- **Precedence**: the dispatch block's resolved policy site governs; a plan's per-phase
  annotation is a fourth surface that overrides it for one phase only when that phase states its
  site explicitly (never by silence/omission), and a `local` override under a `cloud` default
  must name one of the four admitted reasons and record the fallback. No code enforces this —
  the dispatch builder never reads plan content.
- Both resolved arms (`cloud` and `local`) carry the precedence sentence, not just the one most
  directly touched by the over-ceiling amendment, to avoid reproducing the same documentation
  gap in mirror form on the untouched arm.
- Declaration-side enforcement (a per-phase `**Solving Site**` plan-format field, a
  `solver-offload-ledger.sh` local-fallback subcommand, and its call site) is left as a
  recommended follow-on task rather than built here — see Follow-ups.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A (no compiled artifact)
- Tests: Passed — `test-orchestrate-build-dispatch.sh` (Case 5/5b/6 all pass); the Phase 1
  (28-suite), Phase 2 (9-suite), and Phase 3 scoped `verify-touched.sh` (36-suite) selector-
  resolved runs each report `0 NEW` failures against the standing baseline. The one recurring
  failure across all three runs, `test-gate-cache-equivalence.sh` (a 600s per-suite timeout on
  its own cache-equivalence harness), is a pre-existing, baseline-expected flake unrelated to
  this task's edits — every one of its own sub-case assertions passed before the harness-level
  timeout fired.
- Files verified: Yes — deployed `.claude/context/project/solver/domain/offload-authorization.md`
  and `.claude/scripts/orchestrate-build-dispatch.sh` are byte-identical to the source store;
  `.claude/context/index.json`'s `line_count` for the note is 153, matching source `wc -l`.
- `grep -c` on the invariant sentence returns 1 (byte-identical); `grep -rn "not the remedy"` and
  `grep -n "solve locally instead"` return no hits in any of the five edited files.

## Impacts

- A solver or lean4 agent whose dispatch resolves a `cloud` default solving site, and whose
  estimate exceeds the authorized ceiling, is now told it may take an announced, reasoned local
  fallback instead of being parked unconditionally — closing the contradiction between the
  ladder's documentation and the operator's standing cloud-default/local-fallback policy.
- A plan author now has a documented (though unenforced) convention for overriding the resolved
  site per-phase, with the precedence and the local-under-cloud admitted-reasons requirement
  stated in both the domain note and the rendered dispatch text.

## Follow-ups

- Build declaration-side enforcement as its own task: a per-phase `**Solving Site**` plan-format
  field (advisory-first rollout, mirroring `**Verification Tier**`'s own precedent) so an
  unannotated `local` phase under a `cloud` default surfaces as a format finding rather than
  silent precedence; and a `solver-offload-ledger.sh` local-fallback subcommand plus its call
  site, so a local fallback's reason lands a ledger row and is visible after the fact. This task
  deliberately scoped that out as new plumbing and new tests, a different class of work from the
  wording reconciliation done here.
- During Phase 3's redeploy, `deploy-headless.sh`'s bundled fast-gate verification reported a
  transient manifest content-diff failure on `cloud-offload.md`, attributable to sibling task
  807's concurrent, uncommitted in-flight edit to that file (confirmed via `git status`/`diff`
  and its declared territory), not to this task's edits; this task's own touched files were
  independently confirmed byte-identical deployed-vs-source, and the scoped `verify-touched.sh`
  discharge was used instead of relying on the bundled full fast-gate result.

## References

- Plan: `specs/811_offload_authorization_over_ceiling_local_fallback/plans/01_over-ceiling-local-fallback-reconciliation.md`
- Report: `specs/811_offload_authorization_over_ceiling_local_fallback/reports/01_offload-authorization-over-ceiling-local-fallback.md`
