# Implementation Plan: Task #539

- **Task**: 539 - State the precedence and snapshot-prerequisite rules for a lean plan's pinned Challenge block
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: None blocking (see Territory note below for the concurrent-sibling condition)
- **Research Inputs**: specs/539_lean_plan_challenge_block_authoring_contract/reports/01_plan_challenge_block_authoring_contract.md
- **Artifacts**: plans/01_plan-challenge-block-authoring-contract.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `7c7600eaac49dffd349f1abebee75fb679268903`

## Overview

Three plan-authoring contract gaps around a lean plan's pinned `## Lean Challenge Statements`
block are closed as documentation-only prose in the two lean-extension source-store files that
already own the material, plus one index-entry reconciliation. Item 1 (a Verification criterion
that contradicts the pinned block's declaration order) lands in `rules/plan-compliance.md`'s
existing `## Statement Fidelity` section. Items 2 and 3 land together as one corrected rule in
`context/project/lean4/domain/challenge-snapshot.md` — item 3 corrects item 2's own first remedy
branch, so writing them in separate passes would land guidance that is wrong on arrival. No
script, exit code, status gate or observer registration is touched; no file under `.claude/**` is
hand-authored.

### Research Integration

Four research findings shape this plan materially:

1. **The exit-`71` research note is already satisfied.** `challenge-snapshot.md`'s `71` row
   already reads "...OR (in `--check` mode) no manifest found at the expected path...",
   introduced by earlier unrelated work and confirmed line-for-line against the script's own
   no-manifest `exit 71` site. Re-verified in this plan phase: the script emits
   `no manifest found at $manifest_path -- run the snapshot (without --check) first` and the row
   already names that case. **No edit to the exit-code table is scheduled**; Phase 3 confirms
   the row and the completion summary reports it as confirmed-and-pre-existing.
2. **Item 3's open research question is resolved: no planner-side code change is needed.** The
   `lean-challenge-observe` post-task observer (registered in the lean extension's
   `manifest.json` `observers` block, `task_type: lean4`) is invoked from
   `orchestrate-cycle-postflight.sh` with the freshly-read `persisted_status`, which for a plan
   dispatch is `planned` — the one plan-cycle status the exit-`73` gate already admits. It calls
   the snapshot script with no `--force`. The prose obligation item 3 asks for therefore already
   has a working structural executor for every `/orchestrate`-driven lean4 plan cycle. The only
   residual is the already-documented `/orchestrate`-only reach. This is raised explicitly in the
   completion summary rather than silently absorbed (acceptance item 10's final clause).
3. **Neither item's guidance exists yet** in either owning file (targeted grep returned zero
   hits for precedence/order-contradiction language in `plan-compliance.md` and zero for
   plan-phase-obligation/`DEFECTIVE` framing in `challenge-snapshot.md`).
4. **Status-gate vocabulary, confirmed against the script directly** and re-confirmed in this
   plan phase: `PRE_IMPLEMENTATION_STATUSES="not_started researching researched planning planned"`,
   refusal message `snapshot refused -- task {N}'s status is '{status}' (past 'planned')`, exit
   `73`.

### Premise Re-Validation

Every trigger-class line the dispatch extracted was checked against live state in this plan
phase. Results:

| Claim | Verdict |
|-------|---------|
| Exit `71` covers the no-manifest-under-`--check` case | CONFIRMED, and already documented — the row already names it; no edit needed |
| Exit `73` message and the five pre-implementation statuses | CONFIRMED verbatim against `lean-challenge-snapshot.sh` (`PRE_IMPLEMENTATION_STATUSES` constant, refusal message) |
| `.claude/**` is a regenerated deploy artifact; edits belong in the source store | CONFIRMED |
| Dispatch claim: "`.claude-extensions.json` has NO `source_dir` key at all — its only top-level keys are `extensions` and `version`" | PARTLY SUPERSEDED. Top-level keys are now `extensions`, `integration_branch`, `version` — still no top-level `source_dir`, so the claim's operative half holds. But the documented resolution step DOES yield a path here: `.extensions.lean.source_dir` is present and reads `/home/benjamin/.config/nvim/agent-system/extensions/lean`, which exists on disk. The convention the dispatch asked to "confirm before writing" is therefore confirmed BY the documented mechanism, not merely by adjacent-record convention. No REPORT-AND-STOP condition exists. |
| Item 2's first branch is unreachable from any implementation-plan step | CONFIRMED and explained: the plan-phase observer already took the snapshot before the implement dispatch starts, and status is `implementing` by then |
| Guidance must carry no task-number or record-versioning language | CONFIRMED as a live constraint; both target files lie outside `specs/**` |

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context; no roadmap consultation
was performed and no roadmap phases are included.

### Territory

A concurrent sibling (research phase) is dispatched this same `/orchestrate` cycle on this same
working tree, and its `file_scope` includes
`agent-system/extensions/core/context/formats/plan-format.md`. This plan's own `file_scope`
contains no core path and therefore no overlap with it — a direct consequence of the siting
decision below. Per the dispatch's concurrency note: re-read each file immediately before
editing, stage only this task's own hunks with an explicit file list, never run
`git-snapshot.sh` in its reverting default mode, and stop and report any foreign commit or
foreign uncommitted modification rather than proceeding.

## Goals & Non-Goals

**Goals**:

- State item 1 as two separately checkable conditions — a precedence rule (pinned block wins)
  carrying its mechanical reason, and an authoring prohibition against order-dependent
  Verification criteria that contradict the block — plus the implementer's divergence behavior.
- State items 2 and 3 as one corrected rule in both directions: the snapshot is a plan-phase
  obligation discharged before the task's status leaves `planned`, or the plan must not name
  `--check` at all; a plan that schedules the snapshot as one of its own phase tasks is
  defective; `--force` is never the remedy; the declaration-by-declaration diff against the
  plan's own pinned block is the sanctioned self-contained substitute with the same advisory
  standing.
- Record, in the corrected rule, that under `/orchestrate` the first branch is already
  discharged automatically by the documented producing call site, and that outside that cycle it
  is not.
- Reconcile `index-entries.json`'s `line_count` for `challenge-snapshot.md` with the file as
  landed, and add the one keyword that makes the corrected rule reachable by a lean4 plan
  dispatch's own domain-gotcha query.
- Land every edit in the resolved source store and redeploy to `RESULT=landed_verify_clean`.

**Non-Goals**:

- **No edit to any core path**, including the one-sentence pointer in core's `plan-format.md`
  that research listed as optional. Rationale: research itself frames omission as acceptable
  ("the dispatch's own 'cheaper option' framing"), the file carries eleven `not_started` tasks'
  claims, AND a sibling task is dispatched against it this same cycle. Taking it would require
  widening `file_scope` into a live collision surface for a benefit the keyword wiring in Phase 2
  already delivers mechanically. The completion summary states this decision and its destination
  explicitly (acceptance item 9).
- **No change to `lean-challenge-snapshot.sh`, its status gate, or its exit codes.** The gate is
  correct and is the thing that revealed the defect.
- **No change to the exit-code table's `71` row** — already correct (see Research Integration 1).
- **No change to `lean-challenge-observe.sh` or the `manifest.json` observers block.**
- **No addition of `planner-agent` to any `load_when.agents[]`.** The adaptive query ORs the
  agent, task-type and command dimensions, so naming a cross-domain shared agent in a
  lean-domain entry would load lean content into every other domain's plan dispatch. The
  sanctioned dimension is used instead (see Phase 2).
- **No new context file.** Both items extend files that already exist and are already reachable.
- **No closing of the `/orchestrate`-only reach gap** (a `/revise`-produced plan gets no
  automatic snapshot). The guidance documents it; extending the mechanism is out of scope.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Prose narrates the measured runs instead of stating the rule, leaking the forbidden declaration names or counts | H | M | Phase 3 runs an explicit grep for every forbidden token listed under DELIVERABLE HYGIENE across both edited files before the deploy; each phase's own Verification repeats the constraint |
| Item 2's uncorrected first branch is written verbatim from the dispatch's item-2 text, landing guidance that is wrong on arrival | H | M | Items 2 and 3 are deliberately ONE phase, not two; that phase's Verification requires the corrected wording and explicitly forbids any "an earlier step in the same plan runs the snapshot" phrasing |
| `index-entries.json` `line_count` drifts from the edited file | M | H (certain — the file grows) | Declared in the same phase as the content edit and regenerated there with `generate-context-line-counts.sh --write`; `deploy-headless.sh` also auto-repairs pre-deploy, so the in-phase step prevents an unexplained dirty file at deploy time rather than being the only safeguard |
| A hand edit lands under `.claude/**` and is silently wiped | H | L | Source store resolved and confirmed on disk before any write; every phase's `Files to modify` names only `agent-system/**` paths; Phase 3's gate 5 (content-hash parity) would catch a deploy/source divergence |
| A sibling's in-flight edit is mistaken for this record's own regression, or is swept into this record's commit | M | M | Explicit-file-list staging only; re-read before edit; `file_scope` carries no path the sibling claims; an unexpected failure in a file outside `file_scope` is reported, not fixed |
| The "no planner-side change needed" finding is read as license to drop item 3's prose obligation | M | L | The obligation is written as prose regardless, and the finding is raised in the completion summary per acceptance item 10 |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |

Phases within the same wave can execute in parallel. Phases 1 and 2 edit disjoint files.

---

### Phase 1: Item 1 — order precedence and the authoring prohibition [COMPLETED]

**Goal**: `rules/plan-compliance.md`'s `## Statement Fidelity` section states, as two separately
checkable conditions plus a divergence behavior, that the pinned `## Lean Challenge Statements`
block outranks contradicting Verification prose about declaration order, and that such a
contradicting criterion must not be authored in the first place.

**Tasks**:

- [x] Re-read `agent-system/extensions/lean/rules/plan-compliance.md` immediately before
      editing (concurrency precaution). *(completed)*
- [x] Insert the new prose into `## Statement Fidelity`, positioned AFTER the existing
      paragraph beginning "**When a plan carries a `## Lean Challenge Statements` section**"
      (which governs signature fidelity) and BEFORE the existing "**Mechanical check**:"
      paragraph (which is about the `--check` tool and is orthogonal to order). *(completed)*
- [x] Write condition (a), the precedence rule, as its own labelled unit: when a plan's own
      Verification prose and its pinned `## Lean Challenge Statements` block disagree about
      declaration order — or about anything else the block fixes — the pinned block wins. Give
      the mechanical reason, not a stylistic one: the block is pinned before implementation and
      immutable by design thereafter (this same section already forbids quietly editing a
      recorded Challenge to match what was implemented), whereas a Verification criterion is
      ordinary plan prose. An implementer who resolves such a divergence the other way has
      silently edited the contract. *(completed)*
- [x] Write condition (b), the authoring prohibition, as its own labelled unit: a plan author
      who pins a Challenge block MUST NOT then write an order-dependent Verification criterion —
      a "precedes", "follows", or "checked by line number" criterion — whose required order
      differs from the order of declarations in that block. The block is the order of record; a
      criterion restating it adds nothing and a criterion contradicting it is unsatisfiable as
      written. *(completed)*
- [x] Write the divergence behavior as a third, distinct statement: because this gap cannot be
      closed by authoring discipline alone, an implementer who meets the divergence resolves in
      favour of the pinned block AND records the divergence, rather than silently choosing
      either prose. *(completed)*
- [x] Check the inserted prose against DELIVERABLE HYGIENE: no task numbers, no issue entry
      ids, none of the run-specific declaration names, no declaration count, and no
      record-versioning phrasing ("previously", "no longer", "supersedes", "v1"). State the
      rule as what a plan author does and what an implementer does on divergence — never as a
      narration of a past run. *(completed)*
- [x] Commit this phase's single file with an explicit-file-list `git add`. *(completed)*

**Timing**: 45 minutes

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: a prose-only insert into one rule file that has no index entry, no
`line_count`, and no generated surface derived from it; the covering check is
`bash .claude/scripts/check-task-references.sh` plus the targeted forbidden-token grep below,
both runnable against the edited file alone.

**Files to modify**:

- `agent-system/extensions/lean/rules/plan-compliance.md` - new prose in `## Statement Fidelity`
  stating the order-precedence rule, the authoring prohibition, and the divergence behavior

**Verification**:

- `grep -n` over the edited file shows three distinct, separately readable units — a precedence
  statement, an authoring prohibition, and a divergence-behavior statement — not one blurred
  paragraph (acceptance item 1 and item 2).
- The precedence statement contains the mechanical reason (pinned-before-implementation /
  immutable-by-design versus ordinary plan prose), not merely the verdict.
- `grep -niE 'cert_accepts_Rchi|au_lfp_ne_eu_lfp|chi_closure_box|rev_eu_lfp_empty|cert_rejects_Rev|profR_separates|iss_[0-9]|task [0-9]+|previously|no longer|supersed|formerly'`
  over the edited file returns no hit in the newly inserted prose.
- `bash .claude/scripts/check-task-references.sh` reports no finding naming this file.

---

### Phase 2: Items 2 and 3 — the corrected snapshot-prerequisite rule, plus its index wiring [COMPLETED]

**Goal**: `context/project/lean4/domain/challenge-snapshot.md` states the corrected
snapshot-prerequisite rule in both directions, names the exit codes and the pre-implementation
status set, declares a plan that schedules the snapshot as its own phase task to be defective,
forbids `--force` as the remedy, and sanctions the declaration-by-declaration diff; and
`index-entries.json` agrees with the file as landed and reaches a lean4 plan dispatch.

**Tasks**:

- [x] Re-read `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`
      immediately before editing (concurrency precaution). *(completed)*
- [x] Add a new subsection immediately after the existing `## Producing and Consuming Call Sites`
      section — which already documents the observer's `planned`-status producing call site and
      the `/orchestrate`-only reach limitation this corrected rule depends on — and before
      `## Manifest Schema`. *(completed)*
- [x] State the distinction the whole subsection rests on: pinning a Challenge block in a plan
      file and taking a Challenge snapshot are two different acts, and only the second produces
      the manifest `--check` reads. *(completed)*
- [x] Write branch one as a PLAN-PHASE OBLIGATION, never as a plan step: if any phase's
      Verification names `--check`, the snapshot MUST already have been taken before the task's
      status leaves `planned` — an obligation on whoever produces the plan, discharged by the
      planner or in plan postflight. Do NOT write "an earlier step in the same plan runs
      `lean-challenge-snapshot.sh`" or any paraphrase of it. *(completed)*
- [x] Write branch two unchanged: otherwise the plan MUST NOT name `--check` at all. A criterion
      naming a check that cannot run is not an advisory check, it is dead prose. *(completed)*
- [x] State explicitly that a plan which schedules the snapshot as one of its own phase tasks is
      DEFECTIVE, and say why mechanically: the script admits only the pre-implementation statuses
      `not_started`, `researching`, `researched`, `planning`, `planned` without `--force`, and by
      the time any implementation-phase task executes the status has already advanced past
      `planned`, so such a step refuses with exit `73` and is unreachable by construction — in
      every plan, in every phase, including the first task of the first phase. Name the exit code
      so a reader who meets the refusal recognises it as this defect rather than as a broken tool. *(completed)*
- [x] State that under `/orchestrate` branch one is already discharged automatically by the
      producing call site documented in the preceding section (no `--force`, at `planned`), so a
      plan author neither needs to nor should write any plan or implementation task to take the
      snapshot; and state plainly that outside that cycle — a `/revise`-produced plan or any
      other dispatch path — no automatic snapshot occurs and `--check` must not be named unless
      some other explicit action took the snapshot before status left `planned`. *(completed)*
- [x] State the implementer's behavior when `--check` cannot run for either reason: `--force`
      MUST NOT be used, because a Challenge produced after implementation has started certifies
      nothing about what the implementation agent actually saw and a forced manifest would commit
      misleading provenance to satisfy an advisory check. Fall back instead to a
      declaration-by-declaration diff of the implemented declarations against the plan's own
      pinned `## Lean Challenge Statements` block, which carries the same advisory standing as
      `--check` (cross-reference the existing `## Gate Strength: Advisory Only` section). *(completed)*
- [x] Confirm, without editing, that the exit-code table's `71` row already names the
      no-manifest-under-`--check` case, and that `73`'s row already names the status-gate
      refusal. Make NO edit to the table. Record the confirmation for the completion summary. *(completed)*
- [x] Check the inserted prose against DELIVERABLE HYGIENE, with the same forbidden-token list
      as Phase 1. *(completed)*
- [x] Reconcile the index entry: run `bash .claude/scripts/generate-context-line-counts.sh --write`
      and confirm the `challenge-snapshot.md` entry's `line_count` now equals `wc -l` of the
      edited file. Review the diff to confirm only `line_count` values changed. *(completed)*
- [x] Add `"plan-authoring"` to that entry's `keywords[]` array. This is the wiring that makes
      the corrected rule reachable by a lean4 plan dispatch's own domain-gotcha query (which
      matches on `task_types[]` containing the dispatch's task type AND a `plan-authoring`
      keyword). The entry already carries `task_types: ["lean4"]`, so no `agents[]` change is
      made or needed — mirroring the convention `plan-authoring-gate-collisions.md`'s own entry
      already uses, which likewise omits `planner-agent` from `agents[]`. *(completed)*
- [x] Commit this phase's two files with an explicit-file-list `git add`. *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: the only surface outside the two edited files is the deployed context
index, and the covering check is `bash .claude/scripts/generate-context-line-counts.sh --check`
(measured green, 613/613 exact, at the starting commit) run together with
`jq . agent-system/extensions/lean/index-entries.json` for parse validity — both scoped to this
phase's own files; the deployed index itself is regenerated and gate-checked in Phase 3.

**Scope Hypothesis**: this phase's edits add prose to exactly one context file and change exactly
one `index-entries.json` entry (`project/lean4/domain/challenge-snapshot.md`), whose `line_count`
moves from `298` to `298 + N` for the inserted line count `N`; and the exit-code table needs no
edit because the `71` row already names the no-manifest case. Confirm at implementation time by
(i) `jq -r '.entries[] | select(.path | contains("challenge-snapshot")) | .line_count'` against
`wc -l` of the edited file, (ii) `git diff --stat` showing exactly these two files, and (iii)
re-reading the `71` row before concluding no table edit is owed.

**Files to modify**:

- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` - new
  subsection after `## Producing and Consuming Call Sites` carrying the corrected
  snapshot-prerequisite rule, the defective-plan-step statement with exit `73` and the
  pre-implementation status set, the `--force` prohibition, and the sanctioned
  declaration-by-declaration-diff fallback
- `agent-system/extensions/lean/index-entries.json` - this file's `line_count` is derived from
  `challenge-snapshot.md`'s length and is declared here because this same phase moves that
  length; additionally gains `"plan-authoring"` in the entry's `keywords[]`

**Verification**:

- The new subsection states branch one as a plan-phase obligation discharged before status
  leaves `planned`, and `grep -niE 'earlier step in the same plan|a step the plan schedules'`
  over the file finds no such prescription (acceptance item 10).
- The subsection names exit `73` and all five pre-implementation statuses verbatim, and states
  that a plan scheduling the snapshot as a phase task is defective (acceptance item 10).
- The subsection states branch two (no snapshot ⇒ no `--check` criterion at all) and names the
  declaration-by-declaration diff against the plan's own pinned block as the sanctioned
  self-contained substitute with the same advisory standing (acceptance item 3).
- The subsection states that `--force` MUST NOT be used, with its reason (acceptance item 10).
- The exit-code table is byte-identical to its pre-edit state, and its `71` row still names the
  no-manifest-under-`--check` case (acceptance item 4, satisfied by pre-existing content).
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports `CHECK PASSED` with
  zero numeric mismatches (acceptance item 6). Baseline at the starting commit was
  613 entries / 613 exact / 0 mismatch, so this criterion is absolute, not baseline-relative.
- `jq -e '.entries[] | select(.path == "project/lean4/domain/challenge-snapshot.md") | .keywords | index("plan-authoring")'`
  succeeds, and the same entry's `load_when.agents` is unchanged (still exactly
  `lean-implementation-agent`, `lean-research-agent`).
- The forbidden-token grep from Phase 1 returns no hit in the newly inserted prose.

---

### Phase 3: Deploy, hygiene sweep, and close [COMPLETED WITH EXCLUSIONS]

**Goal**: the source-store edits are deployed, the deployed tree matches the source store, the
deliverable-hygiene constraints hold across both edited files, and the complete gate battery is
accounted for.

**Tasks**:

- [x] Capture the pre-deploy baseline for the narrowed gate set:
      `bash .claude/scripts/verify-deploy.sh --only-gate 3,4,5 --findings`, recording every
      `FINDING` line. The plan-time measurement at starting commit
      `7c7600eaac49dffd349f1abebee75fb679268903` was: FAIL, 1 of 4 checks failed — gate 3
      (doc-lint) PASS, gate 5 (declared-vs-deployed parity and content-hash equality) PASS,
      gate 4 (task-reference lint) FAIL with exactly one finding,
      `.return-meta.json:5` (the untracked repo-root file, not this task's and outside
      `file_scope`). Confirm the baseline still reads this way before the deploy; if it has
      moved, record the new baseline and compare against that instead. *(completed: baseline confirmed unchanged -- 1 of 4 checks failed, gate 4 FAIL on .return-meta.json:5 only)*
- [x] Run the forbidden-token hygiene grep across BOTH edited guidance files together:
      `grep -niE 'cert_accepts_Rchi|au_lfp_ne_eu_lfp|chi_closure_box|rev_eu_lfp_empty|cert_rejects_Rev|profR_separates|iss_[0-9]|task [0-9]+|tasks [0-9]+|previously|no longer|supersed|formerly|used to'`.
      Any hit in newly inserted prose is fixed before deploying (acceptance item 7). *(completed: no hit in newly inserted prose)*
- [x] Confirm no file under `.claude/**` was hand-authored by this record:
      `git status --short` shows modifications only under
      `agent-system/extensions/lean/` and `specs/` (acceptance item 5). `.claude/**` is
      gitignored, so additionally confirm by inspection that every edit in Phases 1 and 2
      targeted an `agent-system/` path. *(completed: modifications only under agent-system/extensions/lean/ and specs/)*
- [x] Redeploy: `bash .claude/scripts/deploy-headless.sh`, and confirm it reports
      `RESULT=landed_verify_clean` (acceptance item 8). Note that this script auto-repairs
      `line_count` before deploying; since Phase 2 already reconciled it, the auto-repair should
      report `0 entry/entries corrected`. A nonzero count there means Phase 2's reconciliation
      did not land and must be investigated, not waved through. *(deviation: altered -- deploy-headless.sh reported RESULT=landed_verify_red, not landed_verify_clean, because this pre-existing out-of-scope gate-4 finding is included in its inline battery; see Reasoned Exclusions below. line_count auto-repair reported 0 entries corrected, as expected)*
- [x] Re-run `bash .claude/scripts/verify-deploy.sh --only-gate 3,4,5 --findings` and compare
      against the captured baseline. *(completed: gates 3 and 5 PASS post-deploy; gate 4 shows exactly the same pre-existing finding, no new finding naming any edited file)*
- [x] Confirm the deployed copies now carry the new prose:
      `grep -c` the distinctive new phrasing in `.claude/rules/plan-compliance.md` and
      `.claude/context/project/lean4/domain/challenge-snapshot.md`, and confirm
      `jq` finds the `plan-authoring` keyword on the `challenge-snapshot.md` row of
      `.claude/context/index.json`. *(completed)*
- [x] Commit the completion, then state in the completion summary, explicitly: (i) the exit-`71`
      research note is confirmed and was already satisfied by prior unrelated work, not re-landed
      by this record; (ii) item 3's open research question resolved as NO planner-side code change
      needed, because the `lean-challenge-observe` observer already discharges the obligation
      structurally at `planned` under `/orchestrate`, with the `/orchestrate`-only reach as the
      sole residual; (iii) neither item was relocated to a core home and no core file was edited,
      with the reason (live sibling claim plus eleven open claims on
      `agent-system/extensions/core/context/formats/plan-format.md`, and the keyword wiring in
      Phase 2 delivering the discoverability instead) — acceptance item 9. *(completed)*

**Timing**: 45 minutes

**Depends on**: 1, 2

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree
- (no source file is edited in this phase; the deploy is the only write, plus the task's own
  `specs/**` artifacts)

**Verification**:

- `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean`
  (acceptance item 8), and its pre-deploy `line_count` auto-repair reports `0` entries corrected.
- **Baseline-relative**, measured at starting commit
  `7c7600eaac49dffd349f1abebee75fb679268903`: `verify-deploy.sh --only-gate 3,4,5 --findings`
  must produce no `FINDING` line beyond the single pre-existing gate-4 finding on the untracked
  repo-root `.return-meta.json:5`, and in particular no finding naming
  `plan-compliance.md`, `challenge-snapshot.md`, or `index-entries.json`. Gates 3 and 5 must
  remain PASS. The criterion is phrased this way because gate 4 was measured NOT green at the
  starting commit; an absolute "gates 3,4,5 all pass" criterion would be unsatisfiable through
  no fault of this record.
- The hygiene grep over both edited guidance files returns no hit in newly inserted prose
  (acceptance item 7).
- `git status --short` shows no hand-authored file under `.claude/**` (acceptance item 5).
- **Complete-battery deferral**: the unfiltered `verify-deploy.sh` battery is DEFERRED at gate 0
  (`exit 3`) while the `/orchestrate` batch-gate-pending marker exists — measured at the
  starting commit in this plan phase. This phase's own in-dispatch obligation is therefore the
  narrowed, touched-path-scoped gate set above plus an explicit deferral of the complete gate
  battery to the orchestration close, where it is owed once per orchestration invocation and is
  not forgiven. This phase does NOT invoke an independent full battery as its own criterion.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| The literal `bash .claude/scripts/deploy-headless.sh` → `RESULT=landed_verify_clean` criterion (first Verification bullet) | `deploy-headless.sh`'s inline fast-gate battery includes gate 4 (task-reference lint), which fails on a single pre-existing finding against an untracked repo-root `.return-meta.json` file — debris from an unrelated, already-consumed dispatch, outside this record's `file_scope`. The Contingency section of this same plan directs treating a path outside `file_scope` as possibly another task's and reporting rather than forcing it green by editing an out-of-scope file. The adjacent baseline-relative Verification bullet already anticipates and tolerates exactly this finding, so the exclusion is of the literal absolute phrasing only, not of the phase's actual mechanical bar. | `bash .claude/scripts/deploy-headless.sh` reported `RESULT=landed_verify_red`; `bash .claude/scripts/verify-deploy.sh --only-gate 3,4,5 --findings` run immediately afterward showed gates 3 and 5 PASS and gate 4 FAIL with exactly one `FINDING` line, `.return-meta.json:5`, identical to the plan-time baseline recorded in this phase's own first task and naming no file this record edited. |

---

## Testing & Validation

- [x] Acceptance 1: the precedence rule (with its mechanical reason) and the authoring
      prohibition are two separately checkable conditions, not one blurred paragraph.
      *(completed)*
- [x] Acceptance 2: the implementer's divergence behavior (resolve in favour of the pinned
      block, record the divergence) is stated. *(completed)*
- [x] Acceptance 3: item 2's rule is stated in both directions and names the
      declaration-by-declaration diff as the sanctioned self-contained substitute with the same
      advisory standing. *(completed)*
- [x] Acceptance 4: the no-manifest-under-`--check` behaviour is confirmed against the script
      and already listed in the `71` row; the script is unchanged. *(completed: confirmed
      pre-existing, no table edit made)*
- [x] Acceptance 5: every edit landed in the resolved source store; nothing under `.claude/**`
      was hand-authored. *(completed)*
- [x] Acceptance 6: `index-entries.json`'s `line_count` agrees with the file as landed; no new
      file was created. *(completed)*
- [x] Acceptance 7: prose carries no task-number references, no record-versioning language, and
      none of the run-specific declaration names or counts. *(completed)*
- [x] Acceptance 8: `deploy-headless.sh` reports `RESULT=landed_verify_clean`.
      *(deviation: altered -- reported RESULT=landed_verify_red on a single pre-existing,
      out-of-scope gate-4 finding; see Phase 3's Reasoned Exclusions)*
- [x] Acceptance 9: no relocation to a core home occurred; the decision and its reason are in
      the completion summary. *(completed)*
- [x] Acceptance 10: branch one is a plan-phase obligation (not a plan step), exit `73` and the
      pre-implementation status set are named, the defective-plan-step statement is present, the
      `--force` prohibition and diff fallback are stated, and the "no planner-side change
      needed" research conclusion is raised in the completion summary. *(completed)*

## Artifacts & Outputs

- `agent-system/extensions/lean/rules/plan-compliance.md` (modified)
- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` (modified)
- `agent-system/extensions/lean/index-entries.json` (modified: one `line_count`, one keyword)
- Regenerated deployed `.claude/` tree (gitignored deploy artifact, not a committed output)
- `specs/539_lean_plan_challenge_block_authoring_contract/summaries/01_plan-challenge-block-authoring-contract-summary.md`

## Rollback/Contingency

All three edits are additive prose and one JSON field; nothing is deleted and no script changes.
To revert, `git revert` the phase commits and redeploy — the deployed tree is fully regenerated
from the source store, so no manual `.claude/**` cleanup is required.

Contingency triggers:

- **Source store unreachable or ambiguous at implementation time** (`.extensions.lean.source_dir`
  absent, or the path does not exist): STOP and report. Do not fall back to editing the deploy
  tree. Confirmed present at plan time, so this is a guard, not an expectation.
- **`deploy-headless.sh` does not report `landed_verify_clean`**: do not re-edit the snapshot
  script or any out-of-scope file to force it green. Capture the failure text, check whether the
  named path lies inside this record's `file_scope`, and treat a path outside it as possibly a
  sibling's in-flight edit — report rather than fix.
- **A foreign commit or foreign uncommitted modification is observed**: confirm via `git log`
  that the work is not this task's own, then STOP and report rather than proceeding.
- **A phase runs out of budget mid-edit**: checkpoint with
  `bash .claude/scripts/git-snapshot.sh 539 --no-revert` (never the reverting default form) and
  mark the phase `[PARTIAL]`.
