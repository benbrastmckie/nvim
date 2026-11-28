# Research Report: Re-verify or timestamp a task's recorded starting position at dispatch composition

- **Task**: 592 - Re-verify or timestamp a task recorded starting position at dispatch composition
- **Started**: 2026-11-27T21:10:00Z
- **Completed**: 2026-11-27T21:45:00Z
- **Effort**: medium
- **Dependencies**: 520, 565, 599 (all `completed` — confirmed live in `specs/state.json`; no blocker)
- **Sources/Inputs**:
  - `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` (full read of the Prior
    Decisions and Premise Re-Validation blocks and their surrounding composition flow)
  - `agent-system/extensions/core/context/formats/report-format.md`'s `## Carried-Figure
    Discipline` section, in full, including "The premise a dispatch acts on" and "Internal
    consistency" subsections
  - `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` (Group 22
    fixture and assertions for the existing Premise Re-Validation block)
  - `agent-system/extensions/core/scripts/skill-base.sh` (`skill_validate_input`'s `TASK_DATA`
    export contract)
  - `agent-system/extensions/core/scripts/update-task-status.sh` (every `last_updated` write site)
  - `agent-system/extensions/core/skills/skill-reviser/SKILL.md` (Description Update postflight
    write)
  - `agent-system/extensions/core/scripts/task-landing-verify.sh`,
    `agent-system/extensions/core/scripts/dispatch-metrics.sh` (existing precedent for
    `created`-timestamp-to-epoch conversion)
  - `specs/state.json` (task 592's own live entry, including `audit_verdict` and dependency
    resolution)
  - this task's own `.dispatch/18.md`
- **Artifacts**:
  - this report
- **Standards**: report-format.md, subagent-return.md

## Executive Summary

- The two mechanisms the dispatch names as "plausible carriers" are both read in full. **Premise
  Re-Validation** (lexical extraction of the description's six Carried-Figure-Discipline
  trigger-shapes) fires only when a prior report/plan/summary already exists in *this task's own*
  directory — it is gated on round-count, not elapsed time, and therefore does no work on the
  common case this change request targets: a task description going stale against the live
  codebase purely because *other* tasks landed commits while this one sat un-dispatched.
- **Prior Decisions supersession** (`description_fingerprint`, a sha256 of the raw description) is
  a real, working precedent for comparing a stored snapshot against the live description — but it
  is scoped to `.decisions.json` entries, which most tasks never have, and it detects "has the
  description text itself changed", not "has the world the description describes moved".
- The composer already has, for free, exactly the input the change request's fallback ("failing
  that, visibly timestamp it") needs: `skill_validate_input` populates `TASK_DATA`, the full
  `state.json` project record, which carries `created` (set once, never touched again) and
  `last_updated` (bumped by **every** preflight/postflight call on **every** phase — confirmed by
  reading all five `last_updated` write sites in `update-task-status.sh`). `last_updated` is
  therefore not usable alone as "when was this description's content last substantively written";
  `created` is a clean, already-precedented signal (`task-landing-verify.sh` and
  `dispatch-metrics.sh` both already convert this exact field to epoch with the identical
  `date -u -d "$created" +%s 2>/dev/null || true` idiom).
- **Recommendation**: add a new, small, unconditional-when-the-input-exists block — co-located
  with the existing Premise Re-Validation block under the same report-format.md subsection — that
  states the description's recorded age (`dispatch_start_ts - created_epoch`) and flags it as not
  independently re-verified, using the EMITS-not-ADJUDICATES split already established for Prior
  Decisions and Premise Re-Validation. Degrade silently (byte-identical, no section) when
  `created` is absent or unparseable, matching the existing `task-landing-verify.sh` fail-soft
  idiom and — importantly — matching **zero of the 88 existing `run_sut` fixtures in the
  composer's own test suite**, none of which currently set `created`, so this design adds no
  section to any pre-existing test's rendered output and needs no retrofit of those 88 call sites.
- The ADDED CONSTRAINT recorded in this task's own description (no commit-SHA age carrier, because
  a squash landing orphans a work-branch-only SHA) is satisfied by construction: the recommended
  design uses only an ISO8601 timestamp already stored in `state.json`, never a SHA.

## Context & Scope

Scope: design the dispatch-composition-time mechanism itself (`orchestrate-build-dispatch.sh`),
its owning documentation subsection (`report-format.md`'s Carried-Figure Discipline / "The premise
a dispatch acts on"), and the composer's test-suite coverage for it
(`test-orchestrate-build-dispatch.sh`) — the three files the dispatch names as the edit target,
all under the source store (`agent-system/extensions/core`), never the deployed `.claude/` mirror.

Out of scope, by the dispatch's own instruction ("a third, independent mechanism is probably the
wrong answer" and the fixed edit-target list): touching `update-task-status.sh`, `state-write.sh`,
`reviser-agent.md`, or any other writer of `description`/`last_updated` to add a brand-new,
dedicated "description last substantively edited" field. This report evaluates that option below
(Findings, "Why not a new dedicated field") and recommends against it for this task, precisely
because it would require touching write paths outside the declared edit target.

Out of scope, by the change request's own "EMITS, never ADJUDICATES" framing and the "Internal
consistency" paragraph's prior rejection of a general semantic contradiction detector: actually
verifying that the recorded starting position is still *true* against live code. The composer
cannot read a paper's proof state, a Lean tree's frontier, or an arbitrary external repository's
HEAD; only the receiving research/plan agent can. This report therefore evaluates the fallback the
change request itself names — "failing that, visibly timestamps it and flags it as unverified" —
as the primary design target, not full re-verification.

Cross-repository evidence note: the two originating incidents (task 917 and 918 in the
`BimodalLogic` repository) are restated in this task's own description, migrated here per that
description's own MIGRATION NOTE. This report did not re-open `BimodalLogic`'s issue logs or
source tree (out of this repository's reach and out of this task's file scope); the specific
figures from that incident (the "38 wired probes" measurement, the `paramsOk_params`/`(K1)-(K4)`
claim, the "three vs. five landed schemas" claim, and the `cellLE_zero_const_of_kappa_eq`/
`ForwardSlackWitnessed` claim) are restated here exactly as carried from the dispatch's own
description text, not independently re-derived in this session:

> the dispatch file's hand-authored "VERIFIED STARTING POSITION" block carried a task-description
> snapshot that was roughly 38 wired probes out of date in both tasks [CARRIED-UNVERIFIED:
> this task's own `.dispatch/18.md` Description section, migrated from
> `/home/benjamin/Projects/BimodalLogic/specs/917_.../issues.jsonl` and
> `.../918_.../issues.jsonl`, neither resolvable from this repository]

## Findings

### Finding 1 — The literal "VERIFIED STARTING POSITION" block is not an existing convention in this repository

A repository-wide search (`grep -rn "VERIFIED STARTING POSITION"`, every `.md`/`.sh` file) finds
exactly one hit: this task's own description, echoed into `specs/TODO.md`. There is no existing
composer section, template, or format file that already emits a block by that name anywhere in
`agent-system/`. The incident is reported from a sibling repository's own (differently evolved)
dispatch-authoring convention; the fix site here is this repository's shared composer, which uses
a structurally different, already-built pair of mechanisms (Prior Decisions / Premise
Re-Validation) rather than a single hand-authored block.

### Finding 2 — Premise Re-Validation is gated on round-count, not on elapsed time

Read in full at `orchestrate-build-dispatch.sh:614-649` and rendered at `:1123-1144`. It:
- Extracts lines from the **current** description matching one of six lexical trigger shapes
  (numeric/unit measurement, "N of M" ratio, PASS/FAIL/exit-status, `gate{N}`, a hard
  always/never/cannot/is-required claim) via a single `grep -nE`.
- Emits the `## Premise Re-Validation` section **only when `${#prior_artifact_list[@]} -gt 0`** —
  i.e., only when this task's own `reports/`, `plans/`, or `summaries/` directory already holds at
  least one prior-round `.md` artifact (`:634-640`).
- The composer's own header comment states the cost rationale explicitly: "this obligation does
  no work on a task's first dispatch, because there is no prior artifact to compare against"
  (`report-format.md:220-223`, restated verbatim in the script's own comment at `:617-622`).

This gate is correct for its own purpose (there is genuinely nothing to compare the description
against before a first artifact exists), but it does not answer the change request's actual
trigger: in both cited incidents, the staleness is against *external* code state that moved while
this task sat un-dispatched or was re-dispatched for further rounds — a condition that exists on
every dispatch, including the very first one, and is completely orthogonal to whether this
particular task has accumulated a prior round's own artifact.

### Finding 3 — Prior Decisions' `description_fingerprint` mechanism is a real precedent, but answers a different question

Read in full at `:567-612` and `:1095-1122`. `description_fingerprint` is a `sha256sum` digest of
the raw `$description`, written once by `orchestrate-record-decision.sh` at the moment a decision
is recorded, and re-computed by the composer on every later dispatch to detect whether the
description text has since changed (`POTENTIALLY SUPERSEDED` marking). Two properties matter for
this task:
1. It is scoped to `.decisions.json` entries — most tasks (592 included, as of this research)
   carry no such file, so the mechanism emits nothing for them at all. It is not a general
   age-of-description signal; it is a targeted "has this ONE answer gone stale relative to a text
   change" check.
2. It detects "the description text changed since fingerprint X was recorded" — a content-identity
   question — not "how much time, or how many other tasks' landings, has elapsed since this text
   was last true". A description that has sat byte-for-byte unchanged for months still matches its
   own fingerprint forever; the fingerprint alone cannot surface that kind of staleness, which is
   exactly the 917/918 failure mode (the text did not change; the world around it did).

The task's own addendum ("ADDED CONSTRAINT... Prefer the timestamp or the existing
description_fingerprint") does not require literally reusing the fingerprint *comparison* logic;
read in context (ruling out a commit SHA specifically because of squash-landing orphaning) its
point is narrower: whichever carrier is chosen must be a durable, non-branch-scoped value, and a
timestamp or a content fingerprint are the two values already in this codebase that qualify. The
recommendation below uses the timestamp, for reasons given in Finding 5.

### Finding 4 — The composer already holds a usable age signal without any new write path

`skill_validate_input` (`skill-base.sh:383`, called at `orchestrate-build-dispatch.sh:266`) sets
`TASK_DATA` — the **full** `state.json` project record for this task, as an unexported plain shell
variable (kept unexported deliberately, per that function's own doc comment, because the full
record can exceed `ARG_MAX`). This JSON object already carries `created` (an ISO8601 string, set
once at task creation or migration, and never rewritten by any status-transition write path found
in this search) and `last_updated` (also ISO8601, but rewritten on **every single** preflight and
postflight call across **every** phase):

```
# update-task-status.sh — every jq_filter branch that mutates an active_projects[] entry
# includes `last_updated: $ts` unconditionally: the base filter (line 1264-1268), the
# --file-scope-add branch (1278-1282), the --research-questions branch (1291-1295), the
# preflight:hold branch (1303-1310), and the preflight:unhold branch (1318-1322).
```

`last_updated` is therefore not a reliable "when was this description's content last
substantively written" signal — it is bumped by a bare status transition that touches nothing in
the description text, including the preflight call that started *this very research dispatch* a
few minutes before this report was written (confirmed directly: task 592's own `last_updated` in
`specs/state.json` is `2026-11-27T21:09:27Z`, today, even though its description's last textual
addition — the "RE-MEASURED AND RULED" addendum — is undated in the JSON and the task's `created`
field has stayed at `2026-11-11T11:00:23Z` since creation).

`created`, by contrast, is a clean, already-precedented value for exactly this kind of
elapsed-time computation. Two existing scripts in this same codebase already convert it to an
epoch with the identical idiom:

```bash
# task-landing-verify.sh:193 and :201 (fail-soft: empty on missing/unparseable input)
created_epoch="$(date -u -d "$created" +%s 2>/dev/null || true)"
# dispatch-metrics.sh:255-256 (same idiom, paired first/last timestamps)
first_epoch=$(date -u -d "$first_ts" +%s 2>/dev/null || true)
```

`orchestrate-build-dispatch.sh` separately already receives `dispatch_start_ts` as a parsed
integer input (`--dispatch-start-ts`, documented at the script's own header and consumed at
`:670-672` for the `## Identity` section's `dispatch_start_ts:` line) — the exact "now" this
change request's age computation needs, with no new plumbing required.

### Finding 5 — Why not a new dedicated "description last edited" field

A more precise alternative was considered: have the composer itself maintain a small sidecar file
(analogous to `.decisions.json`/`.plan-revised.json`, both already task-directory sidecars some
other script reads or writes) recording `{fingerprint, first_seen_at}` the first time a given
description-text fingerprint is composed against, and updating it (resetting the clock) whenever
the fingerprint changes. This would be strictly more precise than `created` alone, because
`created` never advances past the migration/creation addendum's own text revisions (this very
task's description has been edited twice since creation — the "EDGE RE-POINTED" and "RE-MEASURED
AND RULED" addenda — and `created` reflects neither edit).

This report does not recommend it for this task, for two reasons stated as a judgment call rather
than a measured fact:
1. It is, in substance, a **third** mechanism — a new persistent file, a new fingerprint-cache
   read/write cycle, and new failure modes (a stale or corrupt sidecar) — which the dispatch's own
   instruction explicitly discourages ("a third, independent mechanism is probably the wrong
   answer").
2. `created` already answers the common case the two cited incidents actually describe: a task
   whose description was written once (near task creation) and then sat, substantively unedited,
   through several intervening cycles while other tasks' work landed underneath it. The overstated
   case (an addendum was in fact just added, so `created`-based age wrongly reads as stale) is a
   false-positive-toward-caution failure mode, not a false negative — the receiving agent is told
   to re-check something that, on inspection, turns out to be fine. That is a strictly safer
   failure direction than the one the incident describes (a stale claim silently trusted).

If a future task wants the sharper, addendum-aware signal, it is a natural, separable follow-on
built on top of the recommendation below (see Recommendations) rather than a reason to withhold
the simpler fix now.

### Finding 6 — Test-suite impact: the existing 88 fixtures set no `created` field at all

A full-corpus count inside `test-orchestrate-build-dispatch.sh` (2251 lines, 88 `run_sut` call
sites) finds **zero** occurrences of `"created"` in any fixture's `state.json` JSON, including the
Group 22 fixture that already exercises the adjacent Premise Re-Validation block
(`:1918-1934`). This has a direct design consequence: a new block that degrades to **no
emission at all** when `created` is absent or unparseable — mirroring `task-landing-verify.sh`'s
own `[ -n "$created" ] || ...` fail-soft posture — is **byte-identical for all 88 existing
fixtures**, exactly matching this script's established "byte-identical-when-absent" discipline for
every other optional section (`--compare`, `--gate`, Prior Decisions, Premise Re-Validation,
Batch Gate Deferral). Only a deliberately new test group, adding `created` to its own fixture,
would ever see the new section — none of the 88 existing assertions need to change.

## Decisions

- **Treat the dispatch's named edit-target list as closed for this task.** No change is proposed
  to `update-task-status.sh`, `state-write.sh`, `skill-reviser/SKILL.md`, or any other
  `description`/`last_updated` writer. This follows directly from the dispatch's own instruction
  ("a third, independent mechanism is probably the wrong answer") combined with Finding 5's
  judgment that `created` already suffices for the incident class described.
- **The age carrier is `created` (ISO8601, already in `TASK_DATA`), converted with the same
  `date -u -d "$created" +%s 2>/dev/null || true` idiom `task-landing-verify.sh` and
  `dispatch-metrics.sh` already use** — not a commit SHA (excluded by this task's own ADDED
  CONSTRAINT) and not `last_updated` (ruled out by Finding 4: it is bumped by every
  preflight/postflight call on every phase, so it measures "when was any status transition last
  recorded", not "when was this description's content last substantively true").
- **The new block degrades to no emission (not an "unknown" placeholder line) when `created` is
  absent or unparseable**, matching Finding 6's test-impact analysis and the script's own
  established precedent for every other conditional section.
- **This report does not resolve exact heading text, exact prose wording, or exact placement
  (adjacent to Premise Re-Validation vs. immediately after `## Description`)** — those are
  plan-authoring decisions properly made against `plan-format.md`'s own conventions, not research
  findings. The Recommendations section below states this report's preference and the reasoning
  behind it, without treating the wording as settled.

## Recommendations

1. **Add a new, small, co-located block next to the existing `## Premise Re-Validation` section**
   (both already live under the same report-format.md-owned subsection, "The premise a dispatch
   acts on") that states, unconditionally whenever `created` is present and parses: the
   description's recorded creation time, the elapsed interval to `dispatch_start_ts` (rendered as
   a human-readable duration, e.g. "16 days"), and an explicit "this interval has not been
   independently re-verified against live code/tree state — re-derive any claim about external
   state before acting on it" caveat, worded to match the EMITS-not-ADJUDICATES split already
   established for Prior Decisions (`description_fingerprint`) and Premise Re-Validation (lexical
   extraction): the composer states the age, it never judges whether that age means the
   description is actually stale.
2. **Degrade to no section at all when `created` is absent, empty, or fails `date -u -d`
   parsing** — matching `task-landing-verify.sh`'s own fail-soft idiom and preserving
   byte-identical output for all 88 of the composer test suite's existing fixtures (Finding 6).
3. **Document the convention in `report-format.md`'s `## Carried-Figure Discipline` section,
   "The premise a dispatch acts on" subsection** — add a short paragraph alongside the existing
   "Owner ruling — split by capability" paragraph, naming this as the fallback the change request
   itself specified ("failing that, visibly timestamp it and flag it as unverified") for the case
   where no prior-round artifact exists to drive the existing lexical Premise Re-Validation check.
   This keeps the "single place this contract is stated" discipline the section's own "Placement
   record" paragraph already commits to, rather than introducing a second, drifting copy of the
   rule in the script's header comment alone.
4. **Add a new test group to `test-orchestrate-build-dispatch.sh`** (the next sequential group
   number after the suite's current highest) covering, at minimum: (a) `created` present and
   parseable → section renders with the correct elapsed interval and the unverified caveat; (b)
   `created` absent → no section, byte-identical to today's output (reusing one of the existing
   88 fixtures unmodified is sufficient evidence for this case, since none of them currently set
   `created`); (c) `created` present but malformed (not a `date`-parseable string) → fail-soft,
   no section, no non-zero exit. This mirrors Group 22's own three-case structure (with/without
   trigger, with/without gating input) for the adjacent Premise Re-Validation block.
5. **Treat the sharper, addendum-aware "fingerprint+first-seen-at sidecar" design (Finding 5) as a
   deliberately deferred follow-on, not part of this task.** If a future incident shows `created`
   alone produces too many false-positive "stale" flags against descriptions that were in fact
   just edited, that is the trigger to revisit; it is not a reason to withhold the `created`-based
   fix now.

## Risks & Mitigations

- **Risk**: a receiving agent treats the new age line as itself a verdict ("old enough to ignore"
  or "young enough to trust") rather than a prompt to check. **Mitigation**: word the block's caveat
  explicitly in EMITS-not-ADJUDICATES terms, matching Premise Re-Validation's own existing
  "lexical extraction only — it does not judge whether any line below is still accurate" phrasing
  (`orchestrate-build-dispatch.sh:1135-1136`) rather than inventing new language.
- **Risk**: `created` being absent for a legacy or hand-migrated task (this very task's own
  MIGRATION NOTE shows cross-repository migration is a live pattern in this codebase) silently
  suppresses the new signal exactly where it might matter most. **Mitigation**: this is the
  correct degrade-soft behavior per Finding 6 and matches `task-landing-verify.sh`'s own precedent
  of falling back to a different signal (the oldest batch-admission record) only where that
  script's own purpose requires a hard answer; this task's purpose (an advisory nudge) does not
  require a hard fallback, so silent omission is acceptable and simpler.
- **Risk**: date arithmetic portability. `date -u -d` is GNU-coreutils syntax and is not portable
  to BSD/macOS `date -j`. **Mitigation**: this is not a new risk introduced by this
  recommendation — it is the exact idiom `task-landing-verify.sh` and `dispatch-metrics.sh` already
  ship with in this same codebase, so adopting it introduces no new platform-support regression
  beyond what already exists.
- **Risk**: the cross-repository incident evidence (Finding 1's citation) cannot be independently
  re-verified from this repository. **Mitigation**: already marked `CARRIED-UNVERIFIED` above
  (Context & Scope) rather than restated as confirmed; the recommendation does not depend on the
  exact "38 wired probes" figure being correct, only on the general staleness mechanism it
  illustrates, which this task's own addendum history (two appended addenda since creation)
  independently demonstrates is a real, recurring pattern in this repository too.

## Context Extension Recommendations

None. The relevant conventions (Carried-Figure Discipline, Prior Decisions supersession, the
`TASK_DATA`/`last_updated` write-path contract) are already documented in
`report-format.md`, `handoff-schema.md`, and `skill-base.sh`'s own header comment respectively;
this task's own Recommendation 3 extends the first of those rather than creating a new context
file.

## Appendix

- Search patterns used: `grep -rn "VERIFIED STARTING POSITION"` (repo-wide, `.md`/`.sh`); `grep -n
  "Premise re-validation\|description_fingerprint\|POTENTIALLY SUPERSEDED\|premise"
  orchestrate-build-dispatch.sh`; `grep -n "last_updated" update-task-status.sh state-write.sh`;
  `grep -c '"created"' test-orchestrate-build-dispatch.sh` (exhaustive literal count, confirmed
  zero); `grep -c "run_sut " test-orchestrate-build-dispatch.sh` (88, the full call-site count this
  report's Finding 6 claim is measured against).
- `specs/state.json` task 592 entry's `audit_verdict.verdicts_detail` confirms project 520
  (`emit_deploy_ordering_in_implement_dispatch_body`) is a recorded `superset-of-open` against the
  same two files this task edits, and is already `completed` — no live conflict.
