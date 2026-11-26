# Research Report: Task #551

**Task**: 551 - orchestrate_stale_handoff_recurrence_and_missing_defect_record
**Started**: 2026-11-26T00:00:00Z
**Completed**: 2026-11-26T00:00:00Z
**Effort**: medium
**Dependencies**: None (deliberately disjoint from task 834's file_scope)
**Sources/Inputs**: - `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`, `scripts/system-defect-record.sh`, `scripts/orchestrate-build-dispatch.sh`, `scripts/orchestrate-cycle-plan.sh`, `scripts/orchestrate-recover-outcome.sh`; `specs/events.jsonl`; `specs/CHANGE_LOG.md`; five archived tasks' `.orchestrator-handoff.json`/`.return-meta.json`
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The dispatch's cited evidence (six/twelve specific task numbers, and "RETURN_META_SCHEMA_VIOLATION count=0") does not reproduce against this repository's own `specs/events.jsonl`. It was almost certainly measured against the pre-migration (BimodalLogic) repository's own event log, which does not carry over. Re-derived against this repo's actual state instead.
- **Item 1 (HANDOFF_STALE_OR_ABSENT recurrence)**: re-derived count in this repo is 34 occurrences across 29 distinct tasks (2026-08-08 through 2026-11-23), not 6 or 12. Root cause isolated by reading the code and cross-checking five Nov-2026 firings against their tasks' own final artifacts: the staleness defect is recorded **eagerly**, before the script's own phase-aware recovery logic runs — an asymmetry with the already-correct absent-handoff path, which records nothing when recovery succeeds. This single mechanism accounts for the full 29-second-to-multi-day gap spread without needing the sample split, though a small, separately-identifiable subset of firings are genuine agent stalls (true positives) riding the same defect_class.
- **Item 2 (missing ledger record)**: a durable `RETURN_META_SCHEMA_VIOLATION` record for this repo *does* exist (task 693, 2026-11-24) — the premise that it never records is falsified here. But the underlying mechanism the dispatch's own addendum predicted does generalize: 3 of 9 `system-defect-record.sh` call sites in `orchestrate-cycle-postflight.sh` pass `--dispatched-agent` alone with no `--attributed-path` fallback, and all three already compute (or trivially could, matching code already in the file) a safely-resolving path — it's just wired to the local ledger only, never to the durable call.
- Both fixes are minimal, surgical, and reuse an idiom already present in the file.

## Context & Scope

Investigated the orchestrate cycle-postflight detect-and-record surface for two defects: (1) a
recurring `HANDOFF_STALE_OR_ABSENT` detection with no apparent fix despite repeated firing, and
(2) a `RETURN_META_SCHEMA_VIOLATION` detection reported in the originating session with no
matching ledger entry. Scope is confined to `orchestrate-cycle-postflight.sh` and
`system-defect-record.sh`, per this record's own declared territory (task 834 holds the
sibling orchestrate scripts).

## Findings

### Evidence-provenance mismatch (repo-local correction)

Running the dispatch's own re-derivation commands against this repository produces entirely
different numbers from those cited in the dispatch:

| Claim in dispatch | Re-derived in this repo |
|---|---|
| `grep -c HANDOFF_STALE_OR_ABSENT specs/events.jsonl` = 6, later "corrected" to span 12 tasks (507,631,644,655,703,708,711,748,749,788,820,836) | **34** occurrences, **29** distinct tasks: 1,52,68,85,125,170,245,249,265,268,316,354,381,395,396,403,404,406,409,411,418,420,435,489,597,604,682,685,983. None of the cited 12 task numbers appear anywhere in this file. |
| `grep -c RETURN_META_SCHEMA_VIOLATION specs/events.jsonl` = 0; `grep -rl ... specs/` matches nothing | `grep -c` = **1** (task 693, 2026-11-24). `grep -rl` matches `specs/TODO.md`, `specs/state.json`, `specs/events.jsonl`, `specs/archive/state.json`, and three archived tasks' artifacts (320, 328, 337). |
| Origin session `sess_1793665477_08dde0` fired both defects this run | That session id does not appear anywhere in this repo's `specs/events.jsonl`. |

The task directory's own `## Migration Provenance` marker states this record was migrated from
the BimodalLogic repository on 2026-11-08, and that "every line above this marker is the record
verbatim." Task numbers are repo-local and are not preserved across a cross-repo migration (see
`.claude/rules/state-management.md` and the migration ruling in
`context/patterns/cross-repo-task-migration.md`), and `specs/events.jsonl` is itself a per-repo
file, never migrated. The simplest explanation consistent with all three mismatches above is
that items 1 and 2's "measured" evidence was gathered against the *originating* repository's own
event log, before migration, and was never re-verified against this repo's own history. This
does not invalidate the two items as *code-level* defect classes — the cited source files
(`orchestrate-cycle-postflight.sh`, `system-defect-record.sh`) are the single shared source store
used by every consumer repo, this one included — but the specific counts, task numbers, and the
"zero records" claim must be treated as unverifiable here and are superseded by the re-derived
numbers above for any future reference to this investigation.

### Item 1: HANDOFF_STALE_OR_ABSENT — root cause

**Mechanism.** `.orchestrator-handoff.json` is, by design, never deleted by any production code
path. `orchestrate-build-dispatch.sh` (continuation-pointer resolution,
`phases_completed`/`phases_total` for the phase-mission header) and `orchestrate-cycle-plan.sh`
(stall/outcome recovery) both deliberately *read it forward* across cycles — grepping the whole
`agent-system/` tree for a production `rm`/`unlink`/truncate of this file turns up none; the only
hits are test fixtures. This is intentional: a handoff written by a `[BLOCKED]`/`[PARTIAL]`
cycle is the continuation information the *next* cycle's dispatch needs.

`orchestrate-cycle-postflight.sh`'s staleness check (`WORK (a)`, the block starting
`if [ -f "$handoff_file" ]; then ... handoff_mtime -lt dispatch_start_ts`) runs **unconditionally**
on file presence and mtime, and the sibling dispatch_seq-mismatch check right after it
(`if [ -f "$handoff_file" ] && [ "$handoff_stale" != "true" ]; then ... handoff_dispatch_seq !=
expected_dispatch_seq`) fires immediately once triggered too. **Both call `system-defect-record.sh`
eagerly, before the script's own later recovery logic (`orchestrate-recover-outcome.sh`, reached
via the `else` branch of `if [ -f "$handoff_file" ] && [ "$handoff_stale" != "true" ]`) ever runs.**

Compare this to the already-correct **absent**-handoff path a few hundred lines later: when
`recovered=true` (the recovery script finds a clean `.return-meta.json` outcome), **no defect is
recorded at all** — the script just logs a `NOTE` (research phase, which never writes a handoff)
or a `RECOVERY` notice (plan/implement) and moves on. The stale/mismatch path has no equivalent:
the defect is already durably recorded by the time recovery would get a chance to show the
outcome was actually fine. This asymmetry — *absent* handoff defers to recovery before deciding
whether to record a defect; *stale* handoff does not — is the structural cause of the recurrence.

**Confirmed against on-disk evidence**, not just code reading. For five Nov-2026 firings checked
(tasks 604, 682, 597, 489, 685), every one's own eventual terminal `.orchestrator-handoff.json`
and `.return-meta.json` agree on `dispatch_seq` and report a clean `implemented`/`partial`
outcome — yet the recorded `HANDOFF_STALE_OR_ABSENT` event for that task fired at a timestamp
strictly *earlier* than that final handoff's own mtime, i.e. against an *intermediate* cycle's
leftover file from a still-earlier cycle, not against a handoff a broken writer failed to
produce for the cycle that was actually checked.

**Gap-spread resolved, not split.** The dispatch worried that a 52s gap and a 2,000s+ gap are
"unlikely to share one cause." Re-derived in this repo, the full spread is wider still — 29
seconds to 331,559 seconds (~3.8 days) — and is fully explained by this single mechanism: the gap
is nothing but elapsed wall-clock time between an earlier cycle's handoff write and a later
cycle's dispatch-window mint, which is naturally unbounded and carries no independent
significance. The sample does **not** need to be split by gap magnitude.

**It does need to be split by cause, however.** A minority of recorded events carry
richer-than-template free text in their `.message` field (not the auto-generated "handoff mtime N
predates this dispatch window (M)" string), and these describe genuine stalls, not
leftover-file false positives — e.g. task 125 ("agent went idle mid-phase-3 awaiting a Monitor
notification ... no phase-3 progress file, deletions staged but uncommitted") and one of task
983's two records ("agent stalled mid-phase-10"). These are true positives correctly flagged, but
they are recorded under the identical `defect_class`/`detecting_site` as the structural false
positives above, which is exactly why a raw recurrence count is not a trustworthy signal of "how
often the writer is actually broken" — most of the 29-task spread is the leftover-file artifact,
not a broken writer.

**This is a distinct, currently-open gap** — not the same defect task 143
(`mt_handoff_staleness_and_dispatch_seq_gates`, completed 2026-09-03 per `specs/CHANGE_LOG.md`)
already fixed. That task closed a different, earlier-generation gap: the multi-task engine
(`Stage MT-4`) trusting any handoff with *no* staleness/dispatch_seq gate at all, fixed by cutting
both engines over to this one shared `orchestrate-cycle-postflight.sh`. The firings analyzed
above (Nov 2026) post-date that fix by two months and run through the now-unified, gate-equipped
script — the gates exist, they just fire too eagerly relative to the recovery logic that already
knows how to tell a stale-but-harmless handoff from a genuinely missing one.

**Recommended fix direction** (not applied — this is a research dispatch): defer the
`system-defect-record.sh` call for the mtime-staleness and dispatch_seq-mismatch branches so it
fires only *after* `orchestrate-recover-outcome.sh` has run and failed to recover a clean
outcome — mirroring exactly the already-correct absent-handoff branch's own
record-only-when-not-recovered discipline, rather than inventing a new discrimination mechanism.
`--handoff-expected` is not a usable lever here: per the script's own header comment, every
current caller supplies `handoff_path` to every `dispatch[]` row, so this flag is `true` for
every live call site today and does not distinguish anything.

### Item 2: RETURN_META_SCHEMA_VIOLATION — which gap, and the audit the addendum called for

The dispatch's own later "EVIDENCE ADDENDUM" (session `sess_1793823065_4dcf25`) already answered
question (a) affirmatively for `HANDOFF_VALIDATION_FAILED` and predicted the same mechanism
"very likely generalizes" to `RETURN_META_SCHEMA_VIOLATION." It explicitly asked for an audit of
every `system-defect-record.sh` call site in this script for the same omission pattern
(`--dispatched-agent` without `--attributed-path`). That audit is now complete:

| Call site (defect class) | `--attributed-path`? | `--dispatched-agent`? |
|---|---|---|
| `RETURN_META_SCHEMA_VIOLATION` (~line 572) | **no** | yes |
| `HANDOFF_MISLOCATED` (~line 634) | yes | — |
| `HANDOFF_STALE_OR_ABSENT` (~line 665) | yes | — |
| `HANDOFF_STALE_OR_ABSENT`, dispatch_seq mismatch (~line 719) | yes | — |
| `HANDOFF_VALIDATION_FAILED` (~line 815) | **no** | yes |
| `ARTIFACTS_SHAPE_MISMATCH`, handoff-present probe (~line 889) | yes | — |
| `ARTIFACTS_SHAPE_MISMATCH`, recovered path (~line 957) | yes | — |
| `RECOVERY_DECLINED` (~line 1107) | **no** | yes |
| `HANDOFF_STALE_OR_ABSENT`, absent-expected-writer (~line 1151) | yes | — |
| `ARTIFACTS_MISSING_ON_SUCCESS` (~line 1469) | yes | — |
| `OFF_SCHEMA_STATUS` (~line 1866) | yes | — |

Exactly 3 of 11 call sites rely solely on `--dispatched-agent`: `RETURN_META_SCHEMA_VIOLATION`,
`HANDOFF_VALIDATION_FAILED`, `RECOVERY_DECLINED`. Reading `system-defect-record.sh`'s own
resolver (lines ~264-266) confirms the mechanism exactly as the addendum described: it globs
`"$PROJECT_ROOT"/agent-system/extensions/*/agents/<name>.md`, and when that fails to resolve and
no `--attributed-path` was given either, the script **refuses with exit 3** ("Signal B
attribution unresolvable"), a failure the caller's `2>/dev/null` silently discards down to a
non-fatal stderr note.

**Why item 2's "no record exists" premise did not reproduce here**: this repository
(`/home/benjamin/.config/nvim`) is the **source-store owner**, not a downstream deploy-target
consumer — `agent-system/extensions/core/agents/general-implementation-agent.md` resolves
directly under this repo's own project root (confirmed: `find agent-system -iname
'general-implementation-agent.md'` succeeds). The glob the resolver needs therefore succeeds here
by construction, which is exactly why task 693's `RETURN_META_SCHEMA_VIOLATION` record landed
cleanly. A genuine deploy-target consumer repository — one that carries only the regenerated
`.claude/` mirror and has no `agent-system/` tree at its project root, matching the addendum's own
"`ls -d agent-system` is empty" check — would hit exit 3 on all three vulnerable call sites, not
just `HANDOFF_VALIDATION_FAILED`. Because the shared source lives in and is edited from this
repo, the bug is real and worth fixing here regardless of which repo's event log happens to show
it firing.

**Answer to the dispatch's "which" question**: **(a)** — the recording path for this class is
broken, specifically in any deploy-target consumer lacking `agent-system/` at its project root —
not (b) (the check does exist; it is not narrated).

**The fix is already half-written in the file.** All three vulnerable call sites already compute,
or trivially could compute, a safely-resolving path using the exact nullglob idiom already present
three times in this same file:

- `RETURN_META_SCHEMA_VIOLATION`: computes `rm_schema_agent_path` (with fallback to
  `$attributed_path`) at lines ~579-585 — but **after** its `system-defect-record.sh` call at
  line ~572-578, and only passes it to the local `skill_orchestrate_append_detected_defect` row,
  never to the durable call.
- `HANDOFF_VALIDATION_FAILED`: computes `hv_agent_path` (same fallback pattern) at lines ~822-828
  — again **after** its own `system-defect-record.sh` call (~808-817), same local-only wiring.
- `RECOVERY_DECLINED`: computes `recovery_declined_agent_path` **before** its
  `system-defect-record.sh` call this time (lines ~1098-1103, call at ~1105-1110) — closest to
  correct already, but the resolved value is still passed only to the local ledger append, never
  to the durable call.

The minimal fix for all three: pass `--attributed-path "$<resolved_var>"` to the
`system-defect-record.sh` call itself (reordering the two sites where the resolution currently
happens after the call), reusing the value already computed for the local ledger row rather than
inventing a new resolver. This preserves per-agent attribution precision when the glob resolves
(the resolved variable already falls back to the real agent file, not generically to
`skill-orchestrate/SKILL.md`, when it can) while guaranteeing the durable call never refuses for
want of Signal B attribution.

### Why one record (confirmed)

Both items are the same surface, and item 2 is the precise reason item 1's recurrence count
cannot be taken at face value: a detection whose own recording can silently fail (item 2) means
any recurrence tally drawn from `specs/events.jsonl` *undercounts* for the affected classes — and,
independently, item 1's own eager-recording design *overcounts* via the leftover-handoff false
positive. Both directions of error point at the same conclusion: the raw `events.jsonl` count for
either class is not a reliable proxy for "how often the underlying writer is actually broken,"
and fixing one without the other leaves a ledger whose count still cannot be trusted either way.

## Recommendations

- For Item 1: move the `HANDOFF_STALE_OR_ABSENT` recording for the mtime-staleness and
  dispatch_seq-mismatch branches to fire only after `orchestrate-recover-outcome.sh` fails to
  recover a clean outcome, matching the absent-handoff branch's existing discipline. Do not use
  `--handoff-expected` as the gate — it is `true` for every live caller today.
- For Item 2: add `--attributed-path "$<already-computed resolved var>"` to the
  `RETURN_META_SCHEMA_VIOLATION`, `HANDOFF_VALIDATION_FAILED`, and `RECOVERY_DECLINED`
  `system-defect-record.sh` calls, reordering the two sites (`RETURN_META_SCHEMA_VIOLATION`,
  `HANDOFF_VALIDATION_FAILED`) where the resolver currently runs after the call it should feed.
- Before relying on any future recurrence count from `specs/events.jsonl` for either class,
  re-derive it directly in the repo being investigated — do not carry forward counts or task
  numbers from a record that has been cross-repo migrated; they do not transfer.

## Decisions

- Scope stayed on `orchestrate-cycle-postflight.sh` and `system-defect-record.sh` only, per this
  record's own declared territory; no edits made to `orchestrate-cycle-plan.sh`,
  `orchestrate-build-aux-dispatch.sh`, `orchestrate-triage-classify.sh`, or
  `docs/architecture/orchestrate-state-machine.md` (task 834's file_scope) — the fix for both
  items above is implementable entirely within this record's own two files.
- Treated the dispatch's cited task numbers and "zero records" claim as superseded by this
  report's re-derivation rather than silently reconciling them; the discrepancy itself is
  reported as a finding (see Evidence-provenance mismatch), not corrected in place in the dispatch
  file.

## Risks & Mitigations

- **Risk**: reordering `system-defect-record.sh` calls to fire after recovery could change
  *when* (not whether) a genuine stale/missing-writer defect is recorded, potentially masking a
  true positive if recovery is itself buggy. **Mitigation**: the absent-handoff branch already
  relies on this exact ordering today without masking anything — `recovered=false` still reaches
  the defect-recording arms unchanged; only the `recovered=true` case newly suppresses a
  would-be false positive, which is the intended effect.
- **Risk**: passing a resolved per-agent `--attributed-path` could reduce attribution fidelity if
  the resolver's fallback (`$attributed_path` = skill-orchestrate/SKILL.md) fires more often than
  `--dispatched-agent` alone would have under a lenient reading. **Mitigation**: none — the
  resolved variable already falls back to the SAME generic path `--dispatched-agent` would need
  to resolve against internally; this change can only convert a silent exit-3 refusal into a
  recorded entry, never degrade an entry that already succeeds today.

## Context Extension Recommendations

- **Topic**: eager-vs-deferred defect recording relative to recovery logic.
- **Gap**: `context/patterns/system-defect-discrimination.md` documents each detecting site's
  trigger condition but not the general principle (now established twice in this one script —
  the absent-handoff branch already follows it, the stale/mismatch branches do not) that a
  defect tied to a *recoverable* outcome should defer recording until recovery has run.
- **Recommendation**: add a short subsection to `system-defect-discrimination.md` naming this
  principle, so a future detecting site added to this script is written record-after-recovery by
  default rather than needing re-derivation each time.

## Appendix

Search queries used:
- `grep -c 'HANDOFF_STALE_OR_ABSENT' specs/events.jsonl` (34, not 6/12 as the dispatch claimed)
- `jq -rc "select((.. | strings?) | test(\"HANDOFF_STALE_OR_ABSENT\")) | (.task // .project_number)" specs/events.jsonl | sort | uniq -c | sort -rn`
- `grep -c 'RETURN_META_SCHEMA_VIOLATION' specs/events.jsonl` and `grep -rl 'RETURN_META_SCHEMA_VIOLATION' specs/`
- Manual gap computation (`t2 - t1` from each event's own message) across all 34
  `HANDOFF_STALE_OR_ABSENT` records
- `find agent-system -iname 'general-implementation-agent.md'` (confirms this repo is the
  source-store owner, not a deploy-target consumer, for the resolver glob in
  `system-defect-record.sh`)
- Direct reads of `.orchestrator-handoff.json`/`.return-meta.json` for archived tasks
  420, 604, 682, 597, 489, and open task 685
