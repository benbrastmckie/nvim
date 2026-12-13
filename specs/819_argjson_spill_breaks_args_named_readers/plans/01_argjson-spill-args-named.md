# Implementation Plan: Task #819

- **Task**: 819 - A spilled jq binding is unreachable via $ARGS.named, silently nulling a written field
- **Status**: [IMPLEMENTING]
- **Effort**: 2 hours
- **Dependencies**: None
- **Research Inputs**: specs/819_argjson_spill_breaks_args_named_readers/reports/01_argjson_spill_args_named.md
- **Artifacts**: plans/01_argjson-spill-args-named.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Close the defect at the mechanism, not per-consumer: make `state-write.sh`'s transparent spill
genuinely transparent by injecting every spilled binding's public name into `$ARGS.named`, using
the `as $ARGS` shadow-merge the research verified directly in jq. One additive clause at the
single `EFFECTIVE_FILTER` construction site, one regression case in the suite that already builds
the over-threshold `--argjson-file` fixture, one header-comment correction, and a redeploy.

The research resolved the design question in favour of candidate (a) and proved it expressible:
the merge clause, placed once after the existing per-binding `as $NAME` prefix chain, makes
`$ARGS.named.NAME` resolve for every spilled binding while leaving the bare-`$NAME` form,
`$ARGS.positional`, an absent key's `null`, and the byte-identical-when-nothing-spilled invariant
intact. No committed `$ARGS.named` reader currently binds through a spillable path, so the
regression case belongs in the mechanism's own suite and `meta-builder-agent.md` needs no edit.

**Non-goals**: no edit to `meta-builder-agent.md`'s Stage 6 template; no change to
`--route-verdict-creation`'s direct `JQ_ARGS+=(--argjson ...)` append or its
unbounded-`evidence[]` size gap; no change to the three hardcoded audit-evidence-gate
`--slurpfile` call sites. **Chief risks**: a future caller iterating `$ARGS.named | keys` for a
closed set (the merge is additive and leaves the pre-existing `__spill_N` keys in place — an
already-existing surface, noted in the header); jq-version drift in `as $ARGS` shadowing
(ordinary lexical binding since jq 1.5; the new case is the durable guard); loss of the no-spill
passthrough invariant (the new clause sits inside the existing length guard, which the existing
suites already assert).

### Premise Re-Validation (Carried-Figure Discipline)

Each extracted line was checked against live state, not carried on trust. CONFIRMED: the edit
target (`.extensions.core.source_dir` resolves to `agent-system/extensions/core` under the
project root); `SPILL_THRESHOLD=100000` declared at line 315 and checked at line 403, with the
`--argjson-file` arm spilling unconditionally; `meta-builder-agent.md` line 410 binding `desc`
with `--arg` while its filter reads `$ARGS.named.desc`, so the asymmetry is real and current; the
prior-defect narrative still present in the comment at lines 324-329; and the held record still
`status: "hold"` with `state-write.sh` in its `file_scope`, so no write hazard and no dependency
edge. One correction: the task's stored `file_scope` names
`scripts/tests/test-state-write-route-verdict-creation.sh`, which this work does not touch — the
two suites exercising this mechanism are `scripts/test-state-write-large-payload.sh` and
`scripts/test-state-write-spill-names.sh`, not under `scripts/tests/`. This plan declares the
real paths; `file_scope` is descriptive and is not mutated by status-sync.

### Reasoned Exclusions

The `context/patterns/jq-escaping-workarounds.md` addition the research recommends is
deliberately excluded. Editing it moves its `index-entries.json` `line_count` (currently `351`,
matching `wc -l`), so that coupled generated surface would have to be declared and regenerated in
the same phase — but `agent-system/extensions/core/index-entries.json` is already
uncommitted-dirty from a foreign edit this dispatch did not create, and staging it would pull
that hunk into this task's commit, which `git-staging-scope.md` forbids. Recorded as a follow-up
instead.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Shadow-Merge Fix, Regression Case, and Header Correction [COMPLETED]

**Goal**: The spill mechanism makes a spilled value reachable through `$ARGS.named`, proved by a
case observed red before the fix and green after.

**Tasks**:
- [x] Re-read `test-state-write-large-payload.sh` immediately before editing (concurrent siblings
      share this tree). Add one case modelled on the existing Case A fixture (the >131,072-byte
      payload file already built there): call `state-write.sh` once with
      `--argjson-file bigval "$PAYLOAD_FILE"` and a filter reading the value through
      `$ARGS.named.bigval`; assert the written field is non-null and byte-equal to the payload.
      Keep a bare-`$bigval` assertion alongside it so both access styles are covered. *(completed: added Case H, asserting both $ARGS.named.bigval and bare $bigval)*
- [x] Run that suite from the SOURCE STORE and record the FAIL output verbatim as before-evidence:
      `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-state-write-large-payload.sh`.
      Never `verify-touched.sh` or a deployed `run-all.sh` path — the deployed mirror carries
      neither the new case nor the fix yet, so a run there proves nothing about this edit.
      *(completed: 8 passed, 1 failed -- Case H failed with ".named_check ... does not match source payload -- the spilled binding is unreachable through $ARGS.named")*
- [x] Re-read `state-write.sh` immediately before editing. In the existing `EFFECTIVE_FILTER`
      spill-prefix block, after the per-binding `as $NAME` loop and still inside the same
      `${#SPILL_PRIVATE_NAMES[@]} -gt 0` guard, append one further clause built from
      `SPILL_PUBLIC_NAMES`:
      `{named: ($ARGS.named + {NAME1: $NAME1, ...}), positional: $ARGS.positional} as $ARGS | `.
      Build the object body by iterating the array already populated; introduce no second loop.
      `EFFECTIVE_FILTER` must stay assigned from `$JQ_FILTER` unchanged when nothing spilled.
      *(completed: one additive clause appended inside the existing guard, building merge_fields from SPILL_PUBLIC_NAMES in the same loop variable, no second loop)*
- [x] Re-run the same source-store `--only test-state-write-large-payload.sh` invocation; confirm
      the new case PASSES and every pre-existing case still passes. *(completed: 1 passed, 0 failed -- all 9 cases including H)*
- [x] Correct the header comment block: the existing claim that no caller-supplied
      `--argjson`/`--argjson-file` flag has to change gains one sentence stating that the
      transparency covers `$ARGS.named.NAME` reads as well as bare `$NAME`, and one clause noting
      the merge is additive so the private `__spill_N` keys remain visible. Describe the mechanism
      as it now stands; do not narrate the defect's history or the fix as a change. *(completed)*
- [x] Audit the `$ARGS.named` readers via `grep -rl '\$ARGS\.named' agent-system/extensions/core`,
      stating a per-file verdict in the summary: does that reader bind the field it reads through
      a spillable path? No edit is expected; a positive hit is a finding to record, not scope.
      *(completed: 7 files, all verdicts recorded in the summary; no spillable-path binding found anywhere, so no further edit is needed)*
- [x] Run the shellcheck gate (gate 22) over both changed scripts and confirm clean. *(completed: lint-shellcheck.sh --verbose over both files, 0 findings)*
- [x] Commit both files together as one atomic batch once green. *(completed)*

**Timing**: 1.25 hours

**Depends on**: none

**Verification Tier**: full

**Commit Mode**: atomic-batch

**Tier Justification**: `state-write.sh` is the system's single mutex-guarded `specs/state.json`
writer and every state write passes through this one `EFFECTIVE_FILTER` construction, so the
blast radius is every state-mutating script — a cross-cutting surface that neither a
single-module `local` check nor an enumerated one-hop `interface` dependent set covers.

**Scope Hypothesis**: one additive clause in one existing block of `state-write.sh` plus one new
case in one existing suite — no new file, no edit to `meta-builder-agent.md`. Confirm at HEAD by
re-reading the `EFFECTIVE_FILTER` block before editing and by checking that the Stage 6 template
still binds `desc`/`slug`/`title`/`topic` with `--arg`. If the multi-simultaneous-binding case
reads more naturally in the collision-fixture suite, a parallel case may additionally land in
`agent-system/extensions/core/scripts/test-state-write-spill-names.sh`, declared below for
exactly that contingency and legitimately left untouched otherwise.

**Files to modify**:
- `agent-system/extensions/core/scripts/state-write.sh` - shadow-merge clause in the spill-prefix block, plus the header-comment correction
- `agent-system/extensions/core/scripts/test-state-write-large-payload.sh` - the new `$ARGS.named` regression case
- `agent-system/extensions/core/scripts/test-state-write-spill-names.sh` - CONTINGENCY: a parallel multi-binding case, only if the Scope Hypothesis's contingency fires

**Verification**:
- The new case's FAIL output captured before the fix and PASS output after, from the source-store
  `run-all.sh --only test-state-write-large-payload.sh` invocation both times.
- Every pre-existing case in that suite still passes.
- Shellcheck clean over both changed scripts via the repo's own gate 22, checking its exit status,
  not a bare `shellcheck` call.
- The `$ARGS.named`-reader audit reached a stated verdict for every file `grep -rl` returned.
- Deferred by name to Phase 2, not claimable here: the deployed-vs-source drift gate and every
  check whose subject resolves from the deployed `.claude/**` tree — this phase edits the source
  store only. The complete gate set is deferred to the orchestration close (Move 4 / batch-gate
  stage); this phase's own in-dispatch obligation is the scoped source-store suite run plus the
  gate-22 pass.

---

### Phase 2: Redeploy and Deployed-Path Confirmation [COMPLETED]

**Goal**: A consuming repo's regenerated tree carries the fix, and the deployed Stage 6 write
path writes a non-empty description when the value is spilled.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree. *(completed: exit 0, 43 checks, 0 failures, RESULT=landed_verify_clean)*
- [x] Read the deployed `.claude/scripts/state-write.sh` back and confirm it contains the
      shadow-merge clause — a direct read, not an inference from the source edit. *(completed: grep over the deployed .claude/scripts/state-write.sh confirms the "Shadow-merge:" comment and the merge clause at the same line numbers as the source-store file)*
- [x] Smoke-test the deployed Stage 6 path against a TEMPORARY COPY of `specs/state.json` (never
      the live file, no real task number allocated): invoke the deployed
      `.claude/scripts/state-write.sh` with Stage 6's own filter text and `--argjson-file desc
      <file>` for an oversized description, then assert the written entry's `description` is
      non-empty and equals the payload. This is the faithful non-mutating equivalent of "a real
      task creation through the Stage 6 path" — identical deployed script, filter, and spilled
      binding. State the substitution explicitly in the summary. *(completed: --state-file pointed at a scratch-directory copy of specs/state.json, never the live file; a 150000-byte JSON-string payload spilled via --argjson-file desc through meta-builder-agent.md's exact Stage 6 filter; exit 0, written description confirmed non-empty and byte-equal to the payload)*
- [x] Confirm every file this task changed is a source-store path under
      `agent-system/extensions/core/**` and that no `.claude/**` file was hand-authored. *(completed: git log -1 --name-only on the phase-1 commit shows only agent-system/extensions/core/scripts/state-write.sh and .../test-state-write-large-payload.sh as code changes; .claude/ is gitignored per .gitignore, confirmed via git check-ignore)*
- [x] Record this task's issue-log entries via `issue-record.sh`, including the excluded
      `jq-escaping-workarounds.md` follow-up. *(completed: three issue-record.sh entries recorded -- the pre-existing test-manifest-scripts-sync.sh foreign-drift failure, the deployed-path smoke-test win, and the excluded jq-escaping-workarounds.md follow-up)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`

**Verification**:
- `deploy-headless.sh` exited zero and the deployed `state-write.sh` was read back and observed
  to carry the clause.
- The deployed-path smoke test wrote a non-empty, payload-equal `description` through a spilled
  `--argjson-file` binding.
- The deployed-vs-source drift gate deferred from Phase 1 is now clean.
- The complete gate set is deferred to the orchestration close (Move 4 / batch-gate stage); this
  phase's own in-dispatch obligation is the scoped touched-path check,
  `bash .claude/scripts/verify-touched.sh` over this task's changed source-store paths — valid as
  a true read now that the redeploy has landed — never an independent full-battery invocation.

## Testing & Validation

- [ ] A case reading a spilled binding through `$ARGS.named` exists, was observed FAILING before
      the fix, and PASSES after; the bare-`$NAME` style still works for the same binding.
- [ ] `EFFECTIVE_FILTER` stays byte-identical to the caller's filter when nothing spilled.
- [ ] Shellcheck clean via the repo's gate over every changed script.
- [ ] The deployed Stage 6 write path produces a non-empty `description` for a spilled value.
- [ ] Every changed file is a source-store path; `.claude/**` changes are regeneration output only.
- [ ] The summary records the `$ARGS.named`-reader audit verdicts, the before/after test evidence,
      and the temp-copy substitution used for the deployed smoke test.

## Rollback/Contingency

Reverting the file edits and re-running `deploy-headless.sh` restores the prior behaviour. If the
shadow-merge turns out not to hold inside the production filter (e.g. an interaction with the
`--allocate-into` allocation prefix prepended after the spill prefix), fall back to candidate (c)
from the dispatch — detect a filter referencing `$ARGS.named.X` for an X being spilled and exit
non-zero with a diagnostic — converting the silent null into a loud refusal without depending on
the merge being expressible in that position.
