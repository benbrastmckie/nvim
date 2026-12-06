# Research Report: Task #761

**Task**: 761 - Slice invitation on a mature goal
**Started**: 2026-12-05T11:00:00Z
**Completed**: 2026-12-05T11:30:00Z
**Effort**: medium
**Dependencies**: 759 (structured goals with derived maturity, landed), 760 (maturity gate evidence check, landed)
**Sources/Inputs**:
- Source store: `agent-system/extensions/core/scripts/milestone-review-handoff.sh`, `scripts/orchestrate-conclusion-roadmap.sh`, `scripts/roadmap-integration.sh`, `scripts/check-gate-evidence.sh`, `scripts/check-working-tree-residue.sh`, `scripts/validate-state.sh`, `scripts/lib/milestone-maturity-lib.sh`, `scripts/lib/gate-evidence-lib.sh`, `scripts/tests/test-milestone-review-handoff.sh`
- Source store: `context/standards/repo-level-declarations.md`, `context/standards/orchestrator-runtime-files.md`, `context/schemas/state-schema.json`
- Git extension: `agent-system/extensions/git/commands/slice.md`
- Live data: `specs/state.json`, `specs/milestones/`, `check-gate-evidence.sh --json` run on live state
- Dependency artifacts: `specs/759_structured_goals_with_derived_maturity/summaries/01_structured-goals-derived-maturity-summary.md`
**Artifacts**: - `specs/761_slice_invitation_on_mature_goal/reports/01_slice-invitation-mature-goal.md`
**Standards**: `context/formats/report-format.md`, `context/formats/return-metadata-file.md`

## Executive Summary

- **The trigger predicate cannot be the one the roadmap renders.** `roadmap-integration.sh`'s
  `goal_render` derives goal maturity as "every resolved member milestone has
  `progress.status == "closed"`" (landed by 759, recorded as a deliberate decision). But the
  roadmap closing convention empties a closed milestone's `batches`: all 8 closed milestones in
  live `specs/state.json` declare **zero** batches today. At closed-based goal maturity every
  member therefore declares no `task_ids`, so a goal handoff built on that predicate is
  structurally incapable of listing a single member task — the whole substance of the existing
  handoff (per-task landing proofs) would be empty. This is exactly the vacuity failure D1's
  ruling already names at milestone grain.
- **The handoff must therefore fire on a second, separately-named predicate**: *goal
  review-readiness* = the goal declares ≥1 `milestone_ids`, every id resolves, and every resolved
  member is either `closed` **or** has ≥1 batch with every batch done (the same `b_done == b`
  condition `milestone-review-handoff.sh` already computes). This fires at the moment the last
  member's work finishes — while its batches still exist — and is never called "maturity", so
  759's rendered `Maturity` line is left untouched and un-contradicted.
- **`/slice` has no goal-grain entry point.** `commands/slice.md` STEP 1 resolves its candidate
  through `milestone_maturity_candidate` (the first *non-closed* milestone) and STEP 4 drafts one
  slice per *ready milestone*. There is no goal path in either step. A goal handoff's `/slice`
  line therefore invites a cut that still resolves at milestone grain; the goal handoff's own
  value is the consolidated scope and the carried gate verdicts, not a goal-shaped cut. Extending
  `/slice` is a separate, larger piece of work in another extension and is recommended as a
  follow-up, not folded in here.
- **Coexist, never supersede — and cite by path.** A goal's members prepare in earlier
  invocations than the goal does, so nothing can be suppressed retroactively. The duplicate rule
  that *is* implementable: exactly one `/slice` invitation is **printed** per pass (the goal's,
  when a goal prepared in that pass; otherwise each milestone's), while every state write and
  every drafted file is kept, and the goal handoff names each member handoff it consolidates by
  path. Live data supports this: all four closed members of `G1` (`M5`, `M8`, `M9`, `M10`) already
  have a `specs/milestones/<id>-review-handoff.md` on disk.
- **Carrying the verdict is cheap and must not become a gate.** The verdicts are available by
  sourcing `scripts/lib/gate-evidence-lib.sh` (whose own header requires consumers to source it
  rather than re-implement it) and evaluating only the goal plus its members — bounded at
  `1 + |milestone_ids|` probes instead of the CLI's whole-corpus fan-out at 30 s apiece. The
  non-gating property must stay *structural*: fetch verdicts only after the last `continue` in the
  per-entry loop, so no branch can consume them.
- **A `review` object on a goal needs a schema change.** `roadmapGoalEntry` is
  `additionalProperties: false` and has no `review` property; without adding one, the state the
  handoff writes is schema-invalid. The write must also guard on `type == "object"`, because
  `primary_goals` legitimately holds bare strings.

## Context & Scope

Researched: how to fire `milestone-review-handoff.sh`'s existing prepare-and-invite behaviour on a
goal's own maturity transition, reusing that script; whether a goal handoff supersedes or coexists
with its member milestones' handoffs; where a goal's drafted handoff lands; whether the goal
transition needs its own `review` object; and how to render (never gate on) the gate-evidence
verdict for the goal and each member.

Out of scope, and deliberately not re-derived: everything the dispatch lists under WHAT IS ALREADY
BUILT (the monotonic `none -> prepared` transition, integration-branch resolution and its three
fallbacks, per-task landing-proof listing, the drafted milestone handoff, the printed `/slice`
line, ruling R8's prepare-only posture, and the second scoped commit in
`orchestrate-conclusion-roadmap.sh` that lands the output). Also out of scope: 759's goal shape and
`goal_render`, and 760's three-state verdict library and advisory CLI — both read as given.

Edit target per `rules/source-store-deploy-boundary.md`: `agent-system/extensions/core/**`, then
redeploy via `deploy-headless.sh`. One file lives in a different extension
(`agent-system/extensions/git/commands/slice.md`) and this report recommends **not** touching it.

## Findings

### Codebase Patterns

**1. Goal maturity as landed by 759 is `closed`-based, and that was an explicit decision.**
`scripts/roadmap-integration.sh`'s `goal_render($ms)` computes
`n = milestone_ids | length`, `c = count of resolved members with .status == "closed"`, and
`$mature = ($n > 0 and $c == $n)`. A dangling id counts in `n`, never in `c` (D5); `n == 0` omits
the Maturity sub-bullet entirely (D4, the vacuity guard). 759's summary records the reasoning
verbatim: `milestone-maturity-lib.sh` was *deliberately not used* because "its predicate answers
'is this milestone ready to be cut into a slice' and is documented as deliberately weaker than
closed, so it would have made a goal mature while its milestones were merely
dispatched-and-done."

**2. Closing a milestone empties its batches, which is what makes the closed-based predicate
unusable as a handoff trigger.** Verified against live `specs/state.json`: every one of the 8
closed milestones (`M5`, `M6`, `M8`, `M9`, `M10`, `M11`, `M15`, `M16`) has a `batches` array of
length 0. `milestone-review-handoff.sh` builds its entire `## Tasks` section from
`t_ids = [$bs[].ids[]] | unique`, and its own `[ "$b" -eq 0 ] && continue` guard means a closed
milestone never prepares at all. A goal handoff triggered when *every* member is closed would
therefore have `t_ids` empty for every member and could list nothing. This is the same vacuity
argument `context/standards/repo-level-declarations.md` already makes under "What 'ready' means
here (D1's ruling)" and again under the gate-evidence record's ground 1 ("any signal derived from
members goes undecidable exactly when the entry becomes most complete").

**3. The milestone handoff fires strictly before closing, and closing is a separate manual act.**
Live evidence: `M5` has `review.updated: 2026-11-24` with `progress.closed: 2026-11-30`; `M9` is
`2026-11-26` / `2026-11-25`; `M10` is `2026-11-29` / `2026-11-30`. No milestone in live state has
ever reached `review.state` beyond `prepared` — the enum values `in_review`, `changes_requested`,
`approved`, `merged` are declared in the schema and unused in practice. With
`integration_branch: master`, work lands directly on the integration branch and a slice is a
**retrospective review request over already-landed commits**, not a merge gate.

**4. `/slice` resolves only at milestone grain.** `agent-system/extensions/git/commands/slice.md`
STEP 1 sources `lib/milestone-maturity-lib.sh` and calls `milestone_maturity_candidate` (first
`roadmap_milestones` entry whose `progress.status` is not `closed`), then
`milestone_maturity_evaluate` on it. STEP 4 enumerates `roadmap_milestones` in array order,
includes each milestone `milestone_maturity_evaluate` returns `ready` for (stopping at the first
`refuse`), and declares exactly one slice per included milestone with `paths` from
`milestone_maturity_member_file_scope`. There is no `primary_goals` read anywhere in the file.
Consequence: at closed-based goal maturity, `milestone_maturity_candidate` necessarily resolves to
a milestone *outside* the goal (the goal's members are all closed and thus skipped), so a bare
`/slice` line in a closed-based goal handoff would actively mis-route the operator.

**5. `roadmapGoalEntry` has no `review` property and forbids additional ones.**
`context/schemas/state-schema.json`'s `roadmapGoalEntry` declares `id`, `title`, `aim`, `gate`,
`milestone_ids`, `gate_evidence` with `"additionalProperties": false`. The milestone-side `review`
object (`required: ["state"]`; `state` enum `none|prepared|in_review|changes_requested|approved|
merged`; optional `ref`, `request`, `updated`; `additionalProperties: false`) is the shape to
mirror. `scripts/validate-state.sh`'s Check 13 goal clauses (j)-(n) check id/title/aim/gate/
`milestone_ids` only and never inspect `review` on either layer, so Check 13 needs no new clause.

**6. Firing once requires persisted state; it cannot be derived.** The review-readiness condition,
once true, stays true, so a derived-only trigger would re-fire on every conclusion stage. The
milestone side solves this with the monotonic `review.state != "none" -> continue` guard. A goal
needs the same persisted marker, hence finding 5's schema change. Note also that `state-write.sh`
takes a jq expression, so the write is
`(.primary_goals[] | select(type == "object" and .id == $gid)).review = {...}`; the
`type == "object"` guard is required because `primary_goals` legitimately holds bare strings
(`roadmap-integration.sh`'s `$pg` filter and `gate-evidence-lib.sh`'s `_gel_load_entries` both
guard the same way) and `select(.id == ...)` against a string aborts the jq program.

**7. Gate verdicts are consumable two ways, with very different cost.** 760's
`check-gate-evidence.sh --json` emits one `{id, kind, verdict, reason, probes_run, probes_failed,
clause_segments, failing_clauses}` object per entry on stdout with every diagnostic on stderr, and
exits 0 unconditionally. Verified live: 25 entries (4 goals `G1`-`G4`, 21 milestones), census
`met=0 unmet=0 cannot_determine=25`, `G4`'s reason `no_gate` and all others
`no_authored_evidence`. The CLI evaluates **every** entry, each probe bounded by
`GATE_EVIDENCE_TIMEOUT_SECONDS=30`. Alternatively `scripts/lib/gate-evidence-lib.sh` exports
`gate_evidence_entries` and `gate_evidence_evaluate` and its header states that consumers "MUST
source this file, never re-implement any part of its algorithm" — sourcing allows evaluating only
the goal plus its members. Test fixtures get the lib for free (the suite already does
`cp -r lib/. $d/.claude/scripts/lib/`); the CLI would need its own install line.

**8. The gate-evidence advisory block's non-gating guarantee is positional, and this task puts
verdicts upstream of it.** `orchestrate-conclusion-roadmap.sh`'s third advisory block sits *after*
the `milestone-review-handoff.sh` block precisely so that "by the time a verdict is reported, the
decision it might otherwise have influenced is already made and committed, so it cannot gate that
transition even in principle." Fetching verdicts inside the handoff script moves them upstream of
the transition and dissolves that positional guarantee **for the handoff script itself**. The
replacement must also be structural, not prose: see Recommendation 5.

**9. The no-push assertion is a static grep over the handoff script, so it covers added goal code
automatically — with two sharp edges.** `scripts/tests/test-milestone-review-handoff.sh` Case 10
greps `$HANDOFF` for `\bgit[[:space:]]+push\b|git-push-granted\.sh|\bgh[[:space:]]+(pr|api)\b|
\bglab[[:space:]]+mr\b`, filtering only lines matching `^[0-9]*:#` (a comment at column 0) and the
literal `NEVER CALLS`. An **indented** comment inside the loop body mentioning `git push` would
trip it. A second static check forbids any occurrence of `review-stack-prepare`, `review.ref`,
`/please push`, or `/merge --stack` — so the goal `review` object must not write a `ref` field.

**10. Residue classification is anchored to `specs/milestones/`, and goal/milestone ids can
collide.** `scripts/check-working-tree-residue.sh` classifies Class B via
`^specs/milestones/[^/]+-review-handoff\.md$` plus a whole-untracked-directory case for
`specs/milestones/`, and lists `milestones` in `DURABLE_TRACKED_SHAPES`. A file at
`specs/goals/G1-review-handoff.md` would be unclassified residue noise at every conclusion stage
until four touchpoints are extended (the regex, the untracked-dir case,
`DURABLE_TRACKED_SHAPES`, and the Class Table row in
`context/standards/orchestrator-runtime-files.md`, plus the Class B row in
`context/standards/working-tree-residue-disposition.md`). Putting goal handoffs at
`specs/milestones/<goal_id>-review-handoff.md` needs zero changes but is unsafe: the schema
constrains goal ids to be unique within `primary_goals` and milestone ids unique within
`roadmap_milestones`, with **no cross-layer uniqueness constraint**, so a goal authored with id
`M4` would silently overwrite milestone `M4`'s handoff.

**11. Live goal membership, and the degradation cases it already exhibits.**
`G1` -> `M5, M9, M10, M8, M4` (four closed, `M4` active with 3 batches);
`G2` -> `M15, M6, M17` (two closed, `M17` active);
`G3` -> `M23` (planned, 2 batches);
`G4` -> no `milestone_ids` and no `gate` (759's recorded vacuity-guard case; also the only
`no_gate` verdict in the live census). Twelve milestones (`M2`, `M7`, `M11`, `M12`, `M13`, `M14`,
`M16`, `M18`, `M19`, `M20`, `M21`, `M22`) are named by no goal at all — the "milestone maturing
alone" case is the common one, not the exception. Notably `M15` is `closed` with
`review.state: "none"` and has **no** handoff file on disk: a member that closed without ever
preparing leaves work that a goal handoff can neither list (batches emptied) nor cite (no member
handoff). `specs/milestones/` currently holds 7 files (`M5`, `M6`, `M8`, `M9`, `M10`, `M11`,
`M16`); `M5` and `M9` are untracked (prepared before the commit wiring existed) — live Class B
residue, not this task's defect.

### External Resources

None consulted. The question is entirely internal to this repository's roadmap layer, its
decision records, and the git extension's `/slice` contract; no external documentation bears on
it, and no web search was run.

## Decisions

- **D1 — The handoff trigger is a new, separately-named predicate, not 759's rendered maturity.**
  Name it *goal review-readiness*; never call it maturity in code, prose, or output. Grounds: at
  759's closed-based maturity every member's batches are emptied (Finding 2), making a handoff
  structurally unable to list any task; `repo-level-declarations.md`'s own D1 ruling already
  settled the identical question at milestone grain with the identical two arguments (a cut
  precedes closing; closing empties members and makes the member clause vacuous). This does not
  overturn 759's decision, which governs what the roadmap *renders*; `goal_render` is untouched.
  The divergence is disclosed rather than hidden: the roadmap can read "3/4 milestones closed"
  while a goal handoff exists, and the handoff's own text must say why.
- **D2 — Member review-readiness is `closed OR (b >= 1 AND b_done == b)`.** The `closed` disjunct
  is required, not a convenience: without it a goal with any already-closed member (today: `G1`,
  `G2`) could never be review-ready, because closing emptied that member's batches and `b >= 1`
  fails forever.
- **D3 — Coexist, never supersede.** A goal's members prepare in strictly earlier conclusion
  stages than the goal does, so retroactive suppression is impossible. The implementable
  duplicate rule governs what is **printed**, not what is written: exactly one `/slice` invitation
  per pass. Every member's `review.state` write and drafted file is kept.
- **D4 — The goal handoff cites member handoffs by path for work it cannot list.** A closed
  member's tasks are unlistable; its own handoff file is the durable record of them. All four of
  `G1`'s closed members have that file on disk today, so the rule is live-verifiable rather than
  aspirational.
- **D5 — The `/slice` line is kept, with its grain stated.** Removing it would break the one
  behaviour the task names (invite a slice); printing it bare would imply a goal-grain cut that
  does not exist. It is printed with one sentence saying `/slice` resolves at milestone grain.
- **D6 — Verdicts are obtained by sourcing `gate-evidence-lib.sh`, not by shelling out to the
  `--json` CLI.** The dispatch names the `--json` stream as the intended consumption path, and it
  is declined for one measured reason: the CLI evaluates all 25 live entries at up to 30 s each,
  whereas the handoff renders at most `1 + |milestone_ids|` (today ≤ 6). The library's own header
  requires consumers to source it. The `--json` stream remains the operator-facing path and is
  unchanged.
- **D7 — `specs/goals/<goal_id>-review-handoff.md` is the landing path**, with the four-plus-one
  residue/documentation touchpoints extended. `specs/milestones/<goal_id>-...` is rejected on a
  concrete hazard, not on taste: no cross-layer id-uniqueness constraint exists, so a goal id
  colliding with a milestone id would silently overwrite that milestone's handoff.
- **D8 — The goal gets its own `review` object**, mirroring `roadmapMilestoneEntry.review` minus
  `ref`. Deriving the fired/not-fired fact from member review states cannot distinguish "the goal
  handoff already fired" from "its members prepared", and the condition is monotonic, so a derived
  trigger would re-fire every conclusion stage.

## Recommendations

1. **Schema first.** Add a `review` property to `roadmapGoalEntry` in
   `context/schemas/state-schema.json`, mirroring `roadmapMilestoneEntry.review` (`required:
   ["state"]`, the same six-value `state` enum, optional `request` and `updated`,
   `additionalProperties: false`). Omit `ref` — the handoff test's static check forbids any
   `review.ref` occurrence in the script, and no goal-level ref exists. Without this the handoff's
   own state write is schema-invalid under `additionalProperties: false`.

2. **Extend `milestone-review-handoff.sh` in place, as a second loop after the milestone loop.**
   Derive a `goals_json` array in one `jq` pass alongside the existing `DERIVE_JQ` — per goal:
   `id`, `review_state`, `milestone_ids`, and per resolved member its `id`, `status`, `b`,
   `b_done`, `t_ids`, `review_state`. Skip bare-string `primary_goals` items via
   `select(type == "object")`. Apply the guards in this order (each a `continue`, mirroring the
   milestone loop's own ladder): no `milestone_ids` or empty -> skip (D4 vacuity guard, which `G4`
   exercises on live data); any id resolving to no milestone -> skip (consistent with 759's D5,
   where a dangling id never counts toward maturity); any member not review-ready per D2 -> skip;
   `review.state != "none"` -> skip. Reuse `resolve_integration_branch`, `proof_for_task` and
   `task_review_line` unchanged over the union of the live (non-empty) members' `t_ids`.

3. **Draft `specs/goals/<goal_id>-review-handoff.md`** with sections: a `## Tasks` list built from
   the live members' `t_ids` via the existing `task_review_line`; a `## Member Milestones` table of
   each member's id, review-ready reason (`closed` or `b_done/b`), its own `review.state`, and its
   gate verdict; a `## Gate Verdicts` block carrying the goal's own verdict plus the goal `gate`
   prose; a `## Already Prepared` list citing each member's existing
   `specs/milestones/<id>-review-handoff.md` by path, and naming explicitly any member that is
   closed with `review.state: "none"` and no handoff file (live case: `G2`'s member `M15`), so the
   gap is disclosed rather than silently omitted; and a `## Next Step` block carrying the `/slice`
   line plus the prepare-only statement and the grain sentence from D5.

4. **Extend the stdout contract additively.** Emit `PREPARED: specs/goals/<gid>-review-handoff.md`
   on the same channel, in the same `PREPARED: ` form, only after the goal's `state-write.sh` call
   succeeds. `orchestrate-conclusion-roadmap.sh`'s `grep '^PREPARED: '` then picks goal paths up
   with **no change to that script at all** — the second scoped commit already names every parsed
   path plus `specs/state.json`. Verify this claim rather than assume it: that script's existing
   Case H test asserts the commit names *exactly* `specs/milestones/M1-review-handoff.md` and
   `specs/state.json`, so a goal path appearing in a mixed pass must be added to that expectation.

5. **Keep non-gating structural, not prose-borne.** Evaluate gate verdicts only **after** the last
   `continue` in the goal loop body (i.e. after every skip decision and after the
   integration-branch resolution), so no branch can consume a verdict. Add a static test asserting
   no `continue`/`return`/`exit` appears between the verdict-fetch call and the end of the loop
   body, and add one behavioural fixture per verdict (`met`, `unmet`, `cannot-determine`) asserting
   the handoff is prepared and `review.state` becomes `prepared` in all three. Leave
   `orchestrate-conclusion-roadmap.sh`'s third advisory block exactly where it is — its positional
   guarantee still holds for the milestone path and for the advisory report.

6. **State the one printed invitation per pass.** Track goal-prepared ids within the invocation; a
   milestone prepared in the same pass that is a member of a goal prepared in that pass emits its
   banner and `/slice` line to stderr suppressed, replaced by one line naming the goal handoff that
   carries it. The goal's own banner prints the single `/slice` line. The milestone's state write
   and drafted file are unaffected. Write this rule down in
   `context/standards/repo-level-declarations.md` beside the maturity-predicate section, including
   the acknowledgement that invitations printed in earlier invocations cannot be un-printed and
   that the goal handoff's `## Already Prepared` section is the mitigation.

7. **Teach the residue classifier and the runtime-files record about `specs/goals/`.** In
   `check-working-tree-residue.sh`: widen the Class B regex to
   `^specs/(milestones|goals)/[^/]+-review-handoff\.md$`, add the whole-untracked-directory case
   for `specs/goals/`, and add `"goals"` to `DURABLE_TRACKED_SHAPES`. Add a Class Table row to
   `context/standards/orchestrator-runtime-files.md` mirroring the existing
   `specs/milestones/{mid}-review-handoff.md` row, and a matching note to
   `context/standards/working-tree-residue-disposition.md`'s Class B disposition.

8. **Fixtures (the four DONE WHEN cases) go in `test-milestone-review-handoff.sh`**, extending
   `make_fixture_repo` to accept a `primary_goals` block. The existing harness already copies the
   whole `lib/` directory into the sandbox, so `gate-evidence-lib.sh` arrives free; probes can be
   literally `true` and `false` to pin `met` and `unmet`, and an omitted `gate_evidence` pins
   `cannot-determine` (`no_authored_evidence`). The four cases: (a) goal review-ready with all
   gates met; (b) with a member gate `unmet` — assert the handoff is still prepared and the verdict
   is rendered; (c) with a gate `cannot-determine` — same assertion; (d) a milestone reaching
   `b_done == b` with no goal naming it — assert byte-unchanged existing behaviour, which is the
   common live case (12 of 21 milestones). Add a fifth guarding D4: a goal with no `milestone_ids`
   (the live `G4` shape) prepares nothing.

9. **Do not extend `/slice`; file it as a follow-up.** A goal-grain `/slice` path would need a
   `goal_maturity_*` sibling in `milestone-maturity-lib.sh`, a goal branch in `slice.md` STEP 1 and
   STEP 4, and a goal-level `file_scope` union. That is a separate task in a different extension
   and nothing in DONE WHEN requires it.

10. **Grep new `+` lines before the final redeploy** for the `no longer`/`previously`/`formerly`
    phrasing family and for task-number references: both rules are advisory prose under
    `agent-system/**` with no write-time hook (a recorded prior finding), and the goal/milestone
    divergence this task documents is exactly the kind of text that attracts "previously" phrasing.

## Risks & Mitigations

- **Risk: the two goal predicates get confused, and someone "fixes" the divergence by unifying
  them.** A future reader seeing a goal handoff prepared while the roadmap says "3/4 milestones
  closed" may read it as a bug. *Mitigation*: never use the word "maturity" for the trigger; write
  D1's grounds (batches are emptied at close, and `repo-level-declarations.md`'s own D1 already
  ruled this way at milestone grain) into both the script header and the standards file, with the
  live figure (8 of 8 closed milestones declare zero batches).

- **Risk: the operator reads the goal `/slice` line as a goal-grain cut and gets a milestone-grain
  slice.** *Mitigation*: D5's one explicit sentence in the handoff's `## Next Step`, plus
  Recommendation 9's follow-up task so the gap is recorded rather than tacitly tolerated.

- **Risk: the gate verdict quietly becomes a gate.** Once verdicts are in hand inside the handoff,
  one `if [ "$verdict" != met ]; then continue; fi` would promote an explicitly advisory check to
  blocking — the exact failure `repo-level-declarations.md` names as worse than the one the check
  exists to surface. *Mitigation*: Recommendation 5's post-last-`continue` placement plus the
  static no-branch test; the behavioural `unmet`/`cannot-determine` fixtures are the second line.

- **Risk: probe execution doubles at the conclusion stage.** The third advisory block already runs
  every entry's probes; the handoff will re-run the goal's and its members'. *Mitigation*: D6
  bounds it to `1 + |milestone_ids|` (≤ 6 today) under the lib's own 30 s cap; no caching is
  introduced, and the duplication is disclosed in the script header rather than hidden. A shared
  verdict cache is a legitimate later optimisation, not a prerequisite.

- **Risk: the no-push static assertion fails on new comment text.** Finding 9's filter only drops
  comments at column 0. *Mitigation*: keep every new comment mentioning a push-shaped command at
  column 0 in the header, never indented inside the loop body; run
  `test-milestone-review-handoff.sh` before the final redeploy.

- **Risk: a goal handoff lists nothing useful because most members closed long ago.** Live `G1`
  would list only `M4`'s tasks. *Mitigation*: this is inherent to the data, not to the design;
  Recommendation 3's `## Already Prepared` section converts it from a silent gap into a stated one,
  and names the `M15`-shaped case where even the citation is unavailable.

- **Risk: `test-orchestrate-conclusion-roadmap.sh` Case H breaks.** Its exact-set assertion on the
  second commit's paths does not anticipate a goal path. *Mitigation*: Recommendation 4 already
  flags it; treat it as an expected, planned test update rather than a surprise.

- **Risk: `/roadmap` clobbers the new goal `review` field.** `roadmap-agent` owns `primary_goals`
  authoring. *Mitigation*: check `agents/roadmap-agent.md`'s goal-authoring guidance during
  implementation and add a preserve-`review` instruction if it rewrites goal objects wholesale —
  this was not verified in this pass and is flagged as an implementation-time check, not a
  settled finding.

## Context Extension Recommendations

- **Topic**: the goal layer's two distinct predicates (rendered maturity vs. review-readiness).
  **Gap**: `context/standards/repo-level-declarations.md` documents "The Maturity Predicate" at
  milestone grain and "The Gate-Evidence Check", but nothing documents the goal layer's own
  predicates or the reason they differ.
  **Recommendation**: add a "The Goal Review-Readiness Predicate" section beside the existing
  maturity-predicate section, carrying D1-D8 above and the one-printed-invitation rule.

- **Topic**: `/slice` has no goal-grain entry point.
  **Gap**: nothing in `context/` states that `/slice` resolves only through
  `milestone_maturity_candidate`, so the limitation has to be rediscovered by reading
  `slice.md`.
  **Recommendation**: state it in the same new section, with a pointer to the follow-up task
  Recommendation 9 proposes.

## Appendix

### Commands run

- `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh <task_dir> 16 761` -> `FRESH`
- `jq -c '.primary_goals' specs/state.json`
- `jq -c '.roadmap_milestones | map({id, review, progress, nb: (.batches|length), gate_evidence})' specs/state.json`
- `bash agent-system/extensions/core/scripts/check-gate-evidence.sh --json` -> 25 entries,
  `met=0 unmet=0 cannot_determine=25`
- `git check-ignore -v specs/milestones/M5-review-handoff.md specs/state.json` -> not ignored
- `ls specs/milestones/` -> 7 files; `git log --oneline -3 -- specs/milestones/` -> three
  `orchestrate conclusion: milestone review handoff` commits

### Files read

- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` (full, 332 lines)
- `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh` (header + lines 325-472)
- `agent-system/extensions/core/scripts/roadmap-integration.sh` (lines 205-300, 370-410)
- `agent-system/extensions/core/scripts/check-gate-evidence.sh` (full)
- `agent-system/extensions/core/scripts/lib/gate-evidence-lib.sh` (lines 1-120)
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` (full)
- `agent-system/extensions/core/scripts/check-working-tree-residue.sh` (lines 131-165, 247-295)
- `agent-system/extensions/core/scripts/validate-state.sh` (Check 13, lines 1221-1396)
- `agent-system/extensions/core/context/schemas/state-schema.json` (`roadmapGoalEntry`,
  `roadmapMilestoneEntry`)
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` (lines 390-535)
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` (Class Table,
  review-handoff row)
- `agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` (lines 1-120,
  Case 10)
- `agent-system/extensions/git/commands/slice.md` (STEP 1, STEP 4 greps)
- `specs/759_structured_goals_with_derived_maturity/summaries/01_structured-goals-derived-maturity-summary.md`

### Enumeration completeness

The counts in this report were derived mechanically, not transcribed. "8 closed milestones, all
with zero batches" and "12 milestones named by no goal" come from the single
`jq -c '.roadmap_milestones | map({id, review, progress, nb: (.batches|length), ...})'` read whose
full output was inspected, cross-checked against the differently-shaped
`check-gate-evidence.sh --json` run (21 milestone entries, 4 goal entries, 25 total) — the two
agree on the milestone roster. The "7 files in `specs/milestones/`" figure is a direct `ls`. The
claim that `slice.md` contains no `primary_goals` read rests on a grep for
`milestone|roadmap|review.state|handoff|primary_goal|goal` over that file, whose full hit list was
inspected; it is a negative over one file, not over the git extension as a whole.
