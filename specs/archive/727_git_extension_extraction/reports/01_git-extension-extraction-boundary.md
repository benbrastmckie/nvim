# Research Report: Task #727

**Task**: 727 - Extract the agent system's git surfaces into a git extension
**Started**: 2026-11-29T23:46:00Z
**Completed**: 2026-11-30T00:40:00Z
**Effort**: large (research-first boundary determination; a full plan and multi-file move follow)
**Dependencies**: 723, 724, 725, 732, 733 (state.json `active_projects[727].dependencies`) — all five are `completed` as of this research pass (re-verified live; see Findings)
**Sources/Inputs**: Codebase (`agent-system/extensions/core/**`, `.claude-extensions.json`, `specs/state.json`, `specs/archive/state.json`, `specs/decisions/slice-command-one-path-to-review.md`), an existing sibling extension (`agent-system/extensions/approvals`) read as the manifest/`EXTENSION.md` template
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The extraction boundary is narrower than the dispatch's candidate list on the `/please` side.
  `hooks/guard-git-push.sh` and `scripts/lib/push-grant-lib.sh` **must stay in core**, not move —
  moving either one creates the exact "push prohibition silently stops applying" failure mode the
  dispatch names, because `guard-git-push.sh`'s own blocking logic is gated behind
  `[ -r "$LIB" ] || exit 0` / `source "$LIB" || exit 0` (fail-**open** on a missing lib, not
  fail-closed), and because its hook *registration* would vanish from the merged `settings.json`
  entirely if the providing extension were unloaded.
- `/slice`, `/please` (as a command + mint hook), and `/tag` do separate cleanly along a
  different line than the candidate list drew: the **grant-granting UI and mint path** (
  `commands/please.md`, `hooks/please-grant.sh`, `scripts/git-push-granted.sh`, `commands/tag.md`,
  `skills/skill-tag`, `commands/slice.md`, `scripts/slice-series.sh`, and a previously-unlisted
  sibling `scripts/slice-greenness.sh`) moves; the **default-deny enforcement** (
  `hooks/guard-git-push.sh`, `hooks/guard-destructive-git.sh`, `scripts/lib/push-grant-lib.sh`)
  stays in core and is the thing that makes unloading the extension *safe* (it removes the
  ability to grant an exception, never the block itself).
- `commands/merge.md` no longer exists in the source store at all. The completed task
  `remove_merge_command` (704, status `completed`) already deleted it and the `merge`-minting
  branch of `hooks/please-grant.sh` before this dispatch ran. The dispatch's "EXPLICITLY OUT OF
  MEMBERSHIP" instruction is now moot — there is nothing left to exclude.
- All five of task 727's live dependencies (723, 724, 725, 732, 733 — the three `/slice` feature
  records plus two more added after the description was written) are `completed`. The ordering
  constraint is fully satisfied; nothing blocks proceeding to a plan.
- Recommended mechanism for requirement 2 (reference direction): a moved file is referenced only
  by its **deployed path** (`.claude/...`), never by source-store path, and any core file that
  needs to consult a moved file does so through an existence/readability guard that degrades to
  the safe default (refuse) when the file is absent — the pattern `guard-destructive-git.sh`
  already uses for its own grant-consumption step.
- Recommended CLAUDE.md mechanism (requirement 3): use the `EXTENSION.md` + `manifest.json`
  `merge_targets.claudemd` pattern (as `approvals`, `sapience`, and `email` already do), not
  core's own `merge-sources/claudemd.md` convention, which is specific to core (and, separately,
  to `literature`) rather than the general per-extension pattern.

## Context & Scope

Task 727 asks for research-first determination of which git-related surfaces in
`agent-system/extensions/core` belong in a new `git` extension, versus which must stay in core
because core's own task lifecycle (every task type's research/plan/implement postflight commit)
depends on them. The dispatch explicitly warns against assuming the candidate list is correct and
against moving a file merely to make the extension look complete.

Scope of this pass: every file named in the dispatch's candidate/strong-stay/ambiguous lists, plus
whatever additional files a `grep`-based call-graph walk surfaced as actually coupled to them; the
CLAUDE.md merge-source mechanism; the `rules/*.md` auto-load mechanism; the `manifest.json` /
`index-entries.json` / `settings-fragment.json` deploy-wiring shape (read from the `approvals`
extension as a template, since core's own `merge-sources/` directory is a legacy/base-layer
pattern not meant to be copied); and the live dependency/territory task statuses. Out of scope:
actually writing the new extension, the CLAUDE.md prose, or the manifest files themselves — that
is plan/implement work.

## Findings

### Codebase Patterns

**Per-surface verdicts** (file path, relative to `agent-system/extensions/core/`):

| Surface | Verdict | Reason |
|---|---|---|
| `commands/slice.md` | **Moves** | User-only, no agent mapping, no lifecycle caller. Sources `scripts/slice-series.sh`, `scripts/slice-greenness.sh`, and (by reference only) the core libs `batch-admission-lib.sh`/`milestone-maturity-lib.sh` — an extension-to-core reference, the allowed direction. |
| `scripts/slice-series.sh` | **Moves** | Only caller is `commands/slice.md` (plus its own tests and `scripts/slice-greenness.sh`, both also moving). No lifecycle script calls it. |
| `scripts/tests/test-slice-series.sh` | **Moves** | Tests the moving script; not referenced elsewhere. |
| `scripts/slice-greenness.sh` | **Moves** (not in original candidate list) | `/slice` STEP 5 calls it directly (`bash .claude/scripts/slice-greenness.sh check --only ...`). Its only callers are `commands/slice.md`, `context/contracts/slice-greenness-check.md`, `manifest.json`, and its own test suite — a `/slice`-only surface the dispatch's candidate list omitted. |
| `scripts/tests/test-slice-greenness.sh` | **Moves** | Tests the moving script. |
| `context/contracts/slice-greenness-check.md` | **Moves** (not in original candidate list) | Narrowly scoped to `slice.md`/`slice-greenness.sh`; its only other referrer is `repo-level-declarations.md` (a core doc, which may keep a forward pointer — see Recommendations). |
| `commands/please.md` | **Moves** | User-only, no agent mapping. Its STEP 4 invokes `git-push-granted.sh`, which is also moving. |
| `hooks/please-grant.sh` (mint hook) | **Moves** | This is the `/please`- and `/tag`-specific `UserPromptSubmit` parser that mints a grant. Its `settings-hooks.json` registration is already isolated in its own `{"matcher":"*","hooks":[please-grant.sh]}` block, separate from the `wezterm-*` `UserPromptSubmit` entries — a clean extraction point. |
| `scripts/git-push-granted.sh` | **Moves** | Only real caller is `commands/please.md` (plus its own tests and `skill-tag`'s `--revoke` cleanup, both also moving). `hooks/guard-git-push.sh`'s one mention of it is an error-message string, not a code dependency. |
| `scripts/lib/push-grant-lib.sh` | **Stays in core** (contradicts the candidate list) | `hooks/guard-git-push.sh` has NO existence guard around sourcing it: `[ -r "$LIB" ] || exit 0` then `source "$LIB" || exit 0` — a missing lib makes the entire hook a no-op that **allows** the Bash/Write/Edit call through, including the tamper-guard on the grant store itself (Responsibility B in that file). Moving this lib would mean: git-extension-unloaded ⇒ push guard silently stops blocking anything. This is precisely the failure mode dispatch item 4 names. |
| `hooks/guard-git-push.sh` | **Stays in core** (contradicts the candidate list) | Same reasoning: it is the universal, default-deny enforcement of "no agent/skill ever pushes" (`rules/pr-prohibition.md`, `rules/git-workflow.md`). Its registration must remain unconditionally active; moving it with `/please` would remove the enforcement entirely on unload, not merely the exception-granting UI. |
| `hooks/guard-destructive-git.sh` | **Stays in core** (dispatch's own "ambiguous" flag resolved) | Already the single biggest caller-list of any file checked (registered unconditionally in core's own `settings-hooks.json` `Bash` matcher, guards the commit-path over-staging/dirty-tree rules every task type needs). It *optionally* sources `push-grant-lib.sh` (guarded: `[ -r "$PG_LIB_CANDIDATE" ]` before `source`) only to check for a destructive-action grant exemption — when that lib or the mint path is absent, it falls through to its existing default-refuse behavior. This is a safe, already-guarded reference, not a hazard, and is the model for requirement 2's mechanism. |
| `commands/tag.md` | **Moves** | User-only, no agent mapping, Layer 1. |
| `skills/skill-tag` | **Moves** | Depends on the same mint infrastructure as `/please` (`please-grant.sh`'s "/tag mint path", `push-grant-lib.sh`'s audit buffering, `git-push-granted.sh --revoke`) — moves together with `/please`'s mint hook so both are present or both absent as one unit. |
| `skills/skill-git-workflow` | **Stays in core** (confirmed) | Zero references to `slice`/`please`/`tag` anywhere in its 279 lines; purely the general scoped-commit skill every task type's postflight uses. |
| `scripts/git-commit-scoped.sh` | **Stays in core** (confirmed) | ~90 referring files across agents, skills, contracts, and lint scripts — the single most load-bearing script checked. |
| `scripts/git-commit-phase.sh` | **Stays in core** (confirmed) | Called from `skill-base.sh`, `update-task-status.sh`, every implementation agent. |
| `scripts/git-snapshot.sh` | **Stays in core** (confirmed) | Called from every research/implementation/planner agent and `task-lock.sh`. |
| `scripts/commit-source-store-path.sh` | **Stays in core** (confirmed) | Called from `git-commit-phase.sh` directly; core-wide source-store commit path. |
| `scripts/task-landing-verify.sh` | **Stays in core** (confirmed) | Called from `update-task-status.sh` on every completion write; unrelated to `/slice`/`/please`/`/tag`. |
| `scripts/lib/batch-admission-lib.sh` | **Stays in core** | Used by `orchestrate-cycle-postflight.sh`, `orchestrate-cycle-plan.sh`, `task-landing-verify.sh`, `milestone-review-handoff.sh` — `/slice` is a *consumer*, not the owner. Extension-to-core reference, the allowed direction. |
| `scripts/lib/milestone-maturity-lib.sh` | **Stays in core** | Same reasoning — used by `roadmap-integration.sh`, `milestone-review-handoff.sh`; `/slice` consumes it. |
| `scripts/lib/git-corpus-enum-lib.sh` | **Stays in core** | Unrelated despite the name — used by `check-record-versioning.sh`, `check-task-references.sh`, `report-suite-coverage.sh`; a general git-corpus enumeration helper, not slice/please/tag-specific. |
| `context/patterns/ref-plumbing-landing.md` | **Stays in core** | Documents the general `commit-tree`+`update-ref` idiom used by `task-landing-verify.sh`/`update-task-status.sh`; names `slice-series.sh` only as "the worked implementation," not as the pattern's owner. |
| `context/standards/push-consent-relay.md` | **Stays in core** | Describes how *any* dispatched agent (not specifically `/please`) must behave when it needs a push and can't ask the user directly; referenced by `return-metadata-file.md`'s `user_decision` contract and `user-decision-contract.md`, both core-universal. It names `/please` as the resolution path but documents agent-side behavior that is needed whether or not the extension is loaded. |
| `context/standards/git-safety.md`, `git-integration.md`, `git-workflow-narrative.md`, `git-staging-scope.md`, `absent-specs-git-history.md` | **All stay in core** | Each is a broadly-referenced core doc (git-staging-scope.md alone has ~40 referring files); none is slice/please/tag-specific despite living beside git-domain content. |
| `rules/git-workflow.md` | **Stays in core, unmodified in substance** | See Decisions — the prohibition text does not need a split. |
| `rules/pr-prohibition.md` | **Stays in core, unmodified in substance** | Same. |

**The `/merge` correction.** `commands/merge.md` does not exist anywhere under
`agent-system/extensions/core` (confirmed by `find`). `specs/archive/state.json` shows task 704
(`remove_merge_command`) as `completed`, and `hooks/please-grant.sh` has zero occurrences of
"merge" in its grammar. The dispatch's "EXPLICITLY OUT OF MEMBERSHIP" section describes a state
that predates this completion; there is nothing left to exclude by the time this record acts.

**Dependency/territory status** (all re-verified live against `specs/state.json` and
`specs/archive/state.json`, not carried from the task description):

| Record | Number | Status |
|---|---|---|
| `slice_plan_flag_durable_division` | 723 | completed |
| `slice_greenness_check_repo_agnostic` | 724 | completed |
| `slice_reviewer_selection` | 725 | completed |
| `granted_push_sets_upstream_tracking` | 732 | completed |
| `slice_submission_ergonomics_and_branch_readiness` | 733 | completed |
| `please_confirm_remote_ref_probe` | 707 | completed |
| `tag_version_gate_unpassable_for_private_manifest` | 456 | completed |
| `audit_and_consolidate_git_management_surfaces` | 717 | **not_started** (open; cite only, no dependency edge, per the dispatch's own instruction — its report has not landed) |

732 and 733 are not named in the dispatch's prose (which predates their addition) but are present
in the live `dependencies` array; both are completed, so the ordering constraint is satisfied
regardless.

**Manifest/deploy-wiring template.** Read from the `approvals` extension (a small, settled
sibling) rather than from core's own `merge-sources/` directory, which is a base-layer-specific
convention:
- `manifest.json` top level: `name`, `version`, `description`, `dependencies: ["core"]`,
  `routing_exempt: true` (no new `task_type`, so this applies to `git` too), `provides.{agents,
  commands, skills, rules, context, scripts, hooks}`, and `merge_targets.claudemd.source:
  "EXTENSION.md"` / `merge_targets.index.source: "index-entries.json"`.
- Per-extension CLAUDE.md contribution is an `EXTENSION.md` file at the extension root with a
  `## {Name} Extension` H2 — the pattern `sapience`, `email`, and `approvals` all use. Core's
  `merge-sources/claudemd.md` and `literature`'s `merge-sources/claudemd.md` are the two
  exceptions in the current tree, not the template to copy.
- Hook registration for a non-core extension lives in its own `settings-fragment.json` (the
  pattern the Sapience Extension section of CLAUDE.md names: "7 permission grants ... and 5
  hooks"), merged additively only while loaded — not in core's `merge-sources/settings-hooks.json`.

### External Resources

Not applicable — this is an internal repository-boundary question; no external documentation was
consulted.

## Recommendations

1. **Per-surface membership**: move exactly the 11 files/dirs verdicted "Moves" above
   (`commands/{slice,please,tag}.md`, `scripts/slice-series.sh`, `scripts/slice-greenness.sh`,
   `scripts/tests/{test-slice-series,test-slice-greenness}.sh`,
   `context/contracts/slice-greenness-check.md`, `hooks/please-grant.sh`,
   `scripts/git-push-granted.sh`, `skills/skill-tag`) into
   `agent-system/extensions/git/`, mirroring each file's relative sub-path (e.g.
   `commands/slice.md` -> `agent-system/extensions/git/commands/slice.md`). Leave everything
   verdicted "Stays" untouched in core, including `hooks/guard-git-push.sh`,
   `hooks/guard-destructive-git.sh`, and `scripts/lib/push-grant-lib.sh` — the plan should treat
   this as the single most important correction to the dispatch's own candidate list.
2. **Reference-direction mechanism** (requirement 2): state in the plan, verbatim, that (a) every
   reference from a core file to a moved file is already either absent (the clean cases) or an
   existence-guarded, deployed-path reference that degrades to the safe default when absent
   (`guard-destructive-git.sh`'s existing `[ -r ... ]` pattern around `push-grant-lib.sh`'s
   grant-consumption — and note `push-grant-lib.sh` itself is *not* moving, so this guard's target
   stays satisfied unconditionally); and (b) every reference from a moved file to a core file
   (`slice.md` -> `batch-admission-lib.sh`/`milestone-maturity-lib.sh`; `please-grant.sh`/
   `git-push-granted.sh`/`skill-tag` -> `push-grant-lib.sh`) is the allowed extension-to-core
   direction, resolved at the flat deployed path, not the source-store path.
3. **CLAUDE.md sections** (requirement 3): extract the `/slice`, `/please`, `/tag` rows from
   core's `merge-sources/claudemd.md` Command Reference table, the `skill-tag` row from the
   Skill-to-Agent Mapping table, and the "(`skill-tag`)" parenthetical in the "User-Only Skills"
   bullet, into the new extension's own `EXTENSION.md` (`## Git Extension` with its own
   `### Commands` table, following the `sapience`/`email` shape). Leave "Git Commit Conventions"
   and the "Branch" section of `rules/git-workflow.md`'s narrative untouched in core — both are
   about the universal `task {N}: {action}` convention, not the three moving commands.
4. **Rule disposition** (requirement 4): do **not** split `rules/pr-prohibition.md` or
   `rules/git-workflow.md`. Both already state the prohibition in extension-independent terms
   ("Agents MUST NOT push... ALL agents"); the `/please` exception they each mention is correctly
   described as conditional ("Scoped exception: user-invoked `/please ...`"), and that exception
   genuinely becomes unavailable when the git extension is unloaded — which is the *safe*
   direction, not the named failure mode, precisely because the enforcing hooks
   (`guard-git-push.sh`, `guard-destructive-git.sh`) and their load-bearing lib
   (`push-grant-lib.sh`) are staying in core per Recommendation 1. Optionally add one sentence to
   each rule noting that `/please`'s exception requires the `git` extension to be loaded; this is
   a documentation nicety, not a structural change.
5. **Deploy/verification wiring** (requirement 5): create `agent-system/extensions/git/` with
   `manifest.json` (template: `approvals/manifest.json`), `EXTENSION.md`, `index-entries.json`
   (carrying only the `slice-greenness-check.md` entry among the files checked in this pass — see
   Findings), and `settings-fragment.json` carrying exactly the one isolated `UserPromptSubmit`
   block for `please-grant.sh` extracted from core's `merge-sources/settings-hooks.json` (the
   `guard-git-push.sh` `PreToolUse` block stays in core's file, since the hook stays in core).
   Remove the moved files' entries from core's `manifest.json` `provides.{commands,scripts,hooks}`
   lists and from core's `index-entries.json`. `verify-deploy.sh` was checked and contains no
   hardcoded path assumption about any of these files (no gate greps for `slice`/`please`/
   `push-grant`/`skill-tag`), so no gate-side fix is anticipated — re-run it after the move to
   confirm.
6. **Unload-test consequence to name explicitly** (requirement 6, honesty addendum): unloading
   `git` removes not only `/please`'s push exception and `/tag`'s release path, but also the
   `/please`-mediated exemption for `guard-destructive-git.sh`'s narrower destructive-action
   classes (a foreign `stash pop`/`apply`, or an operator-requested `reset --hard`/`clean -fd`
   override) — because `please-grant.sh`, the sole mint path for *every* grant type, moves with
   `/please`. This is the correct trade (default-deny gets strictly more conservative, never less,
   on unload) but the plan should say so explicitly rather than leaving it implicit, since the
   dispatch's own acceptance criterion only names commit-lifecycle continuity.

## Decisions

- `hooks/guard-git-push.sh`, `hooks/guard-destructive-git.sh`, and `scripts/lib/push-grant-lib.sh`
  are decided to stay in core, overriding the dispatch's candidate list for two of the three. This
  is the single highest-leverage finding of this research pass: moving any of the three would
  introduce the exact "push prohibition silently stops applying when an extension is unloaded"
  defect the dispatch asks the design to prevent, via `guard-git-push.sh`'s own fail-open-on-
  missing-lib structure.
- `scripts/slice-greenness.sh`, `scripts/tests/test-slice-greenness.sh`, and
  `context/contracts/slice-greenness-check.md` are decided to move, as undiscovered-but-necessary
  additions to the `/slice` membership the dispatch's candidate list omitted.
- `commands/merge.md`'s exclusion is decided moot: task 704 already deleted it; no action item for
  this record.
- The ordering dependency on tasks 723/724/725 (plus the live-added 732/733) is decided satisfied:
  all five are `completed`. No further wait is needed before planning.
- The CLAUDE.md contribution mechanism for the new extension is decided to be `EXTENSION.md` +
  `manifest.json`'s `merge_targets.claudemd`, not core's `merge-sources/claudemd.md` convention.

## Risks & Mitigations

- **Risk**: a future edit to `guard-git-push.sh` or `guard-destructive-git.sh` re-introduces a
  dependency on a file that later gets moved to the `git` extension, silently recreating the
  fail-open hazard found in this pass. **Mitigation**: the plan should add one test assertion (or
  a comment at the top of each hook) stating the files it's allowed to assume are always present
  (i.e., core-provided), analogous to `milestone-review-handoff.sh`'s existing self-asserting
  header comment ("THIS SCRIPT NEVER CALLS: git push...").
- **Risk**: splitting `settings-hooks.json`'s `UserPromptSubmit` block incorrectly (e.g. taking
  the wrong array entry, or leaving `please-grant.sh`'s registration duplicated in both core and
  the extension) would double-mint or silently drop the hook. **Mitigation**: the two
  `UserPromptSubmit` blocks are already structurally separate in the current file (verified by
  direct read); the plan should move the second block (`{"matcher":"*","hooks":[please-grant.sh]}`)
  verbatim and leave the first (`wezterm-*`) block untouched, then confirm via
  `deploy-headless.sh`'s own propagation test (`test-deploy-propagation.sh` already checks
  `please-grant.sh`'s registration path).
- **Risk**: `audit_and_consolidate_git_management_surfaces` (717, still open) later proposes
  collapsing some of the five core-staying scripts (`git-commit-scoped.sh`,
  `git-commit-phase.sh`, `git-snapshot.sh`, `commit-source-store-path.sh`,
  `task-landing-verify.sh`) in a way that interacts with this extraction's manifest changes.
  **Mitigation**: none needed now — the dispatch deliberately keeps these records unordered
  relative to each other; this report cites 717 without an edge, as instructed.

## Context Extension Recommendations

- **Topic**: there is no existing context doc describing the "default-deny enforcement stays in
  core; exception-granting UI moves to an extension" pattern as a reusable design principle for
  future extension-boundary decisions.
- **Gap**: a future task considering whether to extract some other core enforcement surface (not
  git-specific) has no written guidance distinguishing "the hook that blocks X" from "the UI that
  grants an exception to the block on X," and would need to re-derive the fail-open-lib-dependency
  check from scratch.
- **Recommendation**: after this extraction lands, consider adding a short standard (e.g.
  `context/standards/enforcement-vs-exception-extraction.md`) generalizing the
  `guard-git-push.sh`/`please-grant.sh` split found here, for reuse by any future
  extension-boundary research. Not created in this pass — it would itself need re-grounding in the
  concrete git-extension outcome once implemented, which hasn't happened yet.

## Appendix

**Search queries / commands used**: `find` for `merge.md` and slice/please/tag-named files;
`grep -rl` call-graph walks for every candidate and strong-stay file (`slice-series.sh`,
`slice-greenness.sh`, `batch-admission-lib.sh`, `milestone-maturity-lib.sh`, `git-corpus-enum-lib.sh`,
`commit-source-store-path.sh`, `task-landing-verify.sh`, `git-commit-scoped.sh`,
`git-commit-phase.sh`, `git-snapshot.sh`, `guard-destructive-git.sh`, `git-push-granted.sh`,
`push-grant-lib.sh`, `please-grant.sh`, `guard-git-push.sh`, `ref-plumbing-landing.md`,
`slice-greenness-check.md`, `push-consent-relay.md`, `git-safety.md`, `git-integration.md`,
`git-workflow-narrative.md`, `git-staging-scope.md`); direct reads of `hooks/guard-git-push.sh`,
`hooks/guard-destructive-git.sh` (the fail-open/guarded-source lines), `commands/{slice,please,
tag}.md`, `skills/skill-tag/SKILL.md`, `rules/{git-workflow,pr-prohibition}.md`,
`merge-sources/{claudemd,settings-hooks}.json`; `python3 -c` state.json/archive/state.json queries
for task 704, 717, 723-725, 732-733, 707, 456, and task 727's own live `dependencies` array;
`approvals/manifest.json`, `approvals/index-entries.json`, `nix/EXTENSION.md`,
`sapience/EXTENSION.md`, `email/EXTENSION.md` as the sibling-extension template.

**References**: `specs/decisions/slice-command-one-path-to-review.md` (the ruling that removed
`/merge`); `specs/727_git_extension_extraction/.dispatch/1.md` (this dispatch);
`.claude-extensions.json` (`.extensions.core.source_dir` resolution).
