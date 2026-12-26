# Implementation Summary: Task #912

- **Task**: 912 - Normalize CMEX10 extensible-delimiter glyph slots during PDF conversion
- **Status**: [COMPLETED]
- **Started**: 2026-12-26T19:24:54Z
- **Completed**: 2026-12-26T19:49:00Z
- **Effort**: ~2 hours
- **Dependencies**: None
- **Artifacts**: plans/01_cmex10-delimiter-glyph-normalizer.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a font-gated CMEX10 extensible-delimiter glyph normalizer to the literature extension's
PDF-conversion fallback tier. All 32 delimiter slots (`0x00`-`0x1F`) were confirmed by directly
rendering `cmex10.pfb` through `pdftex` and reading each labelled glyph, then landed as a new
shared module (`literature_cmex10_delimiters.py`) mirroring the existing
`literature_combining_overlay.py` pattern, font-gated via a cheap document-level census so a
document with no CMEX10 font pays no extra cost and converts byte-for-byte unchanged. Verified
against the deployed tree by obtaining the three documents the originating dispatch named and
reading the repaired display-math passages against the rendered PDF.

## What Changed

- `agent-system/extensions/literature/scripts/literature_cmex10_delimiters.py` — new module:
  `is_cmex10_font()` (tag-prefix-tolerant substring predicate), the closed 32-slot
  `CMEX10_DELIMITER_MAP`, and `substitute_cmex10_span()` (exact-match per-span substitution).
- `agent-system/extensions/literature/scripts/literature-convert.sh` — imports the new module;
  adds `document_has_cmex10(doc)` (one `get_page_fonts()` census per document); threads the
  font-gate result through `try_pymupdf_fallback()` into `derive_toc_markdown()` and
  `derive_heuristic_markdown()`; applies the substitution inside `extract_dict_mode()`'s per-span
  loop before the span-boundary-discarding join; routes `derive_toc_markdown()` through
  `extract_dict_mode()` instead of `extract_blocks_mode()` only when the gate fires; adds 30+
  `--self-test` fixtures covering representative confirmed codes, the measured `LINE10`
  byte-collision regression lock, an out-of-range unmapped code, the empty-string case, and the
  font predicate.
- `agent-system/extensions/literature/manifest.json` — registers the new module in
  `provides.scripts`.
- `agent-system/extensions/literature/context/project/literature/patterns/shared-module-extraction-for-gate-checks.md`
  — adds the new module to the "Live instances of this pattern" list.
- `agent-system/extensions/literature/index-entries.json` — `line_count` regenerated for the
  pattern file by the redeploy's auto-repair.
- `specs/912_cmex10_delimiter_glyph_normalizer/records/cmex10-slot-confirmation.md` — the
  confirmed 32-slot table and per-slot rendered evidence.
- `specs/912_cmex10_delimiter_glyph_normalizer/records/acceptance-verification.md` — per-document
  acceptance evidence, including a correction to the dispatch's own recorded premise (see
  Decisions).

## Decisions

- All 32 slots were confirmed mappable by direct rendering, including `0x0C`/`0x0D`
  (`vextendsingle`/`vextenddouble`), which the research report had conservatively flagged as
  possibly non-standalone glyphs — rendering showed both as complete, full-height single/double
  vertical-bar glyphs, so neither was left unmapped.
- `extract_dict_mode()` and `derive_toc_markdown()`/`derive_heuristic_markdown()` all gained a
  `has_cmex10` parameter (three functions' arity changed) so a no-CMEX10 document never even
  calls the substitution function, rather than relying on the substitution function's own
  internal font check as the sole cost-avoidance mechanism.
- **Premise correction**: the dispatch's "Measured evidence" attributed all three named
  documents' NUL-byte failures to CMEX10. A full-document font census found this true for only
  one of the three (EPTCS ACT2022.19, the document the dispatch's own rendering evidence and
  quoted example came from). The other two (arXiv 2312.00990, arXiv 1803.05316) contain no
  CMEX10 font at all; their NUL bytes trace entirely to an unrelated font (`txexs`, part of the
  `txfonts` LaTeX package) and are explicitly out of this task's scope. This is recorded in full
  in `records/acceptance-verification.md` rather than silently corrected.

## Plan Deviations

- None (implementation followed the plan's three phases as written; the one substantive
  deviation from the ORIGINATING DISPATCH's premise — not the plan, which already anticipated and
  phased this correctly — is the font-mismatch finding above).

## Verification

- Build: N/A
- Tests: `literature-convert.sh --self-test` passes (source store and deployed tree); all 46
  `test-manifest-scripts-sync.sh` cases pass post-commit; `verify-touched.sh`'s scoped Phase
  2/Phase 3 runs passed every resolved suite (zero new failures).
- Files verified: Yes

## Impacts

- TeX-descended PDFs whose CMEX10 glyphs extract as raw control-byte codepoints (rather than
  characters) now convert cleanly through the quality gate's NUL-byte check, when CMEX10 is the
  actual cause.
- A document with no CMEX10 font is provably unaffected (byte-for-byte identical output,
  confirmed on three independent real documents).
- Surfaced a distinct, unrelated font-encoding defect (`txfonts`' NUL-byte emission) affecting at
  least two real corpus documents, recommended as a candidate follow-up (see the research
  report's own prior recommendation plus this task's new finding).

## Follow-ups

- A follow-up task could extend this same font-gated pattern to the `txfonts` family (`txexs`,
  `txsyb`, `txsyc`) now that two real documents are confirmed affected by it.
- The research report's separately-flagged, out-of-scope finding stands: CMEX10 codepoints
  `>= 0x20` (the font's non-delimiter glyph complement) silently corrupt to printable ASCII
  letters under the same missing ToUnicode CMap, undetectable by the current quality gate.
- The dispatch's own separately-flagged sentence-boundary-glue false-positive on bibliography
  text remains open and unaddressed here, as declared out of scope.

## References

- `specs/912_cmex10_delimiter_glyph_normalizer/plans/01_cmex10-delimiter-glyph-normalizer.md`
- `specs/912_cmex10_delimiter_glyph_normalizer/reports/01_cmex10-delimiter-glyph-normalizer.md`
- `specs/912_cmex10_delimiter_glyph_normalizer/records/cmex10-slot-confirmation.md`
- `specs/912_cmex10_delimiter_glyph_normalizer/records/acceptance-verification.md`
