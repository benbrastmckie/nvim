# Research Report: Task #802

**Task**: 802 - Rule on the diverged .opencode/extensions/z3 copy and land the ruling as either its removal or its coverage
**Started**: 2026-12-10T16:45:00Z
**Completed**: 2026-12-10T17:10:00Z
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**: Codebase (git history, source trees, scripts), specs/790_solver_extension_identity_z3_cvc5/records/identity-reference-verdicts.md, specs/archive/706_delete_memory_extension_and_repoint_refs/
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The OpenCode deploy path (`.opencode/extensions/`) is not a live deploy target: `.opencode/README.md` carries an explicit, deliberate **"Status: Frozen"** declaration (landed in task 22, Nov 2026 — current at HEAD) stating the tree is "Not maintained," "Not generated" (the source-store/deploy-boundary rule explicitly does not apply to it), "Drift-expected," and "Nothing is deleted... preserved intact for possible future refactoring." `validate-wiring.sh` independently corroborates this in its own code comments: a repo that never deploys OpenCode is "the frozen-mirror-but-optional case," a "normal, supported configuration."
- `.opencode/extensions/z3`'s 8-of-14-file divergence is not an anomaly — it is the norm for the whole `.opencode/extensions/` tree. Every one of the 14 sibling extension directories under `.opencode/extensions/` shows comparable or larger divergence from its current `agent-system/extensions/` counterpart (core: 224 vs. 831 files; lean: 41 vs. 119 files; full counts in Findings). `.opencode/extensions/memory` is a more extreme sibling case: its upstream extension was deleted outright in task 706 with zero mention of the `.opencode/` copy, leaving it fully orphaned (no current counterpart at all, unlike z3 which at least survives under a new name).
- None of the 8 differing z3 files carry a salvageable improvement. Diffing each against the pre-rename `agent-system/extensions/z3` snapshot (commit `0a9e7a7c3^`) shows the `.opencode` copy is simply an old (file mtimes March-May 2026), OpenCode-dialect port of content the source store has since completely superseded (`task_type` -> `language`, `routing_agents` -> `routing`, `Agent tool` -> `Task tool`, `.claude/agents/...` -> `.opencode/agent/subagents/...` paths, an `opencode_json`/`opencode.json` merge target that doesn't even exist at this repo's root). No unique fix or improvement exists to carry forward.
- No live writer or gate reaches this path: the only script referencing `.opencode/extensions` is already under `scripts/deprecated/`, and no entry in `gate-registry.data`'s `input_corpus` covers `.opencode/`. `validate-wiring.sh` can check `.opencode/` wiring on demand but is itself unreferenced by any gate.
- **Recommended approach**: scoped deletion of `.opencode/extensions/z3` only — see Decisions and Recommendations. This conflicts with the frozen policy's stated "Nothing is deleted" default closely enough that it is recorded as a `user_decision` for the next phase rather than decided unilaterally here.

## Context & Scope

Task 802's description originates almost verbatim from
`specs/790_solver_extension_identity_z3_cvc5/records/identity-reference-verdicts.md`'s
`## .opencode/extensions/z3/ -- excluded, no mirrored change` section (task 790 phase 1, the
z3->solver rename census), which explicitly deferred the `.opencode/` copy as out of scope for
that task. 802 was created to close that deferral: establish whether the OpenCode deploy path is
still live, determine whether any of the 8 differing files holds something worth keeping, and
land a ruling as either deletion or regeneration+gate-coverage. The description also asks
whether sibling diverged `.opencode` copies exist and whether the same ruling should extend to
them.

This research re-derived every claim in the task description against live repository state
(git log, diff, grep) rather than trusting the carried figures, per the Recorded Starting
Position's re-derivation obligation.

## Findings

### Codebase Patterns

**The frozen-tree policy is current, deliberate, and already on record.** `cat .opencode/README.md`
at HEAD shows a `## Status: Frozen` section (added by commit `9f90eb669`, task 22 phase 2, "record
frozen .opencode/ policy," Nov 5 2026 — the most recent commit touching `.opencode/README.md`):

> This `.opencode/` tree is **frozen**: Not maintained... Not generated... unlike `.claude/`, this
> tree is not regenerated from a source store... Drift-expected... Nothing is deleted... The tree
> is preserved intact for possible future refactoring.

Three commits after the freeze declaration still touched `.opencode/` paths, but none of them
contradict it: `d799da824` (task 466 phase 3) pruned 1000 dangling lines from
`.opencode/context/index.json` (index cleanup, not content maintenance of an extension);
`13ee3a8f8`/`93bbcf811` (task 773 phases 1-2, Dec 5 2026, the most recent `.opencode/` commits of
all) touched `.opencode/plugins/wezterm-hooks.js` — this is the OpenCode *editor* (the `opencode`
CLI tool's WezTerm integration plugin), a completely different concept from the
`.opencode/extensions/` **agent-system mirror** this task is about. The editor plugin is
genuinely live and maintained; the agent-system mirror under `.opencode/extensions/` is not.

**`validate-wiring.sh` independently corroborates the frozen status in code, not just prose.**
Lines 301-310 read:

```
# A consumer repo that never deploys OpenCode (the frozen-mirror-but-optional case) is a
# normal, supported configuration -- skip with an informational line...
if [[ -d "$PROJECT_ROOT/.opencode" ]]; then
    validate_core_system "$PROJECT_ROOT/.opencode" ".opencode" "agent/subagents"
    validate_extensions_loaded "$PROJECT_ROOT/.opencode" ".opencode" "agent/subagents"
else
    log_info "[SKIP] .opencode does not exist under $PROJECT_ROOT"
fi
```

This script is standalone (`validate-wiring.sh [--claude|--opencode|--all]`) and is not invoked
by any gate (`grep -rn "validate-wiring" agent-system/extensions/core/scripts/*.sh
gate-registry.data` returns only the script's own self-reference and usage comment) — it can be
run manually but nothing runs it automatically.

**No live writer or gate reaches `.opencode/extensions/`.** `grep -rln "\.opencode" --include=*.sh`
across the repo turns up one hit outside `.opencode/` itself for the literal
`.opencode/extensions` path:
`agent-system/extensions/core/scripts/deprecated/validate-extension-index.sh:154` — already
retired to `scripts/deprecated/`. `grep -n "opencode" .../gate-registry.data` returns nothing:
no gate's `input_corpus` covers `.opencode/` at all. There is also no root `opencode.json` in
this repository (the manifest's own `opencode_json` merge target names a file that was never
created here), reinforcing that the OpenCode agent-system flavor was never actually installed in
this repo even when the `.opencode/extensions/z3` copy was last touched.

**The 8 differing z3 files are old content, not improved content.** Diffing each against the
pre-rename snapshot (`git show 0a9e7a7c3^:agent-system/extensions/z3/<path>`) shows every
difference is explained by the source store's own schema evolution since the `.opencode` copy's
last touch (file mtimes March-May 2026):

| File | Nature of divergence |
|---|---|
| `README.md` | `.opencode` copy is a terse boilerplate stub; current source has a full overview/table/patterns README |
| `manifest.json` | `.opencode` copy uses the retired `"language"` field and `"routing"` key, and an `opencode_json` merge target pointing at a root `opencode.json` that doesn't exist; current source uses `"task_type"`/`"routing_agents"` |
| `index-entries.json` | `.opencode` copy uses an older index-entry schema (`tags`/`summary` fields, no `line_count`); current source uses the schema documented in `context/reference/index-schema.md` |
| `opencode-agents.json` | `.opencode` copy's `{file:}` references point at `.opencode/agent/subagents/z3-*.md` (OpenCode's own convention), not `.claude/agents/...` |
| `agents/z3-*-agent.md` (both) | `.opencode` copy lacks `model: sonnet` frontmatter, the Dispatch File section, the research-route-verdict contract, and other content added to the agent template well after the copy's last touch; says "Task tool" where current source says "Agent tool" |
| `skills/skill-z3-*/SKILL.md` (both) | Same pattern: `.opencode` copy predates `skill-preflight-flow.md` extraction and uses `allowed-tools: Task, ...` vs. current `Agent, ...` |

No file contains a fix, correction, or improvement absent from the current source. Everything in
the `.opencode` copy is strictly older and schema-incompatible with the live system.

**Sibling divergence is pervasive, not z3-specific.** `diff -rq` file counts for every shared-name
directory under `.opencode/extensions/` vs. its `agent-system/extensions/` counterpart:

| Extension | `.opencode` files | `agent-system` files | `diff -rq` lines |
|---|---|---|---|
| core | 224 | 831 | 479 |
| epidemiology | 14 | 26 | 24 |
| filetypes | 29 | 35 | 39 |
| formal | 58 | 60 | 17 |
| founder | 122 | 122 | 48 |
| latex | 20 | 20 | 12 |
| lean | 41 | 119 | 44 |
| nix | 24 | 25 | 17 |
| nvim | 34 | 36 | 17 |
| present | 95 | 96 | 33 |
| python | 15 | 15 | 13 |
| slidev | 19 | 18 | 3 |
| typst | 35 | 42 | 20 |
| web | 34 | 35 | 19 |
| z3 (-> solver) | 14 | 0 (renamed away) | n/a — identity fully retired |

Every single sibling diverges. `.opencode/extensions/memory` is the most severe case of all: its
upstream extension was deleted outright (`d4d288933`, "task 706 phase 7: delete the memory
extension and its inventory row"), and task 706's own artifacts (`specs/archive/
706_delete_memory_extension_and_repoint_refs/`) contain zero mention of `.opencode` — the
`.opencode` copy was never considered, let alone ruled on, when its upstream was removed. It now
has no live counterpart at all, unlike z3 which at least persists under a new name (`solver`).
`.opencode/extensions/` also lacks mirrors for six extensions created after its last sync
(`approvals`, `books`, `cslib`, `email`, `git`, `literature`, `rust`, `sapience`, `typescript`) —
further evidence the whole tree stopped tracking the source store at one point in time and was
never resumed.

### Generated/Derived Companion Surfaces

None identified. `.opencode/extensions/z3` is itself a hand-frozen historical copy, not a
generated/derived companion surface with a live generator — the frozen README explicitly states
it is "Not generated" and the source-store/deploy-boundary rule does not apply to it. There is no
generator whose regeneration this task's anticipated edit (deletion) would make stale.

### External Resources

None consulted — this is a purely internal repository-governance question, answerable entirely
from git history and the source tree.

## Decisions

- **The task's framing ("deletion or regeneration+gate") is in direct tension with the already-
  recorded frozen-tree policy (task 22).** Deletion contradicts the frozen README's "Nothing is
  deleted... preserved intact for possible future refactoring" default. Regeneration contradicts
  its "Not generated... the source-store/deploy-boundary rule does not apply to it" default, and
  would also require a disproportionate, bespoke effort (the current `solver` extension has grown
  far beyond the old `z3` shape — e.g. an entire `scripts/` tree of cloud-offload tooling with no
  OpenCode-dialect equivalent to port) for a single directory while 13 other equally-stale
  siblings remain untouched, undermining any systemic benefit of adding gate coverage for z3
  alone.
- **Decided here**: the divergence is real and confirmed (not merely carried from task 790's
  record — independently re-derived against live HEAD in Findings above), and no content in the
  8 differing files is worth salvaging. This part of the task's forcing function ("whether any of
  the 8 differing files carries a change worth keeping") is settled: no.
- **Deferred to `user_decision`** (see Recommendations): which of the two policy-conflicting
  outcomes to land, since resolving that conflict requires accepting one of two already-recorded,
  deliberate governance decisions (task 22's freeze vs. task 802's own forcing function) over the
  other — not something further codebase exploration can settle.
- **Sibling scope**: recommend ruling on `z3` only and explicitly scoping siblings out of this
  task. The table above shows sibling divergence is pervasive and often larger in absolute file
  count than z3's; auditing and ruling on all 14 siblings (plus the fully-orphaned `memory` case)
  is a substantially larger undertaking than this task's description anticipated and is better
  served by its own follow-up task(s) rather than folded into 802's scope silently.

## Recommendations

1. **Land the ruling as scoped deletion of `.opencode/extensions/z3` only.** Grounds: unlike
   every other sibling (whose extension identity is still live in `agent-system/extensions/`),
   `z3`'s identity has been fully retired from the live source store by the solver rename (task
   790) — nothing in `agent-system/` or any current gate/lint array refers to `z3` as a current
   extension identity any more (confirmed exhaustively by task 790's own 38-file census).
   Deleting a directory whose name corresponds to nothing live, rather than regenerating it under
   a schema the frozen policy says will never again be generated, is the narrowest, lowest-risk
   action — and it is reversible via git history if the "nothing is deleted" default is judged to
   matter more than the dead-identity argument. Do **not** extend this deletion to any sibling in
   this task; record the sibling survey above as the evidence base for a separate follow-up
   decision about the rest of `.opencode/extensions/`.
2. Do not attempt regeneration-plus-gate-coverage for z3. It reverses the frozen policy's "not
   generated" default for one directory only, requires building an OpenCode-dialect translation
   of the much-larger current `solver` extension (including cloud-offload tooling with no
   precedent in the old shape), and buys no systemic drift protection since 13 other siblings
   would remain exactly as uncovered as before.
3. A `user_decision` is recorded on this dispatch's `.return-meta.json` for the planning phase to
   relay: whether to proceed with the scoped deletion (this report's recommendation) or instead
   preserve the directory as-is and record this task as resolved-by-existing-policy (i.e., treat
   task 22's frozen declaration as already covering this instance, with no code change) — the
   latter does not satisfy 802's own stated acceptance criterion ("a ruling recorded with neither
   [deletion nor regeneration] applied is not a complete outcome"), which is exactly why this is
   flagged rather than decided silently.
4. File a separate follow-up task (not this one) to survey and rule on the remaining 13 diverged
   `.opencode/extensions/*` siblings plus the fully-orphaned `.opencode/extensions/memory`, using
   the file-count table in Findings as its starting census.

## Risks & Mitigations

- **Risk**: deleting `.opencode/extensions/z3` is read by a future maintainer as reversing the
  frozen policy's blanket "nothing is deleted" promise. **Mitigation**: the plan/implementation
  phase should record the scoping rationale (dead identity, unlike every live-identity sibling)
  directly in the commit message and, if judged warranted, as a short addendum to
  `.opencode/README.md`'s frozen section noting that a directory whose identity has been fully
  retired from the source store is the one case where deletion is sanctioned despite the general
  default.
- **Risk**: a reader of this task's title ("z3 divergence ruling") assumes the ruling also covers
  the 13 other diverged siblings. **Mitigation**: Recommendation 1 and 4 above state the scope
  boundary explicitly; the implementation/summary artifacts should repeat it.

## Context Extension Recommendations

- **Topic**: OpenCode agent-system mirror vs. OpenCode editor plugin disambiguation.
- **Gap**: `.opencode/` hosts two unrelated things — a frozen agent-system mirror
  (`.opencode/extensions/`, `.opencode/agent/`, etc.) and live OpenCode editor plugins
  (`.opencode/plugins/`). Nothing in `.claude/context/` currently states this split explicitly;
  a researcher unfamiliar with the repo could easily read "`.opencode/` is frozen" too broadly
  (as this task's own description's "no live writer reaches it" claim nearly does) or too
  narrowly.
  - **Recommendation**: add a short note to `context/standards/source-store-deploy-boundary-narrative.md`
    or a dedicated loader-reference page distinguishing the two `.opencode/` subtrees and their
    independent maintenance status.

## Appendix

- Search queries/commands used: `git log --oneline -- .opencode/...`, `diff -rq agent-system/extensions/<X> .opencode/extensions/<X>` for all 14 shared-name extensions, `git show <rev>:<path>` against the pre-rename z3 snapshot for all 8 differing files, `grep -rln "\.opencode"` for live-writer/gate census, `grep -n "opencode" gate-registry.data`.
- Key references: `.opencode/README.md` (frozen policy), `specs/790_solver_extension_identity_z3_cvc5/records/identity-reference-verdicts.md` (originating census), `agent-system/extensions/core/scripts/validate-wiring.sh` (code-level corroboration), `specs/archive/706_delete_memory_extension_and_repoint_refs/` (orphaned-memory precedent).
