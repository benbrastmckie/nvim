# Implementation Plan: Task #551

- **Task**: 551 - orchestrate_stale_handoff_recurrence_and_missing_defect_record
- **Status**: [IMPLEMENTING]
- **Effort**: 4.5 hours
- **Dependencies**: None (file_scope deliberately disjoint from task 834's)
- **Research Inputs**: specs/551_orchestrate_stale_handoff_recurrence_and_missing_defect_record/reports/01_handoff_staleness_and_missing_defect_record.md
- **Artifacts**: plans/01_handoff-staleness-and-defect-recording.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Two defects on the one `orchestrate-cycle-postflight.sh` detect-and-record surface. Item 1: the
mtime-staleness and `dispatch_seq`-mismatch gates record `HANDOFF_STALE_OR_ABSENT` *eagerly*,
before the script's own `orchestrate-recover-outcome.sh` call has had a chance to show the
dispatch outcome was actually fine — so a leftover handoff from an earlier cycle (never deleted,
by design) manufactures a durable defect row on a perfectly healthy run. Item 2: three of the
script's eleven `system-defect-record.sh` call sites supply `--dispatched-agent` as their only
Signal B attribution, and the recorder refuses outright (exit 3) when neither of its two agent-
resolution routes can resolve that name, with the call's `2>/dev/null` discarding the refusal
message. Definition of done: the stale/mismatch arms record only when recovery has run and
failed; no call site can be refused for want of Signal B attribution; a recorder refusal or
suppression is visible on stderr rather than silent; and the record-after-recovery principle is
written down where the next detecting site will find it.

### Research Integration

The research report (`reports/01_handoff_staleness_and_missing_defect_record.md`) is integrated
in full and supplies this plan's whole structure:

- **Item 1 root cause** (report, "Item 1: HANDOFF_STALE_OR_ABSENT — root cause"): `.orchestrator-handoff.json`
  is never deleted by any production path — both `orchestrate-build-dispatch.sh` and
  `orchestrate-cycle-plan.sh` deliberately read it forward across cycles — so a present-but-stale
  file is the normal inter-cycle state, not evidence of a broken writer. The asymmetry with the
  already-correct absent-handoff arm (which records nothing when `recovered=true`) is the
  structural cause. Phase 2 implements the report's recommended fix direction verbatim: mirror the
  absent-handoff arm's record-only-when-not-recovered discipline rather than invent a new
  discrimination mechanism. The report's ruling that `--handoff-expected` is not a usable lever
  (it is `true` for every live caller) is adopted; this plan does not touch that flag.
- **Gap spread resolved, not split** (report, same section): the 29s-to-3.8-day spread is nothing
  but elapsed wall-clock time between an earlier cycle's write and a later cycle's window mint, so
  the dispatch's worry that a 52s and a 2,000s gap cannot share one cause is answered without
  splitting the sample by magnitude. The report's separate observation that a minority of records
  carry richer-than-template `.message` text describing genuine stalls (true positives riding the
  same `defect_class`) is why Phase 2 preserves the recording path intact for every
  recovery-declined case rather than weakening the gate.
- **Item 2 audit** (report, "Item 2: RETURN_META_SCHEMA_VIOLATION — which gap"): exactly 3 of 11
  call sites rely solely on `--dispatched-agent` — `RETURN_META_SCHEMA_VIOLATION`,
  `HANDOFF_VALIDATION_FAILED`, `RECOVERY_DECLINED`. Re-derived live this dispatch and confirmed
  (see Carried-Figure Re-Derivation below). The report's answer to the dispatch's "which gap"
  question — **(a)**, the recording path is broken, not (b), the check does not exist — is
  confirmed: all three checks exist and run.
- **Deviation from the report's recommended Item 2 fix**: see `## Decisions`, items D1 and D2. The
  report recommended passing `--attributed-path "$<already-computed resolved var>"` and reordering
  two sites. That specific shape would silently *degrade* attribution in a deploy consumer, for a
  reason the report's own risk analysis did not have in view, so this plan takes an additive route
  instead. The defect, the three affected sites, and the direction of the fix are unchanged.
- **Context extension** (report, "Context Extension Recommendations"): Phase 4 adds the named
  subsection to `system-defect-discrimination.md`.

### Carried-Figure Re-Derivation

The dispatch's Premise Re-Validation block flagged four lines. Each was checked against live
state in this dispatch; results stated explicitly, including where they only confirm.

| Carried claim (dispatch line) | Re-derived verdict |
|---|---|
| L74 — "item 2 is precisely the reason item 1's kind of evidence cannot be assumed to exist: a recurrence [count is only trustworthy if every detection writes]" | **CONFIRMED, and sharpened in both directions.** Item 2's refusal makes the ledger *undercount* for the three affected classes; item 1's eager recording makes it *overcount* for `HANDOFF_STALE_OR_ABSENT`. Neither direction's count is a usable proxy for "how often the writer is broken" until both are fixed. |
| L108 — the recorder "REFUSES (exit 3, 'Signal B attribution unresolvable')" | **CONFIRMED verbatim.** `scripts/system-defect-record.sh`'s post-resolution `case "$resolved_path" in agent-system/extensions/*)` arm prints `[SYSTEM-DEFECT RECORDER] REFUSING: Signal B attribution unresolvable (...)` and `exit 3` when resolution lands outside `agent-system/extensions/**`. |
| L113 — "`--dispatched-agent` alone can never resolve here", resting on "there is NO `agent-system/` tree at the project root (confirm: `ls -d agent-system` is empty)" | **FALSIFIED on both halves, and this is the one materially-changed premise.** (i) `ls -d agent-system` in this repository returns `agent-system` — this repo *is* the source-store owner, so the glob route resolves here by construction. (ii) The "can never resolve in a deploy consumer" generalization is also out of date: the recorder now carries a second route, `resolve_agent_via_extensions_manifest`, which reads each `.claude-extensions.json` entry's `source_dir` and checks `$source_dir/agents/<NAME>.md`, emitting the identical `agent-system/extensions/<ext>/agents/<NAME>.md` string. It is covered by `scripts/tests/test-system-defect-record-signal-b.sh` cases (a) and (b). The residual exposure is narrower than the dispatch stated: refusal survives only when the manifest is absent, malformed, or its `source_dir` is unreachable (that suite's own case (d)) — which is exactly what Phase 1 closes. |
| L123 — "any recurrence count ... UNDERSTATES reality for precisely those classes whose call sites omit `--attributed-path`" | **CONFIRMED as a direction**, with the L113 correction narrowing *when* it bites: the understatement is real but conditional on the manifest route also failing, not unconditional in every deploy consumer. |

Additional figures re-derived live rather than carried:

- `grep -c 'HANDOFF_STALE_OR_ABSENT' specs/events.jsonl` = **34**; distinct task numbers = **29**.
  The dispatch's "6" and its later "12 distinct tasks (507, 631, 644, ...)" correction do not
  reproduce here and none of those task numbers appear in this file at all — the report's
  pre-migration-repo explanation is accepted and confirmed.
- `grep -c 'RETURN_META_SCHEMA_VIOLATION' specs/events.jsonl` = **1**, not 0. Item 2's "no durable
  record exists" premise is false in this repository; the defect class is nonetheless real, for
  the reason the report gives (the shared source store is edited from here and consumed
  everywhere).
- `--defect-class HANDOFF_STALE_OR_ABSENT` occurrences in `orchestrate-cycle-postflight.sh` = **3**
  (the mtime gate, the `dispatch_seq`-mismatch gate, the absent-expected-writer arm).
- `system-defect-record.sh` call sites in that script = **11**, of which **3** omit
  `--attributed-path` — the report's audit table reproduces exactly.
- All eleven calls carry `2>/dev/null) || echo "Note: system-defect recording failed (non-fatal)"`.
- `agent-system/extensions/core/index-entries.json` records `line_count: 583` for
  `patterns/system-defect-discrimination.md`, matching the file's current 583 lines.
- No `pre-commit` hook is installed in this repository, and `.claude-extensions.json` declares no
  `coupled_generated_surfaces` key.

### Prior Plan Reference

No prior plan. This is the task's first plan round.

### Roadmap Alignment

No roadmap context was provided to this dispatch (no `roadmap_path`, no `roadmap_flag`), so no
roadmap consultation was performed and no roadmap phases are included.

## Goals & Non-Goals

**Goals**:

- A stale or `dispatch_seq`-mismatched handoff whose dispatch outcome *is* recoverable from a
  fresh, in-window `.return-meta.json` records no defect — neither a durable `specs/events.jsonl`
  row nor a loop-guard `detected_defects[]` row — and says so once on stderr.
- A stale or `dispatch_seq`-mismatched handoff whose outcome is **not** recoverable records exactly
  what it records today: same `defect_class`, same `detecting_site` (including the `-newer`
  direction suffix), same `attributed_source_path`, same message text.
- No `system-defect-record.sh` call site in `orchestrate-cycle-postflight.sh` can be refused for
  want of Signal B attribution, in any repository, while still preferring per-agent attribution
  wherever either of the recorder's two agent-resolution routes can supply it.
- A recorder refusal (exit 2/3) or dedup/recursion suppression (exit 0) is visible on the
  dispatch's own stderr instead of being discarded by `2>/dev/null`.
- The record-after-recovery principle and the Signal B call-site pairing requirement are written
  down in `system-defect-discrimination.md`, so the next detecting site added to this script is
  written correctly by default.

**Non-Goals**:

- Retiring, renaming, or re-vocabularising `HANDOFF_STALE_OR_ABSENT`. The dispatch's option (c)
  ("the detection is correct but harmless and should be retired") is declined: the report
  establishes that a minority of firings are genuine stalls, so the gate stays and only its
  *timing* moves.
- Retroactively re-classifying or deleting the 34 existing `HANDOFF_STALE_OR_ABSENT` rows in
  `specs/events.jsonl`. The ledger is append-only; the fix is forward-looking.
- Any edit to `orchestrate-cycle-plan.sh`, `orchestrate-build-aux-dispatch.sh`,
  `orchestrate-triage-classify.sh`, or `docs/architecture/orchestrate-state-machine.md` — task
  834's declared `file_scope`. If the fix turns out to need one of them, add the dependency edge
  (`update-task-status.sh --depends-on-add`) rather than taking the overlap.
- Any edit to `validate-handoff.sh` or the handoff schema — the open
  `validate_handoff_crash_and_blockers_shape` record's territory.
- Invoking whole-tree regeneration. No phase declares `` `__WHOLE_TREE__` ``: the redeploy that
  makes these source-store edits live is driven by `command-gate-out.sh`'s own postflight
  completion-deploy gate (one of the two sanctioned automated deploy-trigger sites), not by a
  plan phase.
- Changing the behavior of any existing `system-defect-record.sh` caller outside this script.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Deferring the stale/mismatch record masks a genuine broken-writer incident if `orchestrate-recover-outcome.sh` is itself buggy and over-recovers | H | L | The absent-handoff arm already relies on exactly this ordering today without masking anything. `recovered=false` still reaches the recording arm with identical parameters; only `recovered=true` newly suppresses, and `recovered=true` means a fresh, in-window, `dispatch_seq`-matched `.return-meta.json` reporting a terminal success status was read. Phase 2 adds fixtures on both sides of that branch. |
| The pending-record relocation changes `detected_defects[]` ordering, breaking the suite's several `detected_defects[-1]` assertions | M | M | Phase 2 emits the pending record *before* the existing `if [ ! -f "$handoff_file" ]` block, and the present-but-stale path cannot reach either arm inside that block, so the stale row remains the last row for acceptance (4b)/(4c). Made an explicit assertion in Phase 2's verification, not an assumption. |
| Passing a plain `--attributed-path` at the three vulnerable sites would override the recorder's own agent resolution (`--attributed-path` wins when both are given), silently downgrading per-agent attribution to `skill-orchestrate/SKILL.md` wherever the manifest route would have resolved the real agent file | M | H (if the report's literal recommendation were followed) | Avoided by design: Phase 1 adds an additive `--attributed-path-fallback` consulted *only after* both agent-resolution routes fail, so attribution fidelity can only improve, never degrade. See `## Decisions` D1. |
| Dropping `2>/dev/null` surfaces new stderr text that an existing assertion treats as a failure | L | M | Phase 3 runs the full postflight suite from the source store and inspects every new stderr line. The recorder's own `exit 0` SUPPRESSED notices are informational and are the point of the change; no assertion in the suite greps for the *absence* of recorder text. |
| The new `--attributed-path-fallback` flag drifts from the recorder's documented precedence | L | L | Phase 1 updates the script's own header Usage/Required/Optional block in the same commit, and Phase 4 records the call-site pairing requirement in `system-defect-discrimination.md`'s Signal B section. |
| Editing `system-defect-discrimination.md` moves its derived `line_count` in `index-entries.json`, tripping `check-extension-docs.sh` Rule R | L | H | Phase 4 declares `index-entries.json` in its own `Files to modify` and reconciles the count in the same phase. Not commit-blocking here (no `pre-commit` hook, and `deploy-headless.sh` auto-repairs), so same-phase reconciliation is a choice for cleanliness rather than an obligation. |

## Decisions

- **D1 — Additive `--attributed-path-fallback`, not a plain `--attributed-path`, at the three
  vulnerable call sites.** The research report recommends passing
  `--attributed-path "$<already-computed resolved var>"`. Declined, because
  `system-defect-record.sh`'s documented precedence is "when both are given, `--attributed-path`
  wins": supplying it alongside `--dispatched-agent` suppresses the recorder's own two-route agent
  resolution, including the `resolve_agent_via_extensions_manifest` route that the SUT-side local
  resolver does not have. In a deploy consumer whose manifest *is* readable, the report's shape
  would convert a correctly-attributed agent-file row into a generic
  `skill-orchestrate/SKILL.md` row — a fidelity regression its own risk section ruled out on the
  premise that the glob is the recorder's only route. A new, explicitly-last-resort flag keeps
  every existing caller's behavior byte-identical, needs no precedence change, and expresses the
  actual intent: attribute to the agent if either route can, else to this known-good path, never
  refuse.
- **D2 — No reordering of the two resolvers.** The report proposes hoisting
  `rm_schema_agent_path` and `hv_agent_path` above their respective calls. Unnecessary under D1:
  the fallback is consulted only when both of the recorder's agent routes fail, and in exactly
  that case each local resolver would also have fallen through to `$attributed_path`. Passing the
  generic `$attributed_path` as the fallback is therefore equivalent to passing the resolved
  variable, and leaves the three local resolvers (which still feed the loop-guard row) exactly
  where they are. This shrinks Item 2's diff to one added argument per site.
- **D3 — The stale-handoff gate is kept, not retired.** The dispatch offered retirement as
  option (c). The report's finding that a minority of firings carry genuine-stall evidence in
  their `.message` field makes retirement wrong: the gate is a correct detector whose *recording
  point* is misplaced.
- **D4 — `system-defect-discrimination.md` and `index-entries.json` are added to this record's
  file footprint.** The dispatch's TERRITORY note names `orchestrate-cycle-postflight.sh` and
  `system-defect-record.sh` to stay clear of task 834. Checked against every concurrent sibling's
  declared `file_scope` (726, 599, 452; 684/680/618 undeclared) and against 834's four files:
  neither added file collides with any of them. The widening is the report's own Context
  Extension Recommendation, and the registry row it corrects would otherwise describe the old
  recording placement.
- **D5 — The suite is exercised from the source store, not the deployed tree.**
  `test-orchestrate-cycle-postflight.sh` derives `CORE_DIR` from its own location and copies that
  tree's scripts into its sandbox, so running the deployed copy would test pre-change logic. Every
  phase's verification names the `agent-system/extensions/core/scripts/...` form.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |
| 3 | 4 | 3 |

Phases within the same wave can execute in parallel. Phases 1 and 2 touch disjoint files
(`system-defect-record.sh` + its suite vs. `orchestrate-cycle-postflight.sh` + its suite); Phase 3
needs Phase 1's flag to exist and edits the same two files Phase 2 does, so it waits on both.

---

### Phase 1: Last-Resort Attribution Fallback on the Recorder [COMPLETED]

**Goal**: give `system-defect-record.sh` an additive `--attributed-path-fallback PATH` consulted
only after both existing agent-resolution routes have failed, so a caller can guarantee Signal B
resolution without overriding per-agent attribution.

**Tasks**:

- [x] Add an `attributed_path_fallback_arg=""` local alongside the other argument locals, and an
      `--attributed-path-fallback) attributed_path_fallback_arg="${2:-}"; shift 2 ;;` arm to the
      argument loop.
- [x] Leave the existing required-arguments check unchanged: the fallback alone must NOT satisfy
      "at least one of `--attributed-path` or `--dispatched-agent` is required". It is a fallback,
      never a primary Signal B source — a caller supplying only the fallback still gets the
      existing usage error.
- [x] In the resolution block, after the `--dispatched-agent` branch (glob route, then
      `resolve_agent_via_extensions_manifest`) leaves `resolved_path` empty, apply
      `resolved_path="$(transform_deploy_to_source "$attributed_path_fallback_arg")"` when the
      fallback is non-empty. The existing `case "$resolved_path" in agent-system/extensions/*)`
      refusal arm stays exactly as written and still refuses when the fallback itself does not
      resolve under `agent-system/extensions/**`.
- [x] Update the script's own header block: add the flag to the `Usage:` synopsis and to the
      `Optional:` list, stating the full precedence explicitly —
      `--attributed-path` > `--dispatched-agent` (glob, then manifest) > `--attributed-path-fallback`.
- [x] Add three fixtures to `scripts/tests/test-system-defect-record-signal-b.sh`, in the same
      self-contained `<workdir>/<case>/.claude/scripts/` shape and proven the same way (via the
      recursion-guard echo, not an event write) as its existing cases (a)-(d):
      - (e) `--dispatched-agent` unresolvable by both routes (no local `agent-system/` subtree, no
        `.claude-extensions.json`) **plus** `--attributed-path-fallback` → resolves to the
        fallback, exit 0, no exit-3 refusal.
      - (f) `--dispatched-agent` resolvable **plus** `--attributed-path-fallback` → resolves to the
        agent file, the fallback is ignored; this is the no-fidelity-loss negative control for D1.
      - (g) `--attributed-path-fallback` alone, with neither `--attributed-path` nor
        `--dispatched-agent` → unchanged usage error.
- [x] Confirm existing cases (a)-(d) still pass unchanged *(completed: all 19 assertions (a)-(g) PASS)*, (d) in particular: a present-but-
      unreachable `source_dir` with no fallback supplied must still exit 3 with the unchanged
      message.

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: Covered by `bash agent-system/extensions/core/scripts/verify-touched.sh` run over this phase's whole `Files to modify` set, which resolves both declared paths to their covering shell suites and runs that narrowed pass; the change is additive to one script's argument parsing and alters no existing caller's resolution, so no cross-cutting surface is reachable.

**Files to modify**:

- `agent-system/extensions/core/scripts/system-defect-record.sh` - add the `--attributed-path-fallback` flag, its last-resort resolution branch, and the header documentation of the three-level precedence
- `agent-system/extensions/core/scripts/tests/test-system-defect-record-signal-b.sh` - add fixtures (e), (f), (g); extend the header's Coverage list

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-system-defect-record-signal-b.sh` exits 0
  with cases (a)-(g) all PASS.
- `bash agent-system/extensions/core/scripts/system-defect-record.sh --attributed-path-fallback x`
  (no other Signal B argument) still prints the unchanged
  `error: at least one of --attributed-path or --dispatched-agent is required` and exits non-zero.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's two paths>` reports a
  green narrowed pass.

---

### Phase 2: Record the Stale/Mismatch Defect Only After Recovery Has Failed [COMPLETED]

**Goal**: relocate the `HANDOFF_STALE_OR_ABSENT` recording for the mtime-staleness and
`dispatch_seq`-mismatch gates so it fires only once `orchestrate-recover-outcome.sh` has run and
failed to recover a clean outcome — mirroring the absent-handoff arm's existing
record-only-when-not-recovered discipline.

**Tasks**:

- [x] Immediately before the `handoff_stale=false` initialization, initialize four empty pending
      variables (`pending_defect_class`, `pending_defect_site`, `pending_defect_message`,
      `pending_defect_attributed_path`).
- [x] In the mtime-staleness arm: keep `handoff_stale=true` and both stderr `ERROR:`/explanatory
      lines exactly as written. Replace the inline `system-defect-record.sh` call and its paired
      `skill_orchestrate_append_detected_defect` with assignment of the four pending variables
      (class `HANDOFF_STALE_OR_ABSENT`, site `${detecting_site_prefix}:cycle-postflight-stale-handoff`,
      the existing `handoff mtime $handoff_mtime predates this dispatch window ($dispatch_start_ts)`
      message, path `$attributed_path`).
- [x] In the `dispatch_seq`-mismatch arm: same treatment, preserving each direction's own already-
      computed `$mismatch_site`, `$mismatch_detail`, and `$mismatch_attributed_path` verbatim, so
      the `older`/`newer` attribution split and the `-newer` site suffix are carried through
      untouched.
- [x] Verify (do not assume) that at most one pending record can exist *(completed: confirmed -- the mismatch gate's outer condition `[ -f "$handoff_file" ] && [ "$handoff_stale" != "true" ]` is false once the mtime gate has already set handoff_stale=true, so at most one of the two gates ever populates pending_defect_*)*: the mismatch gate is
      guarded by `[ -f "$handoff_file" ] && [ "$handoff_stale" != "true" ]`, so it is unreachable
      once the mtime gate has fired. Record the confirmation in the phase's verification notes.
- [x] In the `recovered = "true"` branch, when a pending record exists: emit one
      `${notice_prefix} NOTE:` line stating that the stale/`dispatch_seq`-mismatched handoff was
      superseded by a clean outcome recovered from this dispatch's own `.return-meta.json`, that
      the leftover file is the expected inter-cycle state rather than a writer fault, and that no
      defect is recorded. Clear the pending variables.
- [x] In the `recovered != "true"` branch, immediately before the existing
      `if [ ! -f "$handoff_file" ]; then` block, emit any pending record: the
      `system-defect-record.sh` call and the `skill_orchestrate_append_detected_defect` append,
      both using the four captured values, with the call shape (including the
      `|| echo "Note: system-defect recording failed (non-fatal)"` fallback) copied from the
      relocated site rather than rewritten.
- [x] Relocate both gates' `[dry-run] would record ...` lines to the same two decision points, so
      a `--dry-run` postflight narrates suppression and recording exactly where a live run performs
      them.
- [x] Update acceptance (1) in `scripts/tests/test-orchestrate-cycle-postflight.sh` (stale mtime,
      recovery succeeds with `implemented` 6/6): invert the `HANDOFF_STALE_OR_ABSENT >= 1`
      assertion to `== 0`, add an assertion for the new suppression NOTE on stderr, and leave the
      existing `STALE HANDOFF` stderr assertion, the recovered-outcome assertion, and the zero-
      `RECOVERY_DECLINED` assertion unchanged.
- [x] Update acceptance (2) (`dispatch_seq` mismatch with a newer in-window mtime, recovery
      succeeds) the same way: `HANDOFF_STALE_OR_ABSENT == 0` plus the suppression NOTE, with the
      `DISPATCH_SEQ MISMATCH` stderr assertion and the recovered-outcome assertion unchanged.
- [x] Add two new fixtures covering the recovery-declined side of the branch: a present stale-mtime
      handoff with **no** `.return-meta.json` → exactly one `HANDOFF_STALE_OR_ABSENT` row at
      `:cycle-postflight-stale-handoff` attributed to `skill-orchestrate/SKILL.md`; and a present
      `dispatch_seq`-mismatched handoff with no `.return-meta.json` → exactly one row at the
      mismatch site. These are the regression tests that the relocation did not become a deletion.
- [x] Re-run and confirm acceptance (4b) and (4c) pass unchanged *(completed: confirmed PASS, unchanged)*: both have no `.return-meta.json`,
      so recovery declines and the deferred record still fires, and both read
      `detected_defects[-1]` — assert that index still resolves to the stale row.
- [x] Re-run and confirm fixtures (A), (C), (H), (I) pass unchanged *(completed: confirmed PASS, unchanged)*: all four are absent-handoff
      shapes and never reach either relocated gate.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: Covered by `bash agent-system/extensions/core/scripts/verify-touched.sh` run over this phase's whole `Files to modify` set, which resolves both declared paths to their covering shell suites and runs that narrowed pass; the edit moves one recording call within a single script's own control flow and changes no interface any other script calls.

**Scope Hypothesis**: the two eagerly-recording gates are the only recording sites this phase relocates, and the absent-expected-writer arm is untouched. Confirm at implementation time with `grep -c -- '--defect-class HANDOFF_STALE_OR_ABSENT' agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`, which must read **3** before the edit and **2** after it (the two relocated gates collapse into one shared emission point; the absent-expected-writer arm's own call remains). This also discharges the carried figure "3 occurrences", re-derived from the live file in this plan's dispatch rather than taken from the research report.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - capture the stale/mismatch defect as a pending record at detection; emit it only on the recovery-declined path; suppress with a NOTE on the recovered path; relocate both dry-run narrations
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - invert acceptance (1) and (2)'s defect-row assertions, add the suppression-NOTE assertions, add two recovery-declined regression fixtures

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` exits 0.
- Acceptance (1) and (2) assert zero `HANDOFF_STALE_OR_ABSENT` rows and the suppression NOTE,
  while still asserting the true recovered outcome and the unchanged `STALE HANDOFF` /
  `DISPATCH_SEQ MISMATCH` stderr lines.
- The two new recovery-declined fixtures each assert exactly one row, with `defect_class`,
  `detecting_site`, and `attributed_source_path` matching the pre-change values.
- Acceptance (4b)/(4c) and fixtures (A)/(C)/(H)/(I) pass with no edits to their assertions.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's two paths>` reports a
  green narrowed pass.

---

### Phase 3: Make Every Call Site Attributable and Every Refusal Visible [COMPLETED]

**Goal**: close Item 2 — no `system-defect-record.sh` call in this script can be refused for want
of Signal B attribution, and a refusal or suppression reaches stderr instead of `/dev/null`.

**Tasks**:

- [x] Add `--attributed-path-fallback "$attributed_path"` to the three calls that supply
      `--dispatched-agent` as their only Signal B argument: `RETURN_META_SCHEMA_VIOLATION`
      (`:cycle-postflight-return-meta-schema`), `HANDOFF_VALIDATION_FAILED`
      (`:cycle-postflight-handoff-validation`), and `RECOVERY_DECLINED`
      (`:cycle-postflight-recovery-declined`). Leave `--dispatched-agent` in place at all three and
      leave the three local `*_agent_path` resolvers that feed the loop-guard row exactly where
      they are (per `## Decisions` D2 — no reordering).
- [x] Drop the `2>/dev/null` from every `system-defect-record.sh` invocation in this script, so the
      recorder's own stderr — exit-3 `REFUSING: Signal B attribution unresolvable`, exit-2
      `REFUSING: recursion status indeterminate`, and the exit-0 `SUPPRESSED: duplicate` /
      `SUPPRESSED: ... recursion-guarded pipeline file` notices — reaches the dispatch's stderr.
      Keep each call's `|| echo "Note: system-defect recording failed (non-fatal)"` fallback and
      its command substitution exactly as they are: only the stderr redirect is removed, never
      merged into stdout (which would corrupt `record_result`).
- [x] Add a fixture to `scripts/tests/test-orchestrate-cycle-postflight.sh` proving the Item 2 fix *(completed: Case 850)*
      at the durable-ledger level: a sandbox with **no** `stub_agent_file` call and no
      `.claude-extensions.json`, driven into the `RETURN_META_SCHEMA_VIOLATION` probe (a
      `.return-meta.json` whose `partial_progress` is present alongside `status: "blocked"` —
      the trigger shape the dispatch's own originating incident had). Assert a durable
      `system_defect` row with `defect_class == "RETURN_META_SCHEMA_VIOLATION"` lands in the
      sandbox's `specs/events.jsonl`. Before this phase, the same fixture produces only the
      non-fatal note and no row.
- [x] Add a companion negative control in the same fixture family *(completed: Case 851)*: with `stub_agent_file` called,
      assert the row's `attributed_source_path` names the agent file, not
      `skill-orchestrate/SKILL.md` — pinning that the fallback did not displace per-agent
      attribution.
- [x] Review every newly-visible stderr line produced by the unmasking across the whole suite run *(completed: full suite re-run, 389 passed, 0 failed -- no newly-visible recorder stderr text tripped any existing assertion)*
      and confirm none of it trips an existing assertion; record what newly appears.

**Timing**: 1 hour

**Depends on**: 1, 2

**Verification Tier**: local

**Tier Justification**: Covered by `bash agent-system/extensions/core/scripts/verify-touched.sh` run over this phase's whole `Files to modify` set, which resolves both declared paths to their covering shell suites and runs that narrowed pass; the edit adds one argument to three call sites and removes a stderr redirect inside one script, reaching no interface outside it.

**Scope Hypothesis**: exactly **3** call sites need the new argument and exactly **11** carry the
`2>/dev/null` mask. Both figures were re-derived from the live file in this plan's dispatch
(`grep -c -- '--defect-class' ...` cross-checked per site for the attribution flags, and
`grep -c '2>/dev/null) || echo "Note: system-defect recording failed'` = 11); confirm both again
at implementation time before editing, since the file is long-lived and actively maintained.

**Re-confirmed at implementation time (corrected)**: the **11** figure was measured BEFORE
Phase 2 ran. Phase 2 collapsed the mtime-staleness and dispatch_seq-mismatch gates' two separate
`system-defect-record.sh` calls into one shared deferred-emission call site, so by the time
Phase 3 began editing, the live count was **10** call sites total (confirmed:
`grep -c 'bash "${SCRIPT_DIR}/system-defect-record.sh"' agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`
= 10), all 10 carrying the mask. The **3** needing the new argument is unaffected (none of the
three vulnerable sites — `RETURN_META_SCHEMA_VIOLATION`, `HANDOFF_VALIDATION_FAILED`,
`RECOVERY_DECLINED` — is one of the two gates Phase 2 merged). All 10 masks were dropped; all 3
vulnerable sites gained `--attributed-path-fallback`.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - add `--attributed-path-fallback "$attributed_path"` to the three `--dispatched-agent`-only calls; remove the `2>/dev/null` stderr mask from all eleven recorder invocations
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - add the unresolvable-agent durable-row fixture and its resolvable-agent attribution negative control

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` exits 0,
  including Phase 2's fixtures and the two added here.
- The unresolvable-agent fixture's sandbox `specs/events.jsonl` carries a `system_defect` row with
  `defect_class == "RETURN_META_SCHEMA_VIOLATION"`.
- The resolvable-agent control's row carries the agent file as `attributed_source_path`.
- `grep -c '2>/dev/null) || echo "Note: system-defect recording failed'
  agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` returns 0.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's two paths>` reports a
  green narrowed pass.

---

### Phase 4: Record the Record-After-Recovery Principle and Close Out [COMPLETED]

**Goal**: write the two newly-established authoring rules into
`context/patterns/system-defect-discrimination.md`, correct the registry row that describes the
old recording placement, reconcile the derived line count, and discharge this task's verification.

**Tasks**:

- [x] Add a short subsection naming the principle: a detecting site whose defect is tied to a
      *recoverable* outcome defers its record until recovery has run and failed. State that two
      sites in `orchestrate-cycle-postflight.sh` now follow it — the absent-handoff arm, which
      always did, and the stale/`dispatch_seq`-mismatch gates, which now do — and that a new
      detecting site added to that script is written record-after-recovery by default rather than
      re-deriving the question. Keep it to the principle and its two instances; do not restate the
      detection mechanics the registry already carries.
- [x] Update the Detection-point registry's `Stale-handoff gate` row: its current location text
      ("mtime staleness gate, before the handoff-present branch") describes the recording point
      that this task moved. Restate it as detection at the gate with recording deferred to the
      recovery-declined path, and note that a recovered outcome suppresses the record entirely.
      Confirm at implementation time that this row exists as described before editing it; if the
      registry has since been restructured, update whichever row now carries the stale-handoff
      gate's description rather than inventing one.
- [x] Add a Signal B authoring note in the attribution section: a call site whose only Signal B
      argument is `--dispatched-agent` pairs it with `--attributed-path-fallback` so the recorder
      can never refuse for want of attribution, and document the three-level precedence
      (`--attributed-path` > `--dispatched-agent`, glob then manifest > `--attributed-path-fallback`)
      with `scripts/system-defect-record.sh` named as the mechanical source of truth.
- [x] Reconcile `patterns/system-defect-discrimination.md`'s `line_count` entry *(completed: 583 -> 620)* in
      `agent-system/extensions/core/index-entries.json` against the file's new length.
- [x] Leave the dated 2026-09-02 live event census and the acceptance-criterion section untouched *(completed: untouched)*:
      they are a historical measurement, not a live claim about current recording behavior.
- [x] Run the scoped touched-path check over this phase's own files and record it *(completed: verify-touched.sh, 7/7 PASS)*, then state
      explicitly that the complete gate set is deferred to this orchestration's own close rather
      than independently invoked here.

**Timing**: 0.75 hours

**Depends on**: 3

**Verification Tier**: full

**Files to modify**:

- `agent-system/extensions/core/context/patterns/system-defect-discrimination.md` - add the record-after-recovery principle subsection and the Signal B call-site pairing note; correct the stale-handoff gate's registry row
- `agent-system/extensions/core/index-entries.json` - update the `line_count` for `patterns/system-defect-discrimination.md`, the generated surface this phase's prose edit moves

**Verification**:

- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/patterns/system-defect-discrimination.md agent-system/extensions/core/index-entries.json` reports a green narrowed pass — this phase's own in-dispatch obligation under `/orchestrate`.
  *(Confirmed: 7/7 suites PASS -- test-system-defect-record-signal-b.sh, test-context-reachability.sh,
  test-deploy-orphans.sh, test-index-entries-schema.sh, test-install-uninstall-extension.sh,
  test-manifest-scripts-sync.sh, test-roadmap-command-registration.sh.)*
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  reports no new doc-lint or task-reference-lint findings against the edited markdown (this
  repository's root is simultaneously the deploy consumer and the source store, so it is a valid
  non-skipping `TARGET`). *(Confirmed: Gate 4 (task-reference lint) PASS. Gate 3 (doc-lint)
  reported FAIL, but none of its 6 findings name this phase's edited files -- 5 are the pre-
  existing batch-wide deployed-script-content-drift artifact (also naming task 618's own
  untouched files, confirming it is cross-task, not this phase's), and 1 is a Rule R line_count
  mismatch for `context/standards/orchestrator-runtime-files.md`, which is task 618's own
  declared `file_scope`, not this record's. No new finding against the edited markdown.)*
- `bash agent-system/extensions/core/scripts/check-extension-docs.sh` (or the deploy's own Rule R
  check) reports no `line_count` drift for the edited file. *(Confirmed: the Rule R check for
  `patterns/system-defect-discrimination.md` does not appear in the FAIL list; the entry's
  `line_count` (620) matches the file's actual length.)*
- **The complete gate set is deferred to the orchestration close**
  (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch gate stage), not
  independently invoked by this phase. This phase declares `full` as its ceiling and discharges it
  via the scoped checks above plus that deferral.

---

## Testing & Validation

- [ ] `bash agent-system/extensions/core/scripts/tests/test-system-defect-record-signal-b.sh`
      exits 0 with cases (a)-(g).
- [ ] `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh`
      exits 0 with every pre-existing assertion intact except acceptance (1)/(2)'s deliberately
      inverted defect-row assertions.
- [ ] Both halves of the stale-handoff branch are covered by a fixture: recovery succeeds → zero
      rows plus a suppression NOTE; recovery declines → exactly one row with unchanged class, site,
      and attribution.
- [ ] A durable `specs/events.jsonl` row lands for `RETURN_META_SCHEMA_VIOLATION` in a sandbox
      where `--dispatched-agent` cannot resolve by either route — the direct proof that Item 2's
      recording path is repaired, not merely argued about.
- [ ] Per-agent attribution is pinned by a negative control: a resolvable agent still attributes
      to the agent file, never to the fallback.
- [ ] Suites are run from the source store (`agent-system/extensions/core/scripts/tests/...`), not
      the deployed `.claude/scripts/tests/...` copy, since the postflight suite resolves its
      subject from its own location (`## Decisions` D5).
- [ ] The redeploy that makes these source-store edits live is left to
      `command-gate-out.sh`'s postflight completion-deploy gate; no phase invokes whole-tree
      regeneration and no phase declares `` `__WHOLE_TREE__` ``.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/system-defect-record.sh` — `--attributed-path-fallback`
  flag, last-resort resolution branch, documented three-level precedence.
- `agent-system/extensions/core/scripts/tests/test-system-defect-record-signal-b.sh` — fixtures
  (e)/(f)/(g).
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` — deferred stale/mismatch
  recording with a recovered-path suppression NOTE; `--attributed-path-fallback` at the three
  vulnerable call sites; eleven unmasked recorder invocations.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` — inverted
  acceptance (1)/(2) assertions, two recovery-declined regression fixtures, one durable-row
  fixture, one attribution negative control.
- `agent-system/extensions/core/context/patterns/system-defect-discrimination.md` —
  record-after-recovery principle, corrected stale-handoff registry row, Signal B call-site
  pairing note.
- `agent-system/extensions/core/index-entries.json` — reconciled `line_count`.
- `specs/551_orchestrate_stale_handoff_recurrence_and_missing_defect_record/summaries/01_handoff-staleness-and-defect-recording-summary.md`
  at completion.

## Rollback/Contingency

Every phase is a self-contained, independently revertible commit touching at most two files, so
the ordinary contingency is `git revert` of the offending phase commit — no working-tree rollback
and therefore no snapshot recipe is required.

- **If Phase 2's deferral proves to mask a real incident** (a recovery-declined case that stops
  recording, found by a fixture rather than in the wild): revert Phase 2's commit alone. Phases 1,
  3, and 4 are independent of it — Item 2's fix stands on its own and needs no part of Item 1's
  relocation.
- **If Phase 3's unmasking produces unacceptable stderr noise**: the two sub-changes are
  separable. Keep the `--attributed-path-fallback` arguments (the actual Item 2 fix) and restore
  the `2>/dev/null` masks with a follow-on commit, rather than reverting Phase 3 wholesale.
- **If Phase 1's flag turns out to need the recorder's precedence changed instead** (the route
  `## Decisions` D1 rejected): that is a contract change affecting every caller of
  `system-defect-record.sh`, outside this record's scope. Stop, record the finding, and spawn a
  task for it rather than widening this one.
- **If the fix turns out to require any of `orchestrate-cycle-plan.sh`,
  `orchestrate-build-aux-dispatch.sh`, `orchestrate-triage-classify.sh`, or
  `docs/architecture/orchestrate-state-machine.md`**: do not take the overlap. Add the dependency
  edge with `bash .claude/scripts/update-task-status.sh --depends-on-add` and leave that work to
  the record that owns those files.
