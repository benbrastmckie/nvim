# Backlog Reconciliation

Canonical, single-source definition of the two-pass comparison a proposed task must pass against
the existing record corpus before it is created. Every consumer (the Multi-Task Creation
Standard's Component 4b, `scripts/audit-task-proposals.sh`, and each wiring site) references this
document by path and never restates or re-derives the verdict vocabulary.

## Rule

A proposed task — one or more, each carrying at minimum a title, a description, and optionally a
`file_scope` — must be compared against the full backlog corpus (open and closed) before it is
written to `specs/state.json`. The comparison runs two independent passes (mechanical footprint,
semantic shortlist) and renders a verdict from the closed vocabulary below for every corpus record
it matches. A proposal matching no record renders `genuinely-new`. The comparison never silently
drops a proposal and never auto-mutates an existing record beyond adding a serializing dependency
edge (see Non-Goals).

This document is deliberately scope-agnostic about WHO calls the comparison and WHEN: a
creation-time single-attempt call (one proposal, about to be written) and a proposal-time
set call (several proposals, none yet allocated a number or a task directory) are both served by
the same matcher and the same vocabulary — see Consumers below.

## Inputs

The backlog corpus is the UNION of four sources, read fresh on every invocation (never cached
across calls):

1. `specs/state.json`'s non-terminal `active_projects` entries — the OPEN backlog.
2. `specs/state.json`'s entries with `status: "completed"` — CLOSED, but not yet archived. A
   completed task sits in the live file for a window before an archival pass moves it; a matcher
   reading only the archive has a blind window where recently finished work is invisible.
3. `specs/archive/state.json`'s `completed_projects` array — CLOSED.
4. `specs/archive/state.json`'s `archived_projects` and `abandoned_projects` arrays — CLOSED.

Sources 3 and 4 are read via the same loading and duplicate-tolerant set handling
`scripts/lib/project-number-inuse.sh` already implements for the archive document (that library
already unions these same three archive arrays and already handles the archive's real
cross-array duplicate project numbers). The new matcher sources this library rather than
re-deriving archive-loading logic a second time.

Every corpus record contributes: `project_number`, `project_name`, `status`, `title`/description
text, `file_scope` (if declared), `artifacts` (for closed records, to resolve the discharging
artifact), and `dependencies` (for open records, so an `overlaps-open` verdict can state whether
an edge already exists).

## The Two Passes

### Pass 1 — Mechanical (file-footprint)

For every corpus record that declares a non-empty `file_scope`, apply the existing
`overlaps(pathA, pathB)` directory-prefix predicate (`context/patterns/file-footprint-overlap.md`,
physically `scripts/lib/file-scope-overlap.sh`'s `scopes_overlap()`/`FILE_SCOPE_OVERLAP_JQ_DEFS`)
between the proposal's declared `file_scope` and the record's. This predicate is NOT modified,
forked, or re-derived here — it is sourced or spliced exactly as its other three callers already
do. Classify the result:

- **Exact set match** → candidate for `duplicate-of-open` (open) or `covered-by-closed` (closed).
- **Proposal's scope is a strict subset of the record's** → candidate for `subset-of-open`.
- **Proposal's scope is a strict superset of the record's** → candidate for `superset-of-open`.
- **Partial, non-containing overlap** → candidate for `overlaps-open` (an edge should be added) or
  `narrow-open` (the proposal should drop the overlapping portion), decided by which side's scope
  is materially larger outside the overlap.
- **No overlap at all, record has a non-empty `file_scope`** → no mechanical candidate from this
  record.

A corpus record that declares **no `file_scope` at all** is invisible to this pass by
construction — an absent scope cannot overlap or fail to overlap, it can only be unknown. This
case is never silently treated as "no overlap"; it is reported explicitly as `scope-blind` (see
Verdict Vocabulary). This is the loud-degradation behavior the dependency on the file_scope
absence posture exists to enable.

**Disclosed residual (Pass 1)**: this predicate is deliberately scope-agnostic about WHICH shared
path produced a hit, and a single shared path inside a historical whole-directory or whole-sweep
`file_scope` declaration is far weaker evidence than the identical classification against a
narrow, task-specific scope — the classification above does not distinguish the two. Measured
against the live corpus (`specs/492_corroboration_gated_backlog_prompt/records/bar-calibration.md`):
a proposal sharing only a directory-level entry (e.g. a record whose entire declared scope is
`"agent-system/extensions/core/scripts/tests/"`) or a corpus-wide catch-all path (an
auto-regenerated metadata file like `index-entries.json`/`manifest.json`, declared by over 10% of
all scope-declaring records) produces an `overlap`/`subset` classification identical in shape to
a genuine narrow match. This is the mechanical-pass analogue of Pass 2's own verbosity-asymmetry
residual below — a structurally identical kind of disclosed noise, not a defect this document's
classification is asked to repair. The Corroboration Bar (below) is the caller-side mitigation:
it narrows which of these classifications is PROMPT-worthy without changing what this pass
DETECTS or how it classifies.

**Measured outcome of the low-specificity case**: a proposal sharing exactly ONE low-specificity
path with an open record, at a semantic score below the Pass 2 threshold, yields `overlaps-open`
— never `duplicate-of-open`. The strong label is reserved for a SPECIFIC mechanical class
(`exact`/`subset`/`superset`) or for a cleared semantic threshold; a lone catch-all path reaches
neither, so the weak `overlap` classification carries through to the correspondingly weaker
verdict. The Corroboration Bar then renders that uncorroborated verdict as a per-proposal count
rather than a full prompt row. Nothing is dropped at either step — the record still appears
with its own verdict, per `## Non-Goals`'s No-suppression posture; the demotion weakens the
label, never the caller's view of the pair. Both sides of this boundary are pinned by hermetic
fixtures in `scripts/tests/test-audit-task-proposals.sh`: Fixture I (one catch-all shared path,
sub-threshold semantics → `overlaps-open`) and Fixture A's 310-analog case (one shared path,
cleared semantics → `duplicate-of-open`).

**A probabilistic judgment model was evaluated for this boundary and rejected.** TypeSafe's Jev
decision model (a `noul` question per shortlisted pair) was considered as a way to disambiguate a
pair scoring near the semantic threshold above, and rejected: across the live corpus, no real
pair scores anywhere near that threshold boundary — the IDF-weighted scorer already separates
every measured real pair decisively, with substantial margin either side of the line. The
vendor's own calibration guarantee also holds only across groups of predictions, never for an
individual pairwise decision, which is exactly the shape a single shortlisted pair's
duplicate-or-not judgment takes. Re-evaluate only if a genuine near-threshold false positive or
false negative is observed on the live corpus — not on a hypothetical ambiguous pair.

### Pass 2 — Semantic (recall-biased token-overlap shortlist)

Pass 1 alone is insufficient: two records can be near-total duplicates in intent while sharing
almost no file paths (the motivating incident's 310-vs-272 pair shared exactly one path out of a
much larger combined footprint). Pass 2 computes a cheap, recall-biased **shortlist**, never a
semantic verdict:

- Lowercase and stopword-strip the proposal's `title + description` and each corpus record's
  `title + description`. No stemming, no embeddings, no external model call.
- Compute IDF-weighted Jaccard overlap between the proposal and every corpus record: the sum of
  each shared token's corpus-derived inverse-document-frequency weight, divided by the same sum
  over the full union of both sides' tokens. The union denominator (not either side's own token
  count alone) keeps the score independent of which side's text happens to be longer; the
  corpus-derived weighting suppresses tokens that recur across many corpus records (this repo's
  own structural vocabulary and house boilerplate paragraphs chief among them) without naming
  any of them by hand.
- Any record at or above a single named threshold constant is added to the shortlist as a
  semantic candidate, independent of whether Pass 1 found anything for that same record.

**The script never decides duplication.** It emits the shortlist; the calling surface (itself an
LLM reading the shortlisted candidates' full title/description text) renders the final
disposition. A purely mechanical run of this matcher cannot be claimed to *decide* that two
records are duplicates — only to shortlist for human/LLM judgment. This limit is stated here, in
the matcher script's own header, and in Component 4b of the creation standard — three places
that must agree, never diverge.

### Combining the two passes

A single corpus record can receive candidates from both passes; the verdict emitted for that
record is the MORE SPECIFIC of the two (an exact/subset/superset mechanical match outranks a bare
semantic shortlist hit), but a semantic-only hit with no mechanical candidate is still emitted —
as a plain verdict carrying no `shared_paths` field, never suppressed for lacking file-level
corroboration. This is exactly the shape the 310-vs-272 fixture exercises: Pass 1 alone would
classify that pair as weak/partial overlap on one shared path and likely only reach
`overlaps-open`; Pass 2 independently flags the semantic near-duplicate, and the combination keeps
both signals visible rather than collapsing them into whichever ran first.

## False-Negative Posture (stated explicitly, per D5)

Pass 2's threshold is tuned toward **over-inclusion**, computed via IDF-weighted Jaccard (the
shared-token-weight / union-weight ratio above) so that a record's sheer length and a repo's own
recurring house vocabulary do not drive the score on their own. The two error costs are
asymmetric:

- A **false positive** (a shortlisted record that turns out unrelated) costs a human exactly one
  line's dismissal in the confirmation table.
- A **false negative** (a genuine near-duplicate the shortlist misses) reproduces the 310-vs-272
  failure this mechanism exists to prevent — invisibly, with no second chance to catch it before
  the duplicate is created.

Given that asymmetry, this mechanism accepts a noisier shortlist on short or generic titles rather
than risk silently missing a real duplicate. This is a tuning posture, not a defect to be
"fixed" by tightening the threshold later without first re-measuring the cost on the other side.

**Disclosed residual**: any union-normalized measure in this family (plain Jaccard and its
IDF-weighted variant alike) under-scores a pair where one side's vocabulary is roughly 40x larger
than the other's — the union is then dominated by the longer side's tokens regardless of
weighting, and a terse genuine duplicate compared against a much longer record can fall below
threshold even when nearly all of the terse side's tokens are present in the longer one. This is
an intrinsic property of union-normalization, not a defect specific to IDF weighting, and no
Jaccard-shaped candidate measured for this threshold closes it without reopening either the
verbosity-asymmetry or the boilerplate-inflation false-positive shape this threshold otherwise
guards against.

## Verdict Vocabulary

Closed, fixed enum. Open-side verdicts are actionable on the **task graph** (fold, add an edge,
narrow a scope, widen a record); closed-side verdicts are actionable on **evidence** (cite the
artifact that discharged the concern, then let a human rule on it). The two sides never collapse
into one token — a single `duplicate-of-N` cannot correctly carry both meanings.

| Verdict | Side | Carries | Operator action |
|---------|------|---------|-----------------|
| `genuinely-new` | — | nothing | create as proposed |
| `duplicate-of-open` | open | `project_number`, `project_name` | fold the proposal into the existing record |
| `subset-of-open` | open | `project_number`, `project_name`, `shared_paths` | narrow the existing record, order it behind |
| `superset-of-open` | open | `project_number`, `project_name`, `shared_paths` | widen the proposal or narrow it to the delta |
| `overlaps-open` | open | `project_number`, `project_name`, `shared_paths` | add a serializing dependency edge |
| `narrow-open` | open | `project_number`, `project_name`, `shared_paths` | narrow the proposal's own `file_scope` |
| `covered-by-closed` | closed | `project_name`, `discharging_artifact`, `project_number` (convenience only) | cite the artifact; drop the proposal, or state what is genuinely new relative to what landed |
| `scope-blind` | open or closed | `project_number`, `project_name` | the mechanical pass could not see this record (it declares no `file_scope`); judge it on the semantic shortlist alone |

**Closed-record citation rule**: a `covered-by-closed` (or a closed-side `scope-blind`) verdict
MUST carry the record's `project_name` and the path of the artifact that discharged it (resolved
from the record's own `artifacts` array — typically its summary). `project_number` may be
included as a labelled convenience field only, never as the sole identifier. Archived project
numbers are renumbered by vault operations (`rules/state-management.md`); a verdict that points
only at "archived task N" rots into pointing at unrelated work the moment a vault operation runs.
This is the identical constraint `rules/no-task-references-in-deliverables.md` imposes on
deliverables generally, applied here to one specific field.

## The Corroboration Bar

This section defines WHETHER a verdict is worth a confirmation PROMPT — a question strictly
downstream of, and never a revision to, the Two Passes or the Verdict Vocabulary above. Every
verdict those sections produce still appears in the rendered summary (see Non-Silence separation
below); this section narrows only which of them triggers an interactive confirmation gate. It is
implemented once, mechanically, by `scripts/backlog-prompt-filter.sh`, which every consumer calls
rather than re-deriving the predicate inline (see Consumers).

**Relationship to the matcher's own threshold**: this bar is strictly a function of the
matcher's OUTPUT (`mechanical_class`, `shared_paths`, `semantic_score`, plus the matched
record's own declared scope size, looked up by the filter from `specs/state.json` /
`specs/archive/state.json`) and never alters what the matcher detects. `SEMANTIC_THRESHOLD`
(0.4, in `scripts/audit-task-proposals.sh`) is untouched by this bar and belongs to that script
and its own test suite.

**Non-Silence separation, quotable verbatim by a consumer**: every verdict still appears in the
rendered confirmation summary; the bar governs only whether a confirmation PROMPT fires.

Three named strengths, each computed from the matcher's own emitted fields:

- **Corroborated** — the matched record declares a `file_scope` (`mechanical_class` is not
  `none` or `scope-blind`) AND at least one shared path is **specific** (not a directory-level
  entry, and not a corpus-measured catch-all path — see below) AND the match is not diluted below
  `DILUTION_MIN_RATIO`. This test applies UNIFORMLY across all four non-trivial mechanical
  classes (`exact`, `subset`, `superset`, `overlap`) — a containment relation (`exact`/`subset`/
  `superset`) is NOT exempted from the specificity-and-dilution test, because the live corpus
  measurement in `records/bar-calibration.md` found that exemption lets through false positives
  at the same rate as a bare `overlap`: 8 of 9 `subset`-class verdicts in that record's Probe 2
  were unrelated historical tasks whose only connection was a shared core-infrastructure file
  diluted across a large, generic declared scope. **Prompts.**
- **Weakly corroborated** — a mechanical match (`mechanical_class` not `none`/`scope-blind`)
  failing the specificity or dilution test above. **Reported as a count in the confirmation
  summary; never prompts.**
- **Uncorroborated (Pass-2-only)** — `mechanical_class` is `none` or `scope-blind` (no
  corroboration can exist; see the Pass 1 Disclosed Residual note above for the `scope-blind`
  majority case). **Reported as a count; prompts only when `semantic_score` is at or above
  `PROMPT_SEMANTIC_THRESHOLD`** — a materially higher bar than the matcher's own
  `SEMANTIC_THRESHOLD`, so a pure count does not lose a genuine high-scoring semantic duplicate
  while an ordinary Pass-2 shortlist hit does not, by itself, cost the caller a prompt.

**The three measured constants** (full derivation, corpus measurement, and the predicted
prompt/no-prompt split against three live probes:
`specs/492_corroboration_gated_backlog_prompt/records/bar-calibration.md`):

| Constant | Value | Role |
|---|---|---|
| `DILUTION_MIN_RATIO` | `0.13` | minimum `shared_count / matched_record_scope_size` a match must clear, uniformly across all four non-trivial mechanical classes |
| `CATCHALL_PATH_FREQ_THRESHOLD` | `0.10` | a shared path whose EXACT normalized form is declared by at least this fraction of all scope-declaring corpus records is treated as weak regardless of dilution ratio, alongside any directory-level entry (unconditionally weak) |
| `PROMPT_SEMANTIC_THRESHOLD` | `0.6` | the bar an Uncorroborated verdict's `semantic_score` must clear to prompt rather than count |

Each constant is overridable by environment variable at the filter script, mirroring the
matcher's own `SEMANTIC_THRESHOLD` convention — a future re-tuning does not require a code
change.

**Why exact-path frequency, not bare basename, for the catch-all test**: the real overlap
predicate (`scopes_overlap_first`, `scripts/lib/file-scope-overlap.sh`) matches on exact
normalized paths or directory-prefix containment, never on a bare filename. A basename-level
frequency count would wrongly flag every individual skill's own `SKILL.md` as a catch-all (152
corpus records declare SOME path ending `SKILL.md`, at 152 different, non-overlapping
directories) even though two records sharing only that basename at different paths never
actually overlap under the real predicate. Exact-path frequency avoids this false demotion while
still correctly catching the genuine corpus-wide hubs (`index-entries.json`, `manifest.json`, the
central `skill-orchestrate/SKILL.md`), each of which exists at only one canonical path, so
basename and exact-path frequency coincide for them specifically.

**Residual, disclosed rather than solved**: no ratio or frequency threshold can perfectly
separate a genuine mechanical match from an unrelated one sharing only a commonly-touched,
non-catch-all infrastructure file against a small absolute record scope (`bar-calibration.md`'s
measured example: several unrelated records scored a HIGHER dilution ratio than the one true
positive in Probe 2, because their own declared scope happened to be small). This is an
irreducible limit of file-scope-size-based reasoning without content understanding, not a defect
this bar is asked to remove — reworking Pass 1's overlap predicate is a Non-Goal (below). A
corroborated-but-wrong prompt costs a human exactly one line's dismissal, the same cost the
False-Negative Posture above already accepts for Pass 2; the matcher never decides duplication,
and neither does this bar.

## Fold Into Existing

A redundancy verdict (`duplicate-of-open`, `subset-of-open`, `narrow-open`, `superset-of-open`,
`covered-by-closed`) names its target but, before this section, had no operator action beyond
"create the duplicate anyway" or "discard the finding entirely." This section defines a
non-automatic remediation: an operator-confirmed action that folds the new finding into the
record the verdict already names. A confirmation gate offers it as an option of its own or, on
a creation surface that says so, renders it as the row's default disposition.

**Per-verdict-class branching**, applied AFTER the operator picks the fold option or confirms a
gate that renders the fold (never as separate top-level menu options — see the
interactive-selection threshold-model record for the option-count ceiling this keeps every gate
under):

- **`duplicate-of-open` / `subset-of-open` / `narrow-open`** — append the new findings as a
  numbered report artifact under the MATCHED open record's own `reports/` directory, following
  `context/formats/report-format.md` and the unified artifact numbering in
  `rules/artifact-formats.md` (using that record's own `next_artifact_number`), and link it via
  `scripts/state-write.sh` with a `.artifacts += [...]` append — never the same-type artifact
  helper (`skill_link_artifacts`/`link_artifact`), which performs same-type 1-for-1 supersession
  and would UNLINK the matched record's existing report. See
  `rules/state-management.md`'s "Artifacts Are Append-Only (With Same-Type Supersession)" section,
  which sanctions the `+=` form explicitly for exactly this reason.
- **`superset-of-open`** — do not create a parallel record. Emit the exact `/revise` invocation
  naming the matched open record, for a scope WIDENING (the proposal's footprint is broader than
  what that record currently declares). A creation surface that names its own carrier for the
  widening applies it through that carrier instead of emitting the invocation.
- **`covered-by-closed`** — record the finding against the discharging artifact path the verdict
  already carries (never a bare archived task number — see the Closed-record citation rule
  above). NEVER reopen or transition a terminal record; `rules/state-management.md` forbids a
  transition out of `completed`/`abandoned`/`expanded`.

**Binding constraints**:
- **Never automatic.** A redundancy verdict is applied only on the operator's confirmation,
  never silently. A creation surface may render the fold as a row's default disposition at its
  confirmation gate; the fold still happens only when the operator confirms that gate.
- **Foreground-only.** This procedure is reachable only from an interactive confirmation
  surface with a human operator present. The non-foreground case (an `/orchestrate` dispatch with
  no operator to select a fold) is settled by the Component 7 section of
  `docs/reference/standards/multi-task-creation-standard.md` (cited by component name, never by
  a task number): a dispatch's own description cannot pre-authorize a fold, because the
  constraint is tool-level rather than contextual, so an autonomous dispatch records the fold
  candidate as issue-log evidence and renders it in its own artifacts instead of applying it.

## Non-Goals

- **No suppression.** A `covered-by-closed` verdict is rendered alongside its discharging
  artifact and the ruling is made by a human. There is no flag, exit code, or mode that drops a
  proposal from the output. A concern can recur after the record that once addressed it closed —
  a workaround applied by hand inside a completed phase, a contract recorded but never enforced,
  a fix that landed for one call site and not its siblings — and silently suppressing a proposal
  on the strength of a closed match is a worse failure than the duplication this document exists
  to prevent: it is unfalsifiable from the proposal side.
- **No auto-mutation of an existing record.** The only verdict this mechanism (or its callers) may
  apply automatically is adding a serializing `dependencies[]` edge for `overlaps-open`, mirroring
  Component 4a's existing in-batch auto-edge behavior. Every other verdict — fold, narrow, widen —
  is surfaced for a human ruling and never applied by the matcher or an enforcement hook.
- **No semantic-embedding comparator.** Pass 2 is a token-overlap shortlist, deliberately. A
  second, divergent matching mechanism grown here would reproduce, inside the deduplication
  machinery itself, exactly the failure this document exists to fix: two independently maintained
  notions of "the same task" drifting apart.
- **No opinion on scan scope beyond "open union closed."** This document defines the CORPUS
  (Inputs, above) and the VERDICT VOCABULARY; it does not revisit the admission-time three/five
  -input model (`context/patterns/batch-orchestration-guardrails.md`), which is a different scan
  scope (dispatch-time admission, not creation-time proposal comparison) that already works and is
  out of scope for this document.
- **No rework of the Pass 1 predicate.** `context/patterns/file-footprint-overlap.md` and its
  physical implementation in `scripts/lib/file-scope-overlap.sh` are sound and deliberately
  scope-agnostic; this document is a fourth consumer of that predicate, not a reviser of it.

## Consumers

- **`scripts/audit-task-proposals.sh`** — the single shared matcher implementing both passes and
  this vocabulary. Serves two call shapes: creation-time single-attempt (one proposal, flags) and
  proposal-time set (`--proposals-file`/stdin, proposals carrying no `project_number` and no task
  directory), callable with no enforcement hook anywhere in the path.
- **`scripts/backlog-prompt-filter.sh`** — the single shared implementation of the Corroboration
  Bar above. Reads a verdict document (the matcher's own NDJSON output) and classifies each
  verdict into Corroborated / Weakly corroborated / Uncorroborated, emitting the prompt-worthy
  subset plus per-strength counts. Every consumer below calls this filter rather than re-deriving
  the bar's predicate inline.
- **Multi-Task Creation Standard, Component 4b** (`docs/reference/standards/multi-task-creation-standard.md`)
  — the REQUIRED component specifying that every creation surface calls the matcher before
  confirmation and renders every non-`genuinely-new` verdict into the confirmation summary.
  References this document by path for the vocabulary rather than restating it.
- **`scripts/state-write.sh`'s audit-evidence gate** — refuses a `specs/state.json` write that
  introduces a new `active_projects` entry with no recorded verdict (or override), anchored at
  the one place that can observe every creation write regardless of which surface originated it.
- **Each wiring site** (`agents/meta-builder-agent.md`, `skills/skill-meta/SKILL.md`,
  `commands/task.md`, `skills/skill-fix-it/SKILL.md`, `skills/skill-spawn/SKILL.md`,
  `commands/review.md`, `context/workflows/meta-interview.md`) — calls the matcher at the
  skill/command layer (where a human-facing confirmation surface is reachable), passes the
  resulting verdict document through `scripts/backlog-prompt-filter.sh`, and forwards the
  prompt-worthy subset plus the per-strength counts to the confirmation gate.

## Naming Note (D1)

This document's matcher is `scripts/audit-task-proposals.sh`, not `audit-open-tasks.sh`. The
latter name was the dispatch's original placeholder and is superseded: the widened contract
compares against CLOSED records too (not just "open tasks"), and the set call shape operates on
*proposals* that may not yet be tasks at all. The `audit-` prefix is kept for continuity with
existing precedent (`scripts/audit-deletion-references.sh`); `task-proposals` names what is
actually audited, and the plural matches the set call shape. `audit-open-tasks.sh` must never be
created under that name — this is the single canonical record of that naming ruling, so it is not
re-derived or re-litigated by a later reader encountering the old name in the dispatch history.
