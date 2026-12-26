# CMEX10 32-Slot Delimiter Confirmation

## Method

`kpsewhich cmex10.pfb`/`cmex10.tfm` resolved the authoritative font under TeX Live 2025
(`/nix/store/6fp8ac9ad72i53nf3l21gfgy690v1fly-texlive-combined-full-2025-final-texmfdist/fonts/`).
A one-off plain-TeX source (scratchpad-only, not committed) loaded `cmex10` directly via
`\font\bigcmex=cmex10 at 24pt` and placed each of the 32 codes `0x00`-`0x1F` as `\bigcmex\char<N>`
on its own labelled line, compiled with `pdftex` (no LaTeX macro layer, no ToUnicode CMap
involved — this bypasses the exact defect under investigation and renders the glyph shapes
directly from the font program). The resulting 3-page PDF was rasterized with `pdftoppm -r 200`
and every one of the 32 rendered glyphs was read directly by viewing the resulting PNG pages,
including two closer crops around `0x0A`-`0x0E` to confirm the angle-bracket and vertical-bar
shapes unambiguously. All four codes the dispatch had already verified (`0x00, 0x01, 0x10,
0x11`) were re-rendered as part of this same pass — the control that the rendering harness
itself reads slots correctly — and reproduced exactly the dispatch's own stated shapes (left
paren, right paren, at two different sizes).

## Result

All 32 codes were rendered and read directly. Every one matches, shape-for-shape, both the CTAN
`texmext.enc` glyph-name table and the groff `devdvi` `cmex10` device-font description the
research report cited (two independently-authored sources that already agreed with each other
before this rendering pass). No slot disagrees with either source. The research report's
corrected bank-2 layout (parens at `0x12`/`0x13`, not a repeated bracket) is confirmed by direct
rendering, not only by the two external sources and the venema document's prior hand-repair.

| Code | Rendered shape | Substitution | Confidence basis |
|---|---|---|---|
| `0x00` | `(` | `(` | Rendered (dispatch's own prior evidence, re-confirmed) |
| `0x01` | `)` | `)` | Rendered (dispatch's own prior evidence, re-confirmed) |
| `0x02` | `[` | `[` | Rendered this pass |
| `0x03` | `]` | `]` | Rendered this pass |
| `0x04` | left floor | `⌊` (U+230A) | Rendered this pass |
| `0x05` | right floor | `⌋` (U+230B) | Rendered this pass |
| `0x06` | left ceiling | `⌈` (U+2308) | Rendered this pass |
| `0x07` | right ceiling | `⌉` (U+2309) | Rendered this pass |
| `0x08` | `{` | `{` | Rendered this pass |
| `0x09` | `}` | `}` | Rendered this pass |
| `0x0A` | left angle bracket (curved vertex, non-ASCII) | `⟨` (U+27E8) | Rendered this pass |
| `0x0B` | right angle bracket (curved vertex, non-ASCII) | `⟩` (U+27E9) | Rendered this pass |
| `0x0C` | single vertical bar, full glyph height at this size | `\|` (U+007C) | Rendered this pass (see note below) |
| `0x0D` | two closely-spaced vertical bars, same height | `‖` (U+2016) | Rendered this pass (see note below) |
| `0x0E` | forward slash | `/` (U+002F) | Rendered this pass |
| `0x0F` | backslash | `\` (U+005C) | Rendered this pass |
| `0x10` | `(`, intermediate size | `(` | Rendered (dispatch's own prior evidence, re-confirmed) |
| `0x11` | `)`, intermediate size | `)` | Rendered (dispatch's own prior evidence, re-confirmed) |
| `0x12` | `(`, largest size | `(` | Rendered this pass |
| `0x13` | `)`, largest size | `)` | Rendered this pass |
| `0x14` | `[`, largest size | `[` | Rendered this pass |
| `0x15` | `]`, largest size | `]` | Rendered this pass |
| `0x16` | left floor, largest size | `⌊` | Rendered this pass |
| `0x17` | right floor, largest size | `⌋` | Rendered this pass |
| `0x18` | left ceiling, largest size | `⌈` | Rendered this pass |
| `0x19` | right ceiling, largest size | `⌉` | Rendered this pass |
| `0x1A` | `{`, largest size | `{` | Rendered this pass |
| `0x1B` | `}`, largest size | `}` | Rendered this pass |
| `0x1C` | left angle bracket, largest size | `⟨` | Rendered this pass |
| `0x1D` | right angle bracket, largest size | `⟩` | Rendered this pass |
| `0x1E` | forward slash, largest size | `/` | Rendered this pass |
| `0x1F` | backslash, largest size | `\` | Rendered this pass |

**Unmapped slots: none.** Every one of the 32 codes resolved to a single faithful Unicode
character and is included in the closed map.

**Note on `0x0C`/`0x0D`**: the research report flagged these two (`vextendsingle`/
`vextenddouble` per the external naming) as "possibly extensible-recipe pieces rather than
standalone displayable glyphs," recommending they be spot-checked before trusting them. Direct
rendering resolves this conservatively-flagged uncertainty: both render as complete, full-height
glyphs at the `big` size — a plain single vertical stroke and a plain double vertical stroke,
visually indistinguishable in kind from the other `big`-size delimiter glyphs on the same page.
There is no bigg/Big-size counterpart for either code (bank 2 has no bar/double-bar slot at all,
confirmed above — `0x12`-`0x1F` is exactly the other seven paired types plus slash/backslash),
which is consistent with `\bigl|`/`\bigr|`-style usage in TeX never needing a larger bar size.
Both are included in the map as ordinary single-character substitutions (`|`, `‖`).

## Bank Structure (confirmed)

- **Bank 1** (`0x00`-`0x0F`, "big" size): one full 8-pair set — `( ) [ ] ⌊ ⌋ ⌈ ⌉ { } ⟨ ⟩ | ‖ / \`
  (16 slots: 7 bracket-shape pairs, one bar pair at single codes `0x0C`/`0x0D`, one slash pair).
- **Bank 2** (`0x10`-`0x1F`) is asymmetric, NOT a repeat of bank 1's order:
  - `0x10`/`0x11`: parens only, at an intermediate "Big" size.
  - `0x12`-`0x1F`: the full remaining 7-type set (everything except bar/double-bar) at the
    largest "bigg" size — `( ) [ ] ⌊ ⌋ ⌈ ⌉ { } ⟨ ⟩ / \` (14 slots = 7 pairs exactly).

This matches the research report's correction of the dispatch's own hypothesized "two uniform
16-slot banks" layout.
