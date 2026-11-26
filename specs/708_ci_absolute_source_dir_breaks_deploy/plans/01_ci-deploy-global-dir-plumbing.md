# Implementation Plan: Task #708

- **Task**: 708 - CI absolute source_dir breaks deploy
- **Status**: [IMPLEMENTING]
- **Effort**: 4.25 hours
- **Dependencies**: None
- **Research Inputs**: specs/708_ci_absolute_source_dir_breaks_deploy/reports/01_ci-deploy-source-dir-resolution.md
- **Artifacts**: plans/01_ci-deploy-global-dir-plumbing.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

The `full-gate-suite` workflow's deploy step fails on every run with `DEPLOY_ERROR bootstrap:
Extension not found: core` because `lua/neotex/plugins/ai/shared/extensions/config.lua`'s
`M.claude(global_dir)` falls back to `vim.fn.expand("~/.config/nvim")` when called with no
argument, and all four `ext_config.claude()` call sites in the two deploy scripts call it with no
argument even though both scripts already hold the checkout path in `MINIMAL_INIT_DIR`. On the
authoring machine `$HOME` makes that fallback coincide with the real checkout, masking the defect;
on any runner or second clone whose `$HOME` differs, the fallback names a directory that does not
exist, the extension-discovery scan finds nothing, and `core` is reported missing. This plan
threads `MINIMAL_INIT_DIR` through to `ext_config.claude(...)` at all four call sites when
`--minimal-init` is active, leaves the no-argument default path byte-for-byte unchanged, adds the
regression coverage whose absence let the gap survive, and documents the `--minimal-init`
DIR-to-`global_dir` contract. Done means: a deploy into a git worktree at an unrelated path under
an overridden `$HOME` lands and verifies clean, and the authoring machine's ordinary local
redeploy still reports a clean verify.

### Research Integration

The research report's contribution was to test rather than accept the dispatch's asserted root
cause, and the plan is built on its reproduction rather than on the description's causal claim:

- `config.lua`'s `M.claude(global_dir)` / `M.opencode(global_dir)` default `global_dir` to
  `vim.fn.expand("~/.config/nvim")`; the `or` guard treats an empty string as truthy, so the
  shell side must omit the argument entirely rather than pass an empty literal.
- Four no-argument call sites: `deploy-headless.sh`'s `--wipe` branch and its default-mode
  bootstrap/resync branch; `verify-deploy.sh`'s `manager.verify_all` and `manager.find_orphans`
  invocations.
- `.claude-extensions.json`'s recorded `source_dir` is write-only telemetry on the deploy path.
  `manifest.lua`'s `M.list_extensions(config)` rescans `config.global_extensions_dir` from disk on
  every call and never reads the declaration file to resolve where to copy from.
- Every genuine `source_dir`-field consumer the report enumerated is independently fail-soft on a
  nonexistent or foreign path (prints `CANNOTVERIFY` / `?`, skips a fallback, or classifies as
  `IN_REPO`); none of them gates CI.
- `test-deploy-propagation.sh`'s own header already names this architectural gap, in prose, as a
  limitation of its own harness — which is why the existing suite never caught it.

### Premise Re-Validation

The dispatch's Premise Re-Validation section extracted two lines. Both were checked against the
prior artifact and against live state, and the description's own stated root cause was re-tested:

- **Edit-target / exception line (hard claim)** — CONFIRMED unchanged. `agent-system/**` is the
  source store; `.claude-extensions.json` is tracked at the repository root (`git show
  HEAD:.claude-extensions.json` resolves), so it is a legitimate direct edit target and not part
  of the disposable deploy artifact. This plan nonetheless does not edit it (see Decisions).
- **`exit code 2` line (exit-status claim)** — CONFIRMED consistent with live code, by a different
  route than the CI log. The real CI run cannot be re-executed from here (no push is permitted —
  `rules/pr-prohibition.md`), so the claim was checked statically instead:
  `deploy-headless.sh`'s `DEPLOY_ERROR` branch calls `_dh_result_and_exit not_landed 2`, which is
  exactly the exit code and the `RESULT=not_landed` line the description quotes.
- **`source_dir` absolute in all eight extensions** — RE-MEASURED at plan time, not carried.
  `git show HEAD:.claude-extensions.json | jq` over the committed copy returns 8 of 8 extensions
  (core, nvim, approvals, sapience, email, nix, lean, literature) with a `source_dir` of
  `/home/benjamin/.config/nvim/agent-system/extensions/<name>`. The description's figure holds.
- **The description's "ROOT CAUSE, VERIFIED" claim is FALSIFIED** and is not the premise this plan
  acts on. The research report reproduced the failure in full with `.claude-extensions.json`
  completely untouched (its `source_dir` fields still absolute) by overriding `$HOME` alone, and
  fixed it with that file still untouched by passing the worktree path explicitly to
  `ext_config.claude(...)`. The absolute field is therefore neither necessary nor sufficient for
  this failure. The replacement mechanism was re-derived statically here (`config.lua`'s fallback,
  and the four no-argument call sites, all read directly at plan time). The live reproduction
  itself is CARRIED from the research report and is deliberately scheduled as Phase 1 rather than
  assumed, so the implementation re-establishes the red baseline before changing anything.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context; no roadmap phases are
included and no roadmap item alignment is claimed.

## Goals & Non-Goals

**Goals**:
- Make a deploy into a checkout at an arbitrary path succeed, by threading the explicitly-supplied
  `--minimal-init DIR` through to the extension manager's `global_dir` at all four
  `ext_config.claude()` call sites across the two deploy scripts.
- Keep the no-argument (no `--minimal-init`) path byte-for-byte unchanged, so the authoring
  machine's ordinary local redeploy is unaffected.
- Demonstrate the fix mechanically — a real deploy into a git worktree at an unrelated path under
  an overridden `$HOME` — rather than by reasoning about it.
- Close the regression gap with a test that fails before the fix and passes after it.
- Write down the `--minimal-init` DIR-to-`global_dir` contract, and the fact that
  `.claude-extensions.json`'s `source_dir` is write-only telemetry the deploy engine never reads
  back, so the next reader does not have to re-derive either fact.

**Non-Goals**:
- Changing `.claude-extensions.json`'s `source_dir` schema (dispatch shape (a)) or adding
  resolver-side relative-form acceptance for it (shape (b)). Neither is in the causal chain for
  this failure; both are recorded as a separate deferred record. See Decisions.
- Fixing the uncommitted `.claude-extensions.json` reflow churn (a near-total line reflow with
  almost no semantic change). Explicitly out of scope per the dispatch; a separate record on
  generation-order stability.
- Observing a green `full-gate-suite` run on the real remote. Agents may not push
  (`rules/pr-prohibition.md`), so that half of the dispatch's VERIFY BY is operator-discharged
  after this work lands; the scratch-worktree reproduction is the in-plan proxy for it.
- Touching `config.lua` itself. Its `global_dir` parameter already exists and already works; the
  defect is that nothing passes a value into it.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Passing `"${MINIMAL_INIT_DIR}"` unconditionally silently changes default-mode behavior, because `config.lua`'s `global_dir or vim.fn.expand(...)` treats an empty string as truthy, not nil | H | M | Build a shell variable that is either empty or a complete quoted Lua string literal and splice it into the inline command, so the no-flag path emits a literal `ext_config.claude()` with no argument. Phase 2 and Phase 3 each verify both branches. |
| Fixing only `deploy-headless.sh` leaves the workflow's second step failing identically, since `verify-deploy.sh` has its own two no-argument call sites — and `deploy-headless.sh` itself invokes `verify-deploy.sh --minimal-init` at the end of a deploy | H | H | Phase 3 covers `verify-deploy.sh`; Phase 2's verification deliberately asserts only that the bootstrap error is gone, and the end-to-end `landed_verify_clean` assertion is Phase 3's. |
| The `--wipe` call site is easy to miss: it sits in a separate `output=$(...)` branch from the default-mode bootstrap call | M | M | Both branches are named explicitly in Phase 2's tasks and in its Scope Hypothesis, with a grep-based confirmation step that no bare `ext_config.claude()` remains in either script. |
| Quoting damage inside the one-line inline Lua command (it already nests single and double quotes and `${}` interpolation) produces a Lua syntax error at deploy time rather than at edit time | H | M | The splice point is a standalone shell variable assembled before the `nvim` invocation, never inline string surgery; Phase 1's red baseline and Phase 2's green re-run exercise the real command. |
| Verifying the fix only in the scratch worktree, and never on the authoring machine's own layout, could ship a regression for the ordinary local case | M | L | Every fix phase verifies both: the foreign-path worktree under an overridden `$HOME`, and a local default-mode run with no `--minimal-init`. Phase 6 closes on the real local redeploy. |
| Editing an indexed `context/**` file moves that file's `line_count` row in `index-entries.json`, which `check-extension-docs.sh` Rule R checks | L | H | Phase 5 declares `index-entries.json` in its own `Files to modify`; the check is not commit-blocking in this repository and `deploy-headless.sh` auto-repairs the row as a side effect of regeneration, so reconciliation lands in Phase 6. |
| A concurrent sibling dispatch (task 707, scope `agent-system/extensions/core/commands/please.md`) is active on this same working tree | L | M | Declared scopes are disjoint — no phase here touches `commands/**`. Re-read each file immediately before editing, stage only this task's own hunks by explicit file list, and never run `git-snapshot.sh` in its reverting default mode. |

## Decisions

- **Neither dispatch shape (a) nor shape (b) is adopted as this record's work, and the
  dispatch's choose-one instruction is answered rather than ignored.** That instruction was
  conditional on a root cause the research report falsified by reproduction: the CI failure
  reproduces in full, and is fixed, with `.claude-extensions.json` untouched in both directions.
  Changing that field's schema would therefore leave the deploy step red. The record's own stated
  goal — "make extension `source_dir` resolution independent of the absolute path the repository
  happens to be checked out at, so a fresh checkout at an arbitrary path deploys cleanly" — is
  fully achieved by the `global_dir` plumbing fix, which is what this plan builds.
- **Shape (b) is the recorded choice for the separate, deferred portability record**, should it be
  pursued: resolver-side acceptance of a relative `source_dir`, with the existing absolute form
  still honored as a legacy input when it resolves. Grounds: it is additive at the resolver and
  touches no consumer, whereas shape (a) changes the declaration's own schema and every consumer
  that reads the field. The research report's mechanical enumeration found roughly nine genuine
  field consumers, every one of them already fail-soft on an unresolvable path, and none of them
  gating CI — so the deferral costs only degraded staleness reporting (`CANNOTVERIFY` / `?`) and a
  source-store resolution procedure whose named path does not exist on a non-authoring machine,
  never a red gate.
- **The fix target is the two shell scripts, not `config.lua`.** `config.lua`'s `global_dir`
  parameter already exists and already behaves correctly; the defect is purely that no caller
  supplies a value. Changing the Lua default instead (for instance deriving it from `getcwd()`)
  would alter behavior for every interactive picker caller that legitimately relies on today's
  `~/.config/nvim` default, which is a strictly larger blast radius than threading an
  already-parsed argument.
- **`verify-deploy.sh` is in scope even though the dispatch's VERIFY BY names only
  `deploy-headless.sh`.** `deploy-headless.sh` invokes `verify-deploy.sh --minimal-init` as its own
  final step, so its `RESULT=landed_verify_clean` outcome is unreachable while
  `verify-deploy.sh`'s two call sites remain unfixed.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4, 5 | 3 |
| 5 | 6 | 4, 5 |

Phases within the same wave can execute in parallel.

### Phase 1: Re-establish the red baseline in a foreign-path worktree [COMPLETED]

**Goal**: Independently reproduce `DEPLOY_ERROR bootstrap: Extension not found: core` against an
unmodified tree, and leave behind a reusable scratch harness every later phase verifies against.

**Tasks**:
- [x] Create a detached git worktree of the current HEAD at a path unrelated to the authoring
      checkout, under the session scratchpad directory rather than `/tmp`. *(completed)*
- [x] Create an empty fake-home directory that contains no `agent-system/extensions`. *(completed)*
- [x] Run the deploy against that worktree with `$HOME` overridden to the fake home, using the
      bounded-wait idiom (`timeout 540 ...`, Bash tool timeout `600000`):
      `env HOME=<fake-home> timeout 540 bash agent-system/extensions/core/scripts/deploy-headless.sh --minimal-init <worktree> <worktree>`.
      *(completed: exit code 2)*
- [x] Record the observed output verbatim and confirm it contains `DEPLOY_ERROR bootstrap:
      Extension not found: core` and `RESULT=not_landed`. *(completed: both lines present
      verbatim)*
- [x] Confirm, immediately after the run, that the worktree's `.claude-extensions.json`
      `source_dir` fields are unchanged and still absolute — the control that keeps this
      reproduction a test of the `global_dir` mechanism rather than of the declaration file.
      *(completed: md5sum identical before/after)*
- [x] Note the exact commands used, so Phases 2, 3 and 6 re-run the identical invocation rather
      than a paraphrase of it. *(completed: recorded in progress/phase-1-progress.json)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: This phase modifies no tracked file (its `Files to modify` block carries
the zero-path sentinel), so no suite covers it and none is claimed; the covering check is the
reproduction transcript itself, which must name `DEPLOY_ERROR bootstrap: Extension not found:
core` and `RESULT=not_landed`.

**Files to modify**:
- none planned (investigation and scratch-harness setup only; the worktree and fake home live
  outside the repository and are discarded)

**Verification**:
- The deploy run exits non-zero and prints `DEPLOY_ERROR bootstrap: Extension not found: core`
  followed by `RESULT=not_landed`.
- The worktree's `.claude-extensions.json` is byte-identical before and after the run.
- The same invocation is recorded for reuse by later phases.

---

### Phase 2: Thread MINIMAL_INIT_DIR into deploy-headless.sh's two call sites [COMPLETED]

**Goal**: `deploy-headless.sh` passes the explicitly-supplied `--minimal-init DIR` through to
`ext_config.claude(...)` in both of its nvim invocations, with the no-flag path unchanged.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/deploy-headless.sh` immediately before
      editing (a sibling dispatch is live on this working tree). *(completed)*
- [x] Alongside the existing `NVIM_ARGS` construction that already consumes `MINIMAL_INIT_DIR`,
      build a shell variable holding the Lua argument: empty when `MINIMAL_INIT_DIR` is empty, and
      a complete quoted Lua string literal naming that directory otherwise. The variable must
      never be an empty-string Lua literal — `config.lua`'s `global_dir or vim.fn.expand(...)`
      treats `''` as truthy, which would silently redirect discovery to `/agent-system/extensions`.
      *(completed: `GLOBAL_DIR_ARG`)*
- [x] Splice that variable into the `ext_config.claude(<here>)` call in the `--wipe` branch's
      inline Lua command. *(completed)*
- [x] Splice the same variable into the `ext_config.claude(<here>)` call in the default-mode
      bootstrap/resync branch's inline Lua command. *(completed)*
- [x] Amend the script's own `--minimal-init DIR` header paragraph so it states that DIR is
      threaded through to the extension manager's `global_dir` as well as to the nvim runtime
      path — today it describes only the runtime-path half, which is the assumption that made this
      defect invisible. *(completed)*
- [x] Confirm by grep that no bare `ext_config.claude()` remains in this file. *(completed:
      only the two `${GLOBAL_DIR_ARG}` call sites remain; comment text aside)*
- [x] Carry no task-number reference and no record-versioning language into the edited file
      (`rules/no-task-references-in-deliverables.md`,
      `rules/no-record-versioning-in-deliverables.md`). *(completed)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: full

**Tier Justification**: The cross-cutting surface is the deploy engine's own headless invocation
path — the single entry point every deployed `.claude/` tree in every consumer repository is
regenerated through — where a quoting or conditional-splice error lands as a total deploy failure
for all eight extensions rather than as a localized test failure, which no single-module build or
one-hop dependent set can observe.

**Scope Hypothesis**: Exactly two `ext_config.claude()` call sites in this file need the
argument — the `--wipe` branch and the default-mode bootstrap/resync branch — re-derived at plan
time by direct grep of the file, not carried from the research report. Confirm at implementation
time with `grep -c "ext_config\.claude" agent-system/extensions/core/scripts/deploy-headless.sh`
before and after the edit, and treat any third site as in scope for this phase.

**Files to modify**:
- `agent-system/extensions/core/scripts/deploy-headless.sh` - conditional Lua `global_dir`
  argument built once and spliced into both inline nvim commands; `--minimal-init` header
  paragraph amended to state the `global_dir` threading

**Verification**:
- Re-run Phase 1's exact foreign-path invocation: the `DEPLOY_ERROR bootstrap: Extension not
  found: core` line is gone and a `DEPLOY_COUNT=` line is printed. The run may still fail later,
  inside the `verify-deploy.sh` step, which Phase 3 fixes — that residual failure is expected
  here and must be distinguished by name from the bootstrap error.
- A local run with no `--minimal-init` still resolves discovery through the unchanged
  `~/.config/nvim` default: confirm the emitted Lua reads `ext_config.claude()` with no argument
  on that path (for example by echoing the constructed command under a dry-run or by inspecting
  the assembled variable), so default-mode behavior is unchanged.
- In-dispatch scoped check:
  `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/deploy-headless.sh`.
  Under `/orchestrate`, the complete gate set is deferred to the orchestration close rather than
  run independently here.

---

### Phase 3: Thread MINIMAL_INIT_DIR into verify-deploy.sh's two call sites [COMPLETED]

**Goal**: `verify-deploy.sh`'s `manager.verify_all` and `manager.find_orphans` invocations receive
the same `global_dir`, so a foreign-path deploy reaches a clean verify end to end.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/verify-deploy.sh` immediately before editing.
      *(completed)*
- [x] Build the same conditional Lua-argument variable next to this script's existing
      `MINIMAL_INIT_DIR`-driven `NVIM_ARGS` construction, using the identical empty-vs-quoted-
      literal discipline (no empty Lua string literal). *(completed: `GLOBAL_DIR_ARG`)*
- [x] Splice it into the `ext_config.claude(<here>)` call in the `manager.verify_all` invocation.
      *(completed)*
- [x] Splice it into the `ext_config.claude(<here>)` call in the `manager.find_orphans`
      invocation. *(completed)*
- [x] Confirm by grep that no bare `ext_config.claude()` remains in this file. *(completed)*
- [x] Carry no task-number reference and no record-versioning language into the edited file.
      *(completed)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Tier Justification**: The cross-cutting surface is the gate aggregator every deployed-tree gate
in every consumer repository runs through, including its own two headless nvim invocations; a
regression here reports a false clean or a false finding across all gates at once, which no
single-module or one-hop dependent build observes.

**Scope Hypothesis**: Exactly two `ext_config.claude()` call sites in this file need the argument
— the `manager.verify_all` invocation and the `manager.find_orphans` invocation — re-derived at
plan time by direct grep, not carried. Confirm with
`grep -c "ext_config\.claude" agent-system/extensions/core/scripts/verify-deploy.sh` before and
after the edit, and treat any third site as in scope for this phase.

**Files to modify**:
- `agent-system/extensions/core/scripts/verify-deploy.sh` - conditional Lua `global_dir` argument
  built once and spliced into both inline nvim commands

**Verification**:
- Re-run Phase 1's exact foreign-path invocation end to end: the deploy now reports
  `RESULT=landed_verify_clean` (or, at minimum, a landed result with no `VERIFY_ERROR` /
  `ORPHAN_ERROR` line and no "Extension not found" text anywhere in the output).
- A direct foreign-path `verify-deploy.sh --findings --minimal-init <worktree> <worktree>` run
  under the overridden `$HOME` reports no `VERIFY_ERROR` and no `ORPHAN_ERROR`.
- The no-`--minimal-init` path still emits `ext_config.claude()` with no argument.
- In-dispatch scoped check:
  `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/verify-deploy.sh`.
  Under `/orchestrate`, the complete gate set is deferred to the orchestration close.

---

### Phase 4: Add the foreign-HOME regression assertion [COMPLETED]

**Goal**: The existing deploy-propagation harness gains an assertion that fails before this fix
and passes after it, closing the gap that harness's own header already describes in prose.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh`, including
      its `pass()`/`fail()`/`info()` helper conventions, its `PASSED`/`FAILED` counters, and its
      trap-based scratch `WORKDIR` setup, and follow them rather than inventing a second style.
      *(completed)*
- [x] Add an assertion that runs the real `deploy-headless.sh --minimal-init <scratch>
      <scratch>` under a `$HOME` override pointing at an empty directory that contains no
      `agent-system/extensions`, and asserts the result is landed — specifically that the output
      contains no `Extension not found` text and no `RESULT=not_landed` line. *(completed:
      Assertion H, using `--minimal-init "$REPO_ROOT" "$TARGET"` rather than `<scratch>
      <scratch>` literally — see Decisions-equivalent note in progress file: TARGET is a
      throwaway scratch git repo with no `lua/neotex/...` runtime tree, so DIR must be the real
      nvim config directory per this harness's own header rationale)*
- [x] Use the harness's existing bounded-subprocess conventions for the deploy invocation; do not
      introduce an unbounded wait. *(completed: explicit `timeout 120`)*
- [x] Skip or report an environment error, in the harness's existing style, when `nvim` or
      `deploy-headless.sh` is unavailable, matching its documented exit-code-2 contract.
      *(completed: already covered globally at file top; not duplicated per-assertion)*
- [x] Amend the harness header's "Source resolution" paragraph, which currently states that
      `deploy-headless.sh` always reads source content from the real `~/.config/nvim` checkout
      because no override is plumbed through. That paragraph exists today (confirmed at plan time)
      and becomes false once Phases 2 and 3 land; restate it as the real contract — an explicit
      `--minimal-init DIR` now selects the source root, and the `~/.config/nvim` default applies
      only when the flag is absent. If the paragraph is not found at implementation time, add the
      equivalent statement to the header rather than skipping the task. *(completed)*
- [x] Confirm the new assertion fails against the pre-fix code, by stashing nothing and instead
      re-running it inside Phase 1's unmodified worktree (or an equivalent pre-fix checkout), so
      the test is shown to have teeth rather than assumed to. *(completed: demonstrated via the
      not-yet-redeployed deployed-tree copy, which this harness resolves against
      deploy-tree-first — see progress file)*
- [x] Carry no task-number reference and no record-versioning language into the edited file.
      *(completed)*

**Timing**: 1 hour

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` — the selector maps this
path to `test-deploy-propagation.sh` itself plus `test-consumer-freshness.sh`,
`test-deploy-freshness.sh`, `test-deploy-orphans.sh` and `test-run-all-shared-fixture.sh`, so the
suite under edit is itself part of the covering check and the edit adds no production surface.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` - new foreign-`$HOME`
  landed-deploy assertion, plus the header's "Source resolution" paragraph restated as the real
  post-fix contract

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` exits 0 with the
  new assertion counted in `PASSED`.
- The same assertion fails against a pre-fix checkout, demonstrated rather than asserted.
- In-dispatch scoped check:
  `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh`.

---

### Phase 5: Document the --minimal-init global_dir contract [COMPLETED]

**Goal**: The two facts this work had to establish mechanically are written down where the next
reader will find them, instead of surviving only in a test harness's header comment.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/context/patterns/ci-deploy-tree-bootstrap.md`, which
      exists today (confirmed at plan time) and is the file the workflow's own comments already
      point at. If it is absent at implementation time, create it at that exact path with the
      same content rather than relocating the material. *(completed: file exists, extended
      in place)*
- [x] State that `--minimal-init DIR` threads DIR to both the nvim runtime path and the extension
      manager's `global_dir`, and that absent the flag the manager's `~/.config/nvim` default
      applies — the distinction whose absence made this defect invisible. *(completed)*
- [x] State that `.claude-extensions.json`'s recorded `source_dir` is write-only telemetry for
      human and agent reference: `manifest.lua`'s extension discovery rescans
      `config.global_extensions_dir` from disk on every call, and the deploy engine never reads
      that field back to resolve where to copy from. *(completed)*
- [x] Note, in one sentence, that the recorded field's absolute form remains a real portability
      gap for the fail-soft freshness and attribution helpers that do read it, owned by a separate
      record, so a future reader does not mistake the clarification for a claim that the field is
      fully portable. *(completed)*
- [x] Carry no task-number reference and no record-versioning language into the file; cite durable
      anchors (script names, function names, section headings) only. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: prose

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/context/patterns/ci-deploy-tree-bootstrap.md
agent-system/extensions/core/index-entries.json` — the selector's output over this phase's whole
declared set names real suites (`test-index-entries-schema.sh`, `test-context-reachability.sh`,
`test-deploy-orphans.sh`, `test-manifest-scripts-sync.sh`, `test-install-uninstall-extension.sh`,
`test-roadmap-command-registration.sh`), and those are the covering check; the edit itself is
confined to prose with no executable surface.

**Scope Hypothesis**: `index-entries.json` carries exactly one row for this context file,
`patterns/ci-deploy-tree-bootstrap.md`, whose `line_count` is 92 as measured at plan time and will
move with this edit. Confirm at implementation time by re-reading that row, and reconcile it in
Phase 6's regeneration rather than hand-editing the number.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/ci-deploy-tree-bootstrap.md` - states the
  minimal-init DIR-to-global_dir contract, plus the write-only-telemetry fact about the recorded
  source_dir field
- `agent-system/extensions/core/index-entries.json` - the edited context file's `line_count` row,
  which this phase's prose edit moves; reconciled by Phase 6's regeneration, since
  `check-extension-docs.sh` Rule R is not commit-blocking in this repository and
  `deploy-headless.sh` repairs the row as a side effect of a deploy

**Verification**:
- The file states both facts explicitly, in its own prose, without a task-number reference or
  record-versioning language.
- `bash agent-system/extensions/core/scripts/verify-touched.sh
  agent-system/extensions/core/context/patterns/ci-deploy-tree-bootstrap.md
  agent-system/extensions/core/index-entries.json` reports no failure attributable to this edit.

---

### Phase 6: Redeploy, verify locally, and close on the foreign-path demonstration [COMPLETED]

**Goal**: The authoring machine's own deployed tree is regenerated from the edited source store
and verifies clean, and the foreign-path demonstration the record's VERIFY BY requires is recorded
against the final state of all edits.

**Tasks**:
- [x] Re-read every file this task edited, confirming no sibling dispatch has altered them.
      *(completed)*
- [x] Redeploy from the source store using the bounded-wait idiom:
      `timeout 540 bash agent-system/extensions/core/scripts/deploy-headless.sh <repo-root>`
      with the Bash tool timeout set to `600000`. This regenerates the whole deployed tree, which
      is why this phase declares the whole-tree sentinel below. *(completed: RESULT=landed_verify_clean, 41/41 checks)*
- [x] Confirm the regeneration reconciled `index-entries.json`'s `line_count` row for the context
      file Phase 5 edited, rather than leaving the row stale. *(completed: 92 -> 117)*
- [x] Re-run the full foreign-path demonstration one final time against the post-redeploy state:
      a fresh detached worktree at an unrelated path, an empty fake `$HOME`, and
      `deploy-headless.sh --minimal-init <worktree> <worktree>`, asserting a landed result with a
      clean verify. *(completed: see progress file for a two-step account — a worktree cut from
      the pre-reconciliation commit surfaced the expected, documented first-deploy line_count
      staleness as a landed_verify_red/doc-lint finding unrelated to the global_dir fix, and a
      second worktree cut after this phase's own commit demonstrates landed_verify_clean cleanly)*
- [x] Re-run `bash agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` against
      the final state and confirm exit 0. *(completed: exit 0)*
- [x] Record, in the task's own summary, that the remaining VERIFY BY clause — a green deploy step
      on a real `full-gate-suite` run — is operator-discharged, because agents may not push
      (`rules/pr-prohibition.md`), and name the local foreign-path demonstration as the in-plan
      proxy actually performed. *(completed: see summary)*
- [x] Record the two deferred items for separate records: the `.claude-extensions.json`
      `source_dir` portability gap for the fail-soft field consumers (shape (b) preferred, per
      Decisions), and the declaration file's generation-order reflow churn. *(completed: see
      summary)*

**Timing**: 0.75 hours

**Depends on**: 4, 5

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, an
  implicit scope claim over the entire deployed tree that no real declared path expresses
- `agent-system/extensions/core/index-entries.json` - the `line_count` row Phase 5's prose edit
  moved, reconciled here by the regeneration

**Verification**:
- The redeploy reports a landed result with a clean verify on the authoring machine's own
  checkout, confirming no regression for the local absolute-path layout.
- The foreign-path worktree run under an overridden `$HOME` reports a landed result with a clean
  verify, with no `Extension not found` text anywhere in its output.
- `test-deploy-propagation.sh` exits 0, with the new foreign-`$HOME` assertion passing.
- In-dispatch obligation under `/orchestrate`: the scoped touched-path check
  `bash agent-system/extensions/core/scripts/verify-touched.sh` over this task's touched paths,
  with the complete gate set explicitly deferred to the orchestration close
  (`context/contracts/batch-gate-stage.md`) rather than independently invoked here. In a
  standalone, non-orchestrated run with no orchestration close to defer to, this phase instead
  runs the complete gate set directly via
  `bash agent-system/extensions/core/scripts/verify-deploy.sh`.

---

## Testing & Validation

- [ ] Red baseline reproduced before any edit: `DEPLOY_ERROR bootstrap: Extension not found: core`
      plus `RESULT=not_landed` from a foreign-path worktree under an overridden `$HOME`.
- [ ] Green after the fix: the same invocation reports a landed result with a clean verify.
- [ ] No regression for the authoring machine: a local `deploy-headless.sh` run with no
      `--minimal-init` reports a clean verify, and the emitted Lua still calls
      `ext_config.claude()` with no argument on that path.
- [ ] Zero bare `ext_config.claude()` call sites remain in either edited script.
- [ ] `test-deploy-propagation.sh` exits 0, and its new assertion is shown to fail against a
      pre-fix checkout.
- [ ] `verify-touched.sh` over this task's touched paths reports no failure attributable to these
      edits; the complete gate set is discharged at the orchestration close.
- [ ] Operator-discharged residual, explicitly out of agent reach: a green "Deploy .claude/ from
      the source store" step on a real `full-gate-suite` run, which requires a push the agent may
      not perform.

## Artifacts & Outputs

- `specs/708_ci_absolute_source_dir_breaks_deploy/plans/01_ci-deploy-global-dir-plumbing.md` (this
  plan).
- Edited: `agent-system/extensions/core/scripts/deploy-headless.sh`,
  `agent-system/extensions/core/scripts/verify-deploy.sh`,
  `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh`,
  `agent-system/extensions/core/context/patterns/ci-deploy-tree-bootstrap.md`.
- Regenerated: `agent-system/extensions/core/index-entries.json` (the edited context file's
  `line_count` row), and the deployed `.claude/` tree via `deploy-headless.sh`.
- Recorded for separate records, not implemented here: `.claude-extensions.json` `source_dir`
  portability for the fail-soft field consumers (shape (b) preferred), and that file's
  generation-order reflow churn.
- A completion summary naming the operator-discharged VERIFY BY residual.

## Rollback/Contingency

All four edited files are tracked and every phase commits its own green state, so the ordinary
contingency is `git revert` of the offending phase commit followed by a redeploy
(`timeout 540 bash agent-system/extensions/core/scripts/deploy-headless.sh <repo-root>`, Bash tool
timeout `600000`) to bring the deployed tree back in line with the source store. Reverting the
whole task restores a deploy that works on the authoring machine and fails in CI exactly as it
does today — the status quo, not a new broken state.

Should a mid-phase rollback of uncommitted work ever be required, follow
`context/contracts/recovery.md`'s rollback rung for the snapshot-then-rollback invocation shape,
including its out-of-scope override flag. A sibling dispatch is live on this working tree, so the
reverting default mode of `git-snapshot.sh` must not be used as a precaution; an ordinary
defensive checkpoint uses `--no-revert`.

The highest-risk single change is the conditional Lua-argument splice, whose failure mode is loud
and immediate (a Lua syntax error or a `DEPLOY_ERROR` on the very next deploy) rather than silent,
and whose blast radius is bounded by the fact that `.claude/` is itself a regenerable artifact.
