# Research Report: Task #816

**Task**: 816 - Return metadata should carry state-claim freshness
**Started**: 2026-12-14T02:44:35Z
**Completed**: 2026-12-14T03:10:00Z
**Effort**: research (single dispatch)
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/context/formats/return-metadata-file.md`
- Codebase: `agent-system/extensions/core/context/contracts/dispatch-freshness-precheck.md`
- Codebase: `agent-system/extensions/core/context/patterns/dispatch-report-not-termination.md`
- Codebase: `agent-system/extensions/core/context/patterns/system-defect-discrimination.md`
- Codebase: `agent-system/extensions/core/context/contracts/orchestrator-discipline.md`
- Codebase: `agent-system/extensions/core/context/contracts/research-route-rubric.md`
- Codebase: `agent-system/extensions/core/scripts/skill-base.sh` (`skill_read_metadata`)
- Codebase: `agent-system/extensions/core/scripts/orchestrate-recover-outcome.sh`
- Codebase: `agent-system/extensions/core/scripts/system-defect-record.sh`
- Codebase: `agent-system/extensions/core/merge-sources/claudemd.md`
**Artifacts**: this report
**Standards**: report-format.md, return-metadata-file.md, system-defect-discrimination.md
**Landing Target**: document-or-manual-section — `agent-system/extensions/core/context/formats/return-metadata-file.md` (new optional field spec) and `agent-system/extensions/core/merge-sources/claudemd.md` (lead-side rule), both edited at the source store and redeployed via `deploy-headless.sh`.

## Executive Summary

- No existing mechanism lets a dispatched agent's return carry the freshness of a claim it made
  about `specs/state.json`. The closest analog, `orchestrate-check-dispatch-fresh.sh`'s
  `FRESH`/`SUPERSEDED`/`INDETERMINATE` verdict, solves a different problem (dispatch-identity
  supersession at consumption time), not content-claim staleness.
- The codebase already has every mechanical piece this task needs, just not wired together for
  this purpose: a portable epoch-mtime idiom (`stat -c %Y ... || stat -f %m ... || echo 0`),
  already used twice in `orchestrate-recover-outcome.sh`; a loud-warning-plus-recorded-defect
  pattern (`ARTIFACTS_SHAPE_MISMATCH` in `skill_read_metadata`) that is non-blocking by design;
  and an explicitly extensible defect-class registry (`system-defect-discrimination.md`'s
  Signal A list) built exactly for adding a new class like this one.
- Recommended design: a new optional top-level array field, `state_claim_reads`, each entry
  `{path, read_mtime, read_at, claim}`, populated only when an agent's own report makes an
  assertion about a shared mutable file's content. Cheap to fill (one `stat` call, already
  something agents do implicitly when they read the file).
- Recommended postflight wiring: extend `skill_read_metadata` in `scripts/skill-base.sh`
  (the one chokepoint every skill postflight already calls) with a comparison against the live
  mtime of `specs/state.json` specifically — the one shared file postflight has authoritative
  standing to compare against — emitting a loud stderr warning and a new
  `STATE_CLAIM_STALE` defect-class record on mismatch. Advisory only, never a refusal.
- Recommended lead-side rule placement: a short, plain-prose paragraph directly in
  `agent-system/extensions/core/merge-sources/claudemd.md` (feeding `.claude/CLAUDE.md`, loaded
  unconditionally every session — verified by the fact that this dispatch's own system context
  carried the full file), not a lazily-loaded `context/**` pointer alone. This is the one
  placement that mechanically satisfies the task's own "written where a lead will meet it"
  bar.

## Context & Scope

Task 816 documents a measured, repeated failure mode: a dispatched agent asserts something
about shared mutable state (most concretely `specs/state.json`, but the MEASURED section also
names a directory listing and an edit-history ordering claim) using a first-turn snapshot, and
nothing in the return-metadata contract lets a reader distinguish that stale assertion from a
fresh one. The task's own Scope section asks for three things:

1. A field in the return-metadata contract that lets an agent record the read (mtime or digest)
   a claim about shared mutable state rests on — cheap, not a new discipline.
2. A postflight-side comparison that marks a stale claim as stale (a warning, not a refusal).
3. A lead-side rule, independent of the field's existence, that a returning agent's assertion
   about `state.json` is unverified until re-read and must never be relayed to an operator as
   fact.

This report scopes the mechanical field and the postflight comparator to `specs/state.json`
specifically — the one shared-mutable-state file every skill's postflight already reads and has
standing to compare against. The directory-listing and edit-history-ordering instances in the
MEASURED section are real but structurally different claims (a count over a glob, and a
git/commit-order assertion) that no generic postflight consumer can mechanically re-check
without knowing, ahead of time, which directory or which two commits a given claim concerns.
Scoping the mechanical half to `state.json` and leaving the field's *shape* generic (any
`path`, not hardcoded to `state.json`) is a decision this report surfaces explicitly rather than
silently narrowing — see Recommendations and Risks & Mitigations below.

The repository's own `.claude/` tree is a disposable deploy artifact regenerated from the
`agent-system/extensions/core/` source store (per `rules/source-store-deploy-boundary.md`); every
edit this report recommends targets the source store, redeployed afterward via
`deploy-headless.sh` — consistent with the task description's own "SOURCE STORE IS THE EDIT
TARGET" instruction.

## Findings

### Codebase Patterns

**The closest existing analog solves a different problem.**
`context/contracts/dispatch-freshness-precheck.md` and `orchestrate-check-dispatch-fresh.sh`
already give a dispatch a three-valued freshness verdict (`FRESH`/`SUPERSEDED`/`INDETERMINATE`)
— but that verdict is about whether *this dispatch itself* is still the live one for its task
(compared against a `dispatch_seq` counter and the task's own terminal status), checked once at
dispatch *consumption* time. It has no notion of a claim made *about file content* partway
through a multi-turn dispatch going stale *while the dispatch is still running*. The two
problems share vocabulary ("freshness", "stale") but not mechanism; task 816's fix cannot reuse
this verdict script, only its naming convention and its three-valued discipline as a style
precedent.

**The portable mtime idiom is already established.** `orchestrate-recover-outcome.sh:239` and
`:250` both compute a file's epoch mtime with the identical portable one-liner:

```bash
stat -c %Y "$path" 2>/dev/null || stat -f %m "$path" 2>/dev/null || echo 0
```

This is the right primitive to reuse for both the agent-side read capture and the postflight-side
comparison — no new dependency, no digest/hash computation needed for a single shared file that
is always rewritten atomically through `state-write.sh`'s mutex-guarded path (every write changes
the mtime deterministically).

**The advisory-warning-plus-recorded-defect pattern already exists and is reusable verbatim.**
`skill_read_metadata` in `scripts/skill-base.sh` (around line 698-749) already does exactly the
shape task 816 asks for, for a *different* defect (`ARTIFACTS_SHAPE_MISMATCH`, a bare-string
`artifacts[]` element): it emits a loud `[skill-base] WARNING: ...` line to stderr naming the
file and the problem, then calls `system-defect-record.sh --defect-class ARTIFACTS_SHAPE_MISMATCH
--detecting-site ... --task ... --message ... --dispatched-agent ...` non-blockingly
(`|| echo "Note: ... failed (non-fatal)"`), and critically **never changes `SUBAGENT_STATUS` or
blocks postflight** — it normalizes in-memory and moves on. This is precisely "mark a stale claim
as stale, rather than passing it through... a warning is sufficient" from the task's own Scope
item 2. `skill_read_metadata` is the right call site: it is the one chokepoint every skill
postflight already calls to read `.return-meta.json`, regardless of task type or `/orchestrate`
vs. direct-skill invocation.

**The defect-class registry is explicitly designed to be extended for cases like this one.**
`context/patterns/system-defect-discrimination.md`'s "Signal A — schema violation instances"
table is described as "a closed, extensible list — extending it is a future task's explicit
decision, never silent." Adding `STATE_CLAIM_STALE` as a new Signal A row is exactly the
sanctioned extension path, not a workaround.

**`.return-meta.json`'s field conventions are consistent and well-precedented for an optional,
producer-owned field.** Several existing optional top-level fields —
`proposed_file_scope`, `claim_invalidations`, `user_decision`, `research_questions`, `next` —
all follow the same shape: optional, producer-owned, explicitly required to "survive any later
writer's read-modify-write update to this file untouched" per the "Multiple Sequential Writers"
section. `claim_invalidations` in particular is the closest sibling in spirit (it also pairs a
`claim` string with supporting evidence, `evidence_path`), though its purpose (recording a
machine-checked refutation of another task's claim) is unrelated to this task's purpose
(recording the freshness of one's own claim). The new field should follow this same convention:
optional, additive, producer-owned by whichever agent made the claim, never required.

**CLAUDE.md is the one surface guaranteed to be read, unconditionally, every session.** This
dispatch's own system context carried the full text of `.claude/CLAUDE.md` and
`/home/benjamin/.config/nvim/CLAUDE.md` before any task-specific instruction — direct,
first-hand confirmation (not an inference from documentation) that this file loads
unconditionally regardless of task type, dispatch kind, or whether the reader is an `/orchestrate`
loop, a team-lead-style multi-agent session, or a plain interactive session. `.claude/CLAUDE.md`
is itself generated (its own banner says so) from per-extension `merge-sources/claudemd.md`
fragments at deploy time — `agent-system/extensions/core/merge-sources/claudemd.md` is the core
extension's contribution, confirmed by grepping it for text that appears verbatim in the deployed
`.claude/CLAUDE.md` (e.g. the `no-task-references-in-deliverables.md` rules-reference line).
By contrast, every `context/**` file is lazily loaded on demand per
`context/patterns/context-discovery.md` — a lead that doesn't already know to look for a
state-claim-freshness contract will not stumble into it. The task's own DONE WHEN criterion
("the lead-side rule... is written where a lead will meet it") is best read as ruling out a
lazily-loaded-only placement for the rule's operative sentence.

### External Resources

None consulted. This is an internal agent-system design task with no external API, library, or
published-documentation dependency; the codebase's own conventions are the authoritative source.

### Generated/Derived Companion Surfaces

- `.claude/CLAUDE.md` is generated from `agent-system/extensions/core/merge-sources/claudemd.md`
  (plus every other loaded extension's own `merge-sources/claudemd.md`) by the deploy pipeline
  (`deploy-headless.sh` / the loader's `[Regenerate]` path). Any edit adding the lead-side rule
  sentence must land in the source-store merge-source file, then be redeployed — never hand-edited
  directly in `.claude/CLAUDE.md`, which the next regeneration silently wipes (confirmed by the
  file's own banner: "This file is generated automatically from loaded extensions. Do not edit
  directly.").
- `.claude/context/formats/return-metadata-file.md` is likewise a deployed mirror of
  `agent-system/extensions/core/context/formats/return-metadata-file.md`; the same edit-at-source,
  redeploy-after discipline applies.
- `specs/TODO.md` is generated from `specs/state.json` (`rules/state-management.md`). This
  task's anticipated edits touch neither `state.json`'s schema nor any task-entry field, so
  `TODO.md` regeneration is not forced by this work.
- No other generated surface was identified as forced stale by the anticipated edits (no
  lint-agent-contracts.sh template, no `index.json` entry, and no `.orchestrator-loop-guard` /
  `.orchestrator-handoff.json` schema field is implicated, since the new field is optional and
  carries no mandatory per-agent contract text the way `return-meta-artifacts-template.md`'s
  `artifacts` field does).

## Decisions

- Scope the mechanical field's *shape* generically (`path`, not hardcoded to `specs/state.json`),
  but scope the mechanical postflight *comparator* narrowly to `specs/state.json` only — the one
  shared file postflight already has standing and access to authoritatively re-check. A claim
  about any other path is recorded (field populated) but not mechanically verified; this is a
  deliberate, stated limitation, not an oversight (see Risks & Mitigations).
- Site the field as a top-level, optional, array field (`state_claim_reads`), following the
  existing `claim_invalidations`/`proposed_file_scope`/`user_decision` convention (optional,
  additive, producer-owned, survives later writers untouched) rather than nesting it under
  `metadata` or `partial_progress`.
- Site the postflight comparator inside `skill_read_metadata` in `scripts/skill-base.sh`,
  immediately alongside the existing `ARTIFACTS_SHAPE_MISMATCH` block, reusing its exact
  warning/record idiom, rather than inside `orchestrate-cycle-postflight.sh` — because
  `skill_read_metadata` is the one chokepoint reached by every skill's postflight, not only the
  `/orchestrate` loop's.
- Register a new Signal A defect class, `STATE_CLAIM_STALE`, in
  `system-defect-discrimination.md`'s extensible table, per that document's own stated extension
  path, rather than overloading an existing class.
- Site the lead-side rule's operative sentence directly in
  `agent-system/extensions/core/merge-sources/claudemd.md` (unconditionally-loaded surface), with
  the mechanism's full rationale kept in a `context/**` contract file that the CLAUDE.md sentence
  points to by name — matching this codebase's established "short imperative sentence in the
  always-loaded surface, full rationale in a pointed-to fragment" convention (e.g. how the
  no-task-references bullet and the dispatch-freshness-precheck paragraph are each placed).

## Recommendations

1. **Extend `context/formats/return-metadata-file.md`** with a new `### state_claim_reads
   (optional)` field specification, modeled on the `claim_invalidations` section's structure
   (Type/Include-if/table/Consumer/Producer-ownership subsections):
   - Shape: array of `{path: string, read_mtime: integer, read_at: string (ISO8601),
     claim: string}`.
   - `read_mtime`: epoch mtime of `path` at the moment of the read the `claim` rests on, captured
     via the existing portable idiom (`stat -c %Y "$path" 2>/dev/null || stat -f %m "$path"
     2>/dev/null || echo 0`).
   - `read_at`: human-readable companion timestamp; not load-bearing for the comparison.
   - `claim`: the one-sentence assertion this read is evidence for, so a downstream warning can
     quote it directly (mirrors `claim_invalidations.claim`'s role).
   - Include-if: the agent's own report or return text makes an assertion about the content of a
     shared mutable file. Absent otherwise — zero entries is a valid, unremarkable default, per
     the task's own NON-GOAL ("do not require agents to re-read state on every turn").
   - Producer-owned, additive, survives later writers' read-modify-write untouched, matching the
     "Multiple Sequential Writers" section's existing convention.
2. **Extend `scripts/skill-base.sh`'s `skill_read_metadata`** with a comparator block
   immediately after the existing `ARTIFACTS_SHAPE_MISMATCH` block: for each
   `state_claim_reads[]` entry whose `path` resolves to `specs/state.json`, stat the live file's
   current mtime with the same portable idiom and compare against the entry's `read_mtime`. On
   `current_mtime > read_mtime`, emit `[skill-base] WARNING: STATE_CLAIM_STALE in ${meta_file}:
   claim "..." rests on a specs/state.json read from <read_at>, but the file has changed since`
   to stderr, and call `system-defect-record.sh --defect-class STATE_CLAIM_STALE
   --detecting-site "scripts/skill-base.sh:skill_read_metadata" --task ... --message ...
   --dispatched-agent ...` non-blockingly. Never set `SUBAGENT_STATUS` to anything other than
   what the agent itself wrote, and never fail postflight on this check — advisory only, matching
   the task's own "a warning is sufficient; this is not a refusal case."
3. **Add `STATE_CLAIM_STALE` to `context/patterns/system-defect-discrimination.md`'s Signal A
   table** and to its "Detection-point registry" Class (a) ("loud but unactioned") list, citing
   `scripts/skill-base.sh` (`skill_read_metadata`) as the detecting site — following the explicit
   extension path that document already documents for itself.
4. **Add the lead-side rule's operative sentence to
   `agent-system/extensions/core/merge-sources/claudemd.md`**, placed near the existing "State
   Synchronization" section (which already points at `rules/state-management.md`), as a short
   paragraph: a returning agent's assertion about the content of `specs/state.json` is unverified
   until re-read, and must never be relayed to a user or operator as settled fact — a
   `state_claim_reads` entry, or an absence of one, is evidence of what the agent believed at read
   time, not a guarantee about current state; this holds whether or not the field above is
   populated. Point the sentence at a new, fuller contract file (see next item) rather than
   inlining the full rationale into CLAUDE.md itself.
5. **Create a new contract file**, `context/contracts/state-claim-freshness.md` (source:
   `agent-system/extensions/core/context/contracts/state-claim-freshness.md`), modeled stylistically
   on `dispatch-freshness-precheck.md`'s header convention (Audience/Purpose/Related), to hold: the
   field's full rationale, the postflight comparator's full contract, the `STATE_CLAIM_STALE`
   defect-class pointer, and the lead-side rule's full prose (the CLAUDE.md sentence from item 4
   is the pointer-in; this file is the pointed-to full statement) — consistent with this
   codebase's established "one canonical fragment, pointers everywhere else" convention
   (`dispatch-freshness-precheck.md`, `route-verdict.md`, `return-meta-artifacts-template.md` all
   follow this shape).
6. **Route verdict for this task's next phase**: `light_plan` — see `next` below. The change
   spans a small, enumerable set of files (one schema doc, one script function, one
   defect-registry table, one merge-source fragment, one new contract file, plus a redeploy) with
   no branching logic and a single natural order (schema spec first, then its consumer, then the
   redeploy), but is more than a single-file edit, so a short plan naming the edit sites and the
   redeploy/verification step adds value without needing dependency waves.

## Risks & Mitigations

- **Risk**: scoping the postflight comparator to `specs/state.json` only leaves the
  directory-listing and edit-history-ordering claim types named in the task's own MEASURED
  section mechanically unchecked. **Mitigation**: this is a stated, deliberate limitation (see
  Decisions), not a silent gap — the lead-side rule (Recommendation 4) is phrased to cover *any*
  shared-mutable-state assertion, not only `state.json`, so the cheap, no-machinery half of the
  fix still applies even where the mechanical half does not reach.
- **Risk**: an agent could populate `state_claim_reads` with a stale `read_mtime` recorded
  dishonestly (or simply forget to update it across a long multi-turn dispatch after re-reading
  the file again). **Mitigation**: the field is advisory, not a trust mechanism — the postflight
  warning is a hint for the lead to verify, not a cryptographic proof; this matches the task's own
  framing ("a stale claim is usually still informative about what the agent believed").
- **Risk**: adding a new Signal A defect class without updating the five recovered-path consumer
  sites `system-defect-discrimination.md`'s "dead-signal finding" section warns about (sites that
  read `evidence_reason` but gate only on `PHASES_ZERO_ON_SUCCESS`) could repeat that document's
  own previously-fixed dead-signal gap for the new class. **Mitigation**: `STATE_CLAIM_STALE` is
  intentionally Class (a) ("loud but unactioned") from day one, matching `OFF_SCHEMA_STATUS` and
  `HANDOFF_MISLOCATED`'s classification, not Class (b) ("computed but discarded") — no consumer
  needs to read `evidence_reason` for this class for it to do its job, since the job is a visible
  stderr warning plus a durable record, not a recovery-path input.

## Context Extension Recommendations

- **Topic**: state/content-claim freshness, as distinct from dispatch-identity freshness.
- **Gap**: `context/contracts/dispatch-freshness-precheck.md` is the only existing
  "freshness"-named contract, and its mechanism (a `dispatch_seq` counter comparison at dispatch
  consumption time) is unrelated to content-claim staleness mid-dispatch. A reader searching for
  "freshness" or "stale claim" today finds only the wrong contract.
- **Recommendation**: the new `context/contracts/state-claim-freshness.md` file proposed in
  Recommendation 5 above closes this gap directly; no separate context-extension task is needed
  beyond what the plan phase will already create.

## Appendix

- Search queries used: `grep -rln "dispatch-freshness-precheck\|orchestrate-check-dispatch-fresh"`,
  `grep -rln "unverified\|re-read\|reread\|stale claim\|freshness"`,
  `grep -rn "ARTIFACTS_SHAPE_MISMATCH"`, `grep -rn "stat -c %Y\|stat -f %m"`,
  `grep -rn "Signal A instances\|eighteen\|defect-class"`.
- Key files read in full or in relevant part: `return-metadata-file.md`,
  `dispatch-freshness-precheck.md`, `dispatch-report-not-termination.md`,
  `orchestrator-discipline.md`, `research-route-rubric.md`, `system-defect-discrimination.md`
  (partial), `scripts/skill-base.sh` (lines 670-760), `scripts/orchestrate-recover-outcome.sh`
  (mtime usage sites), `scripts/system-defect-record.sh` (usage header),
  `merge-sources/claudemd.md` (confirmed as `.claude/CLAUDE.md`'s source).
