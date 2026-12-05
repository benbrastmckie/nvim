# Research Report: Task #577

- **Task**: 577 - Make a blocker-triggered aux plan-revision consumable by triage, and stop the
  same-cycle `failed_tasks` charge from killing dependents
- **Started**: 2026-11-30T00:00:00Z
- **Completed**: 2026-11-30T00:00:00Z
- **Effort**: high
- **Dependencies**: #543, #547, #551 (all closed; read for prior-art mechanics, not blocking)
- **Sources/Inputs**: Codebase (`agent-system/extensions/core/scripts/orchestrate-triage-classify.sh`,
  `orchestrate-cycle-plan.sh`, `orchestrate-cycle-postflight.sh`, `orchestrate-build-aux-dispatch.sh`,
  `agents/reviser-agent.md`), architecture docs (`docs/architecture/orchestrate-state-machine.md`,
  `docs/architecture/handoff-schema.md`), pattern doc (`context/patterns/plan-revision-notification.md`),
  closed-task summaries for #547/#551/#543, open-task descriptions for #609/#518/#450 (read for
  relationship, not duplicated)
- **Artifacts**: this report
- **Standards**: report-format.md, subagent-return.md

## Executive Summary

- The mechanism is confirmed exactly as the dispatch describes it, with precise line-level
  anchors: `orchestrate-triage-classify.sh`'s `partial` branch (lines 449-467) classifies purely
  from `.orchestrator-handoff.json`'s `blockers[]` length and never looks at anything written
  after that handoff; `orchestrate-cycle-plan.sh`'s `needs_human` bucket (line ~2241) charges
  `failed_tasks` with **no provenance tag**, which is one of four charge sites the architecture
  doc already documents as deliberately session-permanent and never re-derived.
- A fix exists ready-to-extend without inventing new machinery: `reviser-agent` already writes
  `{task_dir}/.plan-revised.json` **unconditionally** on every plan revision
  (`reason: "blocker"|"drift"`, `revised_at`, `dispatch_seq`, `plan_path`, `summary` —
  `context/patterns/plan-revision-notification.md`), and the postflight code that seeds the
  blocker-research chain in the first place (`orchestrate-cycle-postflight.sh:2172-2178`)
  **always** derives its blocker description from `blockers[0]` alone, never from any other
  index. That single-blocker-at-a-time invariant means a fresh, `reason:"blocker"` sentinel
  licenses dropping exactly one entry (`blockers[0]`) from the stale count for triage purposes,
  with no new field, no plan-prose read, and no handoff write from the aux side.
- There is a real, previously undocumented architectural tension to resolve explicitly before
  implementing: `orchestrate-triage-classify.sh`'s own header calls its per-candidate handoff
  read a "Context Flatness Constraint," stating in so many words that it reads "only
  `.orchestrator-handoff.json` — never a plan, report, or summary." Candidate remedy (i) as
  literally worded ("the revised plan's phase markers") would require reading plan prose and
  directly contradicts that sentence; the sentinel-only variant (reading `.plan-revised.json`,
  a tiny bounded JSON file of the same genre as the handoff itself) does not.
- A closed, almost-identical precedent already exists for the "ALSO IN SCOPE" cascade item:
  open task #609 (`ASK_USER_CHARGED_TO_FAILED_TASKS`, ADJACENT, not a duplicate — same repo,
  `not_started`) documents, and `orchestrate-state-machine.md`'s "What may be charged to
  `failed_tasks`, and by whom" section states as settled precedent, the identical shape: a
  pending remedy is not a failure; the postflight-side charge is withheld; the very next cycle's
  ordinary classification is the safety net if the remedy never lands; "declining to charge at
  dispatch time forfeits nothing." This is the correct template for 577's `failed_tasks`-charge
  half, and it requires no change to the "four permanent causes" design the architecture doc
  already commits to.
- Recommended combined design (both halves are **required**, not alternatives — the acceptance
  text's "Plus" is cumulative): (A) extend `orchestrate-triage-classify.sh`'s `partial` branch to
  consult `.plan-revised.json` freshness (`revised_at` newer than the handoff's own mtime) and
  `reason == "blocker"`, decrementing the effective blocker count by exactly one (floor 0) rather
  than trusting the raw `blockers | length`; (B) in `orchestrate-cycle-plan.sh`'s `needs_human`
  bucket, withhold the `failed_tasks` charge in the **same cycle** an `aux_dispatch[]` row is
  being prepared for that exact task (any `aux_emit_kind[$t]` value, not only `plan-revision`),
  mirroring the `ask_user` non-charge precedent, with a `blocked[]` row still emitted naming the
  in-flight remedy so the batch report is never silent about the task.

## Context & Scope

Task 577 asks for two things, evaluated together because the acceptance criteria require tests in
both files:
1. Make a blocker-triggered aux plan-revision's success *visible* to the next triage decision
   (`orchestrate-triage-classify.sh`'s `partial` branch), so a withdrawn blocker is not
   re-classified `needs_human` forever.
2. Stop the cascade amplifier: a dependent must not be declared permanently unreachable on the
   strength of a `failed_tasks` entry that the predecessor's own same-cycle aux remedy was still
   working on.

Three candidate remedies are named in the dispatch for item 1 ((i) consult the revision/plan
freshness, (ii) a sanctioned retraction sidecar, (iii) stop charging in the preparing cycle) and
one mechanism for item 2 (don't declare "never proceed" while a remedy is in flight). This report
evaluates all of them against the actual current source, not the dispatch's own paraphrase of it,
per its explicit "RE-DERIVE rather than trusting this snapshot" instruction.

## Findings

### Codebase Patterns

**The classification gap, pinned exactly.**
`orchestrate-triage-classify.sh:449-467`:
```
elif $status == "partial" then
  ... ($hinfo.blocker_count // 0) as $bc | ($hinfo.continuation // false) as $cont |
  if $cont then ... group:"implement" ...
  elif ($bc > 0) then ... group:"needs_human", reason:"... N unresolved blocker(s) ..."
  else ... group:"implement" ...
```
`$hinfo` is built once, in a loop at lines 321-391, that reads **only**
`.orchestrator-handoff.json`'s `blockers | length`, a continuation pointer, and the handoff's own
mtime (`age_min`). That loop's own comment (line 321) names this scope as the "Context Flatness
Constraint," explicitly: "only for `status == partial` or `blocked`, and only
`.orchestrator-handoff.json` — never a plan, report, or summary." Nothing anywhere in this script
reads `.plan-revised.json`, a `.blocker-research.json` carrier, or any plan file. This is the
entire defect surface for item 1: the classifier has no input channel for "a revision happened
after this handoff was written."

**The charge, pinned exactly.** `orchestrate-cycle-plan.sh`'s bucketing loop (around line 2240):
```
needs_human)
  mt_set --arg t "$t" '.failed_tasks = ((.failed_tasks + [($t|tonumber)]) | unique)'
  out_blocked_rows+=(... "task #$t is partial with N unresolved blocker(s) ...")
  continue
```
No `failed_tasks_cause[$t]` tag is written here. `orchestrate-state-machine.md`'s "What may be
charged to `failed_tasks`, and by whom" section (lines 897-941) names this explicitly as one of
**four** untagged, deliberately session-permanent charge sites (the other three: the off-schema/
failed/blocked dispatch-verdict charge in postflight, the `MAX_INFRA_FAILURES` cap, and the
generic `verdict == "failed"` charge, both in `SKILL.md`) — contrasted with the **one** tagged,
every-cycle-re-derived site (`failed_tasks_cause[t] = "dependency"`). The doc's own rationale for
leaving these four untagged is that they are "judgments about THIS session's own dispatch
history, not repository state." That rationale is sound for the other three, but — once item 1's
fix makes a withdrawn-blocker `needs_human` verdict a pure function of repository state again
(handoff + a fresh sentinel) — it stops being true for *this specific flavor* of the `needs_human`
charge. This report does not recommend re-opening that rationale generally (see Decisions below);
the one-cycle withhold in remedy (B) sidesteps the question entirely.

**The cascade mechanics.** `compute_dependency_verdict()` (lines ~1684-1725) sets
`has_failed_pred=true` for a dependent task the moment its predecessor is
`in_json_array "$_cdv_d" "$failed_tasks_json"` — regardless of *why* the predecessor is in that
array or what tag (if any) it carries. The dependency-tagged re-derivation fixed-point loop
(section a3, lines ~1736-1800) re-checks every `"dependency"`-tagged member every cycle by
re-running `compute_dependency_verdict` against *current* `failed_tasks_json` — but a predecessor
charged under the untagged `needs_human` site never leaves `failed_tasks_json` for the rest of
the session, so the dependent's own dependency-tagged charge is correctly re-derived against a
predecessor-presence fact that itself never changes. Fixing the predecessor's own charge (remedy
B) therefore automatically unblocks this existing re-derivation machinery for the dependent — no
new cascade-specific code is needed beyond withholding/correcting the predecessor's charge.

**The ready-to-extend sentinel.** `context/patterns/plan-revision-notification.md` documents
`{task_dir}/.plan-revised.json`, written **unconditionally** by `reviser-agent` Stage 5c
(`agents/reviser-agent.md:111-119`) after every plan revision, with fields `revised_at` (epoch
int), `dispatch_seq`, `reason` (`"blocker"` or `"drift"` — enforced at
`orchestrate-build-aux-dispatch.sh:140`), `plan_path`, `summary`. The doc's own "freshness rule"
(`revised_at >= dispatch_start_ts` for a *reading implement dispatch*) is the exact template a
triage-side freshness check should mirror, substituted with the handoff's own mtime as the
baseline instead of a dispatch's `dispatch_start_ts` (triage-classify.sh already computes
`age_min`/`mtime` for the handoff at line ~383, so the raw mtime is already in scope to compare
against).

**The single-blocker-at-a-time invariant.** `orchestrate-cycle-postflight.sh:2172-2178`, the
`partial_with_blockers` arm that seeds `aux_pending[t] = {kind: "blocker-research", ...}` in the
first place, derives `blocker_desc` from `(.blockers[0] // {})` — index `0`, unconditionally,
never any other index and never a join across multiple entries (contrast with the sibling
`blocked`-status arm two lines above it, which *does* join multiple `active_projects[].blockers`
strings — a different field entirely, not the handoff's `blockers[]`). That one-entry-at-a-time
seed is carried verbatim through the whole chain (`.blocker-research.json`'s own `blocker_desc`,
then `aux_emit_blocker_desc[$t]` in `orchestrate-cycle-plan.sh`, then the `plan-revision` aux
dispatch's prompt). There is no code path in which a single blocker-research → plan-revision
round addresses more than `blockers[0]`.

### External Resources

Not applicable — this is a closed-source, internal orchestration mechanism; no external
documentation governs it.

## Recommendations

**For item 1 (triage-classify.sh), recommend the sentinel-freshness variant of remedy (i), not
the plan-phase-marker variant, and not a brand-new sidecar file (remedy (ii)):**

- Read `{task_dir}/.plan-revised.json` in the same per-candidate loop that already reads the
  handoff (lines 321-391), guarded the same way the handoff read itself is (file-exists,
  `jq empty` parseable).
- Apply it only when `reason == "blocker"` and `revised_at` is strictly newer than the handoff
  file's own mtime (the same `stat -c %Y`/`stat -f %m` call already computed at line ~383 for
  `age_min` — reuse it as the comparison baseline rather than introducing a second timestamp
  source).
- On a hit, treat the effective blocker count for this classification as `max(blocker_count - 1, 0)`
  rather than the raw `blockers | length` — licensed by the single-blocker-at-a-time invariant
  above, which guarantees the revision that produced this sentinel addressed `blockers[0]` and
  nothing else.
- This stays entirely inside the script's own stated "Context Flatness Constraint" (bounded JSON,
  same genre as the handoff, no plan or report prose read) and needs no new field on any existing
  schema and no new writer.
- **Explicitly flag for the planning phase, do not silently resolve**: this only correctly
  handles a handoff with exactly one outstanding blocker, which is what the dispatch's own
  evidence shows ("1 unresolved blocker(s)") and what the acceptance test describes ("that
  blocker," singular). A handoff with 2+ blockers, after one is withdrawn, would still correctly
  stay `needs_human` for the rest — but there is currently no mechanism that ever re-triggers a
  **second** blocker-research round against the same stale handoff for `blockers[1:]`, because
  `needs_human` tasks are never dispatched and postflight's `aux_pending` seed only fires after an
  actual dispatch returns. This is a pre-existing gap, not introduced by this fix, and is
  reasonable to document as an explicit non-goal rather than solved here (a fresh implement
  dispatch, once eligible, supersedes the whole stale handoff anyway).

**Rejected variant — reading the revised plan's phase markers directly.** This was the dispatch's
own literal wording for remedy (i) ("consult ... the revised plan's phase markers"). Doing so
would require `orchestrate-triage-classify.sh` to open and scan plan-file prose, which directly
contradicts the sentence in its own header comment: "only `.orchestrator-handoff.json` — never a
plan, report, or summary." Adopting this variant is possible but is a genuine, nameable widening
of a documented invariant, not a free extension of it — if chosen over the sentinel-only variant,
the plan must say so explicitly and update that header comment (and consider whether it also
needs to be logged as a fourth "narrow, grep-only exception" alongside the three the lead already
has, per `orchestrate-state-machine.md`'s Context Flatness Guarantee section). The sentinel-only
variant recommended above achieves the same acceptance criterion without touching that invariant
at all, so there is no forcing reason to pay this cost.

**Rejected variant — a new, separate retraction sidecar (remedy (ii) as a standalone file).**
Functionally sound and was the first design considered, but strictly more mechanism than needed:
it would duplicate information `.plan-revised.json` can already carry for free (the
single-blocker-at-a-time invariant already pins which blocker a `reason:"blocker"` revision
addressed, without needing the sidecar to name it explicitly). If a future task ever needs
multi-blocker precision, extending `.plan-revised.json` with one more field (e.g. the addressed
`target` string, already available to `reviser-agent` via its own dispatch prompt's
`blocker_desc`) is a smaller change than introducing a wholly new file and reader contract.

**For item 2 (the cascade amplifier), recommend remedy (iii), modeled directly on the `ask_user`
precedent, not a change to the dependency-tagged re-derivation machinery:**

- In `orchestrate-cycle-plan.sh`'s `needs_human` bucket, skip the `failed_tasks` charge (and
  substitute a `blocked[]` row that says so, e.g. "an aux plan-revision for this blocker was
  dispatched this same cycle; the charge is deferred to the next cycle") when
  `${aux_emit_kind[$t]:-}` is non-empty for that exact task this cycle — i.e., an aux row is
  actually being prepared for it right now, not merely that one exists in principle.
- This is structurally identical to the already-settled, documented precedent in
  `orchestrate-state-machine.md` lines 901-911 ("A pending user question is not a failure" / "A
  never-answered question is still charged, one cycle later and by a different actor" /
  "declining to charge at dispatch time forfeits nothing") and to open task #609's description of
  the same shape for `ask_user`. Reusing that exact reasoning here needs no new design: if the
  revision is confirmed next cycle (item 1's fix takes effect), the task is never charged at all;
  if the revision did not actually clear the blocker, the very next cycle's ordinary `needs_human`
  classification charges it exactly as today, one cycle later, with no aux row newly prepared
  that cycle to exempt it again.
- Because this only withholds the *charge*, not the *classification*, `has_failed_pred` for any
  dependent is automatically correct for that cycle too — no separate change to
  `compute_dependency_verdict()` or the section (a3) re-derivation loop is needed. The existing
  dependency-tagged re-derivation already does the right thing once the predecessor's own
  untagged charge stops firing prematurely.
- **Do not** retag the `needs_human` charge as `"dependency"`-equivalent or otherwise fold it into
  the every-cycle re-derivation loop; that would reopen the architecture doc's deliberate
  four-sites/one-site split for reasons unrelated to this task, and the one-cycle withhold above
  achieves the acceptance criterion without touching that split at all.

## Decisions

- Scoped this report's analysis strictly to `orchestrate-triage-classify.sh`'s `partial` branch
  and `orchestrate-cycle-plan.sh`'s `needs_human`/dependency-verdict machinery, per the task's own
  `file_scope` and per its description's explicit statement that the `blocked`-status arm (driven
  by `active_projects[].blockers`, a different field) is out of scope.
- Did not re-derive or duplicate the adjacent open records' own content (#518's blockers[]
  admission contract, the dispatch_seq consumption-time-supersession record, #609's ask_user
  precedent, #450/#487's overlaps) — each is cited only where its content is directly load-bearing
  for this task's own remedy choice.
- Treated the acceptance text's two required tests ("Plus") as cumulative, not alternative
  framings of one fix — confirmed by direct trace that fixing only the charge site (item 2) would
  not make the triage-classify.sh acceptance test pass (a stale handoff with no sentinel-aware
  read still classifies `needs_human` on every later cycle, not just the first), and fixing only
  the classifier (item 1) would not, by itself, protect a dependent during the one cycle before
  the aux dispatch has actually run and produced a sentinel.

## Risks & Mitigations

- **Risk**: the sentinel-freshness check could misfire if a `.plan-revised.json` sentinel from an
  *unrelated* earlier blocker (now stale itself, pre-dating the *current* handoff) is read as
  fresh relative to an even-older handoff. **Mitigation**: the freshness comparison is against the
  *handoff currently being classified*, read fresh every triage call — the moment any new dispatch
  produces a new handoff, the old sentinel necessarily predates it and the supersession no longer
  applies (mirrors the existing `plan-revision-notification.md` freshness rule's own self-expiry
  reasoning).
- **Risk**: a plan revision for a reason unrelated to the handoff's actual current blocker (e.g. a
  `drift`-reason revision, or a stale `blocker`-reason sentinel left over from before the handoff
  was even written) could be misread as having cleared the blocker. **Mitigation**: gate strictly
  on `reason == "blocker"` (excludes drift) and on the freshness comparison (excludes pre-handoff
  sentinels) — both checks are required together, not either alone.
- **Risk**: withholding the `failed_tasks` charge in `orchestrate-cycle-plan.sh`'s `needs_human`
  bucket could be read as weakening the human-escalation signal. **Mitigation**: the task is still
  classified `needs_human` and still produces a `blocked[]` row this cycle (naming the in-flight
  remedy explicitly) — only the *session-permanent exclusion* is deferred by exactly one cycle,
  identical in shape to the already-accepted `ask_user` precedent.

## Context Extension Recommendations

- **Topic**: the "four permanent `failed_tasks` causes" list in `orchestrate-state-machine.md`'s
  "What may be charged to `failed_tasks`, and by whom" section.
  **Gap**: once this task's remedy (B) lands, the `needs_human` charge site gains a conditional
  exemption (withheld when an aux row is being prepared this same cycle) that the current doc text
  does not describe — it currently reads as an unconditional, always-fires charge.
  **Recommendation**: whichever implementation lands this, update that section's `needs_human`
  bullet to name the new exemption explicitly, parallel to how the `ask_user` exemption is already
  documented two bullets above it in the same section.
- **Topic**: `orchestrate-triage-classify.sh`'s own "Context Flatness Constraint" header comment.
  **Gap**: if the sentinel-freshness read recommended above is adopted, the header's current
  absolute phrasing ("only `.orchestrator-handoff.json`") becomes slightly inaccurate — it would
  need "and, for the `partial` branch, `.plan-revised.json`'s freshness fields" added.
  **Recommendation**: update that comment in the same change that adds the read, rather than
  leaving the header's stated scope silently out of date with the script's actual behavior.

## Appendix

Search queries / probes used (all against the live source store,
`agent-system/extensions/core/`, never the deployed `.claude/` mirror):
- `grep -n "partial\|blocker_count\|needs_human\|hinfo" orchestrate-triage-classify.sh`
- `grep -n "plan-revised\|plan_revision\|aux_pending\|BLOCKER WITHDRAWN\|blocker-research" orchestrate-cycle-plan.sh`
- `grep -n "kind.*plan-revision\|aux_pending\[\$t\]\s*=" scripts/*.sh`
- `grep -n "has_failed_pred\|failed_tasks" orchestrate-cycle-plan.sh`
- `grep -rln "plan-revised\|plan_revised" agent-system/extensions/core/`
- `grep -n "partial_blocker_count" orchestrate-cycle-postflight.sh`
- `grep -n "What may be charged to failed_tasks" -A 40 / `grep -n "failed_tasks" orchestrate-state-machine.md`
- `grep -n "blockers\b" handoff-schema.md`
- Read in full: `context/patterns/plan-revision-notification.md`; relevant excerpts of
  `orchestrate-triage-classify.sh` (lines 1-60, 300-412, 449-525), `orchestrate-cycle-plan.sh`
  (lines 1420-1560, 1670-1850, 1930-2060, 2225-2260), `orchestrate-cycle-postflight.sh`
  (lines 2024-2050, 2140-2200), `orchestrate-state-machine.md` (lines 440-500, 890-960),
  `handoff-schema.md` (lines 259-300, 1000-1095), `agents/reviser-agent.md` (lines 95-130),
  `orchestrate-build-aux-dispatch.sh` (lines 200-240)
- Closed-task summaries read in full: #547 (`specs/archive/547_orchestrate_aux_carrier_and_implement_readmission/summaries/`),
  #551 (`specs/archive/551_orchestrate_stale_handoff_recurrence_and_missing_defect_record/summaries/`),
  #543 (`specs/archive/543_stall_reprompt_distrust_inherited_error_count/summaries/`)
- Open-task descriptions read for relationship only (not duplicated): #609
  (`ASK_USER_CHARGED_TO_FAILED_TASKS`), #518 (`handoff_blockers_admission_contract_at_authoring_sites`),
  #571 (`dispatch_seq` consumption-time supersession record)
