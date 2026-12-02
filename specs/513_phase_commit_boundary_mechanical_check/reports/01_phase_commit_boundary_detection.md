# Research Report: Task #513

- **Task**: 513 - Mechanically detect a plan phase that closed without its own commit
- **Started**: 2026-12-02T00:00:00Z
- **Completed**: 2026-12-02T00:00:00Z
- **Effort**: ~2 hours
- **Dependencies**: 418, 446, 449, 479 — all four are now archived/`[COMPLETED]`. None of their
  landed changes touched `scripts/skill-base.sh`'s `skill_corroborate_phase_counts` function body,
  `scripts/tests/test-corroborate-phase-counts.sh`'s fixture set, or
  `context/contracts/phase-closure.md`'s "Marker/commit synchrony is bidirectional" section in a
  way that conflicts with this task's own planned edit — the territory overlap that justified the
  dependency edges has already resolved by both predecessors reaching a terminal state. No
  re-declaration is needed; the edges remain satisfied as-is.
- **Artifacts**: reports/01_phase_commit_boundary_detection.md
- **Standards**: report-format.md, subagent-return.md

## Executive Summary

- The gap is real and measured: `skill_corroborate_phase_counts` (`scripts/skill-base.sh`) counts
  conforming phase headings and their status markers from a plan file only — it never reads git
  history, and no script anywhere in this source store cross-checks a phase heading's marker
  against the existence of that phase's own commit.
- A superseding ruling (recorded in `specs/decisions/commit-layer-cluster-ordering.md`, carried
  verbatim into this dispatch's description) changes the deliverable's shape from two detectors
  to **one**: a single phase-existence-plus-branch-target detector, parameterized by an
  expected ref (default `HEAD`), because both questions are answered by the same `git log` query
  over the same subject lines.
- The cheapest, lowest-blast-radius siting is inside `skill_corroborate_phase_counts` itself
  (option (a) from the dispatch), reusing the existing phase-heading scan and the existing
  commit-attribution message-key convention, and emitting the new finding through the function's
  existing stderr diagnostic channel plus a `system-defect-record.sh` call — **not** through a
  new field on its single stdout line — so no edit to any `orchestrate-cycle-postflight.sh` call
  site is required to surface it.
- Matching must be **subject-only**, obtained via `git log --format=%s` and a local regex test,
  never via `git log --grep` as the sole decision — `--grep` searches the full commit message
  body by default, and a squash-landing commit that lists several phases in its body would match
  falsely under `--grep` alone.
- One concrete false-positive source is real and narrow: a repository whose entire `specs/` tree
  is gitignored (`specs_tree_is_gitignored`, `scripts/lib/specs-ignore-lib.sh`) can hit
  `git-commit-scoped.sh`'s V13 "all-ignored" exit (code 8) for a phase-closing commit if even the
  plan file itself is untracked, producing no commit at all by design. The check must consult
  that same predicate and skip (not refuse) for that one posture; a merely *partly* gitignored
  `specs/` tree does not trigger this, because the plan file — always a positive pathspec on the
  closing commit — is essentially never itself gitignored under a partial posture.
- Coverage is Shape 1 (declared, message-visible coalescing) and Shape 2 (undeclared: a marker
  promoted with no matching commit at all, or a wrong-branch commit) together, from one detector;
  no uncovered shape is left implied.

## Context & Scope

This is a research dispatch for a `meta` task whose deliverable is a **detection** mechanism, not
a change to the one-commit-per-phase rule itself (`context/standards/git-staging-scope.md`'s
`### implement` section: "A plan phase closes with exactly one commit") and not a change to
`context/contracts/phase-closure.md`'s existing bidirectional marker/commit synchrony rules
(promotion-on-commit, no-promotion-without-evidence). Scope is bounded by the dispatch file's
NON-GOALS: no rule change, no history rewrite, no issue-log backfill, no change to the
`[PARTIAL]`/`[BLOCKED]` machinery, and no ownership of the adjacent generated-surface
regeneration question (owned elsewhere).

The dispatch file carries a superseding addendum (`RE-MEASURED AND RULED`, dated after the
original description and traceable to `specs/decisions/commit-layer-cluster-ordering.md`,
Judgment 3) that narrows and sharpens the deliverable: **one** detector covering both commit
existence and commit branch target, with four stated design requirements (expected-ref parameter,
pre-squash timing, subject-only matching, and a gitignored-`specs/`-only exemption). This report
treats that addendum as the authoritative, current scope rather than the original "to be decided"
framing in the body above it, and the two are consistent — the addendum resolves an open question
the original description explicitly left open ("(b) ... If research concludes a call-site edit
there is unavoidable ...").

Research covered: reading the existing phase-heading-parsing and commit-attribution
infrastructure this task's file_scope sits beside; confirming the current (post-predecessor)
state of the three declared files; re-deriving the recurrence measurement in the consumer
repository and taking a parallel measurement in this source-store repository; and designing the
detector's algorithm, siting, and false-positive mitigations against that infrastructure.

## Findings

### Codebase Patterns

- **`skill_corroborate_phase_counts`** (`scripts/skill-base.sh`, current body read in full) sources
  `scripts/lib/phase-heading-patterns.sh` and counts `PHASE_HEADING_ERE` matches
  (`^### Phase [0-9]+(\.[0-9]+)?:`) against `PHASE_HEADING_DONE_ERE` matches
  (closed markers: `COMPLETED` or `COMPLETED WITH EXCLUSIONS`) in the plan file passed to it. It
  never shells out to `git log` and never reads a commit. Its sole purpose today is to corroborate
  a handoff's own `phases_completed`/`phases_total` claim against the plan's own markers — a
  different axis entirely from "does a commit exist for this phase."
- **`commit_subject_is_attributed` / `commit_attribution_count`**
  (`scripts/lib/commit-attribution-lib.sh`) already implement the message-key convention this
  task needs (`^task {N}([ :])`, extended-regex `git log --grep`), but for a different question
  ("did *any* commit for this task land in a dispatch window," used by the stall-suspected
  detector) and with a **fail-open-toward-counting** posture that is the opposite of what a
  commit-*existence* check needs (fail-open toward counting is correct for "was anything
  committed at all"; it is wrong for "does phase P specifically have its own commit," which needs
  a positive match on phase number, not an absence-of-denial).
  `commit_attribution_count` also uses `git log --grep` as its selection mechanism, which the
  cluster-ordering ruling specifically flags as unsafe for subject-only matching, since `--grep`
  searches the whole message (subject and body) by default — this existing function inherits that
  same exposure (a body-only match on an unrelated commit would be counted), but it has never been
  the subject of a false-positive report because its fail-open direction happens to tolerate the
  resulting over-count.
- **`phase_marker_of`** (`scripts/lib/phase-heading-patterns.sh`) already resolves a single
  phase's current marker from a plan file by number, handling the `3` vs `31` anchoring correctly.
  This is the natural per-phase marker lookup the new detector's enumeration loop should reuse,
  rather than re-deriving a phase-number-to-marker map inline.
- **`scripts/lib/specs-ignore-lib.sh`** exports `specs_tree_is_gitignored` (whole-`specs/`-tree
  boolean, `git check-ignore -q -- specs`) and `path_is_gitignored` (per-path). `git-commit-scoped.sh`
  consults these for its V13 classification: exit `8` when every positive pathspec in a commit
  attempt is gitignored (no commit created at all), exit `9` when some subset is dropped but a
  commit still lands. `git-commit-phase.sh` (the sanctioned per-phase commit wrapper) invokes
  `git-commit-scoped.sh` internally, so a phase-closing commit attempt can in principle hit exit 8.
- **The sanctioned commit-message grammar** (`git-staging-scope.md`'s "Commit-Message Marker
  Convention and Attribution" subsection, and `rules/git-workflow.md`) has exactly two phase-scoped
  shapes: `task {N} phase {P}: {phase_name}` (the one closing commit a phase owes) and
  `task {N} phase {P}.{O}: {objective_description}` (a mandatory per-objective green-substep
  commit, which does **not** close the phase and must not be mistaken for the closing commit).
  The coalesced, non-conforming shape observed in the originating defect (`task {N} phase 18-19:
  ...`) matches **neither** `task {N} phase 18:` nor `task {N} phase 19:` under an exact
  colon-anchored match — which is exactly what makes a strict `^task {N} phase {P}:` test detect
  Shape 1 without any special-casing for the coalesced form: both of the coalesced phases are
  correctly reported as missing their own closing commit.
- **`orchestrate-cycle-postflight.sh`**'s existing `stall_commit_count` derivation (the
  dispatch's own cited "natural surfacing point") calls `commit_attribution_count`, not a
  phase-keyed check, and runs once per cycle at postflight — a different question (did *any*
  attributable commit land) answered at a different time (end of cycle, independent of which
  phases closed this dispatch).

### Current State vs. the Dispatch's Territory Section

The dispatch file's `## Territory` block (generated at dispatch-build time) names four open
records (446, 418, 449, 479) that were live claimants of this task's declared files when the
dispatch was built. Re-checked live against `specs/state.json`: **all four are now archived under
`[COMPLETED]`** (verified via each archived task's own implementation summary). None of their
landed work touched this task's three declared files in a way that conflicts:

| Predecessor | Landed changes | Overlap with 513's files |
|---|---|---|
| 446 | `plan-file-scope-harvest.sh`, `plan-format.md`, `validate-artifact.sh`, `git-commit-phase.sh` | None of the three declared files |
| 418 | `lib/common.sh`, `test-common-lib.sh`, new `lint-subject-resolution-declaration.sh` | None (the declared `test-corroborate-phase-counts.sh` overlap was territorial, not an edit) |
| 449 | `orchestrate-build-dispatch.sh`, `test-orchestrate-build-dispatch.sh` | None |
| 479 | new `task-creation-standard.md`, `report-format.md`, `index-entries.json` | None |

These dependency edges need no action: `state-management.md`'s permissive model treats a terminal
predecessor as satisfied. This is recorded here as a finding rather than acted on, since acting on
it (removing the now-moot edges) is outside a research dispatch's remit.

### Recurrence Measurement (re-derived, not carried)

Re-running the dispatch's own cited commands live, in both repositories, rather than trusting the
cited figures:

- **Consumer repository** (`~/Projects/BimodalLogic`): 139 commits across 84 distinct tasks
  currently carry a coalesced `phase N-M` subject, against 8,395 total `phase`-bearing commits —
  roughly 1.7%. These counts are higher than the dispatch's cited 110/82/6,697 because more work
  has landed in that repository since the dispatch was composed; the dispatch's own figures are
  therefore stale relative to live history, as expected for an evidence citation that is not
  re-measured at read time.
- **This repository** (source store, `/home/benjamin/.config/nvim`): **zero** coalesced `phase
  N-M` commits, against 4,991 conforming `task {N} phase {P}:` closing commits and 183 conforming
  `task {N} phase {P}.{O}:` sub-step commits. This confirms the dispatch's own claim that "this
  store's own history has its own, different population" — the check's acceptance criterion that
  it must not fire on either conforming form is therefore validated against a large real sample
  in this repository (0 false positives expected here), while the consumer repository supplies
  the positive-case population.
- **`~/Projects/BimodalLogic`'s own `specs/` tree posture**: partly gitignored (`specs/archive/`,
  `specs/vault/`, `specs/tmp/`, `specs/**/.*`, `specs/**/issues.jsonl`, `specs/events.jsonl` are
  ignored; `specs/**/*.md` — plans, reports, summaries — and the task directory itself are
  tracked). `specs_tree_is_gitignored` against that repository's root would therefore correctly
  report `false` (not wholly ignored), since `specs` itself is not matched — confirming the
  predicate this report recommends gating on (see Recommendations) reads this repository's
  posture correctly without any special-casing.

### A Concrete Residual Not Named in the Dispatch

Spot-checking a real archived task's commit history (446, six phases, all `[COMPLETED]`) surfaces
a second-order case worth naming honestly rather than leaving implicit: that task's git history
also carries three older commits matching `task 446 phase 1:`, `task 446 phase 2:`, and
`task 446 phase 3:` with *different* names ("schema extension", "agent emission stages", "skill
postflight propagation") than the final plan's phases 1–3 — artifacts of an earlier plan
revision whose phase numbering was reused. A pure subject-prefix match (`^task {N} phase {P}:`)
cannot distinguish "this phase's commit, from the current plan" from "a same-numbered phase from
a prior plan revision" — both satisfy the regex. This is the same class of residual
`commit-attribution-lib.sh`'s own header already documents and accepts (a same-phase,
same-number match across two provenances is not distinguishable by message alone without a
dispatch_seq-bearing marker, which no commit in this codebase carries). It does not block this
task: it is a **false-negative-avoiding** direction (an old commit satisfies "a commit exists,"
which is the fail-open-toward-not-flagging choice this detector should also make, consistent with
`commit_attribution_count`'s own documented fail-open-toward-counting posture), not a
false-positive risk, and closing it would require the same new primitive
`commit-attribution-lib.sh` already declines to introduce. Recorded here so a future reader does
not have to re-discover it.

## Decisions

1. **One detector, not two**, per the superseding ruling: commit existence and commit branch
   target are answered by the same `git log` query (existence against `--all`, reachability
   against the expected ref), so they are reported as two **finding classes** from one function
   call, never as two separate checks that could read the same plan and disagree.
2. **Siting: inside `skill_corroborate_phase_counts`** (`scripts/skill-base.sh`), not a new
   standalone script and not an edit to `orchestrate-cycle-postflight.sh`. This function already
   owns plan-phase-heading accounting, already sources `phase-heading-patterns.sh`, and already
   has a dedicated fixture suite (`test-corroborate-phase-counts.sh`) to extend. The new
   per-phase commit check is additive: it runs the loop described below internally and reports
   through the function's existing stderr diagnostic channel plus a non-blocking
   `system-defect-record.sh` call (the same pattern `skill_run_extension_hook` and
   `skill_gate_completion_claim`'s own Case 3/3 refuse already use in this same file) — the
   function's **single documented stdout line is unchanged in shape**
   (`phases_completed=<int> phases_total=<int> plan_markers_verified=<true|absent>`). Confirmed:
   no existing caller of `skill_corroborate_phase_counts` (the two call sites in
   `orchestrate-cycle-postflight.sh`, one in `orchestrate-stage5-gates.sh`) parses anything from
   this function beyond that one line via the documented `read` idiom, and none needs to change to
   benefit from the new finding being recorded — the dispatch's own "confirm whether that is
   possible before assuming it" question is answered **yes**.
3. **Matching is subject-only, never `git log --grep` as the decision mechanism.** The
   implementation must call `git log --format=%s <ref-or---all>` (no `-- <pathspec>`, matching
   `commit-attribution-lib.sh`'s existing path-independence rationale) and test each returned
   subject line against `^task {N} phase {P}:` (colon-anchored, excluding the `.{O}:` sub-step
   form) with a local bash/grep test — never relying on `--grep`'s own hit as sufficient, because
   `--grep` matches the commit body too and a squash-landing commit whose body lists several
   phases would match falsely under `--grep` alone. `--grep` MAY still be used as a coarse,
   performance-only pre-filter (as `commit_attribution_count` already does) as long as the
   decision itself re-tests the candidate's own subject text — never trusting the `--grep` hit by
   itself.
4. **Branch-target parameter**: the function gains an optional **expected-ref** parameter,
   defaulting to `HEAD`. The detector runs two reachability tests per candidate phase: (a) does a
   conforming closing-subject commit for this phase exist anywhere (`git log --all --format=%s`
   scan); (b) is that same commit reachable from the expected ref
   (`git merge-base --is-ancestor <sha> <expected-ref>`, or equivalently `git branch --contains`).
   A commit found under (a) but failing (b) is the **wrong-branch** finding, reported as its own
   distinct class from **no-commit** (found under neither). This is the hook
   `branch_aware_orchestration_and_squash_landing` (the dependent task that now requires this
   parameter) needs: it will supply the resolved work branch as the expected ref rather than
   relying on the caller's ambient `HEAD`.
5. **Timing / squash awareness**: the check is documented as running **before** any squash
   landing, or, if run after, against the **pre-squash ref** — never against the post-squash
   integration branch, where per-phase commits are structurally absent by design (that is what a
   squash does). This is a documentation/call-site-contract decision, not something the function
   itself can enforce; the function's own contract states the precondition and the caller (or a
   future squash-landing feature) is responsible for supplying a still-valid ref.
6. **Gitignored-`specs/`-only exemption, gated on `specs_tree_is_gitignored` alone.** Before
   reporting a no-commit finding for any phase in a repository where
   `scripts/lib/specs-ignore-lib.sh`'s `specs_tree_is_gitignored "$repo_root"` returns true (the
   *wholly*-ignored posture), the detector is **skipped entirely** for that repository's run,
   with a named "not applicable — specs tree wholly gitignored" notice, rather than attempting a
   per-phase judgment it cannot safely make. Rationale, read from the code rather than assumed:
   the implement-phase commit staging set unconditionally includes the plan file itself
   (`git-staging-scope.md`'s `### implement` scope, and `phase-closure.md`'s promotion-on-commit
   requirement that the marker promotion ride in the SAME commit as the plan file), so V13's
   all-ignored exit (8) for a genuine closing-commit attempt can only occur when the plan file
   itself is untracked — which happens only under the wholly-ignored posture, never under a merely
   *partly*-ignored one (where plan/report/summary files are typically still tracked, as
   confirmed by the live measurement above against `~/Projects/BimodalLogic`, a partly-ignored
   repository where the exemption correctly does **not** need to fire). This keeps the mitigation
   to one cheap boolean call rather than requiring per-phase change-set reconstruction from
   ephemeral progress files (`progress/` is documented Ephemeral and may not survive to
   check-time). Per the dispatch's own instruction, this is read from the code and
   `rules/git-workflow.md`, not reproduced in a fixture.
7. **No blocking refusal anywhere.** Every finding from this detector is advisory/observational
   (stderr diagnostic plus a non-blocking `system-defect-record.sh` call), consistent with every
   existing consumer of `skill_corroborate_phase_counts`'s diagnostics. This also satisfies
   acceptance criterion 4 vacuously: there is no blocking refusal to justify, because none is
   introduced. A detection that fires only at postflight-adjacent time cannot un-coalesce an
   already-landed commit, so the realistic value is a named, counted deviation visible to the next
   dispatch and the operator — never prevention — matching the dispatch's own explicit framing.

## Recommendations

1. Implement the per-phase existence-and-branch-target loop inside `skill_corroborate_phase_counts`,
   gated as follows: for every conforming phase heading whose marker is in the closed set
   (`PHASE_HEADING_DONE_ERE`), resolve its subject-match set via the subject-only `git log
   --format=%s --all` scan (Decision 3), then test reachability from the expected ref (Decision 4).
   Report three outcomes per phase: `ok` (closing commit exists and is reachable from the expected
   ref), `missing` (no conforming closing commit found anywhere), `wrong-branch` (found, but not
   reachable from the expected ref). Emit one stderr line per non-`ok` phase and one
   `system-defect-record.sh` call per non-`ok` phase (non-fatal, same pattern as the function's
   existing Case 3/3 refuse block), never altering the function's documented stdout line.
2. Add the `specs_tree_is_gitignored` gate (Decision 6) as the very first step of the new loop,
   before any phase is examined, so the skip is all-or-nothing per run rather than per phase.
3. Add the optional expected-ref parameter as the function's 5th positional argument (after the
   existing, accepted-and-ignored `handoff_path` 4th argument), defaulting to `HEAD` when absent
   or empty — preserving every existing call site's byte-for-byte behavior (none currently passes
   a 5th argument).
4. Extend `scripts/tests/test-corroborate-phase-counts.sh` (never replace an existing fixture) with
   at minimum:
   - A fixture that builds a tiny throwaway git repository under the suite's own `WORKDIR`
     (mirroring the `mktemp -d` + EXIT-trap pattern this suite and `test-phase-heading-patterns.sh`
     already use), commits a coalesced `task {N} phase 1-2: ...` subject for a two-phase plan with
     both phases `[COMPLETED]`, and asserts the new loop reports BOTH phase 1 and phase 2 as
     `missing` — this is the case that must **fail against the unmodified code before the fix
     lands** (today, nothing reports anything, so the assertion that a finding exists is the
     red-first case acceptance criterion 5 requires).
   - A fixture asserting a conforming `task {N} phase {P}:` commit on the default branch reports
     `ok`, and that neither this fixture nor the suite's existing Fixtures A–I regress.
   - A fixture with a commit on a side branch, not reachable from `HEAD`, asserting `wrong-branch`
     when `HEAD` is the expected ref and `ok` when the side branch itself is passed as the
     expected ref.
   - A fixture asserting a commit subject that matches only in the message **body** (never the
     subject) under a `--grep`-only test does **not** produce a false `ok` — i.e. a regression
     guard for Decision 3's subject-only requirement.
5. Do not add a fixture for the gitignored-`specs/`-only exemption (Decision 6) — per the
   dispatch's own explicit instruction, this is validated by reading the code and
   `rules/git-workflow.md`, not by reproducing a gitignored-repo commit flow in a fixture.
6. At implementation time, re-derive this report's recurrence figures again (both repositories)
   rather than carrying this report's own numbers forward, since repository history continues to
   grow between research and implementation — this report's own figures are themselves subject to
   the same staleness this section flags in the dispatch's cited figures.
7. No action needed on the now-satisfied dependency edges (418, 446, 449, 479) — leave them as
   recorded; they cost nothing while terminal.

## Risks & Mitigations

- **Risk**: a plan revision reusing phase numbers (the residual named in Findings) produces a
  commit that satisfies the subject-only match for the WRONG plan version, masking a genuine
  Shape 2 case. **Mitigation**: accepted and documented, matching `commit-attribution-lib.sh`'s
  own accepted residual; closing it needs a dispatch_seq-bearing commit-message primitive this
  task does not introduce. Fail-open toward "found" is the correct direction for an advisory,
  non-blocking detector (consistent with this repo's broader fail-open-toward-counting
  convention), since the alternative (fail-closed toward "missing") would produce noisy false
  positives on every legitimately-revised plan.
- **Risk**: adding a `git log --all` scan to a hot path (`orchestrate-cycle-postflight.sh`'s
  per-cycle, per-task call) could be slow on a large repository. **Mitigation**: the scan is
  already paid for an equivalent cost by `commit_attribution_count` at the same call site family;
  no new order-of-magnitude cost is introduced, and the loop only runs over CLOSED phase headings
  (typically single digits per task), not the whole plan.
- **Risk**: the `specs_tree_is_gitignored` gate is coarse — it skips the ENTIRE detector for a
  wholly-ignored repository rather than attempting any per-phase judgment there. **Mitigation**:
  accepted deliberately (Decision 6); the alternative (reconstructing per-phase change-sets from
  ephemeral progress files) is unreliable and was explicitly ruled out by the dispatch's own "not
  reproduced in a fixture" instruction for this exact item.
- **Risk**: a future reader conflates this detector with `commit_attribution_count`'s existing
  stall-detection use of the same message-key convention and assumes the existing function already
  covers this case. **Mitigation**: both are called out explicitly in Findings above as answering
  different questions with different fail-open directions; this report is itself the durable
  record against that conflation.

## Context Extension Recommendations

None. The existing pointers (`git-staging-scope.md`, `phase-closure.md`,
`commit-attribution-lib.sh`'s own header) already document every convention this detector needs;
no new context file is warranted.

## Appendix

- Search/read: `scripts/skill-base.sh` (full), `scripts/lib/commit-attribution-lib.sh` (full),
  `scripts/lib/phase-heading-patterns.sh` (full), `scripts/lib/specs-ignore-lib.sh` (header +
  both functions), `scripts/git-commit-scoped.sh` (V13 excerpts), `scripts/tests/test-corroborate-phase-counts.sh`
  (header + Fixture A), `context/contracts/phase-closure.md` (full),
  `context/standards/git-staging-scope.md` (`### implement` through "Staging-Layer Containment
  Filter"), `specs/decisions/commit-layer-cluster-ordering.md` (full).
- Live measurements re-derived this session:
  - `~/Projects/BimodalLogic`: `git log --oneline --all --grep="phase [0-9]\+-[0-9]\+" | wc -l` → 139;
    distinct tasks → 84; total `phase`-grep commits → 8,395; `.gitignore` `specs/` entries
    inspected directly.
  - This repository: same coalesced-subject grep → 0; conforming `task {N} phase {P}:` count →
    4,991; conforming `task {N} phase {P}.{O}:` count → 183.
  - `specs/state.json` dependency/status check for tasks 418, 446, 449, 479, 501, 588, 655, 657,
    513, confirming the dependency edge 513→655 (655 depends on 513) and the archived/terminal
    state of 513's own four predecessors.
  - Spot-check of task 446's own git history for the plan-revision phase-number-reuse residual.
