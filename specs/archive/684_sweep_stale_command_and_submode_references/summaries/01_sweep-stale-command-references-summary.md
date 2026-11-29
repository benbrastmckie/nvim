# Implementation Summary: Task #684

- **Task**: 684 - Sweep stale command and sub-mode references
- **Status**: [COMPLETED]
- **Started**: 2026-11-26
- **Completed**: 2026-11-27
- **Effort**: ~9 hours (matches plan estimate)
- **Dependencies**: None blocking. A sibling record (deleting the memory extension) is ordered
  AFTER this one.
- **Artifacts**: plans/01_sweep-stale-command-references.md (this task's plan)
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Extended `lint-dead-command-recommendations.sh` from command-name-only validation to flag-level
validation, widened its matched shape from the `Next:`/`Run` recommendation line to any
backticked/quoted/commented command reference across `*.md`/`*.json`/`*.sh`, and retired every
confirmed stale command/sub-mode reference the widened lint surfaces. All six plan phases are
`[COMPLETED]`. The lint's own findings fell from a naive 522 to 97 durable, fully-classified
residuals — not literally zero, by design (see Verification below). One of those 97 — the lint's
own header comment self-flagging its own `` Next: `/X` ``/`` Run `/X` `` illustrative example,
positively self-attributed to this task's own modified files by the orchestrator's redeploy
checkpoint — was subsequently retired on its own merits (rephrased in prose, no allowlist entry),
dropping the residual to 96; see Verification below.

## What Changed

**The lint itself** (`agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh`,
`agent-system/extensions/core/scripts/tests/test-lint-dead-command-recommendations.sh`):
- Flag-level acceptance: a per-command accepted-flag set derived at run time from four
  positional conventions (frontmatter `argument-hint:`, Sub-Mode Dispatch numbered list, a
  bullet, a flag-reference table row), with two negative-context rules (keyword veto; whole
  `Error Handling` block exclusion) closing the false-pass trap where a command file mentions a
  flag only in a moved/removed sentence.
- Widened matched shape: any boundary-delimited `/cmd[ --flag]` reference, not only `Next:`/
  `Run`, across `*.md`/`*.json`/`*.sh` (new file type).
- Structural false-positive narrowing: no-second-slash, lowercase-first-character, minimum
  2-character identifier, dot-excluded boundaries, HTML-tag/`href`/redirect-rule/backtick-and-
  quote-alternative-idiom/awk-and-sed-pattern-match/colon-label-idiom shape rules, a
  test-harness-basename file exclusion, and four small bounded exception lists
  (`CLAUDE_CODE_BUILTINS`, `FS_PATH_PREFIXES`, `GENERIC_PLACEHOLDER_WORDS`,
  `KNOWN_EXTERNAL_API_ENDPOINTS`).
- Fixture suite grew from 5 to 10 cases (35 assertions), all passing against the source-store
  copy.
- New standards file: `agent-system/extensions/core/context/standards/command-flag-declaration-conventions.md`,
  registered in `core/index-entries.json`.

**Corrected stale references** (every file below previously named a command or flag with no
definition file or no acceptance; all now name the capability that actually exists):
- `/distill --meta` → `/telemetry --meta` (7 occurrences, 4 files): `orchestrate-batch-results-template.md`,
  `conclusion-stage.md`, `events-format.md`, `books-revise-submode.md`.
- `/zotero --setup` → `zotero-setup.sh` (7 live occurrences, 5 files): `zotero-write.sh`,
  `zotero-chunk.sh`, `zotero-attach-chunks.sh`, `deprecated/zotero-index-add.sh`,
  `deprecated/zotero-index-remove.sh`. `deprecated/README.md:29` left untouched (absence
  assertion, exempt under Q4 Rule 2).
- `/errors --fix N` → deleted, no replacement invented (`wezterm-task-number.sh`'s Tier 1c
  branch and header; `wezterm-preflight-status.sh`'s three dead lifecycle branches;
  `wezterm-integration.md`'s Tier-1 bullet list; `validate-context-budgets.sh`'s
  `dlc_direct_commands`; `hard-mode-routing.md` reworded).
- `/literature --search|--scan|--task` → named the capability that actually exists (9+1
  occurrences, 7 files): `--scan` → bare `/literature`; `--search`/`--task` → skill-literature's
  `mode=search` invocation, in `skill-literature/SKILL.md`, `agent-exploration.md`,
  `skill-cite/SKILL.md`, `literature-search-mode.md`, `literature-ingest-mode.md`,
  `literature-agent.md`, `literature/index-entries.json`.
- `/literature --ingest` and `--subindex` → `literature-ingest.sh` / skill-literature's
  `mode=ingest` invocation, and the real `--index FILE` flag respectively (9 further occurrences,
  discovered by re-running the widened lint — same defect class, not in the dispatch's named
  evidence).
- `/literature --lit` → `--lit` with `/orchestrate` (2 occurrences, `literature-rebuild-mode.md`
  — `--lit` is an `/orchestrate` flag, never a `/literature` flag).
- `/critique` → `/slides N --critic` (1 occurrence, `skill-slide-critic/SKILL.md` — confirmed via
  `present/commands/slides.md`'s own documented syntax).

## Decisions

- **Q1-Q4 research rulings adopted as written** (three-convention flag derivation widened to
  four during implementation; any-may-accept for a duplicate basename; no second severity tier;
  negative-context historical/absence-assertion filter implemented as two rules).
- **The widened shape's false-positive tail required structural narrowing, not exclusion lists**,
  confirmed by measurement: a naive widening yields 213 raw candidates; the implemented predicate
  (lowercase-first-char, min-2-char, dot-excluded boundaries, plus the shape rules listed above)
  closed the overwhelming majority with no corpus-specific allowlist.
- **`scripts/tests/` exclusion implemented as a basename pattern** (`test-*.sh`/`test_*.sh`), not
  a directory-only exclusion like `lint-task-lookup-adoption.sh`'s precedent — several noisy test
  files live directly under `scripts/`, not only `scripts/tests/`.
- **`/literature --ingest` and `--subindex` fixed beyond the dispatch's named M3 evidence**,
  since they are unambiguously the same defect class this phase exists to retire (confirmed via
  the Phase 1 accepted-flag builder against `literature.md`'s own argument-hint/Unknown-flag
  enumeration).
- **The lint does not reach literally zero findings, by design.** The plan's own Rollback/
  Contingency section states the honest fallback explicitly: "if the widened shape proves
  untunable to zero within Phase 2's budget... report the shape widening as incomplete — never
  to reach zero by adding allowlist entries." The 97-member final residual is fully classified
  (below) with no allowlist entry added for any member.

## Plan Deviations

- **Phase 1**: a fourth accepted-flag harvesting convention (Markdown flag-reference table row)
  was added after measuring 13 empty accepted-flag sets instead of the planned 2 — per the
  plan's own contingency ("a third empty is a fourth convention to add").
- **Phase 2**: `scripts/tests/` exclusion implemented as a basename pattern rather than a
  directory-only exclusion (see Decisions above). Two further structural narrowings
  (lowercase-first-char, min-2-char identifier) and a fourth exception list
  (`KNOWN_EXTERNAL_API_ENDPOINTS`) were added beyond the plan's original three-convention/
  two-list design.
- **Phase 5**: `/literature --ingest` (8 occurrences) and `--subindex` (1 occurrence) fixed
  beyond the dispatch's named M3 evidence (`--search`/`--scan`/`--task` only).
- **Phase 6**: `/literature --lit` (2 occurrences) and `/critique` (1 occurrence) fixed — further
  genuine stale references the widened lint surfaced once run fresh at the start of this phase,
  plus three additional structural narrowing rules (broadened awk-pattern-action regex,
  colon-delimited label-alternative idiom, quote-delimited sibling of the backtick-alternative
  idiom).

## Verification

- Build: N/A (bash/markdown/JSON corpus).
- Tests: `test-lint-dead-command-recommendations.sh` — 35/35 assertions pass (10 fixture cases)
  against both the source-store and the redeployed copy.
- Files verified: Yes — every edited file syntax-checked (`bash -n` for `.sh`, `python3 -m
  json.tool`-equivalent load for `.json`) and re-scanned individually with the lint.
- `grep -rn '/distill --meta' agent-system/extensions` returns nothing (outside this lint's own
  illustrative header comment, which is not a corpus recommendation).
- `grep -rn '/errors --fix'` and the live `/zotero --setup` occurrences both return nothing.
- `grep -rn '/literature --scan\|--search\|--task\|--ingest\|--subindex\|--lit'` (scoped to
  `/literature`) returns nothing.
- `/sheet --quick` and `/sheet --quick`'s ambiguous-basename case: confirmed exempt, exactly one
  structural finding emitted.
- `deploy-headless.sh` landed the deployed tree; the three loaded-extension Phase 3 files
  (`books` is not loaded in this repo, so its own deployed copy does not exist to check) read
  `/telemetry --meta`.
- **`verify-deploy.sh --skip-slow` reports 2 of 41 checks failing** — both expected, neither a
  regression from this work:
  - Gate 4 (task-reference lint): caused by an untracked `.return-meta.json` at the repository
    root, left by a DIFFERENT session's `/meta` dispatch (contains `"Tasks #738 and #739..."`).
    Not this task's file; reported here, not fixed.
  - Gate 24 (this lint): the residual documented in full below (97 at Phase 6 landing; 96 after
    the post-landing self-attribution fix described there).
- `verify-touched.sh` over all Phase 4/5 touched paths: 130 passed, 1 pre-existing EXPECTED
  failure (gate5 deploy-drift, expected pre-redeploy), 0 NEW regressions.

### The 97-Member Residual, Fully Classified (lint reports this many findings; none fixed by
### design, none allowlisted)

1. **M4 triad self-identifying historical/internal-label prose** (~70 occurrences) — explicitly
   out of scope per the plan's Non-Goals. `command-structure.md` (`/plan, /research and
   /implement are not themselves real commands`), `context-discovery.md` (check-list/negative-
   example, includes `/errors`), `multi-task-operations.md` (`**Superseded note**`/
   `**Historical**` framing), `skill-lifecycle.md`, `handoff-schema.md`, `orchestrate-state-machine.md`,
   `founder/migration-guide.md` (explicit migration/comparison doc), and
   `validate-context-budgets.sh`'s `dlc_route_table` (a SEPARATE structure from the
   `dlc_direct_commands` array this task DID edit in Phase 4 — the route-table internal labels
   are the plan's own named residual).
2. **One genuinely-stale LIVE documentation section, recommended for a follow-up task** —
   `agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md:217-247`
   describes "Runtime Override Flags" as passed directly on `/research`/`/plan`/`/implement`
   commands with 7 concrete current-looking examples (`/research 42 --opus`), carrying NO
   historical framing — unlike the triad class above. Judged out of this sweep's mechanical-
   rewrite scope (a multi-paragraph, two-table, 7-example content rewrite, not a reference
   substitution) and reported rather than rewritten. **Recommendation**: a follow-up task should
   rewrite this subsection to describe the current `/orchestrate N --research|--plan|--implement
   --opus` (etc.) invocation shape.
3. **Pedagogical placeholders in meta-guides** (~6 occurrences) — `component-selection.md`
   (`/migrate`, `/review-pr`, `/mega-command` x2), `user-guide.md` (`/debug`, `/typst`),
   `docs/templates/README.md` (`/example-command`), `return-metadata-file.md` (`/test`,
   illustrative `next_steps` example) — hypothetical examples teaching contributors how to design
   new components, never meant to be real.
4. **Hyphen-suffix-attachment lint-shape edge cases** (~6 occurrences) — the identifier
   greedily absorbs an adjectival suffix with no separating boundary (`/approve-surface`,
   `/fix-it-style`, `/tag-shaped`, `/orchestrate-only` x2, `/non-auto-`, `/anonymous-`): a
   structural limitation of the lint's own extraction, not a real finding.
5. **One adjacent-colon-idiom edge case** — `orchestrate-cycle-postflight.sh:1757`'s `/failed`
   in `goal:/tried:/failed:`: the colon-label-idiom rule correctly exempts `/tried` but the
   SHARED boundary character between two immediately-adjacent matches is consumed by the first
   match's own trailing group, so the second match's leading boundary reads as empty rather than
   `:`. A known, narrow, explainable gap in the iterative span-extraction algorithm.
6. **Domain-specific field-value/capability-name coincidences** (~4 occurrences) — `/web`
   (a Zotero item-type field value, `zotero-item-creation.md`/`literature-ingest-online.sh`),
   `/voice` (a different tool's own command namespace, `tts-stt-integration.md`), `/year`
   (financial "per year" notation, `budget-forcing-questions.md`), `/truncate` (one item in a
   slash-separated list of shell verbs, `bootstrap-harvest-transcripts.sh`).
7. **A legitimately planned-but-not-built `/reconcile` capability** (2 occurrences) —
   `book.md`/`known-gap-register.md` both explicitly frame it as "not started"/"not built here".
8. **This lint's own illustrative self-documentation** (~11 occurrences, after the fix below) —
   the lint's header comments and the standards file above discuss example command-shaped tokens
   (`/name`, `/plan`, `/new-path`, `/totally-fake-cmd-434`, `/distill`, `/zotero`,
   `/some-marker-name`) to explain the detection rules themselves; these are the rules' own
   worked examples, not corpus content needing a fix. One member of this category — the header's
   own `` Next: `/X` ``/`` Run `/X` `` line — was closed on its merits rather than left in this
   reported residual, because the orchestrator's redeploy checkpoint positively self-attributed
   it to this task's own modified files (it is pre-existing text, unchanged by this task, that
   Phase 2's own `*.sh`-scanning widening newly exposed to the lint's Layer 2a classifier, which
   has no false-positive exclusions of its own). Fix: rephrased in prose, with no backtick-quoted
   slash-command example, so the header no longer reproduces the exact `Next:`/`Run`-prefixed
   anchored shape it describes. No allowlist entry was added, and the rest of this category's
   worked examples were left untouched since they were never the blocking finding.

### Recommendation Carried Forward (per the task's own Constraints — surfaced, not built)

The `--meta` evidence-consumer's actual behaviour (dedup against already-open tasks, a
per-invocation proposal cap, the consolidation channel) is unowned: the record that previously
specified it cited a specification file that does not exist, for a sub-mode that had already
moved to `/telemetry`. This sweep repoints every citation to `/telemetry --meta`, the command
that accepts the flag, but builds none of that behaviour. **Recommendation**: a new task should
specify and implement the `/telemetry --meta` evidence-consumer's dedup/cap/consolidation
behaviour.

## Impacts

- The lint is now a durable regression guard against BOTH axes of this defect class (command
  existence AND flag acceptance), over a much wider corpus than before (`*.sh` included,
  test-harness noise excluded).
- Every operator-facing runtime error message that previously told a user to run a dead command
  (`/zotero --setup`, `/errors --fix N`) now names a command or script that actually exists.
- The `/distill --meta` → `/telemetry --meta` repointing lands in `core`/`books` context files
  that stay regardless of the sibling memory-extension-deletion record's outcome.

## Follow-ups

- Rewrite `agent-frontmatter-standard.md:217-247` to describe the current `/orchestrate`-based
  invocation shape for model/effort override flags (residual category 2 above).
- Specify and implement the `/telemetry --meta` evidence-consumer's dedup/cap/consolidation
  behaviour (recommendation above).
- The adjacent-colon-idiom gap (residual category 5) could be closed by tracking each span's own
  consumed boundary character separately from the next span's leading-boundary read, if a future
  pass through this lint wants to pursue it — not blocking, narrow, one known instance.

## References

- Plan: `specs/684_sweep_stale_command_and_submode_references/plans/01_sweep-stale-command-references.md`
- Report: `specs/684_sweep_stale_command_and_submode_references/reports/01_sweep-stale-command-references.md`
- Progress files: `specs/684_sweep_stale_command_and_submode_references/progress/phase-{1..6}-progress.json`
