# Phase 1: Rerunnable Latency Probe, Counting Rule, and Pre-Change Baseline

Measured at commit `b3c6d2e5a` (this dispatch's own starting point; plan-authoring commit was
`f7dec23ec`). Host load during measurement was **not quiet** — `uptime` reported a 1-minute load
average between 4.3 and 5.5 throughout this phase, because this dispatch ran inside a live
multi-task `/orchestrate` batch with roughly 20 concurrent sibling dispatches. Every figure below
carries its own load average; a before/after comparison across phases that differ in load is
reported as such, never silently presented as a saving. This materially changes several of D1's
plan-time numbers (which were measured on a quiet host) — see "Disagreement with D1" below.

## 1. The Rerunnable Probe

`records/hook-latency-probe.sh` (this task directory). Accepts `--hook-dir DIR`, `--iterations N`
(default 20), `--payload FILE`, and a list of `hookfile.sh:Event:Matcher` specs in hook mode, or
`--cycle-stage NAME --cmd "..."` in cycle-stage mode. Emits one JSONL row per measurement to
`records/latency-baseline.jsonl` (or an explicit `--out`, always validated to resolve under this
task's own `records/` directory). `bash -n` clean; `lint-shellcheck.sh` reports zero findings at
`-S warning`.

**Rerunnability check**: `guard-destructive-git.sh` and `record-stash-provenance.sh` were each
measured three times at 20 iterations across this phase (two deliberate runs plus one rerun
check). Means: `guard-destructive-git.sh` 236.5 / 198.9 / 202.0 ms; `record-stash-provenance.sh`
71.8 / 75.9 / 90.8 ms. That is roughly ±19% and ±21% of each hook's own cross-run mean — **not**
tight agreement. The tolerance this record states, given the measured host load variance, is
**±25% of the cross-run mean at the same iteration count**, not a tighter bound: this host was
never quiet during this phase, and the probe's own output faithfully records `loadavg_1m` beside
every row precisely because the raw means are not comparable without it. A quiet-host rerun would
be expected to tighten this considerably (D1's own quiet-host figures are in that neighborhood).

## 2. The Counting Rule

**Question**: what does one recorded `PreToolUse:Bash` / `PostToolUse:Bash` transcript occurrence
actually count, and why does `PreToolUse:Bash` (9,732) run so far below `PostToolUse:Bash`
(146,994) when 9 hooks are registered on the former and only 2 on the latter?

**Method**: read actual transcript files under `~/.claude/projects/` directly (not aggregated
tooling) across a sample of interactive top-level session logs and subagent-run logs.

**Finding — the rule differs by transcript kind, and this is the dominant cause of the
discrepancy, confirming the dispatch's own hint that it is substantially a recording artifact**:

- **PostToolUse hooks**: every registered hook under a matching event+matcher writes its own
  `{"type":"attachment","attachment":{"type":"hook_success","hookName":"PostToolUse:Bash",
  "command":"...","durationMs":N}}` record, **one per hook, per matching tool call**, in every
  transcript kind sampled (top-level interactive sessions and subagent-run logs alike). With 2
  hooks registered on `PostToolUse:Bash`, one Bash tool call yields exactly 2 such records. This
  was directly confirmed in a subagent log where 86 `PostToolUse:Bash` records corresponded to
  exactly 43 Bash calls (86/43 = 2.0, matching the 2 registered hooks).
- **PreToolUse hooks**: a passing (non-blocking) `PreToolUse:Bash` hook writes **no structured
  per-hook attachment at all** in a top-level interactive session transcript — of 8 sampled
  top-level session files, 6 had zero `"hookName":"PreToolUse:Bash"` records regardless of Bash
  call volume, and the one file that recorded any PreToolUse activity at all did so only via a
  **denial** (`permissionDecision.reasonCode:"hook:PreToolUse"` inside a `tool_result`, which
  names only the blocking hook's chain position, e.g. `"[command hook 5]"`, never all 9).
  A **subagent-run log**, by contrast, DOES record `PreToolUse:Bash` `hook_success` attachments —
  but even there, only **one** record appears per Bash call (43 `PreToolUse:Bash` records for 43
  Bash calls in the sampled file), and its `command` field reads the opaque, non-identifying
  string `"command hook 13"` rather than naming which of the 9 registered hooks actually ran.
  Chain POSITION is recorded; hook IDENTITY is not, in this transcript shape.

**Conclusion / the stated counting rule**: one `PostToolUse:Bash` occurrence in the 1,144-session
corpus counts one individual hook's own completed run, so dividing by the 2 registered hooks
(146,994 / 2 ≈ 73,497) is the better estimate of actual Bash-tool-call volume carried by that
signal. One `PreToolUse:Bash` occurrence does **not** reliably count either "one hook run" or "one
Bash call" — it is dominated by denial events in interactive sessions and by an undercounted,
position-only, identity-opaque success record in subagent logs, so the raw 9,732 figure
materially UNDERSTATES PreToolUse:Bash chain executions and must not be used to estimate a
per-hook cost contribution at corpus scale. **No per-week aggregate total is derived from the
carried PreToolUse:Bash 9,732 figure in this record for this reason** — it is recorded as
unverifiable at the stated precision, per the obligation not to carry an unverifiable figure
forward silently. The PostToolUse-derived ~73,497-Bash-call estimate IS used below as the
corpus-scale call-volume figure the per-call chain cost (qv Section 3) multiplies against.

## 3. Per-Hook Baseline (measured this phase, `.claude/hooks`, byte-identical to the source store
at this commit — confirmed via `diff -q` on all ten files)

20 iterations each, two payloads (`ls -la` / `git status`), current host load 1m ≈ 4.6–5.5:

| Hook | Event | Mean ms (no-git payload) | Mean ms (git payload) |
|------|-------|---------------------------|------------------------|
| `guard-destructive-git.sh` | PreToolUse:Bash | 236.5 | 198.9 |
| `record-stash-provenance.sh` | PostToolUse:Bash | 71.8 | 75.9 |
| `detect-noop-bash.sh` | PostToolUse:Bash | 33.5 | 41.7 |
| `guard-git-push.sh` | PreToolUse:Bash | 31.3 | 31.5 |
| `validate-task-creation-audit.sh` | PreToolUse:Bash | 29.4 | 23.3 |
| `validate-load-generator.sh` | PreToolUse:Bash | 25.4 | 25.6 |
| `validate-bounded-waiter.sh` | PreToolUse:Bash | 23.3 | 19.8 |
| `guard-gh-write.sh` | PreToolUse:Bash | 22.0 | 21.7 |
| `guard-commit-citations.sh` | PreToolUse:Bash | 17.2 | 12.9 |
| `validate-no-python-state-write.sh` | PreToolUse:Bash | 12.8 | 10.2 |

Chain totals at this host load: PreToolUse:Bash ≈ 398 ms (no-git) / 344 ms (git) across the 9
hooks; PostToolUse:Bash ≈ 105 ms (no-git) / 118 ms (git) across the 2 hooks; **≈ 503–462 ms per
Bash call**, close to D1's quiet-host estimate of ~527 ms despite the higher current load — the
dominant single cost (`guard-destructive-git.sh`) is itself lower under the git payload here,
which is noise, not a real payload-dependent effect (see Section 4: nothing in the chain before
line 447 is sensitive to payload content for a command this short).

### Disagreement with D1

D1 (plan-time, quiet host) reported `guard-destructive-git.sh` at 187.0 ms and
`record-stash-provenance.sh` at 83.1 ms. This phase's own measurement (noisy host) reports 198.9–
236.5 ms and 71.8–90.8 ms respectively for the same two hooks. The direction is inconsistent
(one hook reads higher here, the other is comparable or lower), which is itself evidence that the
difference is host-load noise rather than a systematic drift since `f7dec23ec` — no code changed
between the two measurement points. D1's relative ranking (these two hooks dominate the chain,
`guard-destructive-git.sh` costing roughly 2–3× `record-stash-provenance.sh`) is CONFIRMED by this
phase's own numbers; the absolute millisecond figures are not re-adopted verbatim and this
record's own numbers are what Phase 2 ranks against.

## 4. Cost Decomposition

### `guard-destructive-git.sh` (no-git payload, isolated component timing, 10 iterations each)

| Component | Mean ms | Text-driven? |
|-----------|---------|--------------|
| `cat` input + 2× `jq -r` extraction (`COMMAND`, `SP_SESSION_ID`) | 8.3 | n/a (always runs) |
| `sp_snapshot_pre` (source lib + call) | 27.3 | **No** — session/task-lock state, not command text |
| `COMMAND_SCAN` computation (2× `sed`) | 5.3 | n/a (always runs) |
| `git status --porcelain` (line 447, unconditional) | 193.5 | n/a — but gateable: see below |
| **Whole script (measured directly)** | **221.8** | |

Sum of named parts (8.3+27.3+5.3+193.5=234.4) matches the whole-script figure (221.8) within this
host's noise band, confirming no other material cost exists for a no-git command. Every
pattern-matching detector in the file between `COMMAND_SCAN`'s computation (line 214) and the
end of the script was confirmed by direct `grep -n 'COMMAND_SCAN'` read-through to require a
literal `git[[:space:]]+<subcommand>` token in `$COMMAND_SCAN` before it can match — Gate A/B
(commit --amend / HEAD-moving reset), the stash-pop identity check, the over-staging detectors
(add -A/./dir/glob, commit -a/-am), `reset --hard`, `checkout --`, `restore`, `clean -fd`, `stash
drop/clear`, bare/whole-tree `stash`, and forced `checkout`/`switch` all match on `$COMMAND_SCAN`
with a required `git` token (11 separate `grep -oE`/`grep -qE` call sites checked). `git status
--porcelain` at line 447 is the ONE unconditional call among them and runs regardless of whether
`$COMMAND_SCAN` contains a `git` token at all — this is exactly D3's claim, now directly confirmed
by reading every match site rather than taking the plan's own assertion on trust.

The one component that is NOT text-driven is `sp_snapshot_pre` (line 164): it reads session/
task-lock state to snapshot the pre-call stash SHA set, has nothing to do with `$COMMAND`
content, and must stay unconditional and ahead of any git-token short-circuit, exactly as D3
states.

### `record-stash-provenance.sh` (no-git payload, isolated component timing, 10 iterations each)

| Component | Mean ms |
|-----------|---------|
| `source stash-provenance-lib.sh` alone | 6.2 |
| `git rev-parse --git-dir` | 3.5 |
| `git stash list --format=%H` | 6.5 |
| 2× `jq -r` extraction (not separately isolated; ≈ 2× 3 ms from the floor measurement below) | ≈6 |
| **Whole script (measured directly)** | **105.8** |

Sum of named parts (≈22 ms) leaves a **≈84 ms gap**, exceeding even D1's own flagged gap (83.1 ms
measured vs ~14 ms of named parts) in absolute terms. **This gap is now explained, not merely
re-confirmed**: `bash -x` tracing of the full hook under the same payload shows
`sp_record_new_owned` (`stash-provenance-lib.sh`) running a `while IFS= read -r sha` loop over
every entry in `git stash list --format=%H` (**this repository currently carries 21 stash
entries** — `git stash list | wc -l` = 21), and for **every single entry** forking a
`printf '%s\n' "$pre_shas" | grep -qxF "$sha"` pipeline — i.e. one `grep` subprocess PER STASH
ENTRY, re-scanning the same pre-snapshot list each time, never a single batched comparison. This
is an O(N) subprocess-fork loop whose N is this repository's live stash-entry count, not a fixed
cost: 21 entries × (a `grep` fork under this host's current load) plausibly accounts for the
entire ≈84 ms gap at a few ms per fork. **This hook's wall-clock cost will grow as more stash
entries accumulate** — a materially different finding from "two git calls are slow," and the
correct basis for Phase 2 to rank this hook's optimizability against (collapsing the per-entry
loop into one `comm`/`grep -Fxf` call would remove most of this cost, but touches the exact
ownership-diff logic `guard-destructive-git.sh`'s class-3 stash-identity predicate depends on, so
it is NOT assumed landable here — Phase 2 ranks it, it does not pre-admit it).

## 5. Per-Cycle Orchestrate Wall Clock

**Scoping decision, stated plainly rather than silently narrowed**: `orchestrate-cycle-plan.sh`,
`orchestrate-build-dispatch.sh`, and `orchestrate-cycle-postflight.sh` all mutate
`specs/state.json`, dispatch files, locks, and/or the plan cache on a live invocation (confirmed
by reading each script's own `dry_run`-guarded write sites — e.g. `orchestrate-cycle-plan.sh` has
over 20 distinct `dry_run != true`-guarded write sites). This dispatch runs inside a live,
concurrently-dispatched multi-task `/orchestrate` batch (observably: a dozen-plus sibling
dispatches are active in this same session per the teammate roster). Invoking any of these three
scripts directly against the real `specs/state.json` — even nominally in `--dry-run` mode, which
is read-mostly but still exercises lock-adjacent and plan-cache-adjacent read paths not designed
to be probed from inside a concurrently-running sibling dispatch — was judged a needless
concurrency risk against a shared, live-mutating file for a measurement this task does not
strictly require fresh, when real historical timing for the equivalent wrapped stages already
exists. **`verify-deploy.sh`'s full gate battery is additionally out of scope for a different,
independent reason**: this dispatch's own Batch Gate Deferral directive explicitly forbids running
the complete gate set a second time during a multi-task batch (it queues single-file behind
`specs/.gate-lock` and stalls every sibling dispatch) — running it here to get a timing figure
would be exactly the waste that directive exists to prevent.

**What is used instead**: this repository's own `specs/events.jsonl` already records
`lifecycle_stage` events with real `duration_seconds` for every `preflight` and `postflight`
checkpoint across every task this session has processed — a live, continuously-collected,
zero-risk source for exactly the wrapped-stage costs this section needs:

| Stage | n | mean | min | max | total |
|-------|---|------|-----|-----|-------|
| `preflight` (per-task GATE IN, wraps cycle-plan admission + dispatch-build) | 2,694 | 7.11 s | 0.25 s | 124.98 s | 19,148 s |
| `postflight` (per-task GATE OUT, wraps cycle-postflight) | 2,585 | 6.51 s | 0.11 s | 107.42 s | 16,829 s |

These do not break down into the three named scripts individually — that granularity was judged
not worth the concurrency risk of a live, individually-timed re-run during this batch. The
coarse figures above are what Phase 2 and Phase 4 reason against for candidates 3/4; a future,
isolated (non-batch) re-run of this phase's probe in `--cycle-stage` mode against a private
`specs/state.json` copy is recorded as a deferred refinement in Phase 5's writeup, not performed
here.

Per Phase 4's own plan-authored Scope Hypothesis, the dominant per-cycle cost is understood to be
the gate-8 suite battery at roughly 212 s at `--jobs 4` (cited from
`context/standards/shell-script-testing.md`, carried here unverified for the same reason — this
dispatch does not run that battery independently, per the Batch Gate Deferral directive above).

## 6. Residual Timeout Gap (verifying `move_task_number_check_off_edits_and_speed_up_agent_system`
Part 2 — no timeout is set by this phase)

Direct enumeration of every hook registration in the deployed `.claude/settings.json` (28 `hooks[]`
entries across 7 event types) shows **4 registrations still carry no `timeout` field** (confirmed
programmatically — these 4 are the ONLY entries among all 28 lacking one):

| Event | Matcher | Command | Bash-relevant? |
|-------|---------|---------|-----------------|
| `UserPromptSubmit` | `*` | `please-grant.sh` | No (not a Bash-matched hook) |
| `UserPromptSubmit` | `*` | `solve-local-grant.sh` | No (not a Bash-matched hook) |
| `PreToolUse` | `Write` | inline state.json permission-decision command | No (Write-matched, not Bash) |
| `PreToolUse` | `Bash\|mcp__lean-lsp__.*` | `guard-local-solve.sh` | **Yes** — matches `Bash` |

**D1's premise ("ZERO TIMEOUTS, MEASURED... every hook registration... carries no `timeout`
field") is STALE and is corrected here, not carried forward**: 24 of 28 registrations DO carry a
`timeout` field today (confirmed by direct JSON enumeration), each paired with a shell-level
`timeout N bash ...` wrapper and a `rc=124` fail-open branch — this is
`move_task_number_check_off_edits_and_speed_up_agent_system` Part 2, landed. The residual gap is
exactly the 4 registrations above, attributed to that task as its own to close, per this plan's
explicit Non-Goal. Of the 4, only `guard-local-solve.sh` is relevant to the per-Bash chain this
plan measures (it still inherits the 600 s harness default on every Bash/MCP-lean-lsp call); the
other 3 are outside the per-Bash-chain scope this task measures (two `UserPromptSubmit` hooks,
one `Write`-only permission hook).

## 7. Harness Invariant

Every later phase that re-runs this probe MUST do so at the **same iteration count** (20) used
here, and MUST record `/proc/loadavg`'s 1-minute figure beside every result (the probe does this
automatically via its `loadavg_1m` JSONL field). A before/after pair whose `loadavg_1m` values
differ by more than roughly 20% of either value is reported as **measured under differing load**,
not as a clean saving — this phase's own rerun-tolerance check (Section 1) demonstrates the
measured variance (±19–21% cross-run on this host) is large enough that a naive before/after
delta smaller than that band is not distinguishable from noise.

## 8. Phase 3: Landed Narrowings, Before/After, and Per-Guard Verdict Checks

Two `admit-phase-3` entries from `ranked-latency-list.md` were landed, each as its own committed
sub-step with an extended two-direction fixture (see each suite's own new cases for the exact
test names):

### `guard-destructive-git.sh`: the git-token precondition

Landed in `agent-system/extensions/core/hooks/guard-destructive-git.sh`: a single `grep -qE`
check on `$COMMAND_SCAN`, placed immediately after `COMMAND_SCAN` is computed and after
`sp_snapshot_pre` (which stays unconditional), short-circuiting with `exit 0` when no literal
`git[[:space:]]+` token is present.

Source-store re-measurement (same probe, same 20 iterations, `agent-system/extensions/core/hooks`
at commit `a71773508`):

| Payload | Before (Phase 1) | After (Phase 3) | Saving |
|---------|-------------------|-------------------|--------|
| no-git (`ls -la`) | 236.5 ms (loadavg 4.76-5.52) | 35.3 ms (loadavg 3.91) | ~201 ms, ~85% |
| git (`git status`) | 198.9 ms (loadavg 4.60) | 183.6 ms (loadavg 3.68) | ~15 ms (within this host's own measured ±25% noise band — a git-shaped command still runs the full chain, as expected; this is noise, not a claimed saving) |

The saving materializes exactly where predicted (the dominant, no-git-token case) and does not
regress the git-token case.

**Per-guard verdict check**: `test-guard-destructive-git.sh`'s full 120-case run (117 pre-existing
+ 3 new) passes, `0 failed`. Every one of the 117 pre-existing cases — every previously-tripping
fixture (`git reset --hard`, `git clean -fd`, the over-staging shapes, bare/foreign stash
operations, the concurrency-gated history-rewrite predicate, every grant-consumption case) — still
exits with its unchanged verdict. The 3 new cases added this phase directly confirm: (a) the
excluded shape (`ls -la`) still exits 0 in both a dirty and a clean repo; (b) a representative
previously-tripping fixture (`git reset --hard`) still exits 2; and a structural check that the
precondition (source line 233) is positioned before the unconditional `git status --porcelain`
call (source line 466), proving this is a genuine short-circuit and not merely a same-verdict
reordering.

### `record-stash-provenance.sh` / `stash-provenance-lib.sh`: fork elimination

Landed in `agent-system/extensions/core/scripts/lib/stash-provenance-lib.sh`'s
`sp_record_new_owned`: the per-stash-entry `printf | grep -qxF` subprocess fork was replaced with
an in-process bash associative-array membership test, built once from the pre-snapshot and
already-owned sets. The per-entry DECISION logic (skip if pre-existing; skip if already owned;
else append, in `git stash list` order) is unchanged — only the membership test's implementation
changed, eliminating the O(N) subprocess-fork cost.

Source-store re-measurement (same probe, 20 iterations, no-git payload — this hook's cost is
payload-independent since it only reads `git stash list`, not `$COMMAND`):

| | Before (Phase 1) | After (Phase 3) | Saving |
|---|---|---|---|
| At this repo's live stash count (21 at Phase 1; still comparable at Phase 3) | 71.8-90.8 ms | 35.1-35.5 ms | ~40-55 ms, ~50-60% |
| At a 25-entry synthetic corpus (`test-record-stash-provenance.sh`'s new Case 7, same process, isolated timing, excludes shell-startup/jq overhead) | 96 ms (old forking-grep shape, measured inline for a fair same-run comparison) | 15 ms (new array shape) | ~81 ms, ~84% |

**Per-guard verdict check**: `test-record-stash-provenance.sh`'s full 11-case run (9 pre-existing
+ 2 new) passes, `0 failed`. The 2 new cases directly confirm equivalence: the new (array-based)
implementation's owned-set is byte-identical to an INDEPENDENT `comm`-based oracle (not the old
forking-grep implementation, so this is cross-validated against a third algorithm, not merely
re-run) at 25 stash entries with a genuine mixed new/pre-existing corpus; a second case confirms
the OLD forking-grep shape agrees with the same oracle too, establishing this is a fair
before/after comparison rather than a changed correctness baseline.

### Phase 3 suite-set verdict

`bash agent-system/extensions/core/scripts/tests/run-all.sh --only <the 19 suites named in D4>`:
**19 passed, 0 failed, 0 skipped, 19 total** — matches D4's recorded starting-commit baseline
exactly. (An earlier run inside this phase reported 2 unrelated-looking `test-deploy-orphans.sh`/
`test-deploy-propagation.sh` failures; these were in fact caused by this dispatch's OWN new test
labels briefly violating `rules/no-task-references-in-deliverables.md` — "task 923" phrasing
landed in `guard-destructive-git.sh` and both touched test files — which a deployed-tree
task-reference lint gate inside those two deploy-fixture suites correctly caught. Fixed by
rewording every label to a durable, non-task-numbered description before the suite set re-ran
green. Recorded here as a genuine process finding, not swept past silently.)

### No coverage narrowing (DONE WHEN clause 4, per touched guard)

- `guard-destructive-git.sh`: every one of its 117 pre-existing fixtures still trips/passes
  identically (full suite re-run, 0 regressions). The structural check additionally proves the
  new short-circuit sits strictly before the only call its narrowing bypasses.
- `record-stash-provenance.sh`/`stash-provenance-lib.sh`: the new array-based implementation's
  output is proven byte-identical to an independent oracle across a mixed corpus, and its own
  existing 9-case suite (covering the real-stash-push acceptance path, the no-op-push path, the
  missing-pre-file fail-closed path, and `sp_is_owned`'s fail-closed session-id checks) passes
  unchanged.

## 9. Phase 4: Verification

`bash agent-system/extensions/core/scripts/tests/run-all.sh --only <the 23 suites named in D4>`,
run fresh in the foreground with a bounded 580s timeout (re-derived after an earlier background
invocation stranded this dispatch's wait — see this phase's own handoff note): **23 passed, 0
failed (0 expected, 0 NEW), 0 skipped, 23 total**, matching D4's starting-commit baseline exactly.
No files were touched on the cycle side this phase (Phase 2 admitted nothing on candidates 2-5),
so this run is a pure confirmation that nothing on the orchestrate-cycle side regressed.

## 10. Phase 5: Deployed-Tree After-Measurement

Re-measured against `.claude/hooks` (post-redeploy, confirmed byte-identical to the source store
for both touched files via `diff -q`), same probe, same 20 iterations:

| Hook | Payload | Source-store after (Phase 3) | Deployed after (Phase 5) | Agreement |
|------|---------|-------------------------------|----------------------------|-----------|
| `guard-destructive-git.sh` | no-git | 35.3 ms (loadavg 3.91) | 34.3 ms (loadavg 6.50) | within noise band despite higher load -- consistent |
| `guard-destructive-git.sh` | git | 183.6 ms (loadavg 3.68) | 198.9 ms (loadavg 6.50) | within this host's ±25% noise band |
| `record-stash-provenance.sh` | no-git | 35.5 ms (loadavg 3.91) | 33.5 ms (loadavg 6.50) | within noise band |

The deployed-tree measurement confirms the source-store result: the dominant saving holds for the
no-git payload in both environments, and the git-payload / git-stash-count-dependent costs are
unaffected by the redeploy itself (as expected -- redeploying changes which bytes run, not the
runtime behavior of unchanged code paths).

## 11. Redeploy Verification

`bash .claude/scripts/deploy-headless.sh` landed the whole-tree regeneration
(`__WHOLE_TREE__`, 12 extensions resynced). `verify-deploy.sh`'s fast-gate pass inside that same
invocation reported 3 of 43 checks RED: doc-lint (the `translation` extension), routing-wiring
lint (`translation` extension's `port-research-agent`/`port-implementation-agent` referenced but
absent), and postflight-boundary lint (`skill-typst-research/SKILL.md` missing a required
section). **None of these three is attributable to this task** -- confirmed by running each gate
standalone and reading its own named subject: all three name a file or extension this task never
touched (`translation`, `typst`). These are pre-existing drift from other concurrently-dispatched
sibling tasks sharing this same working tree during this task's own dispatch window (the git
status at this task's start already recorded 4 unrelated uncommitted source-store edits from a
different task, and several other sibling task directories carry their own in-flight
`records/close-battery-red.jsonl` evidence of the same phenomenon). This task's own two touched
gates -- gate 2 (hook registrations) and gate 5 (manifest-driven category parity + content-hash
equality), the two Phase 3/4 explicitly deferred to this phase by name -- both report **PASS**,
confirming no drift between the deployed tree and the source store for anything this task edited.

Per this dispatch's own Batch Gate Deferral directive, the complete gate set is not independently
re-run to green here; this task's own in-dispatch obligation is the scoped touched-path check:

`bash .claude/scripts/verify-touched.sh --task-dir specs/923_hook_and_dispatch_latency_programme <this task's 10 touched paths>`

Result: 13 directly-resolved suites, **13/13 passing**; the OWED fallback set (5 paths with no
suite/gate mapping — the task-record files under `specs/923_.../records/`) ran the free-cost-class
battery, **103/103 passing**, with the 5 OWED paths recorded (not forgiven) in this task's own
`records/full-sweep-owed.jsonl`. The complete gate set remains deferred to the once-per-invocation
batch close.
