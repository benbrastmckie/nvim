---
description: Propose, build, and track a stack of reviewable slices cut from the current work ref against a chosen target (user-only)
allowed-tools: Bash(git:*), Bash(gh:*), Bash(glab:*), Bash(.claude/scripts/slice-series.sh:*), Bash(.claude/scripts/slice-gate-forecast.sh:*), Bash(.claude/scripts/slice-greenness.sh:*), Bash(.claude/scripts/slice-ci-tracker.sh:*), Bash(.claude/scripts/git-commit-scoped.sh:*), Bash(.claude/scripts/git-push-granted.sh:*), AskUserQuestion, Read, Edit, Glob
argument-hint: "[--review] [--local-greenness] [--pr | --stack | --config] [free-text description of what to slice]"
model: sonnet
---

# Command: /slice

**Purpose**: Cuts the difference between the current work ref and a chosen target branch into a
stack of reviewable slices, builds each one by plumbing (no checkout, no merge), and tracks a
series through push and pull-request open across repeated invocations — over exactly the two
workflows the operator uses: `--pr` (a series of pull/merge requests against a release line) and
`--stack` (local commits fast-forwarded onto a local line such as `dev`).
**User Only**: YES — Agents, skills, and lifecycle scripts MUST NOT invoke this command. It
appears in no skill-to-agent mapping and no lifecycle script calls it; see
`rules/pr-prohibition.md`, which this command's own design observes directly: it pushes only
what the operator's own typed invocation (`--pr` or `--stack`) authorizes — `hooks/please-grant.sh`
mints the covering grant only from that literal word, and `hooks/guard-git-push.sh` still enforces
it on every push this command performs — and it opens a pull request only in STEP 7, on the
operator's explicit "yes" inside this same user-typed invocation.
**Layer**: 1 (Direct execution)
**Delegates To**: none — this command performs its own resolution, proposal, and build steps
directly, driving `scripts/slice-series.sh` for every validated/built/reported fact and the
forge CLI for the one call that opens a pull request.

---

## Vocabulary

- **Work ref**: the branch this command runs on — the currently checked-out branch (or `HEAD`).
  Every series is recorded against it, and unless a source is declared it is where content is
  read from.
- **Target**: the remote branch slices are based on and pull requests are opened against.
- **Source**: the declared line a `--pr` series takes its commits from; absent, the work ref.
- **Landing line**: the `(work ref, target)` pair. Both this invocation's mode and its in-flight
  series are resolved from the landing line, not from the work ref alone — a `pr` series against
  one target and a `--stack` series against another coexist from the same work ref.
- **Series**: one work ref cut into slices for one landing line, recorded at
  `specs/.orchestration/slices/<series id>.json`.
- **Slice**: one unit's content, cut from the work ref's tip, built as one commit on the target —
  or, in a series with a source, one commit the source line already holds, adopted as it stands.

---

## Usage

```
/slice [--review] [--local-greenness] [--pr | --stack | --config] [free-text description of what to slice]
```

A description is optional. When given, and it names exactly one candidate target unambiguously,
it answers prompt 1 (printed, not asked); it never answers prompt 2 — the division is always
shown and always needs an explicit approval. Beside `--pr` or `--stack`, a description naming
another target overrides the declared one for that invocation only and saves nothing.

**Where each mode draws from and lands is declared, not typed per cut.** `--config` asks, in one
pass, the line `--stack` lands on, where `--pr` takes its commits from, and the line `--pr`
submits to, and has `scripts/slice-series.sh` write the answers into the repository's own
`landing_lines` declaration. It prints the `--stack` source and never asks for it: the declared
`integration_branch`, the only branch this command admits. With nothing to change it prints the
current pairs. It builds nothing, pushes nothing and opens nothing, and it is refused beside
`--pr` or `--stack`. A `/slice --pr` or `/slice --stack` whose mode is not yet declared asks the
same questions once, before prompt 1, saves the answers and continues; from then on the target
is printed, never asked.

`--review` turns on the review-and-revise pass (STEP 3), default OFF. It composes with
`--local-greenness` and with a free-text description exactly as each composes with the others.

`--pr` and `--stack` name this invocation's landing mode. They are mutually exclusive — naming
both is refused by name, before STEP 1 runs. `--pr` pushes every ready slice's branch and opens
its request. `--stack` pushes no SLICE branch at all: every ready slice is built as a local
branch chained on its predecessor, the LOCAL target is fast-forwarded onto the last of them by
compare-and-swap, and the invocation ends naming ONE further typed line — `/slice --stack` —
which performs the ONE push this mode ever makes, for the target itself, never for any slice,
opening no request. With neither flag named, the mode is resolved per landing line
(STEP 2): from an in-flight series on that exact line, then from that line's declared mode, then
from its own remembered preference, then `pr`. A series already in flight keeps the mode it was
started in; naming the other flag against it is refused with the reason.

**Where a `--pr` series takes its commits from is declared, never typed.** A repository's
`landing_lines` declaration may give a request line a `source`: another declared line. `/slice
--pr` against such a line opens a *promoted* series — each request's head is one of the source
line's own commits, adopted rather than rebuilt, so what the source line tested is what the
request line reviews. With no `source` declared, `--pr` cuts from the work ref. No flag selects
between the two, so the same two typed commands serve a repository with a source line and one
without.

**The flag spells `--stack`; the STORED value stays `"squash"`.** Both durable stores — a series
document's `landing_mode` and `specs/.orchestration/slice-landing-mode.json`'s per-line record —
keep the value `"squash"` for this mode; `slice-series.sh` additionally accepts `"stack"` on
read. The rename is flag-only on purpose: `ss_check_landing_mode` refuses an unrecognised value
outright, so rewriting the stored value would make every document and preference record written
before the rename unloadable. See `context/contracts/slice-landing-modes.md` for the full landing
model.

---

## Execution

**EXECUTE NOW**: Follow these steps in sequence. Do not just describe what should happen —
actually perform each step.

**Argument parsing (before STEP 1)**: strip `--review`, `--local-greenness`, `--pr`, and
`--stack` tokens (each as its own word) from the invocation's argument text, in that order, then
`--config` the same way, noting which were present. Whatever free text remains is the optional
description that steers STEP 2's prompt 1 — or, beside `--config`, the configuration step's
questions.

**Mutual-exclusion refusal** (checked immediately after the strips, before STEP 1 proper runs):
when both `--pr` and `--stack` were present, print one line naming both — `Refused: --pr and
--stack are mutually exclusive; name exactly one, or neither to use the remembered mode.` — and
**STOP**. Write nothing and resolve nothing.

**`--config` refusal** (checked next, still before STEP 1): when `--config` was present beside
`--pr` or `--stack`, print one line naming both words — `Refused: --config and --<pr|stack>
cannot be combined: --config only sets where each mode draws from and lands. A push grant the
typed line may have minted expires unspent.` — and **STOP**. The grant sentence is there because
`hooks/please-grant.sh` runs when the line is typed, before this command reads its arguments,
and mints on the `--pr` or `--stack` word alone; this command cannot un-mint it and never spends
it. When `--review` or `--local-greenness` stands beside `--config`, print one line —
`--<flag> has nothing to act on beside --config; ignored.` — and go on.

### STEP 1: Resolution (printed, no question)

**EXECUTE NOW, before anything else in this step**: reconcile the slice and milestone layers
against the current checkout, unconditionally, on every invocation — before anything else in
this command reads `state.json`. The pass is local-only: it never pushes and never writes to a
forge.

```bash
reconcile_out="$(bash .claude/scripts/slice-series.sh reconcile)"
```

Print `$reconcile_out` verbatim — one `SLICE <series_id> <id> marked merged` / `MILESTONE <id>
closed` / `PLAN <series_id> retired reason=<reason> path=<path>` line per change it made (a
`PLAN` line can fire only against a plan document predating this command's rewrite — this
command writes none going forward), or its single `RECONCILE nothing stale` line. Then, gate a
single commit on dirtiness, mirroring `commands/todo.md`'s Step 6.6.4 only-commit-if-dirty guard,
over exactly the tracked files `reconcile` can touch (`specs/state.json`, the generated
`specs/ROADMAP.md`, and every path named by a `PLAN ... retired ... path=...` line just printed —
never the gitignored series documents, which this step commits nothing for):

```bash
mapfile -t plan_retired_paths < <(printf '%s\n' "$reconcile_out" | sed -n 's/^PLAN [^ ]* retired .*path=//p')
if [ -n "$(git status --porcelain -- specs/state.json specs/ROADMAP.md "${plan_retired_paths[@]}")" ]; then
  bash .claude/scripts/git-commit-scoped.sh \
    --message "slice: reconcile landed milestones" --session "sess_slice_reconcile" \
    -- specs/state.json specs/ROADMAP.md "${plan_retired_paths[@]}"
fi
```

Every entry of `plan_retired_paths` is an explicit, literal file path parsed verbatim from a
printed `path=` field — never a directory pathspec and never a glob (`rules/git-workflow.md`'s
over-staging prohibitions). An all-clean invocation leaves the array empty.

The commit lives here, not in `slice-series.sh`, which never calls `git-commit-scoped.sh` itself
— `reconcile` only ever writes series/plan documents directly and the milestone layer through
`state-write.sh`. `--session` is a literal, not this command's own session id (it has none to
thread here): `git-commit-scoped.sh` requires only that `--session` be non-empty.

**EXECUTE NOW next**: note this invocation's named flag, if any — `--pr` or `--stack`, from the
strips above. Resolving the actual landing mode is deferred to STEP 2, once the landing line is
known (Decision D5): a flag resolves nothing here, it is only remembered for STEP 2 to read.

**EXECUTE NOW next**: the admission check. A work branch that is not the declared
`integration_branch` is refused here, before any target is resolved or any proposal is shown —
this is the one admission fact that protects something irreversible-adjacent (a commit landing
on the wrong branch). Milestone and task maturity gate nothing here; they are resolved, per unit,
inside STEP 4's own drafting below, and a non-ready unit there refuses nothing either.

```bash
source .claude/scripts/lib/batch-admission-lib.sh
declared_branch="$(batch_admission_integration_branch .)"
current_branch="$(git symbolic-ref -q --short HEAD 2>/dev/null || true)"
state_file="specs/state.json"
archive_file="specs/archive/state.json"
[ -f "$archive_file" ] || archive_file="/dev/null"
```

- If `declared_branch` is non-empty and differs from `current_branch` (including a detached HEAD,
  which reads as empty), print one line naming both — `Refused: the work tree is on
  '<current_branch or "a detached HEAD">', but .claude-extensions.json declares
  integration_branch '<declared_branch>'. Switch to '<declared_branch>' before running /slice.`
  — and **STOP**.
- If `declared_branch` is empty (undeclared), stay fail-open: print one advisory line
  (`ADVISORY: integration_branch is not declared; the branch half of admission is not tested.`)
  and continue.

```bash
work_ref="$(git branch --show-current)"
[ -n "$work_ref" ] || work_ref="HEAD"
work_sha="$(git rev-parse --short HEAD)"
configured_remote="$(git config --get "branch.${work_ref}.remote" 2>/dev/null || true)"
remote_count="$(git remote | wc -l | tr -d ' ')"
dirty_paths="$(git status --porcelain | wc -l | tr -d ' ')"
```

Determine the remote: if `configured_remote` is non-empty, use it; else, if exactly one remote
exists, use that one; else, with two or more and none configured for this branch, ask via
`AskUserQuestion` which remote to use (this is the only question in resolution — everything else
here is printed, not asked); else (no remote at all) print `No remote is configured; there is
nothing to open a pull request against.` and **STOP**.

Attempt a fetch of the chosen remote (`git fetch "$remote" --quiet 2>&1`); print `fetched
<remote> just now` on success, or `fetch failed, figures are against the last fetch` on failure
and proceed — a stale fetch degrades precision but never blocks the command.

Print:
```
work ref   <work_ref> at <work_sha>
remote     <remote>
fetched    <remote> just now   (or: fetch failed, figures are against the last fetch)
tree       <dirty_paths> uncommitted paths are not sliced   (only when dirty_paths > 0)
flag       --pr | --stack | --config | none   (none means the landing line's own mode resolves in STEP 2)
```

**Under `--config`**: **IMMEDIATELY CONTINUE** to the configuration step below, asking all three
of its questions, and **STOP** when it ends — STEP 2 and everything after it is not reached.
Otherwise **IMMEDIATELY CONTINUE** to STEP 2.

---

### The configuration step (`--config`, and a first run from STEP 2)

**EXECUTE NOW** when reached from STEP 1 under `--config`, or from STEP 2 when the named mode is
not yet declared. This step asks where each mode draws from and lands, and has the script save
the answers. It builds nothing, pushes nothing, opens nothing and mints nothing.

1. **Print the current pairs.**
   ```bash
   bash .claude/scripts/slice-series.sh config get
   ```
   Print each `CONFIG` line as one row, and each `SERIES ... left_behind=yes` line as item 6
   renders it:
   ```
   stack      <integration branch> -> <remote>/<branch>   (line <id>)   |   not declared   |   ambiguous: <id>, <id>
   pr         <the work ref | line <id>> -> <remote>/<branch>   (line <id>)   |   not declared   |   ambiguous: <id>, <id>
   ```
   The `--stack` source is printed and never asked: it is the declared `integration_branch`, the
   only branch STEP 1 admits. When none is declared, print `the work ref` in its place.

2. **Read the forge once and mark the candidates.** Detect the forge as STEP 2's item 3 does.
   The read is advisory: any failure — no CLI, no authentication, no network, an error body —
   passes no facts, and `config candidates` then says so in one line and marks every branch
   selectable.
   - **GitHub** — one read-only GraphQL query, `<owner>` and `<name>` taken from the chosen
     remote's URL:
     ```bash
     facts="$(gh api graphql -f owner="<owner>" -f name="<name>" -f query='
       query($owner: String!, $name: String!) {
         repository(owner: $owner, name: $name) {
           viewerPermission
           refs(refPrefix: "refs/heads/", first: 100) {
             nodes { name refUpdateRule { viewerCanPush requiredApprovingReviewCount requiredStatusCheckContexts } }
           }
         }
       }' 2>/dev/null)" || facts=""
     ```
   - **GitLab** — two reads joined into one object:
     ```bash
     project="$(glab api "projects/:fullpath" 2>/dev/null)" \
       && branches="$(glab api "projects/:fullpath/repository/branches?per_page=100" 2>/dev/null)" \
       && facts="$(jq -c -n --argjson project "$project" --argjson branches "$branches" \
            '{project: $project, branches: $branches}' 2>/dev/null)" || facts=""
     ```
   ```bash
   printf '%s' "$facts" | bash .claude/scripts/slice-series.sh config candidates \
     --remote "$remote" --forge <github|gitlab> --facts -
   ```
   Print the result as a table: the `FORGE` line as it stands (the operator's permission on the
   repository, or the one `FORGE unreachable: ...` line), then one row per `BRANCH` line with
   its protection, whether it can be the `--stack` target, and what it already serves.

3. **Ask, in ONE `AskUserQuestion` call.** Under `--config`, ask all three questions, each with
   its current answer offered first. On a first run from STEP 2, ask only the questions whose
   answer `config get` reported as not declared — so a repository is asked once — and leave the
   declared ones out of the call. Free text beside `--config` that answers a question
   unambiguously answers it: print the answer and leave that question out too. Each question
   offers at most four options: the current answer when there is one, then branches from the
   table (the remote's default branch first), then `not used here` for a target question, then
   `another branch`.
   ```json
   {
     "questions": [
       {
         "question": "Which line does --stack land on?",
         "header": "Stack Target",
         "multiSelect": false,
         "options": [
           {"label": "<remote>/<branch>", "description": "current | protection <none|protected|unknown>"},
           {"label": "not used here", "description": "leave --stack undeclared in this repository"},
           {"label": "another branch", "description": "type its name"}
         ]
       },
       {
         "question": "Where does --pr take its commits from?",
         "header": "PR Source",
         "multiSelect": false,
         "options": [
           {"label": "the work ref", "description": "each request is cut from <work_ref>"},
           {"label": "the --stack line", "description": "each request adopts a commit the --stack line already holds"}
         ]
       },
       {
         "question": "Which line does --pr submit requests to?",
         "header": "PR Target",
         "multiSelect": false,
         "options": [
           {"label": "<remote>/<branch>", "description": "current | protection <none|protected|unknown>"},
           {"label": "not used here", "description": "leave --pr undeclared in this repository"},
           {"label": "another branch", "description": "type its name"}
         ]
       }
     ]
   }
   ```
   **A branch marked `stack=no:<reason>` is never offered as the `--stack` target**, and one
   typed for it is refused — `Refused: <remote>/<branch> cannot be the --stack target:
   <reason>.` — and the command **STOPS**, writing nothing. The three reasons are
   `integration-branch`, `no-push-permission` and `no-direct-push`. The marks decide what this
   question offers and nothing else.

4. **Save the answers.** Note first whether the declaration is tracked and clean:
   ```bash
   decl_tracked="$(git ls-files --error-unmatch .claude-extensions.json >/dev/null 2>&1 && echo yes || echo no)"
   decl_dirty="$(git status --porcelain -- .claude-extensions.json)"
   ```
   Then pass each ANSWERED question as its flag and leave an unasked one out: a branch as
   `<remote>/<branch>`, `not used here` as `none`, the source as `work-ref` or `stack`. Pass no
   `--pr-source` when `--pr` was answered `not used here`.
   ```bash
   bash .claude/scripts/slice-series.sh config set \
     --stack-target <remote>/<branch>|none --pr-target <remote>/<branch>|none --pr-source <work-ref|stack>
   ```
   A refusal is printed verbatim and the command **STOPS** with nothing written: `46
   stack_target_is_integration_branch`, `47 pr_target_is_its_source`, `48
   declaration_unwritable`, or `2 usage_error` for answers that do not fit together (the
   `--stack` line named as the source with no `--stack` line).

5. **Commit the declaration, alone, when that is safe.** On `CONFIG written`, when
   `decl_tracked` is `yes` and `decl_dirty` was empty:
   ```bash
   bash .claude/scripts/git-commit-scoped.sh \
     --message "slice: declare landing lines" --session "sess_slice_config" \
     -- .claude-extensions.json
   ```
   Otherwise print one line and commit nothing — `declaration  written, left uncommitted:
   .claude-extensions.json <is not tracked | had uncommitted changes before this write>`. On
   `CONFIG unchanged` there is nothing to commit. Nothing is pushed on any branch of this item.
   On a first run, recompute `work_sha="$(git rev-parse --short HEAD)"` after the commit and
   print `work ref   <work_ref> at <work_sha>` again, so the cut reads the commit this output
   names.

6. **Print the result**: the pairs `config set` printed, in item 1's two-row form, then one
   block per `SERIES <series_id> mode=<m> target=<remote>/<branch> left_behind=yes` line:
   ```
   left       series <series_id> stays on <remote>/<branch> (<mode>); continue it with: /slice --<mode> <remote>/<branch>
   ```
   and, when at least one such line printed, `           one series per mode per work ref can
   push at a time.` An in-flight series keeps its recorded target and mode whatever is declared;
   nothing here rewrites a series document.

Under `--config`, **STOP** here. On a first run, return to STEP 2.

---

### STEP 2: Prompt 1 — the target and landing line

**EXECUTE NOW**: resolve the target. The repository's `landing_lines` declaration contributes
three things here and nothing else: the declared target of a named mode, the lines probed for an
in-flight series (item 1), and a request line's source.

```bash
declared_lines="$(batch_admission_landing_lines .)"   # compact JSON, or empty when nothing is declared
```

**With a flag named, the target is read, not asked.**
```bash
bash .claude/scripts/slice-series.sh config get --mode <pr|stack>
```
Then, in order:

- **(a) A description naming exactly one other branch is this invocation's target.** Print it
  with the declared line named as unchanged — `target     <remote>/<branch>   (from the
  description; declared <remote>/<declared branch> unchanged)` — and save nothing: neither the
  declaration nor the per-line record below is written for it.
- **(b) Otherwise the mode's `state=` decides.**
  - `declared`: the line's `target=` is the target. Print it and ask nothing.
  - `undeclared`: run the configuration step above, then read `config get --mode` again. Still
    undeclared means the mode was answered `not used here`: print `Stopped: --<mode> is not used
    in this repository. Run /slice --config to give it a line.` and **STOP**.
  - `ambiguous`: two or more declared lines list the mode. Ask the question below among those
    lines only, and save nothing.

  Print every `SERIES ... left_behind=yes` line `config get --mode` returned, rendered as the
  configuration step's item 6 renders it.
- **(c) With the target known, a series already in flight on that exact line continues.**
  ```bash
  bash .claude/scripts/slice-series.sh series-find --work-ref "$work_ref" --target "<remote>/<branch>"
  ```
  When it reports fewer merged than total: apply the series lock refusal below, print
  `continuing <series_id> (<remote>/<branch>): <n> of <m> merged`, and **IMMEDIATELY CONTINUE**
  to STEP 6 — no question. Otherwise (`series=none`, or every slice merged) this is a fresh cut:
  measure the target as a candidate is measured below, print the figures, and go on to "a fresh
  target is now known". A target the candidate rules below call not selectable prints its `needs
  a merge-up first` line and **STOPS**.

  A typed flag names the line, so the second typed line of either workflow is the same line as
  the first and asks nothing. To re-cut an unfinished series, or to reach any other candidate,
  type `/slice` with neither flag.

**With neither flag named, build the candidate set** from live sources and free entry:

1. **In-flight series, probed per declared landing line** (Decision D5). Enumerate
   `batch_admission_landing_lines .`. For each declared `(remote, branch)` pair, run
   ```bash
   bash .claude/scripts/slice-series.sh series-find --work-ref "$work_ref" --target "<remote>/<branch>"
   ```
   Every non-`series=none` result is offered as its own `continue <series_id>` candidate,
   labelled `continue <series_id> (<remote>/<branch>): <n> of <m> merged`. A repository declaring
   no `landing_lines` — this one — degrades by construction: fall back to the single-match
   detection this command has always used (list `specs/.orchestration/slices/*.json`; keep the
   one whose `.work_ref.name` resolves live to `work_ref` and whose series is not fully
   `merged`/closed), offered the same way with no target named in the label. Choosing any
   `continue` candidate skips straight to STEP 6 using that series' own recorded target.
2. **The remote's default branch**: `git symbolic-ref "refs/remotes/${remote}/HEAD" 2>/dev/null`
   (or `git remote show "$remote" | grep 'HEAD branch'` as a fallback), shown as
   `<remote>/<default branch>`.
3. **The bases of the user's own open pull requests** on that remote, where they differ from the
   default branch above. Detect the forge platform from the remote URL's host (`github.com` or a
   `github:` form means GitHub, `gitlab.com` or a `gitlab:` form means GitLab; fall back to
   whichever of `gh auth status` / `glab auth status` succeeds if inconclusive; stop and report
   if neither resolves). List open requests authored by the current user and show each distinct
   base not already listed, labelled `<remote>/<base> — base of your open pull request #<n>`.
4. **Free entry, always last** — any other branch name or ref.

For every candidate except free entry and `continue`, compute and show its measured difference
from the work ref: `git merge-base --is-ancestor "<candidate>" "$work_ref"`, `git rev-list --count
"<candidate>..${work_ref}"`, `git diff --shortstat "<candidate>" "$work_ref"`. A non-ancestor
candidate is shown but not selectable (`needs a merge-up first: <n> commits on it are not in the
work ref`); an empty difference is shown as `nothing to slice`.

**A declared line that carries `source` is measured against its source, not the work ref**,
unless this invocation named `--stack`: `git rev-list --first-parent --count
"<candidate>..<source ref>"`, shown as `<n> commits on <source line id> to promote`. It is
selectable whether or not it is an ancestor of the work ref — a promoted series never reads the
work ref's content — and zero is shown as `nothing to promote`. `<source ref>` is the source
line's `refs/remotes/<remote>/<branch>` when that resolves, else its local `<branch>`.

If a free-text description names exactly one candidate unambiguously, print the resolved target
line and skip the question. Likewise when no description was given but the selectable set (never
counting free entry, and only when no `continue` candidate exists) holds exactly one member.
Otherwise ask via `AskUserQuestion`. This question is reached only when neither flag was named,
or the named mode's declaration is ambiguous.
```json
{
  "question": "Slice <work_ref> for review against which branch?",
  "header": "Choose Target",
  "multiSelect": false,
  "options": [
    {"label": "continue <series_id>", "description": "<n> of <m> merged; resumes the in-flight series on this landing line"},
    {"label": "<remote>/<default branch>", "description": "<n> commits ahead, <files> files, <lines> added lines"},
    {"label": "<remote>/<base>", "description": "base of your open pull request #<n>; <n> commits ahead, <files> files"},
    {"label": "another branch", "description": "type its name"}
  ]
}
```

**If a `continue ...` candidate was chosen**: **IMMEDIATELY CONTINUE** to STEP 6.

**Otherwise, a fresh target is now known. Resolve the landing mode** (Decision D5), in order:
- This invocation's named flag (`--pr` or `--stack`, noted in STEP 1), source `flag` — `--stack`
  resolving to the stored value `squash`.
- Else, `slice-series.sh series-find --work-ref "$work_ref" --target "<remote>/<branch>"` run
  against this exact target: its `mode=` field, when the result is not `series=none`, source
  `series`.
- Else, `slice-series.sh landing-mode get --work-ref "$work_ref" --target "<remote>/<branch>"`:
  its printed `mode=<pr|squash> source=<declared|last-used|last-used-legacy|default>` supplies
  both the resolved mode and the source. The sources are tried in that order, so a declared line
  outranks whatever was typed last on it.

**Series lock refusal**: when the `series-find` probe above (the second bullet) matched an
in-flight series **and** this invocation named a flag that differs from that series' own mode,
print one line naming the series id, its locked mode, and the flag named — `Refused: series
<series_id> is locked to landing mode '<locked mode>'; a series in flight keeps the mode it was
started in. --<named flag> was given. To change mode, abandon this series (STEP 6) and start a
fresh one.` — and **STOP**.

Write the per-line record **only when the mode was resolved from a flag** and the target was not
named by the description under (a):
```bash
bash .claude/scripts/slice-series.sh landing-mode set --work-ref "$work_ref" --target "<remote>/<branch>" <resolved mode>
```
The record file is under the gitignored `specs/.orchestration/`, so no commit is gated on it.

**Resolve the source** — only when the resolved mode is `pr`; in `--stack` mode the source is the
work ref and no declaration is read. Find the target's own declared entry, the one whose `remote`
and `branch` equal the target's:
```bash
printf '%s' "${declared_lines:-[]}" | jq -c --arg r "<remote>" --arg b "<branch>" 'map(select(.remote == $r and .branch == $b)) | .[0] // empty'
```
- No such entry, or an entry with no `source` key: the source is the work ref. This is every
  repository that declares no source, and every free-entry target.
- An entry whose `source` is a string equal to ANOTHER declared line's `id`: this is a **promoted
  run**. Resolve that line's ref as above and its commit (`git rev-parse "<source ref>"`).
- Anything else is refused by name, and the command **STOPS** — it never falls back to cutting
  from the work ref, which would open the work ref's whole history against a line declared to
  take another line's commits:
  - `source` is not a string: `Refused: landing line '<id>' declares a source that is not a
    string; source names another declared line's id.`
  - `source` names no declared line: `Refused: landing line '<id>' declares source '<value>',
    which is not the id of any declared landing line.`
  - `source` names the line itself: `Refused: landing line '<id>' declares itself as its own
    source.`
  - The named line resolves to no commit: `Refused: source line '<value>' (<remote>/<branch>)
    resolves to no commit; fetch it first.`

Print:
```
landing    <work_ref> -> <remote>/<branch>   mode=<pr|stack>   (from flag | from series | from declared line | from last used | default, no record yet)
source     <line id> (<remote>/<branch>) at <sha>   (or: source     the work ref)
```

**IMMEDIATELY CONTINUE** to STEP 3.

---

### STEP 3: The review pass (`--review` only)

**EXECUTE NOW.** **Promoted run**: when STEP 2 resolved a source line, print one line — `review
skipped: a promoted series carries existing commits; nothing here can be revised` — and
**IMMEDIATELY CONTINUE** to STEP 4, with or without `--review`. This pass's fixes commit to the
work ref, and a promoted series reads nothing from it.

**`--review` gate**: without the `--review` token, print one line — `review
skipped (pass --review to run it)` — and **IMMEDIATELY CONTINUE** to STEP 4, running nothing else
in this step.

With `--review`: resolve the subject, with the existing `Bash(git:*)` grant:
```bash
git diff --name-status <target> ${work_ref}   # the path set
git diff <target> ${work_ref}                  # the content
```
Uncommitted paths are outside this pass's subject, consistent with STEP 1's `tree <n>
uncommitted paths are not sliced` line.

**Review the diff in-command — no subagent dispatch and no `Skill` call.** This step dispatches
no subagent because `allowed-tools` carries neither `Agent` nor `Skill`. Cite
`agent-system/extensions/core/agents/code-reviewer-agent.md` for the severity vocabulary
(`Critical`/`High`/`Medium`/`Low`) and the `Issues Found`/`Recommendations` output shape, and
cite `context/standards/interactive-selection.md`'s `## Option Rendering Helper` section by name
for how each finding is rendered.

**Scoping rule and loud-degrading threshold**: read the chosen target's own `files`/`lines`
figures from STEP 2's `git diff --shortstat` — never recompute them here. At or under **50 files
and 2,000 changed lines**, review the whole `<target>..${work_ref}` diff. Above that threshold, a
whole-diff in-command review with no subagent is not performable — degrade by name, immediately,
before reviewing anything: print `review degraded: <files> files / <lines> changed lines exceeds
the 50-file/2,000-line in-command review threshold`, narrow the subject to this task's own
declared `file_scope` when one applies, else to the most-recently-committed 50 files in the diff,
and review only that narrower subject, naming it in the output.

**Zero findings**: when the pass covered its whole subject, print `reviewed <target>..<work_ref>;
nothing found.` — ask nothing, **IMMEDIATELY CONTINUE** to STEP 4. When the pass degraded, print
instead `reviewed <n>-file narrowed subject (degraded, full <target>..<work_ref> diff exceeds
threshold); nothing found there.` — same continuation.

**One or more findings**: print a block, one line per finding (id, Title-Case severity, location,
one-clause description). Ask via `AskUserQuestion`:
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
  files)`. Recompute `work_sha="$(git rev-parse --short HEAD)"` and reprint `work ref <work_ref>
  at <work_sha>`; then **IMMEDIATELY CONTINUE** to STEP 4. On a commit failure, print the failure
  and **STOP** — never continue on a half-applied tree.
- **"skip"**: apply nothing, **IMMEDIATELY CONTINUE** to STEP 4.
- **"cancel"**: **STOP**, writing nothing and applying nothing.

**Local only**: this step's commit is local. STEP 3 never pushes, never opens a request, and
never mints a push grant.

---

### STEP 4: Prompt 2 — the division

**EXECUTE NOW**: print the bar and greenness lines, draft the division, validate it, then
propose it.

**The bar** (a printed figure only — never a gate, never adjustable at this prompt):
```
bar        1,500 added lines / 30 files   default
```
(The series schema also accepts `declared` and `measured` sources for a future successor; this
command never produces either.)

**Greenness verifiability**, rendering `verification_scope_closing_gate`/`_project_gates`
(resolved in STEP 1's library sourcing) into exactly one of three states:
- **Neither declared**: `greenness  UNVERIFIABLE -- no verification_scope.closing_gate declared
  in this repository, and no project_gates declared either: /slice can neither predict nor later
  confirm it`
- **`project_gates` present, `closing_gate` absent**: `greenness  no
  verification_scope.closing_gate declared -- no post-build whole-tree confirmation will run;
  STEP 4 predicts per slice against the <N> declared project_gates below`
- **`closing_gate` present**:
  - **`--local-greenness` present**: `greenness  closing_gate declared -- post-build
    confirmation WILL run at STEP 5/STEP 6; STEP 4 additionally predicts per slice against any
    declared project_gates`
  - **`--local-greenness` absent**: `greenness  closing_gate declared, but NO local verdict
    will be taken this invocation -- CI is the sole authority for this slice's greenness. Pass
    --local-greenness to reproduce that confirmation.`

**A promoted run proposes its division from the source line and skips the unit set entirely** —
go to "The promoted division" below, then rejoin at **Validate**.

**Resolve the unit set** (Decision D4 — commit-range division is the default grain):
1. **Milestone units**: every `roadmap_milestones` entry that is not `closed` and for which
   `milestone_maturity_evaluate "$state_file" "$archive_file" "<id>"` returns `ready`, in array
   order. A non-ready entry prints `milestone <id> not ready: <clause>` and is carried no
   further — **it refuses nothing**. A ready entry this landing line already holds is dropped
   the same way: when `milestone_landed_on_line "$state_file" "<id>" "<line>"` (the same
   library as `milestone_maturity_evaluate`) succeeds, print
   `milestone <id> already landed on <line>` and carry it no further. `<line>` is the target's
   declared `id`, or the literal `<remote>/<branch>` for a target no declaration names. Where
   two lines are declared a milestone stays open until it has landed on both, so without this
   subtraction the line it landed on first would be offered it again. Each unit's path set is
   `milestone_maturity_member_file_scope "$state_file" "$archive_file" "<id>" <target> ${work_ref}`.
2. **Lone-task units**: every task whose status is `completed` in `active_projects[]` (or in the
   archive's `completed_projects`/`archived_projects`), AND whose id appears in NO milestone's
   `batches[].task_ids` union and no milestone's `done_ids`. Each unit's path set is that task's
   own recorded `file_scope`.
3. **Walk the history once**: `git log --first-parent --reverse --format=%H <target>..${work_ref}`,
   oldest first; for each commit, `git diff-tree --no-commit-id --name-only -r <commit>` gives its
   changed paths.
4. **Resolve each unit's first and last touching commit** in that walk — the first and last
   commits whose changed paths intersect the unit's path set. A unit reaching no commit in the
   range is dropped and reported: `unit <id> reaches no commit in <target>..<work_ref>; its
   content is already on <target>.`
5. **Order units by last-touching-commit position**, ascending.
6. **Detect interleaving**: for consecutive units A then B in that order, they are separable only
   when A's last touching commit precedes B's FIRST touching commit. When it does not, print the
   overlap naming both units and the straddling commits, and offer path-grain `narrow` at
   "revise" below — never emit the chain anyway.
7. **Emit one `cut_commit` slice per unit**, in resolved order, `cut_commit` set to that unit's
   last touching commit, and no `paths` declared at all. Two units resolving to the same last
   touching commit collapse into one slice naming both.
8. **Report the tail**: every commit after the final unit's boundary is unclaimed — print it as
   work this cut does not land, never as a synthetic slice.
9. **No `depends_on` between commit-cut slices** is ever declared here — `check`'s own
   ordering/ancestry refusals (`37`/`38`) and `build`'s own document-order chaining are the
   ordering mechanism.

**Path-grain `narrow`, available on request, never the default**: at "revise" below, the
operator may ask for a path-grain division instead of a commit cut. `check` refuses (`39
mixed_series_cut_commit`) a document mixing a `cut_commit`-bearing slice with a `paths`-bearing
one, so a narrow request for one or more units converts the WHOLE draft to path-grain, never
only the named units: build a skeleton over every unit's own un-narrowed path-set union, in unit
order, and run
```bash
bash .claude/scripts/slice-series.sh narrow <skeleton-path-or- "-" with the skeleton piped>
```
taking its `document` as the whole candidate. `narrow`'s own header comment in
`slice-series.sh` is the authority for what it decides (one owner per shared path, rename
placement, the fold into `not_landing`); this command never re-derives any of that by hand.

**The promoted division** (a promoted run only; it replaces the unit-set walk and `narrow`
above). Build a skeleton — the document's top-level keys with no slices, under the `series_id`
STEP 5 item 1 would allocate for this work ref and target — and hand it to `promote`:
```json
{"series_id": "<series_id>",
 "target": {"remote": "<remote>", "branch": "<branch>", "commit": ""},
 "source": {"line": "<source line id>", "remote": "<source remote>", "branch": "<source branch>"},
 "work_ref": {"name": "<work_ref>", "commit": "<work ref sha>"},
 "bar": {"lines": 1500, "files": 30, "source": "default"},
 "not_landing": [], "slices": []}
```
```bash
bash .claude/scripts/slice-series.sh promote <skeleton-path-or- "-" with the skeleton piped>
```
- It prints `nothing to promote: ...` when the target already holds every first-parent commit of
  the source. Print that line and **STOP**; nothing is written.
- Otherwise it prints one JSON object. Its `document` is the whole candidate: one slice per
  first-parent commit of `<target>..<source>`, oldest first, each carrying that commit as its
  `cut_commit`, the commit's subject as its title, and a recorded `source.commit` — the pin.
  Its `report.slices` gives each slice's `id_source` (`series`, `milestone` or `commit`),
  `files` and `lines`. This command derives none of that by hand.

"revise" for a promoted division accepts exactly two changes, both made by editing the
candidate's `slices` and re-running `check`: **fold** adjacent commits into one request (keep
only the later commit's slice) and **drop a tail** (remove the last slices). Any ordered
subsequence of the source's commits is a valid series; nothing else about an existing commit can
be revised, and path-grain `narrow` is not offered.

**Validate**:
```bash
bash .claude/scripts/slice-series.sh check <candidate-path-or- "-" with the document piped>
```
For a promoted candidate, print `check`'s `target_only=<n> promoted_merges=<m> other=<k>` line
verbatim. It counts the commits the target holds that the source line does not; a non-zero
`other` means the merged result will differ from what the source line tested. A promoted
candidate that `check` refuses names its own remedy: `44 promoted_series_shape` and `45
source_unresolvable` are declaration or revise mistakes, never something to route around.
If `check` refuses, print its refusal verbatim and enter the response loop below. On a
fresh-draft candidate, the reachable codes are `27 depends_on_cycle` and `36
unclaimed_deletion_or_rename` — both task-*declaration* gaps (a member task's own `dependencies[]`
edge projecting to a cycle across units, or a deletion/rename no included unit's `file_scope`
declares): fix the named task's own declaration and re-run `/slice`, which re-derives the draft.
`20 target_unresolvable`/`21 work_ref_unresolvable`/`22 target_not_ancestor` are already resolved
by STEP 1/STEP 2; a `narrow`-sourced subset refuses nothing else `narrow` itself did not already
resolve.

**Print `check`'s own `unfinished_milestone=<id> members_not_terminal=<ids>` line(s) verbatim**,
one per line printed, as its own labeled block:
```
 unfinished  m2 names 1 member not yet terminal: 507
```
Omitted entirely when `check` printed no such line. This is a disclosure, never a refusal: the
cut still proceeds, and an operator who approves it has decided an in-flight milestone's
unfinished work should still be cut now.

**Run the per-slice predicted-gate-status forecast** against the same candidate `check` just
validated:
```bash
bash .claude/scripts/slice-gate-forecast.sh forecast <target> ${work_ref} <candidate-path-or- "-" with the document piped>
```
(A promoted run passes `<source ref>` where a cut passes `${work_ref}`: the forecast reads the
difference the slices are actually taken from.)
Print its output verbatim, one line per declared slice, as its own labeled block
(`forecast   a  RED ... / b  GREEN ...`).
This script is fail-open, absolute, and never refuses or exits nonzero on an absence: when this
repository declares no `project_gates` at all, it prints nothing — omit the block entirely
rather than printing it empty.

Once `check` succeeds, print the proposal:
```
 id  title                          opens against
 a   <title>                        <target>
 b   <title>                        slice/<series_id>/a   (depends on a)
 c   <title>                        <target>   cut_commit <short sha>

 assigned     <n> units cut; <n> units carried no diff content on this range
 tail         <n> commits after the last unit's boundary are unclaimed; not cut
 narrowed     <n> unit(s) cut by path instead of commit, per revise request   (omitted when 0)
 cost         <n> slices: <n> typed pushes and <n> /slice invocations, one slice at a time

 approve / revise (say what to change) / cancel
```
A commit-cut row's `cut_commit <short sha>` states plainly that the slice's boundary is that
commit's own tree, not a path declaration — what it carries is that commit's content less the
unclaimed tail, never a subtraction over `paths`. Every row above is always printed, with zeros
shown as zeros.

A promoted proposal prints the same table with every row's last column reading `adopts <short
sha>`, and these rows in place of `assigned`, `tail` and `narrowed`:
```
 source       <line id> (<remote>/<branch>) at <short sha>: <n> commits, each adopted as it stands
 target only  <n> commits on <target> are not on the source: <m> merges of promoted commits, <k> other
```

Ask via `AskUserQuestion`:
```json
{
  "question": "Approve this division?",
  "header": "Confirm Slices",
  "multiSelect": false,
  "options": [
    {"label": "approve", "description": "Write the series file and build the slices"},
    {"label": "revise", "description": "Say what to change (a different bar, a path-grain narrow for an interleaved unit, dependencies)"},
    {"label": "cancel", "description": "Abort. Nothing is written."}
  ]
}
```

**Response handling**:
- **"approve"**: **IMMEDIATELY CONTINUE** to STEP 5.
- **"revise"**: ask what to change as free text (e.g. "narrow m3 by path", "bar 2,000 / 40", "m3
  depends on m1"), re-draft accordingly — re-running the unit-set walk above, or the `narrow` call
  for a named interleaved unit — and return to the top of this step. Writes nothing.
- **"cancel"**: print "Cancelled. Nothing was written." and **STOP**.

**Nothing is written before approve.**

---

### STEP 5: On approval

**EXECUTE NOW** (reached only when STEP 4's response handling above reached "approve"):

1. Allocate a `series_id` (short, stable, derived from the work ref and target — never a task
   number). Check whether `specs/.orchestration/slices/<series_id>.json` already exists:
   - **Does not exist**: attach `"landing_mode": "<resolved mode>"` — the STORED value only,
     `"pr"` or `"squash"`, never the flag token `"stack"` — to the approved candidate document,
     then write it to that durable path. This is the field's only write: set once, at the
     document's first durable write, never rewritten by a later re-cut. A promoted candidate
     already carries its `source` object (line, remote, branch and the pinned commit `promote`
     recorded); it is written with `landing_mode` on the same footing and never rewritten
     either, so the document says by itself which kind of series it is. Continue to item 2.
   - **Exists**: run `check` with this fresh draft as the candidate, keyed against the durable
     document's own path (`ss_check_locked_slice_paths` compares the candidate's locked slices
     against the durable document's `paths`/`old_path_claims` only). On success, write the
     approved candidate over the durable path — carrying the already-recorded `landing_mode`
     through unchanged, never re-attached from this invocation's own resolution — and continue to
     item 2: this covers an ordinary re-cut (redividing anything still `proposed`), dropping a
     `merged` id (no outstanding review to lock against), and the one narrow exception admitting a
     locked slice's declared paths growing by a missing deletion alone (see "The visible stack and
     re-derive, never rebase" below) — `check` never refuses any of these three, so no dedicated
     branch is needed for them. **KEEP a `merged` slice declared whenever any still-open slice
     declares a `depends_on` edge to it.** Dropping it there is refused, and so is every repair
     that follows from dropping it: the fresh draft refuses `26 depends_on_unknown`, because
     `ss_check_depends_on` resolves every `depends_on` target against the candidate's own
     `slices[]` alone and the dependent's edge is now dangling; and editing that dependent's
     `depends_on` to drop the dangling id refuses `29 locked_slice_paths` in turn, since D9 makes
     `depends_on` immutable for a `pushed`/`open` slice. Retaining the merged slice costs nothing
     and is what `check` admits: its own globs match zero paths of the difference — its content
     has already landed, so the difference legitimately excludes them — and that zero hit is
     exempt from `25 glob_empty`, disclosed as a `merged_slice_glob_exempt=` line rather than
     refused. On refusal — most commonly `29 locked_slice_paths` (a
     `pushed`/`open` slice's `paths` or id actually changed) — print `status`
     (`bash .claude/scripts/slice-series.sh status specs/.orchestration/slices/<series_id>.json`)
     first so the operator sees what is locked and why, then `check`'s own refusal verbatim, then:
     `to discard this series and start over, run slice-series.sh abandon <path> (STEP 6); abandon
     refuses while any slice still carries an open request.` — and **STOP**. Write nothing.
2. **Build the WHOLE SERIES in this one invocation, in both modes** — `next`/`build --only`
   one-at-a-time selection is not either mode's driver:
   ```bash
   bash .claude/scripts/slice-series.sh build specs/.orchestration/slices/<series_id>.json
   ```
   No `--only` selector. Every ready slice is built as a local branch chained on its
   predecessor's own freshly built commit from this same invocation. Print every returned `SLICE
   <id> built ...` line. A promoted series prints `SLICE <id> adopted ...` lines instead, and
   print those the same way: each slice's branch is created AT the source line's own commit, and
   no commit is written.
   - **In `--stack` mode additionally**: the local target is fast-forwarded onto the last of them
     by compare-and-swap, and the script reports one `TARGET <branch> advanced <old> -> <new>
     last_slice=<id> remote=<remote>` line. Print it too. Three refusals this build can report,
     each by name, each leaving refs where they were: `42 target_checked_out_in_worktree`, `43
     target_advance_not_fast_forward`, `30 ref_compare_and_swap_conflict`. Print the refusal
     verbatim and **STOP**; never force a ref and never retry with a different form.
   - **In `--pr` mode**, no target advance — that is the stack mode's own mechanism.

   **THE DEPENDENT-CHAIN RETARGET COST, STATED HERE AND NOT DISCOVERED AT OPEN TIME**: a slice
   with a `base_slice` opens its request against its PREDECESSOR'S branch, not against the
   target. Each time a predecessor merges, every dependent's already-open request must be
   retargeted (STEP 6 item 10 offers it; STEP 7 performs it, only on an explicit yes). Since
   `depends_on` is declared dependency-minimally, the cost is bounded by the number of slices
   that actually carry a declared edge to a still-unmerged predecessor — commonly zero for a
   series whose units cross no dependency boundary. An INDEPENDENT slice bases on the target
   directly and carries none of it. Print this cost, with the actual count for this series,
   alongside the built lines.

   **THE MERGE-METHOD CONSTRAINT OF A PROMOTED SERIES, STATED HERE TOO**: a promoted slice is
   merged only when its commit is in the target's ancestry. A merge commit (or a true
   fast-forward) puts it there; a squash or a rebase merge lands the same content under a
   different commit, leaves the two lines divergent, and makes the next `/slice --pr` propose the
   same commits again. Nothing in this command can enforce the method — merging is the
   operator's act on the forge — so print, beside the retarget cost:
   ```
   merge      each request of this series must be merged with a merge commit; a squash or rebase
              merge lands the content but not the commit
   ```
   Every slice of a promoted series is chained on its predecessor, so the retarget count above is
   the number of slices less one. Where the forge deletes a merged request's head branch it
   retargets the open dependents itself, and the count is zero. When the forge is GitHub, read
   both settings once and print one advisory line:
   ```bash
   gh repo view --json mergeCommitAllowed,deleteBranchOnMerge
   ```
   ```
   forge      merge commits allowed: <yes|no>; head branch deleted on merge: <yes|no>
   ```
   This read is advisory and fail-open: when it cannot be made, print `forge      merge settings
   not read (<reason>)` and continue.
3. The union — the target's tree overlaid with every built slice equals the work ref's tree on
   every assigned path — needs no separate runtime check here: STEP 4's `check` already proved
   every claimed commit is uniquely ordered, and the overlay primitive `build` uses is the same
   one the script's own suite statically proves preserves that assignment. A promoted series has
   nothing to prove here at all: each slice IS a commit of the source line.
4. Branch on `--local-greenness`:
   - **`--local-greenness` present**: run
     ```bash
     bash .claude/scripts/slice-greenness.sh check specs/.orchestration/slices/<series_id>.json
     ```
     over the whole series and print each returned per-slice line verbatim (a clean verdict as-is;
     a new-regression or undeclared-dependency verdict, exit `30`/`31`, as-is; a skipped-no-command
     report, exit `20`, verbatim — back-referencing STEP 4's own greenness line rather than
     re-explaining; no greenness claim was made for this slice). The verdict is **printed, never
     gating**: item 5's push line still prints on every outcome.
   - **`--local-greenness` absent**: run no capture. Print one explicit not-measured line:
     `greenness  not measured for <id> this invocation (no --local-greenness) -- see STEP 4's
     greenness line above`, and continue to item 5.
5. Print the push lines, branching on this invocation's resolved landing mode (STEP 2). Neither
   branch below pushes anything in THIS invocation — a build invocation's own `UserPromptSubmit`
   hook fires BEFORE this step runs, so it cannot mint a grant bound to a commit this same
   invocation is only now producing (`hooks/please-grant.sh`'s header documents the structural
   reason). Both branches instead name the exact NEXT typed line, which mints from the
   now-advanced state and performs the push itself, inside that same later invocation (STEP 6
   items 6/7 below).

   **In `--pr` mode**: one informational line per built slice, naming what it will eventually
   push to, and ONE typed line for the whole series:
   ```
   a  built  <short sha>   push: slice/<series_id>/a -> <remote>
   b  built  <short sha>   push: slice/<series_id>/b -> <remote>   (base slice a)
   grant: /slice --pr        mints one series-scoped grant per unmerged slice
   then: /slice --pr
   ```
   **The typed line is `/slice --pr` itself, not N separate `/please push` lines.** A typed
   `/slice --pr` is `hooks/please-grant.sh`'s fourth mint prefix and mints the series-scoped
   `push_slice_series` class: one grant per unmerged slice of this series, each bound to this
   series' `slice/<series_id>/*` ref pattern and to its PINNED work commit — for a promoted
   series, its pinned SOURCE commit, the one `check` and `build` validated against. The grant is
   minted with the work tree on the integration branch in both cases; the source line is never
   checked out. A promoted slice's line reads `adopted` where a cut slice's reads `built`. The
   NEXT typed
   `/slice --pr` performs every one of those pushes itself, under that grant, in that same
   invocation (STEP 6 item 7), reporting each result — it never prints lines for the operator to
   run by hand. `guard-git-push.sh` still admits each push only on a live, matching, fresh grant:
   a force form, a ref outside `slice/<series_id>/*`, or a ref in another series are all refused
   whatever is live.

   **In `--stack` mode**: exactly ONE status line, for the TARGET, for the whole series — no push
   line, because this build invocation cannot itself push:
   ```
   a  built  <short sha>   (local only, not pushed)
   b  built  <short sha>   (local only, not pushed)
   target  <target-branch>  advanced to <short sha of the last slice>
                            cannot push yet -- the grant mints on the NEXT invocation's own prompt
   then: /slice --stack
   ```
   The NEXT typed `/slice --stack` mints the `push_slice_stack` grant from the target's
   now-advanced tip and performs that one push itself, in that same invocation (STEP 6 item 6),
   reporting success, a guard refusal, or a non-fast-forward with its remedy — never printing a
   `git push`/`/please push` line for the operator to run by hand, and never retrying with force.
6. **Do not push. Do not invoke the forge CLI here. Do not create a pull request.**

**STOP** here for this invocation. The operator runs the typed line named above (`/slice --pr` or
`/slice --stack`) to perform the push(es) and continue.

---

### STEP 6: The continue step (a later `/slice` while a series is in flight)

**EXECUTE NOW** (reached either from STEP 2's `continue` choice, or because exactly one in-flight
series exists and resolution found it unambiguous):

1. Run `bash .claude/scripts/slice-series.sh status specs/.orchestration/slices/<series_id>.json`
   and print one state line per slice (local/remote ref state, `merged`, `rebuild_due`,
   `own_path_drift`, `base_slice`, `base_state`, and for a promoted series `landed`).

   To discard this series entirely instead of continuing it, run
   `bash .claude/scripts/slice-series.sh abandon specs/.orchestration/slices/<series_id>.json`: it
   deletes the series document and every local ref it records, reporting exactly what it removed,
   and refuses — deleting nothing at all — if any slice has a pushed remote ref or a recorded
   `request_url`. Close the request on the forge by hand first, then re-run `abandon`, which
   notices via its own read-only forge reconciliation and clears.
2. **A merged marking**: for each slice `status` reports `merged=yes`, mark its `state` as
   `merged` in the series document — a content test result, no question needed. For a promoted
   series `merged=yes` is an ancestry result instead: the slice's commit is in the target's
   history (`landed=ancestry`).

   **A squash-landed promoted slice** — `merged=no landed=content` — is NOT marked merged, here
   or by `reconcile`: its content is on the target under a different commit. Print one line per
   such slice, with the remedy:
   ```
   <id>  content is on <target> but its commit is not in <target>'s ancestry (squash or rebase merge)
         merging any later slice of this series, or the source tip, with a merge commit puts it back
   ```
3. **A declared-but-unbuilt slice**: for each slice whose `state` is still `proposed` and whose
   `status` row reports `local_ref=absent` (a build that refused partway), run `build` over the
   whole series — not `build --only <id>` per slice, since a chain's later slices take their
   parent from the predecessor's own freshly built commit in the same invocation — and print the
   resulting `SLICE <id> built ...` lines plus each slice's own informational push-target line
   exactly as STEP 5 item 5 does on a first build. Omit this bullet when every declared slice
   already carries a built commit. The ACTUAL push for any such slice happens uniformly in item
   7's push preamble below (`--pr` mode) or item 6's landing push (`--stack` mode) — never here.
4. **A rebuild due**: this item cannot fire for a promoted series — `status` reports
   `rebuild_due=no` for every slice of one, since an adopted commit is an existing object and
   there is nothing to re-derive. Otherwise: for each slice `status` reports `rebuild_due=yes`,
   re-run `build --only
   <id>` (re-derive, never rebase — a fresh overlay against the current base, never a restack).
   `status`'s `own_path_drift` field names which of the two causes (the base moved, or this
   slice's own declared paths drifted) applies; the remedy is the same `build --only <id>`
   re-derive either way. Branch on the PRE-rebuild `remote_ref` state `status` reported for this
   slice:
   - **Never pushed** (`remote_ref=absent`, `--pr` mode): no separate handling here — this slice
     is now part of item 7's own push preamble below, pushed plainly under this invocation's
     grant exactly like any other never-pushed eligible slice.
   - **Already pushed** (`remote_ref=exists`, now stale after the rebuild): print the push line
     again with `--force-with-lease` named, for the operator to run BY HAND — deliberately
     retained unchanged. A force form is never grant-authorizable (`push-grant-lib.sh`'s
     categorical exclusions refuse it outright), so this one case stays a typed, manual line,
     never an automatic push.
5. **The once-per-series merge-up** (`--stack` mode only, placed before the landing push below
   because every later cut depends on it): when `status` or a `check` reports the target is no
   longer an ancestor of the work ref (`22 target_not_ancestor`), run `slice-series.sh merge-up
   specs/.orchestration/slices/<series_id>.json` and print its one returned line verbatim —
   either `MERGE-UP not needed: ...` or `MERGE-UP <branch> <old> -> <new> tree=<tree>
   absorbed=<commit>`.
6. **The stack-mode landing push** (`--stack` mode only — takes the place of the open-selection
   question below, the reviewer apparatus, and the base-retarget bullet, for this whole
   invocation; STEP 7 is never reached on this path): print each built slice's own line as
   local-only:
   ```
   a  built  <short sha>   (local only, not pushed)
   target  <target-branch>  advanced to <short sha of the last slice>
   ```
   Then branch on this invocation's own named flag (STEP 1):
   - **Flag is `--stack`** — the typed line STEP 5 or a prior STEP 6 round named, which mints the
     `push_slice_stack` grant for this exact landing push: run the push itself —
     ```bash
     bash .claude/scripts/git-push-granted.sh --remote <remote> --ref <target-branch>
     ```
     and report the result inline:
     - **Success**: `target  <target-branch>  pushed <old sha> -> <new remote sha>`. Then, and
       only on this success branch, report the CI run the push just triggered — see "The landing
       run is reported, never waited on" below.
     - **Guard refusal** (no live/matching grant, an expired grant, or a categorical exclusion):
       print the guard's own stderr verbatim and **STOP** — never retry, never append a force
       flag.
     - **Non-fast-forward** (the remote target advanced since this grant's `HEAD_SHA` was
       bound): print the wrapper's own non-fast-forward output, then name the remedy: run
       `slice-series.sh merge-up specs/.orchestration/slices/<series_id>.json`, then a fresh
       `/slice --stack` — never a force push.
   - **Flag is anything else** (a bare `/slice` continue mints no grant at all —
     `hooks/please-grant.sh` recognises only a literally typed `--stack` word): skip the push
     attempt entirely — it would certainly be refused for want of a grant — and print the typed
     line needed instead:
     ```
                              not yet pushed
     then: /slice --stack
     ```
7. **The per-slice pushes, then the one open question** (`pr` mode only; assembled once per
   invocation).

   **Push preamble**: build the push-eligible set — every slice that is built, unmerged, and
   whose `status` row reports `remote_ref=absent` (never pushed at all; a rebuild-due slice that
   was already pushed before is excluded here, per item 4's own force-with-lease path above, and
   stays a manual line). Branch on this invocation's own named flag (STEP 1):
   - **Flag is `--pr`** — the typed line that minted the `push_slice_series` grant this step
     consumes: push each eligible slice ONE AT A TIME, under that grant —
     ```bash
     bash .claude/scripts/git-push-granted.sh --remote <remote> --ref slice/<series_id>/<id>
     ```
     and report each result inline: success, with the new remote SHA; a guard refusal, with the
     guard's own stderr printed verbatim — stopping THAT SLICE only, never the whole series (the
     loop continues to the next eligible slice). A never-pushed ref cannot itself be a
     non-fast-forward; treat any unexpected non-fast-forward report from the wrapper the same as
     a guard refusal. Never append a force flag on any refusal.
   - **Flag is anything else** (a bare `/slice` continue mints no grant at all): skip every push
     attempt in this set — each would certainly be refused for want of a grant — and print the
     typed line needed instead, once: `then: /slice --pr`. Continue to the open question below
     using whatever slices are ALREADY pushed from an earlier round (unaffected by this skip).

   **The one open question**: build the eligible-to-open set — every slice whose remote ref NOW
   equals its recorded commit (`remote_matches_recorded=yes` — true for a slice the preamble just
   pushed, or one pushed in an earlier round) and that has no `request_url` yet. Print the full
   eligible set first, one line per slice, naming its id, title, derived base, head, and whether
   `status`'s own `open_deferred` field reports `true` (`deferred last round`) or not (`not yet
   considered`). Then ask, via `AskUserQuestion` with `multiSelect: true`, chunked to at most 4
   options per question (the documented 2-4 ceiling) until every eligible slice has been offered
   exactly once:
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
   **Disposition, for every eligible slice, whether selected or not**:
   - **Not selected**: run `slice-series.sh defer specs/.orchestration/slices/<series_id>.json
     <id>` and print one line stating it stays built and held back.
   - **Selected**: if it already carries `open_deferred` from a previous round, first run `defer
     ... <id> --clear`. Then, immediately before STEP 7's open call for this slice — never
     after — `Read` the body file at `specs/.orchestration/slices/<series_id>/<id>.md` from disk
     and print it in full. This print is the one safety property a second question used to exist
     for: the operator sees the exact bytes about to be sent before any forge call, with no
     further question — selecting a slice here is the approval. Print one line stating a reviewer
     is attached on the forge, by hand, after the request opens; this command assembles no
     reviewer candidate pool and asks no reviewer question.
8. **Per-slice greenness** (only when at least one slice in this series has a current, built
   `commit`):
   - **`--local-greenness` present**: run ONE `slice-greenness.sh check
     specs/.orchestration/slices/<series_id>.json` over the whole series and print each returned
     line (a skipped-no-command report, exit `20`, prints verbatim — no greenness claim was made
     for this series; or an `[UNDECLARED-DEPENDENCY: ...]` reclassification, also verbatim).
   - **`--local-greenness` absent**: run no capture, once for the whole series, and print:
     `greenness  not measured for this series this invocation (no --local-greenness) -- CI is
     the sole authority for these slices' greenness`.
9. **Tracked CI reconciliation** (unconditional, independent of `--local-greenness`): run ONE
   `slice-ci-tracker.sh check specs/.orchestration/slices/<series_id>.json` over the whole series
   and print each returned line verbatim — read-only, never waits, polls, or retries. In a
   stack-mode series this sweep reports nothing, and that is not a degrade: the tracker keys off
   a `request_url` no stack-mode slice ever carries, so the landing line's own run is reported on
   the push's success branch instead (item 6, and "The landing run is reported, never waited on"
   below).
10. **A base retarget due** (`pr` mode only — a stack-mode slice never carries a `request_url`):
    for each slice that has a `request_url` and whose derived base has changed (its dependency has
    since merged), print the old and new base and offer to retarget; "yes" runs STEP 7's retarget
    action for that slice. **A stale target** (`pr` mode only): if the target is no longer an
    ancestor of the work ref, print one line naming the merge-up needed and nothing else —
    `/slice` never merges in this mode. That line is suppressed for a promoted series: its
    target diverges from its source as soon as one slice lands by a merge commit, which is the
    expected state, and the work ref's ancestry has no bearing on it.

**STOP** after printing what is due; nothing here pushes or opens anything the operator did not
just say "yes" to.

---

### STEP 7: The open and retarget step — the only place a forge call appears

**EXECUTE NOW**, only for a slice the operator just said "yes" to (opening, from STEP 6 item 7;
or retargeting, from STEP 6 item 10 — never automatically):

1. Detect the platform as in STEP 2 (remote URL host, falling back to `gh auth status` / `glab
   auth status`).
2. **Derive the base.** Read the slice's `base_slice` field from the series document (written by
   `build`, never recomputed here from `depends_on`): empty means the base is `<target>`; a
   dependency id means the base is `slice/<series_id>/<base_slice>`.
3. **Open** (for a slice the operator said "yes" to opening):
   - **Immediately before the forge call**: re-`Read` the body file at
     `specs/.orchestration/slices/<series_id>/<id>.md` from disk and print it in full — this
     mandatory re-read-and-display runs regardless of call site, so the operator always sees the
     exact bytes about to be sent.
   - For GitHub: `gh pr create --base <derived-base> --head slice/<series_id>/<id> --title
     "<title>" --body-file specs/.orchestration/slices/<series_id>/<id>.md`.
   - For GitLab: `glab mr create --target-branch <derived-base> --source-branch
     slice/<series_id>/<id> --title "<title>" --description "$(cat
     specs/.orchestration/slices/<series_id>/<id>.md)"`.
   - On success, extract the URL and record it as that slice's `request_url` in the series
     document, and set its `state` to `open`.
   - **Record the CI tracker** (only after the create call above has already succeeded):
     `bash .claude/scripts/slice-ci-tracker.sh record specs/.orchestration/slices/<series_id>.json
     <id> <request_url> <head-sha>`, where `<head-sha>` is the slice's own recorded `commit`. A
     non-zero exit from this call prints verbatim and does not roll back or re-report the open.
   - On failure, print the CLI's error verbatim and leave the series document untouched for that
     slice — the operator can retry `/slice` once the underlying problem is fixed.
   - Print one line stating a reviewer is attached on the forge, by hand, after the open — this
     command assembles no reviewer candidate pool.
4. **Retarget** (for a slice the operator said "yes" to retargeting — an already-open request
   whose dependency has since merged, so its derived base is now `<target>` instead of the
   dependency's branch it was opened against):
   - For GitHub: `gh pr edit <request_url> --base <derived-base>`.
   - For GitLab: `glab mr update <request_url> --target-branch <derived-base>`.
   - On success, record nothing new: `request_url` and `state` stay exactly as they are — the
     base itself lives on the forge, not in the series document.
   - On failure, print the CLI's error verbatim and leave the series document untouched for that
     slice, matching the open action's own failure handling.

This is the **only** step in this command, the script, or anywhere else in this record that calls
a forge CLI to WRITE anything — covering both of this step's forge actions, open and retarget.
Several READ-ONLY forge calls exist elsewhere in this record and mutate nothing: the
configuration step's one advisory read of the operator's permission and each branch's protection
(a GraphQL query on GitHub, two `glab api` GETs on GitLab), STEP 5's
advisory merge-settings read for a promoted series (`gh repo view --json`), STEP 6's
tracked-CI-reconciliation bullet (`scripts/slice-ci-tracker.sh check`, itself calling `gh pr
checks`, `gh run view`, `glab mr view`), STEP 6 item 6's own landing-run report (`gh run list` /
`glab ci list`, on the push's success branch only — see "The landing run is reported, never
waited on"), and `scripts/slice-series.sh`'s own `ss_forge_request_reconciled` (`gh pr view`,
`glab mr view`, confined to `abandon`'s reconciliation branch). Nothing upstream of here ever
calls a forge WRITE.

---

## The visible stack and re-derive, never rebase

The default order of opening builds and opens a dependent slice only after its one dependency has
merged — under this default every slice is one commit on the target's tip, pushed once, and never
force-pushed. A **visible stack** (opening a dependent slice early, against its one unmerged
dependency's own branch) is allowed only when asked for in "revise" at STEP 4; its cost is stated
alongside the proposal — after the dependency merges, every already-pushed dependent is rebuilt on
the new base and needs one further typed `--force-with-lease` push (STEP 6 item 4). A dependent
slice opened early additionally has its already-open request's own base retargeted to the target
once its dependency merges — offered as STEP 6 item 10 and performed only from STEP 7's retarget
action, on an explicit "yes", never automatically.

**A `--stack` series IS a stack — of LOCAL branches, which is why it needs no force push.** Both
landing modes build the same way: slice *k* is one commit on slice *k-1*'s own built commit, the
first of a chain on the target tip. What prevents a force push in `--stack` mode is not a gate
withholding a stacked base — it is that the mode pushes NO SLICE BRANCH AT ALL. The command
fast-forwards the LOCAL target onto the last slice by compare-and-swap and names one further
typed line — `/slice --stack` — which performs the one push this mode ever makes, for the
target itself, so there is no remote slice ref whose history a rebuilt predecessor could diverge
from. A rebuilt dependent in `--stack` mode changes local refs only.

**Re-derive, never rebase.** Every rebuild in this command (STEP 6) is a fresh overlay against the
then-current base. There is no restack operation, no three-way merge of slice commits, and no
conflict resolution performed anywhere in this command.

**The one merge the command DOES make: the once-per-series merge-up.** A stack landing puts a new
commit on the target that is a content subset of the work ref and NOT in its ancestry, so
`check`'s own ancestry test refuses (`22 target_not_ancestor`) every later cut until the target is
absorbed back. `slice-series.sh merge-up` performs exactly that absorption, once per series, as
`git commit-tree <work>^{tree} -p <work> -p <target>` followed by a three-argument
compare-and-swap `git update-ref` — two parents, ONE tree, the work ref's own. It is not a content
merge and cannot conflict: a plain `git merge` of the same two commits conflicted on 15 files in
the measured series, and `git merge` is forbidden outright by
`context/patterns/ref-plumbing-landing.md`. Keeping the work ref's tree is also what makes the ref
move safe while that branch is checked out, which it normally is.

**A `pushed`/`open`/`merged` slice's declared `paths` are immutable while still declared (Decision
D9).** A re-cut may freely redivide anything still `proposed` — nothing above locks a `proposed`
slice. The moment a slice first reaches `pushed`, its `paths` set is frozen for as long as it
remains declared: `check` and `build` both refuse (exit `29`, `locked_slice_paths`) a candidate
that redeclares a different `paths` set for a `pushed`/`open`/`merged` slice it still declares, or
that drops a `pushed`/`open` slice's `id` entirely. The one escape for a `pushed`/`open` slice is
`abandon`ing the whole series (STEP 6), which itself refuses (exit `33`) while any slice still
carries an open request.

**One narrow exception: a `pushed`/`open` slice may gain a missing declared deletion and be
re-cut in place, request still open.** When the work ref advances after a slice is pushed and
deletes a target-only path that slice's own `paths`/`old_path_claims` never claimed, `check`
admits a redeclaration that is a pure SUPERSET of the durable set — nothing dropped, only the
missing deletion-shaped entry added — without tripping exit `29`. STEP 5 above writes and builds
it exactly like any other passing `check`; no dedicated arm is needed, because `check` itself
already admits the shape. The repair is recorded on the document itself as a `supersession` field
(prior commit, the entries added, the reason) — a disclosure only, read by nothing downstream.

**A `merged` slice may be dropped by a re-cut — this is not D9's escape hatch, it is the normal
case.** Once a slice's content has landed on the target and its unit is closed, a fresh draft
simply omitting it is ordinary continuation, never a `locked_slice_paths` refusal: nobody is
still reviewing content that has already landed, and STEP 5's generic "check passes, write and
build" path handles it the same way it handles any other passing candidate.

**Except when a still-open slice depends on it — then keep it declared.** D9 is not what refuses
the drop in that case; `ss_check_depends_on` is, with `26 depends_on_unknown`, because it
resolves every `depends_on` target against the candidate's own `slices[]` alone and the drop
leaves the dependent's edge dangling. Editing that dependent's `depends_on` to remove the
dangling id is refused too, by `29 locked_slice_paths` this time, since `depends_on` is immutable
for a `pushed`/`open` slice. Keeping the merged slice declared is the configuration `check`
admits, and it costs nothing: the slice's own globs match zero paths of the difference, and that
zero hit is exempt from `25 glob_empty` and disclosed as a `merged_slice_glob_exempt=` line.

**`abandon`'s read-only forge reconciliation.** Once the operator has closed a blocking request on
the forge by hand, re-running `abandon` no longer refuses on it: inside the `request_url` refusal
branch only, `abandon` queries the live forge state read-only (`gh pr view <url> --json state` for
a GitHub URL, `glab mr view <url>` for a GitLab URL) and clears that slice's refusal when the
result is unambiguously `CLOSED` or `MERGED`. Every other outcome fails closed to the exit-`33`
refusal, unchanged. This performs no forge write of any kind; a slice known only by a stale
local-to-remote tracking ref (no `request_url` recorded at all) is not queried this way at all —
its refusal names `git fetch --prune <remote>` as the operator's own read-only remedy.

## A promoted series adopts, never builds

When the target's declared landing line names another declared line as its `source`, a `--pr`
series is *promoted*: its slices are that line's own first-parent commits. Three things follow,
and `context/contracts/slice-landing-modes.md`'s "Promoted Series" section states each in full.

- **Adopt, not build.** `build` creates `slice/<series_id>/<id>` at the source line's own commit
  by compare-and-swap. No tree is cut and no commit object is written, so the request's head is
  byte-for-byte the commit the source line tested.
- **Ancestry, not content.** A promoted slice is merged when its commit is in the target's
  history, and only then. A squash or rebase merge is named on every `status` and `reconcile`
  run and recorded nowhere.
- **The work ref is only where the command runs.** STEP 1's admission check is unchanged — the
  work tree stays on the integration branch — and the source line is never checked out. The
  series is still recorded against the work ref, which is how a later `/slice` and the push
  grant find it.

## The landing run is reported, never waited on

A `--stack` landing push triggers a CI run on the target branch itself. STEP 6 item 6's success
branch reports that run and stops there; it does not wait for it, and this invocation never
learns the run's verdict.

**This is the sibling scripts' own decision, honoured here rather than re-litigated.**
`scripts/slice-ci-tracker.sh`'s header carries a named section — `RECORD NOW, RECONCILE LATER —
THERE IS NO BLOCKING WAIT ANYWHERE IN THIS SCRIPT` — which states that neither of its
subcommands "polls, waits, retries, listens for an event, or starts a background process", and
names `gh pr checks --watch`, `gh run watch`, `gh event listen` and `glab ci status --live` as
blocking waiters "deliberately never used". This command adds no waiter of its own on the stack
path for the same reason: the operator's next invocation is the reconciliation trigger.

**Why the tracker cannot serve this path at all.** `slice-ci-tracker.sh record` keys every
tracker file off an opened request's `request_url`, and a stack-mode slice never carries one
(STEP 6 item 10 states this directly). So STEP 6 item 9's tracker sweep has nothing to reconcile
for a stack series, and the landing run is reachable only as a BRANCH run — a different lookup
than the tracker's own request-scoped one.

**What the success branch prints**, immediately after the `pushed` line, via one read-only call
(`gh run list --branch <target-branch> --limit 1 --json databaseId,headSha,status,url`, or
`glab ci list --branch <target-branch>` on a GitLab remote):

```
run     <run id>  queued|in_progress  <url>
                  head <short sha> — not waited on; a later /slice reports its verdict
```

Report the run ONLY when its `headSha` equals the sha just pushed. CI commonly has not
registered the run yet at this moment, and a run whose head is the PREVIOUS commit is a
different commit's answer — the same staleness reasoning `slice-ci-tracker.sh check` applies
locally before it will spend a forge round-trip. When no run matches, print one line and
continue:

```
run     none registered for <short sha> yet; a later /slice reports it
```

A failure or non-zero exit from this lookup is never fatal and never retried: the push has
already landed and the grant is already spent, so print the error and stop reporting — exactly
the posture `git-push-granted.sh` takes for its own post-push tracking step.

## One invocation, one target

A series never spans two targets, because the bar, the ancestry test, and the exhaustiveness
check (STEP 4's `check` run) are all facts about one target. A promoted series likewise has one
source: the line its target declares. Work bound for a second target is a
second series, started by a second `/slice` invocation choosing a different target at STEP 2.

---

## Agent Restrictions

This command MUST NOT be invoked by any agent, skill, or lifecycle script. It appears in no
skill-to-agent mapping, and no automated dispatch path names it. `scripts/slice-series.sh` itself
contains no push, checkout, merge, or forge-WRITE invocation (its own suite asserts this
statically); its only forge calls at all are the two read-only queries inside `abandon`'s
Decision D9 reconciliation (`gh pr view` / `glab mr view`, above), which mutate nothing — every
irreversible or outward-facing action in this whole mechanism (the pushes this command itself
performs in STEP 6, each gated on a grant that only a literally typed `--pr`/`--stack` word
mints; the one still-manual `--force-with-lease` push the operator types via `/please`; and the
forge call in STEP 7) happens only on this command's own, user-typed invocation, never
autonomously. STEP 3's `Edit` and scoped-committer grants are local-only: STEP
3 participates in no push, no forge call, and no grant mint, so its write capability is not an
extension of STEP 7's outward-facing path.

## Related Commands

- `/please` — authorizes the one still-manual push this command never performs itself: a
  `--force-with-lease` push of a rebuilt, already-pushed slice (STEP 6 item 4), and an ordinary
  branch push outside this command's own grant classes.
