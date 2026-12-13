# Research Report: Task #793

**Task**: 793 - Solver cloud implicit routing authorization
**Started**: 2026-12-10T00:32:00Z
**Completed**: 2026-12-10T01:30:00Z
**Effort**: medium
**Dependencies**: None (no edge taken to task 670 by deliberate decision — see Decisions)
**Sources/Inputs**: Codebase (agent-system/extensions/core/**, agent-system/extensions/solver/**, agent-system/extensions/lean/**, agent-system/extensions/typescript/**), specs/state.json
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The design sketched in the task description is **confirmed feasible, and every mechanism it
  needs already exists somewhere in the codebase** except the money-specific pieces (the policy
  file, the ledger's "candidate" recording, and the manifest declaration itself). This is net
  additive work, not a refactor.
- **AskUserQuestion-withheld-from-dispatch is independently reconfirmed**: this research agent's
  own deferred-tool listing carries no `AskUserQuestion` entry, matching
  `context/standards/push-consent-relay.md`'s empirically-verified claim.
- **The "over-ceiling parks and surfaces at the next turn boundary" leg is not a new primitive —
  it is the existing `user_decision` contract (`context/standards/user-decision-contract.md`),
  shape 2 ("external cost or risk the user must accept"), `blocking: true`.** The relay mechanics
  (`pending_ask_user[]` accumulation in `orchestrate-cycle-postflight.sh`, drained once per entry
  by `skill-orchestrate/SKILL.md`'s Move 4) already implement exactly "parks, surfaces at the next
  turn boundary, user is at a keyboard." No new relay channel is needed.
- **The money-spend case is structurally simpler than the push-consent precedent it most
  resembles.** `rules/pr-prohibition.md` imposes a blanket, no-exceptions ban on agent-initiated
  pushes, which is *why* `push-consent-relay.md` needs a single-use cryptographic grant token
  (`/please`) rather than trusting `.decisions.json`. No equivalent blanket ban exists on an agent
  spending money through a shell command — the only missing piece today is standing
  authorization. This means the ordinary `.decisions.json` / `## Prior Decisions` record-and-
  render path (the SAME path `push-consent-relay.md` deliberately avoids for pushes) is adequate
  for the over-ceiling leg here, once a user's turn-boundary answer is recorded as a decision for
  the task. This is flagged as a design recommendation, not independently verified against a
  live two-cycle test (see Risks).
- **The injection point and its shape are already exemplified six times over** in
  `orchestrate-build-dispatch.sh`'s Stage 3.5 (`memory_context` … `lean_readiness_context`), and
  the task's own grounding note about this is accurate against the live file as of this read. A
  seventh, additive `solver_cloud_context` output follows the same failure-degrades-to-empty
  posture and slots in beside `lean_readiness_context` without restructuring the stage.
- **The declared-set membership mechanism the task asks for (reuse the hard-mode routing lookup)
  is `routing_lookup_flat()` in `manifest-routing-lib.sh`**, called today only for the
  `hard_contracts` block. It is generic over block name, so a new one-level block (e.g.
  `solver_cloud`, `{task_type: [...]}`) keyed by `task_type` is a drop-in reuse, not a new
  resolver. Confirmed: neither `lean`'s nor `solver`'s manifest.json declares such a block today
  — both would need one added.
- **The verification-stage hook point exists and is wired end-to-end**, but it currently serves
  no caller that computes "a build cost more than its expected cost" — the hook receives only
  `(task_number, task_type, task_dir, session_id, operation)`, never a cost figure. A new hook
  script would have to derive the actual-vs-expected comparison itself (from the task's own
  `.return-meta.json`/artifacts, or from the solver ledger's own locally-measured wall time for a
  named target), not receive it as an argument.
- **No agent in either the `solver` or `lean` extension currently mentions "offload" at all** —
  confirmed by a direct grep of both agents' prompt files. This validates the task's core
  motivating claim: today, nothing makes an implementing agent even aware the transport exists,
  so the injection is the only reachable path to "something whichever agent is already doing the
  solving reaches for when it is warranted."
- **No standing-ceiling/authorization/budget concept exists anywhere in the solver extension
  today** (`solver-offload-run.sh` runs unconditionally once invoked, with no confirm gate). The
  policy file, the ceiling check, and the authorization ladder are all genuinely new design
  surface, not a rediscovery of something already half-built.
- **Recommendation: build the design as described (do not add a command).** Nothing found during
  this research refutes the implicit-routing design; see Recommendations and Risks for the one
  piece (the `.decisions.json`-based authorization leg) that should be spot-checked against a
  live two-cycle test before being treated as settled, the way `push-consent-relay.md`'s own
  two-cycle test settled the analogous replay question for pushes.

## Context & Scope

Researched what already exists in the codebase to support each of the task description's five
work items (injection, notice/hook, policy, authorization ladder, decision record), and whether
the overall implicit-routing design is feasible given that a dispatched subagent cannot call
`AskUserQuestion`. Scope was explicitly research-only: no edits were made to
`orchestrate-build-dispatch.sh`, `commands/orchestrate.md`, or `skill-orchestrate/SKILL.md` (this
task's own file_scope is self-modifying on those orchestrator surfaces, and this dispatch is the
research phase only).

## Findings

### Codebase Patterns

**(1) The injection point — Stage 3.5 of `orchestrate-build-dispatch.sh`.**

Read live at `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` (this is the
source-store path; the `solver` extension is not loaded in this repo's
`.claude-extensions.json`, so neither it nor any change to core shows up under the deployed
`.claude/` tree). As of this read, Stage 3.5 produces six named, comment-blocked outputs in
this exact order, each individually gated and each degrading to an empty string on any failure:

1. `memory_context` (line ~455) — Sapience retrieval, gated on `--clean`.
2. `sapience_notes_instruction` (line ~493) — emission-instruction block.
3. `deploy_ordering_instruction` (line ~517).
4. `lit_context` (line ~538) — gated on `lit_flag`.
5. `effort_note` (line ~575) — gated on `effort_flag`.
6. `hard_contracts_block` (line ~581) — gated on `hard_mode`, resolved via
   `routing_lookup_flat "hard_contracts" "$task_type"`.
7. `deploy_freshness_context` (line ~631) — unconditional, degrades to empty when the tree is
   fresh.
8. `lean_readiness_context` (line ~661) — **unconditional** (not task_type-gated at all): calls
   `lean-mcp-preflight-check.sh --dispatch-block` whenever that script exists and is executable,
   regardless of `task_type`, specifically because a Lean project's `task_type` can be owned by a
   *different* extension (e.g. `formal`) — a per-extension `task_type`-gated lookup would
   structurally miss that case.

(The numbering above counts 8 outputs, not 6; the task description's "six numbered injection
outputs" undercounts by two — `deploy_freshness_context` and `lean_readiness_context` are both
live Stage 3.5 outputs today, immediately following the six it names. This does not change the
design: the task's own point — "the seam exists and has a working exemplar" — holds regardless of
the exact count, and `lean_readiness_context` specifically *is* the per-extension exemplar it
names.)

All eight outputs are emitted in the same fixed order at the dispatch-file-rendering step further
down the script (`if [ -n "$X" ]; then echo "$X"; fi`, one block per output, lines ~1341–1366).
A ninth, additive `solver_cloud_context` output can be added immediately after
`lean_readiness_context` (both as a variable-population block near line 664 and as an echo block
near line 1366) without touching any of the other eight.

**Gating choice: task-type-gated (like `hard_contracts_block`), not unconditional (like
`lean_readiness_context`).** The task description explicitly asks for "the declared set,
resolved through the routing lookup the hard-mode contracts already use" — i.e.
`routing_lookup_flat`, not the unconditional `[ -x ... ]` pattern. This is also the right choice
on the merits: unlike Lean-project detection (which needs to reach a lakefile regardless of which
extension owns the task_type), offload eligibility is intrinsically a task_type-scoped property
with no cross-extension-ownership problem to solve, so there is no reason to pay
`lean_readiness_context`'s unconditional-probe cost for every dispatch.

**(2) `routing_lookup_flat` — the declared-set resolver.**

Read live at `agent-system/extensions/core/scripts/lib/manifest-routing-lib.sh`. It is generic
over the block name (`$1`) and resolves a one-level `{task_type: <json>}` manifest block through
the same 4-step ladder as `routing_lookup` (non-core exact → non-core compound-base → core exact
→ core compound-base → miss, empty output on a miss). It is called today only as
`routing_lookup_flat "hard_contracts" "$task_type"`. A second call,
`routing_lookup_flat "solver_cloud" "$task_type"` (name illustrative), is a direct, unmodified
reuse of this exact function — no new resolver code, no change to the ladder.

Confirmed this block does not exist today in either manifest that would need to declare it:
- `agent-system/extensions/solver/manifest.json` has no top-level `hard_contracts` or any
  candidate `solver_cloud`-shaped block (only `routing_agents`, `keyword_overrides`,
  `merge_targets`, and an empty `provides.hooks: []`/no top-level `hooks` object at all).
- `agent-system/extensions/lean/manifest.json` has `hard_contracts.lean4 = [...]` (the array-of-
  strings shape) but no `solver_cloud`-shaped block.

Both manifests would need a new declaration for the "declared set" (at minimum `lean4` and
`solver`/`z3`) to receive the injection.

**(3) The lifecycle-hooks object — exemplar and the live caller chain.**

The top-level manifest `"hooks": {...}` object (distinct from `provides.hooks`, a file-copy
list) is declared live today by exactly one extension:
`agent-system/extensions/typescript/manifest.json` → `"hooks": {"verification":
"scripts/typescript-verify.sh"}`. `lean`'s manifest declares no such object (confirmed — matches
the task description's grounding claim).

The caller chain is fully wired in `agent-system/extensions/core/scripts/skill-base.sh`
(`skill_run_extension_hook`, `skill_get_extension_dir`), with four stage names
(`preflight`, `context_injection`, `verification`, `postflight`), each called with exactly
`(task_number, task_type, task_dir, session_id, operation)` — **no cost figure, no build-result
data of any kind**. The verification hook specifically fires from `skill_validate_artifact`
(after artifact-format validation) and, per that function's own comment, the *live* call site
that actually runs on every task is in `command-gate-out.sh`, immediately after
`skill_validate_task_artifacts` — `skill_validate_artifact`'s own internal call is a harmless
duplicate. Resolution is by extension (via `skill_get_extension_dir`, which maps `task_type` to
the one `.active` extension whose own manifest `task_type` matches) then by hook-script basename
against the flat deployed `.claude/scripts/` location — so a verification hook declared by the
`solver` extension would need `task_type` to resolve to an extension whose manifest `task_type ==
"solver"` (or `"z3"`), which the `solver` extension's manifest already provides.

A declared-but-unresolvable hook is **loud** (`skipped_not_executable`, one stderr NOTE), never
silently skipped the way a missing declaration is — relevant to the "RECORDS an offload
candidate, never provisions" requirement: a hook author who gets the script path wrong will find
out, not silently no-op forever.

**Gap for work item (2) ("the notice"):** the hook receives no cost data at all. "Sees a build
cost more than its expected cost" is not something the hook infrastructure hands it — a new
verification-stage hook script would have to derive both figures itself, most plausibly by
reading the completing dispatch's own `task_dir/.return-meta.json` (or artifacts) for whatever the
agent reported as actual build time/cost, and comparing against either a target-named entry in
the solver ledger (`solver-offload-ledger.sh view`) or the estimator's own output
(`solver-offload-estimate.sh --target <name> --baseline-wall-seconds <n>`, which already computes
a labelled range and an honest `cannot estimate`). Nothing in the hook signature prevents this —
`task_dir` is exactly what is needed to read `.return-meta.json` — but it is work the hook script
does, not something the dispatch injects.

**(4) The solver offload transport, cost library, ledger, and estimator — read for what they do
and do NOT yet provide.**

- `solver-offload-run.sh`: the eight-step resumable transport (`preflight → provision → sync →
  build → stage → return → unstage → destroy`). **Runs unconditionally once invoked** — no
  confirm gate, no ceiling check, no authorization concept of any kind exists in this script
  today.
- `solver-offload-cost-lib.sh` / `offload-pricing.json`: price-table lookup with explicit
  staleness tracking (`read_at`, a staleness threshold), billed-hour/snapshot/egress arithmetic.
  No ceiling concept.
- `solver-offload-ledger.sh`: `record-cost`/`record-load` *annotate an existing, closed run's own
  `run.json`* — this is a read-and-annotate layer over runs that already happened, not a
  mechanism for recording a *candidate* (a run that did NOT happen, flagged for later review).
  **There is no `record-candidate` (or equivalent) subcommand today.** Work item (2)'s "RECORDS
  an offload candidate in the ledger" needs either a new ledger subcommand or a new, parallel
  record kind — the existing `record-cost`/`record-load`/`view` triad does not cover it.
- `solver-offload-estimate.sh`: prints a labelled cost RANGE (`ledger-spread`, `ledger-spread
  (same-shape)`, `stated-spread`, or an honest `cannot estimate`), a cold-start leg, snapshot and
  egress legs (always printed, zero when unset), and an optional break-even verdict. This is the
  right tool to compute "what it would cost" for work item (1)'s injection content and for the
  verification hook's comparison in work item (2) — but it is a CLI tool requiring `--target`,
  `--provider`, etc.; neither the dispatch-build script nor the verification hook can call it
  meaningfully without a concrete named target and a baseline wall time, which only the task
  itself (or its artifacts) can supply.
- **Confirmed: no agent prompt in either `solver` or `lean` mentions "offload" at all** (direct
  grep, zero hits in both extensions' agent files). Nothing today makes an implementing agent
  aware this transport exists — the injection genuinely is the only reachable path for an agent
  to "reach for it when warranted," exactly as the task description frames the problem.

**(5) The authorization ladder's over-ceiling leg — already exists as `user_decision`.**

Read live at `agent-system/extensions/core/context/standards/user-decision-contract.md` and
`agent-system/extensions/core/context/standards/push-consent-relay.md`, plus the live relay
mechanics in `orchestrate-cycle-postflight.sh` (`user_decision_json` read from
`.return-meta.json`/handoff → `verdict=ask_user` → `pending_ask_user[]` accumulation) and
`skill-orchestrate/SKILL.md` ("Move 4": drains `pending_ask_user[]`, one `AskUserQuestion` call
per entry, batched at the end of the current cycle).

This is, verbatim, "records the request with its estimate and parks, and the request surfaces at
the next turn boundary, where the user is at a keyboard and can be asked":
- The agent (over the ceiling) sets `user_decision` on `.return-meta.json` — shape 2 ("external
  cost or risk the user must accept" — the contract's own text literally lists "spending money"
  as the example), `blocking: true` (mandatory for this class, exactly as
  `push-consent-relay.md` mandates for pushes — a push-shaped `blocking: false` is called out
  there as "a contract violation," and the same reasoning applies here: `blocking: false` would
  have the agent authorize its own spend).
- `question` should name the exact estimate and target (mirroring `push-consent-relay.md`'s "name
  the exact target" requirement for pushes — a vague "may I spend money?" is not a real consent
  request).
- `options[]` are self-describing strings (no `description` field exists on this schema, per
  `push-consent-relay.md`'s own confirmed finding) — e.g. "Authorize up to $N for this offload" /
  "Do not authorize; continue locally."
- Nothing new needs to be built for the parking/surfacing mechanics themselves.

**Why this is simpler here than for a push, and where the open question is.** The push case
needs a single-use cryptographic grant (`/please`, `push-grant-lib.sh`) specifically *because*
`rules/pr-prohibition.md` imposes an absolute, no-exceptions ban on any agent ever pushing, so
even a recorded user "yes" in `.decisions.json` must never be read as standing authorization —
`push-consent-relay.md`'s entire "Replay Hazard" section exists to explain why `.decisions.json`
is deliberately *not* trusted for that case. No equivalent repo-wide rule bans an agent from
spending money through a shell command; the only reason an agent cannot offload today is the
*absence* of a ceiling, not a categorical prohibition. This suggests the ordinary
`orchestrate-record-decision.sh` → `.decisions.json` → `## Prior Decisions`-rendering path (the
one push-consent-relay deliberately avoids) is sufficient for this leg: a user's turn-boundary
"yes, up to $N" answer gets recorded as an ordinary decision for the task, and the next
`/orchestrate` cycle's dispatch for that same task renders it under `## Prior Decisions`, where
the implementing agent reads explicit, scoped authorization and proceeds. This is the
recommended design (see Recommendations) but was not verified against a live two-cycle test the
way `push-consent-relay.md`'s own `test-orchestrate-build-dispatch.sh` Phase 12 test settles the
analogous question for pushes — flagged in Risks as the one piece worth a cheap confirming test
before treating it as settled.

**(6) The policy file and per-invocation override — model is `--lit`.**

`--lit` is threaded exactly the way work item (3)'s override needs to be: a bare flag parsed in
`commands/orchestrate.md`'s flag table (`--lit` → "pass lit_flag=true to skill," default `false`,
listed as composable with `--hard`/`--compare`/model flags), then a single `case` arm in
`orchestrate-build-dispatch.sh`'s arg-parsing loop (`--lit) lit_flag="true"; shift ;;`, consumed
once at line ~539 (`if [ "$lit_flag" = "true" ]; then ...`). A ceiling-override flag (e.g.
`--offload-ceiling N`) would follow this identical three-point pattern: command-doc table entry →
parse-loop case arm → one conditional read at the point the policy file is otherwise consulted.
Per-invocation only, no sticky state — matching `--lit`'s own documented contract and the task
description's explicit requirement.

No existing "standing ceiling"/"budget"/"authorization" policy file exists anywhere in the
`solver` extension or core — this is genuinely new, not a rediscovery (confirmed by a repo-wide
grep for `ceiling|authoriz|budget|standing` across `agent-system/extensions/solver/`, which
returned only unrelated hits — resource-limits documentation and bounded-waiter prose, nothing
that is this kind of policy file).

### Generated/Derived Companion Surfaces

None identified. This task's anticipated edits (a new Stage 3.5 output, a new verification hook
script, a new durable policy file, two manifest declarations, a decision-record doc) do not
touch any file produced by a generator that this research found — `orchestrate-build-dispatch.sh`
itself is hand-authored source, not a generated artifact, and `.claude-extensions.json`/the
deployed `.claude/` tree are regenerated wholesale by `deploy-headless.sh` from the source store
rather than having any hand-authored sub-region inside a generated file.

## Recommendations

1. **Build the design as described; do not add a command.** Nothing found refutes the implicit-
   routing premise, and the one genuine constraint the task names (no `AskUserQuestion` from a
   dispatch) is independently reconfirmed and already has a working, general-purpose relay
   (`user_decision` + `pending_ask_user[]`) that needs no new plumbing.
2. **Injection (`solver_cloud_context`)**: add as a ninth Stage 3.5 output, immediately after
   `lean_readiness_context`, gated via `routing_lookup_flat "solver_cloud" "$task_type"` (new
   block name; reuse the function verbatim). Declare the block in both `lean/manifest.json`
   (`"solver_cloud": {"lean4": [...]}`) and `solver/manifest.json`
   (`"solver_cloud": {"solver": [...], "z3": [...]}`), mirroring the exact shape
   `hard_contracts` already uses (one-level, keyed by `task_type`, JSON array value). Content:
   state that offload exists, name the standing ceiling/shape/provider read from the new policy
   file (item 4 below), and degrade to empty when the policy file is absent, when the extension
   is not loaded, or when `routing_lookup_flat` misses — matching every other Stage 3.5 output's
   contract.
3. **Notice (verification hook)**: add a new hook script (e.g.
   `solver-offload-candidate-check.sh`), declared under `solver/manifest.json`'s top-level
   `"hooks": {"verification": "scripts/solver-offload-candidate-check.sh"}` (same object shape
   `typescript`'s manifest already uses). The script receives only
   `(task_number, task_type, task_dir, session_id, operation)` — it must itself read
   `task_dir/.return-meta.json` (or the task's artifacts) for whatever actual build cost/time the
   completing agent reported, and compare against the expected figure (most plausibly the
   estimator's own range, called with a target name and baseline derived from the task). Add the
   missing ledger primitive this needs — a `record-candidate` (or equivalently named) subcommand
   on `solver-offload-ledger.sh`, parallel to but distinct from `record-cost`/`record-load`, that
   writes a candidate record and provisions nothing. Confirm structurally that this hook never
   calls `solver-offload-run.sh`, `provider_create`, or any other provisioning entry point —
   "recording is not acting" should be enforceable by code review (no network/provider call
   anywhere in the hook's own script), not merely stated in a comment.
4. **Policy file**: a new, durable, git-tracked file (e.g.
   `agent-system/extensions/solver/context/project/solver/domain/offload-policy.json` or
   similarly named, sibling to `offload-pricing.json`) carrying the standing ceiling, default
   machine shape, and default provider. State explicitly, in the file's own header comment and in
   the injection's degrade-to-empty branch, that an absent policy file means nothing is offloaded
   — mirroring every other Stage 3.5 output's absent-safe contract. Thread the per-invocation
   override exactly as `--lit` is threaded (flag-table entry in `commands/orchestrate.md` → parse-
   loop case arm in `orchestrate-build-dispatch.sh` → one conditional read where the policy value
   is otherwise consulted), per-invocation only, no sticky state.
5. **Authorization ladder**:
   - Under the ceiling: the agent offloads via the existing `solver-offload-run.sh` transport and
     reports what it spent in its own artifact/summary — an ordinary agent decision, not a
     `user_decision`.
   - Over the ceiling: the agent does NOT call `solver-offload-run.sh`. It records the candidate
     (item 3's ledger primitive) and sets `user_decision` (shape 2, `blocking: true`, per
     `user-decision-contract.md`), naming the exact estimate and target in `question`, with
     self-describing `options[]` strings (no `description` field exists on this schema). This
     relays automatically via the existing `pending_ask_user[]` → Move 4 `AskUserQuestion` path —
     no new relay code needed.
   - The user's answer, once given, should be recorded as an ordinary task decision via
     `orchestrate-record-decision.sh` (the same path `push-consent-relay.md` explicitly avoids for
     pushes, but which is adequate here — see Findings (5) for why the push-specific replay
     hazard does not transfer). The next cycle's dispatch for the same task then carries the
     authorization under `## Prior Decisions`, and the agent proceeds to offload and report
     spend. **Spot-check this leg with a cheap two-cycle test** before treating it as settled
     (see Risks) — it is the one piece of the design not already proven by an existing precedent
     test the way the push case is.
6. **Decision record**: write a short, durable decision-record doc (e.g.
   `agent-system/extensions/solver/context/project/solver/domain/no-offload-command-decision.md`),
   following the exact precedent of
   `agent-system/extensions/literature/context/project/literature/domain/format-decision.md` (a
   durable "why we chose X over Y, once" doc referenced from the top-level CLAUDE.md's extension
   section, not a `specs/**` task artifact). State plainly: offload is reached implicitly through
   the Stage 3.5 injection and the agent's own judgment under the standing ceiling, rather than
   through a new `/offload`-style command, because (a) the agent already has every fact it needs
   (cost estimate, ceiling, provider) injected ambiently at dispatch time, and (b) a dedicated
   command would require the user to pre-empt a decision the agent is better placed to make in
   context, inverting the "whichever agent is already doing the solving reaches for it when
   warranted" goal. Record the ground this research established (no existing authorization/
   ceiling mechanism, no agent awareness of offload today) as the evidence for that choice.

## Decisions

- **No dependency edge to task 670.** Task 670 (status: `hold`, 5 dependencies, `task_type:
  meta`, confirmed live in `specs/state.json`) also touches
  `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh`, building the two-root
  contract there. Per the task description's own ground, this task's work (an additive seventh —
  now actually ninth, see Findings (1) — Stage 3.5 output) is a different region of the same file
  from 670's two-root contract work, and no edge is taken. Confirmed by reading 670's live
  `file_scope` and `status`: it is a disjoint set of concerns (commit-script two-root plumbing,
  not dispatch-prep injections) and remains on hold behind its own five dependencies, unaffected
  by and not blocking this task.
- **Gate the new injection by task_type via `routing_lookup_flat`, not unconditionally.** Unlike
  `lean_readiness_context` (unconditional, because Lean-project detection must reach across
  extension-ownership boundaries), offload eligibility has no such cross-extension-ownership
  problem — task_type-gating via the same ladder `hard_contracts_block` already uses is both what
  the task description asks for and the structurally correct choice.
- **Reuse `user_decision`/`pending_ask_user` for the over-ceiling parking leg rather than
  inventing a new relay.** The existing mechanism already implements the exact "park, surface at
  next turn boundary" behavior the task describes, end to end.

## Risks & Mitigations

- **Risk: the `.decisions.json`-based authorization leg (Recommendation 5's third bullet) is the
  one piece of this design not already proven by a precedent test.** `push-consent-relay.md`'s
  analogous leg is proven by a live two-cycle test
  (`scripts/tests/test-orchestrate-build-dispatch.sh` Phase 12) specifically because it is
  *dangerous* there (the replay hazard) — the reasoning that it is safe here (no blanket
  prohibition analogous to `pr-prohibition.md`) is this report's own analysis, not something
  independently tested. **Mitigation**: during planning/implementation, add a parallel two-cycle
  test (cycle N records the authorization decision; cycle N+1's dispatch for the same task
  renders it under `## Prior Decisions` and the agent reads a scoped, single-estimate
  authorization rather than a standing blank-check) before relying on this leg in production. If
  that test surfaces a hazard (e.g., a recorded "$40 authorized" decision being misread by a later
  cycle as authorizing a *different*, larger spend for the same task), the mitigation is to scope
  the recorded decision text tightly (exact estimate + exact target, mirroring
  `push-consent-relay.md`'s "name the exact target" requirement) rather than abandoning the
  `.decisions.json` path.
- **Risk: the verification hook's "sees a build cost more than its expected cost" has no existing
  source of "expected cost" to compare against.** `solver-offload-estimate.sh` computes a range
  but needs `--target`/`--baseline-wall-seconds`, which the hook's fixed 5-argument signature does
  not supply directly. **Mitigation**: the hook script derives these from `task_dir`'s own
  artifacts (the completing agent's reported actual wall time, read from `.return-meta.json`) and
  the ledger's own named-target history, exactly as `solver-offload-estimate.sh` already does
  internally for its own break-even comparison — no new cross-process argument-passing is needed,
  only a new call site within the hook script itself.
- **Risk: the "declared set" could be hard-coded by mistake if an implementer forgets
  `routing_lookup_flat` is a *flat* (one-level) ladder, not the two-level `routing_lookup`.**
  `manifest-routing-lib.sh`'s own header comment is explicit that these are deliberately separate
  functions with different jq paths, and warns against "simplifying" one into the other.
  **Mitigation**: none needed beyond following that existing warning — cite it directly in the
  implementation plan.

## Context Extension Recommendations

- **Topic**: Lifecycle-hooks `verification` stage cost-comparison pattern.
- **Gap**: `creating-extensions.md`'s hook-schema documentation (cited from `CLAUDE.md`, not read
  in full during this research pass) does not appear to have a worked example of a verification
  hook that compares an actual-vs-expected cost/duration figure — `typescript`'s own verification
  hook is a type-check gate, not a cost comparison, so there is no existing worked pattern this
  task's hook can be modeled on beyond the generic `(task_number, task_type, task_dir,
  session_id, operation)` signature.
- **Recommendation**: once this task's verification hook is implemented, consider adding a short
  worked example to the lifecycle-hooks documentation showing a hook that reads
  `task_dir/.return-meta.json` for a reported duration and compares it against a domain-specific
  expectation — this is likely to recur for any future "did this cost more than expected"
  verification hook outside the solver extension.

## Appendix

### Search Queries / Commands Used

- `jq`-based enumeration of `.claude-extensions.json`'s loaded extensions and their `source_dir`s.
- `grep -n` across `orchestrate-build-dispatch.sh` for each of the six named Stage 3.5 outputs,
  followed by a targeted `Read` of lines 580–670 and 1340–1370.
- Full read of `manifest-routing-lib.sh` (`routing_lookup`, `routing_lookup_flat`,
  `routing_resolve_observers`, `routing_trace`).
- Full read of `solver/manifest.json`, `lean/manifest.json`, `typescript/manifest.json` (the
  live `hooks` object exemplar).
- `grep -n` across `skill-base.sh` for `hooks`/`verification`/`preflight`/`context_injection`/
  `postflight`, followed by a targeted read of the `EXTENSION HOOKS` block (lines ~130–284) and
  the `skill_validate_artifact` call site (lines ~768–812).
- Full read of `solver-offload-ledger.sh`, `solver-offload-estimate.sh`; header read of
  `solver-offload-guard-lib.sh`, `solver-offload-run.sh`.
- `grep -rniE "ceiling|authoriz|budget|standing|AskUserQuestion"` across
  `agent-system/extensions/solver/` (excluding `tests/`).
- Full read of `user-decision-contract.md` and `push-consent-relay.md`.
- `grep -n "ask_user|user_decision"` across `orchestrate-cycle-postflight.sh` and
  `skill-orchestrate/SKILL.md`.
- `jq`-based lookup of task 670's live `status`/`dependencies`/`file_scope` in `specs/state.json`.
- Full read of `cloud-offload.md` (the solver extension's own domain doc for the transport/cost
  model, confirming no existing ceiling/authorization concept there either).
- `grep -n "offload"` across both `solver-implementation-agent.md` and the `lean` extension's
  agent files (zero hits in both) — confirming no agent currently has offload awareness.
- `grep -n "\-\-lit\b"` in `commands/orchestrate.md` and `grep -n "lit_flag"` in
  `orchestrate-build-dispatch.sh` — confirming the three-point per-invocation-flag pattern to
  model the new ceiling-override flag on.

### References

- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` (Stage 3.5, lines ~453–665
  and ~1341–1366)
- `agent-system/extensions/core/scripts/lib/manifest-routing-lib.sh`
- `agent-system/extensions/core/scripts/skill-base.sh` (EXTENSION HOOKS block)
- `agent-system/extensions/core/context/standards/user-decision-contract.md`
- `agent-system/extensions/core/context/standards/push-consent-relay.md`
- `agent-system/extensions/solver/manifest.json`, `agent-system/extensions/lean/manifest.json`,
  `agent-system/extensions/typescript/manifest.json`
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh`,
  `solver-offload-estimate.sh`, `solver-offload-run.sh`
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`
- `agent-system/extensions/literature/context/project/literature/domain/format-decision.md`
  (decision-record precedent)
- `specs/state.json` (task 670 record)
