# Research Report: Task #927

**Task**: 927 - State one prose contract for commits, PR bodies, and comments; check the message
text mechanically
**Started**: 2026-12-25T16:23Z
**Completed**: 2026-12-25T17:10Z
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**: Codebase (agent-system/extensions/core source store, `.claude/` deployed
mirror, git history of this repository)
**Artifacts**: specs/927_state_one_prose_contract_for_commits_pr_bodies_and/reports/01_scribe-prose-contract-research.md
**Standards**: report-format.md, subagent-return.md, source-store-deploy-boundary.md

## Executive Summary

- **Confirmed, not merely asserted**: every existing commit-time gate
  (`scripts/check-staged-citations.sh`, reached from both `scripts/git-commit-scoped.sh`'s V15
  step and `hooks/guard-commit-citations.sh`) scans the **staged diff's added lines** only. The
  commit **message** text passed via `--message` (built into `$full_message` and handed straight
  to `git commit -m "$full_message"`) is never read by any script or hook. No surface anywhere
  checks PR-body or comment text either (both stay DRAFT-ONLY, never published by an agent).
- Two commit-message-prefix families are live in the real history and are **not** listed in
  `rules/git-workflow.md`'s "System Operations" table at all: `meta: ...` (318 occurrences,
  `meta-builder-agent.md`) and `orchestrate conclusion: ...` (~470 occurrences across 9
  sub-shapes, documented only in `context/contracts/conclusion-stage.md` and emitted from
  `scripts/orchestrate-conclusion-roadmap.sh` / `scripts/milestone-review-handoff.sh`). A new
  contract enumerating "the system-operation forms" must include these or its BLOCKING
  subject-shape check will misclassify ~790 legitimate historical subjects as non-conforming.
- The repository has **no existing length convention** for commit subjects (no 50/72-char rule
  anywhere). Measured subject-length distribution over 16,610 historical commits: min 3, p50 54,
  p90 82, p99 112, max 412 characters. A naive classic length bound would be grossly
  out-of-distribution; any BLOCKING length rule must be derived from this measured distribution,
  not invented, and the false-refusal measurement the task's DONE WHEN clause requires is
  non-trivial — it must be scoped to the *conforming* subset of history (task-marker and
  system-operation subjects), not the pre-convention ad hoc commits ("update", "cleanup",
  "Merge branch ...", "test") that predate any of these conventions and were never produced by
  a governed script.
- The `Co-Authored-By: ... <noreply@anthropic.com>` / `Claude-Session: ...` trailer pair seen in
  this very session's own system reminder is **not documented or enforced anywhere in the
  codebase** — it is a harness-injected, per-session instruction that an interactive agent
  manually includes in its own `--message` text when present. No script adds it. The new
  contract's attribution-trailer rule must treat it as optional-but-well-formed-if-present,
  never required and never rejected when correctly shaped alongside the mandatory
  `Session: {session_id}` trailer that `git-commit-scoped.sh` always appends.
- Recommended mechanical approach: a new shared pattern library
  (`scripts/lib/scribe-prose-patterns.sh`), mirroring the existing
  `task-reference-patterns.sh`/`record-version-patterns.sh` two-library, two-consumer shape
  exactly — one check added inside `git-commit-scoped.sh` right before its `git commit` call
  (validating `$full_message`, the same point V15 already occupies for diff content), and the
  existing `hooks/guard-commit-citations.sh` bare-`git commit` bypass hook extended (not
  duplicated into a new hook+settings-fragment registration) to also validate the `-m "..."`
  text it already extracts from the raw command string.

## Context & Scope

Researched whether the premise stated in the task description is accurate (it is), what the full
set of existing prose-governing surfaces actually contains, what the real historical commit-
message shape space looks like (to scope a BLOCKING subject/length check that produces zero
false refusals against conforming history, per the task's DONE WHEN clause), and what mechanical
precedent exists for adding a message-content gate alongside the diff-content gates that already
exist. Scope was codebase-only (no web research needed — this is a self-contained internal
design question); `rules/pr-prohibition.md`, `hooks/guard-gh-write.sh`, and
`hooks/guard-git-push.sh` were read only to confirm the task's CONSTRAINTS section (PR/comment
text stays DRAFT-ONLY, unchanged by this task) rather than to plan any edit to them.

All source-of-truth reading was done in the source store
(`/home/benjamin/.config/nvim/agent-system/extensions/core`, resolved from
`.claude-extensions.json`'s `.extensions.core.source_dir`, and
`/home/benjamin/.config/nvim/agent-system/extensions/git` for `slice.md`/`please.md`), per
`rules/source-store-deploy-boundary.md` — never the deployed `.claude/**` mirror.

## Findings

### Codebase Patterns

**The premise is confirmed exactly as stated.** `scripts/check-staged-citations.sh` builds its
scan target from `git diff --cached --unified=0` (or, under `--worktree`, `git diff HEAD`),
restricted to the pathspecs it is given — i.e. the content of the files being committed, never
the commit message. `git-commit-scoped.sh`'s V15 step (its own comment block, "commit-time
citation / BLOCKING record-versioning content gate") calls
`check-staged-citations.sh "${filtered_pathspecs[@]}"` and nothing else before
`git commit -m "$full_message" -- "${pathspecs[@]}"` — `$full_message` is built (the `--message`
argument plus an optional "Also carries current index rows for tasks: ..." addendum plus the
mandatory `Session: {session_id}` trailer) and handed to `git commit` with **zero** validation
applied to its own text. `hooks/guard-commit-citations.sh` (the bare-`git commit` bypass
coverage for the same two content rules) has the identical blind spot: its two scan targets are
"whatever is already staged" and "whatever a same-command `git add` is about to stage" — both
diff-content scans; the `-m "..."` argument value it extracts via quote-stripping for its own
*detection* regex (`git[[:space:]]+commit`) is never itself scanned for content.

**No surface anywhere validates PR-body, review, or issue-comment text**, mechanically or
otherwise — confirmed by `rules/pr-prohibition.md` §4 (comments/reviews require a `/please`
grant and are DRAFT-ONLY for an agent) and `hooks/guard-gh-write.sh`, neither of which inspects
the body/comment text itself, only whether the action is grant-authorized at all. This matches
the task's CONSTRAINTS section: PR/comment text stays DRAFT-ONLY and `guard-gh-write.sh`/
`guard-git-push.sh` are out of scope for this task.

**Existing statements of commit-message shape are scattered across at least four surfaces, with
the current authoritative table already incomplete against real usage:**

- `rules/git-workflow.md` — the "Standard Actions" (task-scoped) and "System Operations" tables,
  plus the `{scope}: {action} {description}` / `Session: {session_id}` trailer format. The
  System Operations table lists exactly five prefixes (`todo:`, `errors:`, `review:`, `sync:`,
  `slice:`) — it does **not** list `meta:` or `orchestrate conclusion:` (see below).
- `context/standards/git-workflow-narrative.md` — Session ID format/lifecycle, the "Git Surface
  Boundary Map" (the seven-surfaces decision this task's CONSTRAINTS section must not disturb),
  and the Review/Comment Prohibition rationale.
- `skills/skill-git-workflow/SKILL.md` — its own "Commit Message Formats" section **duplicates**
  `rules/git-workflow.md`'s two tables near-verbatim (including the same five-prefix System
  Operations list), rather than pointing at it. This is one of the restatements the task's "WHAT
  THIS TASK ESTABLISHES" item (1) requires be replaced by a pointer.
- `context/contracts/conclusion-stage.md` (the git extension's `/slice`/`/please` command bodies
  were also checked and carry no commit-message-shape content of their own worth restating —
  they only *use* the existing primitives).

**Two live, script-produced subject-prefix families are absent from `rules/git-workflow.md`'s
table entirely**, confirmed by both a full-history bucket count and a direct grep for their
emitting call sites:

| Prefix family | Count in history (16,610 total commits) | Emitting script(s) |
|---|---|---|
| `meta: ...` | 318 | `meta-builder-agent.md` (via its own commit calls) |
| `orchestrate conclusion: ...` (9 distinct sub-shapes, e.g. `roadmap regenerate`, `channel (a) direct fixes`, `channel (b)/(c) proposals recorded`, `milestone review handoff`, `previous-work record`) | ~470 | `scripts/orchestrate-conclusion-roadmap.sh`, `scripts/milestone-review-handoff.sh`, documented only in `context/contracts/conclusion-stage.md` |

A BLOCKING subject-shape rule scoped only to the task's own CONSTRAINTS phrase — "`task {N}:
{action}` and the system-operation forms" — must enumerate **all** current system-operation
forms (at minimum the five already in `rules/git-workflow.md` plus these two undocumented ones)
or it will misclassify ~790 real, intentional commits as non-conforming the first time anyone
runs the false-refusal measurement the DONE WHEN clause requires.

**No existing length convention exists anywhere in this codebase** for a commit subject or body
(searched `scripts/*.sh` and `context/standards/*.md` for any numeric char-limit tied to commits;
none found — the only length conventions found govern unrelated things: an 100-char documentation
line-length check and a 60-char *display* convention for an interactive-selection menu). Measured
subject-length distribution across all 16,610 historical commit subjects:

```
count=16610  min=3  max=412  mean=54.07
p50=54  p90=82  p99=112
```

The longest subjects (several exceeding 250–400 characters) are legitimate, information-dense
`task {N}[ phase {P}]: ...` subjects from recent large tasks, not noise — e.g. a 412-character
subject describing a specific regression fix with its own rationale inline. Any BLOCKING minimum
or maximum length bound chosen for the new contract must be derived from this measured shape (a
generous upper bound well above p99, and — if a minimum is wanted at all — scoped only to
catching an empty or single-token placeholder like the 3–5-character outliers found: `cmp`,
`fix`, `base`, `init`, `lock`, `lost`, `test` — all of which are old, pre-convention, directly-
human-authored commits that predate `git-commit-scoped.sh`'s existence and are therefore outside
the *conforming* set the DONE WHEN clause's false-refusal measurement should be scoped against).
The bucket sweep also surfaced a large population of pre-convention, human-authored ad hoc
subjects (`update`, `cleanup`, `minor`, `Merge branch '...'`, `test`, `Update`) that are not
produced by any governed script today and are not part of the shape the new contract is meant to
validate going forward — the false-refusal measurement should be run against the *conforming*
subset (task-marker and system-operation subjects) rather than the repository's entire,
historically mixed commit log, or every BLOCKING rule will appear to have a nonzero false-refusal
rate against commits no current mechanism produces any more.

**The `Co-Authored-By:` / `Claude-Session:` trailer pair is not a codebase convention at all** —
a repo-wide grep for either string inside `agent-system/extensions/core` returns zero matches.
Direct inspection of this repository's own git log confirms both shapes exist side by side:
ordinary task-scoped commits (`task {N} phase {P}: ...`) carry only the mandatory
`Session: {session_id}` trailer that `git-commit-scoped.sh` appends unconditionally, while a
small number of commits made from an interactive session additionally carry
`Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>` and
`Claude-Session: https://claude.ai/code/session_...` **above** the `Session:` trailer — added
manually, by the invoking agent, into its own `--message` text, in response to a harness-level
per-session instruction, never by any script. The new contract's attribution-trailer rule should
therefore validate shape *conditionally* (if present, both lines must be well-formed and in the
expected order relative to the mandatory `Session:` line) and must never make the pair's presence
itself required, nor refuse a message that correctly omits it.

**The seven-surfaces audit this task's CONSTRAINTS section refers to** is
`specs/archive/717_audit_and_consolidate_git_management_surfaces/` (research report + plan +
summary), and its conclusion is restated as the "Git Surface Boundary Map" in
`context/standards/git-workflow-narrative.md` lines 356–421: `git-commit-scoped.sh`,
`git-commit-phase.sh`, `commit-source-store-path.sh`, `git-push-granted.sh`, `git-snapshot.sh`,
`task-landing-verify.sh`, and `slice-series.sh` (git extension) — each with a distinct
trigger/caller/failure-posture, deliberately not collapsed. This task's plan must add its check
to `git-commit-scoped.sh` (the base primitive every other commit-layer surface calls through, per
the boundary map's own first bullet) rather than introduce an eighth surface or touch any of the
other six.

**Mechanical precedent for a message-content gate, directly reusable**: the existing two-
library, two-consumer shape for diff-content checks
(`scripts/lib/task-reference-patterns.sh` + `scripts/lib/record-version-patterns.sh`, both
consumed by `scripts/check-staged-citations.sh`, itself consumed by `git-commit-scoped.sh`'s V15
step and `hooks/guard-commit-citations.sh`) is the template to mirror for message content: a new
`scripts/lib/scribe-prose-patterns.sh` (or similarly named) library defining the subject-shape
regex set, the attribution-trailer shape check, and the length bound, consumed by (a) a new
check added inside `git-commit-scoped.sh` immediately adjacent to its existing V15 step —
validating `$full_message` rather than the staged diff, at the same point in the script, right
before the `git commit` call — and (b) `hooks/guard-commit-citations.sh` extended to also
validate the `-m "..."` text it already extracts for its own detection regex, rather than
registering a new PreToolUse hook (the hook is already registered in the settings merge-source
with an 8-second timeout wrapper; reusing it avoids a second registration entry and a second
timeout-wrapper to maintain for what is conceptually the same "bare git commit bypass" class of
check).

### Generated/Derived Companion Surfaces

None identified. `.claude/context/index.json` is deploy-generated from each extension's own
hand-authored `index-entries.json` (confirmed: `.claude/context/index.json`'s header carries a
`"generated"` timestamp and its content is reproduced verbatim from
`agent-system/extensions/core/index-entries.json` at deploy time via
`scripts/deploy-headless.sh`) — so the new `context/contracts/scribe-prose.md` file's "the
contract exists and is indexed" DONE WHEN clause requires a new hand-authored entry added to
`agent-system/extensions/core/index-entries.json` (mirroring the existing `contracts/*.md`
entries already present there, e.g. `contracts/adversarial-verification.md`,
`contracts/recovery.md`) — this is a manual edit this task's plan must include, not something the
deploy step derives automatically from the new file's mere existence. No other generated/derived
surface (TODO.md-from-state.json, settings.json merge, agent frontmatter lint, etc.) is forced
stale by this task's anticipated edits.

## Decisions

- Confirmed, not re-derived: the task description's stated premise (diff-content gates exist,
  message-content gate does not) is accurate against the current source-store code, not merely
  asserted by whoever wrote the task description.
- Treat `meta:` and `orchestrate conclusion: ...` as members of "the system-operation forms" the
  new contract's BLOCKING subject-shape rule must accept — both are live, script-produced,
  intentional subject families, confirmed by grep against their emitting scripts, not historical
  noise.
- Scope the DONE WHEN clause's false-refusal measurement to the *conforming* subset of history
  (task-marker and system-operation subjects) rather than the full 16,610-commit log, which
  contains a substantial population of pre-convention, directly-human-authored ad hoc subjects
  no current script produces any more.
- Recommend adding the message-content check as a new step inside `git-commit-scoped.sh`
  (alongside, not replacing, V15) and extending the existing `guard-commit-citations.sh` hook,
  rather than introducing a new hook/settings registration or a new top-level script outside the
  existing two-library/one-scanner-script pattern.

## Recommendations

- Author `context/contracts/scribe-prose.md` with three named subsections (commit message,
  PR/MR body, PR/review/issue comment), each stating required shape, must/must-not content, and
  voice, with the BLOCKING tier limited to exactly what this research confirmed is mechanically
  decidable today: subject shape (enumerating **all** current forms — task-scoped, phase-scoped,
  and every system-operation prefix found above, not just the five already in
  `rules/git-workflow.md`), the mandatory `Session:` trailer, the optional-but-well-formed-if-
  present `Co-Authored-By:`/`Claude-Session:` pair, and a length bound derived from the measured
  p50/p90/p99/max distribution above rather than a conventional 50/72-char rule that would be
  grossly out of distribution here.
- Replace the duplicated tables in `rules/git-workflow.md`, `git-workflow-narrative.md`, and
  `skill-git-workflow/SKILL.md` with pointers to the new contract file, per the task's own
  instruction — this is a direct, low-risk mechanical edit once the contract text is settled.
- Add the message-content check inside `git-commit-scoped.sh` next to its existing V15 step
  (new step number, e.g. "V16"), sourcing a new `scripts/lib/scribe-prose-patterns.sh` the same
  way V15 sources `task-reference-patterns.sh`/`record-version-patterns.sh`; extend
  `hooks/guard-commit-citations.sh` to also call the new check against the `-m "..."` text it
  already extracts, rather than adding an eighth git-management surface or a new hook
  registration.
- Before any edit, capture the `bash .claude/scripts/verify-deploy.sh` baseline the task's DONE
  WHEN clause requires, and run the false-refusal measurement against the conforming-subset
  definition above before marking any BLOCKING rule live.
- This proposal's own soundness (the enumerated system-operation-form list, the length bound)
  was checked against the live corpus above, not deferred — see Findings for the counts and the
  distribution the recommendation is derived from.

## Risks & Mitigations

- **Risk**: a BLOCKING subject-shape rule that only recognizes `rules/git-workflow.md`'s current
  five-row System Operations table will produce ~790 false refusals against real,
  script-produced history the first time it is measured.
  **Mitigation**: enumerate `meta:` and `orchestrate conclusion:` (with its 9 sub-shapes) as
  additional conforming system-operation forms in the new contract, confirmed above.
- **Risk**: a classic 50/72-character subject-length convention, if adopted without checking this
  repository's own distribution, would reject the overwhelming majority of real subjects (p50 is
  already 54 characters, p90 is 82).
  **Mitigation**: derive any length bound from the measured distribution above; prefer a
  generous bound (e.g. comfortably above the measured max, or no hard maximum at all, only a
  non-empty/non-placeholder minimum) over an invented conventional one.
- **Risk**: measuring the false-refusal rate against the *entire* git history (including
  pre-convention human ad hoc commits like `update`, `cleanup`, `Merge branch '...'`) will show a
  nonzero rate for almost any BLOCKING rule, incorrectly suggesting the rule is unsafe to ship.
  **Mitigation**: scope the measurement to the conforming subset (task-marker and
  system-operation subjects) as recommended above, and state that scoping decision explicitly in
  the contract or its companion test, so a future reader does not re-litigate it against the
  wrong baseline.
- **Risk**: adding a new standalone hook (rather than extending `guard-commit-citations.sh`)
  would require a new settings merge-source entry and a second 8-second-timeout wrapper to
  maintain in parallel with the existing one, duplicating registration machinery for what is
  conceptually the same bypass-coverage class.
  **Mitigation**: extend the existing hook and its existing registration, as recommended above.

## Context Extension Recommendations

- **Topic**: System-operation commit-message prefixes.
- **Gap**: `rules/git-workflow.md`'s "System Operations" table is stale against real usage —
  it is missing `meta:` (318 occurrences) and the entire `orchestrate conclusion: ...` family
  (~470 occurrences across 9 sub-shapes, documented only in `context/contracts/conclusion-
  stage.md`).
- **Recommendation**: this gap is exactly what task 927's new `context/contracts/scribe-prose.md`
  is positioned to close by becoming the enumerated single source of truth for every current
  system-operation form; no separate context file is needed beyond what this task is already
  building.

## Appendix

- Search queries / commands used: repo-wide `grep`/`find` for `check-staged-citations.sh`,
  `git-commit-scoped.sh`, `guard-commit-citations.sh`, `rules/git-workflow.md`,
  `git-workflow-narrative.md`, `skill-git-workflow/SKILL.md`, `pr-prohibition.md`,
  `guard-gh-write.sh`, `guard-git-push.sh`, `conclusion-stage.md`; `git log --format="%s"` over
  the full 16,610-commit history, bucketed by subject-shape regex and by subject length
  (`awk '{print length}' | sort -n`, percentile computation); `jq` queries against
  `.claude-extensions.json` to resolve `source_dir` for `core` and `git` extensions; direct
  inspection of `agent-system/extensions/core/index-entries.json` and
  `.claude/context/index.json`'s generated header to confirm the index-generation mechanism.
- Key files read in full or in relevant part: `scripts/check-staged-citations.sh`,
  `scripts/git-commit-scoped.sh` (lines 1400–1540), `hooks/guard-commit-citations.sh` (full),
  `context/standards/git-workflow-narrative.md` (lines 356–449), `rules/git-workflow.md`,
  `skills/skill-git-workflow/SKILL.md` (lines 1–120), `scripts/lib/commit-attribution-lib.sh`
  (header + body), `context/contracts/no-task-references-bullet.md` (as a contract-file style
  reference), `context/contracts/conclusion-stage.md` (grep hits only), all under
  `agent-system/extensions/core` (the source store), per
  `rules/source-store-deploy-boundary.md`.
