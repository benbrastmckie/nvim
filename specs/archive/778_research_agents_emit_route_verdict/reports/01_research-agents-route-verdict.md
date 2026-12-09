# Research Report: Research Agents Emit a Route Verdict

**Task**: 778 - Every research round ends with a calibrated route verdict
**Started**: 2026-12-06T18:47:00Z
**Completed**: 2026-12-06T19:40:00Z
**Effort**: medium (research round)
**Dependencies**: Task 777 (route-verdict vocabulary/storage/validation contract — COMPLETED)
**Sources/Inputs**: Codebase exploration (agent-system/extensions/core/**, agent-system/extensions/*/agents/**), git history, no web search needed (fully internal meta-architecture task)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- `context/contracts/route-verdict.md` and `scripts/lib/route-verdict-vocabulary.sh` already
  exist (landed by task 777) and fully define the two closed verdict sets, the `next` payload
  shape, and the `hold_until` condition vocabulary. `return-metadata-file.md`'s `### next
  (optional)` section already documents the field end to end. **None of this is wired to any
  agent**: no research agent definition mentions `next`, `route-verdict.md`, or any rubric, and
  `validate-return-meta.sh`'s Check 7 treats `next`'s absence as an unconditional pass for every
  phase and status. This task's job is exactly the two things task 777 deliberately left open.
- `context/contracts/research-route-rubric.md` — the shared rubric file the task description
  names — **does not exist yet**. It must be authored fresh; nothing to merely reference exists.
- There are exactly **21** research-agent definitions under `agent-system/extensions/*/agents/`
  matching `*research*agent.md` (confirmed by direct glob, not assumed): `general-research-agent`
  plus 20 extension agents across cslib, epidemiology, formal (×4), founder, latex, lean, nix,
  nvim, present, python, rust, typescript, typst, web, z3, books. All 21 need the same two-piece
  edit: a rubric reference, and a Stage-7/return-contract requirement to emit `next`.
- A near-identical fan-out already happened for a different contract (the dispatch-freshness
  precheck paragraph, landed uniformly across the same 21-plus-implementation-agent set) and for
  the bounded-wait research-agent contract bullet, both tracked by curated arrays plus a
  completeness check inside `scripts/lint/lint-agent-contracts.sh`. That script is the natural
  home for a mechanical, lint-time check of this task's rubric-reference requirement, mirroring
  its existing `check_m_bounded_wait_research_contract_bullet` /
  `check_n_curated_array_completeness` pair exactly.
- The task's own "grace mode" allowance should be built on an **existing, already-wired
  precedent**: `return-meta-status-vocabulary.sh`'s two-tier model, where a `manifest.json`
  declares an extension-local exception registered in one place and read by the validator. A
  parallel `manifest.json` key (e.g. `route_verdict_next_grace: true`) for an extension not yet
  updated is the natural analogue, rather than inventing a new mechanism.
- Recommended route verdict: **`phased_plan`**. The work is mechanical per-file but spans 21
  agent files plus one new contract file plus a validator behavior change plus new fixtures plus
  a redeploy, with a hard ordering dependency (rubric must exist before any agent references it;
  the validator's reject-on-absence behavior must not go live before most/all agents already
  emit `next`, on pain of breaking every in-flight research dispatch system-wide — a
  shared-territory, high-blast-radius risk that argues for a late, careful validator phase and an
  explicit grace list rather than a single flag-day cutover).

## Context & Scope

Researched what currently exists for the route-verdict machinery (contract, vocabulary library,
validator, fixtures — all from task 777), what is genuinely new work for this task (the rubric
file, the per-agent wiring, the validator's presence requirement, the grace mechanism, and new
fixtures), and what precedent exists in this codebase for fanning an identical small edit out
across the same 21-file research-agent population. Scope was bounded to the source store
(`agent-system/extensions/core/**` and the 15 other extensions' `agents/` directories) per the
dispatch's own instruction; no deployed `.claude/**` file was proposed as an edit target.

## Findings

### Codebase Patterns

**What task 777 already built (do not re-derive):**
- `agent-system/extensions/core/context/contracts/route-verdict.md` — the two closed sets
  (5 research-round values: `needs_more_research`, `implement_direct`, `light_plan`,
  `phased_plan`, `divide`; 6 plan-round values), the `{verdict, rationale, evidence[],
  condition?}` payload shape, the `hold_until` condition vocabulary (5 kinds), the SF-1 mapping
  table, and the verdict-history bound (10 entries, trimmed).
- `agent-system/extensions/core/scripts/lib/route-verdict-vocabulary.sh` — the sole executable
  anchor (`ROUTE_VERDICT_RESEARCH_VALUES`, `ROUTE_VERDICT_PLAN_VALUES`,
  `is_route_verdict_value_for_phase`, `route_verdict_hold_condition_shape_ok`).
- `context/formats/return-metadata-file.md`'s `### next (optional)` section — fully documents
  the field, its producer ("any research or plan agent... No agent is wired to emit this key
  yet"), and its consumer chain into `specs/state.json`'s `route_verdict`/`route_verdict_history`.
- `scripts/validate-return-meta.sh`'s Check 7 (lines ~389-454) — shape-validates `next` **when
  present**, including the wrong-set rule and `hold_until` condition shape, but explicitly
  documents absence as "a pass, changing nothing" for both research and plan phases
  unconditionally. This is the exact behavior this task must change for the research phase.
- `scripts/tests/test-validate-return-meta.sh` cases 23-32+ already exercise every research-set
  and plan-set value, the wrong-set rejection, and all five `hold_until` condition kinds — but
  only for the **presence** path. There is no fixture today for "research phase, status
  researched, `next` absent" (which should newly fail) nor for the grace-mode exemption (which
  should newly pass despite absence).

**What is genuinely missing (this task's own scope, confirmed absent):**
- `context/contracts/research-route-rubric.md` does not exist anywhere in the source store
  (`find` across `agent-system/` returns nothing). It must be authored new, alongside
  `route-verdict.md` in `context/contracts/`.
- No agent file (`grep -rl "route-verdict.md"` and `grep -rl "next"` scoped to the `next`-field
  sense across all `agents/*.md`) references the contract or the rubric. `general-research-agent.md`
  Stage 7 ("Write Metadata File") lists `status`, `findings_count`, `memory_candidates`,
  `artifacts`, `dispatch_seq`, `claim_invalidations` — no `next`.
- `scripts/validate-return-meta.sh` has **no agent-identity-aware logic at all** today — no
  `metadata.agent_type` branch, no manifest lookup beyond the status-vocabulary check. Any grace
  mechanism is new.

**The exact population needing the fan-out (enumerated from disk, not assumed):**
```
books/agents/books-research-agent.md
core/agents/general-research-agent.md
cslib/agents/cslib-research-agent.md
cslib/agents/pr-review-research-agent.md
epidemiology/agents/epi-research-agent.md
formal/agents/formal-research-agent.md
formal/agents/logic-research-agent.md
formal/agents/math-research-agent.md
formal/agents/physics-research-agent.md
founder/agents/deck-research-agent.md
latex/agents/latex-research-agent.md
lean/agents/lean-research-agent.md
nix/agents/nix-research-agent.md
nvim/agents/neovim-research-agent.md
present/agents/slides-research-agent.md
python/agents/python-research-agent.md
rust/agents/rust-research-agent.md
typescript/agents/typescript-research-agent.md
typst/agents/typst-research-agent.md
web/agents/web-research-agent.md
z3/agents/z3-research-agent.md
```
21 files total, confirmed via `find agent-system/extensions -path '*/agents/*research*agent.md'`.
This glob is already load-bearing elsewhere in the codebase (see next finding), so reusing it
rather than inventing a second enumeration keeps the curated-array/completeness-check pattern
single-sourced.

**Direct precedent for the exact kind of fan-out this task needs**, both already landed and
tested:
1. Commit `ae3f64415` ("task {N} phase 4: uniform agent-file fan-out" — a prior series task)
   inserted the identical two-line dispatch-freshness-precheck paragraph into all 21 research
   agents plus every implementation agent, in one mechanical pass — proof this shape of edit is
   routine at this file count.
2. `scripts/lint/lint-agent-contracts.sh`'s `check_m_bounded_wait_research_contract_bullet` /
   `BOUNDED_WAIT_RESEARCH_IN_SCOPE_RELATIVE_PATHS` (9 in-scope files) paired with a documented,
   reasoned exclusion list (12 files, each with its own cited reason — e.g. `lean-research-agent.md`
   uses a separate sanctioned bounded-wait idiom; several others use a Bash grant that makes the
   generic bullet inapplicable) and `check_n_curated_array_completeness`, which fails if a file
   matching the glob is in neither the in-scope array nor the recorded-exclusion array. This is
   the single closest structural precedent in the codebase for "every research agent must carry
   bullet X, with named, documented exceptions" — exactly this task's DONE WHEN clause. The next
   available check slot in that file is `check_q_*` (checks a-p are taken; o and p are the most
   recent).
3. `scripts/lib/return-meta-status-vocabulary.sh`'s two-tier model — a canonical fixed list plus
   per-extension registration via `manifest.json`'s `return_meta_terminal_statuses` object, read
   by `validate-return-meta.sh`'s Check 2 — is the existing precedent for "validator accepts a
   deviation only when an extension has explicitly registered it," which is structurally what
   this task's grace mode needs (an extension that has not yet updated its research agent
   declares that fact in its own manifest rather than the validator silently special-casing it by
   hardcoded name).

**Validator enforcement mechanics observed** (`validate-return-meta.sh` Check 6, the
`partial_progress` conditional-presence check, lines ~344-386): this is the only existing
precedent in this file for a status-conditioned *required* field (as opposed to Check 7's
presence-optional shape check). It uses unconditional `log_fail` (strict exit code), with
downgrading to advisory-only handled entirely at the **call site**
(`orchestrate-cycle-postflight.sh`'s WORK (l) probe, which greps the validator's output for
`partial_progress`-specific `[FAIL]` lines and emits a `WARN:` rather than branching on the
validator's aggregate exit code). This confirms two independently viable designs for the new
"`next` required on a research return" check, and the DONE WHEN clause's own phrasing
("validators reject... a grace mode that warns rather than fails is allowed... named and
documented") maps onto whichever one keeps the *validator's own* exit code strict for every
in-scope agent, while the grace list is a small, explicit, named exception baked into the
validator itself (or sourced from manifest.json per finding 3 above) — not a blanket
call-site downgrade, which would silently suppress the requirement for every agent rather than
only the named stragglers.

**Which status value gates the new requirement.** `general-research-agent.md`'s Stage 7 writes
`status: "researched"` on a complete round; `partial`/`failed` are the incomplete/error paths. A
`next`-required check should fire only when `dispatch_phase == "research"` **and**
`status == "researched"` — mirroring `landing_target`'s own documented (though not yet
validator-enforced) `Include if: status is "researched"` condition in
`return-metadata-file.md` — not on every research-phase return regardless of status. A `partial`
return (context-exhaustion handoff) or a `failed` return has no completed round to attach a
verdict to.

### External Resources

None consulted — this is a fully internal meta-architecture task with no external library,
API, or published-spec dependency. All evidence is first-party (this repository's own source
store, contracts, scripts, and git history).

### Generated/Derived Companion Surfaces

None identified. `specs/TODO.md` (generated from `specs/state.json`) is untouched by this task's
scope. `index-entries.json` is hand-maintained (no generator script found under
`agent-system/extensions/core/`), not a regenerated-and-therefore-staleness-prone surface in the
coupled-generated-surfaces sense — it is flagged below under Recommendations as a plain
to-do (a new entry for `research-route-rubric.md`, mirroring `route-verdict.md`'s own entry), not
as a generated surface this task's edits would force stale.

## Decisions

- The rubric file is new authorship, not a reference to something pre-existing — confirmed by
  exhaustive `find`/`grep` across the source store returning nothing for
  `research-route-rubric.md`.
- The research-agent population to fan the rubric reference and `next`-requirement across is the
  21-file set matched by `find agent-system/extensions -path '*/agents/*research*agent.md'` —
  the same glob `lint-agent-contracts.sh` already uses for its own curated arrays, not a
  separately invented list, so a future-added research agent is caught by the same completeness
  machinery rather than silently skipped by a second, divergent enumeration.
- The `next`-required validator check should gate on `dispatch_phase == "research" AND
  status == "researched"`, mirroring `landing_target`'s already-documented status condition,
  not on every research-phase return unconditionally.

## Recommendations

- **Phase 1 — author the rubric.** Write `context/contracts/research-route-rubric.md` in
  `agent-system/extensions/core/`, covering the signal list the task description already names
  (premise claims checked/refuted, unknowns remaining, file/phase count, divisibility, risk) and
  the calibration examples given in the description, structured so every research agent can
  reference it by name rather than restate it (same "referenced, not restated" discipline
  `route-verdict.md`'s own header models). Add its `index-entries.json` entry in the same phase
  (plain registry upkeep, not a generated-surface regeneration).
- **Phase 2 — fan the rubric reference and Stage-7 `next` requirement out across all 21 research
  agents.** One mechanical, uniform edit per file (reference line near the top, plus a
  `next`-emission requirement added to each agent's own Stage 7/"Write Metadata File" section and
  MUST-DO list), modeled directly on commit `ae3f64415`'s fan-out shape. Given the file count,
  consider sub-waves (e.g. core + the 9 already-bounded-wait-in-scope agents first, the remaining
  12 second) purely for reviewability, not because the edit itself differs.
- **Phase 3 — validator enforcement plus the named grace mechanism.** Extend
  `validate-return-meta.sh`'s Check 7 (or add a new check) to `log_fail` when
  `dispatch_phase == "research"`, `status == "researched"`, and `next` is absent — unless the
  producing agent's extension has declared an explicit, named grace exception. Build the grace
  mechanism on the `return-meta-status-vocabulary.sh` two-tier precedent (a `manifest.json`-
  registered flag per extension) rather than a hardcoded in-validator name list, so the exception
  is self-documenting at its own declaration site. Mirror the same gate in
  `scripts/lint/lint-agent-contracts.sh` as a new `check_q_*` function paired with a
  completeness check against the same 21-file glob, exactly matching the existing
  `check_m`/`check_n` pattern — this gives a static (lint-time) guarantee alongside the runtime
  (validator) one.
- **Phase 4 — fixtures.** Add to `scripts/tests/test-validate-return-meta.sh`: (a) a
  research-phase, `status: researched`, `next`-absent case that must now fail; (b) the same case
  under a declared grace exception that must pass; (c) confirm the existing per-value accept
  fixtures (cases 23-32) still cover all five research verdict values post-change. The existing
  per-value fixtures already satisfy "fixtures cover each research verdict value" for the shape
  check; the two new fixtures close the presence-requirement gap.
- **Phase 5 — redeploy and full-suite verification.** Run `deploy-headless.sh`, then the full
  existing suite set (`lint-agent-contracts.sh`, `test-validate-return-meta.sh`,
  `test-route-verdict-vocabulary.sh`, and any suite that dispatches a research agent
  end-to-end) to confirm a clean redeploy and no regression, per the DONE WHEN clause's "existing
  suites pass; redeploy clean."
- Order matters across these phases for a concrete reason, not merely tidiness: landing Phase 3
  (validator enforcement) before Phase 2 is complete would make every not-yet-updated research
  agent's next dispatch fail validation system-wide — the exact shared-territory, high-blast-
  radius risk this report's Executive Summary names. Phase 3 should land last, after Phase 2 has
  updated as many agents as the implementation budget allows, with any remainder covered by the
  named grace list rather than skipped silently.

## Risks & Mitigations

- **System-wide blast radius if the validator's reject-on-absence lands before the fan-out is
  complete.** Mitigation: sequence validator enforcement after the agent fan-out (Phase 3 after
  Phase 2), and require the grace mechanism to be explicitly named per extension rather than
  silently inferred, so any agent not updated in this pass is a visible, intentional exception
  rather than a silent gap.
- **A second, drifted enumeration of the research-agent population.** Mitigation: reuse the exact
  `*/agents/*research*agent.md` glob `lint-agent-contracts.sh` already uses for its curated
  arrays (Checks M/N), rather than hand-listing the 21 files a second time in a new, independent
  array that could drift from the first.
- **Validator or lint check keyed on a hardcoded agent-name list, which silently stops tracking
  reality the next time an extension adds or renames a research agent.** Mitigation: pair any new
  curated array with a `check_n`-style completeness check (fail if a matched file is in neither
  the in-scope array nor a recorded, reasoned exclusion array), exactly as Checks M/N already do.
- **Grace-mode scope creep** — a warn-not-fail carve-out intended as a temporary rollout aid
  becoming a permanent, silently-growing allowlist. Mitigation: the DONE WHEN clause's own
  wording ("must be named and documented") is the safeguard; recommend the plan explicitly state
  the carve-out is per-extension, named at its declaration site (manifest.json), and intended to
  shrink to empty as each extension's research agent is updated in a later task, not a permanent
  feature of the contract.

## Context Extension Recommendations

None beyond what Recommendations/Phase 1 already proposes authoring (`research-route-rubric.md`
itself is the context extension this task exists to create, not a gap in unrelated existing
context).

## Appendix

- Search queries/commands used: `find agent-system/extensions -path '*/agents/*research*agent.md'`;
  `grep -rln "route-verdict.md"` / `"research-route-rubric"` across `agents/` and `context/`;
  `grep -n "next\b" scripts/validate-return-meta.sh`; `git log --oneline -- agents/`;
  `git show ae3f64415 -- <agent files>`; targeted reads of `route-verdict.md`,
  `return-metadata-file.md`'s `### next` and `### landing_target` sections,
  `validate-return-meta.sh` Checks 2/5/6/7, `route-verdict-vocabulary.sh`,
  `test-validate-return-meta.sh` cases 23-32+, `lint-agent-contracts.sh` Checks M/N and its
  `main()` dispatcher.
- References: `context/contracts/route-verdict.md`, `context/formats/return-metadata-file.md`,
  `scripts/validate-return-meta.sh`, `scripts/lib/route-verdict-vocabulary.sh`,
  `scripts/lib/return-meta-status-vocabulary.sh`, `scripts/lint/lint-agent-contracts.sh`,
  `scripts/tests/test-validate-return-meta.sh`, `scripts/tests/test-route-verdict-vocabulary.sh`.
