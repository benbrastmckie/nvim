# Implementation Plan: Task #338

- **Task**: 338 - Sweep every task-support file a producer writes under specs/ and classify each as tracked or ignored
- **Status**: [IMPLEMENTING]
- **Effort**: 6.5 hours
- **Dependencies**: None blocking. One already-completed sibling task (the `.plan-revised.json` 29th-member addition) is the structural precedent this plan mirrors; both files it touched were re-read fresh at plan time, per the dispatch's DEPENDENCY NOTE.
- **Research Inputs**: specs/338_sweep_task_support_file_tracked_or_ignored/reports/01_task_support_file_sweep.md
- **Artifacts**: plans/01_task-support-file-classification.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `192535508`
- **Edit target**: `agent-system/extensions/core/**` (the source store), never `.claude/**`, per `rules/source-store-deploy-boundary.md`

## Overview

The two-class ephemeral/durable split in `context/standards/orchestrator-runtime-files.md` is
sound; its enumeration in `scripts/lib/runtime-file-patterns.sh` is incomplete. This plan adds
the three ephemeral-class members the research sweep established (`progress/`,
`.blocker-research.json`, `.spawn-return.json`), repairs two existing members whose Check B
regexes can never match a real path, records the rulings the dispatch's SCOPE items 3 and 5
demand (including an explicit decision about the already-tracked `progress/` history), closes the
blind spot that let `progress/` escape for thousands of commits, and then lands the mechanical
consequence: a redeploy, a regenerated `specs/.gitignore`, and an untrack sweep over the
already-tracked instances.

The sequencing is driven by one hard mechanical constraint discovered at plan time:
`scripts/tests/test-runtime-file-tracking.sh` and `scripts/init-specs.sh` both resolve
deploy-tree-first (`$REPO_ROOT/.claude`, then the source store), and `verify-deploy.sh`'s **Gate
14** runs `check-runtime-file-tracking.sh` against the deployed copy. A source-store edit is
therefore invisible to its own tests until a redeploy, and the moment the new lib *is* deployed,
Check B goes red on 3,982 already-tracked files until the untrack sweep runs. All source-store
edits are consequently front-loaded into Phases 1-3, with the deploy, regeneration, untrack, and
honest verification concentrated in Phase 4.

### Research Integration

Findings carried into this plan:

- The carried figure "42-pattern enumeration" in the task record is **stale**; the live lib
  carries **29** members. Re-confirmed at plan time by direct array count.
- `progress/phase-{P}-progress.json` has **no freshness gate** at its one documented read site
  (`general-implementation-agent.md`: "The progress file is the primary resume point"), and
  `context/formats/issue-log.md` already describes it as overwritten across continuations. It
  meets the standard's own ephemeral test. Recommendation 1 adopted.
- `.blocker-research.json` is structurally identical to the already-classified
  `.drift-inspection.json` (same aux-dispatch chain, consumed-once-then-`rm -f`, no freshness
  gate). Recommendation 2 adopted.
- `.spawn-return.json` is the same shape and is core-owned. Recommendation 3 adopted.
- `tools/` under a task directory has **no live scripted producer**; a gitignore pattern would be
  speculative coverage. Recommendation 4 adopted — documented as a carve-out, not a pattern.
- `.vet-findings.json` is cslib-owned and outside this task's edit target. Recommendation 5
  adopted — recorded as a named follow-up, not implemented here.
- Recommendation 6 ("no new check script needed") is adopted **in part only**, and the deviation
  is stated in Goals/Non-Goals and argued in Phase 3's goal. See "Decisions" below.

### Carried-figure re-verification at plan time

Every figure this plan acts on was re-measured against the live tree at starting commit
`192535508`, not inherited from the dispatch description or the research report:

| Figure | Dispatch record (57 days old) | Research report | Plan-time re-measure | Verdict |
|---|---|---|---|---|
| Lib class members | "42-pattern enumeration" | 29 | **29** (`${#RUNTIME_FILE_IDS[@]}`) | Record stale; report confirmed |
| Tracked `progress/*` files | "roughly 2,000" | 3,975 | **3,981** (`git ls-files -- 'specs/**/progress/*' \| wc -l`) | Growing; direction confirmed, magnitude higher again |
| Tracked `.blocker-research.json` | one instance, in Verification | one, archived | **1** — `specs/archive/372_conclusion_stage_report_block_and_caller_split/.blocker-research.json` | Confirmed |
| Tracked `.spawn-return.json` | not mentioned | none | **0** | Confirmed |
| Tracked `.plan-revised.json` | n/a | four instances (sibling task) | **0** | Sibling's untrack already landed |
| `specs/193_improve_docs_presentation/tools/` | cited as live evidence | gone by task-number reuse | **absent** (`find specs -type d -name tools` empty) | Confirmed un-re-derivable |
| `specs/335_gate_modified_files_excursion_at_staging/` untracked | cited as untracked now | completed + archived + tracked | **absent from `specs/`**, present and tracked under `specs/archive/` | Confirmed resolved |

Two constraints from the dispatch were re-checked and are honored untouched: the bare-vs-suffixed
`.return-meta.json` distinction is not collapsed anywhere in this plan, and
`.orchestrator-handoff.json` / `.return-meta.json` stay tracked (both are additionally protected
by `init-specs.sh` Step 6's own belt-and-braces basename skip, re-read at plan time).

### New finding at plan time (beyond the research report)

Two of the 29 existing members carry a Check B regex that **can never match a real path**:

```
idx 25  id=gate-cache  regex=[/\\.gate-cache/]
idx 26  id=gate-lock   regex=[/\\.gate-lock/]
```

Under `grep -E` the doubled backslash is a literal backslash, so both patterns require a `\`
character inside the path. Verified mechanically at plan time: `specs/.gate-cache/gate4.json` and
`specs/.gate-lock/owner` both fail to match their own member's regex. The consequence is that
`check-runtime-file-tracking.sh`'s Check B and `init-specs.sh`'s Step 6 untrack sweep are both
blind to these two members — they are enumerated but unpoliced, which is the same defect class
this task exists to sweep. Repaired in Phase 1, with a new mechanical guard that would have
caught it.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

`roadmap_flag` is not set on this dispatch and no `roadmap_path` was provided, so no roadmap
phases are added and `specs/ROADMAP.md` is not written to. Read-only consultation places this
task in **M8: Delete what the agent system no longer needs**, Batch 2 ("What the system leaves
behind: residue dispositions, the tracked/ignored split, the /tmp sweep"), co-admitted with 664,
with the batch note "re-read the ignored-specs scaffolding result before re-sweeping this
enumeration; no edge" — honored: `init-specs.sh`'s specs-tree-ignore posture split and Step 6
untrack mechanism were both re-read fresh at plan time, and this repo is confirmed to be in the
**tracked** posture (`specs/.gitignore` is tracked; Step 5b skips the repo root).

## Goals & Non-Goals

**Goals**:

- Add `progress/`, `.blocker-research.json`, and `.spawn-return.json` as ephemeral class members
  30, 31, and 32 of `scripts/lib/runtime-file-patterns.sh`, with all six parallel arrays in
  lockstep.
- Repair the two unpoliceable Check B regexes (`gate-cache`, `gate-lock`) and add the mechanical
  guard that makes that defect class impossible to reintroduce.
- Record an explicit, argued ruling on the `progress/` family in the Class Table, including what
  happens to the already-tracked instances (SCOPE item 3).
- Record `tools/` as a third deliberate neither-class carve-out, argued rather than implied by
  omission (SCOPE item 5).
- Close the blind spot that let `progress/` escape: an artifact name in neither class that gets
  **committed** never appears in `git status` and is therefore invisible to both existing
  checkers (SCOPE item 6).
- Land the mechanical consequence: regenerate `specs/.gitignore` from the lib and untrack every
  already-tracked instance, leaving working-tree copies and git history untouched.

**Non-Goals**:

- No gitignore pattern for `tools/` (no live producer — speculative coverage).
- No change to `.vet-findings.json` (cslib-owned, outside `agent-system/extensions/core/**`);
  recorded as a named follow-up only.
- No history rewrite. The 3,982 untracked files stay in git history; only the index changes.
- No new standalone check script, and no change to `check-runtime-file-tracking.sh`'s exit
  semantics (it feeds commit-blocking Gate 14). The SCOPE-item-6 scan lands in the already
  advisory, already-called `check-working-tree-residue.sh` instead.
- No collapse of the bare-vs-suffixed `.return-meta.json` distinction; no untracking of
  `.orchestrator-handoff.json` or `.return-meta.json`.

## Decisions

- **The `progress/` family is Ephemeral, and the already-tracked instances are untracked now.**
  The alternative the dispatch explicitly permits — leave the thousands already in history
  tracked while ignoring new ones — was considered and **rejected**, for a mechanical reason, not
  a stylistic one: Check B scans `git ls-files`, so ~3,981 permanent hits would hold
  commit-blocking Gate 14 red indefinitely, and exempting them would require new code the
  standard does not currently carry. Git history is untouched either way; only the index changes.
- **`tools/` gets a documented carve-out, not a gitignore pattern.** Research Recommendation 4
  adopted: no live scripted producer exists, so a pattern would be speculative coverage.
- **Research Recommendation 6 is adopted in part, and the deviation is deliberate.** The report
  concluded no new check is needed because adding the three members makes the existing mechanisms
  cover them. That is true for the three *named* members but does not answer the failure mode
  SCOPE item 6 actually states — a *new* producer writing a *new* name that belongs in neither
  class. Plan-time inspection found both existing checkers blind to exactly that case when the
  new artifact gets committed: Check B scans only for names already in the class, and
  `check-working-tree-residue.sh` scans only `git status`. `progress/` reaching 3,981 tracked
  files unnoticed is the proof. Phase 3 therefore adds one advisory scan on the tracked-file
  axis, inside the already-advisory, already-called residue checker — not a new standalone script,
  and never inside `check-runtime-file-tracking.sh`, whose exit status feeds Gate 14.
- **Two existing members are repaired, not just enumerated.** `gate-cache` and `gate-lock` carry
  Check B regexes that cannot match any real path (verified mechanically at plan time), making
  them enumerated-but-unpoliced — the same defect class this sweep exists to close. Repairing
  them and adding a probe-vs-regex invariant test is in scope for SCOPE items 4 and 6.
- **The baseline is absolute, not relative.** `verify-touched.sh` over Phase 1's touched set
  reported 16 passed / 0 failed at starting commit `192535508`, so every phase's criteria are
  phrased as absolute green rather than "no new findings against a baseline".
- **`.vet-findings.json` stays out.** cslib-owned, outside `agent-system/extensions/core/**`;
  recorded as a named follow-up in the standard rather than silently omitted.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Gate 14 goes red between the deploy and the untrack commit, blocking everything | H | H (certain, by construction) | Phase 4 runs `deploy-headless.sh --skip-verify` deliberately for that one intermediate deploy, then untracks, then verifies. The expected-red window is named in the phase, not discovered. |
| The 3,982-path untrack commit cannot be expressed as explicit pathspecs (`git add -A`/directory-glob forms are prohibited) | H | M | Phase 4 builds the pathspec list mechanically from `git diff --cached --name-only --diff-filter=D -- specs/` into a bash array and passes it to `git-commit-scoped.sh` in one invocation (~240KB argv, well under ARG_MAX). Chunked commits are the named fallback if argv is refused. |
| `init-specs.sh` Step 6 loops `git rm -r --cached` once per hit — 3,982 iterations is slow | M | H | Expected, not a failure; Phase 4 budgets for it and the step is idempotent (a second hit in an already-removed directory simply returns nonzero and is skipped). Run it once, do not interrupt. |
| Suites pass vacuously because they resolve the stale deployed tree | H | H without mitigation | Phases 1-3 verify at the **source store** explicitly (structural checks against the source lib and the source doc). The suite-level claim is deliberately deferred to Phase 4, after the deploy. This is stated in each phase's Tier Justification rather than left implicit. |
| A future reader assumes reclassifying `progress/` discards implementation history | M | M | Phase 2's Class Table entry states the design intent was always transient (citing `issue-log.md`'s own prose), that history is untouched, and that anything worth keeping goes through `issue-record.sh` or the phase summary. |
| The fenced "Consumer Repo Setup" block drifts from the lib | H | M | It is pinned byte-identical by `test-runtime-file-tracking.sh` Case 3. Phase 1 regenerates it from `runtime_ignore_block()` rather than hand-editing, and Phase 1's verification diffs the two directly. |
| `**/progress/` is wider than intended and swallows a legitimate non-task `progress/` directory under `specs/` | L | L | Verified at plan time: no `progress/` directory exists anywhere under `specs/` except per-task phase-progress directories. The `tmp` member's root-scoping precedent is available if a consumer ever needs it; not needed now. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Add the three class members, repair the two unpoliceable regexes, re-sync every pinned surface [COMPLETED]

**Goal**: Make `scripts/lib/runtime-file-patterns.sh` carry 32 internally-consistent class
members, repair the two members Check B can never match, and bring every surface mechanically
pinned to the lib back into byte-identical agreement — so the source store is never left in a
state where the doc-sync pin or the parallel-array invariant is broken.

**Tasks**:

- [x] Re-read `scripts/lib/runtime-file-patterns.sh` immediately before editing (a sibling task
      touched this file this cycle; 475 and 410 are concurrent with declared scope elsewhere in
      `core/scripts/`). *(completed)*
- [x] Append the 30th member `progress` to all six parallel arrays, in lockstep:
      id `progress`; pattern `**/progress/`; probe
      `specs/000_probe/progress/phase-1-progress.json`; Check B regex `/progress/[^/]+\.json$`;
      `IS_DIR` `1`; `DIR_BASENAME` `progress`. *(completed)*
- [x] Append the 31st member `blocker-research`: id `blocker-research`; pattern
      `**/.blocker-research.json`; probe `specs/000_probe/.blocker-research.json`; regex
      `\.blocker-research\.json$`; `IS_DIR` `0`; `DIR_BASENAME` `""`. *(completed)*
- [x] Append the 32nd member `spawn-return`: id `spawn-return`; pattern
      `**/.spawn-return.json`; probe `specs/000_probe/.spawn-return.json`; regex
      `\.spawn-return\.json$`; `IS_DIR` `0`; `DIR_BASENAME` `""`. *(completed)*
- [x] Repair the two unpoliceable Check B regexes in place: index 25 `/\\.gate-cache/` ->
      `/\.gate-cache/` and index 26 `/\\.gate-lock/` -> `/\.gate-lock/`. Leave the patterns,
      probes, `IS_DIR`, and `DIR_BASENAME` entries for those two members untouched — only the
      regexes are wrong. *(completed: verified via probe-vs-regex invariant, 0 failures across all 32 members)*
- [x] Write a block comment for each of the three new members, in the style the existing members
      use, naming writer, reader, cleanup site, and the freshness-gate reasoning. For `progress`,
      state plainly that it is the one member whose current behaviour (thousands of tracked
      files) and correct class disagree, and point at the Class Table ruling Phase 2 adds. *(completed)*
- [x] Update every hardcoded member count in the lib: the header's "(29 total)" (line ~11), the
      membership banner's already-stale "(28 members)" (line ~31),
      `runtime_specs_ignore_block()`'s "the same 29-member class" (line ~340), and
      `specs_tree_ignore_block()`'s "not the 29-member ephemeral class" (line ~378). All become
      32. *(completed)*
- [x] Regenerate the "Consumer Repo Setup" fenced gitignore block in
      `context/standards/orchestrator-runtime-files.md` from the source-store
      `runtime_ignore_block()` output — never by hand-adding three lines. Update the two prose
      count mentions in that file ("the 29-member ephemeral class", lines ~605 and ~655) to 32. *(completed: diff against runtime_ignore_block() output is empty)*
- [x] Update `scripts/tests/test-runtime-file-tracking.sh` Case 5: the `-eq 29` literal becomes
      `-eq 32`, and the explanatory PASS/FAIL strings name the three new members. *(completed)*
- [x] Add a new case to `scripts/tests/test-runtime-file-tracking.sh` asserting, for every index
      `i`, that `RUNTIME_FILE_PROBES[i]` matches `RUNTIME_FILE_B_REGEX[i]` under `grep -E`. This
      is the guard that would have caught the `gate-cache`/`gate-lock` defect; it must fail on
      exactly two members before the repair above and zero after. *(completed: Case 8, added after Case 5)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: This phase asserts (a) exactly **two** of the 29 existing Check B regexes
are unpoliceable, and (b) the **four** in-lib plus **two** in-doc count mentions listed above are
the complete set. Confirm (a) by running the new probe-vs-regex case before the repair and
observing exactly two failures, named `gate-cache` and `gate-lock`; confirm (b) by
`grep -rn '2[89][ -]\(total\|member\)' ` over both files after the edit and finding zero
remaining stale counts. If either count differs, fix what is actually there and record the
correction in the phase notes rather than forcing the asserted number.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh
agent-system/extensions/core/scripts/tests/test-runtime-file-tracking.sh
agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` — the selector was
run once over this exact set at plan time and returned 16 real suites with no sentinel:
`test-approve-paths.sh`, `test-audit-task-proposals.sh`, `test-batch-admission-lib.sh`,
`test-deploy-baseline-lib.sh`, `test-deploy-orphans.sh`, `test-deploy-propagation.sh`,
`test-handoff-dispatch-identity.sh`, `test-init-specs.sh`,
`test-orchestrate-conclusion-roadmap.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-orchestrate-recap.sh`,
`test-orchestrate-unwind-dispatch.sh`, `test-runtime-file-tracking.sh`,
`test-session-runtime-files.sh`, `test-verify-deploy-context-budget.sh`.

**Files to modify**:

- `agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh` - three new members across all six parallel arrays; two repaired Check B regexes; four updated count mentions; per-member block comments
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` - regenerated Consumer Repo Setup fenced block; two updated count mentions
- `agent-system/extensions/core/scripts/tests/test-runtime-file-tracking.sh` - Case 5 count literal and strings; new probe-vs-regex consistency case

**Verification**:

- `bash -n` passes on both edited shell files.
- Sourcing the **source-store** lib gives `${#RUNTIME_FILE_IDS[@]} -eq 32` and all six parallel
  arrays equal in length.
- Each of the three new members' probe matches its own Check B regex under `grep -E`, and so does
  every pre-existing member (the new case reports zero failures).
- `diff <(source the source-store lib; runtime_ignore_block) <(extract the fenced gitignore block
  from the source-store `orchestrator-runtime-files.md`)` is empty — the Case 3 doc-sync pin
  satisfied at the source store, where the edit actually lives.
- Zero stale count mentions remain in either file.
- The suite-level check named in Tier Justification is run and observed green. Note that
  `test-runtime-file-tracking.sh` resolves `$REPO_ROOT/.claude` first and therefore exercises the
  **pre-deploy** deployed copy in this phase; that pass is real regression coverage for the other
  15 suites but is explicitly **not** evidence about this phase's own source-store edit. The
  source-store structural checks above are what cover the edit, and the post-deploy suite claim
  is Phase 4's. **Baseline measured at plan time**, at starting commit `192535508`: the full
  `verify-touched.sh` run over this exact three-path set reported `16 passed, 0 failed
  (0 expected, 0 NEW), 0 skipped, 16 total`, exit 0; individually,
  `test-runtime-file-tracking.sh` 15 passed / 0 failed, `test-init-specs.sh` 30 passed / 0
  failed, and `check-runtime-file-tracking.sh` PASS on all three checks. Because the gate is
  green at the starting commit, an **absolute** green criterion is correct here — no
  baseline-relative count or per-check carve-out is needed, and any failure observed during
  implementation is a new regression, not pre-existing.

---

### Phase 2: Record the three rulings, the `progress/` history decision, and the `tools/` carve-out [COMPLETED]

**Goal**: Make `context/standards/orchestrator-runtime-files.md` state the decisions this task was
asked to settle, so each one is the recorded answer rather than an accident of a pattern addition
— specifically the `progress/` family's disagreement between current behaviour and correct class,
and `tools/`'s deliberate exclusion from both classes.

**Tasks**:

- [x] Re-read `context/standards/orchestrator-runtime-files.md` immediately before editing (Phase
      1 already changed it). *(completed)*
- [x] Add a Class Table row for `specs/{NNN}_{slug}/progress/phase-{P}-progress.json` in the
      table's established column shape (File / Writer / Reader / Cleanup site / Disposition).
      Writer: every implementation-capable agent across every extension, created at phase start
      and updated per objective. Reader: the same dispatch mid-phase; a successor subagent after
      a context-exhaustion handoff (`subagent-continuation-loop.md`'s
      `continuation_context.progress_path`); a human reading a handoff's `## Current State`
      pointer. Cleanup site: none documented anywhere. Disposition: **Ephemeral** (directory
      class), 30th member. *(completed)*
- [x] In that same row's disposition note, state the ruling's reason explicitly: the one
      documented read site (`general-implementation-agent.md`, "The progress file is the primary
      resume point") applies **no freshness check**, which is precisely the standard's own
      ephemeral test; and `context/formats/issue-log.md` already states, independently, that a
      progress file "is itself overwritten across continuations" and routes anything worth
      keeping through `issue-record.sh`. The classification makes gitignore policy match a design
      intent the codebase already states in prose. *(completed)*
- [x] Add a dedicated subsection ruling on the already-tracked history (SCOPE item 3's explicit
      requirement). It must state: the instances already in git history are **left in history**
      — no rewrite; the 3,982 index entries are removed via `git rm --cached` by the existing,
      already-generic `init-specs.sh` Step 6 mechanism, so no migration code is written;
      working-tree copies are untouched; and the figure is recorded as measured
      (`3,981 progress files + 1 .blocker-research.json` at commit `192535508`) rather than as a
      standing claim. State also why "leave existing tracked, ignore only new ones" was **not**
      chosen: Check B scans `git ls-files`, so 3,981 permanent hits would keep commit-blocking
      Gate 14 red forever, and exempting them would require new code the standard does not want.
      *(completed: re-measured live at write time as 3,988 progress files + 1 .blocker-research.json, recorded as measured rather than carried forward)*
- [x] Add a Class Table row for `specs/{NNN}_{slug}/.blocker-research.json`: writer
      `orchestrate-build-aux-dispatch.sh`'s `blocker-research` aux-dispatch arm ("Write this file
      every time, unconditionally"); reader the next cycle's `orchestrate-cycle-plan.sh`, which
      inlines `summary`/`root_cause`/`solution_path` into the following plan-revision hop; cleanup
      `rm -f` in that same consuming pass. Disposition: **Ephemeral**, 31st member, structurally
      identical to `.drift-inspection.json` — same aux-dispatch chain, no freshness gate anywhere
      in it. Note the one already-tracked instance and its `git rm --cached` remediation. *(completed)*
- [x] Add a Class Table row for `specs/{NNN}_{slug}/.spawn-return.json`: writer `spawn-agent`;
      reader `skill-spawn`'s postflight, once, to create tasks from it; cleanup explicit `rm -f`
      in `skill-spawn/SKILL.md`. Disposition: **Ephemeral**, 32nd member — added as a defense
      against the error path where the `rm -f` is skipped, not because an instance is tracked
      today (zero are). *(completed)*
- [x] Add a subsection arguing `tools/` under a task directory as the **third deliberate
      neither-class carve-out**, alongside the deploy ledger and the stray-handoff/stale-guard
      trio. The argument: no script, skill, or agent definition in `agent-system/extensions/`
      writes a `tools/` subdirectory under a task directory, and no such directory exists
      anywhere under `specs/` or `specs/archive/` today — it was a one-off agent choice, not a
      scripted mechanism with a stable name a pattern could match. A pattern for a name nothing
      writes is speculative coverage, the mirror image of the "Retired conventions" section's own
      argument against a pattern for a name nothing writes any more. Cross-reference the
      sanctioned-subdirectory list Phase 3 adds to `progress-file.md`. *(completed)*
- [x] Extend the existing "Retired conventions and Check B's coverage limit" section with a short
      note recording the `gate-cache`/`gate-lock` regex repair: a member can be enumerated and
      still unpoliced if its Check B regex cannot match its own probe, and the new probe-vs-regex
      case from Phase 1 is what now makes that impossible. *(completed)*
- [x] Record the `.vet-findings.json` cslib follow-up by name in the standard, so the exclusion
      is explicit rather than an omission. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: prose

**Scope Hypothesis**: This phase writes the measured figure `3,981 progress files + 1
.blocker-research.json at commit 192535508` into the standard as a dated measurement. Confirm the
figure against live state immediately before writing it (`git ls-files -- 'specs/**/progress/*' |
wc -l`); the progress count grows continuously, so record whatever the re-measure returns, with
its own commit, rather than copying this plan's number forward. The phrasing must stay
measurement-dated, never a standing claim — a bare count in a durable standard goes stale exactly
the way this task's own 57-day-old record did.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` — the selector was
run once over this exact single-path set at plan time and returned 6 real suites with no
sentinel: `test-audit-task-proposals.sh`, `test-deploy-orphans.sh`, `test-deploy-propagation.sh`,
`test-handoff-dispatch-identity.sh`, `test-runtime-file-tracking.sh`,
`test-session-runtime-files.sh`. `test-runtime-file-tracking.sh` is the one that matters here: its
Case 3 and Case 7 fenced-block pins are exactly what a prose edit adjacent to those fences could
break.

**Files to modify**:

- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` - three new Class Table rows; a `progress/` already-tracked-history ruling subsection; a `tools/` third-carve-out subsection; a Check B coverage-limit note; a named cslib follow-up

**Verification**:

- Every changed hunk lies inside markdown prose or a table row — the `prose` tier's diff
  read-through, run deliberately and confirming that neither fenced gitignore block was touched.
- Re-running Phase 1's byte-identical diff of `runtime_ignore_block()` against the source-store
  fenced block still produces empty output (the prose edit did not disturb the pin).
- The Class Table contains rows for all three new members, and the table's column count is
  unchanged on every new row.
- The `progress/` history ruling states the chosen disposition, the rejected alternative, and the
  reason — SCOPE item 3's "stated decision with its reason, not a quiet pattern addition".
- The suite-level check named in Tier Justification is run and observed green (absolute
  criterion; `test-runtime-file-tracking.sh` measured green at the starting commit, 15/0).

---

### Phase 3: Close the committed-artifact blind spot and name the sanctioned task-directory subdirectories [COMPLETED]

**Goal**: Answer SCOPE item 6 against the failure mode it actually names. The recurring failure is
"a new producer writing a new artifact name with nothing noticing it belongs in neither class" —
and `progress/` is the proof that neither existing checker catches it: Check B scans only for
names already in the class, and `check-working-tree-residue.sh` scans only `git status`, so an
unclassified name that gets **committed** is invisible to both. That is how `progress/` reached
3,981 tracked files unnoticed. This phase adds the missing scan on the tracked-file axis.

**Tasks**:

- [x] Re-read `scripts/check-working-tree-residue.sh` and
      `scripts/tests/test-check-working-tree-residue.sh` immediately before editing. *(completed)*
- [x] Add an advisory **tracked-shape scan** to `check-working-tree-residue.sh`: enumerate the
      distinct path shapes git tracks under `specs/` (per-task subdirectory basenames and
      task-directory-level filenames, normalized across `specs/` and `specs/archive/`), and
      report by name any shape accounted for by neither the ephemeral class (the lib's own
      `RUNTIME_FILE_B_REGEX` array, sourced, never re-listed) nor an explicit
      durable-provenance allowlist derived from the two standards documents. *(completed: found and
      fixed a real shape-derivation bug along the way — see phase notes)*
- [x] Keep the new scan **strictly advisory**: it must never change the script's exit status, in
      line with that script's own documented ADVISORY-NOT-BLOCKING contract. This is also why
      the scan does not go into `check-runtime-file-tracking.sh`, whose exit status feeds
      commit-blocking Gate 14. *(completed: verified exit 0 regardless of findings)*
- [x] Place the durable-provenance allowlist as a single named array with a comment pointing at
      `orchestrator-runtime-files.md`'s Class Table and
      `working-tree-residue-disposition.md`'s Class D as its sources, so a future member is added
      in one place. *(completed)*
- [x] Add a case to `scripts/tests/test-check-working-tree-residue.sh` that, in a scratch repo,
      commits a file of an invented unclassified shape under `specs/` and asserts the new scan
      names it while the script's exit status stays unchanged; and a negative-control case
      asserting a known durable name (e.g. a `reports/` artifact) is not reported. *(completed:
      Case 6 and Case 7)*
- [x] Record the new scan and the blind spot it closes in
      `context/standards/working-tree-residue-disposition.md`, stating explicitly that the
      `git status` axis and the `git ls-files` axis are two different blind spots and that the
      second one is what `progress/` escaped through. *(completed: also added Class A2/A3/E rows)*
- [x] Extend `context/formats/progress-file.md`'s "Directory Structure" section with the
      sanctioned task-directory subdirectory set as a **closed** list (`reports/`, `plans/`,
      `summaries/`, `handoffs/`, `progress/`, `records/`, `.dispatch/`, `.lock/`), plus one
      sentence stating that any other ad hoc subdirectory an agent creates for its own scratch
      tooling is that agent's own responsibility to clean up or explicitly commit, never left for
      an automated sweep to discover. This is the proportionate response to the `tools/` finding
      and the companion to Phase 2's carve-out argument.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: This phase asserts the durable-provenance allowlist can be derived entirely
from the two existing standards documents, with no new judgment calls about unclassified names.
Confirm by running the new scan against this repository before Phase 4's untrack sweep: the only
shapes it should report are the ones this task is already fixing (`progress/` and
`.blocker-research.json`). Any additional reported shape is a genuine new finding — record it in
the phase notes and in `working-tree-residue-disposition.md`; do **not** silently widen the
allowlist to make the scan quiet.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/check-working-tree-residue.sh
agent-system/extensions/core/scripts/tests/test-check-working-tree-residue.sh
agent-system/extensions/core/context/standards/working-tree-residue-disposition.md
agent-system/extensions/core/context/formats/progress-file.md` — the selector was run once over
this exact set at plan time and returned a mixed output; the real covering suites are
`test-check-working-tree-residue.sh` and `test-lint-postflight-boundary.sh` (the two markdown
paths map to no suite, which is the expected result for pure-guidance prose and is not claimed as
coverage here).

**Files to modify**:

- `agent-system/extensions/core/scripts/check-working-tree-residue.sh` - advisory tracked-shape scan sourcing the lib's regex array plus a named durable-provenance allowlist; exit status unchanged
- `agent-system/extensions/core/scripts/tests/test-check-working-tree-residue.sh` - a positive case (unclassified tracked shape is named, exit unchanged) and a negative control
- `agent-system/extensions/core/context/standards/working-tree-residue-disposition.md` - the new scan, and the two-axis blind-spot explanation
- `agent-system/extensions/core/context/formats/progress-file.md` - the closed sanctioned-subdirectory set and the ad-hoc-subdirectory responsibility rule

**Verification**:

- `bash -n` passes on both edited shell files.
- The new scan's own test case passes, including the assertion that the script's exit status is
  unchanged by a finding.
- Running `check-working-tree-residue.sh` from the repo root at this point names `progress/` and
  `.blocker-research.json` and exits with its pre-existing status — demonstrating the scan works
  against the real defect before Phase 4 removes it.
- The two covering suites named in Tier Justification are run and observed green.
- The `progress-file.md` subdirectory list is a closed set and includes every directory the Class
  Table and the artifact-path convention actually sanction.

---

### Phase 4: Deploy, regenerate `specs/.gitignore`, untrack the already-tracked instances, verify [COMPLETED]

**Goal**: Land the mechanical consequence of Phases 1-3 in the only order that works: get the new
lib into the deployed tree, regenerate `specs/.gitignore` from it, untrack every already-tracked
ephemeral-class instance, commit that as its own isolated change, and only then make the honest
post-deploy verification claim that Phases 1-3 deliberately deferred.

**Tasks**:

- [x] Re-read `git status --short` and confirm no foreign uncommitted modification or foreign
      commit has appeared (six sibling tasks are concurrent this cycle; 410 and 475 both declare
      scope under `agent-system/extensions/core/scripts/`). If one is observed, STOP and report
      it after checking `git log`, per the dispatch's concurrency note. *(completed: only
      pre-existing/session-start modifications and sibling tasks' own commits observed; nothing
      foreign)*
- [x] Commit Phases 1-3's source-store edits first, as their own scoped commit via
      `git-commit-scoped.sh` with an explicit file list, so the deploy that follows carries
      committed work rather than a dirty tree. *(completed: Phases 1-3 were already committed
      individually per-phase; the one leftover mechanical side-effect, index-entries.json's
      auto-repaired line_count, was committed separately)*
- [x] Run `bash agent-system/extensions/core/scripts/deploy-headless.sh --skip-verify`. The
      `--skip-verify` is **deliberate and expected** for this one invocation: between landing the
      new lib and running the untrack sweep, Gate 14's Check A (the new patterns are not yet in
      `specs/.gitignore`) and Check B (3,982 tracked instances) are both red by construction, so
      the inline `verify-deploy.sh --skip-slow` pass would report a finding and exit 3 for a
      reason this phase is about to fix two steps later. Do not interpret that as a failed
      deploy, and do not suppress the verification on any later invocation. *(completed:
      RESULT=landed_verify_skipped)*
- [x] Run `bash .claude/scripts/init-specs.sh` from the repo root. Expect two things: a
      `REFRESHED specs/.gitignore managed block` line (32 patterns, regenerated from the new lib
      by `runtime_specs_ignore_block()` — never hand-edited), and a long run of `UNTRACKED (dir)`
      / `UNTRACKED` lines as Step 6 stages `git rm --cached` for every already-tracked instance.
      Step 6 iterates once per hit, so this takes minutes; let it finish. *(completed: REFRESHED
      line confirmed; 740 UNTRACKED (dir) + 1 UNTRACKED lines, 741 total)*
- [x] Confirm the sweep's safety invariants from its own output: no `ERROR: ... vanished from
      disk` line appeared, and no `.orchestrator-handoff.json` or `.return-meta.json` was
      untracked (Step 6's belt-and-braces basename skip plus an explicit
      `git diff --cached --name-only --diff-filter=D -- specs/ | grep -c -e '\.orchestrator-handoff\.json$' -e '/\.return-meta\.json$'`
      returning 0). *(completed: both invariants confirmed, 0 matches)*
- [x] Build the commit pathspec list mechanically and commit the untracks as their own isolated,
      clearly-labeled change: `mapfile -t staged < <(git diff --cached --name-only
      --diff-filter=D -- specs/)`, then one `git-commit-scoped.sh --message ... --session ...
      --task 338 -- "${staged[@]}"` invocation. If argv is refused, commit in chunks of ~1,000
      paths, each a complete `git-commit-scoped.sh` call — never a directory pathspec and never
      `git add -A`/`git add .`. *(completed: one invocation, 3995 paths, argv accepted; required
      widening task 338's file_scope with the ancestor entry "specs" first — see phase notes)*
- [x] Commit the regenerated `specs/.gitignore` (it is tracked in this repo) as part of the same
      scoped change or its own, naming the file explicitly. *(completed: included in the same
      invocation as the untrack pathspecs)*
- [x] Re-run the full honest verification set listed below, now that the deployed tree carries the
      new lib — this is the claim Phases 1-3 deferred. *(completed: all green except one
      confirmed-flaky, unrelated suite — see phase notes)*
- [x] Record issues and wins via `issue-record.sh` as they arise (the deploy's expected exit 3
      under `--skip-verify`, the Step 6 runtime, and the plan-time `gate-cache`/`gate-lock`
      finding are all worth entries). *(completed: deploy-staleness, residue-detection,
      commit-scope, and flaky-test entries recorded across this task's phases)*

**Timing**: 2 hours

**Depends on**: 2, 3

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: This phase asserts the untrack sweep removes **3,982** index entries —
3,981 `specs/**/progress/*` files plus one
`specs/archive/372_conclusion_stage_report_block_and_caller_split/.blocker-research.json` —
measured at starting commit `192535508`. Re-measure immediately before the sweep with
`git ls-files -- 'specs/**/progress/*' | wc -l` and
`git ls-files -- '**/.blocker-research.json'`; the progress figure grows by roughly one file per
implementation phase across the whole repo, so expect it to have moved upward, and commit whatever
the sweep actually produces rather than reconciling to this number. Also re-measure the
`gate-cache`/`gate-lock` members: with their regexes repaired in Phase 1, Step 6 can now see
them for the first time, so the sweep may legitimately untrack instances of those two members
that were previously invisible. That is the repair working, not scope creep.

**Files to modify**:

- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree
- `specs/.gitignore` - regenerated managed block (32 patterns) by `init-specs.sh` from `runtime_specs_ignore_block()`; declared here because the drift it would otherwise carry is commit-blocking through Gate 14's Check A, so its regeneration belongs in the same phase that moves its input
- `agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh` - no further content change; named because this phase commits Phases 1-3's edits
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` - same
- `agent-system/extensions/core/context/formats/progress-file.md` - same
- `agent-system/extensions/core/context/standards/working-tree-residue-disposition.md` - same
- `agent-system/extensions/core/scripts/check-working-tree-residue.sh` - same
- `agent-system/extensions/core/scripts/tests/test-runtime-file-tracking.sh` - same
- `agent-system/extensions/core/scripts/tests/test-check-working-tree-residue.sh` - same

**Verification**:

- `bash .claude/scripts/check-runtime-file-tracking.sh` from the repo root exits 0 with all three
  checks passed — Check A proving all 32 patterns ignore their probes, Check B proving no
  ephemeral-class file is tracked any more. Baseline: this script passed at the starting commit
  `192535508`, so an absolute green criterion is correct, not baseline-relative.
- `bash .claude/scripts/tests/test-runtime-file-tracking.sh` passes with zero failures, now
  resolving the **deployed** tree that carries the new lib — including Case 3's doc-sync pin,
  Case 5's 32-member count, Case 7's fresh-repo block pin, and the new probe-vs-regex case.
  Baseline at the starting commit: 15 passed / 0 failed.
- `bash .claude/scripts/tests/test-init-specs.sh` passes with zero failures. Baseline at the
  starting commit: 30 passed / 0 failed.
- `bash .claude/scripts/check-working-tree-residue.sh` no longer names `progress/` or
  `.blocker-research.json` on the tracked-shape axis — the Phase 3 scan going quiet is the
  end-to-end proof that the classification landed.
- `git ls-files -- 'specs/**/progress/*'` and `git ls-files -- '**/.blocker-research.json'` both
  return empty, while the same files are still present on disk (`ls` confirms; `git rm --cached`
  never touches the working tree).
- `git ls-files -- '**/.orchestrator-handoff.json' '**/.return-meta.json'` is **non-empty** —
  durable provenance is still tracked, the constraint this whole policy exists to protect.
- **In-dispatch obligation for this `full` tier under `/orchestrate`**: the scoped touched-path
  check `bash .claude/scripts/verify-touched.sh <this phase's touched paths>`, run and observed
  green. The complete gate set is **deferred to the orchestration close**
  (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch gate stage) and is not
  invoked independently here. If this plan is ever executed standalone, outside `/orchestrate`,
  with no orchestration close to defer to, run `bash .claude/scripts/verify-deploy.sh` directly
  instead.

---

## Testing & Validation

- [x] The source-store lib carries 32 members with all six parallel arrays in lockstep.
- [x] Every member's probe matches its own Check B regex — zero exceptions, enforced by a test.
- [x] The Consumer Repo Setup fenced block is byte-identical to `runtime_ignore_block()`.
- [x] `specs/.gitignore`'s managed block carries 32 patterns and was regenerated, not hand-edited.
- [x] `check-runtime-file-tracking.sh` exits 0 with all three checks passed.
- [x] `test-runtime-file-tracking.sh`, `test-init-specs.sh`, and
      `test-check-working-tree-residue.sh` all pass with zero failures against the deployed tree.
- [x] No `specs/**/progress/*`, `.blocker-research.json`, or `.spawn-return.json` is tracked.
- [x] `.orchestrator-handoff.json` and `.return-meta.json` are still tracked, and the
      bare-vs-suffixed `.return-meta.json` distinction is intact in both the lib and the standard.
- [x] Every untracked file is still present on disk.
- [x] The Class Table records all three new members plus the `progress/` history ruling and the
      `tools/` carve-out.
- [x] The tracked-shape scan is silent on the shapes this task fixed and reports nothing new
      (confirmed quiet on progress/.blocker-research.json; ~50 pre-existing, out-of-scope
      findings remain and are recorded as Class E, not silenced).

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh` — 32 class members, two repaired regexes
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` — three Class Table rows, the `progress/` history ruling, the `tools/` third carve-out, the Check B coverage-limit note, the cslib follow-up
- `agent-system/extensions/core/context/standards/working-tree-residue-disposition.md` — the tracked-shape scan and its two-axis blind-spot explanation
- `agent-system/extensions/core/context/formats/progress-file.md` — the closed sanctioned-subdirectory set
- `agent-system/extensions/core/scripts/check-working-tree-residue.sh` — the advisory tracked-shape scan
- `agent-system/extensions/core/scripts/tests/test-runtime-file-tracking.sh` — 32-member count, probe-vs-regex case
- `agent-system/extensions/core/scripts/tests/test-check-working-tree-residue.sh` — tracked-shape scan cases
- `specs/.gitignore` — regenerated 32-pattern managed block
- A redeployed `.claude/` tree, and an isolated untrack commit covering the already-tracked instances
- One named follow-up: `.vet-findings.json` in the cslib extension (same shape, no cleanup site at all, outside this task's edit target)

## Rollback/Contingency

- **Source-store edits (Phases 1-3)**: each phase commits separately, so
  `git revert <sha>` of a single phase's commit restores the prior state without touching the
  others. Before any destructive recovery, take a defensive checkpoint with
  `bash .claude/scripts/git-snapshot.sh 338 --no-revert` — never the bare reverting form, which
  the dispatch's concurrency note forbids outright this cycle.
- **The deploy (Phase 4)**: `deploy-headless.sh` is re-runnable and idempotent; re-deploying from
  a reverted source store restores the previous deployed tree. A deploy that lands but reports a
  verification finding exits 3 — the deploy itself still landed, so recover by fixing the finding
  and re-deploying, not by attempting to unwind the deploy.
- **The untrack commit**: it is the single most isolated change in the plan precisely so it can be
  reverted on its own. `git revert` of that commit restores all 3,982 index entries; no file was
  ever deleted from disk, so nothing is unrecoverable at any point. If the untrack is reverted,
  `specs/.gitignore` and the lib must be reverted with it, or Gate 14 goes red on the
  now-re-tracked files.
- **If the untrack commit cannot be expressed** (argv refused, chunking also refused): stop before
  committing, leave the `git rm --cached` removals staged, and report the blocker. Do **not**
  reach for `git add -A`, `git commit -am`, or a directory pathspec — all three are prohibited and
  all three would over-stage six concurrent siblings' work in this shared tree.
