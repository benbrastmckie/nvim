"""literature_cmex10_delimiters.py - shared CMEX10 extensible-delimiter
glyph normalizer.

TeX-descended PDFs size-grade extensible math delimiters (parentheses,
brackets, braces, floor/ceiling, angle brackets, vertical bars, slashes)
using the CMEX10 font, whose glyphs occupy control-byte codepoints
`U+0000`-`U+001F` rather than ordinary characters. When a PDF's ToUnicode
CMap does not map these codes (the common case for this corpus), PyMuPDF
extracts them as raw control-byte codepoints instead of characters. A
display line reading "(A,B) tensor ( (A1,B1)+(A2,B2) )" extracts with those
glyph bytes standing in for the outer parentheses, and the NUL-byte
occurrences among them trip the quality gate's zero-tolerance
`control_char_count` check outright.

This module is imported (never duplicated) by both `literature-convert.sh`
(the live conversion pipeline) and its own fixture self-test, so the
32-slot map and the font-matching rules can never silently drift between
the two.

**Font-gating is a measured correctness requirement, not an efficiency
optimization.** The same corpus's `LINE10` font (a LaTeX picture-environment
line/vector-drawing font) independently emits several of the IDENTICAL
byte values (`0x00, 0x02, 0x0E, 0x10, 0x11, 0x12, 0x1B`) with entirely
different, non-delimiter meanings. A substitution keyed on byte value
alone, ignoring the span's own font, would silently turn `LINE10` glyphs
into wrong bracket characters. Substitution must be scoped to the exact
span's own font name.

**Two different font-name matching rules are needed depending on call
site**: `fitz.Document.get_page_fonts()` returns a PDF-subset-tag-prefixed
base-font name (e.g. `IUKJTP+CMEX10`) -- a document may embed more than one
subset instance of the same font, so a document-level census must match
via substring (`is_cmex10_font`), never exact equality. A per-span `font`
field from `page.get_text("dict")` is already untagged (bare `CMEX10`) --
exact-equality matching is correct and safe there
(`substitute_cmex10_span`).

**Closed whitelist, not a blanket rule**: `CMEX10_DELIMITER_MAP` covers
exactly the 32 codes `0x00`-`0x1F`, confirmed by directly rendering
`cmex10.pfb` (resolved via `kpsewhich`) through `pdftex` and reading each
labelled glyph -- see
`specs/912_cmex10_delimiter_glyph_normalizer/records/cmex10-slot-confirmation.md`
for the full per-slot evidence and the two independently authored external
sources (CTAN fontname project's `texmext.enc`; a groff `devdvi` `cmex10`
device-font description) it was cross-checked against. A code outside this
map is left unsubstituted, never guessed, mirroring the precedent
`literature_combining_overlay.py` module's own closed-whitelist discipline.
CMEX10 codepoints `>= 0x20` (the font's non-delimiter glyph complement --
big operators, accents, radicals) are explicitly out of scope for this
module; see the research report for why the quality gate cannot detect
that defect at all.
"""

# Bank 1 (0x00-0x0F, "big" size): one full 8-pair set -- 7 bracket-shape
# pairs plus one bar pair (single codes 0x0C/0x0D, not a left/right pair)
# plus one slash pair. Bank 2 (0x10-0x1F) is asymmetric, NOT a repeat of
# bank 1's order: 0x10/0x11 are parens only, at an intermediate "Big" size;
# 0x12-0x1F restarts with the full remaining 7-type set (everything except
# bar/double-bar) at the largest "bigg" size. Every one of the 32 codes
# resolved to a single faithful Unicode character during rendering --
# U+230A/U+230B (left/right floor), U+2308/U+2309 (left/right ceiling), and
# U+27E8/U+27E9 (mathematical left/right angle bracket) for the three
# shapes with no ASCII equivalent; U+2016 (double vertical line) for the
# 0x0D "vextenddouble" slot, which rendered as a complete, full-height
# double-bar glyph despite the research report's conservative hedge that it
# might be an extensible-recipe piece rather than a standalone glyph.
CMEX10_DELIMITER_MAP = {
    0x00: "(", 0x01: ")", 0x02: "[", 0x03: "]",
    0x04: "\u230A", 0x05: "\u230B", 0x06: "\u2308", 0x07: "\u2309",
    0x08: "{", 0x09: "}", 0x0A: "\u27E8", 0x0B: "\u27E9",
    0x0C: "|", 0x0D: "\u2016", 0x0E: "/", 0x0F: "\\",
    0x10: "(", 0x11: ")",
    0x12: "(", 0x13: ")", 0x14: "[", 0x15: "]",
    0x16: "\u230A", 0x17: "\u230B", 0x18: "\u2308", 0x19: "\u2309",
    0x1A: "{", 0x1B: "}", 0x1C: "\u27E8", 0x1D: "\u27E9",
    0x1E: "/", 0x1F: "\\",
}


def is_cmex10_font(name):
    """True if `name` names a CMEX10 font instance, matched as a
    case-insensitive SUBSTRING. Use this for a document-level census via
    `doc.get_page_fonts()`, whose base-font field carries a PDF-subset tag
    prefix (e.g. "IUKJTP+CMEX10") -- a document may embed more than one
    subset instance, so substring matching (never exact equality) is
    required here. Never use this for a per-span `font` field; use an exact
    match against "CMEX10" instead (see `substitute_cmex10_span`), since
    that field is already untagged and an exact match is both correct and
    cheaper."""
    return bool(name) and "CMEX10" in name.upper()


def substitute_cmex10_span(text, font_name):
    """Substitute each CMEX10 control-byte delimiter code in `text` with its
    confirmed Unicode character, but ONLY when `font_name` is EXACTLY
    "CMEX10" -- never a byte-value-only substitution. This is a measured
    correctness requirement: the same corpus's LINE10 font independently
    emits several of the identical byte values with unrelated,
    non-delimiter meanings (see this module's own docstring), so
    substituting by byte value alone would silently corrupt LINE10 glyphs.
    `font_name` here is expected to be the already-untagged per-span `font`
    field from `page.get_text("dict")` (never the PDF-subset-tagged name
    from `get_page_fonts()` -- see `is_cmex10_font` for that call site's own
    substring-matching rule). A code with no entry in
    `CMEX10_DELIMITER_MAP` is left unsubstituted in place, never guessed."""
    if font_name != "CMEX10":
        return text
    return "".join(CMEX10_DELIMITER_MAP.get(ord(ch), ch) for ch in text)
