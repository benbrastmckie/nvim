---
description: Propose, build, and track a stack of reviewable slices cut from the current work ref against a chosen target (user-only)
allowed-tools: Bash(git:*), Bash(gh:*), Bash(glab:*), Bash(.claude/scripts/slice-series.sh:*), Bash(.claude/scripts/slice-gate-forecast.sh:*), Bash(.claude/scripts/slice-greenness.sh:*), Bash(.claude/scripts/slice-ci-tracker.sh:*), Bash(.claude/scripts/state-write.sh:*), Bash(.claude/scripts/manage-topics.sh:*), Bash(.claude/scripts/audit-task-proposals.sh:*), Bash(.claude/scripts/git-commit-scoped.sh:*), AskUserQuestion, Read, Write, Edit, Glob
argument-hint: "[--plan] [--skip-review] [--local-greenness] [--pr | --stack] [free-text description of what to slice]"
model: sonnet
---

# Command: /slice

**Purpose**: Cuts the difference between the current work ref and a chosen target branch into a
stack of reviewable slices, builds each one by plumbing (no checkout, no merge), and tracks a
series through push and pull-request open across repeated invocations.
**User Only**: YES — Agents, skills, and lifecycle scripts MUST NOT invoke this command. It
appears in no skill-to-agent mapping and no lifecycle script calls it; see
`rules/pr-prohibition.md`, which this command's own design observes directly: it never pushes
and it opens a pull request only in its own "open" step, on the operator's explicit "yes" inside
this same user-typed invocation.
**Layer**: 1 (Direct execution)
**Delegates To**: none — this command performs its own resolution, proposal, and build steps
directly, driving `scripts/slice-series.sh` for every validated/built/reported fact and the
forge CLI for the one call that opens a pull request.

---

## Vocabulary

- **Work ref**: where content is read from — the currently checked-out branch (or `HEAD`).
- **Target**: the remote branch slices are based on and pull requests are opened against.
- **Series**: one work ref cut into slices for one target, recorded at
  `specs/.orchestration/slices/<series id>.json`.
- **Slice**: one path set, cut from the work ref's tip, built as one commit on the target.
- **Plan**: a durable, revisable candidate division for one (work ref, target) pair, recorded
  under the declared or default plan directory (see "The plan directory" below) — a series
  document at the proposed stage (every slice `state: "proposed"`), with no series in flight, no
  refs built, and no push line printed.

---

## Usage

```
/slice [--plan] [--skip-review] [--local-greenness] [--pr | --stack] [free-text description of what to slice]
```

A description is optional and never required. When given, it steers both prompts: if it names
exactly one candidate target unambiguously, that answers prompt 1 (printed, not asked); it never
answers prompt 2 — the proposal is always shown and always needs an explicit "approve".

`--plan` and a free-text description compose: the description still steers prompt 1 exactly as
without `--plan`, and still never answers prompt 2. With `--plan`, STEP 1 through STEP 4 run
exactly as without it; only the terminal step differs — see "STEP 4a: the `--plan` terminal
step" below. Without `--plan`, a plan present for the current work-ref/target pair is used as
STEP 4's proposal source instead of being re-derived from milestones; with no plan present,
behaviour is exactly as if `--plan` had never been added to this command.

`--skip-review` composes with `--plan` and with a free-text description exactly as `--plan`
already does. It suppresses STEP 2.5 (the review-and-revise pass) entirely rather than
pre-answering its question — the step is not reached at all, not reached-and-skipped.

`--pr` and `--stack` name this invocation's landing mode and compose with `--plan`,
`--skip-review`, `--local-greenness`, and a free-text description exactly as those flags compose
with each other. They are mutually exclusive — naming both is refused by name, before STEP 1
runs. `--pr` pushes every ready slice's branch and opens its request. `--stack` pushes nothing at
all: every ready slice is built as a local branch chained on its predecessor, the LOCAL target is
fast-forwarded onto the last of them by compare-and-swap, and the invocation ends with ONE typed
push line — for the target, not for any slice — opening no request and reaching neither the
reviewer pool nor the per-slice body gate. With neither flag named, the mode is the one this
repository last resolved from a flag (read from a small per-repo record); with no such record,
the mode is `pr`. A series already in flight keeps the mode it was started in; naming the other
flag against it is refused with the reason.

**The flag spells `--stack`; the STORED value stays `"squash"`.** Both durable stores — a series
document's `landing_mode` and `specs/.orchestration/slice-landing-mode.json`'s `mode` — keep the
value `"squash"` for this mode, and `slice-series.sh` additionally accepts `"stack"` on read.
The rename is flag-only on purpose: `ss_check_landing_mode` refuses an unrecognised value
outright (exit `10`), so rewriting the stored value would make every document and preference
record written before the rename unloadable — a worse failure than a flag and a value that read
differently. See `context/contracts/slice-landing-modes.md` for the full landing model.

---

## Execution

**EXECUTE NOW**: Follow these steps in sequence. Do not just describe what should happen —
actually perform each step.

**Argument parsing (before STEP 1)**: if the invocation's argument text contains a `--plan`
token as its own word, this is a `--plan` invocation; strip that token from the argument text.
If the invocation's argument text also contains a `--skip-review` token as its own word, this is
a `--skip-review` invocation; strip that token too, by the same mechanics, in the same place.
If the invocation's argument text also contains a `--local-greenness` token as its own word,
this is a `--local-greenness` invocation; strip that token too, by the same mechanics, in the
same place. If the invocation's argument text also contains a `--pr` token as its own word, this
is a `--pr` invocation; strip that token too, by the same mechanics, in the same place. If the
invocation's argument text also contains a `--stack` token as its own word, this is a `--stack`
invocation; strip that token too, by the same mechanics, in the same place. Whatever free text
remains after all five strips, if any, is still the optional description that steers STEP 2's
prompt 1, exactly as without `--plan`.

**Mutual-exclusion refusal (checked immediately after the strips above, before STEP 1 proper
runs)**: when both a `--pr` token and a `--stack` token were present in the same invocation,
print one line naming both — `Refused: --pr and --stack are mutually exclusive; name exactly
one, or neither to use the remembered mode.` — and **STOP**. Write nothing and resolve nothing.

### STEP 1: Resolution (printed, no question)

**EXECUTE NOW, before anything else in this step, ahead of the admission check below**:
reconcile the slice, milestone, AND plan layers against the current checkout, unconditionally,
on every invocation -- before anything else in this command reads `state.json`. This brings a
stack-landed slice, its fully-terminal milestone, and a spent plan document up to date before
the admission check or any candidate resolution can be misled by a layer that is already stale.
The pass is local-only: it never pushes and never writes to a forge. Series documents under
`specs/.orchestration/slices/` need no commit of their own here, because that directory is
gitignored; a plan document under `plan_dir` is different -- it is TRACKED, so a `PLAN
<series_id> retired reason=<...> path=<...>` line names a file this step's own commit below must
name explicitly.

```bash
reconcile_out="$(bash .claude/scripts/slice-series.sh reconcile)"
```

Print `$reconcile_out` verbatim -- one `SLICE <series_id> <id> marked merged` / `MILESTONE <id>
closed` / `PLAN <series_id> retired reason=<reason> path=<path>` line per change it made, or its
single `RECONCILE nothing stale` line (which now means all three layers are current, not only
the series layer). Then, gate a single commit on dirtiness, mirroring `commands/todo.md`'s Step
6.6.4 only-commit-if-dirty guard, over exactly the tracked files `reconcile` can touch
(`specs/state.json`, the generated `specs/ROADMAP.md`, and every path named by a `PLAN ...
retired ... path=...` line just printed -- never the gitignored series documents, which this
step commits nothing for):

```bash
mapfile -t plan_retired_paths < <(printf '%s\n' "$reconcile_out" | sed -n 's/^PLAN [^ ]* retired .*path=//p')
if [ -n "$(git status --porcelain -- specs/state.json specs/ROADMAP.md "${plan_retired_paths[@]}")" ]; then
  bash .claude/scripts/git-commit-scoped.sh \
    --message "slice: reconcile landed milestones" --session "sess_slice_reconcile" \
    -- specs/state.json specs/ROADMAP.md "${plan_retired_paths[@]}"
fi
```

Every entry of `plan_retired_paths` is an explicit, literal file path parsed verbatim from a
printed `path=` field -- never a directory pathspec and never a glob over `plan_dir`
(`rules/git-workflow.md`'s over-staging prohibitions). An all-clean invocation leaves the array
empty, which composes with the two fixed paths exactly as today.

The commit lives here, not in `slice-series.sh`, which never calls `git-commit-scoped.sh` --
`reconcile` only ever writes series/plan documents directly and the milestone layer through
`state-write.sh`, the same mutex-guarded writer every other `state.json` mutation in this
codebase goes through. `--session` is a literal, not this command's own session id (it has none
to thread here): `git-commit-scoped.sh` requires only that `--session` be non-empty for
commit-message attribution, and a fixed literal needs no extra grant beyond this command's
already-declared `allowed-tools`, matching STEP 4a's and STEP 5's own `sess_slice_<series_id>`
precedent for the same reason -- this call just has no series id yet to compose one from.

**EXECUTE NOW next**: resolve this invocation's landing mode. Resolution order:
- If this invocation named `--pr` or `--stack` (the Argument-parsing strips above), that token
  is the resolved mode, source `flag` — `--stack` resolving to the stored value `squash`, per the
  flag-versus-stored-value note in Usage above.
- Otherwise, check for an in-flight series for this work ref — the same glob-and-match STEP 2
  runs on its own account below (mirroring that detection, not reusing its result; list
  `specs/.orchestration/slices/*.json`, keep the one whose `.work_ref.name` resolves live, via
  `git rev-parse`, to the current work ref and whose series is not fully `merged`/closed): when
  exactly one such document exists, its own `landing_mode` field (absent meaning `pr`) is the
  resolved mode, source `series`.
- Otherwise, read the per-repo record:
  ```bash
  bash .claude/scripts/slice-series.sh landing-mode get
  ```
  its one printed line, `mode=<pr|squash> source=<last-used|default>` (the stored value, which
  the printed `landing` line below renders as `stack` for the `squash` value), supplies both the
  resolved mode and the source, mapped to the prose the printed block below uses: `last-used`
  reads as `from last used`, `default` reads as `default, no record yet`.

**Series lock refusal**: when the in-flight-series branch above matched a document **and** this
invocation named a flag (`--pr` or `--stack`) that differs from that document's own
`landing_mode` (absent meaning `pr`), print one line naming the series id, its locked mode, and
the flag named — `Refused: series <series_id> is locked to landing mode '<locked mode>'; a
series in flight keeps the mode it was started in. --<named flag> was given. To change mode,
abandon this series (STEP 6) and start a fresh one.` — and **STOP**. Resolve and write nothing
further.

Write the record **only when the mode was resolved from a flag** — the `series`, `last-used`,
and `default` branches above are reads, never writes:
```bash
bash .claude/scripts/slice-series.sh landing-mode set <resolved mode>
```
The record file is under the gitignored `specs/.orchestration/`, so no commit is gated on it,
exactly as this step already states for series documents above.

**EXECUTE NOW next**: the admission check. A work branch that is
not declared mature, or that is not even the declared `integration_branch`, is refused here,
before any target is resolved or any proposal is shown.

```bash
source .claude/scripts/lib/batch-admission-lib.sh
source .claude/scripts/lib/milestone-maturity-lib.sh
source .claude/scripts/lib/verification-scope-lib.sh
declared_branch="$(batch_admission_integration_branch .)"
current_branch="$(git symbolic-ref -q --short HEAD 2>/dev/null || true)"
state_file="specs/state.json"
archive_file="specs/archive/state.json"
[ -f "$archive_file" ] || archive_file="/dev/null"
plan_dir="$(batch_admission_slice_plan_dir .)"
greenness_closing_gate="$(verification_scope_closing_gate .)"
greenness_project_gates_count="$(verification_scope_project_gates . | wc -l | tr -d ' ')"
```

**The plan directory.** `plan_dir`, resolved above, is the declared `slice_plan_dir` or the
documented default `.slice-plans` (see `context/standards/repo-level-declarations.md`'s "The
`slice_plan_dir` Declaration" section) — a tracked, repo-root-relative directory, never under
`specs/.orchestration/`. It is printed below so the operator can see where a plan would be
written to or read from, and it is used by both the `--plan` path and the no-flag plan lookup
(STEP 4).

- **Integration-branch half**: if `declared_branch` is non-empty and differs from
  `current_branch` (including a detached HEAD, which reads as empty), print one line naming
  both — `Refused: the work tree is on '<current_branch or "a detached HEAD">', but
  .claude-extensions.json declares integration_branch '<declared_branch>'. Switch to
  '<declared_branch>' before running /slice.` — and **STOP**. If `declared_branch` is empty
  (undeclared), this half stays fail-open: print one advisory line (`ADVISORY: integration_branch
  is not declared; the branch half of admission is not tested.`) and continue — matching the
  declaration's own documented undeclared-fallback guarantee.

**Plan-resume short-circuit** (checked here, after the integration-branch half above and before
the goal/milestone maturity work below, and only on a **no-flag** invocation — `--plan` always
re-derives and is unaffected). A prior `/slice --plan` already paid for one full admission pass
and wrote its conclusion durably; a bare `/slice` continuing that same plan should not re-run
STEP 1's maturity loop (the measured cost: fifteen `milestone_maturity_evaluate` calls re-run
identically) or STEP 2.5's review pass (a second full diff review of the same, already-reviewed
content) a second time for no new information. Enumerate `<plan_dir>/*.json` and keep every
document whose `work_ref.name` resolves to the current work ref by a live `git rev-parse` comparison (the
same test STEP 2's in-flight-series detection and STEP 4's own plan lookup already use) **and**
that carries no `retired` key — a spent plan (`reconcile`, STEP 1 above, sets the field) must
never fire this short-circuit on the strength of a dead division; it falls through to the full
maturity loop below exactly as a zero-match lookup does. **Target is not part of this filter**,
since no target has been resolved yet at this point in STEP 1. Fire the short-circuit only when:
- **exactly one** document matches the work ref this way, **and**
- **either** this invocation's free-text description (after `--plan`/`--skip-review` token
  stripping) is empty or names nothing that plausibly identifies a different branch/remote,
  **or** it does name one, and that name equals the matched document's own recorded
  `target.remote`/`target.branch`.

On a fire: print one line — `resuming plan <matched-path> (work_ref=<work_ref>,
target=<target.remote>/<target.branch>) -- skipping the maturity loop and the review pass` —
adopt the matched document's recorded `target` and `slice_grain` as if STEP 2 had just resolved
them, set `admission_verdict="ready"`, and **IMMEDIATELY CONTINUE** to STEP 4 (the no-flag plan
lookup there finds this same document again and proceeds from "Validate the candidate document"
— STEP 2.5 is never reached on this path, exactly as the `continue <series_id>` branch below
already skips it for an in-flight series). Zero matches, more than one match, or a named target
that disagrees with the matched document's own target is **not** a short-circuit condition at
all — it is a plain fall-through to the full path below, unchanged: the goal/milestone maturity
loop runs, STEP 2 asks its question (or print-and-continues) normally, and STEP 2.5 reviews
normally. An ambiguous or mismatched lookup is never itself refused; it is simply not resumed.

**Goal-grain branch, checked first.** Before resolving a milestone candidate, check the
invocation's own free-text description (the text remaining after `--plan` token stripping, per
"Argument parsing (before STEP 1)" above) for a whitespace-delimited token that resolves to a
goal id. The token this step consumes here, if any, is spent: it never reaches STEP 2's own
target-disambiguation free-text reading in the same invocation.

```bash
goal_layer_present="$(goal_maturity_candidate "$state_file")"
goal_token=""
if [ -n "$goal_layer_present" ]; then
  goal_ids_json="$(jq -c '[(.primary_goals // [])[] | select(type == "object") | (.id | tostring)]' "$state_file" 2>/dev/null || echo '[]')"
  milestone_ids_json="$(jq -c '[(.roadmap_milestones // [])[] | (.id | tostring)]' "$state_file" 2>/dev/null || echo '[]')"
  for tok in $description; do
    if jq -n -e --arg t "$tok" --argjson g "$goal_ids_json" --argjson m "$milestone_ids_json" \
       '($g | index($t)) != null and ($m | index($t)) == null' >/dev/null 2>&1; then
      goal_token="$tok"
      break
    fi
  done
fi
```

`goal_maturity_candidate` is used here only as a presence gate: it degrades to empty output
whenever `primary_goals` carries no OBJECT entry (no goal layer at all, or every entry a bare
string — see its own doc comment in `milestone-maturity-lib.sh`), which is exactly the condition
under which no token could ever resolve to a real goal id. This is cheaper than running the
membership scan unconditionally and matches the milestone branch's own pattern of computing a
candidate before evaluating it. It never picks WHICH goal the token resolves to — that is still
the explicit membership match below, never the candidate resolver's own first-entry selection.

The match is explicit set membership against `primary_goals[].id` **and** `roadmap_milestones[].id`
— **never** a `G`-vs-`M` prefix guess: both layers share one unconstrained
`^[A-Za-z0-9][A-Za-z0-9._-]{0,15}$` pattern, so only membership, not shape, can tell them apart.
A token matching BOTH lists (an id colliding across layers) is ambiguous and is treated as no
match by the snippet above (`$m | index($t)) == null` excludes it) — fall through to the
milestone-grain path below exactly as if no token had matched; the collision case is defensive
and needs no separate refusal message of its own.

- **If `goal_token` is non-empty**: this invocation targets a goal. Run `goal_maturity_evaluate
  "$state_file" "$archive_file" "$goal_token"`. The function prints nothing; it sets
  `GOAL_MATURITY_VERDICT` (`ready` or `refuse`), `GOAL_MATURITY_CLAUSE`, and
  `GOAL_MATURITY_MESSAGE` as globals, and the two branches below are selected by reading
  `$GOAL_MATURITY_VERDICT` after the call returns.
  - On `refuse` (`$GOAL_MATURITY_VERDICT = refuse`): print `$GOAL_MATURITY_MESSAGE` as the
    headline line, then exactly one route line
    selected by `$GOAL_MATURITY_CLAUSE`:
    - `no_declared_members` or `milestone_id_unresolved` — `route: use /roadmap to populate or
      correct this goal's milestone_ids before retrying.`
    - `member_not_review_ready` — `route: continue that member milestone's own lifecycle
      (research, plan, or implement) before retrying.`
    - `goal_not_found` — `route: this names a data error in the state layer; resolve the goal id
      before retrying.`
    Set `admission_verdict="refuse"` and record the headline plus the selected route line as
    `admission_message` — the STOP that text used to trigger here is deferred to STEP 2, which
    binds it only on the fresh-target path (a continue path needs no goal verdict at all).
    **IMMEDIATELY CONTINUE** into the shared work-ref/remote resolution below exactly as the
    `ready` branch does, **skipping** the milestone-grain bullets immediately below.
  - On `ready` (`$GOAL_MATURITY_VERDICT = ready`): print one resolution line — `goal        <goal_token> is ready to cut` — record
    `slice_grain="goal"`, `slice_target_id="$goal_token"`, and `admission_verdict="ready"` for
    STEP 4 to read, and **IMMEDIATELY CONTINUE** into the shared work-ref/remote resolution
    below, **skipping** the milestone-grain bullets immediately below.
- **If `goal_token` is empty**: no goal id was named; proceed exactly as today, unaffected. Record
  `slice_grain="milestone"` and resolve the milestone candidates — **every** open entry, never
  only the first:

```bash
mapfile -t candidates < <(milestone_maturity_candidates "$state_file")
```

  Evaluating only the first open entry made a READY milestone sitting behind a refusing one
  unreachable by any argument: a measured ten-slice series had five entries refusing
  `member_not_done` ahead of one READY entry, and the command could not be driven to it. The
  singular `milestone_maturity_candidate` still exists and is still correct for a caller that
  acts on exactly one milestone; this step is not that caller. **A refusing candidate blocks
  nothing**: it is reported with its clause and evaluation continues to the next one.

  - **No candidate at all**: if `candidates` is empty (every `roadmap_milestones` entry is
    `closed`, or no milestone layer exists), print one line — `No open milestone to resolve as
    the cut candidate; nothing is ready to propose.` — and **STOP**.
  - **Maturity half**: otherwise, for **every** entry of `candidates`, in array order, run
    `milestone_maturity_evaluate "$state_file" "$archive_file" "<id>"`. The function prints
    nothing; it sets `MILESTONE_MATURITY_VERDICT` (`ready` or `refuse`),
    `MILESTONE_MATURITY_CLAUSE`, and `MILESTONE_MATURITY_MESSAGE` as globals for that one
    candidate, overwritten on the next loop iteration. The command composes and prints one
    verdict line per candidate immediately after each call, reading those globals — never an
    echo of the function's own output, since it produces none:
    - `$MILESTONE_MATURITY_VERDICT = ready` — print `milestone   <id> is ready to cut`
    - `$MILESTONE_MATURITY_VERDICT = refuse` — print `milestone   <id> refused:
      <$MILESTONE_MATURITY_CLAUSE>`

    Collect `ready_ids` (every candidate whose verdict is `ready`, in array order) and
    `refused_ids` (every candidate whose verdict is `refuse`, with its clause). Then:
    - **At least one entry in `ready_ids`**: record `slice_target_id="${ready_ids[0]}"` (the
      first, for every downstream step that still names a single milestone) and the whole array
      as `slice_target_ids` (for STEP 4's all-ready drafter), record
      `admission_verdict="ready"`, and **IMMEDIATELY CONTINUE** into the rest of this step
      below. The refusing candidates are already reported above by their own verdict lines and
      are carried no further toward gating this cut — a refusing candidate gates nothing here —
      but `refused_ids` itself is **not** discarded: it is carried forward, non-closed-milestone
      ids only, to STEP 4's defect-detector fold below, which is the only place that reads it.
    - **Every candidate refuses**: for the FIRST refusing candidate in array order, print
      `$MILESTONE_MATURITY_MESSAGE` as the headline line (unchanged text), then the per-member
      report from `milestone_maturity_member_report "$state_file" "$archive_file" "<that id>"`,
      printing each returned line verbatim, then exactly one route line selected by that
      candidate's `$MILESTONE_MATURITY_CLAUSE`:
      - `member_partial_or_blocked` — `route: decompose the obstructing member with /spawn before
        retrying.`
      - `member_not_done` — `route: continue that member's own lifecycle (research, plan, or
        implement) before retrying.`
      - `milestone_not_dispatched` or `no_declared_members` — `route: use /roadmap to dispatch or
        populate this milestone before retrying.`
      - `milestone_not_found` — `route: this names a data error in the state layer; resolve the
        milestone id before retrying.`
      Set `admission_verdict="refuse"` and record the headline, the per-member report lines, the
      selected route line, and every other refusing candidate's own verdict line as
      `admission_message` — the operator sees the whole open set and its clauses, not only the
      first. The STOP that text used to trigger here is deferred to STEP 2, which binds it only
      on the fresh-target path (a continue path needs no milestone verdict at all).
      **IMMEDIATELY CONTINUE** into the rest of this step below exactly as the `ready` branch
      does.

```bash
work_ref="$(git branch --show-current)"
[ -n "$work_ref" ] || work_ref="HEAD"
work_sha="$(git rev-parse --short HEAD)"
configured_remote="$(git config --get "branch.${work_ref}.remote" 2>/dev/null || true)"
remote_count="$(git remote | wc -l | tr -d ' ')"
dirty_paths="$(git status --porcelain | wc -l | tr -d ' ')"
```

Determine the remote:
- If `configured_remote` is non-empty, use it.
- Else, if exactly one remote exists (`git remote`), use that one.
- Else, if more than one remote exists and none is configured for this branch, ask the user
  which remote to use via `AskUserQuestion` before continuing (this is the only question in
  resolution; everything else here is printed, not asked).
- Else (no remote at all): print one line — `No remote is configured; there is nothing to open
  a pull request against.` — and **STOP**. Nothing below this point can run without a remote.

Attempt a fetch of the chosen remote (`git fetch "$remote" --quiet 2>&1`); on success, print
`fetched <remote> just now`; on failure, print `fetch failed, figures are against the last
fetch` and proceed — a stale fetch degrades the precision of the measured differences shown
below but never blocks the command.

Print:
```
work ref   <work_ref> at <work_sha>
remote     <remote>
fetched    <remote> just now   (or: fetch failed, figures are against the last fetch)
tree       <dirty_paths> uncommitted paths are not sliced   (only when dirty_paths > 0)
plan dir   <plan_dir>
landing    <pr|stack>   (from flag | from series | from last used | default, no record yet)
```

**IMMEDIATELY CONTINUE** to STEP 2.

---

### STEP 2: Prompt 1 — the target

**EXECUTE NOW**: Build the candidate set from exactly three live sources and free entry — never
a declaration file for this step:

1. **An in-flight series for this work ref.** List
   `specs/.orchestration/slices/*.json`; for each, check whether `.work_ref.name` matches
   `work_ref` (live `git rev-parse` comparison, not a string match alone, since a renamed branch
   can still be the same ref) and the series is not fully `merged`/closed. If found, it is shown
   **first**, labelled `continue <series_id>: <n> of <m> merged` (counts from `.slices[].state`).
   Choosing it skips straight to STEP 6 (the continue step) using that series' own recorded
   target — it is not a new target choice.

   **Immediately after this detection**: when a series WAS found, skip any admission check here
   entirely and continue building the candidate set below — the continue path needs no admission
   verdict at all. When **no** in-flight series exists for this work ref, `admission_verdict`'s
   `refuse`/`ready` state is likewise **not** acted on here: continue building the candidate set
   and reach the question exactly as a `ready` verdict would. The STOP STEP 1 deferred to this
   step now binds, if at all, only in the **Otherwise** branch below — a plan-sourced carve-out
   needs a resolved target, which is not yet known at this point in the candidate set, so the
   bind cannot be evaluated until a fresh target is chosen there.
2. **The remote's default branch**: `git symbolic-ref "refs/remotes/${remote}/HEAD" 2>/dev/null`
   (or `git remote show "$remote" | grep 'HEAD branch'` as a fallback), shown as
   `<remote>/<default branch>`.
3. **The bases of the user's own open pull requests on that remote, where they differ** from
   the default branch above. Detect the forge platform from the remote URL's host — `github.com`
   or a `github:` form means GitHub, `gitlab.com` or a `gitlab:` form means GitLab — falling back
   to whichever of `gh auth status` / `glab auth status` succeeds if the URL is inconclusive, and
   stopping to report that the platform cannot be determined if neither resolves. Then list open
   requests authored by the current user (`gh pr list --author @me --json baseRefName,number,url`
   or `glab mr list --author=@me`), and show each distinct base not already listed, labelled
   `<remote>/<base> — base of your open pull request #<n>`.
4. **Free entry, always last** — the user may type any other branch name or ref.

For every candidate except free entry, compute and show its measured difference from the work
ref:
```bash
git merge-base --is-ancestor "<candidate>" "$work_ref"   # ancestor test
git rev-list --count "<candidate>..${work_ref}"          # commits ahead
git diff --shortstat "<candidate>" "$work_ref"            # files / lines
```
- A candidate that is **not** an ancestor of the work ref is still shown, but cannot be chosen;
  name the merge-up needed (`needs a merge-up first: <n> commits on it are not in the work ref`)
  and never offer it as a selectable option. `/slice` never merges.
- A candidate whose difference is empty is shown as `nothing to slice`.
- A candidate sharing the work ref's own name is never, by itself, a reason to exclude it — only
  an empty difference or a non-ancestor relationship disqualifies a candidate.

If a free-text description was given and it names exactly one candidate unambiguously, print
the resolved target line directly and skip the question.

**Single-candidate print-and-continue**: beside that free-text rule, when no free-text
description was given but the selectable candidate set holds **exactly one** member — free
entry is never counted toward this, and this applies only when no in-flight series was found
for this work ref (an in-flight series is always offered as `continue <series_id>` first, which
would make the set hold two members) — print that one candidate's resolved target line directly,
exactly as the free-text match above does, and skip `AskUserQuestion` entirely. A candidate
excluded from the selectable list for being a non-ancestor, or for an empty difference, is not a
member of this count; its own line (the merge-up note, or `nothing to slice`) still prints, and
if excluding it leaves the set empty, the question is asked as normal with only "another branch"
offered.

**Otherwise** (ask only when neither suppression rule above applies — no free-text match, and
the selectable candidate set is empty or holds two or more members), ask via `AskUserQuestion`:
```json
{
  "question": "Slice <work_ref> for review against which branch?",
  "header": "Choose Target",
  "multiSelect": false,
  "options": [
    {"label": "continue <series_id>", "description": "<n> of <m> merged; resumes tracking the in-flight series"},
    {"label": "<remote>/<default branch>", "description": "<n> commits ahead, <files> files, <lines> added lines"},
    {"label": "<remote>/<base>", "description": "base of your open pull request #<n>; <n> commits ahead, <files> files"},
    {"label": "another branch", "description": "type its name"}
  ]
}
```
(Omit the `continue` option when no in-flight series exists for this work ref. Omit a
non-ancestor candidate from the selectable list entirely, printing its merge-up line above the
question instead.)

**If "continue ..." was chosen**: **IMMEDIATELY CONTINUE** to STEP 6.
**Otherwise**: a fresh target was chosen (or named via free entry) instead of continuing an
in-flight series, and the target is now known. If `admission_verdict == "ready"`, record the
chosen target and **IMMEDIATELY CONTINUE** to STEP 2.5 — nothing below this line runs on the
ordinary path.

If `admission_verdict == "refuse"` **and** `slice_grain == "goal"`: this is the deferred STOP,
unconditional. Print `$admission_message` exactly as STEP 1 would have printed it, then
**STOP** — no partial proposal, no continuation to STEP 2.5. A plan-sourced carve-out is never
attempted for a goal-grain cut (Decision D-B): the plan document schema (`series_id`, `target`,
`work_ref`, `bar`, `not_landing`, `slices`) carries no grain field, so no plan can confirm it was
authored *for* this goal rather than merely matching its (work ref, target) pair by coincidence —
a typed goal token is an explicit, grain-specific operator request, and silently cutting a
grain-blind plan instead would substitute the operator's intent rather than honor it.

If `admission_verdict == "refuse"` **and** `slice_grain == "milestone"`: this is the deferred
STOP, now conditional on a plan lookup — the guard is evaluated here, before any plan-directory
read, so the `ready` path above never reads `plan_dir` at all. List `<plan_dir>/*.json` and
select every document whose `work_ref.name` resolves to the current work ref by a live
`git rev-parse` comparison (the same rule STEP 4 states for its own lookup below), whose
`target.remote`/`target.branch` equal the target just chosen above, **and** that carries no
`retired` key (the same third conjunct STEP 4's own lookup applies, and for the same reason: a
spent plan must never carve out this refusal, since a carve-out reused unchanged at STEP 4 would
hand it the retired document as its candidate without ever reaching STEP 4's own exclusion). A
plan excluded here only by `retired` is not itself specially reported at this point — it simply
does not count toward the match below, falling through to the Zero-matches outcome exactly as
"no plan at all" would; STEP 4's own retired-match disclosure is what names the fact and the
route when a fresh draft is produced from there. Four outcomes:
- **Zero matches**: print `$admission_message` and **STOP** — unless `--plan` was given on this
  invocation, in which case **IMMEDIATELY CONTINUE** to STEP 2.5 with the refusal text still
  printed, so STEP 4/4a can write the plan whose existence makes the carve-out above fire.
  Without `--plan`, the milestone-derived refusal is unchanged and the printed STOP says plainly
  that no plan will be written: add the line `no plan written: re-run with --plan to author one
  for this work-ref/target pair.` beneath `$admission_message`.
  This branch exists because the refusal and the plan that lifts it were mutually blocking: the
  zero-match STOP fired before STEP 4a could ever write a plan, so `--plan` could not create the
  document whose existence is the carve-out's own precondition, and only hand-authoring the plan
  and then validating it by hand, through the command named in "Hand-authored and declared
  plans" below, could break the cycle. `--plan` is a terminal
  step (STEP 4a) that writes the plan and stops without cutting anything, so continuing past a
  refusal under it cannot land a slice the refusal was protecting against; the refusal still
  binds every non-`--plan` invocation, including the very next one if the written plan does not
  pass `check`.
- **Exactly one match, `check` passes** (the same validation STEP 4's own "Validate the
  candidate document" step runs): the carve-out. Print `$admission_message` — the refusal that
  no longer stops the operator — **then** one line naming the plan being cut instead
  (`carve-out: cutting <matched-path> instead of the refused milestone cut`), then **IMMEDIATELY
  CONTINUE** to STEP 2.5, exactly as the `ready` path does. Never suppress the refusal text
  merely because it is no longer binding.
- **Exactly one match, `check` fails** (Decision D-C): print `$admission_message`, then `check`'s
  own refusal verbatim, then the existing `Stale plan: re-run /slice --plan to update it before
  continuing.` line, then one clarifying line — re-running `--plan` refreshes only the plan's own
  validity; the carve-out additionally requires `check` to pass before this refusal stops
  binding, and the plan can be repaired and validated directly by hand, by the command named in
  "Hand-authored and declared plans" below — then **STOP**, with or without `--plan` on this
  invocation. A stale matching plan is never a route around admission.
- **More than one match**: refuse by name, printing every matching path, then **STOP** — the
  same rule STEP 4 states for its own lookup, never a fallback to picking one.

**The residual**: a plan-sourced cut can now proceed while the resolved milestone's members are
still non-terminal, so the milestone layer and what has actually landed on the branch can
disagree until the members catch up. This is the intended consequence of the operator's ruling
above, not a defect.

---

### STEP 2.5: The review-and-revise pass

**EXECUTE NOW** (reached only from STEP 2's `**Otherwise**:` branch above — never from the
`continue` branch, which goes straight to STEP 6 and never reaches this step, so every
invocation after the series-creating one bypasses this step for free).

**`--skip-review` early exit**: if the `--skip-review` token was stripped in argument parsing,
print one line — `review skipped by request (--skip-review)` — and **IMMEDIATELY CONTINUE** to
STEP 3, running nothing else in this step.

**Resolve the review subject**, with the existing `Bash(git:*)` grant:
```bash
git diff --name-status <target> ${work_ref}   # the path set
git diff <target> ${work_ref}                  # the content
```
Uncommitted paths are outside this pass's subject, consistent with STEP 1's own `tree <n>
uncommitted paths are not sliced` line — this pass reviews only what is already committed on the
work ref relative to the target.

**Review the diff in-command** — **no subagent dispatch and no `Skill` call**. This step
dispatches no subagent because `commands/slice.md`'s `allowed-tools` line is asserted, twice and
independently, to carry neither `Agent` nor `Skill`; the review therefore runs on this command's
own existing read grants, never a second review path. Cite
`agent-system/extensions/core/agents/code-reviewer-agent.md` for the severity vocabulary
(`Critical`/`High`/`Medium`/`Low`) and the `Issues Found` / `Recommendations` output shape, and
cite `context/standards/interactive-selection.md`'s `## Option Rendering Helper` section by name
for how each finding is rendered — never inline a truncation width literal or a lowercase
severity token.

**Scoping rule and loud-degrading threshold**: read the chosen target's own `files`/`lines`
figures from the `git diff --shortstat "<candidate>" "$work_ref"` STEP 2 already computed for it
— never recompute them here. At or under **50 files and 2,000 changed lines**, this pass
reviews the whole `<target>..${work_ref}` diff and the paragraphs below apply unmodified. Above
that threshold, a whole-diff in-command review with no subagent is not performable (a measured
703-file, 110,422-insertion diff produced an unscoped "nothing found" on no stated basis, not a
real review) — **degrade by name, immediately, before reviewing anything**: print `review
degraded: <files> files / <lines> changed lines exceeds the 50-file/2,000-line in-command review
threshold`, then narrow the subject to this task's own declared `file_scope`/plan-named files
when one applies, else to the most-recently-committed 50 files in the diff
(`git diff --name-status "<candidate>" "$work_ref"` ordered by `git log -1 --format=%cd --
<path>`, taking the first 50), and review only that narrower, named subject. Name the narrower
subject's path list in the output alongside the degradation line.

**Zero findings**: when the pass covered its **whole** subject (at or under the threshold, no
degradation), print one line — `reviewed <target>..<work_ref>; nothing found.` — ask no question
at all, and **IMMEDIATELY CONTINUE** to STEP 3. This bare line is **forbidden** when the pass
degraded: a degraded pass with no findings in its narrower subject instead prints `reviewed
<n>-file narrowed subject (degraded, full <target>..<work_ref> diff exceeds threshold); nothing
found there.` — ask no question, and **IMMEDIATELY CONTINUE** to STEP 3.

**One or more findings**: print a block, one line per finding (id, Title-Case severity,
location, one-clause description), followed by a footer line:
```
 1  High    path/to/file.ext:42    One-clause description of the finding
 2  Medium  path/to/other.ext      One-clause description of the finding

 apply all / apply some (say which) / skip / cancel
```
This footer is a rendering of the `AskUserQuestion` options below, never a second source of
truth for which arms are offered — the options array below is what actually determines what the
operator can choose.

Ask via `AskUserQuestion`:
```json
{
  "question": "Apply any of these fixes before dividing the branch?",
  "header": "Review Branch",
  "multiSelect": false,
  "options": [
    {"label": "apply all", "description": "Apply every finding above with Edit, then commit once"},
    {"label": "apply some", "description": "Say which findings to apply (free text)"},
    {"label": "skip", "description": "Apply nothing; continue to the division"},
    {"label": "cancel", "description": "Stop. Nothing is written or applied."}
  ]
}
```

**Response handling**:
- **"apply all" / "apply some"**: apply the selected fixes with `Edit`; confirm each edited file
  exists and is non-empty before committing. Commit **once**, via
  `bash .claude/scripts/git-commit-scoped.sh`, with an **explicit file list** of only the edited
  paths and **no** `--task` argument, message `slice: apply review fixes (<n> findings, <m>
  files)`. Recompute `work_sha="$(git rev-parse --short HEAD)"` and reprint `work ref
  <work_ref> at <work_sha>`; then **IMMEDIATELY CONTINUE** to STEP 3. On a commit failure, print
  the failure and **STOP** — never continue to STEP 3 on a half-applied tree.
- **"skip"**: apply nothing, write nothing, **IMMEDIATELY CONTINUE** to STEP 3.
- **"cancel"**: **STOP**, writing nothing and applying nothing.

**Local only**: this step's commit is local. STEP 2.5 never pushes, never opens a request, and
never mints a push grant — the push stays with `/please` and the forge call stays in STEP 7.

---

### STEP 3: The bar line (printed, no question)

**EXECUTE NOW**: This record ships only the shipped default — `1,500` added lines and `30`
files — printed as `default`. (The series schema also accepts `declared` and
`measured` sources for a future successor that populates them; this command never produces
either.)

Print:
```
bar        1,500 added lines / 30 files   default
```

**EXECUTE NOW**: print the greenness-verifiability line beside it, rendering the state STEP 1
already resolved (`greenness_closing_gate`, `greenness_project_gates_count`) into exactly one of
three states — never a boolean collapse of the two, since `closing_gate` alone governs whether a
post-build confirmation runs and `project_gates` alone governs whether STEP 4 can name a
predicted gate:
- **Neither declared** (`greenness_closing_gate` empty and `greenness_project_gates_count` is
  `0`):
  ```
  greenness  UNVERIFIABLE -- no verification_scope.closing_gate declared in this repository, and
             no project_gates declared either: /slice can neither predict nor later confirm it
  ```
  This reuses, verbatim, the exact phrase STEP 5's own skipped-no-command report already prints
  for the undeclared-`closing_gate` case, so the proposal-time and post-build surfacings read as
  one fact stated twice, not two different claims.
- **`project_gates` present, `closing_gate` absent** (`greenness_project_gates_count` is nonzero,
  `greenness_closing_gate` empty):
  ```
  greenness  no verification_scope.closing_gate declared in this repository -- no post-build
             whole-tree confirmation will run (STEP 5's exit-20 skipped report is still coming);
             STEP 4 predicts per slice against the <N> declared project_gates below
  ```
- **`closing_gate` present** (`greenness_closing_gate` non-empty):
  - **`--local-greenness` present**:
    ```
    greenness  verification_scope.closing_gate declared -- post-build confirmation WILL run at
               STEP 5/STEP 6 (today's behavior, unchanged); STEP 4 additionally predicts per
               slice against any declared project_gates
    ```
  - **`--local-greenness` absent**:
    ```
    greenness  verification_scope.closing_gate declared, but NO local verdict will be taken this
               invocation -- STEP 5/STEP 6 will not run the post-build confirmation; CI is the
               sole authority for this slice's greenness. Pass --local-greenness to reproduce
               today's behavior. STEP 4 still predicts per slice against any declared
               project_gates
    ```

**IMMEDIATELY CONTINUE** to STEP 4.

---

### STEP 4: Prompt 2 — the proposal

**EXECUTE NOW, before drafting anything**: the plan lookup (Decision D4). When
`admission_verdict == "refuse"` and `slice_grain == "milestone"` carried a carve-out through
STEP 2's **Otherwise** branch above, the same lookup was already performed there — reuse that
match, do not re-run it. Otherwise, perform it now: list `<plan_dir>/*.json`
(the directory `plan_dir` resolved in STEP 1); for each document found, select it when **all
three**:
- its `work_ref.name` resolves to the current work ref by a live `git rev-parse` comparison
  (mirroring STEP 2's own in-flight-series detection, so a renamed branch still matches), **and**
- its `target.remote` and `target.branch` equal the target resolved in STEP 2, **and**
- it carries no `retired` key. This is what stops an all-landed plan from becoming the mandated
  candidate — `reconcile` (STEP 1 above) is what sets the field, the moment every one of a plan's
  slices has landed on the target.

Three outcomes:
- **Zero matches**: no LIVE plan is present for this work-ref/target pair. Before proceeding to
  "Draft a candidate series document" below, separately check whether exactly one document in
  `<plan_dir>/*.json` matches the first two conjuncts above (work ref and target) **and does**
  carry `retired` — a plan that matched this cut but is spent, excluded only by the third
  conjunct. On a match, print the retired-match reporting branch below; either way (a retired
  match found, or no document at all), proceed to "Draft a candidate series document" exactly as
  if `--plan` had never been added to this command.
- **Exactly one match**: the matched document **is** the candidate document — do **not**
  re-derive from `roadmap_milestones`. Skip the drafting paragraph below entirely and go straight
  to "Validate the candidate document", with that document in hand. A hand-authored plan whose
  slices are not one-per-milestone is admissible here whenever `check` passes (record item (c));
  the milestone-derivation drafter below stays the default, never a requirement.
- **More than one match**: refuse by name — print every matching path — and **STOP**. Write
  nothing, and never fall back to picking one or to re-deriving from milestones; silently picking
  one is the exact failure mode this plan exists to close.

**The retired-match reporting branch** (reached only from the "Zero matches" bullet above, when
a retired document matches the work ref and target). Print, on its own labeled lines, the real
fact and the route out, then proceed to fresh drafting in the SAME invocation:
```
 plan       <plan_dir>/<series_id>.json matched this work ref and target, but is retired
            (<reason>: its content is already on <target>)
 route      proceeding with a fresh cut; the retired plan is left on disk and claims nothing
```
This is not a refusal, costs no second invocation, and in particular is **not** `22
target_not_ancestor` — that code was the wrong fact, computed against the plan's pinned
`work_ref.commit` (a dead draft tip) rather than the live tip, and it is now unreachable on this
branch because a retired document never becomes the candidate whose pinned commit `check` would
resolve. (See this same note repeated against the `22 target_not_ancestor` bullet below, so the
two statements cannot drift.)

Whichever branch supplies the candidate document (plan-sourced or freshly drafted below),
declare `<plan_dir>/**` on it as an entry in its own, already-existing `not_landing` array
(Decision D3) before validating: a tracked plan file is otherwise a `path_unassigned` refusal
against its own series, and a zero-hit `not_landing` glob is a reported no-op, never a refusal
(`glob_empty` was narrowed to slice globs only — see the validation bullets below). Exclude the
plan directory from the printed `defect` count the same way: it is never work attributable to no
task.

**EXECUTE NOW**: Draft a candidate series document (never the durable path yet — a throwaway
file under your own scratch area, or piped on stdin to `check`), never from the diff or the
directory structure of the changed paths. The drafting source branches on `slice_grain`
(STEP 1's own recorded value):

**When `slice_grain == "milestone"`** (today's default, from the declared roadmap milestones):
- Include **every** entry of `slice_target_ids` (STEP 1's own already-resolved all-ready array:
  every non-closed `roadmap_milestones` entry whose
  `milestone_maturity_evaluate "$state_file" "$archive_file" "<id>"` returned `ready`), in
  `roadmap_milestones` array order — the declared series order. **A refusing candidate is
  listed with its clause and blocks nothing**: it is not included as a slice, and it does not
  stop the enumeration at its own position. Do NOT re-evaluate here — STEP 1 already evaluated
  every candidate and recorded the verdicts; re-running the predicate would only risk
  disagreeing with the verdict lines the operator has already read.
  A single ready milestone yields a single slice — the common case, not a special case — and a
  mature branch commonly carries several, which need not be contiguous. The
  stop-at-the-first-refusal rule this replaces produced a ZERO-slice draft whenever the first
  open entry refused, which is the ordinary case on a branch carrying several milestones'
  finished work.
- Declare exactly one slice per included milestone: `id` derived from the milestone `id`,
  `title` from the milestone `title`, `paths` from
  `milestone_maturity_member_file_scope "$state_file" "$archive_file" "<milestone id>" <target> ${work_ref}`
  (the deduplicated, sorted union of its member tasks' recorded `file_scope` — the authoritative
  source of a slice's file set, never `modified_files`, which lives only in a task's own
  `.return-meta.json` and is deleted along with the task directory at archival — resolved
  through the live `<target>`->`${work_ref}` rename map, so a declaration authored at a path's
  pre-rename location emits its current location instead of a dead path nothing matches), and
  `depends_on` declared dependency-minimally: an edge from slice B to slice A exists only when
  some member task of B's milestone carries, in its own recorded `dependencies[]` (read from
  `active_projects[]` and the archive's flattened arrays — the same two stores
  `milestone_maturity_member_file_scope` already reads), a predecessor that is a member task of
  A's milestone, *and* A's milestone is itself included in this draft. A milestone's own member
  tasks are the `roadmap_milestones[].batches[].task_ids` union it already carries — the same
  membership source `milestone_maturity_member_file_scope` resolves against, never a
  re-enumeration. Series position alone is never such a declaration (array position is render
  and series order only — see `roadmap-format.md` — never a dependency) — a slice with no
  qualifying predecessor declares no `depends_on` at all and opens against the target, never
  against the slice before it.
- **Narrow the unions mechanically, through `slice-series.sh narrow` — never by hand.** Each
  `milestone_maturity_member_file_scope` output is a drafting **input**, never the answer.
  Assemble one skeleton document: the fields `check` reads; `slices` holding one entry per
  included milestone, in series order, with its **un-narrowed** union as `paths`; a top-level
  `pending_claims` array holding one `{"id": "<milestone id>", "paths": [<its union>]}` object
  per milestone in `refused_ids` (STEP 1's own carried-forward array; the same call with the same
  two trailing arguments); and `not_landing` holding the `<plan_dir>/**` entry stated above. Run
  it through the subcommand:
  ```bash
  bash .claude/scripts/slice-series.sh narrow <skeleton-path-or- "-" with the skeleton piped>
  ```
  It writes nothing and prints one JSON object. Its `document` **is** the candidate document;
  its `report` supplies every per-path figure this step prints below. Never produce either by
  reading the diff yourself: over several hundred paths, two readings of one prose rule yield two
  different candidates, and `check` accepts at most one of them.
  The script's own header (the `narrow` entry, rules 1 to 7) is the authority for what the
  subcommand does. In brief:
  - an entry is matched exactly as `check` matches it, so a directory entry (`dir/`) keeps its
    whole territory, and an entry reaching no difference path is dropped from this cut;
  - a path under the standing `specs/**` hold-back is never claimed;
  - a path two included milestones both declare gets exactly one owner: the milestone naming
    that exact path outranks one reaching it through a directory or pattern entry, and among
    equally specific claimants the earlier milestone in series order owns it;
  - a declared deletion stays in `paths`, and a rename's old half is claimed by whichever slice
    owns the new half;
  - every remaining modified or added path is folded into `not_landing`.

  A union entry that does not survive is dropped from **this cut's `paths` only**. It is
  **never** removed from the member task's own `file_scope`, which records what that task
  touched and is target-independent (see `context/standards/repo-level-declarations.md`'s
  `file_scope`-vs-`paths` subsection): a milestone already contained in one target still differs
  against another, so its union is correct for both cuts while its `paths` can only ever be
  correct for the cut in hand. The same holds for a path another milestone owns in this cut —
  both declarations are accurate, and neither is edited.
- **Entry forms are `narrow`'s output, never retyped.** A declared directory survives in the
  TRAILING-SLASH directory form (`dir/`) whenever its slice owns every difference path beneath
  it, and is replaced by the individual paths that slice still owns when another slice owns part
  of it. Do not rewrite either form by hand, and never produce `dir/*`:
  - `dir/*` is the one shape that passes `check` and silently drops content at `build`: the
    check-time matcher crosses `/` while git's `:(glob)` pathspec matches one level only, so a
    `dir/*` entry claims every nested path at validation and carries none of them into the
    slice's tree. `slice-series.sh` refuses that divergence by name (`40
    glob_drops_nested_paths`) when it is actual, and `narrow` replaces such an entry by the
    individual paths it reaches. Use `dir/` for the any-depth claim, or `dir/**` where an
    explicit glob reads better.
  - A trailing-slash entry absorbs a path a parallel commit adds beneath it; an individual-path
    entry does not, and such a new path belongs to no slice (`23 path_unassigned`). The pinned
    work commit — `work_ref.commit`, which `check`/`build` resolve before the moving tip — is
    what keeps an approved series valid regardless, and a later draft runs `narrow` again and
    picks the new path up.
- Leave every other declared field (`over_bar_reason`, `state: "proposed"`, etc.) at its default.

The grouping is declared by the milestone, not judged at draft time: no directory-structure
heuristic, no `modified_files`-as-hint, and no regrouping by what "reviews well together".

**When the included milestones cannot be partitioned by path (commit-cut, Decision D9's
`cut_commit` field).** The narrowing step above always yields a disjoint division: a path two
included milestones both declare lands **whole**, in its one owner's slice, carrying every
milestone's change to that file. That is the right division whenever those changes review well
together, and the proposal's `shared` block below names each such path, its owner and its other
claimants before anything is approved. It is the wrong division when each milestone's own change
to the SAME file must be reviewed with that milestone: no path declaration can separate two
changes to one file, and no re-declaration of either milestone's `file_scope` could either — both
declarations are accurate. Recognize this case from the `shared` block, never from a refusal (a
narrowed draft does not refuse `24 path_in_two_slices`), and act on it only when the operator
asks for it at the proposal's "revise": draft commit-cut slices for the affected milestones
instead of the path-grain division.

For each affected milestone, in the same enumeration order as the path-grain branch above: set
`cut_commit` to that milestone's own completion commit — the last commit, on the work ref's
first-parent history between the resolved target and the work ref, whose own changed paths
(`git diff-tree --no-commit-id --name-only -r <commit>`) intersect that milestone's own member
`file_scope` union, found by walking
`git log --first-parent --reverse --format=%H <target>..${work_ref}` oldest-first and keeping the
last candidate before the next included milestone's own first touching commit — and declare no
`paths` for that slice at all. Confirm the resolved commit with the operator before using it: this
is the one new judgment call this branch introduces, parallel to STEP 2's own target
confirmation, and the proposal table below shows it (`opens against` reads the resolved commit's
short sha for a commit-cut row, never `<target>`). **A mixed draft is never produced**: when any
milestone in this series is commit-cut, every other included milestone in the SAME draft that
cannot itself be path-grain-partitioned against it is ALSO drafted commit-cut, and a milestone
that CAN still be cleanly partitioned by path stays path-grain — `slice-series.sh` refuses
(`39 mixed_series_cut_commit`) only a document mixing the two kinds, never a document where every
affected milestone individually chose the mode that fits it; two separate single-mode documents
is the structure that always keeps both modes available. Depend-on edges between commit-cut
slices are never declared here: `check`'s own ancestry/ordering refusals (`37`/`38`) and
`build`'s own document-order chaining (`scripts/slice-series.sh`) are the ordering mechanism, not
a declared `depends_on`.

The grouping is declared by the milestone, not judged at draft time: no directory-structure
heuristic, no `modified_files`-as-hint, and no regrouping by what "reviews well together". This
holds for a commit-cut slice exactly as it does for a path-grain one — the branch above changes
HOW the boundary is expressed, never WHICH content belongs to which milestone.

**When `slice_grain == "goal"`** (`slice_target_id` names the goal, resolved ready in STEP 1):
- Resolve the goal's own declared `milestone_ids`, in **declared array order**, and call
  `goal_maturity_member_groups "$state_file" "$archive_file" "$slice_target_id" <target> ${work_ref}`
  (the same two trailing rename-resolution arguments as the milestone branch's call above,
  threaded straight through to its own internal `milestone_maturity_member_file_scope` calls).
  Each returned line is one compact JSON object, `{"members": [...], "paths": [...]}` — one line
  per group, already ordered by each group's lowest member's declared position (STEP 1's own
  already-ready verdict means every member is review-ready, so no further filtering is needed
  here, unlike the milestone branch's `ready`-run scan above).
- Declare exactly **one slice per returned group**: `id` and `title` derived from the group's
  `members` (e.g. the joined member ids, or the first member's own title when a single-member
  group), `paths` from the group's already-unioned, deduplicated `paths` array **run through the
  same `slice-series.sh narrow` call the milestone branch above makes** — one skeleton slice per
  returned group, in returned order, carrying the group's array un-narrowed, with the same
  `pending_claims` and `not_landing`, and `document` taken as the candidate. The group's array is
  the same kind of drafting input, carrying the same per-cut staleness, and the two branches must
  not diverge on this (this is
  the goal-level `file_scope` union — MERGE, never order — ruled on in
  `context/standards/repo-level-declarations.md`'s union/overlap subsection: an overlapping
  path is never split across two slices, because `ss_check_assignment_and_globs`'s
  `path_in_two_slices` refusal, slice-series.sh:381, exit 24, is independent of any `depends_on`
  edge, so ordering could never have resolved it instead), and `depends_on` declared by the same
  dependency-minimal policy the milestone branch states above, adjusted for this grain:
  `goal_maturity_member_groups` returns groups of *milestone* ids, so an edge from group B to
  group A exists only when a member task of any milestone in B carries a recorded
  `dependencies[]` predecessor that is a member task of any milestone in A, *and* A's group is
  itself included in this draft. Series position alone is never such a declaration here either —
  a group with no qualifying predecessor declares no `depends_on` and opens against the target.
  One group yields a single slice — the common case, not a special case, exactly as a single
  milestone does in the branch above.
- Leave every other declared field (`over_bar_reason`, `state: "proposed"`, etc.) at its default,
  exactly as the milestone branch does.

The grouping is declared by `goal_maturity_member_groups`, not judged at draft time — the same
"no directory-structure heuristic, no `modified_files`-as-hint, no regrouping by what reviews
well together" rule the milestone branch states applies here unchanged; this branch supplies a
different grouping INPUT, never a different grouping POLICY.

**The diff is a defect detector, never a partition source.** `narrow` applies this itself (its
rule 7) and the drafter adds nothing to it: every difference path that no included slice owns
**and whose status is not `D`** is appended to the candidate document's top-level `not_landing`
array. A `D`-status path, and the old half of a rename whose new half nobody owns, are
deliberately left OUT of this fold and left genuinely unclaimed: absorbing either into
`not_landing` would make `check` pass cleanly over content that never lands (see
`ss_check_no_unclaimed_deletions` in `scripts/slice-series.sh`). A deletion or rename nobody
declared must reach `check` as `36 unclaimed_deletion_or_rename`, a named, actionable refusal;
`report.unclaimed_deletions` lists each one before `check` runs. A folded path is work this cut
does not land — it is reported to the operator, never silently regrouped into a synthetic slice,
and never a reason to invent one for it. `specs/**` is held back automatically by
`slice-series.sh`'s own standing exclusion (task artifacts are never part of a reviewable slice,
and this holds for a deleted or renamed `specs/**` path exactly as it does for a modified one) —
`narrow` therefore neither claims such a path for a derived slice, nor enumerates it into
`not_landing`, nor reports it as a defect. The sanctioned way to land a `specs/` path in a slice
regardless is the operator declaring it in that slice's own `paths` at "revise", which always
wins over the standing holdback.

**The fold is reported in two halves, without changing `check` behavior at all.** Both come from
the `narrow` report, never from a second matching pass: `report.pending` lists each folded path
that a `pending_claims` entry matches — *claimed by a declared but not-yet-ready milestone* —
with the claiming milestone id (or ids) beside it, and `report.defect` lists each folded path no
such entry matches — *genuinely unclaimed*. Both halves are in the document's one `not_landing`
array; `check` sees one array either way, so this is purely a *reporting* split, carried forward
to the proposal table, trigger (B)'s arming condition, and the prep-task payload below. A path a
not-yet-ready milestone declares is **not** held back when an included milestone also declares
it: it lands with the included milestone, and `report.pending_overlap` names it, its owner and
the not-yet-ready claimants so the proposal can say so.

**Placement of a declared deletion or rename** (both branches alike; `narrow` applies it and the
drafter never re-places an entry by hand):
- A declared path whose difference status is `D` stays in `paths`. A deletion is part of the
  `--name-only` enumeration `check` partitions, so it must be owned like any other path; placed
  in `old_path_claims` instead it is owned by nothing and refuses `23 path_unassigned`.
- A rename's OLD half goes into the `old_path_claims` — a literal, never-glob array — of the
  slice that owns the NEW half, whichever half the member task declared. The old name never
  appears in that enumeration, so `paths` cannot hold it (`25 glob_empty`);
  `ss_check_no_unclaimed_deletions` (exit `36`) honors the claim on the same footing as `paths`.
  Entries there are matched by exact string equality: the real old path, never a glob.
- A declared entry matching nothing in this cut's difference is dropped from the cut. This
  target already contains that work, and the declaration itself is left as it is.

Validate the candidate document:
```bash
bash .claude/scripts/slice-series.sh check <candidate-path-or- "-" with the document piped>
```
This is the validation-only run the schema's candidate-document input exists for: it writes
nothing durable and produces exactly the counts this prompt needs. If `check` refuses, the
reason tells you what to fix before a table can even be shown:
- `path_unassigned` / `path_in_two_slices` / `glob_empty` / `glob_drops_nested_paths` — the
  candidate is not `narrow`'s own output: a plan-sourced or hand-authored document, or a draft
  edited after narrowing. `narrow` emits none of the four. On a fresh draft, re-run `narrow` on
  the skeleton rather than regrouping by hand; on a plan-sourced document, follow the
  plan-source branch below. `glob_empty` names slice globs only: a zero-hit `not_landing` glob
  prints a `not_landing_degraded=` note and the run continues.
- `unclaimed_deletion_or_rename` — a deletion, or the old half of a rename, in the live diff is
  claimed by no slice. `report.unclaimed_deletions` already named it. It belongs in the owning
  slice's `paths` (a deletion) or `old_path_claims` (a rename's old half) — never in
  `not_landing` — so it lands with the content it belongs to. When the operator names the slice
  it belongs to at "revise", add the path (for a rename, its new half) to that skeleton slice's
  `paths` and run `narrow` again.
- `depends_on_unknown` / `depends_on_cycle` — fix the declared edges.

**No refusal of a narrowed draft is ever grounds for removing a `file_scope` entry.** A
`file_scope` records what a task touched; it is accurate whether or not this cut's division
happens to need it, and a path two milestones both declare is resolved by `narrow` choosing one
owner for this cut, never by deleting either declaration.

**Trigger (A): a refusing `check` on the fresh-draft branch** (STEP 4's plan lookup above found
zero matching documents, so the candidate document was freshly drafted from `roadmap_milestones`
rather than read from `<plan_dir>`). The reachable refusal set here is exactly `27
depends_on_cycle` and `36 unclaimed_deletion_or_rename` (see `ss_check_depends_on` and
`ss_check_no_unclaimed_deletions` in `scripts/slice-series.sh`, and that script's own exit-code
table, for the full semantics each code carries) — every other declared code is unreachable on
this branch:
- `20 target_unresolvable` / `21 work_ref_unresolvable` / `22 target_not_ancestor` are already
  resolved at STEP 1 and STEP 2, before STEP 4 ever runs. In particular, `22
  target_not_ancestor` is not how a retired plan is ever reported: the plan lookup's own
  retired-match reporting branch above names the real fact (content already landed) and the
  route out directly, and a retired document never becomes the candidate whose pinned commit
  `check` would resolve against in the first place.
- `23 path_unassigned`, `24 path_in_two_slices`, slice-kind `25 glob_empty` and `40
  glob_drops_nested_paths` are unreachable because `narrow` produced the candidate: every
  difference path is owned by exactly one slice, folded into `not_landing`, or under the standing
  hold-back; every surviving entry reaches at least one difference path; and a one-level `dir/*`
  entry reaching a nested path is replaced by the paths it reaches. A `D`-status path nobody
  owns is not folded, but `ss_check_no_unclaimed_deletions` runs before
  `ss_check_assignment_and_globs`, so it is refused as `36` before `23` could see it.
- `26 depends_on_unknown` is impossible by construction: the dependency-minimal rule above
  declares an edge only when its predecessor milestone (or, at the goal grain, predecessor
  group) is itself included in this draft, and `narrow` removes a slice it omitted from every
  remaining slice's `depends_on`. `27 depends_on_cycle` is reachable: a task in milestone A
  depending on a task in milestone B, while a different task in B depends on a different task in
  A, is acyclic at the task layer but becomes a two-cycle once the dependency-minimal rule
  projects it onto milestones (or groups). `check` detects this projected cycle (exit `27`,
  covered by `test-slice-series.sh`), and trigger (A)'s own shared loop below handles the
  refusal — no cycle detector lives in this command.

Both reachable codes are task-*declaration* gaps, never something `/slice` itself should fix in
place: `27` means a pair of member tasks' own recorded `dependencies[]` edges, read straight
through, project onto a milestone- or goal-layer cycle; `36` means a deletion, or the old half of
a rename, in the live diff is declared by no included milestone's member task at all. Resolving
`27` means editing the offending task's own `dependencies[]` entry so the projected edge does not
cycle; resolving `36` means the task that deleted or renamed the path declaring it — an ADDED
`file_scope` entry, never a removed one, and never a `not_landing` entry — so `narrow` places it
with the content it belongs to. Each is work outside this command's remit, which is why the
remedy offered below (STEP 4's "create prep task" arm) is a created task, never an in-command
fix.
STEP 4b and STEP 2.5 are distinct surfaces: STEP 2.5 reviews the branch's own code before any
division is proposed; STEP 4b answers a task-declaration-layer gap discovered
while computing a division. They share no code, and neither is folded into the other.

**Behavior**: print `check`'s own refusal verbatim, then enter STEP 4's own response-handling
loop below (the adjust-bar / revise / approve / cancel loop, five-armed once the arm below
lands) — the SAME shared loop target the plan-sourced `--plan` branch's own refusal enters just
below, never a second prompt shape built for this branch alone.

**On the plan-source branch specifically** (STEP 4's plan lookup matched exactly one document): a
refusal here is staleness, not a defect to regroup by hand. What happens next depends on whether
this invocation itself carries `--plan`:
- **No `--plan` on this invocation** (record item (d)): print `check`'s own refusal verbatim,
  then one line — `Stale plan: re-run /slice --plan to update it before continuing.` — and
  **STOP**. Never fall back to milestone-derivation here: that would silently discard the
  operator's declared division, the exact defect this plan exists to close. (This bullet and its
  **STOP** stay exactly as recorded here — a plan-sourced refusal with no `--plan` is staleness
  with its own named remedy, not entry into trigger (A)'s shared loop above; do not unify the
  two.)
- **`--plan` on this invocation** (a re-run, Decision D5): a refusing `check` is the reason the
  operator ran `--plan` — not a stop. Print the refusal, print the moved block exactly as
  specified below the proposal table, and offer the same adjust-bar / revise / approve / cancel
  loop STEP 4's response handling already offers on an unmatched proposal.

An over-bar slice is never a reason `check` (or `build`) refuses: `ss_check_bar` reports it
per-row — an `over=yes` marker on its printed `SLICE ...` line, carrying any declared
`over_bar_reason` (`single_file` or `generated_tree`) through unchanged — and both commands
proceed past it. Show such a row's measured figures with an explicit over-bar marker (`OVER` when
no reason is declared, `OVER: <reason>` when one is) and sign it off at the same "approve"
question below: no second question, and "approve" is always offered.

Once `check` succeeds, print the proposal:
```
 id  title                          files   lines / bar     depends on   opens against
 a   <title>                           9     1,204 / 1,500   -            <target>
 b   <title>                          12     1,610 / 1,500   a            slice/<series_id>/a
 c   <title>                           1     3,300 / 1,500   -            <target>   OVER: single_file

 assigned     <assigned> of <diff_total> changed paths      unassigned <unassigned>   in two slices <in_two_slices>
 not landing  <not_landing> paths                            (listed on request)
 specs excluded  <standing_hits> paths (standing; task artifacts never land in a slice)
 pending      <n> paths claimed by a declared milestone not yet ready: <id>, ...   (listed on request)
 defect       <defect> paths attributable to no task at all   (listed on request)
 generated    none declared; every path counts toward the bar
 cost         <n> slices: <n> typed pushes and <n> /slice invocations, one slice at a time

 approve / adjust bar / revise (say what to change) / cancel
```
**When the draft carries at least one commit-cut slice**, add one more statement to the `cost`
line, printed immediately after its existing text, naming the boundary semantics a path-grain
reader would otherwise assume: "slice `<id>`'s boundary is the named commit's own tree, not a
path declaration — what it carries is that commit's content less the not-landing set, never a
subtraction over `paths`." This is stated once per commit-cut slice in the draft, not once per
proposal, so a mixed-mode-free series with several commit-cut slices names each by id.

**EXECUTE NOW**, immediately below the table and above the approve question, before the forecast
block: print `check`'s own `unfinished_milestone=<id> members_not_terminal=<ids>` line(s)
verbatim, one per line the command printed, as their own labeled block —
`scripts/slice-series.sh`'s own disclosure (ss_print_unfinished_milestone_notes), never
re-derived here:
```
 unfinished  m2 names 1 member not yet terminal: 507
```
Render each printed `unfinished_milestone=<id> members_not_terminal=<ids>` line into one such
row, naming the slice id and the member task numbers verbatim. Unlike the six fixed lines above,
this block is OMITTED entirely when `check` printed no such line at all — never a
zeros-shown-as-zero row, since the underlying disclosure itself only ever appears when a
cut_commit resolves to a milestone with a genuinely unfinished member (see that function's own
degrade-to-silence rule). This is a disclosure, never a refusal: the cut still proceeds to the
approve question below exactly as a clean check would, and the operator who approves it is the
one who decided an in-flight milestone's own unfinished work should still be cut now. Naming it
here, before approval, is what makes that an informed decision rather than a surprise discovered
only after the push.

**EXECUTE NOW**, immediately below the table and above the approve question: run the per-slice
predicted-gate-status forecast against the same candidate document `check` above just validated
(a positional path, or `-` with the document piped — the identical input shape `check` itself
accepts):
```bash
bash .claude/scripts/slice-gate-forecast.sh forecast <target> ${work_ref} <candidate-path-or- "-" with the document piped>
```
Print its output verbatim, one line per declared slice, as its own clearly labeled block —
textually and structurally separate from the `generated` line above, which is an unrelated
bar-counting exemption placeholder, never a greenness statement:
```
 forecast   a  RED typst-sync -- trigger 'src/*.lean' matched; missing generated path(s): generated/status.typ
            b  GREEN (no predicted gate conflict against the declared project_gates)
```
This script is fail-open, absolute, and never refuses or exits nonzero on an absence: when this
repository declares no `project_gates` at all (STEP 3's "neither declared" or a declared-
`closing_gate`-only state with no `project_gates`), it prints nothing, and this block is omitted
entirely rather than printed empty. `closing_gate` is never a subject of this report — it has no
`input_corpus` to narrow a prediction by, so it stays STEP 3's coarser declared-or-not statement
alone.
(Append ` / create prep task` to this footer line whenever trigger (A) or trigger (B) holds. This
footer is a rendering of the `AskUserQuestion` options below, never a second source of truth for
which arms are offered — the options array below is what actually determines what the operator
can choose.)
Every one of the seven fixed lines (`assigned`, `not landing`, `specs excluded`, `pending`,
`defect`, `generated`, `cost`) is always printed, with zeros shown as zeros — never omitted for a
zero count. `pending` is the fold's own not-yet-ready half — `report.pending` on a fresh draft,
its count and the distinct milestone ids its entries name — zero and no milestone ids listed
whenever `refused_ids` is empty or claims no folded path. `defect` is `report.defect`'s count.
`specs excluded` is `slice-series.sh`'s own standing `not_landing_standing=` count,
reported here even when `<standing_hits>` is `0`. State explicitly, once, beneath the table, a
one-line back-reference to the greenness state STEP 3 already printed and explained in full —
never a second restatement of it:
- **Neither declared**: "No per-slice check ran; nothing here proves slice `b` builds or passes
  without slice `c` — see STEP 3's greenness line above: this repository's undeclared greenness means
  `/slice` could never confirm it even after a build either."
- **`project_gates` present, `closing_gate` absent**: "No per-slice check ran; nothing here
  proves slice `b` builds or passes without slice `c` — see STEP 3's greenness line above, and
  the per-slice predicted-gate-status report below."
- **`closing_gate` present, `--local-greenness` present**: "No per-slice check ran; nothing here
  proves slice `b` builds or passes without slice `c` — see STEP 3's greenness line above."
- **`closing_gate` present, `--local-greenness` absent**: "No per-slice check ran; nothing here
  proves slice `b` builds or passes without slice `c` — see STEP 3's greenness line above."
**Nothing is written before approve.**

**Trigger (B): a succeeding `check` whose `defect` count is nonzero.** `defect` is exactly the
number the `defect` line above already prints — the size of `report.defect`, which excludes both
the standing `specs/**` holdback (counted separately as `specs excluded` above) and the declared
`<plan_dir>/**` `not_landing` entry (Decision D3, above; a path the skeleton's own `not_landing`
already matches is never folded) — never a new
computation, and never `check`'s own `not_landing=` field, which additionally counts every
declared `not_landing` glob hit, standing or otherwise. `defect` is
the genuinely-unclaimed half of the fold ONLY — explicitly **not** the whole fold, and **not**
the `pending` line's own count, which arms nothing. A nonzero `defect` here means real diff
content is attributable to no task at all; trigger (B) is what offers a remedy for that below,
rather than reporting only a printed number. A nonzero `pending` count alone, with `defect` at
zero, does **not** arm trigger (B): fifteen paths measured on one mature integration branch
belonged to fourteen other open milestones whose members were simply not terminal yet — the
ordinary state of such a branch, for which a prep task is the wrong remedy, since the
preparation those paths need is the ordinary completion of their own milestones, never a task
this command should offer to create.

**With `--plan` on this invocation and a plan already matched** (a re-run of an existing plan,
Decision D5): print, immediately below the table and above the approve question, a moved block
naming what `check` reports has changed since the plan was last written — there is no recorded
prior count to diff against (the schema carries none, and adding one would be the second schema
item 2 of this record's description forbids), so this states `check`'s own current figures, never
a delta against a stored count:
```
 moved      <n> paths now unassigned (not covered by any declared slice)
            <n> slice glob(s) now match zero difference paths: <id>, ...
```
Omit either line when its count is zero. This block is shown on both a succeeding and a refusing
`check` (see the staleness bullets above) — on a refusing `check` it accompanies the refusal
itself, not the table.

**On a fresh-draft proposal** (the candidate is `narrow`'s `document`): print, immediately below
the table and above the approve question, a shared-path block from `report.shared` — every path
two or more included slices declared, with the slice that owns it in this cut and the others
that declared it:
```
 shared     <n> paths declared by two or more slices; each lands whole with its owner
            <owner id>  owns <n>   also declared by <id> (<n>), <id> (<n>)
            <owner id>  owns <n>   also declared by <id> (<n>)
            <path>   owned by <owner id>   also declared by <id>, <id>
 early      <n> owned paths are also declared by a milestone not yet ready: <id> (<n>), ...
```
One summary row per owner is always printed. The per-path rows are printed in full when the
block names twenty paths or fewer, and on request otherwise. The `early` line comes from
`report.pending_overlap` and is omitted at zero. Omit the whole block when nothing is shared and
`early` is zero. Beneath it, state both consequences in full:
- A shared path lands **whole** in its owner's slice: every claimant's change to that file
  reaches review there, and the other claimants' slices declare it nowhere. To give a path to a
  different claimant, say so at "revise"; to review each milestone's own change to one file
  separately, ask for the commit-cut division described above.
- If a shared or `early` path changes again after its owner's slice is pushed — the ordinary
  case for a file a not-yet-ready milestone is still working in — `status` reports that slice
  `rebuild_due=yes`, and pushing the rebuild needs `--force-with-lease` on a branch already under
  review. That is the operator's call, surfaced here before approval rather than discovered after
  it.

**On an append proposal** (STEP 4c reached this prompt with a durable document in hand): print,
immediately below the table and above the approve question, a shared-path block naming every
path the new milestone's own derived territory claims that a locked `pushed` or `open` slice
already claims — the paths the subtraction in STEP 4c item 2 removed from the new slice:
```
 shared     <path>   kept by slice <id> (<state>)
            <path>   kept by slice <id> (<state>)
```
Omit the block entirely when nothing is shared. Beneath it, state both consequences in full:
- A shared path's later content reaches review through the **locked slice's own rebuild**, not
  through the new slice. The new slice declares it nowhere, so appending moves none of it.
- If a shared path has drifted since the locked slice was built, `status` reports that slice
  `rebuild_due=yes`, and pushing the rebuild needs `--force-with-lease` on a branch already under
  review. That is the operator's call, surfaced here before approval rather than discovered after
  it.

**Visibility rule**: the fifth option below (`"create prep task"`) is included in the options
array only when trigger (A) holds (this loop was entered from a fresh-draft `check` refusal
above) or trigger (B) holds (`check` succeeded and `defect > 0`); it is omitted otherwise, so a
clean proposal with no refusal and no defect still shows exactly the original four options.

Ask via `AskUserQuestion`:
```json
{
  "question": "Approve this proposal?",
  "header": "Confirm Slices",
  "multiSelect": false,
  "options": [
    {"label": "approve", "description": "Write the series file and build the next slice"},
    {"label": "adjust bar", "description": "Set a different lines/files bar and redraw the table"},
    {"label": "revise", "description": "Say what to change (regrouping, a different bar, dependencies, over_bar_reason)"},
    {"label": "cancel", "description": "Abort. Nothing is written."},
    {"label": "create prep task", "description": "Only when trigger (A) or (B) holds: create an ordinary task carrying this series' state instead of fixing it by hand now"}
  ]
}
```
Never add a second `AskUserQuestion` call anywhere in STEP 4 for this arm — it is one more entry
on this same question, per the visibility rule above, not a separate prompt.

**Response handling**:
- **"approve"**: with `--plan` on this invocation, **IMMEDIATELY CONTINUE** to STEP 4a.
  Otherwise, **IMMEDIATELY CONTINUE** to STEP 5.
- **"adjust bar"**: ask for the new lines/files pair as free text, substitute `lines` and `files`
  into the candidate document's `bar` object with `source` recorded as `chosen at prompt`,
  re-run `bash .claude/scripts/slice-series.sh check` against the candidate document, and return
  to the top of this step. This records the identical `chosen at prompt` outcome the `revise`
  path already records — a more discoverable route to the same outcome, not a new schema value.
  Writes nothing, matching `revise`.
- **"revise"**: ask what to change (free text — e.g. "split c by directory", "bar 2,000 / 40",
  "c over_bar_reason single_file"), re-draft the candidate document accordingly, and return to
  the top of this step. To give a shared path to a different claimant on a fresh draft, change
  the SKELETON — drop that path's entry from the skeleton slice that should not own it, or add
  the exact path to the one that should — and run `narrow` again; a skeleton is this
  invocation's scratch input, so this edits no task's `file_scope`. The bar, if replaced here,
  is recorded as `chosen at prompt` in the series document once written. Revise never writes
  anything either.
- **"cancel"**: print "Cancelled. Nothing was written." and **STOP**.
- **"create prep task"**: **IMMEDIATELY CONTINUE** to STEP 4b. Nothing about the series is
  written by choosing this arm: no series document, no `plan_dir` write, no ref — STEP 4b writes
  only the new task.

**The created task's description payload** (consumed only by STEP 4b below; this arm itself
writes nothing). The created task's `description` must carry, as a named, enumerated list,
everything the preparation work needs without ever re-running `/slice`:
1. The series' `target` (`<remote>/<branch>`) and `work_ref` (name and the resolved short sha),
   exactly as STEP 1 printed them.
2. The trigger kind that caused this offer — `(A)` or `(B)`.
3. **For trigger (A)**: `check`'s own refusal reason and message verbatim, plus the implicated
   slice id(s) and the milestone id(s) they derive from.
4. **For trigger (B)**: the genuinely-unclaimed half of the `not_landing`-folded defect path
   list only (the `defect` line's own count, never the whole fold), plus `diff_total`, plus the
   pending count and the not-yet-ready milestone ids the `pending` line named — so a reader can
   see what was deliberately excluded from this offer and why.
5. The derived `series_id`.
6. A closing statement of what "prepared" means for this trigger: for (A) on `27`, a corrected
   `dependencies[]` entry on the implicated task(s); for (A) on `36`, the deleted or renamed path
   declared by the task that removed it — an added `file_scope` entry, never a removed one; for
   (B), a stated disposition for every listed defect path. No trigger's preparation removes a
   `file_scope` entry.

**Acceptance bar**: a reader of the created task must need no `/slice` re-run to act on it — this
is the task description's own DONE WHEN clause for this payload, and every item above exists only
to satisfy it.

The description carries no task-number reference to this task or to any other task-management
metadata beyond the milestone/task ids items 3 and 4 above name as data (per
`rules/no-task-references-in-deliverables.md`).

---

### STEP 4b: The preparation-task arm

**EXECUTE NOW** (reached only when STEP 4's response handling above reached "create prep task"):

1. **Assemble the proposal.** Compose a title summarizing the trigger and target (e.g. `Prepare
   /slice <trigger kind> for <work_ref> -> <target>`) and the full description payload specified
   above under "The created task's description payload". Derive this proposal's own
   `file_scope` from the trigger: for trigger (A), the colliding/implicated paths named in
   `check`'s own refusal message; for trigger (B), the full defect path list. A non-empty
   `file_scope` here is what lets `audit-task-proposals.sh`'s specificity-and-dilution test
   actually run, rather than failing closed the way an empty declared scope would.
2. **Derive the slug** from the title using the same slug rules `/task` Step 5 uses (lowercase,
   underscores, special characters stripped, max 50 characters). This is the one value both the
   audit call's `--id` below and the write's `project_name` use, so the two agree and the
   verdict has a covering entry.
3. **Run the real audit**, creation-time call shape (a):
   ```bash
   bash .claude/scripts/audit-task-proposals.sh \
     --title "$title" --description "$desc" \
     --file-scope "$file_scope" --id "$slug" \
     > /tmp/slice-prep-audit-<series_id>.json
   ```
   Capture the output to a file; that file is passed as `--audit-verdict` to the write below.
4. **The conditional reconciliation gate**, by reference to `/task` Step 5.5's own behavior: when
   the verdict set the audit call above returns is non-empty (a prompt-worthy verdict was
   found), render the matched record(s) — naming the discharging artifact path for a
   `covered-by-closed` verdict, never a bare archived number — and ask, via `AskUserQuestion`,
   whether to create anyway, fold the finding into the matched record instead, or cancel; render
   any `scope-blind` verdicts compactly, as a count, per `audit-task-proposals.sh`'s own stated
   presentation expectation. When the verdict set is empty, skip this question entirely — the
   genuinely-new case gains no extra friction.
5. **Resolve topic and task_type**, per `context/patterns/topic-assignment-pattern.md`. Topic:
   Mode-B inheritance from the implicated milestone's member task's own topic; when more than one
   milestone is implicated, use the member task of whichever implicated milestone appears
   earliest in `roadmap_milestones` array order. When that inherited value is empty, fall back to
   Mode A's interactive picker (the mandatory-assignment universal fallback) — never leave the
   created task topicless. `task_type` is fixed at `meta` regardless of what the implicated
   milestone's own member task carries: the preparation work here is adding a missing
   declaration, correcting a `dependencies[]` edge, or deciding a defect path's disposition,
   which is `meta`-shaped work independent of the implicated domain.
6. **Write the task**, one `state-write.sh` call under `--allocate-into`, recording the allocated
   number in the same filter (the same `--allocate-into` call shape
   `agent-system/extensions/core/scripts/test-state-write-concurrency.sh` cases 10-15 exercise —
   `/slice` is this primitive's first production consumer):
   ```bash
   bash .claude/scripts/state-write.sh \
     '.active_projects += [{
        "project_number": $new_num,
        "project_name": $slug,
        "status": "not_started",
        "task_type": "meta",
        "topic": $topic,
        "description": $desc,
        "created": $ts,
        "last_updated": $ts
      }]' \
     --allocate-into new_num \
     --arg slug "<slug>" --arg topic "<topic>" --arg desc "<description payload>" \
     --arg ts "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
     --audit-verdict /tmp/slice-prep-audit-<series_id>.json \
     --session-id "sess_slice_<series_id>" \
     --regen-todo
   ```
   **The `--session-id` value deviates from `.claude/rules/git-workflow.md`'s
   `sess_{timestamp}_{random}` convention on purpose**: `state-write.sh` requires only that
   `--session-id` be non-empty (it is used solely for mutex-owner attribution), and a literal
   composed from the series identity (`sess_slice_<series_id>`) needs no extra binary grant on
   this command's deliberately narrow `allowed-tools` line.
7. **Register the topic**, after the write above (`manage-topics.sh set` exits 4 against a task
   not yet present in `active_projects`, so this must run after, never before or merged with, the
   write):
   ```bash
   bash .claude/scripts/manage-topics.sh set "<allocated number>" "<topic>" \
     2>/dev/null || echo "Warning: manage-topics.sh set failed for task <allocated number> (non-fatal)" >&2
   ```
   This non-fatal idiom matches `/review` Section 5 Step 4b's own call, not `/task` Create Mode's
   hard-error posture — the created task row is never rolled back on a `manage-topics.sh` failure
   either way.
8. **Print and STOP**:
   ```
   prep task created   #<allocated number>: <title>
   next: prepare it (research/plan/implement as its own task), then re-run /slice
   ```
   This arm writes no series document under `specs/.orchestration/slices/`, calls neither `next`
   nor `build`, creates no refs, prints no `/please push` line, and never dispatches the task it
   just created. The created task is an ordinary task: no `[HOLD]`, no dependency edge onto any
   existing task, and no priority elevation above the default.

---

### STEP 4a: The `--plan` terminal step

**EXECUTE NOW** (reached only when this invocation carries `--plan` and STEP 4's response
handling reached "approve"):

1. Allocate a `series_id` by the same work-ref-and-target derivation STEP 5 uses below — never a
   task number — so the plan and the series it may later become share one identity.
   **Re-identification, checked before using it**: check whether `<plan_dir>/<series_id>.json`
   already exists AND carries a `retired` key. When it does, that base id is spent — allocate
   `<series_id>-<n>` instead, trying the lowest `n >= 2` whose own derived path either does not
   exist or exists without `retired`, and use that id for the rest of this step. The derivation
   inputs are unchanged — (work ref, target), never content, never a task number — the suffix is
   a collision discriminator only, satisfying both halves of the description's own ask:
   re-identification is possible once every slice of the matched plan has merged, and
   `series_id` still carries no more than (work ref, target). An existing document at the
   derived path that does **not** carry `retired` keeps today's behavior verbatim: item 2 below
   overwrites it with the `slice: update plan <series_id>` message.
2. Attach `"landing_mode": "<resolved mode>"` (STEP 1's resolution) to the approved candidate
   document before it is written. **Write the STORED value only** — `"pr"` or `"squash"`, never
   the flag token `"stack"` (`context/contracts/slice-landing-modes.md`'s own stored-value row
   already rules this way): STEP 1's resolution already resolves `--stack` to the stored value
   `squash` before this point, so this attach is a literal copy of that already-resolved value,
   never a re-derivation from the flag spelling. This is the field's only write: set once, at the document's
   first durable write, and never rewritten by a re-run of an already-matched plan, an append
   (STEP 4c), or a repair (STEP 4d). Create `plan_dir` if it does not already exist, and write
   the approved candidate document to
   `<plan_dir>/<series_id>.json`. On a re-run of an already-matched plan, this overwrites the
   same path it was read from, leaving its own already-recorded `landing_mode` untouched (never
   re-attached from this invocation's own resolution); on a fresh plan, this is a new file.
   **Immediately after this write, before the printed success line**, commit that one file:
   ```bash
   bash .claude/scripts/git-commit-scoped.sh \
     --message "<msg>" --session "sess_slice_<series_id>" \
     -- <plan_dir>/<series_id>.json
   ```
   An explicit single-file pathspec only — never a directory pathspec, never a glob, per
   `rules/git-workflow.md`'s over-staging prohibitions. No `--task` argument, matching STEP
   2.5's own precedent (`/slice` carries no task number, and `git-commit-scoped.sh` documents
   the omitted form as byte-identical to a caller that never passes it). The commit fires on
   **both** write paths above: an overwritten-but-uncommitted plan is exactly as dirty as a
   freshly-written one, and nothing in the state-territory exclusion distinguishes them. Use
   `<msg>` = `slice: write plan <series_id>` on the fresh-write path and `<msg>` =
   `slice: update plan <series_id>` on the overwrite-an-already-matched-plan path.
3. **On commit success**: **STOP.** This path writes no document under
   `specs/.orchestration/slices/`, calls neither `next` nor `build`, creates no refs, and prints
   no `/please push` line. Print instead:
   ```
   plan written   <plan_dir>/<series_id>.json
   next:  review the plan, or edit it and re-run /slice --plan
          when ready to put it in flight, run /slice (no flag)
   ```
   **On commit failure**: still print the `plan written <path>` line above (the file is on disk
   either way, regardless of the commit outcome), then print a named warning instead of the
   `next:` guidance:
   ```
   WARNING: slice: failed to commit <plan_dir>/<series_id>.json -- commit it by hand before
            relying on a clean tree.
   next:  review the plan, or edit it and re-run /slice --plan
          when ready to put it in flight, run /slice (no flag)
   ```
   Never fold the failure silently into the success line: a silent swallow reintroduces the
   leak this phase closes, one step later and now unreported.

---

### STEP 4c: The append arm — one more slice on a series already in flight

**EXECUTE NOW** (reached only from STEP 5 item 1's append branch, or from STEP 6 item 3's
undeclared-ready-milestone bullet — never entered on its own). This arm adds **exactly one**
slice to an existing series document and changes nothing already in it. It never reorders, never
inserts below an open slice, and never edits a locked slice's declared `paths` — a changed
declaration on a `pushed` or `open` slice is the superseding-cut subject, and `check` refuses it
with exit `29` here exactly as it does anywhere else.

Throughout this arm, **locked slice** means a slice whose `state` is `pushed` or `open` — the
states Decision D9 freezes the declared `paths` of. A `merged` slice is not locked: it carries no
blocking request.

1. **Read the durable document and build the candidate as a jq add over its own bytes.** Read
   `specs/.orchestration/slices/<series_id>.json`, add exactly one slice object to its `slices`
   array, and write the result to a throwaway candidate path (your own scratch area, or pipe it
   to `check` on stdin). `check` the candidate before anything else:
   ```bash
   jq --argjson new "$new_slice" '.slices += [$new]' \
     specs/.orchestration/slices/<series_id>.json > <candidate-path>
   bash .claude/scripts/slice-series.sh check <candidate-path>
   ```
   `check` takes exactly one positional argument, the document path (or `-` for stdin); it reads
   `target` and `work_ref` from the document itself, never from a second or third argument.
   **Never draft a milestone-derived document and write it over the durable path.**
   `ss_check_locked_slice_paths` compares a candidate's locked slices against the durable
   document on `paths` and `old_path_claims` only — never `state`, `commit`, `ref`,
   `base_commit`, `base_slice`, or `request_url`. A redraft that agrees on paths but resets
   `state` to `proposed` and drops `request_url` therefore passes `check` with exit `0` while
   erasing the open request's own tracking, and nothing downstream notices. The jq add is what
   makes that shape unreachable: every locked slice's full record is carried through byte for
   byte because it is never re-authored.
2. **Derive the new slice's `paths` by subtraction.** Start from the new milestone's own derived
   territory:
   ```bash
   milestone_maturity_member_file_scope "$state_file" "$archive_file" "<new milestone id>" <target> ${work_ref}
   ```
   Then remove every path any **locked** slice already claims, matching with
   `_ss_path_matches_glob`'s own semantics rather than string equality: a locked entry ending in
   `/` matches every path beneath it at any depth (the matcher appends `*` to a trailing-slash
   pattern), and every entry is a shell glob, not a literal. A path left in both declarations is
   not a tolerable overlap — `ss_check_assignment_and_globs` refuses it with exit `24
   path_in_two_slices`, independent of any `depends_on` edge — so the subtraction is mandatory,
   not a tidiness step.
3. **Full-overlap stop.** When the subtraction leaves `paths` empty, **STOP before approval**.
   Print the locked slice(s) whose declarations claim every path of the new milestone's
   territory, by `id` and `state`, and state the disposition plainly: the new milestone's content
   reaches review through those slices' own rebuilds, not through a new slice, so there is
   nothing to append. Write nothing. An empty `paths` array is not refused by `check` — it
   contributes no glob entry to the zero-hit scan, so `25 glob_empty` can never reach it, and
   `build --only` would write an empty commit whose tree equals its parent's. The stop lives
   here, in the command text, rather than in the script, because a script-level refusal for an
   empty declaration would change `check`'s behaviour for every existing caller.
4. **Stacking.** `depends_on` on the new slice names the series' **last unmerged slice that has a
   commit**, so the request opens against that slice's branch through the base resolution that
   already exists (`ss_resolve_unmerged_base`), and STEP 7's retarget step moves it to the target
   once its predecessor merges. When the series' last unmerged slice is still `proposed` with no
   commit, say so before approval: `build --only` will print
   `SLICE <new-id> waiting unmerged_depends_on=<id>` and exit `0` without building, and an exit-0
   run that built nothing must never be reported as a successful append.
5. **Work-ref bookkeeping.** Advance the document's recorded `work_ref.commit` to the tip the new
   slice is cut from. State what this is and is not: `work_ref.name` resolves live on every read,
   and `work_ref.commit` is consulted only as the fallback for a name that does not resolve. The
   advance is fallback accuracy and self-description. It is not what makes the append see the new
   content — the live name already does that.
6. **One approval.** Present the candidate through STEP 4's existing proposal table and its
   single `AskUserQuestion` with its existing four-option array, showing the locked slices as
   context and the new slice as the only change, with the shared-path disclosure block STEP 4
   already defines printed below the table and above the question. Add no second question
   anywhere in this arm.
7. **On approval, write and build.** Write the approved candidate over
   `specs/.orchestration/slices/<series_id>.json`, then build the one new slice by name:
   ```bash
   bash .claude/scripts/slice-series.sh build --only <new-id> specs/.orchestration/slices/<series_id>.json
   ```
   **Name `--only` explicitly; never a bare `build`.** `ss_cmd_build` re-derives every
   non-`merged` slice on each invocation, so a bare `build` would rebuild the open slice and move
   its ref out from under its reviewer. `--only` skips every other slice before parent
   resolution, overlay, and the compare-and-swap, which is also why a locked slice reported by
   `status` as `own_path_drift=yes rebuild_due=yes` is **reported and never rebuilt** as a side
   effect of appending: its drift is the operator's to act on, in its own invocation, not this
   arm's to silently resolve.
8. Then continue exactly as STEP 5 item 4 onward: the `--local-greenness` branch, the single
   `<id> built <short sha> /please push <remote> slice/<series_id>/<new-id>` line, and the
   closing `then: /slice`. **Do not push. Do not invoke the forge CLI here. Do not create a pull
   request.**

---

### STEP 4d: The repair arm — a pushed/open slice gains one declared deletion

**EXECUTE NOW** (reached only from STEP 5 item 1's repair branch — never entered on its own).
This arm repairs exactly **one** locked slice whose declared `paths`/`old_path_claims` were
missing a deletion: a target-only path the series' own work ref deleted after that slice was
already pushed, which `ss_check_locked_slice_paths` admits as a superset-by-deletion-only
redeclaration (Decision D9 below) without tripping exit `29`. It changes nothing else: no id is
added or dropped, no other locked slice's fields move, and the request stays open throughout.

1. **The candidate is the durable document with exactly one change**: the repaired slice's
   `paths` and/or `old_path_claims` gain the missing deletion-shaped entry or entries. Build it
   as a jq update over the durable document's own bytes, the same discipline STEP 4c's item 1
   uses, so every other slice's full record — `state`, `commit`, `ref`, `base_commit`,
   `base_slice`, `request_url` — is carried through byte for byte.
2. **`check` the candidate before anything else**:
   ```bash
   bash .claude/scripts/slice-series.sh check <candidate-path>
   ```
   `check` takes exactly one positional argument, the document path (or `-` for stdin); it reads
   `target` and `work_ref` from the document itself, never from a second or third argument.
   A candidate this arm was reached with already satisfies the repair branch's own admission
   test (STEP 5 item 1), so this `check` is confirmation, not discovery — but it still must run
   and still must pass before anything is written.
3. **One approval.** Present the candidate through STEP 4's existing proposal table, with the
   locked-slice diagnosis shown as context and the repaired slice's added entry or entries named
   as the only change. State plainly, in the same prompt, that this is a re-cut **in place**: the
   slice's request stays open, its id is unchanged, and only the missing deletion is being
   added — never a new slice, never a dropped one. Add no second question anywhere in this arm.
4. **On approval, write and build.** Write the approved candidate over
   `specs/.orchestration/slices/<series_id>.json`, then rebuild the one repaired slice by name:
   ```bash
   bash .claude/scripts/slice-series.sh build --only <id> specs/.orchestration/slices/<series_id>.json
   ```
   **Name `--only` explicitly; never a bare `build`.** Exactly as STEP 4c's own item 7 explains,
   a bare `build` would re-derive every other non-`merged` slice too. The build records the
   supersession (prior commit, the paths/old_path_claims added, and the reason) into the
   document's own `supersession` field for the repaired slice — a disclosure record, read by
   nothing downstream in this command.
5. **Print the result and the push line.** The repaired slice's head has moved, and it was
   already pushed once, so the operator's next action is a force push under the grant that
   already exists for this case:
   ```
   <id>  repaired  <short sha>   /please push <remote> slice/<series_id>/<id> --force-with-lease
   then: /slice
   ```
   `<short sha>` is the repaired slice's new built commit. **Do not push. Do not invoke the forge
   CLI here. Do not create a pull request, close one, or retarget one.** This is the SAME
   `--force-with-lease` grant STEP 7's own rebuild-due branch already prints for the unrelated
   rebuild-on-merge case — one push grant, reused at a second call site, never a new consent
   surface.
6. **The CI tracker's pre-repair record is now stale, by the tracker's own existing mechanism.**
   `scripts/slice-ci-tracker.sh check`, run on a later invocation, compares its recorded
   `head_sha` against the slice's current built `commit` in the document and reports `stale` —
   no code in that script changes for this arm. A stale report here is expected and informative,
   never a defect to chase: it means the operator's next `slice-ci-tracker.sh record` (after the
   force push lands) should re-record against the new head.

**STOP** here for this invocation. The operator now runs the printed `/please push ...
--force-with-lease` line and returns later with `/slice` to continue.

---

### STEP 5: On approval

**EXECUTE NOW** (reached only when this invocation does **not** carry `--plan`):

1. Allocate a `series_id` (short, stable, derived from the work ref and target — never a task
   number). **Before anything else** (the same re-identification check STEP 4a item
   1 performs on its own write): check whether `<plan_dir>/<series_id>.json` already exists AND
   carries a `retired` key. When it does, that base id is spent — allocate `<series_id>-<n>`
   instead, trying the lowest `n >= 2` whose own derived plan path either does not exist or
   exists without `retired`, and use that id for the rest of this step. This keeps the plan and
   series namespaces sharing one identity even after a retirement, and is the only new behavior
   this item introduces when no plan at the base id is retired — the ordinary case, where this
   check changes nothing and today's behavior continues verbatim below. **Before writing
   anything** (Decision D8): check whether `specs/.orchestration/slices/<series_id>.json` (the
   id as settled by the re-identification check just above) already exists.

   **When it does not exist**: attach `"landing_mode": "<resolved mode>"` — the STORED value
   only, `"pr"` or `"squash"`, never the flag token `"stack"` (same cross-reference as STEP 4a
   item 2: `context/contracts/slice-landing-modes.md`'s stored-value row; STEP 1's resolution is
   already this stored value, so this attach is a literal copy, never a re-derivation) — to the
   approved candidate document, then write it to that durable path. This is the field's
   only write — set once, at the document's first durable write, and never rewritten by a
   re-cut, an append (STEP 4c), or a repair (STEP 4d). This is the first durable write of this
   invocation. Continue to item 2.

   **When it does exist**: print the diagnosis first, then branch. The diagnosis is printed on
   **all three** branches below, identically — on the append and repair branches it is the
   locked-slice context the approval prompt is required to show, and on the refusal branch it is
   the refusal itself.
   Print that path and its current slice states (`bash .claude/scripts/slice-series.sh status
   specs/.orchestration/slices/<series_id>.json`), then, for every slice whose `state` is
   `pushed` or `open` (the states Decision D9 below locks against being dropped — a `merged`
   slice is never printed here, since it carries no blocking request and a re-cut may drop it
   freely), name that slice's `id`, `state`, and `request_url` (`-` when none is recorded) on
   its own line — these are exactly the slices a re-cut cannot touch, short of the one narrow
   superset-by-deletion-only repair the repair branch below admits. State up front, in the
   same message, that `abandon` (STEP 6)
   refuses with exit `33` while any of those slices still carries an open request (a recorded
   `request_url`, or a resolvable remote ref) — so simply running `abandon` next is not itself the
   escape. The escape is: close the request on the forge by hand first (merge or close it there —
   this command never does either), then re-run `abandon`, which notices via its own read-only
   forge reconciliation (see "The visible stack and re-derive, never rebase" below) and clears.

   Then compare the fresh STEP 4 draft against the durable document, slice by slice:
   - **Append branch** — reached only when the draft declares **every** id the durable document
     declares, each with a byte-identical `paths` array and a byte-identical `old_path_claims`
     array, **and** adds exactly one id beyond them. The milestone that one added id derives from
     is the milestone to append. **IMMEDIATELY CONTINUE** to STEP 4c, carrying the durable
     document, the added milestone's id, and the locked-slice diagnosis just printed. Nothing is
     written before STEP 4c's own approval.
   - **Repair branch** — reached only when every declared id matches the durable document's own
     ids (none added, none dropped), and for exactly one `pushed`/`open` locked slice the draft's
     `paths` and/or `old_path_claims` are a superset of the durable set, with the added entries
     naming a declared deletion the slice was missing (`check` admits this without exit `29`,
     per the narrow allowance Decision D9 below documents). **IMMEDIATELY CONTINUE** to STEP 4d,
     carrying the durable document, the one repaired slice's id, and the locked-slice diagnosis
     just printed. Nothing is written before STEP 4d's own approval.
   - **Continuation branch** — reached when no slice in the durable document is `pushed` or
     `open` (every declared slice is `merged`), the draft drops only `merged` ids relative to the
     durable document, and every id the draft retains carries a byte-identical `paths` array and
     a byte-identical `old_path_claims` array. `ss_check_locked_slice_paths`
     (`slice-series.sh:1108-1130`) is the authority for admitting this: dropping a `merged` id is
     permitted outright — a merged slice carries no outstanding review, so there is nothing this
     check locks against its removal — while a *retained* id's `paths`/`old_path_claims` stay
     immutable in all three states (`pushed`, `open`, and `merged` alike). Because nothing locked
     is being touched in place, this draft is neither an append (it drops ids, which the append
     branch never does) nor a repair (it is not a superset-by-deletion-only redeclaration of one
     still-locked slice): **write the approved candidate over the durable path and build
     normally**, continuing to item 2 below, rather than routing through STEP 4c or STEP 4d.
   - **Refusal branch** — every other case, including a draft that drops a `pushed`/`open` id,
     adds more than one id without matching the append branch above, or changes a locked slice's
     `paths`/`old_path_claims` in a way the repair branch above does not admit (a live addition, a
     path moved to a different slice, a `depends_on` change, or a retarget). Direct the operator
     to the escape above and **STOP**. Write nothing; this is a pure read-then-stop, never a
     deletion — `abandon` remains the only code path that ever deletes a series document. The
     refusal is unchanged in this case: `check` on such a candidate refuses with exit `29
     locked_slice_paths` exactly as it does today, and `abandon` keeps its exit `33` meaning.
2. **In `--stack` mode, build the WHOLE SERIES in this one invocation** — this is the mode's
   entire point, and `next`/`build --only` one-at-a-time selection is not its driver:
   ```bash
   bash .claude/scripts/slice-series.sh build specs/.orchestration/slices/<series_id>.json
   ```
   No `--only` selector. Every ready slice is built as a local branch chained on its
   predecessor's own freshly built commit from this same invocation, the local target is
   fast-forwarded onto the last of them, and the script reports one `TARGET <branch> advanced
   <old> -> <new> last_slice=<id> remote=<remote>` line for the series. Print every returned
   `SLICE <id> built ...` line and that one `TARGET ...` line, then go to item 4 (greenness) and
   item 5 (the single push line) — skipping the `next`-driven branch below entirely, which
   exists only for `pr` mode.
   Three refusals this build can report, each by name and each leaving refs where they were:
   `42 target_checked_out_in_worktree` (the target branch is checked out somewhere — switch that
   worktree off it), `43 target_advance_not_fast_forward` (the local target has diverged from the
   resolved target — run `merge-up`, or reconcile the local branch with its remote, first), and
   `30 ref_compare_and_swap_conflict` (a ref moved concurrently — re-run). Print the refusal
   verbatim and **STOP**; never force a ref and never retry with a different form.

   **In `--pr` mode, build the WHOLE SERIES too**, for the same reason: STEP 4 drafted every
   ready milestone, and a `--pr` run pushes every ready slice's branch and opens its request in
   the same run.
   ```bash
   bash .claude/scripts/slice-series.sh build specs/.orchestration/slices/<series_id>.json
   ```
   No `--only` selector, and no target advance — that is the stack mode's own mechanism and
   `build` performs it only in that mode. Print every returned `SLICE <id> built ...` line, then
   go to item 4 (greenness, per slice) and item 5 (one push line per slice).

   **THE DEPENDENT-CHAIN RETARGET COST, STATED HERE AND NOT DISCOVERED AT OPEN TIME**: a slice
   with a `base_slice` opens its request against its PREDECESSOR'S branch, not against the
   target. Each time a predecessor merges, every dependent's already-open request must be
   retargeted to the target (STEP 6's "A base retarget due" bullet offers it; STEP 7 performs it,
   only on an explicit yes). Since `depends_on` is now declared dependency-minimally rather than
   as a blind chain, the cost is bounded by the number of slices that actually carry a declared
   edge to a still-unmerged predecessor — at most one retarget per declared edge, commonly zero
   for a series whose milestones cross no dependency boundary, and never the `n-1` a blind
   ten-slice chain used to cost regardless of content. An INDEPENDENT slice bases on the target
   directly and carries none of it. Print this cost, with the actual count for this series,
   alongside the proposal — the operator chooses `--pr` or `--stack` knowing it, rather than
   meeting it one retarget at a time.

   **In `pr` mode, the one-slice-at-a-time path** remains available for a single-slice
   continuation; ask which slice is next:
   ```bash
   bash .claude/scripts/slice-series.sh next specs/.orchestration/slices/<series_id>.json
   ```
   This is a pure read: it selects the single next uncovered slice, normally by
   `roadmap_milestones` array order, falling back to the document's own slice array order when
   no slice id anywhere in the document matches any open milestone id (a wholly content-keyed
   document); coverage is read from the document's own `slices[].state` in either case — no
   ranking, no second input. Branch on its output:
   - **`declared=yes`**: build exactly that one slice —
     ```bash
     bash .claude/scripts/slice-series.sh build --only <id> specs/.orchestration/slices/<series_id>.json
     ```
     Because `check` already succeeded against this exact document in STEP 4 and nothing about
     the repository changed since, `build --only` refuses nothing structural here for a
     declared id; it cannot report **waiting** either, since a milestone `next` names is only
     ever the series' own next-in-order slice, never one still blocked on an unmerged
     predecessor two or more deep.
   - **`declared=no`**: this one milestone has no matching slice in the document, and the
     document still holds at least one slice id matching some other open milestone — which is
     why the series-order fallback above did not engage. It does not mean the series has run out
     of slices. Print one line naming the milestone `next` reported with no matching slice, and
     **stop without building**: a fresh STEP 4 draft addressing that one milestone, not
     necessarily the whole series, is what continuing needs.
   - **`next` prints nothing** (every milestone closed or covered): print one line stating
     nothing is left to cut, and **stop**.
3. The union — the target's tree overlaid with every built slice equals the work ref's tree on
   every assigned path — needs no separate runtime check here: STEP 4's `check` already proved
   every difference path is assigned to exactly one slice, and the overlay primitive `build`
   uses is the same one the script's own suite statically proves preserves that assignment.
4. **On the `declared=yes` path**, immediately after the `build --only` success and before the
   always-printed `/please push` line (item 5 below), branch on `--local-greenness`:
   - **`--local-greenness` present**: run
     ```bash
     bash .claude/scripts/slice-greenness.sh check --only <id> specs/.orchestration/slices/<series_id>.json
     ```
     and print its per-slice line verbatim. Three printed outcomes, each named:
     - **A clean verdict** (exit `0`): print the line as-is.
     - **A new-regression or undeclared-dependency verdict** (exit `30` or `31`): print the
       line(s) as-is, which already name the finding class (`[UNDECLARED-DEPENDENCY: ...]` for
       the latter).
     - **A skipped-no-command report** (exit `20`): print the report verbatim. This is exactly
       the undeclared-`closing_gate` state STEP 3's greenness line already named before this
       build ran — back-reference it rather than re-explaining: **no greenness claim was made**
       for this slice, consistent with that line, never let the absence of a verdict read as
       green.
     This call performs no push, no forge call, and no write outside its own cache directory
     under `specs/.orchestration/slices/<series_id>/greenness/` — it is read-only with respect
     to the series document and the working tree, so it introduces no new mutation surface to
     this step.
     The verdict is **printed, never gating**: the `/please push` line in item 5 below is still
     printed on every outcome, including a red one — the operator decides whether to push a
     slice with a known new regression, now knowing rather than not knowing.
   - **`--local-greenness` absent**: run no capture. Print one explicit not-measured line,
     back-referencing STEP 3's own `--local-greenness`-absent branch rather than repeating its
     "CI is the sole authority" clause a second time:
     ```
     greenness  not measured for <id> this invocation (no --local-greenness) -- see STEP 3's
                greenness line above
     ```
     and continue to item 5, whose `/please push` line is unchanged and still prints on every
     outcome.
5. On the `declared=yes` path, print exactly one line, from `build --only`'s own output,
   followed by the always-printed closing line. The printed push line branches on this
   invocation's resolved landing mode (STEP 1).

   **In `--pr` mode**: one line per built slice, and ONE typed line for the whole series.
   ```
   a  built  <short sha>   push: slice/<series_id>/a -> <remote>
   b  built  <short sha>   push: slice/<series_id>/b -> <remote>   (base slice a)
   grant: /slice --pr        mints one series-scoped grant per unmerged slice
   then: /slice
   ```
   `<short sha>` is the first 7-12 characters of the slice's built commit.

   **The typed line is `/slice --pr` itself, not N separate `/please push` lines.** A typed
   `/slice --pr` is `hooks/please-grant.sh`'s fourth mint prefix and mints the series-scoped
   `push_slice_series` class: one grant per unmerged slice of this series, each bound to this
   series' `slice/<series_id>/*` ref pattern and to its PINNED work commit, consumed one at a
   time by `guard-git-push.sh`. One typed line authorizes the whole series' pushes, where the
   closed `push_branch` grammar would have cost one typed line per slice.
   `guard-git-push.sh` still admits each push only on a live, matching, fresh grant: a force
   form, a ref outside `slice/<series_id>/*`, and any ref in another series are all refused
   whatever is live. Run each push UNDECORATED, per the warning below.

   For a single-slice continuation reached through `next`/`--only`, the pre-existing closed form
   is still correct and unchanged:
   ```
   a  built  <short sha>   /please push <remote> slice/<series_id>/a
   then: /slice
   ```
   The closing `then: /slice` line is always printed, on every branch in item 2.

   **In `--stack` mode**: exactly ONE push line, for the TARGET, for the whole series — never
   one per slice. Print each built slice's own report line first, then the single closing pair:
   ```
   a  built  <short sha>   (local only, not pushed)
   b  built  <short sha>   (local only, not pushed)
   target  <target-branch>  advanced to <short sha of the last slice>
                            /please push <remote> <target-branch>
   then: /slice
   ```
   This is the **closed** `/please push <remote> <branch>` grammar, not the open `git_command`
   form the per-slice colon refspec needed: the ref being pushed is now an ordinary branch name
   with no `src:dst` colon in it, which is exactly what the closed grammar resolves
   (`refs/heads/${REF}`). The colon-bearing form is no longer printed in this mode at all,
   because no slice branch is pushed in this mode at all.

   **Print this warning immediately beneath that push line, every time**:
   ```
   run that line EXACTLY as printed, with nothing appended -- a trailing redirection
   ('2>&1', '>file', '>>file') is counted by the push guard's argv scan as a SECOND REFSPEC,
   and a multi-refspec push is never grant-authorizable
   ```
   The guard's own token loop now filters redirection-shaped tokens, so a decorated invocation
   survives on a current deploy; the warning stays because the exclusion it describes is checked
   BEFORE any grant lookup, so on a repository still running an older deployed hook a live,
   correct grant cannot rescue a decorated line — and the symptom (a categorical refusal naming
   refspec count, not the grant) gives no hint that the decoration is the cause.

   This push is a plain non-force push of a local branch the remote target is strictly behind, so
   a target that advanced on the remote in the meantime makes it fail loudly as a
   non-fast-forward — the correct fail-safe. The remedy then is `slice-series.sh merge-up`
   followed by a fresh `/slice`, not a force push.
6. **Do not push. Do not invoke the forge CLI here. Do not create a pull request.** This step
   ends with the operator holding one typed line, not with anything sent anywhere.

**STOP** here for this invocation. On the `declared=yes` path, the operator now runs the one
printed `/please push ...` line (only one push grant is live at once) and returns later with
`/slice` to continue. On `declared=no` or exhaustion, there is nothing to push yet; the operator
acts on the printed line instead (drafting the next STEP 4 proposal, or nothing further).

---

### STEP 6: The continue step (a later `/slice` while a series is in flight)

**EXECUTE NOW** (reached either from STEP 2's `continue` choice or because exactly one in-flight
series exists and resolution found it unambiguous):

1. Run the report:
   ```bash
   bash .claude/scripts/slice-series.sh status specs/.orchestration/slices/<series_id>.json
   ```
2. Print one state line per slice from that output (local/remote ref state, `merged`,
   `rebuild_due`, `own_path_drift`, `base_slice`, `base_state`).

   To discard this series entirely instead of continuing it, run
   `bash .claude/scripts/slice-series.sh abandon specs/.orchestration/slices/<series_id>.json`:
   it deletes the series document and every local ref it records, reporting exactly what it
   removed, and refuses — deleting nothing at all — if any slice has a pushed remote ref or a
   recorded `request_url`.
3. Ask, via `AskUserQuestion`, **only what is due** — omit any bullet below with nothing to act
   on:
   - **A milestone that is ready and not yet declared in this series** (placed first because it
     is the only bullet here that can add a slice, and because a completed milestone is the
     expected next action under the standing direction that work progresses towards milestones
     and a completed milestone is sliced, submitted, and stacked). Compute the set here, in this
     command, with no call to `slice-series.sh next` — `next` answers about slices the document
     already declares and can never report a milestone the document has never heard of, and the
     single existing `next` invocation in STEP 5 item 2 is left exactly as it stands:
     - Enumerate `roadmap_milestones` in array order, skipping every entry whose
       `progress.status` is `closed`.
     - Keep the ids `milestone_maturity_evaluate "$state_file" "$archive_file" "<id>"` returns
       `ready` for. This predicate answers readiness alone; it does not distinguish a milestone
       already cut into a slice from one never cut, which is exactly why the next step is needed
       rather than optional.
     - Subtract every milestone id the durable document already declares a slice for. What
       remains is the ready-and-undeclared set.
     - Offer append for the **first** remaining id, naming it and its title. On acceptance,
       **IMMEDIATELY CONTINUE** to STEP 4c with that milestone id and this step's own `status`
       output in hand. Omit this bullet entirely when the set is empty.
   - **A selection over slices eligible to open** (reached only when this series' resolved
     `landing_mode` is `pr`; in the stack mode this bullet, the reviewer candidate pool, the
     per-slice body gate, the reviewer question nested in it, and the base-retarget bullet below
     are all replaced by the merge-up and stack-mode landing push bullets below this one): build
     the eligible set — every slice whose
     remote ref equals its recorded commit (`remote_matches_recorded=yes`, from this step's own
     `status` run above) and that has no `request_url` yet. Print the full eligible set first,
     one line per slice, naming its id, title, derived base (its unmerged dependency's branch, or
     the target when it has none), head, and whether `status`'s own `open_deferred` field reports
     `true` (`deferred last round`) or not (`not yet considered`) — the operator sees the whole
     picture before any question is asked, regardless of how many chunks the question below is
     split into. Then ask, via `AskUserQuestion` with `multiSelect: true`, chunked to at most 4
     options per question (the documented 2-4 ceiling), until every eligible slice has been
     offered exactly once:
     ```json
     {
       "question": "Which of these slices should open now?",
       "header": "Select To Open",
       "multiSelect": true,
       "options": [
         {"label": "<id>: <title>", "description": "base <derived-base>, head slice/<series_id>/<id> — deferred last round | not yet considered"}
       ]
     }
     ```
     **In a `--pr` run that has just pushed, every eligible slice is offered in this same
     invocation and every selected one is opened in this same invocation** — the mode's whole
     point is that pushing and opening happen together, not one slice per `/slice`. The chunking
     above exists to respect `AskUserQuestion`'s own 2-4 option ceiling, never to spread one
     series' opens across several invocations.

     **Disposition, for every eligible slice, whether selected or not**:
     - **Not selected**: run
       `bash .claude/scripts/slice-series.sh defer specs/.orchestration/slices/<series_id>.json <id>`
       so the deferral is durable, and print one line per deferred slice stating it stays built
       and held back — this is how a later invocation tells a deliberate deferral from a slice
       that was simply never considered.
     - **Selected**: if it already carries `open_deferred` from a previous round, first run
       `bash .claude/scripts/slice-series.sh defer specs/.orchestration/slices/<series_id>.json <id> --clear`;
       then proceed, in order, to the per-slice body gate below.
   - **The once-per-series merge-up** (reached only when this series' resolved `landing_mode` is
     the stack mode, and placed BEFORE the landing-push bullet below because every later cut
     depends on it): when `status`'s own run above, or a `check` against this document, reports
     the target is no longer an ancestor of the work ref (`22 target_not_ancestor`), run
     ```bash
     bash .claude/scripts/slice-series.sh merge-up specs/.orchestration/slices/<series_id>.json
     ```
     and print its one returned line verbatim — either `MERGE-UP not needed: ...` (the target is
     still an ancestor; nothing moved) or `MERGE-UP <branch> <old> -> <new> tree=<tree>
     absorbed=<commit>`. This replaces the per-landing hand merge the mode used to need once per
     landed slice: a stack landing puts a new commit on the target that is a content subset of
     the work ref and not in its ancestry, so without the absorption every later cut refuses 22.
     It keeps the work ref's own tree by construction (two parents, one tree), so it cannot
     conflict and is safe while the work branch is checked out — which it is.
   - **The stack-mode landing push** (reached only when this series' resolved `landing_mode` is
     the stack mode; takes the place of the eligible-to-open selection above and of the reviewer
     candidate pool, the per-slice body gate, the reviewer question nested in it, and the
     base-retarget bullet below, for this entire invocation — the reviewer pool is never
     assembled and STEP 7 is never reached on this path, so STEP 7 needs no edit of its own):
     print each built slice's own line as local-only, then exactly ONE push line, for the TARGET,
     for the whole series:
     ```
     a  built  <short sha>   (local only, not pushed)
     target  <target-branch>  advanced to <short sha of the last slice>
                              /please push <remote> <target-branch>
     then: /slice
     ```
     the same closed `/please push <remote> <branch>` grammar STEP 5 prints on first build, for
     the same reason (the ref is an ordinary branch name with no `src:dst` colon in it). Print
     STEP 5's own undecorated-invocation warning immediately beneath it, every time — the
     wording is given there and is not restated here. Continue to the merged-marking,
     rebuild-due, greenness, and tracked-CI-reconciliation bullets below exactly as today; skip
     the base-retarget bullet entirely in this mode — there is no open request to retarget, since
     this mode never opens one.
   - **The reviewer candidate pool** (reached only in `pr` mode, per the guard above; assembled ONCE per invocation, before the first slice's
     body gate below runs — never reassembled per slice): detect the platform exactly as STEP 2's
     candidate-set step above (remote URL host, falling back to `gh auth status` / `glab auth
     status`). If neither resolves, record the pool as empty, print one line stating no
     candidate set could be assembled and that a reviewer can be attached by hand, and skip the
     reviewer question below for every slice this invocation — the question is never retried.
     Otherwise, collect three sources and union them by login/username, dropping the invoking
     user's own login (`gh api user --jq '.login'`, or `glab api user 2>/dev/null | jq -r
     '.username'` — `glab api` has no `--jq`; pipe through `jq` instead):
     - **Collaborators/members** — GitHub: `gh api repos/{owner}/{repo}/collaborators --jq
       '.[].login' 2>/dev/null` (the literal `{owner}/{repo}` placeholders are substituted by
       `gh` from the current repository; a 403, which this call returns whenever the invoking
       user lacks push access, contributes no candidates from this source rather than failing the
       assembly). GitLab: `glab api :fullpath/members/all 2>/dev/null | jq -r '.[].username'`
       (`:fullpath` is substituted by `glab` from the current repository).
     - **Recent request authors** on the derived base/target — GitHub: `gh pr list --base
       <derived-base-or-target> --state all --limit 30 --json author --jq '.[].author.login'`.
       GitLab: `glab mr list --target-branch <derived-base-or-target> --per-page 30 -F json
       2>/dev/null | jq -r '.[].author.username'` (`glab mr list` has no `--state`/`--json`
       flag; `-F json` plus `jq` is the equivalent).
     - **Recent commit authorship** on the target branch, from the forge's own commits endpoint —
       never `git log`, which yields a name and email with no guaranteed forge login. GitHub:
       `gh api repos/{owner}/{repo}/commits -X GET -F sha=<target> -F per_page=30 --jq
       '.[].author.login'`, dropping any entry whose `login` is `null` (no linked GitHub
       account). GitLab's commits endpoint (`glab api :fullpath/repository/commits?ref_name=
       <target>&per_page=30`) carries only `author_name`/`author_email`, never a username — a
       confirmed asymmetry with GitHub's endpoint, not an oversight. Resolve it by matching each
       commit's `author_email` against the `public_email` field already returned by the
       collaborators/members call above; drop any commit author whose email matches no member
       rather than guessing a username from a name.
     - De-duplicate the union by login. Rank per `context/standards/interactive-selection.md`'s
       `### Single-Pick From an Open-Ended Candidate Set`: most-corroborated first (attested by
       more than one source outranks a single-source candidate), with each candidate's most
       recent attesting date (its latest PR or commit) as the tie-break among equally-corroborated
       candidates.
   - **The per-slice body gate** (for each selected slice, in order): `Read` the body file at
     `specs/.orchestration/slices/<series_id>/<id>.md` and print it in full — the operator sees
     the exact bytes STEP 7 would publish, before any forge call. Ask approve / revise / skip:
     - **"approve"**: proceed to STEP 7's open action for this slice; the URL is recorded in the
       series file afterward.
     - **"skip"**: defer this slice exactly as "not selected" above.
     - **"revise"**: offer two named arms rather than a free-text prompt that could be read as
       asking for a rewritten body:
       - **(a) edit on disk**: print the body's own path and state that an edit made there
         survives every subsequent rebuild — `slice-series.sh build` only writes a slice's body
         file when one is not already present — then stop for this slice without deferring or
         opening it; a later `/slice` picks it up as still eligible.
       - **(b) replace here**: accept the operator's literal replacement text as a single typed
         block and transcribe it byte-for-byte to the body path with `Write`. No paraphrasing, no
         summarizing, no re-wording, no re-formatting, and no model-authored filling-in of the
         operator's text is permitted on this arm, and STEP 4's free-text `revise` (over the
         candidate document, never the body) is never reused for it. Then `Read` the file back
         from disk and print it in full, and ask approve-or-cancel a second time before any forge
         call: "cancel" returns to this slice's body gate; "approve" proceeds to STEP 7.
     **The reviewer question** (immediately after this slice's body-gate approval above, before
     STEP 7's open call): print the whole candidate pool assembled above in full, one line per
     candidate naming its login, source tag(s) (`collaborator`, `author`, `committer` — joined
     when more than one), and its most recent attesting date — the operator sees every candidate
     the question's own slots cannot show. Then ask, per
     `context/standards/interactive-selection.md`'s `## Option Rendering Helper` and its
     `### Single-Pick From an Open-Ended Candidate Set` subsection:
     - **Pool non-empty**: single-select, the top 3 ranked candidates (fewer if the pool has
       fewer than 3) plus exactly one decline option, never more than 4 options. State the
       omitted count in the question text when the pool has more than 3 candidates
       (`"<shown> of <total> shown, most-corroborated first"`). No free-entry option is
       authored — the question text names free entry as the route for a login not listed, since
       the tool supplies its own "Other" option automatically:
       ```json
       {
         "question": "Who should review slice <id>: <title>? (not listed? type a login)",
         "header": "Pick Reviewer",
         "multiSelect": false,
         "options": [
           {"label": "<login>", "description": "<source tag(s)> · last seen <date>"},
           {"label": "Skip", "description": "open with no reviewer requested"}
         ]
       }
       ```
     - **Pool empty**: the schema's two-option minimum, relying on the tool's own free entry for
       a typed login instead of a third authored option:
       ```json
       {
         "question": "No reviewer candidate was found for slice <id>: <title> — attach one now?",
         "header": "Pick Reviewer",
         "multiSelect": false,
         "options": [
           {"label": "Skip", "description": "open with no reviewer requested"},
           {"label": "Attach later by hand", "description": "print the typed attach line instead"}
         ]
       }
       ```
     Carry the chosen login (an explicit "none" for "Skip"/"Attach later by hand", or the typed
     free-entry value) into STEP 7's Open action as that slice's named reviewer parameter. When
     the candidate-pool assembly above found the forge CLI unavailable or unauthenticated, this
     question is skipped entirely for every slice this invocation — not asked, not retried — per
     that assembly step's own degrade line.
   - **A merged marking**: for each slice `status` reports `merged=yes`, mark its `state` as
     `merged` in the series document (a content test result, so a squash-style landing with no
     shared history is recognised —
     no question needed, this is a factual update).
   - **A declared-but-unbuilt slice**: for each slice whose `state` is still `proposed` and
     whose `status` row reports `local_ref=absent` (it was declared by a `--plan` write, by an
     earlier STEP 4c append, or by a build that refused partway), run
     ```bash
     bash .claude/scripts/slice-series.sh build specs/.orchestration/slices/<series_id>.json
     ```
     over the whole series — not `build --only <id>` per slice, since a chain's later slices take
     their parent from the predecessor's own freshly built commit in the SAME invocation — and
     print the resulting `SLICE <id> built ...` lines plus each slice's push line exactly as
     STEP 5 does on a first build. Omit this bullet entirely when every declared slice already
     carries a built commit.
     Without this bullet, STEP 6's only build arm was the `rebuild_due` one immediately below,
     which presupposes a slice that has already been built once, and the stack landing bullet
     above gates on `remote_matches_recorded=yes`, which a never-built slice can never reach:
     `continue` on a declared-but-unbuilt series therefore produced bookkeeping and no progress,
     with nothing in the printed report saying why.
   - **A rebuild due**: for each slice `status` reports `rebuild_due=yes`, re-run
     `build --only <id>` for that one slice (re-derive, never rebase — a fresh overlay against
     the current base, never a restack or a three-way merge) and print the push line again: a
     plain `/please push <remote> slice/<series_id>/<id>` if it was never pushed, or
     `/please push <remote> slice/<series_id>/<id> --force-with-lease` if it was. `rebuild_due`
     now covers two distinct causes — the base moved, or the slice's own declared paths drifted
     on the work ref — and `status`'s `own_path_drift` field names which; the remedy is the same
     `build --only <id>` re-derive either way.
   - **Per-slice greenness** (only when at least one slice in this series has a current, built
     `commit` — omit this bullet entirely otherwise; this readiness guard is independent of, and
     both must hold alongside, the `--local-greenness` branch below):
     - **`--local-greenness` present**: run ONE
       `bash .claude/scripts/slice-greenness.sh check specs/.orchestration/slices/<series_id>.json`
       over the whole series — a single invocation, memoized per distinct commit internally,
       never one invocation per slice, which would re-pay every shared base's capture — and
       print each returned per-slice line. A skipped-no-command report (no declared
       `verification_scope.closing_gate` in this repository) prints verbatim with the same
       explicit "no greenness claim was made" statement STEP 5 uses, once for the whole series
       rather than once per slice. An undeclared-cross-slice-dependency verdict (a slice's
       non-baseline findings are reclassified `[UNDECLARED-DEPENDENCY]`) prints as its own named
       line, distinct from a plain red: the operator action it calls for is to amend the series
       document's `depends_on` and re-run `/slice` — `/slice` never makes that amendment itself.
     - **`--local-greenness` absent**: run no capture. Print one explicit not-measured line,
       once for the whole series:
       ```
       greenness  not measured for this series this invocation (no --local-greenness) -- CI is
                  the sole authority for these slices' greenness
       ```
   - **Tracked CI reconciliation** (unconditional, independent of `--local-greenness`): run ONE
     `bash .claude/scripts/slice-ci-tracker.sh check specs/.orchestration/slices/<series_id>.json`
     over the whole series (never one invocation per slice) and print each returned line
     verbatim. This step never waits on, polls, or retries anything — it reads whatever
     conclusion the forge already has recorded, read-only, from a prior `/slice` invocation's
     own STEP 7 open. An `unread` line is a forge-unavailable report (the CLI absent,
     unauthenticated, rate-limited, or its output unparseable), never a greenness or CI claim.
     A `stale` line names a slice whose tracked request no longer matches its current built
     commit; re-opening or retargeting the slice re-records the tracker on the next STEP 7 pass.
   - **A base retarget due** (reached only in `pr` mode — a stack-mode slice never carries a
     `request_url`, so this bullet is skipped in that mode by the stack-mode landing push bullet
     above, which never offers to retarget): for each slice that has a `request_url` and whose
     `status` line's
     `base_slice` differs from its own recorded `base_slice` in the series document (its
     dependency has since merged, so the derived base is now the target), print the old and new
     base and offer to retarget. "Yes" runs STEP 7's retarget action for that slice. This bullet
     only prints and asks — the retarget itself is a forge call and happens only in STEP 7.
   - **A stale target**: if the target is no longer an ancestor of the work ref, print one line
     naming the merge-up needed and nothing else — `/slice` never merges and performs no further
     action in this series until the operator (or an ordinary task, in a repository that
     declares `integration_branch`) makes that merge on the work branch.

**STOP** after printing what is due; nothing here pushes or opens anything the operator did not
just say "yes" to.

---

### STEP 7: The open and retarget step — the only place a forge call appears

**EXECUTE NOW**, only for a slice the operator just said "yes" to (opening, from STEP 6's
per-slice body gate's "approve" arm or immediately after a STEP 5 build if the operator says so
in the same invocation; or retargeting, from STEP 6's "A base retarget due" bullet — never
automatically):

1. Detect the platform as in STEP 2's candidate list above (remote URL host, falling back to
   `gh auth status` / `glab auth status`).
2. **Derive the base.** Read the slice's `base_slice` field from the series document (written by
   `slice-series.sh build`, never recomputed here from `depends_on`): empty means the base is
   `<target>`, as now; a dependency id means the base is `slice/<series_id>/<base_slice>`. This
   one derivation feeds both actions below and both forge arms.
3. **Open** (for a slice the operator said "yes" to opening):
   - **Immediately before the forge call**: re-`Read` the body file at
     `specs/.orchestration/slices/<series_id>/<id>.md` from disk and print it in full. This
     mandatory re-read-and-display runs regardless of which call site reached this step — STEP
     6's body gate above, or immediately after a STEP 5 build — so the operator always sees the
     exact bytes about to be sent, from the file that will actually be read, immediately before
     it is sent.
   - For GitHub: `gh pr create --base <derived-base> --head slice/<series_id>/<id> --title "<title>" --body-file specs/.orchestration/slices/<series_id>/<id>.md`.
   - For GitLab: `glab mr create --target-branch <derived-base> --source-branch slice/<series_id>/<id> --title "<title>" --description "$(cat specs/.orchestration/slices/<series_id>/<id>.md)"`.
   - On success, extract the URL and record it as that slice's `request_url` in the series
     document, and set its `state` to `open`.
   - **Record the CI tracker** (only after the create call above has already succeeded):
     `bash .claude/scripts/slice-ci-tracker.sh record specs/.orchestration/slices/<series_id>.json <id> <request_url> <head-sha>`,
     where `<head-sha>` is the slice's own recorded `commit` in the series document (the exact
     commit this open just published). A non-zero exit from this call prints verbatim and does
     not roll back or re-report the open — the same strictly-separate-outcome posture the
     reviewer-attach bullet below already uses for its own forge call.
   - On failure, print the CLI's error verbatim and leave the series document untouched for that
     slice — the operator can retry `/slice` once the underlying problem (auth, an unpushed ref,
     an existing request) is fixed.
   - **Reviewer attach** (only when a reviewer login was chosen at STEP 6's reviewer question for
     this slice, and only after the create call above has already succeeded — never attempted for
     a slice that was never opened or whose open just failed): using the same `request_url` just
     recorded above and the same platform detected at point 1 —
     - For GitHub: `gh pr edit <request_url> --add-reviewer <login>`.
     - For GitLab: `glab mr update <request_url> --reviewer "+<login>"` (the leading `+` is
       required — a bare `--reviewer <login>` replaces the request's existing reviewers rather
       than adding to them).
     - On success: record `<login>` as that slice's `reviewer` in the series document, and print
       one line naming who was requested.
     - On failure — any non-zero exit, including an unavailable or unauthenticated CLI: print the
       CLI's error verbatim, print the exact typed attach line above for the operator to run by
       hand, and leave `reviewer` unset for that slice. The open itself is **not** affected: it
       already succeeded and is reported as open, not rolled back and not reported as failed —
       an attach failure is a strictly separate outcome from an open failure.
4. **Retarget** (for a slice the operator said "yes" to retargeting — an already-open request
   whose dependency has since merged, so its derived base is now `<target>` instead of the
   dependency's branch it was opened against):
   - For GitHub: `gh pr edit <request_url> --base <derived-base>`.
   - For GitLab: `glab mr update <request_url> --target-branch <derived-base>`.
   - On success, record nothing new: `request_url` and `state` stay exactly as they are — the
     base itself lives on the forge, not in the series document.
   - On failure, print the CLI's error verbatim and leave the series document untouched for that
     slice, matching the open action's own failure handling.

This is the **only** step in this command, the script, or anywhere else in this record that
calls a forge CLI to WRITE anything — covering all three of this step's forge actions, open
(including its reviewer attach) and retarget. Several READ-ONLY forge calls exist elsewhere in
this record and mutate nothing: STEP 6's reviewer-candidate-pool assembly (`gh api
repos/{owner}/{repo}/collaborators`, `gh pr list`, `gh api repos/{owner}/{repo}/commits`, `glab
api :fullpath/members/all`, `glab mr list`), STEP 6's tracked-CI-reconciliation bullet
(`scripts/slice-ci-tracker.sh check`, itself calling `gh pr checks`, `gh run view`, `glab mr
view`), and `scripts/slice-series.sh`'s own `ss_forge_request_reconciled` (`gh pr view`, `glab
mr view`, confined to `abandon`'s pass-1 reconciliation branch). Nothing upstream of here ever
calls a forge WRITE.

---

## The visible stack and re-derive, never rebase

The default order of opening builds and opens a dependent slice only after its one dependency
has merged — under this default every slice is one commit on the target's tip, pushed once, and
never force-pushed. A **visible stack** (opening a dependent slice early, against its one
unmerged dependency's own branch) is allowed only when asked for in "revise" at STEP 4; its cost
is stated in the cost line before approval — after the dependency merges, every already-pushed
dependent is rebuilt on the new base and needs one further typed `--force-with-lease` push
(STEP 6's rebuild-due handling). A dependent slice opened early additionally has its
already-open request's own base retargeted to the target once its dependency merges — offered
as STEP 6's "A base retarget due" bullet and performed only from STEP 7's retarget action, on an
explicit "yes", never automatically.

**A `--stack` series IS a stack — of LOCAL branches, which is why it needs no force push.** Both
landing modes build the same way: slice *k* is one commit on slice *k-1*'s own built commit, the
first of a chain on the target tip. What prevents a force push in `--stack` mode is not a gate
withholding a stacked base (that gate existed, produced exactly one landed slice per invocation,
and is gone) — it is that the mode pushes NO SLICE BRANCH AT ALL. The command fast-forwards the
LOCAL target onto the last slice by compare-and-swap and ends with one typed push line for the
target, so there is no remote slice ref whose history a rebuilt predecessor could diverge from,
and nothing a force push could ever be needed for. A rebuilt dependent in `--stack` mode changes
local refs only.

**Re-derive, never rebase.** Every rebuild in this command (STEP 6) is a fresh overlay against
the then-current base. There is no restack operation, no three-way merge of slice commits, and
no conflict resolution performed anywhere in this command.

**The one merge the command DOES make: the once-per-series merge-up.** A stack landing puts a new
commit on the target that is a content subset of the work ref and NOT in its ancestry, so
`check`'s own ancestry test refuses (`22 target_not_ancestor`) every later cut until the target
is absorbed back. `slice-series.sh merge-up` performs exactly that absorption, once per series,
as `git commit-tree <work>^{tree} -p <work> -p <target>` followed by a three-argument
compare-and-swap `git update-ref` — two parents, ONE tree, the work ref's own. It is not a
content merge and cannot conflict: a plain `git merge` of the same two commits conflicted on 15
files in the measured series, and `git merge` is forbidden outright by
`context/patterns/ref-plumbing-landing.md`. Keeping the work ref's tree is also what makes the
ref move safe while that branch is checked out, which it normally is. Everything else about
target/work-ref reconciliation still belongs to the operator; this one operation does not.

**A `pushed`/`open`/`merged` slice's declared `paths` are immutable while still declared
(Decision D9).** A re-cut (a fresh STEP 4 draft against a `series_id` whose durable document
already exists) may freely redivide anything still `proposed` — nothing above locks a
`proposed` slice. The moment a slice first reaches `pushed`, its `paths` set is frozen for as
long as it remains declared: `check` and `build` both refuse (exit `29`, `locked_slice_paths`) a
candidate that redeclares a different `paths` set for a `pushed`/`open`/`merged` slice it still
declares, or that drops a `pushed`/`open` slice's `id` entirely. The locked slice's *content* and
*base* may still change freely — own-path drift and base-moved rebuilds (above) already handle
both — only its declared path set is frozen. This extends the same "re-derive, never rebase"
precedent one notch: just as this command never restacks a built commit, it never silently
redraws the boundary of a slice a reviewer may already be looking at. The one escape for a
`pushed`/`open` slice is `abandon`ing the whole series (STEP 6), which itself refuses (exit `33`)
while any slice still carries an open request — see STEP 5 item 1 and STEP 6 below. Closing,
reopening, or pushing to that request remains the operator's own action; this command never
performs any of the three.

**One narrow exception: a `pushed`/`open` slice may gain a missing declared deletion and be
re-cut in place, request still open.** When the work ref advances after a slice is pushed and
deletes a target-only path that slice's own `paths`/`old_path_claims` never claimed, `check`
admits a redeclaration that is a pure SUPERSET of the durable set — nothing dropped, only the
missing deletion-shaped entry added — without tripping exit `29`. STEP 4d above is the one
reachable path to this repair; every other redeclaration (a live addition, a path moved to a
different slice, a `depends_on` change, or a retarget) still refuses `29` exactly as before this
exception existed, and the series' own `target` is immutable for as long as any slice carries
an open request. The repair is recorded on the document itself as a `supersession` field (prior
commit, the entries added, the reason) — a disclosure only, read by nothing downstream.

**A `merged` slice may be dropped by a re-cut — this is not D9's escape hatch, it is the normal
case.** Once a slice's content has landed on the target and its milestone is closed, the
milestone drafter (STEP 4) never redrafts it, and the `target..work_ref` difference already
excludes its paths on its own — there is nothing left to assign and no glob left to match
zero paths. A fresh draft simply omitting a `merged` slice is ordinary continuation, never a
`locked_slice_paths` refusal: nobody is still reviewing content that has already landed. Only
redeclaring a `merged` slice with a *different* `paths` set (still possible via a hand-authored
plan) trips the same refusal as `pushed`/`open` above.

**`abandon`'s read-only forge reconciliation.** Once the operator has closed a blocking request
on the forge by hand, re-running `abandon` no longer refuses on it: inside the `request_url`
refusal branch only, `abandon` queries the live forge state read-only (`gh pr view <url> --json
state` for a GitHub URL, `glab mr view <url>` for a GitLab URL) and clears that slice's refusal
when the result is unambiguously `CLOSED` or `MERGED`. Every other outcome — the forge CLI
absent from `PATH`, an auth failure, a non-zero exit, empty or unparseable output, or any other
reported state (including still open) — fails closed to today's exit-`33` refusal, unchanged.
This performs no forge write of any kind; a slice known only by a stale local-to-remote tracking
ref (no `request_url` recorded at all) is not queried this way at all — its refusal names
`git fetch --prune <remote>` as the operator's own read-only remedy for a ref that is merely
stale.

## One invocation, one target

A series never spans two targets, because the bar, the ancestry test, and the exhaustiveness
check (STEP 4's `check` run) are all facts about one target. Work bound for a second target is a
second series, started by a second `/slice` invocation choosing a different target at STEP 2.

---

## Hand-authored and declared plans

A plan is a series document at the proposed stage — `series_id`, `target`, `work_ref`, `bar`,
`not_landing`, `slices`, every slice `state: "proposed"` — nothing more at authoring time; this
is exactly what
```bash
bash .claude/scripts/slice-series.sh check <document-path-or- "-" for stdin>
```
already validates for any path, writing nothing. An operator may author a plan by hand at this
path directly (under the directory STEP 1 resolves and prints), validating it with the command
above before ever running `/slice --plan` or `/slice` against it. A hand-authored plan whose
slices are not one-per-milestone is admissible whenever `check` passes — the milestone-derivation
drafter in STEP 4 stays the default source of a plan, never the only admissible one, and no
diff-shaped or directory-structure-shaped heuristic is reintroduced by this. Such a plan can also
carve past an otherwise-refusing milestone admission verdict on a fresh cut (STEP 2's
**Otherwise** branch) — see the residual stated there for what that means for the milestone
layer's own view of what has landed on the branch.

Once every slice of a plan has landed, `reconcile` (STEP 1) adds one further key in place,
`retired: {"at": "<date>", "reason": "all_slices_merged" | "content_landed"}` — the only field
this command's own machinery ever adds to a plan document after authoring. A retired plan is
never selected by the plan-resume short-circuit (STEP 1), STEP 2's carve-out lookup, or STEP 4's
own lookup; it stays on disk, inert, until an operator deletes it or it is superseded by a fresh
plan at a suffixed id.

---

## Agent Restrictions

This command MUST NOT be invoked by any agent, skill, or lifecycle script. It appears in no
skill-to-agent mapping, and no automated dispatch path names it. `scripts/slice-series.sh`
itself contains no push, checkout, merge, or forge-WRITE invocation (its own suite asserts this
statically); its only forge calls at all are the two read-only queries inside `abandon`'s
Decision D9 reconciliation (`gh pr view` / `glab mr view`, above), which mutate nothing — every
irreversible or outward-facing action in this whole mechanism (the push the operator types via
`/please`, and the forge call in STEP 7) happens only on this command's own, user-typed
invocation, never autonomously. STEP 4b's task-creation write is the same: it runs
only inside this command's own user-typed invocation, writes one ordinary task row via
`state-write.sh`, and never dispatches or schedules work on the task it creates — the created
task follows the ordinary task lifecycle like any other, started by a separate, later invocation
of some other command. STEP 2.5's two new grants (`Edit` and the scoped committer) are
local-only: STEP 2.5 participates in no push, no forge call, and no grant mint, so its write
capability is not an extension of STEP 7's outward-facing path.

## Related Commands

- `/please` — authorizes the one push each built slice needs, one typed line at a time.
