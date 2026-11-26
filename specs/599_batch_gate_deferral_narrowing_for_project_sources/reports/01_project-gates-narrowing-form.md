# Research Report: Batch Gate Deferral Narrowing for Project Sources

**Task**: 599 - Batch Gate Deferral Narrowing for Project Sources
**Started**: 2026-11-26T18:45:00Z
**Completed**: 2026-11-26T19:40:00Z
**Effort**: medium
**Dependencies**: None blocking; shares file territory with concurrent siblings (see Territory note below)
**Sources/Inputs**: Codebase exploration only (agent-system/extensions/core source store), git history
**Artifacts**: This report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The repository has **already reserved, but not yet resolved**, the exact declaration surface
  this task needs: `verification_scope.project_gates` in `.claude-extensions.json`, explicitly
  named in `context/standards/repo-level-declarations.md`'s "Decisions Settled" section as
  "owned by the project-sources narrowing record" — i.e. this task.
- The sibling field, `verification_scope.closing_gate`, was resolved by task 651
  (orchestration_close_owns_full_battery): a repo declares one arbitrary CLI command, and Move
  4's batch gate stage runs it in place of `verify-deploy.sh` for the once-per-batch full close.
  **That precedent already settles the FACE 2 prior-record fork in favor of "resolve from the
  target repository's own declared gate set," not "decline to supersede."** `project_gates`
  should follow the same posture, at the per-phase (Mechanism A) level that `closing_gate` does
  not reach.
- The originally-described gap ("touched paths outside the deploy tree have no narrowing form
  at all") is **partially closed already**: `scripts/verify-touched.sh` (added by task 650,
  2026-11-18) now resolves against the whole repository by default (`tree_roots` defaults to
  `["."]`) and classifies any path with no matching suite/lint row as OWED-NOT-PAID — a durable
  debt discharged only by the batch's once-per-invocation full/declared-`closing_gate` run. A
  Lean-library or markdown-only phase is no longer met with silence; it is met with a correctly
  deferred, never-forgiven debt record. What is **not** yet true is that this OWED path runs
  anything that actually exercises the project's own build/proof/lint correctness in the
  interim — it only runs a cheap, unrelated `--cost-class free` agent-system suite set as a
  placeholder, and the debt is only discharged by whatever `closing_gate` the repo declares
  (which may itself be `verify-deploy.sh`, i.e. still nothing project-specific, if the repo never
  declares one).
- A second, independent, currently-live defect was found and should be fixed in the same change:
  the composed directive and `plan-format.md`'s "Batch-aware deferral" subsection both instruct
  the no-argument `verify-touched.sh` invocation, whose documented default derivation is "the
  union of the working tree plus everything committed since the default branch" — exactly the
  mechanism that produced the measured 118-suite widening in the 2026-11-25 evidence. The fix is
  to interpolate the phase's own touched files as explicit `PATH...` arguments, which
  `verify-touched.sh` already supports and documents as overriding the default derivation
  entirely.
- A third, smaller defect: `context/contracts/batch-gate-stage.md`'s "Narrowing-invocation paths
  are resolved, not hardcoded" section still describes the first narrowing form as `run-all.sh
  --only SUITE[,SUITE...]`, which is stale — the composer (`orchestrate-build-dispatch.sh`) and
  `plan-format.md` were both updated by task 650 to name `verify-touched.sh` instead. This
  directly fails the task's own stated requirement that the directive, `batch-gate-stage.md`,
  and `plan-format.md` "must all agree."

## Context & Scope

This task is FACE 2 (by the migrated prior record's own framing) of a now-abandoned predecessor,
re-measured three times since: once via a BimodalLogic migration (Lean/typst paths outside the
deploy tree with no applicable form at all), once via a second live consumer (sf1-engine's
three-root harness), and once via this repository's own 2026-11-25 evidence (two implement
dispatches inside the deploy tree that nonetheless ran the unnarrowed `verify-touched.sh`
instead of a named form). The scope of this research was to determine, by reading the CURRENT
state of the composer, the contract docs, and the declaration-surface schema (not the
dispatch's own historical description, which predates several intervening changes), exactly
what gap remains and what shape the remedy should take.

The scope explicitly excludes repairing this repository's own gates (`.githooks/pre-commit`,
`scripts/typst-sync-check.sh`, `scripts/check-module-invariants.sh`, the nolint allowlist, the
generated `typst/generated/status.typ` and README inventory blocks) — those are correct as they
stand and are themselves candidate *examples* of a `project_gates` entry this nvim repository
could declare, not something this task edits directly.

**Territory note**: this task's dispatch carries no declared `file_scope` of its own (none shown
in the Territory block), but concurrent siblings 452, 551, 650(already landed), 680, 684, 704,
726, and 618 touch adjacent files in the same source tree (`plan-format.md`,
`validate-artifact.sh`, `orchestrate-cycle-postflight.sh`, `suite-selection-map.data`,
`unmapped-fallback-lib.sh`, `report-suite-coverage.sh`). The implementation phase for this task
must re-read every file immediately before editing it per the Cross-Task Territory protocol,
and must not touch `suite-selection-map.data`, `suite-selection-noclass.data`,
`unmapped-fallback-lib.sh`, or `report-suite-coverage.sh` — those four files are owned by task
726 (`populate_suite_selection_map_for_narrowing`), a different concern (shell-suite mapping)
from this task's `project_gates` concern (project-specific build/proof gates).

## Findings

### Codebase Patterns

**1. `verification_scope.project_gates` is a reserved, unresolved field, explicitly earmarked
for this task.**

`agent-system/extensions/core/context/standards/repo-level-declarations.md` (lines 128-137,
179-182, 229-232) documents the full `verification_scope` object schema:

```json
{
  "verification_scope": {
    "tree_roots": ["<repo-root-relative dir>", "..."],
    "project_suite_roots": ["<repo-root-relative dir>", "..."],
    "resolver": { "command": "...", "compose": "union" },
    "project_gates": "<reserved for the project-sources record>",
    "closing_gate": "<reserved for the orchestration-close record>"
  }
}
```

The "Decisions Settled" section states explicitly:

> `project_gates`: still reserved, unresolved by this record. Owned by the project-sources
> narrowing record... A future reader resolving `project_gates` should read this document's
> existing `project_gates`/`closing_gate` bullet in the Entry Schema above before adding a
> second, competing declaration surface.

`scripts/lib/verification-scope-lib.sh`'s header (lines 28-33) repeats the same reservation and
explicitly states the library "does not read or validate it" — i.e. no reader function exists
yet. `scripts/tests/test-verification-scope-lib.sh:101-104` only asserts that the reserved key
is *ignored*, never rejected, by today's reader — a placeholder test, not coverage of real
behavior.

**2. The sibling field `closing_gate` was resolved by task 651, and its resolution already
settles the FACE 2 fork.**

`context/contracts/batch-gate-stage.md`'s "Evidence Base" section (and
`repo-level-declarations.md`'s "Decisions Settled" entry for `closing_gate`) describe the
landed design: a repository may declare `verification_scope.closing_gate` as a single shell
command emitting `^FINDING `-prefixed lines; Move 4's batch gate stage
(`scripts/orchestrate-batch-gate.sh`) invokes that command instead of `verify-deploy.sh` for
BOTH its Capture and Confirm snapshots, with one deliberate loud-failure exception
(`[CLOSING-GATE-UNUSABLE]`) breaking the surface's otherwise-universal fail-open posture. This
is a fully worked example of "resolve a narrowing/closing invocation from the target
repository's own declared gate set" (the FACE 2 prior record's option A), landed and tested,
one commit (`4b54e5432`, "task 651 phase 6: run the consumer repository's own declared closing
gate") after the sibling field was reserved. Declining to supersede (`option B`) was not chosen
for the adjacent field, and nothing in the current design suggests `project_gates` should choose
differently — the two fields sit on the same object specifically so a reader resolving one uses
the same posture for the other (`repo-level-declarations.md`'s "Why one key, not three"
section).

**3. The originally-measured "no form reaches it at all" case is already narrowed by task 650's
`verify-touched.sh`, via OWED-NOT-PAID classification — but that is a deferral, not a check.**

`scripts/verify-touched.sh` (added 2026-11-18, commit `b618b3352`) resolves its tree root via
`verification_scope_tree_roots`, defaulting to `["."]` — the whole repository, not just the
deploy tree. Any touched path (Lean sources, typst-generated files, markdown) that resolves to
neither an explicit suite-map row nor a noclass lint row falls to
`scripts/lib/unmapped-fallback-lib.sh`'s OWED-NOT-PAID branch: it runs a small, UNRELATED
`run-all.sh --cost-class free` set (agent-system's own cheap suites) and appends a durable
`records/full-sweep-owed.jsonl` row, discharged only by a later clean, unnarrowed (`scope:
"full"`) batch-gate run (`context/contracts/batch-gate-stage.md`'s "Owed-Sweep Discharge"
section). This closes the *silence* half of the original gap (an agent is never told "nothing
applies here") but not the *correctness* half: the cheap fallback set does not exercise the
Lean/typst/project build at all, and the eventual discharge only runs whatever `closing_gate`
the repo declares — which may itself still be `verify-deploy.sh` (agent-system-scoped) if no
`closing_gate` is declared. `project_gates` is the missing piece that lets a phase whose touched
files land in a declared project root get *immediately* checked by the real, scoped,
project-specific command rather than merely recorded as owed and deferred.

**4. A live, independently-fixable defect: the directive's own text mandates the WIDEST, not
the narrowest, `verify-touched.sh` invocation.**

`orchestrate-build-dispatch.sh` lines 761-767 (current, live code):

```
echo "\`bash ${resolved_verify_touched}\` (no arguments: it derives touched paths itself"
echo "from the working tree plus the committed diff against its own determined base;"
...
```

`plan-format.md`'s "Batch-aware deferral" subsection (lines 601-604) documents the identical
no-argument form as the sanctioned invocation. But `verify-touched.sh`'s own header documents
its default (no-`PATH`-argument) derivation as "the union of... every uncommitted change... PLUS
every path that differs between `git merge-base <base> HEAD` and HEAD — i.e. everything this
branch has committed since diverging from `<base>`" — not merely this phase's own edits. The
2026-11-25 evidence (two implement dispatches that read this exact directive text, ran the
bare no-argument form as instructed, and widened to 118 suites) is the direct, reproducible
consequence of this instruction, independent of anything to do with project sources. The fix is
local and small: interpolate the phase's own touched/modified files as explicit `PATH...`
arguments (the script already documents `PATH...` as "Explicit touched paths, overriding the
default derivation entirely") rather than naming the bare, argument-free form.

**5. `context/contracts/batch-gate-stage.md` has drifted from the composer it documents.**

Its "Narrowing-invocation paths are resolved, not hardcoded" section (lines 16-28) still
describes the first narrowing form as "a scoped `run-all.sh --only SUITE[,SUITE...]`" and the
deployed-mirror candidate as `.claude/scripts/tests/run-all.sh` — both stale. The actual composer
code (`orchestrate-build-dispatch.sh` lines 675-690) and `plan-format.md` (already corrected,
see Finding 4) resolve `verify-touched.sh` as the first form, not `run-all.sh --only`. This
single-file drift is exactly the kind of inconsistency the task's own description calls out:
"the directive, `context/contracts/batch-gate-stage.md`..., and `plan-format.md`'s
'Batch-aware deferral' subsection must all agree."

**6. Precedent for a declarative registry already exists in-repo, confirming the dispatch's own
suggested pattern.**

`scripts/gate-registry.data` is a flat, TAB-separated, 9-field declarative registry (id, name,
invoke, dependencies, requires_source_store, timeout_s, cost_class, serialized, input_corpus)
for agent-system's OWN ~29 gates, consumed by `scripts/lib/gate-registry-lib.sh`'s
`gate_registry_execute`. It is NOT, and cannot be, the home for `project_gates`: it is
agent-system's own corpus-scoped registry, hardcoded to the deploy tree's gates, exactly the
thing the dispatch text warns against reusing ("project-gate names are repository-specific, so
they must be resolved or declared, never hardcoded into core"). `project_gates` must instead
live in the per-repo `.claude-extensions.json` declaration surface (the same surface
`closing_gate` and `tree_roots` already use), with `gate-registry.data`'s row-shape (a stable
ID, an invocation, a cost class, and — critically — an `input_corpus` match predicate) as the
PATTERN to imitate, not the file to extend.

### External Resources

Not applicable — this is a closed, self-contained orchestration-mechanism question entirely
internal to this codebase; no external documentation or library research applies.

## Recommendations

1. **Resolve `project_gates` as an array of declared project-gate objects on
   `verification_scope`**, each with (at minimum) a stable name, a single shell command (same
   `^FINDING `-prefixed-output contract `closing_gate` already requires, so a matched entry's
   output composes with the existing Capture/Confirm/Attribute pipeline if it is ever run at the
   batch level too), an `input_corpus` match predicate (path-prefix list, mirroring
   `gate-registry.data`'s own field of the same name), and a boolean or flag-name field stating
   whether the command accepts explicit touched-path arguments (so the composer can pass the
   phase's own touched files when supported, and fall back to a detached full run with
   `bounded-build-waiter.md`'s idiom when not). Add a new
   `verification_scope_project_gates <repo_root>` reader function to
   `scripts/lib/verification-scope-lib.sh`, fail-open exactly like its four existing siblings
   (absent/malformed -> empty array, never a hard failure).
2. **Give `orchestrate-build-dispatch.sh`'s `## Batch Gate Deferral` block a third resolution
   step**: after resolving `resolved_verify_touched`/`resolved_verify_deploy` as today, also
   resolve `verification_scope_project_gates`; for the phase(s) named by the directive, compute
   which declared entries' `input_corpus` prefixes match ANY of that phase's own touched files
   outside the two existing forms' coverage, and name the matching command(s) as a third,
   equally-legitimate scoped-discharge option, with the same "record this as the scoped
   discharge" obligation the existing two forms carry. When NO declared `project_gates` entry
   matches an otherwise-unreachable touched path, the directive should explicitly say so and
   point at the existing OWED-NOT-PAID + `closing_gate` deferral path (Finding 3) as the
   sanctioned fallback — this is the "no applicable narrowing form" clause the task's remedy
   options describe, but framed as a fallback rung below `project_gates` rather than a
   replacement for it, since the deferral path already exists and already upholds the
   never-forgiven invariant.
3. **Fix the no-argument `verify-touched.sh` invocation independently of the above** (Finding
   4): change both the composer's emitted text and `plan-format.md`'s "Batch-aware deferral"
   wording to interpolate the phase's own touched/modified files as explicit `PATH...`
   arguments. This is the highest-confidence, best-evidenced fix in this report (reproduced
   twice on 2026-11-25) and should ship even if `project_gates` resolution is deferred to a
   later phase of this same task's plan.
4. **Reconcile `batch-gate-stage.md`'s stale "Narrowing-invocation paths are resolved, not
   hardcoded" section** (Finding 5) with the current `verify-touched.sh`-based text in
   `orchestrate-build-dispatch.sh` and `plan-format.md`, and extend it to describe the new third
   `project_gates` form once implemented, so all three documents the task names explicitly stay
   in agreement.
5. **Extend `scripts/tests/test-orchestrate-build-dispatch.sh`'s Group 19** with: (a) a case
   asserting the emitted directive now names explicit touched-path arguments rather than the
   bare no-argument form; (b) a case planting a `.claude-extensions.json` with a
   `verification_scope.project_gates` entry whose `input_corpus` matches a synthetic touched
   path outside the deploy tree, asserting the directive names that entry's command; (c) a case
   with no matching `project_gates` entry, asserting the directive falls back to naming the
   OWED/`closing_gate` deferral explicitly rather than staying silent.
6. Do not duplicate `suite-selection-map.data`/`suite-selection-noclass.data`/
   `unmapped-fallback-lib.sh`/`report-suite-coverage.sh` — those remain task 726's territory and
   address a different axis (shell-suite coverage mapping) from `project_gates` (project-level
   build/proof gates).

## Decisions

- **The FACE 2 prior-record fork is decided: resolve `project_gates` from the target
  repository's own declared gate set (option A), not decline-and-say-so (option B).** This
  follows directly from the sibling `closing_gate` field's own already-landed resolution
  (Finding 2) — the two reserved fields exist side-by-side on the same object precisely so a
  reader resolving one follows the same posture for the other, and nothing distinguishes the
  per-phase case from the per-batch case in a way that would justify a different answer.
- **The "declare, not hardcode" requirement is met by placing `project_gates` on
  `.claude-extensions.json`'s existing `verification_scope` key**, never on
  `scripts/gate-registry.data` (which is agent-system's own fixed corpus, not a per-repo
  declaration surface) and never as a second, competing top-level key (explicitly warned
  against in `repo-level-declarations.md`'s "Why one key, not three" section).
- **The no-argument `verify-touched.sh` defect (Finding 4) is treated as in-scope for this
  task**, not a separate task, because it is the directive text this exact task is chartered to
  fix, and the 2026-11-25 evidence cited in the dispatch is itself evidence of this specific
  defect, not only of a missing third form.
- **Rejected alternative**: hardcoding a fixed set of "well-known" project-check script names
  (e.g. always trying `lake build`, always trying a Lean-specific checker) directly into
  `orchestrate-build-dispatch.sh`. Rejected because it reintroduces exactly the
  "repository-specific names hardcoded into core" problem the dispatch explicitly warns against,
  and because the `closing_gate` precedent already establishes a declared-command surface as the
  house answer to this exact class of problem.

## Risks & Mitigations

- **Risk**: a declared `project_gates` command that cannot be scoped to explicit touched paths
  (e.g. a Lean build that must see the whole project) could reintroduce a full, expensive sweep
  per phase, defeating the deferral's cost-reduction purpose. **Mitigation**: the schema's
  "supports path args" field lets an unscopable command still run, but DETACHED with the
  `bounded-build-waiter.md` idiom (as the existing UNMAPPABLE CRITERION clause already mandates
  for an unscoped named check), never as a blocking foreground call; and the directive text
  should prefer the OWED/`closing_gate` deferral over an unscopable `project_gates` entry when
  the plan's own declared tier allows it, so the choice of "run now, scoped" vs. "defer, once
  per batch" stays an explicit trade-off stated in the directive rather than silently always
  picking the more expensive option.
- **Risk**: adding a third resolution branch to an already-complex composer function increases
  the chance of a byte-identity regression in the Group 19 "flag absent -> no change" assertion.
  **Mitigation**: gate the entire `project_gates` resolution block behind the same
  `[ "$phase" = "implement" ] && [ "$batch_gate_deferral_flag" = "true" ]` conjunct the existing
  two-form resolution already uses, and extend (never replace) the existing Group 19 byte-
  identity assertion.
- **Risk**: a repository declaring a malformed `project_gates` array could silently produce no
  third form with no visible warning, reproducing the original "silence" failure mode in a new
  guise. **Mitigation**: follow `verification-scope-lib.sh`'s existing fail-open-with-explicit-
  default convention — malformed input yields an empty array (no third form offered), which is
  observably identical to "none declared," not a new, less legible failure state.

## Context Extension Recommendations

- **Topic**: `project_gates` schema and resolution contract.
- **Gap**: `context/standards/repo-level-declarations.md`'s "Decisions Settled" section
  currently has only a stub entry ("still reserved, unresolved by this record"). Once this task
  lands, that entry needs the same depth of writeup `closing_gate`'s entry already has
  (consumer, invocation contract, fail-open table row, loud-failure exceptions if any).
- **Recommendation**: when implementing, update that "Decisions Settled" bullet in the same
  change that adds the reader function, mirroring `closing_gate`'s entry structure exactly, so a
  future reader resolving an adjacent reserved field (there are none left on this object after
  this task, but the pattern should stay legible for the next one added elsewhere) has a worked
  second example, not just one.

## Appendix

**Search queries / commands used**:
- `jq -r '.extensions.core.source_dir' .claude-extensions.json` — source store resolution
- `grep -n "Batch Gate Deferral" -A 60 scripts/orchestrate-build-dispatch.sh`
- `grep -n "resolved_verify_touched\|resolved_verify_deploy\|run_all_candidates\|verify_deploy_candidates\|verify_touched_candidates" scripts/orchestrate-build-dispatch.sh`
- `git log --oneline -15 -- scripts/orchestrate-build-dispatch.sh` / `-- context/contracts/batch-gate-stage.md`
- `git show --stat 77862fd26` (task 650 phase 7 commit)
- `grep -n "project_gates" --include=*.md --include=*.sh -r .`
- Direct reads of: `scripts/verify-touched.sh` (header), `scripts/lib/unmapped-fallback-lib.sh`,
  `scripts/lib/verification-scope-lib.sh`, `context/standards/repo-level-declarations.md`,
  `context/contracts/batch-gate-stage.md`, `context/formats/plan-format.md` ("Batch-aware
  deferral" / "Unmappable criterion" subsections), `scripts/gate-registry.data` (header),
  `scripts/tests/test-orchestrate-build-dispatch.sh` (Group 19 header).

**Key references**:
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` (lines 122-232)
- `agent-system/extensions/core/scripts/lib/verification-scope-lib.sh` (full file, esp. lines
  1-70)
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` (lines 663-824)
- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` (lines 1-60, 140-230)
- `agent-system/extensions/core/context/formats/plan-format.md` (lines 582-648)
- `agent-system/extensions/core/scripts/verify-touched.sh` (header, lines 1-80)
- `agent-system/extensions/core/scripts/lib/unmapped-fallback-lib.sh` (lines 1-60)
- `agent-system/extensions/core/scripts/gate-registry.data` (header)
- Commit `77862fd26` ("task 650 phase 7: authority rule, backend contract, and the directive
  that names one command")
- Commit `4b54e5432` ("task 651 phase 6: run the consumer repository's own declared closing
  gate")
