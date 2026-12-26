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

## Creation-Time Estimate (Cheap Signals Only)

Task creation (`/task`, `/meta`, `/spawn`) may record a route verdict before any research round
has run — the `route_verdict_contract` series calls this phase `"creation"`. At that moment none
of the five signals above is fully available; only cheap, syntactic reads of the task
description itself are:

- **Signal 1 (premise claims)** is available only as "does this description ASSERT facts about
  current code?" — the assertion itself is visible in the text; its truth is NOT checkable here,
  because no research round has read live state yet. A description that makes such an assertion
  cannot be estimated past "start at research" — the cheap signal can see that a premise is being
  made, never whether it holds.
- **Signals 3 and 4 (file count/phase count, divisibility)** are available only as far as the
  description ITSELF names files or independently-scoped pieces — a description that already
  enumerates "edit file A, then file B" or "do X, separately do Y" carries that structure on its
  face; a description that gives only an outcome with no named pieces does not.
- **Signal 2 (unknowns remaining)** and **Signal 5 (risk)** are effectively NOT available at
  creation time: nothing has been checked yet, so "what does a planner still not know" and
  "what gates/territory does this risk" cannot be assessed from the description alone.

**Decision rule**, applied in order:

1. If the description ASSERTS one or more checkable facts about current code (Signal 1 fires):
   record NO field. Absence of `route_verdict` on a created task already means "start at
   research" — this is the documented default, not an omission to fill in later.
2. Otherwise, the description is self-contained (no claims to verify against live code) — choose
   among the three creation-time values by the same file-count/structure cues Signals 3-4 give:
   - `implement_direct` — the description is itself a complete work list for a small,
     single-area change; nothing further needs naming.
   - `light_plan` — the description is self-contained but edit sites still need to be named
     explicitly before implementation (more than one file, or one file with a few independent
     sites).
   - `phased_plan` — the description is self-contained and already names (or clearly implies) a
     real dependency order across multiple pieces.

`/meta` applies a different test in place of rule 1: it records a creation-set verdict, chosen
by rule 2's cues, for every task whose `file_scope` names its edit sites, and leaves the field
off only for a task that names none. `/task` and `/spawn` keep rule 1.

**A probabilistic judgment model was evaluated for this three-way choice and rejected.**
TypeSafe's Jev decision model (a `choice` question over the three creation-set values) was
considered as a way to make this decision and rejected: the decision is already made inline, at
zero marginal reasoning cost, by whichever LLM surface is running `/task`/`/meta`/`/spawn` at
creation time, and the route verdict's own `rationale` field is mandatory regardless of how
`verdict` is chosen (`route-verdict.md`'s Verdict Payload section) — so the step that dominates
this judgment's cost, reading the description and writing the rationale, is unavoidable either
way. A probabilistic call would add a network dependency without removing that step.

**`needs_more_research` and `divide` are refused at the write layer** (Decision 2/Decision 3 of
the `task_creation_entry_estimate` plan; enforced by `state-write.sh --route-verdict-creation`'s
own named refusals, not merely documented here) — omission already expresses "start at research"
with no field needed, and "divide this task" is expressible by creating the child tasks directly
at the point of creation. Neither is a legal creation-time value.

## Canonical Creation-Facing Paragraph

The paragraph below is the exact, verbatim text the two task-creation sites that apply rule 1
(`commands/task.md`, `skills/skill-spawn/SKILL.md`) embed at their own derivation step. Copy it
character-for-character from this fenced block; never retype or paraphrase it.

```
Creation-Time Route Estimate: derive an entry-route estimate from the task description alone,
per `context/contracts/research-route-rubric.md`'s Creation-Time Estimate section, choosing
`verdict` from the three-member creation set (`implement_direct`, `light_plan`, `phased_plan`)
in `context/contracts/route-verdict.md`'s creation-time narrowing — or omitting the field
entirely when the description asserts a checkable fact about current code (the default: start
at research). When a value is chosen, record it through `state-write.sh
--route-verdict-creation=<json>` in the SAME call that creates the task entry; `needs_more_research`
and `divide` are refused at that write layer and must never be proposed here.
```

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
