# Implementation Plan: Task #518

- **Task**: 518 - handoff_blockers_admission_contract_at_authoring_sites
- **Status**: [IMPLEMENTING]
- **Effort**: 5.25 hours
- **Dependencies**: 435 (completed), 472 (completed), 473 (completed) -- all three edges discharged; see Premise Re-Validation
- **Research Inputs**: specs/518_handoff_blockers_admission_contract_at_authoring_sites/reports/01_handoff-blockers-admission-contract.md
- **Artifacts**: plans/01_handoff-blockers-admission-contract.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: be0c5480ca3e9ee13528e500f67dc3aa6fdce983

## Overview

Forty-four handoff-authoring agent contracts carry an anti-omission instruction about
`blockers[]` ("write both every time") with no admission criterion, which is the exact hole that
admitted a self-described non-blocker and stranded a task. The chosen approach extends the
existing paragraph in place at every one of those sites with an admission criterion, a
continuation-on-partial statement, and the routing asymmetry -- then canonicalizes that text as
a contract fragment and adds a derived-population presence lint plus its fixture suite, so the
44 copies cannot silently decay. The `--hard`-only wrap-up contract's blocked-versus-partial
subsection is separately corrected to explain that omitting the continuation pointer, not
populating `blockers[]`, is what routes to human escalation.

### Premise Re-Validation (Carried-Figure Discipline)

Every flagged line from the dispatch was checked against live state at plan time. Results,
stated explicitly even where unchanged:

| Dispatch claim | Live verdict at plan time |
|---|---|
| "43 files under `agent-system/extensions/*/` carry the identical boilerplate paragraph" | **Corrected to 44.** `grep -rl "BOTH required top-level fields" agent-system/extensions/` returns 44. Research reported 44; plan carries 44 as a Scope Hypothesis in Phase 2. No conclusion changes -- the extra file is in an already-enumerated family. |
| "ZERO of them contain the string `continuation_path`" | **Confirmed.** `grep -l continuation_path` over the 44 returns 0. |
| "ZERO state that `blockers[]` is length-counted" | **Confirmed.** `grep -lE "length-count\|blockers \| length"` over the 44 returns 0. |
| Triage order: `if $cont` -> implement; `elif ($bc > 0)` -> needs_human; `else` -> implement | **Confirmed, with one refinement.** `orchestrate-triage-classify.sh` lines 488-511 interpose an effective-count carve-out: `$eff_bc` is `max($bc - 1, 0)` when a fresh `.plan-revised.json` supersession sentinel applies, and a fourth `elif $sup` arm routes to implement. The asymmetry the record is about is unaffected: `$cont` is still tested first and still wins regardless of `blockers[]`. |
| "a continuation pointer ALONE would have routed to implement with the blocker entry still present" | **Confirmed** against the live script and `continuation-pointer-lib.sh` (either the flat `continuation_path` or a nested object-shaped `continuation_context.handoff_path` satisfies it). |
| `wrap-up.md` reads as a bare template and never attributes the routing to the pointer's absence | **Confirmed**, and one defect beyond the dispatch's framing was found -- see "What the dispatch did not know" below. |
| "`hooks/validate-handoff-location.sh` rejects an ABSENT `blockers` key with exit 2, but nothing checks what an entry asserts" | **Confirmed.** `validate-handoff.sh` Check 5 is a deliberate non-fatal `log_warn` with an in-line rationale; no check reads entry content for blocking-ness. |
| Approach (B)'s candidate host `phase-closure.md` | **Confirmed non-viable.** 15 of the 44 reference it; 29 do not. |
| "435 -- Concurrent edits to the same 44 files are a live conflict risk" | **Retired.** 435 is archived `completed`; 472 is `completed`; 473 is `completed`. All three dependency edges are discharged and the corpus is static for this run. The file list is still re-confirmed at implement time (Phase 2's Scope Hypothesis), but not against a concurrent writer. |
| "472 ... acceptance item 2 cannot be discharged before 472's verdict lands" | **Discharged.** 472 is `completed`; its recorded Check 5 verdict is that the WARN stays non-fatal and all three surfaces already agree. Acceptance item 2 is therefore pure prose addition at the authoring sites, and this plan does not touch `validate-handoff.sh`, `handoff-schema.md`, or the WARN/FAIL question. |

### What the dispatch did not know (new at plan time)

Three measurements change the shape of the work and are the basis for the approach decision:

1. **`wrap-up.md` contradicts itself internally, not only the engine's behavior.** Its field
   list (line 127) says `continuation_path` is the "Path to the handoff markdown artifact if
   `status != "implemented"`", and its own `## Continuation Handoff Markdown` section says that
   when `status = "partial"` or `"blocked"` the agent "MUST also write a handoff markdown
   artifact at `continuation_path`". The blocked-versus-partial subsection in between
   nevertheless prescribes "a populated `blockers[]` entry and no `continuation_path`". Two
   sections of one file give opposite instructions for the same case. Acceptance item 3 cannot
   be closed by adding an explanatory sentence alone; the subsection has to be reconciled with
   the two surrounding statements it contradicts.
2. **The authoring-site population is mechanically derivable and coincides exactly with the 44.**
   `lint-agent-contracts.sh` Check J already enumerates handoff writers by derivation
   (`enumerate_dispatchable_agents` + `_check_j_locate_handoff_section`, with a recorded
   exclusion array and a stale-exclusion sweep) and its writer count at the starting commit is
   **exactly 44 PASS lines** -- the same population as the boilerplate grep. A presence lint for
   the new text can reuse that derivation with no curated 44-entry array, and Check N's
   curated-array nets (which cover only Check G's and Check M's arrays) need no extension.
3. **The fragment-plus-lint shape is the established precedent for this exact corpus.** Every
   other canonical paragraph propagated across these agents has a single authoritative fragment
   under `agent-system/extensions/core/context/contracts/` plus a lint that greps a distinctive
   anchor substring extracted from the fragment at runtime: `no-task-references-bullet.md`
   (Checks C/G/H), `return-meta-artifacts-template.md` (Check F), `modified-files-bullet.md`
   (Check L), `plan-status-ownership.md` (Check G). Adding this record's sentences with no
   fragment and no lint would make them the only unenforced canonical paragraph in the corpus.

### Research Integration

The research report's two load-bearing conclusions are adopted: approach (B) is ruled out on
measured non-coverage of its only named host (re-confirmed: 15/44), and approach (C) is ruled out
for the admission criterion because "self-evidently non-blocking" is not decidable from entry
text. Its recommendation 5 is adopted in the stronger form the `--hard`-only measurement forces:
the asymmetry is stated at the per-site prose (the only surface standard mode reaches) and
`wrap-up.md` cross-references it. Its recommendation 1's "specify the exact two sentences to
append verbatim" is implemented as a canonical fragment file (Phase 1) rather than as prose
inside this plan, because the fragment is also what the lint reads at runtime.

### Approach Decision (required by the dispatch: choose and record why)

**Chosen: (A) prose at every site, canonicalized as a fragment and guarded by a presence lint.**
Recorded reasoning per candidate:

- **(A) adopted.** It is the only approach that reaches all 44 sites including the 29 that load
  no shared contract file, and it needs no new runtime loading mechanism. The duplication cost
  the dispatch flagged against (A) is real but is mitigated, not paid twice: the fragment gives
  the wording one authoritative home and the lint makes drift or omission a `[FAIL]`.
- **(B) rejected on measurement, not caution.** `phase-closure.md` covers 15 of 44. No file is
  loaded by all 44 -- the paragraph is duplicated precisely because no common host exists.
  Introducing one would require a per-site reference edit at all 44 anyway (the same edit count
  as (A)) plus an unverified host-creation step, and `wrap-up.md` cannot serve because it is
  `--hard`-only by its own header. Centralizing the runtime *load* remains a legitimate
  follow-on record; it is not a substitute for the prose this record owes.
- **(C) rejected for the admission criterion; this is acceptance item 4's explicit record.** No
  mechanical check is added that inspects what a `blockers[]` entry asserts. Reason: blocking-ness
  is a semantic property of the entry's claim, not a syntactic property of its text -- the
  observed entry was a well-formed object whose own prose ended "No blocker prevents resuming
  phases 4-8 in a normal dispatch", so any text-keyed predicate would either miss it or
  false-positive on a genuine blocker that mentions a resolution. The continuation-pointer half
  of (C) is 472's, closed as a deliberate non-escalating WARN, and is not reopened. A guard
  forcing a pointer whenever blockers exist would also break the legitimate external-blocker
  case where `needs_human` is the wanted routing.
- **(D) adopted explicitly, not inherited.** The admission criterion comes from (A); the
  continuation-pointer statement conforms to 472's landed verdict rather than re-deciding it.
- **One addition beyond the four candidates, stated so it is not mistaken for (C):** Phases 4-5
  add a lint over the *authoring prose*, not over the handoff artifact. It asserts that the
  admission sentence is present inside each writer's bounded handoff-writing section. It is a
  drift guard on 44 duplicated copies, in the shape Checks C/F/G/H/J/L/M already use; it makes no
  judgment about any `blockers[]` entry and is not the mechanical guard acceptance item 4 asks
  about.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and `roadmap_flag` is not set, so no roadmap
consultation or roadmap phases apply.

## Goals & Non-Goals

**Goals**:

- State at every handoff-authoring site that the engine length-counts `blockers[]` and never
  reads entry content, that an entry asserts progress is prevented, and that `summary` is the
  home for a resolved or informational note (acceptance 1).
- State the continuation-on-partial requirement at those same sites, conforming to 472's landed
  Check 5 verdict (acceptance 2).
- State the routing asymmetry once, at the standard-mode-reachable site, with `wrap-up.md`
  pointing at it rather than duplicating it (acceptance 5).
- Reconcile `wrap-up.md`'s blocked-versus-partial subsection with the engine's behavior and with
  the two statements elsewhere in that same file it currently contradicts (acceptance 3).
- Record explicitly that no mechanical admission guard is added, and why (acceptance 4).
- Give the 44 duplicated copies one authoritative source and a presence lint, so this paragraph
  does not decay the way its anti-omission predecessor did.

**Non-Goals**:

- Changing `validate-handoff.sh` Check 5 from WARN to FAIL, or touching the validator,
  `orchestrator-handoff-schema.json`, or `handoff-schema.md`'s ruling language. 472 owns and
  closed that question.
- Restating or re-deciding the `blockers[]` element *shape* (`{phase, target}` canonical,
  `{description, phase, severity}` retired). 472 owns it; the two sites that already carry the
  shape sentence keep it unchanged.
- Any check that inspects a `blockers[]` entry's content for blocking-ness (approach C).
- Creating a new universally-loaded runtime context host (approach B).
- Editing any deployed `.claude/**` file by hand. The deployed tree is regenerated in Phase 6.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A 44-file hand-edit lands inconsistent text, defeating the lint and the point | H | H | Phase 2 inserts a byte-identical new paragraph by script at a measured-uniform anchor, then verifies by grep that the count of sites carrying the exact sentence equals the site count. The lint added in Phase 4 is the durable form of the same check. |
| Three paragraph variants exist (41 short, 2 extended with 472's shape sentence, 1 reflowed in `reviser-agent.md`); a sed keyed on the final sentence matches only 43 of 44 | M | H (already measured) | Phase 2 inserts at the paragraph-terminating blank line, located by scanning forward from the `BOTH required top-level fields` opener. All 44 were verified blank-line-terminated at plan time, so this anchor is variant-insensitive. A new paragraph is appended rather than editing existing sentences, so no variant is reflowed or mangled. |
| The new paragraph lands outside Check J's bounded handoff-writing section at some site, so a section-scoped lint cannot see it | M | L | Insertion is immediately after the existing boilerplate paragraph, which is already inside that section at all 44 sites (Check J passes on all 44 today). Phase 4's own lint run over the real corpus is the proof; a site where it lands outside produces a `[FAIL]` naming that file. |
| Scope creep: the lint and fixture suite (Phases 4-5) are read as adopting approach (C) | M | M | The fragment's own text and this plan's Approach Decision state the distinction explicitly. Phases 4-5 are a separable tail: Phases 1-3 alone discharge acceptance items 1, 2, 3, 5 and the recording half of 4. |
| Adding a fifth lint-agent-contracts sibling suite without a `suite-selection-noclass.data` row means future agent-file edits never select it | M | M | Phase 5 declares that data row in its own `Files to modify` and adds it in the same phase; `test-suite-selection-data-shape.sh` (green at the starting commit) validates row shape and that every named suite exists. |
| Re-opening the Check 5 WARN/FAIL question during implementation, because the WARN looks like an oversight when met fresh | M | M | The fragment states the WARN's deliberate non-escalating rationale inline, so a future reader does not need to rediscover it. The Non-Goals above name it as out of scope. |
| `wrap-up.md` resolves to no suite (`OWED`) so its edit is covered by no narrow check | L | H (already measured) | Phase 3 records the OWED classification explicitly and defers that path to the once-per-invocation close, per plan-format's no-applicable-narrowing-form rung. It is never treated as satisfied. |

### Measured baseline at the starting commit (be0c5480ca3e9ee13528e500f67dc3aa6fdce983)

Recorded because later phases' criteria are phrased against it:

- `bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` -> exit 0,
  **407 passed / 12 warnings / 0 failed**. Check J reports **44** handoff-writer PASS lines.
- `test-lint-agent-contracts.sh` -> exit 0, 61 passed / 0 failed.
- `test-lint-agent-contracts-handoff-section.sh` -> exit 0, 9 passed / 0 failed.
- `test-lint-agent-contracts-heartbeat.sh` -> exit 0, 6 passed / 0 failed.
- `test-lint-agent-contracts-await-notification.sh` -> exit 0, 6 passed / 0 failed.
- `test-suite-selection-data-shape.sh` -> exit 0, 12 passed / 0 failed.

All six are green at the starting commit, so the phase criteria below are phrased **absolutely**
(exit 0, zero failures), not baseline-relative.

**The complete gate set could not be measured at plan time, and this is recorded rather than
guessed**: an unfiltered `bash agent-system/extensions/core/scripts/verify-deploy.sh` returned
`DEFERRED: a batch-gate-pending marker exists and this invocation is unfiltered -- the complete
gate set is already owed to that session's own once-per-invocation batch-gate stage.` No full-set
verdict is therefore asserted anywhere in this plan, and Phase 6's criterion is the scoped
touched-path check plus an explicit deferral to the orchestration close, exactly as
plan-format.md's `## Verification Tiers` prescribes under `/orchestrate`.

### Measured suite resolution for this plan's edit paths

From `suite_selection_select` and `unmapped_fallback_classify` at plan time, so the tier
justifications below name real outputs rather than guesses:

- The 44 authoring sites as a set -> `test-lint-agent-contracts.sh`,
  `test-lint-agent-contracts-heartbeat.sh`, `test-lint-agent-contracts-await-notification.sh`,
  `test-orchestrate-build-dispatch.sh`, `test-orchestrate-build-aux-dispatch.sh`,
  `test-orchestrate-cycle-plan.sh`, `test-orchestrate-cycle-postflight.sh`,
  `test-plan-file-scope-harvest.sh`, `test-lean-plan-compliance-check.sh`,
  `test-resume-scan-nonconformance.sh`, plus `__FULL_SWEEP__` for the extension-agent paths that
  have no basename-paired map row.
- That `__FULL_SWEEP__` is not a full-battery requirement: `unmapped_fallback_classify` was run
  over those same paths and classifies an extension agent file as
  `NO-SUITE-BY-CLASS` with
  `test-lint-agent-contracts.sh,test-lint-agent-contracts-handoff-section.sh,test-lint-agent-contracts-heartbeat.sh,test-lint-agent-contracts-await-notification.sh`
  (`suite-selection-noclass.data` line 51), which is what `verify-touched.sh` acts on. The raw
  selector's `__FULL_SWEEP__` and the wrapper's classified verdict are two different outputs and
  must not be conflated.
- `core/context/contracts/wrap-up.md` -> **`OWED`** (no map row and no class row), measured
  directly via `unmapped_fallback_classify`.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 1, 2 |
| 4 | 5 | 4 |
| 5 | 6 | 2, 3, 5 |

Phases within the same wave can execute in parallel.

---

### Phase 1: Author the Canonical Admission Fragment [COMPLETED]

**Goal**: Create the single authoritative source for the admission criterion, the
continuation-on-partial statement, and the routing asymmetry, in the established
fragment-plus-lint shape -- and record acceptance item 4's no-mechanical-guard decision in it.

**Tasks**:

- [x] Read `agent-system/extensions/core/context/contracts/modified-files-bullet.md` and
      `no-task-references-bullet.md` in full first; the new fragment follows their section
      shape (`## Generated-Copy Source, Not an @-Import`, the fenced canonical text,
      `## Classification Rule`, `## Placement`, `## What the Lint Verifies Mechanically`).
      Do not invent a different structure. *(completed)*
- [x] Create `agent-system/extensions/core/context/contracts/handoff-blockers-admission.md`. *(completed)*
- [x] In it, pin the canonical paragraph as a single fenced block, to be copied verbatim. It must
      state, in its own wording: (a) the base engine reads `blockers | length` and never reads an
      entry's content, so a self-described non-blocker is structurally indistinguishable from a
      live one; (b) an entry therefore asserts that progress is PREVENTED, and a resolved or
      informational retrospective note belongs in `summary`, which the engine does not count;
      (c) on `status: "partial"`, set `continuation_path` to this dispatch's own handoff markdown
      artifact; (d) the asymmetry, stated as the consequence pair -- a continuation pointer
      present routes a blocker-bearing `partial` to `implement`, its absence routes it to human
      escalation, so the two omissions are independently sufficient to strand the task. *(completed)*
- [x] Keep the fenced canonical text to one paragraph and give it a distinctive anchor substring
      the lint can extract with `grep -F` (the Check C/L mechanism: the lint greps the fragment
      at runtime for the anchor line, never a hardcoded copy). Record in the fragment which
      substring is the anchor. *(completed: one fenced block; anchor substring recorded inline in a "## The Canonical Paragraph" subsection)*
- [x] Add a `## Classification Rule` section stating that a file MUST carry the paragraph if and
      only if it is a handoff writer as Check J derives that population, and that the population
      is derived rather than curated -- no 44-entry array, and no Check N net extension (Check N
      covers only Check G's and Check M's arrays). *(completed)*
- [x] Add a section recording acceptance item 4's decision explicitly: no mechanical check
      inspects a `blockers[]` entry for blocking-ness; the reason is that blocking-ness is
      semantic, not syntactic, with the observed entry (a well-formed object whose own prose
      ended "No blocker prevents resuming phases 4-8 in a normal dispatch") as the worked
      counterexample; and the lint added by this record guards the PRESENCE of authoring prose,
      never a handoff's content. *(completed: "## Acceptance Item 4" section)*
- [x] State inline that `validate-handoff.sh` Check 5's non-fatal WARN is a deliberate ruling
      (rejecting the handoff would discard real work) and is not to be reopened, so a future
      reader does not rediscover it as an apparent oversight. *(completed)*
- [x] Confirm no task-number reference and no record-versioning language anywhere in the new
      file (`rules/no-task-references-in-deliverables.md`,
      `rules/no-record-versioning-in-deliverables.md`): cite `handoff-schema.md`,
      `orchestrate-triage-classify.sh`, and `validate-handoff.sh` by filename, never a task
      number, and state the current design without narrating a prior draft. *(completed: check-task-references.sh exits 0, manual grep for versioning markers found none)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: The phase creates one new markdown contract fragment with zero compile
or elaboration surface and no consumer yet (the lint that reads it does not exist until Phase 4);
`bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/contracts/handoff-blockers-admission.md` is the covering check.

**Files to modify**:

- `agent-system/extensions/core/context/contracts/handoff-blockers-admission.md` - new canonical
  fragment (created).

**Verification**:

- The file exists, is non-empty, and contains exactly one fenced canonical-text block.
- The fenced block contains all four required statements (a)-(d) above; read the block back and
  confirm each by name.
- `bash .claude/scripts/check-task-references.sh agent-system/extensions/core/context/contracts/handoff-blockers-admission.md`
  (or the repo-wide form filtered to this path) reports no finding for the new file.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/contracts/handoff-blockers-admission.md`
  runs and its verdict is recorded. Record the classification it prints for this path; if it
  reports `OWED`, record that the path is deferred to the once-per-invocation close rather than
  treating it as met.

---

### Phase 2: Propagate the Paragraph to Every Handoff-Authoring Site [COMPLETED]

**Goal**: Every handoff-authoring agent contract carries the canonical paragraph verbatim,
inserted without disturbing any of the three existing paragraph variants.

**Tasks**:

- [x] Re-measure the corpus first, before any edit:
      `grep -rl "BOTH required top-level fields" agent-system/extensions/ | sort`. Record the
      count and the file list. Do not proceed on this plan's figure of 44 without this
      re-measurement. *(completed: re-measured 44, identical to the plan's enumerated list)*
- [x] Cross-check that list against the derived writer population by running
      `bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` and counting
      Check J's handoff-writer PASS lines. If the two populations differ, stop and record the
      difference before editing: a writer that carries no boilerplate paragraph, or a
      boilerplate carrier that Check J does not treat as a writer, is a finding this phase must
      report rather than silently paper over. *(completed: Check J reports 44 PASS lines, diff against the boilerplate-grep list is empty -- identical populations)*
- [x] Write a single idempotent insertion script under the scratchpad (not in the repo) that,
      per file: locates the line containing `BOTH required top-level fields`, scans forward to
      the first blank line, and inserts the canonical paragraph (read from the Phase 1 fragment's
      fenced block, never retyped) followed by a blank line at that point. It must be a no-op on
      a file that already carries the paragraph, so a partial run is safely re-runnable.
      *(completed: insert-admission-paragraph.py in the session scratchpad; tested idempotent on a scratch copy before applying to the real corpus)*
- [x] Apply the script to every file in the measured list. Do not hand-edit any site; do not key
      the insertion on the paragraph's final sentence (that anchor matches 43 of 44 --
      `core/agents/reviser-agent.md` reflows it across lines). *(completed: all 44 files, 0 errors)*
- [x] Verify the inserted text is byte-identical across sites: extract the inserted paragraph
      from each file, hash it, and confirm exactly one distinct hash. *(completed: exactly 1 distinct sha256 across all 44, matching the fragment's own paragraph hash)*
- [x] Verify the paragraph landed inside each site's handoff-writing section, not after it, by
      confirming the insertion point still precedes whatever heading followed the original
      paragraph at each file. *(completed: no `#` heading line falls between the boilerplate open marker and the new anchor in any of the 44 files)*
- [x] Confirm the two sites carrying 472's element-shape sentence
      (`core/agents/general-implementation-agent.md`, `lean/agents/lean-implementation-agent.md`)
      retain it unchanged, and that `core/agents/reviser-agent.md`'s reflowed variant is
      otherwise untouched. *(completed: both element-shape sentences still present verbatim; reviser-agent.md's one-line boilerplate variant unchanged, new paragraph inserted after it)*
- [x] Confirm no task-number reference and no record-versioning language entered any edited file. *(completed: check-task-references.sh --quiet agent-system reports 0 occurrences; check-record-versioning.sh reports 0 BLOCKING; manual grep for versioning markers confirms all hits are pre-existing lines outside the inserted paragraph)*

**Timing**: 1.0 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: Every edit is an additive markdown paragraph inside one already-bounded
section per file, with no cross-file contract change, and
`bash agent-system/extensions/core/scripts/verify-touched.sh <the measured file list>` is the
covering check -- `suite_selection_select` was run over the measured 44 paths at plan time and
returns exactly `test-lint-agent-contracts.sh`,
`test-lint-agent-contracts-heartbeat.sh`, `test-lint-agent-contracts-await-notification.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-build-aux-dispatch.sh`,
`test-orchestrate-cycle-plan.sh`, `test-orchestrate-cycle-postflight.sh`,
`test-plan-file-scope-harvest.sh`, `test-lean-plan-compliance-check.sh`, and
`test-resume-scan-nonconformance.sh`, all of which that one invocation runs.

**Scope Hypothesis**: 44 handoff-authoring sites carry the paragraph, in three variants (41
byte-identical short, 2 extended with the element-shape sentence, 1 reflowed in
`core/agents/reviser-agent.md`), and all 44 are blank-line-terminated so one insertion anchor
serves all. Confirm by re-running the grep and the per-file paragraph hash at the start of this
phase, and by the Check J cross-check above. If the count differs from 44, edit the measured list
and record the delta -- never edit 44 files because this plan said 44.

**Commit Mode**: atomic-batch

Declared as a batch rather than per-substep because this phase's own verification criteria are
only satisfiable over the complete set: "exactly one distinct inserted-paragraph hash across the
corpus" and "a hit in every file of the measured corpus" cannot be green at any partial point.
The file set is pre-declared in `Files to modify` below and is not widened during the phase.

The measured handoff-authoring corpus (44 at plan time), each receiving the identical inserted
paragraph, enumerated at plan time as:

**Files to modify**:

- `agent-system/extensions/books/agents/books-implementation-agent.md` - insert canonical paragraph
- `agent-system/extensions/core/agents/general-implementation-agent.md` - insert canonical paragraph (retains the element-shape sentence)
- `agent-system/extensions/core/agents/planner-agent.md` - insert canonical paragraph
- `agent-system/extensions/core/agents/reviser-agent.md` - insert canonical paragraph (reflowed variant; insert only, do not reflow)
- `agent-system/extensions/cslib/agents/cslib-implementation-agent.md` - insert canonical paragraph
- `agent-system/extensions/cslib/agents/pr-review-implementation-agent.md` - insert canonical paragraph
- `agent-system/extensions/email/agents/email-implementation-agent.md` - insert canonical paragraph
- `agent-system/extensions/epidemiology/agents/epi-implement-agent.md` - insert canonical paragraph
- `agent-system/extensions/filetypes/agents/docx-edit-agent.md` - insert canonical paragraph
- `agent-system/extensions/filetypes/agents/filetypes-router-agent.md` - insert canonical paragraph
- `agent-system/extensions/filetypes/agents/filetypes-spreadsheet-agent.md` - insert canonical paragraph
- `agent-system/extensions/filetypes/agents/presentation-agent.md` - insert canonical paragraph
- `agent-system/extensions/filetypes/agents/scrape-agent.md` - insert canonical paragraph
- `agent-system/extensions/filetypes/agents/sheet-agent.md` - insert canonical paragraph
- `agent-system/extensions/founder/agents/analyze-agent.md` - insert canonical paragraph
- `agent-system/extensions/founder/agents/deck-builder-agent.md` - insert canonical paragraph
- `agent-system/extensions/founder/agents/deck-planner-agent.md` - insert canonical paragraph
- `agent-system/extensions/founder/agents/finance-agent.md` - insert canonical paragraph
- `agent-system/extensions/founder/agents/financial-analysis-agent.md` - insert canonical paragraph
- `agent-system/extensions/founder/agents/founder-implement-agent.md` - insert canonical paragraph
- `agent-system/extensions/founder/agents/founder-plan-agent.md` - insert canonical paragraph
- `agent-system/extensions/founder/agents/founder-spreadsheet-agent.md` - insert canonical paragraph
- `agent-system/extensions/founder/agents/legal-analysis-agent.md` - insert canonical paragraph
- `agent-system/extensions/founder/agents/legal-council-agent.md` - insert canonical paragraph
- `agent-system/extensions/founder/agents/market-agent.md` - insert canonical paragraph
- `agent-system/extensions/founder/agents/meeting-agent.md` - insert canonical paragraph
- `agent-system/extensions/founder/agents/project-agent.md` - insert canonical paragraph
- `agent-system/extensions/founder/agents/strategy-agent.md` - insert canonical paragraph
- `agent-system/extensions/latex/agents/latex-implementation-agent.md` - insert canonical paragraph
- `agent-system/extensions/lean/agents/lean-implementation-agent.md` - insert canonical paragraph (retains the element-shape sentence)
- `agent-system/extensions/nix/agents/nix-implementation-agent.md` - insert canonical paragraph
- `agent-system/extensions/nvim/agents/neovim-implementation-agent.md` - insert canonical paragraph
- `agent-system/extensions/present/agents/budget-agent.md` - insert canonical paragraph
- `agent-system/extensions/present/agents/funds-agent.md` - insert canonical paragraph
- `agent-system/extensions/present/agents/grant-agent.md` - insert canonical paragraph
- `agent-system/extensions/present/agents/slide-planner-agent.md` - insert canonical paragraph
- `agent-system/extensions/present/agents/slidev-assembly-agent.md` - insert canonical paragraph
- `agent-system/extensions/present/agents/timeline-agent.md` - insert canonical paragraph
- `agent-system/extensions/python/agents/python-implementation-agent.md` - insert canonical paragraph
- `agent-system/extensions/rust/agents/rust-implementation-agent.md` - insert canonical paragraph
- `agent-system/extensions/typescript/agents/typescript-implementation-agent.md` - insert canonical paragraph
- `agent-system/extensions/typst/agents/typst-implementation-agent.md` - insert canonical paragraph
- `agent-system/extensions/web/agents/web-implementation-agent.md` - insert canonical paragraph
- `agent-system/extensions/z3/agents/z3-implementation-agent.md` - insert canonical paragraph

**Verification**:

- A grep for the canonical paragraph's anchor substring returns a hit in every file of the
  measured corpus, and the per-file hash of the inserted paragraph yields exactly one distinct
  value.
- `bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` exits 0 with zero
  `[FAIL]` lines (baseline: exit 0, 0 failed, 12 warnings), and Check J still reports the same
  writer count as the pre-edit measurement.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <measured file list>` is run over
  this phase's own touched paths and its verdict recorded. Any path it classifies `OWED` is
  recorded as deferred to the once-per-invocation close, never as met.
- `bash .claude/scripts/check-task-references.sh` reports no new finding under
  `agent-system/**`.

---

### Phase 3: Reconcile the Wrap-Up Contract's Blocked-Versus-Partial Subsection [COMPLETED]

**Goal**: The `--hard` wrap-up contract explains that omitting the continuation pointer, not
populating `blockers[]`, is what routes a partial to human escalation -- and stops contradicting
the two statements elsewhere in its own file.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/context/contracts/wrap-up.md` in full around the
      three relevant places before editing: the `continuation_path` field-list bullet, the
      `### \`blocked\` vs. \`partial\`-with-\`blockers\`` subsection, and the
      `## Continuation Handoff Markdown` section. Confirm the internal contradiction still holds
      as this plan describes it; if the file has changed, record the difference and adapt.
      *(completed: contradiction confirmed unchanged from plan-time; also cross-checked against
      `handoff-schema.md`'s `### continuation_path` section, which independently confirms Check
      5 WARNs rather than FAILs on a legitimate partial/blocked absence)*
- [x] Rewrite the subsection so it states the mechanism rather than prescribing a shape: that
      `orchestrate-triage-classify.sh`'s `partial` branch tests the continuation pointer FIRST
      and routes to `implement` whenever one is present regardless of `blockers[]`, and that the
      `needs_human` arm is reachable only when the pointer is absent AND the effective blocker
      count is positive. Name the pointer's absence as the cause of the escalation. *(completed)*
- [x] Resolve the self-contradiction rather than leaving it: the subsection must not instruct
      omitting `continuation_path` while the field list and the `## Continuation Handoff
      Markdown` section both require it on every non-`implemented` status. State the external,
      unclosable-blocker case in terms of what it reports (a populated `blockers[]` asserting a
      genuinely external cause) and let the routing follow from the mechanism, instead of
      instructing the author to withhold a field two other sections require.
      *(completed: the rewritten subsection no longer instructs withholding the field; it frames
      the external-blocker case's absent pointer as a consequence of there being no next action
      to point to, not an engineered omission)*
- [x] Cross-reference the canonical fragment from Phase 1 for the asymmetry statement rather
      than restating it at length, so the asymmetry has one authoritative home (acceptance 5).
      State that this contract is `--hard`-only and that the standard-mode-reachable statement
      lives at the authoring sites. *(completed)*
- [x] Confirm the `## Continuation Handoff Markdown` section's six required sections and the
      `status`/`skeleton` table are left untouched. *(completed: both read back verbatim-identical to plan time)*
- [x] Confirm no task-number reference and no record-versioning language entered the file; the
      rewrite states the current contract without narrating what the subsection used to say.
      *(completed: check-task-references.sh reports 0 occurrences; manual grep for versioning markers on the new text found none)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: prose

**Tier Justification**: The edit is confined to prose in one `--hard`-only markdown contract with
no compile or elaboration surface, and `suite_selection_select` classifies this path `OWED` (no
map row, no class row) -- so no narrower suite exists to name, and
`bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/contracts/wrap-up.md`
is the covering invocation, with its `OWED` classification recorded and deferred to the
once-per-invocation close.

**Files to modify**:

- `agent-system/extensions/core/context/contracts/wrap-up.md` - rewrite the
  `### \`blocked\` vs. \`partial\`-with-\`blockers\`` subsection to state the routing mechanism
  and the pointer's causal role, reconcile it with the `continuation_path` field bullet and the
  `## Continuation Handoff Markdown` section, and cross-reference the Phase 1 fragment for the
  asymmetry.

**Verification**:

- Read the rewritten subsection back and confirm it names the ABSENCE of the continuation
  pointer as the cause of the `needs_human` routing, and no longer instructs omitting a field
  that two other sections of the same file require.
- `grep -n "continuation_path" agent-system/extensions/core/context/contracts/wrap-up.md` shows
  the field bullet, the `## Continuation Handoff Markdown` requirement, and the rewritten
  subsection all consistent with one another.
- The subsection contains a reference to
  `context/contracts/handoff-blockers-admission.md` rather than a second full copy of the
  asymmetry statement.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/contracts/wrap-up.md`
  is run and its `OWED` classification recorded as deferred to the once-per-invocation close.
- `bash .claude/scripts/check-task-references.sh` reports no new finding for this file.

---

### Phase 4: Add the Admission-Prose Presence Check to the Agent-Contracts Lint [COMPLETED]

**Goal**: A new check in `lint-agent-contracts.sh` fails when a derived handoff writer's bounded
handoff-writing section does not carry the canonical admission paragraph, so the 44 copies cannot
silently decay.

**Tasks**:

- [x] Read `lint-agent-contracts.sh`'s Check C (fragment-anchor extraction), Check J
      (`enumerate_dispatchable_agents`, `_check_j_locate_handoff_section`,
      `_check_j_section_has_artifacts_requirement`, `CHECK_J_EXCLUDED_RELATIVE_PATHS`, and
      `_check_j_sweep_stale_exclusions`) in full before writing anything. The new check reuses
      these; it must not reimplement section location or population enumeration. *(completed)*
- [x] Add the new check as the next sequential letter after the highest existing check, with a
      header comment stating what it verifies, what it deliberately does NOT verify (it makes no
      judgment about any `blockers[]` entry -- it is a prose-presence guard, not an admission
      guard), and why the population is derived rather than curated. *(completed: Check O, inserted after Check N)*
- [x] Extract the expected anchor substring from the Phase 1 fragment at runtime with `grep -F`,
      exactly as Check C and Check L do. Never hardcode the sentence in the lint. Fail the check
      with a named message if the fragment is missing or the anchor cannot be extracted. *(completed)*
- [x] Scope the check to the bounded handoff-writing section via the same locator Check J uses,
      so a copy of the paragraph elsewhere in the file does not satisfy it. *(completed: reuses `_check_j_locate_handoff_section` and its CHECK_J_START/CHECK_J_END window)*
- [x] Reuse Check J's non-writer skip (the "never write one" contract case) and its recorded
      exclusion array, rather than introducing a second exclusion array. If a separate exclusion
      list proves genuinely necessary, add it with a per-entry reason comment and record why
      Check J's could not serve. *(completed: reuses `is_excluded_from_check_j` and `CHECK_J_EXCLUDED_RELATIVE_PATHS` verbatim, no second array introduced)*
- [x] Register the new check in the script's own check-dispatch sequence and its summary, and
      confirm Check N needs no new net (its two nets cover only Check G's and Check M's curated
      arrays; this check curates no in-scope array). *(completed: registered in main() after check_n_curated_array_completeness; Check O curates no array of its own, so Check N needs no extension)*
- [x] Run the lint over the real corpus and confirm it passes on all writers after Phase 2's
      propagation, and that the total failure count is still zero. *(completed: exit 0, 452 passed / 12 warnings / 0 failed, 44 Check O PASS lines; negative control confirmed FAIL-then-restore-to-green on books-implementation-agent.md)*

**Timing**: 1.0 hour

**Depends on**: 1, 2

**Verification Tier**: local

**Tier Justification**: The edit is confined to one shell script whose externally visible
behavior is its own exit status and output, with no signature consumed by another module, and
`bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh`
is the covering check -- `suite_selection_select` was run over this path at plan time and returns
exactly `test-lint-agent-contracts.sh`, `test-lint-agent-contracts-handoff-section.sh`,
`test-lint-agent-contracts-heartbeat.sh`, `test-lint-agent-contracts-await-notification.sh`,
`test-askuserquestion-rehome.sh`, `test-deploy-baseline-lib.sh`,
`test-gate-cache-equivalence.sh`, `test-gate-cache-lib.sh`, `test-run-all-selection.sh`,
`test-suite-selection-data-shape.sh`, and `test-verify-deploy-context-budget.sh`, all of which
that one invocation runs.

**Files to modify**:

- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` - add the admission-prose
  presence check, its header comment, and its dispatch/summary registration.

**Verification**:

- `bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` exits 0 with zero
  `[FAIL]` lines and the new check's section header appears in the output with a PASS line per
  derived writer.
- Negative control, run live and recorded: temporarily remove the paragraph from one copy of one
  agent file, confirm the new check emits a `[FAIL]` naming that file, then restore the file and
  confirm the lint returns to exit 0. Do not commit the temporarily broken state.
- `bash agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` exits 0 with
  zero failures (baseline: 61 passed / 0 failed), and the three sibling suites
  (`-handoff-section`, `-heartbeat`, `-await-notification`) each still exit 0 with zero failures
  (baselines: 9/0, 6/0, 6/0).
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh`
  is run and its verdict recorded.

---

### Phase 5: Fixture Suite for the New Check [COMPLETED]

**Goal**: The new check has a fixture-driven regression suite in the established shape, and the
suite is reachable by the selector for a future agent-file or lint edit.

**Tasks**:

- [x] Read `test-lint-agent-contracts-handoff-section.sh` in full first; the new suite mirrors
      its structure (isolated `mktemp -d` scratch repo tree, fixtures run against the REAL
      unmodified lint via `REPO_ROOT=<scratch>`, one assertion per case, exit 0 on all-pass). *(completed)*
- [x] Create `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts-blockers-admission.sh`
      with at minimum these cases: a writer carrying the paragraph inside its handoff section
      (PASS); a writer missing it entirely (FAIL); a writer carrying it OUTSIDE the bounded
      handoff section (FAIL -- this is the section-scoping regression the check exists to hold);
      a "never write one" non-writer contract (skipped, neither PASS nor FAIL); and a missing or
      anchor-less fragment file (FAIL with the named fragment-extraction message). *(completed: 6 cases across 3 scratch trees, exit 0, all passing. Discovered and fixed, in Check O itself, a latent `set -e`/`pipefail` crash on the genuinely-anchor-less-fragment path shared with Checks C/L's identical unguarded pattern -- recorded as a separate non-blocking finding, not fixed in C/L since out of this phase's Files to modify)*
- [x] Copy the canonical fragment into each scratch tree the way the existing suite copies its
      own fragment sources, so the suite exercises the runtime extraction path rather than a
      hardcoded sentence. *(completed; the MAIN and ANCHOR-LESS trees each copy their own fragment variant, and fixture agent content embeds the anchor text extracted live from the real copied fragment rather than a frozen retyped copy)*
- [x] Add the new suite to `agent-system/extensions/core/scripts/tests/suite-selection-noclass.data`
      line 51's lint list for `agent-system/extensions/*/agents/*.md`, so a future agent-file
      edit selects it alongside the four existing lint suites. Without this row update the new
      suite is discovered by `run-all.sh` but never selected by a narrowed pass.
- [x] Confirm no `run-all.sh` registration is needed -- it auto-discovers
      `scripts/tests/test-*.sh` -- and record that as a checked fact, not an assumption.
      *(completed: read run-all.sh's own discovery loop (deployed copy, lines ~379-406) -- a
      pure `for f in "$DEPLOY_SCRIPTS_ROOT/tests"/test-*.sh` glob, no hardcoded registry of any
      kind -- confirmed as a checked mechanism, not assumed. The glob targets the DEPLOYED
      scripts root, so the new file is auto-discovered once Phase 6 deploys it, consistent with
      this plan's Deploy Ordering section; it is not independently invocable via `run-all.sh`'s
      own unfiltered scan pre-deploy, which is expected, not a defect.)*
- [x] Make the new suite executable and confirm it is discovered. *(completed: `chmod +x`
      applied; the suite runs standalone (6/6 passing) and is correctly selected via
      `unmapped_fallback_classify` sourced from the source-store lib for an ordinary agent path
      (founder/agents/market-agent.md); its own touched path classified residual `OWED` via
      `verify-touched.sh` pre-deploy -- the exact residual-OWED outcome this phase's own Tier
      Justification measured caveat anticipated -- recorded as deferred to the once-per-
      invocation close, never as met.)*

**Timing**: 1.25 hours

**Depends on**: 4

**Verification Tier**: local

**Tier Justification**: The phase adds one self-contained test script that runs in an isolated
`mktemp -d` tree plus one data row, touching no production code path, and
`bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's two touched paths>`
is the covering check -- `suite_selection_select` was run over those paths at plan time and
returns `test-suite-selection-data-shape.sh`, `test-specs-artifact-corpus.sh`, and
`test-verify-touched.sh`, all of which that one invocation runs.

Measured caveat, stated rather than hidden: at plan time the selector also returns
`__FULL_SWEEP__` for those paths, because the new test file does not exist yet and so has no
basename-paired row. An existing sibling resolves to itself (verified: the handoff-section
suite's own path returns exactly its own basename), so once the file is created this phase's own
new suite resolves to itself and the `__FULL_SWEEP__` collapse disappears. The implementer
re-runs `verify-touched.sh` after creating the file and records the post-creation
classification; any residual `OWED` is recorded as deferred to the once-per-invocation close,
never as met.

**Files to modify**:

- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts-blockers-admission.sh` -
  new fixture suite (created).
- `agent-system/extensions/core/scripts/tests/suite-selection-noclass.data` - add the new suite
  to the `agent-system/extensions/*/agents/*.md` row's lint list. Declared here because the data
  row derives from the suite population this phase changes; omitting it would leave the new
  suite unselectable by any narrowed pass.

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-lint-agent-contracts-blockers-admission.sh`
  exits 0 with every case passing, and its output names each case.
- `bash agent-system/extensions/core/scripts/tests/test-suite-selection-data-shape.sh` exits 0
  with zero failures (baseline: 12 passed / 0 failed) -- this is what proves the new row's shape
  is well-formed and names a suite that exists.
- `suite_selection_select agent-system/extensions/founder/agents/market-agent.md` (via the
  library, or the equivalent `verify-touched.sh` run) now names the new suite among the selected
  lint suites.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-lint-agent-contracts-blockers-admission.sh agent-system/extensions/core/scripts/tests/suite-selection-noclass.data`
  is run and its verdict recorded.

---

### Phase 6: Regenerate the Deployed Tree and Close [COMPLETED]

**Goal**: The source-store changes are reflected in the deployed `.claude/**` tree and the
task's verification obligation is discharged or explicitly deferred.

**Tasks**:

- [x] Confirm every prior phase's own verification was observed green in its own dispatch; do not
      trust a status marker on sight. *(completed: re-ran the full lint (452/12/0), the 44-site anchor grep (44), the wrap-up.md cross-reference grep, and the fixture suite (6/0) directly in this phase, rather than trusting the plan's checked-off markers alone)*
- [x] Re-confirm the acceptance items against the landed files, one by one, and record each
      verdict: item 1 (admission criterion with `summary` named, at every site in the measured
      population), item 2 (continuation-on-partial at those sites, conforming to the landed
      Check 5 verdict), item 3 (`wrap-up.md`'s subsection explains the routing consequence and no
      longer reads as a template), item 4 (the no-mechanical-guard decision is recorded in the
      fragment, with its reason), item 5 (the asymmetry is stated once, at the
      standard-mode-reachable authoring prose, with `wrap-up.md` cross-referencing it).
      *(completed, all 5 confirmed present and correct in the landed files: item 1 -- the fragment's "belongs in `summary`" sentence; item 2 -- 4 `continuation_path` mentions in the fragment; item 3 -- wrap-up.md's rewritten subsection names the pointer's absence as cause; item 4 -- the fragment's "Acceptance Item 4" section; item 5 -- the fragment states the asymmetry once, wrap-up.md cross-references it exactly once)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` (source-store form:
      `bash agent-system/extensions/core/scripts/deploy-headless.sh`) to regenerate the deployed
      tree from the source store. Resolve whichever path exists in this repository.
      *(completed: two deploy-headless.sh runs. The first (RESULT=landed_verify_red) surfaced two genuine registration gaps from this task's own new files -- the new fixture suite missing from core's manifest.json provides.scripts, and the new fragment missing an index-entries.json entry -- both fixed (sync-manifest-scripts.sh --write; a new index-entries.json entry for contracts/handoff-blockers-admission.md). The second run is the genuinely final one: RESULT=landed_verify_clean, verify-deploy.sh PASS -- 42 check(s), 0 failure(s). No further source-store edit follows it.)*
- [x] Confirm the regenerated `.claude/` tree carries the new fragment, the updated
      `wrap-up.md`, the updated lint, the new fixture suite, and the paragraph at every deployed
      agent file -- by grep over `.claude/`, not by assumption. *(completed: confirmed by grep, not assumption. `.claude/agents/`+`.claude/context/contracts/` carry the anchor in exactly 8 files -- the fragment plus the 7 deployed handoff-writing agents belonging to this repo's 9 LOADED extensions (core x3, email, lean, nix, nvim), which is the correct and complete deployed-scope count: the other 37 of the 44 edited source-store agent files belong to extensions this repo does not load, so they are correctly absent from THIS deploy. `.claude/scripts/lint/lint-agent-contracts.sh` and `.claude/scripts/tests/test-lint-agent-contracts-blockers-admission.sh` both exist and the deployed lint exits 0 (452/12/0).)*
- [x] Check `.syncprotect` at the project root before deploying; if any path this plan touches is
      listed there, record that the deploy will not overwrite it and reconcile explicitly.
      *(completed: `.syncprotect` lists only `context/repo/project-overview.md`, unrelated to any path this plan touches -- no reconciliation needed)*
- [x] Run the scoped touched-path check over this phase's own touched paths and record the
      verdict, then record the explicit deferral of the complete gate set to the orchestration
      close. Do not invoke an independent full battery as this phase's own criterion.
      *(completed: `verify-touched.sh --task-dir ... agent-system/extensions/core/index-entries.json agent-system/extensions/core/manifest.json` selected 45 suites; 44 passed, 1 failed (test-gate-cache-equivalence.sh, EXPECTED -- run-all.sh's own pre-existing inventory, 0 NEW). The complete gate set (`verify-deploy.sh`'s full, unfiltered battery) is deferred to this orchestration's own once-per-invocation batch close per the dispatch's Batch Gate Deferral directive, never independently re-invoked here -- consistent with the plan-time measurement that an unfiltered verify-deploy.sh returns DEFERRED under the live batch-gate-pending marker.)*

**Timing**: 0.75 hours

**Depends on**: 2, 3, 5

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`;
  declared per plan-format.md's whole-tree-claim rule so two otherwise-disjoint-scope tasks that
  would each regenerate the deployed tree are serialized at admission. This sentinel is the
  sanctioned declaration for the regenerated deployed mirror; no `.claude/**` path is declared
  here, because a deployed-tree path is never a legitimate `file_scope` member and
  `plan-file-scope-harvest.sh` refuses one.

**Verification**:

- `bash .claude/scripts/deploy-headless.sh` completes successfully and its output is recorded.
- `grep -rl "<the canonical anchor substring>" .claude/agents/ .claude/context/contracts/`
  confirms the paragraph and the fragment reached the deployed tree, and the deployed
  `.claude/scripts/lint/lint-agent-contracts.sh` and
  `.claude/scripts/tests/test-lint-agent-contracts-blockers-admission.sh` exist.
- `bash .claude/scripts/lint/lint-agent-contracts.sh` (deployed copy) exits 0 with zero `[FAIL]`
  lines.
- The scoped touched-path check for this phase is run --
  `bash .claude/scripts/verify-touched.sh <this phase's own touched paths>` (or the
  `agent-system/extensions/core/scripts/verify-touched.sh` form, whichever resolves) -- and its
  verdict recorded, together with an explicit statement that the complete gate set
  (`verify-deploy.sh`) is deferred to this orchestration's own once-per-invocation close rather
  than independently invoked here. Any `OWED` path is recorded as owed, never as met. Note for
  the implementer: an unfiltered `verify-deploy.sh` was measured at plan time to return
  `DEFERRED` because a batch-gate-pending marker exists, so the deferral is the live behavior,
  not a shortcut.

---

## Testing & Validation

- [ ] `lint-agent-contracts.sh` exits 0 with zero `[FAIL]` lines after every phase that touches
      an agent file or the lint itself (baseline at the starting commit: exit 0, 407 passed,
      12 warnings, 0 failed).
- [ ] All four pre-existing lint suites still green: `test-lint-agent-contracts.sh` (61/0),
      `test-lint-agent-contracts-handoff-section.sh` (9/0),
      `test-lint-agent-contracts-heartbeat.sh` (6/0),
      `test-lint-agent-contracts-await-notification.sh` (6/0).
- [ ] The new fixture suite exits 0 with every case passing, including the
      paragraph-outside-the-section FAIL case and the missing-fragment FAIL case.
- [ ] `test-suite-selection-data-shape.sh` exits 0 (12/0) after the `noclass.data` row update.
- [ ] A grep for the canonical anchor returns one hit per file across the whole measured
      authoring corpus, with exactly one distinct inserted-paragraph hash.
- [ ] The negative control in Phase 4 was run live: removing the paragraph from one site makes
      the new check FAIL, and restoring it returns the lint to exit 0.
- [ ] `check-task-references.sh` reports no new finding under `agent-system/**`, and no
      record-versioning language was introduced in any edited file.
- [ ] Every `OWED` classification encountered (notably `wrap-up.md`) is recorded as deferred to
      the once-per-invocation close, never as met.

## Artifacts & Outputs

- `agent-system/extensions/core/context/contracts/handoff-blockers-admission.md` (new canonical
  fragment, including the recorded no-mechanical-guard decision).
- The canonical paragraph present at every file in the measured handoff-authoring corpus
  (44 at plan time).
- A reconciled `### \`blocked\` vs. \`partial\`-with-\`blockers\`` subsection in
  `agent-system/extensions/core/context/contracts/wrap-up.md`.
- A new presence check in `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh`.
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts-blockers-admission.sh`
  plus its `suite-selection-noclass.data` row.
- The regenerated `.claude/**` deployed tree.
- `specs/518_handoff_blockers_admission_contract_at_authoring_sites/summaries/01_*-summary.md`
  at completion.

## Rollback/Contingency

- The work is additive prose plus one new lint check and one new test file. To revert, run
  `bash .claude/scripts/git-snapshot.sh 518 --no-revert` for a durable checkpoint before the
  Phase 2 sweep, then revert the phase commits in reverse order and re-run
  `deploy-headless.sh` to regenerate the deployed tree from the restored source store. Use the
  default (reverting) `git-snapshot.sh` form only in a genuine rollback, never as a routine
  checkpoint.
- Phase 2's insertion script is idempotent, so a partial sweep is safely re-runnable rather than
  needing a revert.
- Phases 4-5 are a separable tail. If the lint or its fixture suite proves infeasible within
  budget, Phases 1-3 alone discharge acceptance items 1, 2, 3, 5 and the recording half of 4; in
  that case record explicitly that no presence guard was added and that the 44 copies are
  unenforced, rather than closing the task silently.
- If Phase 2's re-measurement finds the corpus has shifted, edit the measured list and record the
  delta in the summary; do not edit a file because this plan enumerated it.
