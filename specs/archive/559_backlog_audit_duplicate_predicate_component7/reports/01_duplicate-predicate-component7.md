# Research Report: Duplicate Predicate Calibration and Component 7 Under an Autonomous Dispatch

**Task**: 559 - Stop one low-specificity shared path from producing duplicate-of-open, and settle Component 7 under /orchestrate
**Started**: 2026-12-17T15:40:00Z
**Completed**: 2026-12-17T16:05:00Z
**Effort**: ~3h remaining (down from the filed scope; see Executive Summary)
**Dependencies**: The record owning the `--audit-verdict` argv overflow (`state_write_audit_verdict_argv_overflow`). Measured below as **already landed** (959ad3db1, 2026-12-15).
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/` source store (re-derived via `jq -r '.extensions.core.source_dir' .claude-extensions.json`)
- Committed evidence: `task-proposals-audit.ndjson`, `task-proposals.json` (this task directory)
- Issue log: `iss_1793896439283_Vm6ITF`, `iss_1793894998996_z69HrN` (read in full from `/home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl`)
- Live re-measurement against two corpora (1,925 record-comparisons) and three hermetic probes
- `git log -S` provenance on every scorer and standard change named below
**Artifacts**:
- `specs/559_backlog_audit_duplicate_predicate_component7/reports/01_duplicate-predicate-component7.md`
**Standards**: report-format.md, subagent-return.md, backlog-reconciliation.md, multi-task-creation-standard.md

## Executive Summary

- **Item 1's measured basis is machine-checked as superseded.** The committed audit evidence is
  dated 2026-11-05 and predates the IDF-weighted Jaccard scorer that landed 2026-11-29
  (`345ee91db`). Recomputing the four recorded zero-overlap pairs under the **superseded**
  min-normalized metric against today's corpus reproduces the recorded scores to four decimal
  places; the **current** metric scores the identical text pairs 16-30x lower. The headline
  `oriented_forest_saturation`-vs-869 case, re-run live with the catch-all README restored,
  now returns `overlaps-open` at `semantic_score: 0.0711` instead of `duplicate-of-open` at 0.43.
  **Candidate shape (a)'s intended demotion already happens, with no predicate change.**
- **The regression cases Item 1 asks for already exist and pass.** Fixtures F and G in
  `test-audit-task-proposals.sh` assert exactly the specified shape — `mechanical_class: "none"`
  with a disjoint `file_scope`, semantic score required to be below 0.4 so no
  `duplicate-of-open` is emitted. Suite green at 30/30.
- **All three candidate shapes are already implemented, at the prompt layer.** The Corroboration
  Bar (`backlog-prompt-filter.sh`, landed 2026-12-15) implements (a) as its Uncorroborated class,
  (b) as `CATCHALL_PATH_FREQ_THRESHOLD` + `DILUTION_MIN_RATIO`, and (c) as
  `PROMPT_SEMANTIC_THRESHOLD = 0.6` for the uncorroborated case only. The record was filed
  before any of this existed.
- **Item 2's "open question" was answered twelve days before it was written.** The
  `Requesting a Proposal Packet, Not Filing, From an Autonomous Dispatch` section (2026-11-17,
  `a43b8f74e`) categorically **forbids** the exact resolution the record proposes the standard
  adopt. The `Open question, not settled here` paragraph landed **later** (2026-11-29,
  `ace41b52c`) and defers to this record anyway, creating a two-document deferral loop.
- **Recommended approach: a narrow documentation-reconciliation task, not a predicate change.**
  Close the deferral loop, fix two stale/unwired cross-references, and add the one genuinely
  uncovered fixture. Do **not** modify `audit-task-proposals.sh`'s verdict branches.

## Context & Scope

Two items were filed as one record because both touch the same Component 4b/Component 7
confirmation surface and the same source files. The dispatch explicitly instructs:
"re-derive it, do not trust this summary." That instruction is what produced this report's
central finding — the summary was accurate when written and is no longer accurate now.

Edit targets re-derived (not trusted from the note): `.extensions.core.source_dir` yields
`/home/benjamin/.config/nvim/agent-system/extensions/core`; all four named paths exist.

**What this report does not cover**: the live corpus measurements below are a sweep of the two
committed proposals against two corpora, not an exhaustive pairwise sweep of all corpus pairs.
See Risks for what that bounds.

## Findings

### Codebase Patterns

**The verdict branch under scrutiny** (`audit-task-proposals.sh:461-469`) emits
`duplicate-of-open` whenever `semantic_score >= SEMANTIC_THRESHOLD` (0.4), for any
`mechanical_class` — including `none` and `scope-blind` — after the exact/subset/superset
branches have been tried. This is the branch Item 1 names, and it is unchanged. Its own inline
comment states the intent: "a weak partial file overlap must never suppress a strong semantic
duplicate signal."

**What changed underneath it.** `git log -S 'union_wt'` isolates a single commit:

| Commit | Date | Change |
|---|---|---|
| `f93422562` | 2026-11-03 | `audit-task-proposals.sh` created |
| `62ef45f75` | 2026-11-03 | wired into every creation surface |
| *(evidence recorded)* | *2026-11-05* | *the audit this record cites* |
| `345ee91db` | **2026-11-29** | **Pass-2 scorer replaced with IDF-weighted Jaccard** |
| `eec1947b3` | 2026-11-29 | rationale surfaces updated |
| `959ad3db1` | 2026-12-15 | argv ceiling removed (this record's declared dependency) |

The committed evidence therefore measures the **prior** metric, `inter / min(len_a, len_b)`,
which the script's own header now describes as the defect that commit fixed: "a verbose
unrelated record could inflate a short proposal's score arbitrarily close to 1.0 regardless of
subject-matter overlap."

**Machine-checked reproduction.** Scoring the four recorded pairs under both metrics against the
same corpus (1,023 documents, BimodalLogic live + archive), using the script's own `tokenize`,
`document_frequency` and `idf` definitions:

| Record | Proposal tokens | Record tokens | Recorded (2026-11-05) | OLD metric, today | CURRENT metric |
|---|---|---|---|---|---|
| 827 `plan_self_consistency_and_artifact_existence` | 44 | 601 | 0.4772 | **0.4772** | **0.0300** |
| 785 `lean_plan_gate_collision_authoring_guidance` | 44 | 1002 | 0.4545 | 0.4772 | **0.0158** |
| 822 `bounded_waiter_detach_form_pid_fidelity` | 44 | 865 | 0.4090 | **0.4090** | **0.0152** |
| 834 `orchestrate_aux_carrier_and_implement_readmission` | 44 | 735 | 0.4545 | 0.4772 | **0.0224** |

Two of four reproduce the recorded score exactly; the other two differ by 0.0227, consistent with
record-text edits since 2026-11-05. The mechanism is visible in the token counts: the `min`
denominator was always the proposal's 44 tokens, so the old metric measured "what fraction of
the proposal's 44 tokens appear anywhere in a 600-1000-token record" — and roughly 20 of 44
always hit on house vocabulary alone.

**The headline case, re-run live.** Archived record 870 (`oriented_forest_saturation`) supplied
the original title and description; `file_scope` was set to the pre-narrowing pair
`["FormalSystem/Semantics/README.md", "FormalSystem/Semantics/TaskFrame.lean"]` from the issue
log's own `what_happened`. Run against the live source corpus with the current implementation,
self-excluded by `--project-number 870`:

```
verdict=overlaps-open  mc=overlap  sem=0.0711  shared=["FormalSystem/Semantics/README.md"]
```

Recorded: `duplicate-of-open`, `mechanical_class: overlap`, `semantic_score: 0.43`,
`shared_paths: ["FormalSystem/Semantics/README.md"]`. The same single catch-all README still
produces the same `overlap` mechanical class — Pass 1 is unchanged — but the semantic score fell
6x and no longer clears 0.4, so the branch falls through to `overlaps-open`. Isolating metric
from corpus drift on this same pair: OLD 0.3764, plain Jaccard 0.0874, current IDF Jaccard
0.0711. The old metric still lands near the recorded 0.43; union-normalization alone accounts for
most of the correction (85 proposal tokens vs 313 record tokens).

**Threshold-band calibration.** Scoring each committed proposal against every record of its
corpus under the current metric:

| Corpus | Records | Max score | >= 0.1 | >= 0.2 | In [0.4, 0.6) | >= 0.6 |
|---|---|---|---|---|---|---|
| this repository (live + archive) | 902 | 0.0750 | 0 | 0 | **0** | 0 |
| BimodalLogic (live + archive) | 1023 | 0.0883 | 0 | 0 | **0** | 0 |

Across 1,925 record-comparisons, no real record reaches even 0.1. A hermetic probe with
byte-identical title and description and a disjoint `file_scope` scores 1.0 and correctly yields
`duplicate-of-open` at `mechanical_class: none`. So the branch still *can* emit an uncorroborated
`duplicate-of-open` — but on current evidence the 0.4 threshold is reached only by
near-identical text, which is the true-positive case Pass 2 exists to catch.

**The Corroboration Bar already implements all three candidate shapes.**
`scripts/backlog-prompt-filter.sh` (15,043 bytes, with its own 24,403-byte suite) classifies
every verdict into Corroborated / Weakly corroborated / Uncorroborated:

| Candidate shape in the record | Already implemented as |
|---|---|
| (a) require non-`none`, non-`scope-blind` mechanical corroboration | the Uncorroborated class (`backlog-prompt-filter.sh:219-224`) — counted, never expanded |
| (b) weight a shared path by specificity; a lone catch-all insufficient | `CATCHALL_PATH_FREQ_THRESHOLD = 0.10` + `DILUTION_MIN_RATIO = 0.13`, via `specific_pairs()` |
| (c) raise the threshold for the uncorroborated case only | `PROMPT_SEMANTIC_THRESHOLD = 0.6`, applied to `none`/`scope-blind` only |

The one thing the Bar deliberately does **not** change is the verdict **label** — by design
("THIS SCRIPT NEVER MODIFIES WHAT THE MATCHER DETECTS"), and because
`backlog-reconciliation.md`'s Non-Silence separation requires every verdict to appear in the
rendered summary. The record's own framing ("the problem is the LABEL, not the recall") is
therefore the one part of Item 1 the Bar does not address — but with the measured instances gone,
there is no longer a demonstrated case where that label is wrong.

**Existing regression coverage.** Fixtures F and G already assert the specified shape, and the
full suite is green:

| Fixture | Shape | Asserted | Measured |
|---|---|---|---|
| F | long verbose record, structural vocabulary only, disjoint scope | `mechanical_class: none`, score < 0.4, no `duplicate-of-open` | 0.0377 |
| G | comparable-length records sharing only house boilerplate | `mechanical_class: none`, score < 0.4, no `duplicate-of-open` | 0.2394 |
| A (310-analog) | one shared path, high semantic | `duplicate-of-open` IS emitted | pass |

`REPO_ROOT=$(pwd) bash .../tests/test-audit-task-proposals.sh` → **30 passed, 0 failed**.

**Uncovered by any fixture**: the `oriented_forest_saturation` shape itself — `mechanical_class:
overlap` from exactly one low-specificity shared path at a sub-threshold semantic score, which
must yield `overlaps-open` and not `duplicate-of-open`. Fixture A asserts the inverse (one shared
path, high score → `duplicate-of-open` is correct). This is the single genuine test gap.

### Item 2 — Component 7 under an autonomous dispatch

**The question is already answered, in the negative, by a section that landed first.**
`multi-task-creation-standard.md:566` carries `### Requesting a Proposal Packet, Not Filing, From
an Autonomous Dispatch`, which states a **Forbidden shape**: "a task description or plan-phase
instruction that directs an autonomous dispatch to itself file, create, or confirm creation of a
follow-up task or an agent-system change request." The observed wording that triggered the
original ambiguity — "file the implementation as its own task" — is precisely that shape. The
section's reasoning is categorical: "No dispatched subagent can satisfy such an instruction."

So the candidate resolution the record asks the standard to "either adopt or explicitly reject"
— treating a task description's own pre-authorization as standing in for the Component 7 prompt —
is **already explicitly rejected**. The **Required shape** replaces it: one `issue-record.sh`
entry per candidate carrying `suggested_channel: follow_up_task` or `agent_system`, plus the same
candidates rendered as a human-readable list in the dispatch's own report, plan, or summary;
confirmed creation is left to a separate foreground surface.

**Provenance ordering, which is the surprising part:**

| Section | Commit | Date |
|---|---|---|
| `Requesting a Proposal Packet, Not Filing...` (answers it) | `a43b8f74e` | **2026-11-17** |
| `**Open question, not settled here**` (defers to this record) | `ace41b52c` | **2026-11-29** |

The deferral paragraph was written twelve days *after* the answer, by a later reconciliation
pass, and `backlog-reconciliation.md:289-293` ("Foreground-only today ... deferred to the
Component 7 pre-authorization question") defers to that paragraph in turn. Two documents point at
this record for a question a third section settles.

**What genuinely remains open**, read precisely: the deferral paragraph's actual subject is the
**Fold option** ("the Fold option above requires a foreground operator to select it... What this
standard does NOT settle is what Component 7 means inside a dispatch with no foreground operator
present at all"). Whether a fold may be applied from a non-foreground dispatch follows *a
fortiori* from the Proposal Packet convention plus `Fold Into Existing`'s own "Never automatic"
and "Foreground-only today" constraints — the answer is no — but no document states that
entailment, so both still read as deferred.

**The record's third sub-question is the one nothing answers**: "what artifact the confirmation
table must be written into when it is not prompted." Under the Proposal Packet convention the
answer is that there **is** no non-prompted confirmation table: the Component 7 table is never
rendered as a confirmation surrogate, and the evidence goes to the issue log plus the dispatch's
own report/plan/summary. That needs saying plainly, because the hand-resolution did the opposite
(rendered the table into the summary as a durable record).

**The relocation the clause must stay consistent with is real, but mis-cited.** The dispatch's
claim that `meta-builder-agent` cannot call `AskUserQuestion` is confirmed by
`agent-frontmatter-standard.md`'s "Tool Withholding from Dispatched Subagents (Measured)"
section: withheld across five live dispatches and four configurations, including an explicit
allowlist naming the tool and `Tools: *` registration. However, Component 7's pointer to that
relocation is stale — it names "`skill-meta` Stage 2.5 (Pre-Confirmation) + `meta-builder-agent`
Stage 3D (Confirmed Task Creation)", and neither stage exists. `skill-meta/SKILL.md`'s headings
run 1-6 with the relocated confirmation at **Stage 2, "Run the Interview (Pre-Delegation —
`AskUserQuestion` Runs Here)"**; `meta-builder-agent.md` has no "Stage 3D" or "Confirmed Task
Creation" heading at all.

**The Corroboration Bar is unwired at two of its seven declared consumer sites.**
`backlog-reconciliation.md`'s Consumers section asserts that each wiring site "passes the
resulting verdict document through `scripts/backlog-prompt-filter.sh`". Measured per file across
the full named list:

| Site | `audit-task-proposals` refs | `backlog-prompt-filter` refs |
|---|---|---|
| `commands/task.md` | 1 | 3 |
| `commands/review.md` | 1 | 2 |
| `skills/skill-fix-it/SKILL.md` | 1 | 2 |
| `skills/skill-spawn/SKILL.md` | 1 | 1 |
| `context/workflows/meta-interview.md` | 2 | 2 |
| `agents/meta-builder-agent.md` | 1 | **0** |
| `skills/skill-meta/SKILL.md` | 1 | **0** |

Five of seven wired; two not. This is the live residual of Item 1's actual complaint: with the
Bar unwired at the `/meta` surface, raw matcher output reaches that confirmation table expanded
one row per verdict, which is exactly the caller-attention cost the record was filed about —
and the `/meta` path is the one Item 2's clause is required to stay consistent with.

### External Resources

None consulted. Every question was answerable from the source store, the committed evidence, the
issue log, and direct re-measurement; no web research was warranted and none was performed.

### Generated/Derived Companion Surfaces

`.claude-extensions.json` declares no `coupled_generated_surfaces` array (fail-open no-op), so
the baseline consult was a no-op and the surfaces below were found by reading the generators.

- **`agent-system/extensions/core/index-entries.json`**, entry
  `patterns/backlog-reconciliation.md`, field **`line_count`** (currently `355`, matching the
  file exactly). Editing `backlog-reconciliation.md` makes this stale. Owning generator:
  `scripts/generate-context-line-counts.sh`, narrowed write form
  `--write --only context/patterns/backlog-reconciliation.md`. Verified green now: core reports
  `192 entries, 192 exact, 0 mismatch`.
  - **Hand-authored sub-region that survives regeneration**: every other field of that same
    entry — `summary`, `keywords`, `topics`, `load_when`, `on_demand` — is hand-authored. The
    generator rewrites `line_count` only; do not regenerate the entry wholesale.
- **The other three edit targets have no coupled generated surface.**
  `docs/reference/standards/multi-task-creation-standard.md` is not indexed (the core extension
  indexes zero `docs/` entries), and neither script appears in `index-entries.json`.

## Recommendations

1. **Do not modify `audit-task-proposals.sh`.** Its verdict branches are correct and its measured
   defect was repaired by the IDF-weighted Jaccard scorer. All three candidate shapes the record
   proposed already exist at the prompt layer. A predicate change now would re-litigate a
   measured, documented tuning decision with no live failure to justify it, and would risk the
   false-negative cost the False-Negative Posture explicitly warns against.

2. **Record the supersession in `backlog-reconciliation.md`**, so the next reader encountering
   this record's framing does not re-derive it. One short passage, sited in the Pass 1 Disclosed
   Residual section (which already discusses the catch-all-path case) stating the measured
   outcome: a lone low-specificity shared path at a sub-threshold semantic score yields
   `overlaps-open`, not `duplicate-of-open`, and the Corroboration Bar demotes the uncorroborated
   case to a count. Cite durable anchors (the fixture names, the section names), never a task
   number — `rules/no-task-references-in-deliverables.md`.

3. **Add the one uncovered fixture** to `test-audit-task-proposals.sh`: a proposal sharing
   exactly one low-specificity path with an open record at a sub-threshold semantic score must
   yield `overlaps-open` with `mechanical_class: overlap`, never `duplicate-of-open`. The
   `oriented_forest_saturation`-vs-869 pair is the natural fixture shape, made hermetic. Fixture
   A already asserts the inverse, so the pair together pins both sides of the branch.
   - **Name the fixture's state file something other than `*state.json`**: see Risks.

4. **Close Item 2 by retiring the deferral, not by adding a new clause.** In Component 7, replace
   the `**Open question, not settled here**` paragraph with a pointer to the
   `Requesting a Proposal Packet` section that answers it, and state the three things that
   section leaves implicit: (i) a task description's own pre-authorization is **never**
   sufficient — the `/orchestrate` context alone is likewise insufficient, since the constraint
   is tool-level and categorical, not contextual; (ii) the Component 7 confirmation table is
   never rendered as a confirmation surrogate, and candidate evidence goes to the issue log plus
   the dispatch's own report/plan/summary; (iii) a fold is foreground-only by the same
   entailment. Then retire the matching deferral in `backlog-reconciliation.md`'s
   `Fold Into Existing` → "Foreground-only today" bullet.

5. **Fix the stale reference-implementation pointer** in Component 7: `skill-meta` Stage 2
   ("Run the Interview (Pre-Delegation — `AskUserQuestion` Runs Here)"), and drop the
   non-existent `meta-builder-agent` "Stage 3D" citation or replace it with a heading that
   exists. This is directly in scope — Item 2 requires the clause to be consistent with that
   relocation, and it currently points at a stage that is not there.

6. **File the unwired-Bar gap as its own record, do not absorb it here.** Wiring
   `backlog-prompt-filter.sh` into `agents/meta-builder-agent.md` and `skills/skill-meta/SKILL.md`
   touches two files outside this record's declared four-path scope, and the fix is behavioural
   (it changes what a confirmation gate shows), not documentary. Declaring it here would widen
   this record into exactly the kind of scope distortion Item 1 was originally filed about.

**Suggested shape for the remaining work**: one light implementation phase over three files
(`backlog-reconciliation.md`, `multi-task-creation-standard.md`,
`test-audit-task-proposals.sh`), plus the `index-entries.json` `line_count` regeneration.
`audit-task-proposals.sh` drops out of the file scope entirely.

## Decisions

- **Re-derived rather than trusted**: the source store, all four edit targets, both issue-log
  entries, every provenance date, and every score quoted in the record. The dispatch's
  instruction to re-derive is what surfaced the supersession.
- **Measured the old metric alongside the new one** rather than inferring supersession from the
  commit date. Reproducing two of the four recorded scores to four decimal places under the old
  metric is what makes this a refutation rather than a plausible story.
- **Counted the record's own claim of "SIX open records" as five.** The committed audit shows
  five `duplicate-of-open` verdicts for this proposal, of which four are the zero-overlap shape
  and one (858, `mechanical_class: overlap`, three shared paths) is the legitimate dependency the
  record's Ordering section names. Not material to the conclusion, but the figure is corrected
  rather than carried.
- **Treated the declared dependency as discharged**: the `--audit-verdict` argv overflow landed
  2026-12-15 (`959ad3db1`, "remove the argv ceiling at both direct-jq call sites, with a
  regression case"). The sequencing constraint the record states is satisfied.
- **Did not run the proposal through a self-excluding live audit for the Backlog Check**: an
  early run without `--project-number 559` returned `duplicate-of-open` against record 559 —
  the task's own record — at `mechanical_class: exact`. That is a self-match artifact of the
  omitted flag, not a finding, and is reported here only so the number is not misread later.

## Risks & Mitigations

| Risk | Mitigation |
|---|---|
| The band calibration sweeps two proposals against two corpora (1,925 comparisons), not all corpus pairs. It establishes the recorded defect shape no longer occurs and that these proposals reach nothing; it does not prove no proposal anywhere produces a mid-band false positive. | Stated as a bound, not closed. Recommendation 3's fixture pins the specific shape hermetically; the Corroboration Bar's `PROMPT_SEMANTIC_THRESHOLD` already absorbs the mid-band case at the prompt layer regardless. |
| The headline re-measurement is not a hermetic replay of the 2026-11-05 corpus (the corpus has since grown to 1,023 documents and record text has been edited). | Metric and corpus were isolated by scoring the same pair under both metrics against the same corpus: OLD 0.3764 vs CURRENT 0.0711. The 5.3x gap is far larger than plausible DF drift. |
| Retiring a deferral paragraph could orphan a genuinely open sub-question. | Recommendation 4 enumerates all three sub-questions the record names and dispositions each explicitly rather than deleting the paragraph outright. |
| `hooks/validate-task-creation-audit.sh` blocks a heredoc writing a scratch fixture to any `*state.json`-shaped path whose body mentions `active_projects` — hit once during this research. | Name the new fixture's corpus file something like `hermetic_corpus.json`. The hook self-documents as a command-text-scanning backstop, so this is a known-class false positive, not a defect. |
| Four sibling tasks are dispatched this same cycle on this shared tree; 884's scope includes `agents/general-research-agent.md` and several core scripts. | No overlap with this record's four paths. Research made no edits outside `specs/559_.../` and the session scratchpad. |

## Context Extension Recommendations

None. This is a `meta` task, and Stage 4.5 is omitted for meta tasks by contract. Every pattern
and standard touched here is already documented in `.claude/context/`; the findings are
corrections to existing documents, not gaps in coverage.

## Appendix

**Commands used (all re-runnable):**

```bash
# Source store re-derivation
jq -r '.extensions.core.source_dir' .claude-extensions.json

# Provenance isolation
git log --format='%h %ad %s' --date=short -S 'union_wt' -- \
  agent-system/extensions/core/scripts/audit-task-proposals.sh
git log --format='%h %ad %s' --date=short -S 'Requesting a Proposal Packet' -- \
  agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md
git log --format='%h %ad %s' --date=short -S 'Open question, not settled here' -- \
  agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md

# Headline-case re-measurement (self-excluded via --project-number 870)
REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/audit-task-proposals.sh \
  --proposals-file <pre-narrow-proposal.json> \
  --state-file /home/benjamin/Projects/BimodalLogic/specs/state.json \
  --archive-file /home/benjamin/Projects/BimodalLogic/specs/archive/state.json

# Corroboration Bar over the same verdict document
REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/backlog-prompt-filter.sh < verdicts.ndjson

# Suite
REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh

# Coupled-surface check
REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check
```

The old-vs-new metric comparison and the band calibration were computed with a standalone `jq`
program transcribing the script's own `stopwords`, `tokenize`, `document_frequency` and `idf`
definitions verbatim, so the only difference between the two columns is the normalization
formula.

**Primary records read in full**: `iss_1793896439283_Vm6ITF` (backlog-audit-overlap, minor,
implement phase), `iss_1793894998996_z69HrN` (contract-ambiguity, minor, plan phase), both
resolved via `grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl` per
the record's own citation-resolvability note.

**Key source locations**:
- `agent-system/extensions/core/scripts/audit-task-proposals.sh:461-469` — the branch under scrutiny
- `agent-system/extensions/core/scripts/backlog-prompt-filter.sh:219-224` — the Uncorroborated classification
- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md:72-85` — Pass 1 Disclosed Residual
- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md:289-293` — the Fold deferral
- `agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md:472` — Component 7
- `agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md:566` — Proposal Packet convention
