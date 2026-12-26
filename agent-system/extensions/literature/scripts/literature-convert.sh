#!/usr/bin/env bash
# literature-convert.sh - Convert PDF or DJVU to structured markdown
#
# Usage:
#   literature-convert.sh <input.pdf|input.djvu> <output_dir>
#
# Output:
#   {output_dir}/{doc_id}.md  — markdown with heading markers from TOC (or from
#                               heuristic detection when no embedded TOC exists)
#   {output_dir}/{doc_id}.md.rejected — written INSTEAD of the .md on quality-gate
#                               failure (exit 3); never both.
#
# Engine tiers (engine selection is explicit and logged,
# never a silent fallthrough to a layout-destroying tool):
#   1. PRIMARY:  pymupdf4llm.to_markdown() via a pinned, auto-provisioned uv venv
#                (see literature-pyenv-provision.sh). Correct multi-column
#                reading order, markdown structure, ligatures pre-resolved.
#   2. FALLBACK: zero-dependency PyMuPDF page.get_text("blocks") column-clustering
#                + reading-order reconstruction (this script). Mandatory and
#                always available (system PyMuPDF `fitz` is a hard prerequisite
#                of this whole pipeline). Used automatically whenever the primary
#                tier is unavailable or fails, WITH A LOGGED NOTICE naming which
#                tier ran and why.
#   Two further tiers exist ONLY as explicit, operator-invoked escape hatches —
#   neither is a numbered step in the ladder above, and NEITHER IS EVER REACHED
#   BY 'auto': 'pdftotext' (plain best-effort text dump, see Environment below)
#   and 'ocr' (OCRs a scanned/no-text-layer PDF via ocrmypdf first; a
#   document-scale OCR pass is minutes-long, which is exactly why it must never
#   be folded into auto's batch-loop-reachable chain — see try_ocr_explicit()).
#   pdftotext's layout-preserving flag and PyMuPDF's row-major whole-page-sort
#   text-extraction option are NEVER used anywhere in this script — both were
#   verified via research to glue side-by-side multi-column text onto
#   single lines (a row-major whole-page sort is wrong for multi-column
#   layout). `marker`/`marker_single`/docling/nougat were evaluated
#   and rejected (heavy deps, OpenRAIL-licensed weights,
#   GPU-oriented, no CPU-viable install on this machine) — they are not offered
#   as options here; do not silently reintroduce a "prefer marker" auto-path.
#
# Environment:
#   LITERATURE_CONVERTER — 'auto' (default: primary tier, auto fallback to the
#                          mandatory PyMuPDF column-clustering tier if primary
#                          is unavailable/fails), 'pymupdf4llm' (primary tier
#                          ONLY — fails loudly with exit 2 rather than silently
#                          falling back if unavailable), 'pymupdf'/'fallback'
#                          (force the column-clustering fallback tier only,
#                          skipping the primary tier — also used by the Phase 6
#                          forced-fallback test), 'pdftotext' (explicit,
#                          best-effort last resort: plain pdftotext with NO
#                          layout-preserving flag, no heading detection —
#                          manual escape hatch only, not used by 'auto'), 'ocr'
#                          (EXPLICIT, OPERATOR-INVOKED ONLY, NEVER used by
#                          'auto': OCRs the input via ocrmypdf first — default
#                          --skip-text, non-destructive — then feeds the
#                          result through the mandatory fallback tier. Requires
#                          ocrmypdf/tesseract on PATH; gracefully degrades with
#                          a clear message if absent. See LITERATURE_OCR_FORCE
#                          below for the destructive poor-vintage-OCR remedy).
#   LITERATURE_OCR_FORCE — '1' opts into `ocrmypdf --force-ocr` under
#                          LITERATURE_CONVERTER=ocr (rasterizes EVERY page and
#                          DISCARDS any existing text layer — destructive; the
#                          remedy for a confirmed degraded/poor-vintage text
#                          layer, never a default). Ignored otherwise.
#   LITERATURE_PYENV_DIR — override the pymupdf4llm venv location (see
#                          literature-pyenv-provision.sh).
#
# Exit codes:
#   0 — success, quality gate passed
#   1 — input file missing or unsupported type
#   2 — OVERLOADED: at least two distinct producers share this code — (a) no
#       engine tier produced usable output at all (e.g. a genuinely image-only,
#       no-text-layer PDF), and (b) an explicitly-requested engine tier
#       (LITERATURE_CONVERTER=pymupdf4llm) is unavailable and refuses to
#       silently substitute a different one. The two are distinguished by a
#       stderr marker, NEVER by the bare exit code: producer (a) prints a
#       `NO TEXT LAYER:` marker (colon required — a generic bash-level failure
#       line elsewhere also mentions the bare phrase in prose) naming the
#       `LITERATURE_CONVERTER=ocr` remedy; producer (b) does not. A consumer
#       must grep for the marker, exactly as
#       exit 3 below is already distinguished via `QUALITY GATE FAILED`.
#   3 — conversion succeeded but the quality gate FAILED (column-interleaving,
#       page-coverage shortfall, unresolved ligatures, or unresolved
#       hyphen-linebreaks). Output is written to a `.rejected` sibling, NOT to
#       the final `.md` path — callers must treat exit 3 distinctly from exit 0
#       and must never mistake a `.rejected` file for a successful conversion.
#
# Quality metrics (reported to stderr on success; NOT a correctness signal by
# themselves — the quality gate above is the correctness signal):
#   Headings: count of # markers in output
#   Words: approximate word count
#   Math blocks: count of $$ or \begin{ environments
#   Engine: which tier actually produced the output (pymupdf4llm /
#           pymupdf-fallback-toc / pymupdf-fallback-heuristic / pdftotext)

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- Self-test: fixture-based check of compose_combining_overlays() (the
# overlay-composition logic shared with the live conversion pipeline via
# literature_combining_overlay.py). Runs no PDF conversion at all. ---
if [ "${1:-}" = "--self-test" ]; then
  LITERATURE_CONVERT_SCRIPT_DIR="$SCRIPT_DIR" python3 <<'PYEOF'
import os
import sys
import unicodedata

sys.path.insert(0, os.environ["LITERATURE_CONVERT_SCRIPT_DIR"])
from literature_combining_overlay import compose_combining_overlays
from literature_quality_gate import (
    column_interleaving_flagged,
    sentence_boundary_glue_count,
    control_char_count,
    printable_ratio,
    scan_pipeline_provenance,
)
from literature_cmex10_delimiters import (
    is_cmex10_font,
    CMEX10_DELIMITER_MAP,
    substitute_cmex10_span,
)

MARK = "̸"  # COMBINING LONG SOLIDUS OVERLAY
failures = []


def check(name, given, expect):
    got = compose_combining_overlays(given)
    if got != expect:
        failures.append(
            f"{name}: input={given!r} expected={expect!r} got={got!r}"
        )
    else:
        print(f"[self-test] PASS: {name}")


# 1. mark immediately before base (the original, already-supported case)
check("mark-immediately-before-base", MARK + "=", "≠")

# 2. mark separated from its base by intervening horizontal whitespace (the
#    gap this phase's fix closes -- verified real: PDF extraction of this
#    corpus produces "TS(PG1 ||| PG2)" + MARK + " " + "=")
check("mark-space-before-base", MARK + " =", "≠")
check("mark-tab-before-base", MARK + "\t=", "≠")

# 3. base already before mark (canonical NFC order) -- must compose correctly
#    without the reorder regex ever needing to fire.
check("mark-after-base-canonical-order", "=" + MARK, "≠")

# 4. ordinary accented Latin letter must NEVER be touched by the
#    whitelist-restricted reorder step (only relation-symbol bases are
#    eligible), and must still NFC-compose normally.
check("accented-letter-non-interference", "e" + "́", "\xe9")  # -> "é"

# 5. a mark-space-base pair spanning a NEWLINE must NOT be reordered (the
#    plan's explicit safety constraint: only horizontal whitespace tolerated).
newline_input = MARK + "\n="
newline_result = compose_combining_overlays(newline_input)
if newline_result == "≠":
    failures.append(
        f"newline-must-not-reorder: input={newline_input!r} incorrectly "
        f"composed to {newline_result!r} -- a mark/base pair separated by a "
        f"newline must be left alone"
    )
else:
    print("[self-test] PASS: newline-must-not-reorder")

# 6. a newly added base from the corpus-wide audit (plan-mandated: turnstile,
#    precedes, rightwards-arrow, divides)
check("new-base-turnstile", MARK + "⊢", "⊬")  # ⊢ -> ⊬
check("new-base-precedes", MARK + "≺", "⊀")   # ≺ -> ⊀
check("new-base-arrow", MARK + "→", "↛")      # → -> ↛
check("new-base-divides", MARK + "|", "∤")         # | -> ∤

# 7. idempotence: composing twice equals composing once, across every
#    fixture used above.
for name, given in [
    ("mark-immediately-before-base", MARK + "="),
    ("mark-space-before-base", MARK + " ="),
    ("mark-after-base-canonical-order", "=" + MARK),
    ("accented-letter-non-interference", "e" + "́"),
    ("new-base-turnstile", MARK + "⊢"),
]:
    once = compose_combining_overlays(given)
    twice = compose_combining_overlays(once)
    if once != twice:
        failures.append(
            f"idempotence[{name}]: once={once!r} twice={twice!r} -- composing "
            f"twice must equal composing once"
        )
    else:
        print(f"[self-test] PASS: idempotence[{name}]")

# ------------------------------------------------------------------
# literature_quality_gate fixtures (control_char_count / printable_ratio /
# the two moved functions). Kept in this same --self-test entry point per
# the shared-module extraction pattern: one entry point, one place a
# threshold/regex change can be exercised without reconverting a PDF.
# ------------------------------------------------------------------


def gate_check(name, cond, detail=""):
    if cond:
        print(f"[self-test] PASS: gate/{name}")
    else:
        failures.append(f"gate/{name}: {detail}")


# control_char_count: NUL must be flagged (count > 0); other Cc control
# characters (e.g. \x01) are NOT counted by this function (see
# literature_quality_gate.printable_ratio's docstring for why NUL is
# zero-tolerance but the broader Cc range is a ratio check instead);
# \t/\n/\r must never be flagged.
gate_check("control-char-nul-flagged", control_char_count("a\x00b") == 1,
           f"expected 1, got {control_char_count('a' + chr(0) + 'b')}")
gate_check("control-char-other-cc-not-counted-here", control_char_count("a\x01b") == 0,
           f"expected 0 (non-NUL Cc handled by printable_ratio, not this function), got {control_char_count('a' + chr(1) + 'b')}")
gate_check("control-char-whitespace-exempt", control_char_count("a\tb\nc\rd") == 0,
           f"expected 0, got {control_char_count('a' + chr(9) + 'b' + chr(10) + 'c' + chr(13) + 'd')}")

# printable_ratio: PUA-heavy string scores below the calibrated 0.85 floor
# (see calibration-notes.md); clean prose+math scores at/near 1.0; empty
# string must not crash and must return (1.0, 0).
pua_heavy = "a"
pua_ratio, pua_count = printable_ratio(pua_heavy)
gate_check("printable-ratio-pua-heavy-below-floor", pua_ratio < 0.85,
           f"expected ratio < 0.85, got {pua_ratio!r} ({pua_count} non-printable)")

clean_prose = "The completeness theorem holds for K via the canonical model ∀x.(x ⊢ φ) construction."
clean_ratio, clean_count = printable_ratio(clean_prose)
gate_check("printable-ratio-clean-prose-near-one", clean_ratio >= 0.99,
           f"expected ratio >= 0.99, got {clean_ratio!r} ({clean_count} non-printable)")

empty_ratio, empty_count = printable_ratio("")
gate_check("printable-ratio-empty-string-no-crash", (empty_ratio, empty_count) == (1.0, 0),
           f"expected (1.0, 0), got {(empty_ratio, empty_count)!r}")

# scan_pipeline_provenance: positive fixtures use the real Creator/Producer
# strings measured during research; negative fixtures cover common
# born-digital toolchains plus the empty/None case. The trailing-NUL fixture
# is the regression lock for the bug that undercounted the corpus's
# scan-pipeline document count: Acrobat Capture embeds a literal NUL byte at
# the end of its Creator/Producer strings, which silently truncates a bash
# `$(...)` + `grep` match. Python string handling is immune (`str.search`
# treats NUL as an ordinary character), so this fixture is what keeps the
# check on the Python path rather than regressing to a bash grep pipeline.
gate_check("scan-pipeline-provenance-capture-plugin",
           scan_pipeline_provenance("Acrobat 3.0 Capture Plug-in", "Acrobat 3.0 Import Plug-in"),
           "expected an Acrobat Capture Plug-in Creator/Producer pair to be flagged")
gate_check("scan-pipeline-provenance-capture-plugin-windows",
           scan_pipeline_provenance("Acrobat 4.0 Capture Plug-in for Windows", ""),
           "expected an Acrobat 4.0 Capture Plug-in for Windows Creator to be flagged")
gate_check("scan-pipeline-provenance-finereader-empty-producer",
           scan_pipeline_provenance("ABBYY FineReader", ""),
           "expected an ABBYY FineReader Creator with an empty Producer to be flagged")
gate_check("scan-pipeline-provenance-image-conversion",
           scan_pipeline_provenance("", "Adobe Acrobat 7.0 Image Conversion Plug-in"),
           "expected an Adobe Acrobat 7.0 Image Conversion Plug-in Producer to be flagged")
gate_check("scan-pipeline-provenance-pdftex-not-flagged",
           not scan_pipeline_provenance("pdfTeX-1.40.20", "pdfTeX-1.40.20"),
           "expected a pdfTeX Creator/Producer pair to NOT be flagged")
gate_check("scan-pipeline-provenance-cairo-not-flagged",
           not scan_pipeline_provenance("cairo 1.16.0", "cairo 1.16.0 (https://cairographics.org)"),
           "expected a cairo Creator/Producer pair to NOT be flagged")
gate_check("scan-pipeline-provenance-empty-none-not-flagged",
           not scan_pipeline_provenance(None, None) and not scan_pipeline_provenance("", ""),
           "expected None/None and empty-string/empty-string to NOT be flagged, and not raise")
gate_check("scan-pipeline-provenance-nul-byte-regression-lock",
           scan_pipeline_provenance("Acrobat 3.0 Capture Plug-in\x00", ""),
           "expected a trailing-NUL Creator string to still be flagged (Python path, not bash grep)")
gate_check("scan-pipeline-provenance-born-digital-substring-not-flagged",
           not scan_pipeline_provenance("LaTeX with hyperref package", "pdfTeX-1.40.21"),
           "expected a common born-digital LaTeX/pdfTeX pair to NOT accidentally match a substring")

# Moved-function regression (Phase 2 refactor behavior-preservation): one
# known-flagging and one known-clean input each, including the Ph.D./binder
# exemptions sentence_boundary_glue_count depends on.
glued_sample = (
    "short line one here\n"
    "col A text here    col B text glued onto the same physical line here too\n"
    "short line two here\n"
    "col A text here    col B text glued onto the same physical line here too\n"
    "short line three here\n"
    "col A text here    col B text glued onto the same physical line here too\n"
)
glue_flagged, glue_frac = column_interleaving_flagged(glued_sample)
gate_check("column-interleaving-known-flagging", glue_flagged,
           f"expected the interleaved sample to be flagged, got flagged={glue_flagged} frac={glue_frac}")
gate_check("column-interleaving-known-clean", not column_interleaving_flagged("a short normal line\nanother normal line\n")[0],
           "expected a normal single-column sample to NOT be flagged")

gate_check("sentence-boundary-glue-known-flagging", sentence_boundary_glue_count(
    "First.Second sentence fuses here.Third one too.Fourth fusion occurs here."
) >= 3, "expected >= 3 fused transitions")
gate_check("sentence-boundary-glue-phd-exempted", sentence_boundary_glue_count(
    "A. Author. Ph.D. thesis, University of Nowhere, 2001."
) == 0, "expected the sole Ph.D. transition to be exempted")
gate_check("sentence-boundary-glue-binder-exempted", sentence_boundary_glue_count(
    "Formally we require ∀x.P and ∃y.E to hold in the model."
) == 0, "expected both binder-adjacent transitions to be exempted")

# Extended binder/hat-abstraction notation fixtures (widened exemption).
# Each of the three "exemption expected" cases below was manually verified
# to be REJECTED (nonzero) against the pre-fix narrow exemption
# (`[∀∃λ][a-z]\.[A-Z]`) before this widening -- these are not tautologies
# that would have passed all along:
#   prefix-hat-notation-exempted:        old count 1, new count 0
#   postfix-hat-notation-exempted:       old count 1, new count 0
#   fragmented-multivar-binder-exempted: old count 1, new count 0
gate_check("sentence-boundary-glue-prefix-hat-exempted", sentence_boundary_glue_count(
    "Consider ˆx.Fx as a property term."
) == 0, "expected the U+02C6 prefix-hat transition to be exempted")
gate_check("sentence-boundary-glue-postfix-hat-exempted", sentence_boundary_glue_count(
    "when a property term, _x.Fx_ ˆ , appears here it is fine."
) == 0, "expected the postfix hat-abstraction (real bacon_a_case excerpt shape) to be exempted")
gate_check("sentence-boundary-glue-fragmented-multivar-exempted", sentence_boundary_glue_count(
    "( _λx_ 1 _. . . xn.Rx_ 1 _. . . xn_ ) is the relation."
) == 0, "expected the markdown-emphasis/subscript-fragmented multi-variable run (real "
         "goodman_2024 excerpt shape) to be exempted")

# Negative / over-exemption guard: genuine word-fusion corruption unrelated
# to binder notation must still be counted and still flag at >= 3, proving
# the widened exemption did not become a blanket pass.
gate_check("sentence-boundary-glue-genuine-fusion-still-counted", sentence_boundary_glue_count(
    "The proposition isalsomodal.Thus we conclude the theorem.Since "
    "iscontractible.Since the result holds."
) >= 3, "expected genuine fusion corruption (isalsomodal.Thus / iscontractible.Since "
        "style) to remain counted and still flag at >= 3")

# Self-interference guard: a period-terminated fragment immediately
# preceding an exempted binder span, whose deletion glues that fragment
# onto the text following the span. Asserts the resulting count matches
# the SAME text with the binder notation removed by hand (i.e. the
# exemption behaves exactly as if the notation were deleted, introducing
# no match beyond what a hand-deletion would already produce) -- guards
# against the blanket-global-strip self-interference regression recorded
# in this function's docstring (11 -> 26 hits on a real MIXED document).
_self_interference_text = "The proof isc.∀x.Ergonomic and complete."
_self_interference_hand_removed = "The proof isc.Ergonomic and complete."
gate_check(
    "sentence-boundary-glue-self-interference-guard",
    sentence_boundary_glue_count(_self_interference_text)
    == sentence_boundary_glue_count(_self_interference_hand_removed),
    "expected the exemption's count on a text with an adjacent binder span "
    f"({sentence_boundary_glue_count(_self_interference_text)}) to match the same text "
    f"with the notation removed by hand "
    f"({sentence_boundary_glue_count(_self_interference_hand_removed)}) -- an exemption "
    "must never introduce a match beyond what hand-deletion of the notation would "
    "already produce",
)

# ------------------------------------------------------------------
# literature_cmex10_delimiters fixtures (font-gated glyph substitution).
# Mirrors the import discipline above: one entry point shared by the live
# pipeline and this self-test, never two hand-maintained copies.
# ------------------------------------------------------------------


def cmex10_check(name, given_text, given_font, expect):
    got = substitute_cmex10_span(given_text, given_font)
    if got != expect:
        failures.append(
            f"{name}: text={given_text!r} font={given_font!r} expected={expect!r} got={got!r}"
        )
    else:
        print(f"[self-test] PASS: {name}")


gate_check("cmex10-delimiter-map-covers-all-32-slots", len(CMEX10_DELIMITER_MAP) == 32,
           f"expected exactly 32 mapped slots, got {len(CMEX10_DELIMITER_MAP)}")

# A representative spread of Phase-1-confirmed codes (not just the four the
# originating dispatch itself verified) resolves to the correct character
# when the span's font is exactly CMEX10 -- one per shape plus both banks.
cmex10_check("cmex10-code-0x00-parenleft-big", chr(0x00), "CMEX10", "(")
cmex10_check("cmex10-code-0x01-parenright-big", chr(0x01), "CMEX10", ")")
cmex10_check("cmex10-code-0x02-bracketleft-big", chr(0x02), "CMEX10", "[")
cmex10_check("cmex10-code-0x04-floorleft-big", chr(0x04), "CMEX10", "\u230A")
cmex10_check("cmex10-code-0x08-braceleft-big", chr(0x08), "CMEX10", "{")
cmex10_check("cmex10-code-0x0a-angbracketleft-big", chr(0x0A), "CMEX10", "\u27E8")
cmex10_check("cmex10-code-0x0c-vextendsingle", chr(0x0C), "CMEX10", "|")
cmex10_check("cmex10-code-0x0d-vextenddouble", chr(0x0D), "CMEX10", "\u2016")
cmex10_check("cmex10-code-0x0e-slash-big", chr(0x0E), "CMEX10", "/")
cmex10_check("cmex10-code-0x10-parenleft-Big", chr(0x10), "CMEX10", "(")
cmex10_check("cmex10-code-0x11-parenright-Big", chr(0x11), "CMEX10", ")")
cmex10_check("cmex10-code-0x12-parenleft-bigg", chr(0x12), "CMEX10", "(")
cmex10_check("cmex10-code-0x1a-braceleft-bigg", chr(0x1A), "CMEX10", "{")

# Regression lock for the measured LINE10/CMEX10 byte-value collision: an
# IDENTICAL byte value in a LINE10-font span must be left COMPLETELY
# untouched by the CMEX10 substitution -- a byte-value-only substitution
# (ignoring font) would silently turn LINE10 line/vector-drawing glyphs
# into wrong bracket characters (the four colliding byte values measured
# against the real corpus: 0x00, 0x10, 0x11, 0x12).
cmex10_check("cmex10-line10-collision-not-substituted-0x00", chr(0x00), "LINE10", chr(0x00))
cmex10_check("cmex10-line10-collision-not-substituted-0x10", chr(0x10), "LINE10", chr(0x10))
cmex10_check("cmex10-line10-collision-not-substituted-0x11", chr(0x11), "LINE10", chr(0x11))
cmex10_check("cmex10-line10-collision-not-substituted-0x12", chr(0x12), "LINE10", chr(0x12))

# A code outside the confirmed 32-slot delimiter range (0x00-0x1F) survives
# unchanged even under a CMEX10 font -- the closed-whitelist discipline:
# never guess a substitution for a code the map does not cover.
cmex10_check("cmex10-unmapped-code-survives-unchanged", chr(0x30), "CMEX10", chr(0x30))

# Empty string must not crash and must return empty.
cmex10_check("cmex10-empty-string", "", "CMEX10", "")

# A multi-character span mixing ordinary text with a CMEX10 delimiter code
# substitutes only the delimiter code, leaving surrounding text untouched --
# the realistic shape of a per-span substitution inside extract_dict_mode().
cmex10_check(
    "cmex10-mixed-span-only-delimiter-substituted",
    "A" + chr(0x00) + "B" + chr(0x01) + "C",
    "CMEX10",
    "A(B)C",
)

# is_cmex10_font: substring/case-insensitive match for the document-level
# census via get_page_fonts()'s PDF-subset-tagged names.
gate_check("cmex10-is-font-tagged-instance", is_cmex10_font("IUKJTP+CMEX10"),
           "expected a PDF-subset-tagged CMEX10 name to match")
gate_check("cmex10-is-font-bare-name", is_cmex10_font("CMEX10"),
           "expected the bare untagged name to match")
gate_check("cmex10-is-font-case-insensitive", is_cmex10_font("abcdef+cmex10"),
           "expected a lowercase tagged name to match")
gate_check("cmex10-is-font-not-line10", not is_cmex10_font("EWMTAA+LINE10"),
           "expected LINE10 to NOT match the CMEX10 font predicate")
gate_check("cmex10-is-font-empty-none", not is_cmex10_font("") and not is_cmex10_font(None),
           "expected empty string and None to NOT match, and not raise")

if failures:
    print("\n[self-test] FAILURES:", file=sys.stderr)
    for f in failures:
        print(f"  - {f}", file=sys.stderr)
    print(f"\n[self-test] {len(failures)} failure(s)", file=sys.stderr)
    sys.exit(1)

print(f"\n[self-test] All fixtures passed.")
PYEOF
  exit $?
fi

# --- Arguments ---
INPUT="${1:-}"
OUTPUT_DIR="${2:-}"

if [ -z "$INPUT" ] || [ -z "$OUTPUT_DIR" ]; then
  echo "[convert] Usage: $0 <input.pdf|input.djvu> <output_dir>" >&2
  echo "       $0 --self-test   (run the combining-overlay fixture self-test)" >&2
  exit 1
fi

if [ ! -f "$INPUT" ]; then
  echo "[convert] Input file not found: $INPUT" >&2
  exit 1
fi

# --- Derive doc_id from filename ---
BASENAME=$(basename "$INPUT")
DOC_ID="${BASENAME%.*}"
DOC_ID=$(echo "$DOC_ID" | tr '[:upper:]' '[:lower:]' | tr ' ' '_' | tr -cs '[:alnum:]_.-' '_')
DOC_ID="${DOC_ID%_}"  # Remove trailing underscore

# --- Determine file type ---
EXT="${BASENAME##*.}"
EXT="${EXT,,}"  # lowercase

case "$EXT" in
  pdf) FILE_TYPE="pdf" ;;
  djvu) FILE_TYPE="djvu" ;;
  *)
    echo "[convert] Unsupported file type: $EXT (supported: pdf, djvu)" >&2
    exit 1
    ;;
esac

mkdir -p "$OUTPUT_DIR"
OUTPUT_MD="$OUTPUT_DIR/${DOC_ID}.md"
CONVERTER="${LITERATURE_CONVERTER:-auto}"

log() { echo "[convert] $*" >&2; }

# SCRIPT_DIR already computed at the top of the script (before the --self-test
# branch, which needs it too).
# shellcheck source=./literature-pyenv-provision.sh
source "$SCRIPT_DIR/literature-pyenv-provision.sh"

# --- Resolve engine mode from CONVERTER override ---
case "$CONVERTER" in
  auto)          ENGINE_MODE="auto" ;;
  pymupdf4llm)   ENGINE_MODE="primary_only" ;;
  pymupdf|fallback) ENGINE_MODE="fallback_only" ;;
  pdftotext)     ENGINE_MODE="pdftotext_explicit" ;;
  ocr)           ENGINE_MODE="ocr_explicit" ;;
  *)
    log "Unknown LITERATURE_CONVERTER='$CONVERTER'; using 'auto' (primary tier with automatic fallback)"
    ENGINE_MODE="auto"
    ;;
esac

# --- Unified PyMuPDF-family engine: primary (pymupdf4llm) + mandatory fallback
#     (column-clustering) + normalization + quality gate, all in one Python
#     process so engine selection, normalization, and the gate share one
#     consistent code path regardless of which tier actually ran. ---
run_unified_engine() {
  local input="$1" output="$2" mode="$3"

  local py_bin="python3"
  local ld_prefix=""

  if [ "$mode" != "fallback_only" ]; then
    literature_pyenv_ensure || true
    local venv_py
    venv_py="$(literature_pyenv_python || true)"
    if [ -n "$venv_py" ]; then
      py_bin="$venv_py"
      ld_prefix="$(literature_pyenv_shim_prefix)"
      log "pymupdf4llm venv available: $venv_py"
    else
      if [ "$mode" == "primary_only" ]; then
        log "LITERATURE_CONVERTER=pymupdf4llm requested but the primary engine is unavailable (venv missing or provisioning failed) — refusing to silently substitute a different engine."
        return 2
      fi
      log "pymupdf4llm venv unavailable — will use the mandatory PyMuPDF column-clustering fallback tier (system python3)"
    fi
  else
    log "Fallback tier forced (LITERATURE_CONVERTER=pymupdf/fallback) — skipping primary tier"
  fi

  LITERATURE_CONVERT_INPUT="$input" \
  LITERATURE_CONVERT_OUTPUT="$output" \
  LITERATURE_CONVERT_MODE="$mode" \
  LITERATURE_CONVERT_SCRIPT_DIR="$SCRIPT_DIR" \
  LD_LIBRARY_PATH="$ld_prefix" \
  "$py_bin" << 'PYEOF'
import sys
import os
import re
import unicodedata
from collections import Counter

sys.path.insert(0, os.environ["LITERATURE_CONVERT_SCRIPT_DIR"])
from literature_combining_overlay import compose_combining_overlays  # noqa: E402
from literature_quality_gate import (  # noqa: E402
    column_interleaving_flagged,
    sentence_boundary_glue_count,
    ligature_residue_count,
    dehyphenation_residue_count,
    control_char_count,
    printable_ratio,
    scan_pipeline_provenance,
)
from literature_cmex10_delimiters import (  # noqa: E402
    is_cmex10_font,
    substitute_cmex10_span,
)

pdf_path = os.environ["LITERATURE_CONVERT_INPUT"]
out_path = os.environ["LITERATURE_CONVERT_OUTPUT"]
mode = os.environ.get("LITERATURE_CONVERT_MODE", "auto")
rejected_path = out_path + ".rejected"

try:
    import fitz
except ImportError as e:
    print(f"[convert] PyMuPDF (fitz) not available in this interpreter: {e}", file=sys.stderr)
    sys.exit(2)

# ============================================================
# Normalization (BUG 4): targeted ligature fold, keep-hyphen
# dehyphenation, and block-local soft-wrap rejoining. Deliberately
# NOT blanket NFKC (verified to corrupt math-italic/blackboard-bold
# Unicode such as U+1D400-U+1D7FF, ℝ, ℕ).
# ============================================================

LIGATURE_MAP = {
    "ﬀ": "ff", "ﬁ": "fi", "ﬂ": "fl",
    "ﬃ": "ffi", "ﬄ": "ffl", "ﬅ": "st", "ﬆ": "st",
}
_LIGATURE_RE = re.compile("[" + "".join(LIGATURE_MAP) + "]")


def fold_ligatures(text):
    return _LIGATURE_RE.sub(lambda m: LIGATURE_MAP[m.group(0)], text)


def dehyphenate(text):
    # word-\nword -> word-word : rejoin across the line break, KEEP the hyphen
    # (never guess-delete it). Only when lowercase on both sides of the break.
    return re.sub(r"(?<=[a-z])-\n(?=[a-z])", "-", text)


def rejoin_soft_wraps(text):
    # Collapse mid-paragraph single newlines (word\nword -> word word) while
    # preserving blank-line paragraph breaks. Callers apply this per-unit
    # (per PyMuPDF block or per markdown paragraph) so it never crosses a
    # column/block boundary — that boundary-crossing rejoin is exactly BUG 1's
    # signature and must never be reintroduced here.
    paras = re.split(r"\n\s*\n", text)
    joined = [re.sub(r"\n+", " ", p) for p in paras]
    return "\n\n".join(joined)


# compose_combining_overlays() is imported from literature_combining_overlay.py
# (see the sys.path.insert/import near the top of this heredoc) so the live
# conversion pipeline and its fixture self-test (--self-test) share exactly one
# definition of the reorder regex and base whitelist -- never two hand-maintained
# copies that could drift.


def normalize_unit(text):
    text = compose_combining_overlays(text)
    text = fold_ligatures(text)
    text = dehyphenate(text)
    text = rejoin_soft_wraps(text)
    text = re.sub(r"[ \t]+", " ", text)
    return text.strip()


def normalize_document(md_text):
    # Whole-document normalization for the primary tier: pymupdf4llm already
    # produces correctly-ordered, already-rejoined markdown (verified: no raw
    # mid-sentence single newlines survive its own extraction), so applying
    # normalize_unit() per paragraph here is a safe, idempotent cleanup pass
    # rather than a first-time column-boundary rejoin.
    paras = re.split(r"\n\s*\n", md_text)
    return "\n\n".join(normalize_unit(p) for p in paras if p.strip())


# ============================================================
# PRIMARY TIER: pymupdf4llm
# ============================================================

def try_pymupdf4llm():
    try:
        import pymupdf4llm
    except ImportError as e:
        print(f"[convert] pymupdf4llm not importable in this interpreter: {e}", file=sys.stderr)
        return None
    try:
        md = pymupdf4llm.to_markdown(pdf_path, page_chunks=False)
    except Exception as e:
        print(f"[convert] pymupdf4llm.to_markdown() raised: {e}", file=sys.stderr)
        return None
    if not md or not md.strip():
        print("[convert] pymupdf4llm produced empty output", file=sys.stderr)
        return None
    return normalize_document(md)


# ============================================================
# MANDATORY FALLBACK TIER: PyMuPDF column-clustering reading order
# ============================================================

FULL_WIDTH_THRESHOLD = 0.6  # fraction of page width -> "spans both columns"
HIST_BIN_WIDTH = 5.0        # pt; x-axis occupancy histogram bin width


def order_blocks_by_column(blocks, page_width, rotation):
    """Reorder blocks (dicts with 'bbox' and 'text') into left-to-right,
    top-to-bottom column reading order. Never uses a whole-page row-major
    sort (that is the exact bug this fixes: both of the removed extraction
    options did a row-major sort and glued side-by-side columns onto one
    line)."""
    if not blocks:
        return []

    if rotation != 0:
        # Rotated page (e.g. a landscape figure/table insert): coordinates
        # from get_text() are pre-rotation, so column-clustering assumptions
        # don't hold here. Use a simple "no columns assumed" top-to-bottom
        # sort rather than risk misapplying the column algorithm.
        return sorted(blocks, key=lambda b: (b["bbox"][1], b["bbox"][0]))

    def is_full_width(b):
        x0, _, x1, _ = b["bbox"]
        return (x1 - x0) > FULL_WIDTH_THRESHOLD * page_width

    all_sorted = sorted(blocks, key=lambda b: b["bbox"][1])

    segments = []  # list of ("full", [block]) | ("multi", [blocks...])
    current = []
    for b in all_sorted:
        if is_full_width(b):
            if current:
                segments.append(("multi", current))
                current = []
            segments.append(("full", [b]))
        else:
            current.append(b)
    if current:
        segments.append(("multi", current))

    ordered = []
    for kind, blks in segments:
        if kind == "full":
            ordered.extend(blks)
            continue

        # x-axis occupancy histogram -> contiguous occupied-bin runs = column bands
        occupied_bins = set()
        for blk in blks:
            x0, _, x1, _ = blk["bbox"]
            b0 = int(x0 // HIST_BIN_WIDTH)
            b1 = int(x1 // HIST_BIN_WIDTH)
            for bi in range(b0, b1 + 1):
                occupied_bins.add(bi)

        bands = []
        run_start = None
        prev = None
        for bi in sorted(occupied_bins):
            if run_start is None:
                run_start = bi
            elif bi != prev + 1:
                bands.append((run_start, prev))
                run_start = bi
            prev = bi
        if run_start is not None:
            bands.append((run_start, prev))

        band_ranges = sorted(
            (b0 * HIST_BIN_WIDTH, (b1 + 1) * HIST_BIN_WIDTH) for b0, b1 in bands
        )

        if not band_ranges:
            ordered.extend(sorted(blks, key=lambda b: b["bbox"][1]))
            continue

        def overlap(blk, band):
            x0, _, x1, _ = blk["bbox"]
            return max(0, min(x1, band[1]) - max(x0, band[0]))

        band_blocks = [[] for _ in band_ranges]
        for blk in blks:
            best_i = max(range(len(band_ranges)), key=lambda i: overlap(blk, band_ranges[i]))
            band_blocks[best_i].append(blk)

        for bb in band_blocks:
            bb.sort(key=lambda b: b["bbox"][1])
            ordered.extend(bb)

    return ordered


def extract_blocks_mode(page):
    """page.get_text('blocks') extraction for the TOC-driven path: cheap,
    sufficient when no font-size heading detection is needed."""
    result = []
    for b in page.get_text("blocks"):
        x0, y0, x1, y1, text = b[0], b[1], b[2], b[3], b[4]
        block_type = b[6] if len(b) > 6 else 0
        if block_type == 1:
            result.append({"bbox": (x0, y0, x1, y1), "text": "[figure omitted]", "is_image": True})
        elif text.strip():
            result.append({"bbox": (x0, y0, x1, y1), "text": text, "is_image": False})
    return result


def extract_dict_mode(page, has_cmex10=False):
    """page.get_text('dict') extraction for the no-TOC path: needed for
    per-span font-size/bold metadata to drive heading candidate detection.
    `has_cmex10` is the document-level font-census result from
    `document_has_cmex10()`; when True, each span's own CMEX10 control-byte
    delimiter codes are substituted via `substitute_cmex10_span()` INSIDE
    this per-line span loop -- before the `"".join(...)` below discards the
    span boundary -- since that join is the one place in this function
    where per-span font association would otherwise be lost. When False,
    this is skipped entirely (not just a no-op inside the substitution
    function) so a document with no CMEX10 font pays no per-span cost here."""
    result = []
    for block in page.get_text("dict")["blocks"]:
        if block.get("type") == 1:
            bbox = block.get("bbox")
            if bbox:
                result.append({"bbox": bbox, "text": "[figure omitted]", "is_image": True, "first_line_spans": []})
            continue
        if "lines" not in block or not block["lines"]:
            continue
        lines_text = []
        first_line_spans = block["lines"][0]["spans"] if block["lines"] else []
        for line in block["lines"]:
            if has_cmex10:
                lines_text.append(
                    "".join(substitute_cmex10_span(s["text"], s["font"]) for s in line["spans"])
                )
            else:
                lines_text.append("".join(s["text"] for s in line["spans"]))
        text = "\n".join(lines_text)
        if not text.strip():
            continue
        result.append({"bbox": block["bbox"], "text": text, "is_image": False, "first_line_spans": first_line_spans})
    return result


def document_has_cmex10(doc):
    """One-time, document-level font census: True if any page embeds a
    CMEX10-named font (any PDF-subset-tagged instance -- a document may
    embed more than one). Measured ~19x cheaper than a full
    page.get_text("dict") pass over every page (0.047s vs 0.895s on an
    86-page real document; see this task's research report), which is why
    this gate exists rather than unconditionally routing every document
    through span-aware extraction."""
    for pno in range(len(doc)):
        for font in doc.get_page_fonts(pno):
            # font[3] is the base-font name field (PDF-subset-tag-prefixed).
            if is_cmex10_font(font[3]):
                return True
    return False


def derive_toc_markdown(doc, has_cmex10=False):
    """TOC-present path. Uses the embedded outline for heading structure and
    the column-clustering reading order for body text. BUG 2 FIX: the section
    page range below is the full `range(start_page, end_page)` — the previous
    3-page cap on every TOC section (unbounded silent data loss) is gone.

    `has_cmex10` is the document-level font-census result from
    `document_has_cmex10()` (computed once by `try_pymupdf_fallback()`).
    When True, each page routes through the span-aware `extract_dict_mode()`
    (so CMEX10 delimiter substitution can see each span's own font) instead
    of the cheap, font-blind `extract_blocks_mode()`. When False (the common
    case), this path is byte-for-byte unchanged from before this module
    existed -- the font-list gate is what makes that true, not a `--skip`
    flag inside the substitution itself."""
    toc = doc.get_toc()
    md_lines = []

    meta = doc.metadata or {}
    title = (meta.get("title") or "").strip()
    author = (meta.get("author") or "").strip()
    if title:
        md_lines.append(f"# {title}\n")
        if author:
            md_lines.append(f"**Author(s)**: {author}\n")

    toc_extended = []
    for i, entry in enumerate(toc):
        level, heading_title, start_page = entry
        end_page = toc[i + 1][2] if i + 1 < len(toc) else len(doc) + 1
        toc_extended.append((level, heading_title, start_page, end_page))

    for level, heading_title, start_page, end_page in toc_extended:
        marker = "#" * min(level + 1, 4)
        md_lines.append(f"\n{marker} {heading_title}\n")

        section_units = []
        # BUG 2 fix: full page range for this TOC section, not capped at 3 pages.
        for pg_num in range(start_page, end_page):
            if pg_num < 1 or pg_num > len(doc):
                continue
            page = doc[pg_num - 1]
            if has_cmex10:
                blocks = extract_dict_mode(page, has_cmex10=True)
            else:
                blocks = extract_blocks_mode(page)
            ordered = order_blocks_by_column(blocks, page.rect.width, page.rotation)
            for blk in ordered:
                if blk["is_image"]:
                    section_units.append("[figure omitted]")
                    continue
                text = blk["text"]
                # Drop a leading line that's just a verbatim repeat of the heading
                lines = [l for l in text.split("\n") if l.strip()]
                if lines and heading_title.strip() and heading_title.strip() in lines[0]:
                    lines = lines[1:]
                cleaned = "\n".join(lines)
                if cleaned.strip():
                    section_units.append(normalize_unit(cleaned))

        if section_units:
            md_lines.append("\n\n".join(section_units))
            md_lines.append("\n")

    return "\n".join(md_lines)


def is_heading_candidate(line_text, spans, body_size):
    """Tightened no-TOC heading heuristic (BUG 3 upstream cause fix): require
    bold/large-font AND not ending in terminal punctuation AND short AND not a
    sentence continuation. A candidate failing any check is rejected — a
    document with no surviving candidates gets NO heading markers rather than
    a low-confidence sentence-fragment guess (which is what produced the
    `indeterminacy. > indeterminacy.` corpus defect)."""
    stripped = line_text.strip()
    if not stripped or len(stripped) > 80:
        return False
    if stripped[-1] in ".,;":
        return False
    if not spans:
        return False
    max_size = max((s.get("size", 0) for s in spans), default=0)
    if max_size < body_size * 1.15:
        return False
    is_bold = any(
        (int(s.get("flags", 0)) & (1 << 4)) or "bold" in str(s.get("font", "")).lower()
        for s in spans
    )
    if not is_bold:
        return False
    return True


def derive_heuristic_markdown(doc, has_cmex10=False):
    """No-TOC path: font-size + bold + punctuation/length heading heuristic,
    combined with the same column-clustering reading order used by the
    TOC path (never a page-wide row-major sort). Already span-aware via
    `extract_dict_mode()` for its own heading-detection needs; `has_cmex10`
    (the document-level census from `document_has_cmex10()`) is threaded
    through to that same call so CMEX10 delimiter substitution shares
    exactly one extraction pass rather than a second one."""
    all_sizes = []
    for page in doc:
        for block in page.get_text("dict")["blocks"]:
            if "lines" not in block:
                continue
            for line in block["lines"]:
                for span in line["spans"]:
                    if span["text"].strip() and len(span["text"].strip()) > 2:
                        all_sizes.append(span["size"])

    body_size = Counter(all_sizes).most_common(1)[0][0] if all_sizes else 10.0

    md_lines = []
    for page in doc:
        blocks = extract_dict_mode(page, has_cmex10=has_cmex10)
        ordered = order_blocks_by_column(blocks, page.rect.width, page.rotation)

        for blk in ordered:
            if blk["is_image"]:
                md_lines.append("[figure omitted]")
                continue
            text = blk["text"]
            lines = text.split("\n")
            first_line = lines[0] if lines else ""
            first_line_spans = blk.get("first_line_spans", [])

            if is_heading_candidate(first_line, first_line_spans, body_size):
                md_lines.append(f"\n## {first_line.strip()}\n")
                rest = "\n".join(lines[1:])
                if rest.strip():
                    md_lines.append(normalize_unit(rest))
            else:
                md_lines.append(normalize_unit(text))

    return "\n\n".join(l for l in md_lines if l and l.strip())


def try_pymupdf_fallback():
    doc = fitz.open(pdf_path)
    try:
        # Font-list gate (see literature_cmex10_delimiters.py's docstring for
        # the full correctness rationale): one cheap document-level census,
        # paid once per document, decides whether either derive_* path below
        # routes through span-aware extraction at all. A document with no
        # CMEX10 font takes the exact same extraction path as before this
        # module existed.
        has_cmex10 = document_has_cmex10(doc)
        if doc.get_toc():
            return derive_toc_markdown(doc, has_cmex10), "pymupdf-fallback-toc"
        return derive_heuristic_markdown(doc, has_cmex10), "pymupdf-fallback-heuristic"
    finally:
        doc.close()


# ============================================================
# QUALITY GATE (loud-failure contract, exit code 3)
#
# column_interleaving_flagged, sentence_boundary_glue_count,
# ligature_residue_count, dehyphenation_residue_count, control_char_count,
# and printable_ratio are all imported from literature_quality_gate.py (see
# the sys.path.insert/import near the top of this heredoc) so the live
# conversion pipeline and its fixture self-test (--self-test /
# --gate-self-test) share exactly one definition of every string-only check
# -- never hand-maintained copies that could drift. Only the page-coverage
# check below stays inline: it is the one check that needs the source
# fitz.Document, not just the extracted string.
# ============================================================

# Calibrated thresholds (see this task's calibration-notes.md for the full
# real-corpus measurement behind each number):
#   - printable_ratio floor 0.85: ~8.1 points of headroom below the measured
#     real-corpus minimum (0.931404, reynolds_2002_axioms_for_branching_time).
#   - page-coverage ceiling 2.5: >6x further from 1.0 than either real
#     measured data point (Goldblatt 2006 fallback-tier reconversion:
#     0.99986; gabbay_2000 rejected-sibling: 1.00143).
_PRINTABLE_RATIO_FLOOR = 0.85
_PAGE_COVERAGE_CEILING = 2.5


def run_quality_gate(content, doc):
    reasons = []

    flagged, frac = column_interleaving_flagged(content)
    if flagged:
        reasons.append(
            f"column-interleaving: {frac:.1%} of non-blank lines contain a mid-line "
            f"4+-space glue run with above-median length (threshold 15%)"
        )

    glue_count = sentence_boundary_glue_count(content)
    if glue_count >= 3:
        reasons.append(
            f"sentence-boundary-glue: {glue_count} zero-space word/sentence-fusion "
            f"transition(s) found (threshold 3) — a distinct extraction-corruption "
            f"signature, independent of the whitespace-gap column-interleaving check"
        )

    src_words = sum(len(page.get_text().split()) for page in doc)
    out_words = len(content.split())
    coverage = (out_words / src_words) if src_words else 1.0
    if src_words > 0 and coverage < 0.40:
        reasons.append(
            f"page-coverage: extracted {out_words} words vs {src_words} words in "
            f"{len(doc)} source pages ({coverage:.1%}, threshold 40%)"
        )
    # Two-sided band, defense-in-depth: the ceiling below is a SECONDARY
    # safety net, not the primary defense against the mojibake/unextractable-
    # PDF defect this task targets. `content` (numerator) and
    # `doc.get_text()` (denominator, via src_words above) are both PyMuPDF
    # extractions of the SAME document, so a font-encoding corruption that
    # corrupts both extractions similarly may not move this ratio as sharply
    # as an independent-tool (e.g. content-vs-pdftotext) comparison would —
    # control_char_count/printable_ratio below are the primary defense for
    # that failure shape. This ceiling instead catches a different shape:
    # wildly over-extracted output (e.g. runaway repetition) relative to the
    # source page text.
    if src_words > 0 and coverage > _PAGE_COVERAGE_CEILING:
        reasons.append(
            f"page-coverage: extracted {out_words} words vs {src_words} words in "
            f"{len(doc)} source pages ({coverage:.1%}, ceiling "
            f"{_PAGE_COVERAGE_CEILING:.0%}) — output implausibly larger than the "
            f"source text"
        )

    ligature_count = ligature_residue_count(content)
    if ligature_count > 0:
        reasons.append(f"ligature-scan: {ligature_count} unresolved U+FB00-FB06 ligature(s) remain")

    dehyph_count = dehyphenation_residue_count(content)
    if dehyph_count > 0:
        reasons.append(f"dehyphenation-check: {dehyph_count} unresolved hyphen-linebreak(s) remain")

    # NUL bytes have no legitimate provenance anywhere in this pipeline —
    # zero tolerance is safe (verified: 0 occurrences across 37 of 38
    # measured real corpus documents; the sole real occurrence,
    # pym_ohearn_yang_2004_possible-worlds-resources-bi, is a genuine
    # already-ingested defect, not a false positive — see
    # calibration-notes.md).
    nul_count = control_char_count(content)
    if nul_count > 0:
        reasons.append(
            f"control-character: {nul_count} NUL byte(s) (\\x00) found — no legitimate "
            f"provenance in this pipeline (threshold: any occurrence)"
        )

    # Broader non-printable-category check (Cc-outside-tab/nl/cr, Cs, Co, Cn)
    # is a RATIO, not zero-tolerance: real-corpus calibration found this
    # corpus legitimately uses low-range Cc codepoints as a math-glyph
    # substitute in roughly half of all documents (see calibration-notes.md
    # and literature_quality_gate.printable_ratio's docstring for the full
    # justification of this deliberate deviation from a blanket
    # zero-tolerance control-character check).
    ratio, nonprintable_count = printable_ratio(content)
    if ratio < _PRINTABLE_RATIO_FLOOR:
        reasons.append(
            f"printable-ratio: {ratio:.1%} of characters are printable "
            f"({nonprintable_count} non-printable char(s) found; floor "
            f"{_PRINTABLE_RATIO_FLOOR:.0%}) — glyph-index-as-codepoint corruption "
            f"signature (broken/custom PDF font encoding)"
        )

    # Scan-pipeline provenance ADVISORY -- deliberately NEVER appended to
    # `reasons` (which drives the exit-3 QUALITY GATE FAILED path above) and
    # NEVER used to select a converter tier: scan provenance does not predict
    # which remedy, or whether any remedy, a document needs (see
    # scan_pipeline_provenance's own docstring for the measured counter-
    # examples). This is a metadata-only heads-up for manual review, nothing
    # more. Read doc.metadata defensively -- it can be None for some
    # documents -- and degrade to no advisory on any failure; an unreadable
    # metadata dict must never break a conversion that would otherwise
    # succeed.
    try:
        gate_meta = doc.metadata or {}
        if scan_pipeline_provenance(gate_meta.get("creator", ""), gate_meta.get("producer", "")):
            print(
                "[convert] ADVISORY: scan-pipeline provenance detected from Creator/Producer "
                "metadata — recommend manual spot-check. This is NOT a quality-gate failure. "
                "If a spot-check finds a degraded/poor-vintage text layer, re-OCR first, then "
                f"reconvert: {ocr_remedy_command(pdf_path, force=True)}.",
                file=sys.stderr,
            )
    except Exception:
        pass

    return reasons


# ============================================================
# SHARED REMEDY-HINT EMITTER
#
# ONE definition, used by BOTH text-layer failure paths below (the exit-2
# no-text-layer path and the exit-3 quality-gate-rejection path) — so the
# actual remedy command has exactly one place to update. As of this phase
# `LITERATURE_CONVERTER=ocr` does not exist yet, so this names the manual
# `ocrmypdf` invocation directly; a later phase updates ONLY this function's
# body to name `LITERATURE_CONVERTER=ocr` (and, for the force=True case,
# `LITERATURE_OCR_FORCE=1`) once that mode lands, without touching either
# call site below.
# ============================================================

def ocr_remedy_command(input_path, force=False):
    # Phase 3 update: LITERATURE_CONVERTER=ocr now exists (and
    # LITERATURE_OCR_FORCE=1 for the force=True/Class B case) -- this is the
    # ONE place that changed; both call sites below are untouched.
    env = "LITERATURE_OCR_FORCE=1 LITERATURE_CONVERTER=ocr" if force else "LITERATURE_CONVERTER=ocr"
    output_dir = os.path.dirname(out_path) or "."
    return f"{env} literature-convert.sh {input_path} {output_dir}"


# A genuinely image-only PDF converted via the MANDATORY FALLBACK tier does
# NOT produce an empty string: extract_blocks_mode()/extract_dict_mode()
# (and their TOC/heuristic callers) emit this literal placeholder for every
# image XObject block, so a page consisting entirely of one embedded scan
# image still "extracts" as non-empty content that would otherwise slip
# past the `not content.strip()` check below and silently succeed with a
# useless one-line ".md" (discovered while verifying this task's image-only
# fixture against LITERATURE_CONVERTER=auto with the primary tier
# unavailable -- the realistic path most operators without a provisioned
# pymupdf4llm venv actually take).
_FIGURE_PLACEHOLDER = "[figure omitted]"


def _is_placeholder_only(text):
    """True if `text` carries no real extracted content beyond the fallback
    tier's own image placeholders (and surrounding whitespace/markdown
    noise)."""
    return not text.replace(_FIGURE_PLACEHOLDER, "").strip()


# ============================================================
# MAIN
# ============================================================

content = None
engine_used = None

if mode != "fallback_only":
    content = try_pymupdf4llm()
    if content is not None:
        engine_used = "pymupdf4llm"
    elif mode == "primary_only":
        print("[convert] LITERATURE_CONVERTER=pymupdf4llm requested but the primary tier failed — refusing to silently substitute a different engine.", file=sys.stderr)
        sys.exit(2)

if content is None:
    log_reason = "forced" if mode == "fallback_only" else "primary tier unavailable/failed"
    print(f"[convert] Using mandatory PyMuPDF column-clustering fallback tier ({log_reason})", file=sys.stderr)
    content, engine_used = try_pymupdf_fallback()

if not content or _is_placeholder_only(content):
    print(
        "[convert] NO TEXT LAYER: all engine tiers produced empty output — this PDF "
        "appears to have no extractable text layer at all (likely a scanned, "
        "image-only document). Remedy: OCR it first, then reconvert the OCR'd "
        f"output, e.g.: {ocr_remedy_command(pdf_path)}",
        file=sys.stderr,
    )
    sys.exit(2)

print(f"[convert] Engine used: {engine_used}", file=sys.stderr)

gate_doc = fitz.open(pdf_path)
try:
    gate_reasons = run_quality_gate(content, gate_doc)
finally:
    gate_doc.close()

if gate_reasons:
    with open(rejected_path, "w", encoding="utf-8") as f:
        f.write(content)
    print(f"[convert] QUALITY GATE FAILED ({engine_used}): " + "; ".join(gate_reasons), file=sys.stderr)
    print(f"[convert] Rejected output written to: {rejected_path} (final .md NOT written)", file=sys.stderr)
    print(
        "[convert] Remedy: if this is a structuring artifact introduced by the "
        "pymupdf4llm engine (Class A), try LITERATURE_CONVERTER=fallback and "
        "reconvert. If it is a degraded/poor-vintage text layer already present "
        f"in the source (Class B), re-OCR first, then reconvert: "
        f"{ocr_remedy_command(pdf_path, force=True)}. See "
        "context/guides/literature-organization.md's \"Converter Tier Selection\" "
        "section to tell the two apart.",
        file=sys.stderr,
    )
    sys.exit(3)

with open(out_path, "w", encoding="utf-8") as f:
    f.write(content)

heading_count = content.count("\n#")
word_count = len(content.split())
math_count = content.count(r"\$\$") + content.count(r"\begin{")
print("[convert] Quality gate: PASSED", file=sys.stderr)
print(f"[convert] Metrics: headings={heading_count} words={word_count} math={math_count} engine={engine_used}", file=sys.stderr)
print(f"[convert] Output: {out_path}", file=sys.stderr)
sys.exit(0)
PYEOF
  return $?
}

# Explicit, best-effort, NOT part of 'auto': plain pdftotext with no
# layout-preserving flag. No heading detection. Manual escape hatch only
# (e.g. PyMuPDF itself broken).
try_pdftotext_explicit() {
  local input="$1" output="$2"

  if ! command -v pdftotext >/dev/null 2>&1; then
    log "pdftotext: not available"
    return 1
  fi

  log "Trying pdftotext (plain, no layout-preserving flag — explicit override only)..."
  if pdftotext "$input" - 2>/dev/null > "$output"; then
    local title tmp
    title=$(basename "$input" .pdf | tr '_' ' ')
    tmp=$(mktemp)
    { echo "# $title"; echo ""; cat "$output"; } > "$tmp"
    mv "$tmp" "$output"
    log "pdftotext: success (no heading detection)"
    return 0
  fi
  return 1
}

# Explicit, operator-invoked, NEVER part of 'auto': OCRs a scanned/image-only
# (or poor-vintage-OCR) PDF via ocrmypdf, then feeds the OCR'd result through
# the unified engine's mandatory fallback tier (no venv dependency needed --
# see the run_unified_engine call below) for normalization and the quality
# gate, unchanged. A document-scale OCR pass is minutes-long; running it
# automatically inside literature-ingest.sh's batch loop would silently
# balloon wall-clock time on a large scanned document, so this mode is
# reachable ONLY via an explicit LITERATURE_CONVERTER=ocr -- do not widen
# this into 'auto's automatic engine-availability chain.
#
# ocrmypdf/tesseract are an external, ungoverned dependency this repo does
# not provision or version-pin (unlike the primary tier's pinned uv venv --
# see literature-pyenv-provision.sh): detection is graceful `command -v`
# only, and absence degrades to a clear stderr message and a non-zero
# return, never a crash and never a silent fallthrough to a different engine.
try_ocr_explicit() {
  local input="$1" output="$2"

  if ! command -v ocrmypdf >/dev/null 2>&1; then
    log "ocrmypdf: not available -- LITERATURE_CONVERTER=ocr requires it (and tesseract) to be installed and on PATH. Not provisioned by this repo; install via your system package manager."
    return 1
  fi

  # LITERATURE_OCR_FORCE=1 is the explicit, documented opt-in for the
  # poor-vintage (Class B) case: an existing, already-present but degraded
  # text layer. --force-ocr RASTERIZES EVERY PAGE and DISCARDS any existing
  # text layer -- destructive, and must never become a default anywhere. The
  # default (unset/0) uses --skip-text: OCR only pages with no existing text
  # layer at all, which is correct and non-destructive for the absence
  # (Class C / no-text-layer) case this mode primarily targets.
  local mode_flag="--skip-text"
  local mode_note="skip-text (default: OCR only pages with no existing text layer; non-destructive)"
  if [ "${LITERATURE_OCR_FORCE:-0}" = "1" ]; then
    mode_flag="--force-ocr"
    mode_note="force-ocr (LITERATURE_OCR_FORCE=1: rasterizes EVERY page and discards any existing text layer -- destructive; use only for a confirmed degraded/poor-vintage text layer)"
  fi

  local page_count
  page_count=$(python3 -c "import fitz, sys; print(len(fitz.open(sys.argv[1])))" "$input" 2>/dev/null || echo "unknown")
  log "Starting ocrmypdf ($mode_note) on $input ($page_count page(s)) -- this can take several minutes on a large scanned document..."

  local tmp_pdf
  tmp_pdf=$(mktemp --suffix=.pdf)

  if ! ocrmypdf "$mode_flag" "$input" "$tmp_pdf" 2>&1 | sed 's/^/[convert]   ocrmypdf: /' >&2; then
    log "ocrmypdf failed for: $input"
    rm -f "$tmp_pdf"
    return 1
  fi

  log "ocrmypdf: success -- feeding the OCR'd output through the mandatory PyMuPDF column-clustering fallback tier (no venv dependency) for normalization and the quality gate"
  run_unified_engine "$tmp_pdf" "$output" "fallback_only"
  local engine_exit=$?
  rm -f "$tmp_pdf"
  return $engine_exit
}

# DJVU conversion via djvutxt, or djvups | ps2pdf chain into the unified engine
try_djvu() {
  local input="$1" output="$2"

  if command -v djvutxt >/dev/null 2>&1; then
    log "Converting DJVU with djvutxt..."
    if djvutxt "$input" "$output" 2>/dev/null; then
      log "djvutxt: success"
      return 0
    fi
  fi

  if command -v djvups >/dev/null 2>&1 && command -v ps2pdf >/dev/null 2>&1; then
    local tmp_pdf
    tmp_pdf=$(mktemp --suffix=.pdf)
    log "Converting DJVU via djvups | ps2pdf..."
    if djvups "$input" | ps2pdf - "$tmp_pdf" 2>/dev/null; then
      if run_unified_engine "$tmp_pdf" "$output" "$ENGINE_MODE"; then
        rm -f "$tmp_pdf"
        return 0
      fi
    fi
    rm -f "$tmp_pdf"
  fi

  log "DJVU conversion: all methods failed"
  return 1
}

# --- Main conversion logic ---
log "Converting: $INPUT -> $OUTPUT_MD"

CONVERTED=0
GATE_FAILED=0

if [ "$FILE_TYPE" == "djvu" ]; then
  if try_djvu "$INPUT" "$OUTPUT_MD"; then
    CONVERTED=1
  fi
else
  if [ "$ENGINE_MODE" == "pdftotext_explicit" ]; then
    try_pdftotext_explicit "$INPUT" "$OUTPUT_MD" && CONVERTED=1 || true
  elif [ "$ENGINE_MODE" == "ocr_explicit" ]; then
    # Do NOT copy the pdftotext branch's `&& CONVERTED=1` form above — this
    # branch runs through run_unified_engine (via try_ocr_explicit) and can
    # legitimately return 3 (quality-gate rejection); the `&&` form would
    # silently discard that distinction and treat a gate-rejected post-OCR
    # document as a generic hard failure instead.
    try_ocr_explicit "$INPUT" "$OUTPUT_MD"
    OCR_EXIT=$?
    case "$OCR_EXIT" in
      0) CONVERTED=1 ;;
      3) GATE_FAILED=1 ;;
      *) : ;;  # ocrmypdf missing/failed, or the fallback tier still produced empty output — CONVERTED stays 0
    esac
  else
    run_unified_engine "$INPUT" "$OUTPUT_MD" "$ENGINE_MODE"
    ENGINE_EXIT=$?
    case "$ENGINE_EXIT" in
      0) CONVERTED=1 ;;
      3) GATE_FAILED=1 ;;
      *) : ;;  # 2 (or any other) — all tiers failed; CONVERTED stays 0
    esac
  fi
fi

if [ "$GATE_FAILED" -eq 1 ]; then
  # Loud-failure contract: quality gate rejected the output. Do NOT write the
  # final .md; the .rejected sibling was already written by the Python engine.
  exit 3
fi

if [ "$CONVERTED" -eq 0 ]; then
  log "All converters failed for: $INPUT — see the per-tier error(s) logged above for the specific cause and its remedy (e.g. a missing DJVU tool, or a NO TEXT LAYER marker naming an OCR remedy for a scanned, image-only PDF)."
  exit 2
fi

# Report quality metrics (informational only — NOT a correctness signal; the
# quality gate above is the correctness signal and already passed if we reach
# this line with CONVERTED=1 via run_unified_engine, or ran an explicit-override
# tier that has no gate of its own).
if [ -f "$OUTPUT_MD" ]; then
  # grep -c always prints a numeric count (0 included) even on no match, and
  # wc -w always succeeds on a readable file — no `|| echo 0` fallback needed;
  # that pattern previously double-printed "0\n0" when a count was zero
  # (grep -c's own zero line, THEN the OR-fallback echo, both captured by the
  # command substitution) and garbled this log line.
  HEADING_COUNT=$(grep -cE '^#{1,4} ' "$OUTPUT_MD" 2>/dev/null)
  WORD_COUNT=$(wc -w < "$OUTPUT_MD" 2>/dev/null | tr -d ' ')
  MATH_COUNT=$(grep -cE '\$\$|\\begin\{' "$OUTPUT_MD" 2>/dev/null)
  log "Metrics: headings=$HEADING_COUNT words=$WORD_COUNT math=$MATH_COUNT"
fi

log "Success: $OUTPUT_MD (doc_id: $DOC_ID)"
echo "$DOC_ID"  # stdout: the derived doc_id for use by caller
exit 0
