# Research Report: Task #764

**Task**: 764 - Carve out the two unprovable-landing cases in task-landing-verify.sh's V2 attribution and V4 blob-equality predicates
**Started**: 2026-12-14T23:53:00Z
**Completed**: 2026-12-15T00:40:00Z
**Effort**: small (one script plus its sibling test file for V4; V2 recommended out of scope — see Executive Summary)
**Dependencies**: 803 (landed; its ruling is the source of this round's central finding, not a blocker)
**Sources/Inputs**: Codebase (agent-system/extensions/core/scripts/task-landing-verify.sh, git-commit-scoped.sh, lib/specs-ignore-lib.sh, lib/batch-admission-lib.sh, update-task-status.sh, milestone-review-handoff.sh, context/patterns/ref-plumbing-landing.md, tests/test-task-landing-verify.sh), this task's own prior report (01), task 803's full research/plan/summary record, task 586's live state.json entry and plan, live git history and a live `--check` re-run of `task-landing-verify.sh` against task 586
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **DEFECT 2 (V4 blob equality) is confirmed live, right now, against a real stuck task, and is
  the part of this round's scope that is unconflicted.** A direct `task-landing-verify.sh 586
  --session <sid> --check` run in this repository reproduces exit 12 verbatim: 2 paths
  (`agent-system/extensions/core/scripts/tests/run-all.sh`,
  `agent-system/extensions/core/scripts/verify-deploy.sh`) differ between tip and task 586's end
  commit `8f8ea7b0e44a`, named offenders matching roughly twenty sibling commits. Independently
  re-deriving the carried claim: task 586's own attributed commits added exactly 49 non-blank
  lines across both files (42 in `verify-deploy.sh`, 7 in `run-all.sh`); every one of those 49
  lines is still present verbatim in the current tip content of its file (checked by literal
  line lookup, not by trusting the prior description). The working tree for both paths is clean.
  No landing proof has ever been recorded for task 586. A same-day `issues.jsonl` entry
  (`iss_1797289901834_z45hit`) independently confirms a prior conclusion-stage dispatch attempted
  to reconcile this and hung for 32 minutes with zero on-disk effect — task 586 is genuinely
  stuck on exactly this defect today.
- **DEFECT 1 (V2 attribution, gitignored specs) reopens a disposition task 803's landed,
  reasoned ruling explicitly rejected for the exact scenario this round's description
  reproduces.** Task 803 ruled disposition (c) (narrow the fresh-repo default so `specs/` is
  tracked unless a consumer explicitly, by hand, opts into whole-tree ignore) and, in the same
  ruling, explicitly assigned disposition **(d)** — rest below completed until the consumer
  reverses the opt-in; never a permanent checker-side tolerance — to "a consumer that, after
  this ruling ships, deliberately keeps (or re-adopts) the all-ignored posture anyway." That is
  precisely the shape this round's own reproduction describes: "a consumer repository whose
  `.gitignore` carries a whole-tree `/specs/` entry." Task 803's own summary names the remedy for
  exactly this class already, today, with no code change: untrack the whole-tree rule, `git add`
  the now-trackable durable files, commit under the task's own subject convention — the moment
  that commit exists, V2's existing, unmodified check passes on its own. 803 did not merely leave
  this open; it considered the exemption-declaration shape by name (crediting this task's own
  prior report, 01, for settling it correctly *as a design*) and rejected building it as the
  ruling's disposition, because doing so would make the discouraged all-ignored posture
  permanently pain-free and remove the only pressure nudging a consumer back toward tracking.
- **This is the "working case" the user-decision contract names, not a routine field.** The
  obligation the prior cycle's "Abandon #764" answers were meant to discharge
  ("dispose of 764 without a planning round on a premise 803's landed ruling superseded") was
  never executed as abandonment — the task was instead recovered from the archive and widened to
  add DEFECT 2, carrying DEFECT 1's original description forward unedited. Nothing in the
  recovery commit, the audit override note, or the state record shows the recovery step
  specifically re-adjudicated DEFECT 1 against 803's ruling; the audit override text ("the
  backlog audit named 764 itself as the corroborated match") reads as matching on DEFECT 2 (the
  586 blocker), with DEFECT 1 carried along because it was already part of the same archived
  record, not because the conflict with 803 was re-examined and overridden. A `user_decision` is
  set below (non-blocking) naming the choice plainly rather than silently rebuilding, or silently
  dropping, DEFECT 1.
- **Recommended path (also this report's own working assumption for the rest of its
  Findings/Recommendations): narrow this task to DEFECT 2 only.** Build the V4 exemption in
  `task-landing-verify.sh` and its sibling test file; do not build a V2 exemption branch.
  Document 586's own disposition as the already-decided remedy for DEFECT 1-shaped repositories
  (803's reverse-opt-in runbook), applied by whichever consumer repository is actually stuck —
  never a fresh checker-side tolerance in this script. DEFECT 1's mechanical design from report
  01 is preserved below (Findings/Recommendations, clearly marked) in case the user's answer to
  the `user_decision` below is instead to override 803 and build it anyway; nothing is lost by
  keeping it documented, but nothing is implemented from it unless that answer comes back.
- **The V4 exemption's mechanical core**: per mismatched path, net the lines the task's own
  attributed commits actually added to that path's final state (a single two-dot diff from the
  parent of the task's first owned commit touching the path, through the task's `end_commit`,
  restricted to that path, `+`-only, non-blank lines) and require every one of those lines to be
  present verbatim, as a full line, somewhere in the tip's current content of that path. All
  paths satisfying this grants `v4: {"disposition": "exemption", ...}` on the proof instead of
  `refuse 12`; any single path failing it (a line genuinely gone, not just reflowed) still
  refuses 12 unchanged. This is a design recommendation, not a mandate, per the task description's
  own framing — see Risks & Mitigations for its known false-refusal edge (a pure whitespace
  reflow of an untouched line reads as "lost") and why that direction is the safe one to keep.

## Context & Scope

This round picks up from report 01 (DEFECT 1 only, researched 2026-12-09) and task 803's full
record (researched/planned/implemented 2026-12-10, which ruled on and closed the DEFECT-1-shaped
question as it stood at that time). Between then and now, 764 was abandoned per 803's ruling,
then recovered from the archive and widened to add DEFECT 2 (task 586's live V4 blob-equality
refusal) — see Executive Summary for why that recovery does not, on inspection, read as a
re-adjudication of DEFECT 1 against 803. This round's own work: (a) re-verify DEFECT 2's carried
claims directly against live git state and a live predicate run, since nothing about it was
previously researched; (b) design its mechanical exemption; (c) re-read 803's ruling in full
against DEFECT 1's current wording to confirm or refute the apparent conflict (confirmed); (d)
surface that conflict as a `user_decision` rather than silently acting either way.

## Findings

### Codebase Patterns

**DEFECT 2 — V4 blob equality**

- **The predicate under repair** (`agent-system/extensions/core/scripts/task-landing-verify.sh`,
  V4 region): `git diff --no-renames --name-only -z "$end_commit" "$tip" -- "${paths[@]}"` — a
  pure two-endpoint blob comparison. It does not care what happened between `end_commit` and
  `tip`; it only cares whether the two endpoints' blobs are byte-identical for each path in the
  task's own path set. A path any number of foreign commits touched but that nets back to the
  exact value the task left it at would already pass today, with no change needed — the defect is
  specifically a path whose current blob differs from the task's end-commit blob in a way that
  still contains everything the task added (a pure superset: siblings only appended/inserted
  their own content elsewhere in the file).
- **Live reproduction, this run, this repository** (not re-derived from notes — executed
  directly):
  ```
  $ bash .claude/scripts/task-landing-verify.sh 586 --session sess_research_764_verify --check
  LANDING-REFUSED task 586 [V4 blob equality]: 2 path(s) of the task differ between the tip of
  'master' and the task's end commit 8f8ea7b0e44a, changed afterwards by: .../tests/run-all.sh
  <- (8 listed offending commits) | .../verify-deploy.sh <- (9 listed offending commits).
  exit=12
  ```
  Task 586's record confirms the shape the description names: `status: "implementing"`, its
  newest plan (`specs/586_suite_gate_cost_standing_consumer/plans/02_suite-cost-consumer-actions.md`)
  carries all five phase headings `[COMPLETED]`/`[COMPLETED WITH EXCLUSIONS]`, `created:
  "2026-11-11T02:51:33Z"` (correctly excludes a much older, unrelated reuse of task number 586
  for a TTS feature from V2's attribution — confirmed by date comparison, not assumed).
- **The carried "49 lines" figure, independently re-derived.** Task 586's two attributed commits
  touching these paths are `492fdd4cff39` (phase 3, `verify-deploy.sh`, +43/-1, one of the 43
  being a blank line → 42 non-blank) and `8f8ea7b0e44a` (phase 5, `run-all.sh`, +7/-0, no blank
  lines). 42 + 7 = **49 non-blank added lines**, matching the description's figure exactly (the
  "49" figure deliberately excludes the one blank-line insertion, consistent with how the
  description's own methodology — "extracting its own diff and grepping each added line" — would
  naturally not bother grepping for an empty line). Every one of the 49 lines was checked by
  literal substring lookup (`grep -qF`) against the live file content at tip: all 49 present.
  `git status --porcelain` for both paths is empty (clean working tree). No batch record under
  `specs/.orchestration/batch/*.json` carries any `landing_proofs` entry for task number 586 —
  confirms the idempotence short-circuit (task-landing-verify.sh's "Idempotence" block,
  immediately above V4) has never fired for this task and could not have, since it is gated on an
  already-recorded proof.
- **Independent, same-day corroboration that this is actively blocking, not theoretical.**
  `specs/586_suite_gate_cost_standing_consumer/issues.jsonl` (entry
  `iss_1797289901834_z45hit`, 2026-12-14T23:11:41Z): a conclusion-stage dispatch approved to
  reconcile exactly this V4 refusal "went 32 minutes with zero on-disk effect: no commit, no
  working-tree change... and no reply to a direct SendMessage status probe," leaving the fix
  "approved-but-not-applied" and task 586 "remains at [IMPLEMENTING]... its completion write
  still refused by task-landing-verify.sh exit 12 (V4 blob equality, 2 paths)." This independently
  confirms the task description's framing that the named remedy ("reconcile... in a new commit")
  is not merely inconvenient here — in this concrete instance it has already failed once in
  practice, consistent with the structural reason the description gives (there is nothing to
  commit; the files are already clean).
- **The precedent, still exactly as report 01 found it** (`git-commit-scoped.sh`'s V13 region,
  unchanged since that report): the gitignore-drop case is reported as a non-failure NOTE/exit
  8-9, "this repository's own configuration, not a staging failure" — never an ERROR. This
  precedent is about a *different* condition (gitignore) than DEFECT 2 (blob divergence under
  shared territory), but the POSTURE it models — a predicate learning to say "this is a
  legitimate, provable-safe configuration, not a defect" instead of refusing forever — is exactly
  what DEFECT 2 also needs, just keyed on a different proof (content presence, not ignore status).
- **The proof schema still has no disposition field for either check**
  (`task-landing-verify.sh`'s final `jq -n` building `$proof`, unchanged since report 01):
  `task_number, session_id, landed_at, integration_branch, commits, end_commit,
  tip_at_verification, paths, shared_paths, phases, source_store_commits`. Nothing distinguishes
  "blob equality held" from "content-presence exemption granted."
  `batch_admission_append_landing_proof` (`lib/batch-admission-lib.sh`) still appends whatever
  object it is given with no schema of its own (re-confirmed this round, unchanged), and
  `milestone-review-handoff.sh`'s proof reader still only reads `.commits`/`.end_commit`/
  `.shared_paths` by name (re-confirmed this round, unchanged) — both facts from report 01 still
  hold with no further change needed to either consumer.
- **Mutation-seam test convention, confirmed still current**
  (`tests/test-task-landing-verify.sh`): the existing V4 negative fixture ("negative V4: a
  foreign commit over a task's path after its end commit," around the `weaken "$d" V4` call) uses
  a foreign commit that *overwrites* `src/a.txt`'s entire content to `clobber`, genuinely
  destroying the task's own `1a2` content — this fixture is the correct negative control for "a
  path where the task's own work was genuinely clobbered... must still refuse" and needs no
  change. It does not exercise the new case (a foreign commit that changes the blob while leaving
  the task's own lines intact as a subset), so a new positive fixture is needed alongside it,
  built the same way (append a new line to `src/a.txt` via a foreign, non-task commit rather than
  overwriting it), asserting exit 0 and the new proof disposition field.

**DEFECT 1 — V2 attribution (documented for the record; not recommended for implementation this
round — see Executive Summary and the `user_decision` below)**

- Re-reading report 01 and task 803's ruling together, side by side, confirms the conflict stated
  in the Executive Summary is real, not a misreading: report 01's own Recommendations (items 1-8)
  describe exactly the "exemption-declaration" shape task 803's Decisions section names by name
  ("task 764's design — exemption-declaration (`attribution: "commit"` vs. `"exemption"`,
  recorded on the landing proof) rather than witness-substitution... is the correct shape *if* a
  future task ever revisits disposition (a). It is not implemented by this ruling.") and task
  803's ruling disposes of DEFECT 1's triggering scenario via disposition (d) instead: "such a
  consumer has made an informed, documented choice, and a specs-only task in that repository
  rests below completed until that consumer performs the already-documented reverse-direction
  switch."
- Nothing about DEFECT 1's mechanism has changed since report 01 — `specs-ignore-lib.sh`'s two
  functions, `git-commit-scoped.sh`'s V13 precedent, and `BATCH_ADMISSION_STATE_TERRITORY`
  covering the whole `specs/` tree are all unchanged, re-confirmed briefly this round by re-check
  of each file's relevant region. Report 01's full mechanical design (candidate-path priority
  order, guarded library source, proof fields, test fixture shape) remains valid *as a design*
  and is not repeated in full here — see `specs/764_landing_verify_gitignored_specs_exemption/
  reports/01_gitignored-specs-exemption.md` Recommendations 1-8 verbatim if the user's answer
  below calls for building it.
- What is new this round: confirming the current task description's own reproduction text
  ("Confirmed independently by two separate implement dispatches in a consumer repository whose
  .gitignore carries a whole-tree /specs/ entry") names exactly the all-ignored-by-explicit-
  posture case 803 assigned to disposition (d), not a case 803's disposition (c) left
  unaddressed. A repository that bootstrapped via `init-specs.sh` *after* 803 landed would, by
  803's own change, default to tracking `specs/` and never hit this at all; a repository hitting
  it today either bootstrapped before 803 landed (and should apply the now-documented
  reverse-direction remedy once, a one-time fix, not a permanent checker accommodation) or
  explicitly hand-opted into whole-tree ignore after 803 landed (803's disposition (d) case,
  exactly).

### External Resources

Not applicable — this remains a pure in-repo mechanism; no external library or API is involved.

### Generated/Derived Companion Surfaces

None identified for DEFECT 2, for the same reason report 01 gave for DEFECT 1: `task-landing-
verify.sh` is hand-authored shell, not generator output, and the landing-proof batch record it
appends to is a runtime artifact, not a regenerated one. `milestone-review-handoff.sh` (the
proof's one other reader) already degrades gracefully on unknown/absent fields and is not forced
stale by a new field.

## Recommendations

1. **Scope this task's implementation phase to DEFECT 2 (V4) only**, per the `user_decision`
   below's recommended option. Do not build a V2 exemption branch this round.
2. **V4 exemption design** (`agent-system/extensions/core/scripts/task-landing-verify.sh`, the
   `if [ "${#mismatched[@]}" -gt 0 ]` block): before calling `refuse 12`, for each path in
   `mismatched`, compute the task's own net added-line set for that path — a single `git diff`
   from the parent of the task's first owned commit touching that path through `$end_commit`,
   restricted to `-- "$p"`, taking only lines prefixed `+` (not `+++`) and excluding lines that are
   empty after the prefix is stripped — then test each such line for verbatim, full-line presence
   in `git show "$tip:$p"`'s content (`grep -qxF`, not a substring test, to avoid a short line
   falsely matching inside an unrelated longer line). A path with an empty required-line set (the
   task's own net contribution to that path was nothing, e.g. a later same-task commit reverted an
   earlier same-task edit to that path) passes vacuously — flag this as a design note for the plan
   phase rather than resolving it unilaterally here, since it is a genuine edge case with a
   plausible "correct" answer (vacuous pass) that is still worth a second look during planning.
3. **Grant the exemption only when every path in `mismatched` passes step 2's check.** A single
   path failing it falls through to today's `refuse 12` unchanged — this is the negative-control
   boundary DONE WHEN requires, and the existing negative-V4 fixture (full overwrite, "clobber")
   already proves it; a new fixture (foreign commit appends without removing) proves the positive
   case.
4. **Record the disposition on the proof.** Add a `v4` object to the proof
   (`{"disposition": "blob_equality"|"exemption", "reason": "..."}`), populated on every run going
   forward (not only the exemption path), mirroring report 01's "add the field for symmetry"
   reasoning for DEFECT 1. Keep the field name scoped (`v4`, not a flat top-level `attribution`)
   so a future DEFECT-1 implementation (if ever chosen) can add its own `v2` object independently
   without the two checks' dispositions colliding in one field.
5. **Emit a distinctly-worded `pass()` line for the exemption**
   (`LANDING-VERIFIED task {N} (V4 exemption): ...; <reason naming the paths and that the task's
   own content was verified intact>`), satisfying DONE WHEN's "reports which applied" at the
   stderr level, not only in the JSON proof.
6. **Add the positive fixture** to `tests/test-task-landing-verify.sh`, built the same way the
   existing negative-V4 fixture is (a foreign, non-task commit over the same `src/a.txt` path),
   but appending a new line instead of overwriting the file, asserting exit 0 and the new `v4`
   proof field — plus re-confirm the existing negative-V4 fixture (full overwrite) still refuses
   12 unchanged (regression, not a new assertion).
7. **For DEFECT 1, do not edit `task-landing-verify.sh`.** Instead: (a) if any repository is
   currently stuck on V2's gitignore case, apply 803's own already-documented, zero-code remedy
   (untrack the whole-tree `.gitignore` rule, `git add` the now-trackable durable files, commit
   under the task's subject convention) to that repository directly; (b) record, in this task's
   own summary when it completes, that DEFECT 1 was deliberately not implemented and why, citing
   803's ruling by its own decision text rather than by task number inside any deliverable outside
   `specs/**` (per `rules/no-task-references-in-deliverables.md`'s exemption boundary — this
   report and the eventual summary are themselves inside `specs/**` and may cite 803 freely; a
   doc comment inside the edited script, if any is added, may not).
8. **Edit target, unchanged from report 01**: `agent-system/extensions/core/scripts/
   task-landing-verify.sh` and its sibling test file
   (`agent-system/extensions/core/scripts/tests/test-task-landing-verify.sh`), both under
   `.extensions.core.source_dir` (re-derived this round: `jq -r '.extensions.core.source_dir'
   .claude-extensions.json` → `agent-system/extensions/core`). Redeploy via `deploy-headless.sh`
   after the edit.
9. **Once the V4 exemption lands and is redeployed, re-run task 586's own postflight** (an
   ordinary `/orchestrate 586 --implement` or equivalent postflight call) to obtain its real
   landing proof — never a hand-written status or a forged proof, per this task's own DONE WHEN.

## Decisions

- **DEFECT 2's mechanism and reproduction are taken as independently re-verified this round**, not
  carried on trust: a live `--check` run against task 586 reproduces exit 12 today, the "49 lines"
  figure was independently recomputed from the actual commit diffs (42 + 7, excluding one blank
  insertion) and matches, and every one of those 49 lines was confirmed present at tip by literal
  lookup, not by re-reading the prior description's assertion.
- **DEFECT 1 is treated as a live conflict with a landed ruling, not a settled premise to quietly
  re-implement or quietly drop.** Report 01's mechanical design is preserved, unedited, as the
  reference design *if* a future answer calls for it; this round does not act on it either way
  without the user's input, per the `user_decision` below.
- **The two defects are NOT re-split into separate tasks this round.** The task description's own
  "ONE mechanism, TWO entry points" framing (same script, same remedy shape, same proof object)
  still holds structurally even though this round recommends shipping only one of the two
  entry points now; narrowing *scope* within one task record is a smaller, more reversible move
  than filing a second task number for a predicate fix that may never be built.
- **V4's required-line check uses exact, full-line matching (`grep -qxF`), not a fuzzy or
  substring match.** This is the conservative direction: it can produce a false refusal (a pure
  whitespace reflow of an untouched line reads as "lost," denying an exemption that arguably
  should apply) but never a false grant (treating something as present when a byte of it
  changed). Given V4's existing refusal is itself safe-by-design (no ref is ever changed on a
  refusal), erring toward refusal over erring toward an unverifiable grant is the same direction
  report 01 chose for DEFECT 1's library-unavailable case.

## Risks & Mitigations

- **Risk**: the per-path required-line check could be read as weaker than true content identity —
  a sibling could theoretically delete the task's own line and then independently add an
  identical-looking line elsewhere in the file for an unrelated reason, producing a false
  exemption. **Mitigation**: this is an intentional, bounded trade-off the task description itself
  authorizes ("a per-path content check over the task's own diff is one candidate, not a
  mandate") in exchange for solving a structural dead end; the risk is also already present in
  ordinary git history (two unrelated commits adding the same line coincidentally) and is not
  materially worsened by this check. If the plan phase judges this unacceptable, a cheaper
  mitigation is to require positional proximity (the line found within N lines of where the
  task's own diff context placed it) rather than anywhere in the file — flagged here as a plan-
  phase choice, not resolved by this report.
- **Risk**: a whitespace-only reflow of a line the task added (e.g. a sibling's formatter pass)
  would make that line fail the exact-match check even though nothing semantic changed,
  needlessly denying the exemption. **Mitigation**: accepted as the safe-failure direction per
  Decisions above; the existing named remedy (commit a reconciling change) remains available as a
  fallback for this narrow case, and is cheap precisely because so little actually changed.
- **Risk**: narrowing this task's scope to DEFECT 2 only, based on this round's own reading of
  803's ruling, could itself be the wrong call if the recovery-and-widen action that revived 764
  was in fact an informed, deliberate re-opening of 803's disposition (d) that this report simply
  cannot see evidence of. **Mitigation**: this is exactly why a `user_decision` is set below rather
  than the report silently acting on its own reading; the report proceeds on its recommended
  option (per the non-blocking contract) but the question and both options are stated plainly so
  the user can correct course at the next natural stopping point with no rework lost (DEFECT 2's
  design and tests are useful regardless of DEFECT 1's answer).
- **Risk**: adding a `v4` disposition object to every future proof (not just exemption ones) could
  be read as a schema change beyond this task's narrowed scope. **Mitigation**: identical reasoning
  to report 01's parallel risk for DEFECT 1 — additive, backward-compatible, both current readers
  already tolerate unknown fields; if the implementing agent judges even this narrow addition out
  of scope, the field can be present only on the exemption path with no loss to DONE WHEN (which
  only requires the exemption case to be distinguishable).

## Context Extension Recommendations

None identified beyond what report 01 already covered. `git-staging-scope.md`'s precedent
language and this round's finding both live entirely within existing standards files
(`orchestrator-runtime-files.md` already carries 803's disposition and the reverse-direction
runbook); no new standards file is warranted for a second, narrowly-scoped predicate exemption in
the same script.

## Appendix

### Search queries / commands used

- `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh ... 36 764` (freshness precheck) →
  `FRESH`
- `jq '.active_projects[] | select(.project_number==764)' specs/state.json`,
  same for `586`; `jq '.completed_projects[]...803'` (empty — 803 is archived, confirmed via
  `find specs -iname "*803*"` → `specs/archive/803_landing_verify_v2_vs_specs_ignore_posture`)
- `sha256sum` of the live task-764 description vs. `.decisions.json`'s recorded
  `description_fingerprint` — confirmed mismatch, i.e. the description changed since the "Abandon
  764" answers were recorded, consistent with this dispatch's own POTENTIALLY SUPERSEDED flag
- `git show 3e8cccd2e` (the recovery-and-widen commit) — full diff read, confirms the widened
  description already carried DEFECT 1's original text verbatim into the recovered record
- `bash .claude/scripts/task-landing-verify.sh 586 --session sess_research_764_verify --check`
  (live reproduction, exit 12)
- `git log --no-merges -E --grep='^task 586(:| phase )' master` plus `git show -s --format=...`
  on each 2026-11-17 commit, to isolate the current task 586 (vs. an older, unrelated reuse of the
  same task number) and confirm the attribution time bound
- `git show <commit> --stat -- .../run-all.sh .../verify-deploy.sh` and `git show <commit> --
  <path> | grep '^+' | grep -v '^+++'` for both attributed commits, piped through a presence
  check (`grep -qF`) against the live file content, to independently re-derive the "49 lines, all
  present" claim rather than trust it
- `git status --porcelain -- .../run-all.sh .../verify-deploy.sh` (clean)
- `grep -rl ... specs/.orchestration/batch/*.json` for an existing task-586 landing proof (none
  found)
- `git diff -- specs/586_suite_gate_cost_standing_consumer/issues.jsonl` (the same-day stuck-hang
  corroboration)
- Direct reads: `task-landing-verify.sh` (full), `git-commit-scoped.sh` (V13 region),
  `lib/specs-ignore-lib.sh` (full), `lib/batch-admission-lib.sh` (proof-append function),
  `ref-plumbing-landing.md` (full), `tests/test-task-landing-verify.sh` (header, fixture builders,
  the existing negative-V4 fixture region), report 01 (full), task 803's research report and
  implementation summary (full)

### References

- `agent-system/extensions/core/scripts/task-landing-verify.sh`
- `agent-system/extensions/core/scripts/git-commit-scoped.sh`
- `agent-system/extensions/core/scripts/lib/specs-ignore-lib.sh`
- `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh`
- `agent-system/extensions/core/scripts/tests/test-task-landing-verify.sh`
- `agent-system/extensions/core/context/patterns/ref-plumbing-landing.md`
- `specs/764_landing_verify_gitignored_specs_exemption/reports/01_gitignored-specs-exemption.md`
- `specs/archive/803_landing_verify_v2_vs_specs_ignore_posture/reports/01_v2-attribution-ignore-posture-ruling.md`
- `specs/archive/803_landing_verify_v2_vs_specs_ignore_posture/summaries/01_narrow-fresh-repo-specs-ignore-default-summary.md`
- `specs/586_suite_gate_cost_standing_consumer/plans/02_suite-cost-consumer-actions.md`
- `specs/586_suite_gate_cost_standing_consumer/issues.jsonl`
