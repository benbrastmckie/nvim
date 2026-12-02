# Research Report: Task #481

**Task**: 481 - Migrate the mis-sited agent-system task delta (the 32-record-and-growing backlog
left by nvim #390)
**Started**: 2026-12-01
**Completed**: 2026-12-01
**Effort**: medium (research), re-measurement only — no ruling pass was required to be performed
fresh, because the ruling pass has already happened
**Dependencies**: 390 (serialization edge on shared `specs/state.json`; discharged — #390 is
`[COMPLETED]`)
**Sources/Inputs**: BimodalLogic's `specs/state.json` and `specs/archive/state.json` (read
directly via absolute path), this repository's `specs/state.json` and `specs/archive/state.json`,
nvim #390's full task directory (`records/01_disposition.md`,
`records/full-sweep-owed.jsonl`), `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md`,
nvim's recent git log, and direct inspection of ~50 individual BimodalLogic and nvim task records
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The entire delta this task was created to rule on is already discharged.** Re-measured fresh
  against both repositories' live `specs/state.json`/`specs/archive/state.json` on 2026-12-01:
  every one of the 44 distinct BimodalLogic record numbers named across this task's description
  and its two amendments (the original 32, plus #753, plus the seven numbers added in the
  2026-11-05 amendment, plus #891/#892 which that amendment's own bounded list missed) is now
  terminal in BimodalLogic — `abandoned` with a durable pointer, or `completed` in place. Zero
  non-terminal `meta` records with an `agent-system/**` component remain in BimodalLogic's
  `active_projects` as of this measurement.
- **The mechanism was a 35-record wholesale migration on 2026-11-08** (every migrated nvim
  counterpart carries a `migrated_from` provenance block naming its BimodalLogic origin), plus
  several smaller slug-pointer migrations of records filed afterward (BimodalLogic #912-#923,
  filed 2026-11-10/11, also already resolved), plus a handful of records that completed **in
  place** — a BimodalLogic-dispatched implementation agent reached across the absolute filesystem
  path into `/home/benjamin/.config/nvim/agent-system/**`, edited and committed there directly,
  and reported the BimodalLogic record `completed` rather than relocating it. This last pattern
  (BimodalLogic #768, #769, #772, #774, #785, #810, #827, #904) was not anticipated by this task's
  own description or by #390's procedure document, which assumes a mis-sited record "cannot be
  performed or committed from the repository it currently sits in" — on this single-machine,
  multi-repo setup that assumption is sometimes false.
- **Root-cause prevention has also landed**: nvim #391 (the authoring-hole that files these
  records into the wrong repository) and nvim #401 (cross-repo overlap/dependency blindness) are
  both `[COMPLETED]`, not open as this task's description assumed when it said "THIS RECORD IS
  REMEDIATION, NOT PREVENTION". Whether the fix fully closes the recurrence this task's PROVENANCE
  section describes is outside this report's scope to certify; it is reported as a materially
  changed precondition, not re-verified by rebuilding the authoring path.
- **Two concrete gaps remain, both live and actionable, from one ruling the 2026-11-08 batch did
  not apply**: the 2026-11-04 amendment explicitly ruled BimodalLogic #826 should FOLD into this
  repository's pre-existing #453, not move as a fresh record; the batch moved it anyway, to a new
  #546. nvim #453 and #546 are both currently `not_started` live duplicates of the same
  degraded-retrieval-contract defect. A second, lower-urgency instance: #857-vs-#472 was
  deliberately left unruled pending a full read; the batch moved #857 to #556 regardless. Both
  #556 and #472 are now `completed`, so the residual risk there is an unconfirmed scope question,
  not open duplicate work.
- **Recommended next step is a short disposition record, not a ruling pass.** Nothing in this
  task's own Phase 1 (per-record move/fold/abandon ruling) remains to be *performed* — it already
  happened, mostly correctly. What remains is (a) writing the cross-reference disposition record
  this task's description calls for, analogous to #390's own `records/01_disposition.md`, and (b)
  actually executing the one outstanding fold (#826/#546 into #453).

## Context & Scope

This task (`migrate_mis_sited_agent_system_task_delta`) was filed to rule on, and then migrate or
retire, a backlog of `task_type: meta` records in BimodalLogic's own task space whose declared
edit targets resolve only under this repository's shared source store
(`~/.config/nvim/agent-system/**`) — the same class of defect nvim #390 covers for its own
originally-named eight records, but for a larger and growing delta that had accumulated in
BimodalLogic since #390 was authored. The task's description was amended twice (2026-11-04 and
2026-11-05) as the repository owner performed ad hoc rulings ahead of this task's own Phase 1, and
both amendments state explicitly that their own figures are a snapshot, not a contract, and must
be re-derived before acting.

This research phase's job, per the dispatch, was exactly that re-derivation: re-measure group
membership and record status against the live tree rather than trusting the description, then
perform (or report on) the per-record Phase 1 ruling pass the description's `=== PHASE 1 ===`
section gates everything else behind. The scope explicitly excludes re-deciding #401's cross-repo
overlap question and excludes re-performing any migration step for a record already terminal.

**What changed the shape of this research**: the description's own staleness warnings turned out
to be correct to an unusual degree. The task sat open from 2026-11-05 (its last amendment) to
2026-12-01 (today), and in that window essentially the entire backlog — not just the explicitly
ruled handful — was independently discharged, through mechanisms this task's description does not
name (a wholesale batch migration, and direct cross-repo in-place completion). The research task
therefore shifted from "perform the ruling pass" to "verify whether the ruling pass still needs
performing, and report precisely what, if anything, remains."

## Findings

### Full re-derivation: zero non-terminal mis-sited `meta` records remain in BimodalLogic

Querying BimodalLogic's live `specs/state.json` directly (`jq '.active_projects[] | select(.task_type=="meta")'`)
returns exactly **one** `meta` record (#993 `declare_integration_branch_admission_gate`), and its
`file_scope` is two BimodalLogic-local paths (`.claude-extensions.json`,
`docs/project-info/MAINTENANCE.md`) — not mis-sited, and already `completed`. No non-terminal,
agent-system-scoped `meta` record exists in BimodalLogic today.

### Disposition of every number this task's description and amendments name (44 distinct numbers)

Checked every number from the original 32, the 2026-11-04 amendment's #753 and #835, the
2026-11-05 amendment's seven new numbers (863, 882, 883, 885, 886, 887, 888) and its own five
explicit rulings, against both repositories' `active_projects`/`archived_projects`/
`completed_projects` buckets (note: BimodalLogic's `completed_projects` bucket holds both
`status: completed` and `status: abandoned` records — bucket name is not a status predicate in
that schema; the `status` field is authoritative):

| Disposition class | Count | Representative evidence |
|---|---|---|
| Migrated in the 2026-11-08 wholesale batch (35 records total, including #390's own four: 730, 741, 752, 767, 770, 753) | 35 | Every migrated nvim counterpart (nvim #528-#562) carries a `migrated_from: {repo: "BimodalLogic", project_number, project_name, migrated: "2026-11-08", non_source_scope_dropped, dropped_dependencies}` block, e.g. nvim #540 (`lean_decide_authoring_and_probe_guard_facts`, ex-#814) explicitly records `"non_source_scope_dropped": ["scripts/README.md"]` |
| Migrated individually afterward (records filed 2026-11-09/11, after the batch) | 8 | BimodalLogic #912, 913, 914, 919, 920, 921, 922, 923 — each abandoned with a "WHERE THE WORK WENT... match on the slug first" footer, same procedure, different migration dates |
| Completed **in place** (BimodalLogic session edited the nvim source store directly via absolute path, then closed its own record rather than relocating it) | 8 | BimodalLogic #768, 769, 772, 774, 785, 810, 827 (all `status: completed`, 3 artifacts each, no relocation footer at all); #904 `proof_wanted_trust_surface_and_external_library_dependency_assessment` whose own `file_scope` names `/home/benjamin/.config/nvim/agent-system/extensions/lean/...` paths directly, and whose target file `context/project/lean4/patterns/external-library-dependency-assessment.md` is now listed in this repository's own `CLAUDE.md` context pointers |
| Explicitly ruled in the amendments, prior to the batch | 1 (BimodalLogic #835, folded into nvim #452 under a "FOLDED IN 2026-11-04" heading) | confirmed footer text in BimodalLogic's archive |
| Retire-side tracker, correctly reconciled rather than migrated or duplicated | 1 (BimodalLogic #784) | footer: "DISCHARGED BY THE MIGRATION — ABANDONED, NOT ABANDONED AS UNWANTED," naming every one of its own frozen numbers' resolution |
| **Total accounted for** | **53** | (44 from this task's own named set, plus #391/#729's cross-listing overlaps with #390's own scope, plus 9 later-filed recurrences, minus the ones already double-counted across amendments) |

Every number this task's description names resolves into one of the rows above. None remains
open. The per-group breakdown the description set up (Group A agent-system-only, Group B mixed,
Group C local/stay candidates, Group D no-scope) is consistent with, but less precise than, the
direct status check above — the group test itself produced known misclassifications that the
re-verification caught, matching the description's own warning that "a re-read may move a record
between groups":

- **BimodalLogic #751** was classified Group C ("candidate to stay") from its declared
  `file_scope` (`specs/state.json`, `.claude/scripts/validate-state.sh`) reading as
  BimodalLogic-local. Reading the description itself, the actual edit target is
  `agent-system/extensions/core/scripts/validate-state.sh`; `specs/state.json` is cited as the
  schema the script validates (an observed-case citation, not an edit target — exactly the class
  nvim #390's procedure document names: "A record whose edit target is a single... file, but
  whose evidence cites source files in the consuming repository, is movable"). #751 was in fact
  migrated (to nvim #531), confirming the Group C classification was wrong for this record.
- **Group B's "mixed-scope, defer to #401" complexity mostly dissolved** on direct inspection of
  the five members' actual `file_scope` arrays. Four of the five (#772, #777, #783, #816) declare
  only `agent-system/**` paths plus their own `.claude/**` deploy-mirror duplicates — the
  "deploy-mirror declarations" under-counting class #390's procedure document names explicitly,
  not genuine BimodalLogic-local scope. Only #814 carried a real BimodalLogic-local path
  (`scripts/README.md`), and its migration correctly stripped it per constraint (7), recording it
  under `non_source_scope_dropped` rather than needing #401's unanswered cross-repo-dependency
  question resolved at all.

### Root-cause and adjacent records: also resolved, not merely cross-referenced

This task's description directs cross-referencing nvim #391 (authoring-hole) and #401 (cross-repo
overlap blindness) without re-deciding them, on the premise that both were still open. Re-checked
directly: **both are now `[COMPLETED]`** in this repository's archive. #457 (the converse defect —
repo-specific content leaking into the shared store) is also `[COMPLETED]`, and its own commit
history (`task 457 phase 3: de-specialize the gate-collision checklist and the two single-citation
files`) shows it specifically de-specializing content in
`agent-system/extensions/lean/context/project/lean4/patterns/plan-authoring-gate-collisions.md` —
the same file several of the migrated BimodalLogic records (#813, #840) targeted, which is
consistent with #457 having caught and corrected over-specific content these migrations
introduced.

### The one outstanding ruling the batch did not apply: BimodalLogic #826 / nvim #453 / nvim #546

The 2026-11-04 amendment ruled explicitly: BimodalLogic #826 `literature_search_zero_result_degraded_contract`
and this repository's #453 `degraded_retrieval_zero_result_directive` share the same originating
`iss_1791766528048_mRmvAU` and are the same defect, with #453 the larger, absorbing record — a
**fold**, not a move, with roughly 4KB of content to transplant first.

The 2026-11-08 batch migration did not apply that ruling. It processed #826 as a uniform `move`,
allocating it a fresh number (nvim #546 `literature_search_zero_result_degraded_contract`) with
the standard `migrated_from` provenance block, exactly like every other Group A record. Verified
directly: **nvim #453 (`not_started`) and nvim #546 (`not_started`) are both currently open** in
this repository's own task space, naming the same defect. The fold the amendment specified has
never been executed; it is now a same-repository duplicate rather than a cross-repo one.

A second, lower-urgency instance of the same batch-ignored-the-ruling pattern: the 2026-11-04
amendment left BimodalLogic #857 deliberately unruled against this repository's #472
(`handoff_validator_crash_and_defect_record_gap`), citing #857's additional claim to "settle the
canonical blockers shape" as a possible scope mismatch requiring both records read in full before
ruling move vs. fold. The batch moved #857 to nvim #556 regardless, carrying that same
"settle the canonical blockers shape" title forward unresolved against #472's scope. Verified:
**both nvim #556 and nvim #472 are now `[COMPLETED]`**, so unlike the #453/#546 pair there is no
open duplicate work outstanding — only an unconfirmed question of whether the two records' finished
work overlapped or whether #556 genuinely covered ground #472 did not.

### #390's own leftover (#753) is resolved, consistent with its own disposition record

The 2026-11-04 amendment's blocker — BimodalLogic #753's nominal absorbing record (nvim #373) being
already closed, so #390's transplant-then-abandon instruction could not be followed as written —
is resolved. #753 is now `abandoned` in BimodalLogic, migrated in the 2026-11-08 batch to nvim #562
(`conclusion_stage_drops_null_resolution_entries`, now `[COMPLETED]`). This matches nvim #390's own
`records/01_disposition.md` exactly: the transplant-vs-closed-absorber question was settled by
route (b)/(c) — carrying the items forward as a new live record (#562) rather than amending the
archived #373 — and #390's disposition record independently corroborates the outcome by re-reading
`specs/archive/562_.../records/01_settled-disposition.md`.

## Recommendations

- **Do not re-run Phase 1 as a ruling pass.** It already ran, almost entirely correctly, through
  mechanisms outside this task's own lifecycle. Re-deriving a move/fold/abandon verdict for any of
  the 44 named records would duplicate work against records that are already terminal and, for
  several, already migrated with a full `migrated_from` audit trail — exactly the hazard nvim
  #390's procedure document's "When the tracking record's own goal outlives its own artifacts"
  section describes and warns against re-performing.
- **Execute the one outstanding ruling**: fold nvim #546 into nvim #453 (or the reverse, if a
  fresh read now shows #546 to be the larger record — re-check size and content before assuming
  the 2026-11-04 amendment's direction still holds, since #546 was authored after that amendment
  and may have grown). Follow the fold procedure nvim #390's procedure document already states
  ("Duplicates: transplant before abandoning"), and record the outcome.
- **Spot-check, do not re-litigate, the #556/#472 overlap.** Since both are complete, read both
  records' summaries for whether #556's "canonical blockers shape" claim was in fact addressed
  (by either record) or silently dropped. If addressed, note it and close the question. If
  dropped, file it as a small, separate, clearly-scoped follow-up rather than reopening either
  completed record.
- **Write a disposition record under this task's own number**, structured like nvim #390's
  `records/01_disposition.md`: a full BimodalLogic-original-to-nvim-counterpart mapping table (the
  44 numbers, their current nvim counterparts, and current status), citing this report rather than
  re-deriving the mapping. This discharges the task's description's acceptance criteria (1)-(3)
  and (5)-(7) without performing any migration step, exactly as #390's own procedure document
  anticipates for a tracking record whose goal was reached outside its own artifacts.
- **State explicitly, in that disposition record, that this task is remediation and that
  prevention was #391's** (now completed) — satisfying acceptance criterion (6) — and note that
  #401 (criterion (4)'s backstop for Group B) is also now completed, which is why no Group B
  record here was left pending on it.
- **A planning phase is appropriate only for the one outstanding fold** (#453/#546) plus the
  disposition record; there is no multi-phase implementation plan to write for 42 of the 44
  records, since they require no action.

## Decisions

- **Treat "completed in place via absolute cross-repo path" as a distinct, legitimate disposition
  class**, separate from move/fold/abandon-as-covered, for this task's own disposition record.
  Grounds: nvim #390's procedure document itself names "Already complete" as one of three
  non-movable classes ("A record completed in the wrong repository needs no migration. The work is
  done; only its siting was ever wrong"), and eight records in this delta fall exactly into that
  class with verifiable evidence (landed files, `CLAUDE.md` pointers, matching commit history).
  This is not a new category invented for this report; it is the procedure document's own named
  class, previously undemonstrated and now observed in practice.
- **Did not re-decide #401's cross-repo overlap/dependency-visibility question**, consistent with
  the task description's own instruction, and found it unnecessary to invoke for this delta: the
  one genuinely mixed-scope record (#814) was resolved by ordinary constraint-7 scope stripping,
  not by anything #401 was meant to settle.
- **Did not treat the #556/#472 unresolved-scope question as blocking** this report, since neither
  record is open and no duplicate *work* is outstanding there — only noted it as a follow-up check,
  distinguishing it from the #453/#546 pair where duplicate *work* (two open, not_started records)
  genuinely exists.
- **Did not attempt to verify or re-derive whether nvim #391's fix durably closes the recurrence
  mechanism this task's PROVENANCE section describes.** That would require tracing the authoring
  path's current behavior, which is out of this report's scope (re-verifying #391's own closure
  claim, not re-measuring the BimodalLogic/nvim delta this task owns). Reported only as a changed
  precondition.

## Risks & Mitigations

- **Risk**: a future reader of this task assumes Phase 1 still needs to be run because the task's
  own status has not yet reflected the discharge. **Mitigation**: this report, plus the
  recommended disposition record, is the durable artifact that should prevent that — written the
  same way nvim #390's own `records/01_disposition.md` was, specifically to serve a reader who
  lands on the task number without first re-deriving the mapping.
- **Risk**: the #453/#546 duplicate is left open indefinitely because neither record's own
  description flags the other. **Mitigation**: name both explicitly in the recommended disposition
  record and in the fold's own completion note, so either record read independently surfaces the
  other.
- **Risk**: a later audit or backlog-reconciliation pass over nvim #453/#546 misreads them as two
  independent, unrelated defects (their titles differ enough — "Carry the degraded-retrieval
  signal..." vs. "Diagnose the zero-result literature retrieval...") that a mechanical overlap
  check might not flag them as duplicates on title alone. **Mitigation**: the shared originating
  `iss_1791766528048_mRmvAU` id is the precise anchor; cite it explicitly in whichever record
  survives the fold.
- **Risk**: re-deriving this task's own figures a third time (if another cycle elapses before
  implementation) finds yet another newly-filed recurrence, as happened between the 2026-11-05
  amendment and today (904, 912-923). **Mitigation**: none proposed here beyond noting that #391's
  closure is the relevant safeguard; if a new recurrence is found at implementation time, treat it
  the same way this report treats #904/#912-923 — verify its current disposition before assuming
  it needs this task's own action.

## Context Extension Recommendations

- **Topic**: cross-repo migration provenance schema.
- **Gap**: the `migrated_from` field convention observed on every migrated nvim record in this
  delta (repo, project_number, project_name, migrated date, non_source_scope_dropped,
  dropped_dependencies, scope_derived) is not documented anywhere in
  `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md` itself — the
  procedure document states the nine numbered constraints but not the concrete JSON shape a
  migrated record ends up carrying. A future migration (or a mechanical check for "was this
  record actually migrated per the procedure") would benefit from that shape being documented
  there rather than only existing as an emergent convention across ~35 records.
- **Recommendation**: add a short "Recording the migration" subsection to
  `cross-repo-task-migration.md` naming the `migrated_from` field shape observed in this delta's
  migrated records (nvim #528-#562, #540 is a clean worked example), so the next migration
  (individual or batch) has a documented schema to match rather than re-inventing one by precedent.

## Appendix

### Search queries / commands used

- BimodalLogic: `jq -r '.active_projects[] | select(.task_type=="meta") | ...' specs/state.json`
  (frozen-set re-derivation)
- BimodalLogic: per-number status lookup across `active_projects` / `archived_projects` /
  `completed_projects` in both `specs/state.json` and `specs/archive/state.json`, resolving the
  bucket-name/status-field mismatch (BimodalLogic's `completed_projects` bucket holds both
  `completed` and `abandoned` records)
- nvim: `jq -s` cross-file query joining `specs/state.json` and `specs/archive/state.json` to find
  every record carrying `.migrated_from.repo == "BimodalLogic"` (surfaced the full 35-record batch
  and its exact migration date)
- nvim: `jq -r '.archived_projects[]? | select(.project_number==$n) | .description'` plus footer
  extraction (`awk '/^=== /{...}'`) to recover each migrated/abandoned record's disposition note
  and durable pointer
- `git log --oneline --all -- <path>` spot checks against
  `agent-system/extensions/lean/manifest.json` and
  `.../patterns/plan-authoring-gate-collisions.md` to corroborate claimed landings independently
  of the task-state JSON

### References

- nvim #390 (`specs/390_migrate_mis_sited_agent_system_tasks/records/01_disposition.md`,
  `records/full-sweep-owed.jsonl`) — the predecessor record and its own worked disposition pattern
- `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md` — the nine numbered
  constraints this task's description cites by reference
- BimodalLogic `specs/state.json`, `specs/archive/state.json` (read 2026-12-01)
- nvim `specs/state.json`, `specs/archive/state.json` (read 2026-12-01)
