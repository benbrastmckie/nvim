# Research Report: Task #853

**Task**: 853 - Conclusion stage durability in gitignored specs
**Started**: 2026-12-15
**Completed**: 2026-12-15
**Effort**: small (documentation-only)
**Dependencies**: None
**Sources/Inputs**: Codebase (agent-system/extensions/core/ source store)
**Artifacts**: - specs/853_conclusion_stage_durability_in_gitignored_specs/reports/01_conclusion-stage-gitignored-durability.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Confirmed, by direct source citation: `git-commit-scoped.sh`'s V13 gate makes every
  `git-commit-scoped.sh ... -- specs/events.jsonl` call inside `conclusion-stage.md`'s Steps 4b
  and 4c a guaranteed, correctly-classified no-op (exit 8, all-ignored, or 9, partial-ignore) in
  any repository that has applied the documented whole-tree `specs/` gitignore opt-in — exactly
  the condition reported from the external measured run.
- The underlying mechanism is sound and already well-documented in isolation
  (`git-commit-scoped.sh`'s own header, `git-staging-scope.md`, and especially
  `orchestrator-runtime-files.md`'s "Durability of an ignored `specs/` tree" section), but
  `conclusion-stage.md`'s Steps 4b/4c never cross-reference any of it — a reader of the
  conclusion-stage contract alone would reasonably believe "commit that file alone" is the
  persistence step, when in a gitignored-specs repository it is a reliable no-op and the real
  persistence is the preceding, unconditional `events-append.sh` disk write.
- A second, directly-adjacent overclaim exists: `issue-log.md` and `events-format.md` both state
  unconditionally that `issues.jsonl`/`events.jsonl` are "never gitignored." That is true only
  under the default (tracked) posture or the ephemeral-class-only inner `specs/.gitignore`
  block; it is false under the whole-tree opt-in, because a parent-directory exclusion in git
  cannot be re-included by a nested, narrower rule — a fact `orchestrator-runtime-files.md`
  itself already states for the whole-tree posture generally, but neither format doc mentions
  the conditionality.
- Nothing is broken: the commit script classifies and reports the condition correctly, and
  `/telemetry --meta`'s downstream read path (`events-query.sh`) reads `specs/events.jsonl`
  directly from disk, not through git, so the evidence remains discoverable within the same
  working copy regardless of the no-op commit. The gap is purely that the conclusion-stage
  contract's prose overclaims what its own commit steps guarantee.
- Recommended fix is a documentation-only change to `conclusion-stage.md` (Steps 4b/4c, and
  optionally the "Evidence Base"/"Relationship to the Approval Ledger" sections) stating the
  actual guarantee plainly and cross-referencing `orchestrator-runtime-files.md`'s existing
  durability-consequence section, plus a small conditional qualifier added to the "never
  gitignored" sentences in `issue-log.md` and `events-format.md`.

## Context & Scope

Scope is the contract-honesty question named in the task description: what does the conclusion
stage (`agent-system/extensions/core/context/contracts/conclusion-stage.md`), specifically its
Steps 4b and 4c, actually guarantee about the durability of channel (b)/(c) evidence
(`specs/events.jsonl`) when the host repository's `specs/` tree is gitignored. No behavior
change is in scope — the task description states this explicitly, and nothing found during
research suggests the underlying mechanics (the V13 classification gate, the append-then-commit
ordering, `/telemetry --meta`'s direct-disk read path) need to change. The question is purely
what the contract document should say.

The task's cited external measurement (a `/orchestrate` run in a different repository,
`~/Projects/Sapience/sapience-hackathon`) could not be independently re-verified — that repo is
outside this one's filesystem, and the cited prior-art path
(`specs/028_row_settlement_verdict_charge_freshness_questions/issues.jsonl`) was confirmed absent
from both `specs/` and `specs/archive/` in this repository, consistent with the dispatch's own
`[UNRESOLVED PRIOR-ART PATH]` note. That citation is therefore treated as unverifiable from this
repository and is not relied on for any claim below; every claim below is grounded instead in
this repository's own live source (cited by path and, where useful, by exact script output
text).

## Findings

### Codebase Patterns

**1. The literal NOTE text in the task description is a direct, verbatim quote from this
repository's own `git-commit-scoped.sh`.**

`agent-system/extensions/core/scripts/git-commit-scoped.sh:1158`:

```
echo "NOTE: git-commit-scoped.sh is not committing -- every positive pathspec was gitignored (Verified Finding V13); this repository's own specs tree is wholly or partly gitignored, which is this repository's own configuration, not a staging failure. Path(s): ${ignored_dropped[*]}" >&2
```

This confirms the task description's "every positive pathspec was gitignored" / "Verified
Finding V13" phrasing is not paraphrase — it is the script's own designed diagnostic for exactly
this condition. "V13" in the task description and "V13" in this script's own internal gate
numbering are the same mechanism, not a coincidental naming collision.

**2. The V13 gate is deliberate, documented, and correctly classified — not a defect.**

`git-commit-scoped.sh`'s header documents exit codes `8` (all surviving positive pathspecs
dropped as gitignored — "Observability, not a staging failure — this is the repository's OWN
configuration, not a defect") and `9` (a commit succeeded but some positive pathspecs were
dropped as gitignored). Both are evaluated via
`agent-system/extensions/core/scripts/lib/specs-ignore-lib.sh`'s `path_is_gitignored()` /
`specs_tree_is_gitignored()`, a small, fail-open-by-design library whose sole job is answering
"is this path (or the whole `specs/` tree) gitignored" via `git check-ignore -q`. This is
reiterated in `.claude/rules/git-workflow.md` itself: "A wholly- or partly-gitignored `specs/`
tree reports a non-failure skip (`git-commit-scoped.sh` exit `8`/`9`) for ignored members instead
of a commit — expected, not a gap."

**3. The whole-tree gitignore posture is an explicit, hand-applied, documented opt-in — never
automatic — and its durability consequence is already fully written down, just not from
`conclusion-stage.md`.**

`agent-system/extensions/core/context/standards/orchestrator-runtime-files.md`'s "Ignore Posture
for `specs/`" section states the default is tracked (only a 32-member *ephemeral-class* inner
`specs/.gitignore` block, never the whole tree), and that a consumer repository "applies the
runbook... by hand" to add a root-level `/specs/` rule, which — because a parent-directory
exclusion in git cannot be re-included by a narrower nested rule — makes literally everything
under `specs/` ignored, including files the inner block deliberately excludes
(`.return-meta.json`, `.orchestrator-handoff.json`, `issues.jsonl`, `events.jsonl`,
`state.json`). The same file's "Durability of an ignored `specs/` tree" section states the
consequence directly: "task state, reports, plans, and summaries exist only on this working
copy's disk. No commit, branch, or repository preserves them... This project does not provide,
and does not recommend adopting, a mechanism to back up an ignored specs tree." It also states
the parallel landing-verification consequence (a specs/-only task can never satisfy
`task-landing-verify.sh`'s V2 attribution check under this posture, by design, with no
exemption).

None of this is wrong. The gap is that `conclusion-stage.md` — which is the contract whose own
Steps 4b/4c issue the commit calls that hit this exact condition — never references any of it.

**4. The write that actually matters (the `events-append.sh` call) runs unconditionally, before
and independently of the commit attempt.**

`conclusion-stage.md`'s Steps 4b/4c each issue two separate shell invocations in sequence: first
`events-append.sh` (which appends one validated JSON line to `specs/events.jsonl` under `flock`,
unconditionally, succeeding or failing purely on its own argument validation — see
`events-append.sh`'s header, "Single responsibility: build one validated JSON line... and append
it to `specs/events.jsonl`"), then `git-commit-scoped.sh` as a wholly separate command. The
append is not conditioned on the commit, and the commit's outcome (success, or the V13 no-op)
has no bearing on whether the append already landed on disk. This means the evidence genuinely
is captured in every case — the only question is what durability class it then has.

**5. `/telemetry --meta`'s consumer path reads `specs/events.jsonl` directly off disk, never
through git, so the no-op commit does not break same-working-copy discovery.**

`context/patterns/telemetry-meta-submode.md`'s Target Resolution step runs
`events-query.sh --format summary-counts` against a resolved `target_root`, and its Source 2
(conclusion-stage channel (b) evidence) runs `conclusion-promotion-candidates.sh` the same way —
both are plain filesystem reads of `specs/events.jsonl`, with no `git log`/`git show` involved.
Within the *same* working copy, the evidence recorded by Steps 4b/4c is therefore fully
discoverable by `/telemetry --meta --local` (or by a bare `/telemetry --meta` run from inside
that same repo) regardless of whether the commit landed. The durability gap is specifically:
cross-repo/cross-branch visibility, git-history auditability, and resilience to loss of that one
working copy (`orchestrator-runtime-files.md` names `git clean -fdx` as the specific one-command
total-loss vector for this posture) — not same-copy discoverability.

**6. A directly adjacent overclaim: `issue-log.md` and `events-format.md` both state
unconditionally that their files are "never gitignored."**

`agent-system/extensions/core/context/formats/issue-log.md`: "Once created, it is a normal
tracked file and is **never gitignored**. `issues.jsonl` is durable, freshness-gated
provenance — the same class as `.orchestrator-handoff.json` and `.return-meta.json`..."
`agent-system/extensions/core/context/formats/events-format.md` makes the identical claim for
`events.jsonl`. Both are true only under the default (tracked) or ephemeral-class-only posture.
Under the whole-tree opt-in that `orchestrator-runtime-files.md` itself documents, these files
*are* gitignored — the parent-directory exclusion rule applies to them exactly as it applies to
every other file under `specs/`, and `orchestrator-runtime-files.md`'s own "Verification" section
confirms this precisely: `check-runtime-file-tracking.sh`'s Check 3 ("`.orchestrator-handoff.json`
and `.return-meta.json` are **not** ignored") is explicitly *skipped* under the whole-tree-ignored
posture, "because durable provenance under an ignored `specs/` is ignored right along with
everything else." `issue-log.md`/`events-format.md`'s unconditional phrasing contradicts this
already-settled fact stated elsewhere in the same source tree. This is the same class of
contract-honesty gap the task names for `conclusion-stage.md`, affecting the two files Steps
4b/4c and the evidence base depend on most directly.

### External Resources

None consulted — this is a purely internal documentation-consistency question answerable
entirely from the source store.

### Generated/Derived Companion Surfaces

None identified. `conclusion-stage.md`, `issue-log.md`, `events-format.md`, and
`postflight-tool-restrictions.md` are all plain, hand-authored markdown contract/format files
under `agent-system/extensions/core/context/`, with no generator header or build step rewriting
them (confirmed: no `<!-- GENERATED -->`-style marker, and no script in
`agent-system/extensions/core/scripts/` renders or regenerates any of the four). Editing them
directly, then redeploying via `deploy-headless.sh` per the source-store/deploy boundary, is the
complete mechanism — no companion surface goes stale as a side effect.

## Recommendations

1. **`conclusion-stage.md` Steps 4b and 4c** (the two `git-commit-scoped.sh ... --
   specs/events.jsonl` call sites): add one short paragraph to each (or one shared paragraph
   immediately following both, since the two steps are otherwise identical in shape) stating
   plainly: in a repository whose `specs/` tree carries the whole-tree gitignore opt-in, this
   commit call reliably exits 8 or 9 (V13) rather than landing a commit — an expected, benign
   outcome of that repository's own configuration, never a defect in this stage — and that in
   that configuration the actual persistence this step provides is the immediately-preceding,
   unconditional `events-append.sh` disk write, which carries only the durability properties
   `orchestrator-runtime-files.md`'s "Durability of an ignored `specs/` tree" section already
   states (local-disk-only; no git history to recover from; vulnerable to `git clean -fdx`; not
   visible cross-repo or cross-branch). Cross-reference that section by name rather than
   restating its content.
2. **`conclusion-stage.md`'s "Evidence Base" section** (and, optionally, "Relationship to the
   Approval Ledger"): soften "durable evidence store" to name the two durability classes
   explicitly (git-history-backed under the tracked/default posture; local-disk-only under the
   whole-tree opt-in) rather than using "durable" as an unqualified term that reads as a single
   uniform guarantee.
3. **`issue-log.md` and `events-format.md`**: change "it is a normal tracked file and is never
   gitignored" to a posture-conditional statement — true under the default and
   ephemeral-class-only postures; not true under the whole-tree `specs/` gitignore opt-in, where
   it is excluded along with everything else under `specs/` (cross-reference
   `orchestrator-runtime-files.md`'s Ignore Posture / Verification sections rather than
   restating the mechanism).
4. No script, gate, exit code, or runtime behavior needs to change. `git-commit-scoped.sh`'s
   V13 classification, `specs-ignore-lib.sh`'s fail-open predicate, and `events-append.sh`'s
   unconditional write are all already correct and already match the measured behavior; this is
   a pure contract/prose correction at the three document sites above.

## Decisions

- Treated the task as strictly documentation-only, per its own explicit "NOT a behaviour change"
  instruction; no script or test changes are proposed.
- Did not attempt to re-verify the external measured session or the cited
  `specs/028_.../issues.jsonl` path, since that repository is not reachable from here; the
  `[UNRESOLVED PRIOR-ART PATH]` note in the dispatch is accepted as-is and no claim in this
  report depends on that citation resolving.
- Extended the finding to include `issue-log.md`/`events-format.md`'s "never gitignored"
  overclaim because it is the same contract-honesty defect, directly upstream of the same two
  files Steps 4b/4c depend on, and discovered incidentally while verifying the gitignore-posture
  mechanics the primary finding rests on — surfaced here for the planner to decide whether to
  fold into the same plan or split out, rather than silently left unreported.

## Risks & Mitigations

- **Risk**: editing `conclusion-stage.md`'s Steps 4b/4c could be read as loosening or
  complicating the "no gate" posture of channels (b)/(c) (they currently record unconditionally,
  with no approval gate). **Mitigation**: the added language is purely descriptive of an
  existing, already-correct outcome (the V13 no-op) and must not introduce any new conditional
  branching, gate, or skip — the commit call itself is unchanged; only the prose explaining its
  outcome in one specific repository configuration is added.
- **Risk**: a reader might conflate this task's finding with a claim that evidence is being
  *lost*. **Mitigation**: the report and any resulting plan should state clearly, as found here,
  that the evidence is captured in every case (the `events-append.sh` write is unconditional) —
  the issue is solely that the contract's prose overclaims the *git-backed* durability of that
  capture in one specific, already-documented repository posture.

## Context Extension Recommendations

None — `orchestrator-runtime-files.md` already documents the whole-tree opt-in posture and its
durability consequence in full generality; the gap is a missing cross-reference from
`conclusion-stage.md`, not a missing context file.

## Appendix

- Files read: `agent-system/extensions/core/context/contracts/conclusion-stage.md`,
  `agent-system/extensions/core/scripts/git-commit-scoped.sh` (header, V13 NOTE text at line
  1158), `agent-system/extensions/core/scripts/lib/specs-ignore-lib.sh`,
  `agent-system/extensions/core/scripts/events-append.sh` (header),
  `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` ("Ignore
  Posture for `specs/`", "Durability of an ignored `specs/` tree", "Verification" sections),
  `agent-system/extensions/core/context/standards/git-staging-scope.md` (V13 cross-references),
  `agent-system/extensions/core/context/standards/postflight-tool-restrictions.md` ("Conclusion
  Stage (Move 5) Tool Restrictions"), `agent-system/extensions/core/context/patterns/telemetry-meta-submode.md`,
  `agent-system/extensions/core/context/formats/issue-log.md`,
  `agent-system/extensions/core/context/formats/events-format.md`, `.claude/rules/git-workflow.md`.
- Searches: `grep -n "Fresh-Repo Default\|gitignor" orchestrator-runtime-files.md
  git-staging-scope.md`; `grep -n "not committing\|every positive pathspec"
  git-commit-scoped.sh`; `grep -n "gitignor" issue-log.md events-format.md`; attempted lookup of
  the cited external prior-art path (`specs/028_row_settlement_verdict_charge_freshness_questions`)
  under both `specs/` and `specs/archive/` — not found, confirming the dispatch's own
  `[UNRESOLVED PRIOR-ART PATH]` note.
