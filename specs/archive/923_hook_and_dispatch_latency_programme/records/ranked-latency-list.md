# Phase 2: The Ranked Candidate List

Ordering criterion: **estimated saving (ms per affected Bash call, or qualitative for cycle-side
items) against risk** — the highest-saving, lowest-risk, most-provable entries first. All
measurements below are this dispatch's own Phase 1 figures (`records/latency-baseline.md`/
`.jsonl`), not D1's plan-time figures, per that record's own "Disagreement with D1" note.

## Per-Bash-chain hooks (candidate 1, ranked individually per hook as the plan requires)

### 1. `guard-destructive-git.sh` (PreToolUse:Bash)

- **Measured cost**: 236.5 ms (no-git payload) / 198.9 ms (git payload), dominated by an
  unconditional `git status --porcelain` call (193.5 ms isolated) at line 447.
- **Narrowing proposed**: hoist a single `git`-token precondition on `$COMMAND_SCAN`, placed
  immediately after `COMMAND_SCAN` is computed (line ~216) and AFTER `sp_snapshot_pre` (line 164,
  which stays unconditional — it is not text-driven), that short-circuits with `exit 0` when no
  literal `git[[:space:]]` token is present. Every detector below this point — Gate A/B, the
  stash-pop identity check, line 447's clean-tree exemption, and every over-staging/destructive-
  command detector — already requires a `git` token match (confirmed by exhaustive read-through
  of all 11 `COMMAND_SCAN`-matching call sites).
- **Estimated saving**: ~190-200 ms per Bash call carrying no `git` token (the dominant share of
  the chain's total cost), i.e. for every non-git Bash call.
- **Risk note**: LOW. The one way this could narrow coverage is if some detector matched without
  requiring a `git` token — confirmed by direct `grep -n COMMAND_SCAN` read-through that none do.
- **Provability test**: two-direction fixture — (a) a representative no-`git` command (`ls -la`)
  exits 0 without running `git status --porcelain` at all (confirmable via a trace/stub); (b)
  every previously-tripping fixture (`git reset --hard`, `git clean -fd`, the `git add -A`/`.`/
  directory-pathspec shapes, `git commit -am`, bare `git stash`, the foreign-stash-pop shape)
  still exits 2 with unchanged stderr text.
- **Verdict**: **admit-phase-3**.

### 2. `record-stash-provenance.sh` (PostToolUse:Bash)

- **Measured cost**: 71.8–90.8 ms, of which only ≈22 ms is named parts (library source, 2× `jq`,
  2 direct `git` calls); the remaining ≈70-85 ms gap is `sp_record_new_owned`'s `while read` loop
  forking one `grep -qxF` subprocess PER entry in `git stash list` (21 entries in this repo today)
  — an O(N) cost in the live stash-entry count, not a fixed cost.
- **Narrowing proposed**: replace the per-entry `printf | grep -qxF` fork inside
  `stash-provenance-lib.sh`'s `sp_record_new_owned` with an in-memory bash associative-array
  membership test (`declare -A`), built once from `pre_shas`, eliminating per-entry subprocess
  forks while preserving the exact same iteration order, the exact same per-entry logic (skip if
  already in `pre_shas`; skip if already in `owned_file`; else append), and the exact same
  fail-open/fail-closed semantics. This is a mechanical fork-elimination, not an algorithm change
  (no sort, no `comm`, no reordering) — chosen over a `comm`/`sort`-based rewrite specifically
  because it needs no semantic reasoning about order-sensitivity to verify equivalence.
- **Estimated saving**: most of the ≈70-85 ms gap at this repo's current 21-entry stash list;
  the saving SCALES UP as the live stash-entry count grows, since the eliminated cost is O(N).
- **Risk note**: MEDIUM. This is the write half of the ownership ledger
  `guard-destructive-git.sh`'s class-3 (stash-identity) predicate reads for correctness — a
  misattributed "owned" or "not owned" verdict has real security consequence (wrongly allowing or
  blocking a stash pop). Mitigated by keeping the per-entry decision logic byte-identical (only
  the membership test's implementation changes, not what it decides) and by a dedicated
  equivalence fixture.
- **Provability test**: feed `sp_record_new_owned` (via a test harness that pre-populates
  `pre_file`/`owned_file`) several synthetic `git stash list` corpora — empty, 1 entry, several
  entries all new, several all pre-existing, a mix, and duplicate shas — and assert the resulting
  `owned_file` contents are byte-identical between the old (`grep`-forking) and new (associative-
  array) implementations for every corpus.
- **Verdict**: **admit-phase-3**.

### 3-10. The remaining eight `PreToolUse:Bash`/`PostToolUse:Bash` hooks

| Hook | Mean ms (no-git / git) | Dominant cost shape |
|------|--------------------------|----------------------|
| `detect-noop-bash.sh` | 33.5 / 41.7 | shell start + jq + pattern match (PostToolUse) |
| `guard-git-push.sh` | 31.3 / 31.5 | shell start + jq + `COMMAND_SCAN`-style `push`-token grep |
| `validate-task-creation-audit.sh` | 29.4 / 23.3 | shell start + jq + content check |
| `validate-load-generator.sh` | 25.4 / 25.6 | shell start + jq + heredoc-shape check |
| `validate-bounded-waiter.sh` | 23.3 / 19.8 | shell start + jq + waiter-shape check |
| `guard-gh-write.sh` | 22.0 / 21.7 | shell start + jq + `gh`-token check |
| `guard-commit-citations.sh` | 17.2 / 12.9 | shell start + jq + commit-shape check |
| `validate-no-python-state-write.sh` | 12.8 / 10.2 | shell start + jq + content check |

Each of these eight was checked directly (`grep` read-through of its own source) for the SAME
"unconditional, expensive, non-text-gated call ahead of a cheap text check" shape that made
`guard-destructive-git.sh` admissible. **None has it**: every one of them already computes its
own command-shape match (a `grep`/pattern test on `$COMMAND`/`$COMMAND_SCAN`) as close to the top
of its script as the hook's own early-exit structure allows, with no unconditional subprocess
call preceding that check the way `git status --porcelain` precedes `guard-destructive-git.sh`'s
detectors. Their measured costs (10-42 ms) are consistent with being at or near the measured
process-startup floor (shell start ≈3.5 ms + ~2 `jq` calls ≈3 ms each + the hook's own
lightweight text processing) — there is no large unconditional call left to hoist a precondition
around. A command-shape narrowing here would save single-digit-to-low-tens of milliseconds at
best, for real engineering and verification effort per hook (each is an independent fail-open
security guard with its own fixture suite).

- **Verdict (all eight)**: **defer-to-user**. No entry here has a comparably provable, high-
  saving narrowing; landing any of them is judged not worth the per-hook verification cost
  relative to the saving, given Phase 3's own effort budget and the two items already admitted
  above account for the overwhelming majority of the measured chain cost.

## Candidate 2: shared-process merging of same-event hooks

- **Measured cost of the floor it is bounded by**: `bash -c 'exit 0'` ≈ 3.5 ms; one `jq` call ≈
  3.0 ms (this phase's own measurement; D2's plan-time quiet-host figures were 2.9/2.6 ms —
  consistent within noise).
- **Estimated saving**: merging the 9 `PreToolUse:Bash` hooks into one process removes at most
  8 shell-starts (~28 ms); merging the 2 `PostToolUse:Bash` hooks removes at most 1 shell-start
  (~3.5 ms). Total ceiling ≈31 ms out of a ≈500 ms chain — under 7%, and that is the BEST case
  (zero merge-overhead), not the expected case.
- **Risk note**: HIGH relative to the saving. Eleven independently-authored, independently fail-
  open guards would share one process's failure domain: a crash, an unexpected `set -e` exit, or
  a resource leak in any one guard's code path could now silently skip every OTHER guard in the
  same merged group, which is a materially different and worse failure mode than today's "one
  guard fails open, the other ten still run independently."
- **Provability test**: none proposed — this candidate is not reduced to a concrete file/test
  pair in this round; a merge implementation would need its own design (ordering, partial-
  failure semantics, output aggregation) before a two-direction fixture could even be written.
- **Verdict**: **defer-to-user**. The ceiling saving is small and the failure-domain risk is
  real and not yet reduced to a provable, bounded change.

## Candidates 3 & 4: per-cycle orchestrate wall clock, and serial-to-concurrent steps

- **Measured cost**: real historical `specs/events.jsonl` `lifecycle_stage` aggregates —
  `preflight` 7.11 s mean (n=2,694, max 124.98 s), `postflight` 6.51 s mean (n=2,585, max
  107.42 s) — see `latency-baseline.md` Section 5 for why a live, per-script re-measurement of
  `orchestrate-cycle-plan.sh`/`orchestrate-build-dispatch.sh`/`orchestrate-cycle-postflight.sh`/
  `verify-deploy.sh` was not performed in this round (concurrency risk against the live batch,
  plus the Batch Gate Deferral directive's prohibition on an extra full gate sweep).
- **No concrete serial-to-concurrent candidate is named here**: without a per-script wall-clock
  breakdown, no gate's input set can be shown unchanged under a proposed concurrency change — the
  plan's own bar ("name the gate it sits before and state what inputs that gate must still
  observe") cannot be met on the evidence this round collected. Per Phase 4's own Scope
  Hypothesis, the dominant per-cycle cost is believed to be the gate-8 suite battery itself
  (~212 s at `--jobs 4`, cited from `context/standards/shell-script-testing.md`, carried
  unverified here) rather than any serial orchestrate-script step — plausible given the
  preflight/postflight aggregates above are an order of magnitude smaller than that figure.
- **Verdict**: **defer-to-user**, for both candidates, pending an isolated (non-batch) re-run of
  this phase's probe in `--cycle-stage` mode against a private `specs/state.json` copy — recorded
  as a deferred refinement in Phase 5's writeup, not performed in this round.

## Candidate 5: the dispatch-watchdog alert-file reader

- **What already landed** (confirmed by direct reading, not assumed): `orchestrate-cycle-
  postflight.sh` accepts `--alert-file PATH` and folds `orchestrate-dispatch-watchdog.sh`'s
  `stranded`/`outer_bound_reached` verdicts into its own stall/strand corroboration logic
  (`agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` lines ~214-276,
  ~1229-1560). `skill-orchestrate/SKILL.md` documents the `pending_stall_reprompt[]`/
  `stall_ledger[]` batched re-prompt relay this feeds, with `test-stall-reprompt-wiring.sh`
  covering the wiring.
- **Residual gap, stated precisely**: every one of these consumption points runs AFTER a
  dispatch returns, inside postflight. **Nothing reads the watchdog's alert file WHILE a dispatch
  is still running** — a stalled dispatch is only ever noticed at the NEXT postflight, which
  cannot happen until the stalled dispatch itself eventually returns or times out. A true
  mid-dispatch reader would need new standing infrastructure (a poller or daemon running
  concurrently with the dispatch, plus a mechanism to signal the live orchestrating session) —
  this is a new feature, not a latency narrowing, and is out of this programme's
  measured-cost-vs-risk frame entirely.
- **Estimated saving**: not latency in the per-Bash or per-cycle sense this programme measures —
  the benefit would be detection LEAD TIME on an already-rare event (a stalled dispatch), not a
  wall-clock reduction on the common path.
- **Risk note**: substantial design risk (new concurrent infrastructure, no existing fixture to
  extend) for a benefit this programme's own measurement frame does not quantify.
- **Provability test**: not reduced to one in this round.
- **Verdict**: **defer-to-user**. Per Phase 4's own Scope Hypothesis, nothing is landed here;
  the gap is recorded for the user to decide on, not silently dropped.

## Summary table (ordered by saving against risk)

| # | Candidate | Saving | Risk | Verdict |
|---|-----------|--------|------|---------|
| 1 | `guard-destructive-git.sh` git-token precondition | ~190-200 ms/call (non-git calls) | Low — provable by exhaustive read-through | **admit-phase-3** |
| 2 | `record-stash-provenance.sh` fork-elimination | ~70-85 ms/call today, scales with stash count | Medium — correctness-sensitive, mitigated by byte-identical-output fixture | **admit-phase-3** |
| 3-10 | 8 remaining per-Bash hooks | <40 ms/hook ceiling, already near process-startup floor | Unfavorable effort/saving ratio | **defer-to-user** (×8) |
| 11 | Shared-process merge (candidate 2) | ≤31 ms ceiling | High — shared failure domain across 11 guards | **defer-to-user** |
| 12 | Cycle-side serial→concurrent (candidates 3/4) | Unmeasured this round (cycle scripts not independently re-measured) | Unmeasured | **defer-to-user** |
| 13 | Mid-dispatch watchdog reader (candidate 5) | Not a latency saving (detection lead time only) | New infrastructure risk | **defer-to-user** |

This record satisfies DONE WHEN clause 1: every entry above carries a measured cost, an
estimated saving, a risk note, and an explicit verdict, ordered by saving against risk.

## Phase 4: Cycle-Side Disposition, Confirmed

This section is Phase 4's own confirmation of the cycle-side disposition already ranked in the
sections above (candidates 2, 3/4, and 5 were all ranked `defer-to-user` during Phase 2, using
evidence gathered at that time by direct reading of `orchestrate-cycle-postflight.sh` and
`skill-orchestrate/SKILL.md`). Phase 4 re-confirms, with no new code landed:

- **Candidate 5 (watchdog mid-dispatch reader)**: re-confirmed by the same direct reading cited
  above (`orchestrate-cycle-postflight.sh`'s `--alert-file` consumption and the
  `pending_stall_reprompt[]`/`stall_ledger[]` relay) — nothing reads the alert file DURING a
  dispatch; this residual is real and precisely stated, not newly discovered here. Nothing is
  landed: a true mid-dispatch reader is new standing infrastructure, out of this programme's
  measured-cost-vs-risk frame, exactly as Phase 2 ranked it.
- **Candidates 3/4 (cycle wall clock; serial-to-concurrent)**: re-confirmed as `defer-to-user` —
  no per-script wall-clock breakdown was collected (Phase 1's deliberate concurrency-risk scoping
  decision, Section 5 of `latency-baseline.md`), so no concurrency candidate meets the plan's own
  "name the gate, show inputs unchanged" bar. Nothing is landed.
- **No admit-phase-4 entries exist** in the ranking, so this phase lands zero code changes on the
  cycle side, exactly matching its own plan-authored Scope Hypothesis.

This phase's own verification (`run-all.sh --only <the 23 suites named in D4>`) confirms the
23-suite set remains green with no touched files on the cycle side (see `latency-baseline.md`'s
own verification record for the exact run).

## Phase 5: Per-Guard Coverage Demonstration (DONE WHEN clause 4)

For every guard this task touched, its full suite was re-run against the DEPLOYED tree
(post-redeploy) and reports the same pass count as the source-store runs in Phases 1-3:

- **`guard-destructive-git.sh`**: `test-guard-destructive-git.sh`, 120/120 passing against the
  deployed tree. Named previously-tripping fixture still trips: `git reset --hard` on a dirty
  repo still exits 2 (see `assert_blocked_dirty` case "direction (b)"); the full 117-case
  pre-existing battery (concurrency-gated history-rewrite predicate, stash-identity foreign-pop
  refusal, every over-staging shape, every grant-consumption case) is unchanged.
- **`record-stash-provenance.sh` / `stash-provenance-lib.sh`**: `test-record-stash-provenance.sh`,
  11/11 passing against the deployed tree. Named previously-tripping-equivalent fixture still
  correct: the real-stash-push acceptance case ("a call that creates a new stash appends exactly
  one line to the owned-file") and the fail-closed missing-pre-file case are both unchanged; the
  new equivalence case independently confirms the rewritten function's output against a
  `comm`-based oracle at repository-relevant scale (25 entries).

No guard's coverage is narrower after this task than before: both touched guards' full fixture
suites pass identically pre- and post-narrowing, pre- and post-redeploy.
