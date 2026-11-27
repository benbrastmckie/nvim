# Implementation Plan: Task #599

- **Task**: 599 - Batch Gate Deferral Narrowing for Project Sources
- **Status**: [IMPLEMENTING]
- **Effort**: 7 hours
- **Dependencies**: None blocking. Shares file territory with concurrent sibling 452 (plan-format.md) and must stay clear of sibling 726's four files -- see Risks & Mitigations.
- **Research Inputs**: specs/599_batch_gate_deferral_narrowing_for_project_sources/reports/01_project-gates-narrowing-form.md
- **Artifacts**: plans/01_project-gates-narrowing-form.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Resolve `verification_scope.project_gates` -- a field `.claude-extensions.json`'s declaration
surface has already reserved, by name, for exactly this record -- as a third narrowing form the
`## Batch Gate Deferral` directive resolves from the consumer repository's own declaration rather
than hardcoding into core. Alongside it, fix a second, independently-evidenced defect in the same
directive: it currently instructs the *no-argument* `verify-touched.sh` invocation, whose own
documented default derivation is the union of the working tree **and** everything committed since
the determined base -- the mechanism behind the measured 118-suite widening. Finally, reconcile
the three surfaces the task requires to agree (the composed directive, `batch-gate-stage.md`, and
`plan-format.md`'s "Batch-aware deferral" subsection), one of which has drifted to naming a
narrowing form the composer no longer emits.

The non-negotiable invariant survives untouched throughout: the complete gate set still runs
exactly once per `/orchestrate` invocation, at the orchestration close, deferred and never
forgiven. Nothing below adds a fourth tier, weakens a final gate, or converts a deferral into a
waiver.

### Premise Re-Validation (Carried-Figure Discipline)

Every line the dispatch's own `## Premise Re-Validation` block extracted was checked against the
prior research artifact and against live state. Results, stated explicitly including where they
only confirm the description:

| Premise line | Verdict |
|--------------|---------|
| L1: source store resolves to `/home/benjamin/.config/nvim/agent-system/extensions`; edits never under `.claude/**` | **CONFIRMED, with one stale figure.** `jq -r '.extensions \| to_entries[]'` on `.claude-extensions.json` shows every loaded extension resolving under that directory. The description's "all seven loaded extensions" is now **eight** (`sapience`, `core`, `email`, `nvim`, `literature`, `lean`, `nix`, `approvals`). Immaterial to this task -- the binding claim (the per-extension `source_dir` location, never a top-level key) holds exactly as written. |
| L7: remedy options; `run_all_candidates`/`verify_deploy_candidates` as the two-candidate pattern; `scripts/gate-registry.data` as the declarative-registry precedent | **CONFIRMED in substance, one name stale.** The composer's two-candidate existence-checked arrays are now `verify_touched_candidates` and `verify_deploy_candidates` (`orchestrate-build-dispatch.sh`); `run_all_candidates` no longer exists -- the `run-all.sh --only` form was replaced by `verify-touched.sh`. `gate-registry.data` is live: a 9-field TAB-separated registry whose `input_corpus` field is the row shape this plan imitates (never the file it extends). |
| L9: FACE 2 of an abandoned prior record (`#885`, abandoned 2026-11-06) and the verbatim decision it owed | **CARRIED-UNVERIFIED**, source named: that record lived in the BimodalLogic repository and was deliberately not migrated (per the dispatch's own provenance note), so it is unverifiable from this repository by construction. The decision it owed is settled on its merits in `## Decisions` below regardless of whether the record itself can be read. |
| L25/L37: the two `853:iss_*` citations were verified present at migration time | **CONFIRMED, with path drift.** Both `iss_1794302893073_ova4vV` and `iss_1794308541955_gBjHi5` resolve live, but at `/home/benjamin/Projects/BimodalLogic/specs/archive/853_ladder_path_insertion_cascade_idle_past/issues.jsonl` -- the task has been archived since, so the `specs/{NNN}_{slug}/` path the provenance note gives is now `specs/archive/{NNN}_{slug}/`. Immaterial; the logs exist. |
| L54: two implement dispatches ran the unnarrowed no-argument `verify-touched.sh`; one widened to 118 suites and closed `[COMPLETED WITH EXCLUSIONS]` | **ROOT CAUSE CONFIRMED LIVE; the figure itself CARRIED-UNVERIFIED.** The 118-suite count comes from the cited session and is not re-derivable here. The *mechanism* is confirmed directly in current code: `orchestrate-build-dispatch.sh` emits the invocation as `"(no arguments: it derives touched paths itself from the working tree plus the committed diff against its own determined base..."`, and `verify-touched.sh`'s own header documents that default derivation as the union of every uncommitted change **plus** everything the branch has committed since diverging from its base. The agents followed the directive correctly; the directive is what is wrong. |

One premise the dispatch did **not** extract, but which research raised and this plan relies on,
was also checked: `verification_scope.project_gates` is confirmed present as a reserved,
unread field at exactly three sites (`scripts/lib/verification-scope-lib.sh:28,33`,
`scripts/tests/test-verification-scope-lib.sh:101-104`, and
`context/standards/repo-level-declarations.md:135,179,186,229-232`), with no reader function
anywhere.

### Research Integration

The research report's five findings are carried into the phases below essentially intact, with
one correction and one scope trim:

- Findings 1 and 2 (the reserved field; the `closing_gate` precedent) ground Phase 1 and settle
  the FACE 2 fork -- see `## Decisions`.
- Finding 3 (task 650's `verify-touched.sh` already classifies an unreachable path OWED-NOT-PAID
  rather than meeting it with silence) reframes the "no applicable narrowing form" clause from a
  *replacement* for `project_gates` into a *fallback rung below it*. The original gap's silence
  half is already closed; its correctness half is what Phase 3 closes.
- Finding 4 (the no-argument invocation) becomes Phase 2, deliberately ordered first among the
  substantive composer edits and depending on nothing, so it ships even if the rest slips.
- **Correction to recommendation 3.** The research says to "interpolate the phase's own touched
  files as explicit `PATH...` arguments." The composer cannot do that: it runs at
  dispatch-*build* time, before the phase executes, and carries no `modified_files` or
  `file_scope` variable at all (verified -- the only `modified_files` occurrence in
  `orchestrate-build-dispatch.sh` is inside emitted prose). Phase 2 is therefore a text-level
  instruction change: the directive tells the agent to append *its own* touched paths, and names
  the widening hazard of the bare form. An implementer must not attempt to interpolate literal
  paths there.
- Finding 5 (the stale `run-all.sh --only` text in `batch-gate-stage.md`) becomes Phase 4.
- Recommendation 6 (stay off sibling 726's four files) is honored: none appears in any phase.

### Prior Plan Reference

No prior plan. The abandoned predecessor record named in the dispatch left no plan artifact in
this repository.

### Roadmap Alignment

No `roadmap_path` was provided in the dispatch context, so no roadmap consultation was performed
and no roadmap phases are added.

## Goals & Non-Goals

**Goals**:
- Resolve `verification_scope.project_gates` with a reader, a documented schema, and a settled
  decision record -- mirroring the depth `closing_gate`'s own resolution already has.
- Make the composed `## Batch Gate Deferral` directive name a third, declaration-resolved
  narrowing form when the consumer repository declares one.
- Make the directive state explicitly what to do when no form reaches a touched path, and what
  counts as a recorded scoped discharge in that case.
- Stop the directive instructing the branch-wide no-argument `verify-touched.sh` invocation.
- Bring the composed directive, `context/contracts/batch-gate-stage.md`, and `plan-format.md`'s
  "Batch-aware deferral" subsection into agreement.
- Extend `scripts/tests/test-orchestrate-build-dispatch.sh`'s Group 19 and
  `scripts/tests/test-verification-scope-lib.sh` with coverage for all of the above.

**Non-Goals**:
- Repairing this repository's own gates (`.githooks/pre-commit`, `scripts/typst-sync-check.sh`,
  `scripts/check-module-invariants.sh`, `scripts/nolint-attribute-allowlist.txt`,
  `typst/generated/status.typ`, the generated README inventory blocks). Correct as they stand;
  they are candidate *examples* of a future `project_gates` declaration, not edit targets.
- Declaring a `project_gates` value for this repository. The mechanism lands unused here, exactly
  as `closing_gate` did; declaring one is a separate, deliberate act.
- Extending `scripts/gate-registry.data`. It is agent-system's own fixed corpus, which is
  precisely what the task's "never hardcoded into core" constraint rules out.
- Touching `suite-selection-map.data`, `suite-selection-noclass.data`, `unmapped-fallback-lib.sh`,
  or `report-suite-coverage.sh` -- sibling 726's territory, and a different axis (shell-suite
  coverage mapping) from this one.
- Adding a fourth verification tier, or any change to what the orchestration close owes.

## Decisions

- **The FACE 2 fork is settled in favor of resolving from the target repository's own declared
  gate set (option A), not declining to supersede (option B).** The decisive ground is the
  sibling field: `verification_scope.closing_gate` sits on the same object, reserved in the same
  breath, and was resolved as a declared command the batch gate stage invokes in place of
  `verify-deploy.sh`. The two fields were reserved side by side specifically so a reader
  resolving one follows the same posture for the other
  (`repo-level-declarations.md`'s "Why one key, not three"). Nothing distinguishes the per-phase
  case from the per-batch case in a way that would justify opposite answers.
- **Rejected alternative: decline to supersede.** Have the directive say, in prose, that it
  cannot express a narrowing for a criterion it does not reach, and leave the phase's own
  criterion standing unsuperseded. Rejected on two grounds. First, it is strictly weaker than
  what already exists: `verify-touched.sh`'s OWED-NOT-PAID classification plus the
  once-per-batch close already give an unreachable path a durable, never-forgiven debt record, so
  "decline and say so" would add words without adding a check. Second, it leaves the measured
  fault open -- an agent facing a Lean build or a typst sync check still has nothing scoped to
  run, and the declaration surface sitting reserved for precisely this purpose stays unused.
- **Rejected alternative: hardcode a set of well-known project-check names** (always try
  `lake build`, always try a typst checker) into the composer. Rejected because it reintroduces
  the repository-specific-names-in-core problem the task explicitly forbids.
- **The "no applicable narrowing form" clause is a fallback rung BELOW `project_gates`, not an
  alternative to it.** The task's remedy options present the two as either/or; research Finding 3
  shows why they compose instead: the deferral path the clause points at already exists and
  already upholds the invariant, so the clause's job is to *name* it explicitly rather than to
  substitute for a scoped check.
- **The composer cannot know a phase's touched paths.** Phase 2's fix is instruction text, not
  path interpolation. Recorded here because the research recommendation's phrasing invites the
  wrong implementation.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Sibling 452 declares `context/formats/plan-format.md` in its own `file_scope`; this plan edits the same file in Phases 2 and 4 | H | H | Cross-Task Territory protocol, strictly: re-read the file immediately before each edit; stage only this task's own hunks with an explicit file list (never a directory or glob add); if a foreign hunk is found inside the "Batch-aware deferral" subsection, STOP and report rather than merging blind. 452's declared concern is Tier-Justification validation, a different subsection -- an overlap inside the deferral subsection itself is the signal to stop. |
| A third resolution branch in the composer regresses Group 19's flag-absent byte-identity assertion | H | M | Gate the whole `project_gates` block inside the existing `[ "$phase" = "implement" ] && [ "$batch_gate_deferral_flag" = "true" ]` conjunct, never outside it; extend Group 19's byte-identity case rather than replacing it. |
| A declared project gate that cannot take path arguments reintroduces a full, expensive sweep per phase | M | M | Carry `accepts_paths` on the entry. An entry that accepts paths is named with "append this phase's own touched paths"; one that does not is named with the instruction to run it DETACHED under `context/patterns/bounded-build-waiter.md`'s bounded `kill -0` wait -- the same treatment the existing UNMAPPABLE CRITERION clause already mandates -- and the directive states the run-now-scoped vs. defer-once-per-batch trade-off explicitly rather than silently picking the expensive side. |
| A malformed `project_gates` declaration silently yields no third form, reproducing the original silence in a new guise | M | M | Follow `verification-scope-lib.sh`'s absolute fail-open posture: malformed yields an empty array, observably identical to "none declared" -- and the fallback clause of Phase 3 fires in both cases, so the reader is never met with silence either way. Unlike `closing_gate`, no loud-failure exception is added here; stated explicitly in the Decisions Settled entry. |
| Gate 20 (orchestrator context budget) collision from growing the directive or the contract docs | M | L | **Checked at authoring time, not a collision.** `context/config/orchestrator-context-budget.json` covers exactly two files (`commands/orchestrate.md`, `skills/skill-orchestrate/SKILL.md`) plus an eager-load total whose four channels are the parent-chain CLAUDE.md files, the merged claudemd, `@`-imports, and `rules/*.md`. None of this plan's seven files is in that set. Headroom on the eager total is only 68 B (71,832 measured vs. 71,900 baseline), so this remains worth not disturbing -- which this plan does not. |
| Shell-lint findings on the new reader function or composer branch | L | M | Run the repository's sanctioned entry point, `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh`, on each edited script within its own phase and check its exit status, before that phase closes -- never the bare `shellcheck` binary. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |
| 3 | 4 | 3 |
| 4 | 5 | 1, 2, 3, 4 |

Phases within the same wave can execute in parallel.

### Phase 1: Resolve `project_gates` -- reader, schema, decision record [COMPLETED]

**Goal**: `verification_scope.project_gates` stops being a reserved name and becomes a read,
documented, tested declaration with the same depth of writeup `closing_gate` already has.

**Tasks**:
- [x] Re-read `scripts/lib/verification-scope-lib.sh` immediately before editing (sibling
      concurrency on a shared tree).
- [x] Add `verification_scope_project_gates <repo_root>` as the library's sixth exported function,
      structurally modeled on `verification_scope_closing_gate`: load the object via
      `_vsl_load_scope_json`, emit one compact JSON object per line for each well-formed entry,
      emit nothing for absent / malformed / not-an-array / declared-as-a-string (the current
      reserved placeholder value). Never `exit`, never set shell options, always return 0,
      `_vsl_`-prefix any new internal.
- [x] Define the entry shape inside the reader's own validation: `name` (non-empty string),
      `command` (non-empty string), `input_corpus` (non-empty array of repo-root-relative path
      prefixes, mirroring `gate-registry.data`'s field of the same name), and `accepts_paths`
      (boolean, default `false` -- whether the command takes explicit touched-path arguments
      appended). A malformed entry is dropped; its well-formed siblings are kept.
- [x] Update the library header: replace `"project_gates": ...,` in the declaration-point JSON
      block with the real shape; rewrite the "`project_gates` is a RESERVED field name... this
      library does not read or validate it" paragraph to state the resolution and name function
      (f); change "Five exported functions" to six and add (f)'s own entry; add
      `scripts/orchestrate-build-dispatch.sh` to the Consumers list.
- [x] Extend `scripts/tests/test-verification-scope-lib.sh`: narrow the existing
      reserved-fields-ignored case to `closing_gate` alone, then add cases for a well-formed
      two-entry array (both emitted, in declaration order), a malformed entry beside a
      well-formed one (only the well-formed one emitted), the key absent (empty output), and the
      key declared as the bare string `"reserved"` (empty output, no crash -- the
      backward-compatibility case).
- [x] Rewrite `context/standards/repo-level-declarations.md`'s Entry Schema `project_gates`
      bullet from the RESERVED stub into the full field writeup (shape, per-field defaults,
      the `accepts_paths` semantics, the consumer), update the Entry Schema JSON block, and add
      the matching fail-open table rows (`project_gates` absent / malformed / entry malformed).
- [x] Rewrite that document's "Decisions Settled" `project_gates` bullet to `closing_gate`'s
      depth: consumer, invocation contract, fail-open row, and the explicit statement that **no**
      loud-failure exception applies to this field -- an undeclared or unmatched `project_gates`
      falls to the existing OWED-NOT-PAID plus once-per-batch-close path, which is itself
      never-forgiven, so there is nothing here for a synthetic finding to protect against.
- [x] Record each issue and win via `issue-record.sh` as it arises.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: the covering set the suite resolver returns for this phase's paths is
`test-verification-scope-lib.sh` (the library's own suite) plus `test-batch-admission-lib.sh`,
`test-orchestrate-batch-gate.sh`, and `test-verify-touched.sh` (the three existing consumers of
the library's other readers); run all four, which together cover every surface that reads this
library, and no other surface reads the new reader until Phase 3 adds its first consumer.

**Scope Hypothesis**: the four-field entry shape above is this plan's proposal, not a
pre-existing schema. Confirm before writing the reader by grepping `project_gates` across the
source store: the expected hit set is exactly the three reservation sites verified at authoring
time (`scripts/lib/verification-scope-lib.sh:28,33`,
`scripts/tests/test-verification-scope-lib.sh:101-104`,
`context/standards/repo-level-declarations.md:135,179,186,229-232`). A fourth site expecting a
different shape means adopt that shape and say so, rather than landing a competing one.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/verification-scope-lib.sh` - add the sixth reader; update the header declaration block, reservation paragraph, function count, and consumers list
- `agent-system/extensions/core/scripts/tests/test-verification-scope-lib.sh` - real declared-field coverage replacing the reserved-field placeholder case
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - Entry Schema bullet and JSON block, fail-open table rows, Decisions Settled entry

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-verification-scope-lib.sh` passes,
  including every new case
- `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh` exits 0 over the edited library
- `verification_scope_project_gates /home/benjamin/.config/nvim` prints **nothing** -- this
  repository declares no `project_gates`, so the fail-open-on-absence guarantee must hold here
  byte-for-byte
- No occurrence of "reserved" or "unresolved" remains attached to `project_gates` in any of the
  three edited files

---

### Phase 2: Stop the directive instructing the branch-wide invocation [COMPLETED]

**Goal**: The directive names `verify-touched.sh` **with this phase's own touched paths as
explicit arguments**, and states why the bare no-argument form is wrong under batch concurrency.

**Tasks**:
- [x] Re-read the `## Batch Gate Deferral` block in `scripts/orchestrate-build-dispatch.sh`
      immediately before editing.
- [x] Replace the `"(no arguments: it derives touched paths itself from the working tree plus the
      committed diff against its own determined base..."` wording with text instructing the agent
      to append the files **this phase itself** touched as explicit `PATH...` arguments (which
      `verify-touched.sh` documents as "overriding the default derivation entirely"), and naming
      the hazard plainly: the bare form's default derivation is the union of the working tree and
      everything committed since the determined base, which under a multi-task batch on one
      shared tree is every sibling's edits too, not this phase's.
- [x] Do **not** attempt to interpolate literal paths -- the composer has no access to them at
      dispatch-build time. Keep the resolved-script-path interpolation exactly as it is, and keep
      the "never a hand-assembled `run-all.sh --only SUITE[,SUITE...]`" clause.
- [x] Apply the same wording change to `context/formats/plan-format.md`'s "Batch-aware deferral"
      sentence beginning "`verify-touched.sh` with no arguments derives those touched paths
      itself", keeping the surrounding "narrow means naming this one command" ruling intact.
- [x] Add a Group 19 case to `scripts/tests/test-orchestrate-build-dispatch.sh`, inside the
      existing resolved-candidate positive block, asserting the emitted directive names explicit
      touched-path arguments and no longer carries the literal "no arguments" phrasing.
- [x] Record each issue and win via `issue-record.sh` as it arises.

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: Group 19 of `test-orchestrate-build-dispatch.sh` is the only suite
asserting anything about this composed block's text, and the `plan-format.md` edit is covered by
that same group's heading-string consumer loop -- but the resolver's full covering set for these
paths is wider and is run in whole rather than hand-picked: `test-orchestrate-build-dispatch.sh`
plus `test-force-phases.sh`, `test-lean-challenge-snapshot.sh`,
`test-orchestrate-build-aux-dispatch.sh`, `test-orchestrate-context-growth.sh`,
`test-orchestrate-cycle-plan.sh`, `test-orchestrate-record-decision.sh`,
`test-orchestrate-recover-message-findings.sh`, `test-orchestrate-unwind-dispatch.sh`,
`test-phase-heading-patterns.sh`, `test-plan-file-scope-harvest.sh`,
`test-resume-scan-nonconformance.sh`, and `test-routing-resolution.sh`. The scoped touched-path
entry point resolves and runs exactly that set.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` - the resolved verify-touched invocation wording inside the deferral block
- `agent-system/extensions/core/context/formats/plan-format.md` - the matching sentence in the "Batch-aware deferral" subsection
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - Group 19 explicit-arguments assertion

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` passes,
  Group 19 included, with the flag-absent byte-identity case still green
- The composed directive, built against the suite's fixture with deployed candidates planted,
  contains no "no arguments" phrasing
- `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh` exits 0 over the composer

---

### Phase 3: The third narrowing form, and the no-applicable-form clause [COMPLETED]

**Goal**: The directive resolves the consumer repository's declared project gates and names the
matching ones as a third narrowing form; when no form reaches a touched path, it says so and
names the sanctioned discharge instead of leaving the reader to guess.

**Tasks**:
- [x] Re-read the deferral block immediately before editing.
- [x] Inside the existing `[ "$phase" = "implement" ] && [ "$batch_gate_deferral_flag" = "true" ]`
      conjunct only -- never outside it -- source `lib/verification-scope-lib.sh` via the same
      `SCRIPT_DIR`-relative, existence-checked pattern the block already uses for
      `lib/phase-heading-patterns.sh`, and call
      `verification_scope_project_gates "$SKILL_REPO_ROOT"`.
- [x] When one or more entries resolve: emit a third narrowing form naming each entry's `name`,
      its `command`, and its `input_corpus` prefixes (so a reader can tell for itself whether the
      entry reaches what this phase touched), carrying the same "record this as the scoped
      discharge" obligation the existing two forms carry.
- [x] Render the `accepts_paths` distinction: an entry that accepts path arguments is named with
      the instruction to append this phase's own touched paths; one that does not is named with
      the instruction to run it DETACHED under `context/patterns/bounded-build-waiter.md`'s
      bounded `kill -0` wait, and the directive states the run-now-scoped versus
      defer-to-the-close trade-off as an explicit choice rather than silently taking the
      expensive side.
- [x] Emit the NO APPLICABLE NARROWING FORM clause whenever a touched path is reached by none of
      the three forms: state that explicitly, point at `verify-touched.sh`'s own OWED-NOT-PAID
      classification plus the once-per-invocation close (the declared
      `verification_scope.closing_gate` where one exists, `verify-deploy.sh` otherwise), and
      define what counts as a recorded scoped discharge -- the phase's verification notes name
      which form ran, over which paths, and state that the complete set is deferred to the
      orchestration close, never waived.
- [x] When no `project_gates` are declared (this repository's state today), emit no third form at
      all -- only the fallback clause. Never a dead form naming a command nobody declared.
- [x] Add Group 19 cases: a planted `.claude-extensions.json` carrying a well-formed
      `project_gates` entry whose `input_corpus` covers a path outside the deploy tree (directive
      names that entry's command and corpus); no `project_gates` declared (no third form, fallback
      clause present); and the flag-absent byte-identity case still passing unchanged.
- [x] Record each issue and win via `issue-record.sh` as it arises.

**Timing**: 2 hours

**Depends on**: 1, 2

**Verification Tier**: local

**Tier Justification**: Group 19 of `test-orchestrate-build-dispatch.sh` owns every assertion
about this composed block, including the byte-identity-when-flag-absent guard that is the one real
regression surface a third resolution branch threatens; the resolver's full covering set for these
two paths -- that suite plus `test-force-phases.sh`, `test-orchestrate-build-aux-dispatch.sh`,
`test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-record-decision.sh`, `test-orchestrate-recover-message-findings.sh`,
`test-orchestrate-unwind-dispatch.sh`, and `test-routing-resolution.sh` -- is run in whole via the
scoped touched-path entry point, not hand-picked.

**Scope Hypothesis**: this phase assumes a Group 19 case can plant a `.claude-extensions.json`
that the SUT's own `SKILL_REPO_ROOT` resolves to. Confirm by reading how the suite builds
`$FIXTURE` and how the SUT derives `SKILL_REPO_ROOT` before writing the case. If
`SKILL_REPO_ROOT` does not resolve to `$FIXTURE`, plant the file wherever the SUT actually reads
from and say so in the case's own comment -- never assert against a path the SUT never consults.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` - third-form resolution
  and emission; the no-applicable-form clause
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - Group 19
  declared-entry, no-entry, and byte-identity cases

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` passes in
  full, every Group 19 case included
- Built against this repository (which declares no `project_gates`), the composed directive gains
  no third form and does carry the fallback clause
- Built against a planted declaration, it names that entry's command and `input_corpus`
- A research- and a plan-phase build with `--batch-gate-deferral` passed still emit no
  `## Batch Gate Deferral` section at all
- `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh` exits 0 over the composer

---

### Phase 4: Make the three surfaces agree [COMPLETED]

**Goal**: The composed directive, `context/contracts/batch-gate-stage.md`, and `plan-format.md`'s
"Batch-aware deferral" subsection all describe the same three narrowing forms and the same
fallback rung.

**Tasks**:
- [x] Re-read `context/contracts/batch-gate-stage.md` immediately before editing.
- [x] In its "Narrowing-invocation paths are resolved, not hardcoded" section, replace the stale
      first form (`run-all.sh --only SUITE[,SUITE...]`) and its stale candidate paths
      (`.claude/scripts/tests/run-all.sh` / the source-store equivalent) with the
      `verify-touched.sh` pair the composer actually resolves; then state the third
      `project_gates` form and that it too is resolved from a declaration, never hardcoded.
- [x] Re-anchor the "The two narrowing invocations are not flag-symmetric" paragraph on
      `verify-touched.sh` -- which does not parse `--skip-unchanged` -- instead of
      `run-all.sh --only`, preserving the substantive asymmetry claim about the
      `--only-gate` form's cheap probe.
- [x] In `plan-format.md`'s "Batch-aware deferral" subsection, add the third form and the
      no-applicable-form rung, stated as a rung **below** `project_gates` rather than a
      replacement for it, and reconcile it with the existing "Unmappable criterion" paragraph:
      the unmappable case is a criterion no form can **express**; the new rung is a touched path
      no form **reaches**. Two distinct conditions, both never-forgiven -- say so, so a reader
      cannot read one as absorbing the other.
- [x] Read all three surfaces back to back and state the agreement explicitly in the phase's own
      verification notes (which forms each names, in what order, with what fallback).
- [x] Record each issue and win via `issue-record.sh` as it arises.

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: Group 19's heading-string consumer loop is the only mechanical check over
these two documents' deferral text; the three-way agreement itself is a prose claim this phase
discharges by reading all three surfaces, which no suite can assert for it.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` - the resolved-not-
  hardcoded section and the flag-symmetry paragraph
- `agent-system/extensions/core/context/formats/plan-format.md` - the third form and the
  fallback rung in "Batch-aware deferral"; reconciliation with "Unmappable criterion"

**Verification**:
- No document under `context/` names `run-all.sh --only` as a narrowing **form** any more (its
  mention inside the composer's own "never hand-assemble" clause is correct and stays)
- All three surfaces name the same three forms in the same order with the same fallback
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` passes,
  Group 19's heading-string consumer loop included

---

### Phase 5: Final scoped verification and cross-surface audit [COMPLETED]

**Goal**: Confirm the whole change is coherent, uncontaminated by sibling edits, and verified
against its own touched paths -- with the complete gate set explicitly deferred to the
orchestration close.

**Tasks**:
- [x] Re-read every file this plan touched and confirm no sibling has overwritten a hunk: check
      `git log --oneline` for foreign commits over the seven paths and `git diff` for foreign
      uncommitted modifications. If either appears, STOP and report rather than proceeding.
- [x] Grep `project_gates` across the source store and confirm every occurrence now states the
      resolved design -- no residual "reserved" or "unresolved" wording in the library header, the
      test comment, or `repo-level-declarations.md`.
- [x] Grep `run-all.sh --only` across `context/` and confirm no document still names it as a
      narrowing form.
- [x] Confirm the invariant text is intact and unweakened in all three surfaces: the complete gate
      set runs exactly once per invocation, at the orchestration close, deferred and never
      forgiven.
- [x] Run the scoped touched-path check over this task's own modified paths, passing them as
      explicit arguments -- the very form Phase 2 installed:
      `bash .claude/scripts/verify-touched.sh <this task's modified paths>`, or the
      `agent-system/extensions/core/scripts/verify-touched.sh` form when the deployed mirror is
      absent. Record its verdict verbatim, including any pre-existing failure and the evidence it
      is pre-existing.
- [x] State explicitly, in this phase's verification notes, that the complete gate set is deferred
      to this orchestration's close (Move 4's batch gate stage) and is not independently run here.
- [x] Record each issue and win via `issue-record.sh`; if this phase genuinely found nothing to
      record, attest that explicitly rather than recording silently nothing.

**Timing**: 1 hour

**Depends on**: 1, 2, 3, 4

**Verification Tier**: full

**Files to modify**:
- (none -- this phase reads, audits, and verifies; it writes nothing outside `specs/**`)

**Verification**:
- The scoped touched-path check over this task's own modified paths, invoked with those paths as
  explicit arguments, reports a verdict that is recorded verbatim; any failure is either fixed or
  shown to be pre-existing and unrelated with the evidence stated
- Under `/orchestrate`, the complete gate set is deferred to the orchestration close and that
  deferral is stated in the phase's notes -- this phase does not invoke an independent full
  battery. A standalone, non-orchestrated run of this phase (no Move 4 to defer to) instead runs
  the complete gate set directly
- The three greps above return the expected empty or expected-only result sets
- `bash agent-system/extensions/core/scripts/tests/test-verification-scope-lib.sh` and
  `bash agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` both pass

---

## Testing & Validation

- [x] `test-verification-scope-lib.sh` passes with real `project_gates` coverage: well-formed
      array, malformed entry dropped beside a kept sibling, key absent, key declared as the old
      reserved string *(completed: 38/38 against source-store)*
- [x] `test-orchestrate-build-dispatch.sh` Group 19 passes with: explicit-touched-path arguments
      asserted; a declared `project_gates` entry named in the directive; no third form when none
      is declared, with the fallback clause present; flag-absent byte-identity preserved;
      research/plan phases still emitting nothing *(completed: 249/249 against source-store)*
- [x] `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh` exits 0 over both
      `verification-scope-lib.sh` and `orchestrate-build-dispatch.sh` *(completed: 0 findings)*
- [x] This repository, declaring no `project_gates`, is behaviorally unchanged apart from the
      Phase 2 wording fix and the fallback clause -- the fail-open guarantee holds *(completed)*
- [x] All three named surfaces agree on the three forms and the fallback rung *(completed)*
- [x] The never-forgiven invariant is textually intact in all three surfaces *(completed)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/verification-scope-lib.sh` -- sixth exported reader
- `agent-system/extensions/core/scripts/tests/test-verification-scope-lib.sh` -- new coverage
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` -- resolved schema
  and Decisions Settled entry
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` -- explicit-path wording,
  third narrowing form, no-applicable-form clause
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` -- Group 19
  extensions
- `agent-system/extensions/core/context/formats/plan-format.md` -- "Batch-aware deferral" updates
- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` -- de-staled and extended
  narrowing-form description
- `specs/599_batch_gate_deferral_narrowing_for_project_sources/issues.jsonl` -- per-phase issue
  and win entries

## Rollback/Contingency

Every edit is to an existing, already-deployed file; nothing is added to any manifest and no
whole-tree regeneration is invoked, so there is no deploy surface to unwind. Each phase commits
its own green sub-steps, so reverting is a per-phase `git revert` of that phase's own commits.
Phases 1 and 2 are independent of each other and of Phases 3-5: Phase 2 alone fixes the
best-evidenced defect and can stand if the `project_gates` work is abandoned, and Phase 1 alone
leaves a documented, tested, unconsumed reader -- harmless, since nothing reads it until Phase 3.
If Phase 3's composer branch proves unsafe, revert Phase 3 and 4's composer hunks and keep Phases
1 and 2; the declaration surface then stays resolved and documented with its consumer deferred,
which is a coherent resting state rather than a half-landed one.
