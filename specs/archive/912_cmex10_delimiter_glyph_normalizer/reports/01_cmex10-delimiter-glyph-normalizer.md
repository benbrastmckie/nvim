# Research Report: Task #912

**Task**: 912 - Normalize CMEX10 extensible-delimiter glyph slots during PDF conversion
**Started**: 2026-12-26T18:00:00Z
**Completed**: 2026-12-26T18:30:00Z
**Effort**: light-to-medium (one new shared Python module + one call-site change, font-gated)
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/literature/scripts/literature-convert.sh`,
  `literature_combining_overlay.py`, `literature_quality_gate.py`, `manifest.json`
- Live corpus: `~/Projects/Literature/sources/venema_2007_algebras_and_coalgebras/` (PDF +
  already-repaired markdown, independently discovered during this research)
- Live reproduction: `literature-convert.sh --self-test`-style forced-fallback conversion of the
  venema PDF, run directly in this session
- Live PyMuPDF (`fitz` 1.27.2.3) introspection of the venema PDF's font list and per-span text
- External: CTAN fontname project's `texmext.enc` ("TeX math extension encoding"); a groff
  `devdvi` device description file for `cmex10` (`contrib/groff/font/devdvi/EX`)
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The task's own hypothesized "two uniform 16-slot banks" layout for CMEX10 is **not** how the
  font is actually encoded — confirmed wrong, slot-for-slot, against two independent external
  encoding-table sources plus one real, already-hand-repaired local document. The real layout is
  asymmetric: bank 1 (`0x00`-`0x0F`) is one full set of 8 delimiter-pair types at the smallest
  "big" size; bank 2 (`0x10`-`0x1F`) is **not** a repeat of that order — it holds only parens at
  an intermediate "Big" size (`0x10`/`0x11`), then restarts at `0x12` with the full 7-type set
  (minus bar/doublebar) at the largest "bigg" size through `0x1F`. A full corrected 32-slot
  mapping is given below.
- A second, independent, already-fixed real document was found locally
  (`~/Projects/Literature/sources/venema_2007_algebras_and_coalgebras/`) whose own conversion
  note records a hand-verified repair (`0x00/0x10/0x12 -> "("`, `0x01/0x11/0x13 -> ")"`) that
  **matches** the corrected mapping above exactly, and this task's live reconversion of that
  PDF through the current fallback tier reproduces the exact current failure mode (23 NUL bytes,
  `QUALITY GATE FAILED`), giving a concrete, reproducible local repro beyond the three
  originally-named (and no longer locally present) documents.
- **Font-gating is not just an efficiency optimization — it is a measured correctness
  requirement.** The same PDF also embeds `LINE10` (a LaTeX picture-environment line/vector
  font), which independently emits overlapping control-byte values (`0x00, 0x02, 0x0E, 0x10,
  0x11, 0x12, 0x1B`) with entirely different, non-delimiter meanings. A byte-value-only
  substitution (ignoring font) would silently corrupt `LINE10` glyphs into wrong bracket
  characters. Substitution must be scoped per-span to the span's own font name.
- Font-name matching needs two different rules depending on which PyMuPDF API is used:
  `fitz.Document.get_page_fonts()` returns subset-tag-prefixed names (e.g. `IUKJTP+CMEX10`),
  requiring a suffix/substring match; a per-span `font` field from `page.get_text("dict")`
  already strips the tag (returns the bare `CMEX10`), so exact match is safe there. Getting this
  backwards (exact-matching the tagged form) would silently disable the whole gate.
- Measured on the local repro document (86 pages): a document-level font census via
  `get_page_fonts()` costs ~0.047s, about 19x cheaper than a full `page.get_text("dict")` pass
  (~0.89s) — concrete support for the dispatch's EFFICIENCY CLASS (b) framing and for choosing
  the font-list gate over per-span font plumbing in both extraction paths.
- A related-but-separate silent-fidelity defect was found and is explicitly flagged out of
  scope: CMEX10 codepoints at or above `0x20` (observed: `0x20, 0x21, 0x50-0x5F, 0x62, 0x63,
  0x65` in the real document) extract as ordinary printable ASCII letters (e.g. `'P'`, `'Q'`,
  `'S'`) that are actually big operator/accent glyphs (`\sum`, `\int`, etc.) under a missing
  ToUnicode CMap. These are printable, so neither `control_char_count` nor `printable_ratio`
  catches them — a silent corruption the quality gate cannot see at all. Fixing this is a much
  larger mapping effort (CMEX10's full glyph complement, not just the 32 delimiter slots) and is
  not needed to clear the quality gate; recommended as a candidate follow-up task, not an
  in-scope fix here.

## Context & Scope

Task 912 asks for a font-gated CMEX10 extensible-delimiter normalizer added to the literature
extension's PDF-conversion pipeline, mirroring the existing `literature_combining_overlay.py`
shared-module pattern, so that TeX-descended PDFs whose CMEX10 glyphs extract as raw control-byte
codepoints (rather than characters, due to a missing/partial ToUnicode CMap) stop failing the
quality gate's zero-tolerance NUL check. The dispatch names three specific blocked documents
(arXiv 2312.00990, arXiv 1803.05316, EPTCS ACT2022.19) as the originally measured evidence and as
the verification target once implemented; it also resolves one open design question in advance
(font-list gate, not per-span font plumbing in both extraction paths) and leaves one open
question explicit: the remaining 28 of 32 control-byte slots (beyond the four verified
parenthesis codes) are unverified and must be "confirmed against the font before mapping them."

This research could not locate the three named PDFs on this machine (searched `~/Projects/
Literature/sources/`, `.online-ingest-staging/`, `.sources-recovered/`, and the various
`_staging_*` directories by filename, arXiv ID, and title keyword — none matched). They appear to
have existed only in whatever session produced the task's "Measured evidence," and were not
retained or committed into the Literature repo's own git history. This research instead found and
used a different, already-ingested, already-independently-repaired real document exhibiting the
identical defect (see Findings), which both confirms the defect mechanism end-to-end and supplies
independent corroboration for the slot-mapping question the dispatch leaves open. The three named
documents remain the correct final verification target once the normalizer is implemented, per
the dispatch's own instruction — this substitute document does not replace that step.

## Findings

### Codebase Patterns

- **Precedent module structure** (`agent-system/extensions/literature/scripts/
  literature_combining_overlay.py`): a small, dependency-free Python module exporting one pure
  function (`compose_combining_overlays`), imported identically by the live pipeline
  (`literature-convert.sh`'s heredoc) and by that same script's `--self-test` entry point, so
  there is exactly one definition of the logic and its regex/whitelist can never drift between
  the live path and its test. It is restricted to a **closed, explicit whitelist**
  (`_OVERLAY_BASES`) of base characters eligible for the transform — explicitly never widened to
  "any symbol," with new entries added only after a corpus-wide audit. This is the pattern to
  mirror for the new module (`literature_cmex10_delimiters.py` or similar), including the
  closed-whitelist discipline for which byte codes are trusted enough to map.
- **Where the defect actually lives**: `literature-convert.sh`'s mandatory fallback tier has two
  extraction paths. `extract_blocks_mode(page)` (uses `page.get_text("blocks")`) returns
  already-joined block text with **no font information at all** — this is the `pymupdf-fallback-
  toc` tier named in the task description, used by `derive_toc_markdown()` whenever
  `doc.get_toc()` is non-empty (confirmed live: the venema PDF has 18 TOC entries and does take
  this path). `extract_dict_mode(page)` (uses `page.get_text("dict")`) *does* carry per-span font
  metadata, but its own per-line text-building (`"".join(s["text"] for s in line["spans"])`,
  `literature-convert.sh:684-690`) already discards the span boundary before the joined text ever
  reaches `normalize_unit()`/`normalize_document()` — so even the heuristic (no-TOC) path that
  calls this function does **not** currently preserve per-character font association past
  extraction, despite having the raw span data available a few lines earlier. Any CMEX10 fix
  needs to substitute **inside** the per-span loop, before the `"".join(...)`, in both paths —
  the font-list gate decides *whether* a given document/page takes this span-aware route at all,
  not where inside the pipeline the substitution itself happens.
- **Confirmed PyMuPDF API behavior** (live-tested against the venema PDF, `fitz` 1.27.2.3):
  - `doc.get_page_fonts(pno)` returns tuples whose base-font field (index 3) carries a 6-char
    uppercase PDF-subset tag prefix, e.g. `IUKJTP+CMEX10`, `CGHXFV+CMR10`. A document-level gate
    using this API must match via substring/suffix (`"CMEX10" in name.upper()`), never exact
    equality.
  - A per-span `font` field from `page.get_text("dict")` already returns the bare, untagged name
    (`CMEX10`, `LINE10`) — exact-equality matching is correct and safe there.
  - A single document can embed **more than one subset instance** of the same font: the venema
    PDF carries two distinct CMEX10 subset objects (`IUKJTP+CMEX10` and `XDAAAA+CMEX10`). A gate
    must treat "any tagged instance matches," not assume exactly one.
  - Cost measured on an 86-page document: `get_page_fonts()` looped over every page = 0.047s;
    a full `page.get_text("dict")` pass over every page = 0.895s (~19x more expensive). This
    directly substantiates the dispatch's EFFICIENCY CLASS (b) framing for the chosen font-list-
    gate design over the two rejected alternatives (per-span font plumbing in both paths, or
    span-level normalization unconditionally in both paths).
- **`literature_quality_gate.py` precision**: `control_char_count()` counts **only** literal NUL
  (`\x00`) — none of the other three codepoints the dispatch names (`U+0001`, `U+0010`,
  `U+0011`) trip this zero-tolerance check by themselves. Those three (and any other non-NUL
  control byte) instead count toward `printable_ratio()`'s **ratio-based** floor (0.85), which
  tolerates up to ~15% non-printable content document-wide — deliberately, per that function's
  own docstring, because roughly half the real corpus legitimately uses low-range `Cc` codepoints
  as a benign math-glyph substitute already. Practical implication for verification: the current
  gate failures on the three named documents (44/43/7 "NULs") are driven specifically by the
  `U+0000` occurrences; eliminating only `U+0000` would already clear the zero-tolerance check,
  but the task's actual goal (correct delimiter rendering, not just a passing gate) still calls
  for normalizing all four — and, per the findings below, all 32 — slots.
- **Manifest wiring**: `agent-system/extensions/literature/manifest.json`'s `scripts` array lists
  every script/module filename flatly (no subdirectory grouping beyond the literal `tests/`
  prefix already present for test files); `literature_combining_overlay.py` and `literature_
  quality_gate.py` are both listed there. The new module's filename must be added to this same
  array — this is the entire manifest change needed, matching the dispatch's declared
  `FILE_SCOPE`.
- **No existing repair automation**: `literature-repair-combining.sh` exists for the sibling
  combining-mark defect, but no analogous CMEX10/control-byte repair script exists anywhere in
  either this repo or the Literature repo (`grep -rl "CMEX\|cmex"` across both scripts trees
  returned nothing beyond this task's own description and TODO.md entries). The venema document's
  repair (see below) was a one-off manual edit applied before that document's single bulk-
  ingestion commit, not something a reusable script performed.

### External Resources

- **CTAN fontname project, `texmext.enc`** ("TeX math extension encoding", `B.9` of
  `mirrors.mit.edu/CTAN/info/fontname/html/texmext.html`) gives a full glyph-name table for codes
  `0x00`-`0x1F`:

  | Code | Glyph | | Code | Glyph |
  |---|---|---|---|---|
  | `0x00` | `parenleftbig` | | `0x10` | `parenleftBig` |
  | `0x01` | `parenrightbig` | | `0x11` | `parenrightBig` |
  | `0x02` | `bracketleftbig` | | `0x12` | `parenleftbigg` |
  | `0x03` | `bracketrightbig` | | `0x13` | `parenrightbigg` |
  | `0x04` | `floorleftbig` | | `0x14` | `bracketleftbigg` |
  | `0x05` | `floorrightbig` | | `0x15` | `bracketrightbigg` |
  | `0x06` | `ceilingleftbig` | | `0x16` | `floorleftbigg` |
  | `0x07` | `ceilingrightbig` | | `0x17` | `floorrightbigg` |
  | `0x08` | `braceleftbig` | | `0x18` | `ceilingleftbigg` |
  | `0x09` | `bracerightbig` | | `0x19` | `ceilingrightbigg` |
  | `0x0A` | `angbracketleftbig` | | `0x1A` | `braceleftbigg` |
  | `0x0B` | `angbracketrightbig` | | `0x1B` | `bracerightbigg` |
  | `0x0C` | `vextendsingle` | | `0x1C` | `angbracketleftbigg` |
  | `0x0D` | `vextenddouble` | | `0x1D` | `angbracketrightbigg` |
  | `0x0E` | `slashbig` | | `0x1E` | `slashbigg` |
  | `0x0F` | `backslashbig` | | `0x1F` | `backslashbigg` |

- **groff `devdvi` device font description for `cmex10`** (`web.mit.edu/freebsd/head/contrib/
  groff/font/devdvi/EX`, a second, independently-authored source) agrees on shape-per-code using a
  different naming scheme (numeric size suffixes `0`/`1`/`2` instead of `big`/`Big`/`bigg`):
  `0x00 parenleft0` ... `0x0F backslash0`, `0x10 parenleft1`, `0x11 parenright1`, `0x12
  parenleft2`, `0x13 parenright2`, `0x14 bracketleft2` ... `0x1F backslash2`. Every shape
  assignment matches the texmext table above exactly, code-for-code; only the naming convention
  differs.
- **Both sources agree, and contradict the dispatch's own stated hypothesis, at exactly the
  point the dispatch itself flagged as unverified**: the dispatch describes bank 2 (`0x10`-
  `0x1F`) as a literal repeat of bank 1's order (`( ) [ ] floor-left floor-right ceil-left ceil-
  right { } angle-left angle-right bar doublebar slash backslash`), which would put a bracket at
  `0x12`/`0x13`. Both external sources instead show `0x12`/`0x13` as a **second pair of parens**
  (at the largest "bigg" size) — bank 2 has no bracket-at-"Big"-size slot at all; it jumps from
  two intermediate-size paren slots (`0x10`/`0x11`) straight to the full remaining 7-type set at
  the largest size (`0x12`-`0x1F`), omitting a separate bar/doublebar slot at that size
  entirely (14 slots = 7 pairs exactly fills `0x12`-`0x1F`).
- **Independent real-document corroboration, found locally**: `~/Projects/Literature/sources/
  venema_2007_algebras_and_coalgebras/` (Yde Venema, "Algebras and Coalgebras," *Handbook of
  Modal Logic*, 2007) is already ingested with its own conversion note stating: *"That PDF's
  ToUnicode CMap does not map the CMEX10 size-graded math delimiters, so 75 delimiter glyphs
  extracted as control characters. A determinate, context-verified repair was applied post-
  conversion: `0x00`/`0x10`/`0x12` -> `(` and `0x01`/`0x11`/`0x13` -> `)` ... and `0x02`/`0x0E`/
  `0x1B` were deleted (LaTeX picture-environment line and vector glyphs)."* This independently-
  verified real repair matches the two external sources' shape assignment for every one of the
  six codes it covers (`0x00/0x01` size-1 parens, `0x10/0x11` size-2 parens per the task's own
  verified evidence, and `0x12/0x13` size-3 parens per the external tables) — three independent
  lines of evidence now agree on these six codes.
- **This research reproduced the exact current defect live**, in this session, against the
  venema PDF (which is still available locally, unlike the three originally-named documents):
  ```
  LITERATURE_CONVERTER=fallback literature-convert.sh \
    Venema_2007_Algebras_and_Coalgebras.pdf <out-dir>
  -> [convert] Engine used: pymupdf-fallback-toc
  -> [convert] QUALITY GATE FAILED (pymupdf-fallback-toc): ... control-character: 23 NUL
     byte(s) (\x00) found ...
  ```
  The `.rejected` sibling's own control-byte tally (`{0x0:23, 0x11:13, 0x12:13, 0x10:11, 0x2:8,
  0x1:7, 0x1b:4, 0x13:2, 0xe:1}`) matches exactly the union of CMEX10's codes (`0x00,0x01,0x10,
  0x11,0x12,0x13`) and LINE10's codes (`0x00,0x02,0x0E,0x10,0x11,0x12,0x1B`) found via direct
  per-span font introspection of the same PDF — confirming both the defect mechanism and the
  font-overlap hazard (see next bullet) mechanically, not just by inference from the conversion
  note's prose.
  Separately, running the same PDF through the **primary** tier (`LITERATURE_CONVERTER=auto`,
  `pymupdf4llm`) produced **zero** control-character findings — it failed only on the unrelated,
  already-out-of-scope sentence-boundary-glue check. This confirms the CMEX10 defect is specific
  to the fallback tier's `page.get_text("blocks")` path, exactly as the dispatch states, and is
  not a general PDF-text-layer problem.
- **Measured font-overlap hazard (the reason font-gating is a correctness requirement, not only
  an efficiency choice)**: per-span font introspection of the venema PDF found that `LINE10` (a
  distinct LaTeX picture-environment line/vector-drawing font, also PDF-subset-tagged, e.g.
  `EWMTAA+LINE10`) emits its own control-byte codepoints in the exact same `0x00`-`0x1F` range:
  `{0x00: 16, 0x02: 8, 0x0E: 1, 0x10: 8, 0x11: 10, 0x12: 11, 0x1B: 4}`. Four of these byte values
  (`0x00, 0x10, 0x11, 0x12`) are **also** CMEX10 delimiter codes, but mean something entirely
  different for `LINE10` (line/vector drawing primitives, correctly deleted rather than mapped to
  a bracket per the venema conversion note). A substitution keyed on byte value alone, without
  checking the span's own font, would silently turn `LINE10` glyphs into wrong parentheses. The
  document also embeds other related LaTeX "symbol" METAFONT fonts (`LASY10`, `LASY8`,
  `LCIRCLE10`) that were not observed emitting control bytes in this document but are
  structurally the same risk class and are explicitly **not** included in this task's scope
  (CMEX10 only, per the task title and description) — flagged below as a related-but-separate
  observation, mirroring the dispatch's own existing "Related but separate gate observation" note
  about sentence-boundary-glue.
- **Related-but-separate, out-of-scope silent-fidelity finding**: CMEX10 codepoints `>= 0x20`
  (observed in the venema PDF's CMEX10 spans: `0x20` (space, 120 occurrences — likely genuine
  inter-glyph spacing, not corruption), `0x21, 0x50-0x5F` (`P,Q,S,T,U,V,W,X,Y`), `0x5B, 0x5E,
  0x5F, 0x60, 0x62, 0x63, 0x65` (`[,^,_,`,b,c,e`)) extract as ordinary printable ASCII letters.
  These are real big-operator/accent/radical glyphs (CMEX10's non-delimiter complement — sums,
  integrals, radicals, etc.) misread as literal Latin letters under a missing ToUnicode CMap.
  Because they are printable, **neither `control_char_count` nor `printable_ratio` can detect
  this** — it is a silent corruption the current gate is structurally blind to. Confirming and
  mapping CMEX10's full non-delimiter glyph complement is a substantially larger effort than the
  32-slot delimiter range this task scopes, and does not block the quality gate; recommended as a
  candidate follow-up task rather than folded into this one.

### Generated/Derived Companion Surfaces

None identified. `manifest.json`'s `scripts` array (declared in the dispatch's own `FILE_SCOPE`)
is hand-maintained, not generated from another source — adding the new module's filename there is
a direct edit, not a regeneration target. No other companion surface (doc index, context
line-count table, routing table) is coupled to this file set.

## Decisions

- **Use the corrected 32-slot mapping below, not the dispatch's hypothesized literal "repeat
  bank 1 at bank 2" layout.** The hypothesis was explicitly marked unverified by the dispatch
  itself ("only the four parenthesis slots were verified by rendering, so confirm the remaining
  28 against the font before mapping them"); two independent external sources plus one
  independently-verified real document agree with each other and contradict the hypothesis at
  `0x12`/`0x13` (parens, not brackets) and by extension the rest of bank 2's layout.
- **Treat the four codes the task's own rendering already verified (`0x00, 0x01, 0x10, 0x11`) as
  highest confidence; treat `0x12`/`0x13` as corroborated-by-three-independent-sources; treat the
  remaining 22 slots (`0x02`-`0x0F`, `0x14`-`0x1F`) as corroborated-by-two-independent-external-
  sources only** — not yet independently rendered against any of this task's own target
  documents. This is a genuine, stated confidence gradient, not a uniform "fully verified" table;
  see Recommendations for how the plan/implementation phase should close it.
- **The substitution must be scoped to the exact span's own font name, matched against `CMEX10`
  specifically** (after stripping/ignoring any PDF-subset tag prefix) — never a blanket "any
  control byte in a CMEX10-bearing document" rule. This is now a measured finding (the `LINE10`
  overlap), not only a design-safety margin inherited from the combining-overlay precedent.
- **Font-name matching needs two different rules** depending on call site: substring/suffix match
  against `doc.get_page_fonts()`'s tagged names for the document-level gate; exact match against
  `page.get_text("dict")`'s already-untagged per-span `font` field for the substitution itself.
- **The CMEX10 codepoints `>= 0x20` are out of scope for this task** and should not be folded
  into the delimiter mapping — they are a structurally different, larger problem (see Findings).

## Recommendations

1. **New shared module** `literature_cmex10_delimiters.py` (naming to match the existing
   `literature_<defect>_overlay.py`/`literature_quality_gate.py` convention), beside `literature_
   combining_overlay.py`, exporting: a font-name predicate (handles the tag-prefix stripping), a
   closed `CMEX10_GLYPH_MAP` keyed by the 32 slot codes using the corrected mapping from Findings
   (not the dispatch's literal hypothesis), and a span-substitution helper. Mirror the precedent's
   closed-whitelist discipline: any CMEX10 control byte **not** in the map should be left
   unsubstituted and logged, never guessed.
2. **Call site**: add a cheap, once-per-document font census (`doc.get_page_fonts(pno)` looped
   over all pages, matched via `"CMEX10" in name.upper()`) at the point `try_pymupdf_fallback()`
   decides between `derive_toc_markdown()`/`derive_heuristic_markdown()`, or inside
   `derive_toc_markdown()` itself before its per-page loop. When CMEX10 is present, route pages
   through `extract_dict_mode()` (span-aware) instead of `extract_blocks_mode()`, applying the
   new module's substitution inside the per-span loop *before* the existing `"".join(...)` that
   currently discards span/font boundaries in both `extract_dict_mode()` and the no-TOC heuristic
   path. When absent, behavior is byte-for-byte unchanged (the dispatch's own stated acceptance
   criterion).
3. **Before landing the full 32-slot table**, spot-check at least `0x02`/`0x03` (bracket) and one
   of the two ambiguous codes (`0x0C`/`0x0D`, named `vextendsingle`/`vextenddouble` by one source
   — possibly extensible-recipe pieces rather than standalone displayable glyphs) by rendering
   against one of the three documents named in the dispatch, once a copy is available, per the
   dispatch's own verification instruction. If none of the three documents can be located, the
   venema PDF (still available locally) is a suitable substitute for this specific spot-check,
   though the three named documents remain the correct final acceptance-verification target.
   Landing only the four-plus-two highest-confidence codes (`0x00/0x01/0x10/0x11/0x12/0x13`)
   first, with the remaining 22 slots following once spot-checked, is a reasonable incremental
   alternative if the planner prefers to de-risk the lower-confidence codes separately.
4. **Manifest**: add the new module's filename to `agent-system/extensions/literature/
   manifest.json`'s `scripts` array, alongside the existing `literature_combining_overlay.py`
   entry.
5. **Self-test fixtures**: extend `literature-convert.sh`'s existing `--self-test` heredoc (the
   same entry point the combining-overlay and quality-gate fixtures already share) with fixtures
   for the new module — at minimum: a CMEX10-font span containing each of the four task-verified
   codes resolves to the correct bracket character; a same-byte-value `LINE10`-font span is left
   untouched by the CMEX10 substitution (the regression lock for the measured font-overlap
   hazard); and a document with no CMEX10 font in its font list converts byte-for-byte identically
   to its pre-change output.
6. **Verification**: reconvert the three originally-named documents once located (or re-ingested)
   and read the repaired display-math passages against the rendered PDF, exactly as the dispatch
   specifies — a green quality gate alone is not sufficient evidence, especially given `control_
   char_count`'s NUL-only scope noted in Findings.
7. **Recommended follow-up task (not in this task's scope)**: a separate investigation into
   CMEX10's non-delimiter glyph complement (the `>= 0x20` silent-corruption finding above), since
   the current quality gate cannot detect it at all and it may affect other already-ingested
   CMEX10-bearing documents beyond the three named here.

## Risks & Mitigations

- **Risk**: trusting the corrected 32-slot table as fully verified when 22 of its 32 entries are
  corroborated only by external documentation and one unrelated real document, not by rendering
  against this task's own named target PDFs.
  **Mitigation**: Recommendation 3's spot-check step; the Decisions section's explicit confidence
  gradient should be carried into the plan so the implementer does not treat the whole table as
  equally certain.
- **Risk**: a future document embeds CMEX10 at a different design size (e.g. `cmex9`/`cmex7`,
  used by TeX for nested subscripts/superscripts) whose PDF font name does not contain the literal
  substring `CMEX10`, silently bypassing the gate.
  **Mitigation**: scope this task's gate to `CMEX10` exactly as named, per the task's own title;
  note the sibling-font-size possibility in the new module's own documentation (mirroring how the
  combining-overlay module documents its whitelist as closed-but-extensible) so a future similar
  report is easy to locate and extend from.
- **Risk**: the font-overlap hazard observed here (`LINE10`) generalizes to other LaTeX "symbol"
  METAFONT fonts not yet observed emitting control bytes (`LASY10`, `LCIRCLE10`, etc.), and a
  future document could expose one.
  **Mitigation**: the per-span font-exact-match design already handles this correctly by
  construction (only spans whose font is exactly `CMEX10` are substituted); no additional code
  change is needed, but the self-test fixture in Recommendation 5 should be read as a regression
  lock for this class of hazard generally, not only for the one font (`LINE10`) actually observed.
- **Risk**: none of the three originally-named documents could be located on this machine for
  final acceptance verification.
  **Mitigation**: flagged explicitly in Context & Scope and Recommendation 6; the venema PDF
  substitutes for mechanism-level verification in this research, but final acceptance per the
  dispatch's own instruction still requires the three named documents (or a documented reason they
  are unavailable, for the planning/implementation phase to resolve, e.g. re-fetching from arXiv).

## Context Extension Recommendations

- **Topic**: font-gated, per-span glyph substitution for a broken/missing ToUnicode CMap
  (general pattern, not CMEX10-specific).
- **Gap**: `context/guides/literature-organization.md`'s "Converter Tier Selection" section
  (already referenced by `literature-convert.sh`'s own remedy messages) documents engine-tier
  selection but has no section on the font-gate pattern this task introduces, nor on the measured
  PyMuPDF API detail (tag-prefix stripping, per-page-fonts cost) that a future similar fix (e.g.
  for a different math-extension font family) would need to rediscover from scratch.
- **Recommendation**: after implementation, add a short subsection to that guide (or a new
  `context/project/literature/patterns/font-gated-glyph-substitution.md`) capturing: the tag-
  prefix-stripping distinction between `get_page_fonts()` and per-span `font`, the measured
  ~19x cost ratio, and the font-overlap hazard this research measured — so the next font-encoding
  defect in this pipeline starts from this task's findings rather than re-deriving them.

## Appendix

### Search queries / commands used

- Codebase: `grep -rn "get_fonts\|CMEX\|cmex\|get_font\b" agent-system/ specs/`
- Local corpus: `grep -rl "2312.00990\|1803.05316\|ACT2022.19\|CMEX10\|cmex10" ~/Projects/
  Literature --include="*.md" --include="*.json" --include="*.jsonl"`
- Live PyMuPDF introspection (font census, per-span font/codepoint tabulation, timing
  comparison) run directly in this session against `~/Projects/Literature/sources/
  venema_2007_algebras_and_coalgebras/Venema_2007_Algebras_and_Coalgebras.pdf`
- Live reproduction: `LITERATURE_CONVERTER=fallback` and `LITERATURE_CONVERTER=auto` runs of
  `agent-system/extensions/literature/scripts/literature-convert.sh` against the same PDF
- Web: CTAN fontname project `texmext.html` (`B.9`); groff `devdvi` `EX` font description file

### References

- `agent-system/extensions/literature/scripts/literature-convert.sh` (extraction paths,
  `run_quality_gate`, exit-code contract)
- `agent-system/extensions/literature/scripts/literature_combining_overlay.py` (precedent module
  structure and closed-whitelist discipline)
- `agent-system/extensions/literature/scripts/literature_quality_gate.py`
  (`control_char_count`/`printable_ratio` exact scope)
- `agent-system/extensions/literature/manifest.json` (`scripts` array)
- `~/Projects/Literature/index.json` (venema conversion_note, line ~231837)
- `~/Projects/Literature/sources/venema_2007_algebras_and_coalgebras/
  venema_2007_algebras_and_coalgebras.md` (conversion note, lines 8-17)
- `https://mirrors.mit.edu/CTAN/info/fontname/html/texmext.html`
- `https://web.mit.edu/freebsd/head/contrib/groff/font/devdvi/EX`
