# Phase 2 Notes — Regression fixtures F and G, red proof

- Scoped suite: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh`
  -> 24 passed, 0 failed (16 baseline + 8 new: Fixtures F and G each contribute 4 assertions
     [ran / not-duplicate / mechanical_class / numeric score]).
- `git diff` on the test file is 100% insertions — no existing Fixture A-E line, helper, or
  assertion was modified (Scope Hypothesis confirmed).
- `specs/** untouched` assertion still passes.

## Design note: why a direct probe, not just the CLI's own suppressed output

`record_verdict`'s open-side branch chain intentionally emits NOTHING (jq `empty`) for a record
whose `mechanical_class` is `"none"` (or `"overlap"`), semantic score below threshold, and not
scope-blind — exactly the correct behavior Fixtures F and G are built to exercise. That means the
CLI's own output has no line to read `mechanical_class`/`semantic_score` off of for the sub-
threshold case. Added `probe_pair()` (and `extract_jq_defs_only()`, `num_lt()`) to the test file:
it re-invokes the SAME real `record_verdict` def with the threshold argument forced to `0`, which
only flips the emit-or-suppress decision (`sem_score >= 0` is always true) and never touches the
score computation itself. This lets the suite assert the REAL numbers even for a correctly-
suppressed pair, with no separate reimplementation of the scoring logic in bash.

## Red proof (one-time implementation-phase step, NOT wired into the hermetic suite)

The plan's Risks & Mitigations decision note is explicit that the red-proof demonstration "is
never wired into the hermetic suite, which must not depend on git history" — an earlier draft of
this phase's work embedded a `git show`-based materialization directly into
`test-audit-task-proposals.sh` (committed to every run); this was caught and removed before
closing the phase, leaving the permanent suite git-independent as required.

Instead, this was run once, interactively, in the scratchpad (not landed in any repo file):
materialized the pre-Phase-1 scorer blob from `9c26c7c981ef0b6313ca0d842c4940f96cae4300` (the
HEAD sha recorded at the start of Phase 1) plus its `lib/file-scope-overlap.sh` at the same
commit (the materialized script's `SCRIPT_DIR` resolves `lib/` relative to itself, so the lib
copy must sit alongside it), then ran each fixture's own proposal/state/archive inputs through
it with the SAME `record_verdict`-with-threshold-forced-to-0 probe technique used for the
post-fix numeric checks (reusing logic, not reimplementing it):

- Fixture F vs. pre-Phase-1 scorer: `duplicate-of-open`, `semantic_score = 0.5455` (>= 0.4).
- Fixture G vs. pre-Phase-1 scorer: `duplicate-of-open`, `semantic_score = 0.6290` (>= 0.4).

Both fixtures are proven red against the defect this task fixes. This record is the discharge of
that one-time step — no further git-show invocation is needed, and the scratchpad working files
used to obtain it have been deleted.

## Post-fix measurements (current scorer)

- Fixture F (long verbose record, structural vocabulary only, single-document corpus N=1):
  `mechanical_class = "none"`, `semantic_score = 0.0377` — far below 0.4. CLI output: no
  `duplicate-of-open`/`covered-by-closed` verdict (correctly suppressed to `genuinely-new`).
- Fixture G (boilerplate-only sharing at comparable length, 7-document corpus N=7):
  `mechanical_class = "none"`, `semantic_score = 0.2394` — below 0.4, closely matching the
  plan-time prediction of 0.232 at N=7. CLI output: `genuinely-new` (correctly suppressed).

## Fixture G construction note

Used the REAL house boilerplate paragraph this repo's own `meta`-type task descriptions carry
(`rules/source-store-deploy-boundary.md`'s convention, found verbatim in several live
`specs/TODO.md` entries), not a stand-in paragraph — 37 unique tokens. 7 corpus records each
carry that boilerplate plus 20 distinct per-record filler tokens (df=1 among N=7 docs); the
proposal carries the same boilerplate plus its own 20 distinct filler tokens absent from the
corpus (df=0). This gives the boilerplate tokens the minimum possible IDF weight (1, since
df==N) while each side's own distinct tokens carry a materially higher weight, which is what
pulls the weighted score below threshold even though plain (unweighted) Jaccard on the same pair
would clear it (~0.48, computed by hand, not asserted in the suite since it is not one of the
dispatch's required outcomes).
