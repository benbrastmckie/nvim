# Research Report: Task #521

**Task**: 521 - lint-agent-contracts.sh Check N completeness-net glob does not match the
`-implement-agent.md` naming variant
**Started**: 2026-12-02T00:00:00Z
**Completed**: 2026-12-02T00:00:00Z
**Effort**: small (single-file script change + test fixture confirmation)
**Dependencies**: None
**Sources/Inputs**:
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` (Check N, Check G, Check C,
  Check J, Check M, `enumerate_dispatchable_agents()`)
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` (Check N fixtures)
- `agent-system/extensions/*/manifest.json` (`routing_agents.implement`/`.research` blocks,
  queried across all 19 manifests)
- `agent-system/extensions/core/scripts/lib/manifest-routing-lib.sh`
- Live codebase enumeration via `find`/`diff` (reported below)
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The dispatch's claim is confirmed exactly as stated: `*implementation*agent.md` misses
  `epidemiology/agents/epi-implement-agent.md` and `founder/agents/founder-implement-agent.md`,
  and `CHECK_G_EXCLUDED_RELATIVE_PATHS`' `epi-implement-agent.md` entry is genuinely dead code
  under Check N's Net 1 today (the glob never reaches it, so the exclusion branch can never
  fire).
- These are the **only** two files affected, across all three of Check N's nets. No analogous
  `*research*agent.md` abbreviation variant exists anywhere in the corpus.
- **Recommendation: widen the glob from `*implementation*agent.md` to `*implement*agent.md`.**
  This is a strict superset match (`"implement"` is a literal prefix substring of
  `"implementation"`), verified by direct `diff` to add exactly the two missing files and zero
  others, and to leave every existing Check N fixture (including the `rogue-widget-
  implementation-agent.md` negative-control fixture) unaffected.
- The dispatch's suggested `enumerate_dispatchable_agents()` route does **not** transfer to
  Check N the way it did to Check J, and should not be taken as the task's substance without
  that caveat (detailed below) — pursuing it as literally suggested would require inventing a
  new implementation/research type-classifier that does not exist today, and the nearest
  candidate for one (reverse-enumerating `routing_agents.implement`/`.research` across every
  manifest) surfaces roughly a dozen additional, never-before-classified agent files as a side
  effect, which is a materially larger and differently-scoped change than this task's
  description describes.
- Filename normalization (renaming the two `-implement-agent.md` files to the
  `-implementation-agent.md` convention) is a legitimate root-cause fix but has a wide blast
  radius (manifest `provides.agents`/`routing_agents` entries, skill dispatch references,
  CLAUDE.md merge-source tables, docs) for a purely cosmetic consistency win, and is not
  warranted by this task's narrow defect.

## Context & Scope

The task names a single, mechanically verifiable defect: `lint-agent-contracts.sh`'s Check N
("curated-array completeness net") enumerates candidate agent files via a filename glob
(`_check_n_enumerate '*implementation*agent.md'` for Net 1/Net 2, `_check_n_enumerate
'*research*agent.md'` for Net 3) and asserts every match is accounted for in a curated in-scope
array or a recorded exclusion array. The glob for the implementation nets does not match the
`-implement-agent.md` naming variant used by two files
(`epidemiology/agents/epi-implement-agent.md`, `founder/agents/founder-implement-agent.md`),
so those two files never enter Check N's Net 1/Net 2 loops at all — not FAILed, not PASSed,
simply never visited.

Scope for this research pass: confirm the defect mechanically, enumerate every file affected
across all three nets, assess whether the dispatch's three named candidate fixes (widen the
glob / source from `enumerate_dispatchable_agents()` / normalize the naming convention) are each
viable, and recommend one. No code was changed; this is the research phase only (`.claude/
rules/source-store-deploy-boundary.md`'s Task Siting subsection is satisfied — this repository
is the source-store repository itself, and no edits were made).

## Findings

### Codebase Patterns

**The defect, confirmed exactly:**

```
$ diff <(find agent-system/extensions -path "*/agents/*implement*agent.md" -type f | sort) \
       <(find agent-system/extensions -path "*/agents/*implementation*agent.md" -type f | sort)
6,7d5
< agent-system/extensions/epidemiology/agents/epi-implement-agent.md
< agent-system/extensions/founder/agents/founder-implement-agent.md
```

These are the **only** two filenames under any `*/agents/` directory containing `implement`
without containing `implementation`. There is no analogous abbreviation for the research glob
(`*research*agent.md`) — every one of the 22 `*research*agent.md`-matching files already uses
the full `research` spelling; the task's description and this task's title both correctly scope
the defect to the implementation side only.

**Consequences, traced through each net:**

- **Net 1** (`OWNERSHIP_IN_SCOPE_RELATIVE_PATHS` vs. `CHECK_G_EXCLUDED_RELATIVE_PATHS`, Check
  G's population): `founder/agents/founder-implement-agent.md` IS present in
  `OWNERSHIP_IN_SCOPE_RELATIVE_PATHS` (lint-agent-contracts.sh:705) and
  `epidemiology/agents/epi-implement-agent.md` IS present in `CHECK_G_EXCLUDED_RELATIVE_PATHS`
  (lint-agent-contracts.sh:1485, with its own "no phase-heading marker edit instructions"
  reason comment already written). Both classifications are already correct — the arrays are
  not wrong. The defect is purely that Net 1's enumeration never reaches either file, so neither
  array membership is ever exercised by Check N today. The dispatch's claim that the
  `CHECK_G_EXCLUDED_RELATIVE_PATHS` entry for `epi-implement-agent.md` is dead code is verified
  true: no code path in the current script ever evaluates `_check_n_in_array
  "epidemiology/agents/epi-implement-agent.md" "${CHECK_G_EXCLUDED_RELATIVE_PATHS[@]}"` because
  `_check_n_enumerate '*implementation*agent.md'` never yields that path to begin with.
- **Net 2** (`IN_SCOPE_RELATIVE_PATHS`, Check C's population, unconditional/no-exclusion-array
  subset): both `epi-implement-agent.md` and `founder-implement-agent.md` ARE present in
  `IN_SCOPE_RELATIVE_PATHS` (lint-agent-contracts.sh:326, 330). Same situation: already-correct
  membership, never exercised.
- **Net 3** (research-agent net): unaffected — no file naming variant to miss.

**Widening the glob is a strict superset with zero regressions, confirmed directly:** the
`diff` above shows `*implement*agent.md` (dropping the `-ation` suffix requirement) matches
every file `*implementation*agent.md` already matches, plus exactly the two missing files, and
nothing else. Both newly-reached files resolve cleanly against their existing array membership
(`founder-implement-agent.md` → PASS via Net 1's in-scope array; `epi-implement-agent.md` →
PASS via Net 1's now-finally-live exclusion array; both already PASS via Net 2's in-scope
array). No new FAIL is introduced for any currently-passing file, and the task's own secondary
observation (the dead exclusion entry) is resolved as a side effect of the same one-line change
— the entry becomes live and exercised rather than needing separate remediation.

**Existing test-suite impact (`test-lint-agent-contracts.sh`):** the suite already carries a
negative-control fixture named `rogue-widget-implementation-agent.md` (lines ~904-978) built
specifically to prove Check N catches an unclassified glob match. `"rogue-widget-
implementation-agent.md"` continues to match `*implement*agent.md` (it contains `"implement"`
as a substring of `"implementation"`), so this fixture's assertions are unaffected by the
widened glob. The `pr-review-implementation-agent.md` fixture (negative case: recorded
exclusion, expects a PASS not a FAIL) is likewise unaffected for the same reason. A new
positive-fixture pair exercising the two real `-implement-agent.md` files (or synthetic
analogues) would still be warranted at implementation time to lock in the fix and prevent
regression, but no existing fixture needs to change.

### The `enumerate_dispatchable_agents()` route — does not transfer as suggested

The dispatch frames this as the preferred option, reasoning by analogy to Check J's own
fix: "the Check J fix established that sourcing a check's universe from a filename glob is
itself the trap, and Check J now iterates that function directly." This analogy does not
transfer cleanly, and the research found a concrete reason why:

`enumerate_dispatchable_agents()` (lint-agent-contracts.sh:220-226) returns **every**
dispatchable agent file under `$AGENTS_ROOT` — no type filtering of any kind, keyed only on the
shape-based `is_dispatchable_agent` predicate (frontmatter present, `name:` key present). Check
J's loop over this function works uniformly across every dispatchable agent because Check J's
own question ("does this file need a handoff-writing section, and if so does that section state
the artifacts requirement") is answered by **content inspection of each file itself**
(`_check_j_locate_handoff_section` returns a tri-state: has-section / "never write one" /
missing), with a small curated `CHECK_J_EXCLUDED_RELATIVE_PATHS` array for files reached only
via the forked-subagent pattern. Nothing about Check J's classification depends on the file's
*type* (implementation vs. research vs. plan vs. other) — every dispatchable agent is a
candidate handoff writer, full stop.

Check N's Net 1/Net 2/Net 3 are different in kind: they are inherently **type-partitioned**.
Net 1/Net 2 ask "is this an implementation-type agent, and if so is it accounted for"; Net 3
asks the same question for research-type agents. Swapping `_check_n_enumerate`'s glob for a bare
call to `enumerate_dispatchable_agents()` (with no type filter at all) would feed Net 1/Net 2's
loop every dispatchable agent in the corpus — including `meta-builder-agent.md`,
`scout-agent.md`, `code-reviewer-agent.md`, `roadmap-agent.md`, `reviser-agent.md`,
`spawn-agent.md`, every plan agent, every non-implementation-non-research domain agent, and so
on. None of these are present in `OWNERSHIP_IN_SCOPE_RELATIVE_PATHS`,
`CHECK_G_EXCLUDED_RELATIVE_PATHS`, or `IN_SCOPE_RELATIVE_PATHS` (correctly — they are not
implementation agents), so every one of them would newly FAIL Net 1/Net 2's "matches but is in
neither array" branch. This is not a hypothetical edge case; it is the literal, immediate
consequence of the substitution the dispatch names, and it would produce dozens of new FAILs
unrelated to the two-file defect this task describes.

A faithful version of "stop trusting a filename convention" for Check N therefore requires a
**type classifier independent of both the filename and the very arrays Check N is verifying**
(using the target arrays themselves as the classifier would make completeness circular — Check
N exists specifically to catch files that the arrays have not yet classified). The research
looked for such an independent signal and found one real candidate: each extension's
`manifest.json` already declares a `routing_agents.implement`/`.research` block mapping
task types to canonical agent names (confirmed present and populated across all 19 extension
manifests, core included — e.g. `core/manifest.json`'s `routing_agents.implement.general ==
"general-implementation-agent"`, `epidemiology/manifest.json`'s
`routing_agents.implement.epi == "epi-implement-agent"`). Reverse-enumerating every value of
every manifest's `routing_agents.implement` block, deduplicated, gives a type signal wholly
independent of filename pattern and of Check N's own target arrays.

This candidate was checked for viability and found to introduce scope well beyond the two-file
defect: the reverse-enumerated implementation-type universe includes agents such as
`filetypes/agents/docx-edit-agent.md`, `filetypes/agents/scrape-agent.md`,
`filetypes/agents/sheet-agent.md`, `filetypes/agents/presentation-agent.md`,
`filetypes/agents/filetypes-router-agent.md`, `filetypes/agents/spreadsheet-agent.md`,
`present/agents/budget-agent.md`, `present/agents/funds-agent.md`,
`present/agents/grant-agent.md`, `present/agents/timeline-agent.md`,
`present/agents/slidev-assembly-agent.md`, and `founder/agents/deck-builder-agent.md` — none
of which match either glob today, none of which have ever been evaluated against Check G's or
Check C's own classification rule ("does this agent write deliverable files outside `specs/**`
during plan execution" / "...at all"), and none of which appear in any of Check N's existing
arrays. Switching Net 1/Net 2's universe to the manifest-routing-derived set would therefore
not just close the two-file gap this task names — it would surface roughly a dozen new,
previously-unclassified files requiring a fresh human judgment call apiece, which is squarely
the kind of unbounded scope the dispatch's own territory section does not authorize and the
task's own description does not ask for.

**Conclusion on this route**: viable as a future, separately-scoped hardening of Check N (worth
recording as a follow-up, not pursuing here), but not a safe or proportionate fix for *this*
task's two-file defect, and not a drop-in analogy to Check J's fix despite the surface
resemblance.

### Filename-normalization route

Renaming `epi-implement-agent.md` → `epi-implementation-agent.md` and
`founder-implement-agent.md` → `founder-implementation-agent.md` would make the existing glob
correct without widening it, and would remove the only naming-convention inconsistency in the
entire `*/agents/` corpus (every other implementation-type agent already uses the full
`-implementation-agent.md` spelling). It was checked for blast radius: each name appears in its
own manifest's `provides.agents` array and `routing_agents.implement` block (3 occurrences per
file), in the corresponding `skill-epi-implement`/`skill-founder-implement` SKILL.md dispatch
reference, in CLAUDE.md's per-extension routing tables (epidemiology section names
`epi-implement-agent` directly in prose; founder's extension merge-source similarly), and
potentially in other scripts/docs not surveyed exhaustively in this pass (a full grep for both
exact strings across the repository would be a required first step of any implementation
attempt at this route, not performed here since the recommendation below does not select it).
This is a correct but disproportionately wide change for a cosmetic consistency fix; it is not
recommended as this task's resolution, though it remains available if the maintainers later
decide the two anomalous names are themselves worth correcting on their own merits.

## Recommendations

1. **Primary fix**: in `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh`,
   change the two `_check_n_enumerate '*implementation*agent.md'` call sites (Net 1 and Net 2,
   currently at or near lines 1567 and 1580) to `_check_n_enumerate '*implement*agent.md'`.
   Leave Net 3's `'*research*agent.md'` call unchanged (no defect there). This single-token
   change closes the reported gap completely, activates the previously dead
   `CHECK_G_EXCLUDED_RELATIVE_PATHS` entry for `epi-implement-agent.md`, introduces no new FAIL
   for any currently-passing file, and requires no change to `test-lint-agent-contracts.sh`'s
   existing fixtures.
2. Add two new positive-fixture-style assertions (or extend the existing Check N test block) in
   `test-lint-agent-contracts.sh` asserting that `epi-implement-agent.md` and
   `founder-implement-agent.md` are now actually visited by Net 1/Net 2 and PASS via their
   existing array memberships — this is the regression guard that would have caught the
   original defect, and its absence is why the glob miss went undetected until now.
3. Record the manifest-routing-reverse-enumeration idea (Finding above) as a candidate future
   task if the maintainers want Check N's implementation-net to become fully filename-
   independent — but scope it explicitly as "classify ~12 additional agent files against Check
   G's/Check C's rules," not as a transparent swap-in, since that is the actual size of the
   work once the manifest-routing universe is used.
4. Do not pursue the filename-normalization route as part of this task; it is correct but
   disproportionate, and is better left as an independent, explicitly-scoped cleanup if ever
   undertaken.

## Decisions

- Scoped this research to the two-file glob-miss defect exactly as the dispatch describes, and
  did not expand it to also re-litigate Check N's Net 3 (research net) — confirmed no analogous
  defect exists there, so no action is proposed for Net 3.
- Treated the dispatch's "prefer enumerate_dispatchable_agents() if it holds up" instruction as
  conditional, per its own wording, and determined via direct investigation that it does not
  hold up as a drop-in substitution; recommended the glob-widening alternative instead, with the
  reasoning recorded above so a planner/implementer does not need to re-derive it.
- Did not propose or perform any file rename, and did not modify
  `lint-agent-contracts.sh` or its test suite during this research pass — implementation is
  deferred to the plan/implement phases per this task's own lifecycle.

## Risks & Mitigations

- **Risk**: a future agent filename could coincidentally contain `"implement"` without being an
  implementation-type agent (e.g. a hypothetical `complement-agent.md` or
  `implement-tool-wrapper-agent.md` under an `agents/` directory), causing Net 1/Net 2 to flag
  it as unclassified even though it was never meant to be in scope. **Mitigation**: this is the
  same shape of risk the current `*implementation*agent.md` glob already carries (any new
  conforming-looking filename that isn't actually an implementation agent) — Check N's whole
  design already accepts this residual risk by using a glob rather than a type classifier, and
  the risk's magnitude is unchanged by this fix; a genuinely false match would FAIL loudly and
  require a one-line classification decision (add to an array or an exclusion), not a silent
  misclassification.
- **Risk**: widening the glob to `*implement*agent.md` could, in principle, pick up a file this
  research did not enumerate if the corpus changes before implementation. **Mitigation**: the
  implementer should re-run the `diff` command shown in Findings immediately before editing, to
  confirm the superset relationship still holds at implementation time (per
  `report-format.md`'s Carried-Figure Discipline — this report's own enumeration is a snapshot,
  not guaranteed current by the time of implementation).

## Context Extension Recommendations

- **Topic**: Agent-type classification independent of filename convention.
- **Gap**: there is no documented, mechanically-queryable signal for "is this dispatchable
  agent file an implementation-type (or research-type) agent" other than the filename pattern
  itself or the very curated arrays each lint check is trying to verify completeness of. The
  closest structural candidate (`routing_agents.implement`/`.research` reverse-enumeration
  across all manifests) is not currently documented anywhere as a reusable classification
  mechanism, and this research had to derive and verify it ad hoc.
  **Recommendation**: if the manifest-routing-reverse-enumeration idea from this report's
  Findings section is ever taken up as a follow-up task, it would be worth adding a short
  section to `context/guides/manifest-routing-schema.md` documenting that
  `routing_agents.implement`/`.research`/`.plan` blocks, read across all manifests and
  deduplicated, constitute a filename-independent membership source for "agents of type X" —
  this is new, general-purpose knowledge about the manifest schema's reuse potential, not
  specific to Check N, and would save a future researcher from re-deriving it the way this
  report had to.

## Appendix

**Search queries / commands used** (verbatim, reproducible):

```bash
# Confirm the exact two-file glob miss
diff <(find agent-system/extensions -path "*/agents/*implement*agent.md" -type f | sort) \
     <(find agent-system/extensions -path "*/agents/*implementation*agent.md" -type f | sort)

# Confirm no analogous research-side abbreviation
find agent-system/extensions -path "*/agents/*.md" -type f | xargs -I{} basename {} | grep -i research | sort

# Confirm existing array membership for both affected files
grep -n "founder-implement-agent\|epi-implement-agent" agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh

# Reverse-enumerate routing_agents.implement across every manifest
for f in agent-system/extensions/*/manifest.json; do
  python3 -c "
import json
m = json.load(open('$f'))
impl = m.get('routing_agents', {}).get('implement', {})
if impl: print(sorted(set(impl.values())))
"
done
```

**References**:
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh:1470-1602` (Check N, both
  curated-exclusion arrays, `_check_n_enumerate`, `check_n_curated_array_completeness`)
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh:220-226`
  (`enumerate_dispatchable_agents`)
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh:990-1120` (Check J, the
  precedent the dispatch cites)
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh:900-980,1440-1480`
  (existing Check N fixtures)
- `agent-system/extensions/epidemiology/manifest.json`,
  `agent-system/extensions/founder/manifest.json`, `agent-system/extensions/core/manifest.json`
  (routing_agents blocks)
- `agent-system/extensions/core/scripts/lib/manifest-routing-lib.sh` (confirms only forward
  lookup functions exist today; no reverse-enumeration helper)
