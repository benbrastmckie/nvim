# Gate 24 Triage Ledger

Per-site remedy classification for all 98 violations `lint-dead-command-recommendations.sh
--verbose` reported at this task's starting commit (`750471737`). Built from the raw
`--verbose` output captured immediately after Phase 1 landed (fork-elimination plus the
`timeout_s`/`cost_class` registry update), before any Phase 3 structural fix was applied, so
every row below reflects the FULL pre-Phase-3 finding set -- the "CLOSED Phase 3" notes record
which rows the structural work already resolved; everything else is Phase 4/5's working list.

## Composition Reconciliation

| Class | Count | Plan's measured baseline |
|---|---|---|
| (a) Self-documentation (`lint-dead-command-recommendations.sh`) | 14 | 14 |
| (b) Retired-lifecycle references (9 files) | 59 | 58 |
| (c)+(d) Assorted (19 files) | 25 | 26 |

The (b)/(c)+(d) split is off by one file-count row from the plan's own measured table in each
direction (59 vs 58, 25 vs 26) -- both are the SAME single row
(`command-flag-declaration-conventions.md:65`'s `/Run` false positive, which this ledger assigns
to the assorted/structural bucket since its root cause is a Layer-2a shape collision, not a
retired-lifecycle-command mention). The per-row verdicts below, not this reconciliation, are what
Phase 3/4/5 actually acted on; this table is recorded per Phase 2's own reconciliation
requirement, with the one-row discrepancy named explicitly rather than silently absorbed.

## Verdict Vocabulary

- **structural-exclusion** -- a measured false-positive CLASS the lint should not flag at all.
- **q4-keyword** -- prose that already self-identifies as historical/superseded but either
  carries a signal `WIDENED_NEGATIVE_RE` didn't match before Phase 3, or the signal sits on an
  adjacent wrapped markdown line the single-line scan cannot reach.
- **prose-repoint** -- a genuine reference to a lifecycle driver that does exist: retarget onto
  `/orchestrate`.
- **prose-drop** -- a genuine recommendation of something that does not exist and has no
  replacement, or a non-command token that happens to read as a slash-prefixed word: drop the
  recommendation framing or de-slash the occurrence.

## Per-Site Ledger (98 rows)

| # | File:Line | Command | Verdict | Remedy / Note |
|---|---|---|---|---|
| 001 | agent-system/extensions/books/commands/book.md:15 | /reconcile | prose-drop | /reconcile is genuinely planned, not yet built -- rewrite as planned work, no invocable-looking recommendation (Phase 5) |
| 002 | agent-system/extensions/books/context/project/books/domain/known-gap-register.md:255 | /reconcile | prose-drop | /reconcile is genuinely planned, not yet built -- rewrite as planned work, no invocable-looking recommendation (Phase 5) |
| 003 | agent-system/extensions/books/scripts/books-approvals-signal.sh:97 | /approve-surface | prose-drop | /approve-surface is this script's own internal probe name, never a real command -- de-slash in the comment (Phase 5) |
| 004 | agent-system/extensions/core/context/formats/command-structure.md:31 | /plan | prose-repoint | /plan,/research,/implement worked-example stand-ins; the file already states they are retired -- tighten/repoint prose so the self-identifying sentence covers the same line as each mention (Phase 4) |
| 005 | agent-system/extensions/core/context/formats/command-structure.md:31 | /plan | prose-repoint | /plan,/research,/implement worked-example stand-ins; the file already states they are retired -- tighten/repoint prose so the self-identifying sentence covers the same line as each mention (Phase 4) |
| 006 | agent-system/extensions/core/context/formats/command-structure.md:31 | /research | prose-repoint | /plan,/research,/implement worked-example stand-ins; the file already states they are retired -- tighten/repoint prose so the self-identifying sentence covers the same line as each mention (Phase 4) |
| 007 | agent-system/extensions/core/context/formats/command-structure.md:31 | /implement | prose-repoint | /plan,/research,/implement worked-example stand-ins; the file already states they are retired -- tighten/repoint prose so the self-identifying sentence covers the same line as each mention (Phase 4) |
| 008 | agent-system/extensions/core/context/formats/command-structure.md:56 | /plan | prose-repoint | /plan,/research,/implement worked-example stand-ins; the file already states they are retired -- tighten/repoint prose so the self-identifying sentence covers the same line as each mention (Phase 4) |
| 009 | agent-system/extensions/core/context/formats/command-structure.md:87 | /plan | prose-repoint | /plan,/research,/implement worked-example stand-ins; the file already states they are retired -- tighten/repoint prose so the self-identifying sentence covers the same line as each mention (Phase 4) |
| 010 | agent-system/extensions/core/context/formats/command-structure.md:168 | /plan | prose-repoint | /plan,/research,/implement worked-example stand-ins; the file already states they are retired -- tighten/repoint prose so the self-identifying sentence covers the same line as each mention (Phase 4) |
| 011 | agent-system/extensions/core/context/formats/return-metadata-file.md:979 | /test | prose-drop | /test named in a next_steps example string, no such command -- rewrite example (Phase 5) |
| 012 | agent-system/extensions/core/context/patterns/context-discovery.md:352 | /plan | prose-repoint | generic-commands example list + jq filter enumerating retired /plan,/implement,/research -- repoint the illustrative set onto /orchestrate-era commands (Phase 4) |
| 013 | agent-system/extensions/core/context/patterns/context-discovery.md:352 | /implement | prose-repoint | generic-commands example list + jq filter enumerating retired /plan,/implement,/research -- repoint the illustrative set onto /orchestrate-era commands (Phase 4) |
| 014 | agent-system/extensions/core/context/patterns/context-discovery.md:352 | /research | prose-repoint | generic-commands example list + jq filter enumerating retired /plan,/implement,/research -- repoint the illustrative set onto /orchestrate-era commands (Phase 4) |
| 015 | agent-system/extensions/core/context/patterns/context-discovery.md:363 | /plan | prose-repoint | generic-commands example list + jq filter enumerating retired /plan,/implement,/research -- repoint the illustrative set onto /orchestrate-era commands (Phase 4) |
| 016 | agent-system/extensions/core/context/patterns/context-discovery.md:363 | /implement | prose-repoint | generic-commands example list + jq filter enumerating retired /plan,/implement,/research -- repoint the illustrative set onto /orchestrate-era commands (Phase 4) |
| 017 | agent-system/extensions/core/context/patterns/context-discovery.md:363 | /research | prose-repoint | generic-commands example list + jq filter enumerating retired /plan,/implement,/research -- repoint the illustrative set onto /orchestrate-era commands (Phase 4) |
| 018 | agent-system/extensions/core/context/patterns/context-discovery.md:365 | /errors | prose-repoint | generic-commands example list + jq filter enumerating retired /plan,/implement,/research -- repoint the illustrative set onto /orchestrate-era commands (Phase 4) |
| 019 | agent-system/extensions/core/context/patterns/context-discovery.md:370 | /plan | prose-repoint | generic-commands example list + jq filter enumerating retired /plan,/implement,/research -- repoint the illustrative set onto /orchestrate-era commands (Phase 4) |
| 020 | agent-system/extensions/core/context/patterns/context-discovery.md:370 | /implement | prose-repoint | generic-commands example list + jq filter enumerating retired /plan,/implement,/research -- repoint the illustrative set onto /orchestrate-era commands (Phase 4) |
| 021 | agent-system/extensions/core/context/patterns/multi-task-operations.md:286 | /research | q4-keyword | sentence-initial Historical:/Superseded note: marker, now case-insensitive-matched -- CLOSED Phase 3 |
| 022 | agent-system/extensions/core/context/patterns/multi-task-operations.md:286 | /plan | q4-keyword | sentence-initial Historical:/Superseded note: marker, now case-insensitive-matched -- CLOSED Phase 3 |
| 023 | agent-system/extensions/core/context/patterns/multi-task-operations.md:287 | /implement | q4-keyword | continuation line of the Superseded-note sentence; keyword sits on the PRECEDING line (286), not this one -- residue for Phase 4 |
| 024 | agent-system/extensions/core/context/patterns/multi-task-operations.md:555 | /research | q4-keyword | sentence-initial Historical:/Superseded note: marker, now case-insensitive-matched -- CLOSED Phase 3 |
| 025 | agent-system/extensions/core/context/patterns/multi-task-operations.md:555 | /plan | q4-keyword | sentence-initial Historical:/Superseded note: marker, now case-insensitive-matched -- CLOSED Phase 3 |
| 026 | agent-system/extensions/core/context/patterns/multi-task-operations.md:555 | /implement | q4-keyword | sentence-initial Historical:/Superseded note: marker, now case-insensitive-matched -- CLOSED Phase 3 |
| 027 | agent-system/extensions/core/context/patterns/multi-task-operations.md:561 | /research | q4-keyword | sentence-initial Historical:/Superseded note: marker, now case-insensitive-matched -- CLOSED Phase 3 |
| 028 | agent-system/extensions/core/context/patterns/multi-task-operations.md:562 | /plan | q4-keyword | sentence-initial Historical:/Superseded note: marker, now case-insensitive-matched -- CLOSED Phase 3 |
| 029 | agent-system/extensions/core/context/patterns/multi-task-operations.md:563 | /implement | q4-keyword | sentence-initial Historical:/Superseded note: marker, now case-insensitive-matched -- CLOSED Phase 3 |
| 030 | agent-system/extensions/core/context/patterns/skill-lifecycle.md:288 | /research | q4-keyword | retired-command mention; the self-identifying 'has been retired' phrase wraps onto the NEXT markdown line (289), so the single-line Q4 check cannot reach it -- residue for Phase 4 |
| 031 | agent-system/extensions/core/context/patterns/skill-lifecycle.md:288 | /plan | q4-keyword | retired-command mention; the self-identifying 'has been retired' phrase wraps onto the NEXT markdown line (289), so the single-line Q4 check cannot reach it -- residue for Phase 4 |
| 032 | agent-system/extensions/core/context/patterns/skill-lifecycle.md:288 | /implement | q4-keyword | retired-command mention; the self-identifying 'has been retired' phrase wraps onto the NEXT markdown line (289), so the single-line Q4 check cannot reach it -- residue for Phase 4 |
| 033 | agent-system/extensions/core/context/schemas/state-schema.json:63 | /fix-it-style | prose-drop | /fix-it-style described in a JSON field description, no live command -- rewrite description (Phase 5) |
| 034 | agent-system/extensions/core/context/standards/command-flag-declaration-conventions.md:65 | /Run | structural-exclusion | GENERIC_PLACEHOLDER_WORDS[Run] (Next:/Run cross-reference idiom) -- CLOSED Phase 3 |
| 035 | agent-system/extensions/core/context/standards/command-flag-declaration-conventions.md:80 | /fakecmd-434 | structural-exclusion | deliberately planted fixture/placeholder name -- de-slash at site, Phase 5 |
| 036 | agent-system/extensions/core/context/standards/command-flag-declaration-conventions.md:96 | /fakecmd-434 | structural-exclusion | deliberately planted fixture/placeholder name -- de-slash at site, Phase 5 |
| 037 | agent-system/extensions/core/docs/architecture/handoff-schema.md:186 | /research | prose-repoint | retired /research,/plan,/implement skill-name glosses + standalone-invocation mentions -- repoint onto /orchestrate (Phase 4) |
| 038 | agent-system/extensions/core/docs/architecture/handoff-schema.md:187 | /plan | prose-repoint | retired /research,/plan,/implement skill-name glosses + standalone-invocation mentions -- repoint onto /orchestrate (Phase 4) |
| 039 | agent-system/extensions/core/docs/architecture/handoff-schema.md:188 | /implement | prose-repoint | retired /research,/plan,/implement skill-name glosses + standalone-invocation mentions -- repoint onto /orchestrate (Phase 4) |
| 040 | agent-system/extensions/core/docs/architecture/handoff-schema.md:608 | /plan | prose-repoint | retired /research,/plan,/implement skill-name glosses + standalone-invocation mentions -- repoint onto /orchestrate (Phase 4) |
| 041 | agent-system/extensions/core/docs/architecture/handoff-schema.md:608 | /implement | prose-repoint | retired /research,/plan,/implement skill-name glosses + standalone-invocation mentions -- repoint onto /orchestrate (Phase 4) |
| 042 | agent-system/extensions/core/docs/architecture/handoff-schema.md:743 | /research | prose-repoint | retired /research,/plan,/implement skill-name glosses + standalone-invocation mentions -- repoint onto /orchestrate (Phase 4) |
| 043 | agent-system/extensions/core/docs/architecture/handoff-schema.md:743 | /plan | prose-repoint | retired /research,/plan,/implement skill-name glosses + standalone-invocation mentions -- repoint onto /orchestrate (Phase 4) |
| 044 | agent-system/extensions/core/docs/architecture/handoff-schema.md:743 | /implement | prose-repoint | retired /research,/plan,/implement skill-name glosses + standalone-invocation mentions -- repoint onto /orchestrate (Phase 4) |
| 045 | agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md:1124 | /implement | prose-repoint | bare /implement invocation mentions -- repoint onto /orchestrate phrasing (Phase 4) |
| 046 | agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md:1631 | /implement | prose-repoint | bare /implement invocation mentions -- repoint onto /orchestrate phrasing (Phase 4) |
| 047 | agent-system/extensions/core/docs/guides/component-selection.md:79 | /migrate | prose-drop | /migrate, /review-pr (genuinely dead), /mega-command (fixture placeholder x2) -- drop/de-slash (Phase 5) |
| 048 | agent-system/extensions/core/docs/guides/component-selection.md:308 | /review-pr | prose-drop | /migrate, /review-pr (genuinely dead), /mega-command (fixture placeholder x2) -- drop/de-slash (Phase 5) |
| 049 | agent-system/extensions/core/docs/guides/component-selection.md:332 | /mega-command | structural-exclusion | deliberately planted fixture/placeholder name -- de-slash at site, Phase 5 |
| 050 | agent-system/extensions/core/docs/guides/component-selection.md:344 | /mega-command | structural-exclusion | deliberately planted fixture/placeholder name -- de-slash at site, Phase 5 |
| 051 | agent-system/extensions/core/docs/guides/user-guide.md:723 | /debug | prose-drop | /debug, /typst -- genuinely dead recommendations, no replacement (Phase 5) |
| 052 | agent-system/extensions/core/docs/guides/user-guide.md:735 | /typst | prose-drop | /debug, /typst -- genuinely dead recommendations, no replacement (Phase 5) |
| 053 | agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md:217 | /research | prose-repoint | /research,/plan,/implement flag-override example block -- rewrite onto a command that actually accepts the flags (Phase 4) |
| 054 | agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md:217 | /plan | prose-repoint | /research,/plan,/implement flag-override example block -- rewrite onto a command that actually accepts the flags (Phase 4) |
| 055 | agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md:217 | /implement | prose-repoint | /research,/plan,/implement flag-override example block -- rewrite onto a command that actually accepts the flags (Phase 4) |
| 056 | agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md:241 | /research | prose-repoint | /research,/plan,/implement flag-override example block -- rewrite onto a command that actually accepts the flags (Phase 4) |
| 057 | agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md:242 | /research | prose-repoint | /research,/plan,/implement flag-override example block -- rewrite onto a command that actually accepts the flags (Phase 4) |
| 058 | agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md:243 | /research | prose-repoint | /research,/plan,/implement flag-override example block -- rewrite onto a command that actually accepts the flags (Phase 4) |
| 059 | agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md:244 | /research | prose-repoint | /research,/plan,/implement flag-override example block -- rewrite onto a command that actually accepts the flags (Phase 4) |
| 060 | agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md:245 | /implement | prose-repoint | /research,/plan,/implement flag-override example block -- rewrite onto a command that actually accepts the flags (Phase 4) |
| 061 | agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md:246 | /implement | prose-repoint | /research,/plan,/implement flag-override example block -- rewrite onto a command that actually accepts the flags (Phase 4) |
| 062 | agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md:247 | /plan | prose-repoint | /research,/plan,/implement flag-override example block -- rewrite onto a command that actually accepts the flags (Phase 4) |
| 063 | agent-system/extensions/core/docs/templates/README.md:98 | /example-command | structural-exclusion | deliberately planted fixture/placeholder name -- de-slash at site, Phase 5 |
| 064 | agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh:93 | /name | structural-exclusion | self-scan basename exclusion (D3) -- CLOSED Phase 3 |
| 065 | agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh:97 | /plan | structural-exclusion | self-scan basename exclusion (D3) -- CLOSED Phase 3 |
| 066 | agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh:98 | /plan | structural-exclusion | self-scan basename exclusion (D3) -- CLOSED Phase 3 |
| 067 | agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh:148 | /new-path | structural-exclusion | self-scan basename exclusion (D3) -- CLOSED Phase 3 |
| 068 | agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh:170 | /research | structural-exclusion | self-scan basename exclusion (D3) -- CLOSED Phase 3 |
| 069 | agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh:170 | /implement | structural-exclusion | self-scan basename exclusion (D3) -- CLOSED Phase 3 |
| 070 | agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh:522 | /totally-fake-cmd-434 | structural-exclusion | self-scan basename exclusion (D3) -- CLOSED Phase 3 |
| 071 | agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh:544 | /name | structural-exclusion | self-scan basename exclusion (D3) -- CLOSED Phase 3 |
| 072 | agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh:625 | /new-path | structural-exclusion | self-scan basename exclusion (D3) -- CLOSED Phase 3 |
| 073 | agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh:664 | /distill | structural-exclusion | self-scan basename exclusion (D3) -- CLOSED Phase 3 |
| 074 | agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh:664 | /zotero | structural-exclusion | self-scan basename exclusion (D3) -- CLOSED Phase 3 |
| 075 | agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh:670 | /mcp- | structural-exclusion | self-scan basename exclusion (D3) -- CLOSED Phase 3 |
| 076 | agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh:671 | /failed | structural-exclusion | self-scan basename exclusion (D3) -- CLOSED Phase 3 |
| 077 | agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh:681 | /some-marker-name | structural-exclusion | self-scan basename exclusion (D3) -- CLOSED Phase 3 |
| 078 | agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh:1797 | /failed | structural-exclusion | colon-delimited label-alternative idiom chain (goal:/tried:/failed:) -- consumption bug fixed, CLOSED Phase 3 |
| 079 | agent-system/extensions/core/scripts/orchestrate-stage5-postflight.sh:251 | /orchestrate-only | prose-drop | /orchestrate-only self-descriptive comment token, not a command reference -- de-slash (Phase 5) |
| 080 | agent-system/extensions/core/scripts/parse-command-args.sh:37 | /orchestrate-only | prose-drop | /orchestrate-only self-descriptive comment token, not a command reference -- de-slash (Phase 5) |
| 081 | agent-system/extensions/core/scripts/validate-context-budgets.sh:280 | /research | prose-repoint | /research,/plan,/implement route labels in comments + degraded-route strings -- retire onto current route labels (Phase 4) |
| 082 | agent-system/extensions/core/scripts/validate-context-budgets.sh:280 | /plan | prose-repoint | /research,/plan,/implement route labels in comments + degraded-route strings -- retire onto current route labels (Phase 4) |
| 083 | agent-system/extensions/core/scripts/validate-context-budgets.sh:280 | /implement | prose-repoint | /research,/plan,/implement route labels in comments + degraded-route strings -- retire onto current route labels (Phase 4) |
| 084 | agent-system/extensions/core/scripts/validate-context-budgets.sh:330 | /research | prose-repoint | /research,/plan,/implement route labels in comments + degraded-route strings -- retire onto current route labels (Phase 4) |
| 085 | agent-system/extensions/core/scripts/validate-context-budgets.sh:331 | /plan | prose-repoint | /research,/plan,/implement route labels in comments + degraded-route strings -- retire onto current route labels (Phase 4) |
| 086 | agent-system/extensions/core/scripts/validate-context-budgets.sh:332 | /implement | prose-repoint | /research,/plan,/implement route labels in comments + degraded-route strings -- retire onto current route labels (Phase 4) |
| 087 | agent-system/extensions/core/scripts/validate-context-budgets.sh:353 | /research | prose-repoint | /research,/plan,/implement route labels in comments + degraded-route strings -- retire onto current route labels (Phase 4) |
| 088 | agent-system/extensions/core/scripts/validate-context-budgets.sh:354 | /plan | prose-repoint | /research,/plan,/implement route labels in comments + degraded-route strings -- retire onto current route labels (Phase 4) |
| 089 | agent-system/extensions/core/scripts/validate-context-budgets.sh:355 | /implement | prose-repoint | /research,/plan,/implement route labels in comments + degraded-route strings -- retire onto current route labels (Phase 4) |
| 090 | agent-system/extensions/core/skills/skill-tag/SKILL.md:69 | /tag-shaped | prose-drop | /tag-shaped descriptive comment token, not a command reference -- de-slash (Phase 5) |
| 091 | agent-system/extensions/founder/context/project/founder/domain/migration-guide.md:23 | /research | prose-repoint | /research mentions in a migration comparison table -- repoint/retire (Phase 4) |
| 092 | agent-system/extensions/founder/context/project/founder/domain/migration-guide.md:25 | /research | prose-repoint | /research mentions in a migration comparison table -- repoint/retire (Phase 4) |
| 093 | agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh:244 | /anonymous- | prose-drop | /anonymous- comment token (anonymous-instance boundary), not a command reference -- de-slash (Phase 5) |
| 094 | agent-system/extensions/literature/context/project/literature/patterns/zotero-item-creation.md:281 | /web | prose-drop | /web -- recorded as UNVERIFIED/unwired, not a real command -- de-slash or rewrite (Phase 5) |
| 095 | agent-system/extensions/literature/scripts/literature-ingest-online.sh:510 | /web | prose-drop | /web -- recorded as UNVERIFIED/unwired, not a real command -- de-slash or rewrite (Phase 5) |
| 096 | agent-system/extensions/memory/scripts/bootstrap-harvest-transcripts.sh:10 | /truncate | prose-drop | /truncate header-comment token, not a command reference -- de-slash (Phase 5) |
| 097 | agent-system/extensions/nvim/context/project/neovim/guides/tts-stt-integration.md:285 | /voice | prose-drop | /voice named in a keymap table, no such command -- rewrite cell (Phase 5) |
| 098 | agent-system/extensions/present/context/project/present/patterns/budget-forcing-questions.md:24 | /year | structural-exclusion | RATE_DENOMINATOR_RE currency/rate shape -- CLOSED Phase 3 |

## Structural Exclusion Mechanisms (named per Phase 2's own requirement)

- **Self-documentation (14 rows)**: basename exclusion on `lint-dead-command-recommendations.sh`
  itself, added to the TEST-HARNESS FILE EXCLUSION's own filter (same FILE-ROLE register, never
  an exact-name allowlist). CLOSED Phase 3.
- **Colon-delimited label-alternative idiom (2 rows: the self-file's own documentation example,
  and `orchestrate-cycle-postflight.sh`'s `goal:/tried:/failed:` comment)**: the exclusion rule
  already existed (`leading == ':' && trailing == ':'`); the bug was in the scan loop's
  non-overlapping consumption, which dropped the shared boundary character between chained
  items. Fixed by leaving the trailing boundary character in `remaining` across iterations
  instead of consuming it with the rest of the match. CLOSED Phase 3. Not an exact-name
  allowlist -- the fix generalizes to any chain length.
- **Currency/count rate expression (1 row: `budget-forcing-questions.md`'s `$250K+ /year`)**: new
  `RATE_DENOMINATOR_RE` shape rule (a digit immediately preceding `/year|month|week|day|quarter|hour`).
  CLOSED Phase 3. Shape-based, not an exact-name allowlist.
- **`Next:`/`Run` cross-reference idiom (1 row: `command-flag-declaration-conventions.md:65`'s
  `/Run`)**: `Run` (exact case) added to `GENERIC_PLACEHOLDER_WORDS`, and Layer 2a given access
  to the four CATEGORICAL cmd-only exclusion sets (deliberately NOT the full
  `is_false_positive_exclusion`, which also runs `WIDENED_NEGATIVE_RE` against the whole line --
  a measured regression showed that would falsely exempt a genuine `--retired` flag violation
  via the word "retired" appearing inside the flag name itself). CLOSED Phase 3.
- **Sentence-initial Historical:/Superseded note: markers (5 rows, `multi-task-operations.md`)**:
  `WIDENED_NEGATIVE_RE` extended with `historical|superseded|since been`, matched
  case-insensitively via a saved/restored `shopt nocasematch` scoped to that one check. CLOSED
  Phase 3 for every occurrence where the marker shares the SAME line as the command mention;
  residue where the marker and the mention are split across a markdown line-wrap is Phase 4's
  working list (same file, 4 remaining rows + `skill-lifecycle.md`'s 3 rows).
- **Deliberately planted fixture/placeholder names (6 rows: 2x `fakecmd-434` in
  `command-flag-declaration-conventions.md`, 2x `mega-command` in `component-selection.md`, 1x
  `example-command` in `templates/README.md`)**: de-slashed or re-quoted at the SITE per Phase 5,
  following the existing `SLASHtest` precedent -- never a lint-side mechanism, since these are
  genuinely THIS lint's own documented fixture names living in OTHER files that explain or
  reference them.

## Reasoned Exclusions (self-check against Phase 3's own risk mitigation)

No `q4-keyword` or `structural-exclusion` verdict above was applied to a row whose underlying
text is a GENUINE, still-recommendable command reference -- every closed row's remedy mechanism
is named above, and `test-lint-dead-command-recommendations.sh`'s Case 12 (five sub-cases, one
positive + one no-false-positive negative fixture each) pins all five CLOSED mechanisms with a
genuinely-fake command in the SAME fixture file asserted still-flagged.
