# Research Report: Reviewer Selection for /slice

**Task**: 725 - Reviewer selection sourced from the forge, recorded in the series document
**Started**: 2026-11-29
**Completed**: 2026-11-29
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**: - Codebase exploration only (agent-system/extensions/core/**)
**Artifacts**: - specs/725_slice_reviewer_selection/reports/01_slice-reviewer-selection.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The edit target is `agent-system/extensions/core/commands/slice.md` (the command itself) plus
  `agent-system/extensions/core/scripts/slice-series.sh` (series-document schema and the `build`
  write path), both under the source store resolved from
  `.extensions.core.source_dir` in `.claude-extensions.json`.
- `slice.md` already names the exact insertion point for this feature, verbatim: STEP 6's
  per-slice body gate carries an "**Extension point**" sentence stating a future reviewer
  question belongs "after this body gate's own approval and before STEP 7's forge call."
- A shared option renderer already exists and is the one this task must adopt:
  `scripts/lib/option-render.jq` (executable definition) plus
  `context/standards/interactive-selection.md`'s "## Option Rendering Helper" section (the
  textual convention a markdown-authored call site like `slice.md` follows by citation, since
  markdown has no execution engine to `import` the jq module into). `slice.md` currently has at
  least six distinct `AskUserQuestion` surfaces (STEP 2 target choice, STEP 2's ambiguous-remote
  choice, STEP 4 proposal approval, STEP 6 select-to-open, STEP 6 body-gate approve/revise/skip,
  STEP 6 revise-replace approve/cancel, STEP 6 retarget yes/no) — a new reviewer question is a
  seventh/seventh-plus, not a sixth; the dispatch's count is approximate framing, not a figure to
  carry forward verbatim into the plan.
- Recommended storage: a new optional `reviewer` string field on each `slices[]` entry in the
  series-document schema, set exactly the way `request_url`/`state` are already set in STEP 7's
  open-success path — on success only, left unset (document untouched) on any failure, matching
  the existing failure-handling idiom byte-for-byte.
- A real technical risk the plan must resolve: the "recent commit authors on the target branch"
  candidate source needs **forge logins** (what `--add-reviewer`/`--reviewer` take), not the
  names/emails `git log` returns. The forge's own commits REST endpoint
  (`gh api repos/<owner>/<repo>/commits?sha=<branch> --jq '.[].author.login'`) already resolves
  emails to logins when GitHub can match them and should be the source for this bucket instead
  of raw `git log` — this was not independently verified against a live repository in this pass
  (see Risks below).

## Context & Scope

Researched: how `/slice` currently opens pull requests (STEP 7), where a reviewer-selection
question fits into its existing step sequence, what the series-document schema already records
per slice, what shared option-rendering convention already exists in this codebase for
`AskUserQuestion` call sites, and how forge-platform detection and identity resolution are
already done elsewhere in this command, so a new reviewer feature can reuse rather than
duplicate all of the above.

Out of scope for this pass: writing any code or markdown changes (this is the research phase
only), and independently reproducing the dispatch's stated sf1-engine observations (the
collaborators/orgs/members endpoints returning thin results) against a live repository — those
are accepted as the dispatch's own recorded starting position, not re-verified here.

## Findings

### Codebase Patterns

**The command file and its step structure** (`agent-system/extensions/core/commands/slice.md`,
704 lines):

- STEP 7 (`### STEP 7: The open and retarget step — the only place a forge call appears`,
  line 607) is explicitly documented as the **only** place in the whole command, script, or
  record that calls a forge CLI. It has two actions, **Open** and **Retarget**, each already
  structured as: attempt the forge call -> on success, extract/record a fact in the series
  document and advance `state` -> on failure, print the CLI's error verbatim and **leave the
  series document untouched for that slice**. A reviewer-attach call is a natural third action
  (or a sub-step of Open) following this exact same success/failure shape.
- Platform detection is already defined once, in STEP 2 (line ~151): remote URL host
  (`github.com`/`github:` -> GitHub, `gitlab.com`/`gitlab:` -> GitLab), falling back to whichever
  of `gh auth status` / `glab auth status` succeeds, stopping to report if neither resolves.
  STEP 7 point 1 explicitly reuses this ("Detect the platform as in STEP 2's candidate list
  above") rather than redefining it — a reviewer-attach call should do the same.
- The **Extension point** sentence is literal and load-bearing (line ~562, inside STEP 6's
  per-slice body gate): "a future per-slice reviewer-offering question is inserted here, after
  this body gate's own approval and before STEP 7's forge call — this command names the
  insertion point rather than building that question itself." This means: ask the reviewer
  question in STEP 6, after "approve" on the body gate (and after the revise-replace's own
  approve-or-cancel, which funnels back into the same approval), then carry the chosen reviewer
  (or "none") into STEP 7's Open action so it can attach the reviewer immediately after the
  `gh pr create`/`glab mr create` call succeeds.
- `--author @me` (STEP 2, line 178) is the only existing precedent for identity-scoped querying;
  there is no existing pattern in this file for resolving the *invoking user's own forge login*
  as a literal string (needed here to exclude them from the candidate union). `gh api user --jq
  .login` is the standard GitHub CLI way to get this; a GitLab equivalent would be `glab api user
  --jq .username`. Neither appears anywhere in the current codebase — this is new ground, not a
  reuse of an existing call.
- The `allowed-tools` frontmatter (`Bash(git:*), Bash(gh:*), Bash(glab:*),
  Bash(.claude/scripts/slice-series.sh:*), AskUserQuestion, Read, Write, Glob`) already covers
  every call this feature needs (`gh api ...`, `git log ...`, `gh pr list ...`, `gh pr edit ...
  --add-reviewer`, `glab mr update ... --reviewer`) — no frontmatter change is anticipated.

**The series-document schema and its writer** (`scripts/slice-series.sh`, header comment lines
63-135, build/status logic throughout):

- Six subcommands exactly (`check`, `build`, `status`, `next`, `abandon`, `defer`); the file's
  own header states any other subcommand is a named refusal, and its test suite asserts no
  `git push`/`checkout`/`merge`/`gh`/`glab` string appears anywhere outside the header comment.
  A reviewer feature's forge calls therefore cannot live inside this script — they belong in
  `slice.md` itself (STEP 7), consistent with the script's own "pure git plumbing" design.
- Each `slices[]` entry already carries `request_url` (string, "the pull request URL once
  opened") and `state` (enum including `"open"`), set together in STEP 7's Open-success path. A
  `reviewer` field (string, optional, the attached reviewer's login) is the direct structural
  analog — same slice-scoped object, same "written once, on success, by the one step that calls
  the forge" pattern.
- The `defer`/`open_deferred`/`open_deferred_at` fields (header lines ~56-62, and the dedicated
  `defer` subcommand) demonstrate this schema's existing convention for "an operator-intent axis
  orthogonal to `state`, read/written by exactly one subcommand, never touched by
  `check`/`build`/`status`/`next`/`abandon`." If the plan decides a reviewer choice should be
  revisable independent of the open action (e.g., a later `/slice` invocation changing who is
  requested), this is the schema's own established template for that — though the simpler
  reading of the task description (record the choice "beside `request_url`", set once when the
  PR opens) does not obviously need a dedicated subcommand the way `defer` did.
- `abandon` already refuses (33) and deletes nothing when any slice has a recorded `request_url`
  — a `reviewer` field would ride along inside the same per-slice object and needs no separate
  guard; it is deleted exactly when the whole document is (which `abandon`'s existing guard
  already prevents whenever a request is open).

**The shared option-rendering convention**
(`context/standards/interactive-selection.md`, `scripts/lib/option-render.jq`,
`scripts/lint/lint-option-rendering.sh`):

- `option-render.jq` is the single executable definition of: `label_width` (60, word-boundary
  truncation only, never a bare character slice), `severity_label` (Title Case, `Unknown(token)`
  fallback for anything unrecognized), `item_location`/`group_file_list` (two deliberately
  separate location shapes), and `render_option(item; opts)` (assembles `{label, description}`).
  None of its fields (`severity`, `file_path`, `line`, `phase`, `group_label`) map naturally onto
  a reviewer candidate (a login plus a source tag, not a severity/location-bearing issue) —
  `render_option`'s `roadmap_phase_shape` branch is the closest existing precedent for "a
  non-severity description shape keyed by `item.source`," and a reviewer candidate would
  plausibly need a fourth branch there (e.g. `item.source == "reviewer"` renders `"<source
  label>"` such as `"recent PR author"` / `"collaborator"` / `"recent committer"`) if the
  implementation routes through the jq module at all.
- `slice.md` is markdown-only and has no execution engine to `import` the jq module into (the
  lint's own header explains this: "A markdown-authored call site... follows this section by
  citation instead of restating these values inline"). So the reviewer question's rendering
  should cite `interactive-selection.md`'s "## Option Rendering Helper" section by name (word-
  boundary truncation at 60, Title Case vocabulary where applicable) rather than re-stating the
  width or inventing a new truncation rule inline — exactly the drift `lint-option-rendering.sh`
  exists to catch, and exactly the discipline the dispatch's coordination note is asking for.
- The `## Threshold Guidelines` section's triage-gate model (`N <= 4`: direct; `N > 4`: a
  single-select triage gate offering "Select all N items" / "Narrow by {axis}" / "Choose
  specific items" / "Cancel") is built for an **inclusion-selection** task (which subset of N
  items becomes tasks/gets archived/etc.), not for **picking exactly one named person** from a
  candidate union. Reusing it verbatim would produce a nonsensical "Select all 7 reviewers"
  option. This is a genuine design gap the plan must resolve explicitly — see Risks below — not
  something this report can responsibly decide on the research agent's own authority.

### External Resources

No web research was performed for this pass; this is a purely internal convention-and-schema
question answerable from the codebase. (This agent has web-search capability but did not need
to exercise it — every question in scope was answered by `slice.md`, `slice-series.sh`, and
`interactive-selection.md` directly.)

## Recommendations

1. **Candidate assembly, three sources + exclusion + free entry**, matching the dispatch's own
   prescription:
   - Collaborators/maintainers: `gh api repos/<owner>/<repo>/collaborators --jq '.[].login'`
     (GitHub); only query `orgs/<org>/members` when the repo owner's type is `Organization`
     (`gh api repos/<owner>/<repo> --jq .owner.type`), never unconditionally — querying
     `orgs/.../members` against a personal-account owner 404s.
   - Recent PR authors on the target: `gh pr list --base <target> --state all --json author
     --limit <N> --jq '.[].author.login'` — directly analogous to STEP 2's existing `--author
     @me` call, just without the `--author` filter.
   - Recent commit authors on the target branch: prefer the forge's commits REST endpoint over
     raw `git log`, because the reviewer-attach calls need a **login**, and `git log` yields a
     name/email with no guaranteed login mapping — see Risks below for the open verification
     item here.
   - Union all three, de-duplicate, **exclude the invoking user's own login**
     (`gh api user --jq .login` / GitLab equivalent), and always append free-text entry as the
     final option, per the dispatch's own explicit requirement that none of the three sources is
     guaranteed non-empty or complete.
2. **Ask the question in STEP 6**, at the named Extension point (after the per-slice body gate's
   "approve", before STEP 7 is invoked), carrying the chosen login (or "none selected") forward
   into STEP 7's Open action as an added parameter.
3. **Attach in STEP 7, as a new sub-step of Open, after the `gh pr create`/`glab mr create`
   call succeeds**: `gh pr edit <n> --add-reviewer <login>` (GitHub) / `glab mr update <n>
   --reviewer <login>` (GitLab). Mirror the existing Open/Retarget failure idiom exactly: on
   success, record `reviewer` in the series document for that slice; on any failure (including
   "CLI unavailable or unauthenticated," which the dispatch explicitly calls out as a degrade
   case, not a fatal one), print the typed reviewer-attach command line verbatim for the operator
   to run by hand, and leave the series document's `reviewer` field unset for that slice — the
   PR open itself must never be rolled back or reported as failed because of this step.
4. **Series-document schema**: add `reviewer` (string, optional, the attached login) to the
   `slices[]` object documented in `scripts/slice-series.sh`'s header comment, directly beside
   the existing `request_url` entry, with wording mirroring that field ("the reviewer attached
   once requested") — written only by STEP 7's Open action, never by `check`/`build`/`status`/
   `next`/`abandon`/`defer`.
5. **Option rendering**: cite `interactive-selection.md`'s "## Option Rendering Helper" section
   by name at the new call site rather than inlining a truncation width or inventing new label
   vocabulary; do not attempt to route this through `option-render.jq` directly (the file is
   markdown, with no jq execution context), but keep its label/description shapes consistent
   with that section's conventions (word-boundary truncation at 60 chars; a short source tag per
   candidate such as "collaborator" / "recent PR author" / "recent committer" in the description,
   analogous to the `roadmap_phase_shape` branch's non-severity description shape).

## Decisions

- The reviewer field belongs on `slices[]` in the series document (not at the series-document
  top level), because a reviewer is chosen per pull request and a series can have many slices
  each opening its own request.
- The forge-call site for reviewer attach is STEP 7 exclusively, never `slice-series.sh` —
  consistent with that script's own documented and test-enforced "no forge CLI calls anywhere"
  invariant.
- Reviewer-attach failure must not fail or roll back the PR open that already succeeded — this
  is already the exact shape STEP 7's existing Open/Retarget failure handling uses, so no new
  failure-handling pattern needs to be invented, only applied to a third sub-step.

## Risks & Mitigations

- **Risk**: "recent commit authors on the target branch," sourced via `git log`, yields names
  and emails, not forge logins — and `--add-reviewer`/`--reviewer` require a login. **Not
  independently re-verified in this pass** (no live repository was queried with `gh api
  repos/<owner>/<repo>/commits --jq '.[].author.login'` to confirm it resolves emails to logins
  reliably, nor was the GitLab equivalent confirmed). **Mitigation**: the planning phase should
  explicitly verify this against a real repository (or treat it as an implementation-time
  check) before committing to `git log` as the commit-authorship source; if the forge's commits
  endpoint's login resolution is unreliable for certain emails (e.g. a no-reply or unlinked
  commit email), the plan needs a documented fallback (skip that candidate, or fall back to
  offering the raw name via free entry).
- **Risk**: the `## Threshold Guidelines` triage-gate model is built for inclusion-selection
  (multi-item "which of these N"), not single-person-pick from an open-ended union that will
  almost always exceed the 4-option ceiling once free entry and (if the plan wants one) a
  "no reviewer" option are reserved slots. **Mitigation**: this needs an explicit planning
  decision rather than silent reuse of the existing triage-gate text. A workable shape within
  the real ceiling: rank the union (recent-PR-author ∩ recent-committer first, as the closest
  proxy for "actual active contributor" per the dispatch's own sf1-engine observation), show the
  top 1-2 ranked candidates plus free entry plus (if desired) a "no reviewer" option, stating any
  overflow count in the question or description text rather than as a selectable option. This
  report does not mandate that specific shape — it names the concrete ceiling conflict so the
  plan can resolve it deliberately instead of defaulting to a mismatched pattern.
- **Risk**: GitLab's `glab api` surface for members/MR-authors/commits may not mirror `gh api`'s
  `--jq` flag or response shape exactly. **Mitigation**: not verified in this pass; flag for
  implementation-time confirmation rather than asserted here as fact, consistent with this
  report's "Recorded Starting Position" obligation to re-derive external-state claims rather
  than carry them forward unverified.
- **Risk (redeploy)**: per the dispatch's own description, every edit lands in
  `agent-system/extensions/core/**` (the source store), never `.claude/**` directly, and must be
  followed by `deploy-headless.sh` under the bounded-wait idiom before the change takes effect in
  the deployed `.claude/` tree. This is a plan/implementation-phase concern, not a research
  finding, but is restated here because it governs where every artifact this report recommends
  must actually be written.

## Context Extension Recommendations

- **Topic**: Forge-identity resolution (mapping a commit author or collaborator to a login
  usable by `--add-reviewer`/`--reviewer`, across GitHub and GitLab).
- **Gap**: No existing context file in this codebase documents this mapping problem or a
  preferred resolution order (collaborators endpoint -> PR-author JSON field -> commits endpoint
  login field -> free text), even though `/slice` already resolves platform and uses `gh
  pr list --json ...author.login`-shaped calls elsewhere.
- **Recommendation**: once this feature is implemented and the GitHub/GitLab login-resolution
  behavior is confirmed live, consider adding a short domain note (or a subsection of
  `interactive-selection.md`, since that is where the reviewer question itself will be
  documented) naming the three-source union and its login-resolution caveats, so a future
  forge-facing feature does not re-discover the same gap from scratch.

## Appendix

- Search queries used: `grep -rn "gh pr create\|glab mr create\|STEP 7"`, `grep -rn
  "AskUserQuestion"` across `agent-system/extensions/core/scripts` and `context/`, `grep -n
  "request_url\|state\|base_slice"` in `slice-series.sh`, `grep -n "collaborators\|orgs/.*members
  \|gh api user\|--author @me"` in `slice.md`/`slice-series.sh`.
- Files read in full or substantial part: `agent-system/extensions/core/commands/slice.md`
  (STEP 1, STEP 2, STEP 3, STEP 6, STEP 7, and the closing sections), `agent-system/extensions/
  core/scripts/slice-series.sh` (header/schema comment, lines 1-135), `agent-system/extensions/
  core/context/standards/interactive-selection.md` (in full), `agent-system/extensions/core/
  scripts/lib/option-render.jq` (in full), `agent-system/extensions/core/scripts/lint/
  lint-option-rendering.sh` (header), `agent-system/extensions/core/scripts/tier-selection.sh`
  (header).
- `.claude-extensions.json` consulted to resolve `.extensions.core.source_dir` ->
  `/home/benjamin/.config/nvim/agent-system/extensions/core`.
