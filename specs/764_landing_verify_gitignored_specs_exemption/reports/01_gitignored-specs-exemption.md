# Research Report: Task #764

**Task**: 764 - Carve out the gitignored-specs case in task-landing-verify.sh's V2 attribution predicate
**Started**: 2026-12-09T04:44:05Z
**Completed**: 2026-12-09T05:30:00Z
**Effort**: small (single script + its test suite)
**Dependencies**: None
**Sources/Inputs**: Codebase (agent-system/extensions/core/scripts/task-landing-verify.sh, git-commit-scoped.sh, lib/specs-ignore-lib.sh, lib/batch-admission-lib.sh, update-task-status.sh, milestone-review-handoff.sh, context/patterns/ref-plumbing-landing.md, tests/test-task-landing-verify.sh)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The defect is confirmed exactly as described: V2 (`task-landing-verify.sh`) tests only commit
  *subject* (`^task {N}(:| phase )`) with no path test, so it is not that a qualifying commit
  exists but lacks the right paths — it is that **no commit can ever exist** when every path the
  task could stage is dropped by `git-commit-scoped.sh`'s own V13 gitignore guard (exit 8/9,
  "repository's own configuration, not a staging failure"). `task-landing-verify.sh` has no
  equivalent awareness and refuses with exit 11 forever.
- The precedent library already exists and is directly reusable with no duplication:
  `agent-system/extensions/core/scripts/lib/specs-ignore-lib.sh` exports
  `path_is_gitignored <repo_root> <path>` (rc 0 = definitively ignored, index-aware — a path
  that is already *tracked* reports "not ignored" even if a `.gitignore` rule matches it) and
  `specs_tree_is_gitignored <repo_root>`. `git-commit-scoped.sh` is its only current consumer;
  the guarded-source pattern it uses (fall through unchanged if the library fails to source) is
  the right pattern to copy.
- The most reliable signal for "every path that could carry this task's attributable work" at
  verify time is the **self-reported `modified_files` list** already threaded into the script via
  `--modified-files-from FILE` (the task's own `.return-meta.json`, forwarded automatically by
  `update-task-status.sh`'s postflight landing gate whenever that file exists). This is the exact
  mechanism meta-builder-agent already uses at task creation — this task's own creation
  `.return-meta.json` recorded `modified_files: ["specs/state.json", "specs/TODO.md"]`, which is
  precisely the triggering shape. A secondary fallback (declared `file_scope`, or
  `specs_tree_is_gitignored` when neither is available) covers the case where no meta file is
  supplied (e.g. the ad hoc `--check`-only reproduction runs the task description cites).
- Recommended approach: add an exemption branch to V2 that fires only when the normal
  subject-match attribution found zero commits, **and** a non-empty candidate path set exists,
  **and** every path in it is gitignored. Record the distinction (`attribution:
  "commit"|"exemption"`, plus a reason string) directly on the landing proof object the script
  already builds and appends via `batch_admission_append_landing_proof`, and emit a
  textually-distinct `LANDING-VERIFIED ... (exemption)` line. No other script needs a schema
  change: `batch_admission_append_landing_proof` appends whatever JSON object it is given, and
  `milestone-review-handoff.sh`'s proof reader already tolerates unknown fields (it reads
  `.commits`/`.end_commit`/`.shared_paths` by name, nothing else).

## Context & Scope

Researched the full chain the landing gate sits in: the predicate script itself (V1-V5), its one
caller through the completion path (`update-task-status.sh`'s Phase 0.6, the unconditional
postflight landing gate), its existing precedent for gitignore-awareness
(`git-commit-scoped.sh`'s V13 + `specs-ignore-lib.sh`), the proof's one other reader
(`milestone-review-handoff.sh`), and the existing regression suite's mutation-seam convention
(`tests/test-task-landing-verify.sh`), to scope a narrow, reusable carve-out rather than a
one-off special case.

## Findings

### Codebase Patterns

- **The predicate under repair**
  (`agent-system/extensions/core/scripts/task-landing-verify.sh:248-260`): V2 greps
  `git log --no-merges -E --grep="^task {N}(:| phase )"` on the integration branch, bounded by
  the task's `created` timestamp (or oldest admitting batch record). An empty match set refuses
  with exit 11. Nothing about paths is tested here — V3/V4/V5 run only after V2 has at least one
  commit. This confirms the dispatch's framing: the defect is commit-*existence*, not commit-
  *content*.
- **The precedent, verbatim** (`git-commit-scoped.sh:1143-1153`, V13): when every surviving
  positive pathspec was dropped because `path_is_gitignored` says so, and nothing else
  contributed to the drop, the script exits 8 (all-ignored) or 9 (ignored-subset) with the NOTE
  "this repository's own configuration, not a staging failure" and records a
  `ignored_pathspec_skip` deviation event — never an ERROR. This is the exact posture
  `task-landing-verify.sh` needs to adopt for V2's analogous case, as the task description
  anticipates.
- **`specs-ignore-lib.sh`** (`agent-system/extensions/core/scripts/lib/specs-ignore-lib.sh`):
  sourced, never executed, two rc-based boolean functions, explicitly fail-open toward "not
  ignored" on any indeterminate case (missing repo, missing/failing `git`, malformed path) — the
  file's own header states this is deliberate so the direction is structural, not a convention a
  caller must remember. Its header also explicitly scopes today's only consumer as
  `git-commit-scoped.sh`'s V13 gate; this task becomes its second consumer. Guarded-source call
  site to copy verbatim (`git-commit-scoped.sh:955-958`):
  ```bash
  specs_ignore_lib_available=""
  if source "${SCRIPT_DIR}/lib/specs-ignore-lib.sh" 2>/dev/null; then
    specs_ignore_lib_available="1"
  fi
  ```
  `path_is_gitignored`'s index-awareness is the right fit here too: a repository that migrated
  specs/ into `.gitignore` *after* already tracking files there would still see those files add
  successfully (git doesn't skip tracked files), so the defect — and therefore the exemption —
  only ever arises for the genuinely untracked+ignored case, which is also exactly the case
  `path_is_gitignored` reports as ignored.
- **The caller and its existing modified-files plumbing**
  (`update-task-status.sh:1329-1358`): the postflight landing gate is unconditional for every
  `postflight implement` transition. It already forwards `--modified-files-from
  "$DEPLOY_CHECK_META_FILE"` whenever that file (the task's own return-metadata JSON, resolved a
  few lines earlier at `update-task-status.sh:1173-1205`) exists — this is the real-world call
  path, not just the ad hoc `--check` reproduction the task description cites. The script already
  parses this file's `modified_files` array today (`task-landing-verify.sh:317-336`), but only to
  widen V5's "nothing left behind" check (the `reported` array) — and that parsing happens
  *after* V2 already refused, and deliberately drops any path matching `in_territory` (needed for
  V5, since the committed-paths/state-territory split is V5's whole point) and any path already
  seen among `own`'s diffs (irrelevant for V2, since `own` is empty in exactly the case this task
  cares about). A V2 exemption check therefore needs either: (a) its own earlier, unfiltered read
  of the same `--modified-files-from` file before V2's refusal point, reusing the same
  normalization (`$PROJECT_ROOT`-relative, reject absolute/traversal paths) but *not* the
  `in_territory` filter, since the triggering shape's paths (`specs/state.json`, `specs/TODO.md`,
  the task's own `specs/{N}_{slug}/` artifacts) are precisely state-territory members; or (b)
  moving the whole meta-file read earlier and deriving both the V2 candidate set (unfiltered) and
  the V5 `reported` set (territory-filtered) from one parse. Either is a small, local change; (b)
  avoids parsing the file twice.
- **State territory is the whole `specs/` tree**
  (`lib/batch-admission-lib.sh:145`: `BATCH_ADMISSION_STATE_TERRITORY=("specs"
  ".claude-extensions.json" ".memory")`). This confirms the triggering shape precisely: a pure
  task-creation task's entire deliverable (state.json entry, TODO.md, its own `specs/{N}_{slug}/`
  dir) already lies wholly inside state territory, so even *if* a qualifying commit existed, V3's
  path set would be empty and V4/V5 would pass vacuously (the script's own header already
  documents this: "A task whose commits touch only the state territory has an empty path set...
  V4 holds vacuously"). The sole blocker is V2 never finding a commit to begin with, because no
  commit was ever created — confirming the fix belongs at V2, not V3/V4/V5.
- **The task's own declared `file_scope` is read but not yet used for this purpose.** `entry`
  (the task's `specs/state.json` record, already loaded at `task-landing-verify.sh:188-190`) is
  currently destructured only for `.created` and `.project_name`; `.file_scope` is available on
  the same object with no extra lookup. Per `context/reference/state-management-schema.md` and
  `rules/state-management.md`, `file_scope` is optional, descriptive/anticipated at creation
  time, never filesystem-validated — a weaker signal than self-reported `modified_files`, but a
  usable fallback when the latter is absent.
- **The proof schema has no attribution-kind field today**
  (`task-landing-verify.sh:398-406`, the final `jq -n` building `$proof`): fields are
  `task_number, session_id, landed_at, integration_branch, commits, end_commit,
  tip_at_verification, paths, shared_paths, phases, source_store_commits`. Nothing distinguishes
  "a real commit backs this" from "nothing could ever be committed, verified ignored." Adding
  `attribution` (`"commit"` or `"exemption"`) and an `exemption_reason` string (present only when
  `attribution == "exemption"`) fits the existing flat-object shape with no restructuring.
  `batch_admission_append_landing_proof` (`lib/batch-admission-lib.sh:327-340`) appends the proof
  object verbatim (`.landing_proofs = ((.landing_proofs // []) + [$proof])`) — it imposes no
  schema of its own, so no change is needed there.
- **The proof's only other reader tolerates unknown/absent fields today.**
  `milestone-review-handoff.sh:307-344` (`task_review_line`) reads `.commits | length`,
  `.end_commit`, `.shared_paths | join(", ")` from the newest proof and renders
  `"- {subject} -- {count} attributed commit(s), end commit `{end}`"`. For an exemption proof
  (`commits: []`, `end_commit: ""`), this would render `"0 attributed commit(s), end commit ''"`
  — accurate but not self-explanatory. Updating this renderer to say "(exempt: {reason})" when
  `attribution == "exemption"` is a worthwhile, low-risk follow-on, but is not required by this
  task's DONE WHEN (which scopes "distinguishes satisfied-by-exemption... and reports which
  applied" to `task-landing-verify.sh` itself, i.e. its own stderr line and its own proof record).
- **Idempotence must still hold for an exemption proof.** The existing idempotence check
  (`task-landing-verify.sh:289-298`) short-circuits when a recorded proof's `end_commit` matches
  the just-computed one, or (for an empty path set) when the recorded proof's `paths` is also
  empty. An exemption proof naturally has `end_commit: ""` and `paths: []`; a second run of the
  same task before any new commit exists would need the same no-op short-circuit to keep working
  — the existing `{#paths[@]} -eq 0 && existing_paths == "0"` branch already covers this, with no
  change needed, *provided* the exemption path still populates `paths` as `[]` (not omitted).
- **Test harness convention**: `tests/test-task-landing-verify.sh` uses a `mkrepo`/`seed`/
  `weaken`/`verify` fixture convention with a mutation-seam contract — every negative fixture is
  run twice (once against the shipped script, once against a seam-weakened copy that must fail to
  refuse) so a refactor can't leave a negative fixture silently proving nothing
  (`tests/test-task-landing-verify.sh:1-19, 140-159`). The existing V2 negative fixture
  (`--- negative V2 ---`, line 354) runs in a repo whose `.gitignore` carries only `.claude/\n`
  (line 77) — specs/ is tracked normally there, so this existing fixture is unaffected by the new
  exemption branch and remains the negative control proving "committable work, not yet
  committed, still exits 11" (DONE WHEN's fourth bullet). A new, separate fixture is needed for
  the positive exemption case: a repo whose `.gitignore` adds a whole-tree `specs/\n` (or
  equivalent) entry, a fixture task with empty `file_scope` and (either via a crafted
  `--modified-files-from` file or the `specs_tree_is_gitignored` fallback) no committable paths,
  asserting exit 0 and a proof carrying `attribution: "exemption"`.

### External Resources

Not applicable — this is a pure in-repo mechanism; no external library or API is involved.

### Generated/Derived Companion Surfaces

None identified. `task-landing-verify.sh` is hand-authored shell, not a generator output, and the
landing-proof batch record it appends to is a runtime artifact, not a regenerated one. The only
companion surface that reads the proof's new fields optionally (`milestone-review-handoff.sh`,
discussed above) is likewise hand-authored and not forced stale by this change — it already
degrades gracefully by field-absence.

## Recommendations

1. **Source `specs-ignore-lib.sh` guarded, exactly as `git-commit-scoped.sh` does**, immediately
   after the existing library sources near the top of the script (after
   `lib/batch-admission-lib.sh`), setting `specs_ignore_lib_available`. On a failed source, the
   exemption branch must be skipped entirely (fail toward the existing, safe refusal — never
   toward granting an unverifiable exemption). This is the opposite fail-open direction from
   `specs-ignore-lib.sh`'s own "indeterminate = not ignored" posture applied at the *predicate*
   level: here, "library unavailable" must mean "cannot prove gitignored" → no exemption, not
   "treat as not ignored, proceed as if committable" (which would be a no-op difference anyway,
   since without the library nothing changes from today's exit-11 behavior).
2. **Compute the candidate path set once, before V2's refusal point**, in priority order:
   (a) the normalized `modified_files` from `--modified-files-from FILE` when supplied and
   non-empty (reusing the existing normalization logic, but *without* the `in_territory` filter);
   (b) else the task's declared `.file_scope` from `entry` when non-empty; (c) else, when neither
   is available, treat the implicit candidate set as "the specs/ tree itself" (every task's
   guaranteed minimal deliverable) and test `specs_tree_is_gitignored "$PROJECT_ROOT"` directly
   rather than enumerating paths.
3. **Only when `own` (V2's normal commit match) is empty**, and the candidate set from step 2 is
   non-empty (or, for case (c), `specs_tree_is_gitignored` is true), and *every* path in a
   non-empty candidate set satisfies `path_is_gitignored "$PROJECT_ROOT" "$p"`: grant the
   exemption instead of calling `refuse 11 ...`. Any single non-ignored candidate path, or an
   empty candidate set with `specs_tree_is_gitignored` false, must fall through to today's
   `refuse 11` unchanged — this is the negative-control boundary DONE WHEN requires, and should
   be the first thing the implementation phase proves with a real fixture (not inspection).
4. **On exemption, build a proof with `commits: []`, `end_commit: ""`, `paths: []`,
   `shared_paths: []`, `attribution: "exemption"`, and an `exemption_reason` string** naming which
   candidate-set source applied (e.g. "every reported modified path is gitignored" /
   "every declared file_scope path is gitignored" / "this repository's specs tree is wholly
   gitignored and the task declares no file_scope"). On the normal commit path, add
   `attribution: "commit"` for symmetry (no `exemption_reason`) so every proof going forward
   carries the field — cheap, and lets a future reader of `landing_proofs` distinguish the two
   kinds without checking `commits == []` by convention.
5. **Emit a distinctly-worded `pass()` line for the exemption** (e.g. `LANDING-VERIFIED task {N}
   (exemption): ...; <reason>`), satisfying DONE WHEN's "reports which applied" at the point an
   operator actually reads it (stderr), not only in the JSON proof.
6. **Skip V4 and V5's normal post-commit checks entirely on the exemption path** (there is no
   `end_commit` to diff against, and nothing was "left behind" by definition — the candidate
   paths are gitignored, so `git status --porcelain` would not even see them as differing from a
   nonexistent tip in a meaningful way). Idempotence's existing empty-paths branch already covers
   a second run with no change needed, as noted in Findings.
7. **Add the positive fixture to `tests/test-task-landing-verify.sh`** following the existing
   `mkrepo`/`weaken` convention: a repo whose `.gitignore` also ignores `specs/` wholesale, a
   fixture task with no committable attribution, asserting exit 0 and the new proof fields — plus
   confirm the existing V2 negative fixture (tracked-specs repo) is unaffected (regression, not a
   new assertion). Do not weaken this new positive fixture with a mutation seam the way negative
   fixtures are — the mutation-seam convention in this suite is specifically for negative
   (refusal) fixtures; the positive exemption fixture instead needs its own negative counterpart
   (one non-ignored candidate path present) to prove the boundary, per DONE WHEN's fourth bullet.
8. **Edit target**: `agent-system/extensions/core/scripts/task-landing-verify.sh` and its sibling
   test file in the same source-store tree (`agent-system/extensions/core/scripts/tests/
   test-task-landing-verify.sh`), per the binding edit-target note in the task description. Both
   already live under `.extensions.core.source_dir`; no other extension's source store is
   implicated. Redeploy via `deploy-headless.sh` after the edit, as directed.

## Decisions

- The exemption is scoped to V2 only; V1/V3/V4/V5 are confirmed (by direct reading of the
  predicate and the state-territory constant) to already pass vacuously or not apply once V2
  itself is satisfied, for the triggering task shape — no change needed to those checks.
- `modified_files` (self-reported, from `--modified-files-from`) is the primary signal for the
  candidate path set, not `file_scope` — because it is (where present) what actually happened,
  while `file_scope` is explicitly documented as anticipated/unvalidated. `file_scope` and the
  `specs_tree_is_gitignored` whole-tree fallback are kept as secondary signals so the exemption
  still has a path to firing when no return-metadata file is available (e.g. a direct `--check`
  invocation with no `--modified-files-from`, as the task description's own reproduction used).
- The library-unavailable case (failed source of `specs-ignore-lib.sh`) must fail toward refusal
  (today's behavior), not toward granting an exemption — an unverifiable gitignore claim must
  never be treated as true.
- Reuse `specs-ignore-lib.sh`'s existing functions verbatim rather than reimplementing a
  `git check-ignore` call inline in `task-landing-verify.sh` — the library's own header already
  names "a re-implemented `git check-ignore` call" as the thing it exists to prevent, and
  `git-commit-scoped.sh`'s guarded-source pattern is the proven template to copy.

## Risks & Mitigations

- **Risk**: a repository that tracks `specs/` normally could accidentally qualify for the
  exemption if the candidate-set logic is too permissive (e.g. treating a genuinely-empty
  `modified_files` array, rather than one containing only ignored paths, as "vacuously all
  ignored"). **Mitigation**: require the candidate set to be *non-empty* before granting the
  exemption (an empty candidate set must fall through to the existing refusal, not a vacuous
  pass) — this is exactly why DONE WHEN's negative-control bullet exists, and it must be proven
  with a real fixture.
- **Risk**: `path_is_gitignored`'s index-awareness means a path that was tracked and later
  ignored (but never untracked) is reported "not ignored," so a repository mid-migration into a
  gitignored-specs posture could still see some paths resist the exemption while genuinely having
  no committable content for other reasons. **Mitigation**: none needed — this is the correct,
  intended behavior; such a path is still genuinely committable (git doesn't skip tracked files),
  so V2's ordinary refusal remains the right outcome for it, and the task description's repro
  case (a whole-tree `.gitignore` entry in a repo that never tracked specs/) is unaffected.
- **Risk**: adding `attribution`/`exemption_reason` to every future proof (not just exemption
  ones, per Recommendation 4) could be read as an unrelated schema change beyond the dispatch's
  "ONE defect, ONE record" framing. **Mitigation**: this is additive and backward-compatible
  (existing readers ignore unknown fields; `batch_admission_append_landing_proof` imposes no
  schema), and marking the normal path `attribution: "commit"` is what makes "reports which
  applied" durable in the record itself rather than inferred post hoc from `commits == []`. If
  the implementing agent judges this out of scope, the normal-path tag can be omitted and the
  field left absent-by-default on that path with no loss to this task's own DONE WHEN (which only
  requires the exemption case to be distinguishable).
- **Risk**: the meta-file parsing reorder (reading `--modified-files-from` before V2 instead of
  after) could change V5's existing behavior if done carelessly (e.g. if the `in_territory`
  filter needed by V5's `reported` array is accidentally dropped for V5 too, not just for V2's
  new unfiltered read). **Mitigation**: keep two derived lists from one parse — an unfiltered one
  for V2's exemption check, and the existing territory-filtered one for V5's `reported` — rather
  than removing the filter altogether; this is a pure refactor of *where* the parse happens, not
  of what V5 consumes.

## Context Extension Recommendations

None identified. `specs-ignore-lib.sh`'s header already documents its contract, its fail-open
posture, and its intended consumer set thoroughly; `git-staging-scope.md`'s "Positive-Pathspec
Ignore-Advisory Hazard" section and the git-workflow rule's "wholly- or partly-gitignored specs/
tree reports a non-failure skip" line already carry the precedent forward for a future reader.
No new context file is warranted for this narrow, single-script addition.

## Appendix

### Search queries / commands used

- `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh ... 24 764` (freshness precheck)
- `jq -r '.extensions.core.source_dir' .claude-extensions.json`
- `find agent-system/extensions/core -iname "task-landing-verify.sh"`
- Direct reads: `task-landing-verify.sh` (full), `git-commit-scoped.sh` (V13 region and header),
  `lib/specs-ignore-lib.sh` (full), `lib/batch-admission-lib.sh` (state territory constant and
  `batch_admission_append_landing_proof`), `update-task-status.sh` (Phase 0.6 landing gate and the
  `DEPLOY_CHECK_META_FILE` resolution above it), `milestone-review-handoff.sh` (`task_review_line`
  and its proof reader), `context/patterns/ref-plumbing-landing.md` (full), and
  `tests/test-task-landing-verify.sh` (header, fixture builders, mutation-seam convention, and the
  existing V2 negative-fixture region).
- `grep -rn "task-landing-verify.sh"` across `agent-system/extensions/core/scripts` and
  `context/` to enumerate every call site and consumer.

### References

- `agent-system/extensions/core/scripts/task-landing-verify.sh`
- `agent-system/extensions/core/scripts/git-commit-scoped.sh`
- `agent-system/extensions/core/scripts/lib/specs-ignore-lib.sh`
- `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh`
- `agent-system/extensions/core/scripts/update-task-status.sh`
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh`
- `agent-system/extensions/core/scripts/tests/test-task-landing-verify.sh`
- `agent-system/extensions/core/context/patterns/ref-plumbing-landing.md`
- `agent-system/extensions/core/context/standards/git-staging-scope.md`
- `agent-system/extensions/core/context/reference/state-management-schema.md` (file_scope field)
