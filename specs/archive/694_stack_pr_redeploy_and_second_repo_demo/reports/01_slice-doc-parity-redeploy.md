# Research Report: Task #694

**Task**: 694 - stack_pr_redeploy_and_second_repo_demo
**Started**: 2026-11-28T08:38:00Z
**Completed**: 2026-11-28T09:05:00Z
**Effort**: medium
**Dependencies**: 691, 695, 699, 700, 702, 703, 704 (all completed; see Context & Scope)
**Sources/Inputs**: Codebase (source store + three consumer-repo deploy trees), state.json,
  `specs/decisions/slice-command-one-path-to-review.md`, the six predecessor task records
**Artifacts**: specs/694_stack_pr_redeploy_and_second_repo_demo/reports/01_slice-doc-parity-redeploy.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The dispatch's own foreground-step precondition is satisfied: all six predecessor records
  (`slice_command_build` 699, `bind_push_grant_to_pushed_ref` 700,
  `slice_bar_measurement_and_declaration` 701, `narrow_handoff_to_print_slice` 702,
  `delete_review_stack_inference_route` 703, `remove_merge_command` 704) are `completed`, and
  694 is already re-edged onto all six plus 691/695 (not onto 692/693, which no longer exist as
  such — see Context & Scope). Planning and implementation may proceed.
- **Doc-parity gap, Element 1**: README.md's and claudemd.md's one-line `/slice` table rows are
  consistent with each other and with the command's own `(user-only)` framing, but
  `claudemd.md` and `docs/guides/user-guide.md` show the usage column as bare `/slice`, while
  `commands/slice.md`'s own argument-hint is `[free-text description of what to slice]` and
  README.md already shows `/slice [description]`. More importantly, **`docs/guides/user-guide.md`
  has no dedicated `/slice` section at all** — it is absent from both the Table of Contents and
  the body, unlike every other command of comparable complexity (`/please`, `/orchestrate`,
  `/task`). This is the gap "a rename could not fill" that Element 1 names.
- **Residual staleness outside Element 1's explicit scope**: README.md's architecture-tree
  diagram (not the command table) still lists `merge.md` among `commands/` and states "15 slash
  command definitions" / "All 20 commands" headers that were already wrong before this record
  (actual count: 17 command files). Flagged under Risks / Context Extension Recommendations,
  not folded into the required Element 1 fix, since it is not itself an assertion about `/slice`.
- **Element 2 facts**: `generate-context-line-counts.sh --check`, run now from the deployed
  `.claude/scripts/` tree, is already clean (610/610 exact) — none of the three doc surfaces this
  record edits is itself an `index-entries.json`-tracked context file, so the redeploy +
  reconciliation step is a verification gate on this record's own edits, not a count the edits
  are expected to change.
- **Element 3 facts, read live from the hooks** (per the dispatch's explicit instruction not to
  copy the ruling's "Grants" section, which predates `bind_push_grant_to_pushed_ref`): at most
  one push grant is ever live (`pg_grant_revoke` fires before every mint); the window is
  unchanged at `PG_EXPIRY_WINDOW=600` seconds; but for `ACTION_CLASS=push_branch` the grant is now
  bound to the **named ref's own resolved commit** (`refs/heads/<REF>`), not to `HEAD` — both
  consequences the ruling's "Grants" section complained of (an unrelated commit killing the
  grant; the grant not pinning what is pushed) are gone for this action class.
- **Second-repository readiness**: the two repositories the ruling itself used as builder
  evidence, `~/Projects/Sapience/sapience-app` and `~/Projects/Sapience/sf1-engine`, already have
  the `core` extension loaded and a deployed `commands/slice.md` — but both are stale relative to
  the current source store (`diff` shows their deployed `slice.md` differs from the source
  store's, and both still carry a deployed `commands/merge.md`, which the source store no longer
  has). This mechanically confirms the dispatch's "the second repository needs the redeployed
  tree" framing: whichever repository the operator picks must be redeployed from the current
  source-store commit before the demo, not merely assumed current because `core` was loaded at
  some earlier point.

## Context & Scope

This is a **research-phase** dispatch. Per the dispatch's own `=== ORDER ===` section, this
record may not be planned or implemented before its six named predecessors exist and are
finished; this section verifies that gate and otherwise scopes what the plan phase needs.

**Foreground-step verification** (`specs/archive/698_slice_build_task_set/records/01_creation-runbook.md`):

| Slug | Project # | Status |
|---|---|---|
| `slice_command_build` | 699 | completed |
| `bind_push_grant_to_pushed_ref` | 700 | completed (archived; not in `active_projects`) |
| `slice_bar_measurement_and_declaration` | 701 | completed (archived; not in `active_projects`) |
| `narrow_handoff_to_print_slice` | 702 | completed |
| `delete_review_stack_inference_route` | 703 | completed |
| `remove_merge_command` | 704 | completed |

694's own `dependencies` in `specs/state.json` are `[691, 695, 699, 700, 702, 703, 704]` — the
re-edging the runbook's section 6 performed (691 and 695 completed already; the old 692/693
edges are gone, replaced by the six new numbers minus 701, which is accuracy-only and not a hard
precondition for this record). **Conclusion: the dispatch precondition is met. This record may
proceed.**

**Scope boundary respected in this research**: Element 1 is bounded to the command *row and
usage* in README.md, the command *table* in `merge-sources/claudemd.md`, and
`docs/guides/user-guide.md` — "do not re-author [the command's contract] here and do not widen
into `commands/slice.md`" is explicit in the dispatch. This research therefore treats
`commands/slice.md` (734 lines read in full) as the fixed ground truth the three surfaces are
checked against, never as something to edit.

**Source-store resolution** (per `rules/source-store-deploy-boundary.md`): `core`'s
`source_dir` is `agent-system/extensions/core`, confirmed via
`.claude-extensions.json`'s `.extensions.core.source_dir`. All three doc surfaces and
`index-entries.json` live there, matching `file_scope`.

## Findings

### Codebase Patterns

**`commands/slice.md` as built** (the ground truth for Element 1):
- Frontmatter `description`: "Propose, build, and track a stack of reviewable slices cut from
  the current work ref against a chosen target (user-only)"; `argument-hint`:
  `[free-text description of what to slice]`.
- `## Usage`: `/slice [free-text description of what to slice]` — a description is optional and
  never required.
- STEP 2 (Prompt 1, the target) and STEP 4 (Prompt 2, the proposal) are "the two prompts" the
  dispatch names.
- STEP 6 is "the continue step (a later `/slice` while a series is in flight)" — the mechanism
  for "continue on a later invocation".
- "## One invocation, one target" is a named section stating a series never spans two targets.
- `## Agent Restrictions`: user-invoked only, appears in no skill-to-agent mapping.

**The three doc surfaces, as found**:

| Surface | Usage shown | Description shown | Dedicated section? |
|---|---|---|---|
| `README.md` (line 43) | `/slice [description]` | "...cut from the current work ref (user-only)" | No (table row only; README has no per-command prose anywhere) |
| `merge-sources/claudemd.md` (line 116) | `/slice` (no arg shown) | same text as README, "(user-only)" | No (table row only; claudemd.md is a terse reference, matching README's style) |
| `docs/guides/user-guide.md` (line 761, Quick Reference table) | `/slice` (no arg shown) | same text, "(user-only)" | **No** — absent from the TOC (`## Table of Contents`, items 1-8, "Automation Commands" lists only `/orchestrate`, `/spawn`, `/please`) and absent from the body between `### /spawn Command` (551) and `### /please Command` (574). Every other command of comparable shape (`/please`, itself user-only and grant-based) has its own `### ... Command` section with a behavior paragraph and a usage block |

None of the three mentions "optional description", "one invocation, one target", "the two
prompts", or "continue on a later invocation" as narrative facts — only the one-line table row.
README.md's and claudemd.md's terseness is consistent with how every *other* command is treated
in those two files (no per-command prose exists for any command in either file), so the
"checks that the three say the same thing" bar for those two is met by: (a) matching usage
columns (adding `[description]` to claudemd.md's and user-guide.md's Quick Reference row to
match README's), and (b) leaving their one-line descriptions as already-accurate. The five
narrative facts (user-invoked only; optional description; one invocation/one target; the two
prompts; continue-later) belong in `docs/guides/user-guide.md`'s body, which is the only one of
the three surfaces that carries per-command prose at all — and that is exactly the section this
record's Element 1 and Element 3 both need to add (Element 3's runbook is explicitly sited there
"since this record already edits it for Element 1").

**`/please` section (user-guide.md:574-596)** is the closest existing template for a `/slice`
section: a usage block, a "**Behavior**" paragraph, and an "**Example**". `/slice` is more
complex (two prompts, a continue branch, an open step) and will need more than this template's
shape, but it establishes the file's existing per-command prose convention and placement
(`## Automation Commands`, after `/orchestrate` and `/spawn`, which is also where `/please`
currently sits — `/slice` is a natural neighbor given it also lives downstream of a `/please`
push grant).

**Residual stale reference outside Element 1's scope**: `README.md`'s architecture tree
(`### Architecture` section, "commands/" subtree) still lists `merge.md` among the 15 files it
names, and the surrounding prose says "15 slash command definitions" while a separate header
elsewhere says "All 20 commands". `ls agent-system/extensions/core/commands/*.md` finds **17**
command files today (18 minus `commands/README.md`) and confirms `merge.md` does not exist. A
repo-wide `grep -rlE '(^|[^a-zA-Z/.-])/merge\b'` over the core extension finds only
negative-assertion test fixtures and an unrelated `merge-sources/` directory name — **no other
positive documentation of a live `/merge` command remains**. This tree/count staleness is not
an assertion about `/slice` and is not something a rename of `/merge` references into `/slice`
would have touched (it is a stale file listing, not a `/merge`-mention rewrite); it predates and
is independent of this record's narrow mandate. Recorded as a Risk/Context-Extension item, not
folded into the required fix, per the dispatch's explicit "do not widen" instruction.

**`index-entries.json` / line-count reconciliation (Element 2)**: `index-entries.json` entries
resolve their source file as `agent-system/extensions/<ext>/context/<entry.path>` — i.e. only
files *under* `context/` are tracked. None of README.md, `merge-sources/claudemd.md`, or
`docs/guides/user-guide.md` lives under `context/`, so editing them for Element 1 does not touch
any `line_count`-tracked entry. Running `bash .claude/scripts/generate-context-line-counts.sh
--check` now (from the deployed `.claude/scripts/` tree, as the script itself requires —
attempting it from the source store fails with a clear, self-diagnosing error naming the
bounded-wait redeploy command) reports **610 entries, 610 exact, 0 mismatch, 0 null, 0 missing
source — CHECK PASSED**. This is the expected pre-edit baseline; Element 2's redeploy +
reconciliation is a verification gate confirming the edit didn't regress anything elsewhere, not
a count expected to move because of this record's own edits.

**Grants, read live (Element 3)**, per the dispatch's explicit instruction to read the binding
and the expiry from the hooks rather than carry the ruling's "Grants" section:
- `scripts/lib/push-grant-lib.sh:104`: `PG_EXPIRY_WINDOW="${PG_EXPIRY_WINDOW:-600}"` — the
  window is unchanged at 600 seconds (matching the ruling's figure, which this part of "Grants"
  got right and `bind_push_grant_to_pushed_ref` did not need to touch).
- `scripts/lib/push-grant-lib.sh:33-34` (header comment) and the `pg_grant_mint` /
  `pg_grant_find_match` binding sites: "HEAD_SHA holds the named ref's own commit (resolved via
  `refs/heads/<REF>`) for `ACTION_CLASS push_branch`, and HEAD's commit for every other action
  class". `pg_grant_find_match` (line ~460): `head_sha="$(git rev-parse --verify --quiet
  "refs/heads/${ref}")"` for `push_branch`, vs. `git rev-parse HEAD` otherwise.
- `hooks/please-grant.sh:234-235`: "At most one grant is ever live." /
  `pg_grant_revoke || true` runs before every mint (confirmed again in
  `push-grant-lib.sh:649-655`'s own comment: "used by the wrapper's `--revoke` and by the mint
  hook before minting a new one, so at most one grant is ever live").
- **Net effect for the runbook**: for the `/please push <remote> slice/<series>/<id>` grant a
  built slice needs, the grant is bound to that slice ref's own resolved commit, not to `HEAD`
  — so an unrelated commit by another session during the 600-second window no longer kills it,
  and the grant does pin what gets pushed. The ruling's "Grants" section's two named
  consequences of the `HEAD` binding are both resolved for this action class. The cost structure
  the ruling stated ("N slices cost N typed pushes, one at a time, since only one grant is ever
  live") is otherwise unchanged — still true today.

### External Resources

Not applicable — this is a pure in-repo/consumer-repo verification task; no external
documentation was consulted beyond the decision record itself.

### Second-repository readiness (informs Element 3's runbook and the overall ACCEPTANCE bar)

The two repositories the ruling used as builder evidence (E2, E3) are present on this machine:
`~/Projects/Sapience/sapience-app` (`core`, `formal`, `literature`, `python`, `sapience`,
`slidev`, `typst` loaded) and `~/Projects/Sapience/sf1-engine` (`core`, `founder`, `present`,
`python`, `sapience`, `slidev`, `typescript` loaded). Both already have a deployed
`.claude/commands/slice.md` (from an earlier `slice_command_build`-era deploy) and both still
carry a deployed `.claude/commands/merge.md` — confirming staleness relative to the current
source store, where `commands/merge.md` no longer exists and `commands/slice.md` has since
changed (`diff` reports both deployed copies differ from the source-store file). Their recorded
`source_git_head` values (`2106f868…`, `d59d528…`) predate this repository's current HEAD
(`6a3cd4f8…`). This mechanically substantiates the ACCEPTANCE line "the second repository needs
the redeployed tree": whichever of these (or another) repository the operator uses, a redeploy
there (via that repository's own `deploy-headless.sh`, same bounded-wait idiom) is a precondition
for the demo, separate from and in addition to this record's own redeploy of the source-store
repository itself.

## Decisions

- **Treat `commands/slice.md` as fixed ground truth for Element 1**; no edit to it is in scope,
  per the dispatch's explicit "do not re-author it here and do not widen into
  `commands/slice.md`".
- **The five narrative facts Element 1 names belong in a new `### /slice Command` section of
  `docs/guides/user-guide.md`**, not as expanded prose in README.md or claudemd.md, because
  those two files carry no per-command prose for any command and adding it only for `/slice`
  would itself be an inconsistency the two files don't otherwise have. Their fix is the narrower
  one: align the usage column (add `[description]`) and leave the already-accurate one-line
  description as is.
- **Element 3's runbook is sited inside/adjacent to that same new `docs/guides/user-guide.md`
  section**, consistent with the dispatch's own instruction ("since this record already edits it
  for Element 1") and with the file's existing TOC/body structure (`## Automation Commands`,
  alongside `/please`).
- **The README.md architecture-tree `merge.md` reference and the stale "15"/"20" command counts
  are out of this record's required scope** (they are not assertions about `/slice`, and fixing
  them is not "filling what a rename could not fill" about `/slice` specifically); surfaced as a
  Risk/Context-Extension item for the planner to accept or explicitly fold in, not silently
  carried into Element 1's acceptance text.
- **Grant count and window for the runbook are the live-hooks figures above** (one grant live at
  a time; 600-second window; `push_branch` bound to the named ref's own commit), not the
  ruling's "Grants" section, per the dispatch's explicit instruction.

## Recommendations

- **Element 1**: (a) add `[description]` to the usage column of `/slice`'s row in
  `merge-sources/claudemd.md` and in `docs/guides/user-guide.md`'s Quick Reference table, to match
  README.md's existing `/slice [description]` and `commands/slice.md`'s own argument-hint; (b)
  add a new `### /slice Command` section to `docs/guides/user-guide.md` (TOC entry under
  "Automation Commands", body section placed by the planner relative to `/orchestrate`/`/spawn`/
  `/please`) covering: user-invoked only; the description argument is optional; one invocation
  covers exactly one target (a second target is a second `/slice` invocation); the two prompts
  (target selection with measured differences, then the proposal table with its four/six fixed
  lines and `approve`/`revise`/`cancel`); and that a later `/slice` invocation with an in-flight
  series resumes via its own `continue` offer (STEP 6) rather than starting a new proposal.
- **Element 2**: redeploy via `timeout 540 bash .claude/scripts/deploy-headless.sh` with the Bash
  tool's own `timeout` parameter raised to `600000`, per
  `context/patterns/external-process-wait.md` Rule 1 exactly as the dispatch specifies; check the
  `RESULT=` marker / exit status (0 = `landed_verify_clean`); then run `bash
  .claude/scripts/generate-context-line-counts.sh --check` and confirm it stays clean (610/610
  today) or, on a mismatch found for unrelated reasons, resolve it before closing the record
  rather than treating a mismatch as this record's own fault by default.
- **Element 3**: write the operator runbook into the same new `docs/guides/user-guide.md`
  section (or an immediately adjacent subsection of it), stating verbatim, typed-by-the-operator
  sequence: `/slice` -> answer prompt 1 (target) -> answer prompt 2 (approve the proposal) ->
  for each built slice, the one printed `/please push <remote> slice/<series>/<id>` line, typed
  one at a time (only one grant is ever live) -> `/slice` again to open each pushed slice as a
  pull request -> what a later `/slice` does once a parent slice merges (STEP 6's rebuild-due and
  merged-marking handling). State the grant count ("one grant is ever live at a time; N slices
  cost N typed pushes, one at a time") and the window ("600 seconds, bound to the pushed ref's
  own commit — not `HEAD` — for a `push_branch` grant") as measured above, never copied from the
  ruling's own "Grants" section. State the visible-stack cost from "The mechanism" verbatim in
  substance: opening a dependent slice early, against its unmerged parent's branch, costs one
  further typed `--force-with-lease` push per pushed dependent per parent merge. Do not declare
  a `review_base` anywhere in the runbook (the ruling retired that key; the target is chosen at
  the prompt). Site the runbook only in `docs/guides/user-guide.md` — never under `specs/`, which
  is lost to archival (the dispatch's own instruction).
- **Before closing the record**, redeploy whichever second repository the operator will use
  (both `sapience-app` and `sf1-engine` are currently stale relative to this repository's current
  source store, per Findings) — this is the operator's own step, but the runbook should name it
  explicitly as a precondition of the demo, not leave it implicit.
- **Advisory, not required**: consider a follow-up (not this record) to fix README.md's
  architecture-tree `merge.md` reference and its stale command-count prose; it is unrelated to
  `/slice` and the dispatch's "do not widen" instruction counsels leaving it alone here.

## Risks & Mitigations

- **Scope creep risk**: README.md's architecture tree invites a "while we're in this file" fix
  of its stale `merge.md`/count issues. Mitigation: the dispatch is explicit that Element 1 is
  bounded to "the command row and usage" — leave the tree diagram alone unless the operator
  asks for it, and record it as a separate finding instead.
- **`deploy-headless.sh` can report a transient `landed_verify_red`** under concurrent load
  unrelated to this record's own edits (observed previously and self-flagged by the harness as
  "possibly load-correlated"). Mitigation: on a red verify, check the failing gate's own
  load/contention annotation before treating it as a regression these three doc edits caused.
- **The acceptance bar cannot be met by this dispatch's own implementing agent**: it is
  explicitly operator-only (push and PR-open are both barred to agents). Mitigation: the
  implementing agent's job is Elements 1-3 plus naming the exact lines to type; the record stays
  open, by design, until the operator runs them in a second repository.
  **No scratch repository, simulated push, or simulated merge may substitute** for the second
  repository, per the dispatch's ACCEPTANCE section — the memory note about force-loading an
  extension into a scratch repo for acceptance checks (recorded for an unrelated task) does not
  apply here and must not be used as a shortcut.
  **No number from either repository's measured bar may enter any deliverable** — the bar
  shipped is the fixed default (1,500 lines / 30 files); nothing is measured per repository
  under the current build (`slice_bar_measurement_and_declaration` was withdrawn; see "The size
  bar" / Portability in the ruling).
- **A `review_base` could be accidentally reintroduced** by an author drafting the runbook from
  memory of earlier builder designs. Mitigation: explicitly called out above and in the
  dispatch's own "WHAT MUST NOT BE REINTRODUCED" section — the target is always chosen at the
  prompt.

## Context Extension Recommendations

- **Topic**: README.md's architecture-tree command listing and command-count prose.
- **Gap**: `agent-system/extensions/core/README.md`'s "### Architecture" tree still lists
  `commands/merge.md` (deleted by `remove_merge_command`, 704) and states "15 slash command
  definitions" / "All 20 commands", while the actual count is 17 `.md` command files. This is
  unrelated to `/slice` specifically and therefore out of this record's own scope, but it is a
  real staleness a future reader will hit in the same file this record edits.
- **Recommendation**: a small follow-up task (not this record) to regenerate or hand-correct
  README.md's architecture tree and command-count prose against the live `commands/` directory
  listing.

## Appendix

Search/verification commands used:
```bash
jq -c '.active_projects[] | select(.project_number==694) | {...}' specs/state.json
ls specs/archive/698_slice_build_task_set/records/
jq -r '.extensions.core.source_dir' .claude-extensions.json
grep -n "slice\|merge" README.md merge-sources/claudemd.md docs/guides/user-guide.md
grep -n "^#" docs/guides/user-guide.md
bash .claude/scripts/generate-context-line-counts.sh --check
grep -n "PG_EXPIRY_WINDOW\|HEAD\|rev-parse\|bind" scripts/lib/push-grant-lib.sh hooks/please-grant.sh
diff <(deployed slice.md in sapience-app / sf1-engine) agent-system/extensions/core/commands/slice.md
```

References: `specs/decisions/slice-command-one-path-to-review.md` (full text read: "The command
surface", "The mechanism", "The size bar", "Grants", "Verdict on each open record",
"Successors", "Assertions amended"); `specs/decisions/review-slices-are-declared-tasks.md`
(amendments table embedded in the ruling, not re-read separately);
`specs/archive/698_slice_build_task_set/records/01_creation-runbook.md`.
