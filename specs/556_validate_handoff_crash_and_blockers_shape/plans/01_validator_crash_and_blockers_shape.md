# Implementation Plan: Task #556

- **Task**: 556 - Fix validate-handoff.sh crash-as-false-negative and settle the canonical blockers shape
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: None (task 472 depends on this task; no new edge needed)
- **Research Inputs**: specs/556_validate_handoff_crash_and_blockers_shape/reports/01_validator_crash_and_blockers_shape.md
- **Artifacts**: plans/01_validator_crash_and_blockers_shape.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: 9f96cb887

## Overview

The literal crash this task was created for is already gone: a prior commit type-guarded
`validate-handoff.sh`'s Check 7, and the fix chose to resolve the shape surprise by *accepting* a
bare-string blocker rather than by rejecting it cleanly. That left the real question — which
`blockers[]` element shape is canonical — unsettled, and left Check 7 unable to emit a `[FAIL]`
for any blocker-shape problem at all. This plan rules the object shape canonical, escalates
Check 7's shape verdict from advisory `[WARN]` to blocking `[FAIL]` at the already-documented
exit 1, removes the residual error-swallowing probes, adds the missing element-shape test
coverage red-then-green, and conforms the two prose authorities (the architecture doc and the two
in-territory writer instructions) to the ruling. `orchestrate-cycle-postflight.sh` and
`system-defect-record.sh` stay untaken, as the task description's territory section requires.

### Premise Re-Validation (Carried-Figure Discipline)

Every figure the dispatch's `## Description` asserts was re-measured live at commit `9f96cb887`
before this plan was written. Results, stated explicitly including where they only confirm:

| Dispatch claim | Re-derived verdict |
|---|---|
| Check 7 indexes `.blockers[$i].phase` unguarded; jq exits 5; script aborts before its Summary | **SUPERSEDED.** Check 7 now probes `.blockers[$i] \| type` first (`scripts/validate-handoff.sh:337`). Three fixtures (string-shaped, canonical-object, `{description,resolution}`) each exit 0 with the full Validation Summary printed. No crash, no exit 5. |
| The header documents only exit 0/1/3 while a real exit 5 path exists | **PARTLY CONFIRMED.** The header does document only 0/1/3 — and that list is now *accurate*: the only reachable exits are 0, 1 and 3 (lines 64, 75, 80, 113, 372, 375, 378). The undocumented exit 5 is gone. |
| Authority (b) is `extensions/lean/agents/lean-implementation-hard-agent.md` | **SUPERSEDED.** That file no longer exists (deleted with the five sibling hard-suffixed agents when hard mode became contract injection). The live lean writer instruction is `extensions/lean/agents/lean-implementation-agent.md`. |
| Three authorities disagree about the shape | **NARROWED.** The schema (`items.type: "object"`, `required: ["phase","target"]`), the architecture doc, and the surviving hard-mode contract (`context/contracts/wrap-up.md`) are unanimous on the object shape. The validator diverges alone. |
| A `[FAIL]` line must name the real problem | **NEW FINDING, CONFIRMED.** Check 7 contains zero `log_fail` calls. Every malformation — a bare string, `{description,resolution}`, `null`, a bare integer — collapses to one `[WARN]` and exit 0. Measured: `{description,resolution}` yields `[WARN] 1 blocker(s) missing required fields` and exit 0. |
| ACCEPTANCE: "show the string-shaped case fails against the unmodified script" | **PREMISE STALE.** A string-shaped fixture exits 0 against the unmodified script today. The criterion is satisfiable only as a red-then-green demonstration, which Phase 1 and Phase 2 implement in that order; recorded in `issues.jsonl` as `stale dispatch premise`. |
| Candidate duplicate `#472`, unruled | **RESOLVED by research, re-confirmed here.** Task 472 exists in this repository, is `not_started`, and its `dependencies` array already lists 556. The edge the description asked the plan to consider already exists, pointing the right way. No `--depends-on-add` call is needed. |

Measured gate baselines at commit `9f96cb887` (all green, so this plan's criteria may be absolute
rather than baseline-relative):

| Check | Baseline |
|---|---|
| `test-validate-handoff.sh` | exit 0 — Passed: 15, Failed: 0 |
| `test-validate-handoff-location.sh` | exit 0 — 14 passed, 0 failed |
| `test-handoff-reader-parity.sh` | exit 0 — Passed: 13, Failed: 0 |
| `scripts/lint/lint-agent-contracts.sh` | exit 0 — Passed 407, Warnings 12, Failed 0 |

### Research Integration

The plan follows the research report's recommendation set directly: rule the object shape
canonical on the weight of the three agreeing authorities; escalate the shape verdict to `[FAIL]`
(gap 1); close the writer instruction gap in the same change rather than a follow-up (gap 2); add
the absent element-shape fixtures; and re-verify the header's exit-code list after the Check 7
change. The report's own measurement that the suite has **no** non-empty `blockers` fixture at any
severity is why Phase 1 is additive-only and cannot disturb the existing 15 cases.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no `roadmap_flag` is set, so no roadmap
phases are added and no roadmap consultation was performed.

## The Shape Ruling

**Canonical shape: the object** — `{phase, target}` required, `{verbatim_goal, what_was_tried,
why_it_failed}` optional. **Chosen authority:
`context/schemas/orchestrator-handoff-schema.json`**, the machine-checkable one the validator's
own header already names as "the machine-checkable authority".

Why that authority and not the bare string:

1. **Three of four authorities already agree with it.** The schema, the prose architecture
   document (`docs/architecture/handoff-schema.md`), and the surviving hard-mode wrap-up contract
   all specify the object. Only `validate-handoff.sh` diverges, and only since the type-guard
   commit that widened it as a crash fix.
2. **No live file instructs a writer to emit a bare string.** The description's authority (b) was
   a file that no longer exists. Its replacement specifies `verbatim_goal` as a *field inside the
   object*, not a replacement for the object. The string shape is therefore an artifact of an
   instruction gap, not a competing design.
3. **The string shape is lossy in a way the system already reads.** `target` is read by the hard
   engine's divergence audit and by the blocked-escalation flow; `verbatim_goal` is read by that
   flow for re-dispatch prompts. Promoting the string to canonical (a schema `oneOf`) would
   permanently discard both for any blocker reported that way, and the postflight renderer would
   have nothing to key its identity-dedup on.
4. **The third observed shape resolves the same way.** `{description, resolution}` is the
   already-retired `{description, phase, severity}` family minus `severity` plus a key
   (`resolution`) that appears in no schema and is read nowhere. Ruling the object canonical
   disposes of it without a separate ruling.

**Which side is therefore non-conforming, and what each gets:**

| Authority | Verdict | Action |
|---|---|---|
| `context/schemas/orchestrator-handoff-schema.json` | **Conforming** — already object-only with `required: ["phase","target"]` | No change to its constraints. Phase 3 adds only a description note making the non-object rejection explicit, mirroring the `artifacts` precedent. |
| `context/contracts/wrap-up.md` | **Conforming** — object shape with a worked example | No change. |
| `docs/architecture/handoff-schema.md` | **Non-conforming in two sentences**: it describes the retired-shape verdict as "reported as a defect", which is only a non-blocking `[WARN]` today, and says nothing at all about the bare-string element | Amended in Phase 3. |
| `scripts/validate-handoff.sh` Check 7 | **Non-conforming** — accepts a bare string as "valid shorthand", and can never `[FAIL]` on any shape | Amended in Phase 2. This is the primary non-conforming side. |
| `agents/general-implementation-agent.md`, `lean/agents/lean-implementation-agent.md` | **Silent, not wrong** — they state `blockers` is an array and give no element shape, while the sibling sentence for `artifacts[]` does | Amended in Phase 4. |

## Goals & Non-Goals

**Goals**:
- Record the shape ruling and the chosen authority (done above, in this file).
- Make Check 7 emit a real `[FAIL]` line naming the actual problem, at the already-documented
  exit 1, for every `blockers[]` element that is not a conforming object — so the Validation
  Summary is always reached and a caller parsing `^\[FAIL\]` always has something to name.
- Remove the residual error-swallowing `2>/dev/null` redirects on Check 7's probes, so a future
  shape surprise degrades to a visible `[FAIL]`, never a silent abort.
- Confirm the header's exit-code list still matches every reachable exit path after the change.
- Add element-shape test coverage (string-shaped, object-shaped, malformed-object, non-probeable)
  additively, and demonstrate the string-shaped case red against the unmodified script.
- Conform the architecture doc and the two in-territory writer instructions to the ruling.

**Non-Goals**:
- Any edit to `orchestrate-cycle-postflight.sh` or `system-defect-record.sh`. The task
  description declares neither, three other open records claim them, and task 472 already depends
  on this task and owns that remaining half. If Phase 2's work turns out to require a call-site
  change, record it as a finding for task 472 rather than taking the file.
- Changing how the write-time hook or postflight *interprets* the validator's exit status. The
  escalation here keeps exit 1 — the existing "invalid" code — specifically so no caller needs a
  change.
- Sweeping the blockers element-shape sentence into all 44 agent/skill files that carry the
  identical boilerplate paragraph. Measured: 44 files carry it, across 20+ extensions, and **no
  lint or doc-sync pin enforces its cross-file identity** (verified against
  `scripts/lint/*` and the `doc_sync_pin` registry), so a two-file edit is mechanically safe and
  leaves nothing red. The declared territory is core and lean; a 44-file edit would make this
  task's `file_scope` coarse across most extensions and collide with many sibling records for a
  belt whose braces (the self-remediating `[FAIL]` message, Phase 2) already carry the load.
  Recorded as a follow-up recommendation in Risks below.
- Correcting task 472's own stale `file_scope` (it still names the deleted hard agent file). That
  belongs to whichever dispatch plans 472.
- Introducing any new exit code. `log_fail` already routes to the documented exit 1.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Escalating to `[FAIL]` makes the write-time hook reject a standard-mode writer's bare-string handoff with `exit 2` and raise a `HANDOFF_VALIDATION_FAILED` defect | M | H | This is the intended fix-forward behavior, but only if remediable: Phase 2's `[FAIL]` message must be self-remediating and name the canonical shape inline, exactly as the existing `artifacts[0]` bare-string failure at `validate-handoff.sh:161` already does. Phase 4 closes the instruction gap in the same change set so the writer has the shape before it writes, not only after it is blocked. |
| A live in-flight dispatch elsewhere is mid-write with a string-shaped handoff when the tightened validator deploys | M | L | The hook's banner is fix-forward by design ("Do NOT delete the file / re-write at the SAME path"), and the `[FAIL]` text will name the target shape, so the writer can repair in place without losing work. |
| The 42 un-swept agent files keep producing non-conforming shapes | M | M | Accepted and recorded, not hidden. The validator now surfaces each occurrence loudly instead of silently accepting it, which is strictly better than today. Recommended follow-up: a single mechanical sweep adding the element-shape sentence to the remaining 42 boilerplate carriers, as its own record, since it spans 20+ extensions' territory. |
| Removing `2>/dev/null` makes a jq stderr line leak into output the hook parses for `^\[FAIL\]` | L | L | The hook's parse anchors on `^\[FAIL\]` after stripping ANSI, so a jq diagnostic line cannot be mistaken for a FAIL field name. Phase 2's criteria include re-running `test-validate-handoff-location.sh` (baseline 14/0) to confirm. |
| Phase 1's new fixtures accidentally alter an existing case | L | L | Phase 1 is additive-only; its criterion pins the existing count (15) as a floor, not just the new total. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 3, 4 | -- |
| 2 | 2 | 1 |
| 3 | 5 | 2, 3, 4 |

Phases within the same wave can execute in parallel.

### Phase 1: Add blockers element-shape fixtures and capture the measured red [COMPLETED]

**Goal**: Extend `test-validate-handoff.sh` with the element-shape coverage that does not exist
today, and capture the pre-change behavior of each new case against the unmodified validator —
this is the evidence the acceptance criterion asks for, restated as a red-then-green
demonstration since the string-shaped case does not currently fail (see Premise Re-Validation).

**Tasks**:
- [x] Read `agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` in full,
      including the `assert_accept` / `assert_reject` / `assert_accept_no_warn` helpers and the
      existing 15 cases. Add nothing that touches an existing case. *(completed)*
- [x] Append an ACCEPT fixture `accept-blockers-object-shape`: `status: "partial"`, a
      `continuation_path`, and one `blockers[]` entry carrying the full canonical object
      (`phase`, `target`, `verbatim_goal`, `what_was_tried`, `why_it_failed`). Assert accept.
      *(completed)*
- [x] Append a REJECT fixture `reject-blockers-string-shape`: the same handoff with
      `blockers: ["could not close goal foo", "could not close goal bar"]`. Assert reject.
      *(completed)*
- [x] Append a REJECT fixture `reject-blockers-object-missing-target`: one `blockers[]` entry
      shaped `{"description": ..., "resolution": ...}` — the third live shape, missing both
      `phase` and `target`. Assert reject. *(completed)*
- [x] Append a REJECT fixture `reject-blockers-non-probeable-entry`: `blockers: [null, 42]`.
      Assert reject. *(completed)*
- [x] Update the suite's own header comment to name the new blockers element-shape case class
      alongside the classes it already lists. *(completed)*
- [x] Run the suite against the unmodified validator and record the exact verdict lines in the
      phase's verification notes. Expected red: the three REJECT cases FAIL (the validator exits
      0 on all three today) and `accept-blockers-object-shape` PASSES, i.e. 16 passed / 3 failed.
      Record whatever is actually observed, not this prediction. *(completed: measured 16
      passed / 3 failed, exactly matching the prediction — see Verification notes below)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: this phase asserts the pre-change run is 16 passed / 3 failed, and that the
suite's existing case count is exactly 15. Confirm both by reading the suite's own printed
Summary block before and after the append — do not carry either number forward from this plan.

**Tier Justification**: the only touched file is the test suite itself, and
`bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-validate-handoff.sh`
is the covering check — the selector resolves that path to `test-handoff-reader-parity.sh`,
`test-validate-handoff.sh`, `test-validate-return-meta.sh` and `test-validate-state.sh`, with no
executable surface outside them.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` - append four
  element-shape fixtures and extend the header comment; no existing case altered

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` runs to completion
  and prints its Summary block; the three new REJECT case names each appear as a FAIL line and
  `accept-blockers-object-shape` appears as a PASS line. A run in which the new REJECT cases pass
  means the validator already rejects these shapes and Phase 2's premise needs re-checking before
  it proceeds.
- The suite's Passed count is >= 15 plus the one new accepting case, confirming the append was
  additive (no pre-existing case was disturbed).
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-validate-handoff.sh`
  completes; its verdict is recorded, and any suite other than `test-validate-handoff.sh` failing
  under it is treated as a real regression from this append.

---

### Phase 2: Escalate Check 7 to a blocking FAIL and un-swallow its probes [COMPLETED]

**Goal**: Make `validate-handoff.sh` Check 7 report a non-conforming `blockers[]` element as a
real `[FAIL]` line at exit 1, with a message that names the canonical object shape inline so a
blocked writer can repair without consulting another file, and remove the error-swallowing
redirects that made the original failure invisible. Turn Phase 1's red green.

**Tasks**:
- [x] Read `agent-system/extensions/core/scripts/validate-handoff.sh` Check 7 (the
      `# --- Check 7: Blockers array structure` block) and the `artifacts[0]` bare-string
      `log_fail` at line 161, which is the message precedent to follow. *(completed)*
- [x] Replace the `elif [[ "$blocker_type" == "string" ]]` arm's silent `:` acceptance. A
      bare-string element is now counted as non-conforming, not accepted as shorthand. Keep the
      per-entry type probe itself — the crash guard stays. *(completed)*
- [x] Track the non-conforming entries by *kind*, not just a single count, so the failure text
      can distinguish them: object-missing-`phase`/`target`, bare string, and other
      (`null`/number/array/boolean). *(completed)*
- [x] Replace the terminal `log_warn "$invalid_blockers blocker(s) missing required fields..."`
      with a `log_fail` whose text names the count, the kinds observed, and the canonical shape
      to repair to — mirroring line 161's shape, e.g. naming
      `{"phase": ..., "target": ...}` with the optional `verbatim_goal`/`what_was_tried`/
      `why_it_failed` fields, and citing `docs/architecture/handoff-schema.md`'s
      `### blockers` section as the authority. Use no task-number reference and no
      record-versioning language in the text. *(completed)*
- [x] Remove the bare `2>/dev/null` from the two field probes (`.phase`, `.target`) that carry no
      `||` fallback, and from the per-entry `| type` probe, replacing each with an explicit
      failure branch (`|| { log_fail "..."; }` or a sentinel plus a branch) so a jq error becomes
      a named `[FAIL]` and the Summary block is still reached. Leave the `blockers | length`
      probe's existing `2>/dev/null || echo "0"` fallback alone only if it still cannot abort
      under `set -e`; confirm by reading it, not by assuming. *(completed: the length probe's
      `|| echo "0"` fallback is inside the command substitution, so it cannot abort under set -e
      and was left unchanged)*
- [x] Re-derive the header's exit-code list against the real exit paths: grep every `exit N` in
      the file and confirm the set is exactly {0, 1, 3} and that the header's three bullets match.
      Amend the header only if the sets differ. *(completed: set was {0,1,3} before and after the
      edit; header already matched, no amendment needed)*
- [x] Add a one-line comment above the new `log_fail` recording that the blocker-shape verdict is
      blocking, not advisory, and why (the schema's `required` list is a requirement).
      *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: interface

**Scope Hypothesis**: this phase assumes exit 1 suffices and no new exit code is needed, on the
measured basis that `log_fail` increments `FAILED` and the Summary block's
`if [[ "$FAILED" -gt 0 ]]` arm already exits 1. Confirm by reading that arm before writing the
change, and confirm afterwards that the file's `exit N` set is still exactly {0, 1, 3}.

**Tier Justification**: the edit changes `validate-handoff.sh`'s exit contract, which
`hooks/validate-handoff-location.sh` and `orchestrate-cycle-postflight.sh` both read, and
`bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/validate-handoff.sh`
covers exactly that one-hop dependent set — the selector resolves that path to
`test-corroborate-phase-counts.sh`, `test-handoff-reader-parity.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-validate-handoff-location.sh`,
`test-validate-handoff.sh`, `test-validate-return-meta.sh` and `test-validate-state.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/validate-handoff.sh` - Check 7: escalate the shape
  verdict from `log_warn` to `log_fail` with a self-remediating message, drop the bare-string
  acceptance arm, replace the error-swallowing probe redirects with explicit failure branches,
  re-derive the header exit-code list

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` exits 0 with
  Failed: 0 and every Phase 1 fixture name present as a PASS line — the red-to-green transition
  that satisfies the acceptance criterion's string-shaped-case requirement.
- A string-shaped fixture run directly prints at least one `[FAIL]` line naming the shape
  problem AND the full Validation Summary block AND the final verdict line, then exits 1 (not 5,
  not a silent non-zero). Explicitly confirm all three of those outputs are present — their
  absence was the original defect.
- `grep -nE '^\s*exit [0-9]' agent-system/extensions/core/scripts/validate-handoff.sh` yields a
  code set of exactly {0, 1, 3}, matching the header's documented list verbatim.
- `bash agent-system/extensions/core/scripts/tests/test-validate-handoff-location.sh` exits 0
  with 0 failed (baseline 14/0) — the write-time hook still behaves correctly against the
  tightened validator, and its `^\[FAIL\]` field parse still yields a non-empty list.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/validate-handoff.sh`
  completes green across the seven suites named in the Tier Justification.

---

### Phase 3: Conform the architecture document to the ruling [COMPLETED]

**Goal**: Make `docs/architecture/handoff-schema.md`'s `### blockers` section state the ruling
accurately — that the object is the only accepted element shape, that a bare string and a
`{description, resolution}` entry are both rejected, and that the verdict is blocking rather than
advisory — and add the matching explicitness to the schema's own `blockers` description.

**Tasks**:
- [x] Read `agent-system/extensions/core/docs/architecture/handoff-schema.md`'s
      `### blockers (required array; entries populated only when there is a blocker)` section in
      full, plus its `### artifacts (required)` section as the style precedent. *(completed)*
- [x] Amend the sentence asserting a retired-shape entry "is reported as a defect by
      `validate-handoff.sh`'s missing-`target` check" so it states the verdict's real severity
      after Phase 2: a blocking `[FAIL]` at exit 1, which the write-time gate turns into an
      `exit 2` rejection. *(completed)*
- [x] Add an explicit statement that a non-object element — a bare string, a `null`, a number —
      is never a valid `blockers[]` entry, naming the bare string specifically since it is the
      shape the validator previously accepted. Give it the same flat, current-design phrasing the
      `artifacts` section uses for its own bare-string prohibition; carry no draft-history or
      "no longer" framing. *(completed)*
- [x] Note that `resolution` appears in no schema and is read nowhere, in the same register the
      section already uses for `severity` being a dead field. *(completed)*
- [x] Amend `context/schemas/orchestrator-handoff-schema.json`'s `properties.blockers.description`
      to state that a non-object element is invalid, mirroring the wording the `artifacts`
      property uses. Do **not** change `items.type`, `items.required`, or any other constraint —
      the schema's constraints are already the conforming authority and must stay byte-stable.
      *(completed: confirmed byte-stable via jq -S diff)*
- [x] Re-read both edited regions and confirm no task-number reference and no record-versioning
      language was introduced (both files are outside `specs/**`). *(completed)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: both touched files are documentation/schema text with no executable
surface of their own, and
`bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json agent-system/extensions/core/docs/architecture/handoff-schema.md`
is the covering check — the selector's output for that path pair names
`test-handoff-reader-parity.sh` and `test-validate-handoff.sh` as the real covering suites.

**Files to modify**:
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` - `### blockers` section:
  state the object as the only accepted element shape, name the bare-string and
  `{description, resolution}` rejections, and correct the verdict's severity to blocking
- `agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json` - the
  blockers property's description string only; its constraints stay byte-stable

**Verification**:
- `jq empty agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json` exits
  0, and `jq -S '.properties.blockers | del(.description)'` is byte-identical before and after
  the edit — proof that only the description string moved.
- `bash .claude/scripts/verify-touched.sh <the two paths above>` completes green across
  `test-handoff-reader-parity.sh` and `test-validate-handoff.sh`.
- `bash <repo_root>/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>`
  (with `<repo_root>` the directory holding `.claude-extensions.json`, not `source_dir`) reports
  no new doc-lint or task-reference-lint finding attributable to either edited path.
- A read-back of both edited regions confirms the ruling is stated, and that neither carries a
  task-number reference nor record-versioning language.

---

### Phase 4: Close the writer instruction gap in the two in-territory agent files [COMPLETED]

**Goal**: Give the `blockers` bullet in the always-loaded core implementation-agent instruction,
and in the lean implementation-agent instruction the task description names as in-territory, the
same explicit element-shape sentence their sibling `artifacts[]` bullet already carries — so a
standard-mode writer has the object shape in hand before it writes, not only after the gate
blocks it.

**Tasks**:
- [x] Read the `**`summary` and `blockers` are BOTH required top-level fields.**` paragraph in
      `agent-system/extensions/core/agents/general-implementation-agent.md` and the identical
      paragraph in `agent-system/extensions/lean/agents/lean-implementation-agent.md`, plus the
      `artifacts[]` object-shape sentence immediately above the core one, which is the precedent.
      *(completed)*
- [x] Add one sentence to that paragraph in each file stating that a non-empty `blockers[]`
      entry MUST use the canonical `{phase, target}` object shape (with the optional
      `verbatim_goal`, `what_was_tried`, `why_it_failed` fields), never a bare string, and that
      `validate-handoff.sh` fails a handoff whose entry is not that shape. Point at
      `docs/architecture/handoff-schema.md`'s `### blockers` section as the authority.
      *(completed)*
- [x] Keep the inserted sentence textually identical between the two files, so a future
      mechanical sweep over the remaining boilerplate carriers has one string to match.
      *(completed: confirmed via diff)*
- [x] Confirm the insertion sits inside the handoff-writing section both files already have (the
      section `lint-agent-contracts.sh`'s Check J bounds), not in the `.return-meta.json`
      section — the two sections have different field contracts and the sentence belongs only to
      the handoff one. *(completed)*
- [x] Re-read both edits and confirm no task-number reference and no record-versioning language
      was introduced. *(completed)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: this phase asserts that exactly 44 files carry the identical boilerplate
paragraph and that no lint pins their cross-file identity, which is why editing 2 leaves nothing
red. Confirm before editing with
`grep -rlc '`blockers` is a JSON array' agent-system/extensions/*/agents/*.md agent-system/extensions/*/skills/*/SKILL.md | wc -l`
and by re-running `lint-agent-contracts.sh` afterward; if a cross-file identity check does exist
and goes red, stop and report rather than widening the sweep inside this phase.

**Tier Justification**: both touched files are agent instruction prose with no executable
surface, and
`bash .claude/scripts/verify-touched.sh agent-system/extensions/core/agents/general-implementation-agent.md agent-system/extensions/lean/agents/lean-implementation-agent.md`
is the covering check — the selector resolves that pair to exactly
`test-lean-plan-compliance-check.sh`, `test-lint-agent-contracts-await-notification.sh`,
`test-lint-agent-contracts-heartbeat.sh`, `test-lint-agent-contracts.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-cycle-postflight.sh` and
`test-resume-scan-nonconformance.sh`, with no `__FULL_SWEEP__` sentinel in its output.

**Files to modify**:
- `agent-system/extensions/core/agents/general-implementation-agent.md` - add the `blockers[]`
  element-shape sentence to the handoff-writing section's `summary`/`blockers` paragraph
- `agent-system/extensions/lean/agents/lean-implementation-agent.md` - the identical sentence in
  the identical paragraph

**Verification**:
- `bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` exits 0 with Failed: 0
  (baseline 407 passed / 12 warnings / 0 failed); the Warnings count does not rise.
- `bash .claude/scripts/verify-touched.sh <the two paths above>` completes green across the seven
  suites named in the Tier Justification.
- `diff <(grep -A1 'blockers\[\] entry' core-file) <(grep -A1 'blockers\[\] entry' lean-file)`
  (or an equivalent read-back) confirms the inserted sentence is textually identical in both
  files.
- A read-back confirms neither insertion carries a task-number reference nor
  record-versioning language.

---

### Phase 5: Deploy, verify, and confirm the acceptance criteria end to end [COMPLETED]

**Goal**: Redeploy the regenerated `.claude/` tree from the source store, confirm the deployed
copy of every edited file matches its source, and demonstrate each of the task description's four
acceptance criteria against the deployed tree.

**Tasks**:
- [x] Confirm every Phase 1-4 edit is committed, and that nothing was hand-authored under
      `.claude/**` (the deploy tree is disposable; a direct edit there would be wiped silently).
      *(completed)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` and confirm it completes cleanly.
      *(completed: RESULT=landed_verify_clean)*
- [x] For each of the six edited source-store files, confirm its deployed counterpart is
      byte-identical (`diff` source against the `.claude/` path), so no edit was lost or
      shadowed by the regeneration. *(completed: all six byte-identical)*
- [x] Demonstrate acceptance criterion 1 against the **deployed** validator: a conforming
      object-shaped handoff exits 0 with the Validation Summary block present; a string-shaped
      handoff exits 1 after printing at least one `[FAIL]` line naming the shape problem plus the
      full Summary block. Show that no shape produces a silent non-zero with only PASS lines.
      *(completed)*
- [x] Demonstrate acceptance criterion 2: the deployed `test-validate-handoff.sh` runs green with
      the four new element-shape cases present and all 15 pre-existing cases still present.
      *(completed: 19 passed / 0 failed)*
- [x] Demonstrate acceptance criterion 3 by pointing at this plan's `## The Shape Ruling` section
      (authority named, rationale given) and at the Phase 3 and Phase 4 diffs that conformed the
      non-conforming sides. *(completed)*
- [x] Demonstrate acceptance criterion 4: the deployed validator's header exit-code list matches
      its real `exit N` set. *(completed: {0,1,3} both sides)*
- [x] Run the scoped touched-path check over this task's own touched paths and record its verdict
      (see Verification below). Do not run the full gate battery independently — state in the
      phase's notes that the complete set is deferred to the orchestration close. *(completed:
      13/13 PASS, 0 owed)*
- [x] Record, in the task's `issues.jsonl`, any deviation between the acceptance criteria as
      written and what the measured end state supports — including the already-logged stale
      premise about the string-shaped case failing against the unmodified script. *(completed)*

**Timing**: 1 hour

**Depends on**: 2, 3, 4

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree, so
  this phase makes a whole-tree claim and declares the reserved sentinel rather than a real wide
  path
- (no source-store file is edited in this phase; its edits are Phases 1-4's, verified here)

**Verification**:
- `bash .claude/scripts/deploy-headless.sh` completes cleanly, and each of the six edited
  source-store files `diff`s byte-identically against its deployed `.claude/` counterpart.
- In-dispatch obligation (scoped, under `/orchestrate`):
  `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/validate-handoff.sh agent-system/extensions/core/scripts/tests/test-validate-handoff.sh agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json agent-system/extensions/core/docs/architecture/handoff-schema.md agent-system/extensions/core/agents/general-implementation-agent.md agent-system/extensions/lean/agents/lean-implementation-agent.md`
  completes green over this task's own touched paths — passed as explicit `PATH...` arguments,
  never the no-argument derivation form.
- **The complete gate set is deferred to the orchestration close**
  (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch gate stage), not run
  independently by this phase. This phase records that deferral in its own verification notes
  rather than invoking the full battery.
- Each of the four acceptance criteria is demonstrated against the deployed tree with its command
  and observed output recorded, including the explicit absence of the original defect signature
  (a non-zero exit carrying only PASS lines and no Summary block).

---

## Testing & Validation

- [ ] `test-validate-handoff.sh` green, with four new element-shape cases and all 15 pre-existing
      cases present (baseline 15 passed / 0 failed).
- [ ] The string-shaped REJECT fixture observed red against the unmodified validator in Phase 1
      and green after Phase 2 — the red-then-green pair that satisfies the acceptance criterion.
- [ ] `test-validate-handoff-location.sh` green (baseline 14 passed / 0 failed): the write-time
      hook still rejects correctly and its `^\[FAIL\]` field parse still yields a non-empty list
      against the tightened validator.
- [ ] `test-handoff-reader-parity.sh` green (baseline 13 passed / 0 failed).
- [ ] `lint-agent-contracts.sh` exit 0 with Failed: 0 and Warnings not above the baseline 12.
- [ ] The validator's header exit-code list equals its real `exit N` set, {0, 1, 3}.
- [ ] No shape of `blockers[]` produces the original defect signature: a non-zero exit with only
      PASS lines, no `[FAIL]` line, and no Validation Summary block.
- [ ] Every edited file is outside `specs/**` and carries no task-number reference and no
      record-versioning language.

## Artifacts & Outputs

- Amended `agent-system/extensions/core/scripts/validate-handoff.sh` (Check 7 blocking verdict,
  un-swallowed probes, re-derived header exit-code list)
- Amended `agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` (four additive
  element-shape fixtures)
- Amended `agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json`
  (`blockers` description only; constraints byte-stable)
- Amended `agent-system/extensions/core/docs/architecture/handoff-schema.md` (`### blockers`
  section conformed to the ruling)
- Amended `agent-system/extensions/core/agents/general-implementation-agent.md` and
  `agent-system/extensions/lean/agents/lean-implementation-agent.md` (element-shape sentence)
- Regenerated `.claude/` deploy tree
- This plan's `## The Shape Ruling` section as the durable record of the ruling and its authority
- `issues.jsonl` entries for the stale acceptance premise and any implementation-time deviation
- A finding for task 472 if Phase 2 reveals a required call-site change (recorded, not taken)

## Rollback/Contingency

Every phase's edits are confined to six source-store files under
`agent-system/extensions/{core,lean}`, each committed per green sub-step, so reverting is a
per-file `git revert` of the owning commit followed by `bash .claude/scripts/deploy-headless.sh`
to regenerate the deploy tree from the reverted source. No state file, no `specs/**` artifact and
no other extension is touched, so a revert has no cross-task blast radius.

If Phase 2's escalation proves to require a change to how `orchestrate-cycle-postflight.sh`
interprets the validator's exit status, do **not** edit that file: it is claimed by three other
open records. Keep Phase 2's escalation at the documented exit 1 so no call site needs changing,
record the finding for task 472 (which already depends on this task), and if the escalation
genuinely cannot land without a call-site change, add the dependency edge with
`update-task-status.sh --depends-on-add` and return `partial` rather than crossing the territory
boundary.

If a defensive checkpoint is wanted before Phase 2's edit, use
`bash .claude/scripts/git-snapshot.sh 556 --no-revert` — the durable, non-reverting form. The
default reverting form belongs only to a genuine rollback.
