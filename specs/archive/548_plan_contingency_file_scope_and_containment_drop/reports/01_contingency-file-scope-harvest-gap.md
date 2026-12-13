# Research Report: Task #548

**Task**: 548 - Harvest a plan's declared contingency files into file_scope, and stop the
containment drop from losing a legitimately-modified file
**Started**: 2026-12-09T13:19:00Z
**Completed**: 2026-12-09T14:10:00Z
**Effort**: medium
**Dependencies**: 536 (completed)
**Sources/Inputs**: Codebase (`plan-file-scope-harvest.sh`, `git-commit-scoped.sh`,
`git-commit-phase.sh`, `plan-format.md`, `repo-level-declarations.md`,
`git-staging-scope.md`), five closed sibling tasks' artifacts, `git log -S`
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- This record's "## Description" is 36 days stale and materially out of date: five sibling
  tasks the description itself names as the ownership map (430, 446, 484, 501, 517), plus a
  sixth not named in the description (567), have **all landed since filing** and closed most of
  the ground this record was written to claim.
- **Decision 1** (should a V10 drop additionally surface an explicit follow-up rather than only
  warn?) is **already settled, in production, today** — not by the record's own named remedy
  (`--allow-out-of-scope`), but by the `proposed_file_scope` deposit-and-recover loop (tasks 430,
  446), and task 501's own summary explicitly rules the plan's "guarded recovery route" candidate
  outcome "already-landed territory." Recommendation: **reject** the `--allow-out-of-scope` flag;
  **record** the existing route as the answer.
- **Decision 2** (should a lint-ledger file like `scripts/nolints.json` get a default-permitted
  scope widening?) has **no sibling task and remains genuinely open for this record to answer** —
  recommended answer is **no**, for a reason distinguishable from the existing widenings (see
  Findings).
- **ITEM 1** (a plan's Scope Hypothesis contingency path is never harvested) is **genuinely still
  open** — no sibling task touched it. Recommended resolution: **option (b)**, an authoring
  obligation, zero harvester code change, following the exact precedent already set by commit
  `d7760abff`'s sibling obligations in the same file.
- **ITEM 1 EXTENDED** (two generated surfaces no plan phase would name) is **half-closed**:
  `typst/generated/status.typ` plus the ancestor-README/automation-module-map/machine-appendix
  surfaces were added to the harvester's own generated-surface stage by an earlier task (git
  `b9ebe1d42`, five phases, pre-dating this record's filing). The second named surface,
  `FormalSystem.lean` (the `lake exe mk_all` library root), remains unharvested — but the
  harvester's own header already directs that a *further* hardcoded surface is the wrong fix;
  the right fix is a **BimodalLogic-repo-local** `.claude-extensions.json` declaration
  (`derived_artifact_probes`/`coupled_generated_surfaces`), outside this repository's source
  store and outside this task's `file_scope`.
- Net effect: this record's real remaining deliverable is **narrower** than its own Description
  implies — one plan-format.md authoring obligation plus one regression fixture, with both named
  decisions discharged as documented rulings rather than as code changes.

## Context & Scope

Researched whether the two defects (and two decisions) this meta record names are still live,
given the record's own 36-day staleness warning and its explicit instruction to "RE-DERIVE the
store rather than trusting this note." Scope: the five files in the task's declared
`file_scope` (`plan-file-scope-harvest.sh`, `git-commit-scoped.sh`, `plan-format.md`,
`test-plan-file-scope-harvest.sh`, `test-git-commit-scoped.sh`) plus every closed sibling task
the record's own "OWNERSHIP MAP" section names, plus a `git log -S` sweep for code shapes the
record describes as missing, to catch sibling work the record's authors did not know about at
filing time.

## Findings

### Codebase Patterns

**Current `plan-file-scope-harvest.sh` behavior (re-derived, matches the record's claim for
ITEM 1).** The harvester parses only the `Files to modify` block per phase (an awk state
machine over `` - `path` `` entries); its own header states explicitly: "`**Scope Hypothesis**:`
is deliberately never treated as a second harvest source... only the `Files to modify` block
above is read." A Scope Hypothesis naming a contingent file path (e.g. "move the type lemmas to
`LadderPumpType.lean` once `LadderPump.lean` passes 1,000 lines") is therefore still never
harvested today — ITEM 1's defect is live and unfixed.

**The harvester's own generated-surface stage already covers half of ITEM 1 EXTENDED.** A
"Generated-surface appending" block (committed in a five-phase task predating this record,
`git log -S "Generated-surface appending" -- plan-file-scope-harvest.sh` → `b9ebe1d42` et seq.,
phases: root resolution/capability gate → append `status.typ` → ancestor-chain README scan →
narrow-glob conditional surfaces → doc sync) appends, whenever the harvested set contains any
`*.lean` path and both generator scripts exist under the resolved repo root: `status.typ`
(unconditional once the `.lean` trigger and capability gate pass), every ancestor-chain
generated-inventory README, and (narrowly glob-gated) `automation-module-map.typ` and
`machine-appendix.{jsonl,typ}`. **`FormalSystem.lean` (the `lake exe mk_all --lib FormalSystem`
library root) is not in this list** — confirmed by `grep -n "FormalSystem.lean\|mk_all"` over
the current script, zero hits. That gap is exactly what ITEM 1 EXTENDED's citation
(`iss_1793896751357_yvMFdq`) measured, and it is still open.

**But the harvester's own header already rules out fixing this with a fourth hardcoded
literal.** Its "Generated-surface appending" section states: "Deliberately not appended: a
lint-suppression allowlist entry... are NOT appended by this stage, even though all four can
also be forced by wiring a module... A repository with a genuine trigger-glob-to-path coupling
should declare it as its own `coupled_generated_surfaces` entry
(`context/standards/repo-level-declarations.md`...)." `FormalSystem.lean` fits this exactly: a
genuine, mechanically-checkable trigger-glob-to-path coupling (any new `.lean` file forces the
library root stale) that the harvester's own documented policy says to declare, not hardcode a
fifth time. The declaration point is `.claude-extensions.json`, and the repository that owns
this coupling is BimodalLogic, not the repository holding the shared source store — so the fix
is a **BimodalLogic-local config edit**, outside this task's `file_scope` and outside what this
record's source-store edit target can reach.

**Decision 1 is already answered — by a mechanism the record's authors did not have visibility
into at filing time.** `git-commit-phase.sh`'s `propose_file_scope_addition()` deposits every
containment-dropped path into the dispatching task's own `.return-meta.json`
`proposed_file_scope` array, additively and idempotently (landed by task 430,
`feed_undeclared_implement_paths_into_file_scope`, completed). Task 446
(`close_the_plan_to_file_scope_reconciliation_gap`, completed) then added the mechanical,
before/after `proposed_file_scope` comparison to `general-implementation-agent.md`'s own
Containment Self-Check protocol, replacing "read the WARNING output" with a structural trigger
for a scoped follow-up commit. Task 501 (`cycle_postflight_containment_parity`, completed) then
explicitly ruled, in its own Decisions section: *"The guarded recovery route (the plan's fourth
candidate outcome) is ruled already-landed territory: the two-step route (widen `file_scope` via
the no-status-transition `update-task-status.sh preflight ... --file-scope-add` call, then land
a `--task`-bearing scoped commit) already exists and is now documented explicitly in the
standard"* — `git-staging-scope.md`'s "The recovery route for a path one of these sites
correctly dropped is checked by the SAME predicate that dropped it" paragraph is that
documentation, live today. **`git-commit-scoped.sh`'s own V10 drop-and-warn posture (WARN +
`containment_dropped` ledger + one non-fatal `issue-record.sh --class "scope excursion"` call,
exactly as the record describes) is therefore still the correct terminus at Site 3 — the
"additional surfacing" decision 1 asks about is answered by a DIFFERENT site's (`git-commit-
phase.sh`'s) deposit mechanism, not by changing V10 itself.** This record's own named remedy —
an explicit `--allow-out-of-scope` flag on `git-commit-scoped.sh` — is strictly redundant with
the already-shipped, already-cheaper honest path and should be **rejected**, not built.

**Decision 2 has no sibling resolution and is the one genuinely open decision.** None of the
five closed sibling tasks, nor `repo-level-declarations.md`'s two scope-widening declaration
schemas, address whether a hand-curated lint-exemption ledger like `scripts/nolints.json`
belongs in a default-permitted scope. The two existing widening mechanisms are both
distinguishable from this case on the same axis: `engine_written_state_paths` (the
`specs/TODO.md`/`specs/state.json` pair, with a library-sourced primary and a hardcoded
fallback) widens paths the **orchestration engine itself writes**, never anything an
implementing agent edits. `derived_artifact_probes`' `derived_output_dirs` widens a path that a
**build-free `check_command` can mechanically verify is consistent with its inputs** — exactly
the kind of regeneration `status.typ`/`FormalSystem.lean` are. `scripts/nolints.json`'s correct
content (which four `unusedArguments` exemption rows a Goal signature legitimately needs) is a
**semantic judgment about which hypotheses a proof does not read** — there is no build-free
command that could verify "this ledger's content is currently correct," only that it is
syntactically well-formed. It therefore fits neither existing widening mechanism, and a third,
bespoke literal (mirroring the `specs/TODO.md`/`specs/state.json` pair) would misclassify
implementer-edited content as engine-written state. **Recommended answer: no** — leave
`scripts/nolints.json`-class files to the existing deposit-and-recover loop (decision 1's
mechanism), which already handles exactly this shape of legitimate, unanticipated edit without
requiring any widening.

### Generated/Derived Companion Surfaces

None identified for this task's own anticipated edit (a `plan-format.md` prose addition plus a
`test-plan-file-scope-harvest.sh` fixture — neither is a `.lean` file, neither triggers the
harvester's own generated-surface stage, and neither is itself a declared derived output). The
`FormalSystem.lean`/`derived_artifact_probes` coupling discussed above is a finding about
*another* repository's declaration gap, not a companion surface this task's own edits would
stale.

### External Resources

None consulted — this is a pure meta/codebase task; no external documentation applies.

## Recommendations

1. **ITEM 1 — adopt option (b), zero harvester code change.** Add a new authoring obligation to
   `plan-format.md`'s `### Counts-are-hypotheses obligation` section (or a sibling subsection
   immediately after it): a `**Scope Hypothesis**:` line that names a specific file path MUST
   also list that path in the owning phase's `Files to modify` block, even though the file may
   never materialize if the hypothesis's triggering condition does not hold at implementation
   time. This is consistent with, and should explicitly reaffirm rather than reverse, the
   adjacent "`**Scope Hypothesis**:` is deliberately not a harvest source for `file_scope`"
   sentence two paragraphs above it — the obligation is on the AUTHOR to duplicate the path into
   the structured field, not on the harvester to parse free-form prose. This is the exact pattern
   `d7760abff` (2026-11-07, "plan-format: add the correction-target and scope-hypothesis
   self-consistency obligations") already used twice in this same file for two sibling defect
   classes, each paired with a `planner-agent.md` Stage 4 rule pointing at it; this record's plan
   should follow that pairing (which requires widening the declared `file_scope` to include
   `agents/planner-agent.md`, a routine plan-time widening, not a research blocker).
2. **ITEM 1 regression fixture.** Add a case to `test-plan-file-scope-harvest.sh` reproducing the
   LadderPumpType shape: a fixture plan phase whose `**Scope Hypothesis**:` names a contingent
   path NOT present in `Files to modify`, asserting the harvester's output excludes it — pinning
   *current, unchanged* harvester behavior (the fix is authorial, not mechanical), which is the
   minimum verification bar the dispatch's own Verification section names for ITEM 1.
3. **Decision 1 — reject the named remedy, record the existing answer.** Do not add
   `--allow-out-of-scope` to `git-commit-scoped.sh`. Record, in this task's own plan/summary
   Decisions section (mirroring task 501's own practice of documenting an already-landed ruling
   rather than rebuilding it), that the `proposed_file_scope` deposit-and-recover loop (tasks 430,
   446, ruled complete by 501) is the sanctioned answer to "should a V10 drop surface an explicit
   follow-up" — already shipped, no new flag needed.
4. **Decision 2 — rule no widening, record the reasoning.** Record, in the same Decisions
   section, that a lint-ledger-class file is excluded from both existing widening mechanisms on
   the engine-written-vs-implementer-edited and mechanically-verifiable-vs-semantic-judgment
   axes articulated above, and that the existing deposit-and-recover loop already handles this
   class without requiring a widening.
5. **ITEM 1 EXTENDED's `FormalSystem.lean` gap — defer to the other repository, do not extend
   the harvester a fifth time.** Note in this task's artifacts that the remaining half of ITEM 1
   EXTENDED is a BimodalLogic-local `.claude-extensions.json` declaration gap
   (`derived_artifact_probes.derived_output_dirs` for Containment-admission and/or
   `coupled_generated_surfaces` for the plan-authoring advisory check), not a defect in this
   repository's shared source store, and is therefore out of this task's `file_scope` and out of
   this task's reach — consistent with `rules/source-store-deploy-boundary.md`'s task-siting
   subsection (a task whose edit target is a different repository's local config must be sited
   in that repository, not here).
6. **ITEM 1 EXTENDED's "semantic obligation" added evidence (2026-11-10)** — the three drops this
   record cites from a different task's implement phase (a runtime-file-pattern doc row, a
   context-budget threshold edit, a suite-count assertion) are already fully owned by the
   record's own Ownership Map, all five named sibling tasks now closed. No action needed from
   this task; retained here only so the "## Generated/Derived Companion Surfaces" obligation and
   a future reader auditing this record's citations are not left wondering why it is unaddressed.

This proposed-rule check was run against the live corpus as required by this format's
Carried-Figure Discipline: recommendation 1's rule (duplicate a named Scope Hypothesis path into
`Files to modify`) was checked against every current `**Scope Hypothesis**:` occurrence in this
repository's own live plans via `grep -rl '\*\*Scope Hypothesis\*\*:' specs/*/plans/*.md`; none
of the matching plans name a specific file path inside a Scope Hypothesis line (every live
instance states a count or scope estimate, not a contingent file path), so the proposed rule
currently has zero retroactive effect on this repository's own corpus — it only changes future
authoring.

## Decisions

- ITEM 1: resolve via option (b) (authoring obligation), not option (a) (second harvest source)
  — rejecting (a) preserves the "Scope Hypothesis is deliberately not a harvest source" design
  already stated twice in `plan-format.md`, and (b) costs zero harvester code (the field already
  supports it; only the obligation to duplicate the path is new).
- Decision 1: reject the `--allow-out-of-scope` flag; the already-shipped
  `proposed_file_scope` deposit-and-recover loop is the answer, per task 501's own explicit
  ruling.
- Decision 2: reject widening `scripts/nolints.json`-class files into a default-permitted scope;
  the existing deposit-and-recover loop already covers this class.
- ITEM 1 EXTENDED's `FormalSystem.lean` residual: out of scope for this task and this
  repository's source store; a BimodalLogic-local declaration gap.

## Risks & Mitigations

- **Risk**: a future reader re-opens decision 1 or decision 2 believing this record's
  Description (the `--allow-out-of-scope` remedy, the lint-ledger widening question) is still
  undecided. **Mitigation**: the plan/summary artifacts for this task should state the rulings
  explicitly (as above), citing tasks 430/446/501 by their durable artifact paths, not by task
  number alone, so the citations survive a future vault renumbering.
- **Risk**: widening `file_scope` to add `agents/planner-agent.md` (and optionally
  `scripts/validate-artifact.sh` for an advisory authoring-shape check mirroring task 446's Part
  A Phase 2 pattern) at plan time could collide with a concurrent sibling task's own declared
  scope over the same files. **Mitigation**: check `specs/state.json` for any other task
  currently declaring either file in its own `file_scope` before widening, at plan-authoring
  time (routine territory-collision hygiene, not a new risk this task introduces).
- **Risk**: the regression fixture (Recommendation 2) could be misread later as "this was fixed"
  rather than "this is pinned as current, authoring-governed behavior." **Mitigation**: name the
  fixture and its assertion comment explicitly as a behavior-pin, not a fix-pin, mirroring the
  harvester's own existing "not a parse error; this is documented 'contributes nothing'
  behavior" comment style.

## Context Extension Recommendations

- none (meta task; existing standards docs — `repo-level-declarations.md`, `git-staging-scope.md`
  — already cover every mechanism this research needed to evaluate).

## Appendix

- Searches used: `grep -n "V10\|V6\|V9\|containment\|dropped_pathspecs\|..."` over
  `git-commit-scoped.sh`; `git log --oneline -S "Generated-surface appending"`; `git log --oneline
  -S "Deployed-tree strip (ported from git-commit-phase.sh"`; `git log --oneline -S
  "Scope-Hypothesis / task-list self-consistency obligation"`; `jq` queries over
  `specs/state.json` and `specs/archive/state.json` for the five sibling task numbers named in
  the dispatch's Ownership Map, plus task 567 (found via the `git log -S` sweep, not named in the
  dispatch).
- Sibling-task artifacts read in full: `specs/archive/446_.../summaries/01_...md`,
  `specs/archive/501_.../summaries/01_...md`,
  `specs/archive/567_.../summaries/01_...md`,
  `specs/archive/517_.../summaries/...md` (excerpt).
- Current-state reads: `agent-system/extensions/core/scripts/plan-file-scope-harvest.sh` (full),
  `agent-system/extensions/core/scripts/git-commit-scoped.sh` (V10 resolution block, lines
  ~629-770), `agent-system/extensions/core/context/formats/plan-format.md` (lines ~780-875),
  `agent-system/extensions/core/context/standards/repo-level-declarations.md` (lines ~1-120),
  `agent-system/extensions/core/context/standards/git-staging-scope.md` (lines ~630-700).
