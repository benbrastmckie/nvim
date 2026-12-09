# Research Report: Task #536

**Task**: 536 - Source-store-aware commit path and plan-time registration-description review
**Started**: 2026-12-09T11:24:00Z
**Completed**: 2026-12-09T11:50:00Z
**Effort**: medium
**Dependencies**: 524 (completed — ruling consulted below)
**Sources/Inputs**: Codebase (agent-system/extensions/core/scripts/, context/standards/, agents/,
  context/formats/plan-format.md), task 524's archived plan/report/summary, state.json,
  check-extension-docs.sh
**Artifacts**: specs/536_source_store_commit_and_registration_review/reports/01_source_store_commit_and_registration.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Part 1's premise is partly stale, exactly as the task's own "RE-MEASURED AND RULED" note
  flags: `scripts/commit-source-store-path.sh` now exists and is wired into
  `git-commit-phase.sh` at phase closure, giving every phase-closing commit (the mechanized path)
  a working source-store commit route. The `--repo-root` option on `git-commit-scoped.sh` is
  confirmed NOT the right fix — a second, dedicated single-pathspec script already does this job.
- Two concrete gaps remain open in Part 1, both real and both unaddressed by any existing
  mechanism: (a) `commit-source-store-path.sh` stages the whole target file (`git add --
  <relative_path>`), so a foreign uncommitted hunk already sitting in that same file in the
  SECOND repository rides along exactly as task 524 found for the single-repo case — but task
  524's own sanctioned remedies (the contended-path lease, per-dispatch working-tree isolation)
  do not reach across repositories, because the lease lives in the CALLING repo's
  `specs/.contention-manifest/` and `commit-source-store-path.sh` takes no `--task` argument at
  all; (b) any commit that bypasses `git-commit-phase.sh` — a direct `git-commit-scoped.sh` call
  for a V10-containment-veto recovery sub-commit, or any hand-run commit like the one that
  motivated this task — has zero source-store awareness, since `source-store-path-lib.sh`
  classification is wired only into `git-commit-phase.sh`, `validate-artifact.sh`, and
  `plan-file-scope-harvest.sh`, never into `git-commit-scoped.sh` itself.
- Part 2's gap is real and fully unaddressed: `index-entries.json`'s `summary` field and an
  extension README's descriptive row are both hand-authored prose claims about a registered
  context note's content, verified today only for *presence* (schema Rule T) and the
  *mechanically derived* `line_count` field (Rule R) — nothing checks `summary` text against the
  note's actual content, and no rule in `plan-format.md` or `planner-agent.md` currently prompts
  a plan to enumerate registration descriptions when it rewrites a registered note's content.
- Recommended approach: close Part 1's gap (b) first (cheapest, highest-leverage — a documented
  recipe plus an explicit prohibition on bypassing `git-commit-phase.sh` for a source-store path
  outside its V10 recovery carve-out), decide gap (a) as a documentation-only ruling mirroring
  524's (no new cross-repo lease infrastructure, given no observed caller population yet), and
  close Part 2 via a new subsection in `plan-format.md` modeled on the existing
  "Coupled-generated-surface declaration obligation" pattern.

## Context & Scope

This is a `meta` task migrated from the BimodalLogic repository and already carries a prior
ruling (recorded inline in its own description) that narrowed Part 1's scope after
`scripts/commit-source-store-path.sh` was built by a later, independent task. This research
re-verifies that ruling against the current source-store state (per the Recorded Starting
Position disclaimer — the description is 57+ days old and nothing in it was pre-verified) and
scopes the two deliverables precisely enough for a plan to phase.

Task 524 (`scoped_commit_staged_vs_worktree_divergence`), this task's declared dependency, is
archived/completed. Its ruling is load-bearing for Part 1 and is summarized in Findings below.

## Findings

### Codebase Patterns

**Part 1 — commit-source-store-path.sh already exists and is wired at phase closure only.**

- `agent-system/extensions/core/scripts/commit-source-store-path.sh` commits exactly ONE
  `file_scope` path, already classified `SOURCE_STORE` by `scripts/lib/source-store-path-lib.sh`,
  in its OWN repository (a repository different from the one running the calling dispatch). Usage:
  `commit-source-store-path.sh <target_root> <relative_path> <message> <session_id>` — four
  positional arguments, no `--task` / lease parameter of any kind.
- It stages with `git -C "$target_root_arg" add -- "$relative_path"` (the WHOLE file at that one
  path, not a sub-file hunk), then commits with `git -C "$target_root_arg" commit -m "..." --
  "$relative_path"`. Its only concurrency guard is Refusal 7: a pre-existing `index.lock` in the
  target repo's git dir causes a refusal (exit 7) — this is a one-shot existence check at call
  time, not an acquired/held lease, so it is race-prone under true concurrency (TOCTOU: another
  writer could create the lock a moment after this check passes).
- `git-commit-phase.sh` is the ONLY call site: it classifies every `files_touched` path via
  `source-store-path-lib.sh`, buckets `SOURCE_STORE`/`OUT_OF_REPO` entries separately from
  this-repo entries, routes this-repo entries through `git-commit-scoped.sh` as before, and — for
  each SOURCE_STORE-classified path, grouped by its resolved extension/toplevel — calls
  `commit-source-store-path.sh` once per path (lines ~869-904). This happens strictly at
  **phase closure** inside the implementation lifecycle; `git-commit-phase.sh` is never called
  during research or plan artifact commits.
- `source-store-path-lib.sh` classification is consumed in exactly three other places:
  `validate-artifact.sh` and `plan-file-scope-harvest.sh` (both read-only classification/
  validation, not commit routing) and `git-commit-phase.sh` itself. **`git-commit-scoped.sh` has
  no awareness of `source-store-path-lib.sh` at all** — it resolves its own `PROJECT_ROOT` via
  `common_repo_root "$SCRIPT_DIR" 2` (now at line 442, not line 233 as the task description
  states — the mechanism is unchanged but the line number has drifted since the description was
  written 57+ days ago) and `cd`s there unconditionally (line 493) before staging. A caller that
  invokes `git-commit-scoped.sh` directly against a path that does not exist under that
  `PROJECT_ROOT` (because it is a source-store path resolving to a second repository) gets
  whatever `git add -- <pathspec>` does against a nonexistent relative path in the wrong
  directory — not a source-store commit.
- `general-implementation-agent.md` explicitly sanctions exactly one direct-`git-commit-scoped.sh`
  bypass of `git-commit-phase.sh`: recovering a single path vetoed by `git-commit-scoped.sh`'s own
  V10 containment guard (lines ~1097-1100: "commit that specific path via
  `.claude/scripts/git-commit-scoped.sh` directly — never a widened pathspec... and never a
  second `git-commit-phase.sh` call"). If the vetoed path happens to be SOURCE_STORE-classified,
  this sanctioned recovery path silently has no source-store route — a second, narrower instance
  of gap (b) below, inside an already-documented recovery procedure.

**Task 524's ruling (consulted because this task depends on it) — single-repo only.**

Task 524 ruled definitively (documentation only, no new gate) that `git-commit-scoped.sh`'s own
unconditional `git add` re-stages the FULL working-tree content of every positive pathspec before
its commit — a second, independent working-tree-wins mechanism alongside the already-known
whole-file staging. It explicitly named the two sanctioned remedies for a foreign co-located hunk:
the first-claim contended-path lease (`--task <task_number>`, consulting
`specs/.contention-manifest/*.json` and claiming via `task-lock.sh` against
`specs/.contention-claims/<path>`) and per-dispatch working-tree isolation. **Both remedies are
scoped to the CALLING repository's own `specs/` tree and `git-commit-scoped.sh`'s own `--task`
plumbing.** Neither extends to `commit-source-store-path.sh`'s second-repository commit, which
has no `--task` parameter, no contention-manifest read, and no claim/lease mechanism of any kind.
This is the open remainder the task's own "RE-MEASURED AND RULED" note names ("the foreign-hunk
case... decide both only after scoped_commit_staged_vs_worktree_divergence (524) has ruled") —
524's ruling answers the single-repo case but does not, by itself, resolve the cross-repo case;
it only tells us what the cross-repo case is missing relative to the single-repo baseline.

**Part 2 — registration-description staleness has no mechanical or plan-time check today.**

- `index-entries.json` entries (verified against `agent-system/extensions/lean/index-entries.json`,
  46 entries) carry a hand-authored `summary` string field alongside the path, `line_count`,
  `domain`, `subdomain`, `load_when`, and `keywords` fields.
- `check-extension-docs.sh` Rule T checks only that `summary` is *present* (schema conformance);
  Rule R checks only the *mechanically derived* `line_count` field against the actual file's line
  count. No rule anywhere checks whether `summary`'s TEXT still accurately describes the note's
  current content — this is inherently a semantic check no script can perform, which is exactly
  why it belongs at plan-authoring time (a human/agent judgment call), not as a new script gate.
- `plan-format.md` already has a directly analogous, working pattern for a DIFFERENT kind of
  registration staleness: the "Coupled-generated-surface declaration obligation" (around line
  314). It requires that a phase moving a quantity a generated artifact DERIVES (e.g. `line_count`)
  must declare that derived artifact as an edit target in the same phase's `Files to modify`
  block — explicitly citing `index-entries.json`'s `line_count` as its own worked example. This
  existing obligation is about a MECHANICALLY-derived field going stale; Part 2 is about a
  HAND-AUTHORED prose field (summary / README row) going stale when the underlying content it
  describes is rewritten — same shape of hazard (content changes, a separate registration
  artifact keeps asserting the old claim), different detectability (content drift here cannot be
  checked by a script; it must be *enumerated as a review target* for a human/agent to re-read
  and confirm or correct).
- Neither `plan-format.md` nor `planner-agent.md` (Stage 4 "Decompose into Phases", where
  `Files to modify` lists are built) contains any text mentioning "registration",
  "index-entries.json" summary accuracy, or a README-row review obligation. This confirms the gap
  is real, not merely undocumented-but-already-enforced elsewhere.

### Generated/Derived Companion Surfaces

- `index-entries.json`'s `line_count` field is a generated/derived companion surface of every
  `context/**` file it indexes, owned by `generate-context-line-counts.sh` and auto-repaired by
  `deploy-headless.sh`. Its `summary` field is the OPPOSITE: hand-authored, and NOT regenerated by
  any script — this is precisely why Part 2's deliverable must be a plan-time review obligation
  rather than a generator fix. A plan implementing Part 2 that edits `plan-format.md` does not
  itself move any derived quantity in `index-entries.json`, so no companion-surface declaration is
  owed for that edit.
- A plan implementing Part 1 (editing `commit-source-store-path.sh`, `git-commit-scoped.sh`,
  and/or `source-store-deploy-boundary-narrative.md`) touches no file whose own `line_count` or
  other derived field would silently drift as a side effect beyond the ordinary
  `index-entries.json` `line_count` entries for whichever `context/**` doc is edited (already
  covered by the existing, generic coupled-surface obligation — no NEW coupling is introduced).

## Recommendations

1. **Part 1, gap (b) — close first, documentation + a narrow code change.** Document, in
   `source-store-deploy-boundary-narrative.md`, that a SOURCE_STORE-classified path must be
   committed via `git-commit-phase.sh` (which already routes it through
   `commit-source-store-path.sh`), never via a direct `git-commit-scoped.sh` call, with exactly
   one sanctioned exception: the already-documented V10-veto single-path recovery in
   `general-implementation-agent.md`. For THAT one exception, add an explicit branch — when the
   vetoed path is itself SOURCE_STORE-classified, recover via `commit-source-store-path.sh`
   directly rather than `git-commit-scoped.sh` — closing the narrower instance of gap (b) inside
   an already-documented procedure. This is a small, additive change: one new conditional branch
   in the agent's recovery guidance, plus the narrative documentation.
2. **Part 1, gap (a) — rule it the same way 524 did: documentation only, no new cross-repo lease,
   UNLESS a concrete caller population is found.** Before committing to this, grep the full
   source-store extension tree for any existing orchestrator cycle that dispatches two concurrent
   tasks against overlapping `file_scope` entries inside the SAME second-repository file (the
   cross-repo analog of 524's single-repo check). If none is found — matching 524's own evidence
   standard ("a repository-wide grep found zero... call sites") — document the limitation
   verbatim in `commit-source-store-path.sh`'s own header (mirroring `git-commit-scoped.sh`'s
   524-added header language) and in the narrative doc, rather than building new cross-repo lease
   plumbing with no demonstrated caller. If a caller population IS found, the task should be
   escalated/re-scoped rather than resolved inline here, since a cross-repo lease needs a decision
   on where the lease state lives (a question the task's own description already flags as
   depending on a repo-root resolution this research confirms is NOT how it will be solved — the
   lease would need to live in the committed repo, which `commit-source-store-path.sh` does not
   currently reference at all).
3. **Part 2 — add a new `plan-format.md` subsection, modeled directly on
   "Coupled-generated-surface declaration obligation".** Require: whenever a plan phase rewrites
   the CONTENT (not merely metadata) of a registered context note, that note's registration
   descriptions — its extension's README.md row (where one exists) and its
   `index-entries.json` `summary` field — are enumerated as REVIEW targets in the same phase's
   `Files to modify` block (or an equivalent explicit checklist item), with an explicit
   instruction that "no registration change required" is a conclusion the phase must reach after
   reading both descriptions against the new content, never a default assumption. This mirrors the
   existing obligation's shape (declare the coupled surface in the SAME phase that moves the
   quantity) while correctly treating accuracy-checking as a judgment call rather than a
   mechanical regeneration step, since no script can verify prose-summary accuracy. Wire the same
   obligation into `planner-agent.md` Stage 4 (Decompose into Phases), where `Files to modify`
   lists are already built, as a one-line cross-reference to the new `plan-format.md` subsection.

## Decisions

- Part 1's `--repo-root` option on `git-commit-scoped.sh` is confirmed NOT the right fix (per the
  task's own prior ruling, re-verified here): `commit-source-store-path.sh` already does this job
  and is the right extension point for any further fix, not `git-commit-scoped.sh` itself.
- Part 1 should be phased as two independent, separately-decidable sub-deliverables (gap (a),
  gap (b)) rather than one undifferentiated "source-store-aware commit path" phase — they have
  different risk profiles (b is a documentation + small code change with a clear caller; a is a
  ruling that may turn out to need no code at all).
- Part 2 should be implemented as a `plan-format.md` standard addition (not a new script gate),
  since the underlying check (does this prose still describe this content accurately) is not
  mechanically decidable.

## Risks & Mitigations

- **Risk**: Building cross-repo lease infrastructure for gap (a) when no caller currently needs
  it adds complexity with no measured benefit, mirroring exactly the over-engineering 524 avoided
  for the single-repo case. **Mitigation**: require the same grep-for-callers evidence step 524
  used before deciding, and default to documentation-only absent a demonstrated population.
- **Risk**: A plan implementing Part 2 could be satisfied by a purely procedural `plan-format.md`
  edit that nobody actually reads at plan-authoring time, reproducing exactly the failure mode
  that motivated this task (the planner's "no registration change required" line did not
  anticipate the overturned claim). **Mitigation**: phrase the new obligation as a structural
  requirement on the `Files to modify` block (an enumerable checklist item a plan reviewer can
  verify is present), not merely advisory prose, mirroring how the existing coupled-surface
  obligation is phrased as a MUST on the phase's own file list.
- **Risk**: The V10-veto recovery branch recommended for gap (b) touches
  `general-implementation-agent.md`, a large, heavily cross-referenced agent file; a plan should
  scope this as a single additive branch near the existing lines ~1097-1100 language, not a
  broader rewrite, to avoid territory collisions with concurrent tasks touching that same file
  (none declared in this dispatch's Territory block, but the file is large and frequently touched
  across the system).

## Context Extension Recommendations

- **Topic**: Cross-repository concurrency guards for source-store commits.
- **Gap**: `context/standards/source-store-deploy-boundary-narrative.md` documents the resolution
  procedure and exceptions for editing a source-store path, but says nothing about concurrency —
  unlike `git-staging-scope.md`'s Concurrency Qualifier section, which exists specifically to
  cover this for the single-repo case. Once gap (a) above is ruled, its outcome (documentation-only
  limitation statement, or a lease mechanism) belongs in this narrative doc as a new subsection
  analogous to `git-staging-scope.md`'s Concurrency Qualifier.
- **Recommendation**: whichever plan implements Part 1 should add this subsection as part of its
  own deliverable rather than leaving it as a separate follow-up — the two are the same finding at
  two different repository scopes, and splitting them risks the narrative doc going stale again
  the same way the originating incident's registration descriptions did.

## Appendix

- Search queries / commands used: `jq` queries against `specs/state.json` for task 536 and 524;
  `find`/`grep` across `agent-system/extensions/core/scripts/` for
  `commit-source-store-path.sh`, `git-commit-phase.sh`, `git-commit-scoped.sh`,
  `source-store-path-lib.sh` call sites; `grep` across `plan-format.md` and `planner-agent.md` for
  "registration"/"index-entries"/"README.md row" (zero hits, confirming the gap); read of task
  524's archived summary and plan; read of `agent-system/extensions/lean/index-entries.json` to
  confirm the `summary` field's hand-authored nature.
- References: `agent-system/extensions/core/scripts/commit-source-store-path.sh`,
  `agent-system/extensions/core/scripts/git-commit-phase.sh`,
  `agent-system/extensions/core/scripts/git-commit-scoped.sh`,
  `agent-system/extensions/core/scripts/check-extension-docs.sh` (Rules R/T),
  `agent-system/extensions/core/context/formats/plan-format.md` (Coupled-generated-surface
  declaration obligation, ~line 314), `agent-system/extensions/core/agents/general-implementation-agent.md`
  (V10 recovery guidance, ~lines 1097-1100), `agent-system/extensions/core/context/standards/git-staging-scope.md`
  (Concurrency Qualifier, ~line 286), `specs/archive/524_scoped_commit_staged_vs_worktree_divergence/summaries/01_scoped-commit-divergence-ruling-summary.md`.
