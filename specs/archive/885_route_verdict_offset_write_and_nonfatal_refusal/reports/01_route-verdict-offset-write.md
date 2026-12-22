# Research Report: Route Verdict Offset Write and Nonfatal Refusal

**Task**: Route verdict offset write and nonfatal refusal
**Started**: 2026-12-16T00:00:00Z
**Completed**: 2026-12-16T00:00:00Z
**Effort**: investigation + design decision, no code change
**Dependencies**: None
**Sources/Inputs**: Codebase read (agent-system/extensions/core), no web search needed
**Artifacts**:
- `specs/885_route_verdict_offset_write_and_nonfatal_refusal/reports/01_route-verdict-offset-write.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The wrong-set validator for a route verdict already exists in two places: the closed
  vocabulary library `scripts/lib/route-verdict-vocabulary.sh` and its two live consumers,
  `scripts/update-task-status.sh` (hard, fatal) and `scripts/validate-return-meta.sh` Check 7
  (advisory, never gated on). Neither runs at the one point that actually matters: the single
  mechanical chokepoint between the agent's write and the state-write call.
- `skill-base.sh`'s `skill_postflight_update` function is that chokepoint — verified by direct
  grep to be the **sole** call site in the entire extension that ever forwards
  `--route-verdict`/`--dispatch-seq` to `update-task-status.sh`. It already reads `next` off
  `.return-meta.json` at two sites and forwards it verbatim, with no membership check of its own.
- The actual defect is structural, not a missing check: `update-task-status.sh`'s wrong-set
  rejection (`scripts/update-task-status.sh:599-602`) fires inside its eager flag-parsing
  section, which runs — and can `exit 1` — entirely before the script's main status-transition
  write logic is ever reached. A single call therefore couples two independent concerns
  (persisting advisory routing metadata, and recording that a phase finished) such that a
  failure in the first silently vetoes the second, with no write of either happening.
- Recommended fix: have `skill_postflight_update` pre-validate `next` against the same shared
  vocabulary library *before* building `_rv_args`, at both of its two existing read sites. On a
  wrong-set (or otherwise malformed) verdict: log a named, non-blocking warning, record a
  `RETURN_META_SCHEMA_VIOLATION` defect for durable visibility, and omit `--route-verdict`/
  `--dispatch-seq` entirely from the call it makes. The status-transition call then proceeds on
  its own, unconditionally. This is "validate at write time" realized at the one surface that is
  mechanically guaranteed to run on every postflight call, independent of agent compliance.
- `update-task-status.sh`'s own wrong-set check should be left exactly as is (do not weaken it,
  and do not restructure its control flow) — it remains the correct backstop for any other,
  currently-nonexistent caller, and today it is never exercised in the live path once the
  upstream fix lands, since the sole caller no longer forwards a bad value.
- The report's "second observation" (an agent rewriting `.return-meta.json` after postflight
  already read and committed it) is an instance of an already-named hazard class
  (`context/patterns/dispatch-report-not-termination.md`'s "late write inside a consumer's
  window"), not a new gap this task needs to close. Once the coupling above is fixed, a late
  rewrite of just `next` has nothing costly left to repair — see Findings for the full argument.

## Context & Scope

The task names a real incident: a research dispatch wrote `next.verdict="full_plan"` (not a
member of the five-value research-round set), `skill-base.sh` forwarded it verbatim,
`update-task-status.sh` correctly refused it, and the refusal took the `researching ->
researched` status transition down with it even though the report and `.return-meta.json` had
already committed cleanly. Scope, per the dispatch:

1. Validate a route verdict against its own round set at write time, naming the owning surface.
2. Decide what a refused verdict does to the status transition traveling with it in the same
   call.
3. Do not weaken the wrong-set rule itself.

This report investigates the existing code to answer (1) and (2) as a design decision, backed by
direct reads of the vocabulary library, both of its current consumers, and the one real call
path between an agent's write and the state-write layer. No code was changed; this is a research
round only.

## Findings

### The vocabulary library and its two existing consumers

`agent-system/extensions/core/scripts/lib/route-verdict-vocabulary.sh` is the single sourced
anchor for both closed sets (`ROUTE_VERDICT_RESEARCH_VALUES`, five members;
`ROUTE_VERDICT_PLAN_VALUES`, six members), the three-member creation-time narrowing, the
`hold_until` condition-kind vocabulary, and the membership predicates
(`is_route_verdict_value_for_phase`, `route_verdict_hold_condition_shape_ok`,
`route_verdict_children_shape_ok`). It is already correctly built — this task does not need to
touch it, and scope item 3 forbids weakening it.

Two scripts already source it:

- **`scripts/update-task-status.sh`** (`:386-409` sources the library; `:562-626` is the
  `--route-verdict` validation block). This is a **fatal** gate: `:599-602` calls
  `is_route_verdict_value_for_phase` and, on a wrong-set value, prints the exact message the
  real incident produced and runs `exit 1`.
- **`scripts/validate-return-meta.sh`** ("Check 7", `:392-501`). This is an **advisory** gate: it
  runs the identical membership check against a `.return-meta.json` file on disk and logs
  `log_fail`, but nothing in the live lifecycle branches on this check's result. The one call
  site that runs this script automatically
  (`orchestrate-cycle-postflight.sh:671`, "WORK (l): return-meta schema probe") is explicitly,
  deliberately filtered to `partial_progress`-specific `[FAIL]` lines only (`:657-668`'s own
  comment states this is intentional, to avoid reintroducing a since-resolved false-positive
  class) — Check 7's own output is read by nothing. No agent contract (general-research-agent.md,
  planner-agent.md, reviser-agent.md) instructs the dispatched agent to run this validator on its
  own output before returning; every mention of `validate-return-meta.sh` in those three files is
  descriptive ("this would be rejected by..."), never an executable self-check instruction.

So the wrong-set rule is checked in exactly one place that actually fires in the live system
today: `update-task-status.sh`'s fatal gate — and by the time execution reaches that gate, it is
too late to avoid collateral damage, for the structural reason below.

### Why the fatal gate takes the status transition down with it

`update-task-status.sh`'s argument section (`--route-verdict` validation included) is pure
flag-parsing-and-shape-checking; it runs unconditionally, in sequence, before any state-write
call. The main status-transition write logic (the `jq_filter`/`state-write.sh` invocation that
actually moves `researching -> researched`, etc.) sits far below, after this section completes
cleanly. A single invocation of `update-task-status.sh postflight <task> <status> <session>
--route-verdict=<bad> --dispatch-seq=<n>` therefore has two outcomes baked into one
all-or-nothing call: either both the route-verdict write AND the status-transition write land,
or — on a bad verdict — **neither** does, because `exit 1` fires before the status-transition
logic is ever reached. This reproduces the incident exactly: the report/`.return-meta.json` had
already committed (a separate, earlier write by the dispatched agent itself, unaffected), but the
state.json status field never advanced, because the one call responsible for advancing it never
got past its own upfront argument validation.

### `skill-base.sh` is the sole forwarding call site (verified, not assumed)

`grep -rln -- "--route-verdict" scripts/*.sh` across the whole extension returns exactly three
files: `update-task-status.sh` (the consumer), `state-write.sh` (a **different**, unrelated flag,
`--route-verdict-creation`, used only by task-creation sites for the three-member creation-time
set — out of scope here), and `skill-base.sh`. Inside `skill-base.sh`,
`skill_postflight_update`'s `researched|planned|implemented` case arm (`:1167-1188`) and its
`needs_research` case arm (`:1223-1248`) are the only two places that read `.next` off
`.return-meta.json` and build `_rv_args=(--route-verdict=... --dispatch-seq=...)`. A third file,
`orchestrate-cycle-postflight.sh`, documents at `:2341-2351` (a "live-inspection finding, not a
second implementation") that it never calls `update-task-status.sh` directly for any of these
status arms — it always delegates to `skill_postflight_update`. There is therefore exactly one
mechanical gate between an agent's `.next` write and the fatal validation inside
`update-task-status.sh`, and it currently performs zero validation of its own: it reads the raw
JSON and forwards it verbatim, with a check only for the companion `dispatch_seq` field being
present (`:1179-1186`, `:1232-1243` — and on that failure, it already degrades non-fatally: a
`WARNING` is printed and route-verdict forwarding is skipped, while the call proceeds. This is
the existing degrade-not-abort precedent for a *malformed* companion field; the wrong-set case
has no equivalent treatment today).

`skill-base.sh` already establishes the right architectural pattern elsewhere in this exact
function, for a different field: both `_fsa_args` (file-scope) and `_rq_args`
(research-questions) are built by reading an agent-authored JSON value off `.return-meta.json`
and silently degrading to "omit the flag" when the value is absent or the wrong JSON type
(`:1140-1142`, `:1217-1219` — `jq -c '.proposed_file_scope // [] | if (type == "array") then .
else [] end'`). `skill-base.sh` is already the layer that decides, per optional agent-authored
field, whether a value is trustworthy enough to forward — the route-verdict read sites are the
one place in this same function that skip that step.

### Recommendation: validate-before-forward in `skill_postflight_update`

Add a wrong-set (and full shape: non-empty `rationale`, `evidence` is an array, `hold_until`
requires a well-formed `condition`) pre-check at both `_rv_args` construction sites, sourcing
`route-verdict-vocabulary.sh` with the same deploy-tree-first/source-store-fallback resolution
`skill-base.sh` already uses for `status-vocabulary.sh` (`:460-468`, `:1092-1100` — guarded by
`declare -F ... >/dev/null 2>&1` before calling). The phase argument for
`is_route_verdict_value_for_phase` is derived exactly the way `update-task-status.sh` itself
derives `ROUTE_VERDICT_PHASE` (`:577-584`): `operation == "research"` -> `"research"`;
`operation == "plan"` or the literal `needs_research` arm -> `"plan"`. This duplicates no
judgment call — it mirrors the downstream script's own derivation so the two surfaces can never
disagree about which set applies.

On failure of this pre-check:
- Log a named, non-blocking warning (matching the existing `WARNING: [skill-base] ...`
  convention at `:1184`/`:1240`) stating the wrong-set rule and the writing surface
  (`skill-base.sh`'s own route-verdict forward site), not merely "malformed."
- Record a `RETURN_META_SCHEMA_VIOLATION` defect via `system-defect-record.sh` for durable
  visibility — this is the existing defect class `orchestrate-cycle-postflight.sh`'s own schema
  probe already uses for a `.return-meta.json` shape violation (`:676-683`), so no new class is
  needed. This call must itself be non-blocking (`|| echo "Note: ... failed (non-fatal)"`,
  matching every other such call site in this file) — a failure to *record* the defect must never
  become a second way to lose the status transition.
- Leave `_rv_args` empty. Do not set it to any placeholder; an empty `_rv_args` is already the
  established "nothing to forward" shape this function uses elsewhere.
- Proceed to the existing `update-task-status.sh postflight ...` call with `_rv_args` empty. The
  status-transition write and the (now validated-or-omitted) route-verdict write become two
  independently-outcome-determined concerns of the *same* call, rather than one outcome gating
  the other.

This is "write-time" validation in the sense the dispatch's scope item 1 asks for: it runs
synchronously, once, immediately downstream of the agent's own write, on every single postflight
invocation, with no dependence on the dispatched agent choosing to self-check. It is also the
minimal-diff fix: it touches one function, reuses the one existing shared library, and changes no
existing passing test's observable behavior (see Recommendations for the new coverage needed).

### Why not the other two candidate surfaces

The dispatch names three candidates explicitly. The return-metadata *contract*
(`context/formats/return-metadata-file.md` / `context/contracts/route-verdict.md`) is prose: it
already states the wrong-set rule correctly, but prose enforces nothing by itself — the incident
happened with the contract fully documented and unchanged. A validator *the agent runs* (i.e.,
the dispatched LLM agent invoking `validate-return-meta.sh` on its own output before finishing)
depends on the agent choosing to do so; no agent file currently instructs this as an executable
step, and even if one did, an LLM-authored self-check is advisory by construction — it can be
skipped, misremembered, or run against a stale copy, and still leaves the exact same fatal
coupling downstream of it untouched for any dispatch that omits the step. `skill-base.sh` is the
only one of the three that is mechanical, shell-level code that executes identically on every
postflight call regardless of what the dispatched agent did or didn't do, and it is already
provably the sole forwarding chokepoint between the agent's write and the fatal gate.

### Scope item 2: should the two concerns ever be split into two calls?

No — keeping them in one call to `update-task-status.sh` is the right shape, and the fix above
does not change that. Splitting the route-verdict write and the status-transition write into two
separate script invocations would trade one hazard for another: a crash or interruption between
the two calls would leave state.json with a transition recorded but no verdict (tolerable — the
verdict is documented as advisory metadata) or, worse, a verdict recorded against a task whose
status transition never happened (re-introducing a variant of the exact defect this task exists
to fix, just inverted). `update-task-status.sh`'s own write section already treats
`route_verdict`/`route_verdict_history` and the status mutation as part of one `jq_filter`
applied under one `state-write.sh` mutex (`:1785-1803` — the route-verdict append-plus-trim
"rides along" in the same filter as the status write, per that section's own comment). That
atomicity is worth keeping. The decision this report records is: the two concerns **stay
coupled in one call**, and the caller (`skill-base.sh`) is responsible for only ever including
`--route-verdict` when it is already known-good — exactly what the pre-check above guarantees.
`update-task-status.sh`'s own fatal `exit 1` on a wrong-set value is therefore retained
unchanged as the correct behavior for the hypothetical case where some future second caller
passes it a bad value directly: in that case, the one call responsible for persisting a
verdict is *also* the one responsible for the status write it was asked to make, and refusing
the whole call is a defensible, conservative default for a caller behaving incorrectly (as
opposed to the actual, current, sole caller, which will no longer behave incorrectly after the
fix). Restructuring `update-task-status.sh`'s own internal control flow to decouple the two
writes was considered and is **not recommended**: it would touch a script with twenty-plus
existing route-verdict-specific test cases (`scripts/tests/test-update-task-status.sh`, Case 21
a-n) for no live-path benefit, since the sole caller never again submits a bad value once fixed
upstream.

### The "second observation": a post-postflight-read rewrite of `.return-meta.json`

The dispatch separately notes that the file was later observed to read `"phased_plan"`, implying
the dispatched agent rewrote `.return-meta.json` *after* postflight had already read and
committed against the earlier, bad value. This is not a new hazard class needing new machinery:
it is a direct instance of the pattern already named and documented in
`context/patterns/dispatch-report-not-termination.md` — "a dispatched agent reported a result"
is never equivalent to "that agent's process has terminated"; a woken or still-live predecessor
can continue writing files after a consumer (here, postflight) has already read and acted on an
earlier state of the same file. That document's own named Instance 1 ("late handoff write inside
the successor's dispatch window") is structurally the same shape applied to
`.orchestrator-handoff.json`; this incident is the same shape applied to `.return-meta.json`.

The existing, already-adopted mitigation for this class is the Dispatch Freshness Precheck
(`context/contracts/dispatch-freshness-precheck.md`, `orchestrate-check-dispatch-fresh.sh`) —
every dispatch, including a resumed/woken one, is instructed to run it "before anything else"
and treat a `SUPERSEDED` verdict as a no-op that writes nothing further. (This research dispatch
itself ran that exact check before performing any other action, per its own dispatch file.) A
late rewrite that bypassed this check would be a compliance gap in that existing mechanism, not
evidence that a new mechanism is needed here.

More importantly, once the fix above lands, the late rewrite stops being costly even in
principle: postflight's *status*-transition write already happened correctly on the first pass
(because it is no longer gated on the verdict's own validity), so there is nothing left for a
later rewrite to "repair" except the advisory `next`/`route_verdict` field itself — and a stale
write to that field, never re-read by any later process (postflight runs once per dispatch; a
second write after that point is simply never consumed), is inert. Scope item 1's question ("is
validation at write time sufficient despite a possible post-read rewrite?") is answered yes: the
rewrite can no longer cost a status transition, because the status transition is no longer
entangled with the field the rewrite is trying to fix.

### Generated/Derived Companion Surfaces

None identified. This task's anticipated edit (a conditional pre-check inside one existing
function in `scripts/skill-base.sh`, reusing an existing library) touches no generator, no
rendered/derived file, and no companion surface that regenerates from it. `specs/TODO.md` is
generated from `specs/state.json` by `generate-todo.sh`, as always, but that relationship is
unaffected by this change — it does not alter `state.json`'s schema, only which calls populate
one of its existing optional fields.

## Decisions

- The owning surface for write-time route-verdict validation is `skill-base.sh`'s
  `skill_postflight_update` function, at its two existing `.next`-read sites — not the prose
  contract, and not a self-check the dispatched agent is trusted to run.
- The route-verdict write and the status-transition write stay coupled in one call to
  `update-task-status.sh`; `update-task-status.sh`'s existing fatal wrong-set gate is retained
  unchanged as the correct backstop for a hypothetical non-`skill-base.sh` caller, not weakened
  and not restructured.
- A refused/malformed verdict degrades to "omit `--route-verdict`/`--dispatch-seq` from this
  call" at the `skill-base.sh` layer, paired with a non-blocking warning and a
  `RETURN_META_SCHEMA_VIOLATION` defect record for visibility — never a silent drop and never a
  fatal abort of the status-transition call.
- The "post-read rewrite" observation is treated as an instance of the already-documented
  woken-predecessor hazard class, addressed by the existing Dispatch Freshness Precheck
  machinery, not as a new mechanism this task must build.

## Recommendations

- Implement the pre-check described in Findings inside `skill_postflight_update`'s two `_rv_args`
  construction sites in `scripts/skill-base.sh`, reusing
  `scripts/lib/route-verdict-vocabulary.sh`'s `is_route_verdict_value_for_phase` (and, for the
  `hold_until` case, `route_verdict_hold_condition_shape_ok`) exactly as
  `update-task-status.sh` already does, so the two surfaces can never diverge in which set they
  check against.
- Add the `RETURN_META_SCHEMA_VIOLATION` defect-record call as a new, non-blocking step inside
  the same two sites, modeled on the existing call at `orchestrate-cycle-postflight.sh:676-683`
  (same defect class, same non-fatal `||` guard, same `--dispatched-agent`/`--attributed-path`
  precedence).
- Write a new regression test in `scripts/tests/test-skill-base-lifecycle.sh` (not
  `test-update-task-status.sh`, whose existing Case 21 a-n already correctly exercise
  `update-task-status.sh` in isolation and should not change) that: (a) stages a
  `.return-meta.json` carrying an off-set `next.verdict` (e.g. the real incident's
  `"full_plan"`) alongside a target status that should transition cleanly (e.g.
  `researched`), (b) asserts the resulting `specs/state.json` status DID advance to the target
  status despite the bad verdict, and (c) asserts no `route_verdict`/`route_verdict_history`
  entry was written for that bad value. This test fails against the current behavior (the status
  stays unchanged because the whole `update-task-status.sh` call aborts) and should pass once the
  pre-check above lands — directly satisfying the dispatch's "a test covers both, failing against
  current behaviour before the fix" requirement.
- Do not modify `scripts/update-task-status.sh`'s validation control flow, and do not add a
  second `--route-verdict`-forwarding call site anywhere else; `skill-base.sh` remains the single
  owning surface.
- As a documentation-only follow-up (optional, not required to meet this task's own DONE WHEN
  bar): name the "`.return-meta.json` is read exactly once by postflight" invariant explicitly
  somewhere in `context/formats/return-metadata-file.md`, since it is presently implicit and
  this task's own investigation needed to re-derive it from call-site behavior rather than from
  any stated rule.

## Risks & Mitigations

- **Risk**: a future second caller forwards `--route-verdict` to `update-task-status.sh` without
  going through `skill-base.sh`'s pre-check, reintroducing the coupling hazard.
  **Mitigation**: `update-task-status.sh`'s own fatal gate is deliberately retained, so such a
  caller still fails loudly and visibly (its own status-transition write is also refused) rather
  than silently corrupting state — the same conservative behavior this report found and is
  choosing not to disturb. A future caller inheriting that same hazard is expected to adopt the
  same pre-check pattern, not to lean on a weakened downstream gate.
- **Risk**: the new defect-record call introduces its own failure mode (e.g., a recursive defect
  while recording a defect). **Mitigation**: model the call exactly on the existing
  `orchestrate-cycle-postflight.sh:676-683` precedent, which already handles this
  (`system-defect-record.sh` itself guards against recursion per its own documented exit code 2),
  and keep the call non-blocking so a failure here never escalates into a second way to lose the
  status transition.
- **Risk**: the new regression test could be written against `update-task-status.sh` directly
  (mirroring Case 21g's shape) rather than against `skill-base.sh`'s forwarding wrapper, which
  would pass trivially without the fix because `update-task-status.sh`'s own behavior is not
  changing. **Mitigation**: the plan/implementation phase should anchor the new test at
  `skill_postflight_update` specifically (via a fixture `.return-meta.json` and a call into
  `skill-base.sh`, not a direct `update-task-status.sh` invocation), matching
  `test-skill-base-lifecycle.sh`'s existing fixture style rather than
  `test-update-task-status.sh`'s direct-flag style.

## Context Extension Recommendations

- **Topic**: `.return-meta.json` single-read lifecycle.
- **Gap**: nowhere does `context/formats/return-metadata-file.md` (or `skill-base.sh`'s own
  comments) state explicitly that postflight reads this file exactly once, synchronously, and
  that any later write to it by a resumed/woken dispatch is never re-ingested. This report had to
  re-derive that fact from call-site behavior rather than from a documented rule.
- **Recommendation**: add a short, explicitly-named subsection to `return-metadata-file.md`
  stating this invariant and cross-referencing `context/patterns/dispatch-report-not-termination.md`
  as the general hazard class it is an instance of, so a future investigator does not need to
  re-derive it from scratch the way this report did.

## Appendix

- Searches/greps used: `grep -rln -- "--route-verdict" scripts/*.sh` (established the single
  forwarding call site); `grep -n "route.verdict" scripts/skill-base.sh`,
  `scripts/update-task-status.sh`, `scripts/validate-return-meta.sh`,
  `scripts/orchestrate-cycle-postflight.sh`; direct reads of
  `context/contracts/route-verdict.md`, `scripts/lib/route-verdict-vocabulary.sh`,
  `scripts/update-task-status.sh:386-674`, `scripts/skill-base.sh:1100-1360`,
  `scripts/orchestrate-cycle-postflight.sh:630-710` and `:2320-2360`,
  `context/patterns/dispatch-report-not-termination.md`,
  `scripts/tests/test-update-task-status.sh` Case 21 (a-n).
- `.claude-extensions.json` resolved `core`'s `source_dir` to
  `agent-system/extensions/core` — every path above is under that tree, never the deployed
  `.claude/**` mirror, per `rules/source-store-deploy-boundary.md`.
