# Research Route Rubric

This rubric is the shared calibration guide every research agent — core and extension — uses to
choose the `verdict` value it writes into `next` on a completed research round. It defines the
signals a research agent weighs and gives short worked examples mapping each signal pattern onto
one of the five research-round verdict values. It does not restate the verdict vocabulary, the
`next` payload shape, or the `hold_until` condition vocabulary: those live in
`context/contracts/route-verdict.md`, referenced here by pointer only.

## Purpose

A research agent that has just finished a round knows more about the task than anyone who reads
its report later: which premise claims held up, which did not, how many files are implicated,
and whether the change splits cleanly into independent pieces. This rubric turns that
in-the-moment knowledge into a single calibrated `verdict` plus a one-line `rationale` and a
small `evidence` array, written into `next` on `.return-meta.json` per
`context/contracts/route-verdict.md`'s payload shape — so the orchestrator (in a later task of
this series) can route the next dispatch without re-deriving what the research agent already
knows.

## Signals

Weigh these five signals when choosing a verdict. None is individually decisive; the worked
examples under `## Calibration` below show how combinations of them map onto a verdict.

1. **Premise claims, checked or refuted.** The task description may assert facts about the
   current state of the code (a file exists with a certain shape, a behavior works a certain
   way, a prior task landed something). Each such claim this round checked should be marked
   confirmed or refuted against live state. A description that turns out to rest on stale or
   wrong premises usually means more research is needed before planning can proceed safely.
2. **Unknowns remaining.** What does this round still not know that a planner would need? A
   report that closes every open question supports direct planning or implementation; a report
   that still has open questions central to scoping the change supports another research round.
3. **File count and likely phase count.** How many files does the change plausibly touch, and
   does the work have a natural ordering (phases with dependencies) or is it closer to one
   atomic edit? A small, single-area change supports a light plan or direct implementation; a
   change spanning many files with a clear dependency order supports a phased plan.
4. **Divisibility into independent children.** Does the change decompose into pieces that do not
   share territory, gates, or ordering — pieces that could be scoped, planned, and implemented
   independently by separate tasks? If so, dividing before further research or planning may cost
   less than carrying the whole scope through one task.
5. **Risk.** Shared territory with a concurrently-dispatched sibling, gates the change could
   trip, and irreversible or hard-to-revert state (a deploy, a push, a destructive migration) all
   raise the cost of getting the plan wrong. Higher risk favors a more cautious verdict (another
   research round, or a phased plan with explicit verification) over a direct-implementation
   shortcut.

## Calibration

Each research-round verdict value (see `context/contracts/route-verdict.md`'s research-round
set) with a short worked example showing the signal pattern that produces it:

- **`needs_more_research`** — The task description asserts a fact about current code (a script
  exists with a specific contract, a file lives at a specific path, a prior task's effect) and
  this round's check shows that assertion is stale or wrong, or the check could not be completed
  within this round. Example: a description claims a validator already checks a condition `X`,
  but reading the validator at HEAD shows no such check exists and the actual gate shape is
  undetermined. The round cannot produce a sufficient report without knowing that shape, so
  another research round is needed first.
- **`implement_direct`** — The description is a self-contained spec with no claims about current
  code to verify (or the few claims it does make all check out cleanly), the change is small and
  single-area, and no premise needs further unpacking. Example: "add a new constant and one new
  case to an existing dispatcher function, following the pattern three sibling cases already
  use" — the pattern is directly observable in the file, nothing to research further, and the
  research report itself is a sufficient spec for implementation.
- **`light_plan`** — Similar to `implement_direct` but the change is just large or structured
  enough (more than one file, or one file with a few independent edit sites) that a short plan
  adds value by naming the edit sites and verification explicitly, without needing phases or
  dependency waves. Example: a two-file edit (one script, one matching test file) with a single
  verification command.
- **`phased_plan`** — The change spans enough files, or has a clear dependency order (some edits
  must land before others can be verified, or before a shared registration step), that a
  multi-phase plan with explicit waves is warranted. Example: a change touching many files across
  several extensions plus a shared index/registry entry plus a redeploy step — the redeploy must
  come last and the file-level edits can proceed in parallel waves before it.
- **`divide`** — The round discovers that the described change is actually two or more
  independent pieces with no shared territory, gates, or ordering constraint between them, where
  splitting into separate child tasks costs less than carrying the full scope through one plan
  and one implementation. Example: a description that turns out to bundle an unrelated bug fix
  together with a new feature, where the two touch disjoint files and have no dependency on each
  other.

## Scope and Recorded Exclusions

This rubric applies to every research agent under `agent-system/extensions/*/agents/` whose own
`metadata.delegation_path[1]` is `research` on a completed round — the exact condition
`context/contracts/route-verdict.md` and `validate-return-meta.sh`'s presence check gate on.

Two files matching the `*research*agent.md` naming glob are recorded exclusions, not omissions:

- `agent-system/extensions/founder/agents/deck-research-agent.md`
- `agent-system/extensions/present/agents/slides-research-agent.md`

Both document a `delegation_path` whose `[1]` element is `deck` / `slides`, not `research` — the
validator's research-round gate structurally never fires for either, and a `next` either one
emitted would be rejected outright by `validate-return-meta.sh`'s existing wrong-phase rule (the
return's own `delegation_path[1]` does not match `research` or `plan`). Neither file carries the
canonical paragraph below, and neither is edited to add one.

## Canonical Agent-Facing Paragraph

The paragraph below is the exact, verbatim text every in-scope research agent's own file embeds
at its contract/context-reference site. Copy it character-for-character from this fenced block;
never retype or paraphrase it. The first line is this paragraph's stable anchor string, used by
`lint-agent-contracts.sh`'s Check Q to verify a research agent carries it verbatim rather than a
paraphrase.

```
Research Route Verdict: on every completed research round (`status: "researched"`), write a
route verdict into the `next` key of `.return-meta.json` per `context/contracts/route-verdict.md`'s
payload shape — `{verdict, rationale, evidence[]}` — choosing `verdict` from that contract's
five-member research-round set by weighing the signals and worked examples in
`context/contracts/research-route-rubric.md`. `rationale` is one non-empty line stating why;
`evidence` is an array of the signals that produced the verdict (may be empty but must be
present). Omitting `next` on a completed research round is rejected by `validate-return-meta.sh`.
```
