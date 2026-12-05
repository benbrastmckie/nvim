# Research Report: Task #688

**Task**: 688 - dispatch_redeploy_clears_staleness_verdict
**Started**: 2026-12-02T23:24:00Z
**Completed**: 2026-12-02T23:57:00Z
**Effort**: medium
**Dependencies**: serialized against the open record `cycle_postflight_containment_parity` (same file, different defect) — see Territory
**Sources/Inputs**: Codebase (agent-system/extensions/core scripts/lua), live reproduction script
**Artifacts**: specs/688_dispatch_redeploy_clears_staleness_verdict/reports/01_dispatch_redeploy_clears_staleness_verdict.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The dispatch description's own stated mechanism ("the gate reads a verdict computed earlier
  in the cycle") is **not** what causes the defect. `scripts/lib/deploy-freshness-lib.sh`'s
  `deploy_freshness_status()` already re-reads `.claude-extensions.json` and recomputes the
  source-store HEAD **live, on every call** — confirmed both by reading the function body and
  by the existing fixture `scripts/tests/test-postflight-deploy-gate.sh` Case 8
  ("refusal-then-recovery... demonstrates the gate re-evaluates freshness on every call rather
  than latching a refusal"). Re-probing at gate time is already the behavior; proposing it as
  the fix would be a no-op.
- The real mechanism: freshness is tracked as a **git-commit-hash equality** check
  (`source_git_head` recorded at the last successful load/deploy vs. `git log -1 --format=%H --
  <source_dir>` recomputed at gate time), stamped by
  `lua/neotex/plugins/ai/shared/extensions/state.lua`'s `resolve_source_git_head()`. That
  stamping reads **committed** history only — it has no visibility into uncommitted
  working-tree edits.
- `deploy-headless.sh` copies the **live working tree** of `agent-system/extensions/<name>/`
  into `.claude/` (content-correct immediately), but the stamp it leaves behind reflects
  whatever was the last commit *at that instant*. This repo's own git-workflow mandate
  (`rules/git-workflow.md`'s Commit-Per-Green-Substep Mandate: verify, *then* commit) means a
  dispatch that deploys as a verification step for a phase's edits will, by design, commit
  those edits **immediately after** the deploy that already captured them. That post-deploy
  commit advances the committed HEAD for `source_dir` past the value the stamp recorded a
  moment earlier — even though no further file content changed. The next freshness check (the
  postflight completion-deploy gate) then sees `recorded != recomputed` and refuses with exit 6,
  even though `.claude/` is byte-for-byte current.
- I mechanically reproduced this sequence in an isolated throwaway fixture (edit → deploy-time
  stamp capture → mandated post-deploy commit → recompute): the two hashes differ every time,
  confirming the defect is **structural**, not occasional — it fires on any dispatch whose
  terminal source-store phase follows the mandated verify-then-commit order, which is the
  *only* sanctioned order this repo's own rules permit.
- Recommended direction: decouple the freshness signal from commit-hash equality by having the
  stamp (and its comparison) key off **working-tree content** of `source_dir` rather than (or
  in addition to) the committed revision — e.g. a reproducible content digest captured at
  deploy time and recompared at gate time. A commit that lands after a deploy with no
  intervening edits produces an identical digest and is correctly read as fresh; an edit that
  lands after the last deploy (committed or not) changes the digest and is correctly refused.
  This satisfies the deliverable's two required fixture directions without relaxing the gate's
  criterion for a genuinely stale tree.

## Context & Scope

Scope was limited to understanding **why** the postflight completion-deploy gate
(`update-task-status.sh` PHASE 0.5, exit 6) can refuse a dispatch that has already deployed
cleanly inside its own run, and to evaluating the two remediation directions the task
description proposes. No code was changed (research phase only); SOURCE STORE
(`agent-system/extensions/core/**`) was read-only navigated per
`rules/source-store-deploy-boundary.md`. A standalone repro was built under the session
scratchpad (`/tmp/claude-1000/s/670257427116/scratchpad/repro688/repro.sh`), never under
`agent-system/**` or `.claude/**`, so it carries no deploy-boundary or deliverable-naming
obligation.

Files read: `scripts/lib/deploy-freshness-lib.sh`, `scripts/update-task-status.sh` (PHASE 0.5
block), `scripts/command-gate-out.sh` (rc==6 single-task redeploy trigger), `scripts/deploy-headless.sh`
(header/contract), `scripts/orchestrate-cycle-postflight.sh` (deploy_pending_refusal /
derived_staleness_refusal wiring), `scripts/lib/redeploy-checkpoint-lib.sh` (checkpoint caller
census), `lua/neotex/plugins/ai/shared/extensions/state.lua` (`resolve_source_git_head`,
`mark_loaded`), and `scripts/tests/test-postflight-deploy-gate.sh` (existing fixture coverage,
Cases 1/2/7/8).

## Findings

### Codebase Patterns

- **Freshness is computed by exactly one shared algorithm**,
  `scripts/lib/deploy-freshness-lib.sh`'s `_deploy_freshness_status_one()`, consumed by both the
  advisory `check-deploy-freshness.sh` (CHECKPOINT 1, silent-unless-stale) and the blocking
  `update-task-status.sh` PHASE 0.5 gate (exit 6). There is no second, independent staleness
  computation to fix in parallel: `deploy-headless.sh` itself has exactly two sanctioned
  automated callers (`orchestrate-cycle-plan.sh`'s Inter-Cycle Redeploy Checkpoint and
  `command-gate-out.sh`'s single-task rc==6 defensive-correction branch — enforced by
  `scripts/tests/test-lint-deploy-caller-wrap.sh`'s two-file census), and neither computes
  freshness inline; both ultimately route through the same lib. This means a fix to the
  comparison algorithm in one place benefits every consumer, and the territory conflict named
  in the dispatch (the open `cycle_postflight_containment_parity` record touching
  `orchestrate-cycle-postflight.sh`'s commit-staging logic) is almost certainly irrelevant to
  implementing this fix — the postflight commit-staging defect that record owns is unrelated to
  where/how freshness is computed.
- **The comparison is git-commit-hash equality, not content equality.**
  `_deploy_freshness_status_one()` recomputes `git -C "$repo_toplevel" log -1 --format=%H --
  "$source_dir"` and compares it byte-for-byte against the `source_git_head` value recorded in
  `.claude-extensions.json`. Any commit that touches `source_dir` — even one that reproduces
  content already deployed — changes this comparison's outcome.
- **The stamp is written from committed history only.**
  `state.lua`'s `M.resolve_source_git_head()` runs the identical `git log -1 --format=%H --
  <source_dir>` against the enclosing repo. It has no path that considers uncommitted
  working-tree state. `deploy-headless.sh` itself (via the nvim `manager.resync_all`/`manager.load`
  engine it drives) copies the **live working tree** into `.claude/`, so the deployed file
  *content* can be (and normally is) ahead of the commit the stamp captures at that instant.
- **This repo's own git-workflow mandate forces exactly the ordering that trips the gate.**
  `rules/git-workflow.md`'s Commit-Per-Green-Substep Mandate requires verifying a step *before*
  committing it ("Do Not Commit: ... Failed operations (rollback instead)"). For a phase whose
  own verification step *is* a deploy (deploy-headless.sh's inline `verify-deploy.sh
  --skip-slow` pass, or a task that treats a clean redeploy as its terminal-phase acceptance
  criterion, as cited in the task description's second occurrence — "ran deploy-headless.sh as
  its own terminal phase, landing clean at 41 checks and 0 failures"), the only compliant order
  is: edit → deploy (verify) → commit. The commit that necessarily follows a successful
  terminal-phase deploy advances the committed HEAD for `source_dir` past the stamp the deploy
  just wrote, with **zero intervening file-content change**.
- **Mechanically confirmed the exact sequence** with a throwaway repro (not persisted beyond the
  session scratchpad): initial commit → uncommitted edit → capture
  `git log -1 --format=%H -- source_dir` (models the deploy-time stamp) → commit the edit (models
  the mandated post-deploy phase-closing commit) → recompute the same git-log query (models the
  gate's live re-probe). The two hashes differed on every run, by construction — the stamp is
  always exactly one commit "behind" the instant a post-deploy commit lands, independent of
  content.
- **The gate's live re-probe is already correct and already tested as non-sticky.**
  `test-postflight-deploy-gate.sh` Case 8 ("refusal-then-recovery") already exercises "stale on
  first call, then `.claude-extensions.json`'s `source_git_head` is updated to the source repo's
  current HEAD, then a second call on the identical task succeeds" — but that fixture models
  the scenario where the recorded head is brought current *without* a further commit occurring
  afterward (i.e., deploy-after-commit ordering, or an external redeploy with nothing further
  landing). It does **not** model the defect's actual trigger: a single postflight call,
  immediately after a dispatch's own deploy-then-commit sequence, where the stamp is
  one-commit-stale by construction. No existing fixture reproduces the measured defect
  (occurrence 2's "deployed clean, then refused anyway" shape) in a single postflight call.

### External Resources

Not applicable — this is a pure codebase/control-flow defect internal to this repository's own
deploy-freshness machinery; no external library or documentation was consulted.

## Recommendations

- **Primary direction**: decouple the freshness signal from commit-hash equality for the
  specific case this defect occupies, by having the stamp capture (and the gate compare)
  **working-tree content** of `source_dir`, not solely the committed revision. Concretely: at
  stamp time (inside the same `state.lua` write path that already computes
  `source_git_head`), additionally compute a reproducible digest over `source_dir`'s current
  on-disk file set (e.g., a sorted recursive content hash) and store it alongside
  `source_git_head`. At gate time, `deploy-freshness-lib.sh`'s comparison should treat the
  extension as fresh if the recomputed content digest still matches the recorded one, **even
  when the commit-hash comparison alone would read stale** — because an unchanged digest proves
  no file edit landed between the deploy and the check, regardless of what commit boundary fell
  in between. If the digest does differ, fall through to today's STALE verdict. This is additive
  to the existing commit-hash field (nothing in `.claude-extensions.json`'s existing shape needs
  to be removed), keeps `check-deploy-freshness.sh`'s advisory consumer and the blocking gate on
  one shared algorithm (per the Findings above), and requires no change to call-site ordering,
  call-site count, or the "exactly two sanctioned deploy-headless.sh callers" invariant
  `test-lint-deploy-caller-wrap.sh` enforces.
- **Alternative considered and not recommended as primary**: a "deploy landing window" marker
  (e.g., a `deploy_landed_at` timestamp written by the deploy and compared against the
  `source_dir` commit's timestamp at gate time). This matches the dispatch description's second
  suggested direction ("have deploy-headless.sh record a landing the gate can read and compare
  against the dispatch window") more literally, but a timestamp alone cannot distinguish "a
  commit landed after deploy that reproduces already-deployed content" (should read fresh) from
  "a commit landed after deploy that introduces a genuinely new, undeployed edit" (must still
  read stale) — exactly the two outcomes the deliverable's fixture requirement needs
  distinguished. A timestamp-only marker would have to be paired with a content check anyway to
  make that distinction safely, at which point the content digest alone is simpler and strictly
  sufficient without an added timestamp field.
- **Re-probing "at gate time" (the dispatch description's first suggested direction) is already
  implemented** and should not be re-proposed as the fix in the planning phase — see Findings.
  The planning phase should scope the change to the stamping/comparison algorithm itself
  (`state.lua::resolve_source_git_head` and its caller in the load/mark-loaded path, plus
  `deploy-freshness-lib.sh::_deploy_freshness_status_one`), not to the call sites that already
  invoke it live.
- **Fixture coverage** (per the deliverable's explicit requirement): extend
  `test-postflight-deploy-gate.sh` with at least one new case modeling the exact sequence this
  report reproduced — edit (uncommitted) → stamp capture → commit → single postflight call —
  asserting exit 0 (admitted) when the content digest is unchanged since the stamp, alongside a
  second new case holding content-digest capture fixed while a *further*, genuinely new,
  undeployed edit lands and commits — asserting the existing exit 6 refusal still fires. Both
  cases should be additive to the existing Case 1/2/7/8 suite, not replacements, since those
  already correctly pin the non-sticky re-probe property this fix must not regress.

## Decisions

- Scoped this report to root-cause analysis and remediation-direction evaluation only; no
  source-store or deployed files were modified, per the research-phase dispatch contract.
- Treated the dispatch description's first suggested remediation ("re-probe freshness at gate
  time") as **already implemented and not viable as the fix**, based on direct code reading and
  the pre-existing Case 8 fixture, rather than carrying that framing forward unexamined into the
  planning phase.
- Did not attempt to reproduce the defect against the real deployed tree or real
  `.claude-extensions.json` — the throwaway isolated-fixture repro (same structural shape as
  `test-postflight-deploy-gate.sh`'s own fixture-repo pattern) was sufficient to mechanically
  confirm the hash-divergence mechanism without any risk to this repo's own live state.

## Risks & Mitigations

- **Risk**: a content-digest comparison could mask a genuine staleness case if the digest
  algorithm is not sensitive to the right set of files (e.g., ignores a file the deploy engine
  actually copies, or is computed over the wrong path). *Mitigation*: the planning phase should
  derive the digest over the identical file set `deploy-headless.sh`'s underlying copy engine
  (`manager.resync_all`/`manager.load`) actually installs for that extension — not a fresh glob
  — and the new fixture cases above should include a case where a file changes that the digest
  must catch, proving the digest is not accidentally too coarse (e.g., hashing only directory
  mtimes) or too narrow (e.g., missing a subdirectory the deploy engine does install).
- **Risk**: widening `.claude-extensions.json`'s schema with a new per-extension field touches a
  file several scripts parse with `jq` assumptions about present keys. *Mitigation*: the field
  should be purely additive and optional-to-read (mirroring how `source_git_head` itself is
  already treated as optional/`CANNOTVERIFY`-on-absence in
  `_deploy_freshness_status_one()`), so an extension entry written by an older code path before
  this fix lands still degrades to today's commit-hash-only behavior rather than erroring.
- **Risk**: a content digest computed over a large extension's source tree on every
  `deploy_freshness_status` call (which already runs per-extension, per-gate-invocation) could
  add measurable wall-clock cost to a gate this repo deliberately keeps "check-only, cheap, and
  always-on" (PHASE 0.5's own header: "no mutex acquisition, no jq write, no deploy-freshness
  lookup, no landing-verify subprocess" refusal-path framing, implying the pass-through path is
  meant to stay cheap too). *Mitigation*: recommend the planning phase benchmark the chosen
  digest algorithm against the largest extension's source tree (`core` itself, the extension
  implicated by both cited occurrences) before committing to it, and prefer a cheap, already-available
  primitive (e.g., `git -C "$source_dir" status --porcelain` plus a working-tree `git
  diff --stat` against the recorded commit, if git itself can answer "does the working tree
  differ from commit X" cheaply) over a from-scratch file-content hash if one is available with
  equivalent correctness.

## Context Extension Recommendations

- **Topic**: deploy-freshness semantics (commit-hash vs. content-based staleness).
- **Gap**: no existing context file documents that `source_git_head`-based freshness is a
  committed-history check with a known blind spot against the mandated verify-then-commit
  ordering. A future contributor touching `deploy-freshness-lib.sh` or `state.lua`'s stamping
  logic has no pointer to this interaction without re-deriving it (as this report had to).
- **Recommendation**: once a fix lands, add a short note to
  `context/patterns/regeneration-is-manual-only.md` (which already documents
  `deploy-headless.sh`'s contract and sanctioned callers) or to a new
  `context/standards/deploy-freshness-semantics.md`, recording the commit-hash-vs-content
  distinction and the verify-then-commit ordering hazard this report identifies, so the next
  defect in this area starts from the mechanism rather than from the symptom.

## Appendix

- Search/read queries used: `grep -rn "stale"` over `scripts/` (core extension source store);
  targeted reads of `deploy-freshness-lib.sh`, `update-task-status.sh` PHASE 0.5,
  `command-gate-out.sh`'s rc==6 branch, `deploy-headless.sh` header, `orchestrate-cycle-postflight.sh`'s
  `deploy_pending_refusal`/`derived_staleness_refusal` wiring, `redeploy-checkpoint-lib.sh`
  header, `state.lua`'s `resolve_source_git_head`/`mark_loaded`, and
  `test-postflight-deploy-gate.sh` Cases 1/2/7/8/9.
- Repro script location (session scratchpad, not a project artifact):
  `/tmp/claude-1000/s/670257427116/scratchpad/repro688/repro.sh`.
- Citations carried from the dispatch's own origin record: issue-log entries
  `iss_1795458111817_E2ou8C` (task-scoped first occurrence) and
  `iss_1795458111998_VgGZ4g` (task-scoped second, sharper occurrence) — not independently
  re-verified against those tasks' own artifacts in this pass; this report verifies the
  *mechanism* those entries describe against live code and a fresh repro, not the entries'
  own prose.
