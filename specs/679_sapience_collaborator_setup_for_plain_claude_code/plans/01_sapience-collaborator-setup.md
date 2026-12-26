# Implementation Plan: Task #679

- **Task**: 679 - Sapience collaborator setup for plain Claude Code
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None
- **Research Inputs**: specs/679_sapience_collaborator_setup_for_plain_claude_code/reports/01_sapience-collaborator-setup.md
- **Artifacts**: plans/01_sapience-collaborator-setup.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Author one new on-demand domain note under the Sapience extension's source store that assembles
the already-existing mechanisms — the committed `.sapience/project.json` link file, a per-person
`claude mcp add` registration, the five portable hooks, and a verify observable — into a single
page a collaborator with **no `agent-system` extension loader at all** can follow from a fresh
clone to a verified project note. Nothing new is built: every mechanism the page documents
already exists in the extension or in Claude Code itself, and the research dispatch confirmed
each one. The task's own "done when" bar — a second person following the page unaided — is
discharged by actually running the documented path once on a clean Claude Code profile before the
page is registered, so the page's registration descriptions describe content that has been tested
rather than content that has only been written.

### Research Integration

`reports/01_sapience-collaborator-setup.md` establishes, and this plan builds directly on:
`.sapience/project.json`'s three-key shape as the one committed artifact; `claude mcp add -s
local|user` (verified against Claude Code 2.1.337) as the recommended registration with a
portable `${HOME}`/`python3`/no-secret `.mcp.json` as the documented alternative;
`settings-fragment.json`'s hooks block as a byte-for-byte portable snippet; the accurate answer
to "MCP server alone, no hooks" (on-demand, approve-each-time tool access, no ambient
injection); and two live-mechanism facts the page must not get wrong — the write-side `project`
key is live while the read-side `project_cid` search filter is gated behind `REPO_LINK_FOR`, and
a non-creator member's tagged note lands as a suggestion rather than flowing straight through.
The report left two questions explicitly to this phase (the write-path-rule tension and the
verify-step observable); both are resolved under `## Decisions` below.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, so no roadmap consultation
was performed and no roadmap item is claimed as advanced. Work discovered here that belongs on
the roadmap is left for `/roadmap`, which owns those entries.

## Goals & Non-Goals

**Goals**:
- One new, registered, on-demand domain note that answers the task's six numbered requirements in
  order, written for a reader with no extension loader.
- A portable, copy-pasteable hooks snippet and MCP-registration recipe inside that page, naming
  no machine path and no secret.
- An explicit, correct account of which behaviours depend on the reader's own configuration, and
  which half of the verify step is gated on a vendor-side feature flag rather than on anything
  this repository controls.
- One real pass of the documented path on a clean Claude Code profile, with the result recorded
  under the task's `records/` directory and the page corrected against what that pass found.
- The extension's own registration surfaces updated so the new note is reachable, correctly
  summarized, and correctly line-counted.

**Non-Goals**:
- Re-documenting the vendor's own Sapience account signup or client install flow. The page points
  at the vendor's onboarding for that step, exactly as `~/.dotfiles/docs/sapience.md` already
  draws the same line for this machine's Nix-specific replacement of it.
- Any change to server-side behaviour, the `REPO_LINK_FOR` feature flag, or `POST
  /v1/cli/context`'s `project` field — all vendor-owned and already recorded as such.
- Any new script, hook, or executable surface. This task ships prose and snippets only.
- Committing a `.mcp.json` into this repository. It is documented as an option a team may choose;
  the recommended path keeps `.sapience/project.json` the only committed Sapience artifact.
- Creating a second Sapience account or paying for a second seat (see `## Decisions`).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The page prescribes an MCP write tool as the collaborator's write path, violating `rules/sapience-write-path.md` | H | M | Resolved at plan time (Decision 1): the page's prescribed write is a standalone `curl` recipe against `POST /ingest-kos`, never an MCP write tool. Phase 1 closes with a `grep` of the finished page for the four governed tool names, checked against the rule's sanctioned-discussion criteria |
| The page presents `project_cid`-filtered search as a working verify step, and a reader files the `REPO_LINK_FOR` gate as a defect in these instructions | M | H | Resolved at plan time (Decision 2): the page's primary observable is the hosted web app plus the suggestions endpoint, with the search-side gate named explicitly and pointed at `per-repo-scoping.md`'s existing record |
| The clean-profile pass is run on an insufficiently clean profile and yields a false-positive "it works" | H | M | Phase 2 requires either a fresh `$HOME` or an explicit `claude mcp remove sapience` from every scope first, and requires the chosen approach to be named in the records file. A pass that cannot establish which was used does not satisfy the phase |
| Sibling task 891 declares the same `` `__WHOLE_TREE__` `` claim this plan's Phase 4 declares, so the two are a same-claim pair at admission | L | M | Expected and already mechanical: `orchestrate-batch-admit.sh`'s `whole_tree_claim` dimension serializes the pair. Phase 4 re-reads `.claude-extensions.json` immediately before editing and stages only its own paths |
| Four source-store files under `agent-system/extensions/core/scripts` (gate-evidence machinery) were already modified before this dispatch began | M | H | Phase 4's gate run may observe a sibling's in-flight gate-evidence edits. Treat a failure in a path outside this task's own `Files to modify` as possibly foreign, per the dispatch's concurrency note, and never stage those four paths |
| The hooks snippet is copied from this machine's live `~/.claude/settings.json` rather than from `settings-fragment.json`, silently importing a machine-specific value | M | L | Phase 1 derives the snippet from `settings-fragment.json` only, and Phase 1's verification greps the finished page for `/nix/store`, `/home/`, and token-shaped strings |

## Decisions

**Decision 1 — the write-path tension resolves to a standalone `curl` recipe, not an MCP write
tool.** The research report left this open with two candidate routes. The page lands under
`agent-system/extensions/sapience/context/project/sapience/domain/`, squarely inside
`rules/sapience-write-path.md`'s governed path set, so it may not name `sapience_remember`,
`sapience_wrapup`, `sapience_handoff`, or `sapience_adddoc` as the path a write SHOULD take. The
sanctioned write path (`scripts/sapience-remember.sh`) does not exist on a plain collaborator's
machine. Route (b) is therefore chosen: the page carries a small, self-contained `curl` recipe
against `POST /ingest-kos` carrying the project `key` field — mirroring `sapience-remember.sh`'s
body shape as a worked example in prose, not as reusable extension tooling. This satisfies the
same tagging contract, requires nothing the collaborator does not already have, and prescribes no
MCP write tool. The four tool names may still appear in the page as *discussion* (why they are
not the write path), which the rule explicitly permits — and which is precisely why Phase 3 adds
the page to that rule's sanctioned-discussion list and moves its governed-surface counts.

**Decision 2 — the verify observable is the hosted web app plus the suggestions endpoint, with
the search-side gate named.** The task description's point (5) asks that "a search returns project
notes." Measured against the extension's own record, the read-side `project_cid` filter is gated
behind `REPO_LINK_FOR` (deployed `""` for this account), so a search-based proof is not reachable
today. The page therefore documents, in this order: confirm the write at `app.spnc.ai` (always
available, flag-independent); for a non-creator member, confirm via the project suggestions view
(`linked-repo-write-policy.md` Ruling 5, a live mechanism); and name the `project_cid` /
`REPO_LINK_FOR` gate explicitly with a pointer to `per-repo-scoping.md`, so a reader does not read
a known vendor gate as a defect in these instructions. The task's premise that a search proves it
is not silently dropped — it is stated as blocked, with its blocker named.

**Decision 3 — the hooks snippet is an inline fenced block, not a second committed file.** The
research report offered both. An inline block keeps the task's point (4) literally true
(`.sapience/project.json` and nothing else committed into a *consumer* repo) and avoids a second
registration surface in this extension. This is a closed decision, deliberately not a contingency:
no separate snippet-file path is named anywhere in this plan.

**Decision 4 — registration lands after the clean-profile pass, not before.** `index-entries.json`
carries a derived `line_count` and a hand-written `summary`, both of which describe finished
content. Running the pass first (Phase 2) and registering afterwards (Phase 3) means each is
written once, against content that has been tested. This is the ordering constraint that makes
Phases 2 and 3 separate phases rather than one.

**Decision 5 — five registration touch points, not four.** The research report named four. Plan-time
verification measured five: the extension `README.md` File Inventory row, the
`context/project/sapience/README.md` Loading Strategy row, the `EXTENSION.md` Context Pointers
bullet, the `index-entries.json` entry, and the deploy-regenerated
`.claude-extensions.json` `merged_sections.index.paths` array. The fifth is handled by Phase 4's
redeploy rather than by a hand edit.

**Decision 6 — the clean-profile pass runs on a fresh `$HOME` with the existing account, not a
second Sapience account.** The task's "done when" bar names a second person. No second Sapience
account exists, and creating one is an external action with a possible seat cost that this plan
cannot authorize on the user's behalf — so it is surfaced as a non-blocking `user_decision` on
this dispatch's return rather than assumed either way. The recommended route, which Phase 2
implements unless the user says otherwise, is a fresh `$HOME` (or a full
`claude mcp remove sapience` from every scope) using the existing account's own token: this
exercises every mechanical step the page documents — client resolution, registration, the hooks
snippet, MCP reachability, the tagged write, and the web-app observable — while leaving exactly
two things unexercised, which Phase 2's records file must name explicitly: a genuinely
non-creator member's suggestion-view path, and the invite-acceptance step. Naming the gap is what
keeps the pass honest; silently presenting a single-account pass as "a second person succeeded"
would not be.

**Decision 7 — the live write-and-verify round trip is excluded by user decision, and the plan's
"verified project note" bar is narrowed accordingly.** Decision 6 anticipated two unexercised
items; the clean-profile pass surfaced a third it did not anticipate — no project on this account
is a safe disposable sandbox for one permanent, undeletable test note, and creating a fresh one
always notifies a real person and requires interactive confirmation of its display name. Put to
the user as a blocking decision, the answer recorded in `.decisions.json` (cycle 2) was to skip
the live write entirely and close Phase 2 with a reasoned-exclusion record, accepting explicitly
that the task description's point (5) — "a verify step that proves a write from their session
lands in the project" — is verified only up to request construction (project-key resolution
against live data), not end to end. This is a closed decision, not a deferral: no later phase of
this plan attempts the write, and no follow-up task is filed for it. The per-item reasons and
evidence live in Phase 2's `#### Reasoned Exclusions` table, which is the single record for the
exclusion itself; this entry records only the plan-level consequence, that the page ships with
its write recipe's final hop untested against a live project and says so in its own prose.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. Every wave here holds one phase: each
boundary is a genuine ordering edge (page content before it can be tested; tested content before
its derived `line_count` and hand-written `summary` are fixed; all source-store edits before the
deploy that regenerates the tree from them), not a thematic grouping.

### Phase 1: Author the Collaborator-Setup Page [COMPLETED]

**Goal**: One new source-store domain note answering the task's six numbered requirements, with
portable snippets carrying no machine path and no secret, and a prescribed write path that does
not name an MCP write tool.

**Tasks**:
- [x] Create `agent-system/extensions/sapience/context/project/sapience/domain/collaborator-setup.md`
      with one section per numbered requirement, in the task's own order. *(completed)*
- [x] Section (1) prerequisites: the reader's own Sapience account and token, the vendor client at
      a version that resolves the link, and accepted membership of the shared project. Point at the
      vendor's own onboarding for the account and client-install steps; do not re-document them. *(completed)*
- [x] Section (2) MCP registration: `claude mcp add -s local` (and `-s user` for every project on
      the account) as the recommended per-person path, with the exact flags verified in research
      (`-s/--scope`, `-e/--env`, trailing `-- command args`). Document the committed
      project-scoped `.mcp.json` as a named alternative using the portable
      `command: "python3"` / `args: ["${HOME}/.sapience/mcp.py"]` / no-token-in-`env` shape, and
      state in one line why this plan does not recommend committing it. *(completed)*
- [x] Section (2) addendum: one line on project-scoped-server approval differing between an
      interactive run and `claude -p` / Agent SDK / cloud sessions, so a reader is not surprised by
      a teammate's headless run behaving differently. *(completed)*
- [x] Section (3) hooks: an inline fenced JSON block derived **from
      `settings-fragment.json` only**, carrying all five hook surfaces (`SessionStart`,
      `UserPromptSubmit`, `PreToolUse`, `SessionEnd`, `Stop`), with instructions for both
      destinations — `~/.claude/settings.json` (user scope, every repo) and that one repo's
      `.claude/settings.local.json` (personal, gitignored, one repo). *(completed)*
- [x] Section (3) addendum: state plainly what the MCP server alone, with no hooks, actually gives
      — the read-shaped tools on demand, each raising Claude Code's ordinary first-use approval
      prompt because no permission grant ships without the extension, and no session-start
      briefing or per-turn injection at all. *(completed)*
- [x] Section (4) committed vs. per-person: `.sapience/project.json`'s three keys in order
      (`project`, `name`, `repo`) as the one committed artifact, written once by whoever creates or
      binds the link from a machine that has the extension; everything else (registration, hooks,
      token) per person. *(completed)*
- [x] Section (5) verify step, per Decision 2: the `curl` write recipe against `POST /ingest-kos`
      carrying the project `key`, then the web-app confirmation, then the suggestions-view
      confirmation for a non-creator member, then the explicit `project_cid` / `REPO_LINK_FOR`
      statement with its pointer to `per-repo-scoping.md`. *(completed)*
- [x] Section (5) addendum: state the non-creator/creator asymmetry explicitly — a non-creator
      member's tagged note lands as a suggestion only they see, a creator's flows without a
      per-note confirm — so the page does not promise one universal outcome. *(completed)*
- [x] Section (6), authored as its own direction of the pair rather than as a tail of section (2):
      the path for a collaborator who DOES load this extension — the extension picker, the
      `sapience-project-bind.sh` link step, and what the loader grants that the plain path does
      not (the seven-tool permission grant, the merged hooks, the per-project MCP registration).
      This direction gets its own section, its own prerequisites list, and its own verify pointer;
      it is not satisfied by a sentence appended to the plain-path sections. *(completed)*
- [x] Add a short, explicit statement of which behaviours depend on the reader's own configuration
      (injection is wired per person; the page cannot promise a teammate's session behaves like
      yours). *(completed)*
- [x] Confirm the finished page references no task number and carries no record-versioning
      language (`rules/no-task-references-in-deliverables.md`,
      `rules/no-record-versioning-in-deliverables.md` — the page is a deliverable outside
      `specs/**`, so both apply). *(completed: verified via grep, zero hits)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path
set returned `__FULL_SWEEP__` as its entire output (measured at plan authoring), so no suite
covers this file; the covering checks are the tier's diff read-through plus
`bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
(the source-store markdown sub-case, with the repository root — the directory holding
`.claude-extensions.json` — passed as `TARGET`).

**Scope Hypothesis**: this phase is hypothesized to produce exactly one new file and to need no
edit to any existing file; confirm at implementation time by `git status --short
agent-system/extensions/sapience/` showing exactly one untracked path after the phase's edits.
Separately, the page is hypothesized to name at least one of the four governed MCP write tool
names in discussion (which is what makes Phase 3's rule-file edit necessary); confirm with
`grep -n 'sapience_remember\|sapience_wrapup\|sapience_handoff\|sapience_adddoc'` over the
finished page, and if it names none, drop Phase 3's sanctioned-discussion-list and count tasks
with that grep recorded as the reason.

**Files to modify**:
- `agent-system/extensions/sapience/context/project/sapience/domain/collaborator-setup.md` - new on-demand domain note; the task's whole deliverable

**Verification**:
- The file exists, is non-empty, and carries one section per numbered requirement in the task's
  own order, with section (6) as its own section rather than an appended sentence.
- `grep -n '/nix/store\|/home/' <page>` returns nothing, and no token-shaped string appears
  literally in the page (the "names no machine path and no secret" requirement, checked
  mechanically rather than asserted).
- `grep -n 'sapience_remember\|sapience_wrapup\|sapience_handoff\|sapience_adddoc' <page>`, read
  against `rules/sapience-write-path.md`'s "Discussing a Tool vs. Prescribing It as a Write Path"
  criteria: every hit explains why that tool is not the write path; none prescribes one.
- Diff read-through confirming every changed hunk lies in prose (trivially true for a new
  markdown file, recorded rather than skipped).
- `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  passes. The deployed-vs-source drift gate is NOT claimed clean by this phase — it is deferred by
  name to Phase 4, which is this plan's redeploy phase.

---

### Phase 2: Run the Documented Path on a Clean Profile and Correct the Page [COMPLETED WITH EXCLUSIONS]

**Goal**: The page's instructions are executed once, start to finish, by following only what the
page says; the result is recorded durably; and every step that did not work as written is
corrected in the page.

**Tasks**:
- [x] Choose and record the clean-profile approach: either a fresh `$HOME` (e.g.
      `HOME=/tmp/clean-profile claude`) or, at minimum, `claude mcp remove sapience` from every
      scope before starting. The records file must name which was used; a pass that cannot
      establish this does not satisfy this phase. *(completed: fresh scratch $HOME)*
- [x] Read the page from the SOURCE-STORE path
      (`agent-system/extensions/sapience/context/project/sapience/domain/collaborator-setup.md`)
      directly, never from a deployed `.claude/context/project/sapience/...` mirror — this phase
      runs before Phase 4's redeploy, so the deployed mirror does not yet contain the page and a
      read of it would describe nothing. This is the phase's declared true-read mechanism. *(completed)*
- [x] Execute section (2)'s registration step exactly as written and record the command's actual
      output. *(completed: both `claude mcp add` and the committed `.mcp.json` alternative tested)*
- [x] Execute section (3)'s hooks step exactly as written into the chosen destination and record
      whether the session-start briefing and per-prompt injection actually fired. *(completed: all five hooks run, all exited 0 with the documented shapes)*
- [ ] Execute section (5)'s `curl` write recipe against the real project and record the response.
      *(deviation: skipped — see `#### Reasoned Exclusions` below; the user's cycle-2 decision
      closed this item rather than deferring it to a future dispatch.)*
- [ ] Execute section (5)'s verify observables in order (web app; suggestions view where the
      acting identity is a non-creator member) and record which confirmed the note and which did
      not. *(deviation: skipped — see `#### Reasoned Exclusions` below; depends on the write
      above, excluded for the same reason.)*
- [x] Record the pass in `specs/679_sapience_collaborator_setup_for_plain_claude_code/records/clean-profile-run.md`:
      the approach used, each step's actual observed result, and — explicitly — which half of the
      "second person, unaided" bar was exercised and which was not (Decision 6 above names the two
      things the recommended route leaves unexercised). *(completed)*
- [x] Correct the page against everything the pass found. A step that needed a command the page
      did not give, or gave wrongly, is a page defect, not a tester workaround. *(completed: found
      and fixed a real project-key-resolution defect in the write recipe, copied from
      sapience-remember.sh's own jq, which does not match the live endpoint shape)*
- [x] Re-run the Phase 1 mechanical greps (`/nix/store`, `/home/`, token shapes, the four tool
      names) over the corrected page. *(completed: all clean)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: prose

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path
set returned `__FULL_SWEEP__` as its entire output (measured at plan authoring), so no suite
covers either path; the covering checks are the tier's diff read-through for the `specs/**`
records file and
`bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
for the source-store page.

**Scope Hypothesis**: this phase is hypothesized to correct the page in place and add exactly one
`records/` file, with no new file under `agent-system/`; confirm at implementation time with
`git status --short agent-system/extensions/sapience/ specs/679_sapience_collaborator_setup_for_plain_claude_code/`
before the phase's commit. The number of page corrections the pass forces is deliberately not
predicted — zero corrections and a substantial rewrite are both legitimate outcomes, and a pass
reporting zero corrections must say so explicitly in the records file rather than leaving it
implicit.

**Files to modify**:
- `agent-system/extensions/sapience/context/project/sapience/domain/collaborator-setup.md` - corrections forced by the clean-profile pass
- `specs/679_sapience_collaborator_setup_for_plain_claude_code/records/clean-profile-run.md` - new; the durable record of the pass, its approach, and what it did and did not exercise

**Verification**:
- The records file exists, names the clean-profile approach used, and reports an actual observed
  result for every step of the documented path — not a restatement of what the page says should
  happen.
- Every defect the pass found is either fixed in the page or recorded in the records file with the
  reason it was not fixed.
- `bash /home/benjamin/.config/nvim/.claude/scripts/validate-artifact.sh` is NOT claimed here: the
  records file is not a report/plan/summary artifact, so the `prose` tier's diff read-through is
  its check.
- `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  passes. The deployed-vs-source drift gate stays deferred by name to Phase 4.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| Task 2.4 — execute section (5)'s `curl` write recipe against a real project | No existing Sapience project on this account is a disposable sandbox: every accepted/owned row is a real, multi-person collaboration, and creating a new project always notifies a real person and requires interactive confirmation of its display name that this agent may not supply on the user's behalf. The user's cycle-2 decision (`.decisions.json`) explicitly chose to skip the live write rather than name a project or authorize creation of one. | `.decisions.json` cycle-2 answer: "Skip the live write entirely; close Phase 2 with a `#### Reasoned Exclusions` record citing this decision..."; `records/clean-profile-run.md`'s "What Was Not Exercised, and Why" section records the live `GET /v1/people/projects` response showing every row (three owned Sapience Papers projects, "Launch test" with ten real members, "Team core", "Lean agents", etc.) as a genuine collaboration, and `sapience-project-bind.sh`'s own header requiring interactive name confirmation and always notifying a connection on creation. |
| Task 2.5 — execute section (5)'s verify observables (web app; suggestions view) | Depends entirely on Task 2.4's write, which is excluded for the same reason; with no write performed there is nothing to verify. | Same `.decisions.json` cycle-2 answer and `records/clean-profile-run.md` entry as above — the dependency is explicit in both the task list and the records file's "depends on the write above" framing. |

Per `context/standards/status-markers.md`'s five-condition admission test: this is a deliberate,
user-ratified decision rather than a stuck attempt (condition 1); it is scoped to exactly these
two enumerated tasks, not "the rest of the phase" (condition 2); each carries its own stated
reason (condition 3) and its own evidence citation (condition 4); and nothing remains for a
future dispatch — the user's decision was to accept the task's "verified project note" done-when
bar as not literally met, not to defer the write to a later cycle (condition 5). All five of
section (5)'s read-only, non-mutating sub-tasks (project-key resolution testing, the page
correction it produced, the mechanical greps, and the records file itself) were completed
normally and are not part of this exclusion.

---

### Phase 3: Register the Note and Update the Write-Path Rule [COMPLETED]

**Goal**: The new note is reachable from every registration surface the extension's other domain
notes use, summarized accurately against its tested content, correctly line-counted, and named in
`rules/sapience-write-path.md`'s sanctioned-discussion list with that rule's own governed-surface
counts moved.

**Tasks**:
- [x] Add the `index-entries.json` entry for `project/sapience/domain/collaborator-setup.md` with
      `domain: "project"`, `subdomain: "sapience"`, `topics`, `keywords`, `summary`,
      `line_count`, `load_when: {}`, and `on_demand: true` — matching the shape every existing
      entry in that file uses and the keys `check-extension-docs.sh` Rule T requires. *(completed)*
- [x] Run `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write` so
      the entry's `line_count` is the generator's value, not a hand-counted one, and confirm
      Rule R is satisfied for the new entry. *(completed: run from the deployed .claude/scripts/
      copy, since the generator refuses to run directly from the source-store tree; sapience: 10
      entries, 10 exact match, 0 changed)*
- [x] Add the extension `README.md` File Inventory row for the new note. *(completed: appended to
      the existing group row for `context/project/sapience/`, which enumerates domain notes by
      name rather than giving each its own row)*
- [x] Add the `context/project/sapience/README.md` Loading Strategy row ("When to read it") for
      the new note. *(completed)*
- [x] Add the `EXTENSION.md` Context Pointers bullet for the new note. *(completed)*
- [x] Reach and record an explicit conclusion on the registration DESCRIPTIONS of the one
      already-registered note this phase rewrites — `context/project/sapience/README.md`: read its
      extension `README.md` inventory row and its `index-entries.json` `summary` against the row
      this phase adds, and state whether either needs amending. "No registration change required"
      is a conclusion reached after reading both, never written up front. *(completed: no
      amendment needed — see `progress/phase-3-progress.json` objective 6 for the full
      read-both reasoning)*
- [x] Add the new page to `rules/sapience-write-path.md`'s "Sanctioned discussion sites" list
      (conditional on Phase 1's Scope Hypothesis grep finding at least one of the four tool names
      in the page). *(completed: the grep found one hit, `sapience_remember`, discussion-only)*
- [x] Move `rules/sapience-write-path.md`'s own governed-surface counts in its "Verdict: Advisory,
      Not Mechanized" section. Measured at plan authoring by
      `git ls-files '*.md' | wc -l` and
      `grep -rln 'sapience_remember\|sapience_wrapup\|sapience_handoff\|sapience_adddoc' $(git ls-files '*.md')`
      from the extension root: **14 instruction-surface `.md` files, 5 of which name one of the
      four tools** — matching the rule's current prose exactly. Re-run both commands at
      implementation time rather than trusting these figures, and update the two counts to
      whatever they then measure (expected 15 and 6). *(completed: re-measured at implementation
      time as 15 and 6 exactly as expected; both counts and the enumerated file lists updated)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/sapience/index-entries.json agent-system/extensions/sapience/README.md agent-system/extensions/sapience/context/project/sapience/README.md agent-system/extensions/sapience/EXTENSION.md agent-system/extensions/sapience/rules/sapience-write-path.md`
covers this phase's registration edits; `suite_selection_select` run once over that same whole set
returned a MIXED output at plan authoring (real suite basenames alongside an unmapped-path
marker), so this line makes no sentinel claim and no hand-asserted suite list —
`verify-touched.sh` resolves the suites itself. Because this phase edits the source store before Phase 4's
redeploy, the real pre-redeploy evidence is a direct source-store run
(`bash agent-system/extensions/core/scripts/tests/run-all.sh --only <suites verify-touched.sh resolves>`),
not the deployed mirror `verify-touched.sh` reaches for first.

**Scope Hypothesis**: this phase is hypothesized to touch exactly the five files declared below
and to add exactly one `index-entries.json` entry; confirm with `git diff --stat` over the
declared set and `python3 -c "import json;print(len(json.load(open('agent-system/extensions/sapience/index-entries.json'))['entries']))"`
reading 10 where it read 9 at plan authoring. Separately, the two governed-surface counts in
`rules/sapience-write-path.md` are hypothesized to move 14 -> 15 and 5 -> 6; confirm by re-running
the two commands named in this phase's task list, never by arithmetic on the plan-time figures.

**Files to modify**:
- `agent-system/extensions/sapience/index-entries.json` - new entry for the note; also this note's own `summary` registration description. Exists (9 entries at plan authoring); if absent at implementation time, stop and report rather than creating it from scratch
- `agent-system/extensions/sapience/README.md` - File Inventory row; also the already-registered context README's own row, reviewed per the registration-description obligation. Exists; if absent, stop and report
- `agent-system/extensions/sapience/context/project/sapience/README.md` - Loading Strategy row. Exists (21 lines at plan authoring); if absent, stop and report
- `agent-system/extensions/sapience/EXTENSION.md` - Context Pointers bullet. Exists (8 bullets at plan authoring); if absent, stop and report
- `agent-system/extensions/sapience/rules/sapience-write-path.md` - sanctioned-discussion-site bullet and the two governed-surface counts. Exists; if absent, stop and report rather than inventing a replacement

**Verification**:
- `bash .claude/scripts/check-extension-docs.sh` reports zero Rule R findings (every
  `index-entries.json` entry's `line_count` matches its source file) and zero Rule T findings
  (schema conformance) for the `sapience` extension.
- `bash .claude/scripts/context-reachability.sh` shows the new note as reachable (it is named by
  basename from at least one of the three registration surfaces this phase edits).
- `rules/sapience-write-path.md`'s two governed-surface counts equal the live output of the two
  commands named in this phase's task list, re-run at implementation time.
- An explicit written conclusion exists (in the commit message or the phase's progress notes) on
  whether `context/project/sapience/README.md`'s own two registration descriptions needed
  amending.
- `bash .claude/scripts/verify-touched.sh <this phase's five declared paths>` passes, together
  with the direct source-store suite run named in the Tier Justification above. The
  deployed-vs-source drift gate stays deferred by name to Phase 4.

---

### Phase 4: Redeploy and Close [COMPLETED]

**Goal**: The deployed tree carries the new note and its merged index entry, and this task's
verification obligation is discharged.

**Tasks**:
- [x] Re-read `.claude-extensions.json` immediately before editing or committing it (sibling task
      891 declares the same whole-tree claim this cycle). *(completed: re-read before the deploy;
      sibling 891's whole-tree claim did not collide in this cycle)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree, which also
      re-runs `generate-context-line-counts.sh` and rewrites `.claude-extensions.json`'s
      `merged_sections.index.paths` and `source_content_digest`. *(completed: ran with bounded
      `timeout 540`; landed with `RESULT=landed_verify_red` -- the 2 failing fast-gate checks
      (doc-lint, routing-wiring lint) are both entirely attributable to the unrelated `translation`
      extension (sibling task 888), pre-existing at HEAD before this dispatch; `sapience` itself
      shows PASS throughout)*
- [x] Confirm the new note appears at `.claude/context/project/sapience/domain/collaborator-setup.md`
      and that `.claude/context/index.json` carries its merged entry. *(completed: deployed file is
      byte-identical to the source-store file; `index.json` carries the merged entry with
      `path: "project/sapience/domain/collaborator-setup.md"`, `line_count: 285`)*
- [x] Run the scoped touched-path check over this phase's own touched paths and state explicitly
      that the complete gate set is deferred to the orchestration close. *(completed:
      `verify-touched.sh --task-dir ... .claude-extensions.json` resolved to a 44-suite run; 42
      passed, 2 failed (test-routing-resolution.sh, test-verify-deploy-context-budget.sh), both
      tracing to the same pre-existing translation-extension gap, recorded via `issue-record.sh`
      as a non-blocking verification-gap note; the complete gate set stays deferred by name to the
      once-per-invocation orchestration close per this dispatch's Batch Gate Deferral directive)*
- [x] Stage and commit only this task's own paths; never the four pre-existing modified
      `agent-system/extensions/core/scripts` gate-evidence paths this dispatch did not create.
      *(completed)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: full

**Scope Hypothesis**: the deploy is hypothesized to rewrite `.claude-extensions.json` and the
deployed tree only, with no further source-store change; confirm with `git status --short` after
the deploy showing no unexpected tracked source-store path newly modified by this phase beyond
`.claude-extensions.json`.

**Files to modify**:
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration (tracked; declared as a real entry because the sentinel below is deliberately inert against `git-commit-scoped.sh`'s containment guard)
- `__WHOLE_TREE__` - reserved sentinel: this phase invokes whole-tree regeneration, an implicit scope claim over the entire deployed tree that no real declared path can express

**Verification**:
- `.claude/context/project/sapience/domain/collaborator-setup.md` exists in the deployed tree and
  matches the source-store file.
- `.claude/context/index.json` carries the merged entry for
  `project/sapience/domain/collaborator-setup.md`.
- `bash .claude/scripts/verify-touched.sh .claude-extensions.json` passes as this phase's own
  in-dispatch obligation, **plus** the explicit deferral: under `/orchestrate`, the complete gate
  set (`bash .claude/scripts/verify-deploy.sh`) is owed once per orchestration invocation and is
  discharged at the orchestration close (`context/contracts/batch-gate-stage.md`), not
  independently by this phase. A standalone, non-orchestrated run of this phase instead runs
  `bash .claude/scripts/verify-deploy.sh` directly.
- The deployed-vs-source drift gate, deferred by name from Phases 1-3, is discharged here: after
  the redeploy it is expected clean for this task's own paths.

## Testing & Validation

- [x] The new page exists, is registered on all four hand-edited surfaces, and is reachable per
      `context-reachability.sh`. *(completed: confirmed at Phase 4)*
- [x] `check-extension-docs.sh` reports zero Rule R and zero Rule T findings for `sapience`.
      *(completed: `[sapience] OK` at Phase 4, post-redeploy)*
- [x] The page names no `/nix/store` path, no `/home/<user>` path, and no secret. *(completed:
      Phase 1/2 greps)*
- [x] The page prescribes no MCP write tool as a write path; every occurrence of the four governed
      names, if any, is sanctioned discussion, and the page is listed in
      `rules/sapience-write-path.md`'s sanctioned-discussion list. *(completed: Phase 3)*
- [x] `records/clean-profile-run.md` records a real pass: the approach used, each step's observed
      result, and which half of the "second person, unaided" bar was exercised. *(completed:
      Phase 2)*
- [x] The deployed tree carries the note and its merged index entry after Phase 4. *(completed:
      byte-identical deployed file; `index.json` merged entry confirmed)*
- [x] The complete gate set is discharged at the orchestration close (or directly, in a standalone
      run). *(deferred by name to the once-per-invocation orchestration close per this dispatch's
      Batch Gate Deferral directive; this task's own scoped `verify-touched.sh` obligation ran
      and its 2 failures traced entirely to the unrelated translation extension, recorded
      non-blocking)*

## Artifacts & Outputs

- `agent-system/extensions/sapience/context/project/sapience/domain/collaborator-setup.md` (new)
- `agent-system/extensions/sapience/index-entries.json` (one new entry)
- `agent-system/extensions/sapience/README.md` (one new inventory row)
- `agent-system/extensions/sapience/context/project/sapience/README.md` (one new Loading Strategy row)
- `agent-system/extensions/sapience/EXTENSION.md` (one new Context Pointers bullet)
- `agent-system/extensions/sapience/rules/sapience-write-path.md` (sanctioned-discussion bullet; two moved counts)
- `specs/679_sapience_collaborator_setup_for_plain_claude_code/records/clean-profile-run.md` (new)
- `.claude-extensions.json` (deploy-rewritten)

## Rollback/Contingency

Every change this plan makes is additive prose, one JSON entry, and a regeneration. Reverting is
per-phase and cheap:

- Phases 1-3: revert the phase's own commit. No other surface depends on the new note; an
  unregistered note is inert (`on_demand: true`, `load_when: {}`), and an unreferenced one is
  flagged by `context-reachability.sh` rather than breaking anything.
- Phase 4: re-run `bash .claude/scripts/deploy-headless.sh` after the revert. The deployed tree is
  a disposable artifact regenerated from the source store, so the deploy itself is never the thing
  to revert — correcting the source store and redeploying is the recovery.
- Should a rollback need to discard uncommitted working-tree content rather than revert a commit,
  take a snapshot first using the rollback-rung invocation in
  `context/contracts/recovery.md` (including its out-of-scope override flag for a deliberate
  whole-tree case) — never a bare precautionary `git-snapshot.sh` at the start of a phase.
- The clean-profile pass itself writes one real note into the hosted vault. There is no delete
  API (`per-repo-scoping.md`'s hazards census), so that note is not retractable; keep the test
  note's content trivial and clearly marked as a setup verification.
