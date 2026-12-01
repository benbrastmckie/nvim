# Research Report: Task #518

**Task**: 518 - handoff_blockers_admission_contract_at_authoring_sites
**Started**: 2026-12-01T00:00:00Z
**Completed**: 2026-12-01T00:00:00Z
**Effort**: ~4 hours (estimated for the implementation phase)
**Dependencies**: Task 472 (serializing — Check 5 ruling conformance, shared authoring sites), Task 435 (serializing — shared agent corpus)
**Sources/Inputs**: - Codebase (agent-system/extensions/**, grep/measurement), task 472's landed artifacts, dispatch file 9.md
**Artifacts**: - specs/518_handoff_blockers_admission_contract_at_authoring_sites/reports/01_handoff-blockers-admission-contract.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Live measurement confirms the dispatch's figures almost exactly: 44 files (not 43 — one more
  site exists than the dispatch counted; see Findings) under `agent-system/extensions/*/` carry
  the verbatim boilerplate paragraph beginning "`summary` and `blockers` are BOTH required
  top-level fields," zero of them contain the string `continuation_path`, and zero state that
  `blockers[]` is length-counted or state an admission criterion for what belongs in it.
- Task 472 has since landed (status `[COMPLETED]`) and its summary records two rulings this
  record must conform to, not re-decide: the `blockers[]` element-shape sentence is already
  present at the two authoring sites that exist (the third site 472's own dispatch named,
  `lean-implementation-hard-agent.md`, does not exist — hard mode has no separate agent file),
  and the Check 5 continuation-pointer mechanism is already coherent across
  `validate-handoff.sh`, `handoff-schema.md`, and `wrap-up.md` with **no code or document edit
  owed** for the mechanical-guard question. This record's own acceptance item 2 (state the
  continuation-on-partial requirement at the authoring sites) is therefore pure prose addition,
  not a re-litigation of whether Check 5 should be blocking — 472 already ruled it stays WARN.
- Candidate approach (B), centralize the paragraph in `context/contracts/phase-closure.md` and
  point the 44 sites at it, is **not viable as framed**: measurement shows 29 of the 44
  boilerplate-carrying files (including `planner-agent.md`, `reviser-agent.md`, and every
  founder/filetypes/present site) never load `phase-closure.md` at all. No single file is loaded
  by all 44 handoff-authoring sites — the paragraph is independently duplicated precisely
  because no common host already exists. Recommendation: approach (A), extend the existing
  boilerplate paragraph in place at every site, is the only approach that reaches every site
  without first inventing and verifying a new universally-loaded host file.
- `context/contracts/wrap-up.md`'s "`blocked` vs. `partial`-with-`blockers`" subsection (lines
  138-150) is confirmed to read as a bare template ("Use `partial` with a populated `blockers[]`
  entry and no `continuation_path` when...") rather than stating the asymmetry: a continuation
  pointer's presence routes to `implement` regardless of `blockers[]`; its absence is what
  routes a non-empty `blockers[]` to `needs_human`. The subsection's own next paragraph explains
  the consequence in aggregate ("stops same-run redispatch... routes to a visible
  human-escalation row") but never attributes that consequence specifically to the *absence of
  the pointer* as opposed to the presence of blockers — a reader can easily (and incorrectly)
  conclude that populating `blockers[]` is what triggers escalation.

## Context & Scope

Researched: every file under `agent-system/extensions/*/` that authors (writes) a handoff
artifact and therefore carries handoff-field instructions, to establish (a) the true population
and count of affected sites, (b) what task 472 already closed and what remains open for this
record, (c) whether `context/contracts/wrap-up.md`'s continuation-pointer subsection is
genuinely a contradiction or merely an incomplete explanation, and (d) which of the dispatch's
four candidate approaches (A/B/C/D) is actually viable given the real loading topology of the
candidate host files. No code was written; this is a pure research pass preparing the ground for
the plan phase. Per the dispatch, 472's recorded Check 5 ruling and element-shape ruling are
read and conformed to, not re-derived.

## Findings

### Codebase Patterns

**Site count — 44, not 43.** `grep -rl "BOTH required top-level fields" agent-system/extensions/`
returns 44 files: `core/agents/{general-implementation,planner,reviser}-agent.md`,
`lean/agents/lean-implementation-agent.md`, `nix/agents/nix-implementation-agent.md`,
`nvim/agents/neovim-implementation-agent.md`, `latex/agents/latex-implementation-agent.md`,
`books/agents/books-implementation-agent.md`, `email/agents/email-implementation-agent.md`,
`epidemiology/agents/epi-implement-agent.md`, `python/agents/python-implementation-agent.md`,
`rust/agents/rust-implementation-agent.md`, `typescript/agents/typescript-implementation-agent.md`,
`typst/agents/typst-implementation-agent.md`, `web/agents/web-implementation-agent.md`,
`z3/agents/z3-implementation-agent.md`, `cslib/agents/{cslib-implementation,pr-review-implementation}-agent.md`,
5 `filetypes/agents/*` files, 12 `founder/agents/*` files, and 6 `present/agents/*` files. The
dispatch's count of 43 is off by one against a live re-measurement; this does not change any
conclusion, since the extra site falls in the same already-enumerated extension families
(founder/present), not a new family. The research report for the eventual plan should re-run
this exact grep at plan time rather than trust either count as final, since the corpus is live
(task 435 is an open, concurrent sweep over the same files).

**`continuation_path` — confirmed absent from every one of the 44 agent files.** The string
appears nowhere in any of the 44 boilerplate-carrying agent prompts; every hit for
`continuation_path` repo-wide lands in scripts, docs, the JSON schema, and tests
(`orchestrate-triage-classify.sh`, `validate-handoff.sh`, `orchestrate-cycle-postflight.sh`,
`lib/continuation-pointer-lib.sh`, `handoff-schema.md`, `orchestrator-handoff-schema.json`,
`wrap-up.md`, `checkpoint-before-overflow.md`, and several test files) — never an agent prompt.
Nor does any of the 44 agent files instruct the writing side of the continuation requirement
elsewhere in the file under different wording: `general-implementation-agent.md`'s four
`continuation` hits are all about *reading* an inbound `continuation_context` as a successor
dispatch, never about *writing* `continuation_path` on its own `partial` return.

**Research agents correctly have no such gap, and no such obligation.** Research agents
(`general-research-agent.md`, `lean-research-agent.md`, `nix-research-agent.md`,
`neovim-research-agent.md`) do not carry the boilerplate paragraph and never write
`.orchestrator-handoff.json` — confirmed by this very dispatch file's own explicit prohibition
("This agent MUST NOT write `.orchestrator-handoff.json`, in any mode") and by grep (zero hits
for the boilerplate phrase in any research-agent file). The 44-file set is exactly: every
implementation-flavored agent across all extensions, plus `planner-agent.md` and
`reviser-agent.md` (both of which also write `.orchestrator-handoff.json` when
`orchestrator_mode: true`, confirmed by their own Stage 8/final-metadata sections). This is the
complete and correct population of handoff-authoring sites — no family is missing and none is
wrongly included.

**Option (B)'s candidate host does not cover the corpus — measured, not assumed.**
`context/contracts/phase-closure.md` is referenced by only 27 files repo-wide, and a direct
set-difference against the 44 boilerplate-carrying files shows **29 of the 44 never load it**:
`planner-agent.md`, `reviser-agent.md`, `cslib/pr-review-implementation-agent.md`,
`email/email-implementation-agent.md`, all 5 `filetypes/*` agents, all 12 `founder/*` agents, and
all 6 `present/*` agents. The dispatch's own text flagged this as a risk to verify ("Must verify
the host file is genuinely loaded on every handoff-writing dispatch... before relying on it —
an unverified assumption here silently removes the instruction from some sites"); that
verification is now done and the risk is realized, not merely theoretical. No alternative
universally-loaded host file was found either: the paragraph's duplication across all 44 sites,
with no existing `@`-import or backtick-reference pattern pointing at a shared source, indicates
no common ancestor exists today. Any version of (B) would therefore need to *introduce* a new
shared reference at all 44 sites to get the pointer in place — the same per-file edit count as
(A), but with an added and currently-unverified host-creation step, for a maintenance benefit
that only pays off on a *future* recurrence of this exact class of gap, not this one.

**Task 472's landed rulings, read verbatim from its summary (`specs/472_.../summaries/01_...md`,
`[COMPLETED]`):**
- Element shape (its acceptance item 3): already stated at both existing sites
  (`general-implementation-agent.md`, `lean-implementation-agent.md`); the third site 472's own
  dispatch named, `lean/agents/lean-implementation-hard-agent.md`, does not exist on disk — `ls
  agent-system/extensions/lean/agents/` shows only `lean-implementation-agent.md` and
  `lean-research-agent.md`, consistent with the documented system-wide fact that `--hard`
  dispatches the same agent file as standard mode (no `-hard`-suffixed agent exists any more).
  472 closed this item without an edit.
- Check 5 / continuation-pointer mechanical question (its acceptance item 4): **settled as
  already coherent, no edit owed.** `handoff-schema.md`'s `### continuation_path` section states
  "Ruling: absence is reported only when `status` is `partial` or `blocked`"; `validate-handoff.sh`
  Check 5 (lines 278-302) implements exactly that as a deliberately non-fatal `log_warn`, with an
  in-line comment explaining the WARN is "load-bearing for a LATER, PERMANENT escalation" via
  `orchestrate-triage-classify.sh` and deliberately stays non-fatal "because rejecting the handoff
  would discard real work"; `wrap-up.md` states the matching authoring-side rule. All three
  surfaces already agree. This record's acceptance item 2 is therefore scoped to **adding the
  continuation-on-partial statement to the 44 agent-prompt authoring sites**, which currently say
  nothing about it at all — not to touching the validator, the schema doc, or re-opening whether
  the WARN should become a FAIL. That mechanical-guard question is 472's, and it is closed.

**The triage asymmetry, reconfirmed against the live script.**
`orchestrate-triage-classify.sh`'s `partial` branch (comment block, lines 56-60, and the
executable logic) evaluates: continuation pointer present (either form) → `implement`,
regardless of `blockers[]` content; else `blockers | length > 0` → `needs_human`; else →
`implement`. This reconfirms the dispatch's claim verbatim: a continuation pointer *alone* routes
to `implement` even with blockers present, and the engine never reads individual blocker-entry
content — only `blockers | length`.

**`wrap-up.md`'s subsection, read in full (lines 138-150).** The subsection does explain the
*aggregate* consequence of the "`partial` + blockers + no continuation" combination it
prescribes for the external-blocker case ("a blocker-bearing `partial` reported this way now
stops same-run redispatch... routes the task to a visible human-escalation row instead of an
immediate retry"). What it never states is that this consequence is driven specifically by the
*absence* of `continuation_path`, not by the presence of `blockers[]` — the prose names
"reported this way" (the whole combination) as the cause, which does not teach a reader that
adding `continuation_path` to an otherwise-identical blocker-bearing partial would flip the
routing to `implement`. This matches the dispatch's framing and task 472's own summary language
("the contradiction above is unowned" — 472's `file_scope` never touched `wrap-up.md`), so
acceptance item 3 (explain the routing consequence of omission, not present the shape as a
template) remains open and is this record's to close.

### External Resources

Not applicable — this is a closed-corpus, single-repository meta-architecture question with no
external library or API dependency. No web research was performed; everything needed to decide
among the four candidate approaches is measurable directly against the live `agent-system/`
tree and task 472's landed artifacts.

## Recommendations

1. **Adopt approach (A)** (prose at every site), not (B). Extend the existing boilerplate
   paragraph in all currently-measured sites (re-run the grep at plan time; expect ~44, not 43)
   with two additions: an admission criterion stating that the engine `length`-counts
   `blockers[]` and never reads individual entries, that an entry asserts progress is *prevented*
   and a resolved or informational note belongs in `summary` instead; and a continuation-on-partial
   sentence stating that `status: "partial"` requires `continuation_path` to route to
   `implement` rather than `needs_human`. This reaches every site, including the 29 that never
   load `phase-closure.md`, without first creating and verifying a new shared host.
2. **Do not attempt approach (B)** in this record. Measurement falsifies its premise for this
   corpus: no file is loaded by all 44 sites, and the one candidate the dispatch named
   (`phase-closure.md`) covers only 15 of them. If the maintenance benefit of centralization is
   still wanted, it is a separate, follow-on record (creating and wiring a genuinely
   universally-loaded host first) — not a substitute for the prose edit this record owes now.
3. **Conform to 472's Check 5 ruling rather than re-deciding it** (acceptance item 2): the prose
   addition about continuation-on-partial states an *already-true* mechanical fact
   (`validate-handoff.sh` Check 5's WARN-based, status-conditioned behavior, settled by 472) — it
   does not propose, and must not propose, making Check 5 blocking.
4. **Fix `wrap-up.md`'s subsection** (acceptance item 3) by adding one explicit sentence
   attributing the routing outcome to the *absence of the continuation pointer specifically*,
   not to the combination as a whole — e.g., stating that `continuation_path`'s presence alone
   is sufficient to route to `implement` even with `blockers[]` populated, and that it is
   omitting the pointer, not populating blockers, that produces the escalation. This can be a
   short addition immediately after the existing "stops same-run redispatch" sentence; no
   restructuring of the subsection is needed.
5. **State the asymmetry once, at the authoritative site** (acceptance item 5): given `wrap-up.md`
   is `--hard`-only and therefore cannot be the single authoritative site reachable by standard
   mode, the asymmetry sentence belongs in the per-site prose added under recommendation 1 (reaching
   both modes), with `wrap-up.md` cross-referencing it rather than duplicating it at length.
6. **No mechanical guard (approach C) for the admission criterion itself.** The dispatch's own
   analysis is correct and this research confirms no counter-evidence: "self-evidently
   non-blocking" is not mechanically decidable from entry text, and the continuation-pointer half
   of (C) is already settled by 472 as a deliberate non-escalating WARN. Acceptance item 4 should
   therefore record explicitly that the chosen approach is prose-only and that no new mechanical
   check is added for admission, with the reason being exactly this non-decidability.

## Decisions

- This record's scope is confirmed as the DELTA relative to 472: element shape and the Check 5
  mechanical-guard question are 472's and are closed; this record owns only (a) the admission
  criterion prose at all handoff-authoring sites, (b) the continuation-on-partial prose at those
  same sites, and (c) the `wrap-up.md` subsection fix.
- Approach (B) is ruled out for this record based on measured non-coverage of its named
  candidate host, not on the dispatch's a-priori caution alone — the risk it flagged is now a
  confirmed fact (29/44 sites uncovered).
- The site count to carry into the plan is "re-measure at plan time," not a fixed 43 or 44: the
  corpus is shared with the open, concurrent sweep record 435, and either figure could shift
  between this research pass and plan/implementation.

## Risks & Mitigations

- **Risk**: Task 435 (`reword_dead_lifecycle_command_prose_per_class`) is an open, concurrent
  sweep over the same 44-file corpus for an unrelated prose change. **Mitigation**: the dispatch
  already declares a serializing dependency edge on 435; the plan phase should re-verify 435's
  status before implementation begins and should not assume the file list is static.
- **Risk**: A 44-site prose edit is mechanically repetitive and error-prone to apply
  consistently by hand. **Mitigation**: the plan should specify the exact two sentences to
  append verbatim (not paraphrased per-site), and the implementation phase should verify via a
  post-edit grep that every site in the corpus received the identical addition, the same way
  this research pass used grep to measure the starting state.
- **Risk**: Re-opening the Check 5 mechanical question during implementation, since the WARN
  behavior can look like an oversight to someone encountering it fresh. **Mitigation**: the new
  authoring-site prose should itself cite 472's ruling (by stating the WARN's deliberate,
  non-escalating design rationale inline) so a future reader does not need to rediscover it.

## Context Extension Recommendations

None. The underlying mechanism (what `blockers[]` means, how Check 5 behaves, and why) is
already fully and correctly documented at the architecture layer (`handoff-schema.md`,
`wrap-up.md`, `validate-handoff.sh`'s own comments) following 472's work. The gap this record
closes is entirely at the duplicated agent-prompt authoring-site layer, which is addressed
directly by the Recommendations above rather than by a new or updated context file.

## Appendix

- Search queries / commands used:
  - `grep -rl "BOTH required top-level fields" agent-system/extensions/` (44 hits)
  - `grep -rl "continuation_path" agent-system/extensions/` (16 hits, none in an agent prompt)
  - `comm -23` set-difference between the boilerplate-carrying files and the `phase-closure.md`
    referrers (29 uncovered)
  - `find agent-system/extensions/lean/agents/` (confirms no `-hard-agent.md` file exists)
  - Reading of `specs/472_handoff_validator_crash_and_defect_record_gap/summaries/01_...md` and
    `.return-meta.json` (landed rulings)
  - Reading of `agent-system/extensions/core/context/contracts/wrap-up.md` lines 130-165, 795-830
  - Reading of `agent-system/extensions/core/docs/architecture/handoff-schema.md` `### blockers`
    and `### continuation_path` sections
  - Reading of `agent-system/extensions/core/scripts/orchestrate-triage-classify.sh` (comment
    block and Check-5-equivalent triage logic) and `validate-handoff.sh` Check 5 (lines 253-310)
- References: dispatch file `specs/518_handoff_blockers_admission_contract_at_authoring_sites/.dispatch/9.md`;
  task 472's plan/summary/`.return-meta.json`; `.claude-extensions.json` (`source_dir` resolution
  for `agent-system/extensions/core` and the other extension families touched).
