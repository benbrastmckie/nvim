# Research Report: Task #896

**Task**: 896 - Admission reads what a dispatch will write: a subtractive `file_scope`
correction (Part 1 only — Part 2, task 897, was archived with no artifacts before this
research round and is out of scope for this report)
**Started**: 2026-12-24
**Completed**: 2026-12-24
**Effort**: medium
**Dependencies**: Task 798, Task 877
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/update-task-status.sh`,
  `agent-system/extensions/core/scripts/state-write.sh`,
  `agent-system/extensions/core/scripts/validate-state.sh`,
  `agent-system/extensions/core/scripts/lib/file-scope-overlap.sh`,
  `agent-system/extensions/core/scripts/lib/containment-predicate-lib.sh`,
  `agent-system/extensions/core/scripts/lib/territory-contention-lib.sh`,
  `agent-system/extensions/core/scripts/git-commit-scoped.sh`,
  `agent-system/extensions/core/scripts/git-commit-phase.sh`,
  `agent-system/extensions/core/scripts/orchestrate-batch-admit.sh`,
  `agent-system/extensions/core/scripts/tests/test-update-task-status.sh`,
  `agent-system/extensions/core/scripts/tests/test-validate-state.sh`
- Design record: `specs/archive/747_port_pipeline_and_translation_extension_design/`
- Context docs: `context/reference/state-management-schema.md`,
  `context/schemas/state-schema.json`, `context/patterns/file-footprint-overlap.md`
**Artifacts**:
- `specs/896_reviewed_subtractive_file_scope_correction/reports/01_reviewed-subtractive-file-scope-correction.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- `file_scope` is deliberately additive-only today: the only existing write path
  (`update-task-status.sh --file-scope-add=<json-array>`) is a pure union-merge
  (`.file_scope // [] + $add | unique`) with no subtractive counterpart anywhere in the
  codebase. A wrong entry (e.g. a guessed-too-early module directory) can be diluted by adding
  the right path beside it, but never removed — every consumer that reads `.file_scope`
  (overlap/collision detection, commit containment, staging derivation) keeps honouring the
  stale entry indefinitely.
- All identified consumers read `.file_scope` as a flat array of strings and apply no secondary
  lookup against any other field. This means a genuine removal — shrinking `.file_scope` itself
  — is automatically honoured by every consumer with **zero code changes** to the consumers
  themselves. The entire remediation surface is concentrated in `update-task-status.sh` (the one
  writer) plus the schema/validator pair that enumerates known entry fields.
- The codebase already has a directly analogous "recorded, attributable override" precedent:
  `state-write.sh --audit-override REASON`, which satisfies the audit-evidence gate without a
  matching verdict by recording the human-authored reason verbatim into a new, permanent
  `audit_override` field on the entry — never a silent bypass. The same shape (a paired,
  mandatory reason flag; a dedicated, append-only, visible record field; never touched by any
  consumer's overlap/collision logic) is recommended for the file_scope removal.
- Task 897 (the phase-aware collision correction, Part 2 of the task record this was originally
  filed under) is archived with empty `reports/`, `plans/`, and `summaries/` directories — no
  work was ever done on it. It is out of scope for task 896 and this report does not research it
  further; the `DONE WHEN` criteria that still mention it in the task description are a carry-
  over from the combined original description, not a live obligation of this task.
- Recommended approach: a new `--file-scope-remove=<json-array>` flag on `update-task-status.sh`,
  paired with a **mandatory** `--file-scope-remove-reason=<string>` flag (mirroring the existing
  `preflight:hold` / `--hold-reason` mandatory-pairing precedent), restricted to the same
  operation/target_status combinations `--file-scope-add` already permits, writing a real
  `(.file_scope) |= (. - $remove)` set-subtraction plus an append-only audit record
  (`file_scope_removed`) on the entry — never deleting the audit trail, only the live scope.

## Context & Scope

Researched: the union-merge call site(s) for `file_scope` in
`agent-system/extensions/core/scripts/update-task-status.sh` and every downstream consumer of
`.active_projects[].file_scope` in `specs/state.json`, to determine (a) why no subtractive path
exists today, (b) what would have to change to add a reviewed, recorded, attributable removal
without breaking the additive-only no-false-negative guarantee, and (c) which consumers would
need code changes versus which would transparently honour a real removal.

Not researched (out of scope for this dispatch): Part 2 of the original combined task record
(phase-aware batch collision admission, filed separately as task 897). Task 897's archived
directory (`specs/archive/897_phase_aware_batch_collision_admission/`) contains three empty
subdirectories (`plans/`, `reports/`, `summaries/`) — it was created alongside 896 by the design
record below but never dispatched or researched before being archived. The dispatch's own
`## Description` text explicitly marks it `(897, archived)`, consistent with this finding.

Design provenance: both 896 and 897 were machine-generated findings from a single closed design
record, `specs/archive/747_port_pipeline_and_translation_extension_design/`. Its summary
(`summaries/01_port-pipeline-translation-extension-summary.md`) records both as "core-only
findings" with `file_scope size: 1` for 896 and `2` for 897, each carrying no dependency edge
in either direction.

## Findings

### Codebase Patterns

**1. The one and only `file_scope` writer, and its one and only mutation shape.**
`update-task-status.sh` is the sole script that mutates `.active_projects[].file_scope` in
`specs/state.json` after task creation (creation-time `file_scope` is set by `state-write.sh`
callers directly, e.g. `/task`, `/meta`, `/spawn`). The flag is `--file-scope-add=<json-array>`,
and it appears in **three** distinct code locations inside `update-task-status.sh`, all applying
the identical jq fragment `(.file_scope // []) + $add | unique`:

- The dry-run preview (line ~1760-1762).
- The **status-no-op branch** (line ~1817-1849): used by `preflight <N> implement <session_id>
  --file-scope-add=[...]` to widen scope mid-dispatch *without* performing any status
  transition — the sanctioned remedy today for an implementer that needs to admit a path its
  plan did not name while the task stays `implementing`.
- The **real-status-transition branch** (line ~2021-2045): rides inside the same
  `state-write.sh` call that also writes `status`/`last_updated`/`session_id`, at
  `postflight {research,plan,implement}` or `preflight implement`.

A delta is computed once, pre-write (line ~1799-1815), by diffing the forwarded array against
the task's *current* `file_scope` (`$add - $cur | unique`), purely to drive a non-blocking
stderr notice (`emit_file_scope_notice()`, line ~1724-1738) — "file_scope widened by N new
path(s)". This notice mechanism, and its sibling
`emit_preflight_implement_transition_notice()` (line ~1740-1750, fires when a
`preflight:implement --file-scope-add` call also happened to move status, e.g. from
`researched` to `implementing`), is purely observational: no stdout, no exit-code effect. A
removal flag would need an exactly parallel notice (see Recommendations).

**2. Validation gating precedent (`--file-scope-add`) directly usable as a template.**
`--file-scope-add` validation (line ~642-660) has three parts worth mirroring exactly:
  - Malformed value (not a JSON array of strings) is a hard validation error, never a silent
    no-op (`exit 1`, naming the bad value).
  - Restricted to `(operation=postflight && target_status in {research, plan, implement})` or
    `(operation=preflight && target_status=implement)` — the four lifecycle points where scope
    correction legitimately happens today.
  - `FILE_SCOPE_ADD_LEN` is pre-computed (line ~869-872) so an empty array or absent flag is a
    byte-for-byte no-op (not merely content-equal) — the merge clause is only spliced into
    `jq_filter` when the length is genuinely non-zero.

**3. The additive-only design's explicit rationale is already written down.**
`context/reference/state-management-schema.md`'s "File Scope Field" section states plainly:
"**Widening is additive and announced.** `file_scope` is widened additively at research and
plan postflight by `update-task-status.sh`'s `--file-scope-add` flag ... never a replacement,
never subtractive." The additive-only property is what guarantees **no false negatives**: since
nothing is ever removed, `orchestrate-batch-admit.sh`'s collision check and `task-lock.sh`'s
overlap check can never miss a real territory conflict by consulting a stale, too-narrow
`file_scope`. A true, unreviewed subtraction breaks that guarantee outright (a removed path that
was in fact still touched produces an undetected collision — strictly worse than today's
"wrong entry stays forever" cost, which is merely wasted deferrals, never a missed collision).
This is the exact tension the task description names and the reason the remedy must be
"reviewed... recorded, attributable and visible on the entry itself" rather than an unreviewed
`--file-scope-remove`.

**4. Directly analogous "recorded override" precedent already exists: `--audit-override`.**
`state-write.sh --audit-override REASON` (header comment line ~115-123) is the closest existing
analogue to what this task's "reviewed removal" asks for. Shape:
  - A human-authored `REASON` string, required to satisfy the gate it's paired with (the
    audit-evidence gate) in place of the normal automated verdict.
  - Recorded **verbatim** into a new, permanent field on the entry (`audit_override`) — "never a
    silent bypass: the reason is permanently visible on the entry itself."
  - `audit_verdict` and `audit_override` are documented as mutually exclusive on one entry
    (`context/schemas/state-schema.json` line ~700-754).
  - Both fields are enumerated in `validate-state.sh`'s `KNOWN_ENTRY_FIELDS` (line ~955-968) and
    `context/schemas/state-schema.json`'s `definitions.projectEntry.properties`, and
    `tests/test-validate-state.sh` runs a **drift test** (line ~2588-2634) asserting set
    equality between the two lists in both directions — any new entry field added to one without
    the other fails that suite.

This is the pattern to mirror for file_scope removal: a mandatory, verbatim-recorded reason,
written into a new field that is visible forever and separate from the live, consumer-facing
`file_scope` array itself.

**5. The nearest *mandatory-reason-pairing* precedent is `preflight:hold` / `--hold-reason`.**
`--hold-reason` (line ~759-771) is REQUIRED (not merely optional) whenever
`operation=preflight && target_status=hold`: an absent or empty `--hold-reason` on that specific
call is a hard validation error. This is the precedent to mirror for *requiring* a reason
whenever a removal is requested — not merely accepting an optional one.

**6. Every identified consumer reads `.file_scope` as a flat string array with no indirection —
a real removal needs zero consumer-side code changes.**

| Consumer | File | What it reads |
|---|---|---|
| Pairwise directory-prefix overlap (`task-lock.sh`'s per-comparison use) | `lib/file-scope-overlap.sh` (`scopes_overlap()`) | `.file_scope` entries as plain path strings |
| Single-pass batch admission overlap/collision | `orchestrate-batch-admit.sh` (splices `FILE_SCOPE_OVERLAP_JQ_DEFS`) | same jq defs, same string-array assumption |
| Cross-task territory/contention accounting for dispatch-time briefing | `lib/territory-contention-lib.sh` | `sib_scope_json=$(... | jq -c '.file_scope // null')`, `ct_scope_json=$(... | jq -c '.file_scope // []')` |
| Commit-time containment guard (drops out-of-scope pathspecs from a commit) | `git-commit-scoped.sh` (V10 guard, line ~644-677, 1023-1050) | re-reads `.file_scope` fresh from `specs/state.json` per invocation |
| Phase-commit containment self-check + staging derivation | `git-commit-phase.sh` (line ~88-397) | re-reads the task's declared `file_scope` fresh from `specs/state.json`, never cached across phases |
| Glob-shaped-entry advisory warnings | `validate-state.sh` Check 11, `orchestrate-predispatch-review.sh` Class G | `.file_scope` entries, unrelated to removal (these warn on glob syntax, not on staleness) |

None of these consumers hold any separate "is this entry still valid" state — they all take
`.file_scope` at face value, fresh, on every read. Consequently, if the write-time mechanism
genuinely shrinks `.file_scope` (set-subtraction, not a sentinel/tombstone object replacing a
string entry), **every one of these consumers automatically and correctly stops honouring the
removed path**, with no change required to any of them. This directly satisfies the task's
`DONE WHEN` clause "no consumer honours the removed entry" — because there would be nothing
removal-specific for a consumer to newly not-honour; the array itself is simply smaller.

The one thing a real string-level removal must NOT do is replace a `file_scope` string entry
with a structured object (e.g. `{path, removed: true}`) in place — every consumer above
(`file-scope-overlap.sh`'s jq defs, `is_contained()` in `containment-predicate-lib.sh`, the
glob-detection `case` statements) assumes `file_scope[]` elements are plain strings, and a schema
mismatch there would be a correctness break across every one of them, not a containment
improvement.

**7. Schema/validator surface that must be touched together (drift-tested).**
Adding any new per-entry field (the recommended `file_scope_removed` audit-trail array) requires
touching, in lockstep:
  - `validate-state.sh`'s `KNOWN_ENTRY_FIELDS` array (line ~955-968).
  - `context/schemas/state-schema.json`'s `definitions.projectEntry.properties` (file_scope's own
    entry is at line ~491-497 for the type shape to mirror).
  - Nothing else — `tests/test-validate-state.sh`'s drift test (line ~2588-2634) mechanically
    enforces the other two stay in sync; it does not need separate updating, only passing.

**8. Existing test suite shape to mirror for the new flag's suite coverage.**
`tests/test-update-task-status.sh` Case 11 (line ~587-786) and Case 19 (line ~1323+) are the
existing `--file-scope-add` coverage, and show the full matrix a `--file-scope-remove` suite
addition would need to mirror: a real merge onto a null/absent array, a real merge onto an
existing array, idempotency of a repeated call, a no-flag no-op, a malformed-value hard error, a
preflight:implement status-no-op-branch pass, a postflight:plan pass, a postflight:implement pass
(including the `UPDATE_TASK_STATUS_LEAD_CALL=1` gate), and an explicit rejection on a
disqualified operation/target_status pair (`postflight:partial` in the existing suite). A removal
suite additionally needs: the mandatory-reason-pairing rejection (removal flag present, reason
flag absent or empty → hard error, mirroring `preflight:hold`'s `--hold-reason` requirement), and
a case asserting the audit-trail field (`file_scope_removed`) is populated and visible after a
removal while the live `file_scope` array has genuinely shrunk.

### Generated/Derived Companion Surfaces

None identified. `file_scope` lives only in `specs/state.json`; `specs/TODO.md` does not render
it (`context/reference/state-management-schema.md`'s "File Scope Field" table: "state.json-only:
no TODO.md rendering"). No generator mirrors or derives a surface from this field.

## Decisions

- Scope this report to task 896 (Part 1) only. Task 897 (Part 2, phase-aware collision) is
  archived with no artifacts and is explicitly marked `(897, archived)` in this task's own
  `## Description`; it is treated as out of this dispatch's research scope rather than
  re-opened or re-researched here.
- Treat a real string-level set-subtraction on `.file_scope` itself (not a tombstone/sentinel
  object replacing an entry) as the only design compatible with every existing consumer's
  "array of plain strings" assumption, confirmed across all six consumer call sites enumerated
  in Finding 6.
- Treat `state-write.sh --audit-override REASON` as the governing precedent for "reviewed,
  recorded, attributable" removal shape (mandatory reason, verbatim-recorded into a dedicated,
  permanent field, never touched by the consuming logic) rather than inventing a new pattern.

## Recommendations

1. Add `--file-scope-remove=<json-array>` to `update-task-status.sh`, validated identically to
   `--file-scope-add` (JSON array of strings; same operation/target_status restriction:
   `postflight {research, plan, implement}` or `preflight implement`) — this reuses the exact
   lifecycle points where a wrong entry is realistically discovered and corrected (a planner or
   implementer re-reading the task after more research, or a mid-dispatch implementer correcting
   its own plan's declared scope).
2. Pair it with a **mandatory** `--file-scope-remove-reason=<string>` flag: when
   `--file-scope-remove` is non-empty, an absent or empty `--file-scope-remove-reason` is a hard
   validation error (`exit 1`), mirroring `preflight:hold`'s `--hold-reason` requirement exactly.
   This is what makes the removal "reviewed" rather than an unreviewed bare subtraction, per the
   task's own constraint.
3. Write two things in the same `state-write.sh` call (never two writes): (a) a real
   set-subtraction, `(.file_scope) |= ((. // []) - $remove)`, so every existing consumer
   transparently stops honouring the removed path(s); and (b) an append-only audit record,
   e.g. `file_scope_removed: [{path, reason, session_id, dispatch_seq, removed_at}, ...]`, one
   entry per removed path, so the removal is "recorded, attributable and visible on the entry
   itself" permanently — mirroring `audit_override`'s "never a silent bypass" property. Never
   let a later removal or add overwrite or prune this audit array; it is append-only like
   `artifacts`/`memory_candidates`.
4. Mirror the full set of touch points `--file-scope-add` already has, so the new flag is
   symmetric rather than a partial clone: dry-run preview line, the status-no-op branch (for
   `preflight:implement`), the real-status-transition branch, a parallel
   `emit_file_scope_removal_notice()` (stderr-only, same no-stdout/no-exit-code-effect contract),
   usage/help text, and the `--external-prereq-set`/`--external-prereq-clear` mutual-exclusion
   guard at line ~860 (add `-n "$FILE_SCOPE_REMOVE"` to that condition).
5. Add `file_scope_removed` to both `validate-state.sh`'s `KNOWN_ENTRY_FIELDS` and
   `context/schemas/state-schema.json`'s `definitions.projectEntry.properties` in the same
   change, as an array of objects (not an array of strings, unlike `file_scope` itself) —
   `tests/test-validate-state.sh`'s drift test will fail loudly if only one side is updated,
   which is the intended fail-safe.
6. Decline a "remove and re-add in the same call" combined flag shape: keep
   `--file-scope-remove` mutually exclusive with `--file-scope-add` on one invocation (exactly
   like the existing mutually-exclusive `jq_filter`-reassignment branches for
   `RESEARCH_QUESTIONS`/`HOLD_SET`/`BLOCKED_CAUSE_SET`), rather than trying to define an
   ordering between a simultaneous add and remove of possibly-overlapping paths on the same
   call. A caller needing both issues two separate calls.
7. Document the new flag in `context/reference/state-management-schema.md`'s "File Scope Field"
   section immediately after the existing "Widening is additive and announced" paragraph, naming
   the mandatory-reason requirement and the `file_scope_removed` record explicitly, so the
   section continues to state the field's complete current write-time contract in one place.
8. Add a `tests/test-update-task-status.sh` case block mirroring Case 11's structure (real
   removal, idempotent repeat, malformed value, missing-reason hard error, disqualified
   operation/target_status rejection, audit-trail-field-populated assertion) — see Finding 8 for
   the full enumerated matrix a plan should turn into concrete sub-steps.

## Risks & Mitigations

- **Risk**: a removal masks a genuine, still-real overlap, reintroducing the false-negative
  class the additive-only design exists to prevent.
  **Mitigation**: the mandatory reason requirement plus the permanent `file_scope_removed` audit
  trail make every removal attributable and reviewable after the fact (anyone can `jq` the
  entry and see exactly what was removed, by whom/when, and why) — this is a detection-after-
  the-fact safeguard, not a prevention one, matching the `audit_override` precedent's own
  posture (it also doesn't prevent a wrong override, only makes it visible). A stronger
  prevention mechanism (e.g. refusing a removal of a path currently flagged as overlapping a
  live sibling's file_scope) was considered but is NOT recommended for this change: it would
  require `update-task-status.sh` to re-run the same overlap computation
  `orchestrate-batch-admit.sh`/`task-lock.sh` already own, duplicating logic across two
  call sites for a check that only matters at the narrow moment a sibling is concurrently
  dispatched — out of proportion to the task's stated scope ("Research first: the union-merge
  call sites and their consumers").
- **Risk**: adding a new per-entry field without updating both `validate-state.sh` and
  `state-schema.json` creates permanent, silent `Unknown per-entry field` warnings.
  **Mitigation**: the existing drift test (`tests/test-validate-state.sh`, Finding 7) fails loud
  and mechanically if only one side changes — no new enforcement is needed, only correct use of
  the existing one.
- **Risk**: a schema shape mismatch (replacing a `file_scope` string entry with a structured
  object in place, rather than truly removing it and recording removal in a separate field)
  would silently break every consumer enumerated in Finding 6, since all of them assume
  `file_scope[]` elements are plain strings.
  **Mitigation**: Recommendation 3 above is explicit that the live `file_scope` array stays a
  flat string array at all times; only the separate `file_scope_removed` field carries
  structured objects.

## Context Extension Recommendations

- **Topic**: `file_scope` write-time contract completeness.
- **Gap**: `context/reference/state-management-schema.md`'s "File Scope Field" section
  documents the additive widening mechanism in detail but (at research time) has no subtractive
  counterpart to document, since none exists yet.
- **Recommendation**: once the removal mechanism from the Recommendations section above lands,
  extend that same section (rather than creating a new one) with a "Removal is subtractive,
  reviewed, and recorded" paragraph immediately following "Widening is additive and announced",
  naming the `--file-scope-remove`/`--file-scope-remove-reason` pairing and the
  `file_scope_removed` field, so the field's complete write-time contract (both directions)
  continues to live in one place.

## Appendix

### Search queries / commands used

- `grep -n "file_scope" agent-system/extensions/core/scripts/update-task-status.sh`
- `grep -rln "file_scope" agent-system/extensions/core/scripts/*.sh agent-system/extensions/core/scripts/lib/*.sh`
- `grep -rln "additive-only" agent-system/extensions/core/context/ agent-system/extensions/core/scripts/*.sh`
- `grep -rln "port_pipeline_and_translation_extension_design" specs/ .claude/ agent-system/`
- `grep -n "audit gate\|audit_verdict\|recorded override\|removed_by\|removal_reason" agent-system/extensions/core/`
- `jq -r '.active_projects[] | select(.number==896 or .number==897)' specs/state.json`
- Direct reads of `update-task-status.sh` (header comment, argument parsing, validation blocks,
  status-no-op branch, real-write branch), `state-write.sh` (header comment for
  `--audit-verdict`/`--audit-override`), `validate-state.sh` (`KNOWN_ENTRY_FIELDS`,
  Check 11), `context/reference/state-management-schema.md` ("File Scope Field" section),
  `context/schemas/state-schema.json` (`file_scope`/`audit_verdict`/`audit_override` entries),
  `tests/test-update-task-status.sh` (Case 11, Case 19), `tests/test-validate-state.sh`
  (drift test).

### References

- `agent-system/extensions/core/scripts/update-task-status.sh`
- `agent-system/extensions/core/scripts/state-write.sh`
- `agent-system/extensions/core/scripts/validate-state.sh`
- `agent-system/extensions/core/scripts/lib/file-scope-overlap.sh`
- `agent-system/extensions/core/scripts/lib/containment-predicate-lib.sh`
- `agent-system/extensions/core/scripts/lib/territory-contention-lib.sh`
- `agent-system/extensions/core/scripts/git-commit-scoped.sh`
- `agent-system/extensions/core/scripts/git-commit-phase.sh`
- `agent-system/extensions/core/scripts/orchestrate-batch-admit.sh`
- `agent-system/extensions/core/scripts/tests/test-update-task-status.sh`
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh`
- `agent-system/extensions/core/context/reference/state-management-schema.md`
- `agent-system/extensions/core/context/schemas/state-schema.json`
- `specs/archive/747_port_pipeline_and_translation_extension_design/summaries/01_port-pipeline-translation-extension-summary.md`
- `specs/archive/897_phase_aware_batch_collision_admission/` (confirmed empty, archived, out of
  scope)
