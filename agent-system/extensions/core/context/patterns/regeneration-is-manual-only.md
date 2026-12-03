# Regeneration: Interactive by Default, Headless When Driven Deliberately

## Overview

The `<leader>al` picker's `[Reload All]` (non-destructive force-resync) and `[Regenerate]`
(destructive wipe + rebuild) entries are the primary interactive mechanism that deploys the
extension source store (`agent-system/extensions/**`) into a consuming repo's gitignored
`.claude/` tree. Every deployed file under `.claude/` has a source under
`agent-system/extensions/**`; nothing under `.claude/` is hand-authored. Both entries -- and the
headless path below -- are backed by the same single manifest-driven engine
(`neotex.plugins.ai.shared.extensions`'s `manager.resync_all`/`manager.wipe`); there is no second,
independent sync mechanism to keep in sync with this one.

**CORRECTION.** An earlier revision of this document asserted that regeneration had *no*
headless, scripted, or CI equivalent, and instructed future work not to retread the question.
**That assertion was wrong, and it was load-bearing** -- it propagated into research findings,
implementation plans, and user-facing handoffs, each of which concluded that deployment could
only ever be a manual, user-owned step. A headless path exists, is straightforward, and is now
implemented as `scripts/deploy-headless.sh`.

## The Headless Path (verified)

`scripts/deploy-headless.sh` calls the manifest-driven engine's `manager` functions directly with
an explicit `confirm = false` option, rather than stubbing `vim.fn.confirm()` in front of an
interactive-only entry point (the technique this section originally documented, back when the
only bulk-sync engine was the picker-only, confirm-dialog-gated `load_all_globally`). That engine
has since been retired: the picker's `[Reload All]`/`[Regenerate]` entries and this script are
both direct `manager` callers now, with no confirm-stubbing indirection involved on either path.

```bash
# Default: bootstrap-safe, non-destructive force-resync of every active extension
bash .claude/scripts/deploy-headless.sh [TARGET_REPO]

# Full destructive wipe + rebuild (snapshot -> rm -rf .claude -> regenerate -> restore)
bash .claude/scripts/deploy-headless.sh --wipe [TARGET_REPO]
```

**Two-root convention.** `deploy-headless.sh` is *invoked* from a consuming repo root as
`.claude/scripts/deploy-headless.sh` -- the deployed copy, as shown above -- and is *referred to*
elsewhere in this document and throughout the source store by its extension-relative identifier,
`scripts/deploy-headless.sh`. A bare `scripts/deploy-headless.sh` is never a runnable path from a
repo root: it fails with **exit 127**, writing its diagnostic (`No such file or directory`) to
**stderr only** and nothing to stdout, so a caller that captures stdout alone, or checks exit
status loosely, sees what looks like a silent no-op rather than a failure. The one legitimate
exception is invoking from this repo's own root before any `.claude/` tree exists (the CI
bootstrap case): there, the source-store-relative form
`bash agent-system/extensions/core/scripts/deploy-headless.sh` is correct, as used by
`.github/workflows/check-extension-docs.yml`.

This was verified against a from-scratch scratch git repository: a fresh (no prior `.claude/`)
default-mode deploy correctly reconstructs the full tree, including subdirectory-declared
`provides.scripts`/`provides.hooks` entries -- the exact class of entry the retired engine
silently dropped on both a fresh deploy and a resync alike (see
`scripts/tests/test-deploy-propagation.sh`, whose Assertions A and B guard against a regression
of this exact defect). `--wipe` was verified to survive `settings.local.json` and every
`.syncprotect`-listed path **semantically** across the deletion -- value-for-value identical
under `jq -S`, with key/array reordering observed at the byte level in every sampled pair. See
`### Round-Trip Fidelity of settings.local.json (measured)` below for the full measurement.

Use `scripts/deploy-headless.sh` rather than open-coding an equivalent `manager` call -- it
resolves the repo root, refuses to run outside a git repository, holds the `specs/.deploy-lock`
mutex, and reports the artifact/extension count it deployed.

## When to Prefer Which

- **The interactive picker's `[Reload All]`/`[Regenerate]` entries** remain the right default for
  a human at a terminal. `[Regenerate]` (the destructive path) is gated behind a `vim.fn.confirm`
  yes/no dialog -- a genuine safeguard, since it deletes and rebuilds `.claude/` from scratch.
  `[Reload All]` (non-destructive) is gated behind its own submenu choice
  ("Reload All"/"Unload All"/"Step Through"/"Cancel") rather than a yes/no dialog, matching its
  lower-risk, non-destructive intent while still requiring an explicit selection.
- **`scripts/deploy-headless.sh`** is for scripted, CI, and agent-driven contexts where no human
  is present to answer a dialog. Its `--wipe` flag deliberately bypasses the interactive
  confirmation `[Regenerate]` would otherwise show, so it must be invoked explicitly and never as
  a silent side effect of an unrelated operation.

## Automated Exception: The Inter-Cycle Self-Modification Checkpoint

The sentence directly above -- `scripts/deploy-headless.sh` "must be invoked explicitly and never
as a silent side effect of an unrelated operation" -- is left byte-for-byte intact by this
subsection. It is not edited, weakened, or reworded here, matching this document's own
established correction-as-addition pattern (see the `**CORRECTION.**` block above): a constraint
that is no longer fully true is narrowed by a labeled, additive exception, never quietly rewritten
in place.

**The exact and only sanctioned automated call site**: `skill-orchestrate`'s Move 1 (`orchestrate-cycle-plan.sh`'s
inter-cycle redeploy checkpoint). No other automated caller is sanctioned by this subsection.

**Why this is not a side effect of an unrelated operation**: the fix that triggers the checkpoint
is precisely the fix the checkpoint exists to make live. A dispatched task's commit at Move 2
(the per-task scoped commit) touching an orchestrator-critical path is the operation the redeploy is *for*, not an
operation the redeploy is merely alongside. The operation is not unrelated -- it is the operation
being corrected.

**Why this is not silent**: the checkpoint logs on fire (naming the matched critical paths it
detected), on success (naming the deployed artifact count and the `verify-deploy` pass), and on
failure (naming the failing gate and its exit code). An operator reading the run's output can
always distinguish "the checkpoint did not fire" from "it fired and passed" from "it fired and
failed."

**Why this is bounded**: the checkpoint is evidence-gated on actual `modified_files` overlapping a
declared critical path -- never an unconditional "always between cycles" trigger. It fires at most
once per critical path per invocation, via the idempotence guard. Any failure of either gate defers
the remainder of the invocation rather than proceeding past an unverified deploy.

**What this carve-out explicitly does NOT license**: no other automated caller may invoke
`scripts/deploy-headless.sh` without its own equivalent exception recorded in this same section. A
future reader must not read this subsection as general precedent for scripted deploys elsewhere in
the system -- it licenses exactly the one call site named above, nothing broader.

**Structural precondition (a SECOND requirement, alongside the sanctioning above, not a
replacement for it)**: a sanctioned call site must ALSO wrap its own remaining logic -- everything
from the deploy call through the file's true EOF -- inside one top-level function, defined in full
before it runs and invoked as the file's last physical statement. The deploy call regenerates the
DEPLOYED copy of the very script invoking it; bash reads a script incrementally by byte offset, so
a flat, unwrapped sequence of top-level statements after the call would resume reading a rewritten
file at a stale offset (observed live as a spurious mid-file "unbound variable" crash, losing an
entire batch cycle with an empty plan and zero dispatch rows). See `deploy-headless.sh`'s own
`SELF-OVERWRITE HAZARD` header comment for the origin of this pattern -- it already applies the
wrap to itself, for the identical reason (it overwrites its own deployed copy while running).
`orchestrate-cycle-plan.sh` (this checkpoint's host script) now applies the same wrap; enforcement
is structural, via `scripts/tests/test-lint-deploy-caller-wrap.sh`, which re-derives every genuine
`deploy-headless.sh` invocation site in the source store and fails loudly, by file and line, if one
is found unwrapped -- so a THIRD sanctioned site added here in the future is caught immediately if
it omits the wrap, rather than silently reopening this hazard class.

The full trigger, failure contract, sequencing, and idempotence-guard contract is recorded once,
authoritatively, in `context/patterns/batch-orchestration-guardrails.md`'s
`### The Inter-Cycle Redeploy Checkpoint` subsection. It is cross-referenced here, not restated.

## Automated Exception: The Postflight Completion-Deploy Gate

Additive to the deliberate-invocation sentence above, in the same shape as the Inter-Cycle
Self-Modification Checkpoint exception immediately above -- neither of those two constraints is
edited, weakened, or reworded here. This is the second and, as of this writing, LAST exception
this section records.

**The exact and only sanctioned automated call sites**: `scripts/command-gate-out.sh`'s
`rc == 6` branch (the single-task implement-dispatch completion path -- a point with no concurrency,
since it runs once per task after that task's own dispatch has already returned), and
`scripts/orchestrate-cycle-plan.sh`'s Inter-Cycle Redeploy Checkpoint (the multi-task
`/orchestrate` completion path -- already serial, since it runs inside this already-serialized
checkpoint window, the one point in the whole cycle with no dispatch in flight). No other
automated caller is sanctioned by this subsection. This is also, byte-for-byte, the pair
`scripts/tests/test-lint-deploy-caller-wrap.sh` mechanically re-derives on every run as the
corpus's only two genuine `deploy-headless.sh` callers -- see the CORRECTION note below this
subsection for why an earlier version of this sentence named a different, now-nonexistent file.

**Structural precondition, for BOTH bash-script call sites**: each of
`scripts/command-gate-out.sh` and `scripts/orchestrate-cycle-plan.sh` must wrap its own remaining
logic (everything from its own deploy call through true EOF) inside one top-level function,
invoked as the file's last physical statement -- the same requirement, for the same reason,
recorded in the Inter-Cycle Self-Modification Checkpoint exception above; see that subsection and
`deploy-headless.sh`'s own `SELF-OVERWRITE HAZARD` header for the mechanism. Both files now apply
this wrap (`command-gate-out.sh` in `command_gate_out_main`; `orchestrate-cycle-plan.sh` in
`orchestrate_cycle_plan_main`). Enforcement for both is the same
`scripts/tests/test-lint-deploy-caller-wrap.sh` named above.

**Update -- the D6 residual named below is now closed, WITHOUT adding a third trigger site.**
`skill-orchestrate`'s Move 1 (the Inter-Cycle Redeploy Checkpoint, covered exclusively
by the Inter-Cycle Self-Modification Checkpoint exception above) had its own `deploy_pending_any`
override -- which already existed and already forced the ledger decision to `run` -- hoisted out
of the narrow `matched_count -gt 0` branch its trigger predicate was previously confined to, and
that branch condition widened to `matched_count -gt 0 OR deploy_pending_any`. A task refused by
the postflight completion-deploy gate under `/orchestrate` now converges automatically on the
FOLLOWING cycle's checkpoint run, whether or not its touched `agent-system/extensions/**` path
happens to also be one of `orchestrator-critical-paths.json`'s curated entries -- still through
this SAME already-sanctioned checkpoint call site, never through a new one. See
`context/patterns/batch-orchestration-guardrails.md`'s `### The Postflight Completion-Deploy
Gate` subsection for the full closure record and its concurrency-posture argument (why the
redeploy still fires from the checkpoint boundary and not from per-task postflight itself).

**The "exactly and only" sanctioned-site count immediately above is deliberately UNCHANGED by
this closure** -- still exactly two (`command-gate-out.sh`'s `rc == 6` branch and
`orchestrate-cycle-plan.sh`'s Inter-Cycle Redeploy Checkpoint). Widening Move 1's redeploy-checkpoint predicate
did not create a third automated `deploy-headless.sh` trigger site: that checkpoint was already
counted as sanctioned automated-deploy machinery under the Inter-Cycle Self-Modification
Checkpoint exception above, before this widening, and remains so after it -- only the REACH of
its existing trigger predicate changed, not the fact that it is one sanctioned site. A future
reader must not mistake this unchanged count for an oversight; it is the intended, argued outcome
of closing D6 without adding a new trigger.

**CORRECTION.** An earlier version of the sanctioned-sites sentence above (and of the two
paragraphs following it) named a now-defunct markdown command file's own "Step 4" batch-refusal
trigger as the multi-task path's sanctioned site. That file no longer exists anywhere in the
source store (confirmed by `find agent-system -ipath '*commands*' -iname 'implement.md'`
returning no output); the multi-task path's real, current sanctioned site is, and was by the
time of this correction already, `scripts/orchestrate-cycle-plan.sh`'s Inter-Cycle Redeploy
Checkpoint --
the very checkpoint the "Update" paragraph above already names as carrying the
`deploy_pending` override. The MECHANICAL source of truth for this pair is, and remains,
`scripts/tests/test-lint-deploy-caller-wrap.sh`'s own genuine-caller census, re-derived fresh on
every run rather than hardcoded in prose; this document's sanctioned-sites sentence has been
corrected to match it, not the other way around. Separately, and still within the same
"reach of an existing trigger, never a new site" discipline this subsection already documents
for the D6 closure above: the Inter-Cycle Redeploy Checkpoint's own post-deploy reconcile pass
(`run_post_deploy_reconcile_pass()` in `scripts/lib/redeploy-checkpoint-lib.sh`) has since been
widened from an invocation-scoped candidate set to that set unioned with a system-wide
`specs/state.json` sweep for any other non-terminal, deploy-pending task -- closing the gap
where a task refused by the completion-deploy gate in an EARLIER cycle stayed invisible to this
self-heal mechanism in every LATER cycle that did not happen to name it again. No new
`deploy-headless.sh` call site was added to make this possible: the widening lives entirely
inside the existing checkpoint's own promotion library, lock-gated for any newly-swept,
out-of-batch candidate and still routed through the SAME unconditional, check-only
completion-deploy gate for every promotion attempt, batch or swept alike.

**Why this is not a side effect of an unrelated operation**: exactly as the exception above
argues for its own single call site, the fix that triggers each of these two redeploys is
precisely the fix each redeploy exists to make live -- a task whose OWN commit touched
`agent-system/extensions/**` is the operation these two sites correct, not an operation they run
alongside.

**Why this is not silent**: each call site logs on fire (naming the refusing task number and,
for the single-task path, the specific matched `agent-system/extensions/**` path(s)), on success
(naming the deployed extension count and the verify-deploy outcome), and on failure (naming the
failing branch -- (a) deploy did not land, (b) a new finding, or (c) pre-existing findings only --
and the relevant exit code). An operator reading either call site's output can always distinguish
"the gate did not fire" from "it fired and the redeploy succeeded" from "it fired and the redeploy
failed."

**Why this is bounded**: both sites are evidence-gated on the SAME check-only backstop inside
`scripts/update-task-status.sh` observing an actual `modified_files`-to-`agent-system/extensions/**`
overlap AND provable staleness -- never an unconditional "always redeploy" trigger. Each site
fires at most once per its own invocation (a gate-out call for the single-task path; one
Inter-Cycle Redeploy Checkpoint run for the multi-task batch path) and re-attempts the refused
transition(s) at most once after a
successful redeploy; a second refusal after that redeploy is a real signal, surfaced loudly, never
retried again within the same invocation.

**What this carve-out explicitly does NOT license**: identical in force to the exception above --
no other automated caller may invoke `scripts/deploy-headless.sh` without its own equivalent
exception recorded in this same section. This subsection licenses exactly the two call sites named
above, nothing broader, and is **not precedent**: a future automated caller, including any future
widening of `skill-orchestrate`'s own trigger, still needs its own exception recorded here.

The full trigger predicate, the check-only contract, the conclusiveness convention, exit 6's
ordering-constraint semantics, and the shared (a)/(b)/(c) baseline contract are recorded once,
authoritatively, in `context/patterns/batch-orchestration-guardrails.md`'s `### The Postflight
Completion-Deploy Gate` subsection. It is cross-referenced here, not restated.

### `deploy-headless.sh`'s Inline Verification and Exit Code 3

Narrow, don't silently rewrite: the correction below is additive to this subsection's own
contract above, the same way this subsection was additive to the deliberate-invocation sentence
it narrows. Prior to this correction, `deploy-headless.sh` ended every non-dry-run invocation by
*echoing* `verify-deploy.sh`'s invocation command rather than running it -- reachable only by a
human typing the command by hand. `deploy-headless.sh` now runs
`verify-deploy.sh --skip-slow "$TARGET"` inline, in `main()`'s shared trailing block, on every
non-dry-run deploy (both the default resync branch and `--wipe`), with its output streamed
directly to the caller.

**The exit-code contract.** A non-dry-run `deploy-headless.sh` now exits `3` -- distinct from `1`
(usage error) and `2` (the headless nvim invocation failed, or `--wipe`'s pre-wipe snapshot was
refused) -- when the deploy itself landed but the inline verification run reported one or more
failures. Exit 3 means the tree WAS modified, unlike 1 and 2. `--dry-run` never reaches
verification at all: it returns 0 at its own earlier branch, before the trailing block that calls
`verify-deploy.sh` runs. A fourth exit code, `4`, was added later -- see "`--skip-verify`: an
opt-in suppression for callers with their own baseline" below.

**The fast/full gate split.** The inline call passes `--skip-slow`, a `verify-deploy.sh` flag
that skips gate 8 (the shell test suite runner, `tests/run-all.sh`) only -- every other gate still
runs. Gate 8 alone was measured at 117.9s of the script's ~2.8min total run, so `--skip-slow`
drops the inline cost to roughly 50-70s. The full gate set, including gate 8, remains available on
demand by running `verify-deploy.sh` with no flag -- `deploy-headless.sh`'s exit-3 failure message
names that exact command.

**`--skip-verify`: an opt-in suppression for callers with their own baseline.** The two genuine
`deploy-headless.sh` callers (`scripts/command-gate-out.sh`, `scripts/orchestrate-cycle-plan.sh`'s
Inter-Cycle Redeploy Checkpoint) each already take their own independent pre/post
`verify-deploy.sh --skip-slow` findings snapshot pair around their `deploy-headless.sh` call (see
`context/patterns/batch-orchestration-guardrails.md`'s "### The Inter-Cycle Redeploy Checkpoint"
subsection) and derive their real clean/red signal from THAT comparison, never from
`deploy-headless.sh`'s own exit code. On that path, the inline `--skip-slow` verify pass this
subsection documents above is wholly redundant: both sides check the identical gate set. Passing
`--skip-verify` suppresses the inline pass entirely; it is opt-in (only those two call sites pass
it) so every other caller's behavior, including exit 3, is untouched. A suppressed verify is NOT
a passed verify: the suppressed path exits `4` with `RESULT=landed_verify_skipped` (added to the
vocabulary below), never `0`. `--skip-verify --dry-run` still returns 0 at the same earlier
branch as any other `--dry-run` invocation -- the suppression guard is never reached. Measured
saving: removing this one inline pass cut `deploy-headless.sh`'s own wall time from ~2m17s to
~8s on the measuring host (ambient-load-dependent; see this change's own implementation summary
for the full before/after pair and host facts) -- materially larger than the ~50-70s estimate
this subsection's "fast/full gate split" paragraph above gives for the pass in isolation, under
quieter load. This was recorded as a deliberate, scoped follow-up by an earlier wall-clock-fix
task rather than attempted inline with it (see
`context/patterns/batch-orchestration-guardrails.md`'s "Superseded by a LATER task's wall-clock
fix" paragraph) -- this is that follow-up, landed once the two-caller contract audit it deferred
was actually done (`scripts/tests/test-lint-deploy-caller-wrap.sh` reconfirms, mechanically, that
exactly these two files genuinely invoke `deploy-headless.sh`).

**The Move 1 redeploy-checkpoint collision -- DONE.** `skill-orchestrate/SKILL.md`'s deploy-failure branch
was written as "Non-zero exit (1 or 2) -> defer unconditionally ... with NO baseline consultation
whatsoever". Exit 3 sat outside that parenthetical enumeration but inside the leading "Non-zero
exit" phrase, so the step's behavior on exit 3 was ambiguous, and the most likely reading routed
it through the unconditional-defer branch -- bypassing the pre/post `--findings` baseline
comparison the checkpoint's other branches exist to consult. The consequence: a pre-existing
failure that baseline comparison is designed to tolerate would instead defer every remaining task,
every cycle. A distinct exit code was chosen specifically so a follow-up task can route exit 3
through the existing baseline-comparison branches with a small, targeted edit rather than a
redesign -- **that follow-up has now landed**: `scripts/orchestrate-cycle-plan.sh`'s inter-cycle
redeploy checkpoint (the live implementation `skill-orchestrate/SKILL.md`'s Move 1
delegates to -- the prose has since collapsed into a single delegated call, so the live edit
target was `scripts/orchestrate-cycle-plan.sh`, not `skills/skill-orchestrate/SKILL.md` itself)
now captures `deploy-headless.sh`'s exit code explicitly, excludes ONLY exit 1/2 from the
baseline comparison, and falls through to it for exit 0 and exit 3 alike -- matching
`context/patterns/batch-orchestration-guardrails.md`'s "### The Inter-Cycle Redeploy Checkpoint"
subsection, which is the authoritative statement of the contract this paragraph only summarizes.

**The live consequence, disclosed rather than discovered in production.** As of this correction,
doc-lint (gate 3, a *fast* gate -- `--skip-slow` does not hide it) reports pre-existing issues in
this repo's own source store, and gate 8 (deferred inline, but not by a full `verify-deploy.sh`
run) has pre-existing failing suites. Both predate this correction and are unrelated to it. The
practical effect: every `deploy-headless.sh` invocation exits 3 until those pre-existing failures
are fixed. That is the intended behavior -- surfacing a previously-invisible condition is the
whole point of wiring verification in -- not a regression introduced here. The sanctioned interim
response, until the pre-existing failures are fixed, is to inspect the named failure and fix it;
reverting the inline call is not the sanctioned response merely because it now reports truthfully.

**Additive and opt-in: a post-deploy consumer-freshness report.** After the verify-deploy call
above (on BOTH the exit-0 and exit-3 branches — both mean the tree WAS modified),
`deploy-headless.sh` additionally calls `scripts/check-consumer-freshness.sh --stale-only`, but
ONLY when `--consumer-report` is passed explicitly — default OFF. When run, it is fully guarded
(only when the deployed checker exists; its own exit code can never propagate into
`deploy-headless.sh`'s own exit code). This is purely additive output — see the "Tier 3"
subsection under `## Detecting When You're Stale` below for the full design — and does NOT
change the 0/1/2/3 exit-code contract documented above in any way. Confirmed at RUNTIME (not
merely by static reading) that this guard holds, via a traced scratch-target deploy against this
repo's own real, populated consumer registry. The walk was moved off the blocking `/orchestrate`
inter-cycle redeploy checkpoint path because it is report-only and no caller reads its output —
absent `--consumer-report` the checkpoint pays none of the walk's wall-clock cost.

**The `RESULT=`/`CONSUMERS_STALE=` marker vocabulary — the caller-facing contract for three
outcomes that are NOT the same thing.** `deploy-headless.sh` emits exactly one
`[deploy-headless] RESULT=<token>` line before its final exit, so a caller can read the outcome
without parsing prose or re-deriving it from the exit code alone:
- `RESULT=not_landed` — exit 1 or 2: the deploy did not land at all.
- `RESULT=landed_verify_clean` — exit 0: the deploy landed and `verify-deploy.sh` is clean.
- `RESULT=landed_verify_red` — exit 3: the deploy landed but `verify-deploy.sh` reported one or
  more findings. `deploy-headless.sh` itself does not distinguish a pre-existing finding from a
  newly-introduced one at this layer — that distinction is exactly what
  `context/patterns/batch-orchestration-guardrails.md`'s "### The Inter-Cycle Redeploy Checkpoint"
  baseline comparison (and `command-gate-out.sh`'s identical rc==6 handler) exist to make, one
  layer up.
- `RESULT=landed_verify_skipped` — exit 4: the deploy landed but inline verification was
  SUPPRESSED by `--skip-verify` (see above). NOT a passed verify -- never read this as
  equivalent to `landed_verify_clean`. Reachable only when `--skip-verify` is passed.

Separately, `[deploy-headless] CONSUMERS_STALE=<n>` reports the count of stale/cannot-verify rows
from the consumer-freshness check above — the third confound (deploy did not land / deploy
landed with a red gate / OTHER, already-known consumer repos are behind). This marker is
opt-in: it is emitted ONLY when `--consumer-report` is passed (and, as before, only when the
deployed checker exists) — absent that flag, the line is never printed at all. When emitted, it
is report-only, by construction can never influence `RESULT=` or the exit code (see the
confirmed-at-runtime guard immediately above), and exists purely so a caller that opts in does
not have to count non-empty report lines by hand.

**`line_count` is now derived at deploy time, never hand-edited.** Before the nvim deploy
invocation, `deploy-headless.sh` runs the deployed `generate-context-line-counts.sh --write`
against `$TARGET`, guarded on `$TARGET/agent-system/extensions` existing (an ordinary consumer
repo, with no source-store checkout, silently no-ops here) and on the deployed regenerator itself
existing (a bootstrap-first-ever deploy silently no-ops too, matching
`check-consumer-freshness.sh`'s own guard convention). Every repair is reported, never silent —
the `validate-artifact.sh --fix` / D-A auto-repair-reporting precedent — on both the repaired and
the clean path, and a durable `index_line_count_auto_repair` row is appended to
`specs/events.jsonl` via `events-append.sh`. The declared `line_count` field itself is NOT
removed: `validate-context-budgets.sh`, `validate-index.sh`, `validate-context-index.sh`, and
`install-extension.sh` all read it for token-budget math, so it remains a real, consumed field —
only its maintenance burden moves from a human's editor to this pre-deploy repair step.
`check-extension-docs.sh`'s Rule R (the drift tripwire) is unchanged in behavior; its mismatch and
missing-key failure messages now additionally name the remedy command for a reader running the
lint standalone, outside a deploy.

## What This Means for Automation

- **Source-store edits still do not deploy themselves.** Edits under
  `agent-system/extensions/**` are the durable, version-controlled truth; the deployed `.claude/`
  tree reflects them only after a regeneration -- interactive or headless -- actually runs.
- **A stale deployed tree remains an expected state**, and doc-lint's core deploy-drift lane
  (`check-extension-docs.sh`) surfaces it. What has changed is the remedy: drift is now
  resolvable by a script, not only by a human at a keyboard.
- **Verifying deployed behavior still takes two gates**: the regeneration, then real usage for
  anything hook-driven. Inspecting source-store code alone never establishes either. Use
  `scripts/verify-deploy.sh` for the first gate; the second requires actual command invocations.

## Detecting When You're Stale

The staleness described throughout this document was never a loader defect. `loader.lua`'s
`copy_category` force-overwrites every declared file on every load; `installed_files` is
write-only bookkeeping that no code path ever consults as a copy gate; `manager.resync_all` calls
`manager.load(force = true)` with zero diffing. Regeneration is deliberately pull-only by design
-- a consuming repo's `.claude/` tree freezes at its last manual reload with no ambient signal
when the source store moves on. What follows is the detection half that closes that silence,
without touching the copy engine at all.

**The write side.** `state.lua`'s `mark_loaded` (the single writer of every
`.claude-extensions.json` entry, called from `init.lua`'s `manager.load`) stamps a
`source_git_head` field alongside the pre-existing `source_dir` field on every load. The value is
the path-scoped source-store revision -- `git -C <source_dir> rev-parse --show-toplevel`, then
`git log -1 --format=%H -- <source_dir>` against that toplevel -- never the source-store repo's
whole `HEAD`. Path-scoping is deliberate: it prevents unrelated churn elsewhere in the source
store from firing a false warning for an extension whose own files haven't moved.

**The read side.** `scripts/check-deploy-freshness.sh` is a small, standalone, always-`exit 0`
script invoked non-blockingly from `command-gate-in.sh`'s `gate_in` (CHECKPOINT 1, the one path
every ordinary command already crosses), guarded on the deployed checker's own existence so a
tree too stale to carry it yet is a silent no-op. For each extension entry carrying both fields,
it recomputes the same path-scoped revision and, on mismatch, prints one WARN line to stderr
naming the stale extension and the regeneration remedy (`deploy-headless.sh`, or the picker's
`[Reload All]`/`[Regenerate]`), plus a pointer to `verify-deploy.sh --findings` for per-file
detail. It never blocks, aborts, retries, or auto-redeploys anything.

**Why silence, not a "cannot verify" notice, is correct.** The checker prints nothing at all --
not even a summary line -- in every case where staleness cannot be established: a missing
`source_git_head` (every deploy from before this fix), a `source_dir` that no longer exists or
sits outside any git repository, or a recomputed revision that comes back empty. "Unknown" must
never read as either "confirmed fresh" or an alarm; a notice for the unverifiable case would
train users to distinguish two silences by memory, which is worse than one silence.

**Limitations, by design.** The signal is commit-granular, not per-file: a deploy taken from a
dirty source-store working tree stays technically "fresh" by this check even after that dirty
edit is later committed and its `HEAD` moves on, until the next reload restamps it. It is also
single-machine: `source_dir` is an absolute, machine-local path, so a relocated checkout or a
foreign machine's source store falls into the same "cannot verify, stay silent" branch as a
missing field. Neither limitation is a defect to fix here -- `verify-deploy.sh`'s eleven
content-diffing gates remain the deep-dive companion for per-file drift; this check is the
preflight-cheap companion that tells a user regeneration is worth running at all.

**A now-three-tier staleness model.** `check-deploy-freshness.sh` is TIER 1: silent, advisory,
CHECKPOINT-1-only (its one sanctioned advisory caller, `command-gate-in.sh`), ALWAYS exits 0,
and is never a gate -- everything described in this section above. TIER 2 is the postflight
completion-deploy gate inside `scripts/update-task-status.sh` (the "## Automated Exception: The
Postflight Completion-Deploy Gate" subsection above): BLOCKING, evidence-gated on a task's own
`modified_files` actually overlapping `agent-system/extensions/**`, and reachable only at
postflight/`implement` time. TIER 3, described in full immediately below, is the source-repo-
initiated fleet report: opt-in, reports the WHOLE known consumer fleet, and is the only tier that
looks outside this repo at all. All three tiers share ONE comparison algorithm, factored into
`scripts/lib/deploy-freshness-lib.sh` -- tier 1 sources its `deploy_freshness_stale_names`
function, tiers 2 and 3 both source its `deploy_freshness_status` function -- so "is the deploy
stale" is computed exactly once, not reimplemented per tier. Tier 1's always-exit-0 contract must
never be mistaken for a gate; tier 2 is the gate; tier 3 is opt-in and reports only.

### Two-Stage Freshness: Commit-Hash Plus Content Digest

Tier 2's comparison (`deploy_freshness_status`, funnelled through
`scripts/lib/deploy-freshness-lib.sh`'s internal `_deploy_freshness_status_one` helper) runs in
two stages, not one.

**Stage 1** is the commit-hash comparison described above: the recomputed path-scoped revision
against the recorded `source_git_head`. Equal is FRESH, unconditionally, and stage 2 never
touches that branch.

**Why a second stage exists.** This repo's own mandated discipline of verifying a phase's work
before committing it guarantees a specific ordering: a dispatch that runs `deploy-headless.sh`
against its own dirty working tree, confirms the deployed result is green, and only then commits
that phase, necessarily lands a phase-closing commit whose content was already deployed before
the commit existed. The stage-1 revision stamp is therefore exactly one commit behind the
instant such a commit lands, even on a deployed tree that is byte-for-byte current -- a true
positive by stage 1's own rule, and a false refusal in substance.

**Stage 2** absorbs that ordering hazard without widening what counts as stale. Each extension
entry may also carry a `source_content_digest` field: a `v1:`-tagged, reproducible digest of the
extension's git-tracked working-tree content (`deploy_content_digest`, in the same library --
path, index mode, worktree executable bit, and working-tree blob hash for every git-tracked file
under `source_dir`, folded through one `sha256sum` over a stably sorted line order). Stage 2 is
consulted ONLY when stage 1 already disagrees, and is strictly admissive: if the recorded digest
is present, carries a recognized algorithm tag, and matches a live recomputation of the same
`source_dir`'s current content, the verdict is admitted to FRESH; every other outcome on this
stage -- an absent field, an unrecognized tag, an empty live recomputation, or a value that
differs -- falls straight through to stage 1's STALE unchanged. Stage 2 can therefore only ever
convert a STALE verdict to FRESH, never the reverse: a genuinely stale extension is refused
exactly as it was before this stage existed, and an entry stamped before this stage existed (no
digest field at all) degrades to exactly that same stage-1-only behavior.

**Why the digest's scope is the git-tracked set, not a directory walk.** The digest covers
exactly the file set the commit-hash comparison it refines already covers -- never wider. An
extension's `source_dir` can hold a large gitignored build tree (a Python virtual environment, a
`__pycache__` tree) that a `find`-style walk over the whole directory would both cost far more to
traverse and cause to move on every unrelated process's incidental writes to that tree; the
git-tracked set is blind to all of that churn by construction, identically to the commit-hash
stage it refines.

**The worktree executable bit is folded in deliberately**, not merely the committed index mode:
an unstaged `chmod` on an otherwise-unedited tracked file moves the digest immediately, before
any commit lands, so a mode-only change is never a blind spot stage 2 could paper over.

**Remaining limitations, additive to the ones named above for stage 1.** An untracked file is
invisible to the digest exactly as it already is to the commit-hash comparison -- neither stage
widens visibility beyond git's own tracked set. An edit landing mid-deploy races the stamp in
the same way the commit-hash stamp already does; this stage inherits that race rather than
widening or closing it.

### Redeploy-Remedy Emission Sites

Derived mechanically, not copied from any prior count. The base sweep,
`grep -rn "deploy-headless.sh\|Reload All\|Regenerate" --include="*.sh" agent-system/extensions/`,
returned 258 occurrences; a second, case-insensitive sweep for
`regenerate|redeploy|reload all` with the base-sweep hits subtracted found two additional
occurrences that direct a reader to redeploy without using any of the three base-sweep literals.
Re-running the base grep after this subsection was written returns the same 258-line set this
table accounts for; the two secondary-sweep hits are called out explicitly below since the base
command alone does not surface them.

**Discriminator.** IN SCOPE — a "redeploy-remedy emission site" — is a string a script emits **at
runtime** (stderr, stdout, or text composed into an agent-facing dispatch prompt) that directs its
reader to RUN a regeneration, naming `deploy-headless.sh` (or the picker's `[Reload All]` /
`Regenerate`) — or, per the tie-break below, a vaguer "redeploy"/"regenerate" directive aimed at
the same `.claude/` deploy tree — as the reader's next action.

**OUT rules**:
- **O1 — Comment block.** Inside a leading `#` header block or an inline `#` comment; read only by
  someone already inside the file, never emitted at runtime.
- **O2 — Self-reference.** `deploy-headless.sh`'s own usage/help banner naming itself.
- **O3 — Test fixture/assertion.** A path or substring inside `scripts/tests/**`.
- **O4 — Different tool.** The remedy names a tool other than the deploy (e.g.
  `generate-context-line-counts.sh`).
- **O5 — Pure post-hoc diagnostic.** Reports a result (success, an already-automated retry, a
  deferred self-resolving next cycle) with no next action named for a human reader.
- **Not a candidate** (not itself an OUT rule, but recorded distinctly): a code line that invokes
  `deploy-headless.sh` directly (`bash .../deploy-headless.sh --skip-verify`) or constructs an
  internal JSON/ledger record — neither is a *string emitted to a reader* at all, so the IN test's
  own premise ("a string the script emits") does not apply.
- **Different subject.** A "regenerate"/"redeploy" occurrence about a wholly different artifact —
  `TODO.md`, the roadmap, or a Zotero export — never about the `.claude/` deploy tree. Not one of
  O1-O5 because it is not a deploy remedy to begin with, so no deploy-remedy rule applies to it.

**Tie-break**: a string that tells the reader the deploy did not land or is stale AND names
running one (even a bare "redeploy core", not necessarily the literal `deploy-headless.sh`
command) as the next action is IN, even if it also reports a result. A result-only report with no
named action is O5. Applied here to resolve every borderline case below; where genuinely
ambiguous after both rules, resolve toward IN.

**Per-occurrence table.** OUT-O1/O3 occurrences are grouped per file (every line number listed) as
disposition is mechanically identical across a file's whole comment block or test tree; every IN
site and every occurrence requiring a judgment call (O2, O4, O5, "different subject", "not a
candidate") gets its own row.

| File | Line(s) | Rule | Verdict | Batch |
|---|---|---|---|---|
| `orchestrate-record-decision.sh` | 38 | O1 | OUT | - |
| `orchestrator-postflight.sh` | 40, 439 | O1 | OUT | - |
| `orchestrate-batch-admit.sh` | 515, 516 | O1 | OUT | - |
| `orchestrate-batch-admit.sh` | 520 | tie-break | **IN** | A |
| `migrate-state-legacy-fields.sh` | 161 | tie-break | **IN** | A |
| `system-defect-record.sh` | 52 | O1 | OUT | - |
| `verify-deploy.sh` | 18, 36, 55, 57, 171, 493 | O1 | OUT | - |
| `verify-deploy.sh` | 190 | base rule | **IN** | B |
| `verify-deploy.sh` | 310 | base rule (arg 2 of `fail`) | **IN** | B |
| `verify-deploy.sh` | 647, 681 | base rule (today folded into arg 1 of `fail`) | **IN** | B |
| `orchestrate-conclusion-aggregate.sh` | 40 | O1 | OUT | - |
| `reconcile-task-status.sh` | 202 | O1 + different subject (TODO.md) | OUT | - |
| `command-gate-out.sh` | 44, 46, 57, 213, 241 | O1 | OUT | - |
| `command-gate-out.sh` | 219, 972 (shared row: the `orchestrate-cycle-plan.sh:972` invocation is listed again below for that file) | not a candidate (direct invocation) | OUT | - |
| `command-gate-out.sh` | 226 | O5 (reports "did not land", no action named) | OUT | - |
| `command-gate-out.sh` | 237 | O5 (reports new findings, "refusing to re-attempt", no action named) | OUT | - |
| `command-gate-out.sh` | 275 | O5 (success report) | OUT | - |
| `command-gate-out.sh` | 189 | O5 (reports the script's own automated retry, not a reader instruction) | OUT | - |
| `command-gate-out.sh` | — (no IN site found) | — | **drops from Batch C entirely** — all three-plus candidate lines are O5; recorded per Phase 8's own contingency, not treated as a miss | - |
| `deploy-root-guard.sh` | 26-27 | tie-break (one two-line message) | **IN** | C |
| `orchestrate-predispatch-review.sh` | 182 | base rule | **IN** | A |
| `orchestrate-build-dispatch.sh` | 393 | base rule (composed into dispatch prompt text) | **IN** | C |
| `check-deploy-freshness.sh` | 95, 126 | base rule | **IN** (both) | B |
| `measure-eager-context.sh` | 17, 19 | O1 | OUT | - |
| `lib/deploy-baseline-lib.sh` | 12, 23 | O1 | OUT | - |
| `deploy-headless.sh` | 2, 7, 79, 91-95, 106, 112, 354, 420, 433 | O1 | OUT | - |
| `deploy-headless.sh` | 2 | O2 (also self-reference) | OUT | - |
| `deploy-headless.sh` | 211 | O2 (usage banner names itself) | OUT | - |
| `deploy-headless.sh` | 480 | base rule | **IN** | C |
| `update-task-status.sh` | 952 | tie-break | **IN** | C |
| `orchestrate-cycle-plan.sh` | 14, 21, 28, 131, 787, 792, 819, 852, 967, 987, 1000, 1016, 1149, 1154, 1165, 1176, 1223 | O1 | OUT | - |
| `orchestrate-cycle-plan.sh` | 972 | not a candidate (direct invocation) | OUT | - |
| `orchestrate-cycle-plan.sh` | 977 | tie-break | **IN** | C |
| `orchestrate-cycle-plan.sh` | 980 | not a candidate (jq record construction) | OUT | - |
| `orchestrate-cycle-plan.sh` | 1036 | O5 (success report) | OUT | - |
| `orchestrate-cycle-plan.sh` | 1147 | tie-break (secondary sweep; names "Fix the deploy/verify failure, redeploy manually, then re-run") | **IN** | C |
| `orchestrate-cycle-plan.sh` | 1181 | O5 (DEPTH NOTE diagnostic) | OUT | - |
| `orchestrate-cycle-plan.sh` | 934, 937, 940, 983, 1039, 1050, 1075, 1080, 1092, 1117, 1139, 1185, 1188, 1205 | O5 / not a candidate (REDEPLOY CHECKPOINT tracking lines, ledger-write diagnostics, self-attribution notices — none names a reader action; found via the secondary sweep, listed here rather than silently dropped) | OUT | - |
| `orchestrate-cycle-plan.sh` | 337 | different subject (own-lib sourcing error, not a staleness remedy) | OUT | - |
| `git-snapshot.sh` | 130 | base rule | **IN** | A |
| `issue-record.sh` | 49 | O1 | OUT | - |
| `validate-state.sh` | 382 | tie-break | **IN** | A |
| `dispatch-metrics.sh` | 43 | O1 | OUT | - |
| `check-consumer-freshness.sh` | 30, 33, 194 | O1 | OUT | - |
| `check-consumer-freshness.sh` | 185 | base rule | **IN** | A |
| `deprecated/vault-operation.sh` | 13, 278 | different subject (Task Order regen) + dead code | OUT | - |
| `check-extension-docs.sh` | 322, 337, 452, 459, 658, 713 | base rule (`advisory` calls) | **IN** (all 6) | B |
| `check-extension-docs.sh` | 426, 427 | O1 | OUT | - |
| `check-extension-docs.sh` | 801, 808 | O4 (names `generate-context-line-counts.sh`) | OUT | - |
| `check-extension-docs.sh` | 1566 | different subject (invocation-syntax lint, not a staleness remedy) | OUT | - |
| `check-extension-docs.sh` | 1669, 1671 | base rule (closing summary block of the Deploy-Drift Advisory section; missed by the plan's original hypothesis, caught here) | **IN** (one message) | B |
| `lib/redeploy-checkpoint-lib.sh` | 13, 17, 21, 32, 36, 64 | O1 | OUT | - |
| `deprecated/archive-task.sh` | 12, 156, 163 | different subject (TODO.md regen) + dead code | OUT | - |
| `task-lock.sh` | 236, 237 | O1 | OUT | - |
| `task-lock.sh` | 244 | base rule | **IN** | C |
| `skill-base.sh` | 460 | base rule | **IN** | C |
| `skill-base.sh` | 1294 | O1 + different subject (TODO.md regen) | OUT | - |
| `check-record-versioning.sh` | 124-127 | tie-break (secondary sweep; "Redeploy core, or point REPO_ROOT at a tree whose deployed library is current") | **IN** | B |
| `state-write.sh`, `roadmap-integration.sh`, `orchestrate-unwind-dispatch.sh`, `reconcile-task-status.sh:204`, `update-task-status.sh:1019`, `validate-state.sh:862` | (secondary sweep) | different subject (all TODO.md/roadmap regen, not deploy) | OUT | - |
| `orchestrate-cycle-postflight.sh` | 1267 | O5 (explicitly defers the remedy to `orchestrate-cycle-plan.sh`'s own warning; states no manual action needed in the common case) | OUT | - |
| `scripts/tests/**` (15 files: `lib/redeploy-checkpoint-lib.sh` comment at :13 aside, the test files themselves) | 143 occurrences total across `test-deploy-verify-wiring.sh` (62), `test-orchestrate-cycle-plan.sh` (36), `test-deploy-propagation.sh` (10), `test-lint-deploy-caller-wrap.sh` (13), `test-deploy-orphans.sh` (6), `test-gate-out-self-attribution.sh` (6), `test-deploy-freshness.sh` (2, the named STALE assertions), `test-validate-state.sh` (2), and one each in `test-backfill-file-scope.sh`, `test-deploy-verify-overlap.sh`, `test-double-loading-check.sh`, `test-orchestrate-build-dispatch.sh` (the named `deploy-headless.sh`-substring assertion), `test-postflight-deploy-gate.sh`, `test-skill-base-lifecycle.sh` | O3 | OUT (all) | - |
| `agent-system/extensions/literature/scripts/zotero-generate-export.sh:79`, `zotero-search.sh:241` | — | different subject (Zotero export staleness, a different subsystem; also outside this task's `agent-system/extensions/core/**` file scope) | OUT | - |

**Batch assignment, with reasoning**:
- **Batch A — inert leaf** (6 sites, 6 files): `orchestrate-batch-admit.sh`,
  `migrate-state-legacy-fields.sh`, `orchestrate-predispatch-review.sh`, `git-snapshot.sh`,
  `validate-state.sh`, `check-consumer-freshness.sh`. None sits on this orchestration's own
  commit, lock, dispatch-composition, or gate-evaluation path for the running cycle.
- **Batch B — verification path** (14 sites, 4 files): `verify-deploy.sh` (4),
  `check-deploy-freshness.sh` (2), `check-extension-docs.sh` (7, one more than the plan's original
  6-site hypothesis — the closing summary block at `:1669-1671` was missed by the plan's grep and
  is caught here), `check-record-versioning.sh` (1, new — found only by the secondary sweep,
  since its remedy text never uses the literal `deploy-headless.sh` string). All four are
  consulted by or compose the verification/lint gate set `verify-deploy.sh` exercises.
- **Batch C — orchestrator-critical, last, committed per file** (8 sites, 7 files):
  `orchestrate-build-dispatch.sh`, `orchestrate-cycle-plan.sh` (2 sites — `:977` and the
  secondary-sweep catch at `:1147`), `deploy-headless.sh`, `task-lock.sh`, `skill-base.sh`,
  `update-task-status.sh` (new — missing from every prior hypothesis; this script performs every
  postflight status transition, making it exactly as orchestrator-critical as `task-lock.sh`),
  and `deploy-root-guard.sh` (new — reclassified out of Batch B into Batch C: it is sourced at
  script-startup by effectively every core script in the tree, including multiple Batch-C
  members themselves, so a broken edit here is higher-blast-radius than any single Batch-B
  member).
- **`command-gate-out.sh` drops from Batch C entirely.** Every candidate line in it is O5 (a
  result report with no action named for a human reader) — recorded here as the resolution to
  this task's dispatch brief flagging these three lines as "deliberately undecided," per Phase
  8's own stated contingency for this exact outcome.

**Corrected against the two leads given at dispatch time**: the research report's count (13
sites / 9 scripts) and the dispatching orchestrator's ~15-file list both undercounted relative to
this mechanical enumeration (28 IN sites across 17 files/batches); the orchestrator's list's two
`lib/` entries (`lib/redeploy-checkpoint-lib.sh`, `lib/deploy-baseline-lib.sh`) are confirmed OUT
by O1 as that list itself anticipated. The plan's own plan-authoring-time grep (~22 occurrences
across 14 scripts) undercounted by missing `check-extension-docs.sh:1669-1671`,
`check-record-versioning.sh`, `orchestrate-cycle-plan.sh:1147`, `update-task-status.sh:952`, and
`deploy-root-guard.sh` — all five recovered here, three of them (`check-record-versioning.sh`,
`orchestrate-cycle-plan.sh:1147`, and the TODO.md/roadmap "different subject" cluster) only by
widening the sweep beyond the three base-sweep literals.

**Deferred follow-up (not built in this task)**: a lint asserting every IN site in this table
routes through `redeploy_remedy()`/`redeploy_remedy_fragment()` (see
`scripts/lib/redeploy-remedy-lib.sh`), so a future emission site added outside the helper is
caught mechanically rather than relying on a future repeat of this manual enumeration.

### Assertion Coverage Against the Final Site List

Established mechanically (per-site `grep -rn` against `scripts/tests/**` for the site's own
remedy text or filename), not extrapolated from the two previously-known assertions. The
`suite_selection_select` resolver (`scripts/lib/suite-selection-lib.sh`), run over every path this
delivery touched, returned `__FULL_SWEEP__` — at least one touched path (the markdown files, and
`deploy-root-guard.sh`, which has no `test-deploy-root-guard.sh`) has no strict-pairing or
grep-reference suite mapping — so the full `run-all.sh` sweep already run against this delivery
(126 passed, 6 failed, every failure attributed to a pre-existing or environmental cause unrelated
to any file this delivery touched) is the mechanically-resolved covering run, not a hand-picked
subset.

**Both previously-known assertions re-confirmed, by name and current behavior**:
`test-orchestrate-build-dispatch.sh`'s stale-fixture `assert_contains "$content"
"deploy-headless.sh"` (still passes; the fixture's `deploy_freshness_context` text still contains
the substring after conversion). `test-deploy-freshness.sh`'s pair — exactly one `^WARN:` line,
and the `deploy-headless.sh` substring — still passes (26/26), exercising `check-deploy-freshness.sh`
specifically, never `verify-deploy.sh`. `verify-deploy.sh`'s four sites still have no suite
asserting on them by name, confirmed unchanged by this delivery.

**Additional pre-existing coverage found** (asserts on the site's remedy text, not merely on the
script's other behavior): `test-validate-state.sh` (2 hits) and `test-orchestrate-cycle-plan.sh`
(36 hits, covering the `REDEPLOY CHECKPOINT` warning text this delivery's two sites extend).

**Named gap, recorded rather than closed here**: every other IN site in the table above —
`orchestrate-batch-admit.sh`, `migrate-state-legacy-fields.sh`, `orchestrate-predispatch-review.sh`,
`git-snapshot.sh`, `check-consumer-freshness.sh`, `verify-deploy.sh`, `check-deploy-freshness.sh`'s
own WARN text, `check-extension-docs.sh`, `check-record-versioning.sh`, `deploy-root-guard.sh`,
`update-task-status.sh`, `skill-base.sh`, `task-lock.sh`, and `deploy-headless.sh`'s own
consumer-freshness remedy — has NO test assertion naming its specific remedy text, only (where a
suite exists at all) assertions on that script's other behavior. This is the deferred-lint's own
motivating gap, restated concretely per-site rather than left abstract; no new test-writing is
performed here, per this task's own scope (Decision stated in the Non-Goals above).

### Tier 3 (fleet report, source-repo-initiated, opt-in)

Tiers 1 and 2 above both answer "is THIS repo's own deployed tree stale relative to the source
store" -- a repo checking itself. Neither has any visibility into the fleet of OTHER repos that
also consume this source store; each of those consumer repos pulls independently and freezes at
whatever it last reloaded, with no ambient signal back to this repo when it falls behind. Tier 3
closes that visibility gap, from the source-repo side, without inverting the pull-only
architecture this document establishes: it never writes to, deploys into, or otherwise mutates
any consumer repo. Every consumer interaction is a read of that consumer's own
`.claude-extensions.json`.

**The registry.** `context/reference/known-consumer-repos.json` is a small, git-tracked,
hand-maintained JSON file naming this source store's known consumer repos (`consumers[]`, each
`{path, note}`) and a short list of `discover_roots[]` for the reconciliation mode below. It also
deploys into every consumer's own `.claude/context/reference/` directory, because
`manifest.json`'s `provides.context` declares `reference` as a whole directory entry -- that
deployed copy is purely informational and is never authoritative for any consumer's own
behavior; the file's own top-of-file `_comment` field states this. The registry is deliberately
NOT derived by a routine filesystem scan on every invocation -- explicit registration means a
temporarily-unreachable consumer (renamed, on another disk, not yet cloned on this machine)
never silently drops out of the audit, unlike a scan would.

**The report.** `scripts/check-consumer-freshness.sh` reads the registry and, for each
registered consumer, enumerates that repo's OWN recorded extensions and calls
`deploy_freshness_status(repo_path, ext_name)` per extension (the registry stores only a path,
never a duplicated per-extension list). Unlike tier 1's deliberate silence, this is an
explicitly-invoked audit command whose entire value is completeness: it reports EVERY registered
entry, including `MISSING` (path absent), `NOEXTSTATE` (no `.claude-extensions.json` there yet),
and `CANNOTVERIFY` rows tier 1 would silently omit. `--stale-only` prints only non-fresh rows
(used by the deploy-headless.sh hook below); `--discover` runs the bounded reconciliation scan
described next. Exit codes: `0` no registered consumer is stale, `1` at least one is, `2`
registry missing/unparseable or a usage error -- callers that must never be affected are expected
to invoke it guarded (`... || true`), the same convention `command-gate-in.sh` already uses for
tier 1.

**`--discover` reconciliation.** The registry is itself a smaller, bounded version of the same
staleness-of-knowledge problem this document is about: a new consumer that never gets registered
stays invisible to the primary report path forever. `--discover` scans `discover_roots[]` for
on-disk `.claude-extensions.json` files whose `source_dir` traces back to this repo, diffs the
result against the registry, and prints `UNREGISTERED` (found on disk, not registered) or
`REGISTERED-BUT-ABSENT` (registered, not found by this scan -- informational, never
auto-removed) lines, plus the exact JSON object to add for each `UNREGISTERED` hit. It never
edits the registry itself. This is the expensive path the registry exists to avoid paying
routinely -- manual/occasional only, and never called from `deploy-headless.sh`.

**The post-deploy hook.** `deploy-headless.sh`'s trailing verification block (see
`### deploy-headless.sh's Inline Verification and Exit Code 3` above) additionally calls
`check-consumer-freshness.sh --stale-only`, but ONLY when `--consumer-report` is passed
explicitly (default OFF) -- on both the exit-0 and exit-3 branches when it does run, fully
guarded so its own outcome can never affect `deploy-headless.sh`'s exit code. A deploy in this
repo with `--consumer-report` ends by naming which known consumers are now stale relative to
what was just deployed -- entirely additive output, changing nothing about the 0/1/2/3 contract.
Absent that flag (the default), the walk does not run at all, which is deliberate: it is
report-only and no automated caller reads its output, so it was moved off the blocking
`/orchestrate` inter-cycle redeploy checkpoint path to remove its wall-clock cost from that
critical path.

**The tier-1 consecutive-ignore escalation.** A per-repo tier-1 WARN nobody acts on is not
functioning as a warning. `check-deploy-freshness.sh` now tracks a consecutive-invocation streak
counter at `<repo_root>/specs/.freshness-warn-streak.json` (ephemeral runtime file -- see
`context/standards/orchestrator-runtime-files.md`'s class table): incremented on every run that
fires at least one WARN, reset (file deleted) the moment a run fires none. At streak `>= 5`, an
additional escalated banner is printed naming the consecutive count and the remedy, on top of
(never instead of) the existing per-extension WARN lines; below the threshold, output is
byte-identical to before this feature existed. The counter is a consecutive
COMMAND-INVOCATION count, not wall-clock days, since the check only ever fires on an invocation.
A `CANNOTVERIFY` result also resets the counter, inheriting tier 1's existing deliberate
collapse of FRESH and CANNOTVERIFY into the same silence rather than introducing a third
distinction. This escalation remains **exit-0 and non-blocking** -- tier 2 already provides the
blocking backstop for this repo's own commits, and a cross-repo blocking mechanism would have no
enforcement lever anyway (this repo cannot compel a consumer's own commands to run).

### Tier 1, refined: the per-dispatch surface and dispatch-brief injection

**The gap this closes.** Tier 1 above already detects staleness non-blockingly, but only once
per top-level command (`command-gate-in.sh`'s CHECKPOINT 1) and only onto the orchestrating
session's own stderr. A stale extension can therefore be WARNed about at the top of a session
and then, several dispatches later, a spawned agent still reads the stale documented behavior of
that extension's deployed files -- the WARN never reached the context that actually acts on the
stale content. This is a placement/granularity gap in an existing, correctly-designed detector,
not a missing detector: no new comparison algorithm was needed, and none was added.

**The fix: re-fire the SAME comparison at per-dispatch granularity.** `core/scripts/skill-base.sh`
sources `scripts/lib/deploy-freshness-lib.sh` (the same two-candidate resolution order it already
uses for `common.sh` and `task-lookup-lib.sh`) and exposes a thin wrapper,
`skill_deploy_freshness_stale_names`, around that library's existing `deploy_freshness_stale_names`
function. `skill_preflight_update` -- the function every research/plan/implement dispatch calls
once per skill/agent dispatch, confirmed live at `orchestrate-cycle-plan.sh`'s per-task
live-dispatch loop and at every direct (non-orchestrate) skill call site that reaches
`skill_preflight_update` -- calls this wrapper unconditionally and, when the result is
non-empty, emits a loud, named WARN block to stderr: the stale extension names, the statement
that a fresh-looking file elsewhere in the SAME deployed tree does not mean the tree is current
(the partial-staleness trap -- see below), and the `deploy-headless.sh` redeploy remedy, never a
hand-patch instruction. Every failure mode -- library not resolvable at either candidate path, no
`.claude-extensions.json`, missing `jq`/`git`, or a genuinely fresh tree -- degrades to silence
and `skill_preflight_update` always returns 0, exactly mirroring `check-deploy-freshness.sh`'s
own always-exit-0 contract. This call site deliberately never touches
`specs/.freshness-warn-streak.json`: that counter is a consecutive-COMMAND-invocation count owned
exclusively by `check-deploy-freshness.sh`, and a per-dispatch call site incrementing it would
corrupt its documented meaning.

**The orchestrate-mode enhancement layered on top: dispatch-brief injection.** Because a WARN on
the orchestrating session's own stderr still never reaches a SPAWNED agent's own context,
`orchestrate-build-dispatch.sh`'s Stage 3.5 (the same stage that already computes
`memory_context`, `lit_context`, and `hard_contracts_block`) reuses the identical
`skill_deploy_freshness_stale_names` call -- never re-deriving the library call a second time --
and, when the list is non-empty, emits a `<deploy-freshness-context>` block into the generated
dispatch file, following the exact same "build a variable, emit only when non-empty" pattern
those other blocks already use. A dispatch built when nothing is stale is byte-identical to one
built before this feature existed. This is a orchestrate-mode-ONLY enhancement on top of the
per-dispatch base layer above, not a replacement for it: a directly-invoked skill run (outside
`/orchestrate`) still gets the `skill_preflight_update` stderr WARN, but never the injected
dispatch-file block, since only `orchestrate-build-dispatch.sh` builds a dispatch file at all.

**The partial-staleness trap, named explicitly in both surfaces.** The incident motivating this
refinement involved a deployed tree where one file (`git-snapshot.sh`) was byte-identical to
source while a different file in the SAME tree
(`lean-implementation-agent.md`) was months stale -- an operator who spot-checked the first file
correctly concluded "this repo's deploy is fresh" and, from that true premise about ONE file,
wrongly generalized to the whole tree. Both the stderr WARN and the injected dispatch-file block
say this in words: a fresh-looking file elsewhere in the same deployed tree does not imply the
tree is current, because staleness here is computed **per extension**, not per whole-tree.

**Rejected alternatives, and why.**
- **A new whole-tree content-hash or manifest-digest fingerprint.** Rejected as redundant: the
  existing per-extension, path-scoped `source_git_head` comparison (`git log -1 --format=%H --
  <source_dir>`) already operates at extension-directory granularity, so a single changed file
  inside an otherwise-untouched extension already moves the recomputed revision for that
  extension. A dedicated regression fixture (a two-file extension with only one file changed,
  alongside a second, wholly-untouched extension in the same consumer tree) pins this directly:
  the changed-file extension reads `STALE`, the untouched one reads `FRESH`, and
  `deploy_freshness_stale_names` lists exactly the former. Building a second whole-tree
  fingerprint mechanism would duplicate detection work the library already does, for no
  additional coverage.
- **Hard-blocking or refusing a dispatch on a `STALE` result.** Rejected for now: this would
  recreate the same class of cost/unactionability problem the tier-3 fleet walk's removal from
  the blocking path was meant to solve, and would additionally require preserving the
  `STALE`-vs-`CANNOTVERIFY` distinction carefully at a blocking call site (tier 2's postflight
  gate already does this correctly for this repo's own commits; a preflight block would need the
  same care). Recorded as a deliberately-rejected-for-now alternative, not implemented. If a
  future need justifies it, tier 2's own gate is the nearer precedent to extend, not a new
  mechanism at this call site.
- **Restoring the tier-3 fleet-wide walk to a blocking path.** Explicitly out of scope; the
  opt-in `--consumer-report` design (see above) stays exactly as it is. The per-dispatch surface
  in this section answers a different question ("is THIS repo's OWN deploy stale, at the moment a
  dispatch is about to read from it") than tier 3 ("which OTHER repos in the known-consumer
  fleet have fallen behind"), and the two are not substitutes for each other.

**Why this is not just another warning nobody acts on.** The tier-1 consecutive-ignore
escalation above remains the sanctioned model for a louder default if the per-dispatch WARN
itself turns out to be insufficiently actionable over time; no second, competing escalation
mechanism was introduced here. The distinguishing feature of this refinement is placement, not
volume: the signal now lands inside the SAME context the dispatched agent reads to decide what
to do next, at the moment that context is being assembled -- which is the specific gap that
allowed a previously-fixed, previously-closed defect to remain live and misleading in a
consumer's deployed tree indefinitely.

## Merge Semantics That Regeneration Cannot Fix

Two deploy behaviors are structural and survive any number of regenerations:

- **Install-once root files.** `settings.json` and `settings.local.json` are listed in
  `INSTALL_ONCE_ROOT_FILES`; the `root_files` category's descriptor-driven copier
  (`loader.lua`'s `M.copy_category`, keyed by `CATEGORY_DESCRIPTORS.root_files.install_once`)
  skips them entirely once the target exists. Anything added only to `root-files/settings.json`
  can therefore never reach an already-initialized repo. Additions intended for existing repos
  belong in `merge-sources/settings-hooks.json`, which is what the merge step actually reads.
- **Add-only, object-granularity dedup.** The merge compares whole matcher objects via
  `vim.deep_equal` and only declines to add -- it never removes. A duplicate command entry
  already present in a deployed tree survives every future merge and requires manual removal.
  Fresh trees are unaffected: a first-time deploy produces exactly one entry.

The practical consequence for authors: register each new hook as its **own dedicated
single-command matcher object**. That shape is idempotent across re-merges, whereas appending a
command into an existing shared matcher makes that object non-equal to the source and causes its
siblings to be registered twice.

### Round-Trip Fidelity of settings.local.json (measured)

A prior single observation recorded a content-lossy `--wipe` merge: a dropped `hooks.PreToolUse`
block and a dropped `mcpServers` block. Two independent re-check rounds have since measured the
round-trip fidelity of `settings.local.json` across `--wipe` empirically, rather than relying on
the code-reading claim this document previously asserted.

**Measurement**: 24 `--wipe` invocations across 12 wipe-pairs, run against an isolated scratch
copy of the repository (never the live deploy tree) in the most recent round, plus 3 pairs from
an earlier round -- **15 pairs cumulative**. Each pair was compared three ways: semantic equality
(`jq -S`, recursively sorted keys, then hashed), an explicit structural presence check on
`hooks.PreToolUse`, `hooks.Stop`, `mcpServers`, `permissions.allow`, `permissions.deny`, and
`enabledMcpjsonServers` (validated against a positive control -- synthetic deletion of
`hooks.PreToolUse` and `mcpServers` -- before its "0 dropped" result was trusted), and spot-check
raw byte diffs.

**Result**: 0 of 15 cumulative pairs showed any dropped key, array element, or block. Every
observed difference across all pairs was pure key/array **reordering**, attributable to Lua
`pairs()` iteration nondeterminism across process runs -- semantically identical under `jq -S`,
never byte-identical. The most recent round additionally varied the pre-existing
`settings.local.json` state across six variants (baseline, extra permissions, reversed/scrambled
key order, ~2.5x bloated content, a minimal file stripped to only `hooks` and `mcpServers`, and a
pre-seeded duplicate `PreToolUse` matcher block deliberately exercising the matcher-merge/dedup
code path) and found no correlation between pre-existing state and loss.

**Candidate root cause for the original observation**: commit `1692e33e8` moved the settings
snapshot restoration in `manager.regenerate` to run *before* the extension reload loop; the
pre-fix ordering (restore-after-load) would produce exactly the observed failure shape by letting
the reload loop's own settings-fragment merges get clobbered by a later restore. The measured
sampling above ran entirely against the post-fix code, and its 0/15 result is consistent with
that fix being effective.

**Known limitation**: all sampling was strictly serial, against an idle target, in a single
process. The `specs/.deploy-lock` mutex `--wipe` and non-destructive regeneration both acquire is
fail-open/non-blocking by design (the same acquire/warn-and-proceed shape as
`specs/.commit-lock`) -- see `deploy-headless.sh` and
`context/patterns/batch-orchestration-guardrails.md`, which already document that a genuinely
concurrent `--wipe` "could corrupt the `.claude/` tree." A `--wipe` racing another `--wipe`, or a
`--wipe` racing a concurrent hand-edit of `settings.local.json`, on the same target is **outside**
what this measurement covers, and remains an untested, narrower hypothesis distinct from the
plain-repeated-wipe question this measurement answers.

Full methodology, per-pair results, and the positive-control validation are recorded in the
originating research report,
`specs/1015_recheck_settings_local_merge_content_loss/reports/01_recheck-settings-local-merge.md`.

## Root-Resolution Guard for Core Scripts

Any core script under `agent-system/extensions/core/scripts/` that resolves its repo root as
`"$(cd "${SCRIPT_DIR}/../.." && pwd)"` is correct ONLY once deployed (`.claude/scripts/` or
`.opencode/scripts/`, two levels under the repo root). Run from the source store, the same
expression silently resolves to `agent-system/extensions/` and proceeds against a bogus root.
Every such script MUST source the shared guard immediately after that root computation:
`. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1` -- the trailing `|| exit 1` is required
because several core scripts do not use `set -e`, so a bare `source` of a missing/failing
helper would otherwise print an error and continue unguarded. `deploy-root-guard.sh` validates
its own `BASH_SOURCE[0]` location structurally (no filesystem I/O) against exactly two accepted
deploy-tree grandparents, `.claude` and `.opencode` -- never hardcode just one. Do NOT use
`git rev-parse --show-toplevel` as the DEFAULT resolution path: it would silently succeed by
finding the true repo root, masking the invocation-context error this guard exists to surface.

### Opt-In Self-Correcting Resolution

A caller may declare itself eligible to run unmodified from EITHER tree, with no `REPO_ROOT`
override required in either case, by setting `DEPLOY_ROOT_GUARD_SELF_CORRECT=1` on its own line
immediately before sourcing the guard. On that opt-in, and only once the default structural
check above has already failed, the guard additionally computes a candidate root via
`git -C "$__guard_dir" rev-parse --show-toplevel` and accepts it as `REPO_ROOT` ONLY when
`agent-system/extensions` exists directly under it -- the same directory an opted-in caller's
own `EXT_DIR` default already requires. This acceptance test is why a bare
`git rev-parse --show-toplevel` remains the wrong DEFAULT above: an unvalidated toplevel would
mask a genuine invocation error (a nested repository, a submodule, a detached checkout),
whereas a candidate gated on the presence of `agent-system/extensions` cannot. A caller that
does not opt in, or whose candidate root fails that structural test, sees today's refusal
unchanged -- byte-identical message and exit status. On acceptance the guard always completes
with status 0, so a caller's own `|| exit 1` never fires for a successfully self-corrected run.

`check-extension-docs.sh` and `sync-manifest-scripts.sh` opt in: both run from a bare
`bash <path>` invocation in either tree with no environment override. This is a deliberate,
narrow boundary, not an oversight: `audit-deletion-references.sh`,
`check-record-versioning.sh`, `check-task-references.sh`, `generate-context-line-counts.sh`,
`measure-eager-context.sh`, `measure-eager-surface.sh`, and `validate-context-index.sh` share
the same conditional-bypass shape (`[[ -n "${REPO_ROOT:-}" ]] || . deploy-root-guard.sh`) but do
not opt in; each still requires an explicit `REPO_ROOT=$(pwd)` override for a deliberate
source-store invocation. `verify-deploy.sh` carries no such guard at all and sits outside this
contract entirely -- see its own header for why -- because it resolves its `TARGET` from an
explicit argument (or `$(pwd)`) rather than from this section's own-location mechanism, and that
argument's required shape (a repository root holding a deployed `.claude/` tree, not a
source-store directory) is a separate contract documented in full in that same header's
`TARGET_REPO CONTRACT` paragraph.

## Related Documentation

- `scripts/deploy-headless.sh` -- scripted regeneration for non-interactive contexts
- `scripts/verify-deploy.sh` -- checks a deployed tree against its source store
- `scripts/check-deploy-freshness.sh` -- the non-blocking staleness check documented in
  `## Detecting When You're Stale` above
- `lua/neotex/plugins/ai/shared/extensions/state.lua` -- `mark_loaded`'s `source_git_head` write
  side backing the same section
- `scripts/tests/test-deploy-freshness.sh` -- fixture suite pinning both directions and every
  silent-skip branch of the freshness check
- `specs/1015_recheck_settings_local_merge_content_loss/reports/01_recheck-settings-local-merge.md`
  -- the empirical `--wipe` round-trip-fidelity measurement backing the
  `### Round-Trip Fidelity of settings.local.json (measured)` subsection above
- `docs/guides/creating-extensions.md` -- extension authoring guide (manifest schema, file
  templates, deployment categories)
- `scripts/check-extension-docs.sh` -- doc-lint gate; its core deploy-drift lane surfaces
  never-deployed core scripts/hooks
- `context/patterns/batch-orchestration-guardrails.md` -- the authoritative inter-cycle redeploy
  checkpoint contract (trigger, failure contract, sequencing, idempotence guard) that this
  document's `## Automated Exception` subsection reconciles against the deliberate-invocation
  constraint above; also the authoritative home of `### The Postflight Completion-Deploy Gate`,
  which this document's second `## Automated Exception` subsection reconciles the same way
- `scripts/lib/deploy-freshness-lib.sh` -- the shared freshness-comparison algorithm both tiers
  of the two-tier staleness model above source (`deploy_freshness_stale_names` for tier 1,
  `deploy_freshness_status` for tier 2)
- `scripts/tests/test-postflight-deploy-gate.sh` -- fixture suite pinning the postflight
  completion-deploy gate's six conclusiveness branches, the check-only contract, and the
  no-worse-than-baseline verification tier this task's own dogfooded completion demonstrates
- `scripts/check-consumer-freshness.sh` -- the TIER 3 source-repo-initiated fleet freshness
  report and `--discover` reconciliation mode, documented in full in the "Tier 3" subsection
  above
- `context/reference/known-consumer-repos.json` -- the git-tracked known-consumer registry Tier
  3 reads
- `scripts/tests/test-consumer-freshness.sh` -- fixture suite pinning Tier 3's report
  classification, exit codes, `--stale-only`/`--discover` behavior, and the no-write invariant
  against consumer repos
- `scripts/lib/deploy-baseline-lib.sh` -- the shared `deploy_findings_snapshot` /
  `deploy_baseline_new_findings` algorithm both `command-gate-out.sh` and
  `orchestrate-cycle-plan.sh`'s inter-cycle redeploy checkpoint source, so the two cannot
  re-diverge
- `scripts/generate-context-line-counts.sh` -- the `wc -l` regenerator `deploy-headless.sh` now
  runs (guarded, `--write`) before every deploy, backing the `line_count` auto-repair paragraph
  above
