# Implementation Summary: Task #518

- **Task**: 518 - handoff_blockers_admission_contract_at_authoring_sites
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T22:04:00Z
- **Completed**: 2026-12-01T09:20:00Z
- **Effort**: ~5.5 hours
- **Dependencies**: 435 (completed), 472 (completed), 473 (completed)
- **Artifacts**: plans/01_handoff-blockers-admission-contract.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Every handoff-authoring agent contract carried an anti-omission instruction about `blockers[]`
("write both every time") with no admission criterion -- the exact hole that once admitted a
resolved retrospective note into `blockers[]` and stranded a task at human escalation. This
implementation extends the existing boilerplate paragraph at all 44 measured handoff-authoring
sites with a canonicalized admission criterion and continuation-on-partial statement, adds a
derived-population presence lint plus its fixture suite so the 44 copies cannot silently decay,
and reconciles the `--hard`-only wrap-up contract's blocked-versus-partial subsection to explain
the routing mechanism instead of presenting an internally-contradictory template.

## What Changed

- `agent-system/extensions/core/context/contracts/handoff-blockers-admission.md` -- new canonical
  fragment: the admission criterion, the continuation-on-partial statement, the routing
  asymmetry, the Classification Rule, and the recorded no-mechanical-guard decision (acceptance
  item 4).
- 44 handoff-authoring agent files across `agent-system/extensions/*/agents/*.md` -- each
  received the identical canonical paragraph, inserted immediately after the existing
  `summary`/`blockers`-boilerplate paragraph via an idempotent scratchpad script; byte-identical
  across all 44 (one distinct sha256 hash); no existing paragraph variant (41 short, 2
  element-shape-extended, 1 reflowed) was disturbed.
- `agent-system/extensions/core/context/contracts/wrap-up.md` -- the
  `### \`blocked\` vs. \`partial\`-with-\`blockers\`` subsection rewritten to state the routing
  mechanism (continuation pointer tested first; its absence, not `blockers[]`'s presence, causes
  `needs_human` routing) and to stop instructing withholding `continuation_path`, which
  contradicted two other statements in the same file; now cross-references the new fragment for
  the asymmetry.
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` -- new Check O
  (`check_o_handoff_blockers_admission_presence`): fails when a derived handoff writer's bounded
  handoff-writing section lacks the canonical admission paragraph. Reuses Check J's population
  derivation and exclusion array; extracts its anchor from the fragment at runtime via `grep -F`.
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts-blockers-admission.sh` --
  new fixture suite, 6 cases across 3 isolated scratch trees (PASS-inside-section,
  FAIL-missing, FAIL-outside-section, skip-non-writer, FAIL-missing-fragment,
  FAIL-anchor-less-fragment).
- `agent-system/extensions/core/scripts/tests/suite-selection-noclass.data` -- added the new
  suite to the `agent-system/extensions/*/agents/*.md` row's lint list.
- `agent-system/extensions/core/index-entries.json` -- corrected the stale `line_count` for
  `contracts/wrap-up.md` (256 -> 278); added a new index entry for
  `contracts/handoff-blockers-admission.md`.
- `agent-system/extensions/core/manifest.json` -- registered the new fixture suite in
  `provides.scripts`.
- Deployed `.claude/**` tree regenerated via `deploy-headless.sh` (two runs: the first surfaced
  the manifest/index registration gaps above, the second landed clean).

## Decisions

- Chosen approach: (A) prose at every site, canonicalized as a fragment and guarded by a
  presence lint -- not (B) centralize-then-point (rejected: no file is loaded by all 44 writers)
  or (C) a mechanical admission guard (rejected: blocking-ness is semantic, not syntactic --
  the observed stranding entry was a well-formed object whose own text ended "No blocker
  prevents resuming phases 4-8", textually indistinguishable from a live blocker).
- No mechanical check inspects any `blockers[]` entry's content for blocking-ness; recorded
  explicitly in the fragment's own "Acceptance Item 4" section, with the worked counterexample.
- `validate-handoff.sh` Check 5's non-fatal WARN on an absent `continuation_path` is reaffirmed
  as a deliberate ruling (per 472's closed verdict), not reopened.
- The internal contradiction in `wrap-up.md` (the field-list bullet and the Continuation Handoff
  Markdown section both implying `continuation_path` is always set on `partial`/`blocked`, while
  the old subsection instructed withholding it for the external-blocker case) is resolved by
  reframing the external-blocker case's absent pointer as a natural consequence of there being no
  next action to point to, rather than editing the two surrounding sections.

## Plan Deviations

- Phase 4: while verifying via `verify-touched.sh`'s selected suite set, a stale
  `index-entries.json` `line_count` for `contracts/wrap-up.md` (introduced by Phase 3's edit) was
  found and fixed immediately via `generate-context-line-counts.sh --write`, rather than deferred
  -- an idempotent, source-store-only, deploy-independent correction with no risk.
- Phase 5: building the anchor-less-fragment fixture case surfaced a latent `set -e`/`pipefail`
  crash in Check O's own anchor-extraction line (shared, unexercised-in-production, with Checks
  C and L's identical unguarded pattern). Fixed with a trailing `|| true` in Check O; C and L are
  left unfixed (out of this task's Files to modify) and the shared defect is recorded as a
  separate, non-blocking finding for a future task.
- Phase 6: the first `deploy-headless.sh` run returned `landed_verify_red` over two genuine
  registration gaps for this task's own new files (manifest.json `provides.scripts`,
  `index-entries.json` Rule S). Both fixed before the second, genuinely-final deploy run, which
  landed clean. No source-store edit followed that final run.

## Verification

- Build: N/A (shell/markdown contract edit)
- Tests: `lint-agent-contracts.sh` exits 0, 452 passed / 12 warnings / 0 failed (baseline
  407/12/0 plus 44 new Check O PASS lines + 1 summary line); negative control run live
  (temporarily removed the paragraph from one agent file, confirmed a named `[FAIL]`, restored
  to byte-identical, reconfirmed exit 0); the four pre-existing sibling lint suites all green at
  their exact baselines (61/0, 9/0, 6/0, 6/0); the new fixture suite 6/0;
  `test-suite-selection-data-shape.sh` 12/0; deployed-copy lint also exits 0, 452/12/0.
- Files verified: Yes -- all 44 sites carry the anchor (one distinct hash), `wrap-up.md`
  cross-references the fragment, the deployed tree carries the fragment and all 7 deployed
  handoff-writing agents belonging to this repo's 9 loaded extensions.

## Impacts

- Every standard-mode handoff-authoring dispatch across the 44 edited agent files now states,
  at the point of writing, that `blockers[]` is length-counted and that a resolved note belongs
  in `summary` -- closing the gap that the originally-observed and the independently-reproduced
  second strand both exploited.
- A future drift (an agent losing the paragraph, or a new handoff writer never gaining it) now
  fails `lint-agent-contracts.sh` loudly via Check O, rather than silently decaying the way the
  original anti-omission-only paragraph did.
- `wrap-up.md`'s `--hard`-only blocked-vs-partial guidance no longer reads as a template for the
  exact shape that caused the original strand.

## Follow-ups

- The latent `set -e`/`pipefail` crash in Checks C and L's anchor-extraction pattern (identical
  to the one fixed in Check O) is unfixed and recorded as a non-blocking finding; a future task
  could add the same `|| true` guard to both.
- 472's own three-site subset of this paragraph (general-implementation-agent.md,
  lean-implementation-agent.md, lean-implementation-hard-agent.md) and this record's 44-site
  sweep both now carry the paragraph; no further reconciliation is needed since 472 is closed
  and this record's population included those sites already.

## References

- Plan: `specs/518_handoff_blockers_admission_contract_at_authoring_sites/plans/01_handoff-blockers-admission-contract.md`
- Report: `specs/518_handoff_blockers_admission_contract_at_authoring_sites/reports/01_handoff-blockers-admission-contract.md`
- Fragment: `agent-system/extensions/core/context/contracts/handoff-blockers-admission.md`
- Lint: `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh`
- Fixture suite: `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts-blockers-admission.sh`
