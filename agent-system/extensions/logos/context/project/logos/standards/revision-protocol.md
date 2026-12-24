# The seven-pass revision protocol

Rule L40, with seven named passes. A reviewing agent applies the passes in order to one drafted
section. A pass fails on its first failed criterion; the section returns to the writer with the
failing rule numbers and line numbers, and the protocol restarts at pass 1 once the writer has
revised, because a cut can remove a defining occurrence and a split sentence can add a new
reference that pass 1 alone would catch.

## L40. The seven passes

**Pass 1. Order.**
- Run `forward-refs` (`ordering-and-references.md` L22) and check for promise-word phrasing
  ("as we will see", "below", "later", "return to") by the reader.
- Run `term-order` (L21) for every registered term's first use.
- Confirm the chapter opens with one sentence naming what it establishes and one line of
  backward-only dependencies, with no outline of its own sections.
- Pass: no forward reference outside the two licensed pointers (L22), no term before its
  definition, no "above" or "below" used as a backward-reference substitute (`ordering-and-
  references.md` L24 requires a label instead).

**Pass 2. Terminology.**
- Check the five reserved words (`terminology.md` L35) for sense, not just presence.
- Confirm one defining occurrence for each new term, inside the right environment
  (`term-registry`, `terminology.md` L36; `statement-environments.md` L14).
- Confirm no term has drifted to a second spelling for the same notion elsewhere in the section.
- Pass: every flagged reserved word is used in its fixed sense, and every new term has exactly
  one defining occurrence in the registry.

**Pass 3. Environments.**
- Apply the decision procedure (`statement-environments.md` L14) to each environment and to each
  paragraph that asserts something needing proof.
- Check labels (L15), the shared counter (L16), and titles (L17).
- Confirm no proof, sketch, or lemma in a chapter file (`proofs-in-appendix.md` L18), and exactly
  one proof per provable statement (L19).
- Pass: every environment is the one the procedure selects, and every provable statement has
  exactly one proof, placed in the appendix.

**Pass 4. Lean citation and tables.**
- Check every `#leansrc`, `#leanref`, and `correspondence.typ` line resolves (`lean-citation.md`
  L37–L39).
- Check table size against the advisory threshold (`tables-and-figures.md` L26) and that every
  figure or table reference follows its target (L28).
- Pass: every Lean pointer resolves, and no table exceeds the advisory threshold without a stated
  reason for the exception.

**Pass 5. Sentences and punctuation.**
- Run the mechanical checks of `writing-style.md` L1 (semicolons) and L6 (one sentence per
  line).
- Read L2 through L5 and L7 through L13 by the reader: colons, dashes, footnotes, sentence
  length, paragraph structure, topic sentences, person and tense, filler and hedging, direct
  questions, announcements, and restatement.
- Pass: no mechanical match that judgment does not clear, and the first sentence of each
  paragraph gives the section's point when read in sequence.

**Pass 6. Insight.**
- For each `definition` with conditions, confirm the unpacking prose names each condition and
  what it excludes, and confirm the worked example of what the definition rules out.
- For each result, confirm the stated reason (`proofs-in-appendix.md` L20) names the feature of
  the definitions the result turns on, rather than repeating the formula in words.
- Pass: each definition and each result carries its own sentence of insight, and no sentence of
  insight digresses into material the statement does not use.

**Pass 7. Cuts.**
- Apply the deletion test to every sentence outside an environment (`writing-style.md` L13):
  delete it and ask whether a claim is lost.
- Run the announcement check (L12) and the filler/hedge check (L10) a second time, since a cut in
  pass 5 can introduce a new announcement sentence to bridge the gap it leaves.
- Pass: the reviewer can name, for every remaining sentence, the claim that would be lost without
  it.

- Why: passes 1 to 3 concern structure and come first, because a structural fault (a forward
  reference, a misused environment) makes sentence-level polish on the same section wasted work;
  passes 4 to 7 presuppose the structure is already sound.
- Compliant: a section that passes 1 through 7 in order, with no restart.
- Non-compliant: a reviewing agent that starts at pass 5 (sentence-level) on a section that still
  has a forward reference, polishing prose that pass 1 will later require rewriting.
- Check: by-the-reader. Each pass names the mechanical lints it reuses; the protocol's own
  ordering and restart rule is not itself lint-checkable.
