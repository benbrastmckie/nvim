# Anchor-Pointer Convention

**Created**: 2026-11-05
**Purpose**: Define the collapsed-block shape used when a markdown block restated across
multiple files is pointed at one durable anchor instead of being copy-pasted
**Audience**: Anyone editing markdown under `agent-system/extensions/**`

---

## What a Collapsed Block Looks Like

A collapsed block replaces a multi-line restatement with a **one-line reference** naming the
anchor's path and the exact section heading that owns the content, plus whatever the collapsing
file's own content genuinely varies (a value, a name, a per-file parameter) kept inline:

```
### Stage 0: Initialize Early Metadata

**CRITICAL**: Create metadata file BEFORE any substantive work. See
`context/patterns/early-metadata-pattern.md` § "Stage 0: Initial Metadata Creation" for the full
procedure and JSON shape. Use `agent_type: "nix-implementation-agent"` and
`delegation_path: ["orchestrator", "implement", "nix-implementation-agent"]`.
```

The reference names the anchor by repo-relative path (resolved from the extension root, matching
how this corpus already cites other standards/patterns files) and the heading text verbatim, so a
reader or a lint can locate the owning section without re-deriving it. A block legitimately
anchored by **two** different documents (e.g. the general procedure in one pattern file, a
narrower sub-obligation in a format file's own section) names both pointers rather than forcing
an artificial single anchor.

## Hard Exclusion Classes: Duplication That Must Not Be Collapsed

Not every instance of restated markdown is safe to collapse, consolidate, deduplicate, or
template-extract. This governs any change that removes or templates duplicated markdown —
consolidation, corpus reduction, dedup, template extraction, a pointer collapse — not only the
anchor-pointer collapse-candidate selection described above. Two classes are excluded on sight,
before any such pass enumerates candidates, and the set is not closed: a future enforcer joins
the first class the moment it exists, without this document being amended to add a count.

1. **Gate-required restatement.** A lint or gate performs a literal-presence check against the
   file's own text (not against a pointer) — collapsing, renaming, merging, or templating that
   text changes what the gate finds, because the gate reads the file directly rather than
   following a reference. That is a **behaviour change to the gate**, not a cleanup, and it is
   the dangerous case: the consolidation itself will appear to succeed, and only a passing or
   failing or silently-narrowed gate run afterward reveals that its finding set moved.

   **Derivation rule** (the load-bearing part — follow this; never copy a list into this
   document). Enumerate the enforcing scripts under `scripts/lint/`. For each one, read its own
   path-variable declarations near the top of the file (variables shaped like `*_FRAGMENT`, or a
   constant naming a standard document the script treats as authoritative) and its own
   literal-text or literal-heading predicates (the pattern-match assertions inside its check
   functions). The exclusion set is whatever those currently resolve to, at the time of the
   pass — this document names no path, no variable name, and no fixed count, because a copied
   list rots exactly as an undiscoverable task-local note once did, and rots in the more
   dangerous direction: it asserts a fragment is safe to collapse after the enforcer has already
   moved on to reading a different one. A future enforcer joins this class when a future author
   re-derives it from its own source and adds another worked example below — never by extending
   a canonical list here.

   The following worked examples illustrate the class; they are not exhaustive, and a newly
   discovered enforcer is added by appending another worked example, never a path or a count:
   - `lint-agent-contracts.sh` reads an expected bullet or fenced-template block out of a
     fragment file at runtime and fails any in-scope agent contract whose own file does not carry
     a verbatim copy of it — its own header states the rationale: the fragment stays
     load-bearing rather than decorative precisely because the lint reads it live instead of
     trusting a hardcoded expectation.
   - `lint-postflight-boundary.sh` asserts one literal section heading via a pattern anchored to
     that exact heading text, and records a missing heading as a named violation — its own
     adjacent comment states why it is anchored to that specific heading rather than to any
     similarly-worded heading, since an unrelated section with a superficially similar name may
     legitimately exist elsewhere in the same corpus.

   The magnitude is large enough to matter before a pass starts, not only after a gate breaks: on
   the order of a quarter of the apparently-removable duplicated markdown in this corpus falls
   into this class as of this writing. Re-measure it by the derivation rule above — enumerate the
   enforcing predicates, then count the lines those predicates pin — rather than trusting any
   number carried here, including this one.
2. **Deliberate inlining.** An extension's own documentation states that a body of content is
   carried inline, adapted per destination file, rather than referenced by pointer (the email
   extension's safety-invariant content is the known case as of this writing). Recognize this
   class by checking whether the destination extension's own `CLAUDE.md` pointer section
   documents that convention for the content in question.

A block in either class is not collapsed, however many files restate it.

This class and `## The Regression Lint` below are opposite-polarity halves of the same
gate-managed-duplication picture, and must not be conflated: the regression lint forbids
*reintroducing* text into a file a collapse has already removed it from, driven by a permanent
registry of already-collapsed blocks, while the exclusion class above forbids *removing* text
in the first place from a file a gate still reads live. One guards a collapse already made; the
other decides whether a collapse should be made at all.

## The Claim-Retention Obligation

Collapsing a block is not just a line-count exercise — it must not lose a claim a reader could
previously verify in place. Every collapse records a **ledger entry** naming:

- the file collapsed and the block removed from it,
- every verifiable claim that block made (not a paraphrase of the whole block — the individual
  facts a reader could have checked), and
- the anchor section that retains each named claim, confirmed by re-reading that anchor at
  collapse time (not assumed from an earlier measurement pass).

A collapse with no ledger entry, or a ledger entry whose claims are not re-confirmed against the
anchor's current text, is incomplete. The ledger lives in the consolidation task's own plan
artifact, not in this standard, since this standard is permanent and the ledger is per-collapse
provenance.

## The Regression Lint

A collapsed block's defining risk is silent regression: a future edit reintroduces the restated
text in a file that already carries the pointer, or in a new file that never needed it in the
first place, quietly re-growing the duplication this convention removed. `lint/lint-anchor-
pointer-collapse.sh` guards against the first case: it reads a permanent registry
(`lint/collapsed-blocks/registry.tsv`) naming, per already-collapsed file, the exact block text
that must not reappear there, and fails if it does. Adding a newly collapsed file is a **data
edit** to that registry (append a row and a block-text file), never a change to the lint's own
code — see that script's own header for the registry format and the deliberate per-file scope
(it does not scan the whole corpus for every not-yet-migrated instance of the same text, since a
block mid-migration legitimately still exists in files no phase has reached yet).

## Discovery Path

A duplication-removing pass — consolidation, corpus reduction, dedup, or template extraction —
is expected to reach this section before it plans, not discover the exclusion classes above by
way of a gate that broke. A pass that has not read this section has not established which of its
candidates are load-bearing, and its measured reduction opportunity is therefore unverified.
Four independent hooks exist for this purpose:

- **Context-index keyword search.** This document's own index entry carries keywords naming the
  exclusion classes, so a pass searching by term finds it without knowing this filename.
- **The task-decomposition workflow's consolidation pattern.** A consolidation or dedup phase
  planned through the planning-decomposition workflow is pointed at this section as its first
  step, before any candidate enumeration.
- **The documentation-standards record's related-standards list.** Work typed as documentation
  work is pointed here from that record's own related-standards list.
- **Each enforcing lint's own header.** Anyone reading a gate's script before touching a fragment
  it reads finds a pointer to this section in that script's own header comment, adjacent to the
  existing rationale comment for that gate's check.
