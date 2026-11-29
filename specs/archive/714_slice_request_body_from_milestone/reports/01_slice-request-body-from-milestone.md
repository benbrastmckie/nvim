# Research Report: Task #714

**Task**: 714 - Derive the slice request body from its milestone
**Started**: 2026-11-25T22:10:00Z
**Completed**: 2026-11-25T22:50:00Z
**Effort**: ~1-1.5 hours implementation (small, template-fill scope)
**Dependencies**: 710 (completed), 711 (completed), 716 (completed)
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/slice-series.sh`,
  `agent-system/extensions/core/commands/slice.md`,
  `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`,
  `agent-system/extensions/core/scripts/lib/verification-scope-lib.sh`,
  `agent-system/extensions/core/scripts/tests/test-slice-series.sh`
- `specs/state.json` (live `roadmap_milestones`, `active_projects`)
- `specs/decisions/slice-command-one-path-to-review.md`,
  `specs/710_partition_slices_from_milestones_not_diff/summaries/01_milestone-derived-partition-summary.md`,
  `specs/711_build_one_slice_at_a_time/plans/01_build-one-slice-at-a-time.md`
- `context/standards/repo-level-declarations.md`
**Artifacts**:
- This report: `specs/714_slice_request_body_from_milestone/reports/01_slice-request-body-from-milestone.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The slice id already **is** the milestone id. `commands/slice.md` STEP 4 (landed by task 710)
  declares each slice's `id` "derived from the milestone `id`" and, measured in 710's own
  verification, a real build produced exactly `SLICE M9`. This means the new body generator can
  resolve `specs/state.json`'s `roadmap_milestones[] | select(.id == <slice id>)` directly — no
  new schema field, no change to the series-document shape, confirming the dispatch's own framing
  that this is a cheap, template-fill change.
- The single call site to change is `ss_write_pr_body_if_absent` in
  `scripts/slice-series.sh` (one function, one caller, inside `ss_cmd_build`'s per-slice loop).
  The write-only-if-absent guard already exists and needs no change — only the content written
  on first creation changes.
- **No "no second source of truth" violation exists yet, but one is latent.** `slice.title` is
  already copied from the milestone's title once, at STEP 4 draft time, into the series
  document. The dispatch's constraint ("Read the milestone and its members from
  `specs/state.json` at build time... do not copy milestone prose into the series document")
  means the body generator must re-resolve title/aim/gate/members fresh from live
  `specs/state.json` at build time by milestone id, not trust the series document's own cached
  `.title` — guarding against the title having drifted via `/roadmap` between draft and build.
- `scripts/tests/test-slice-series.sh` has a static assertion (line 877-879) permitting
  `slice-series.sh` to source **only** `lib/common.sh` and `deploy-root-guard.sh`. The
  established precedent for every other milestone-data read in this file
  (`ss_cmd_next`, "Decision D7") is to **inline** the needed jq filter with a pointer comment
  rather than source `lib/milestone-maturity-lib.sh` or `lib/verification-scope-lib.sh`. The new
  body generator must follow the same inlining precedent for both the milestone lookup and the
  `closing_gate` (how-to-check) lookup, or the static-source test will need an explicit,
  deliberate widening — inlining is the lower-risk, precedent-matching choice.
- Member "what it owns" entries are the one genuinely open design question. The dispatch says
  "drawn from the member's own description," but every measured member `description` in this
  batch is long, structured prose carrying cross-references to *other* task numbers (a direct
  risk under `rules/no-task-references-in-deliverables.md`, which **does** apply to this body
  because it is read outside `specs/**` even though the file is stored under `specs/**`). This
  repository has no mechanical description-stripping function — only detection
  (`task-reference-patterns.sh`). Measured this session: zero of 141 active task `title` strings,
  and zero of the current `roadmap_milestones[].aim`/`.gate` strings, match the task-reference
  pattern — `title` is the only field verified clean across the whole live corpus and is
  recommended as the per-member entry text.
- `test-slice-series.sh` has exactly one assertion that even touches the body file today — it
  checks the file exists after a build (`-f .../sliceA.md`) — and no assertion anywhere exercises
  the write-once/editability contract ("an existing hand-edited body survives a rebuild
  untouched"). This is a real, currently-untested gap the plan should close, directly matching
  the dispatch's own VERIFY BY clause.

## Context & Scope

This research covers the one remaining gap in the milestone-derived `/slice` cut mechanism:
`scripts/slice-series.sh`'s `ss_write_pr_body_if_absent`, which today writes a three-line stub
(title line + two internal identifiers) as the pull-request body `gh pr create --body-file`
sends to the forge. The milestone-derived partition (task 710), per-slice `next`/`build --only`
selection (task 711), and the `specs/` exclusion (task 716) are all already landed and completed,
which is what makes a milestone-sourced body possible at all — before 710, a slice had no
milestone to derive content from.

Scope is bounded to the body-generation surface the dispatch names: `scripts/slice-series.sh`
(the writer) and `commands/slice.md` (the STEP 4 draft text and STEP 7 PR-open text, to the
extent they reference the body/title). No change to the series-document schema, the
check/build/status/next subcommand surface, or the admission/maturity predicate is in scope.

## Findings

### Codebase Patterns

**1. The slice id already equals the milestone id (confirmed, not just documented).**
`commands/slice.md` STEP 4: "Declare exactly one slice per included milestone: `id` derived from
the milestone `id`". Task 710's own summary states a real end-to-end run: "`check` on a real
M9-derived document returned OK... one `SLICE M9` line." The schema docstring at the top of
`slice-series.sh` (lines 87-101) declares no `milestone_id` field on a slice object — none is
needed, because `id` already carries it. This is the key structural fact that keeps the change
small: a build-time lookup is `jq --arg id "$id" '.roadmap_milestones[] | select(.id == $id)'`
against `specs/state.json`, with no document-shape change.

**2. `specs/state.json`'s `roadmap_milestones[]` schema carries everything (b) needs.** Measured
on the live file: each entry has `id`, `title`, `aim` (one sentence, the milestone's purpose),
`gate` (one sentence, the milestone's own acceptance condition — exactly what dispatch item (c)
calls "what this request is claiming to satisfy"), `progress.status`/`progress.note`, and
`batches[]` where each batch carries `task_ids` (the member list) plus its own `description`/
`rationale` (batch-level prose, covering potentially several task ids at once — not a per-task
field, so not directly usable for dispatch item (b)'s "one entry per member task").

**3. Member resolution must check both `active_projects` and the archive.** A milestone's
members can be already-archived tasks (completed and removed from `active_projects`).
`milestone-maturity-lib.sh`'s `milestone_maturity_member_file_scope` (added by task 710)
establishes the exact precedent: flatten `archive_file`'s `archived_projects`/
`completed_projects`/`abandoned_projects` via the shared `milestone_maturity_done_open` jq
definition, then look a member id up in `active_projects` first, archive second. The body
generator's per-member lookup (for `title`, if that is the chosen field — see Open Design
Question below) should follow the identical two-source lookup, not just read `active_projects`.

**4. The static no-extra-sourcing test, and its established workaround (Decision D7).**
`scripts/tests/test-slice-series.sh` lines 877-879:
```
other_source_hits="$(grep -nE '^\s*(source|\.)\s+"?\$\{?SCRIPT_DIR\}?/' "$SS" | grep -v 'lib/common\.sh' | grep -v 'deploy-root-guard\.sh' || true)"
```
This passes only when `slice-series.sh` sources nothing beyond `lib/common.sh` and
`deploy-root-guard.sh`. Task 711 already hit this exact wall when it needed the identical
"non-closed milestone" jq filter `milestone-maturity-lib.sh` already defines
(`milestone_maturity_candidate`): rather than source that library (which would trip the static
check) or widen the check, task 711's "Decision D7" inlined the jq filter directly into
`ss_cmd_next`, with a pointer comment to the library function it duplicates. `ss_cmd_next` (lines
~820-850) is the literal, present-day example of this pattern. The new body generator needs two
more small lookups that live in libraries today: the milestone-by-id lookup
(`milestone-maturity-lib.sh`'s shape, though no existing function there returns the full milestone
object — only `milestone_maturity_candidate`/`_evaluate`/`_member_file_scope`, none of which
return `title`/`aim`/`gate` directly) and the `closing_gate` lookup
(`verification-scope-lib.sh`'s `verification_scope_closing_gate`, which reads
`.claude-extensions.json`'s `verification_scope.closing_gate`, defaulting to empty/undeclared).
Following D7's precedent, both should be inlined as small jq one-liners in `slice-series.sh`
rather than sourced — this repository has already decided this question once, in this exact
file, for the same reason (the static test).

**5. The declared gate command for item (c).** `context/standards/repo-level-declarations.md`
documents `verification_scope.closing_gate` (string, optional, on `.claude-extensions.json`): "a
single shell command Move 4's batch gate stage runs in place of `verify-deploy.sh --findings`...
Default when absent, empty, or not a string: no declared closing gate; `verify-deploy.sh`
applies." Measured on this repository's own `.claude-extensions.json`: `verification_scope` is
absent entirely, so the fallback display string for the how-to-check line should be the
documented default, `verify-deploy.sh` (or its canonical invocation path), not a hard assumption
that a `closing_gate` is always declared.

**6. The existing editability contract and a real example of its intended behavior.**
`specs/.orchestration/slices/master-origin/a.md` is a real, already-merged slice body from an
earlier (pre-710, diff-partitioned) series. It is a rich, hand-maintained body (headed prose,
"What this adds"/"What this does not do" sections, a GitHub attribution footer) — far beyond the
three-line stub `ss_write_pr_body_if_absent` writes today. This is concrete evidence the
write-once/leave-untouched contract is real and already relied on in practice: any new
generation logic must check file-absence first, exactly as today, and never touch this file
again once it exists.

**7. No test currently exercises body *content*, nor the editability contract.** Searching
`test-slice-series.sh` (1248 lines) for `body` turns up exactly one relevant assertion (around
line 524): `[ -f "$repo/specs/.orchestration/slices/s1/sliceA.md" ]`, folded into a larger
"one-slice build" pass/fail check — it asserts the file was *created*, nothing about what it
contains, and nothing about a second `build` leaving a pre-existing file alone. This is a direct,
currently-open implementation of the dispatch's own VERIFY BY clause ("an existing hand-edited
body surviving a rebuild untouched") that the plan should add explicit coverage for.

**8. The test fixture has no `specs/state.json` and synthetic ids (`sliceA`/`sliceB`) that will
never resolve as a milestone id.** `make_repo` (lines 55-69) builds a sandbox repo with no
`specs/state.json` at all, and `base_doc`'s slice ids are the literal strings `sliceA`/`sliceB`,
which cannot collide with a real milestone id (`M9`-shaped). Every milestone-reading function in
this codebase (`milestone_maturity_candidate`, `_evaluate`, `_member_file_scope`,
`verification_scope_closing_gate`) already degrades gracefully to "nothing found" on a missing or
non-matching state file rather than failing the caller — the new body-generation logic must
follow the identical degrade-to-the-existing-stub behavior, both because that is this codebase's
uniform convention and because the *existing* test fixture (and any legacy, non-milestone-derived
series, like `master-origin.json`'s letter-ids) must keep working unchanged. The plan will need a
**new** fixture (a sandbox with a `specs/state.json` declaring a real milestone/member set) to
exercise the enriched path, alongside the existing no-state.json fixture to exercise the degrade
path.

**9. Title is likely already-correct today, for a milestone-derived slice, but only by accident
of a one-time copy.** `ss_write_pr_body_if_absent`'s `$title` parameter is read, at call time, as
`.slices[] | select(.id==$id) | .title`, which STEP 4 populates from the milestone's own `title`
at *draft* time. For a slice built promptly after drafting, this already satisfies dispatch item
(a) literally. It does **not** satisfy the "no second source of truth" constraint, because it is
a value copied once rather than read live — if the milestone's title is edited via `/roadmap`
between a series' approval and a later `build --only` (plausible: `build --only` can run well
after STEP 5, e.g. during STEP 6's rebuild-due handling), the stub's title would silently go
stale. The fix is for the body generator (not necessarily the `gh pr create --title` flag in
STEP 7, which VERIFY BY does not test) to re-derive title from `specs/state.json` by id at build
time, exactly as items (b)/(c) must.

### External Resources

Not applicable — this is a self-contained mechanical change inside an already-designed,
already-documented internal tool; no external library, API, or third-party documentation is
involved.

## Decisions

- **The milestone lookup key is the slice's own `id` field; no series-document schema change is
  needed.** Confirmed structurally (STEP 4's "derived from the milestone `id`") and empirically
  (710's own `SLICE M9` verification run).
- **New jq lookups belong inlined in `slice-series.sh`, not sourced from a library.** This
  repository already settled this exact question once in this exact file (Decision D7, task
  711) for the identical reason (the static source-count test in
  `test-slice-series.sh`); there is no basis to decide differently here, and doing so would
  either require deliberately widening that test (a scope increase the dispatch does not ask
  for) or duplicate D7's own already-accepted inlining pattern.
- **The how-to-check line's gate command is `verification_scope.closing_gate` with the
  documented fallback `verify-deploy.sh`**, read the same way `verification_scope_closing_gate`
  reads it (from `.claude-extensions.json`), inlined per the point above.

## Recommendations

1. **Change `ss_write_pr_body_if_absent`'s signature and body-assembly, keeping the
   write-only-if-absent guard byte-identical.** Replace the passed-in `$title` with a build-time
   lookup by `$id` against `specs/state.json`'s `roadmap_milestones`; when found, assemble:
   `# <milestone title>` heading; a short aim line; a "Gate (what this request claims to
   satisfy): <milestone gate>" line; one bullet per resolved member (see item 3 below); a
   how-to-check line naming the resolved gate command; and a single trailing provenance line
   (`Slice <id> of series <series-id>`) in place of the current two-line id block. When no
   matching milestone is found (missing `specs/state.json`, no matching id, or a milestone with
   no declared members) — e.g. the existing test fixture, or a legacy letter-id series like
   `master-origin.json` — fall back to today's exact three-line stub, unchanged. This degrade
   path is not a corner case to special-case defensively; it is the same fail-open contract every
   other milestone reader in this codebase already implements.
2. **Resolve the gate command once per call** via an inlined jq read of
   `.claude-extensions.json`'s `verification_scope.closing_gate`, falling back to the literal
   string `verify-deploy.sh` when absent/empty/non-string — mirroring
   `verification_scope_closing_gate`'s own documented fail-open contract exactly, without
   sourcing `verification-scope-lib.sh`.
3. **Open design question for the plan phase: what exactly is "one short entry per member
   task."** The dispatch names the member's "own description," but every measured member
   description in this very batch (710/711/716's own, and 714's own dispatch text) is long,
   multi-section prose that both cross-references other task numbers (a real
   `rules/no-task-references-in-deliverables.md` risk — that rule's `specs/**` exemption is a
   *path* exemption and does not reach content that is pasted into a GitHub PR body/title
   produced *from* a file under `specs/**`) and this codebase has no mechanical
   description-stripping function, only detection (`task-reference-patterns.sh`). Measured this
   session: `jq -r '.active_projects[].title' specs/state.json | grep -iE '\btasks?...'` —
   zero matches across all 141 current titles; the same check against every current
   `roadmap_milestones[].aim`/`.gate` string — zero matches. `title` is therefore the only field
   verified clean, by measurement, across the live corpus, and is the recommended per-member
   entry text (e.g. "- <member title>"), rather than an un-filterable excerpt of `description`.
   If the plan instead wants genuine `description` content, it must design and verify a specific
   mechanical excerption rule (e.g., a fixed marker like `=== WHAT THIS RECORD OWNS ===`) against
   a representative sample of real task descriptions before relying on it — this convention is
   common in this batch's own tasks but is not a schema-enforced guarantee across all task types.
4. **Add explicit test coverage for the two currently-untested contracts the dispatch's VERIFY BY
   clause names**: (a) a fixture `specs/state.json` with a real milestone/member set, asserting
   the built body contains the milestone's title, aim, gate, and one line per member, and
   contains no `task N`-shaped substring and no bare slice/series id outside one trailing
   provenance line; (b) a second `build` of the same series (or a pre-seeded body file) asserting
   the body file's content is byte-identical before and after — the write-once contract has zero
   existing coverage today.
5. **No change needed to `commands/slice.md` STEP 7's `--title` flag or to the series-document
   schema.** VERIFY BY is scoped to the body file's content; STEP 7's PR title already reads the
   series document's cached `.title`, and re-deriving it live at open time (mirroring
   recommendation 1) is a legitimate but separable follow-up, not required by this record's own
   stated VERIFY BY.

## Risks & Mitigations

- **Risk**: pasting any excerpt of a member's raw `description` leaks a `task N` reference or
  record-versioning language into a GitHub-visible PR body, violating
  `rules/no-task-references-in-deliverables.md`/`rules/no-record-versioning-in-deliverables.md`
  in a way the repository's own path-scoped lint (which exempts `specs/**`) will never catch,
  because the violation is in rendered content read outside the repository, not in the file's
  on-disk path. **Mitigation**: use `title` (measured clean) rather than `description` for the
  per-member entry, per Recommendation 3; if `description` excerption is chosen anyway, add a
  dedicated grep assertion against the *rendered body string* (not the file's path) in the new
  test, using the same `TASK_PATTERN`/record-version detection this repository already defines.
- **Risk**: widening `slice-series.sh`'s sourcing surface to pull in
  `milestone-maturity-lib.sh`/`verification-scope-lib.sh` trips the static
  `test-slice-series.sh` source-count assertion, forcing an unplanned, out-of-scope change to
  that test's own permitted-files list. **Mitigation**: inline both lookups, per Decision D7's
  precedent (Recommendation 1 and 2).
- **Risk**: a stale cached `.title` on the series document (copied once at draft time) silently
  diverges from a later-edited milestone title between draft and build. **Mitigation**: the
  body generator resolves title/aim/gate/members fresh from `specs/state.json` at build time by
  id, never trusting the series document's own `.title` field (Recommendation 1; Finding 9).
- **Risk**: the new milestone-aware code path has no fixture to exercise it, so a defect in the
  enrichment logic (as opposed to the write-once guard) could land with the suite still green.
  **Mitigation**: Recommendation 4's new fixture.

## Context Extension Recommendations

None — the relevant mechanism (`slice-series.sh`, `commands/slice.md`,
`milestone-maturity-lib.sh`, `verification-scope-lib.sh`, `repo-level-declarations.md`) is
already fully documented in existing context files and this task's own dependency chain
(710/711/716); no undocumented topic was surfaced by this research.

## Appendix

### Search queries / commands used
- `jq '.active_projects[] | select(.project_number==714)' specs/state.json`
- `grep -n "ss_write_pr_body_if_absent\|milestone" agent-system/extensions/core/scripts/slice-series.sh`
- `grep -n "Decision D[0-9]" agent-system/extensions/core/scripts/slice-series.sh agent-system/extensions/core/scripts/tests/test-slice-series.sh`
- `grep -n "closing_gate\|verification_scope_closing_gate" agent-system/extensions/core/scripts/lib/verification-scope-lib.sh context/standards/repo-level-declarations.md`
- `jq -r '.active_projects[].title' specs/state.json | grep -iE '\btasks?([[:space:]]+#?|[-_#])[0-9]+(-[0-9]+)?\b'` (0 matches, measured live)
- `jq -r '.roadmap_milestones[] | (.aim // "") + "\n" + (.gate // "")' specs/state.json | grep -iE '\btasks?([[:space:]]+#?|[-_#])[0-9]+(-[0-9]+)?\b'` (0 matches, measured live)

### References
- `agent-system/extensions/core/scripts/slice-series.sh` lines 1-120 (schema docstring), 554-706
  (`ss_write_pr_body_if_absent`, `ss_cmd_build`), 818-852 (`ss_cmd_next`, the D7 inlining
  precedent)
- `agent-system/extensions/core/commands/slice.md` STEP 4 (lines 201-307), STEP 7 (lines
  399-416)
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` (full file)
- `agent-system/extensions/core/scripts/lib/verification-scope-lib.sh` lines 79-186
- `context/standards/repo-level-declarations.md` lines 150-230 (`closing_gate` declaration and
  fail-open table)
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` lines 55-90 (`make_repo`,
  `base_doc`), 507-529 (the one existing body-file assertion), 877-879 (static source-count
  assertion)
- `specs/710_partition_slices_from_milestones_not_diff/summaries/01_milestone-derived-partition-summary.md`
- `specs/711_build_one_slice_at_a_time/plans/01_build-one-slice-at-a-time.md` (Decision D7)
- `specs/.orchestration/slices/master-origin.json`,
  `specs/.orchestration/slices/master-origin/a.md` (real pre-710 series/body example)
