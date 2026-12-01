# Research Report: Task #539

**Task**: 539 - State the precedence and snapshot-prerequisite rules for a lean plan's pinned Challenge block
**Started**: 2026-12-01T16:45:21Z
**Completed**: 2026-12-01T17:30:00Z
**Effort**: low
**Dependencies**: Task 399 (serialization)
**Sources/Inputs**: Codebase (lean extension source store, core source store), `specs/state.json`, git history
**Artifacts**: specs/539_lean_plan_challenge_block_authoring_contract/reports/01_plan_challenge_block_authoring_contract.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The ONE RESEARCH NOTE is already resolved and already landed: `challenge-snapshot.md`'s
  exit-`71` row already names "no manifest found at the expected path" (confirmed line-for-line
  against the script's own `exit 71` at the no-manifest-under-`--check` site). This was added by
  an unrelated, already-merged change to the same row, not by this record. No further edit is
  needed to satisfy that note — it should be reported as confirmed-and-pre-existing, not
  re-authored.
- Item 3's "open question for research" — whether the planner side needs a code change so the
  plan-phase snapshot obligation has an executor — has a concrete, decisive answer: **no code
  change is needed.** The `lean-challenge-observe` post-task observer already runs the snapshot
  automatically, with no `--force`, at the exact moment a lean4 task's persisted status is
  `planned` (read by `orchestrate-cycle-postflight.sh` strictly after the plan phase's own
  status-transition write, strictly before any further transition). This is wired through
  `manifest.json`'s `observers` block and is `/orchestrate`'s own built-in plan-phase carrier —
  the "whoever produces the plan" obligation item 3 asks for is already discharged structurally,
  not merely in prose, for every `/orchestrate`-driven lean4 plan cycle. The one real gap is the
  already-documented `/orchestrate`-only reach (a `/revise`-produced plan gets no automatic
  snapshot from this seam).
- Items 1 and 2/3's substantive guidance genuinely does not exist yet anywhere in the two owning
  files (confirmed by targeted grep: no hits for precedence/order-contradiction language in
  `plan-compliance.md`, no hits for a plan-phase obligation or "defective" framing in
  `challenge-snapshot.md`).
- The open siting question (core `plan-format.md` vs. the lean extension) resolves in favor of
  the cheaper option named in the dispatch: keep all substantive guidance inside the two
  lean-extension files, and add exactly one new pointer sentence to core's `plan-format.md`'s
  existing `## Lean Challenge Statements` section for item 1 only. Item 2/3's guidance needs no
  new core pointer — `plan-format.md` already carries a "see `challenge-snapshot.md` for the
  full design record" sentence that already reaches the corrected content once it lands there.
  `plan-format.md` carries heavy, unrelated file-scope overlap from eleven other `not_started`
  tasks, so the recommended core-side footprint is kept to that single sentence.

## Context & Scope

Researched whether and where to land two/three plan-authoring contract gaps affecting a lean
plan's pinned `## Lean Challenge Statements` block: (1) a Verification criterion that can
contradict the pinned block's declaration order, (2) `--check` named in a phase whose plan never
scheduled the prerequisite snapshot, and (3) item 2's own first remedy branch being unattainable
as originally stated (no implementation-plan step can ever take the snapshot, by construction of
the status gate). Scope was read-only: codebase exploration of the lean extension's two owning
files, the snapshot script's own exit-code and status-gate logic, the observer registration and
its postflight call site, core's `plan-format.md`, and a `state.json` scan for file-scope
collision risk on the one core file in play. No file was edited; this is the research phase only.

## Findings

### Codebase Patterns

**Exit-71 research note — already resolved, pre-existing.**
`agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` line 220's
`71` row already reads: "...OR (in `--check` mode) no manifest found at the expected path, or
the pinned trust anchor at the manifest's recorded commit SHA is unreadable from the target
project's git history". `git log -p` on that line shows it was introduced by a commit titled
"record every ruling, and correct the two now-false header claims" — an unrelated, already-landed
change, not an artifact of this record. The script's own no-manifest site
(`agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh`, the `--check`-mode manifest
read) does exit `71` with "no manifest found at $manifest_path -- run the snapshot (without
--check) first", matching the documented row exactly. **Conclusion: this research note requires
no further edit** — it is already true of the file as it stands.

**Items 1 and 2/3's guidance does not exist yet.** Targeted search of both owning files for
precedence/order-contradiction language (`precedence`, `pinned block wins`, `order-dependent`,
`contradicts`/`contradicting`) and for plan-phase-obligation/defective-step language
(`defective`, `plan-phase obligation`, `before the plan's status leaves`, `DEFECTIVE`) returned
zero matches in either `plan-compliance.md` or `challenge-snapshot.md`. Both items are genuine
gaps, not already-landed prose this record would be duplicating.

**The plan-phase obligation already has a working executor.** Three pieces of evidence, read
together, settle item 3's open research question:

1. `agent-system/extensions/lean/manifest.json` registers `lean-challenge-observe` under
   `observers`, keyed `task_type: lean4`, `timeout_seconds: 120`.
2. `agent-system/extensions/lean/scripts/lean-challenge-observe.sh`'s own header states its
   status-discrimination contract explicitly: at `resting_status == planned` it invokes the
   snapshot script with no `--force` ("the one plan-cycle resting status the exit-`73` status
   gate already admits"); at any implement-side resting status it invokes `--check` instead.
   This script is always advisory (exit 0 in live mode regardless of the underlying snapshot
   outcome) and never mutates task status.
3. `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`'s WORK (n) block reads
   `persisted_status` from `specs/state.json` and passes it verbatim to
   `run-task-observers.sh --status "$persisted_status"`. The read happens strictly after every
   per-dispatch status-transition write for that cycle has already landed (the file's own
   ordering-guarantee comment is explicit: "deliberately sited AFTER WORK (m)... Do not move this
   block earlier... for any reason"). For a plan-phase dispatch, `persisted_status` at this point
   is `planned` — the task's status has not yet advanced to `implementing`.

   Together this means: for every lean4 task whose plan phase runs through `/orchestrate`, the
   Challenge snapshot is taken automatically, with no `--force`, at the exact moment status is
   `planned`, as a structural side effect of the plan phase's own postflight — before any
   implementation-phase dispatch (and therefore before any implementation-plan task) ever runs.
   **No plan-authoring or planner-agent code change is needed for `/orchestrate`-driven plans.**
   `challenge-snapshot.md`'s existing "`/orchestrate`-only reach" paragraph already documents the
   one real residual gap correctly: a lean4 plan produced by `/revise` or any other dispatch
   outside `/orchestrate`'s own cycle gets no snapshot from this seam, and must therefore not name
   `--check` unless some other explicit, manual invocation took the snapshot before status left
   `planned`.

**The measured item-3 failure is explained exactly by this finding.** The second measured run's
Phase 1 task — "take the snapshot so `--check` is available to later phases" — was written as an
*implementation*-plan step. By the time any implementation-plan phase executes, status has
already advanced to `implementing` (the plan phase's own postflight, including the automatic
observer snapshot described above, already ran and completed before the implement dispatch even
started). The step was therefore not merely difficult but structurally unreachable, exactly as
item 3's "THE REASON IS STRUCTURAL AND MECHANICAL" paragraph already states — and the automatic
observer mechanism is precisely why no implementation-plan step was ever needed to begin with.

**Status-gate vocabulary, confirmed against the script directly** (for citation in the corrected
guidance): pre-implementation statuses admitted without `--force` are
`not_started researching researched planning planned` (`PRE_IMPLEMENTATION_STATUSES` constant);
any other status is refused with exit `73`, message "snapshot refused -- task {N}'s status is
'{status}' (past 'planned')".

**File-scope collision risk on core's `plan-format.md`.** A `state.json` scan
(`jq` query selecting any `active_projects[]` entry whose `file_scope` contains a path matching
`plan-format.md`) returned eleven `not_started` tasks already claiming this file: 509, 516, 548,
566, 575, 579, 588, 593, 594, 595, 596 (search pattern: substring match on `file_scope[]` array
entries containing `"plan-format.md"`; not independently cross-checked with a second pattern,
since the result only informs a siting recommendation and is not asserted as a load-bearing
completeness claim). This confirms the dispatch's own claim that "several core paths are claimed
by other open records" and supports keeping any core-side edit for this record to the smallest
possible footprint.

**`plan-compliance.md` is not index-entry-discoverable; it is a path-glob rule only.** The
dispatch itself notes "`rules/plan-compliance.md` is a rule and has no index entry, so it needs
none." Rules load via the harness's native `paths:` frontmatter glob match against a *touched or
referenced* file path — `plan-compliance.md`'s glob is `**/*.lean`. A planner-agent dispatch that
only writes/edits the plan's own markdown file, without touching any `.lean` source (the common
case for a greenfield theorem with no existing declaration to read), has no guaranteed path by
which this rule's content reaches it. By contrast, `challenge-snapshot.md` is deliberately not
exposed this way either (it is index-gated to `lean-implementation-agent`/`lean-research-agent`
only, per its `index-entries.json` entry's `agents` list — `planner-agent` is absent from that
list) — but core's `plan-format.md` *already* carries a direct, working pointer into it: the
existing `## Lean Challenge Statements` section's sentence "a downstream tool
(`lean-challenge-snapshot.sh` — see `context/project/lean4/domain/challenge-snapshot.md` for the
full design record) can turn a plan into a trusted, immutable Challenge module *before* the
implementation agent runs" is read by every planner-agent authoring that section, and will reach
item 2/3's corrected content once it lands in the design record — no new core edit is needed for
item 2/3 specifically. No equivalent existing pointer exists today from `plan-format.md` into
`plan-compliance.md`'s Statement Fidelity section, which is the gap relevant to item 1.

### External Resources

Not applicable — this is a closed-corpus, codebase-internal authoring-contract task with no
external library or documentation dependency.

## Recommendations

1. **Item 1 siting**: land the substantive precedence rule and authoring prohibition in
   `agent-system/extensions/lean/rules/plan-compliance.md`'s existing "Statement Fidelity"
   section, as a new paragraph placed after the existing "When a plan carries a `## Lean
   Challenge Statements` section..." paragraph (which governs *signature* fidelity) and before
   the existing "Mechanical check" paragraph (which is specifically about the `--check` tool and
   is orthogonal to order). Suggested shape, stated as two separately checkable conditions per
   the dispatch's acceptance item (1):
   - **(a) Precedence**: when a plan's own Verification prose and its pinned
     `## Lean Challenge Statements` block disagree about declaration order (or anything else the
     block fixes), the pinned block wins, because the block is pinned before implementation and
     immutable by design thereafter, while a Verification criterion is ordinary plan prose —
     exactly the asymmetry this section's existing immutability rule for signatures already
     rests on, applied to order.
   - **(b) Authoring prohibition**: a plan author who pins a Challenge block MUST NOT then write
     an order-dependent Verification criterion ("precedes", "follows", "checked by line number")
     whose required order differs from the block's own declaration order.
   - **Divergence-occurs-anyway behavior**: resolve in favor of the pinned block and record the
     divergence rather than silently choosing either prose.

2. **Item 1 core pointer (recommended, not required by the mechanism, but recommended for
   discoverability)**: add exactly one new sentence to core's `plan-format.md`'s existing
   `## Lean Challenge Statements` section, pointing to `plan-compliance.md`'s Statement Fidelity
   section for the rule that an order-dependent Verification criterion must agree with this
   section's own declaration order. This is the "cheaper option" the dispatch names explicitly as
   acceptable — substantive content stays in the lean extension, core carries only a pointer —
   and does **not** constitute "relocating" the item to a core home under acceptance item (9),
   since the rule's home remains the lean extension. **Before making this edit**, widen
   `file_scope` via `update-task-status.sh ... --file-scope-add='["agent-system/extensions/core/context/formats/plan-format.md"]'`
   per the dispatch's own instruction, given the eleven-task collision list found above; this is
   an implementation-phase action, not a research-phase one.
   - If the implementer judges even this one-line core edit is not worth the file-scope
     widening and collision-surface exposure, omitting it is also acceptable per the dispatch's
     own "cheaper option" framing — `plan-compliance.md`'s `**/*.lean` path-glob still reaches a
     planner-agent dispatch that reads any existing `.lean` declaration while authoring the
     block, which is the common case for a non-greenfield theorem.

3. **Item 2/3 siting**: land the corrected, combined rule in
   `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`, as a new
   subsection placed immediately after the existing "## Producing and Consuming Call Sites"
   section (which already documents the observer's `planned`-status producing call site and the
   `/orchestrate`-only reach limitation this corrected rule depends on). No new core pointer is
   needed — the existing `## Lean Challenge Statements` section sentence already reaches this
   design record. Suggested content, incorporating the finding above that the obligation already
   has a working executor:
   - State the two branches: if any phase's Verification names `--check`, the manifest must
     already exist before the task's status leaves `planned`; otherwise the plan must not name
     `--check` at all.
   - State that under `/orchestrate`, the first branch is discharged automatically by the
     producing call site documented above — a plan author neither needs to, nor should, write a
     plan or implementation task to take the snapshot.
   - State the residual gap plainly: outside `/orchestrate`'s own cycle (a `/revise`-produced
     plan, or any other dispatch path), no automatic snapshot occurs, and `--check` must not be
     named unless some other explicit action took the snapshot before status left `planned`.
   - State explicitly, with the exit code and the pre-implementation status set, that a plan
     scheduling the snapshot as one of its own phase tasks is DEFECTIVE: by the time any
     implementation-phase task executes, status has already advanced past `planned`
     (`not_started`, `researching`, `researched`, `planning`, `planned` are the only statuses the
     status gate admits without `--force`), so the step is unreachable by construction and will
     refuse with exit `73`.
   - State the implementer's sanctioned fallback for either case where `--check` cannot run:
     `--force` MUST NOT be used (a forced manifest produced after implementation has started
     certifies nothing about what the implementation agent actually saw); fall back instead to a
     declaration-by-declaration diff of the implemented declarations against the plan's own
     pinned `## Lean Challenge Statements` block, with the same advisory standing as `--check`.

4. **No change recommended to the exit-`71` row** — already correct; this record's completion
   summary should state the research note as "confirmed, already satisfied" rather than silently
   treating it as closed-by-this-record.

5. **No change recommended to `lean-challenge-snapshot.sh`, `lean-challenge-observe.sh`, or
   `manifest.json`'s observer registration** — all three already implement the behavior the
   corrected guidance describes; this record's entire deliverable is documentation.

## Decisions

- The exit-71 research note is treated as independently confirmed and already satisfied by prior,
  unrelated work — not re-landed by this record.
- Item 3's "whether the planner side also needs a change" question is resolved: **no**. The
  existing `lean-challenge-observe` / `orchestrate-cycle-postflight.sh` seam already serves as the
  plan-phase carrier for every `/orchestrate`-driven lean4 plan. This should be stated plainly in
  the eventual plan/implementation completion summary per the dispatch's own instruction to raise
  this finding rather than silently absorb it.
- The siting recommendation favors the lowest-footprint core touch available: zero new core
  content for item 2/3 (an existing pointer already suffices), and at most one new pointer
  sentence for item 1, explicitly framed as the dispatch's own sanctioned "cheaper option" rather
  than a relocation requiring the full raise-and-widen procedure acceptance item (9) describes for
  a genuine relocation.
- Planner-agent.md was considered as an alternative core home and rejected as a recommendation:
  it is a large, process-oriented agent-behavior file with no existing Lean-Challenge-specific
  anchor comparable to `plan-format.md`'s already-present `## Lean Challenge Statements` section,
  so any addition there would need to invent a new anchor rather than extend an existing one.

## Risks & Mitigations

- **Risk**: a one-line edit to core's `plan-format.md` still requires widening `file_scope` and
  touches a file eleven other open tasks already claim, creating nonzero merge/collision
  surface. **Mitigation**: keep the edit to a single additive sentence inside an existing
  section (not a restructure), and recommend the file-scope widening happen immediately before
  that specific write, per the dispatch's own instruction, rather than bundled with unrelated
  work.
- **Risk**: a future reader could mistake the "no change needed on the planner side" finding as
  license to silently drop item 3's prose-obligation requirement. **Mitigation**: this report and
  the Decisions section above state the finding explicitly so the plan/implementation phase
  raises it visibly (per the dispatch's own acceptance item (10) wording) rather than treating it
  as a non-event.
- **Risk**: the `/orchestrate`-only reach gap (no automatic snapshot for a `/revise`-produced
  plan) is a genuine, currently-uncovered case that the corrected guidance only documents rather
  than closes. **Mitigation**: explicitly out of scope per the dispatch ("Do NOT change
  `lean-challenge-snapshot.sh`, its status gate or its exit codes"); the guidance's job is to make
  the existing behavior legible to a plan author, not to extend the mechanism's reach.

## Context Extension Recommendations

- **Topic**: cross-reference discoverability between core's `plan-format.md` and the lean
  extension's authoring rules.
- **Gap**: `plan-format.md`'s `## Lean Challenge Statements` section already points into
  `challenge-snapshot.md` for the snapshot mechanism, but no equivalent pointer exists today into
  `plan-compliance.md`'s Statement Fidelity section for signature/order fidelity — the two
  lean-extension files that jointly own this material are asymmetrically reachable from core.
- **Recommendation**: the one-line pointer addition recommended above for item 1 closes this
  specific asymmetry; no broader context-file restructuring is warranted by this record alone.

## Appendix

### Search queries / commands used

```
bash .claude/scripts/orchestrate-check-dispatch-fresh.sh \
  "/home/benjamin/.config/nvim/specs/539_lean_plan_challenge_block_authoring_contract" 7 539
jq -r '.active_projects[] | select(.project_number==539)' specs/state.json
grep -n "exit 71\|exit 73\|no manifest found\|status.*planned\|CHECK_MODE\|--check" \
  agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh
grep -n "^| \`71\`" agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md
git log --oneline -5 -- agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md
git log -p -3 -- agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md \
  | grep -n "no manifest found at the expected path"
grep -n "precedence\|pinned block wins\|order-dependent\|contradicts\|contradicting" \
  agent-system/extensions/lean/rules/plan-compliance.md \
  agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md
grep -n "defective\|plan-phase obligation\|before the plan's status leaves\|DEFECTIVE" \
  agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md
jq -r '.entries[] | select(.path | contains("challenge-snapshot"))' \
  agent-system/extensions/lean/index-entries.json
grep -n "plan-compliance\|challenge-snapshot\|Lean Challenge Statements\|lean4" \
  agent-system/extensions/core/agents/planner-agent.md
jq -r '.active_projects[] | select(.file_scope != null) | select(.file_scope[] | contains("plan-format.md")) | "\(.project_number) \(.status)"' \
  specs/state.json
grep -n "lean-challenge-observe\|observers" agent-system/extensions/lean/manifest.json
sed -n '2860,2900p' agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh
```

### Files read in full or substantial part

- `agent-system/extensions/lean/rules/plan-compliance.md`
- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`
- `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` (exit-code header, status
  gate, `--check` manifest-read site)
- `agent-system/extensions/lean/scripts/lean-challenge-observe.sh` (header/contract)
- `agent-system/extensions/lean/manifest.json` (observers block)
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` (WORK (n) observer
  invocation block)
- `agent-system/extensions/core/context/formats/plan-format.md` (`## Lean Challenge Statements`
  section and surrounding `## Verification Tiers` structure)
- `agent-system/extensions/core/agents/planner-agent.md` (context-discovery wiring check)
- `agent-system/extensions/lean/index-entries.json` (challenge-snapshot.md entry)
- `specs/state.json` (task 539's own record; file-scope collision scan)
