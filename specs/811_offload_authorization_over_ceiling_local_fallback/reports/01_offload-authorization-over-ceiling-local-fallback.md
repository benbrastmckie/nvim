# Research Report: Task #811

- **Task**: 811 - Offload authorization over ceiling local fallback
- **Started**: 2026-12-11T17:30:00Z
- **Completed**: 2026-12-11T17:50:00Z
- **Effort**: ~1 hour
- **Dependencies**: None
- **Sources/Inputs**: Codebase (direct reads of the three named surfaces plus the test suite and ledger/plan-format precedents)
- **Artifacts**: specs/811_offload_authorization_over_ceiling_local_fallback/reports/01_offload-authorization-over-ceiling-local-fallback.md
- **Standards**: report-format.md, subagent-return.md

## Executive Summary

- The contradiction the task names is confirmed verbatim and localized to two sites, not
  scattered: `offload-authorization.md`'s "The Authorization Ladder" section (lines 75-97) and
  `orchestrate-build-dispatch.sh`'s resolved-`cloud` branch (line 765 specifically, inside the
  `_solver_cloud_site = "cloud"` arm at lines 756-765).
- The admitted-reasons local-fallback ruling the task states as "now standing" does not already
  exist anywhere else in the repository under that or equivalent wording — it is not currently
  recorded in `.decisions.json`, in `offload-authorization.md`, or in any other task's artifacts
  this search surfaced. This task is the point where that ruling is first written down, not a
  sync between two already-written sources.
- The one surface that MUST stay untouched (work item 4) is independently verifiable as already
  isolated from the resolved-`cloud` branch: the UNRESOLVED-site branch (lines 775-786) never
  contained "do NOT solve locally instead" in the first place, and its exact text is pinned by a
  byte-comparison fixture (`test-orchestrate-build-dispatch.sh` Case 6, lines 2921-2948) against
  only the resolved-`cloud` branch's wording — amending line 765 alone cannot touch Case 6's
  fixture.
- Exactly one test assertion will go stale the moment the ladder is amended:
  `test-orchestrate-build-dispatch.sh:2914`'s `assert_contains "$content" "do NOT solve locally
  instead"` in Group 31 Case 5. Case 5's three sibling assertions (lines 2911-2913, 2915-2916)
  describe wording that survives the amendment (the policy-belongs framing, the both-places
  failure, and the parked `user_decision`) and should not be touched merely for touching's sake.
- The "fourth override surface" the task wants named (a plan's per-phase solving-site
  annotation) has no existing vocabulary anywhere in `plan-format.md` or
  `plan-format-enforcement.md` — "cloud"/"local" phase annotations are evidently a convention a
  consuming repository's plan author invented ad hoc, not a documented field. Precedent for how
  this codebase names and enforces an analogous per-phase field already exists (`**Verification
  Tier**`, see Findings), and is the right model to point at if the "separate, cheaper
  enforcement" half is taken up.
- `solver-offload-ledger.sh` has exactly four subcommands (`record-cost`, `record-load`,
  `record-candidate`, `view`); none records a local-fallback event. The task's claim that
  "nothing records one today" is confirmed, not assumed.

## Context & Scope

Scope was the three named surfaces (ladder doc, dispatch-builder render, byte-identity test
fixture) plus the plan-precedence question the task raises as item 3, and a scoping
recommendation for the separately-flagged declaration-side enforcement idea. No code was
changed; this is a research-only dispatch. The repository's solver extension is deployed STALE
relative to its source store per this dispatch's own `<deploy-freshness-context>` block, so all
reads below were taken from the source store
(`agent-system/extensions/solver/...`, `agent-system/extensions/core/...`) rather than the
deployed `.claude/` mirror, per `context/standards/source-store-deploy-boundary-narrative.md`.

## Findings

### Codebase Patterns

**Surface 1 — the ladder document**
(`agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md`):

- Lines 75-87 (`## The Authorization Ladder`, item 2, "Over the ceiling") state: "Do **not**
  offload -- **and do not solve locally instead.**", call the over-ceiling arm "PARKS AND ASKS",
  and require `solver-offload-ledger.sh record-candidate` plus a blocking `user_decision`.
- Lines 93-97 (closing paragraphs) name exactly two escapes from the park — `--solve-local`
  (explicit ask) and a turn-boundary ceiling raise — and state "Neither escape is a silent
  agent-side fallback", which is precisely the sentence the amended ruling must stop asserting
  as an absolute (a *silent* fallback is still forbidden; a *named, announced* one is now
  admitted).
- Lines 40-62 (`## The Default Solving Site`, "Three surfaces carry it") enumerate the policy
  field, the dispatch block, and `--solve-local` — no fourth entry for a plan's own annotation.
- `record-candidate`'s signature already takes a `<reason>` positional argument (ledger script,
  confirmed below), so "naming the reason" for *not* offloading needs no new plumbing — only the
  *local-fallback* event (the solve that then happens) has no recording path.

**Surface 2 — the dispatch-builder render**
(`agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh`):

- The `solver_cloud_context` block (lines 711-796) is a three-way branch (header comment, lines
  699-710, still says "THREE BRANCHES" — accurate as written) in descending precedence:
  `--solve-local` (lines 744-755) > resolved `default_solve_site` (`cloud`: lines 756-765;
  `local`: lines 766-774) > unresolved (lines 775-786, byte-identical-to-pre-change by design).
- The ONLY line carrying the forbidden-fallback wording is line 765, inside the resolved-`cloud`
  arm: `"Over this ceiling: do NOT offload, and do NOT solve locally instead -- a local solve is
  not the remedy for an over-ceiling estimate. Record the candidate
  (solver-offload-ledger.sh record-candidate) and return a blocking user_decision naming the
  exact target and estimate -- it parks and surfaces at the next turn boundary. See
  context/project/solver/domain/offload-authorization.md for the full ladder."`
- The unresolved branch's parallel sentence (line 786) reads: `"Over this ceiling: do NOT
  offload. Record the candidate (solver-offload-ledger.sh record-candidate) and return a
  blocking user_decision naming the exact target and estimate -- it parks and surfaces at the
  next turn boundary. See context/project/solver/domain/offload-authorization.md for the full
  ladder."` — this text never said "and do NOT solve locally instead" and needs no edit under
  work item 4; it already differs from line 765 only by that clause's absence, which is the
  degrade-to-pre-change guarantee doing its job.
- The `local`-site arm (lines 766-774, `_solver_cloud_site = "local"`) has no over-ceiling
  language naming a fallback at all — it is the mirror case (solving already belongs locally) and
  is out of this task's scope; confirmed to be untouched by any of the four work items as stated.
- No surface in this script renders a per-phase plan annotation or anything that reads plan
  content; the dispatch builder is textually blind to plan phases (consistent with the Context
  Flatness Constraint `skill-orchestrate/SKILL.md` documents elsewhere — the lead/builder does
  not read plans). Any "precedence" statement the task wants added here is therefore a prose
  statement for the receiving agent to self-apply, not a mechanism the builder itself enforces —
  worth stating plainly in the amendment so a future reader does not expect code-level
  enforcement that isn't there.

**Surface 3 — the byte-identity test fixture**
(`agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh`, Group 31):

- Case 5 (lines 2904-2919) exercises the resolved-`cloud` branch and contains the one assertion
  that must change: line 2914,
  `assert_contains "$content" "do NOT solve locally instead" "Case 5: the over-ceiling arm
  refuses a local solve as the remedy (parks and asks instead)"`. Its sibling assertions (lines
  2911-2913, 2915, 2916) test wording the amendment does not touch (belongs-on-policy framing,
  both-places-is-a-failure, and that `blocking user_decision` still appears — note: under the
  amended ruling, `user_decision` is no longer the *only* over-ceiling outcome, so line 2915's
  assertion text/comment may need a small rephrase even though the literal substring
  `"blocking user_decision"` can still appear, describing the judged-unsafe parking path rather
  than the sole path).
- Case 6 (lines 2921-2948) is the regression guard this task must not disturb: a `cmp -s`
  byte-for-byte comparison of the UNRESOLVED-site render against a heredoc fixture
  (`PRECHANGE_SOLVER_BLOCK`, lines 2927-2935) captured from the pre-ruling script. That heredoc's
  own over-ceiling line (2933) already reads `"Over this ceiling: do NOT offload. Record the
  candidate ..."` with no fallback clause — identical in substance to the live unresolved branch
  at line 786 today. Confirmed: this fixture requires zero edits under work item 4, because the
  unresolved branch was never the one carrying the forbidden-fallback sentence.
- No other Group 31 case (1-4, 7-9 as named in the surrounding file) references the
  "do NOT solve locally" wording; `grep` across the whole suite file found exactly the one hit
  at line 2914.

### External Resources

Not applicable — this is a pure in-repo documentation/script-wording reconciliation task with no
external library or API surface involved.

### Generated/Derived Companion Surfaces

- `agent-system/extensions/solver/README.md` carries a one-line description of
  `offload-authorization.md`'s content (registration-row table, confirmed present at the
  `README.md:77`-ish registration entry) that currently names "the over-ceiling arm parks and
  asks, and a local solve is not the remedy" as a selling point of the note. This line is
  hand-authored prose describing the note's content, not a generator output — it does not
  regenerate automatically, so amending the ladder's wording without also updating this
  description line would leave an index entry that contradicts the note it describes. It is a
  small text edit, not a generated artifact, but it will go stale exactly in step with the
  ladder amendment and should be listed as a touched file in any resulting plan.
- `agent-system/extensions/solver/index-entries.json` carries a `summary` field for
  `offload-authorization.md` (seen updated in task 806's own change-list by file path, not
  independently re-read in full here) that may likewise describe the forbidden-fallback framing;
  worth a direct grep-and-check during implementation rather than assuming it is clean.
- No other derived/generated surface (TODO.md rendering, state.json, context index.json) was
  found to encode this ladder's specific over-ceiling wording; `generate-todo.sh`'s output is
  generic task-status rendering and does not quote policy-document prose.

## Recommendations

1. **Amend `offload-authorization.md` lines 75-97** to state the over-ceiling arm as: record the
   candidate (unchanged, mandatory); then EITHER park with a blocking `user_decision` (when a
   phase judges the local run itself unaffordable or unsafe) OR fall back to a local solve on one
   of the four named reasons (target cannot travel / over ceiling and not raised / cloud
   unavailable / cheap enough that offload costs more than it saves), announcing the fallback and
   its reason in the agent's own artifact. Keep "Money is never spent above the authorized
   ceiling on an agent's own say-so" (line 89) verbatim — it is the invariant work item states
   must not move, and it is already phrased site-independently (it is about spend, not about
   solving site), so it needs no edit at all, only confirmation that the new fallback language
   does not contradict it (it doesn't: a local fallback spends nothing above ceiling by
   definition).
2. **Amend `orchestrate-build-dispatch.sh` line 765 only**, inside the resolved-`cloud` arm. Do
   not touch lines 766-786 (the `local`-site arm and the unresolved arm) — the unresolved arm is
   pinned byte-for-byte by Case 6 and must render identically to today.
3. **Update the one stale assertion**: `test-orchestrate-build-dispatch.sh:2914`. Replace the
   literal-absence assertion with one or two `assert_contains` calls pinning the new fallback
   language (e.g. the four admitted-reason phrases and the "announcing the fallback" requirement)
   plus an `assert_contains` on the retained `record-candidate` call, mirroring the style already
   used by the surrounding Case 5/7 assertions. Leave Case 6's heredoc fixture (lines 2927-2935)
   untouched byte-for-byte, per work item 4 and the Findings above.
4. **Add the precedence statement** to both the ladder document (a new short paragraph following
   "Three surfaces carry it", naming the plan as a fourth, lower-or-higher-precedence surface —
   the task does not yet say which direction, and that direction is itself a decision this
   task's plan must make, not infer) and to the rendered dispatch block (one added sentence in
   the resolved-`cloud` and resolved-`local` arms, since the dispatch builder cannot read plan
   content and so can only tell the receiving agent how to resolve the conflict itself, per the
   Context Flatness Constraint). Recommend precedence that keeps the spending invariant
   strongest: the dispatch block's resolved policy site governs unless the plan's own phase
   explicitly and visibly states its site AND (if `local`) its reason — silence/omission in the
   plan must never silently win over a declared `cloud` default, which is exactly the defect the
   task's own motivating incident describes (two of thirteen phases annotated, the rest `local`
   by omission, beating `default_solve_site: cloud` with no flag, warning, or ledger record).
5. **On the separately-flagged declaration-side enforcement** (requiring a solving phase to state
   its site, with a named reason when `local`, and a ledger row for an actual local-fallback
   solve): recommend a **separate, dependent follow-on task**, not folding it into this one. The
   format precedent to point that follow-on at is `plan-format.md`'s `## Verification Tiers`
   section and the `**Verification Tier**` per-phase field: an advisory-first (`WARN` in default
   mode, promotable via `--strict`) field checked by `scripts/validate-artifact.sh`, exactly the
   rollout shape already proven for a different per-phase requirement. The ledger half needs a
   new `solver-offload-ledger.sh` subcommand (parallel to `record-candidate`, which already has
   the `<reason>` argument shape to copy) plus a call site wherever a local fallback actually
   executes — neither exists today. This task's own scope (reconciling existing wording across
   three surfaces) is already fully occupied by items 1-4 above; the declaration/ledger
   mechanism is new plumbing and new tests, a different class of work, and should not be folded
   in silently.

## Decisions

- Treated the task description's "standing ruling" paragraph as the authoritative new policy to
  implement, not as a claim to independently corroborate against some other prior document —
  confirmed by search that no other document in the repository already states the four admitted
  local-fallback reasons, so this task is the ruling's first written record rather than a sync
  between two existing sources.
- Scoped the companion-surface check to `README.md`'s registration-row description and
  `index-entries.json`'s summary field (both hand-authored prose about the ladder note, not
  generated output), since no generator regenerates either from the ladder's own content.
- Declined to pre-decide the plan-vs-dispatch-block precedence direction in this report beyond
  recommending the silence-never-wins principle; the exact ranking (plan annotation can elevate
  a `local` default to `cloud` for its own phase? can it lower a `cloud` default to `local` only
  when it names a reason and the fallback is still recorded?) is implementation-plan work, not
  research.

## Risks & Mitigations

- **Risk**: an implementer edits Case 6's heredoc fixture "for consistency" while touching Case 5,
  silently weakening the degrade-to-pre-change guarantee. **Mitigation**: the Recommendations
  above name Case 6 explicitly as untouched and explain why (it already lacks the clause being
  removed from line 765).
- **Risk**: the precedence statement is written only into the ladder document and not mirrored
  into the rendered dispatch block, leaving the agent that actually needs the instruction (the
  one reading the dispatch, not the one reading the standalone note) uninformed. **Mitigation**:
  Recommendation 4 requires both locations explicitly.
- **Risk**: softening "do not solve locally instead" is read as softening the spending invariant
  too. **Mitigation**: the invariant sentence (line 89, "Money is never spent... on an agent's
  own say-so") is independent of solving-site wording and needs no edit; the plan should state
  explicitly that this sentence is left untouched, as a positive confirmation rather than a
  silent omission.
- **Risk**: `index-entries.json`'s summary field for the ladder note is assumed clean without a
  direct re-read at implementation time. **Mitigation**: flagged above as worth a direct grep
  during implementation rather than treated as settled by this research pass.

## Context Extension Recommendations

- **Topic**: per-phase solving-site declaration in plans.
- **Gap**: `plan-format.md` has no vocabulary at all for a phase stating where it solves (cloud
  vs. local), despite at least one consuming repository's plan already using an ad hoc
  cloud/local annotation per phase. This is the "undocumented fourth override surface" the task
  names.
- **Recommendation**: if the follow-on task recommended above is taken up, add a
  `**Solving Site**` (or similarly named) optional per-phase field to `plan-format.md`'s phase
  metadata, modeled directly on the existing `**Verification Tier**` field's advisory-first
  rollout (WARN default, `--strict` promotion), with a required `reason` sub-clause when the
  value is `local` and the standing policy's `default_solve_site` is `cloud`.

## Appendix

- Search queries used: `grep -rn "cannot travel|admitted reason|local fallback|does not carry
  them|dedicated-vCPU limit"`; `grep -rl "cheap enough|round trip costs more|preflight
  refusal|solve-local"`; `git log --oneline --all -i --grep="local fallback|fallback"`; `grep -n
  "solver_cloud_context|solve_local|SOLVE_LOCAL|default_solve_site|solving.site|solving site"`
  against `orchestrate-build-dispatch.sh`; `grep -n "Group 31|do NOT solve locally|solve locally
  instead|record-candidate|byte-identical|cmp -s"` against the test suite; `grep -rn
  "solving.site|solve.site|cloud:|site: local|site: cloud|Solving Site|solving_site"` against
  plan-format.md and the solver extension's docs.
- References read in full: `offload-authorization.md`;
  `orchestrate-build-dispatch.sh` lines 680-799; `test-orchestrate-build-dispatch.sh` lines
  2898-2968; `solver-offload-ledger.sh` lines 1-60 and 129-222; task 806's implementation
  summary; `plan-format-enforcement.md` lines 1-80.
- Task 806 (`specs/806_solver_cloud_default_solve_site/`) is the task that produced the current
  ladder text and the three-arm dispatch render this task amends; its summary and plan were read
  to confirm the current state's provenance and to rule out an already-existing fallback ruling
  elsewhere.
