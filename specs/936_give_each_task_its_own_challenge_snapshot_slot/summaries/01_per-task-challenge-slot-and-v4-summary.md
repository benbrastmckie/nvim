# Implementation Summary: Task #936

- **Task**: 936 - Give each task its own challenge snapshot slot, and decide what V4 asserts for a regenerated path
- **Status**: [COMPLETED]
- **Started**: 2026-12-29T23:50:00Z
- **Completed**: 2026-12-30T01:35:00Z
- **Effort**: ~1.75 hours
- **Dependencies**: None
- **Artifacts**: plans/01_per-task-challenge-slot-and-v4.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Two independent causes made the landing verification's V4 check refuse tasks whose work was
complete and verified: a shared repo-root `Challenge.lean` that each later snapshot
wholesale-replaced, and an exemption predicate that degenerates on a single-line generated
artifact. Both are removed — the writer now gives every task its own `Challenge{task_number}`
slot, and V4 gained two verified dispositions (a recomputed task-local pin, and a repository-
declared generator-owned path corroborated by structural leaf-pointer survival) plus an
unconditional argv-length repair. Both consumer tasks that were refused now pass with no grant,
each by the disposition the plan predicted.

## Premise Re-Validation (Carried-Figure Check)

Every figure the dispatch flagged was re-checked against live state before any edit, and the
result is stated even where it only confirms the description:

| Carried claim | Live check | Result |
|---|---|---|
| Shared repo-root `Challenge.lean`, `CHALLENGE_MODULE="Challenge"` at `:129` | read directly | **Confirmed unchanged at the starting commit** |
| V4 exempts only when every net-added line survives verbatim (`grep -qxF -- "$added"`) | read directly at `:439` | **Confirmed unchanged** |
| Per-argv limit is 131,072 bytes | bisection re-run on this machine: 131,000 OK, 131,072 fails | **Confirmed** |
| Two consumer tasks refused, 163 on two paths and 166 on one | both `--check` runs reproduced | **Confirmed still live before the change** |
| Commit `b058cdc8` touched 17 paths, all `LeanAgentsBook/*/book.cert.json` | re-derived from `git show --name-only --format=` | **Confirmed, and the glob covers all 17** |
| `challenge/manifest.json` is the only producer of a `{commit, path, content_sha256}` triple | repo-wide grep for `content_sha256` | **Confirmed: one writer, plus its own design record and agent contract** |
| Consumer deployed copies byte-identical to the source store | all four hashed against `dc138bf76^` | **Confirmed identical** |
| Consumer carries no `generator_owned_paths`/`coupled_generated_surfaces`/`derived_artifact_probes`/`uncommittable_paths` | keys read before editing | **Confirmed: only `extensions`, `integration_branch`, `version`** |
| Bare-name collision set motivating the co-residency fixture | re-derived at HEAD across 12 manifests | **Moved slightly and does not matter**: `lifts`/`onto`/`starts` across four tasks, `stepLifts` across three (the plan said four). The fixture is keyed on no specific name |
| Witnessed counts 88 and 5 | the certificate's own content, not a premise any phase acts on | **Carried from the research report, not re-measured** |

One premise figure moved without consequence: the consumer tip advanced again (to `baef396a`) and
its manifest count is 12, not 14. No phase hard-codes either.

## What Changed

- `agent-system/extensions/core/scripts/task-landing-verify.sh` — `v4_path_intact` rewritten to
  pass no blob content as an argv element (one `grep -qxFvf <tip> <added>` pass over two files);
  three new predicates (`v4_pinned_anchor`, `v4_generator_owned` with its inline fail-open
  `generator_owned_paths` reader, `v4_structure_survived`); a `v4_disposition_for` precedence
  resolver; a per-path V4 decision block that records the weakest disposition any diverged path
  needed plus a new `v4.path_dispositions` proof field; a memoized `landing_task_dir`; and the V4
  contract prose extended to describe all three dispositions.
- `agent-system/extensions/core/scripts/tests/test-task-landing-verify.sh` — six new cases:
  pinned-anchor positive and wrong-digest negative; declared-regeneration positive and two
  negatives (declaration absent, one leaf pointer dropped); and a dedicated argv-repair regression
  case whose long line survives at the tip and must therefore pass by the plain line-survival
  exemption. `python3` and `sha256sum` added to the required-tool check.
- `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` — `CHALLENGE_MODULE` default
  moved from `"Challenge"` at initialisation to `"Challenge${TASK_NUMBER}"` immediately after the
  task number is validated; `do_check`'s working-tree resolution exclusion widened from the task's
  own `challenge_path` to every `challenge_path` recorded by any manifest under
  `specs/*/challenge/manifest.json` and `specs/archive/*/challenge/manifest.json`; usage doc
  updated.
- `agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` — M1 and M3
  rewritten to read `challenge_path` from the manifest instead of hard-coding it; new cases
  S1a/S1b/S1c (two task numbers, two slots, neither commit touching the other's file) and S2a/S2b
  (co-resident slots sharing a bare name do not trip exit 71, with S2b proving the exclusion is
  load-bearing rather than absent by luck).
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — new
  `generator_owned_paths` section (flat-array schema, glob semantics, fail-open table, the
  conjunct-never-a-verdict rule, the stated asymmetry against `coupled_generated_surfaces`, and
  the limit of what a declaration asserts), a Sibling-Key Index row, and the Overview enumeration.
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` — the landing
  proof's `v4` field row rewritten for the four dispositions, the weakest-disposition rule, and
  `path_dispositions`.
- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` — storage
  section rewritten for the per-task slot (why flat, why defaulted late, what the shared path
  broke, how pre-slot manifests keep resolving, and why `--check` excludes every recorded slot);
  manifest-schema section updated with the read-the-path-from-the-manifest rule.
- `agent-system/extensions/core/index-entries.json`,
  `agent-system/extensions/lean/index-entries.json` — both `summary` fields extended and both
  `line_count` values regenerated.
- `/home/benjamin/Projects/Sapience/lean-agents/.claude-extensions.json` — a
  `generator_owned_paths` declaration naming the certificate glob. A different repository, and
  gitignored there, so no commit exists for it in either repository.

## Decisions

- **The recorded `v4.disposition` names the WEAKEST disposition any diverged path needed**
  (`exemption` < `pinned_anchor` < `generated_path`), with a new `path_dispositions` object
  carrying the per-path detail. The plan asked for the applying disposition to be recorded but a
  task can legitimately need two at once — consumer task 163 does. Naming the weakest is the
  strongest claim the proof can honestly make about the whole set, and the per-path object means
  nothing is lost.
- **The argv repair is one `grep -qxFvf` pass over two files, not a per-line loop.** Both the
  needle set and the haystack go through files, so no content reaches argv. The verdict is
  identical to the per-line loop's on every input — verified against the empty-added, empty-tip,
  both-empty and 789-KiB-line cases before the edit — and only the long-line failure mode is gone.
- **The pinned-anchor predicate requires all three of `commit`, `content_sha256`, and a key whose
  string value equals the diverged path, in ONE object, and then recomputes the hash.** The
  three-in-one-object requirement is what keeps an unrelated JSON file in the task's directory
  from matching; recomputation is what keeps the pin checked rather than trusted.
- **The `--check` exclusion is driven by the manifests, never by a root-level name pattern.** A
  `Challenge[0-9]+\.lean` pattern would re-hardcode the naming scheme in a second place and stop
  working the moment `--challenge-module` is used. The task's own path is seeded into the set
  first, so the exclusion is never weaker than before the widening whatever the glob finds.
- **A dedicated argv-repair regression case was added beyond the plan's fixture list.** The
  plan's regenerated-artifact fixture has a long line, but its verdict is the same with or without
  the repair, since the line-survival predicate fails either way there. The added case has a long
  line that DOES survive at the tip, so it passes only once the repair is in — which is what
  actually tests R5.
- **The contingency `lib/landing-pin-lib.sh` was not created.** The inline form was workable, as
  the plan's stated default expected.

## Plan Deviations

- **Added `orchestrator-runtime-files.md` to the edit set**, which the plan's Phase 3
  Files-to-modify list did not name. That file is the standard documenting the landing proof's own
  `v4` field, which this work changed; leaving it would have made the record inaccurate. Its own
  `index-entries.json` entry needed no change (the edit replaced one table line with one, so
  `line_count` stays 903, and its summary never enumerated the `v4` field's values). `file_scope`
  was widened for it via the sanctioned `update-task-status.sh preflight --file-scope-add` call.
- **Added one test case beyond the plan's fixture list** — the argv-repair regression case above.
  An addition, not a substitution; every fixture the plan named was also built.
- **`agent-system/extensions/lean/README.md` was reviewed and left unedited.** The plan listed it
  conditionally ("if the review above concludes it is now inaccurate"). Its row at `:141`
  enumerates registration rationale, re-plan behaviour, the `project_root` single-repo limitation
  and the declined `--check` promotion ruling — every item still present and unchanged by this
  work, and the enumeration never named storage or manifest schema even before it. Conclusion:
  still accurate.

## Verification

- Build: N/A (shell and markdown).
- `bash -n` and `shellcheck -S warning`: clean on all four edited scripts.
- `test-task-landing-verify.sh` (source store): **155 passed, 0 failed** — up from 124 at the
  starting commit, with every new case passing and the existing `core: hand edit` negative still
  refusing 12.
- `test-lean-challenge-snapshot.sh` (source store): **69 passed, 0 failed**.
  `test-lean-challenge-observe.sh`: 29 passed, 0 failed. `test-lean-plan-compliance-check.sh`:
  39 passed, 0 failed.
- **Scoped discharge under the dispatch's Batch Gate Deferral directive.** Phase 3 declares
  `**Verification Tier**: full`; the complete gate set was DEFERRED to the once-per-invocation
  batch close, not run independently here. The scoped narrowing actually run was
  `verify-touched.sh --task-dir <this task's dir>` over all nine touched paths: **22 suites
  selected, 22 passed, 0 failed, 0 owed, 1 covered-by-gate**. Phases 1 and 2 each ran their own
  narrower `verify-touched.sh` (4 and 3 suites, all passing).
- **Gate 5, deferred by name from Phases 1 and 2, is discharged**: `deploy-headless.sh` in this
  repository returned `RESULT=landed_verify_clean` with `verify-deploy PASS — 43 check(s), 0
  failure(s)`, and the consumer's deployed copies of both edited scripts hash byte-identical to
  the source store afterwards.
- `generate-context-line-counts.sh --check`: **PASSED, 657/657 exact, 0 mismatch**.
- **Acceptance measurement, no grant**: consumer task **166** exits 0 with
  `{"Challenge.lean":"pinned_anchor"}`; consumer task **163** exits 0 with
  `{"Challenge.lean":"pinned_anchor","LeanAgentsBook/Execution/book.cert.json":"generated_path"}`.
  Sibling snapshot-taking tasks 164, 167, 168, 169, 170 and 180 all still exit 0. No
  `task_status_write` grant was minted or spent and no grant directory exists there.
- One verification gap, recorded rather than papered over: `verify-touched.sh` resolves
  `run-all.sh` in deployed mode, so a scoped battery cannot witness a source-store change before
  the redeploy. Phases 1 and 2 are therefore evidenced by their direct source-store suite runs;
  the true read arrived at the post-deploy 22-suite run above.

## Impacts

- Every future lean4 task writes to its own `Challenge{task_number}.lean`, so no snapshot can
  change an earlier task's landing verdict, and `--compare`'s Preflight 3 tip-hash check stops
  reporting `challenge_drift` for every task but the newest snapshot-taker.
- Landing proofs gain a `v4.path_dispositions` field and three further `v4.disposition` values.
  This is additive — `blob_equality` and `exemption` are unchanged, and the four enumerated
  landing-proof consumer suites all pass.
- `.claude-extensions.json` gains a seventh documented sibling key, and the first one whose
  declaration can participate in deciding a verification verdict. A repository declaring nothing
  is byte-for-byte unaffected.
- Manifests recorded before this change keep resolving everywhere the path is read from the
  manifest and the bytes from the pinned commit.

## Follow-ups

- `--compare`'s Preflight 3 stays broken for manifests already recorded with
  `challenge_module: "Challenge"` — a writer change cannot retroactively rewrite a recorded
  manifest, and the plan declared this a non-goal. No worse than before.
- The existing root-level `Challenge.lean` in the consumer repository was neither migrated nor
  deleted, also a declared non-goal. Its pinned anchors still verify, which is what the
  `pinned_anchor` disposition rests on.
- `v4_structure_survived` covers JSON only. A declared path that does not parse as JSON at both
  ends is refused; widening to further structured formats waits for a path that needs it.
- Pointer presence is a deliberately weak assertion: a regeneration preserving every pointer while
  changing every value would be forgiven. Stated in the standard rather than hidden; the
  declaration requirement is what bounds it.
- The consumer repository's own `check-task-references.sh` standing failure (79 occurrences in its
  Lean sources and docs where "task" is a domain noun) predates this work and is untouched by it;
  it is why that repository's redeploy reports `landed_verify_red`.

## References

- `specs/936_give_each_task_its_own_challenge_snapshot_slot/plans/01_per-task-challenge-slot-and-v4.md`
- `specs/936_give_each_task_its_own_challenge_snapshot_slot/reports/01_per-task-challenge-slot-and-v4.md`
- `specs/936_give_each_task_its_own_challenge_snapshot_slot/issues.jsonl`
- `specs/936_give_each_task_its_own_challenge_snapshot_slot/progress/phase-{1,2,3}-progress.json`
- `agent-system/extensions/core/context/standards/repo-level-declarations.md`
- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`
