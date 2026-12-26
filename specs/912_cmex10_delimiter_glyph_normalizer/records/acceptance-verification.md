# Acceptance Verification: CMEX10 Delimiter Normalizer

## Redeploy

`bash .claude/scripts/deploy-headless.sh` ran and landed the deployed tree (`RESULT=landed_verify_red`
— the deploy itself succeeded; the one failing fast-gate check is unrelated, see "Unrelated
Finding" below). The deployed copy of `literature-convert.sh --self-test` was run directly
against the regenerated tree and all fixtures passed, including the new CMEX10 ones, confirming
the deployed tree (not just the source store) carries this task's fix.

## Documents Obtained

All three documents the dispatch named were obtained this phase (none were locally present, per
the research report's own prior search):

| Document | Source | Obtained |
|---|---|---|
| arXiv 2312.00990 (Niu and Spivak, "Polynomial Functors: A Mathematical Theory of Interaction") | `https://arxiv.org/pdf/2312.00990` | Yes |
| arXiv 1803.05316 (Fong and Spivak, "Seven Sketches in Compositionality") | `https://arxiv.org/pdf/1803.05316` | Yes |
| EPTCS ACT2022.19 (Spivak, "Polynomial Functors and Shannon Entropy") | `https://eptcs.web.cse.unsw.edu.au/paper.cgi?ACT2022.19.pdf` (the direct `.cgi?...` URL redirects to an HTML landing page; the real PDF needs the `.pdf` suffix on the same query string, found via that page's own `citation_pdf_url` meta tag) | Yes |

Each PDF's first-page text was read directly to confirm correct paper identity (title/authors
match) before use.

## Important Correction to the Dispatch's Own Premise

The dispatch's "Measured evidence" bullet attributes all three named documents' NUL-byte quality-
gate failures (44, 43, and 7 NULs respectively) to CMEX10. **This is only true for one of the
three.** A full-document font census (`doc.get_page_fonts()` over every page, matched via
`is_cmex10_font`) found:

- **EPTCS ACT2022.19**: CMEX10 present (`HHPIUW+CMEX10`). This is the document the dispatch's own
  four-slot rendering evidence and quoted display-math example ("(A,B) tensor ( (A1,B1)+(A2,B2) )")
  came from.
- **arXiv 2312.00990**: CMEX10 **absent** across all 372 pages. Its 44 NUL bytes (matching the
  dispatch's own cited count exactly) are entirely attributable to a per-span font named `txexs`
  (part of the `txfonts`/TX Fonts LaTeX math-extension package — not CMEX10, not Computer Modern
  at all).
- **arXiv 1803.05316**: CMEX10 **absent** across all 353 pages. Its 43 NUL bytes (again matching
  the dispatch's own cited count exactly) are likewise entirely attributable to `txexs`.

This was confirmed by tabulating NUL occurrences per span font directly against both PDFs: every
single NUL in both documents traces to a `txexs` span, zero to any CMEX10 span (there are none).
`txexs`/`txsyc`/`txsyb`/`zplx-regular` are a different math-extension font family entirely,
explicitly out of this task's scope (the task title and the plan's own Non-Goals name "other
METAFONT symbol fonts" as a follow-up, not this task). This is a **font-family mismatch in the
dispatch's own originally-recorded evidence**, not a flaw in this task's fix: the fix is
font-gated specifically to CMEX10 and correctly leaves these two documents' `txexs` control bytes
untouched, because they are not CMEX10's delimiter codes.

## Per-Document Verification

### EPTCS ACT2022.19 (CMEX10 present — full acceptance)

Before this fix (reproduced via the pre-change baseline script): `pymupdf-fallback-toc` engine,
quality gate failed on BOTH `sentence-boundary-glue` (3 fusions) and `control-character` (NUL
bytes from CMEX10 spans).

After this fix: quality gate still fails, but **only** on `sentence-boundary-glue: 3 zero-space
word/sentence-fusion transition(s) found` — the `control-character` reason is **gone entirely**.
This is the dispatch's own explicitly out-of-scope, separately-flagged issue ("Related but
separate gate observation... the sentence-boundary-glue check fires on legitimate bibliography
text... under its period-only lowercase-dot-uppercase rule"), not a CMEX10 defect — so this
document's remaining gate failure is expected and out of scope here, exactly as the dispatch's
own note anticipates.

**Display-math passages read against the rendered PDF** (rendered at 150dpi via `pdftoppm` and
viewed directly):

- Page 8, Proposition 3.5's proof (distributivity of ⊗ over +): the rendered PDF shows
  `(A,B)⊗((A1,B1)+(A2,B2)) ≅ (A(A1+A2),B^(A1+A2)(B1B2)^A) ≅ ... ≅ ((A,B)⊗(A1,B1))+((A,B)⊗(A2,B2))`
  using nested size-graded parentheses throughout. The repaired extraction now reads:
  `(A,B)⊗ ( (A1,B1)+(A2,B2) ) ≅ ( A(A1 +A2),BA1+A2(B1B2)A) ... ≅ ( (A,B)⊗(A1,B1))+((A,B)⊗(A2,B2) ) .`
  — every delimiter position renders as `(`/`)`, matching the rendered PDF. This is the exact
  passage the dispatch's own quoted example paraphrases ("(A,B) tensor ( (A1,B1)+(A2,B2) )").
- Page 9, Remark 3.7 (the closure operation): the rendered PDF shows
  `[(A1,B1),(A2,B2)] := ((√[A2]{B1})^A1 × (√[A1]{B2})^A2)^(1/(A1A2))`-shaped content with an
  outer big paren nested around an inner expression. The repaired extraction reads
  `[(A1,B1),(A2,B2)] := ( AA1 2 BB2 1 , A1B2 ) .` — the delimiters are now `(`/`)` (the
  exponent/subscript run-together inside is a separate, pre-existing superscript-extraction
  limitation of the fallback tier, unrelated to CMEX10 and out of this task's scope).
- Page 2 and page 11 also carry CMEX10 delimiter substitutions (parens at the intermediate
  "Big" size); spot-read and confirmed correct in the same way.

**Verdict**: CMEX10 delimiters in this document are now read and rendered correctly, matching the
source PDF. This was the dispatch's own originally-measured-evidence document, and the fix fully
resolves its control-character quality-gate failure.

### arXiv 2312.00990 and arXiv 1803.05316 (CMEX10 absent — byte-for-byte-unchanged, not applicable)

Since neither document contains a CMEX10 font at all, this task's fix is a no-op on both by
construction. Confirmed directly: converting each through BOTH the pre-change baseline script
and this task's current script (same `LITERATURE_CONVERTER=fallback` invocation) produced
byte-for-byte **identical** `.rejected` output in both cases — this doubles as the plan's required
"a document with no CMEX10 font converts byte-for-byte identically" acceptance check, using two
additional real documents beyond the one already confirmed during Phase 2 (a non-CMEX10 document
from the local corpus).

Both documents still fail the quality gate after this fix, for the same `txexs`-caused
control-character count as before (44 and 43 NULs respectively) plus (for 1803.05316 and
2312.00990) a pre-existing `sentence-boundary-glue` finding. This is expected and out of
scope: these two documents' delimiter-rendering defect is a different font family's problem,
not this task's.

### venema PDF (already covered in Phase 2; re-confirmed against the deployed tree)

Reproduced live during Phase 2 against the source-store script and re-confirmed here against the
deployed tree: control-byte tally before `{0x0:23, 0x1:7, 0x10:11, 0x11:13, 0x12:13, 0x13:2,
0x2:8, 0xe:1, 0x1b:4}` (23 total NULs); after, `{0x0:16, 0x2:8, 0xe:1, 0x10:8, 0x11:10, 0x12:11,
0x1b:4}` (16 NULs) — the residual tally is an EXACT match to this document's own independently
measured `LINE10` font census (`{0x00: 16, 0x02: 8, 0x0E: 1, 0x10: 8, 0x11: 10, 0x12: 11, 0x1B:
4}`, per the research report), meaning every CMEX10-attributable occurrence of every one of these
codes was corrected and every LINE10-attributable occurrence was correctly left untouched. A
direct per-span check (`substitute_cmex10_span` applied to every CMEX10-font span containing a
control byte) confirmed correct substitutions in place (e.g. page 25: `'\x00P'` -> `'(P'`,
`'\x10Y'` -> `'(Y'`).

### No-CMEX10 real-corpus document (Phase 2 check, independent of the three named documents)

`alechinamendlerdepaivaritter_2001_categorical_and_kripke_semantics_for_constructive_s4/source.pdf`
(confirmed no CMEX10 font across all 20 pages): byte-for-byte identical `.rejected` output
before/after this task's change.

## Summary

- CMEX10 delimiter rendering is confirmed correct against a rendered PDF for the one named
  document that actually contains CMEX10 (EPTCS ACT2022.19) and for the venema PDF.
- The two other named documents (arXiv 2312.00990, arXiv 1803.05316) do not contain CMEX10 at
  all; their NUL-byte gate failures are a different, unrelated font family's defect, correctly
  left unmodified by this task's font-gated fix. This is a correction to the dispatch's own
  recorded premise, not a verification gap.
- The no-CMEX10 byte-for-byte-unchanged acceptance criterion is confirmed on three independent
  real documents (the two arXiv papers above, plus the Alechin et al. S4 paper).
- A green quality gate was never used as the sole acceptance signal, per the dispatch's own
  instruction; every verdict above is grounded in a direct read of rendered PDF pages against the
  corresponding extracted text, or in an exact per-font control-byte tally.

## Phase 3 Verification Notes (Batch Gate Deferral)

`bash .claude/scripts/deploy-headless.sh` ran (the `__WHOLE_TREE__` declared edit) and its own
fast-gate battery ran as part of that call; the one failure it reported
(`lint-postflight-boundary.sh` on an unrelated `typescript` extension skill file, last touched by
a different, unrelated task per `git log`) is recorded separately via `issue-record.sh` and is
not attributed to this phase. `bash .claude/scripts/verify-touched.sh --task-dir ... specs/
912_cmex10_delimiter_glyph_normalizer/records/acceptance-verification.md` (this phase's own
concrete touched path, since `__WHOLE_TREE__` is a declared symbolic subject covered by the
redeploy's own fast-gate battery rather than a literal path argument) ran the `--cost-class` free
fallback suite set (103 passed, 0 failed) and then refused with a `FINDING`-prefixed
zero-real-coverage verdict for this one `specs/**` record path, which maps to no suite, no
NO-SUITE-BY-CLASS lint, and no project gate. This is the expected NO-APPLICABLE-NARROWING-FORM
outcome for a plain record file, not a failure; it is recorded as owed in this task's own
`records/full-sweep-owed.jsonl` and deferred, never forgiven, to the once-per-batch
`verify-deploy.sh` close. No independent full gate sweep was run in this phase, per the Batch
Gate Deferral directive.
