# Implementation Plan: Task #912

- **Task**: 912 - Normalize CMEX10 extensible-delimiter glyph slots during PDF conversion
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None
- **Research Inputs**: specs/912_cmex10_delimiter_glyph_normalizer/reports/01_cmex10-delimiter-glyph-normalizer.md
- **Artifacts**: plans/01_cmex10-delimiter-glyph-normalizer.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Add a font-gated CMEX10 delimiter normalizer to the literature extension's PDF-conversion
fallback tier, mirroring `literature_combining_overlay.py`: one importable, dependency-free
module exporting a font predicate, a closed slot map and a span-substitution helper, imported
identically by `literature-convert.sh`'s live heredoc and by its `--self-test` fixtures. Confirm
all 32 delimiter slots against the authoritative `cmex10.pfb` before mapping them, then land the
module, the call-site gate and the registrations, then redeploy and verify repaired display-math
passages against rendered PDFs.

### Research Integration

Research corrected the dispatch's hypothesized "two uniform 16-slot banks" layout: bank 2 is
asymmetric (`0x10`/`0x11` parens at the intermediate size, then the full 7-type set at the
largest size from `0x12`), so `0x12`/`0x13` are parens, not brackets. It measured why font-gating
is a *correctness* requirement, not an efficiency choice: `LINE10` in the same document emits
`0x00, 0x02, 0x0E, 0x10, 0x11, 0x12, 0x1B` with non-delimiter meanings, four colliding with
CMEX10 delimiter codes. Two PyMuPDF matching rules differ by call site: `doc.get_page_fonts()`
returns subset-tagged names (substring match; a document may carry several tagged instances),
while a per-span `font` field is already untagged (exact match).

### Premise Re-Validation (dispatch's flagged lines)

- **"FONT-LIST GATE"** — confirmed and strengthened: research measured the document-level census
  at ~0.047s against ~0.895s for a full `get_text("dict")` pass on 86 pages (~19x), plus the
  `LINE10` collision that makes per-span scoping mandatory. One correction to its premise:
  `extract_dict_mode()` already discards span boundaries at its own
  `"".join(s["text"] for s in line["spans"])`, so the substitution must happen inside that loop,
  not downstream in `normalize_unit()`.
- **"reconvert all three blocked documents"** — NOT currently satisfiable: research searched
  `~/Projects/Literature/sources/`, `.online-ingest-staging/`, `.sources-recovered/` and the
  `_staging_*` directories by filename, arXiv ID and title and found none of the three locally.
  Phase 3 re-fetches them; failing that, the locally-present venema PDF is the substitute — it
  reproduced the exact failure live (23 NUL bytes, `QUALITY GATE FAILED`, `pymupdf-fallback-toc`)
  and its conversion note records a hand-verified repair matching the corrected mapping on all
  six codes it covers.
- `control_char_count` is NUL-only; `U+0001`/`U+0010`/`U+0011` do not trip the zero-tolerance
  check by themselves. The goal stays correct delimiter rendering, not a green gate.

## Goals & Non-Goals

**Goals**: a font-gated, per-span CMEX10 delimiter normalizer covering all 32 slots;
byte-for-byte-unchanged conversion when no CMEX10 font is present; a regression lock for the
`LINE10` byte collision.

**Non-Goals**: CMEX10 codepoints `>= 0x20` (research's silent printable-ASCII corruption finding,
a larger effort the quality gate is blind to); sibling design sizes (`cmex9`/`cmex7`); other
METAFONT symbol fonts; the sentence-boundary-glue false positive; the
`literature-organization.md` font-gate subsection research recommends. All follow-ups.

## Decisions

- **Measured selector output for Phase 2's path set**: one `suite_selection_select` call over
  the five declared paths returns a MIXED 54-line output — the `__FULL_SWEEP__` sentinel (the new
  `.py` module maps to no suite) alongside 53 real suite basenames, mostly `manifest.json`'s
  extension-wide fan-out, with `test-literature-convert.sh`, `test-quality-gate-notation.sh` and
  `test-manifest-scripts-sync.sh` the topical members. Per plan-format.md's mixed-output rule the
  sentinel is not a claimable suite name, so Phase 2 names `verify-touched.sh` rather than a
  hand-assembled subset.
- **The authoritative font is local**: `kpsewhich cmex10.pfb` resolves under TeX Live 2025, so
  Phase 1 confirms all 32 slots against the real font, not an embedded PDF subset (which need not
  carry every slot).

## Implementation Phases

**Dependency Analysis**

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

### Phase 1: Confirm All 32 Delimiter Slots Against the Font [COMPLETED]

**Goal**: replace the research report's confidence gradient (6 of 32 corroborated, 22
external-documentation-only) with a rendered confirmation of every slot, satisfying the
dispatch's explicit "confirm the remaining 28 against the font before mapping them".

**Tasks**:
- [x] Resolve `cmex10.pfb`/`cmex10.tfm` via `kpsewhich`; build a one-page PDF placing each of
      the 32 codes `0x00`-`0x1F` as its own labelled glyph (a `pdftex` run over a generated
      `.tex` using `\font\x=cmex10 \char N`, written to the scratchpad, not the repo). *(completed)*
- [x] Render each labelled slot to an image and read it directly, as the dispatch's own
      four-slot evidence was produced. Record the observed shape per code. *(completed)*
- [x] Decide, per slot, the substitution: a single character where one exists
      (`( ) [ ] { } | ‖ / \` and the floor/ceiling/angle forms), and an explicit
      *leave-unmapped* for any slot whose shape has no faithful single-character target —
      notably `0x0C`/`0x0D` (`vextendsingle`/`vextenddouble`, possibly extensible-recipe pieces
      rather than standalone displayable glyphs). An unmapped code stays unsubstituted and
      logged, never guessed, per the precedent module's closed-whitelist discipline.
      *(completed: all 32 slots resolved to a single faithful character; 0x0C/0x0D rendered as
      full-height single/double vertical bars and are mapped, not left unmapped — see the
      records file's note)*
- [x] Write the confirmed table and the per-slot evidence to the records file below, including
      which codes the rendering *disagrees* with the texmext/groff tables on, if any.
      *(completed: no disagreement found against either external source)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: `suite_selection_select` over this phase's single declared path returns
`__FULL_SWEEP__` as its entire output (no suite maps any `specs/**` path), and the path is a
`records/` file rather than a report/plan/summary artifact, so plan-format.md's `__FULL_SWEEP__`
sub-case (a) makes the `prose` row's diff read-through the honest covering check.

**Scope Hypothesis**: asserts that the texmext/groff 32-slot table research corroborated is
correct for all 32 codes and that exactly 26 of them (every code except `0x00/0x01/0x10/0x11`,
rendered by the originating session) are unconfirmed by rendering. Confirm by rendering every
code including the four already verified — re-confirming those four is the control that proves
the rendering harness itself reads slots correctly.

**Files to modify**:
- `specs/912_cmex10_delimiter_glyph_normalizer/records/cmex10-slot-confirmation.md` - the
  confirmed 32-slot table, per-slot rendered evidence, and the explicit unmapped-slot list

**Verification**:
- Diff read-through of the records file confirming every one of the 32 codes carries either a
  confirmed substitution character or a stated reason it is left unmapped, with the rendering
  evidence named per slot.

---

### Phase 2: Module, Font Gate, and Registrations [COMPLETED]

**Goal**: land the shared module, wire the font-list gate and per-span substitution into both
fallback extraction paths, and register the module everywhere the precedent module is registered.

**Tasks**:
- [x] Create `literature_cmex10_delimiters.py` beside `literature_combining_overlay.py`,
      exporting: `is_cmex10_font(name)` (substring/case-insensitive, for subset-tagged names
      from `get_page_fonts()`), `CMEX10_DELIMITER_MAP` (the closed table confirmed in Phase 1),
      and `substitute_cmex10_span(text, font_name)` (exact-match on the untagged per-span font;
      returns `text` unchanged for any other font; leaves unmapped codes in place). Docstring
      states the motivating corpus evidence and the `LINE10` collision, per the
      `shared-module-extraction-for-gate-checks.md` pattern's step 1. *(completed)*
- [x] Add `document_has_cmex10(doc)` to the heredoc: one `doc.get_page_fonts(pno)` loop over all
      pages, matching the base-font field via `is_cmex10_font`, treating any tagged instance as
      a match (a document may embed several, e.g. `IUKJTP+CMEX10` and `XDAAAA+CMEX10`).
      *(completed)*
- [x] Thread the gate result from `try_pymupdf_fallback()` (line ~815) into
      `derive_toc_markdown(doc, ...)` and `derive_heuristic_markdown(doc, ...)`. *(completed;
      also threaded into `extract_dict_mode()`'s own arity so a no-CMEX10 document pays no
      per-span substitution-function-call cost at all, not just a no-op inside it)*
- [x] In `extract_dict_mode()`, apply `substitute_cmex10_span(s["text"], s["font"])` inside the
      per-line span loop, *before* the existing `"".join(...)` that discards span boundaries.
      *(completed)*
- [x] In `derive_toc_markdown()`, route pages through `extract_dict_mode()` instead of
      `extract_blocks_mode()` when and only when the gate fired; leave the no-CMEX10 path on
      `extract_blocks_mode()` untouched. *(completed: verified byte-for-byte identical output on
      a confirmed no-CMEX10 real document, diffed against the pre-change script)*
- [x] Add `--self-test` fixtures to the existing shared entry point: each Phase-1-confirmed code
      in a `CMEX10` span resolves to its confirmed character; an identical byte in a `LINE10`
      span is left untouched (the regression lock for the measured collision); an unmapped code
      survives unchanged; the empty-string case. *(completed: all pass, plus a mixed-span and a
      full is_cmex10_font fixture set)*
- [x] Add the module to `manifest.json`'s `provides.scripts` array (the pattern's step 4) and to
      `shared-module-extraction-for-gate-checks.md`'s "Live instances of this pattern" list.
      *(completed)*
- [x] Review the pattern file's registration descriptions against its new content: its
      `index-entries.json` `summary` field, and the literature `README.md` — which carries no row
      for this pattern file (verified at authoring time), so only the `summary` needs a
      conclusion. Record the conclusion either way. *(completed: index-entries.json's summary is
      generic and already covers a third instance without wording changes; README.md confirmed
      to carry no row for this pattern file, no edit needed)*

**Timing**: 2.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's five declared paths is the covering check — the edit changes the arity of three
in-heredoc functions whose call sites all live in the one file plus adds one importable module,
so the enumerated-dependent build the `interface` row names is exactly what that command
resolves (its measured mixed output is recorded under Decisions).

**Scope Hypothesis**: asserts the five declared paths are the complete edit set, and that
`index-entries.json`'s `line_count` drift for the pattern file is NOT commit-blocking (the
deployed-vs-source drift gate catches it at `verify-deploy.sh`, and `deploy-headless.sh`
auto-repairs the field). Confirm at HEAD by running the phase's own commit and observing no
refusal; if `line_count` turns out to block the commit, fix it in this phase rather than
deferring it to Phase 3.

**Files to modify**:
- `agent-system/extensions/literature/scripts/literature_cmex10_delimiters.py` - new shared
  module: font predicate, closed 32-slot map, span-substitution helper
- `agent-system/extensions/literature/scripts/literature-convert.sh` - font census, gate
  threading, per-span substitution in `extract_dict_mode()`, TOC-path routing, self-test fixtures
- `agent-system/extensions/literature/manifest.json` - register the module in `provides.scripts`
- `agent-system/extensions/literature/context/project/literature/patterns/shared-module-extraction-for-gate-checks.md`
  - add the new module to the "Live instances of this pattern" list
- `agent-system/extensions/literature/index-entries.json` - the pattern file's `summary` review
  conclusion, and its `line_count` (regenerated by Phase 3's redeploy)

**Verification**:
- `bash agent-system/extensions/literature/scripts/literature-convert.sh --self-test` passes,
  including the new CMEX10 and `LINE10`-collision fixtures — this is the direct source-store
  evidence, since `verify-touched.sh` resolves its suites against the deployed mirror, which
  does not yet carry this phase's edits.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over the five declared paths.
- The deployed-vs-source drift gate is NOT clean at the end of this phase and is not claimed to
  be: it is deferred by name to Phase 3's redeploy, which declares `__WHOLE_TREE__`.

---

### Phase 3: Redeploy and Acceptance Against Rendered PDFs [COMPLETED]

**Goal**: make the change live in the deployed tree and verify the repaired display-math
passages by reading them against the rendered PDF, never on a green gate alone.

**Tasks**:
- [x] `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed `.claude/**` tree
      (this also auto-repairs the pattern file's `index-entries.json` `line_count`). Every step
      below runs at or after this redeploy, since each names a deployed-tree subject. *(completed;
      the deploy landed, `RESULT=landed_verify_red` -- one unrelated fast-gate finding, see the
      summary's note on it; deployed `--self-test` re-run and confirmed green)*
- [x] Attempt to obtain the three documents the dispatch names (arXiv 2312.00990, arXiv
      1803.05316, EPTCS ACT2022.19) into a scratchpad directory. If any cannot be obtained,
      record the reason and proceed with the remainder. *(completed: all three obtained)*
- [x] Reconvert each obtainable named document plus the venema PDF through the fallback tier
      (`LITERATURE_CONVERTER=fallback`). For each, read the repaired display-math passages
      against the rendered PDF — specifically the "(A,B) tensor ( (A1,B1)+(A2,B2) )"-shaped
      display line the dispatch names — and confirm the delimiters now render as the glyphs the
      PDF actually shows. *(completed: EPTCS ACT2022.19's page 8 carries exactly this shape,
      confirmed rendered-vs-extracted correct; the other two named documents contain no CMEX10
      at all -- see `records/acceptance-verification.md`'s premise-correction section)*
- [x] Confirm the no-CMEX10 case is byte-for-byte unchanged: pick a document with no CMEX10 font
      in its font list, convert it before and after (the before-output from `git stash`-free
      comparison against the pre-change deployed copy or a saved baseline), and diff. *(completed
      on three independent real documents, not just one)*
- [x] Record acceptance evidence, including any named document that could not be obtained.
      *(completed: all three were obtainable; `records/acceptance-verification.md` instead
      records a premise correction -- two of the three named documents contain no CMEX10 font at
      all, and their NUL failures trace to an unrelated font family)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: full

**Scope Hypothesis**: asserts the redeploy is the only remaining write to the deployed tree and
that at least one of the three named documents is obtainable. Confirm by the fetch attempt
itself; if none is obtainable, the venema PDF is the acceptance subject and the gap is recorded
rather than silently substituted.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/**` tree
- `specs/912_cmex10_delimiter_glyph_normalizer/records/acceptance-verification.md` - per-document
  acceptance evidence and any unobtainable-document record

**Verification**:
- `bash .claude/scripts/verify-touched.sh` over this phase's declared paths (the scoped
  touched-path check), plus explicit deferral of the complete gate set to the orchestration
  close — this phase does not run an independent full battery.
- Every reconverted document's repaired display-math passage read against the rendered PDF and
  found correct; a green quality gate alone is explicitly not sufficient evidence.

## Testing & Validation

- [x] All 32 CMEX10 delimiter slots confirmed by rendering, with unmapped slots explicitly listed
      *(completed: none unmapped -- see `records/cmex10-slot-confirmation.md`)*
- [x] `literature-convert.sh --self-test` green, including the CMEX10 fixtures *(completed,
      confirmed against both the source store and the deployed tree)*
- [x] A same-byte-value `LINE10` span is provably left untouched (regression lock) *(completed:
      self-test fixture plus the venema PDF's exact residual-tally match to its own LINE10
      census)*
- [x] A document with no CMEX10 font converts byte-for-byte as before *(completed on three
      independent real documents -- see `records/acceptance-verification.md`)*
- [x] Repaired display-math passages read correct against the rendered PDF, per document
      *(completed for every document that actually contains CMEX10 -- EPTCS ACT2022.19 and the
      venema PDF; the other two dispatch-named documents contain no CMEX10 at all, a premise
      correction recorded in `records/acceptance-verification.md`)*

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| None of the three named PDFs obtainable | M | M | Venema PDF is the confirmed-reproducing substitute; gap recorded, not hidden |
| A slot has no faithful single character (`0x0C`/`0x0D`) | L | M | Leave unmapped and logged; the closed whitelist forbids guessing |
| Routing the TOC path to `extract_dict_mode()` changes block shape | M | L | Both extractors return `bbox`/`text`/`is_image`; `derive_toc_markdown` uses only those |
| Territory overlap with a concurrent sibling on this extension's `index-entries.json` and on `__WHOLE_TREE__` | M | H | Re-read each file immediately before editing; stage only this task's own hunks |

## Artifacts & Outputs

New shared module, font-gated call site, three registrations, a confirmed 32-slot table and an
acceptance record under `records/`, and a regenerated deployed tree.

## Rollback/Contingency

Each phase commits separately. Reverting Phase 2's commit restores the prior conversion path
exactly (the gate is additive; no existing path changes when CMEX10 is absent); a subsequent
`deploy-headless.sh` restores the deployed tree.
